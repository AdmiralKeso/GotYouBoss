-- Fight mode and build mode (sprint 7 step 4c), server side. Shared part: sh_mode.lua.
--
-- In the fight everyone starts, and respawns, in fight mode; B / the button switches. Build mode: the building tools
-- work (wood, buildings, items, removing, physgun on your own things), no weapons, still vulnerable. In prep everyone
-- can always build and the switch does nothing.
-- A prop moved with the physgun in the fight hurts nobody and nothing, also after release until it rests.
--
-- Contract:
--   client -> server  net "GYB_ToggleMode": nothing (rate-limited)
--   server -> player  net "GYB_ModeMsg":    String (why it didn't switch)
--   ply NW2Bool "GYB_BuildMode": may use the building tools now (prep: every participant who can build)

GYB.Mode = GYB.Mode or {}
local Mode = GYB.Mode

util.AddNetworkString("GYB_ToggleMode")
util.AddNetworkString("GYB_ModeMsg")

-- Technical, not gameplay.
local TOGGLE_WAIT = 0.4    -- seconds between two switches of one player
local CHECK = 0.2          -- seconds between checks of modes and moved props
local RELEASE_GRACE = 1    -- a released prop stays harmless at least this long
local REST_SPEED = 20      -- and until it is frozen or slower than this
local PHYSGUN = "weapon_physgun"

Mode.Moved = Mode.Moved or {}  -- entity -> { ply, held, released }

local function Say(ply, text)
	net.Start("GYB_ModeMsg")
	net.WriteString(text)
	net.Send(ply)
end

-- In the match, with a body and a standing boss.
local function CanPlay(ply)
	if not IsValid(ply) or not ply:Alive() or ply:GetObserverMode() ~= OBS_MODE_NONE then return false end
	return GYB.Round.IsParticipant(ply) and not GYB.Bosses.IsDestroyed(ply) and GYB.Bosses.Get(ply) ~= nil
end

-- Switched to build mode in the fight.
function Mode.IsBuilding(ply)
	return GYB.Round.State == "ACTIVE" and ply.GYB_BuildOn == true and CanPlay(ply)
end

local function Publish(ply)
	local can = (GYB.Round.State == "PREP" and CanPlay(ply)) or Mode.IsBuilding(ply)
	ply:SetNW2Bool("GYB_BuildMode", can == true)
end

local function Enter(ply)
	local active = ply:GetActiveWeapon()
	if IsValid(active) and active:GetClass() ~= PHYSGUN then ply.GYB_FightWeapon = active:GetClass() end
	ply.GYB_BuildOn = true
	Publish(ply)
	if not ply:HasWeapon(PHYSGUN) then ply:Give(PHYSGUN) end
	ply:SelectWeapon(PHYSGUN)
end

-- Back to fight mode: the physgun goes, the weapon you held comes back.
local function Leave(ply)
	ply.GYB_BuildOn = false
	Publish(ply)
	if not ply:Alive() or GYB.Round.State ~= "ACTIVE" then return end
	ply:StripWeapon(PHYSGUN)
	if ply.GYB_FightWeapon and ply:HasWeapon(ply.GYB_FightWeapon) then ply:SelectWeapon(ply.GYB_FightWeapon) end
end

net.Receive("GYB_ToggleMode", function(len, ply)
	if not IsValid(ply) or not ply:IsPlayer() then return end
	if CurTime() < (ply.GYB_NextToggle or 0) then return end
	ply.GYB_NextToggle = CurTime() + TOGGLE_WAIT
	if GYB.Round.State ~= "ACTIVE" then return end  -- prep: you can always build

	if ply.GYB_BuildOn then return Leave(ply) end
	if not ply:Alive() or ply:GetObserverMode() ~= OBS_MODE_NONE or not GYB.Round.IsParticipant(ply) then
		return Say(ply, "You can't switch right now")
	end
	if not CanPlay(ply) then return Say(ply, "Your boss is destroyed: no more building") end
	Enter(ply)
end)

-- Death, respawn and every new phase: fight mode.
local function Reset(ply)
	ply.GYB_BuildOn = false
	Publish(ply)
end
hook.Add("PlayerDeath", "GYB_Mode", Reset)
hook.Add("PlayerSilentDeath", "GYB_Mode", Reset)
hook.Add("PlayerSpawn", "GYB_Mode", function(ply)
	ply.GYB_BuildOn = false
	ply.GYB_FightWeapon = nil
	timer.Simple(0, function()
		if IsValid(ply) then Publish(ply) end
	end)
end)
hook.Add("GYB_RoundStateChanged", "GYB_Mode", function()
	if GYB.Round.State ~= "ACTIVE" then Mode.Moved = {} end
	for _, ply in ipairs(player.GetAll()) do Reset(ply) end
end)

-- Moved props -------------------------------------------------------------------------------------

-- sv_tools.lua: a player picked something of theirs up with the physgun.
function Mode.OnMoved(ply, ent)
	if GYB.Round.State ~= "ACTIVE" then return end
	Mode.Moved[ent] = { ply = ply, held = true }
end

hook.Add("PhysgunDrop", "GYB_Mode", function(ply, ent)
	local m = Mode.Moved[ent]
	if m then m.held, m.released = false, CurTime() end
end)

-- Is this damage done by something being moved (or just let go of)? Used through GYB.Items.FromOwn (players,
-- bosses, buildings) and the hook below (everything else).
function Mode.IsHarmless(attacker, inflictor)
	return (attacker ~= nil and Mode.Moved[attacker] ~= nil) or (inflictor ~= nil and Mode.Moved[inflictor] ~= nil)
end

hook.Add("EntityTakeDamage", "GYB_MovedHarmless", function(target, dmg)
	if not IsValid(target) or not (target:IsPlayer() or target:IsNPC() or target:IsNextBot()) then return end
	if Mode.IsHarmless(dmg:GetAttacker(), dmg:GetInflictor()) then return true end
end)

local function StillHeld(m)
	local ply = m.ply
	if not IsValid(ply) or not ply:Alive() or not ply:KeyDown(IN_ATTACK) then return false end
	local wep = ply:GetActiveWeapon()
	return IsValid(wep) and wep:GetClass() == PHYSGUN
end

local function Resting(ent)
	local phys = ent:GetPhysicsObject()
	if not IsValid(phys) then return true end
	return not phys:IsMotionEnabled() or phys:GetVelocity():Length() < REST_SPEED
end

timer.Create("GYB_ModeCheck", CHECK, 0, function()
	local now = CurTime()
	for ent, m in pairs(Mode.Moved) do
		if not IsValid(ent) then
			Mode.Moved[ent] = nil
		elseif m.held then
			if not StillHeld(m) then m.held, m.released = false, now end  -- let go without a drop event
		elseif now - m.released >= RELEASE_GRACE and Resting(ent) then
			Mode.Moved[ent] = nil
		end
	end

	for _, ply in ipairs(player.GetAll()) do
		if ply.GYB_BuildOn and not Mode.IsBuilding(ply) then
			Leave(ply)  -- the boss fell, or similar
		else
			if ply.GYB_BuildOn then
				local wep = ply:GetActiveWeapon()
				if not IsValid(wep) or wep:GetClass() ~= PHYSGUN then ply:SelectWeapon(PHYSGUN) end
			end
			Publish(ply)
		end
	end
end)
