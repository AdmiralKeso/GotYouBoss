-- Building-prop list (sprint 5 step 4), server side: the WOOD tab's props. It starts as GYB.Config.BuildProps, admins
-- add the prop they look at or remove one, and it is saved in data/gotyouboss/props.json. The current list is
-- GYB.Config.BuildProps on the server too (sv_build.lua, the item menu). Clients receive it (cl_buildmenu.lua).
--
-- Contract:
--   server -> all / joiner  net "GYB_PropList":   UInt(16) len, Data = util.Compress of JSON { {id,name,model,size} }
--   client -> server        net "GYB_PropAdd":    nothing (admins; the server traces from their eyes)
--   client -> server        net "GYB_PropRemove": String id (admins)
--   server -> asker         net "GYB_MenuResult": Bool ok, String message
-- Props already built in the world are never touched. A missing model stays in the list but can't be placed.

GYB.PropList = GYB.PropList or {}
local PropList = GYB.PropList

local SAVE_DIR = "gotyouboss"
local SAVE_FILE = SAVE_DIR .. "/props.json"
local BROKEN_FILE = SAVE_DIR .. "/props_broken.txt"  -- a copy of a list file that couldn't be read

-- Technical, not gameplay.
local TRACE_RANGE = 4096       -- how far the "add the prop you're looking at" trace reaches
local JOIN_SEND_DELAY = 2      -- seconds after joining before the list is sent (client ready)
local MAX_ID_LENGTH = 64       -- sv_build.lua refuses longer ids
local MAX_ID_BASE = 50         -- leaves room for "prop_" and a number
local MAX_NAME = 60
local PROP_CLASSES = {
	prop_physics = true, prop_physics_multiplayer = true, prop_physics_override = true,
	prop_dynamic = true, prop_dynamic_override = true,
}

util.AddNetworkString("GYB_PropList")
util.AddNetworkString("GYB_PropAdd")
util.AddNetworkString("GYB_PropRemove")
util.AddNetworkString("GYB_MenuResult")

PropList.Defaults = PropList.Defaults or table.Copy(GYB.Config.BuildProps)

function PropList.Get(id)
	for _, prop in ipairs(GYB.Config.BuildProps) do
		if prop.id == id then return prop end
	end
	return nil
end

-- Loading and saving -------------------------------------------------------------------------------

local function IsText(v)
	return isstring(v) and v ~= ""
end

