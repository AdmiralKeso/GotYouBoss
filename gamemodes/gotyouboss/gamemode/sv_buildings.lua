-- Buildings (sprint 7 step 2), server side: placing, health and destruction. The list: sh_buildings.lua.
--
-- Contract:
--   client -> server  net "GYB_BuildingPlace": String id, Vector origin, Angle ang (yaw only is used)
--   server -> player  net "GYB_BuildResult":   UInt(3)  1 OK · 2 OUT OF RANGE · 3 BLOCKED · 4 NONE LEFT · 5 NOT NOW
--   client -> server  net "GYB_BuildingRemove": Entity (any part of your building; prep or build mode; removes all of it)
--   ply NW2Int "GYB_BLeft_<id>": how many of that building you can still place (0 while waiting)
--   part NW2Entity "GYB_Owner", NW2String "GYB_Building" = id; part.GYB_Owner = Round.Key(owner), part.GYB_Building = id
--
-- A building is a group of frozen props with one shared health. Not physgun-movable and not counted in the wood limit.
-- building.price: what was paid for it; nil = one of the free starting ones. Free stock is placed first. Removing a
-- bought one refunds half its price (it doesn't go back into stock). The shop: sv_shop.lua.

local Buildings = GYB.Buildings

util.AddNetworkString("GYB_BuildingPlace")
util.AddNetworkString("GYB_BuildResult")
util.AddNetworkString("GYB_BuildingRemove")

local RESULT_OK = 1
local RESULT_NONE_LEFT = 4
local RESULT_NOT_NOW = 5

local MAX_ID_LENGTH = 32  -- technical: longer ids are junk

local BREAK_SOUNDS = {
	"physics/wood/wood_crate_break1.wav", "physics/wood/wood_crate_break2.wav", "physics/wood/wood_crate_break3.wav",
}

-- Round.Key -> { id -> how many left }
Buildings.Left = Buildings.Left or {}
-- Round.Key -> { id -> { health, ... } }: removed free buildings keep their damage (owner: no free repair).
Buildings.Worn = Buildings.Worn or {}
-- Round.Key -> { id -> { price, ... } }: the bought ones among what's left to place.
Buildings.Bought = Buildings.Bought or {}
Buildings.Standing = Buildings.Standing or {}  -- placed and still up: building -> true

-- Counts -------------------------------------------------------------------------------------------

local function Publish(ply)
	if not IsValid(ply) then return end
	local left = Buildings.Left[GYB.Round.Key(ply)] or {}
	for _, b in ipairs(Buildings.List) do
		ply:SetNW2Int("GYB_BLeft_" .. b.id, left[b.id] or 0)
	end
end

local function PublishAll()
	for _, ply in ipairs(player.GetAll()) do Publish(ply) end
end

-- Match start (the participants are set by then): everyone gets their free set.
hook.Add("GYB_MatchStarting", "GYB_Buildings", function()
	Buildings.Left = {}
	Buildings.Worn = {}
	Buildings.Bought, Buildings.Standing = {}, {}
	for _, ply in ipairs(player.GetAll()) do
		if GYB.Round.IsParticipant(ply) then
			local left = {}
			for _, b in ipairs(Buildings.List) do left[b.id] = b.give end
			Buildings.Left[GYB.Round.Key(ply)] = left
		end
	end
	PublishAll()
end)

hook.Add("GYB_RoundStateChanged", "GYB_Buildings", function(old, new)
	if new ~= "WAITING" then return end
	Buildings.Left = {}
	Buildings.Worn = {}
	Buildings.Bought, Buildings.Standing = {}, {}
	PublishAll()
end)

hook.Add("PlayerInitialSpawn", "GYB_Buildings", function(ply) Publish(ply) end)

-- Buying (sv_shop.lua) -----------------------------------------------------------------------------

local function BoughtList(key, id)
	local byId = Buildings.Bought[key] or {}
	Buildings.Bought[key] = byId
	byId[id] = byId[id] or {}
	return byId[id]
end

-- One more to place, paid for.
function Buildings.AddBought(ply, id, price)
	local key = GYB.Round.Key(ply)
	local left = Buildings.Left[key] or {}
	Buildings.Left[key] = left
	left[id] = (left[id] or 0) + 1
	table.insert(BoughtList(key, id), price)
	Publish(ply)
end

-- A shop standing, or one still to place.
function Buildings.HasShop(ply)
	local key = GYB.Round.Key(ply)
	if ((Buildings.Left[key] or {}).shop or 0) > 0 then return true end
	for building in pairs(Buildings.Standing) do
		if building.id == "shop" and building.key == key and not building.broken then return true end
	end
	return false
end

-- Placing ------------------------------------------------------------------------------------------

-- Technical: the keeper's box, like a person's.
local KEEPER_MINS, KEEPER_MAXS = Vector(-13, -13, 0), Vector(13, 13, 72)

-- The shopkeeper: a standing, idling model that is only a part of the building (no AI, can't walk). Nil if it fails.
local function SpawnKeeper(part, pos, ang)
	local ent = ents.Create("prop_dynamic")
	if not IsValid(ent) then return nil end
	ent:SetModel(part.model)
	ent:SetPos(pos)
	ent:SetAngles(ang)
	ent:SetKeyValue("DefaultAnim", part.anim)
	ent:Spawn()
	ent:Activate()
	if not IsValid(ent) then return nil end
	ent:SetSolid(SOLID_BBOX)
	ent:SetCollisionBounds(KEEPER_MINS, KEEPER_MAXS)
	ent:SetSaveValue("m_takedamage", 1)  -- hits are reported (the building's health takes them)
	local seq = ent:LookupSequence(part.anim)
	if not seq or seq < 0 then seq = ent:SelectWeightedSequence(ACT_IDLE) end
	if seq and seq >= 0 then ent:ResetSequence(seq) end
	ent:Fire("SetAnimation", part.anim)
	return ent
end

-- One frozen part. Models without physics become a solid dynamic prop. Nil if it can't be made.
local function SpawnPart(part, origin, yaw)
	local pos, ang = LocalToWorld(part.pos, part.ang, origin, yaw)
	if part.keeper then return SpawnKeeper(part, pos, ang) end
	local physics = util.IsValidProp(part.model)
	local ent = ents.Create(physics and "prop_physics" or "prop_dynamic")
	if not IsValid(ent) then return nil end
	ent:SetModel(part.model)
	ent:SetPos(pos)
	ent:SetAngles(ang)
	if not physics then ent:SetKeyValue("solid", "6") end  -- solid like its model
	ent:Spawn()
	ent:Activate()
	if not IsValid(ent) then return nil end
	local phys = ent:GetPhysicsObject()
	if IsValid(phys) then phys:EnableMotion(false) end
	return ent
end

local function Place(ply, id, origin, ang)
	local boss = GYB.Build.BuilderBoss(ply)
	local info = Buildings.Get(id)
	if not boss or not info then return RESULT_NOT_NOW end

	local key = GYB.Round.Key(ply)
	local left = Buildings.Left[key]
	if not left or (left[id] or 0) <= 0 then return RESULT_NONE_LEFT end
	for _, part in ipairs(info.parts) do
		if not util.IsValidModel(part.model) then
			GYB.Log("Warning: building %s: missing model %s", id, part.model)
			return RESULT_NOT_NOW
		end
	end

	local yaw = Angle(0, math.NormalizeAngle(ang.y), 0)
	local refused = GYB.Build.CheckBox(ply, boss, origin, yaw, info.mins, info.maxs, nil)
	if refused then return refused end

	-- Free ones first; price = nil for those, else what was paid.
	local bought = BoughtList(key, id)
	local price
	if left[id] <= #bought then price = bought[1] end
	local building = { id = id, key = key, parts = {}, health = GYB.Config.BuildingHealth, blasts = {}, price = price,
		origin = origin, yaw = yaw }
	-- A free building you removed goes up again first, with the health it had.
	local worn = not price and Buildings.Worn[key] and Buildings.Worn[key][id]
	if worn and worn[1] then building.health = worn[1] end
	building.center = LocalToWorld((info.mins + info.maxs) / 2, Angle(0, 0, 0), origin, yaw)
	for _, part in ipairs(info.parts) do
		local ent = SpawnPart(part, origin, yaw)
		if not ent then
			for _, made in ipairs(building.parts) do
				if IsValid(made) then made:Remove() end
			end
			return RESULT_NOT_NOW
		end
		ent.GYB_Owner = key
		ent.GYB_Building = id
		ent.GYB_BuildingData = building
		ent:SetNW2Entity("GYB_Owner", ply)
		ent:SetNW2String("GYB_Building", id)
		building.parts[#building.parts + 1] = ent
	end

	if worn and worn[1] then table.remove(worn, 1) end
	if price then table.remove(bought, 1) end
	Buildings.Standing[building] = true
	left[id] = left[id] - 1
	Publish(ply)
	hook.Run("GYB_BuildingPlaced", ply, building)  -- sv_meth.lua
	GYB.Log("%s placed a building: %s", ply:Nick(), id)
	return RESULT_OK
end

net.Receive("GYB_BuildingPlace", function(len, ply)
	if not IsValid(ply) or not ply:IsPlayer() then return end
	if not GYB.Build.WithinRate(ply) then return end

	local id = net.ReadString()
	local origin = net.ReadVector()
	local ang = net.ReadAngle()
	local finite = GYB.Build.IsFiniteVector
	if #id > MAX_ID_LENGTH or not finite(origin) or not finite(Vector(ang.p, ang.y, ang.r)) then return end

	local result = Place(ply, id, origin, ang)
	net.Start("GYB_BuildResult")
	net.WriteUInt(result, 3)
	net.Send(ply)
end)

-- Removing (R): the whole building, prep or build mode ---------------------------------------------

local function Remove(ply, building)
	building.broken = true
	Buildings.Standing[building] = nil
	for _, ent in ipairs(building.parts) do
		if IsValid(ent) then ent:Remove() end
	end
	if building.price == nil then
		-- A free one goes back into your stock, with its health.
		local left = Buildings.Left[building.key]
		if left then
			left[building.id] = (left[building.id] or 0) + 1
			if building.health < GYB.Config.BuildingHealth then
				local worn = Buildings.Worn[building.key] or {}
				Buildings.Worn[building.key] = worn
				worn[building.id] = worn[building.id] or {}
				table.insert(worn[building.id], building.health)
			end
			Publish(ply)
		end
	end
	if building.price then GYB.Money.Add(ply, building.price / 2, "Refund") end  -- bought: half back, not in stock
	hook.Run("GYB_BuildingRemoved", ply, building)
	GYB.Log("%s removed a building: %s", ply:Nick(), building.id)
end

net.Receive("GYB_BuildingRemove", function(len, ply)
	if not IsValid(ply) or not ply:IsPlayer() then return end
	if not GYB.Build.WithinRate(ply) then return end  -- shared with placing

	local ent = net.ReadEntity()
	local boss = GYB.Build.BuilderBoss(ply)
	if not boss or not IsValid(ent) then return end
	local building = ent.GYB_BuildingData
	if not building or building.broken or building.key ~= GYB.Round.Key(ply) then return end
	if not GYB.Build.InBox(ply, building.origin) and building.origin:Distance(boss:GetPos()) > GYB.Config.BuildRadius then
		return
	end
	Remove(ply, building)
end)

-- Buildings can't be moved with the physgun, not even your own (sv_tools.lua lets own things through to here).
hook.Add("PhysgunPickup", "GYB_Buildings", function(ply, ent)
	if IsValid(ent) and ent.GYB_Building then return false end
end)

-- Health and destruction ---------------------------------------------------------------------------

local function Explode(pos)
	local boom = ents.Create("env_explosion")
	if not IsValid(boom) then return end
	boom:SetPos(pos)
	boom:SetKeyValue("iMagnitude", tostring(GYB.Config.MethExplosionDamage))
	boom:Spawn()
	boom:Fire("Explode")  -- no owner: nobody is credited; normal damage to everyone and everything near
end

local function Destroy(building, force, attacker, inflictor)
	building.broken = true
	Buildings.Standing[building] = nil
	local sounded = false
	for _, ent in ipairs(building.parts) do
		if IsValid(ent) then
			if not sounded then
				ent:EmitSound(BREAK_SOUNDS[math.random(#BREAK_SOUNDS)])
				sounded = true
			end
			ent:GibBreakClient(force or vector_origin)
			ent:Remove()
		end
	end
	if building.id == "meth" then
		local pos = building.center
		timer.Simple(0, function() Explode(pos) end)  -- a tick later: not inside the damage that broke it
	end
	hook.Run("GYB_BuildingDestroyed", building, attacker, inflictor)  -- sv_meth.lua, sv_objectives.lua
	GYB.Log("A building was destroyed: %s", building.id)
end

Buildings.Destroy = Destroy  -- sv_commands.lua (gyb_destroybuildings)

-- One blast touches every part: only its strongest hit counts for the building.
local function BlastShare(building, source, amount)
	local now = CurTime()
	local seen = building.blasts[source]
	if not seen or seen.t ~= now then
		building.blasts[source] = { t = now, amount = amount }
		return amount
	end
	local extra = math.max(0, amount - seen.amount)
	seen.amount = math.max(seen.amount, amount)
	return extra
end

-- Damage only in the fight; the owner's own things (guards, turrets, ...) never hurt it.
hook.Add("EntityTakeDamage", "GYB_BuildingHealth", function(target, dmg)
	if not IsValid(target) then return end
	local building = target.GYB_BuildingData
	if not building then return end
	if GYB.Round.State ~= "ACTIVE" or building.broken then return true end

	local attacker, inflictor = dmg:GetAttacker(), dmg:GetInflictor()
	if GYB.Items.FromOwn(building.key, target, attacker, inflictor) then return true end

	local amount = dmg:GetDamage()
	if dmg:IsExplosionDamage() then
		amount = BlastShare(building, IsValid(inflictor) and inflictor or attacker, amount)
	end
	building.health = building.health - amount
	if building.health <= 0 then Destroy(building, dmg:GetDamageForce(), attacker, inflictor) end
	return true  -- the parts themselves never break or move
end)
