-- All tunable settings live here. Change a number, restart the map, done.

GYB.Config = {
	-- Players
	MinPlayers = 2,          -- a round starts once this many players are on
	MaxPlayers = 8,          -- not a hard limit: used to judge whether a map has enough spawn spots (more players share)

	-- Match timing (seconds): one prep, then one fight, then the end pause.
	PrepTime = 180,          -- building the base: everyone and every boss invincible
	FightTime = 1200,        -- the fight (20 minutes); at its end the boss health decides
	FightCycle = 300,        -- every this long in the fight: salary, and the dealers move
	EndTime = 10,            -- pause before the next match (if only one player is left, they win right away)

	-- Short timers for testing. Admins switch them on with "gyb_testmode 1", off with "gyb_testmode 0".
	TestMode = {
		PrepTime = 10,
		FightTime = 120,
		FightCycle = 30,
		ObjectiveSurviveTime = 30,
		EndTime = 5,
		GuardRespawnTime = 15,
		MethInterval = 8,
	},

	-- Respawning: 5 s, +2 s for every death, max 20 s. Resets every new round.
	RespawnBase = 5,
	RespawnStep = 2,
	RespawnMax = 20,
	RespawnNearBoss = 300,   -- you respawn on a free place within this many units of where your boss stands now

	-- Spawning
	SpawnDistanceShare = 0.33, -- spots try to be at least this share of the map's walkable size apart (1/3)
	SpawnPickFromBest = 5,     -- fallback: random pick among the N farthest candidates, so rounds differ
	SpawnClearance = 40,       -- technical: free space (units, each side) a spot needs, so nobody spawns stuck

	-- Loadout: given at the start of every match. After a death you get back what you had instead.
	Loadout = { "weapon_crowbar", "weapon_pistol" },
	InfiniteAmmo = { Pistol = true },  -- spare ammo of these types never runs out (you still reload the clip)

	-- Lock spawn menu, context menu, physgun, toolgun and noclip during PREP/ACTIVE (admins included)
	LockSandboxTools = true,
	LockedText = "Spawn menu locked during the match",  -- shown by the HUD when Q or C is pressed
	LockedNoticeTime = 2,                               -- seconds the HUD shows LockedText

	-- Bosses: one per player, on their spot, at the start of every match
	BossHealth = 1000,
	BossMaxDamagePerSecond = 200,  -- a boss takes at most this much damage per second, from all attackers together
	DrawMargin = 1,                -- at 20:00, top two bosses less than this many health % apart = draw

	-- Moving your boss: look at a spot and press the key, it walks there and stays
	BossKey = "g",                 -- default key (players change it with the client setting gyb_boss_key, or bind gyb_boss_move)
	BossSpeedShare = 0.6,          -- boss walking speed as a share of a player's walking speed
	BossOrderRate = 4,             -- anti-spam, not a cooldown: at most this many move orders per second per player
	BossOrderOkText = "Your boss is on its way",     -- shown by the HUD when an order is accepted
	BossOrderFailText = "Your boss can't go there",  -- shown by the HUD when the spot can't be reached
	-- Each boss gets a random one of these (HL2 citizens). Missing models are skipped. HL2 has no group01 female_05.
	BossModels = {
		"models/humans/group01/male_01.mdl", "models/humans/group01/male_02.mdl", "models/humans/group01/male_03.mdl",
		"models/humans/group01/male_04.mdl", "models/humans/group01/male_05.mdl", "models/humans/group01/male_06.mdl",
		"models/humans/group01/male_07.mdl", "models/humans/group01/male_08.mdl", "models/humans/group01/male_09.mdl",
		"models/humans/group01/female_01.mdl", "models/humans/group01/female_02.mdl", "models/humans/group01/female_03.mdl",
		"models/humans/group01/female_04.mdl", "models/humans/group01/female_06.mdl", "models/humans/group01/female_07.mdl",
	},

	-- Building (prep only): hold Q for the build menu, place wood near your own boss. Placed wood starts frozen; your physgun moves it (prep) as in Sandbox.
	BuildMaxProps = 50,            -- wood props per player per match
	BuildRadius = 500,             -- a prop must be within this many units of your boss (where it stands now)
	GridBoxSize = 1600,            -- side of the square around your spawn spot where you can also build (boss near or not)
	GridSize = 40,                 -- size of a grid square (units), the small crate's width (wood_crate001a is 40.5 x 40.3): snapping (Alt) and the grid lines (H)
	BuildReach = 250,              -- how far from your eyes you can place a prop (the ghost follows your aim up to here)
	BuildOverlap = 2,              -- a prop may overlap walls and other props by this many units on each side (never players or bosses)
	BuildPropHealth = 200,         -- every wood prop: breaks after this much damage, only in the fight (never in prep)
	-- The wood tab's starting list: id (never change it once used), name, model, size word. HL2 / GMod base models only.
	-- Admins change the list in the item menu; the saved list (data/gotyouboss/props.json) then replaces this one.
	PropListMax = 30,              -- props in the list at most
	PropSmallMax = 45,             -- an added prop is "Small" up to this longest side (units)
	PropLargeOver = 120,           -- and "Large" above this one; in between "Medium"
	BuildProps = {
		{ id = "crate_small", name = "Crate (small)",  model = "models/props_junk/wood_crate001a.mdl",              size = "Small" },
		{ id = "crate_large", name = "Crate (large)",  model = "models/props_junk/wood_crate002a.mdl",              size = "Large" },
		{ id = "pallet",      name = "Pallet",         model = "models/props_junk/wood_pallet001a.mdl",             size = "Medium" },
		{ id = "board",       name = "Board",          model = "models/props_phx/construct/wood/wood_boardx2.mdl",  size = "Medium" },
		{ id = "panel",       name = "Panel",          model = "models/props_phx/construct/wood/wood_panel2x2.mdl", size = "Medium" },
		{ id = "wall",        name = "Wall",           model = "models/props_phx/construct/wood/wood_panel2x4.mdl", size = "Large" },
		{ id = "fence_short", name = "Fence (short)",  model = "models/props_wasteland/wood_fence02a.mdl",          size = "Medium" },
		{ id = "fence_long",  name = "Fence (long)",   model = "models/props_wasteland/wood_fence01a.mdl",          size = "Large" },
		{ id = "barricade",   name = "Barricade",      model = "models/props_wasteland/barricade001a.mdl",          size = "Medium" },
		{ id = "door",        name = "Door",           model = "models/props_c17/door01_left.mdl",                  size = "Medium" },
	},

	-- Boss guards (every match): rebels that roam around each boss and defend it. Never attack bosses.
	GuardCount = 2,                       -- guards per boss at the same time
	GuardHealth = 100,                    -- like a player
	GuardWeapons = { "weapon_smg1", "weapon_shotgun", "weapon_ar2" },  -- each guard gets a random one
	GuardRoamRadius = 300,                -- they keep walking around within this many units of their boss
	GuardRespawnTime = 120,               -- a dead guard comes back after this many seconds (while its boss stands)

	-- Objectives (sv_objectives.lua): different random ones per player per match.
	ObjectiveCount = 3,
	ObjectiveReward = 200,
	ObjectiveSurviveTime = 300,           -- "survive": this long in the fight without dying (a death starts over)
	Objectives = {
		{ id = "boss_damage", text = "Deal boss damage",   goal = 100 },
		{ id = "kills",       text = "Kill players",       goal = 5 },
		{ id = "meth",        text = "Sell meth",          goal = 5 },
		{ id = "boss_kill",   text = "Destroy a boss",     goal = 1 },
		{ id = "wood",        text = "Build wood",         goal = 20 },
		{ id = "survive",     text = "Survive 5 minutes",  goal = 1 },
		{ id = "building",    text = "Destroy a building", goal = 1 },
	},

	-- Shop (sv_shop.lua): E on your own shop building.
	ShopBundlePrice = 150,
	ShopBundleSize = 5,                   -- random different cards, same chances as the start cards
	ShopItemPrices = { 50, 100, 200, 400 },  -- one chosen card: Common / Rare / Epic / Legendary
	ShopAmmoPrice = 25,                   -- refills the weapons you carry:
	ShopAmmoClips = 3,                    -- spare ammo up to this many clips,
	ShopAmmoSingles = 3,                  -- or this many grenades / mines / rockets / alt-fire rounds
	ShopBuildingPrices = { tower = 150, meth = 100, shop = 200 },  -- a new shop is bought in the build menu

	-- Money (sv_money.lua): reset every match.
	MoneyStart = 500,
	MoneySalary = 100,                    -- every FightCycle of the fight, while your boss stands
	MoneyPerKill = 50,                    -- also kills by your guards and items
	MoneyPerBossDamage = 0.1,             -- per point of damage on an enemy boss ($1 per 10)

	-- Buildings (sh_buildings.lua): placed like wood, don't count toward BuildMaxProps.
	BuildingGive = { shop = 1, meth = 2, tower = 1 },  -- free ones per match
	BuildingHealth = 500,                 -- one shared health per building; damage only in the fight
	MethInterval = 40,                    -- seconds between a meth station's packages
	MethPackagesMax = 3,                  -- uncollected packages a station holds
	MethCarryMax = 5,                     -- meth packages you can carry (cash has no limit)
	MethPrice = 250,                      -- cash a dealer pays per package
	DealerCount = 2,                      -- new random spots every prep
	DealerModel = "models/odessa.mdl",
	MethExplosionDamage = 120,            -- a destroyed meth station explodes with this strength

	-- Talking to guards (sv_guardorders.lua)
	GuardTalkRange = 160,                 -- walk further than this from the guard and the talk ends
	GuardFollowDistance = 150,            -- a following guard comes this close

	-- Item pool (sv_itempool.lua): installed Workshop weapons, entities and vehicles. Found ones start OFF.
	PoolNewTier = 1,                      -- rarity of a newly found item (1 = Common)
	PoolBlacklist = {                     -- classes that never become items (sandbox tools)
		weapon_physgun = true, gmod_tool = true, gmod_camera = true,
	},

	-- Items (every prep: new random items on top of the ones you still have; the list itself is in sh_items.lua)
	ItemCount = 5,                        -- new random items every player gets each prep (no duplicates in one batch)
	ItemRarityChances = { 50, 30, 15, 5 }, -- % chance per item for Common / Rare / Epic / Legendary
}
