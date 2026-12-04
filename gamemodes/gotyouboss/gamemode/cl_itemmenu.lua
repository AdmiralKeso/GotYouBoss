-- Item menu (design: design/hud/item-menu.md, accepted; sprint 5 step 3). F4 or the command gyb_menu.
-- ITEMS tab: search, filters, 30 rows per page, on/off, rarity, "turn all shown on/off", warnings, skipped list.
-- PROPS tab: the WOOD list; admins add the prop they aim at and remove props. Everyone can look; only admins change.
-- Only shows the server's list and sends choices; the server stores them and checks admin.

GYB = GYB or {}
GYB.ItemMenu = GYB.ItemMenu or {}

local PANEL_BG = Color(15, 15, 20, 245)
local ROW_BG = Color(255, 255, 255, 14)
local HOVER = Color(255, 255, 255, 34)
local BAR_BG = Color(255, 255, 255, 30)
local LINE = Color(255, 255, 255, 40)
local WHITE = Color(255, 255, 255)
local DIM = Color(255, 255, 255, 120)
local DARK = Color(15, 15, 20)
local DENY_SOUND = "buttons/button10.wav"

local PER_PAGE = 30
local REQUEST_GAP = 2.1 -- the server ignores requests closer together than about 2 s
local NO_ANSWER = 5
local BATCH = 500 -- entries per GYB_MenuSet message (the format allows 1023; stay well under 64 KB)
local CONFIRM_OVER = 20
local PROP_LIMIT = 30

-- Kind filter: label and the item kinds it covers.
local KIND_FILTERS = {
	{ "All kinds" },
	{ "Weapons", { weapon = true } },
	{ "Ammo & health", { ammo = true, health = true } },
	{ "Turrets & NPCs", { turret = true, npc = true } },
	{ "Placeables & entities", { placeable = true, entity = true } },
	{ "Vehicles", { vehicle = true } },
}
local SHOW_FILTERS = { "On and off", "On only", "Off only" }
local ALL_SOURCES = "All sources"

local data = nil -- last list from the server
local parts, partTotal = {}, 0
local frame = nil
local tab = "items"
local filter = { search = "", kind = 1, show = 1, source = ALL_SOURCES }
local page = 1
local showSkipped = false
local waitingSince = nil -- when the unanswered request was sent
local lastRequest = -100
local pending = {} -- undo records of sent changes, oldest first
local notice, noticeUntil, noticeBad = "", 0, false
local confirmRemove = nil -- prop id showing "Remove? Yes / No"
local awaitingNew = nil -- ids that existed before an add; props outside it get the NEW mark
local newProps = {}
local aiming = false
local wasAttack, wasAttack2 = false, false
local guarding, guardUntil = false, 0

local Rebuild -- defined below
local StartAim -- defined below

local function MarkNew()
	if not awaitingNew or not data then return end
	for _, prop in ipairs(data.props) do
		if not awaitingNew[prop.id] then
			newProps[prop.id] = true
			awaitingNew = nil
			return
		end
	end
end

-- Designed at 1920x1080, scaled to the real screen.
local function S(px)
	return math.Round(px * ScrH() / 1080)
end

local function CreateFonts()
	surface.CreateFont("GYB_IM_Title", { font = "Roboto", size = S(28), weight = 800 })
	surface.CreateFont("GYB_IM_Big", { font = "Roboto", size = S(24), weight = 800 })
	surface.CreateFont("GYB_IM_Bold", { font = "Roboto", size = S(19), weight = 800 })
	surface.CreateFont("GYB_IM_Text", { font = "Roboto", size = S(18), weight = 500 })
	surface.CreateFont("GYB_IM_Tier", { font = "Roboto", size = S(16), weight = 800 })
end
CreateFonts()
hook.Add("OnScreenSizeChanged", "GYB_ItemMenuFonts", CreateFonts)

---------------------------------------------------------------------------
-- Data
---------------------------------------------------------------------------

local function Text(v)
	if v == nil then return "" end
	return tostring(v)
end

local function SourceName(item)
	local s = item.source
	if s == "" or string.lower(s) == "base" then return "Base game" end
	return s
end

