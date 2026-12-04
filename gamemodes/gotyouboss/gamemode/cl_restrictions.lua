-- Client side of the Sandbox lock: Q (spawn menu) and C (context menu) don't open during a match.
-- Draws nothing: it tells the HUD through the "GYB_LockedNotice" hook, and the HUD shows the text.

local function IsLocked()
	if not GYB.Config.LockSandboxTools then return false end
	local state = GetGlobalString("GYB_State", "WAITING")
	return state == "PREP" or state == "ACTIVE"
end

local function BlockMenu()
	if not IsLocked() then return end
	hook.Run("GYB_LockedNotice", GYB.Config.LockedText)
	return false
end

-- While you can build (prep, or build mode in the fight), Q belongs to the build menu (cl_buildmenu.lua opens it).
-- The spawn menu stays shut, but without the locked notice. In fight mode the notice shows as before.
local function BlockSpawnMenu()
	if not IsLocked() then return end
	if GYB.Mode.CanBuild() then return false end
	return BlockMenu()
end

hook.Add("SpawnMenuOpen", "GYB_Lock", BlockSpawnMenu)
hook.Add("ContextMenuOpen", "GYB_Lock", BlockMenu)
