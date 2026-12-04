-- Build menu (design: design/hud/build-menu.md v2.2). Hold Q in prep: a centred panel with WOOD and ITEMS tabs.
-- Picking a wood prop (or PLACE on an item) closes the menu and starts ghost placement (cl_buildghost.lua).
-- TAKE gives a weapon item straight away. Item data and tier drawing come from cl_items.lua (GYB.MyItems).
-- Only shows state and sends the player's choice; the server checks limits and range.

GYB = GYB or {}
GYB.Build = GYB.Build or {}

local PANEL_BG = Color(15, 15, 20, 235)
local TILE_BG = Color(255, 255, 255, 14)
local TILE_HOVER = Color(255, 255, 255, 34)
local TILE_DIM = Color(15, 15, 20, 170)
local LINE = Color(255, 255, 255, 40)
local WHITE = Color(255, 255, 255)
local DIM = Color(255, 255, 255, 120)
local SEG_EMPTY = Color(255, 255, 255, 30)
local DENY_SOUND = "buttons/button10.wav"

local menu = nil
local lastTab = "wood"
local lastPrep = nil -- GYB_StateEnd of the prep the tab was remembered in

-- Designed at 1920x1080, scaled to the real screen.
local function S(px)
	return math.Round(px * ScrH() / 1080)
end

local function CreateFonts()
	surface.CreateFont("GYB_BM_Title", { font = "Roboto", size = S(24), weight = 800 })
	surface.CreateFont("GYB_BM_Bold", { font = "Roboto", size = S(20), weight = 700 })
	surface.CreateFont("GYB_BM_Text", { font = "Roboto", size = S(20), weight = 500 })
	surface.CreateFont("GYB_BM_Small", { font = "Roboto", size = S(18), weight = 500 })
	surface.CreateFont("GYB_BM_Stamp", { font = "Roboto", size = S(24), weight = 800 })
	surface.CreateFont("GYB_BM_Tag", { font = "Roboto", size = S(16), weight = 800 })
end
CreateFonts()
hook.Add("OnScreenSizeChanged", "GYB_BuildMenuFonts", CreateFonts)

local function Cfg(key, fallback)
	local v = GYB.Config and GYB.Config[key]
	if v == nil then return fallback end
	return v
end

-- Your boss's position, or nil when you have no boss. Shared with cl_buildghost.lua.
function GYB.Build.BossPos()
	local ply = LocalPlayer()
	if not IsValid(ply) then return nil end
	local pos = ply:GetNW2Vector("GYB_BossPos", vector_origin)
	if pos == vector_origin then return nil end
	return pos
end

function GYB.Build.Count()
	local ply = LocalPlayer()
	return IsValid(ply) and ply:GetNW2Int("GYB_BuildCount", 0) or 0
end

-- The WOOD list, edited by admins in the item menu and sent by the server.
GYB.Build.propsVersion = GYB.Build.propsVersion or 0