-- The saved list, or nil if there is none or it can't be read (then it is backed up).
local function ReadSaved()
	if not file.Exists(SAVE_FILE, "DATA") then return nil end
	local text = file.Read(SAVE_FILE, "DATA") or ""
	local ok, data = pcall(util.JSONToTable, text, false, true)
	if not ok or not istable(data) then
		file.Write(BROKEN_FILE, text)
		GYB.Log("Warning: data/%s can't be read; copied to data/%s, using the default props", SAVE_FILE, BROKEN_FILE)
		return nil
	end
	local list, seen = {}, {}
	for _, p in ipairs(data) do
		if istable(p) and IsText(p.id) and #p.id <= MAX_ID_LENGTH and IsText(p.name) and IsText(p.model) and not seen[p.id] then
			seen[p.id] = true
			list[#list + 1] = { id = p.id, name = p.name, model = p.model, size = IsText(p.size) and p.size or "Medium" }
		else
			GYB.Log("Warning: data/%s: a broken prop entry was skipped", SAVE_FILE)
		end
	end
	return list
end

local function Save()
	file.CreateDir(SAVE_DIR)
	file.Write(SAVE_FILE, util.TableToJSON(GYB.Config.BuildProps, true))
end

GYB.Config.BuildProps = ReadSaved() or table.Copy(PropList.Defaults)

hook.Add("Initialize", "GYB_BuildCheckModels", function()
	for _, prop in ipairs(GYB.Config.BuildProps) do
		if not util.IsValidModel(prop.model) then
			GYB.Log("Warning: build prop %s has a missing model (%s): it can't be placed", prop.id, prop.model)
		end
	end
end)

-- Sending ------------------------------------------------------------------------------------------

local function Send(ply)
	local list = {}
	for i, prop in ipairs(GYB.Config.BuildProps) do
		list[i] = { id = prop.id, name = prop.name, model = prop.model, size = prop.size }
	end
	local data = util.Compress(util.TableToJSON(list))
	if not data or #data > 65000 then
		GYB.Log("Warning: the prop list couldn't be sent")
		return
	end
	net.Start("GYB_PropList")
	net.WriteUInt(#data, 16)
	net.WriteData(data, #data)
	if IsValid(ply) then net.Send(ply) else net.Broadcast() end
end

hook.Add("PlayerInitialSpawn", "GYB_PropList", function(ply)
	timer.Simple(JOIN_SEND_DELAY, function()
		if IsValid(ply) then Send(ply) end
	end)
end)

local function Result(ply, ok, message)
	net.Start("GYB_MenuResult")
	net.WriteBool(ok)
	net.WriteString(message)
	net.Send(ply)
end

-- Adding and removing ------------------------------------------------------------------------------

-- "models/props_junk/wood_crate001a.mdl" -> "wood_crate001a"
local function FileName(model)
	return string.StripExtension(string.GetFileFromFilename(string.lower(model)))
end

local function ReadableName(model)
	local name = string.Trim((string.gsub(FileName(model), "[_%-]+", " ")))
	if name == "" then name = "Prop" end
	return string.sub(string.upper(string.sub(name, 1, 1)) .. string.sub(name, 2), 1, MAX_NAME)
end

local function NewId(model)
	local base = "prop_" .. string.sub((string.gsub(FileName(model), "[^%w_]", "_")), 1, MAX_ID_BASE)
	local id, n = base, 1
	while PropList.Get(id) do
		n = n + 1
		id = base .. "_" .. n
	end
	return id
end

-- By the longest side of the model's box.
local function SizeWord(ent)
	local mins, maxs = ent:GetModelBounds()
	if not mins or not maxs then return "Medium" end
	local d = maxs - mins
	local longest = math.max(d.x, d.y, d.z)
	if longest <= GYB.Config.PropSmallMax then return "Small" end
	if longest > GYB.Config.PropLargeOver then return "Large" end
	return "Medium"
end

-- Returns ok, message.
local function AddLookedAt(ply)
	local eye = ply:EyePos()
	local tr = util.TraceLine({ start = eye, endpos = eye + ply:GetAimVector() * TRACE_RANGE, filter = ply })
	local ent = tr.Entity
	if not IsValid(ent) or not PROP_CLASSES[ent:GetClass()] then return false, "Not a prop" end
	local model = string.lower(ent:GetModel() or "")
	if not string.EndsWith(model, ".mdl") or not util.IsValidModel(model) or not util.IsValidProp(model) then
		return false, "This model can't be used as a building prop"
	end
	for _, prop in ipairs(GYB.Config.BuildProps) do
		if string.lower(prop.model) == model then return false, "Already in the list" end
	end
	if #GYB.Config.BuildProps >= GYB.Config.PropListMax then
		return false, string.format("The list is full (%d)", GYB.Config.PropListMax)
	end

	local prop = { id = NewId(model), name = ReadableName(model), model = model, size = SizeWord(ent) }
	table.insert(GYB.Config.BuildProps, prop)
	Save()
	Send()
	GYB.Log("%s added building prop %s (%s)", ply:Nick(), prop.id, prop.model)
	return true, "Added " .. prop.name
end

local function Remove(ply, id)
	for i, prop in ipairs(GYB.Config.BuildProps) do
		if prop.id == id then
			table.remove(GYB.Config.BuildProps, i)
			Save()
			Send()
			GYB.Log("%s removed building prop %s", ply:Nick(), id)
			return true, "Removed " .. prop.name
		end
	end
	return false, "That prop isn't in the list"
end

net.Receive("GYB_PropAdd", function(len, ply)
	if not IsValid(ply) or not ply:IsPlayer() then return end
	if not ply:IsAdmin() then return Result(ply, false, "Not saved: admins only") end
	Result(ply, AddLookedAt(ply))
end)

net.Receive("GYB_PropRemove", function(len, ply)
	if not IsValid(ply) or not ply:IsPlayer() then return end
	if not ply:IsAdmin() then return Result(ply, false, "Not saved: admins only") end
	local id = net.ReadString()
	if #id > MAX_ID_LENGTH then return end
	Result(ply, Remove(ply, id))
end)
