-- Ghost placement (design: design/hud/build-menu.md v2.2). A see-through copy of the picked prop or item follows your aim.
-- Left click asks the server to place it, right click cancels, Shift + mouse wheel rotates. In your box: Alt snaps to the grid, H shows grid lines. Only you see the ghost.
-- Local checks (range, full) only change what you see; the server has the final say.
-- Items (step 2b) use the same ghost: one confirm ends placement (single use); weapons are taken without a ghost.

GYB = GYB or {}
GYB.Build = GYB.Build or {}

local BOX_COLOR = Color(15, 15, 20, 220)
local WHITE = Color(255, 255, 255)
local DIM = Color(255, 255, 255, 170)
local RING_COLOR = Color(255, 255, 255, 140)
local DENY_SOUND = "buttons/button10.wav"

local ROTATE_STEP = 15 -- degrees per wheel notch while Shift is held (lead's step size)
local CLICK_GAP = 0.125 -- seconds between place/use requests: at most 8 per second, the server's rate limit
local REFUSE_TIME = 0.5 -- seconds a refusal's red flash and label stay; each new refusal restarts it (owner: spammable)
local RING_SEGMENTS = 64 -- every other one is drawn, so the ring looks dashed
local BOX_SIDE_SEGMENTS = 16 -- pieces per side of the grid box outline, so it follows the ground
local BOX_RETRACE = 1 -- seconds between re-tracing the outline onto the ground
local SNAP_STEP = 90 -- Shift + wheel step while snapping, so walls stay square
local SNAP_FLUSH = 1.5 -- units: the step-back margin a snap may take back, so you end up flush
local SNAP_LIFT = 24 -- units above the aimed spot from which a snapped ghost drops back onto the surface
local MIN_CELL = 8 -- smallest grid cell on an axis, for very thin props (boards)
local LINE_SAMPLE = 64 -- grid lines follow the ground in pieces of about this length
local LINE_TRACES = 150 -- ground traces per frame while the lines are being built, so there's no hitch
local THIN_CELL = 16 -- cells smaller than this: only every 2nd line is drawn
local LINE_NEAR, LINE_FAR = 300, 900 -- lines are bright within the first distance and faintest past the second
local LINE_COLORS = { Color(255, 255, 255, 110), Color(255, 255, 255, 65), Color(255, 255, 255, 32) } -- near to far

-- Your toggles, remembered while you stay in the game.
if GYB.Build.SnapOn == nil then GYB.Build.SnapOn = true end -- on by default (owner)
if GYB.Build.LinesOn == nil then GYB.Build.LinesOn = true end
local altWas, hWas = true, true
local SLOPE_MIN_Z = 0.707 -- surface normal z of a 45° slope: steeper surfaces count as walls, the ghost stays upright

-- Server answers (GYB_BuildResult): 1 = OK, the rest are refusals.
local REFUSALS = {
	[2] = "OUT OF RANGE · outside your box and too far from your boss",
	[3] = "BLOCKED · something is in the way",
	[4] = "WOOD FULL · remove a prop first",
	[5] = "NOT NOW · switch to build mode",
}

-- Server answers for items (GYB_ItemResult): 1 = OK, the rest are refusals.
local ITEM_REFUSALS = {
	[2] = "OUT OF RANGE · outside your box and too far from your boss",
	[3] = "BLOCKED · something is in the way",
	[5] = "NOT NOW · switch to build mode",
	[6] = "ALREADY USED",
}
local OK_QUIET = 1 -- after an item OK, ignore "ALREADY USED" from extra clicks still in flight
local ITEM_FALLBACK_MODEL = "models/items/item_item_crate.mdl"

local placing = nil -- { prop, item, ent, yaw, pos, ang, state, dist }
local pendingUse = nil -- { name, placed } of the item use waiting for the server's answer
local wasAttack, wasAttack2 = false, false
local holdAttack2 = false -- keep eating right click after a cancel until it's released
-- After placement ends, keep eating both mouse buttons until they're released and for a short grace
-- window, so the confirming click (or a spam click still coming) never fires your weapon.
local AFTER_GRACE = 0.3
local holdAttack = false
local guardUntil = 0
local nextSend = 0
local sentBuilding = false -- the last place request was a building (GYB_BuildResult 4 means "none left" then)
local lastItemOk = -100
local refuseText, refuseUntil = nil, 0

-- Designed at 1920x1080, scaled to the real screen.
local function S(px)
	return math.Round(px * ScrH() / 1080)
end

local function CreateFonts()
	surface.CreateFont("GYB_Ghost_Main", { font = "Roboto", size = S(22), weight = 700 })
	surface.CreateFont("GYB_Ghost_Keys", { font = "Roboto", size = S(18), weight = 500 })
end
CreateFonts()
hook.Add("OnScreenSizeChanged", "GYB_BuildGhostFonts", CreateFonts)

local function Cfg(key, fallback)
	local v = GYB.Config and GYB.Config[key]
	if v == nil then return fallback end
	return v
end

local function BossPos()
	return GYB.Build.BossPos and GYB.Build.BossPos() or nil
end

-- Your grid box: a world-aligned square around your spawn spot. Returns centre and half size, or nil.
local function GridBox()
	local ply = LocalPlayer()
	if not IsValid(ply) then return nil end
	local center = ply:GetNW2Vector("GYB_BoxCenter", vector_origin)
	if center == vector_origin then return nil end
	return center, Cfg("GridBoxSize", 1600) / 2
end

local function InBox(pos)
	local center, half = GridBox()
	if not center then return false end
	return math.abs(pos.x - center.x) <= half and math.abs(pos.y - center.y) <= half
end

local boxPoints, boxKey, boxNext = nil, nil, 0

-- The outline's points, dropped onto the map (not onto props) and cached for a moment.
local function BoxOutline(center, half)
	local key = tostring(center) .. ":" .. half
	if boxPoints and key == boxKey and CurTime() < boxNext then return boxPoints end
	local corners = { Vector(-half, -half, 0), Vector(half, -half, 0), Vector(half, half, 0), Vector(-half, half, 0) }
	local points = {}
	for side = 1, 4 do
		local from, to = corners[side], corners[side % 4 + 1]
		for i = 0, BOX_SIDE_SEGMENTS - 1 do
			local p = center + LerpVector(i / BOX_SIDE_SEGMENTS, from, to)
			local tr = util.TraceLine({ start = p + Vector(0, 0, 200), endpos = p - Vector(0, 0, 1000), mask = MASK_SOLID_BRUSHONLY })
			local z = (tr.Hit and not tr.StartSolid) and tr.HitPos.z or center.z
			points[#points + 1] = Vector(p.x, p.y, z + 4)
		end
	end
	boxPoints, boxKey, boxNext = points, key, CurTime() + BOX_RETRACE
	return points
end

local function RoundYaw(yaw)
	return (math.Round(yaw / SNAP_STEP) * SNAP_STEP) % 360
end

-- The grid takes the size of the prop you hold (owner): one cell is its footprint at the nearest 90° turn,
-- counted from your box's corner. Returns the cell's X and Y size and the box centre's offset from the origin.
local function Footprint(ent, yaw)
	local mins, maxs = ent:OBBMins(), ent:OBBMaxs()
	local quarter = math.Round(yaw / SNAP_STEP) % 4
	local sizeX, sizeY = maxs.x - mins.x, maxs.y - mins.y
	if quarter % 2 == 1 then sizeX, sizeY = sizeY, sizeX end
	local rad = math.rad(yaw)
	local c, sn = math.cos(rad), math.sin(rad)
	local cx, cy = (mins.x + maxs.x) / 2, (mins.y + maxs.y) / 2
	return math.max(MIN_CELL, sizeX), math.max(MIN_CELL, sizeY), cx * c - cy * sn, cx * sn + cy * c
end

-- Snap the ghost so its footprint fills exactly one cell: neighbours of the same size touch, never overlap.
-- n: the side you stepped back from, or nil; on that axis it snaps away from the neighbour.
-- `point` is where the ghost's origin would be unsnapped (the aimed spot, or the stepped-back one).
-- Returns the footprint centre and the origin's offset from it.
local function SnapFootprint(ent, point, yaw, n)
	local center, half = GridBox()
	local cellX, cellY, offX, offY = Footprint(ent, yaw)
	local function Axis(want, cell, corner, away)
		local cells = (want - cell / 2 - corner) / cell
		local k
		if away and away > 0.5 then
			k = math.ceil(cells - SNAP_FLUSH / cell)
		elseif away and away < -0.5 then
			k = math.floor(cells + SNAP_FLUSH / cell)
		else
			k = math.floor(cells + 0.5)
		end
		return corner + k * cell + cell / 2
	end
	local fx = Axis(point.x + offX, cellX, center.x - half, n and n.x)
	local fy = Axis(point.y + offY, cellY, center.y - half, n and n.y)
	return Vector(fx, fy, point.z), offX, offY
end

local grid = nil -- { key, lines = { points... }, jobs = { {from, to} }, nextJob, point }

-- Grid lines over the whole box (owner), every cell of the held prop's size counted from the box corner (every 2nd
-- line for cells under 16). The ground is traced a bit each frame and cached until the cell size or box changes.
local function GridLines(cellX, cellY)
	local center, half = GridBox()
	if not center then return nil end
	local key = string.format("%.2f:%.2f:%d:%s", cellX, cellY, half, tostring(center))
	if not grid or grid.key ~= key then
		grid = { key = key, lines = {}, jobs = {}, nextJob = 1, point = 0 }
		local x0, y0, size = center.x - half, center.y - half, half * 2
		local stepX = cellX < THIN_CELL and cellX * 2 or cellX
		local stepY = cellY < THIN_CELL and cellY * 2 or cellY
		for i = 0, math.floor(size / stepX) do
			grid.jobs[#grid.jobs + 1] = { Vector(x0 + i * stepX, y0, 0), Vector(x0 + i * stepX, y0 + size, 0) }
		end
		for j = 0, math.floor(size / stepY) do
			grid.jobs[#grid.jobs + 1] = { Vector(x0, y0 + j * stepY, 0), Vector(x0 + size, y0 + j * stepY, 0) }
		end
		grid.pieces = math.max(1, math.ceil(size / LINE_SAMPLE))
	end
	local budget = LINE_TRACES
	while budget > 0 and grid.nextJob <= #grid.jobs do
		local job = grid.jobs[grid.nextJob]
		local line = grid.lines[grid.nextJob] or {}
		grid.lines[grid.nextJob] = line
		local p = LerpVector(grid.point / grid.pieces, job[1], job[2])
		p.z = center.z
		local tr = util.TraceLine({ start = p + Vector(0, 0, 100), endpos = p - Vector(0, 0, 800), mask = MASK_SOLID_BRUSHONLY })
		if tr.Hit and not tr.StartSolid then p.z = tr.HitPos.z end
		p.z = p.z + 2
		line[#line + 1] = p
		budget = budget - 1
		grid.point = grid.point + 1
		if grid.point > grid.pieces then grid.nextJob, grid.point = grid.nextJob + 1, 0 end
	end
	return grid.lines
end

local modelBounds = {} -- model -> { mins, maxs }

-- With no prop held, the lines use the small crate's footprint.
local function DefaultCell()
	for _, prop in ipairs(Cfg("BuildProps", {})) do
		if prop.id == "crate_small" and prop.model then
			if not modelBounds[prop.model] then
				local ent = ClientsideModel(prop.model)
				if not IsValid(ent) then break end
				modelBounds[prop.model] = { ent:OBBMins(), ent:OBBMaxs() }
				ent:Remove()
			end
			local b = modelBounds[prop.model]
			return math.max(MIN_CELL, b[2].x - b[1].x), math.max(MIN_CELL, b[2].y - b[1].y)
		end
	end
	return 40, 40
end

local function InTopDown()
	return GYB.TopDown ~= nil and GYB.TopDown.IsActive ~= nil and GYB.TopDown.IsActive()
end

local qWas, eWas = true, true -- Q / E rotate in top-down

local function Stop()
	if placing and IsValid(placing.ent) then placing.ent:Remove() end
	placing = nil
	holdAttack, guardUntil = true, CurTime() + AFTER_GRACE
end
GYB.Build.StopPlacing = Stop

function GYB.Build.IsPlacing()
	return placing ~= nil
end

-- A person among a building's parts (the shop keeper) would show in the T-pose: give it a standing pose.
local IDLE_SEQUENCES = { "idle_all_01", "LineIdle01", "idle_subtle", "idle" }

local function Pose(model)
	for _, name in ipairs(IDLE_SEQUENCES) do
		local seq = model:LookupSequence(name)
		if seq and seq > 0 then
			model:ResetSequence(seq)
			model:SetCycle(0)
			return true
		end
	end
	return false
end

-- A building's ghost: all its parts, moved as one. It answers like a single model (bounds from the building), so
-- snapping, grid lines and top-down work with it unchanged.
local function BuildingGhost(def)
	local parts = {}
	for _, part in ipairs(def.parts or {}) do
		local model = ClientsideModel(part.model, RENDERGROUP_TRANSLUCENT)
		if IsValid(model) then
			model:SetNoDraw(true)
			parts[#parts + 1] = { posed = Pose(model), ent = model, pos = part.pos or vector_origin, ang = part.ang or angle_zero }
		end
	end
	if #parts == 0 then return nil end
	local ghost = { alive = true, ang = Angle(0, 0, 0) }
	function ghost:IsValid() return self.alive end
	function ghost:OBBMins() return def.mins end
	function ghost:OBBMaxs() return def.maxs end
	function ghost:SetAngles(ang) self.ang = ang end
	function ghost:SetPos(pos)
		for _, p in ipairs(parts) do
			local at, turned = LocalToWorld(p.pos, p.ang, pos, self.ang)
			p.ent:SetPos(at)
			p.ent:SetAngles(turned)
		end
	end
	function ghost:DrawModel()
		for _, p in ipairs(parts) do
			if p.posed then p.ent:SetupBones() end -- moved by hand, so its bones need refreshing
			p.ent:DrawModel()
		end
	end
	function ghost:Remove()
		self.alive = false
		for _, p in ipairs(parts) do
			if IsValid(p.ent) then p.ent:Remove() end
		end
	end
	return ghost
end

local function BuildingLeft(id)
	local ply = LocalPlayer()
	return IsValid(ply) and ply:GetNW2Int("GYB_BLeft_" .. id, 0) or 0
end

-- prop: a wood entry from GYB.Config.BuildProps. item: an entry from GYB.MyItems.Unused() (or nil for wood).
local function Begin(prop, item)
	Stop()
	if not prop or not prop.model or not GYB.Mode.CanBuild() then return end
	local ent = ClientsideModel(prop.model, RENDERGROUP_TRANSLUCENT)
	if not IsValid(ent) then return end
	ent:SetNoDraw(true) -- drawn by hand below, see-through
	placing = { prop = prop, item = item, ent = ent, yaw = LocalPlayer():EyeAngles().y + 180, state = "ok", dist = 0 } -- starts facing you
	wasAttack, wasAttack2 = true, true -- the click that picked the tile is not a place click
	altWas, hWas = true, true -- a key already held isn't a new press
	qWas, eWas = true, true
	refuseText, refuseUntil = nil, 0
end

function GYB.Build.StartPlacing(prop)
	Begin(prop, nil)
end

function GYB.Build.StartBuilding(def)
	Stop()
	if not def or not def.mins or not def.maxs or not GYB.Mode.CanBuild() then return end
	local ghost = BuildingGhost(def)
	if not ghost then return end
	placing = { prop = { id = def.id, name = def.name }, building = def, ent = ghost,
		yaw = LocalPlayer():EyeAngles().y + 180, state = "ok", dist = 0 }
	wasAttack, wasAttack2 = true, true
	altWas, hWas = true, true
	qWas, eWas = true, true
	refuseText, refuseUntil = nil, 0
end

-- Use an item from the ITEMS tab: TAKE sends right away; PLACE starts the ghost with the item's model.
function GYB.Build.UseItem(entry)
	local info = entry and entry.info
	if not info then return end
	if info.take then
		if CurTime() < nextSend then return end
		nextSend = CurTime() + CLICK_GAP
		pendingUse = { name = info.name, placed = false }
		net.Start("GYB_ItemUse")
		net.WriteUInt(entry.index, 8)
		net.WriteBool(false)
		net.SendToServer()
		return
	end
	local model = (info.model and info.model ~= "") and info.model or ITEM_FALLBACK_MODEL
	Begin({ id = info.id, name = info.name, model = model }, entry)
end

-- Move the ghost to where you aim and work out its local state.
local function Update()
	local ply = LocalPlayer()
	local ent = placing.ent
	local reach = Cfg("BuildReach", 250)
	if GYB.Build.SnapOn and placing.inBox then placing.yaw = RoundYaw(placing.yaw) end
	local stepNormal = nil -- set when the ghost was stepped back from a side
	local eye = ply:EyePos()
	local start, dir, aimReach = eye, ply:GetAimVector(), reach
	if InTopDown() then
		-- Top-down: along the ray through the mouse cursor, as far as it needs.
		local from, along = GYB.TopDown.CursorRay()
		if from then start, dir, aimReach, reach = from, along, 8000, 8000 end
	end
	local tr = util.TraceLine({ start = start, endpos = start + dir * aimReach, filter = ply })
	local hit, grounded, normal = tr.HitPos, tr.Hit, tr.HitNormal
	if not grounded then
		-- Aiming into the air: drop the ghost straight down onto whatever is below.
		local down = util.TraceLine({ start = hit, endpos = hit - Vector(0, 0, reach), filter = ply })
		hit, grounded, normal = down.HitPos, down.Hit, down.HitNormal
	elseif tr.HitNormal.z < SLOPE_MIN_Z then
		-- Aiming at a wall, a prop's side or a ceiling: step back by the prop's half width along the hit normal
		-- (at its current yaw) and drop onto the floor below, so it rests flush against the neighbour.
		local mins, maxs = ent:OBBMins(), ent:OBBMaxs()
		local halfX, halfY = (maxs.x - mins.x) / 2, (maxs.y - mins.y) / 2
		local n = Vector(tr.HitNormal.x, tr.HitNormal.y, 0)
		local back
		if n:Length() < 0.01 then
			back = math.max(halfX, halfY) + 1 -- straight up or down: no side to rest against
		else
			n:Normalize()
			stepNormal = n
			local yawRad = math.rad(placing.yaw)
			local phi = math.atan2(n.y, n.x) - yawRad
			-- OBB centre in world directions (yaw only), then its offset along the normal.
			local cx, cy = (mins.x + maxs.x) / 2, (mins.y + maxs.y) / 2
			local wx = cx * math.cos(yawRad) - cy * math.sin(yawRad)
			local wy = cx * math.sin(yawRad) + cy * math.cos(yawRad)
			back = math.abs(math.cos(phi)) * halfX + math.abs(math.sin(phi)) * halfY + math.abs(wx * n.x + wy * n.y) + 1
		end
		local start = hit + n * back
		local down = util.TraceLine({ start = start, endpos = start - Vector(0, 0, reach), filter = ply })
		hit, grounded, normal = down.HitPos, down.Hit, down.HitNormal
	end

	-- Snapping (inside your box): move x/y onto the grid, then drop back onto whatever is under the new spot.
	local snapped, offX, offY = nil, 0, 0
	if GYB.Build.SnapOn and grounded and InBox(hit) then
		snapped, offX, offY = SnapFootprint(ent, hit, placing.yaw, stepNormal)
		local down = util.TraceLine({ start = snapped + Vector(0, 0, SNAP_LIFT), endpos = snapped - Vector(0, 0, reach), filter = ply })
		if not down.StartSolid then
			grounded, normal = down.Hit, down.HitNormal
			snapped = down.HitPos
		end
		hit = snapped
	end

	-- Follow the slope: the ghost's up axis is the surface normal, turned by your yaw around it.
	-- Steeper than ~45° (or no surface): stay upright.
	local up = (grounded and normal.z >= SLOPE_MIN_Z) and normal or Vector(0, 0, 1)
	if placing.building then up = Vector(0, 0, 1) end -- buildings always stand upright
	local yawRad = math.rad(placing.yaw)
	local fwd = Vector(math.cos(yawRad), math.sin(yawRad), 0)
	fwd = fwd - up * fwd:Dot(up)
	fwd:Normalize()
	local ang = fwd:AngleEx(up)
	ent:SetAngles(ang)

	local pos = hit - up * ent:OBBMins().z -- rest on the surface along the normal
	if snapped then
		-- Keep x/y exactly on the grid; only the height follows the surface (and its slope) under the footprint.
		local x, y = hit.x - offX, hit.y - offY
		local z = hit.z + (-ent:OBBMins().z - up.x * (x - hit.x) - up.y * (y - hit.y)) / up.z
		pos = Vector(x, y, z)
	end
	ent:SetPos(pos)
	placing.pos = pos
	placing.ang = ang

	local boss = BossPos()
	local radius = Cfg("BuildRadius", 500)
	placing.dist = boss and math.Round(pos:Distance(boss)) or 0
	placing.inBox = InBox(pos)
	if not grounded then
		placing.state = "air"
	elseif placing.building and BuildingLeft(placing.building.id) <= 0 then
		placing.state = "none"
	elseif not placing.item and not placing.building and GYB.Build.Count and GYB.Build.Count() >= Cfg("BuildMaxProps", 50) then
		placing.state = "full"
	elseif not placing.inBox and ((boss and placing.dist > radius) -- fine inside your box OR near your boss
		or (InTopDown() and pos:Distance(eye) > Cfg("BuildReach", 250) + 20)) then -- outside it you must be close too
		placing.state = "far"
	else
		placing.state = "ok"
	end
end

local function Place()
	if not placing or CurTime() < nextSend then return end
	if placing.state ~= "ok" then
		surface.PlaySound(DENY_SOUND)
		return
	end
	local ang = placing.ang or Angle(0, placing.yaw, 0) -- full angle: pitch and roll follow the slope
	if placing.item then
		-- Item: no waiting for the answer, you can click again right away (OK ends placement, a refusal flashes 0.5 s).
		nextSend = CurTime() + CLICK_GAP
		pendingUse = { name = placing.item.info.name, placed = true }
		net.Start("GYB_ItemUse")
		net.WriteUInt(placing.item.index, 8)
		net.WriteBool(true)
		net.WriteVector(placing.pos)
		net.WriteAngle(ang)
		net.SendToServer()
		return
	end
	if placing.building then
		nextSend = CurTime() + CLICK_GAP
		sentBuilding = true
		net.Start("GYB_BuildingPlace")
		net.WriteString(tostring(placing.building.id))
		net.WriteVector(placing.pos)
		net.WriteAngle(Angle(0, placing.yaw, 0))
		net.SendToServer()
		return -- stays in placement while more of this type are left
	end
	nextSend = CurTime() + CLICK_GAP
	sentBuilding = false
	net.Start("GYB_BuildPlace")
	net.WriteString(tostring(placing.prop.id or ""))
	net.WriteVector(placing.pos)
	net.WriteAngle(ang)
	net.SendToServer()
	-- Wood stays in placement mode for the next one.
end

net.Receive("GYB_BuildResult", function()
	local code = net.ReadUInt(3)
	local text = REFUSALS[code]
	if sentBuilding and code == 4 then text = "NONE LEFT · you've placed them all" end
	if not text then return end
	refuseText, refuseUntil = text, CurTime() + REFUSE_TIME
	surface.PlaySound(DENY_SOUND)
end)

net.Receive("GYB_ItemResult", function()
	local result = net.ReadUInt(3)
	local use = pendingUse
	pendingUse = nil
	if result == 1 then
		lastItemOk = CurTime()
		if use then hook.Run("GYB_LockedNotice", string.format("%s %s", use.name or "Item", use.placed and "placed" or "taken")) end
		if placing and placing.item then Stop() end -- single use: one confirm ends placement
		return
	end
	if result == 6 and CurTime() < lastItemOk + OK_QUIET then return end -- a spam click after the item was used
	local text = ITEM_REFUSALS[result] or "NOT NOW"
	surface.PlaySound(DENY_SOUND)
	if placing and placing.item then
		refuseText, refuseUntil = text, CurTime() + REFUSE_TIME
	else
		hook.Run("GYB_LockedNotice", text) -- TAKE has no ghost label: use the status line
	end
end)

-- Clicks go to the ghost, never to your weapon. R reloads as normal.
hook.Add("CreateMove", "GYB_BuildGhost", function(cmd)
	if not placing then
		local grace = CurTime() < guardUntil
		if holdAttack then
			if cmd:KeyDown(IN_ATTACK) then cmd:RemoveKey(IN_ATTACK) elseif not grace then holdAttack = false end
		end
		if holdAttack2 then
			if cmd:KeyDown(IN_ATTACK2) then cmd:RemoveKey(IN_ATTACK2) elseif not grace then holdAttack2 = false end
		end
		if grace then
			cmd:RemoveKey(IN_ATTACK)
			cmd:RemoveKey(IN_ATTACK2)
		end
		return
	end
	if InTopDown() then
		-- Clicks arrive from the top-down panel (GYB.Build.TopDownClick) instead.
		wasAttack, wasAttack2 = true, true
		cmd:RemoveKey(IN_ATTACK)
		cmd:RemoveKey(IN_ATTACK2)
		return
	end
	local atk, atk2 = cmd:KeyDown(IN_ATTACK), cmd:KeyDown(IN_ATTACK2)
	if atk and not wasAttack then Place() end
	if atk2 and not wasAttack2 then
		Stop()
		holdAttack2 = true
	end
	wasAttack, wasAttack2 = atk, atk2
	cmd:RemoveKey(IN_ATTACK)
	cmd:RemoveKey(IN_ATTACK2)
	cmd:RemoveKey(IN_WALK) -- Alt is the snap toggle here
end)

-- Alt switches snapping, H switches grid lines (while placing). Read as keys, so any bind works.
local function ToggleKeys()
	local alt = input.IsKeyDown(KEY_LALT) or input.IsKeyDown(KEY_RALT)
	local h = input.IsKeyDown(KEY_H)
	local typing = (vgui.CursorVisible() and not InTopDown()) or gui.IsGameUIVisible() or LocalPlayer():IsTyping()
		or IsValid(vgui.GetKeyboardFocus())
	-- Top-down: Q turns counter-clockwise, E clockwise (the wheel zooms there).
	local q, e = input.IsKeyDown(KEY_Q), input.IsKeyDown(KEY_E)
	if InTopDown() and not typing then
		local step = (GYB.Build.SnapOn and placing.inBox) and SNAP_STEP or ROTATE_STEP
		if q and not qWas then placing.yaw = (placing.yaw + step) % 360 end
		if e and not eWas then placing.yaw = (placing.yaw - step) % 360 end
	end
	qWas, eWas = q, e
	if not typing then
		if alt and not altWas then
			GYB.Build.SnapOn = not GYB.Build.SnapOn
			if GYB.Build.SnapOn and placing.inBox then placing.yaw = RoundYaw(placing.yaw) end
		end
		if h and not hWas then GYB.Build.LinesOn = not GYB.Build.LinesOn end
	end
	altWas, hWas = alt, h
end

-- In your box (or top-down) in prep: where H and the grid lines make sense without a prop held.
local function InMyBox()
	if not GYB.Mode.CanBuild() then return false end
	local ply = LocalPlayer()
	if not IsValid(ply) or not ply:Alive() or ply:GetObserverMode() ~= OBS_MODE_NONE then return false end
	return InTopDown() or InBox(ply:GetPos())
end

-- H also works with no prop held.
hook.Add("Think", "GYB_GridKey", function()
	if placing then return end
	local h = input.IsKeyDown(KEY_H)
	if h and not hWas and InMyBox() and (InTopDown() or not vgui.CursorVisible()) and not gui.IsGameUIVisible()
		and not LocalPlayer():IsTyping() and not IsValid(vgui.GetKeyboardFocus()) then
		GYB.Build.LinesOn = not GYB.Build.LinesOn
	end
	hWas = h
end)

-- The lines cover the whole box, fainter far from you (or from the ghost).
hook.Add("PostDrawTranslucentRenderables", "GYB_GridLines", function(depth, skybox)
	if depth or skybox or not GYB.Build.LinesOn then return end
	if not GYB.Mode.CanBuild() then return end
	local ply = LocalPlayer()
	if not IsValid(ply) or not ply:Alive() or ply:GetObserverMode() ~= OBS_MODE_NONE then return end
	local cellX, cellY
	if placing and IsValid(placing.ent) then
		cellX, cellY = Footprint(placing.ent, math.Round(placing.yaw / SNAP_STEP) * SNAP_STEP)
	else
		cellX, cellY = DefaultCell()
	end
	local lines = GridLines(cellX, cellY)
	if not lines then return end
	local focus = (placing and placing.pos) or ply:GetPos()
	local nearSqr, farSqr = LINE_NEAR * LINE_NEAR, LINE_FAR * LINE_FAR
	render.SetColorMaterial()
	for _, line in pairs(lines) do
		for i = 1, #line - 1 do
			local d = focus:DistToSqr(line[i])
			local col = LINE_COLORS[d < nearSqr and 1 or (d < farSqr and 2 or 3)]
			render.DrawLine(line[i], line[i + 1], col, true)
		end
	end
end)

-- Whatever Alt or H is bound to (walking, addon actions) doesn't happen while placing.
hook.Add("PlayerBindPress", "GYB_BuildGhostKeys", function(ply, bind, pressed)
	if not pressed then return end
	if not placing then
		if InMyBox() and input.IsKeyDown(KEY_H) and input.LookupKeyBinding(KEY_H) == bind then return true end
		return
	end
	for _, key in ipairs({ KEY_LALT, KEY_RALT, KEY_H }) do
		if input.IsKeyDown(key) and input.LookupKeyBinding(key) == bind then return true end
	end
end)

-- Shift + mouse wheel turns the ghost ROTATE_STEP per notch (owner). Wheel up (invprev) = clockwise
-- seen from above, wheel down (invnext) = counter-clockwise. Weapon switching is blocked only then;
-- without Shift the wheel works as usual.
hook.Add("PlayerBindPress", "GYB_BuildGhostRotate", function(ply, bind, pressed)
	if not placing or not pressed then return end
	if not (input.IsKeyDown(KEY_LSHIFT) or input.IsKeyDown(KEY_RSHIFT)) then return end
	local step = (GYB.Build.SnapOn and placing.inBox) and SNAP_STEP or ROTATE_STEP
	if string.find(bind, "invprev", 1, true) then
		placing.yaw = (placing.yaw - step) % 360
		return true
	elseif string.find(bind, "invnext", 1, true) then
		placing.yaw = (placing.yaw + step) % 360
		return true
	end
end)

-- Mouse clicks in top-down: left places, right cancels.
function GYB.Build.TopDownClick(left)
	if not placing then return end
	if left then Place() else Stop() end
end

-- Close when prep ends, you die, or your boss is gone; otherwise follow the aim.
hook.Add("Think", "GYB_BuildGhost", function()
	if not placing then return end
	local ply = LocalPlayer()
	local state = GetGlobalString("GYB_State", "")
	if not GYB.Mode.CanBuild() or not IsValid(ply) or not ply:Alive() or not BossPos() or not IsValid(placing.ent) then
		Stop()
		if state == "ACTIVE" and not GYB.Mode.CanBuild() then hook.Run("GYB_LockedNotice", "Fight mode: building closed") end
		return
	end
	-- The last one of this building is down: done.
	if placing.building and BuildingLeft(placing.building.id) <= 0 then
		hook.Run("GYB_LockedNotice", (placing.building.name or "Building") .. ": none left")
		Stop()
		return
	end
	ToggleKeys()
	Update()
end)

local function IsRefused()
	return refuseText and CurTime() < refuseUntil
end

-- The ghost (see-through, pulsing when invalid) and the dashed build ring around your boss.
-- Grid box: a solid outline on the ground (the boss ring is dashed).
local function DrawBox()
	local boxCenter, half = GridBox()
	if not boxCenter then return end
	local points = BoxOutline(boxCenter, half)
	render.SetColorMaterial()
	for i = 1, #points do
		render.DrawBeam(points[i], points[i % #points + 1], 4, 0, 1, RING_COLOR)
	end
end

hook.Add("PostDrawTranslucentRenderables", "GYB_BuildGhost", function(depth, skybox)
	if depth or skybox then return end
	if not placing or not IsValid(placing.ent) then
		if InTopDown() then DrawBox() end
		return
	end

	local ok = placing.state == "ok" and not IsRefused()
	if ok then
		render.SetColorModulation(1, 1, 1)
		render.SetBlend(0.55)
	else
		render.SetColorModulation(1, 0.35, 0.35)
		render.SetBlend(0.2 + 0.35 * math.abs(math.sin(CurTime() * 8))) -- alpha pulse: not colour alone
	end
	placing.ent:DrawModel()
	render.SetColorModulation(1, 1, 1)
	render.SetBlend(1)

	DrawBox()
	render.SetColorMaterial()

	local boss = BossPos()
	if not boss then return end
	local radius = Cfg("BuildRadius", 500)
	local center = boss + Vector(0, 0, 4)
	render.SetColorMaterial()
	for i = 0, RING_SEGMENTS - 1, 2 do
		local a1 = i / RING_SEGMENTS * math.pi * 2
		local a2 = (i + 1) / RING_SEGMENTS * math.pi * 2
		local p1 = center + Vector(math.cos(a1) * radius, math.sin(a1) * radius, 0)
		local p2 = center + Vector(math.cos(a2) * radius, math.sin(a2) * radius, 0)
		render.DrawBeam(p1, p2, 3, 0, 1, RING_COLOR)
	end
end)

-- Key hints, bottom-centre, all through prep (owner): key caps with labels, wrapped into rows. Below the status line (y 880) and
-- narrow enough to stay clear of the HL2 health and ammo corners.
local HINT_Y, HINT_MAX_W = 940, 900

-- The key that moves your boss: the player's gyb_boss_key setting, else a bind on gyb_boss_move.
local function MoveKeyName()
	local name = GetConVarString("gyb_boss_key")
	local code = name ~= "" and input.GetKeyCode(name) or nil
	if not code or code <= 0 then name = input.LookupBinding("gyb_boss_move") or Cfg("BossKey", "g") end
	return string.upper(name)
end

local function RemoveKeyName()
	return string.upper(input.LookupBinding("+reload") or "r")
end

local function KeyHints()
	local top = InTopDown()
	if not placing then
		if top then
			return {
				{ key = "Hold Q", label = "Build menu" },
				{ key = RemoveKeyName(), label = "Remove" },
				{ key = "WASD", label = "Pan" },
				{ key = "Mouse wheel", label = "Zoom" },
				{ key = "H", label = "Grid lines:", on = GYB.Build.LinesOn },
				{ key = "V", label = "Leave top-down" },
			}
		end
		return {
			{ key = "Hold Q", label = "Build menu" },
			{ key = MoveKeyName(), label = "Move your boss" },
			{ key = RemoveKeyName(), label = "Remove" },
			{ key = "V", label = "Top-down" },
			InBox(LocalPlayer():GetPos()) and { key = "H", label = "Grid lines:", on = GYB.Build.LinesOn } or nil,
		}
	end
	local hints = {
		{ key = "Left click", label = "Place" },
		{ key = "Right click", label = "Cancel" },
		{ key = top and "Q / E" or "Shift + wheel", label = "Rotate" },
	}
	if top then
		hints[#hints + 1] = { key = "WASD", label = "Pan" }
		hints[#hints + 1] = { key = "Mouse wheel", label = "Zoom" }
	end
	if placing.inBox then
		hints[#hints + 1] = { key = "Alt", label = "Snap:", on = GYB.Build.SnapOn }
		hints[#hints + 1] = { key = "H", label = "Grid lines:", on = GYB.Build.LinesOn }
	end
	hints[#hints + 1] = { key = "V", label = top and "Leave top-down" or "Top-down" }
	return hints
end

-- In the fight the bar also shows how to get back to fighting.
local function ModeHint(hints)
	if GetGlobalString("GYB_State", "") == "ACTIVE" then
		hints[#hints + 1] = { key = string.upper(GetConVarString("gyb_mode_key")), label = "Fight mode" }
	end
	return hints
end

local function DrawKeyHints()
	local pad, gap, inner, capPad = S(12), S(22), S(8), S(8)
	local rowH, rowGap = S(32), S(6)
	local maxW = math.min(S(HINT_MAX_W), ScrW() - S(40)) - pad * 2
	local rows = { { w = 0 } }
	surface.SetFont("GYB_Ghost_Keys")
	for _, h in ipairs(ModeHint(KeyHints())) do
		h.capW = surface.GetTextSize(h.key) + capPad * 2
		h.labelW = surface.GetTextSize(h.label)
		h.state = h.on ~= nil and (h.on and "ON" or "OFF") or nil
		h.stateW = h.state and (surface.GetTextSize("OFF") + capPad * 2) or 0
		h.w = h.capW + inner + h.labelW + (h.state and (inner + h.stateW) or 0)
		local row = rows[#rows]
		if #row > 0 and row.w + gap + h.w > maxW then
			row = { w = 0 }
			rows[#rows + 1] = row
		end
		row.w = row.w + (#row > 0 and gap or 0) + h.w
		row[#row + 1] = h
	end

	local widest = 0
	for _, row in ipairs(rows) do widest = math.max(widest, row.w) end
	local w, height = widest + pad * 2, #rows * rowH + (#rows - 1) * rowGap + pad
	local top = math.min(S(HINT_Y), ScrH() - height - S(8))
	draw.RoundedBox(S(6), math.Round((ScrW() - w) / 2), top, w, height, BOX_COLOR)

	for i, row in ipairs(rows) do
		local x = math.Round((ScrW() - row.w) / 2)
		local cy = top + pad / 2 + (i - 1) * (rowH + rowGap) + rowH / 2
		local capH = S(28)
		for _, h in ipairs(row) do
			-- Key cap: outlined box with a heavier bottom edge.
			surface.SetDrawColor(WHITE)
			surface.DrawOutlinedRect(x, cy - capH / 2, h.capW, capH, 1)
			surface.DrawRect(x, cy + capH / 2 - S(3), h.capW, S(3))
			draw.SimpleText(h.key, "GYB_Ghost_Keys", x + h.capW / 2, cy - S(1), WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			local tx = x + h.capW + inner
			draw.SimpleText(h.label, "GYB_Ghost_Keys", tx, cy, WHITE, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			if h.state then
				-- ON is a filled box with dark text, OFF a thin dim outline: shape and word, not colour.
				local sx = tx + h.labelW + inner
				if h.on then
					draw.RoundedBox(S(3), sx, cy - capH / 2, h.stateW, capH, WHITE)
				else
					surface.SetDrawColor(DIM)
					surface.DrawOutlinedRect(sx, cy - capH / 2, h.stateW, capH, 1)
				end
				draw.SimpleText(h.state, "GYB_Ghost_Keys", sx + h.stateW / 2, cy, h.on and BOX_COLOR or DIM, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
			x = x + h.w + gap
		end
	end
end

-- Label under the crosshair: only what you're placing and its state. The keys are in the bottom bar.
hook.Add("HUDPaint", "GYB_BuildGhostLabel", function()
	if not placing then return end
	local max, radius = Cfg("BuildMaxProps", 50), Cfg("BuildRadius", 500)
	local count = GYB.Build.Count and GYB.Build.Count() or 0

	local line1
	local tierOf = nil -- item tier: drawn as a coloured tier box after the name
	if IsRefused() then
		line1 = refuseText
	elseif placing.state == "far" then
		if GridBox() then
			line1 = string.format("OUT OF RANGE · outside your box, %d / %d from your boss", placing.dist, radius)
		else
			line1 = string.format("OUT OF RANGE · %d / %d from your boss", placing.dist, radius)
		end
	elseif placing.state == "none" then
		line1 = "NONE LEFT"
	elseif placing.building then
		line1 = string.format("%s · %d left", placing.building.name or placing.building.id, BuildingLeft(placing.building.id))
		line1 = line1 .. (placing.inBox and " · In your box" or " · OK")
	elseif placing.state == "full" then
		line1 = string.format("WOOD FULL · %d / %d · remove a prop first", count, max)
	elseif placing.state == "air" then
		line1 = "BLOCKED · nothing to stand on"
	elseif placing.item then
		local mi = GYB.MyItems
		line1 = placing.prop.name or "?"
		line1 = line1 .. (placing.inBox and " · In your box" or " · OK")
		if mi and mi.DrawTierBox then
			tierOf = placing.item.info.tier or 1
		else
			line1 = string.format("%s · %s", line1, string.upper(tostring(placing.item.info.tier or "")))
		end
	else
		line1 = string.format("%s · %d / %d", placing.prop.name or placing.prop.id or "?", count, max)
		line1 = line1 .. (placing.inBox and " · In your box" or " · OK")
	end
	surface.SetFont("GYB_Ghost_Main")
	local nameW, h1 = surface.GetTextSize(line1)
	-- Item: name + gap + tier box (the box is the tier word on the tier colour, same height as the text).
	local tierW, tierGap = 0, S(10)
	if tierOf then
		surface.SetFont("GYB_Ghost_Keys")
		tierW = surface.GetTextSize(string.upper(GYB.MyItems.TierName(tierOf))) + S(12)
	end
	local w1 = nameW + (tierOf and (tierGap + tierW) or 0)
	local w, h = w1 + S(32), h1 + S(16)
	-- Under the crosshair, or under the mouse cursor in top-down.
	local mid, y = ScrW() / 2, math.Round(ScrH() / 2 + S(60))
	if InTopDown() then
		local mx, my = gui.MousePos()
		mid = math.Clamp(mx, w / 2, ScrW() - w / 2)
		y = math.Clamp(my + S(40), 0, S(HINT_Y) - h - S(70))
	end
	local x = math.Round(mid - w / 2)

	draw.RoundedBox(S(6), x, y, w, h, BOX_COLOR)
	if tierOf then
		local lx = math.Round(mid - w1 / 2)
		draw.SimpleText(line1, "GYB_Ghost_Main", lx, y + S(8), WHITE, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		surface.SetFont("GYB_Ghost_Keys")
		local _, kh = surface.GetTextSize("X")
		GYB.MyItems.DrawTierBox(lx + nameW + tierGap, y + S(8) + (h1 - kh - S(4)) / 2, tierOf, "GYB_Ghost_Keys", TEXT_ALIGN_LEFT)
	else
		draw.SimpleText(line1, "GYB_Ghost_Main", mid, y + S(8), WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
	end
end)

-- The bar shows whenever you can build (prep, or build mode in the fight), placing or not; never when dead / spectating.
hook.Add("HUDPaint", "GYB_KeyHints", function()
	if not GYB.Mode.CanBuild() then return end
	local ply = LocalPlayer()
	if not IsValid(ply) or not ply:Alive() or ply:GetObserverMode() ~= OBS_MODE_NONE then return end
	DrawKeyHints()
end)

---------------------------------------------------------------------------
-- The prop you're viewing (prep, not while a ghost is up): aim at it, or hover it with the cursor in top-down.
-- Your own wood: halo + "[R] Remove". Anything else a player placed: a thinner, sharper halo + the owner's name.
-- Building parts (NW2String "GYB_Building") are never wood: the whole building is outlined with its name. R removes
-- your own building; anyone else's is look-only.
---------------------------------------------------------------------------

local OTHER_COLOR = Color(245, 190, 40)

-- The building a part belongs to, as a name, or nil.
local function BuildingName(ent)
	local id = ent:GetNW2String("GYB_Building", "")
	if id == "" then return nil end
	local def = GYB.Buildings and GYB.Buildings.Get and GYB.Buildings.Get(id)
	return (def and def.name) or id
end

-- The placed thing under the crosshair / cursor with its owner, or nil. Second value true: your own wood.
local function ViewedProp()
	if placing or not GYB.Mode.CanBuild() then return nil end
	local ply = LocalPlayer()
	if not IsValid(ply) or not ply:Alive() or ply:GetObserverMode() ~= OBS_MODE_NONE then return nil end
	local ent
	if InTopDown() then
		local from, along = GYB.TopDown.CursorRay()
		if not from then return nil end
		ent = util.TraceLine({ start = from, endpos = from + along * 8000, filter = ply }).Entity
	elseif vgui.CursorVisible() then
		return nil -- a menu is open
	else
		ent = ply:GetEyeTrace().Entity
	end
	if not IsValid(ent) or ent:IsPlayer() or ent:GetClass() == "npc_gyb_boss" then return nil end
	local owner = ent:GetNW2Entity("GYB_Owner")
	if not IsValid(owner) then return nil end -- map things have no owner
	return ent, owner == ply and ent:GetClass() == "prop_physics" and not BuildingName(ent), owner
end

local wholeOf, wholeParts, wholeNext = nil, nil, 0

-- All parts of the building that `ent` belongs to. The parts carry only the building id, so the building's place and
-- turn are worked out from this part and the definition, and the others are looked up where they should be.
local function WholeBuilding(ent)
	if ent == wholeOf and CurTime() < wholeNext then return wholeParts end
	local id, owner = ent:GetNW2String("GYB_Building", ""), ent:GetNW2Entity("GYB_Owner")
	local def = GYB.Buildings and GYB.Buildings.Get and GYB.Buildings.Get(id)
	local best = { ent }
	if def and def.parts then
		local mates = {}
		for _, other in ipairs(ents.FindInSphere(ent:GetPos(), (def.maxs - def.mins):Length() + 32)) do
			if other:GetNW2String("GYB_Building", "") == id and other:GetNW2Entity("GYB_Owner") == owner then
				mates[#mates + 1] = other
			end
		end
		local model = string.lower(ent:GetModel() or "")
		for _, guess in ipairs(def.parts) do
			if string.lower(guess.model) == model then
				local turned, inverse = Matrix(), Matrix()
				turned:SetAngles(ent:GetAngles())
				inverse:SetAngles(guess.ang or angle_zero)
				inverse:Invert()
				local yaw = Angle(0, (turned * inverse):GetAngles().y, 0)
				local at = LocalToWorld(guess.pos or vector_origin, angle_zero, vector_origin, yaw)
				local origin = ent:GetPos() - at
				local found = {}
				for _, part in ipairs(def.parts) do
					local want = LocalToWorld(part.pos or vector_origin, angle_zero, origin, yaw)
					for _, other in ipairs(mates) do
						if other:GetPos():DistToSqr(want) < 9 and string.lower(other:GetModel() or "") == string.lower(part.model) then
							found[#found + 1] = other
							break
						end
					end
				end
				if #found > #best then best = found end
			end
		end
	end
	wholeOf, wholeParts, wholeNext = ent, best, CurTime() + 0.5
	return best
end

-- The reload is taken only when there is something of yours to remove; otherwise R reloads as normal.
hook.Add("PlayerBindPress", "GYB_WoodRemove", function(ply, bind, pressed)
	if not pressed or not string.find(bind, "+reload", 1, true) then return end
	local ent, mine, owner = ViewedProp()
	if not ent then return end
	local ownBuilding = owner == ply and BuildingName(ent) ~= nil
	if not mine and not ownBuilding then return end
	net.Start(ownBuilding and "GYB_BuildingRemove" or "GYB_WoodRemove")
	net.WriteEntity(ent)
	net.SendToServer()
	return true
end)

hook.Add("PreDrawHalos", "GYB_WoodRemove", function()
	local ent, mine, owner = ViewedProp()
	if not ent then return end
	local parts = { ent }
	if BuildingName(ent) then
		parts = {}
		for _, part in ipairs(WholeBuilding(ent)) do
			if IsValid(part) then parts[#parts + 1] = part end
		end
		mine = owner == LocalPlayer()
	end
	if mine then
		halo.Add(parts, WHITE, 4, 4, 2, true, true) -- wide soft glow: yours, removable
	else
		halo.Add(parts, OTHER_COLOR, 1, 1, 4, true, true) -- thin sharp line: look only
	end
end)

-- The words say which is which: a filled box for your wood, an outlined box with the owner's name otherwise.
hook.Add("HUDPaint", "GYB_WoodRemove", function()
	local ent, mine, owner = ViewedProp()
	if not ent then return end
	local text
	local building = BuildingName(ent)
	if building then
		if owner == LocalPlayer() then
			mine = true -- same filled box as your wood: R removes it
			text = string.format("[%s] Remove %s", RemoveKeyName(), building)
		else
			text = string.format("%s's %s", owner:Nick(), building)
		end
	elseif mine then
		text = string.format("Your wood · [%s] Remove", RemoveKeyName())
	elseif owner == LocalPlayer() then
		text = "Your item"
	else
		text = string.format("%s's %s", owner:Nick(), ent:GetClass() == "prop_physics" and "wood" or "item")
	end
	surface.SetFont("GYB_Ghost_Main")
	local tw, th = surface.GetTextSize(text)
	local w, h = tw + S(32), th + S(16)
	local mid, y = ScrW() / 2, math.Round(ScrH() / 2 + S(60))
	if InTopDown() then
		local mx, my = gui.MousePos()
		mid, y = math.Clamp(mx, w / 2, ScrW() - w / 2), math.min(my + S(40), ScrH() - h)
	end
	local x = math.Round(mid - w / 2)
	draw.RoundedBox(mine and S(6) or 0, x, y, w, h, BOX_COLOR)
	if not mine then
		surface.SetDrawColor(WHITE)
		surface.DrawOutlinedRect(x, y, w, h, math.max(2, S(2)))
	end
	draw.SimpleText(text, "GYB_Ghost_Main", mid, y + S(8), WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
end)
