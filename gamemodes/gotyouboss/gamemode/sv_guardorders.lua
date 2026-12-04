-- Talking to your guards (sprint 8 step 1), server side: the talk, the orders and the voices. The menu, area picker
-- and speech text: cl_guards.lua. What a guard does with its order: sv_guards.lua.
--
-- E on your own living guard (prep or fight; you alive) starts a talk: it stops, faces you and greets you. The talk
-- ends with an order or "nevermind", when you walk away or die, when the guard dies, or when the match ends.
--
-- Contract:
--   guard NW2Bool "GYB_Guard", NW2Entity "GYB_Owner", NW2String "GYB_GuardOrder" ("boss" | "follow" | "area")
--   server -> player  net "GYB_GuardTalk":    Entity guard (open the menu)
--   server -> player  net "GYB_GuardTalkEnd": nothing
--   server -> player  net "GYB_GuardSay":     Entity guard, String text (replies and refusals)
--   client -> server  net "GYB_GuardOrder":   Entity guard, UInt(2) 0 nevermind · 1 follow · 2 area · 3 boss,
--                     then Vector pos only for 2

util.AddNetworkString("GYB_GuardTalk")
util.AddNetworkString("GYB_GuardTalkEnd")
util.AddNetworkString("GYB_GuardSay")
util.AddNetworkString("GYB_GuardOrder")

local ORDER_NEVERMIND, ORDER_FOLLOW, ORDER_AREA, ORDER_BOSS = 0, 1, 2, 3

-- Technical, not gameplay.
local USE_RANGE = 100      -- how far E reaches (from your eyes)
local TALK_WAIT = 0.5      -- seconds between two talks of one player
local ORDER_WAIT = 0.25    -- seconds between two orders
local CHECK = 0.3          -- seconds between "still talking?" checks (the guard also turns to you)
local NAV_SNAP = 100       -- a chosen spot must be this close to somewhere walkable

-- HL2 citizen lines, said by the guard's own gender.
local VOICES = {
	greet = { "hi01", "hi02" },
	follow = { "leadon01", "leadtheway01", "readywhenyouare01" },
	area = { "illstayhere01", "holddownspot01" },
	boss = { "ok01", "ok02" },
}

