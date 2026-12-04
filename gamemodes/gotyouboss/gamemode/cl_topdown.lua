-- Top-down building (sprint 6 step 4). V while you can build, while standing in your grid box: the camera looks straight down
-- over the box, WASD pans, the mouse wheel zooms, and the cursor places (cl_buildghost.lua). Your body stands still.
-- Only a view and input mode; the server decides everything that gets built.

GYB = GYB or {}
GYB.TopDown = GYB.TopDown or {}
local TD = GYB.TopDown

local FOV, FOV_MAX = 75, 110 -- wider under a low ceiling, to keep a useful view
local HEIGHT_DEFAULT, HEIGHT_MIN, HEIGHT_MAX = 900, 300, 1600 -- camera height above your spawn spot
local ZOOM_STEP = 100
local PAN_SPEED = 1.0 -- units per second, per unit of camera height
local CEILING_GAP = 16 -- stay this far under a ceiling
local OUTSIDE_TEXT = "Top-down works inside your box"

local active = false
local panel = nil -- invisible full-screen panel: shows the cursor and takes the mouse
local saved = nil -- your view angles when you entered
local camYaw = 0
local panX, panY = 0, 0
local height = HEIGHT_DEFAULT
local vWas = true

function TD.IsActive()
	return active
end

local function Box()
	local ply = LocalPlayer()
	if not IsValid(ply) then return nil end
	local center = ply:GetNW2Vector("GYB_BoxCenter", vector_origin)
	if center == vector_origin then return nil end
	return center, ((GYB.Config and GYB.Config.GridBoxSize) or 1600) / 2
end

-- Able to build, alive, with a boss and a box.
local function CanStay()
	local ply = LocalPlayer()
	if not GYB.Mode.CanBuild() then return false end
	if not IsValid(ply) or not ply:Alive() or ply:GetObserverMode() ~= OBS_MODE_NONE then return false end
	if GYB.Build and GYB.Build.BossPos and not GYB.Build.BossPos() then return false end
	return Box() ~= nil
end

