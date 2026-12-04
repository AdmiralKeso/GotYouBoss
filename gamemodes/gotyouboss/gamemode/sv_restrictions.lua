-- Loadout, infinite spare ammo, keeping your inventory on death, and the Sandbox locks.
-- "Match" = PREP or ACTIVE. In WAITING (and ENDED) everything works like normal Sandbox.
-- Physgun: in prep, and in the fight in build mode (sv_mode.lua); what it may touch: sv_tools.lua.
-- There is no toolgun in a match (owner).

GYB.Restrictions = GYB.Restrictions or {}
local Restrictions = GYB.Restrictions

-- Saved inventories: Round.Key(ply) -> { weapons = { {class, clip1, clip2} }, ammo = { [ammoID] = count }, active = class }
Restrictions.Saved = Restrictions.Saved or {}

-- Technical, not gameplay: what "infinite" spare ammo is topped up to, and how often.
local INFINITE_AMMO_LEVEL = 150
local INFINITE_AMMO_INTERVAL = 0.5

-- Building tools, never kept in a saved inventory. PREP_TOOLS are handed out in every prep and taken away in the
-- fight; the other locked ones are never allowed in a match.
local LOCKED_WEAPONS = {
	weapon_physgun = true,
	gmod_tool = true,
}
local PREP_TOOLS = {
	weapon_physgun = true,
}

function Restrictions.IsMatch()
	local state = GYB.Round.State
	return state == "PREP" or state == "ACTIVE"
end

function Restrictions.IsLocked()
	return GYB.Config.LockSandboxTools and Restrictions.IsMatch()
end

-- The physgun: in prep, and in the fight in build mode (sv_tools.lua decides what it may touch).
function Restrictions.ToolsAllowed(ply)
	if GYB.Round.State == "PREP" then return true end
	return IsValid(ply) and GYB.Mode.IsBuilding(ply)
end

-- Match start (first prep only, before everyone respawns): forget old inventories, so everyone gets the loadout.
-- Later preps keep them.
hook.Add("GYB_MatchStarting", "GYB_Restrictions", function()
	Restrictions.Saved = {}
end)

local function IsPlayingParticipant(ply)
	return IsValid(ply) and Restrictions.IsMatch() and GYB.Round.IsParticipant(ply)
end

-- Loadout ----------------------------------------------------------------------------------------

local function GiveLoadout(ply)
	for _, class in ipairs(GYB.Config.Loadout) do
		ply:Give(class)
	end
end

-- Prep: a living participant always has the physgun.
local function GiveTools(ply)
	if not IsValid(ply) or not ply:Alive() or not GYB.Round.IsParticipant(ply) then return end
	for class in pairs(PREP_TOOLS) do
		if not ply:HasWeapon(class) then ply:Give(class) end
	end
end

local function GiveSaved(ply, saved)
	for _, w in ipairs(saved.weapons) do
		local wep = ply:Give(w.class, true) -- true: no default ammo, we set it ourselves
		if IsValid(wep) then
			wep:SetClip1(w.clip1)
			wep:SetClip2(w.clip2)
		end
	end
	for ammoID, count in pairs(saved.ammo) do
		ply:SetAmmo(count, ammoID)
	end
	if saved.active and ply:HasWeapon(saved.active) then ply:SelectWeapon(saved.active) end
end

-- During a match Sandbox's own loadout is skipped: start of the match = the loadout, after a death = what you had.
hook.Add("PlayerLoadout", "GYB_Loadout", function(ply)
	if not IsPlayingParticipant(ply) then return end

	ply:StripWeapons()
	ply:StripAmmo()

	local key = GYB.Round.Key(ply)
	local saved = Restrictions.Saved[key]
	if saved then
		Restrictions.Saved[key] = nil
		GiveSaved(ply, saved)
	else
		GiveLoadout(ply)
	end
	if Restrictions.ToolsAllowed(ply) then GiveTools(ply) end  -- respawning in prep
	return true
end)

