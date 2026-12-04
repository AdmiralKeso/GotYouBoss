-- Workshop item pool (sprint 5 step 2, AGENTS.md §4.2), server side: after the map loads, installed weapons,
-- entities and vehicles are added to the item list (sh_items.lua), switched OFF. Your on/off and rarity choices
-- (base items too) are saved in data/gotyouboss/pool.json. A broken addon must never break the game: everything
-- that reads addon data runs through pcall, and a skipped class is listed with its reason.
--
-- For the item menu (step 3): GYB.Items.List entries have id, name, kind, tier, on, source, class, model (may be
-- nil), workshop, locked; GYB.Pool.Skipped = { { class, addon, reason }, ... }; changes go through GYB.Pool.Set.

-- Item menu (sprint 5 step 3; the panel is cl_itemmenu.lua). Contract:
--   client -> server  net "GYB_MenuRequest": nothing (anyone, about once per 2 s)
--   server -> asker   net "GYB_MenuData":    UInt(8) part, UInt(8) totalParts, UInt(16) byteLen, Data
--                     (all parts joined = util.Compress of the JSON { admin, items, skipped, props })
--   client -> server  net "GYB_MenuSet":     UInt(10) count, per entry: String id, UInt(2) 0 keep / 1 on / 2 off,
--                     UInt(3) tier (0 keep, 1-4). Admins only.
--   server -> all     net "GYB_MenuChanged": UInt(10) count, per entry: String id, Bool on, UInt(3) tier
--   server -> asker   net "GYB_MenuResult":  Bool ok, String message

GYB.Pool = GYB.Pool or {}
local Pool = GYB.Pool
local Items = GYB.Items

local SAVE_DIR = "gotyouboss"
local SAVE_FILE = SAVE_DIR .. "/pool.json"
local BROKEN_FILE = SAVE_DIR .. "/pool_broken.txt"  -- a copy of a settings file that couldn't be read
local VEHICLE_LOCK = "vehicles can be switched on after sprint 5 step 5"
local UNKNOWN_SOURCE = "Garry's Mod / unknown"
local MAX_NAME = 80
local REQUEST_WAIT = 2     -- seconds between two list requests of one player
local CHUNK = 32000        -- bytes per GYB_MenuData message (a net message holds 64 KB)
local COUNT_BITS = 10      -- entries in GYB_MenuSet / GYB_MenuChanged (up to 1023)

util.AddNetworkString("GYB_MenuRequest")
util.AddNetworkString("GYB_MenuData")
util.AddNetworkString("GYB_MenuSet")
util.AddNetworkString("GYB_MenuChanged")
util.AddNetworkString("GYB_MenuResult")

Pool.Skipped = Pool.Skipped or {}
Pool.Saved = Pool.Saved or {}  -- id -> { on = bool, tier = 1..4 }; also ids whose addon is missing right now

-- Saved choices ------------------------------------------------------------------------------------

local function Load()
	Pool.Saved = {}
	if not file.Exists(SAVE_FILE, "DATA") then return end
	local text = file.Read(SAVE_FILE, "DATA") or ""
	local ok, data = pcall(util.JSONToTable, text, false, true)
	if ok and istable(data) then
		for id, s in pairs(data) do
			if isstring(id) and istable(s) then Pool.Saved[id] = s end
		end
	else
		file.Write(BROKEN_FILE, text)
		GYB.Log("Warning: data/%s can't be read; copied to data/%s, using the defaults", SAVE_FILE, BROKEN_FILE)
	end
end

local function Save()
	file.CreateDir(SAVE_DIR)
	file.Write(SAVE_FILE, util.TableToJSON(Pool.Saved, true))
end

local function Apply(item)
	local s = Pool.Saved[item.id]
	if not s then return end
	if isbool(s.on) then item.on = s.on end
	if isnumber(s.tier) then Items.SetTier(item, s.tier) end
end

-- Applies a change and remembers it; the caller saves and tells the clients.
local function Change(item, on, tier)
	if on ~= nil then item.on = on end
	if tier ~= nil then Items.SetTier(item, tier) end
	Pool.Saved[item.id] = { on = item.on, tier = item.tier }
end

