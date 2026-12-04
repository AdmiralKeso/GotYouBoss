-- Building in prep: placing wood props near your own boss (the client menu and ghost are cl_buildmenu.lua /
-- cl_buildghost.lua). The server checks every request again; the client only shows and asks.
--
-- Contract:
--   client -> server  net "GYB_BuildPlace":  String propId, Vector pos, Angle ang (full angle, tilt clamped to MAX_TILT)
--   server -> player  net "GYB_BuildResult": UInt(3)  1 OK · 2 OUT OF RANGE · 3 BLOCKED · 4 FULL · 5 NOT NOW
--   ply NW2Int    "GYB_BuildCount": props of this player in this match
--   ply NW2Vector "GYB_BossPos":    where the player's boss stands now, (0,0,0) without a boss
--   ply NW2Vector "GYB_BoxCenter":  centre of the player's grid box (their spawn spot), (0,0,0) without one
--                                   (waiting, spectator). A square of GYB.Config.GridBoxSize, world-axis aligned, any height.
--   prop NW2Entity "GYB_Owner" + prop.GYB_Owner = Round.Key(owner)

GYB.Build = GYB.Build or {}
local Build = GYB.Build

util.AddNetworkString("GYB_BuildPlace")
util.AddNetworkString("GYB_BuildResult")

local RESULT_OK = 1
local RESULT_RANGE = 2
local RESULT_BLOCKED = 3
local RESULT_FULL = 4
local RESULT_NOT_NOW = 5

-- Technical, not gameplay.
local REACH_SLACK = 20         -- on top of Config.BuildReach, for lag
local MAX_REQUESTS = 8         -- anti-spam: place requests per second per player
local MAX_ID_LENGTH = 64       -- longer prop ids are junk
local SKIN = 2                 -- the player/boss check uses a box this much smaller on every side, so just touching is fine
local FLOOR_LIFT = 4           -- the world/prop check starts this much higher still, so the floor a prop stands on never counts
local BOSS_POS_INTERVAL = 0.5  -- how often GYB_BossPos is updated
local SPAWN_LIFT = 2           -- placed items (sv_items.lua) start this much above the ghost; wood is placed exactly on it
local MAX_TILT = 45            -- degrees from upright a prop may lean on a slope; steeper is placed upright

-- Props per player key (Round.Key) in this match.
Build.Counts = Build.Counts or {}

local function SetCount(ply, key, count)
	Build.Counts[key] = count
	if IsValid(ply) then ply:SetNW2Int("GYB_BuildCount", count) end
end

local function PlayerByKey(key)
	for _, ply in ipairs(player.GetAll()) do
		if GYB.Round.Key(ply) == key then return ply end
	end
	return nil
end

local function SendResult(ply, result)
	net.Start("GYB_BuildResult")
	net.WriteUInt(result, 3)
	net.Send(ply)
end

