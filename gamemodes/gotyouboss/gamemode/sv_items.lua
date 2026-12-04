-- Prep items (sprint 3 step 2b; new items every prep since the owner change), server side: rolling, sending, using,
-- and friendly turrets / rebels.
-- The list is in sh_items.lua; the client (reveal, strip, ITEMS tab, ghost) in cl_items.lua and the build menu.
--
-- Contract:
--   server -> owner   net "GYB_Items":      Bool fresh (reveal), UInt(8) count, per item: UInt(8) index, String id, Bool used
--   client -> server  net "GYB_ItemUse":    UInt(8) index, Bool placed, if placed: Vector pos, Angle ang
--   server -> owner   net "GYB_ItemDef":    one Workshop item the owner holds: String id, name, kind, UInt(3) tier,
--                      Bool take, String class, model, source (received in sh_items.lua)
--   server -> owner   net "GYB_ItemTier":   a base item the owner holds has another rarity: String id, UInt(3) tier
--   server -> player  net "GYB_ItemResult": UInt(3)  1 OK · 2 OUT OF RANGE · 3 BLOCKED · 5 NOT NOW · 6 ALREADY USED

local Items = GYB.Items

util.AddNetworkString("GYB_Items")
util.AddNetworkString("GYB_ItemUse")
util.AddNetworkString("GYB_ItemResult")
util.AddNetworkString("GYB_ItemDef")
util.AddNetworkString("GYB_ItemTier")

local RESULT_OK = 1
local RESULT_NOT_NOW = 5
local RESULT_USED = 6

-- Technical, not gameplay.
local INDEX_BITS = 8           -- item count and indexes in the net messages (owner: no card limit; the wire holds 255)
local MAX_ITEMS = 2 ^ INDEX_BITS - 1
local JOIN_SEND_DELAY = 2      -- seconds after joining before the list is sent (client ready)
local NPC_SPAWN_LIFT = 16      -- NPC items spawn this far above their spot, then DropToFloor puts them on the ground

-- Round.Key(ply) -> { { id = "smg", used = false }, ... }; the position is the item's index (stable per match).
Items.Owned = Items.Owned or {}
-- Placed turrets and NPCs of this match, for the friend / enemy relations.
Items.Npcs = Items.Npcs or {}

-- Rolling ----------------------------------------------------------------------------------------

-- A tier (1..4) with the chances from the config. Tiers in `skip` (tier -> true) are left out and the others keep
-- their odds relative to each other. Nil if every tier is skipped.
function Items.RollTier(skip)
	local chances = GYB.Config.ItemRarityChances
	local total = 0
	for tier, c in ipairs(chances) do
		if not (skip and skip[tier]) then total = total + c end
	end
	if total <= 0 then return nil end
	local roll = math.Rand(0, total)
	local last
	for tier, c in ipairs(chances) do
		if not (skip and skip[tier]) then
			if roll < c then return tier end
			roll = roll - c
			last = tier
		end
	end
	return last
end