-- Every open menu gets the current state of these items.
local function Broadcast(changed)
	if #changed == 0 then return end
	net.Start("GYB_MenuChanged")
	net.WriteUInt(#changed, COUNT_BITS)
	for _, item in ipairs(changed) do
		net.WriteString(item.id)
		net.WriteBool(item.on == true)
		net.WriteUInt(item.tier, 3)
	end
	net.Broadcast()
end

-- Change one item: on (true / false / nil = keep), tier (1..4 / nil = keep). Returns true, or false and why.
function Pool.Set(id, on, tier)
	local item = Items.Get(id)
	if not item then return false, string.format("There is no item \"%s\". gyb_pool lists them.", tostring(id)) end
	if on == true and item.locked then return false, string.format("%s: %s.", item.id, item.locked) end
	Change(item, on, tier)
	Save()
	Broadcast({ item })
	return true
end

-- Items whose id, name, class, kind or source contains `search`; base game first, then by source, kind, name.
function Pool.Find(search)
	search = string.lower(search or "")
	local found = {}
	for _, item in ipairs(Items.List) do
		local text = string.lower(table.concat({ item.id, item.name, item.class or "", item.kind, item.source }, "\n"))
		if search == "" or string.find(text, search, 1, true) then found[#found + 1] = item end
	end
	table.sort(found, function(a, b)
		if (a.workshop == true) ~= (b.workshop == true) then return not a.workshop end
		if a.source ~= b.source then return a.source < b.source end
		if a.kind ~= b.kind then return a.kind < b.kind end
		if a.name ~= b.name then return a.name < b.name end
		return a.id < b.id
	end)
	return found
end

-- Which addon a class comes from ---------------------------------------------------------------------

local function Addons()
	local ok, list = pcall(engine.GetAddons)
	local mounted = {}
	for _, a in ipairs(ok and list or {}) do
		if a.mounted and isstring(a.title) and a.title ~= "" then mounted[#mounted + 1] = a.title end
	end
	return mounted
end

-- Lua class name -> addon title, from each mounted addon's lua/weapons and lua/entities.
local function ClassSources(addons)
	local map = {}
	for _, title in ipairs(addons) do
		pcall(function()
			for _, dir in ipairs({ "lua/weapons/", "lua/entities/" }) do
				local files, folders = file.Find(dir .. "*", title)
				for _, name in ipairs(files or {}) do map[string.lower(string.StripExtension(name))] = title end
				for _, name in ipairs(folders or {}) do map[string.lower(name)] = title end
			end
		end)
	end
	return map
end

local function ModelSource(addons, model)
	if not model then return nil end
	for _, title in ipairs(addons) do
		local ok, there = pcall(file.Exists, model, title)
		if ok and there then return title end
	end
	return nil
end

-- Reading one list entry ----------------------------------------------------------------------------

local function Text(v)
	if isstring(v) and v ~= "" then return v end
	return nil
end

local function ModelPath(v)
	local path = Text(v)
	if path and string.EndsWith(string.lower(path), ".mdl") then return path end
	return nil
end

local function Name(raw, fallback)
	local name = Text(raw) or fallback
	if string.sub(name, 1, 1) == "#" then
		name = fallback  -- a translation key: the server has no translations
	end
	return string.sub(name, 1, MAX_NAME)
end

local function MakeId(prefix, key)
	return prefix .. string.gsub(string.lower(key), "[^%w_%-%.]", "_")
end

-- An engine (C++) class resolves if it can be created.
local function EngineClass(class)
	local ent = ents.Create(class)
	if not IsValid(ent) then return false end
	ent:Remove()
	return true
end

local function IsOurs(class)
	local lower = string.lower(class)
	return string.find(lower, "gyb", 1, true) ~= nil
end

-- Each reader returns an item (without id/source), or nil plus a reason, or nil (silently left out).
local function ReadWeapon(class, data)
	if data.Spawnable == false then return nil, "not spawnable" end
	if data.AdminOnly then return nil, "admin only" end
	local stored = weapons.GetStored(class)
	local model
	if stored then
		local full = weapons.Get(class)  -- with its base: errors here if the weapon is broken
		if not full then return nil, "weapon can't be built" end
		if full.AdminOnly then return nil, "admin only" end
		model = ModelPath(full.WorldModel)
	elseif not EngineClass(class) then
		return nil, "class doesn't exist"
	end
	return { name = Name(data.PrintName, class), kind = "weapon", take = true, class = class, model = model }
end

local function ReadEntity(class, data)
	if data.Spawnable == false then return nil, "not spawnable" end
	if data.AdminOnly then return nil, "admin only" end
	local model
	if scripted_ents.GetStored(class) then
		local full = scripted_ents.Get(class)
		if not full then return nil, "entity can't be built" end
		if full.AdminOnly then return nil, "admin only" end
		model = ModelPath(full.Model)
	elseif not EngineClass(class) then
		return nil, "class doesn't exist"
	end
	local keyvalues = istable(data.KeyValues) and table.Copy(data.KeyValues) or nil
	return { name = Name(data.PrintName, class), kind = "entity", take = false, class = class, model = model,
		keyvalues = keyvalues }
end

local function ReadVehicle(key, data)
	if data.Spawnable == false then return nil, "not spawnable" end
	if data.AdminOnly then return nil, "admin only" end
	local class = Text(data.Class)
	if not class then return nil, "no class" end
	if not scripted_ents.GetStored(class) and not EngineClass(class) then return nil, "class doesn't exist" end
	local model = ModelPath(data.Model)
	if model and not util.IsValidModel(model) then return nil, "model missing" end
	return { name = Name(data.Name, key), kind = "vehicle", take = false, class = class, model = model,
		keyvalues = istable(data.KeyValues) and table.Copy(data.KeyValues) or nil, vehicle = key, locked = VEHICLE_LOCK }
end

-- Building the pool ----------------------------------------------------------------------------------

local SCANS = {
	{ list = "Weapon", prefix = "ws_", read = ReadWeapon, byClass = true },
	{ list = "SpawnableEntities", prefix = "ws_", read = ReadEntity, byClass = true },
	{ list = "Vehicles", prefix = "ws_veh_", read = ReadVehicle },
}

-- (Re)builds the Workshop part of the item list and applies the saved choices. Returns found, skipped.
function Pool.Build()
	Load()
	local old = {}
	for _, item in ipairs(Items.List) do
		if item.workshop then old[#old + 1] = item.id end
	end
	for _, id in ipairs(old) do Items.Remove(id) end
	Pool.Skipped = {}

	local baseClasses = {}
	for _, item in ipairs(Items.List) do
		if item.class then baseClasses[string.lower(item.class)] = true end
	end

	local addons = Addons()
	local sources = ClassSources(addons)
	local found = 0

	for _, scan in ipairs(SCANS) do
		local ok, entries = pcall(list.Get, scan.list)
		if not ok or not istable(entries) then
			GYB.Log("Warning: item pool: list %s can't be read", scan.list)
			entries = {}
		end
		local keys = {}
		for key in pairs(entries) do
			if isstring(key) and key ~= "" then keys[#keys + 1] = key end
		end
		table.sort(keys)

		for _, key in ipairs(keys) do
			local data = entries[key]
			local class = key
			if scan.byClass and istable(data) then class = Text(data.ClassName) or key end
			local lower = string.lower(class)
			local leftOut = scan.byClass and (baseClasses[lower] or GYB.Config.PoolBlacklist[lower] or IsOurs(class))
			if not leftOut then
				local source = sources[lower]
				local good, item, reason = pcall(function()
					if not istable(data) then return nil, "broken list entry" end
					return scan.read(class, data)
				end)
				if not good then item, reason = nil, "error: " .. tostring(item) end
				if item then
					item.id = MakeId(scan.prefix, class)
					if item.vehicle then source = sources[string.lower(item.class)] or ModelSource(addons, item.model) end
					item.source = source or UNKNOWN_SOURCE
					item.tier = GYB.Config.PoolNewTier
					item.on = false
					item.workshop = true
					if Items.Get(item.id) then
						reason = "id used twice"
					elseif Items.Add(item) then
						Apply(item)
						found = found + 1
					else
						reason = "invalid entry"
					end
				end
				if reason then
					Pool.Skipped[#Pool.Skipped + 1] = { class = class, addon = source or UNKNOWN_SOURCE, reason = reason }
				end
			end
		end
	end

	for _, item in ipairs(Items.List) do
		if not item.workshop then Apply(item) end
	end

	GYB.Log("Item pool: %d Workshop item(s) found, %d skipped", found, #Pool.Skipped)
	for _, s in ipairs(Pool.Skipped) do
		GYB.Log("Item pool: skipped %s (%s): %s", s.class, s.addon, s.reason)
	end
	return found, #Pool.Skipped
end

-- A tick after InitPostEntity, so addons that fill their lists in that hook are included.
hook.Add("InitPostEntity", "GYB_ItemPool", function()
	timer.Simple(0, function() Pool.Build() end)
end)

-- Item menu -----------------------------------------------------------------------------------------

local function MenuData(ply)
	local items = {}
	for _, item in ipairs(Pool.Find("")) do
		items[#items + 1] = {
			id = item.id, name = item.name, kind = item.kind, tier = item.tier, on = item.on == true,
			source = item.source, class = item.class, model = item.model, workshop = item.workshop == true,
			locked = item.locked,
		}
	end
	local props = {}
	for _, prop in ipairs(GYB.Config.BuildProps) do
		props[#props + 1] = { id = prop.id, name = prop.name, model = prop.model, size = prop.size }
	end
	return { admin = ply:IsAdmin(), items = items, skipped = Pool.Skipped, props = props }
end

local function SendMenu(ply)
	local data = util.Compress(util.TableToJSON(MenuData(ply)))
	if not data then
		GYB.Log("Warning: item menu: the list couldn't be packed")
		return
	end
	local total = math.max(1, math.ceil(#data / CHUNK))
	if total > 255 then
		GYB.Log("Warning: item menu: the list is too big to send (%d bytes)", #data)
		return
	end
	for part = 1, total do
		local bytes = string.sub(data, (part - 1) * CHUNK + 1, part * CHUNK)
		net.Start("GYB_MenuData")
		net.WriteUInt(part, 8)
		net.WriteUInt(total, 8)
		net.WriteUInt(#bytes, 16)
		net.WriteData(bytes, #bytes)
		net.Send(ply)
	end
end

local function SendResult(ply, ok, message)
	net.Start("GYB_MenuResult")
	net.WriteBool(ok)
	net.WriteString(message)
	net.Send(ply)
end

net.Receive("GYB_MenuRequest", function(len, ply)
	if not IsValid(ply) or not ply:IsPlayer() then return end
	if CurTime() < (ply.GYB_NextMenuRequest or 0) then return end
	ply.GYB_NextMenuRequest = CurTime() + REQUEST_WAIT
	SendMenu(ply)
end)

net.Receive("GYB_MenuSet", function(len, ply)
	if not IsValid(ply) or not ply:IsPlayer() then return end
	if not ply:IsAdmin() then return SendResult(ply, false, "Not saved: admins only") end

	local changed, seen = {}, {}
	local refused, unknown = 0, 0
	for _ = 1, net.ReadUInt(COUNT_BITS) do
		local id = net.ReadString()
		local onChange = net.ReadUInt(2)
		local tier = net.ReadUInt(3)
		local item = Items.Get(id)
		if not item then
			unknown = unknown + 1
		else
			local on
			if onChange == 1 then on = true elseif onChange == 2 then on = false end
			if on == true and item.locked then
				refused = refused + 1
				on = nil
			end
			if not Items.Tiers[tier] then tier = nil end
			if on ~= nil or tier ~= nil then Change(item, on, tier) end
			-- Refused ones are sent too, so the menu's control jumps back.
			if not seen[item] then
				seen[item] = true
				changed[#changed + 1] = item
			end
		end
	end

	if #changed == 0 then
		return SendResult(ply, false, unknown > 0 and "Not saved: unknown item" or "Nothing to save")
	end
	Save()
	Broadcast(changed)
	GYB.Log("%s changed %d item(s) in the item menu", ply:Nick(), #changed)

	local message = "Saved: changes count from the next prep"
	if refused > 0 then message = string.format("Saved; %d item(s) can't be switched on yet", refused) end
	if unknown > 0 then message = string.format("%s (%d unknown skipped)", message, unknown) end
	SendResult(ply, true, message)
end)
