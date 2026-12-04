-- Meth HUD (sprint 7 step 4): what you carry (bottom centre, only when you carry something), dealer markers with distance (an arrow at the
-- screen edge when off screen), look-at hints for E, and the server's refusals on the status line.
-- Only shows what the server sends; no game logic here.

local PANEL = Color(15, 15, 20, 220)
local WHITE = Color(255, 255, 255)
local DIM = Color(255, 255, 255, 150)
local DEALER_COLOR = Color(245, 190, 40)

local SHOW_STATES = { PREP = true, ACTIVE = true }
local DEALER_SHOW_RANGE = 1000 -- dealer markers only show within this distance (the number on the label)
local CARRY_MAX = 5 -- used if the config has no MethCarryMax
local USE_RANGE = 110 -- units: how close the E hints appear
-- 1080p pixels. The carry line sits just above the status line (cl_status.lua, y = 880) and the build key hints
-- (y = 940).
local CARRY_Y, CARRY_H = 828, 42
local EDGE_X, EDGE_Y = 0.32, 0.28 -- off-screen arrows sit on an ellipse this far from the centre (screen fractions)

-- Designed at 1920x1080, scaled to the real screen.
local function S(px)
	return math.Round(px * ScrH() / 1080)
end

local function CreateFonts()
	surface.CreateFont("GYB_Meth", { font = "Roboto", size = S(24), weight = 800 })
	surface.CreateFont("GYB_MethHint", { font = "Roboto", size = S(22), weight = 700 })
	surface.CreateFont("GYB_MethMark", { font = "Roboto", size = S(18), weight = 800 })
end
CreateFonts()
hook.Add("OnScreenSizeChanged", "GYB_MethFonts", CreateFonts)

local function CarryMax()
	return (GYB.Config and GYB.Config.MethCarryMax) or CARRY_MAX
end

-- Refusals from the server go on the status line.
net.Receive("GYB_MethMsg", function()
	local text = net.ReadString()
	if text ~= "" then
		surface.PlaySound("buttons/button10.wav")
		hook.Run("GYB_LockedNotice", text)
	end
end)

---------------------------------------------------------------------------
-- What you carry
---------------------------------------------------------------------------

