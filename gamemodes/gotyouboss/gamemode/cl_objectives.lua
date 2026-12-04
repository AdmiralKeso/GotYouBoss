-- Objectives HUD (sprint 7 step 4b): a small tab right of your boss health card shows how many are done. J (client
-- setting gyb_objectives_key) opens a scrollable window with your objectives as big cards; J, Esc or X closes it.
-- Also a short message with a sound when one is done. Only shows what the server sends; no game logic.

local PANEL = Color(15, 15, 20, 220)
local WHITE = Color(255, 255, 255)
local DIM = Color(255, 255, 255, 150)
local DONE_SOUND = "garrysmod/content_downloaded.wav"

local SHOW_STATES = { PREP = true, ACTIVE = true }
-- 1080p pixels. The boss card (cl_bosshud.lua) is at 38, 32, 460 x 114; tab and window start right of it, top-aligned.
local X, Y = 506, 32
local TAB_H, PAD = 40, 10
local WIN_W, WIN_H, WIN_HEAD, CARD_H, CARD_GAP = 620, 500, 56, 172, 12
local BAR_BG = Color(255, 255, 255, 30)
local CARD_BG = Color(255, 255, 255, 14)

-- How each objective counts (sprint 7 step 4b table), by id.
local HOW = {
	boss_damage = "Damage on enemy bosses, including by your guards and items.",
	kills = "Player kills, including by your guards and items.",
	meth = "Meth packages you sell to a dealer.",
	boss_kill = "You land the finishing blow on an enemy boss.",
	wood = "Wood props you place. Removing one takes it off the count.",
	survive = "Survive 5 minutes of the fight without dying.",
	building = "You land the finishing blow on an enemy building.",
}
local MSG_Y, MSG_TIME, MSG_FADE = 205, 3.5, 0.6 -- the message sits in the upper centre, above the status area

local keyVar = CreateClientConVar("gyb_objectives_key", "j", true, false,
	"Key that opens and closes your objectives (a key name like j, o or mouse3)")
local keyCode = nil
local function ReadKey()
	local code = input.GetKeyCode(keyVar:GetString())
	keyCode = (code and code > 0) and code or nil
end
ReadKey()
cvars.AddChangeCallback("gyb_objectives_key", ReadKey, "GYB_ObjectivesKey")

local window = nil
local wasDown = true
local wasAlive = true
local list = {} -- { id, text, progress, goal, done }
local messages = {} -- waiting "objective complete" messages, oldest first: { text, start }

-- Designed at 1920x1080, scaled to the real screen.
local function S(px)
	return math.Round(px * ScrH() / 1080)
end

local function CreateFonts()
	surface.CreateFont("GYB_ObjHead", { font = "Roboto", size = S(16), weight = 800 })
	surface.CreateFont("GYB_ObjRow", { font = "Roboto", size = S(19), weight = 700 })
	surface.CreateFont("GYB_ObjDone", { font = "Roboto", size = S(28), weight = 800 })
	surface.CreateFont("GYB_ObjSub", { font = "Roboto", size = S(20), weight = 500 })
	surface.CreateFont("GYB_ObjName", { font = "Roboto", size = S(26), weight = 800 })
end
CreateFonts()
hook.Add("OnScreenSizeChanged", "GYB_ObjectiveFonts", CreateFonts)

net.Receive("GYB_Objectives", function()
	list = {}
	for i = 1, net.ReadUInt(3) do
		list[i] = { id = net.ReadString(), text = net.ReadString(), progress = net.ReadUInt(10), goal = net.ReadUInt(10), done = net.ReadBool() }
	end
end)

