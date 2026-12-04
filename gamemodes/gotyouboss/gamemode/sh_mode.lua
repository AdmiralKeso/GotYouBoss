-- Fight mode and build mode (sprint 7 step 4c), shared. Server rules: sv_mode.lua. The button: cl_mode.lua.
--
-- Prep: everyone who can build always may. Fight: only in build mode (no weapons then, the physgun excepted).

local PHYSGUN = "weapon_physgun"

-- May this player use the building tools now? The server keeps the NW2Bool "GYB_BuildMode" (in the match, boss
-- standing, and in the fight: switched to build mode); the rest is checked here as both sides know it.
function GYB.CanBuild(ply)
	if not IsValid(ply) or not ply:Alive() or ply:GetObserverMode() ~= OBS_MODE_NONE then return false end
	local state = GetGlobalString("GYB_State", "")
	if state ~= "PREP" and state ~= "ACTIVE" then return false end
	return ply:GetNW2Bool("GYB_BuildMode", false)
end

-- In build mode during the fight: no weapon but the physgun.
local function Unarmed(ply)
	return GetGlobalString("GYB_State", "") == "ACTIVE" and ply:GetNW2Bool("GYB_BuildMode", false)
end

hook.Add("PlayerSwitchWeapon", "GYB_BuildMode", function(ply, old, new)
	if Unarmed(ply) and IsValid(new) and new:GetClass() ~= PHYSGUN then return true end
end)

hook.Add("StartCommand", "GYB_BuildMode", function(ply, cmd)
	if not Unarmed(ply) then return end
	local wep = ply:GetActiveWeapon()
	if IsValid(wep) and wep:GetClass() ~= PHYSGUN then
		cmd:RemoveKey(IN_ATTACK)
		cmd:RemoveKey(IN_ATTACK2)
	end
end)