net.Receive("GYB_PropList", function()
	local len = net.ReadUInt(16)
	local json = util.Decompress(net.ReadData(len))
	local raw = json and util.JSONToTable(json, true, true) -- keep numeric-looking strings as strings
	if not raw then return end
	local list = {}
	for _, r in ipairs(raw) do
		list[#list + 1] = { id = tostring(r.id or ""), name = tostring(r.name or r.id or "?"), model = tostring(r.model or ""), size = tostring(r.size or "") }
	end
	GYB.Config.BuildProps = list
	GYB.Build.propsVersion = GYB.Build.propsVersion + 1
	if GYB.ItemMenu and GYB.ItemMenu.PropsChanged then GYB.ItemMenu.PropsChanged(list) end
end)

local function IsFull()
	return GYB.Build.Count() >= Cfg("BuildMaxProps", 50)
end

local function TimeText()
	if GetGlobalString("GYB_State", "") == "ACTIVE" then return "fight · build mode" end
	local left = math.max(0, math.ceil(GetGlobalFloat("GYB_StateEnd", 0) - CurTime()))
	return string.format("prep · %d:%02d left", math.floor(left / 60), left % 60)
end

-- Range line in the header. Returns the text and whether it's a warning.
local function RangeText()
	local boss = GYB.Build.BossPos()
	if not boss then return "No boss", true end
	local radius = Cfg("BuildRadius", 500)
	local d = math.Round(LocalPlayer():GetPos():Distance(boss))
	if d > radius then
		return string.format("Too far from your boss: %d / %d", d, radius), true
	end
	return string.format("Your boss: %d / %d units", d, radius), false
end

local function CloseMenu()
	if IsValid(menu) then menu:Remove() end
	menu = nil
end
GYB.Build.CloseMenu = CloseMenu

local ShowTab -- defined below; the tabs rebuild themselves when their lists change

local function BuildWoodTab(body)
	local props = {}
	for _, prop in ipairs(Cfg("BuildProps", {})) do
		-- Props whose model is missing aren't offered (the item menu shows them as NO MODEL).
		if prop.model and prop.model ~= "" and file.Exists(prop.model, "GAME") then props[#props + 1] = prop end
	end
	local cols, gap = 5, S(12)
	local th, iconSize = S(170), S(96)
	local areaH = th * 2 + gap -- two rows fit; more than 10 props scroll
	local overflow = math.ceil(#props / cols) > 2

	-- Rebuild when an admin changes the list.
	body.propsVersion = GYB.Build.propsVersion
	body.Think = function(self)
		if GYB.Build.propsVersion ~= self.propsVersion then ShowTab(self, "wood") end
	end

	local scroll = vgui.Create("DScrollPanel", body)
	scroll:SetPos(0, 0)
	scroll:SetSize(body:GetWide(), areaH)
	local bar = scroll:GetVBar()
	bar:SetWide(S(8))
	bar:SetHideButtons(true)
	bar.Paint = function(self, pw, ph) draw.RoundedBox(S(4), 0, 0, pw, ph, TILE_BG) end
	bar.btnGrip.Paint = function(self, pw, ph) draw.RoundedBox(S(4), 0, 0, pw, ph, DIM) end
	local tw = math.floor((body:GetWide() - (overflow and S(16) or 0) - gap * (cols - 1)) / cols)

	for i, prop in ipairs(props) do
		local col, row = (i - 1) % cols, math.floor((i - 1) / cols)
		local tile = vgui.Create("DButton", scroll)
		tile:SetText("")
		tile:SetPos(col * (tw + gap), row * (th + gap))
		tile:SetSize(tw, th)

		local icon = vgui.Create("SpawnIcon", tile)
		icon:SetModel(prop.model)
		icon:SetSize(iconSize, iconSize)
		icon:SetPos(math.Round((tw - iconSize) / 2), S(12))
		icon:SetMouseInputEnabled(false)

		tile.Paint = function(self, pw, ph)
			local blocked = IsFull() or not GYB.Build.BossPos()
			draw.RoundedBox(S(4), 0, 0, pw, ph, (self:IsHovered() and not blocked) and TILE_HOVER or TILE_BG)
			draw.SimpleText(prop.name or prop.id or "?", "GYB_BM_Bold", pw / 2, ph - S(48), blocked and DIM or WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			draw.SimpleText(prop.size or "", "GYB_BM_Small", pw / 2, ph - S(22), DIM, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
		-- Drawn over the icon: greyed out with a FULL stamp (word, not colour).
		tile.PaintOver = function(self, pw, ph)
			if not IsFull() then return end
			draw.RoundedBox(S(4), 0, 0, pw, ph, TILE_DIM)
			surface.SetFont("GYB_BM_Stamp")
			local sw, sh = surface.GetTextSize("FULL")
			local bw, bh = sw + S(20), sh + S(6)
			local bx, by = math.Round((pw - bw) / 2), math.Round(ph * 0.35 - bh / 2)
			surface.SetDrawColor(WHITE)
			surface.DrawOutlinedRect(bx, by, bw, bh, math.max(2, S(3)))
			draw.SimpleText("FULL", "GYB_BM_Stamp", pw / 2, by + bh / 2, WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
		tile.DoClick = function()
			if IsFull() or not GYB.Build.BossPos() then
				surface.PlaySound(DENY_SOUND)
				return
			end
			CloseMenu()
			if GYB.Build.StartPlacing then GYB.Build.StartPlacing(prop) end
		end
	end

	-- Counter meter and the FULL note under the grid.
	local meterY = areaH + S(16)
	body.Paint = function(self, pw, ph)
		if #props == 0 then
			draw.SimpleText("No building props. An admin can add them in the item menu (F4)", "GYB_BM_Bold", pw / 2, areaH / 2, WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
		local max, count = Cfg("BuildMaxProps", 50), GYB.Build.Count()
		-- Plain bar, so any limit fits (50 now).
		local barW, segH = S(580), S(14)
		draw.RoundedBox(0, 0, meterY, barW, segH, SEG_EMPTY)
		local fill = math.floor(barW * math.Clamp(count / math.max(max, 1), 0, 1))
		if fill > 0 then draw.RoundedBox(0, 0, meterY, fill, segH, WHITE) end
		draw.SimpleText(string.format("%d / %d used", count, max), "GYB_BM_Bold", barW + S(12), meterY + segH / 2, WHITE, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		if count >= max then
			draw.SimpleText("Limit reached: aim at one of your props and press R to remove it", "GYB_BM_Bold", 0, meterY + segH + S(22), WHITE, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
	end
end

local function ItemsLeft()
	return GYB.MyItems and GYB.MyItems.Left and GYB.MyItems.Left() or 0
end


-- ITEMS tab: one row per unused item (kind, then tier, then name). Used items vanish (single use).
local function BuildItemsTab(body)
	local MI = GYB.MyItems
	local list = (MI and MI.Unused) and MI.Unused() or {}
	body.itemsVersion = MI and MI.version or 0

	body.Paint = function(self, pw, ph)
		if #list > 0 then return end
		local text = (MI and MI.HasAny()) and "All items used" or "No items yet"
		draw.SimpleText(text, "GYB_BM_Bold", pw / 2, ph / 2, DIM, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	body.Think = function(self)
		if GYB.MyItems and GYB.MyItems.version ~= self.itemsVersion then ShowTab(self, "items") end
	end

	local rowH, gap = S(72), S(10)
	local kindW, iconSize, tierW, btnW, btnH = S(96), S(52), S(150), S(100), S(44)
	-- Any number of items (owner): the rows scroll; the mouse wheel or the bar on the right moves them.
	local scroll = vgui.Create("DScrollPanel", body)
	scroll:Dock(FILL)
	local bar = scroll:GetVBar()
	bar:SetWide(S(8))
	bar:SetHideButtons(true)
	bar.Paint = function(self, pw, ph) draw.RoundedBox(S(4), 0, 0, pw, ph, TILE_BG) end
	bar.btnGrip.Paint = function(self, pw, ph) draw.RoundedBox(S(4), 0, 0, pw, ph, DIM) end
	local overflow = #list * (rowH + gap) - gap > body:GetTall()
	local rowW = body:GetWide() - (overflow and S(16) or 0)
	for i, e in ipairs(list) do
		local info = e.info
		local row = vgui.Create("DPanel", scroll)
		row:SetPos(0, (i - 1) * (rowH + gap))
		row:SetSize(rowW, rowH)

		local kx = S(12)
		local ix = kx + kindW + S(12)
		local nx = ix + iconSize + S(12)
		local tx = row:GetWide() - S(12) - btnW - S(16) - tierW
		local hasModel = info.model and info.model ~= ""
		if hasModel then
			local icon = vgui.Create("SpawnIcon", row)
			icon:SetModel(info.model)
			icon:SetSize(iconSize, iconSize)
			icon:SetPos(ix, math.Round((rowH - iconSize) / 2))
			icon:SetMouseInputEnabled(false)
		end

		row.Paint = function(self, pw, ph)
			draw.RoundedBox(S(4), 0, 0, pw, ph, TILE_BG)
			MI.DrawFrame(0, 0, pw, ph, info.tier, WHITE)

			-- Kind tag, in words.
			surface.SetDrawColor(WHITE)
			surface.DrawOutlinedRect(kx, ph / 2 - S(14), kindW, S(28), math.max(1, S(2)))
			draw.SimpleText(MI.KindWord(info), "GYB_BM_Tag", kx + kindW / 2, ph / 2, WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

			-- No model: neutral tile with the kind word.
			if not hasModel then MI.DrawIcon(ix, (ph - iconSize) / 2, iconSize, iconSize, info, "GYB_BM_Tag") end

			-- Name on up to 2 lines.
			local lines = MI.WrapTwo(info.name, "GYB_BM_Bold", tx - S(12) - nx)
			if #lines == 1 then
				draw.SimpleText(lines[1], "GYB_BM_Bold", nx, ph / 2, WHITE, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			else
				draw.SimpleText(lines[1], "GYB_BM_Bold", nx, ph / 2 - S(11), WHITE, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
				draw.SimpleText(lines[2], "GYB_BM_Bold", nx, ph / 2 + S(11), WHITE, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			end

			-- Tier: the word on a box in the tier colour (GYB.TierColors); the frame is in that colour too.
			surface.SetFont("GYB_BM_Tag")
			local _, th = surface.GetTextSize("X")
			MI.DrawTierBox(tx, ph / 2 - (th + S(4)) / 2, info.tier, "GYB_BM_Tag", TEXT_ALIGN_LEFT)
		end

		local btn = vgui.Create("DButton", row)
		btn:SetText("")
		btn:SetSize(btnW, btnH)
		btn:SetPos(row:GetWide() - S(12) - btnW, math.Round((rowH - btnH) / 2))
		btn.Paint = function(self, pw, ph)
			local noBoss = not info.take and not GYB.Build.BossPos()
			if noBoss then
				draw.RoundedBox(S(4), 0, 0, pw, ph, TILE_BG)
				draw.SimpleText("NO BOSS", "GYB_BM_Tag", pw / 2, ph / 2, DIM, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
				return
			end
			draw.RoundedBox(S(4), 0, 0, pw, ph, self:IsHovered() and WHITE or Color(215, 215, 222))
			draw.SimpleText(info.take and "TAKE" or "PLACE", "GYB_BM_Bold", pw / 2, ph / 2, PANEL_BG, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
		btn.DoClick = function()
			if not GYB.Build.UseItem then return end
			if info.take then
				GYB.Build.UseItem(e) -- weapon: straight into your hands, no ghost
				return
			end
			if not GYB.Build.BossPos() then
				surface.PlaySound(DENY_SOUND)
				return
			end
			GYB.Build.CloseMenu()
			GYB.Build.UseItem(e)
		end
	end
end

-- Buildings (sprint 7): the list is shared (sh_buildings.lua); how many you may still place comes from the server.
local function Buildings()
	return (GYB.Buildings and GYB.Buildings.List) or {}
end

local function BuildingLeft(id)
	local ply = LocalPlayer()
	return IsValid(ply) and ply:GetNW2Int("GYB_BLeft_" .. id, 0) or 0
end

local function BuildingsLeft()
	local n = 0
	for _, b in ipairs(Buildings()) do n = n + BuildingLeft(b.id) end
	return n
end

-- Text cut with "…" to fit maxW.
local function FitLine(text, font, maxW)
	surface.SetFont(font)
	if surface.GetTextSize(text) <= maxW then return text end
	while #text > 0 do
		text = string.sub(text, 1, (utf8.offset(text, -1) or #text) - 1)
		if surface.GetTextSize(text .. "…") <= maxW then break end
	end
	return text .. "…"
end

-- No shop placed and none in stock: the Buildings tab offers a new one (sprint 7 step 5).
local function NeedsShop()
	if not GYB.Shop or BuildingLeft("shop") > 0 then return false end
	local ply = LocalPlayer()
	for _, ent in ipairs(ents.GetAll()) do
		if ent:GetNW2String("GYB_Building", "") == "shop" and ent:GetNW2Entity("GYB_Owner") == ply then return false end
	end
	return true
end

-- Buildings: a scrolling list. Each row: icon, name and how many you have left, and three info points.
local function BuildBuildingsTab(body)
	local list = Buildings()
	body.Paint = function(self, pw, ph)
		if #list == 0 then draw.SimpleText("No buildings yet", "GYB_BM_Bold", pw / 2, ph / 2, DIM, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER) end
	end
	local needsShop, nextCheck = NeedsShop(), 0
	body.Think = function(self)
		if CurTime() < nextCheck then return end
		nextCheck = CurTime() + 0.5
		if NeedsShop() ~= needsShop then ShowTab(self, "buildings") end
	end
	local topH = 0
	if needsShop then
		topH = S(58)
		local price = GYB.Shop.BuildingPrice("shop")
		local buy = vgui.Create("DButton", body)
		buy:SetText("")
		buy:SetPos(0, 0)
		buy:SetSize(body:GetWide(), S(48))
		buy.Paint = function(self, pw, ph)
			local can = GYB.Shop.Money() >= price
			draw.RoundedBox(S(4), 0, 0, pw, ph, (can and self:IsHovered()) and TILE_HOVER or TILE_BG)
			surface.SetDrawColor(can and WHITE or DIM)
			surface.DrawOutlinedRect(0, 0, pw, ph, math.max(1, S(2)))
			local text = can and string.format("Buy shop $%d", price) or string.format("Buy shop $%d · not enough money", price)
			draw.SimpleText(text, "GYB_BM_Bold", pw / 2, ph / 2, can and WHITE or DIM, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
		buy.DoClick = function() GYB.Shop.Buy("building", "shop", price) end
	end

	local scroll = vgui.Create("DScrollPanel", body)
	scroll:SetPos(0, topH)
	scroll:SetSize(body:GetWide(), body:GetTall() - topH)
	local bar = scroll:GetVBar()
	bar:SetWide(S(8))
	bar:SetHideButtons(true)
	bar.Paint = function(self, pw, ph) draw.RoundedBox(S(4), 0, 0, pw, ph, TILE_BG) end
	bar.btnGrip.Paint = function(self, pw, ph) draw.RoundedBox(S(4), 0, 0, pw, ph, DIM) end
	local rowH, gap, iconSize = S(104), S(10), S(88)
	local overflow = #list * (rowH + gap) - gap > body:GetTall() - topH
	local rowW = body:GetWide() - (overflow and S(16) or 0)
	local nameX, infoX = S(8) + iconSize + S(14), S(390)
	for i, b in ipairs(list) do
		local row = vgui.Create("DButton", scroll)
		row:SetText("")
		row:SetPos(0, (i - 1) * (rowH + gap))
		row:SetSize(rowW, rowH)
		local model = b.parts and b.parts[1] and b.parts[1].model
		if model then
			local icon = vgui.Create("SpawnIcon", row)
			icon:SetModel(model)
			icon:SetSize(iconSize, iconSize)
			icon:SetPos(S(8), math.Round((rowH - iconSize) / 2))
			icon:SetMouseInputEnabled(false)
		end
		local info = istable(b.info) and b.info or {}
		row.Paint = function(self, pw, ph)
			local left = BuildingLeft(b.id)
			local blocked = left <= 0 or not GYB.Build.BossPos()
			local col = blocked and DIM or WHITE
			draw.RoundedBox(S(4), 0, 0, pw, ph, (self:IsHovered() and not blocked) and TILE_HOVER or TILE_BG)
			draw.SimpleText(FitLine(tostring(b.name or b.id), "GYB_BM_Title", infoX - nameX - S(12)), "GYB_BM_Title", nameX, ph / 2 - S(16), col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			-- 0 left: the word in a box (not colour alone).
			local text = left > 0 and (left .. " left") or "NONE LEFT"
			draw.SimpleText(text, "GYB_BM_Bold", nameX, ph / 2 + S(20), col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			if left <= 0 then
				surface.SetFont("GYB_BM_Bold")
				local tw, th = surface.GetTextSize(text)
				surface.SetDrawColor(WHITE)
				surface.DrawOutlinedRect(nameX - S(6), ph / 2 + S(20) - th / 2 - S(3), tw + S(12), th + S(6), math.max(1, S(2)))
			end
			if #info == 0 then
				draw.SimpleText("No details", "GYB_BM_Small", infoX, ph / 2, DIM, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
				return
			end
			for n = 1, math.min(3, #info) do
				local y = ph / 2 + (n - (math.min(3, #info) + 1) / 2) * S(28)
				draw.RoundedBox(0, infoX, y - S(3), S(6), S(6), col) -- bullet
				draw.SimpleText(FitLine(tostring(info[n]), "GYB_BM_Text", pw - infoX - S(26)), "GYB_BM_Text", infoX + S(16), y, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			end
		end
		row.DoClick = function()
			if BuildingLeft(b.id) <= 0 or not GYB.Build.BossPos() then
				surface.PlaySound(DENY_SOUND)
				return
			end
			CloseMenu()
			if GYB.Build.StartBuilding then GYB.Build.StartBuilding(b) end
		end
	end
end

ShowTab = function(body, name)
	body:Clear()
	body.Think = nil
	lastTab = name
	if name == "items" then
		BuildItemsTab(body)
	elseif name == "buildings" then
		BuildBuildingsTab(body)
	else
		BuildWoodTab(body)
	end
end

local function TabButton(parent, x, y, getText, name, body)
	local btn = vgui.Create("DButton", parent)
	btn:SetText("")
	btn:SetPos(x, y)
	btn:SetTall(S(44))
	btn.Paint = function(self, pw, ph)
		local active = lastTab == name
		draw.RoundedBoxEx(S(6), 0, 0, pw, ph, (active or self:IsHovered()) and TILE_HOVER or TILE_BG, true, true, false, false)
		-- Active tab: heavy underline (a shape, not just a colour).
		if active then draw.RoundedBox(0, 0, ph - S(4), pw, S(4), WHITE) end
		draw.SimpleText(getText(), "GYB_BM_Bold", pw / 2, ph / 2, active and WHITE or DIM, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	btn.Think = function(self)
		surface.SetFont("GYB_BM_Bold")
		self:SetWide(surface.GetTextSize(getText()) + S(36))
	end
	btn.DoClick = function() ShowTab(body, name) end
	btn:Think()
	return btn
end

local function OpenMenu()
	if IsValid(menu) then return end
	local ply = LocalPlayer()
	if not IsValid(ply) or not ply:Alive() then return end

	-- The menu remembers its tab within one prep only.
	local prepId = GetGlobalFloat("GYB_StateEnd", 0)
	-- A new prep opens on BUILDINGS while you have any left, else on ITEMS while you have unused items, else WOOD.
	if prepId ~= lastPrep then
		lastTab = (BuildingsLeft() > 0) and "buildings" or ((ItemsLeft() > 0) and "items" or "wood")
		lastPrep = prepId
	end

	local w, h = S(960), S(620)
	menu = vgui.Create("DPanel")
	menu:SetSize(w, h)
	menu:SetPos(math.Round((ScrW() - w) / 2), S(230))
	menu:MakePopup()
	menu:SetKeyboardInputEnabled(false) -- you can keep walking, like Sandbox
	menu.hadBoss = GYB.Build.BossPos() ~= nil

	menu.Paint = function(self, pw, ph)
		draw.RoundedBox(S(6), 0, 0, pw, ph, PANEL_BG)
		local hy = S(32)
		draw.SimpleText("BUILD MENU", "GYB_BM_Title", S(20), hy, WHITE, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText(TimeText(), "GYB_BM_Text", pw / 2, hy, DIM, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

		local text, warn = RangeText()
		local font = warn and "GYB_BM_Bold" or "GYB_BM_Text"
		draw.SimpleText(text, font, pw - S(28), hy, WHITE, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		if warn then
			surface.SetFont(font)
			local tw, th = surface.GetTextSize(text)
			surface.SetDrawColor(WHITE)
			surface.DrawOutlinedRect(pw - S(28) - tw - S(8), hy - th / 2 - S(4), tw + S(16), th + S(8), math.max(2, S(2)))
		end

		surface.SetDrawColor(LINE)
		surface.DrawRect(0, S(64), pw, 1)
		surface.DrawRect(0, S(120), pw, 1)
		surface.DrawRect(0, ph - S(44), pw, 1)
		draw.SimpleText("Click one to place it · Release Q to close", "GYB_BM_Small", S(20), ph - S(22), DIM, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end
	-- No boss: say so over the body (words, not colour).
	menu.PaintOver = function(self, pw, ph)
		if GYB.Build.BossPos() then return end
		local bh = S(56)
		local by = ph - S(44) - bh
		draw.RoundedBox(0, 0, by, pw, bh, PANEL_BG)
		draw.SimpleText("Your boss is destroyed: you can't build", "GYB_BM_Bold", pw / 2, by + bh / 2, WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	local body = vgui.Create("DPanel", menu)
	body:SetPos(S(20), S(136))
	body:SetSize(w - S(40), h - S(136) - S(56))

	-- Tabs in the owner's order: Buildings, Materials, Items. Names only; the counts are inside the tabs.
	local previous = nil
	local function Tab(name, label)
		local btn = TabButton(menu, S(20), S(76), function() return label end, name, body)
		if previous then
			btn:SetX(previous.x + previous:GetWide() + S(8))
		end
		previous = btn
	end
	Tab("buildings", "Buildings")
	Tab("wood", "Materials")
	Tab("items", "Items")

	ShowTab(body, lastTab)
end
GYB.Build.OpenMenu = OpenMenu

-- Q in prep opens the build menu instead of the spawn menu. Returning a value stops Sandbox's own spawn menu.
hook.Add("OnSpawnMenuOpen", "GYB_BuildMenu", function()
	if not GYB.Mode.CanBuild() then return end
	-- Top-down while placing: Q rotates the ghost there, so no menu.
	if GYB.TopDown and GYB.TopDown.IsActive() and GYB.Build.IsPlacing and GYB.Build.IsPlacing() then return false end
	if GYB.Build.IsPlacing and GYB.Build.IsPlacing() then GYB.Build.StopPlacing() end -- Q cancels placing and reopens the menu
	OpenMenu()
	return false
end)

hook.Add("OnSpawnMenuClose", "GYB_BuildMenu", function()
	if not IsValid(menu) then return end
	CloseMenu()
	return false
end)

-- Close when prep ends, you die, or your boss is gone.
hook.Add("Think", "GYB_BuildMenu", function()
	if not IsValid(menu) then return end
	local ply = LocalPlayer()
	local state = GetGlobalString("GYB_State", "")
	if not GYB.Mode.CanBuild() or not IsValid(ply) or not ply:Alive() or (menu.hadBoss and not GYB.Build.BossPos()) then
		CloseMenu()
		if state == "ACTIVE" and not GYB.Mode.CanBuild() then hook.Run("GYB_LockedNotice", "Fight mode: build menu closed") end
	end
end)