-- Every prep (the first one too, and the later ones after a fight): hand out the tools straight away.
hook.Add("GYB_RoundStateChanged", "GYB_Tools", function(old, new)
	if new ~= "PREP" then return end
	for _, ply in ipairs(player.GetAll()) do GiveTools(ply) end
end)

-- Keep inventory on death ------------------------------------------------------------------------

local function SaveInventory(ply)
	if not IsPlayingParticipant(ply) then return end

	local saved = { weapons = {}, ammo = {} }
	for _, wep in ipairs(ply:GetWeapons()) do
		if IsValid(wep) and not LOCKED_WEAPONS[wep:GetClass()] then
			saved.weapons[#saved.weapons + 1] = { class = wep:GetClass(), clip1 = wep:Clip1(), clip2 = wep:Clip2() }
		end
	end
	for ammoID, count in pairs(ply:GetAmmo()) do
		saved.ammo[ammoID] = count
	end
	local active = ply:GetActiveWeapon()
	if IsValid(active) then saved.active = active:GetClass() end
	if saved.active and LOCKED_WEAPONS[saved.active] then saved.active = ply.GYB_FightWeapon end  -- died in build mode

	Restrictions.Saved[GYB.Round.Key(ply)] = saved
end

-- DoPlayerDeath runs before PlayerDeath, while the weapons are surely still in the player's hands.
hook.Add("DoPlayerDeath", "GYB_SaveInventory", function(ply) SaveInventory(ply) end)
-- KillSilent skips the death hooks above.
hook.Add("PlayerSilentDeath", "GYB_SaveInventorySilent", function(ply) SaveInventory(ply) end)

-- Infinite spare ammo + the physgun (given in prep, removed in the fight); no toolgun ------------------------------

local function Enforce()
	if not Restrictions.IsMatch() then return end
	local locked = Restrictions.IsLocked()
	for _, ply in ipairs(player.GetAll()) do
		if IsValid(ply) and ply:Alive() then
			if GYB.Round.IsParticipant(ply) then
				for ammoType, on in pairs(GYB.Config.InfiniteAmmo) do
					if on and ply:GetAmmoCount(ammoType) < INFINITE_AMMO_LEVEL then
						ply:SetAmmo(INFINITE_AMMO_LEVEL, ammoType)
					end
				end
			end
			if locked then
				local tools = Restrictions.ToolsAllowed(ply)
				if tools then GiveTools(ply) end  -- catches anything the hooks above missed
				for class in pairs(LOCKED_WEAPONS) do
					if not (tools and PREP_TOOLS[class]) and ply:HasWeapon(class) then ply:StripWeapon(class) end
				end
			end
		end
	end
end
timer.Create("GYB_Enforce", INFINITE_AMMO_INTERVAL, 0, Enforce)

-- Sandbox locks (everyone, admins included) --------------------------------------------------------

local function BlockWhenLocked()
	if Restrictions.IsLocked() then return false end
end

for _, name in ipairs({
	"PlayerSpawnProp", "PlayerSpawnSENT", "PlayerSpawnNPC", "PlayerSpawnVehicle", "PlayerSpawnEffect",
	"PlayerSpawnRagdoll", "PlayerSpawnSWEP", "PlayerSpawnObject", "PlayerGiveSWEP", "CanProperty",
	-- PhysgunPickup and CanTool: sv_tools.lua (own things only, prep only)
}) do
	hook.Add(name, "GYB_Lock", BlockWhenLocked)
end

-- Noclip: you may only turn it off.
hook.Add("PlayerNoClip", "GYB_Lock", function(ply, desired)
	if not Restrictions.IsLocked() then return end
	return not desired
end)

-- Picking up normal weapons is fine; the physgun only in prep, the toolgun never (Give goes through this hook too).
hook.Add("PlayerCanPickupWeapon", "GYB_Lock", function(ply, wep)
	if not Restrictions.IsLocked() or not IsValid(wep) then return end
	local class = wep:GetClass()
	if LOCKED_WEAPONS[class] and not (Restrictions.ToolsAllowed(ply) and PREP_TOOLS[class]) then return false end
end)