local function Speak(ply, guard, text, voice)
	if voice then
		local list = VOICES[voice]
		local gender = string.find(string.lower(guard:GetModel() or ""), "female", 1, true) and "female01" or "male01"
		guard:EmitSound("vo/npc/" .. gender .. "/" .. list[math.random(#list)] .. ".wav")
	end
	net.Start("GYB_GuardSay")
	net.WriteEntity(guard)
	net.WriteString(text)
	net.Send(ply)
end

local function InMatch()
	local state = GYB.Round.State
	return state == "PREP" or state == "ACTIVE"
end

local function CanTalk(ply, guard)
	if not InMatch() or not IsValid(ply) or not ply:Alive() or ply:GetObserverMode() ~= OBS_MODE_NONE then return false end
	if not GYB.Round.IsParticipant(ply) then return false end
	if not IsValid(guard) or not guard.GYB_Guard or guard:Health() <= 0 then return false end
	return guard.GYB_Owner == GYB.Round.Key(ply)
end

local function Near(ply, guard)
	return ply:GetPos():Distance(guard:GetPos()) <= GYB.Config.GuardTalkRange
end

-- Stands still and looks at who it talks to (not while it has an enemy: defending comes first).
local function Attend(guard, ply)
	if IsValid(guard:GetEnemy()) then return end
	guard:StopMoving()
	guard:SetTarget(ply)
	guard:SetSchedule(SCHED_TARGET_FACE)
	guard:SetIdealYawAndUpdate((ply:GetPos() - guard:GetPos()):Angle().y)
end

local function EndTalk(ply)
	if not IsValid(ply) or not ply.GYB_Talk then return end
	local guard = ply.GYB_Talk
	ply.GYB_Talk = nil
	if IsValid(guard) then
		guard.GYB_TalkingTo = nil
		guard.GYB_NextRoam = 0  -- carries on with its order right away
	end
	net.Start("GYB_GuardTalkEnd")
	net.Send(ply)
end

local function StartTalk(ply, guard)
	EndTalk(ply)
	ply.GYB_Talk = guard
	guard.GYB_TalkingTo = ply
	Attend(guard, ply)
	net.Start("GYB_GuardTalk")
	net.WriteEntity(guard)
	net.Send(ply)
	Speak(ply, guard, "How you doing?", "greet")
end

hook.Add("KeyPress", "GYB_GuardTalk", function(ply, key)
	if key ~= IN_USE then return end
	local eye = ply:EyePos()
	local tr = util.TraceLine({ start = eye, endpos = eye + ply:GetAimVector() * USE_RANGE, filter = ply })
	local guard = tr.Entity
	if not CanTalk(ply, guard) or ply.GYB_Talk == guard then return end
	if CurTime() < (ply.GYB_NextTalk or 0) then return end
	ply.GYB_NextTalk = CurTime() + TALK_WAIT
	StartTalk(ply, guard)
end)

-- The citizen's own reaction to E (chatter, following, handing things out) never happens for guards.
hook.Add("PlayerUse", "GYB_GuardTalk", function(ply, ent)
	if IsValid(ent) and ent.GYB_Guard then return false end
end)

-- A chosen spot, moved onto walkable ground. Nil if nobody can walk there.
local function WalkableSpot(pos)
	if navmesh.IsLoaded() then
		local area = navmesh.GetNearestNavArea(pos, false, NAV_SNAP, false, true)
		local p = area and area:GetClosestPointOnArea(pos)
		if p and p:Distance(pos) <= NAV_SNAP then return p end
		return nil
	end
	local floor = util.TraceLine({ start = pos + Vector(0, 0, 32), endpos = pos - Vector(0, 0, NAV_SNAP), mask = MASK_NPCSOLID })
	if floor.Hit and not floor.StartSolid and floor.HitNormal.z > 0.7 then return floor.HitPos end
	return nil
end

net.Receive("GYB_GuardOrder", function(len, ply)
	if not IsValid(ply) or not ply:IsPlayer() then return end
	if CurTime() < (ply.GYB_NextOrder or 0) then return end
	ply.GYB_NextOrder = CurTime() + ORDER_WAIT

	local guard = net.ReadEntity()
	local order = net.ReadUInt(2)
	local pos
	if order == ORDER_AREA then
		pos = net.ReadVector()
		if not GYB.Build.IsFiniteVector(pos) then return end
	end
	if not CanTalk(ply, guard) then return EndTalk(ply) end
	if ply.GYB_Talk ~= guard or not Near(ply, guard) then
		Speak(ply, guard, "Come over here and tell me.")
		return EndTalk(ply)
	end

	if order == ORDER_FOLLOW then
		GYB.Guards.SetOrder(guard, "follow")
		Speak(ply, guard, "Right behind you.", "follow")
	elseif order == ORDER_AREA then
		local spot = WalkableSpot(pos)
		if spot then
			GYB.Guards.SetOrder(guard, "area", spot)
			Speak(ply, guard, "I'll hold it.", "area")
		else
			Speak(ply, guard, "I can't get there.")
		end
	elseif order == ORDER_BOSS then
		if GYB.Bosses.IsDestroyed(ply) then
			Speak(ply, guard, "Our boss is gone.")
		else
			GYB.Guards.SetOrder(guard, "boss")
			Speak(ply, guard, "Back to the boss.", "boss")
		end
	elseif order ~= ORDER_NEVERMIND then
		return
	end
	EndTalk(ply)
end)

timer.Create("GYB_GuardTalkCheck", CHECK, 0, function()
	for _, ply in ipairs(player.GetAll()) do
		local guard = ply.GYB_Talk
		if guard then
			if CanTalk(ply, guard) and Near(ply, guard) then
				Attend(guard, ply)
			else
				EndTalk(ply)
			end
		end
	end
end)

hook.Add("PlayerDeath", "GYB_GuardTalk", function(victim) EndTalk(victim) end)
hook.Add("PlayerSilentDeath", "GYB_GuardTalk", function(victim) EndTalk(victim) end)
hook.Add("GYB_RoundStateChanged", "GYB_GuardTalk", function(old, new)
	if new ~= "ENDED" and new ~= "WAITING" and new ~= "PREP" then return end
	for _, ply in ipairs(player.GetAll()) do EndTalk(ply) end
end)
