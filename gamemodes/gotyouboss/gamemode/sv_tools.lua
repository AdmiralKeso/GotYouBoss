-- Building tools in prep (sprint 3 step 3): what the physgun may touch during a match, and removing your own wood.
-- Handing the physgun out and taking it away: sv_restrictions.lua. Outside a match (WAITING, ENDED): normal Sandbox.
--
-- Physgun: prep, and build mode in the fight; only your own things (ent.GYB_Owner == your Round.Key: wood props, placed items).
-- Wood is placed frozen (owner); the physgun then works as in Sandbox on your own wood: holding it unfreezes it, it
-- stays loose where you let go unless you right click to freeze it. Reload doesn't unfreeze (R removes wood).
-- No toolgun in a match (owner). Contract:
--   client -> server  net "GYB_WoodRemove": Entity (your own wood; prep or build mode)

util.AddNetworkString("GYB_WoodRemove")

local function InMatch()
	return GYB.Restrictions.IsLocked()
end

-- Yours: something you placed. Never a player or a boss (they never carry GYB_Owner, but be sure).
local function Owns(ply, ent)
	if not IsValid(ent) or ent:IsPlayer() or ent:GetClass() == "npc_gyb_boss" then return false end
	return ent.GYB_Owner ~= nil and ent.GYB_Owner == GYB.Round.Key(ply)
end

-- Physgun -----------------------------------------------------------------------------------------

hook.Add("PhysgunPickup", "GYB_Tools", function(ply, ent)
	if not InMatch() then return end
	if not GYB.Restrictions.ToolsAllowed(ply) or not Owns(ply, ent) then return false end
	if ent.GYB_Building then return false end  -- buildings never move (sv_buildings.lua)
	GYB.Mode.OnMoved(ply, ent)  -- in the fight: harmless while moved
	-- Yours: Sandbox's own rules decide the rest.
end)

-- Right click freezes your own wood, as in Sandbox. Nothing else gets frozen in a match.
hook.Add("OnPhysgunFreeze", "GYB_Tools", function(weapon, physobj, ent, ply)
	if not InMatch() then return end
	if not GYB.Restrictions.ToolsAllowed(ply) or not Owns(ply, ent) or ent.GYB_WoodHP == nil then return false end
end)

-- Reload never unfreezes: R removes your own wood (cl_buildghost.lua).
hook.Add("OnPhysgunReload", "GYB_Tools", function(weapon, ply)
	if InMatch() then return false end
end)

-- Toolgun -----------------------------------------------------------------------------------------

-- Not handed out in a match; should one exist anyway, it does nothing.
hook.Add("CanTool", "GYB_Tools", function()
	if InMatch() then return false end
end)

-- Removing your own wood ---------------------------------------------------------------------------

-- Prep or build mode, alive, your boss standing; the wood is yours, from this match, inside your grid box or near your boss.
-- Items (turrets and so on) aren't wood and can't be removed this way. The slot comes back through
-- sv_build.lua's EntityRemoved count.
net.Receive("GYB_WoodRemove", function(len, ply)
	if not IsValid(ply) or not ply:IsPlayer() then return end
	if not GYB.Build.WithinRate(ply) then return end  -- shared with placing

	local ent = net.ReadEntity()
	local boss = GYB.Build.BuilderBoss(ply)
	if not boss or not IsValid(ent) then return end
	if ent.GYB_WoodHP == nil or ent.GYB_BuildMatch ~= GYB.Round.MatchStartedAt or not Owns(ply, ent) then return end
	local pos = ent:GetPos()
	if not GYB.Build.InBox(ply, pos) and pos:Distance(boss:GetPos()) > GYB.Config.BuildRadius then return end

	if ent.GYB_Removing then return end  -- asked twice before it was gone
	ent.GYB_Removing = true
	hook.Run("GYB_WoodRemoved", ply)  -- sv_objectives.lua
	ent:Remove()
end)