-- Make every field the type we expect (JSON may turn numeric-looking strings into numbers).
local function Clean(raw)
	local out = { admin = raw.admin == true, items = {}, byId = {}, skipped = {}, props = {} }
	for _, r in ipairs(raw.items or {}) do
		local locked = r.locked
		if locked == false or locked == "" then locked = nil end
		if locked == true then locked = "this item can't be switched on" end
		local item = {
			id = Text(r.id), name = Text(r.name), kind = string.lower(Text(r.kind)), tier = math.Clamp(tonumber(r.tier) or 1, 1, 4),
			on = r.on == true, source = Text(r.source), class = Text(r.class), model = Text(r.model),
			workshop = r.workshop == true, locked = locked and tostring(locked) or nil,
		}
		if item.name == "" then item.name = item.id end
		item.sourceName = SourceName(item)
		item.search = string.lower(item.name .. " " .. item.class .. " " .. item.sourceName)
		out.items[#out.items + 1] = item
		out.byId[item.id] = item
	end
	for _, r in ipairs(raw.skipped or {}) do
		out.skipped[#out.skipped + 1] = { class = Text(r.class), addon = Text(r.addon), reason = Text(r.reason) }
	end
	for _, r in ipairs(raw.props or {}) do
		out.props[#out.props + 1] = { id = Text(r.id), name = Text(r.name), model = Text(r.model), size = Text(r.size) }
	end
	return out
end

local function Notice(text, bad)
	notice, noticeUntil, noticeBad = text, CurTime() + 4, bad
end

local function Request()
	local wait = lastRequest + REQUEST_GAP - CurTime()
	if wait > 0 then
		timer.Create("GYB_ItemMenuRequest", wait, 1, Request)
		return
	end
	lastRequest = CurTime()
	waitingSince = CurTime()
	parts, partTotal = {}, 0
	net.Start("GYB_MenuRequest")
	net.SendToServer()
end

net.Receive("GYB_MenuData", function()
	local part, total = net.ReadUInt(8), net.ReadUInt(8)
	local len = net.ReadUInt(16)
	local chunk = net.ReadData(len)
	if total ~= partTotal or parts[part] then parts, partTotal = {}, total end
	parts[part] = chunk
	local keys = table.GetKeys(parts)
	if #keys < total then return end
	table.sort(keys)
	local joined = {}
	for _, k in ipairs(keys) do joined[#joined + 1] = parts[k] end
	parts, partTotal = {}, 0
	local json = util.Decompress(table.concat(joined))
	local raw = json and util.JSONToTable(json, true, true)
	if not raw then
		Notice("The list from the server couldn't be read", true)
		return
	end
	data = Clean(raw)
	MarkNew()
	pending = {}
	waitingSince = nil
	if IsValid(frame) then Rebuild() end
end)

-- Send changes: list of { item, on (nil = keep), tier (nil = keep) }. Applied here at once, undone if refused.
local function SendChanges(changes)
	if #changes == 0 then return end
	for first = 1, #changes, BATCH do
		local last = math.min(first + BATCH - 1, #changes)
		local undo = {}
		net.Start("GYB_MenuSet")
		net.WriteUInt(last - first + 1, 10)
		for i = first, last do
			local c = changes[i]
			undo[#undo + 1] = { item = c.item, on = c.item.on, tier = c.item.tier }
			net.WriteString(c.item.id)
			net.WriteUInt(c.on == nil and 0 or (c.on and 1 or 2), 2)
			net.WriteUInt(c.tier or 0, 3)
			if c.on ~= nil then c.item.on = c.on end
			if c.tier then c.item.tier = c.tier end
		end
		net.SendToServer()
		pending[#pending + 1] = undo
	end
end

net.Receive("GYB_MenuChanged", function()
	for _ = 1, net.ReadUInt(10) do
		local id, on, tier = net.ReadString(), net.ReadBool(), net.ReadUInt(3)
		local item = data and data.byId[id]
		if item then
			item.on = on
			if tier >= 1 and tier <= 4 then item.tier = tier end
		end
	end
	-- Rows paint from the item tables, so they update in place without jumping.
	if IsValid(frame) and frame.Relayout then frame.Relayout() end
end)

net.Receive("GYB_MenuResult", function()
	local ok, message = net.ReadBool(), net.ReadString()
	local undo = table.remove(pending, 1)
	if not ok then
		if undo then
			for _, u in ipairs(undo) do u.item.on, u.item.tier = u.on, u.tier end
		end
		surface.PlaySound(DENY_SOUND)
		awaitingNew = nil
		Request() -- ask again: the list or your admin rights may have changed
	end
	if message ~= "" then Notice(message, not ok) end
	if IsValid(frame) and frame.Relayout then frame.Relayout() end
end)

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------

local function Cut(text, font, maxW)
	surface.SetFont(font)
	if surface.GetTextSize(text) <= maxW then return text end
	local base = text
	while #base > 0 do
		local at = utf8.offset(base, -1) or #base
		base = string.sub(base, 1, at - 1)
		if surface.GetTextSize(base .. "…") <= maxW then return base .. "…" end
	end
	return "…"
end

local function HasModel(model)
	return model ~= "" and file.Exists(model, "GAME")
end

local function Counts()
	local on, tiers = 0, { 0, 0, 0, 0 }
	for _, item in ipairs(data.items) do
		if item.on then
			on = on + 1
			tiers[item.tier] = tiers[item.tier] + 1
		end
	end
	return on, tiers
end

local function Filtered()
	local list = {}
	local kinds = KIND_FILTERS[filter.kind][2]
	local q = string.lower(filter.search)
	for _, item in ipairs(data.items) do
		if (not kinds or kinds[item.kind])
			and (filter.show == 1 or (filter.show == 2) == item.on)
			and (filter.source == ALL_SOURCES or filter.source == item.sourceName)
			and (q == "" or string.find(item.search, q, 1, true)) then
			list[#list + 1] = item
		end
	end
	return list
end

local function Warnings()
	local list = {}
	local on, tiers = Counts()
	local need = (GYB.Config and GYB.Config.ItemCount) or 5
	if on == 0 then
		list[#list + 1] = "No items are on. Nobody gets cards."
	elseif on < need then
		list[#list + 1] = string.format("Only %d items are on. Each match starts with %d different ones: players will get fewer cards.", on, need)
	else
		local none = {}
		for t = 1, 4 do
			if tiers[t] == 0 then none[#none + 1] = GYB.MyItems.TierName(t) end
		end
		if #none > 0 then list[#list + 1] = "No " .. table.concat(none, " / ") .. " items are on: those rolls use another rarity." end
	end
	return list
end

local function Button(parent, x, y, w, h, getText, onClick, isActive)
	local b = vgui.Create("DButton", parent)
	b:SetText("")
	b:SetPos(x, y)
	b:SetSize(w, h)
	b.Paint = function(self, pw, ph)
		local active = isActive and isActive()
		local enabled = self:IsEnabled()
		draw.RoundedBox(S(4), 0, 0, pw, ph, (active or (enabled and self:IsHovered())) and HOVER or ROW_BG)
		if active then draw.RoundedBox(0, 0, ph - S(4), pw, S(4), WHITE) end
		surface.SetDrawColor(LINE)
		surface.DrawOutlinedRect(0, 0, pw, ph, 1)
		draw.SimpleText(getText(), "GYB_IM_Bold", pw / 2, ph / 2, enabled and WHITE or DIM, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	b.DoClick = onClick
	return b
end

local function Label(parent, x, y, w, h, text, font, col)
	local p = vgui.Create("DPanel", parent)
	p:SetPos(x, y)
	p:SetSize(w, h)
	p.Paint = function(self, pw, ph)
		draw.SimpleText(text, font or "GYB_IM_Big", pw / 2, ph / 2, col or WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	return p
end

local function NewScroll(parent, x, y, w, h)
	local scroll = vgui.Create("DScrollPanel", parent)
	scroll:SetPos(x, y)
	scroll:SetSize(w, h)
	local bar = scroll:GetVBar()
	bar:SetWide(S(10))
	bar:SetHideButtons(true)
	bar.Paint = function(self, pw, ph) draw.RoundedBox(S(4), 0, 0, pw, ph, ROW_BG) end
	bar.btnGrip.Paint = function(self, pw, ph) draw.RoundedBox(S(4), 0, 0, pw, ph, DIM) end
	return scroll
end

---------------------------------------------------------------------------
-- ITEMS tab
---------------------------------------------------------------------------

local function ItemRow(scroll, item, y, w)
	local h = S(68)
	local row = vgui.Create("DPanel", scroll)
	row:SetPos(0, y)
	row:SetSize(w, h)
	row:SetTooltip(item.name .. (item.class ~= "" and ("\n" .. item.class) or ""))

	local iconSize = S(52)
	local swW, tierW, gap = S(110), S(112), S(6)
	local swX = w - S(12) - swW
	local tiersX = swX - S(16) - (tierW * 4 + gap * 3)
	local nameX = S(12) + iconSize + S(14)

	local icon = nil
	if HasModel(item.model) then
		icon = vgui.Create("SpawnIcon", row)
		icon:SetModel(item.model)
		icon:SetSize(iconSize, iconSize)
		icon:SetPos(S(12), math.Round((h - iconSize) / 2))
		icon:SetMouseInputEnabled(false)
		icon.Think = function(self) self:SetAlpha(item.on and 255 or 110) end
	end

	row.Paint = function(self, pw, ph)
		draw.RoundedBox(S(4), 0, 0, pw, ph, ROW_BG)
		if not icon then GYB.MyItems.DrawIcon(S(12), (ph - iconSize) / 2, iconSize, iconSize, item, "GYB_IM_Tier") end
		local maxW = (data.admin and tiersX or (w - S(300))) - nameX - S(12)
		draw.SimpleText(Cut(item.name, "GYB_IM_Bold", maxW), "GYB_IM_Bold", nameX, ph / 2 - S(12), item.on and WHITE or DIM, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		local sub = GYB.MyItems.KindWord(item) .. " · " .. item.sourceName
		if item.locked then sub = "LOCKED: " .. item.locked end
		draw.SimpleText(Cut(sub, "GYB_IM_Text", maxW), "GYB_IM_Text", nameX, ph / 2 + S(13), item.locked and WHITE or DIM, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		-- View only: plain words and the single tier box.
		if not data.admin then
			GYB.MyItems.DrawTierBox(w - S(260), ph / 2 - S(12), item.tier, "GYB_IM_Tier", TEXT_ALIGN_LEFT)
			draw.SimpleText(item.on and "ON" or "OFF", "GYB_IM_Bold", swX + swW / 2, ph / 2, item.on and WHITE or DIM, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end
	if not data.admin then return end

	-- Rarity: four buttons; the chosen one is filled in its tier colour with a heavy underline.
	for t = 1, 4 do
		local b = vgui.Create("DButton", row)
		b:SetText("")
		b:SetPos(tiersX + (t - 1) * (tierW + gap), math.Round((h - S(40)) / 2))
		b:SetSize(tierW, S(40))
		b.Paint = function(self, pw, ph)
			local chosen = item.tier == t
			local colour = GYB.MyItems.TierColor(t)
			if chosen then
				draw.RoundedBox(S(4), 0, 0, pw, ph, colour)
				draw.RoundedBox(0, S(6), ph - S(8), pw - S(12), S(4), DARK)
			else
				if self:IsHovered() then draw.RoundedBox(S(4), 0, 0, pw, ph, HOVER) end
				surface.SetDrawColor(colour)
				surface.DrawOutlinedRect(0, 0, pw, ph, 1)
			end
			draw.SimpleText(GYB.MyItems.TierName(t), "GYB_IM_Tier", pw / 2, ph / 2 - (chosen and S(2) or 0), chosen and DARK or WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
		b.DoClick = function()
			if item.tier == t then return end
			SendChanges({ { item = item, tier = t } })
			frame.Relayout()
		end
	end

	-- Switch: the word ON or OFF inside; knob right = on.
	local sw = vgui.Create("DButton", row)
	sw:SetText("")
	sw:SetPos(swX, math.Round((h - S(36)) / 2))
	sw:SetSize(swW, S(36))
	sw.Paint = function(self, pw, ph)
		local knob = ph - S(10)
		if item.on then
			draw.RoundedBox(ph / 2, 0, 0, pw, ph, WHITE)
			draw.RoundedBox(knob / 2, pw - knob - S(5), S(5), knob, knob, DARK)
			draw.SimpleText("ON", "GYB_IM_Bold", (pw - knob) / 2, ph / 2, DARK, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		else
			draw.RoundedBox(ph / 2, 0, 0, pw, ph, BAR_BG)
			draw.RoundedBox(knob / 2, S(5), S(5), knob, knob, item.locked and DIM or WHITE)
			draw.SimpleText(item.locked and "LOCKED" or "OFF", "GYB_IM_Tier", (pw + knob) / 2, ph / 2, item.locked and DIM or WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end
	sw.DoClick = function()
		if item.locked and not item.on then
			surface.PlaySound(DENY_SOUND)
			Notice("Can't switch on: " .. item.locked, true)
			return
		end
		SendChanges({ { item = item, on = not item.on } })
		frame.Relayout()
	end
end

local function BulkSet(on)
	local changes = {}
	for _, item in ipairs(Filtered()) do
		if item.on ~= on and not (on and item.locked) then changes[#changes + 1] = { item = item, on = on } end
	end
	if #changes == 0 then
		Notice("Nothing to change", false)
		return
	end
	local function Apply()
		SendChanges(changes)
		if IsValid(frame) and frame.Relayout then frame.Relayout() end
	end
	if #changes <= CONFIRM_OVER then
		Apply()
		return
	end
	Derma_Query(string.format("Turn %d items %s?", #changes, on and "on" or "off"), "Item menu", "Yes", Apply, "No")
end

local function BuildItems(content, w, h)
	local pad = S(20)
	local list = nil -- scroll panel with the current page
	local footerH = S(56)
	local toolsH = S(60)

	local function FillList()
		list:Clear()
		list:GetVBar():SetScroll(0)
		local filtered = Filtered()
		local pages = math.max(1, math.ceil(#filtered / PER_PAGE))
		page = math.Clamp(page, 1, pages)
		content.pages = pages
		local rowW = list:GetWide() - S(16)
		local y = 0
		if showSkipped and #data.skipped > 0 then
			for _, s in ipairs(data.skipped) do
				local line = vgui.Create("DPanel", list)
				line:SetPos(0, y)
				line:SetSize(rowW, S(28))
				line.Paint = function(self, pw, ph)
					draw.SimpleText(Cut("Skipped: " .. s.class .. " · " .. s.addon .. " · " .. s.reason, "GYB_IM_Text", pw), "GYB_IM_Text", 0, ph / 2, WHITE, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
				end
				y = y + S(28)
			end
			y = y + S(10)
		end
		if #filtered == 0 then
			local text = filter.search ~= "" and ("No items match “" .. filter.search .. "”") or "No items match these filters"
			Label(list, 0, y + S(60), rowW, S(40), text)
			Button(list, math.Round(rowW / 2 - S(160)), y + S(120), S(320), S(44), function() return "Clear search and filters" end, function()
				filter = { search = "", kind = 1, show = 1, source = ALL_SOURCES }
				page = 1
				Rebuild()
			end)
		else
			for i = (page - 1) * PER_PAGE + 1, math.min(page * PER_PAGE, #filtered) do
				ItemRow(list, filtered[i], y, rowW)
				y = y + S(74)
			end
		end
		local workshop = false
		for _, item in ipairs(data.items) do
			if item.workshop then workshop = true break end
		end
		if not workshop then
			local info = vgui.Create("DPanel", list)
			info:SetPos(0, y + S(8))
			info:SetSize(rowW, S(66))
			info.Paint = function(self, pw, ph)
				surface.SetDrawColor(DIM)
				surface.DrawOutlinedRect(0, 0, pw, ph, 1)
				draw.SimpleText("No Workshop items found.", "GYB_IM_Bold", S(16), ph / 2 - S(12), WHITE, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
				draw.SimpleText("Subscribe to weapon, entity or vehicle addons and restart the game.", "GYB_IM_Text", S(16), ph / 2 + S(13), WHITE, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			end
		end
	end

	local function Refilter()
		page = 1
		FillList()
	end

	-- Toolbar: search, kind, on/off, source, bulk buttons.
	local x = pad
	local bulkW = data.admin and S(180 + 8 + 70 + 12) or 0
	local searchW = w - pad * 2 - S(200 + 140 + 200 + 24) - bulkW
	local search = vgui.Create("DTextEntry", content)
	search:SetPos(x, S(10))
	search:SetSize(searchW, S(40))
	search:SetFont("GYB_IM_Text")
	search:SetPlaceholderText("Search name, class or addon")
	search:SetText(filter.search)
	search:SetUpdateOnType(true)
	search.OnValueChange = function(self, value)
		if value == filter.search then return end
		filter.search = value
		timer.Create("GYB_ItemMenuSearch", 0.2, 1, function()
			if IsValid(list) then Refilter() end
		end)
	end
	x = x + searchW + S(8)

	local function Combo(width, current, choices, onPick)
		local c = vgui.Create("DComboBox", content)
		c:SetPos(x, S(10))
		c:SetSize(width, S(40))
		c:SetFont("GYB_IM_Text")
		c:SetSortItems(false)
		for _, choice in ipairs(choices) do c:AddChoice(choice) end
		c:SetValue(current)
		c.OnSelect = function(self, index, value)
			onPick(index, value)
			Refilter()
		end
		x = x + width + S(8)
	end
	local kindNames = {}
	for i, k in ipairs(KIND_FILTERS) do kindNames[i] = k[1] end
	Combo(S(200), KIND_FILTERS[filter.kind][1], kindNames, function(i) filter.kind = i end)
	Combo(S(140), SHOW_FILTERS[filter.show], SHOW_FILTERS, function(i) filter.show = i end)
	local sources, seen = { ALL_SOURCES }, {}
	for _, item in ipairs(data.items) do
		if not seen[item.sourceName] then
			seen[item.sourceName] = true
			sources[#sources + 1] = item.sourceName
		end
	end
	if filter.source ~= ALL_SOURCES and not seen[filter.source] then filter.source = ALL_SOURCES end
	Combo(S(200), filter.source, sources, function(_, value) filter.source = value end)
	if data.admin then
		x = x + S(4)
		Button(content, x, S(10), S(180), S(40), function() return "All shown on" end, function() BulkSet(true) end)
		Button(content, x + S(188), S(10), S(70), S(40), function() return "off" end, function() BulkSet(false) end)
	end

	list = NewScroll(content, pad, toolsH, w - pad * 2, h - toolsH - footerH)

	-- Warnings (boxed "!" lines) and the footer.
	local warn = vgui.Create("DPanel", content)
	warn.lines = {}
	warn.Paint = function(self, pw, ph)
		for i, text in ipairs(self.lines) do
			local y = (i - 1) * S(40)
			surface.SetDrawColor(WHITE)
			surface.DrawOutlinedRect(0, y, pw, S(34), math.max(2, S(2)))
			draw.SimpleText("!  " .. text, "GYB_IM_Bold", S(12), y + S(17), WHITE, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
	end

	local footer = vgui.Create("DPanel", content)
	footer:SetPos(0, h - footerH)
	footer:SetSize(w, footerH)
	footer.Paint = function(self, pw, ph)
		surface.SetDrawColor(LINE)
		surface.DrawRect(0, 0, pw, 1)
		local on, tiers = Counts()
		local text = string.format("%d on of %d", on, #data.items)
		for t = 1, 4 do text = text .. " · " .. GYB.MyItems.TierName(t) .. " " .. tiers[t] end
		draw.SimpleText(text, "GYB_IM_Text", pad, ph / 2, WHITE, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText(string.format("Page %d / %d", page, content.pages or 1), "GYB_IM_Bold", pw - pad - S(160), ph / 2, WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	local prev = Button(footer, w - pad - S(320), S(10), S(96), S(36), function() return "‹ Prev" end, function()
		page = page - 1
		FillList()
	end)
	prev.Think = function(self) self:SetEnabled(page > 1) end
	local nxt = Button(footer, w - pad - S(96), S(10), S(96), S(36), function() return "Next ›" end, function()
		page = page + 1
		FillList()
	end)
	nxt.Think = function(self) self:SetEnabled(page < (content.pages or 1)) end
	if #data.skipped > 0 then
		Button(footer, w - pad - S(320 + 12 + 280), S(10), S(280), S(36), function()
			return showSkipped and "Hide skipped items" or string.format("%d broken items skipped", #data.skipped)
		end, function()
			showSkipped = not showSkipped
			FillList()
		end)
	end

	-- Resizes the list around the warnings; called after every change.
	frame.Relayout = function()
		if not IsValid(warn) then return end
		warn.lines = Warnings()
		local warnH = #warn.lines * S(40)
		warn:SetPos(pad, h - footerH - warnH)
		warn:SetSize(w - pad * 2, warnH)
		list:SetTall(h - toolsH - footerH - warnH - S(4))
	end
	frame.Relayout()
	FillList()
end

---------------------------------------------------------------------------
-- PROPS tab (the build menu's Materials list)
---------------------------------------------------------------------------

-- Prop changes are answered with GYB_MenuResult too: an empty undo record keeps the answers in step.
local function ExpectResult()
	pending[#pending + 1] = {}
end

local function PropTile(scroll, prop, x, y, tw, th)
	local iconSize = S(96)
	local tile = vgui.Create("DPanel", scroll)
	tile:SetPos(x, y)
	tile:SetSize(tw, th)
	tile:SetTooltip(prop.name .. "\n" .. prop.model)
	local ok = HasModel(prop.model)
	if ok then
		local icon = vgui.Create("SpawnIcon", tile)
		icon:SetModel(prop.model)
		icon:SetSize(iconSize, iconSize)
		icon:SetPos(math.Round((tw - iconSize) / 2), S(8))
		icon:SetMouseInputEnabled(false)
	end
	tile.Paint = function(self, pw, ph)
		draw.RoundedBox(S(4), 0, 0, pw, ph, ROW_BG)
		if not ok then
			surface.SetDrawColor(DIM)
			surface.DrawOutlinedRect(math.Round((pw - iconSize) / 2), S(8), iconSize, iconSize, 1)
			draw.SimpleText("NO MODEL", "GYB_IM_Tier", pw / 2, S(8) + iconSize / 2, WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
		for n, line in ipairs(GYB.MyItems.WrapTwo(prop.name, "GYB_IM_Bold", pw - S(12))) do
			draw.SimpleText(line, "GYB_IM_Bold", pw / 2, S(118) + (n - 1) * S(21), WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
		local sizeY = data.admin and (ph - S(58)) or (ph - S(22))
		local sizeText = (data.admin and confirmRemove == prop.id) and "Remove?" or prop.size
		draw.SimpleText(sizeText, "GYB_IM_Text", pw / 2, sizeY, (sizeText == "Remove?") and WHITE or DIM, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	-- NEW mark over the icon (word, not colour).
	tile.PaintOver = function(self, pw, ph)
		if not newProps[prop.id] then return end
		draw.RoundedBox(0, S(4), S(4), S(48), S(22), WHITE)
		draw.SimpleText("NEW", "GYB_IM_Tier", S(28), S(15), DARK, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	if not data.admin then return end

	local by, bh = th - S(40), S(32)
	local half = math.floor((tw - S(24)) / 2)
	local remove = Button(tile, S(8), by, tw - S(16), bh, function() return "Remove" end, function() confirmRemove = prop.id end)
	local yes = Button(tile, S(8), by, half, bh, function() return "Yes" end, function()
		confirmRemove = nil
		net.Start("GYB_PropRemove")
		net.WriteString(prop.id)
		net.SendToServer()
		ExpectResult()
	end)
	local no = Button(tile, S(16) + half, by, half, bh, function() return "No" end, function() confirmRemove = nil end)
	local function Sync()
		local asking = confirmRemove == prop.id
		remove:SetVisible(not asking)
		yes:SetVisible(asking)
		no:SetVisible(asking)
	end
	Sync()
	-- The tile keeps thinking while its buttons swap.
	tile.Think = Sync
end

local function BuildProps(content, w, h)
	local pad = S(20)
	Label(content, pad, S(8), S(220), S(40), string.format("%d / %d props", #data.props, PROP_LIMIT), "GYB_IM_Bold")
	if data.admin then
		local add = Button(content, w - pad - S(360), S(8), S(360), S(40), function()
			return #data.props >= PROP_LIMIT and "List full (30 props)" or "Add the prop you're looking at"
		end, function() StartAim() end)
		add:SetEnabled(#data.props < PROP_LIMIT)
	else
		Label(content, w - pad - S(360), S(8), S(360), S(40), "The build menu's Materials tab", "GYB_IM_Text", DIM)
	end
	local scroll = NewScroll(content, pad, S(58), w - pad * 2, h - S(70))
	if #data.props == 0 then
		Label(scroll, 0, S(80), scroll:GetWide() - S(16), S(40), "No building props.")
		return
	end
	local cols, gap = 5, S(12)
	local tw = math.floor((scroll:GetWide() - S(16) - gap * (cols - 1)) / cols)
	local th = S(230)
	for i, prop in ipairs(data.props) do
		PropTile(scroll, prop, ((i - 1) % cols) * (tw + gap), math.floor((i - 1) / cols) * (th + gap), tw, th)
	end
end

---------------------------------------------------------------------------
-- Frame
---------------------------------------------------------------------------

local function Close()
	timer.Remove("GYB_ItemMenuSearch")
	timer.Remove("GYB_ItemMenuRequest")
	if IsValid(frame) then frame:Remove() end
	frame = nil
end
GYB.ItemMenu.Close = Close

function GYB.ItemMenu.IsOpen()
	return IsValid(frame)
end

-- Builds everything under the header from the current state.
Rebuild = function()
	if not IsValid(frame) then return end
	if IsValid(frame.body) then frame.body:Remove() end
	frame.Relayout = nil
	local w, h = frame:GetWide(), frame:GetTall()
	local top = S(64)
	local body = vgui.Create("DPanel", frame)
	body:SetPos(0, top)
	body:SetSize(w, h - top)
	body.Paint = nil
	frame.body = body

	if not data then
		frame.noAnswer = waitingSince ~= nil and CurTime() - waitingSince > NO_ANSWER
		if frame.noAnswer then
			Label(body, 0, S(200), w, S(40), "The server didn't answer")
			Button(body, math.Round(w / 2 - S(110)), S(260), S(220), S(46), function() return "Try again" end, function()
				Request()
				Rebuild()
			end)
		else
			Label(body, 0, S(200), w, S(40), "Loading item list…")
			local bar = vgui.Create("DPanel", body)
			bar:SetPos(math.Round(w / 2 - S(210)), S(260))
			bar:SetSize(S(420), S(14))
			bar.Paint = function(self, pw, ph)
				draw.RoundedBox(0, 0, 0, pw, ph, BAR_BG)
				draw.RoundedBox(0, ((CurTime() * 0.7) % 1) * (pw - pw * 0.3), 0, pw * 0.3, ph, WHITE)
			end
		end
		return
	end

	local y = 0
	if not data.admin then
		local view = vgui.Create("DPanel", body)
		view:SetPos(0, 0)
		view:SetSize(w, S(40))
		view.Paint = function(self, pw, ph)
			draw.RoundedBox(0, 0, 0, pw, ph, WHITE)
			draw.SimpleText("VIEW ONLY · only admins can change this", "GYB_IM_Bold", S(20), ph / 2, DARK, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
		y = S(40)
	end

	local function Tab(x, name, getText)
		Button(body, x, y + S(8), S(200), S(44), getText, function()
			if tab == name then return end
			tab = name
			Rebuild()
		end, function() return tab == name end)
	end
	Tab(S(20), "items", function() return string.format("ITEMS %d on", (Counts())) end)
	Tab(S(228), "props", function() return string.format("PROPS %d", #data.props) end)
	y = y + S(52)

	local content = vgui.Create("DPanel", body)
	content:SetPos(0, y)
	content:SetSize(w, body:GetTall() - y)
	content.Paint = function(self, pw, ph)
		surface.SetDrawColor(LINE)
		surface.DrawRect(0, 0, pw, 1)
	end
	if tab == "items" then BuildItems(content, w, content:GetTall()) else BuildProps(content, w, content:GetTall()) end
end

local function Open()
	if IsValid(frame) then return end
	aiming = false
	confirmRemove = nil
	if GYB.Build then
		if GYB.Build.IsPlacing and GYB.Build.IsPlacing() then GYB.Build.StopPlacing() end -- the item is kept
		if GYB.Build.CloseMenu then GYB.Build.CloseMenu() end
	end

	local w, h = S(1200), S(760)
	frame = vgui.Create("DFrame")
	frame:SetSize(w, h)
	frame:Center()
	frame:SetTitle("")
	frame:ShowCloseButton(false)
	frame:SetDraggable(false)
	frame:MakePopup()
	frame.f4Down = true -- the press that opened it doesn't close it
	frame.Paint = function(self, pw, ph)
		draw.RoundedBox(S(6), 0, 0, pw, ph, PANEL_BG)
		draw.SimpleText("ITEM MENU", "GYB_IM_Title", S(20), S(32), WHITE, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText("Changes count from the next match", "GYB_IM_Text", pw / 2, S(32), DIM, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		surface.SetDrawColor(LINE)
		surface.DrawRect(0, S(63), pw, 1)
	end
	-- Result / refusal line over the header.
	frame.PaintOver = function(self, pw, ph)
		if CurTime() >= noticeUntil then return end
		surface.SetFont("GYB_IM_Bold")
		local tw = surface.GetTextSize(notice)
		local bw = tw + S(32)
		local bx = math.Round((pw - bw) / 2)
		draw.RoundedBox(S(4), bx, S(12), bw, S(40), DARK)
		surface.SetDrawColor(WHITE)
		surface.DrawOutlinedRect(bx, S(12), bw, S(40), noticeBad and math.max(2, S(3)) or 1)
		draw.SimpleText(notice, "GYB_IM_Bold", pw / 2, S(32), WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	frame.Think = function(self)
		local down = input.IsKeyDown(KEY_F4)
		if down and not self.f4Down then
			Close()
			return
		end
		self.f4Down = down
		if gui.IsGameUIVisible() and input.IsKeyDown(KEY_ESCAPE) then
			gui.HideGameUI()
			Close()
			return
		end
		-- Loading turns into "no answer" after a while.
		if not data and not self.noAnswer and waitingSince and CurTime() - waitingSince > NO_ANSWER then Rebuild() end
	end
	Button(frame, w - S(60), S(12), S(40), S(40), function() return "X" end, Close)

	page = 1
	showSkipped = false
	Request()
	Rebuild() -- shows the last list at once, if there is one
end
GYB.ItemMenu.Open = Open

local function Toggle()
	if IsValid(frame) then Close() else Open() end
end
concommand.Add("gyb_menu", Toggle)

-- F4 is bound to gm_showspare2. Closing with F4 is handled by the frame (it has the keyboard).
hook.Add("PlayerBindPress", "GYB_ItemMenu", function(ply, bind, pressed)
	if not pressed or not string.find(bind, "gm_showspare2", 1, true) then return end
	if GYB.ItemMenu.CancelAim and GYB.ItemMenu.CancelAim() then return true end
	if not IsValid(frame) then Open() end
	return true
end)

-- The server's new WOOD list (cl_buildmenu.lua receives it).
function GYB.ItemMenu.PropsChanged(list)
	if not data then return end
	data.props = list
	confirmRemove = nil
	MarkNew()
	if IsValid(frame) and tab == "props" then Rebuild() end
end

---------------------------------------------------------------------------
-- Aim to add: the menu is closed, you look at a prop and left click. Right click or F4 cancels.
---------------------------------------------------------------------------

local AFTER_GRACE = 0.3
local PROP_CLASSES = { prop_physics = true, prop_physics_multiplayer = true, prop_physics_override = true, prop_dynamic = true, prop_dynamic_override = true }

-- The usable prop under your crosshair, or nil. The server traces again itself.
local function AimedProp()
	local ply = LocalPlayer()
	if not IsValid(ply) then return nil end
	local ent = ply:GetEyeTrace().Entity
	if IsValid(ent) and PROP_CLASSES[ent:GetClass()] and (ent:GetModel() or "") ~= "" then return ent end
	return nil
end

-- Name and size as the server will work them out (sv_proplist.lua).
local function PropLabel(ent)
	local name = string.StripExtension(string.GetFileFromFilename(string.lower(ent:GetModel())))
	name = string.Trim((string.gsub(name, "[_%-]+", " ")))
	if name == "" then name = "Prop" end
	name = string.upper(string.sub(name, 1, 1)) .. string.sub(name, 2)
	local mins, maxs = ent:GetModelBounds()
	if not mins or not maxs then return name end
	local d = maxs - mins
	local longest = math.max(d.x, d.y, d.z)
	local size = "Medium"
	if longest <= (GYB.Config.PropSmallMax or 45) then
		size = "Small"
	elseif longest > (GYB.Config.PropLargeOver or 120) then
		size = "Large"
	end
	return name .. " · " .. size
end

StartAim = function()
	Close()
	aiming = true
	wasAttack, wasAttack2 = true, true -- the click on the button is not a confirm
end

local function EndAim()
	aiming = false
	guarding, guardUntil = true, CurTime() + AFTER_GRACE
	timer.Simple(0, function()
		tab = "props"
		Open()
	end)
end

local function ConfirmAim()
	if not AimedProp() then
		surface.PlaySound(DENY_SOUND)
		return
	end
	awaitingNew = {}
	newProps = {}
	if data then
		for _, prop in ipairs(data.props) do awaitingNew[prop.id] = true end
	end
	net.Start("GYB_PropAdd")
	net.SendToServer()
	ExpectResult()
	EndAim()
end

-- Clicks belong to the aiming, never to your weapon (and for a moment afterwards).
hook.Add("CreateMove", "GYB_PropAim", function(cmd)
	if aiming then
		local atk, atk2 = cmd:KeyDown(IN_ATTACK), cmd:KeyDown(IN_ATTACK2)
		if atk and not wasAttack then
			ConfirmAim()
		elseif atk2 and not wasAttack2 then
			EndAim()
		end
		wasAttack, wasAttack2 = atk, atk2
	elseif guarding then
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

-- Outline on a usable prop; the words below the crosshair say the same.
hook.Add("PreDrawHalos", "GYB_PropAim", function()
	if not aiming then return end
	local ent = AimedProp()
	if ent then halo.Add({ ent }, WHITE, 3, 3, 2, true, true) end
end)

hook.Add("HUDPaint", "GYB_PropAim", function()
	if not aiming then return end
	local ent = AimedProp()
	local line1 = ent and PropLabel(ent) or "NOT A PROP"
	local line2 = "Aim at a prop · Left click add · Right click cancel"
	surface.SetFont("GYB_IM_Big")
	local w1, h1 = surface.GetTextSize(line1)
	surface.SetFont("GYB_IM_Text")
	local w2, h2 = surface.GetTextSize(line2)
	local w, h = math.max(w1, w2) + S(32), h1 + h2 + S(22)
	local x, y = math.Round((ScrW() - w) / 2), math.Round(ScrH() / 2 + S(60))
	draw.RoundedBox(S(6), x, y, w, h, PANEL_BG)
	draw.SimpleText(line1, "GYB_IM_Big", ScrW() / 2, y + S(8), WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
	draw.SimpleText(line2, "GYB_IM_Text", ScrW() / 2, y + S(14) + h1, WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
end)

function GYB.ItemMenu.CancelAim()
	if not aiming then return false end
	EndAim()
	return true
end