net.Receive("GYB_ObjectiveDone", function()
	local text, reward = net.ReadString(), net.ReadUInt(16)
	messages[#messages + 1] = { title = string.format("Objective complete +$%d", reward), text = text }
	surface.PlaySound(DONE_SOUND)
end)

-- Ask for the list once, when the game is ready (covers joining mid-match).
local function Request()
	net.Start("GYB_ObjectivesRequest")
	net.SendToServer()
end
hook.Add("InitPostEntity", "GYB_Objectives", Request)

-- Words wrapped into lines that fit maxW.
local function Wrap(text, font, maxW)
	surface.SetFont(font)
	local lines, line = {}, ""
	for _, word in ipairs(string.Explode(" ", text)) do
		local try = line == "" and word or (line .. " " .. word)
		if line ~= "" and surface.GetTextSize(try) > maxW then
			lines[#lines + 1], line = line, word
		else
			line = try
		end
	end
	if line ~= "" then lines[#lines + 1] = line end
	return lines
end

-- A box; done ones are filled with a tick drawn from lines.
local function CheckBox(x, y, size, done)
	surface.SetDrawColor(done and WHITE or DIM)
	if not done then
		surface.DrawOutlinedRect(x, y, size, size, math.max(1, S(2)))
		return
	end
	surface.DrawRect(x, y, size, size)
	surface.SetDrawColor(PANEL.r, PANEL.g, PANEL.b, 255)
	for off = 0, math.max(1, S(2)) do
		surface.DrawLine(x + size * 0.18, y + size * 0.52 + off, x + size * 0.42, y + size * 0.74 + off)
		surface.DrawLine(x + size * 0.42, y + size * 0.74 + off, x + size * 0.82, y + size * 0.22 + off)
	end
end

local function KeyName()
	return string.upper(keyCode and keyVar:GetString() or "?")
end

-- A small outlined key cap; returns its width.
local function KeyCap(x, cy)
	local name = KeyName()
	surface.SetFont("GYB_ObjHead")
	local w, h = surface.GetTextSize(name) + S(14), S(20)
	surface.SetDrawColor(WHITE)
	surface.DrawOutlinedRect(x, cy - h / 2, w, h, 1)
	draw.SimpleText(name, "GYB_ObjHead", x + w / 2, cy, WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	return w
end

local function DoneCount()
	local n = 0
	for _, o in ipairs(list) do
		if o.done then n = n + 1 end
	end
	return n
end

-- Closed: "[J] Objectives 1/3".
local function DrawTab()
	local x, y, h = S(X), S(Y), S(TAB_H)
	local text = string.format("Objectives %d/%d", DoneCount(), #list)
	surface.SetFont("GYB_ObjRow")
	local tw = surface.GetTextSize(text)
	surface.SetFont("GYB_ObjHead")
	local capW = surface.GetTextSize(KeyName()) + S(14)
	local w = S(PAD) * 2 + capW + S(8) + tw
	draw.RoundedBox(S(6), x, y, w, h, PANEL)
	KeyCap(x + S(PAD), y + h / 2)
	draw.SimpleText(text, "GYB_ObjRow", x + S(PAD) + capW + S(8), y + h / 2, WHITE, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end

---------------------------------------------------------------------------
-- The window
---------------------------------------------------------------------------

local function Close()
	if IsValid(window) then window:Remove() end
	window = nil
end

-- One big card; reads the list each frame, so progress updates live.
local function PaintCard(i, pw, ph)
	local o = list[i]
	if not o then return end
	local pad = S(16)
	draw.RoundedBox(S(6), 0, 0, pw, ph, CARD_BG)
	CheckBox(pad, S(18), S(22), o.done)
	draw.SimpleText(o.text, "GYB_ObjName", pad + S(34), S(29), WHITE, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	if o.done then
		surface.SetFont("GYB_ObjRow")
		local tw, th = surface.GetTextSize("DONE")
		local bw, bh = tw + S(18), th + S(8)
		surface.SetDrawColor(WHITE)
		surface.DrawOutlinedRect(pw - pad - bw, S(29) - bh / 2, bw, bh, math.max(2, S(2)))
		draw.SimpleText("DONE", "GYB_ObjRow", pw - pad - bw / 2, S(29), WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	for n, line in ipairs(Wrap(HOW[o.id] or "", "GYB_ObjSub", pw - pad * 2)) do
		if n > 2 then break end
		draw.SimpleText(line, "GYB_ObjSub", pad, S(54) + (n - 1) * S(22), DIM, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	end
	-- Progress bar with n/goal.
	local count = string.format("%d/%d", math.min(o.progress, o.goal), o.goal)
	local barY, barH, countW = S(108), S(16), S(90)
	local barW = pw - pad * 2 - countW
	draw.RoundedBox(S(3), pad, barY, barW, barH, BAR_BG)
	local fill = math.floor(barW * math.Clamp((o.done and 1) or (o.progress / math.max(o.goal, 1)), 0, 1))
	if fill > 0 then draw.RoundedBox(S(3), pad, barY, fill, barH, WHITE) end
	draw.SimpleText(count, "GYB_ObjRow", pw - pad, barY + barH / 2, WHITE, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	local reward = (GYB.Config and GYB.Config.ObjectiveReward) or 200
	local text = string.format(o.done and "Reward $%d paid" or "Reward $%d", reward)
	draw.SimpleText(text, "GYB_ObjRow", pad, ph - S(24), WHITE, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end

local function Open()
	if IsValid(window) or #list == 0 then return end
	if GYB.Build and GYB.Build.CloseMenu then GYB.Build.CloseMenu() end
	local w, h = S(WIN_W), math.min(S(WIN_H), ScrH() - S(Y) * 2)
	window = vgui.Create("EditablePanel")
	window:SetPos(S(X), S(Y))
	window:SetSize(w, h)
	window:MakePopup()
	window:SetKeyboardInputEnabled(false) -- cursor for scrolling; keys still go to the game
	window.count = #list
	window.Paint = function(self, pw, ph)
		draw.RoundedBox(S(6), 0, 0, pw, ph, Color(PANEL.r, PANEL.g, PANEL.b, 245))
		local cy = S(WIN_HEAD) / 2
		draw.SimpleText(string.format("Objectives %d/%d", DoneCount(), #list), "GYB_ObjName", S(16), cy, WHITE, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		surface.SetFont("GYB_ObjHead")
		local capW = surface.GetTextSize(KeyName()) + S(14)
		local hint = "close"
		surface.SetFont("GYB_ObjHead")
		local hw = surface.GetTextSize(hint)
		local right = pw - S(70)
		draw.SimpleText(hint, "GYB_ObjHead", right, cy, DIM, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		KeyCap(right - hw - S(8) - capW, cy)
	end

	local x = vgui.Create("DButton", window)
	x:SetText("")
	x:SetSize(S(40), S(40))
	x:SetPos(w - S(52), S(8))
	x.Paint = function(self, pw, ph)
		draw.RoundedBox(S(4), 0, 0, pw, ph, self:IsHovered() and BAR_BG or CARD_BG)
		draw.SimpleText("X", "GYB_ObjRow", pw / 2, ph / 2, WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	x.DoClick = Close

	local scroll = vgui.Create("DScrollPanel", window)
	scroll:SetPos(S(12), S(WIN_HEAD))
	scroll:SetSize(w - S(24), h - S(WIN_HEAD) - S(12))
	local bar = scroll:GetVBar()
	bar:SetWide(S(10))
	bar:SetHideButtons(true)
	bar.Paint = function(self, pw, ph) draw.RoundedBox(S(4), 0, 0, pw, ph, CARD_BG) end
	bar.btnGrip.Paint = function(self, pw, ph) draw.RoundedBox(S(4), 0, 0, pw, ph, DIM) end
	for i = 1, #list do
		local card = vgui.Create("DPanel", scroll)
		card:SetPos(0, (i - 1) * S(CARD_H + CARD_GAP))
		card:SetSize(w - S(24) - S(18), S(CARD_H))
		card.Paint = function(self, pw, ph) PaintCard(i, pw, ph) end
	end
end

-- J opens / closes. Not while typing in chat, a text field or the console, or in the main menu. Also closes the
-- window on Esc, when you die, when the match leaves prep / fight, or when the item menu opens.
hook.Add("Think", "GYB_ObjectivesKey", function()
	local ply = LocalPlayer()
	if not IsValid(ply) then return end
	local inMatch = SHOW_STATES[GetGlobalString("GYB_State", "")]
	local itemMenu = GYB.ItemMenu and GYB.ItemMenu.IsOpen and GYB.ItemMenu.IsOpen()
	local alive = ply:Alive()
	if IsValid(window) then
		if gui.IsGameUIVisible() and input.IsKeyDown(KEY_ESCAPE) then
			gui.HideGameUI()
			Close()
		elseif not inMatch or itemMenu or (wasAlive and not alive) or #list == 0 then
			Close()
		elseif window.count ~= #list then
			Close()
			Open()
		end
	end
	wasAlive = alive
	if not keyCode then return end
	local down = input.IsButtonDown(keyCode)
	if down and not wasDown and not ply:IsTyping() and not gui.IsGameUIVisible() and not gui.IsConsoleVisible()
		and not IsValid(vgui.GetKeyboardFocus()) then
		if IsValid(window) then
			Close()
		elseif inMatch and not itemMenu then
			Open()
		end
	end
	wasDown = down
end)

-- Q (the build menu) takes over from the window. Returns nothing, so the build menu still opens.
hook.Add("PlayerBindPress", "GYB_Objectives", function(ply, bind, pressed)
	if pressed and string.find(bind, "+menu", 1, true) and not string.find(bind, "+menu_context", 1, true) then Close() end
end)

local function DrawMessage()
	local m = messages[1]
	if not m then return end
	m.start = m.start or CurTime()
	local age = CurTime() - m.start
	if age >= MSG_TIME then
		table.remove(messages, 1)
		return
	end
	surface.SetFont("GYB_ObjDone")
	local w1, h1 = surface.GetTextSize(m.title)
	surface.SetFont("GYB_ObjSub")
	local w2, h2 = surface.GetTextSize(m.text)
	local w, h = math.max(w1, w2) + S(40), h1 + h2 + S(18)
	local x, y = math.Round((ScrW() - w) / 2), S(MSG_Y)
	surface.SetAlphaMultiplier(math.Clamp((MSG_TIME - age) / MSG_FADE, 0, 1))
	draw.RoundedBox(S(6), x, y, w, h, PANEL)
	surface.SetDrawColor(WHITE)
	surface.DrawOutlinedRect(x, y, w, h, math.max(1, S(2)))
	draw.SimpleText(m.title, "GYB_ObjDone", ScrW() / 2, y + S(8), WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
	draw.SimpleText(m.text, "GYB_ObjSub", ScrW() / 2, y + S(10) + h1, WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
	surface.SetAlphaMultiplier(1)
end

hook.Add("HUDPaint", "GYB_Objectives", function()
	if not SHOW_STATES[GetGlobalString("GYB_State", "")] then
		if #messages > 0 then messages = {} end
		return
	end
	if #list > 0 and not IsValid(window) then DrawTab() end
	DrawMessage()
end)