-- Only items that are switched on are dealt (sv_itempool.lua).
-- A random item the player doesn't have yet (`have`: id -> true): first the tier, then an item of that tier.
-- A tier with nothing new left is re-rolled without it. Nil if there's nothing new at all.
function Items.Roll(have)
	local skip = {}
	while true do
		local tier = Items.RollTier(skip)
		if not tier then return nil end
		local fresh = {}
		for _, item in ipairs(Items.OnOfTier(tier)) do
			if not have[item.id] then fresh[#fresh + 1] = item end
		end
		if #fresh > 0 then return fresh[math.random(#fresh)] end
		skip[tier] = true
	end
end

-- Sending ----------------------------------------------------------------------------------------

-- Describes a Workshop item to one client, once (again if its tier changed).
local function SendDef(ply, item)
	ply.GYB_ItemDefs = ply.GYB_ItemDefs or {}
	if ply.GYB_ItemDefs[item.id] == item.tier then return end
	ply.GYB_ItemDefs[item.id] = item.tier
	net.Start("GYB_ItemDef")
	net.WriteString(item.id)
	net.WriteString(item.name)
	net.WriteString(item.kind)
	net.WriteUInt(item.tier, 3)
	net.WriteBool(item.take)
	net.WriteString(item.class or "")
	net.WriteString(item.model or "")
	net.WriteString(item.source)
	net.Send(ply)
end

-- Tells one client a base item's rarity when it isn't what the client last knew (the default, until told otherwise).
local function SendTier(ply, item)
	ply.GYB_ItemDefs = ply.GYB_ItemDefs or {}
	if (ply.GYB_ItemDefs[item.id] or item.defaultTier) == item.tier then return end
	ply.GYB_ItemDefs[item.id] = item.tier
	net.Start("GYB_ItemTier")
	net.WriteString(item.id)
	net.WriteUInt(item.tier, 3)
	net.Send(ply)
end

function Items.Send(ply, fresh)
	if not IsValid(ply) then return end
	local owned = Items.Owned[GYB.Round.Key(ply)] or {}
	for _, entry in ipairs(owned) do
		local item = Items.Get(entry.id)
		if item and item.workshop then
			SendDef(ply, item)
		elseif item then
			SendTier(ply, item)
		end
	end
	net.Start("GYB_Items")
	net.WriteBool(fresh == true)
	net.WriteUInt(#owned, INDEX_BITS)
	for index, entry in ipairs(owned) do
		net.WriteUInt(index, INDEX_BITS)
		net.WriteString(entry.id)
		net.WriteBool(entry.used)
	end
	net.Send(ply)
end

local function AnnounceLegendary(ply, item)
	if item.tier == 4 then
		GYB.Round.Announce(string.format("%s got a LEGENDARY %s", ply:Nick(), item.name))
	end
end

-- Up to `count` different random items (the start batch and the shop's bundle). Fewer if fewer are switched on.
function Items.RollBatch(count)
	local have, batch = {}, {}
	for _ = 1, count do
		local item = Items.Roll(have)
		if not item then break end
		have[item.id] = true
		batch[#batch + 1] = item
	end
	return batch
end

-- How many more cards this player can be sent this match.
function Items.Room(ply)
	return MAX_ITEMS - #(Items.Owned[GYB.Round.Key(ply)] or {})
end

-- Adds cards on the end (every index stays stable) and sends the list as fresh, so the new ones are revealed.
function Items.GiveCards(ply, list)
	local key = GYB.Round.Key(ply)
	local owned = Items.Owned[key] or {}
	Items.Owned[key] = owned
	for _, item in ipairs(list) do
		if #owned >= MAX_ITEMS then break end
		owned[#owned + 1] = { id = item.id, used = false }
		AnnounceLegendary(ply, item)
	end
	Items.Send(ply, true)
end

-- Test command (gyb_giveitem): one extra item, always on the end, so every index stays stable and unique per match.
-- Returns the index, or nil only past what the net message can carry (255 items in one match).
function Items.Give(ply, item)
	local key = GYB.Round.Key(ply)
	local owned = Items.Owned[key] or {}
	Items.Owned[key] = owned
	if #owned >= MAX_ITEMS then return nil end
	local index = #owned + 1
	owned[index] = { id = item.id, used = false }
	AnnounceLegendary(ply, item)
	Items.Send(ply, true)
	return index
end

-- New match: forget the old items (the map cleanup already removed what was placed). Everyone gets an empty
-- list first, so the client forgets what it has seen before the first prep's batch (a reveal) arrives.
hook.Add("GYB_MatchStarting", "GYB_Items", function()
	Items.Owned = {}
	Items.Npcs = {}
	for _, ply in ipairs(player.GetAll()) do Items.Send(ply, false) end
end)

-- At the match start, in its one prep (owner; more cards come from the shop): every participant whose boss still stands gets ItemCount NEW items, added after the ones
-- they still have (no cap), and sees the reveal of the new cards. No duplicates within one batch; a new batch may
-- repeat something from an earlier one. Dead-and-waiting players count too (they still have a boss);
-- spectators (boss destroyed, or not in this match) get nothing.
local function GiveBatch(ply)
	Items.GiveCards(ply, Items.RollBatch(GYB.Config.ItemCount))
end

-- On the first prep this runs after the match setup (GYB_MatchStarting reset the lists, bosses already spawned).
hook.Add("GYB_RoundStateChanged", "GYB_ItemBatch", function(old, new)
	if new ~= "PREP" then return end
	for _, ply in ipairs(player.GetAll()) do
		if GYB.Round.IsParticipant(ply) and GYB.Bosses.Get(ply) and not GYB.Bosses.IsDestroyed(ply) then
			GiveBatch(ply)
		end
	end
end)

-- Waiting: nobody has items.
hook.Add("GYB_RoundStateChanged", "GYB_Items", function(old, new)
	if new ~= "WAITING" then return end
	Items.Owned = {}
	Items.Npcs = {}
	for _, ply in ipairs(player.GetAll()) do Items.Send(ply, false) end
end)

-- Joining / reconnecting: your own list (count 0 if you're not in this match), no reveal.
hook.Add("PlayerInitialSpawn", "GYB_Items", function(ply)
	timer.Simple(JOIN_SEND_DELAY, function()
		if not IsValid(ply) then return end
		ply.GYB_ItemDefs = nil  -- anything sent while the client was still loading is sent again
		Items.Send(ply, false)
	end)
end)

-- Friends and enemies --------------------------------------------------------------------------

-- A placed turret / NPC likes its owner and the owner's other turrets / NPCs, and hates everyone else:
-- every other player and every other player's turrets / NPCs.
local function RelateToPlayer(npc, ply)
	if not IsValid(npc) or not IsValid(ply) then return end
	local friendly = GYB.Round.Key(ply) == npc.GYB_Owner
	npc:AddEntityRelationship(ply, friendly and D_LI or D_HT, 99)
end

local function RelateNpcs(a, b)
	if not IsValid(a) or not IsValid(b) or a == b then return end
	local disp = a.GYB_Owner == b.GYB_Owner and D_LI or D_HT
	a:AddEntityRelationship(b, disp, 99)
	b:AddEntityRelationship(a, disp, 99)
end

-- Bosses too: their own owner's boss is a friend, every other boss an enemy. HL2 NPCs only look at players, other
-- NPCs and entities flagged FL_OBJECT, so the bosses (NextBots) get that flag to be seen at all.
-- Boss guards (sv_guards.lua, GYB_Guard) defend instead of hunting: every other boss is neutral to them.
local function RelateToBosses(npc)
	local enemy = npc.GYB_Guard and D_NU or D_HT
	for _, boss in ipairs(ents.FindByClass("npc_gyb_boss")) do
		if not boss.GYB_Dead then
			boss:AddFlags(FL_OBJECT)
			npc:AddEntityRelationship(boss, boss.GYB_OwnerKey == npc.GYB_Owner and D_LI or enemy, 99)
		end
	end
end

local function AddNpc(npc)
	for _, ply in ipairs(player.GetAll()) do RelateToPlayer(npc, ply) end
	RelateToBosses(npc)
	local kept = {}
	for _, other in ipairs(Items.Npcs) do
		if IsValid(other) then
			RelateNpcs(npc, other)
			kept[#kept + 1] = other
		end
	end
	kept[#kept + 1] = npc
	Items.Npcs = kept
end
Items.AddNpc = AddNpc  -- sv_guards.lua: guards join the same friend / enemy table

-- Joiners and respawns (a respawned player is a new target for the relation table).
hook.Add("PlayerSpawn", "GYB_ItemRelations", function(ply)
	for _, npc in ipairs(Items.Npcs) do RelateToPlayer(npc, ply) end
end)

local function IsItemNpc(ent)
	return IsValid(ent) and (ent.GYB_ItemNpc == true or ent.GYB_Guard == true)
end

-- Prep stays peaceful: item turrets and rebels (and boss guards) may aim, but deal and take no damage.
-- (In the fight they never hurt their own owner's boss: sv_bosses checks GYB_Owner, before the 200/s budget.)
hook.Add("EntityTakeDamage", "GYB_ItemNpcDamage", function(target, dmg)
	if GYB.Round.State ~= "PREP" then return end
	if IsItemNpc(target) or IsItemNpc(dmg:GetAttacker()) or IsItemNpc(dmg:GetInflictor()) then return true end
end)

-- Your own things never hurt you or your boss (owner) ----------------------------------------------
-- Guards, turrets, item NPCs, placed items and wood carry GYB_Owner. So does damage from what they fire or throw:
-- found through the owner chain, or the GYB_ShotBy tag below (the shooter may be dead when its grenade goes off).
-- What you fire yourself is not covered (normal HL2).

local CHAIN_DEPTH = 4  -- technical: how far GetOwner is followed (projectile -> weapon -> NPC)

local function FromKey(ent, key, target)
	for _ = 1, CHAIN_DEPTH do
		if not IsValid(ent) or ent:IsPlayer() then return false end
		-- A vehicle someone else is driving is their weapon, not yours.
		if ent:IsVehicle() then
			local driver = ent:GetDriver()
			if IsValid(driver) and driver ~= target then return false end
		end
		if ent.GYB_Owner == key or ent.GYB_ShotBy == key then return true end
		ent = ent:GetOwner()
	end
	return false
end

-- Is this damage from something belonging to `key`? Used here for players and by sv_bosses.lua for bosses.
function Items.FromOwn(key, target, attacker, inflictor)
	-- A prop being moved with the physgun in the fight hurts nobody either (sv_mode.lua).
	if GYB.Mode.IsHarmless(attacker, inflictor) then return true end
	if key == nil then return false end
	return FromKey(attacker, key, target) or FromKey(inflictor, key, target)
end

hook.Add("EntityTakeDamage", "GYB_OwnThingsSafe", function(target, dmg)
	if not IsValid(target) or not target:IsPlayer() then return end
	if Items.FromOwn(GYB.Round.Key(target), target, dmg:GetAttacker(), dmg:GetInflictor()) then return true end
end)

-- Grenades, energy balls, rockets: remember whose NPC made them. Never weapons (a dropped gun may be picked up).
hook.Add("OnEntityCreated", "GYB_ShotBy", function(ent)
	timer.Simple(0, function()
		if not IsValid(ent) or ent:IsWeapon() or ent.GYB_Owner ~= nil then return end
		local shooter = ent:GetOwner()
		if IsValid(shooter) and shooter:IsNPC() and shooter.GYB_Owner ~= nil then ent.GYB_ShotBy = shooter.GYB_Owner end
	end)
end)

-- Using items ------------------------------------------------------------------------------------

local function SendResult(ply, result)
	net.Start("GYB_ItemResult")
	net.WriteUInt(result, 3)
	net.Send(ply)
end

-- Workshop code can error: every call into a weapon or entity class goes through Try (AGENTS.md §7).
local function Try(what, fn, ...)
	local ok, result = pcall(fn, ...)
	if not ok then
		GYB.Log("Warning: %s failed: %s", what, tostring(result))
		return false, nil
	end
	return true, result
end

-- Ammo for a weapon: the item's own type, else the weapon's primary ammo (any SWEP), else none (-1).
local function WeaponAmmo(item, wep)
	if item.ammo then return item.ammo end
	if not IsValid(wep) then return -1 end
	local ok, ammoType = Try(item.id .. " primary ammo", wep.GetPrimaryAmmoType, wep)
	return (ok and isnumber(ammoType)) and ammoType or -1
end

-- How much ammo "already have it" gives without an ammoCount: one clip, or 1 for clipless weapons (grenade style).
local function RefillAmount(item, wep)
	if item.ammoCount then return item.ammoCount end
	local ok, clip = Try(item.id .. " clip size", wep.GetMaxClip1, wep)
	return (ok and isnumber(clip) and clip > 0) and clip or 1
end

-- Take: the weapon (or its ammo if you already have it; nothing if it uses none), ammo, or health / armor.
-- Returns false if the weapon couldn't be given (unknown class or a broken Workshop weapon): the item stays unused.
local function Take(ply, item)
	if item.class then
		local wep = ply:GetWeapon(item.class)
		if IsValid(wep) then
			local ammo = WeaponAmmo(item, wep)
			if ammo ~= -1 then ply:GiveAmmo(RefillAmount(item, wep), ammo) end
		else
			local ok, given = Try("giving " .. item.class, ply.Give, ply, item.class, item.newAmmo ~= nil)
			if not ok or not IsValid(given) then return false end
			if item.newAmmo then
				local ammo = WeaponAmmo(item, given)
				if ammo ~= -1 then ply:GiveAmmo(item.newAmmo, ammo) end
			end
			Try("selecting " .. item.class, ply.SelectWeapon, ply, item.class)
		end
	elseif item.ammo then
		ply:GiveAmmo(item.ammoCount, item.ammo)
	end
	if item.ammo2 then ply:GiveAmmo(item.ammo2Count, item.ammo2) end
	if item.health then ply:SetHealth(math.min(ply:GetMaxHealth(), ply:Health() + item.health)) end
	if item.armor then ply:SetArmor(math.min(100, ply:Armor() + item.armor)) end
	return true
end

-- Created (not spawned yet) with its keyvalues, or nil if the class doesn't exist or errors.
local function MakeEntity(item)
	local ok, ent = Try("creating " .. item.class, ents.Create, item.class)
	if not ok or not IsValid(ent) then
		GYB.Log("Warning: item %s: entity class %s doesn't exist", item.id, item.class)
		return nil
	end
	if item.model then ent:SetModel(item.model) end  -- for the box check before spawning; Spawn may set its own model
	for k, v in pairs(item.keyvalues or {}) do ent:SetKeyValue(k, tostring(v)) end
	return ent
end

-- Placed turrets and placeables stand frozen (owner): they can't tip over or be pushed. Walking NPCs (rebels) and
-- vehicles stay free.
local function StaysPut(ent)
	if ent:GetClass() == "npc_turret_floor" then return true end
	return not ent:IsNPC() and not ent:IsVehicle() and not ent:IsNextBot()
end

local function Pin(ent)
	if not IsValid(ent) then return end
	for i = 0, ent:GetPhysicsObjectCount() - 1 do
		local phys = ent:GetPhysicsObjectNum(i)
		if IsValid(phys) then phys:EnableMotion(false) end
	end
end

-- Upright (same yaw) and frozen; a turret also goes down onto whatever is below it.
local function StandAndPin(ent)
	if not IsValid(ent) then return end
	ent:SetAngles(Angle(0, ent:GetAngles().y, 0))
	if ent:IsNPC() then ent:DropToFloor() end
	Pin(ent)
end

-- The owner may move their own turret or placeable with the physgun (prep or build mode); letting go stands it up and freezes it.
-- Once more a tick later, in case the release wakes it again.
hook.Add("PhysgunDrop", "GYB_ItemStaysPut", function(ply, ent)
	if not IsValid(ent) or not ent.GYB_StaysPut then return end
	StandAndPin(ent)
	timer.Simple(0, function() StandAndPin(ent) end)
end)

-- Still held when the physguns are taken away for the fight: stood up and frozen too.
hook.Add("GYB_RoundStateChanged", "GYB_ItemStaysPut", function(old, new)
	if new ~= "ACTIVE" then return end
	timer.Simple(0.1, function()
		for _, ent in ipairs(ents.GetAll()) do
			if ent.GYB_StaysPut then StandAndPin(ent) end
		end
	end)
end)

-- Returns false (and removes it) if Spawn errors.
local function SpawnOwned(ply, ent, pos, ang)
	local npc = ent:IsNPC()
	if npc then
		ent:SetPos(pos + Vector(0, 0, NPC_SPAWN_LIFT))  -- above the spot, then dropped onto the floor below
	else
		ent:SetPos(pos)  -- exactly where the ghost is: it is frozen there
	end
	ent:SetAngles(ang)
	if not Try("spawning " .. ent:GetClass(), ent.Spawn, ent) then
		if IsValid(ent) then ent:Remove() end
		return false
	end
	if not IsValid(ent) then return false end
	Try("activating " .. ent:GetClass(), ent.Activate, ent)
	if npc then ent:DropToFloor() end  -- stands on the ground instead of sinking into it
	ent.GYB_Owner = GYB.Round.Key(ply)
	ent:SetNW2Entity("GYB_Owner", ply)
	-- Friend / enemy only means something for real NPCs (Workshop NextBots aren't, and get none).
	if ent:IsNPC() then
		ent.GYB_ItemNpc = true
		AddNpc(ent)
	end
	if StaysPut(ent) then
		ent.GYB_StaysPut = true
		Pin(ent)  -- after DropToFloor; the angle is already upright for NPCs (Place)
		timer.Simple(0.1, function() Pin(ent) end)  -- in case its own start-up wakes the physics
	end
	return true
end

-- Place: the same ghost rules as wood (range, tilt, free spot). Every item is exactly one entity.
local function Place(ply, boss, item, pos, ang)
	ang = GYB.Build.PlaceAngle(ang)
	local ent = MakeEntity(item)
	if not IsValid(ent) then return RESULT_NOT_NOW end
	if ent:IsNPC() then ang = Angle(0, ang.y, 0) end  -- NPCs (rebels, turrets) always stand upright, never tilted
	local refused = GYB.Build.CheckSpot(ply, boss, ent, pos, ang)
	if refused then
		ent:Remove()
		return refused
	end
	if item.guardCard then
		ent:Remove()  -- only used for the box check; the guard is made like every guard
		return GYB.Guards.AddCard(ply, pos, ang.y) and RESULT_OK or RESULT_NOT_NOW
	end
	if not SpawnOwned(ply, ent, pos, ang) then return RESULT_NOT_NOW end
	return RESULT_OK
end

local function Use(ply, index, placed, pos, ang)
	local boss = GYB.Build.BuilderBoss(ply)
	if not boss then return RESULT_NOT_NOW end

	local owned = Items.Owned[GYB.Round.Key(ply)]
	local entry = owned and owned[index]
	local item = entry and Items.Get(entry.id)
	if not item then return RESULT_NOT_NOW end
	if entry.used then return RESULT_USED end
	if item.take == placed then return RESULT_NOT_NOW end  -- take items aren't placed, place items aren't taken

	local result = RESULT_OK
	if item.take then
		if not Take(ply, item) then result = RESULT_NOT_NOW end
	else
		result = Place(ply, boss, item, pos, ang)
	end
	if result ~= RESULT_OK then return result end

	entry.used = true
	GYB.Log("%s used item %d: %s", ply:Nick(), index, item.id)
	Items.Send(ply, false)
	return RESULT_OK
end

net.Receive("GYB_ItemUse", function(len, ply)
	if not IsValid(ply) or not ply:IsPlayer() then return end
	if not GYB.Build.WithinRate(ply) then return end

	local index = net.ReadUInt(INDEX_BITS)
	local placed = net.ReadBool()
	local pos, ang
	if placed then
		pos = net.ReadVector()
		ang = net.ReadAngle()
		local finite = GYB.Build.IsFiniteVector
		if not finite(pos) or not finite(Vector(ang.p, ang.y, ang.r)) then return end
	end

	SendResult(ply, Use(ply, index, placed, pos, ang))
end)