-- "Carrying 1/5" (meth packages), plus " · $500 cash"; nothing when your hands are empty.
local function DrawCarry(ply)
	local meth, cash = ply:GetNW2Int("GYB_Meth", 0), ply:GetNW2Int("GYB_Cash", 0)
	if meth <= 0 and cash <= 0 then return end
	local text
	if meth > 0 then
		text = string.format("Carrying %d/%d", meth, CarryMax())
		if cash > 0 then text = text .. string.format(" · $%d cash", cash) end
	else
		text = string.format("Carrying $%d cash", cash)
	end
	surface.SetFont("GYB_Meth")
	local w, h = surface.GetTextSize(text) + S(32), S(CARRY_H)
	local x, y = math.Round((ScrW() - w) / 2), S(CARRY_Y)
	draw.RoundedBox(S(6), x, y, w, h, PANEL)
	draw.SimpleText(text, "GYB_Meth", ScrW() / 2, y + h / 2, WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

---------------------------------------------------------------------------
-- Dealer markers
---------------------------------------------------------------------------

local function Diamond(x, y, r, col)
	draw.NoTexture()
	surface.SetDrawColor(col)
	surface.DrawPoly({ { x = x, y = y - r }, { x = x + r, y = y }, { x = x, y = y + r }, { x = x - r, y = y } })
end

-- A triangle at (x, y) pointing along angle a (radians, screen coordinates).
local function Arrow(x, y, a, r, col)
	draw.NoTexture()
	surface.SetDrawColor(col)
	local function P(off, len) return { x = x + math.cos(a + off) * len, y = y + math.sin(a + off) * len } end
	surface.DrawPoly({ P(0, r), P(2.4, r), P(-2.4, r) })
end

local function Label(x, y, text)
	surface.SetFont("GYB_MethMark")
	local tw, th = surface.GetTextSize(text)
	draw.RoundedBox(S(4), x - tw / 2 - S(8), y - th / 2 - S(3), tw + S(16), th + S(6), PANEL)
	draw.SimpleText(text, "GYB_MethMark", x, y, WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

local function DrawDealer(ply, pos)
	local distance = math.Round(ply:GetPos():Distance(pos))
	if distance > DEALER_SHOW_RANGE then return end
	local text = string.format("DEALER · %d", distance)
	local mark = pos + Vector(0, 0, 90)
	local screen = mark:ToScreen()
	local rel = WorldToLocal(mark, angle_zero, EyePos(), EyeAngles()) -- x forward, y left, z up
	local margin = S(40)
	if rel.x > 0 and screen.x > margin and screen.x < ScrW() - margin and screen.y > margin and screen.y < ScrH() - margin then
		Diamond(screen.x, screen.y, S(10), DEALER_COLOR)
		Label(screen.x, screen.y - S(26), text)
		return
	end
	-- Off screen: an arrow on the edge ellipse, towards the dealer (straight behind points down).
	local dx, dy = -rel.y, -rel.z
	if math.abs(dx) < 1 and math.abs(dy) < 1 then dx, dy = 0, 1 end
	local a = math.atan2(dy, dx)
	local x, y = ScrW() / 2 + math.cos(a) * ScrW() * EDGE_X, ScrH() / 2 + math.sin(a) * ScrH() * EDGE_Y
	Arrow(x, y, a, S(16), DEALER_COLOR)
	Label(x, y + (math.sin(a) > 0.5 and -S(30) or S(30)), text)
end

---------------------------------------------------------------------------
-- Look-at hints
---------------------------------------------------------------------------

local function IsCash(ent)
	return ent:GetNW2String("GYB_Kind", "") == "cash" or ent:GetNW2Int("GYB_Cash", 0) > 0
end

-- The hint for what you're looking at (within reach), or nil. Second value false: you can't do it now.
local function Hint(ply)
	local tr = ply:GetEyeTrace()
	local ent = tr.Entity
	if not IsValid(ent) or tr.HitPos:Distance(ply:EyePos()) > USE_RANGE then return nil end
	local key = string.upper(input.LookupBinding("+use") or "e")
	local fight = GetGlobalString("GYB_State", "") == "ACTIVE"
	local meth, cash = ply:GetNW2Int("GYB_Meth", 0), ply:GetNW2Int("GYB_Cash", 0)
	local class = ent:GetClass()
	if class == "gyb_package" then
		if IsCash(ent) then return string.format("[%s] Pick up cash", key), true end
		if meth >= CarryMax() then return string.format("You carry %d/%d meth", meth, CarryMax()), false end
		return string.format("[%s] Pick up meth", key), true
	elseif class == "gyb_dealer" then
		if not fight then return "Dealer · Only in fights", false end
		if meth <= 0 then return "Dealer · You carry no meth", false end
		return string.format("[%s] Sell to dealer", key), true
	elseif class == "npc_gyb_boss" and ent:GetNW2Entity("GYB_Owner") == ply and cash > 0 then
		if not fight then return "Hand in cash · Only in fights", false end
		return string.format("[%s] Hand in cash $%d", key, cash), true
	end
end

local function DrawHint(ply)
	if GYB.Build and GYB.Build.IsPlacing and GYB.Build.IsPlacing() then return end
	if vgui.CursorVisible() then return end
	local text, can = Hint(ply)
	if not text then return end
	surface.SetFont("GYB_MethHint")
	local tw, th = surface.GetTextSize(text)
	local w, h = tw + S(32), th + S(16)
	-- A bit below the build ghost's own labels, so they never sit on top of each other.
	local x, y = math.Round((ScrW() - w) / 2), math.Round(ScrH() / 2 + S(110))
	draw.RoundedBox(S(6), x, y, w, h, PANEL)
	-- Not possible now: outlined box and dim words, with the reason written out.
	if not can then
		surface.SetDrawColor(DIM)
		surface.DrawOutlinedRect(x, y, w, h, 1)
	end
	draw.SimpleText(text, "GYB_MethHint", ScrW() / 2, y + h / 2, can and WHITE or DIM, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

hook.Add("HUDPaint", "GYB_Meth", function()
	if not SHOW_STATES[GetGlobalString("GYB_State", "")] then return end
	local ply = LocalPlayer()
	if not IsValid(ply) then return end
	local alive = ply:Alive() and ply:GetObserverMode() == OBS_MODE_NONE
	for i = 1, 2 do
		local pos = GetGlobalVector("GYB_Dealer" .. i, vector_origin)
		if pos ~= vector_origin then DrawDealer(ply, pos) end
	end
	DrawCarry(ply)
	if alive then DrawHint(ply) end
end)
