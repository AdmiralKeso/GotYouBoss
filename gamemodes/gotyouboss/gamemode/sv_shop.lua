-- The shop (sprint 7 step 5), server side. The window: cl_shop.lua; buying a new shop: the build menu.
--
-- E on a part of your own standing shop opens it (prep or fight, either mode; alive, boss standing). It closes when
-- you walk away, die, the shop goes, or the match ends. Money is only taken when you get what you paid for.
--
-- Contract:
--   server -> player  net "GYB_ShopOpen":   Entity shopPart, UInt(16) n, per item: String id, String name,
--                     UInt(3) tier, String kind, String model ("" = none)
--   server -> player  net "GYB_ShopClose":  nothing
--   client -> server  net "GYB_ShopBuy":    String kind ("bundle" | "item" | "ammo" | "building"),
--                     String id (item id or building id, else "")
--   server -> player  net "GYB_ShopResult": Bool ok, String text
-- A new shop ("building", "shop") comes from the build menu instead: you must be able to build, and have none.

GYB.Shop = GYB.Shop or {}
local Shop = GYB.Shop

util.AddNetworkString("GYB_ShopOpen")
util.AddNetworkString("GYB_ShopClose")
util.AddNetworkString("GYB_ShopBuy")
util.AddNetworkString("GYB_ShopResult")

-- Technical, not gameplay.
local USE_RANGE = 100      -- how far E reaches (from your eyes)
local LEAVE_RANGE = 220    -- this far from the middle of the shop closes it
local OPEN_WAIT = 0.5      -- seconds between two openings
local BUY_WAIT = 0.25      -- seconds between two purchases
local CHECK = 0.5          -- seconds between "still there?" checks
local MAX_LISTED = 600     -- items in one GYB_ShopOpen (a net message holds 64 KB)
local MAX_ID_LENGTH = 128

local function Result(ply, ok, text)
	net.Start("GYB_ShopResult")
	net.WriteBool(ok)
	net.WriteString(text)
	net.Send(ply)
end

-- Alive, in the match, own boss standing.
local function CanShop(ply)
	local state = GYB.Round.State
	if state ~= "PREP" and state ~= "ACTIVE" then return false end
	if not IsValid(ply) or not ply:Alive() or ply:GetObserverMode() ~= OBS_MODE_NONE then return false end
	return GYB.Round.IsParticipant(ply) and not GYB.Bosses.IsDestroyed(ply)
end

-- The building is your shop, still standing, and you are at it.
local function AtShop(ply, building)
	if not building or building.broken or building.id ~= "shop" or building.key ~= GYB.Round.Key(ply) then return false end
	return ply:GetPos():Distance(building.center) <= LEAVE_RANGE
end

function Shop.Close(ply)
	if not IsValid(ply) or not ply.GYB_Shop then return end
	ply.GYB_Shop = nil
	net.Start("GYB_ShopClose")
	net.Send(ply)
end

