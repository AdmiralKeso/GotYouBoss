-- First-prep items (sprint 3 step 2b): the item list, shared by server (rolls, use) and client (menu, reveal, strip).
-- Base-game items for now. Items are plain data registered with GYB.Items.Add, so a later Workshop pool (any SWEP,
-- scripted entity or NPC class) can add its own without code changes. Broken entries are skipped with a warning.
--
-- Installed Workshop weapons, entities and vehicles are added at runtime by sv_itempool.lua (sprint 5 step 2).
--
-- Fields:
--   id (unique), name, kind ("weapon" | "ammo" | "health" | "turret" | "npc" | "placeable" | "entity" | "vehicle"),
--   tier (1..4, see Tiers), on (dealt as a card; default true), source (default "Base game"),
--   workshop (true: found by the scan), locked (text: why it can't be switched on yet),
--   take (true: straight into your inventory; false: placed with the ghost), model (optional: ghost / icon;
--   without one the client shows the kind word and the placement check is a point check).
--   take items, at least one of:
--     class (weapon class, any SWEP) · ammo + ammoCount (ammo type and amount; for a weapon: what you get when you
--     already have it, default its own primary ammo) · newAmmo (a new weapon comes empty and gets exactly this much)
--     · ammo2 + ammo2Count (a second ammo type) · health / armor (added straight away)
--   place items: class (any entity or NPC class), keyvalues (optional). Every item is ONE thing (owner).

GYB.Items = GYB.Items or {}
local Items = GYB.Items

Items.Tiers = { "Common", "Rare", "Epic", "Legendary" }

local BaseItems = {
	-- Common
	{ id = "ammo_smg", name = "SMG ammo pack", kind = "ammo", tier = 1, take = true,
		model = "models/items/boxmrounds.mdl", ammo = "SMG1", ammoCount = 90, ammo2 = "SMG1_Grenade", ammo2Count = 2 },
	{ id = "smg", name = "SMG", kind = "weapon", tier = 1, take = true,
		model = "models/weapons/w_smg1.mdl", class = "weapon_smg1", ammo = "SMG1", ammoCount = 90 },
	{ id = "shotgun", name = "Shotgun", kind = "weapon", tier = 1, take = true,
		model = "models/weapons/w_shotgun.mdl", class = "weapon_shotgun", ammo = "Buckshot", ammoCount = 12 },
	{ id = "healthkit", name = "Health kit", kind = "health", tier = 1, take = true,
		model = "models/items/healthkit.mdl", health = 25 },
	{ id = "battery", name = "Suit battery", kind = "health", tier = 1, take = true,
		model = "models/items/battery.mdl", armor = 15 },
	{ id = "grenade", name = "Grenade", kind = "weapon", tier = 1, take = true,
		model = "models/weapons/w_grenade.mdl", class = "weapon_frag", ammo = "Grenade", ammoCount = 1, newAmmo = 1 },

	-- Rare
	{ id = "magnum", name = ".357 Magnum", kind = "weapon", tier = 2, take = true,
		model = "models/weapons/w_357.mdl", class = "weapon_357", ammo = "357", ammoCount = 12 },
	{ id = "crossbow", name = "Crossbow", kind = "weapon", tier = 2, take = true,
		model = "models/weapons/w_crossbow.mdl", class = "weapon_crossbow", ammo = "XBowBolt", ammoCount = 6 },
	{ id = "ar2", name = "Pulse rifle (AR2)", kind = "weapon", tier = 2, take = true,
		model = "models/weapons/w_irifle.mdl", class = "weapon_ar2", ammo = "AR2", ammoCount = 60 },
	{ id = "slam", name = "SLAM mine", kind = "weapon", tier = 2, take = true,
		model = "models/weapons/w_slam.mdl", class = "weapon_slam", ammo = "slam", ammoCount = 1, newAmmo = 1 },
	{ id = "health_charger", name = "Health charger", kind = "placeable", tier = 2, take = false,
		model = "models/props_combine/health_charger001.mdl", class = "item_healthcharger" },

	-- Epic
	{ id = "rpg", name = "RPG launcher", kind = "weapon", tier = 3, take = true,
		model = "models/weapons/w_rocket_launcher.mdl", class = "weapon_rpg", ammo = "RPG_Round", ammoCount = 3 },
	{ id = "turret", name = "Floor turret", kind = "turret", tier = 3, take = false,
		model = "models/combine_turrets/floor_turret.mdl", class = "npc_turret_floor" },
	{ id = "suit_charger", name = "Suit charger", kind = "placeable", tier = 3, take = false,
		model = "models/props_combine/suit_charger001.mdl", class = "item_suitcharger" },
	{ id = "ammo_crate", name = "Ammo crate (SMG)", kind = "placeable", tier = 3, take = false,
		model = "models/items/ammocrate_smg1.mdl", class = "item_ammo_crate", keyvalues = { AmmoType = "1" } },

	-- Legendary
	{ id = "rebel", name = "Rebel guard", kind = "npc", tier = 4, take = false,
		model = "models/humans/group03/male_07.mdl", class = "npc_citizen",
		guardCard = true },  -- an extra boss guard (sv_guards.lua): it takes orders and is gone for good when it dies
	{ id = "combine_turret", name = "Combine floor turret", kind = "turret", tier = 4, take = false,
		model = "models/combine_turrets/floor_turret.mdl", class = "npc_turret_floor" },
	{ id = "rpg_rockets", name = "RPG + 6 rockets", kind = "weapon", tier = 4, take = true,
		model = "models/weapons/w_rocket_launcher.mdl", class = "weapon_rpg", ammo = "RPG_Round", ammoCount = 6, newAmmo = 6 },
}

Items.List = {}
local byId, byTier = {}, {}

local KINDS = { weapon = true, ammo = true, health = true, turret = true, npc = true, placeable = true,
	entity = true, vehicle = true }

local function IsText(v)
	return isstring(v) and v ~= ""
end

local function IsAmount(v)
	return isnumber(v) and v > 0
end

-- Why an entry is broken, or nil if it's fine.
local function Problem(e)
	if not istable(e) then return "not a table" end
	if not IsText(e.id) then return "no id" end
	if byId[e.id] then return "id used twice" end
	if not IsText(e.name) then return "no name" end
	if not KINDS[e.kind] then return "unknown kind " .. tostring(e.kind) end
	if not (isnumber(e.tier) and Items.Tiers[e.tier]) then return "tier must be 1-4" end
	if not isbool(e.take) then return "take must be true or false" end
	if e.model ~= nil and not IsText(e.model) then return "model must be a path" end
	if e.class ~= nil and not IsText(e.class) then return "class must be a class name" end
	if e.ammo ~= nil and not (IsText(e.ammo) and IsAmount(e.ammoCount)) then return "ammo needs ammoCount above 0" end
	if e.ammo2 ~= nil and not (IsText(e.ammo2) and IsAmount(e.ammo2Count)) then return "ammo2 needs ammo2Count above 0" end
	for _, field in ipairs({ "newAmmo", "health", "armor" }) do
		if e[field] ~= nil and not IsAmount(e[field]) then return field .. " must be above 0" end
	end
	if e.take then
		if not (e.class or e.ammo or e.ammo2 or e.health or e.armor) then return "a take item needs class, ammo, health or armor" end
	else
		if not e.class then return "a place item needs a class" end
		if e.keyvalues ~= nil and not istable(e.keyvalues) then return "keyvalues must be a table" end
	end
	return nil
end

-- Register an item. Returns true, or false (and a log line) when the entry is broken.
function Items.Add(entry)
	if istable(entry) and entry.weapon and not entry.class then entry.class = entry.weapon end  -- older field name
	local problem = Problem(entry)
	if problem then
		GYB.Log("Warning: item %s skipped: %s", istable(entry) and tostring(entry.id) or "?", problem)
		return false
	end
	if entry.on == nil then entry.on = true end
	entry.source = entry.source or "Base game"
	entry.defaultTier = entry.defaultTier or entry.tier  -- the rarity every client knows for a base item
	table.insert(Items.List, entry)
	byId[entry.id] = entry
	byTier[entry.tier] = byTier[entry.tier] or {}
	table.insert(byTier[entry.tier], entry)
	return true
end

for _, entry in ipairs(BaseItems) do Items.Add(entry) end

function Items.Get(id)
	return byId[id]
end

-- All items of one tier (1..4), or an empty table.
function Items.OfTier(tier)
	return byTier[tier] or {}
end

-- Can be dealt as a card.
function Items.IsOn(item)
	return item.on == true and not item.locked
end

-- The items of one tier that can be dealt.
function Items.OnOfTier(tier)
	local list = {}
	for _, item in ipairs(Items.OfTier(tier)) do
		if Items.IsOn(item) then list[#list + 1] = item end
	end
	return list
end

local function Unlist(list, entry)
	for i = #(list or {}), 1, -1 do
		if list[i] == entry then table.remove(list, i) end
	end
end

function Items.Remove(id)
	local entry = byId[id]
	if not entry then return end
	byId[id] = nil
	Unlist(Items.List, entry)
	Unlist(byTier[entry.tier], entry)
end

function Items.SetTier(entry, tier)
	if entry.tier == tier or not Items.Tiers[tier] then return end
	Unlist(byTier[entry.tier], entry)
	entry.tier = tier
	byTier[tier] = byTier[tier] or {}
	table.insert(byTier[tier], entry)
end

-- Workshop items exist only on the server. The ones you are dealt are described to you (sv_items.lua, before the
-- list that contains them), so the cards show the right name and TAKE / PLACE. The full list comes with the menu.
if CLIENT then
	-- A base item you hold was given another rarity on the server.
	net.Receive("GYB_ItemTier", function()
		local entry = Items.Get(net.ReadString())
		local tier = net.ReadUInt(3)
		if entry then Items.SetTier(entry, tier) end
	end)

	net.Receive("GYB_ItemDef", function()
		local entry = {
			id = net.ReadString(), name = net.ReadString(), kind = net.ReadString(), tier = net.ReadUInt(3),
			take = net.ReadBool(), class = net.ReadString(), model = net.ReadString(),
			source = net.ReadString(), workshop = true,
		}
		if entry.model == "" then entry.model = nil end
		Items.Remove(entry.id)
		Items.Add(entry)
	end)
end
