-- Objectives (sprint 7 step 4b), server side. The HUD: cl_objectives.lua.
--
-- Every participant gets ObjectiveCount different objectives from GYB.Config.Objectives each match. Completing one
-- pays ObjectiveReward once; it stays ticked, no replacement. Reset at match start.
--
-- Contract:
--   server -> owner   net "GYB_Objectives":        UInt(3) count, per entry: String id, String text, UInt(10) progress,
--                     UInt(10) goal, Bool done. On every change and at match start; count 0 when the match ends.
--   server -> owner   net "GYB_ObjectiveDone":     String text, UInt(16) reward
--   client -> server  net "GYB_ObjectivesRequest": nothing (rate-limited); answered with the list

GYB.Objectives = GYB.Objectives or {}
local Objectives = GYB.Objectives

util.AddNetworkString("GYB_Objectives")
util.AddNetworkString("GYB_ObjectiveDone")
util.AddNetworkString("GYB_ObjectivesRequest")

-- Technical, not gameplay.
local SEND_EVERY = 0.5     -- progress changes are sent at most this often (boss damage comes per bullet)
local REQUEST_WAIT = 1     -- seconds between two list requests of one player
local EPSILON = 1e-6

Objectives.ByKey = Objectives.ByKey or {}  -- Round.Key -> { { id, text, goal, progress, done }, ... }
local dirty = {}                           -- Round.Key -> true: send soon
local aliveSince = {}                      -- Round.Key -> CurTime: alive in the fight since then

local function InMatch()
	local state = GYB.Round.State
	return state == "PREP" or state == "ACTIVE"
end

local function PlayerByKey(key)
	for _, ply in ipairs(player.GetAll()) do
		if GYB.Round.Key(ply) == key then return ply end
	end
	return nil
end

