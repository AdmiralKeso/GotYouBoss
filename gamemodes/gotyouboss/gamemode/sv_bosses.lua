-- Bosses: one per player in the match, on their spot. Spawned at the start of prep, removed when
-- the match is over (CleanUpMap at the next prep, or explicitly when we go back to waiting).
-- Damage (fight only, never from the owner, capped per second), death, and owners who leave.

GYB.Bosses = GYB.Bosses or {}
local Bosses = GYB.Bosses

Bosses.List = Bosses.List or {}            -- Round.Key(ply) -> boss entity
Bosses.Destroyed = Bosses.Destroyed or {}  -- Round.Key(ply) -> true once their boss is gone this match
-- HUD roster, slot -> { slot, name, owner, alive, boss, hp }. Slots are the player numbers 1–8 shown on the HUD.
Bosses.Roster = Bosses.Roster or {}

util.AddNetworkString("GYB_BossRoster")

-- Technical, not gameplay: the damage limit looks back this far, and health is sent to clients at most this often.
local DAMAGE_WINDOW = 1
local HEALTH_SYNC_INTERVAL = 0.1  -- 10 updates per second
local HIT_SYNC_INTERVAL = 0.1     -- "being hit" signal: 10 per second per boss at most
local JOIN_ROSTER_DELAY = 2       -- seconds after joining before a client gets the roster (so it's ready)

-- HUD data ---------------------------------------------------------------------------------------------
-- Contract with cl_bosshud.lua (UX/UI designer):
--   ply NW2Int "GYB_Slot" (1–8 in the match, 0 otherwise)
--   net "GYB_BossRoster": UInt(count, 8), then per boss by slot: UInt(slot, 8), String(name), Entity(owner), Bool(alive),
--     Bool(left) (true once the owner left the match, also when their boss was already destroyed)
--   globals "GYB_BossHP_<slot>", "GYB_BossMaxHP_<slot>" (Int) and "GYB_BossHit_<slot>" (Float, CurTime of the last hit)

local function SetSlotHealth(entry, hp)
	if entry.hp == hp then return end
	entry.hp = hp
	SetGlobalInt("GYB_BossHP_" .. entry.slot, hp)
end

-- "Being hit" for the HUD, at most HIT_SYNC_INTERVAL per boss.
local function MarkHit(boss, now)
	if boss.GYB_Slot and now - (boss.GYB_LastHitSent or 0) >= HIT_SYNC_INTERVAL then
		boss.GYB_LastHitSent = now
		SetGlobalFloat("GYB_BossHit_" .. boss.GYB_Slot, now)
	end
end

-- Everyone, or one player when `ply` is given.
function Bosses.SendRoster(ply)
	local slots = {}
	for slot in pairs(Bosses.Roster) do slots[#slots + 1] = slot end
	table.sort(slots)

	net.Start("GYB_BossRoster")
	net.WriteUInt(#slots, 8)
	for _, slot in ipairs(slots) do
		local entry = Bosses.Roster[slot]
		net.WriteUInt(slot, 8)
		net.WriteString(entry.name)
		net.WriteEntity(IsValid(entry.owner) and entry.owner or NULL)
		net.WriteBool(entry.alive)
		net.WriteBool(entry.left == true)
	end
	if IsValid(ply) then net.Send(ply) else net.Broadcast() end
end

-- A boss is gone (destroyed or its owner left): 0 health, greyed out on every HUD.
local function MarkGone(boss, ownerLeft)
	local entry = boss and Bosses.Roster[boss.GYB_Slot or 0]
	if not entry then return end
	entry.alive = false
	if ownerLeft then
		entry.left = true
		entry.owner = NULL
	end
	SetSlotHealth(entry, 0)
	Bosses.SendRoster()
end

-- Player numbers 1, 2, 3 ... in a random order for everyone in the match; 0 for everyone else.
local function AssignSlots()
	local players = {}
	for _, ply in ipairs(player.GetAll()) do
		if GYB.Round.IsParticipant(ply) then
			players[#players + 1] = ply
		else
			ply:SetNW2Int("GYB_Slot", 0)
		end
	end
	for i = #players, 2, -1 do
		local j = math.random(i)
		players[i], players[j] = players[j], players[i]
	end
	for i, ply in ipairs(players) do ply:SetNW2Int("GYB_Slot", i) end
end

local function ClearRoster()
	for slot in pairs(Bosses.Roster) do
		SetGlobalInt("GYB_BossHP_" .. slot, 0)
		SetGlobalInt("GYB_BossMaxHP_" .. slot, 0)
	end
	Bosses.Roster = {}
end

-- This player's boss, or nil.
function Bosses.Get(ply)
	if not IsValid(ply) then return nil end
	local boss = Bosses.List[GYB.Round.Key(ply)]
	if IsValid(boss) and not boss.GYB_Dead then return boss end
	return nil
end

function Bosses.IsDestroyed(ply)
	return IsValid(ply) and Bosses.Destroyed[GYB.Round.Key(ply)] == true
end

-- Living bosses: list of { owner = ply, boss = ent }. Only owners still connected count.
function Bosses.GetAlive()
	local alive = {}
	for _, ply in ipairs(player.GetAll()) do
		local boss = Bosses.Get(ply)
		if boss and not Bosses.IsDestroyed(ply) and boss:Health() > 0 then
			alive[#alive + 1] = { owner = ply, boss = boss }
		end
	end
	return alive
end

function Bosses.CountAlive()
	return #Bosses.GetAlive()
end

function Bosses.RemoveAll()
	for _, boss in pairs(Bosses.List) do
		if IsValid(boss) then boss:Remove() end
	end
	Bosses.List = {}
	Bosses.Destroyed = {}
	ClearRoster()
end

-- Bosses look toward the middle of the map, like their players do.
local function FacingCenter(pos)
	local dir = GYB.Spawns.Center - pos
	dir.z = 0
	if dir:LengthSqr() < 1 then return Angle(0, 0, 0) end
	return Angle(0, dir:Angle().y, 0)
end

local function SpawnFor(ply, spot)
	local boss = ents.Create("npc_gyb_boss")
	if not IsValid(boss) then
		GYB.Log("Warning: couldn't create a boss for %s", ply:Nick())
		return
	end
	boss:SetPos(spot)
	boss:SetAngles(FacingCenter(spot))
	boss:Spawn()
	boss:SetBossOwner(ply)
	boss.GYB_OwnerKey = GYB.Round.Key(ply)
	boss.GYB_DamageLog = {}
	Bosses.List[boss.GYB_OwnerKey] = boss

	local slot = ply:GetNW2Int("GYB_Slot", 0)
	if slot > 0 then
		boss.GYB_Slot = slot
		local entry = { slot = slot, name = ply:Nick(), owner = ply, alive = true, boss = boss, key = boss.GYB_OwnerKey }
		Bosses.Roster[slot] = entry
		SetGlobalInt("GYB_BossMaxHP_" .. slot, boss:GetMaxHealth())
		SetSlotHealth(entry, math.ceil(boss:Health()))
	end
end

-- One boss per participant, on their spot. Spectators get none.
function Bosses.SpawnAll()
	Bosses.RemoveAll()
	AssignSlots()
	local count = 0
	for _, ply in ipairs(player.GetAll()) do
		if GYB.Round.IsParticipant(ply) then
			local spot = GYB.Spawns.GetSpot(ply)
			if spot then
				SpawnFor(ply, spot)
				if Bosses.Get(ply) then count = count + 1 end
			else
				GYB.Log("Warning: %s has no spot, so no boss", ply:Nick())
			end
		end
	end
	GYB.Log("Bosses spawned: %d", count)
	Bosses.SendRoster()
end

-- Match start (first prep only): spots are handed out and players respawned beside them first
-- (Round.SetState), then the bosses appear. Later preps keep the bosses as they are.
hook.Add("GYB_MatchStarted", "GYB_Bosses", function()
	Bosses.SpawnAll()
end)

-- Waiting: no bosses at all, no player numbers, an empty roster.
hook.Add("GYB_RoundStateChanged", "GYB_Bosses", function(old, new)
	if new == "WAITING" then
		Bosses.RemoveAll()
		for _, ply in ipairs(player.GetAll()) do ply:SetNW2Int("GYB_Slot", 0) end
		Bosses.SendRoster()
	end
end)

-- Joining (also mid-match): no player number, and the current roster once the client is ready.
hook.Add("PlayerInitialSpawn", "GYB_BossRoster", function(ply)
	ply:SetNW2Int("GYB_Slot", 0)
	timer.Simple(JOIN_ROSTER_DELAY, function()
		if IsValid(ply) then Bosses.SendRoster(ply) end
	end)
end)

-- gyb_reroll hands out new spots mid-match: move the bosses along with their players.
hook.Add("GYB_SpotsAssigned", "GYB_Bosses", function()
	for _, ply in ipairs(player.GetAll()) do
		local boss, spot = Bosses.Get(ply), GYB.Spawns.GetSpot(ply)
		if boss and spot then
			boss:SetPos(spot)
			boss:SetAngles(FacingCenter(spot))
		end
	end
end)

-- Damage ------------------------------------------------------------------------------------------

-- The player behind some damage: the attacker itself, or the owner of the attacker or the inflictor
-- (grenades, rockets, props). Nil if no player is behind it.
local function PlayerBehind(attacker, inflictor)
	if IsValid(attacker) and attacker:IsPlayer() then return attacker end
	for _, ent in ipairs({ attacker, inflictor }) do
		if IsValid(ent) then
			local owner = ent:GetOwner()
			if IsValid(owner) and owner:IsPlayer() then return owner end
		end
	end
	return nil
end

-- Damage this boss already took in the last second.
local function RecentDamage(boss, now)
	local log, total, kept = boss.GYB_DamageLog or {}, 0, {}
	for _, entry in ipairs(log) do
		if now - entry.t < DAMAGE_WINDOW then
			kept[#kept + 1] = entry
			total = total + entry.amount
		end
	end
	boss.GYB_DamageLog = kept
	return total
end

hook.Add("EntityTakeDamage", "GYB_BossDamage", function(target, dmg)
	if not IsValid(target) or target:GetClass() ~= "npc_gyb_boss" then return end
	if target.GYB_Dead then return true end

	-- Fight only: never in prep or the end pause.
	if GYB.Round.State ~= "ACTIVE" then return true end

	-- Never from the owner, directly or through their grenades, rockets and props.
	local owner = target:GetBossOwner()
	local attacker, inflictor = dmg:GetAttacker(), dmg:GetInflictor()
	if IsValid(owner) then
		if attacker == owner or inflictor == owner or PlayerBehind(attacker, inflictor) == owner then return true end
	end
	-- Nor from the owner's things (guards, item turrets / rebels, wood) or what those fire (sv_items.lua).
	if GYB.Items.FromOwn(target.GYB_OwnerKey, target, attacker, inflictor) then return true end

	-- At most BossMaxDamagePerSecond, from everyone together.
	local now = CurTime()
	local room = GYB.Config.BossMaxDamagePerSecond - RecentDamage(target, now)
	if room <= 0 then return true end
	local amount = math.min(dmg:GetDamage(), room)
	if amount <= 0 then return true end
	dmg:SetDamage(amount)
	table.insert(target.GYB_DamageLog, { t = now, amount = amount })
	hook.Run("GYB_BossDamaged", target, amount, attacker, inflictor)  -- what actually lands (sv_stats.lua)
	target.GYB_LastAttacker = PlayerBehind(attacker, inflictor) or attacker

	MarkHit(target, now)
end)

-- Death -------------------------------------------------------------------------------------------

local function AttackerName(attacker)
	if IsValid(attacker) and attacker:IsPlayer() then return attacker:Nick() end
	if attacker == game.GetWorld() then return "the map" end
	return "unknown"
end

-- `killerName`: optional, overrides the name in the chat line (test commands run from the server console).
local function HandleDeath(boss, attacker, inflictor, killerName)
	if boss.GYB_Dead then return end
	boss.GYB_Dead = true
	boss:SetNW2Int("GYB_Health", 0)

	local key, owner = boss.GYB_OwnerKey, boss:GetBossOwner()
	if key then Bosses.Destroyed[key] = true end
	MarkGone(boss, false)

	local killer = PlayerBehind(attacker, inflictor) or boss.GYB_LastAttacker or attacker
	local ownerName = IsValid(owner) and owner:Nick() or "someone"
	GYB.Round.Announce(string.format("%s's boss was destroyed by %s", ownerName, killerName or AttackerName(killer)))
	hook.Run("GYB_BossDestroyed", boss, attacker, inflictor)  -- final hit, for the scoreboard (sv_stats.lua)
	GYB.Round.OnBossKilled(owner, IsValid(killer) and killer:IsPlayer() and killer or nil)
end

-- base_nextbot's OnKilled runs this hook and turns the boss into a ragdoll.
hook.Add("OnNPCKilled", "GYB_BossDeath", function(npc, attacker, inflictor)
	if IsValid(npc) and npc:GetClass() == "npc_gyb_boss" then HandleDeath(npc, attacker, inflictor) end
end)

-- Safety net in case the engine doesn't kill it: health at 0 means dead, and the boss is removed.
hook.Add("PostEntityTakeDamage", "GYB_BossDeathCheck", function(target, dmg, took)
	if not IsValid(target) or target:GetClass() ~= "npc_gyb_boss" or target.GYB_Dead then return end
	if target:Health() <= 0 then
		HandleDeath(target, dmg:GetAttacker(), dmg:GetInflictor())
		SafeRemoveEntity(target)
	end
end)

-- Test tools (gyb_bossdamage, gyb_killboss) ------------------------------------------------------------

-- The roster entry for a HUD slot, or nil.
function Bosses.GetBySlot(slot)
	return Bosses.Roster[slot]
end

-- Hurts a boss by `amount`, skipping the damage limit and the owner rule, but otherwise like a real hit:
-- health globals, the "being hit" signal, and at 0 the normal death (chat line, win check).
-- `admin` may be nil (server console); `adminName` is used in the chat line.
-- Returns the health before and after.
function Bosses.TestDamage(boss, amount, admin, adminName)
	local before = math.max(0, math.ceil(boss:Health()))
	local after = math.max(0, math.ceil(before - amount))
	boss:SetHealth(after)
	boss:SetNW2Int("GYB_Health", after)
	local entry = Bosses.Roster[boss.GYB_Slot or 0]
	if entry then SetSlotHealth(entry, after) end
	MarkHit(boss, CurTime())
	if IsValid(admin) then boss.GYB_LastAttacker = admin end
	if before > after then hook.Run("GYB_BossDamaged", boss, before - after, admin, admin) end

	if after <= 0 then
		HandleDeath(boss, admin, admin, adminName)
		SafeRemoveEntity(boss)
	end
	return before, after
end

-- Health for the HUD: at most HEALTH_SYNC_INTERVAL per boss, and only when it changed.
-- Both on the boss (NW2) and as globals per slot, which every client gets regardless of distance.
timer.Create("GYB_BossHealthSync", HEALTH_SYNC_INTERVAL, 0, function()
	for _, boss in pairs(Bosses.List) do
		if IsValid(boss) and not boss.GYB_Dead then
			local hp = math.max(0, math.ceil(boss:Health()))
			if boss:GetNW2Int("GYB_Health") ~= hp then boss:SetNW2Int("GYB_Health", hp) end
			local entry = Bosses.Roster[boss.GYB_Slot or 0]
			if entry then SetSlotHealth(entry, hp) end
		end
	end
end)

-- Owner leaves --------------------------------------------------------------------------------------

-- Leaving during prep or the fight loses: the boss is removed and counts as destroyed, and the player
-- is no longer in this match (so a reconnect spectates until the next one).
hook.Add("PlayerDisconnected", "GYB_BossOwnerLeft", function(ply)
	local state = GYB.Round.State
	if state ~= "PREP" and state ~= "ACTIVE" then return end
	if not GYB.Round.IsParticipant(ply) then return end

	local key = GYB.Round.Key(ply)
	local boss = Bosses.Get(ply)
	if boss then
		boss.GYB_Dead = true
		MarkGone(boss, true)
		boss:Remove()
		GYB.Round.Announce(string.format("%s left: their boss is gone", ply:Nick()))
	else
		-- Boss already destroyed earlier this match: only the HUD changes, from skull to "left".
		local entry = Bosses.Roster[ply:GetNW2Int("GYB_Slot", 0)]
		if entry and not entry.left then
			entry.left = true
			entry.owner = NULL
			Bosses.SendRoster()
		end
	end
	Bosses.Destroyed[key] = true
	GYB.Round.RemoveParticipant(ply)
	GYB.Round.CheckBosses()
end)

-- Move orders --------------------------------------------------------------------------------------
-- The player only says "move"; the server works out where they look. Nothing from the client is trusted.

util.AddNetworkString("GYB_BossOrder")

-- Technical, not gameplay.
local ORDER_RANGE = 32768        -- how far the aim trace reaches (across any map)
local FLOOR_MIN_NORMAL_Z = 0.7   -- steeper than this is a wall, not floor
local NAV_SEARCH = 200           -- a nav area must be this close to the aimed point
local PATH_END_TOLERANCE = 64    -- the computed path must end this close to the goal, or it's unreachable

local ORDER_OK, ORDER_FAIL = 1, 2

local function SendOrderResult(ply, result)
	net.Start("GYB_BossOrder")
	net.WriteUInt(result, 8)
	net.Send(ply)
end

-- Anti-spam: at most BossOrderRate orders in the last second. Not a gameplay cooldown.
local function WithinRate(ply)
	local now, kept = CurTime(), {}
	for _, t in ipairs(ply.GYB_OrderTimes or {}) do
		if now - t < 1 then kept[#kept + 1] = t end
	end
	ply.GYB_OrderTimes = kept
	if #kept >= GYB.Config.BossOrderRate then return false end
	kept[#kept + 1] = now
	return true
end

-- Where the boss should walk to, or nil if it can't get there.
local function OrderTarget(ply, boss)
	local start = ply:GetShootPos()
	local tr = util.TraceLine({
		start = start, endpos = start + ply:GetAimVector() * ORDER_RANGE,
		mask = MASK_SOLID, filter = { ply, boss },
	})
	if not tr.Hit or tr.HitSky or tr.HitNormal.z < FLOOR_MIN_NORMAL_Z then return nil end
	local pos = tr.HitPos

	if not navmesh.IsLoaded() then return pos end -- no navmesh: a straight walk to any floor

	local area = navmesh.GetNearestNavArea(pos, false, NAV_SEARCH, false, true)
	if not IsValid(area) then return nil end
	local target = area:GetClosestPointOnArea(pos) or pos

	local path = Path("Follow")
	path:Compute(boss, target)
	if not path:IsValid() or path:GetEnd():DistToSqr(target) > PATH_END_TOLERANCE * PATH_END_TOLERANCE then return nil end
	return target
end

-- gyb_boss_move (see sh_bossorder.lua): send your own boss to where you look.
function Bosses.Order(ply)
	if not IsValid(ply) or not ply:IsPlayer() then return end
	local state = GYB.Round.State
	if state ~= "PREP" and state ~= "ACTIVE" then return end
	if not ply:Alive() or ply:GetObserverMode() ~= OBS_MODE_NONE then return end
	if not GYB.Round.IsParticipant(ply) or Bosses.IsDestroyed(ply) then return end
	local boss = Bosses.Get(ply)
	if not boss then return end
	if not WithinRate(ply) then return end

	local target = OrderTarget(ply, boss)
	if not target then
		SendOrderResult(ply, ORDER_FAIL)
		return
	end
	boss:SetMoveTarget(target)
	SendOrderResult(ply, ORDER_OK)
end
