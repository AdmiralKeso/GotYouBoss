-- Build / fight mode (sprint 7 step 4c): the button in the upper left and the B key (client setting gyb_mode_key).
-- In prep you can always build (the button shows it, inactive). In the fight B or a click asks the server to switch.
-- Only reads state and sends the wish; the server decides. Other client files ask GYB.Mode.CanBuild().

GYB = GYB or {}
GYB.Mode = GYB.Mode or {}
local Mode = GYB.Mode

local PANEL = Color(15, 15, 20, 220)
local WHITE = Color(255, 255, 255)
local DIM = Color(255, 255, 255, 130)
local DARK = Color(15, 15, 20)
local SEND_GAP = 0.3

-- 1080p pixels: under the boss card (ends y = 146, x = 498), right of the item column (ends x = 298), above the
-- build menu (y = 230) and left of the objectives window (x = 506).
local X, Y, W, H = 308, 158, 190, 52

-- Can you use the build tools right now (menu, ghost, removing, top-down)?
function Mode.CanBuild()
	local ply = LocalPlayer()
	if not IsValid(ply) then return false end
	if GYB.CanBuild then return GYB.CanBuild(ply) and true or false end
	local state = GetGlobalString("GYB_State", "")
	return state == "PREP" or (state == "ACTIVE" and ply:GetNW2Bool("GYB_BuildMode", false))
end

local function S(px)
	return math.Round(px * ScrH() / 1080)
end

local function CreateFonts()
	surface.CreateFont("GYB_Mode", { font = "Roboto", size = S(21), weight = 800 })
	surface.CreateFont("GYB_ModeSub", { font = "Roboto", size = S(15), weight = 700 })
end
CreateFonts()
hook.Add("OnScreenSizeChanged", "GYB_ModeFonts", CreateFonts)

local keyVar = CreateClientConVar("gyb_mode_key", "b", true, false,
	"Key that switches between build mode and fight mode (a key name like b, n or mouse3)")
local keyCode = nil
local function ReadKey()
	local code = input.GetKeyCode(keyVar:GetString())
	keyCode = (code and code > 0) and code or nil
end
ReadKey()
cvars.AddChangeCallback("gyb_mode_key", ReadKey, "GYB_ModeKey")

local nextSend = 0

function Mode.Toggle()
	local ply = LocalPlayer()
	if GetGlobalString("GYB_State", "") ~= "ACTIVE" or not IsValid(ply) or not ply:Alive() then return end
	if CurTime() < nextSend then return end
	nextSend = CurTime() + SEND_GAP
	net.Start("GYB_ToggleMode")
	net.SendToServer()
end

local function Visible()
	local state = GetGlobalString("GYB_State", "")
	local ply = LocalPlayer()
	return (state == "PREP" or state == "ACTIVE") and IsValid(ply) and ply:GetObserverMode() == OBS_MODE_NONE
end

-- Is the mouse cursor on the button? (The top-down panel uses this so the click doesn't also place.)
function Mode.OverButton()
	if not Visible() then return false end
	local mx, my = gui.MousePos()
	return mx >= S(X) and mx <= S(X + W) and my >= S(Y) and my <= S(Y + H)
end

local keyWas, mouseWas = true, true
hook.Add("Think", "GYB_Mode", function()
	local ply = LocalPlayer()
	if not IsValid(ply) then return end
	local key = keyCode and input.IsButtonDown(keyCode) or false
	if key and not keyWas and not ply:IsTyping() and not gui.IsGameUIVisible() and not gui.IsConsoleVisible()
		and not IsValid(vgui.GetKeyboardFocus()) then
		Mode.Toggle()
	end
	keyWas = key
	-- Clickable whenever the cursor is out (the item menu covers this spot, so not then).
	local mouse = input.IsMouseDown(MOUSE_LEFT)
	if mouse and not mouseWas and vgui.CursorVisible() and not gui.IsGameUIVisible() and Mode.OverButton()
		and not (GYB.ItemMenu and GYB.ItemMenu.IsOpen and GYB.ItemMenu.IsOpen()) then
		Mode.Toggle()
	end
	mouseWas = mouse
end)

net.Receive("GYB_ModeMsg", function()
	local text = net.ReadString()
	if text ~= "" then
		surface.PlaySound("buttons/button10.wav")
		hook.Run("GYB_LockedNotice", text)
	end
end)

hook.Add("HUDPaint", "GYB_Mode", function()
	if not Visible() then return end
	local prep = GetGlobalString("GYB_State", "") == "PREP"
	local build = prep or LocalPlayer():GetNW2Bool("GYB_BuildMode", false)
	local x, y, w, h = S(X), S(Y), S(W), S(H)
	local key = keyCode and string.upper(keyVar:GetString()) or "?"
	local title = build and "BUILD MODE" or "FIGHT MODE"
	local sub = prep and "prep · always building" or string.format("[%s] or click to switch", key)
	-- Build mode: filled white with dark words. Fight mode: dark with a heavy outline. Prep: dim, no switching.
	local col = WHITE
	if prep then
		draw.RoundedBox(S(6), x, y, w, h, PANEL)
		surface.SetDrawColor(DIM)
		surface.DrawOutlinedRect(x, y, w, h, 1)
		col = DIM
	elseif build then
		draw.RoundedBox(S(6), x, y, w, h, WHITE)
		col = DARK
	else
		draw.RoundedBox(S(6), x, y, w, h, PANEL)
		surface.SetDrawColor(WHITE)
		surface.DrawOutlinedRect(x, y, w, h, math.max(2, S(3)))
	end
	if not prep then title = title .. " [" .. key .. "]" end
	draw.SimpleText(title, "GYB_Mode", x + w / 2, y + S(18), col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	draw.SimpleText(sub, "GYB_ModeSub", x + w / 2, y + h - S(13), col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end)
