-- Shop (sprint 7 step 5): the window you get from E on your own shop, the "[E] Open shop" hint, and the buy
-- requests (also used by the build menu's "Buy shop" button). Only shows state and sends choices; the server
-- checks money, stock and range.

GYB = GYB or {}
GYB.Shop = GYB.Shop or {}
local Shop = GYB.Shop

local PANEL = Color(15, 15, 20, 245)
local ROW_BG = Color(255, 255, 255, 14)
local HOVER = Color(255, 255, 255, 34)
local LINE = Color(255, 255, 255, 40)
local WHITE = Color(255, 255, 255)
local DIM = Color(255, 255, 255, 120)
local DARK = Color(15, 15, 20)
local DENY_SOUND = "buttons/button10.wav"

local USE_RANGE = 100 -- units from your eyes: the "[E] Open shop" hint, as far as the server's E reaches (sv_shop.lua)
-- Walking away: the server closes at 220 from the middle of the shop; this is only a backstop, measured to the part
-- you opened it on (keeper, table or an item), which can be some way off the middle.
local LEAVE_RANGE = 280
local BUY_GAP = 0.3
local WIN_W, WIN_H = 900, 640 -- 1080p pixels
local BUILDINGS = { "tower", "meth" } -- extra buildings the shop sells

local window = nil
local shopEnt = nil
local items = {}
local tab = "cards"
local message, messageUntil, messageBad = "", 0, false
local nextBuy = 0
local useWas, jWas = true, true

local function S(px)
	return math.Round(px * ScrH() / 1080)
end

local function CreateFonts()
	surface.CreateFont("GYB_Shop_Title", { font = "Roboto", size = S(30), weight = 800 })
	surface.CreateFont("GYB_Shop_Bold", { font = "Roboto", size = S(21), weight = 800 })
	surface.CreateFont("GYB_Shop_Text", { font = "Roboto", size = S(19), weight = 500 })
	surface.CreateFont("GYB_Shop_Tier", { font = "Roboto", size = S(16), weight = 800 })
end
CreateFonts()
hook.Add("OnScreenSizeChanged", "GYB_ShopFonts", CreateFonts)

local function Cfg(key, fallback)
	local v = GYB.Config and GYB.Config[key]
	if v == nil then return fallback end
	return v
end

-- Prices from the config (fallbacks: the owner's prices).
function Shop.ItemPrice(tier)
	local prices = Cfg("ShopItemPrices", { 50, 100, 200, 400 })
	return prices[tier] or prices[1] or 0
end

function Shop.BuildingPrice(id)
	local prices = Cfg("ShopBuildingPrices", { tower = 150, meth = 100, shop = 200 })
	return prices[id] or 0
end

function Shop.Money()
	local ply = LocalPlayer()
	return IsValid(ply) and ply:GetNW2Int("GYB_Money", 0) or 0
end

local function Stock(id)
	local ply = LocalPlayer()
	return IsValid(ply) and ply:GetNW2Int("GYB_BLeft_" .. id, 0) or 0
end

local function Say(text, bad)
	message, messageUntil, messageBad = text, CurTime() + 4, bad
	if not IsValid(window) then hook.Run("GYB_LockedNotice", text) end
end

-- Send a buy request ("bundle" | "item" | "ammo" | "building"), unless you clearly can't afford it.
function Shop.Buy(kind, id, price)
	if price and Shop.Money() < price then
		surface.PlaySound(DENY_SOUND)
		Say(string.format("Not enough money: you need $%d", price), true)
		return
	end
	if CurTime() < nextBuy then return end
	nextBuy = CurTime() + BUY_GAP
	net.Start("GYB_ShopBuy")
	net.WriteString(kind)
	net.WriteString(id or "")
	net.SendToServer()
end

net.Receive("GYB_ShopResult", function()
	local ok, text = net.ReadBool(), net.ReadString()
	if not ok then surface.PlaySound(DENY_SOUND) end
	if text ~= "" then Say(text, not ok) end
end)

---------------------------------------------------------------------------
-- The window
---------------------------------------------------------------------------

function Shop.IsOpen()
	return IsValid(window)
end

function Shop.Close()
	if IsValid(window) then window:Remove() end
	window = nil
end

local function Cut(text, font, maxW)
	surface.SetFont(font)
	if surface.GetTextSize(text) <= maxW then return text end
	while #text > 0 do
		text = string.sub(text, 1, (utf8.offset(text, -1) or #text) - 1)
		if surface.GetTextSize(text .. "…") <= maxW then break end
	end
	return text .. "…"
end

-- A buy button. Unaffordable: outlined only, dim, and the words "Need $x" (never colour alone).
local function BuyButton(parent, x, y, w, h, price, onClick)
	local b = vgui.Create("DButton", parent)
	b:SetText("")
	b:SetPos(x, y)
	b:SetSize(w, h)
	b.Paint = function(self, pw, ph)
		if Shop.Money() >= price then
			draw.RoundedBox(S(4), 0, 0, pw, ph, self:IsHovered() and WHITE or Color(215, 215, 222))
			draw.SimpleText("Buy $" .. price, "GYB_Shop_Bold", pw / 2, ph / 2, DARK, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		else
			surface.SetDrawColor(DIM)
			surface.DrawOutlinedRect(0, 0, pw, ph, 1)
			draw.SimpleText("Need $" .. price, "GYB_Shop_Bold", pw / 2, ph / 2, DIM, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end
	b.DoClick = onClick
	return b
end

-- A row with a title, a line of text and a buy button on the right.
local function OfferRow(scroll, y, w, h, title, getText, price, onClick)
	local row = vgui.Create("DPanel", scroll)
	row:SetPos(0, y)
	row:SetSize(w, h)
	local bw, bh = S(170), S(48)
	row.Paint = function(self, pw, ph)
		draw.RoundedBox(S(6), 0, 0, pw, ph, ROW_BG)
		local maxW = pw - bw - S(48)
		draw.SimpleText(Cut(title, "GYB_Shop_Bold", maxW), "GYB_Shop_Bold", S(16), ph / 2 - S(15), WHITE, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText(Cut(getText(), "GYB_Shop_Text", maxW), "GYB_Shop_Text", S(16), ph / 2 + S(15), DIM, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end
	BuyButton(row, w - bw - S(14), math.Round((h - bh) / 2), bw, bh, price, onClick)
	return row
end

local function BuildCards(scroll, w)
	local price, size = Cfg("ShopBundlePrice", 150), Cfg("ShopBundleSize", 5)
	local bundle = OfferRow(scroll, 0, w, S(100), string.format("Card bundle: %d random cards", size),
		function() return "Same rarity chances as your start cards, no doubles" end, price,
		function() Shop.Buy("bundle", "", price) end)
	bundle.PaintOver = function(self, pw, ph)
		surface.SetDrawColor(WHITE)
		surface.DrawOutlinedRect(0, 0, pw, ph, math.max(2, S(3)))
	end

	local y = S(112)
	local MI = GYB.MyItems
	for tier = 1, 4 do
		local group = {}
		for _, item in ipairs(items) do
			if item.tier == tier then group[#group + 1] = item end
		end
		if #group > 0 then
			local head = vgui.Create("DPanel", scroll)
			head:SetPos(0, y)
			head:SetSize(w, S(36))
			local count = #group
			head.Paint = function(self, pw, ph)
				local bw = MI.DrawTierBox(0, S(7), tier, "GYB_Shop_Tier", TEXT_ALIGN_LEFT)
				draw.SimpleText(string.format("$%d each · %d to choose", Shop.ItemPrice(tier), count), "GYB_Shop_Text", bw + S(12), ph / 2, WHITE, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			end
			y = y + S(40)
			for _, item in ipairs(group) do
				local row = vgui.Create("DPanel", scroll)
				row:SetPos(0, y)
				row:SetSize(w, S(60))
				local cost = Shop.ItemPrice(tier)
				local bw, bh = S(150), S(42)
				row.Paint = function(self, pw, ph)
					draw.RoundedBox(S(4), 0, 0, pw, ph, ROW_BG)
					local icon = S(48)
					MI.DrawIcon(S(8), (ph - icon) / 2, icon, icon, item, "GYB_Shop_Tier")
					local nx = S(8) + icon + S(12)
					local maxW = pw - nx - bw - S(190)
					draw.SimpleText(Cut(item.name, "GYB_Shop_Bold", maxW), "GYB_Shop_Bold", nx, ph / 2, WHITE, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
					draw.SimpleText(MI.KindWord(item), "GYB_Shop_Tier", pw - bw - S(160), ph / 2, DIM, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
					MI.DrawFrame(0, 0, pw, ph, tier, WHITE)
				end
				BuyButton(row, w - bw - S(10), math.Round((S(60) - bh) / 2), bw, bh, cost, function() Shop.Buy("item", item.id, cost) end)
				y = y + S(66)
			end
			y = y + S(8)
		end
	end
end

local function BuildAmmo(scroll, w)
	local price = Cfg("ShopAmmoPrice", 25)
	OfferRow(scroll, 0, w, S(100), "Ammo refill", function() return "Refills the ammo for the weapons you carry" end, price,
		function() Shop.Buy("ammo", "", price) end)
end

local function BuildBuildings(scroll, w)
	for i, id in ipairs(BUILDINGS) do
		local def = GYB.Buildings and GYB.Buildings.Get and GYB.Buildings.Get(id)
		local price = Shop.BuildingPrice(id)
		OfferRow(scroll, (i - 1) * S(112), w, S(100), (def and def.name) or id,
			function() return string.format("In stock to place: %d · removing a bought one gives half back", Stock(id)) end,
			price, function() Shop.Buy("building", id, price) end)
	end
end

local function Fill()
	if not IsValid(window) then return end
	local scroll = window.scroll
	scroll:Clear()
	scroll:GetVBar():SetScroll(0)
	local w = scroll:GetWide() - S(16)
	if tab == "ammo" then
		BuildAmmo(scroll, w)
	elseif tab == "buildings" then
		BuildBuildings(scroll, w)
	else
		BuildCards(scroll, w)
	end
end

local function Open()
	Shop.Close()
	if GYB.Build then
		if GYB.Build.IsPlacing and GYB.Build.IsPlacing() then GYB.Build.StopPlacing() end
		if GYB.Build.CloseMenu then GYB.Build.CloseMenu() end
	end
	if GYB.TopDown then GYB.TopDown.Exit() end

	local w, h = S(WIN_W), S(WIN_H)
	window = vgui.Create("EditablePanel")
	window:SetSize(w, h)
	window:Center()
	window:MakePopup()
	window:SetKeyboardInputEnabled(false) -- cursor for buying; keys still go to the game (walk away, E, B)
	window.Paint = function(self, pw, ph)
		draw.RoundedBox(S(6), 0, 0, pw, ph, PANEL)
		draw.SimpleText("SHOP", "GYB_Shop_Title", S(20), S(32), WHITE, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText("Your money: $" .. Shop.Money(), "GYB_Shop_Title", pw / 2, S(32), WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText("E / Esc to close", "GYB_Shop_Text", pw - S(70), S(32), DIM, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		surface.SetDrawColor(LINE)
		surface.DrawRect(0, S(64), pw, 1)
		surface.DrawRect(0, ph - S(52), pw, 1)
		-- Answers from the server show here; a refusal gets a boxed "!".
		if CurTime() < messageUntil then
			local text = messageBad and ("!  " .. message) or message
			draw.SimpleText(Cut(text, "GYB_Shop_Bold", pw - S(40)), "GYB_Shop_Bold", pw / 2, ph - S(26), WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end

	local close = vgui.Create("DButton", window)
	close:SetText("")
	close:SetPos(w - S(54), S(12))
	close:SetSize(S(40), S(40))
	close.Paint = function(self, pw, ph)
		draw.RoundedBox(S(4), 0, 0, pw, ph, self:IsHovered() and HOVER or ROW_BG)
		draw.SimpleText("X", "GYB_Shop_Bold", pw / 2, ph / 2, WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	close.DoClick = Shop.Close

	local x = S(20)
	for _, t in ipairs({ { "cards", "Cards" }, { "ammo", "Ammo" }, { "buildings", "Buildings" } }) do
		local b = vgui.Create("DButton", window)
		b:SetText("")
		b:SetPos(x, S(74))
		b:SetSize(S(170), S(44))
		b.Paint = function(self, pw, ph)
			local active = tab == t[1]
			draw.RoundedBox(S(4), 0, 0, pw, ph, (active or self:IsHovered()) and HOVER or ROW_BG)
			if active then draw.RoundedBox(0, 0, ph - S(4), pw, S(4), WHITE) end
			draw.SimpleText(t[2], "GYB_Shop_Bold", pw / 2, ph / 2, active and WHITE or DIM, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
		b.DoClick = function()
			tab = t[1]
			Fill()
		end
		x = x + S(178)
	end

	local scroll = vgui.Create("DScrollPanel", window)
	scroll:SetPos(S(20), S(130))
	scroll:SetSize(w - S(40), h - S(130) - S(62))
	local bar = scroll:GetVBar()
	bar:SetWide(S(10))
	bar:SetHideButtons(true)
	bar.Paint = function(self, pw, ph) draw.RoundedBox(S(4), 0, 0, pw, ph, ROW_BG) end
	bar.btnGrip.Paint = function(self, pw, ph) draw.RoundedBox(S(4), 0, 0, pw, ph, DIM) end
	window.scroll = scroll
	useWas, jWas = true, true
	Fill()
end

net.Receive("GYB_ShopOpen", function()
	shopEnt = net.ReadEntity()
	items = {}
	for i = 1, net.ReadUInt(16) do
		items[i] = { id = net.ReadString(), name = net.ReadString(), tier = net.ReadUInt(3), kind = net.ReadString(), model = net.ReadString() }
	end
	tab, message, messageUntil = "cards", "", 0
	Open()
end)

net.Receive("GYB_ShopClose", Shop.Close)

-- Closes on Esc, walking away, death, the shop gone, the match leaving prep / fight, the item menu or objectives.
hook.Add("Think", "GYB_Shop", function()
	if not IsValid(window) then return end
	local ply = LocalPlayer()
	local state = GetGlobalString("GYB_State", "")
	if gui.IsGameUIVisible() and input.IsKeyDown(KEY_ESCAPE) then
		gui.HideGameUI()
		Shop.Close()
		return
	end
	local jCode = input.GetKeyCode(GetConVarString("gyb_objectives_key"))
	local j = jCode and jCode > 0 and input.IsButtonDown(jCode) or false
	local away = not IsValid(shopEnt) or (not shopEnt:IsDormant() and ply:GetPos():Distance(shopEnt:GetPos()) > LEAVE_RANGE)
	if not ply:Alive() or away or (state ~= "PREP" and state ~= "ACTIVE") or (j and not jWas)
		or (GYB.ItemMenu and GYB.ItemMenu.IsOpen and GYB.ItemMenu.IsOpen()) then
		Shop.Close()
		return
	end
	jWas = j
end)

-- E closes (and doesn't use the shop again); Q hands over to the build menu.
hook.Add("PlayerBindPress", "GYB_Shop", function(ply, bind, pressed)
	if not pressed or not IsValid(window) then return end
	if string.find(bind, "+use", 1, true) then
		Shop.Close()
		return true
	end
	if string.find(bind, "+menu", 1, true) and not string.find(bind, "+menu_context", 1, true) then Shop.Close() end
end)

-- "[E] Open shop" on your own shop.
hook.Add("HUDPaint", "GYB_ShopHint", function()
	if IsValid(window) or vgui.CursorVisible() then return end
	local state = GetGlobalString("GYB_State", "")
	if state ~= "PREP" and state ~= "ACTIVE" then return end
	if GYB.Build and GYB.Build.IsPlacing and GYB.Build.IsPlacing() then return end
	local ply = LocalPlayer()
	if not IsValid(ply) or not ply:Alive() then return end
	local tr = ply:GetEyeTrace()
	local ent = tr.Entity
	if not IsValid(ent) or ent:GetNW2String("GYB_Building", "") ~= "shop" or ent:GetNW2Entity("GYB_Owner") ~= ply then return end
	if tr.HitPos:Distance(ply:EyePos()) > USE_RANGE then return end
	local text = string.format("[%s] Open shop", string.upper(input.LookupBinding("+use") or "e"))
	surface.SetFont("GYB_Shop_Bold")
	local tw, th = surface.GetTextSize(text)
	local w, h = tw + S(32), th + S(16)
	-- Below the build tools' own label, so they don't sit on each other.
	local x, y = math.Round((ScrW() - w) / 2), math.Round(ScrH() / 2 + S(110))
	draw.RoundedBox(S(6), x, y, w, h, PANEL)
	draw.SimpleText(text, "GYB_Shop_Bold", ScrW() / 2, y + h / 2, WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end)