-- Where the camera is now: origin, angles, fov. Stays under a ceiling (unless it's the sky).
local function Camera()
	local center = Box()
	if not center then return nil end
	local ply = LocalPlayer()
	local x, y = center.x + panX, center.y + panY
	local z = center.z + height
	local fov = FOV
	local start = Vector(x, y, math.max(center.z + 64, ply:EyePos().z))
	local tr = util.TraceLine({ start = start, endpos = Vector(x, y, z + CEILING_GAP), mask = MASK_SOLID_BRUSHONLY })
	if tr.Hit and not tr.HitSky and not tr.StartSolid then
		z = math.max(center.z + 72, tr.HitPos.z - CEILING_GAP)
		-- Lower than you asked for: widen the view to make up for it.
		local wide = 2 * math.deg(math.atan(math.tan(math.rad(FOV / 2)) * height / math.max(z - center.z, 1)))
		fov = math.Clamp(wide, FOV, FOV_MAX)
	elseif tr.Hit and tr.HitSky then
		z = tr.HitPos.z - CEILING_GAP
	end
	return Vector(x, y, z), Angle(90, camYaw, 0), fov
end

-- The ray from the camera through the mouse cursor: start, direction.
function TD.CursorRay()
	local origin, ang, fov = Camera()
	if not origin then return nil end
	local mx, my = gui.MousePos()
	-- Source's fov is meant for a 4:3 screen; the vertical angle stays, the horizontal one grows with the width.
	local tanY = math.tan(math.rad(fov / 2)) * 0.75
	local tanX = tanY * ScrW() / ScrH()
	local dir = ang:Forward() + ang:Right() * ((mx / ScrW() * 2 - 1) * tanX) + ang:Up() * ((1 - my / ScrH() * 2) * tanY)
	dir:Normalize()
	return origin, dir
end

function TD.Exit()
	if not active then return end
	active = false
	if IsValid(panel) then panel:Remove() end
	panel = nil
	if saved and IsValid(LocalPlayer()) then LocalPlayer():SetEyeAngles(saved) end
	saved = nil
end

local function Enter()
	local center, half = Box()
	local ply = LocalPlayer()
	local pos = ply:GetPos()
	if not CanStay() or math.abs(pos.x - center.x) > half or math.abs(pos.y - center.y) > half then
		hook.Run("GYB_LockedNotice", OUTSIDE_TEXT)
		return
	end
	active = true
	saved = ply:EyeAngles()
	camYaw = (math.Round(saved.y / 90) * 90) % 360 -- the box is map-aligned, so is the view
	panX, panY = 0, 0

	panel = vgui.Create("EditablePanel")
	panel:SetPos(0, 0)
	panel:SetSize(ScrW(), ScrH())
	panel:MakePopup()
	panel:SetKeyboardInputEnabled(false) -- keys still go to the game (WASD, Q, E, V)
	panel:SetCursor("arrow")
	panel.Paint = function() end
	panel.OnMousePressed = function(self, code)
		if GYB.Mode.OverButton() then return end -- that click switches mode (cl_mode.lua)
		if GYB.Build and GYB.Build.TopDownClick then
			if code == MOUSE_LEFT then GYB.Build.TopDownClick(true) end
			if code == MOUSE_RIGHT then GYB.Build.TopDownClick(false) end
		end
	end
	panel.OnMouseWheeled = function(self, delta)
		height = math.Clamp(height - delta * ZOOM_STEP, HEIGHT_MIN, HEIGHT_MAX) -- wheel up zooms in
		return true
	end
end

hook.Add("Think", "GYB_TopDown", function()
	local ply = LocalPlayer()
	if not IsValid(ply) then return end
	-- F4 (item menu) leaves top-down and opens as usual.
	if active and (not CanStay() or (GYB.ItemMenu and GYB.ItemMenu.IsOpen and GYB.ItemMenu.IsOpen())) then TD.Exit() end

	local down = input.IsKeyDown(KEY_V)
	if down and not vWas and not ply:IsTyping() and not gui.IsGameUIVisible() and not gui.IsConsoleVisible()
		and not IsValid(vgui.GetKeyboardFocus()) and (active or not vgui.CursorVisible()) then
		if active then
			TD.Exit()
		elseif GYB.Mode.CanBuild() and ply:Alive() then
			Enter()
		end
	end
	vWas = down
end)

-- In prep V is ours (not noclip). In top-down, E rotates and a bound boss-move key does nothing.
hook.Add("PlayerBindPress", "GYB_TopDown", function(ply, bind, pressed)
	if not pressed then return end
	if GYB.Mode.CanBuild() and input.IsKeyDown(KEY_V) and input.LookupKeyBinding(KEY_V) == bind then return true end
	if active and (string.find(bind, "+use", 1, true) or string.find(bind, "gyb_boss_move", 1, true)) then return true end
end)

-- Your body stands still: WASD pans the camera, nothing else reaches the game.
hook.Add("CreateMove", "GYB_TopDown", function(cmd)
	if not active then return end
	local _, half = Box()
	if half then
		local ang = Angle(0, camYaw, 0)
		local move = Vector(0, 0, 0) -- camera up on screen = the direction you faced
		if cmd:KeyDown(IN_FORWARD) then move = move + ang:Forward() end
		if cmd:KeyDown(IN_BACK) then move = move - ang:Forward() end
		if cmd:KeyDown(IN_MOVERIGHT) then move = move + ang:Right() end
		if cmd:KeyDown(IN_MOVELEFT) then move = move - ang:Right() end
		local step = PAN_SPEED * height * RealFrameTime()
		panX = math.Clamp(panX + move.x * step, -half, half)
		panY = math.Clamp(panY + move.y * step, -half, half)
	end
	cmd:ClearMovement()
	cmd:ClearButtons()
	if saved then cmd:SetViewAngles(saved) end
end)

hook.Add("CalcView", "GYB_TopDown", function(ply, pos, angles, fov)
	if not active then return end
	local origin, ang, camFov = Camera()
	if not origin then return end
	return { origin = origin, angles = ang, fov = camFov, drawviewer = true }
end)

hook.Add("HUDShouldDraw", "GYB_TopDown", function(name)
	if active and name == "CHudCrosshair" then return false end
end)