-- Anti-spam: at most MAX_REQUESTS in the last second. Not a gameplay cooldown.
local function WithinRate(ply)
	local now, kept = CurTime(), {}
	for _, t in ipairs(ply.GYB_BuildTimes or {}) do
		if now - t < 1 then kept[#kept + 1] = t end
	end
	ply.GYB_BuildTimes = kept
	if #kept >= MAX_REQUESTS then return false end
	kept[#kept + 1] = now
	return true
end

local function IsFiniteVector(v)
	for _, n in ipairs({ v.x, v.y, v.z }) do
		if n ~= n or n == math.huge or n == -math.huge then return false end
	end
	return true
end

-- The model's box, `shrink` units smaller on every side (and `lift` more at its bottom, along its own up axis), turned by
-- `ang` and cut into small cells. Returns { {center, half}, ... }: world-aligned boxes around `pos`.
-- A hull trace is always world-aligned, and one box around a turned prop is far too wide (41% at 45° yaw),
-- which pushed it into neighbours it only touched. So:
-- - upright (yaw only): columns of at most CELL across; each overshoots by at most CELL/2 × 0.41 (< 2 units).
-- - tilted (on a slope): cubes of about CELL, each checked with the largest world-aligned box that fits INSIDE it,
--   so a cell never reaches past the prop; small gaps between cells only make it a little more forgiving.
local CELL = 8
local MAX_CELLS = 512          -- a long tilted fence gets bigger cells instead of thousands of traces
local UPRIGHT_DOT = math.cos(math.rad(0.5))

local function Cells(count)
	return math.max(1, math.ceil(count))
end

local function TurnedCells(pos, mins, maxs, ang, shrink, lift)
	local lo = Vector(mins.x + shrink, mins.y + shrink, mins.z + shrink + lift)
	local hi = Vector(maxs.x - shrink, maxs.y - shrink, maxs.z - shrink)
	-- Very thin models (boards): never turn the box inside out.
	for _, axis in ipairs({ "x", "y", "z" }) do
		if lo[axis] > hi[axis] then
			local mid = (lo[axis] + hi[axis]) / 2
			lo[axis], hi[axis] = mid, mid
		end
	end
	local size = hi - lo
	local cells = {}

	if ang:Up().z >= UPRIGHT_DOT then
		local rad = math.rad(ang.y)
		local c, s = math.abs(math.cos(rad)), math.abs(math.sin(rad))
		local nx, ny = Cells(size.x / CELL), Cells(size.y / CELL)
		local hx, hy, hz = size.x / nx / 2, size.y / ny / 2, size.z / 2
		local half = Vector(c * hx + s * hy, s * hx + c * hy, hz)
		local yawOnly = Angle(0, ang.y, 0)
		for i = 0, nx - 1 do
			for j = 0, ny - 1 do
				local center = Vector(lo.x + (2 * i + 1) * hx, lo.y + (2 * j + 1) * hy, lo.z + hz)
				center:Rotate(yawOnly)
				cells[#cells + 1] = { center = pos + center, half = half }
			end
		end
		return cells
	end

	local cell = CELL
	local nx, ny, nz = Cells(size.x / cell), Cells(size.y / cell), Cells(size.z / cell)
	while nx * ny * nz > MAX_CELLS do
		cell = cell * 1.5
		nx, ny, nz = Cells(size.x / cell), Cells(size.y / cell), Cells(size.z / cell)
	end
	local h = { size.x / nx / 2, size.y / ny / 2, size.z / nz / 2 }
	-- The prop's own axes in the world (Source: local y points left).
	local axes = { ang:Forward(), -ang:Right(), ang:Up() }
	-- Largest world-aligned cube inside one turned cell (a flattened thin board gives 0: point checks on its plane).
	local a = math.huge
	for k = 1, 3 do
		local v = axes[k]
		a = math.min(a, h[k] / (math.abs(v.x) + math.abs(v.y) + math.abs(v.z)))
	end
	local half = Vector(a, a, a)
	for i = 0, nx - 1 do
		for j = 0, ny - 1 do
			for k = 0, nz - 1 do
				local center = Vector(lo.x + (2 * i + 1) * h[1], lo.y + (2 * j + 1) * h[2], lo.z + (2 * k + 1) * h[3])
				center:Rotate(ang)
				cells[#cells + 1] = { center = pos + center, half = half }
			end
		end
	end
	return cells
end

-- Free spot, two checks on the model box turned by `ang`. True if free.
-- 1. World and other props: small overlaps are fine (Config.BuildOverlap on every side), and the floor never counts.
-- 2. Players (the placer too) and bosses: no overlap at all (SKIN only), so nobody is launched or stuck by a new prop.
local function IsFree(ent, pos, mins, maxs, ang)
	for _, cell in ipairs(TurnedCells(pos, mins, maxs, ang, GYB.Config.BuildOverlap, FLOOR_LIFT)) do
		local tr = util.TraceHull({
			start = cell.center,
			endpos = cell.center,
			mins = -cell.half,
			maxs = cell.half,
			mask = MASK_SOLID,
			filter = ent,
		})
		if tr.Hit or tr.StartSolid then return false end
	end

	for _, cell in ipairs(TurnedCells(pos, mins, maxs, ang, SKIN, 0)) do
		for _, other in ipairs(ents.FindInBox(cell.center - cell.half, cell.center + cell.half)) do
			local blocks
			if other:IsPlayer() then
				blocks = other:Alive() and other:GetObserverMode() == OBS_MODE_NONE
			else
				blocks = other:GetClass() == "npc_gyb_boss" and not other.GYB_Dead
			end
			if blocks then return false end
		end
	end
	return true
end

-- Who may build right now. Returns their boss, or nil.
local function BuilderBoss(ply)
	-- Prep: always. Fight: only in build mode (sv_mode.lua).
	if GYB.Round.State ~= "PREP" and not GYB.Mode.IsBuilding(ply) then return nil end
	if not ply:Alive() or ply:GetObserverMode() ~= OBS_MODE_NONE then return nil end
	if not GYB.Round.IsParticipant(ply) or GYB.Bosses.IsDestroyed(ply) then return nil end
	return GYB.Bosses.Get(ply)
end

-- The ghost sends the full angle: tilted to the surface it rests on, turned by the player around that normal.
-- Steeper than MAX_TILT from upright counts as upright (same yaw).
local function PlaceAngle(ang)
	ang = Angle(math.NormalizeAngle(ang.p), math.NormalizeAngle(ang.y), math.NormalizeAngle(ang.r))
	local tilt = math.deg(math.acos(math.Clamp(ang:Up().z, -1, 1)))
	if tilt > MAX_TILT then return Angle(0, ang.y, 0) end
	return ang
end

-- The player's grid box is centred on their spawn spot. Nil when they have none: waiting, not in this match, or
-- spectating because their boss is destroyed.
local function BoxCenter(ply)
	if GYB.Round.State == "WAITING" then return nil end
	if not GYB.Round.IsParticipant(ply) or GYB.Bosses.IsDestroyed(ply) then return nil end
	return GYB.Spawns.GetSpot(ply)
end

local function InBox(ply, pos)
	local center = BoxCenter(ply)
	if not center then return false end
	local half = GYB.Config.GridBoxSize / 2
	return math.abs(pos.x - center.x) <= half and math.abs(pos.y - center.y) <= half
end

-- Range and free-spot check for a box placed with the ghost (buildings, sv_buildings.lua; wood and items through
-- CheckSpot). Returns nil if the spot is fine, else RESULT_RANGE / RESULT_BLOCKED (the same codes in GYB_BuildResult
-- and GYB_ItemResult). `filter`: ignored by the traces.
local function CheckBox(ply, boss, pos, ang, mins, maxs, filter)
	-- Near your boss (where it stands now), or anywhere inside your grid box. Inside the box there is no reach limit
	-- (top-down building); outside it the spot must also be within BuildReach of your eyes.
	if not InBox(ply, pos) then
		if pos:Distance(boss:GetPos()) > GYB.Config.BuildRadius then return RESULT_RANGE end
		if pos:Distance(ply:EyePos()) > GYB.Config.BuildReach + REACH_SLACK then return RESULT_RANGE end
	end

	if not IsFree(filter, pos, mins, maxs, ang) then return RESULT_BLOCKED end
	return nil
end

-- `ent` is created with its model set but not spawned yet.
local function CheckSpot(ply, boss, ent, pos, ang)
	return CheckBox(ply, boss, pos, ang, ent:OBBMins(), ent:OBBMaxs(), ent)
end

-- Shared with sv_items.lua (same rules for placing items as for wood).
Build.WithinRate = WithinRate
Build.IsFiniteVector = IsFiniteVector
Build.BuilderBoss = BuilderBoss
Build.PlaceAngle = PlaceAngle
Build.CheckSpot = CheckSpot
Build.CheckBox = CheckBox  -- sv_buildings.lua
Build.InBox = InBox  -- sv_tools.lua: removing wood
Build.SpawnLift = SPAWN_LIFT

-- New wood is frozen (owner): exactly where it was put, and no shot, blast or player moves it. Its owner can move it
-- with the physgun (sv_tools.lua), which unfreezes it as in Sandbox.
local function Freeze(ent)
	if not IsValid(ent) then return end
	local phys = ent:GetPhysicsObject()
	if IsValid(phys) then phys:EnableMotion(false) end
end

local function Place(ply, propId, pos, ang)
	local boss = BuilderBoss(ply)
	local prop = GYB.PropList.Get(propId)  -- the current list (sv_proplist.lua); missing models are refused
	if not boss or not prop or not util.IsValidModel(prop.model) then return RESULT_NOT_NOW end

	local key = GYB.Round.Key(ply)
	if (Build.Counts[key] or 0) >= GYB.Config.BuildMaxProps then return RESULT_FULL end

	ang = PlaceAngle(ang)
	local ent = ents.Create("prop_physics")
	if not IsValid(ent) then return RESULT_NOT_NOW end
	ent:SetModel(prop.model)
	local refused = CheckSpot(ply, boss, ent, pos, ang)
	if refused then
		ent:Remove()
		return refused
	end

	ent:SetPos(pos)  -- exactly where the ghost is
	ent:SetAngles(ang)
	ent:Spawn()
	ent:Activate()
	Freeze(ent)

	ent.GYB_Owner = key
	ent.GYB_BuildMatch = GYB.Round.MatchStartedAt
	ent.GYB_WoodHP = GYB.Config.BuildPropHealth  -- our own health, the same for every wood model (see "Prop health")
	ent:SetNW2Entity("GYB_Owner", ply)
	SetCount(ply, key, (Build.Counts[key] or 0) + 1)
	hook.Run("GYB_WoodPlaced", ply)  -- sv_objectives.lua
	return RESULT_OK
end

net.Receive("GYB_BuildPlace", function(len, ply)
	if not IsValid(ply) or not ply:IsPlayer() then return end
	if not WithinRate(ply) then return end

	local propId = net.ReadString()
	local pos = net.ReadVector()
	local ang = net.ReadAngle()
	if #propId > MAX_ID_LENGTH or not IsFiniteVector(pos) or not IsFiniteVector(Vector(ang.p, ang.y, ang.r)) then return end

	SendResult(ply, Place(ply, propId, pos, ang))
end)

-- A prop going away (any reason) gives its owner the slot back. Props from an earlier match don't count.
hook.Add("EntityRemoved", "GYB_BuildCount", function(ent)
	local key = ent.GYB_Owner
	if key == nil or ent.GYB_BuildMatch ~= GYB.Round.MatchStartedAt then return end
	ent.GYB_Owner = nil
	local count = math.max(0, (Build.Counts[key] or 0) - 1)
	local ply = isentity(key) and key or PlayerByKey(key)
	SetCount(ply, key, count)
end)

-- Prop health -------------------------------------------------------------------------------------
-- Wood keeps its own health (GYB_WoodHP), never the model's: HL2 models break at very different health, or never.
-- Prep (and outside the fight): no damage at all, not even the push of a blast. Fight: anyone's damage counts,
-- the owner's too, explosions with their normal falloff. At 0 it splinters (clientside gibs, if the model has any)
-- with a wood sound, and is gone; EntityRemoved above gives the slot back.

local BREAK_SOUNDS = {
	"physics/wood/wood_crate_break1.wav", "physics/wood/wood_crate_break2.wav", "physics/wood/wood_crate_break3.wav",
	"physics/wood/wood_crate_break4.wav", "physics/wood/wood_crate_break5.wav",
}

local function BreakWood(ent, force)
	if ent.GYB_Broken then return end
	ent.GYB_Broken = true
	ent:EmitSound(BREAK_SOUNDS[math.random(#BREAK_SOUNDS)])
	ent:GibBreakClient(force or vector_origin)  -- splinters for everyone; models without gibs just vanish
	ent:Remove()
end

hook.Add("EntityTakeDamage", "GYB_WoodHealth", function(target, dmg)
	if not IsValid(target) or target.GYB_WoodHP == nil then return end
	if GYB.Round.State ~= "ACTIVE" or target.GYB_Broken then return true end

	target.GYB_WoodHP = target.GYB_WoodHP - dmg:GetDamage()
	if target.GYB_WoodHP <= 0 then
		BreakWood(target, dmg:GetDamageForce())
		return true
	end
	-- The model's own health never drops (so it never breaks on its own), but the hit still pushes the prop.
	dmg:SetDamage(0)
end)

-- New match: everyone starts at 0 (the map cleanup already removed the old props).
hook.Add("GYB_MatchStarting", "GYB_Build", function()
	Build.Counts = {}
	for _, ply in ipairs(player.GetAll()) do ply:SetNW2Int("GYB_BuildCount", 0) end
end)

-- Joining or reconnecting mid-match: their own count (0 if they never built).
hook.Add("PlayerInitialSpawn", "GYB_BuildCount", function(ply)
	ply:SetNW2Int("GYB_BuildCount", Build.Counts[GYB.Round.Key(ply)] or 0)
end)

-- Where each player's boss stands and where their grid box is, for the build zone ring, box edge and range line.
timer.Create("GYB_BuildBossPos", BOSS_POS_INTERVAL, 0, function()
	for _, ply in ipairs(player.GetAll()) do
		local boss = GYB.Bosses.Get(ply)
		ply:SetNW2Vector("GYB_BossPos", IsValid(boss) and boss:GetPos() or vector_origin)
		ply:SetNW2Vector("GYB_BoxCenter", BoxCenter(ply) or vector_origin)
	end
end)
