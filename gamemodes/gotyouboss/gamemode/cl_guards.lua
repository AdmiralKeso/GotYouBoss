-- Talking to your guards (sprint 8 step 1): the "[E] Talk" hint, the dialog menu, the "guard this area" picker and
-- the speech text above a guard's head. Only shows state and sends your answer; the server decides.

GYB = GYB or {}
GYB.GuardTalk = GYB.GuardTalk or {}
local Talk = GYB.GuardTalk

local PANEL = Color(15, 15, 20, 235)
local ROW_BG = Color(255, 255, 255, 14)
local HOVER = Color(255, 255, 255, 34)
local WHITE = Color(255, 255, 255)
local DIM = Color(255, 255, 255, 140)
local CIRCLE = Color(255, 255, 255, 200)
local DENY_SOUND = "buttons/button10.wav"

local ORDER_NEVERMIND, ORDER_FOLLOW, ORDER_AREA, ORDER_BOSS = 0, 1, 2, 3
local ORDER_WORDS = { boss = "staying close to the boss", follow = "following you", area = "guarding an area" }
-- The buttons, in number-key order.
local CHOICES = {
	{ text = "Follow me", order = ORDER_FOLLOW },
	{ text = "Can you guard this area?", order = ORDER_AREA },
	{ text = "Stay close to the boss", order = ORDER_BOSS },
	{ text = "Nevermind", order = ORDER_NEVERMIND },
}

local USE_RANGE = 100 -- units: the "[E] Talk" hint
local LEAVE_RANGE = 250 -- walking further from the guard ends the talk (backstop; the server has the final say)
local AIM_RANGE = 3000
local SAY_TIME, SAY_SIGHT = 4, 1500
local GRACE = 0.3
-- 1080p pixels. The menu ends above the status line (880) and the key hints (940).
local WIN_W, WIN_Y = 520, 500
local ROW_H, ROW_GAP, HEAD_H = 50, 8, 92

local window = nil
local guard = nil -- the guard being talked to (menu or area picker)
local line = "" -- what that guard last said
local aiming = false
local says = {} -- guard -> { text, untilTime }
local wasAttack, wasAttack2 = false, false
local guarding, guardUntil = false, 0
local jWas = true

local function S(px)
	return math.Round(px * ScrH() / 1080)
end

local function CreateFonts()
	surface.CreateFont("GYB_Guard_Bold", { font = "Roboto", size = S(21), weight = 800 })
	surface.CreateFont("GYB_Guard_Say", { font = "Roboto", size = S(23), weight = 700 })
	surface.CreateFont("GYB_Guard_Text", { font = "Roboto", size = S(18), weight = 500 })
end
CreateFonts()
hook.Add("OnScreenSizeChanged", "GYB_GuardFonts", CreateFonts)

local function IsGuard(ent)
	return IsValid(ent) and ent:GetNW2Bool("GYB_Guard", false)
end

local function Send(target, order, pos)
	if not IsValid(target) then return end
	net.Start("GYB_GuardOrder")
	net.WriteEntity(target)
	net.WriteUInt(order, 2)
	if order == ORDER_AREA then net.WriteVector(pos) end
	net.SendToServer()
end

local function CloseWindow()
	if IsValid(window) then window:Remove() end
	window = nil
end

local function EndAim()
	if not aiming then return end
	aiming = false
	guarding, guardUntil = true, CurTime() + GRACE
end

-- Drop everything without answering (the server ended the talk).
local function Reset()
	CloseWindow()
	EndAim()
	guard = nil
end

-- Leave the talk: "Nevermind".
function Talk.Close()
	if not guard then return end
	Send(guard, ORDER_NEVERMIND)
	Reset()
end

function Talk.IsOpen()
	return guard ~= nil
end

local function StartAim()
	CloseWindow()
	aiming = true
	wasAttack, wasAttack2 = true, true -- the click on the button doesn't confirm
end

local function Choose(order)
	if not guard then return end
	if order == ORDER_AREA then
		StartAim()
		return
	end
	Send(guard, order)
	Reset()
end

local function OrderWords(ent)
	return ORDER_WORDS[ent:GetNW2String("GYB_GuardOrder", "boss")] or ORDER_WORDS.boss
end

