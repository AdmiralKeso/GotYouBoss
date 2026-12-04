-- Buildings (sprint 7 step 2): what they are made of, shared by server (sv_buildings.lua) and client (build menu,
-- ghost). Base GMod / HL2 models only.
-- Each: id, name, give (free ones per match), info (three short lines for the build menu), parts = { { model, pos, ang } } relative to the building's origin
-- (middle of its footprint, on the floor; placed with yaw only), mins / maxs = the whole building's local box.
-- A part with keeper = true is a person standing there (not an AI): it plays `anim` and gets a person-sized box.

GYB.Buildings = GYB.Buildings or {}
local Buildings = GYB.Buildings

local PANEL_2X2 = "models/props_phx/construct/wood/wood_panel2x2.mdl"  -- 95.5 x 95.5 x 3.5, origin off centre
local PANEL_2X4 = "models/props_phx/construct/wood/wood_panel2x4.mdl"  -- 95.5 wide (x) x 190 long (y)
local BOARD = "models/props_phx/construct/wood/wood_boardx2.mdl"       -- 95.5 long
local TABLE = "models/props_c17/furnituretable002a.mdl"                -- 40 x 68 x 37, origin in the middle

local function Part(model, x, y, z, ang)
	return { model = model, pos = Vector(x, y, z), ang = ang or Angle(0, 0, 0) }
end

local UPRIGHT = Angle(-90, 0, 0)       -- a board stood on its end
local RAMP = Angle(0, -90, -30.66)     -- the long panel running down towards +x

-- A table with goods on it and a shopkeeper standing behind it; the customer side is +x. (Owner.)
local KEEPER = {
	model = "models/humans/group01/male_02.mdl", pos = Vector(-21, 0, 0), ang = Angle(0, 0, 0),
	keeper = true, anim = "idle_subtle",
}
local SHOP = {
	Part(TABLE, 16, 0, 18.4),
	KEEPER,
	Part("models/items/healthkit.mdl", 13, -22, 37.6),
	Part("models/items/boxmrounds.mdl", 14, 21, 37.6),
	Part("models/items/battery.mdl", 26, 4, 37.6),
	Part("models/weapons/w_smg1.mdl", 8, -2, 37.9, Angle(0, 90, 90)),  -- lying on its side
}

-- A table with lab bits and a gas tank beside it.
local METH = {
	Part(TABLE, 0, 0, 18.4),
	Part("models/props_lab/crematorcase.mdl", 0, 14, 37.6),
	Part("models/props_lab/jar01a.mdl", 6, -12, 45.1),
	Part("models/props_junk/metal_paintcan001a.mdl", -4, -25, 44.2),
	Part("models/props_junk/propane_tank001a.mdl", 0, 42, 18),
}

-- A platform 99 units up on four posts, with a ramp (about 31 degrees, walkable) on the +x side.
local TOWER = {
	Part(BOARD, -40.05, 40, 71.5, UPRIGHT), Part(BOARD, -40.05, -40, 71.5, UPRIGHT),
	Part(BOARD, -120.05, 40, 71.5, UPRIGHT), Part(BOARD, -120.05, -40, 71.5, UPRIGHT),
	Part(PANEL_2X2, -58.05, -23.7, 95.5),
	Part(PANEL_2X4, -15.2, -23.75, 83.75, RAMP),
}

local HEALTH = string.format("%d health", GYB.Config.BuildingHealth)

Buildings.List = {
	{ id = "shop", name = "Shop", give = GYB.Config.BuildingGive.shop, parts = SHOP,
		info = { "Buy cards, ammo and buildings", "Cheap prices", HEALTH },
		mins = Vector(-37, -34.5, 0), maxs = Vector(36.5, 34.5, 72) },
	{ id = "meth", name = "Meth station", give = GYB.Config.BuildingGive.meth, parts = METH,
		info = { string.format("Makes a package every %d s", GYB.Config.MethInterval), "Sell it to the dealer for a profit", HEALTH },
		mins = Vector(-20, -34.5, 0), maxs = Vector(20.5, 47, 64) },
	{ id = "tower", name = "Watchtower", give = GYB.Config.BuildingGive.tower, parts = TOWER,
		info = { "Shoot from above your base", "Walk up the ramp", HEALTH },
		mins = Vector(-129.6, -47.8, 0), maxs = Vector(129.6, 47.8, 99) },
}

local byId = {}
for _, b in ipairs(Buildings.List) do byId[b.id] = b end

function Buildings.Get(id)
	return byId[id]
end
