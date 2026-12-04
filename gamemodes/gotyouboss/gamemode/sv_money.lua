-- Money (sprint 7 step 3), server side. The HUD: cl_money.lua.
--
-- Contract:
--   ply NW2Int "GYB_Money": whole dollars (0 while waiting or when not in the match)
--   server -> player  net "GYB_MoneyGain": Int(32) amount, String reason (boss damage is batched, about once a second)
--
-- Every match starts at MoneyStart. Salary every FightCycle of the fight, while your boss stands. Kills (also through
-- your guards and items) and damage on enemy bosses (what lands, after the limit) pay. Fractions add up.

GYB.Money = GYB.Money or {}
local Money = GYB.Money

util.AddNetworkString("GYB_MoneyGain")

-- Technical, not gameplay.
local BATCH = 1          -- seconds between boss-damage payments
local EPSILON = 1e-6     -- so 100 × 0.1 never shows as 9

Money.ByKey = Money.ByKey or {}      -- Round.Key -> balance (may hold a fraction); an entry = in this match
Money.Pending = Money.Pending or {}  -- Round.Key -> boss-damage money not paid out yet

local function Whole(balance)
	return math.floor(balance + EPSILON)
end

local function PlayerByKey(key)
	for _, ply in ipairs(player.GetAll()) do
		if GYB.Round.Key(ply) == key then return ply end
	end
	return nil
end

local function Publish(ply)
	if not IsValid(ply) then return end
	local balance = Money.ByKey[GYB.Round.Key(ply)]
	ply:SetNW2Int("GYB_Money", balance and Whole(balance) or 0)
end

local function PublishAll()
	for _, ply in ipairs(player.GetAll()) do Publish(ply) end
end

local function AddKey(key, amount, reason)
	local balance = Money.ByKey[key]
	if not balance or not isnumber(amount) or amount <= 0 then return false end
	Money.ByKey[key] = balance + amount
	local gained = Whole(balance + amount) - Whole(balance)
	local ply = PlayerByKey(key)
	if IsValid(ply) then
		Publish(ply)
		if gained > 0 then
			net.Start("GYB_MoneyGain")
			net.WriteInt(gained, 32)
			net.WriteString(reason or "")
			net.Send(ply)
		end
	end
	return true
end

-- Gives money to someone in this match. False if they aren't (or the amount isn't above 0).
function Money.Add(ply, amount, reason)
	if not IsValid(ply) then return false end
	return AddKey(GYB.Round.Key(ply), amount, reason)
end

-- Takes money if they have enough (for the shop). Returns true if paid.
function Money.Spend(ply, amount)
	if not IsValid(ply) or not isnumber(amount) or amount < 0 then return false end
	local key = GYB.Round.Key(ply)
	local balance = Money.ByKey[key]
	if not balance or Whole(balance) < amount then return false end
	Money.ByKey[key] = balance - amount
	Publish(ply)
	return true
end

local function InMatch()
	local state = GYB.Round.State
	return state == "PREP" or state == "ACTIVE"
end

local function PayPending()
	local pending = Money.Pending
	Money.Pending = {}
	for key, amount in pairs(pending) do AddKey(key, amount, "Boss damage") end
end

timer.Create("GYB_MoneyBossDamage", BATCH, 0, PayPending)

-- Match flow --------------------------------------------------------------------------------------

hook.Add("GYB_MatchStarting", "GYB_Money", function()
	Money.ByKey = {}
	Money.Pending = {}
	for _, ply in ipairs(player.GetAll()) do
		if GYB.Round.IsParticipant(ply) then Money.ByKey[GYB.Round.Key(ply)] = GYB.Config.MoneyStart end
	end
	PublishAll()
end)

hook.Add("GYB_RoundStateChanged", "GYB_Money", function(old, new)
	if new == "WAITING" then
		Money.ByKey = {}
		Money.Pending = {}
		PublishAll()
		return
	end
	if new == "ENDED" then PayPending() end
end)

hook.Add("GYB_FightCycle", "GYB_Money", function()
	PayPending()
	for _, ply in ipairs(player.GetAll()) do
		if GYB.Round.IsParticipant(ply) and GYB.Bosses.Get(ply) and not GYB.Bosses.IsDestroyed(ply) then
			Money.Add(ply, GYB.Config.MoneySalary, "Salary")
		end
	end
end)

hook.Add("PlayerInitialSpawn", "GYB_Money", function(ply) Publish(ply) end)

-- Earning -----------------------------------------------------------------------------------------

hook.Add("PlayerDeath", "GYB_Money", function(victim, inflictor, attacker)
	if not InMatch() or not GYB.Round.IsParticipant(victim) then return end
	local killer = GYB.Stats.CreditKey(attacker, inflictor)  -- player, or the owner of the guard / turret / thing
	if killer == nil or killer == GYB.Round.Key(victim) then return end
	AddKey(killer, GYB.Config.MoneyPerKill, "Kill")
end)

-- sv_bosses.lua: damage that actually landed on a boss.
hook.Add("GYB_BossDamaged", "GYB_Money", function(boss, amount, attacker, inflictor)
	if not InMatch() then return end
	local key = GYB.Stats.CreditKey(attacker, inflictor)
	if key == nil or key == boss.GYB_OwnerKey or not Money.ByKey[key] then return end
	Money.Pending[key] = (Money.Pending[key] or 0) + amount * GYB.Config.MoneyPerBossDamage
end)