local function Open(ply, part, building)
	local list = {}
	for _, item in ipairs(GYB.Pool.Find("")) do
		if GYB.Items.IsOn(item) and #list < MAX_LISTED then list[#list + 1] = item end
	end
	ply.GYB_Shop = building
	net.Start("GYB_ShopOpen")
	net.WriteEntity(part)
	net.WriteUInt(#list, 16)
	for _, item in ipairs(list) do
		net.WriteString(item.id)
		net.WriteString(item.name)
		net.WriteUInt(item.tier, 3)
		net.WriteString(item.kind)
		net.WriteString(item.model or "")
	end
	net.Send(ply)
end

hook.Add("KeyPress", "GYB_Shop", function(ply, key)
	if key ~= IN_USE or not CanShop(ply) then return end
	local eye = ply:EyePos()
	local tr = util.TraceLine({ start = eye, endpos = eye + ply:GetAimVector() * USE_RANGE, filter = ply })
	local part = tr.Entity
	if not IsValid(part) or not AtShop(ply, part.GYB_BuildingData) then return end
	if CurTime() < (ply.GYB_NextShopOpen or 0) then return end
	ply.GYB_NextShopOpen = CurTime() + OPEN_WAIT
	Open(ply, part, part.GYB_BuildingData)
end)

timer.Create("GYB_ShopCheck", CHECK, 0, function()
	for _, ply in ipairs(player.GetAll()) do
		if ply.GYB_Shop and not (CanShop(ply) and AtShop(ply, ply.GYB_Shop)) then Shop.Close(ply) end
	end
end)

local function CloseFor(building)
	for _, ply in ipairs(player.GetAll()) do
		if ply.GYB_Shop == building then Shop.Close(ply) end
	end
end
hook.Add("GYB_BuildingRemoved", "GYB_Shop", function(ply, building) CloseFor(building) end)
hook.Add("GYB_BuildingDestroyed", "GYB_Shop", function(building) CloseFor(building) end)
hook.Add("PlayerDeath", "GYB_Shop", function(victim) Shop.Close(victim) end)
hook.Add("PlayerSilentDeath", "GYB_Shop", function(victim) Shop.Close(victim) end)
hook.Add("GYB_RoundStateChanged", "GYB_Shop", function(old, new)
	if new ~= "ENDED" and new ~= "WAITING" and new ~= "PREP" then return end
	for _, ply in ipairs(player.GetAll()) do Shop.Close(ply) end
end)

-- Buying ------------------------------------------------------------------------------------------

-- Takes the money, or tells the player why not.
local function Pay(ply, price)
	if GYB.Money.Spend(ply, price) then return true end
	Result(ply, false, string.format("Not enough money: this costs $%d", price))
	return false
end

local function BuyBundle(ply)
	local room = GYB.Items.Room(ply)
	if room < GYB.Config.ShopBundleSize then return Result(ply, false, "You can't hold more cards this match") end
	local batch = GYB.Items.RollBatch(GYB.Config.ShopBundleSize)
	if #batch == 0 then return Result(ply, false, "No cards are switched on") end
	if not Pay(ply, GYB.Config.ShopBundlePrice) then return end
	GYB.Items.GiveCards(ply, batch)
	Result(ply, true, string.format("Bought %d cards", #batch))
	GYB.Log("%s bought a bundle of %d cards", ply:Nick(), #batch)
end

local function BuyItem(ply, id)
	local item = GYB.Items.Get(id)
	if not item or not GYB.Items.IsOn(item) then return Result(ply, false, "That card isn't for sale") end
	if GYB.Items.Room(ply) < 1 then return Result(ply, false, "You can't hold more cards this match") end
	local price = GYB.Config.ShopItemPrices[item.tier]
	if not Pay(ply, price) then return end
	GYB.Items.GiveCards(ply, { item })
	Result(ply, true, "Bought " .. item.name)
	GYB.Log("%s bought %s for $%d", ply:Nick(), item.id, price)
end

-- Weapon code may be Workshop code: ask it safely. Nil if it errors.
local function Ask(wep, method)
	local ok, value = pcall(wep[method], wep)
	if ok and isnumber(value) then return value end
	return nil
end

-- What a refill would change: ammo types below their target, and clips that aren't full.
local function RefillPlan(ply)
	local targets, clips = {}, {}
	local function Want(ammoType, amount)
		if ammoType and ammoType >= 0 then targets[ammoType] = math.max(targets[ammoType] or 0, amount) end
	end
	for _, wep in ipairs(ply:GetWeapons()) do
		if IsValid(wep) and wep:GetClass() ~= "weapon_physgun" then
			local size = Ask(wep, "GetMaxClip1") or -1
			local primary = Ask(wep, "GetPrimaryAmmoType")
			if size > 0 then
				Want(primary, size * GYB.Config.ShopAmmoClips)
				if primary and primary >= 0 and (Ask(wep, "Clip1") or size) < size then clips[#clips + 1] = { wep, size } end
			else
				Want(primary, GYB.Config.ShopAmmoSingles)  -- grenades, mines, rockets
			end
			Want(Ask(wep, "GetSecondaryAmmoType"), GYB.Config.ShopAmmoSingles)
		end
	end
	local ammo = {}
	for ammoType, amount in pairs(targets) do
		if ply:GetAmmoCount(ammoType) < amount then ammo[ammoType] = amount end
	end
	return ammo, clips
end

local function BuyAmmo(ply)
	local ammo, clips = RefillPlan(ply)
	if next(ammo) == nil and #clips == 0 then return Result(ply, false, "Your ammo is already full") end
	if not Pay(ply, GYB.Config.ShopAmmoPrice) then return end
	for ammoType, amount in pairs(ammo) do ply:SetAmmo(amount, ammoType) end
	for _, c in ipairs(clips) do
		if IsValid(c[1]) then pcall(c[1].SetClip1, c[1], c[2]) end
	end
	ply:EmitSound("items/ammo_pickup.wav")
	Result(ply, true, "Ammo refilled")
end

local function BuyBuilding(ply, id)
	local info = GYB.Buildings.Get(id)
	local price = GYB.Config.ShopBuildingPrices[id]
	if not info or not price then return Result(ply, false, "That building isn't for sale") end
	if id == "shop" and GYB.Buildings.HasShop(ply) then return Result(ply, false, "You already have a shop") end
	if not Pay(ply, price) then return end
	GYB.Buildings.AddBought(ply, id, price)
	Result(ply, true, string.format("Bought: %s (place it from your Buildings tab)", info.name))
	GYB.Log("%s bought a building: %s for $%d", ply:Nick(), id, price)
end

net.Receive("GYB_ShopBuy", function(len, ply)
	if not IsValid(ply) or not ply:IsPlayer() then return end
	if CurTime() < (ply.GYB_NextShopBuy or 0) then return end
	ply.GYB_NextShopBuy = CurTime() + BUY_WAIT

	local kind = net.ReadString()
	local id = net.ReadString()
	if #id > MAX_ID_LENGTH then return end
	if not CanShop(ply) then return Result(ply, false, "You can't buy right now") end

	if kind == "building" and id == "shop" then
		if not GYB.Build.BuilderBoss(ply) then return Result(ply, false, "Switch to build mode to buy a shop") end
		return BuyBuilding(ply, id)
	end
	if not AtShop(ply, ply.GYB_Shop) then
		Shop.Close(ply)
		return Result(ply, false, "Go to your shop first")
	end

	if kind == "bundle" then
		BuyBundle(ply)
	elseif kind == "item" then
		BuyItem(ply, id)
	elseif kind == "ammo" then
		BuyAmmo(ply)
	elseif kind == "building" then
		BuyBuilding(ply, id)
	end
end)