local function OpenWindow()
	CloseWindow()
	local w = S(WIN_W)
	local h = S(HEAD_H) + #CHOICES * S(ROW_H + ROW_GAP) + S(10)
	window = vgui.Create("EditablePanel")
	window:SetSize(w, h)
	window:SetPos(math.Round((ScrW() - w) / 2), S(WIN_Y))
	window:MakePopup()
	window:SetKeyboardInputEnabled(false) -- cursor for answering; keys still go to the game
	window.Paint = function(self, pw, ph)
		draw.RoundedBox(S(6), 0, 0, pw, ph, PANEL)
		local state = IsValid(guard) and ("Your guard · " .. OrderWords(guard)) or "Your guard"
		draw.SimpleText(state, "GYB_Guard_Text", S(18), S(24), DIM, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText("\"" .. line .. "\"", "GYB_Guard_Say", S(18), S(62), WHITE, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end
	for i, choice in ipairs(CHOICES) do
		local b = vgui.Create("DButton", window)
		b:SetText("")
		b:SetPos(S(12), S(HEAD_H) + (i - 1) * S(ROW_H + ROW_GAP))
		b:SetSize(w - S(24), S(ROW_H))
		b.Paint = function(self, pw, ph)
			draw.RoundedBox(S(4), 0, 0, pw, ph, self:IsHovered() and HOVER or ROW_BG)
			local cap = S(30)
			surface.SetDrawColor(WHITE)
			surface.DrawOutlinedRect(S(10), (ph - cap) / 2, cap, cap, 1)
			draw.SimpleText(tostring(i), "GYB_Guard_Bold", S(10) + cap / 2, ph / 2, WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			draw.SimpleText(choice.text, "GYB_Guard_Bold", S(54), ph / 2, WHITE, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
		b.DoClick = function() Choose(choice.order) end
	end
end

net.Receive("GYB_GuardTalk", function()
	local ent = net.ReadEntity()
	if not IsValid(ent) then return end
	Reset()
	if GYB.Build then
		if GYB.Build.IsPlacing and GYB.Build.IsPlacing() then GYB.Build.StopPlacing() end
		if GYB.Build.CloseMenu then GYB.Build.CloseMenu() end
	end
	if GYB.Shop then GYB.Shop.Close() end
	if GYB.TopDown then GYB.TopDown.Exit() end
	guard = ent
	local said = says[ent]
	line = (said and CurTime() < said.untilTime) and said.text or "How you doing?"
	jWas = true
	OpenWindow()
end)

net.Receive("GYB_GuardTalkEnd", Reset)

net.Receive("GYB_GuardSay", function()
	local ent, text = net.ReadEntity(), net.ReadString()
	if not IsValid(ent) or text == "" then return end
	says[ent] = { text = text, untilTime = CurTime() + SAY_TIME }
	if ent == guard then line = text end
end)

-- Ends the talk on Esc, death, walking away, the guard gone, or another window (item menu, shop, objectives).
hook.Add("Think", "GYB_Guards", function()
	if not guard then return end
	local ply = LocalPlayer()
	if not IsValid(guard) then
		Reset()
		return
	end
	if gui.IsGameUIVisible() and input.IsKeyDown(KEY_ESCAPE) then
		gui.HideGameUI()
		Talk.Close()
		return
	end
	local code = input.GetKeyCode(GetConVarString("gyb_objectives_key"))
	local j = code and code > 0 and input.IsButtonDown(code) or false
	local state = GetGlobalString("GYB_State", "")
	if not ply:Alive() or (state ~= "PREP" and state ~= "ACTIVE") or (j and not jWas)
		or (GYB.ItemMenu and GYB.ItemMenu.IsOpen and GYB.ItemMenu.IsOpen())
		or (GYB.Shop and GYB.Shop.IsOpen())
		or (not guard:IsDormant() and ply:GetPos():Distance(guard:GetPos()) > LEAVE_RANGE) then
		Talk.Close()
		return
	end
	jWas = j
end)

-- 1-4 answer, E is "Nevermind", Q hands over to the build menu.
hook.Add("PlayerBindPress", "GYB_Guards", function(ply, bind, pressed)
	if not pressed or not guard then return end
	if string.find(bind, "+menu", 1, true) and not string.find(bind, "+menu_context", 1, true) then
		Talk.Close()
		return
	end
	if not IsValid(window) then return end
	local n = tonumber(string.match(bind, "^slot(%d)$") or "")
	if n and CHOICES[n] then
		Choose(CHOICES[n].order)
		return true
	end
	if string.find(bind, "+use", 1, true) then
		Talk.Close()
		return true
	end
end)

---------------------------------------------------------------------------
-- Guard this area: aim, left click confirms, right click cancels
---------------------------------------------------------------------------

local function AimSpot()
	local ply = LocalPlayer()
	local eye = ply:EyePos()
	local tr = util.TraceLine({ start = eye, endpos = eye + ply:GetAimVector() * AIM_RANGE, filter = ply })
	if not tr.Hit or tr.HitSky or tr.HitNormal.z < 0.7 then return nil end
	return tr.HitPos
end

hook.Add("CreateMove", "GYB_GuardAim", function(cmd)
	if aiming then
		local atk, atk2 = cmd:KeyDown(IN_ATTACK), cmd:KeyDown(IN_ATTACK2)
		if atk and not wasAttack then
			local spot = AimSpot()
			if spot then
				Send(guard, ORDER_AREA, spot)
				Reset()
			else
				surface.PlaySound(DENY_SOUND)
			end
		elseif atk2 and not wasAttack2 then
			Talk.Close()
		end
		wasAttack, wasAttack2 = atk, atk2
	elseif guarding then
		-- Keep the click that confirmed or cancelled away from your weapon until it's released.
		if CurTime() >= guardUntil and not cmd:KeyDown(IN_ATTACK) and not cmd:KeyDown(IN_ATTACK2) then
			guarding = false
			return
		end
	else
		return
	end
	cmd:RemoveKey(IN_ATTACK)
	cmd:RemoveKey(IN_ATTACK2)
end)

hook.Add("PostDrawTranslucentRenderables", "GYB_GuardAim", function(depth, skybox)
	if depth or skybox or not aiming then return end
	local spot = AimSpot()
	if not spot then return end
	local radius = (GYB.Config and GYB.Config.GuardRoamRadius) or 300
	local points, count = {}, 48
	for i = 0, count - 1 do
		local a = i / count * math.pi * 2
		local p = spot + Vector(math.cos(a) * radius, math.sin(a) * radius, 0)
		local tr = util.TraceLine({ start = p + Vector(0, 0, 80), endpos = p - Vector(0, 0, 300), mask = MASK_SOLID_BRUSHONLY })
		if tr.Hit and not tr.StartSolid then p.z = tr.HitPos.z end
		points[i + 1] = p + Vector(0, 0, 4)
	end
	render.SetColorMaterial()
	for i = 1, count do
		render.DrawBeam(points[i], points[i % count + 1], 4, 0, 1, CIRCLE)
	end
	render.DrawBeam(spot, spot + Vector(0, 0, 40), 3, 0, 1, CIRCLE)
end)

---------------------------------------------------------------------------
-- HUD: hint, area hint, speech
---------------------------------------------------------------------------

local function Box(text, font, cx, y, col)
	surface.SetFont(font)
	local tw, th = surface.GetTextSize(text)
	local w, h = tw + S(28), th + S(14)
	draw.RoundedBox(S(6), math.Round(cx - w / 2), y, w, h, PANEL)
	draw.SimpleText(text, font, cx, y + h / 2, col or WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	return h
end

local function DrawSpeech(ply)
	for ent, said in pairs(says) do
		if not IsValid(ent) or CurTime() >= said.untilTime then
			says[ent] = nil
		elseif ply:GetPos():DistToSqr(ent:GetPos()) < SAY_SIGHT * SAY_SIGHT then
			local screen = (ent:GetPos() + Vector(0, 0, ent:OBBMaxs().z + 14)):ToScreen()
			if screen.visible then Box(said.text, "GYB_Guard_Say", screen.x, screen.y - S(40)) end
		end
	end
end

hook.Add("HUDPaint", "GYB_Guards", function()
	local ply = LocalPlayer()
	if not IsValid(ply) then return end
	DrawSpeech(ply)
	if aiming then
		local y = math.Round(ScrH() / 2 + S(60))
		local h = Box(AimSpot() and "Guard here?" or "Aim at the ground", "GYB_Guard_Bold", ScrW() / 2, y)
		Box("[Left click] Guard this area · [Right click] Cancel", "GYB_Guard_Text", ScrW() / 2, y + h + S(6))
		return
	end
	if guard or vgui.CursorVisible() or not ply:Alive() then return end
	if GYB.Build and GYB.Build.IsPlacing and GYB.Build.IsPlacing() then return end
	local tr = ply:GetEyeTrace()
	local ent = tr.Entity
	if not IsGuard(ent) or ent:GetNW2Entity("GYB_Owner") ~= ply or tr.HitPos:Distance(ply:EyePos()) > USE_RANGE then return end
	local key = string.upper(input.LookupBinding("+use") or "e")
	-- Below the build tools' own label, so they don't sit on each other.
	Box(string.format("[%s] Talk · %s", key, OrderWords(ent)), "GYB_Guard_Bold", ScrW() / 2, math.Round(ScrH() / 2 + S(110)))
end)