local function Send(ply)
	if not IsValid(ply) then return end
	local list = Objectives.ByKey[GYB.Round.Key(ply)] or {}
	local count = math.min(#list, 7)
	net.Start("GYB_Objectives")
	net.WriteUInt(count, 3)
	for i = 1, count do
		local o = list[i]
		net.WriteString(o.id)
		net.WriteString(o.text)
		net.WriteUInt(math.Clamp(math.floor(o.progress + EPSILON), 0, 1023), 10)
		net.WriteUInt(math.Clamp(o.goal, 0, 1023), 10)
		net.WriteBool(o.done)
	end
	net.Send(ply)
end

-- Left out when this match's settings make it impossible.
local function Possible(info)
	if info.id == "meth" then return GYB.Config.BuildingGive.meth > 0 and GYB.Config.DealerCount > 0 end
	return true
end

local function Assign(key)
	local pool = {}
	for _, info in ipairs(GYB.Config.Objectives) do
		if Possible(info) then pool[#pool + 1] = info end
	end
	local list = {}
	for _ = 1, GYB.Config.ObjectiveCount do
		if #pool == 0 then break end
		local info = table.remove(pool, math.random(#pool))
		list[#list + 1] = { id = info.id, text = info.text, goal = info.goal, progress = 0, done = false }
	end
	Objectives.ByKey[key] = list
	dirty[key] = true
end

local function Finish(ply, o)
	o.done = true
	o.progress = o.goal
	local reward = GYB.Config.ObjectiveReward
	GYB.Money.Add(ply, reward, "Objective")
	net.Start("GYB_ObjectiveDone")
	net.WriteString(o.text)
	net.WriteUInt(reward, 16)
	net.Send(ply)
	Send(ply)
	GYB.Log("%s completed an objective: %s", ply:Nick(), o.id)
end

-- Counts `amount` (may be negative or a fraction) towards `id`, if this player has it and it isn't done.
local function Progress(key, id, amount)
	if key == nil then return end
	for _, o in ipairs(Objectives.ByKey[key] or {}) do
		if o.id == id and not o.done then
			o.progress = math.Clamp(o.progress + amount, 0, o.goal)
			local ply = PlayerByKey(key)
			if IsValid(ply) and o.progress >= o.goal - EPSILON then
				Finish(ply, o)
			else
				dirty[key] = true
			end
		end
	end
end

-- Test command (gyb_objective): completes your n-th one. Returns its text, or nil.
function Objectives.Complete(ply, n)
	local list = Objectives.ByKey[GYB.Round.Key(ply)]
	local o = list and list[n]
	if not o or o.done then return nil end
	Finish(ply, o)
	return o.text
end

local function Living(ply)
	return ply:Alive() and ply:GetObserverMode() == OBS_MODE_NONE and GYB.Round.IsParticipant(ply)
end

-- "survive": alive for ObjectiveSurviveTime of the fight without dying.
local function CheckSurvivors()
	if GYB.Round.State ~= "ACTIVE" then return end
	local now, need = CurTime(), GYB.Round.GetTime("ObjectiveSurviveTime")
	for _, ply in ipairs(player.GetAll()) do
		local key = GYB.Round.Key(ply)
		if Living(ply) then
			aliveSince[key] = aliveSince[key] or now
			if now - aliveSince[key] >= need then Progress(key, "survive", 1) end
		else
			aliveSince[key] = nil
		end
	end
end

timer.Create("GYB_Objectives", SEND_EVERY, 0, function()
	if InMatch() then
		-- Anyone who is in the match without a list yet.
		for _, ply in ipairs(player.GetAll()) do
			if GYB.Round.IsParticipant(ply) and not Objectives.ByKey[GYB.Round.Key(ply)] then Assign(GYB.Round.Key(ply)) end
		end
	end
	CheckSurvivors()
	local send = dirty
	dirty = {}
	for key in pairs(send) do Send(PlayerByKey(key)) end
end)

-- Match flow --------------------------------------------------------------------------------------

hook.Add("GYB_MatchStarting", "GYB_Objectives", function()
	Objectives.ByKey = {}
	dirty, aliveSince = {}, {}
	for _, ply in ipairs(player.GetAll()) do
		if GYB.Round.IsParticipant(ply) then Assign(GYB.Round.Key(ply)) end
	end
end)

hook.Add("GYB_RoundStateChanged", "GYB_Objectives", function(old, new)
	aliveSince = {}  -- the fight's clock starts fresh
	if new == "ENDED" or new == "WAITING" then
		Objectives.ByKey = {}
		dirty = {}
		for _, ply in ipairs(player.GetAll()) do Send(ply) end
	end
end)

net.Receive("GYB_ObjectivesRequest", function(len, ply)
	if not IsValid(ply) or not ply:IsPlayer() then return end
	if CurTime() < (ply.GYB_NextObjectives or 0) then return end
	ply.GYB_NextObjectives = CurTime() + REQUEST_WAIT
	Send(ply)
end)

-- Counting ----------------------------------------------------------------------------------------

hook.Add("PlayerDeath", "GYB_Objectives", function(victim, inflictor, attacker)
	if not InMatch() or not GYB.Round.IsParticipant(victim) then return end
	local key = GYB.Round.Key(victim)
	aliveSince[key] = nil
	local killer = GYB.Stats.CreditKey(attacker, inflictor)  -- the same credit as the scoreboard
	if killer ~= key then Progress(killer, "kills", 1) end
end)

hook.Add("PlayerSilentDeath", "GYB_Objectives", function(victim) aliveSince[GYB.Round.Key(victim)] = nil end)

hook.Add("GYB_BossDamaged", "GYB_Objectives", function(boss, amount, attacker, inflictor)
	if not InMatch() then return end
	local key = GYB.Stats.CreditKey(attacker, inflictor)
	if key ~= boss.GYB_OwnerKey then Progress(key, "boss_damage", amount) end
end)

hook.Add("GYB_BossDestroyed", "GYB_Objectives", function(boss, attacker, inflictor)
	if not InMatch() then return end
	local key = GYB.Stats.CreditKey(attacker, inflictor, boss.GYB_LastAttacker)
	if key ~= boss.GYB_OwnerKey then Progress(key, "boss_kill", 1) end
end)

hook.Add("GYB_BuildingDestroyed", "GYB_Objectives", function(building, attacker, inflictor)
	if not InMatch() then return end
	local key = GYB.Stats.CreditKey(attacker, inflictor)
	if key ~= building.key then Progress(key, "building", 1) end
end)

hook.Add("GYB_MethSold", "GYB_Objectives", function(ply, count)
	Progress(GYB.Round.Key(ply), "meth", count)
end)

hook.Add("GYB_WoodPlaced", "GYB_Objectives", function(ply)
	Progress(GYB.Round.Key(ply), "wood", 1)
end)

hook.Add("GYB_WoodRemoved", "GYB_Objectives", function(ply)
	Progress(GYB.Round.Key(ply), "wood", -1)
end)
