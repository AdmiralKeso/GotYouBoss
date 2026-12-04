-- Your prep items (design: design/hud/build-menu.md v3.0): keeps the client's item list,
-- plays the ~5 s card reveal and draws the card column under your boss card (this prep's batch, prep only).
-- Also holds the small tier/icon drawing helpers the build menu reuses. Only shows state; no game logic.

GYB = GYB or {}
GYB.MyItems = GYB.MyItems or {}
local MI = GYB.MyItems

local PANEL = Color(15, 15, 20, 220)
local CARD_BG = Color(40, 40, 48, 240)
local CARD_BACK = Color(70, 70, 80, 240)
local TILE_BG = Color(255, 255, 255, 14)
local WHITE = Color(255, 255, 255)
local DIM = Color(255, 255, 255, 140)
local USED_SHADE = Color(15, 15, 20, 175) -- greys a used card; the word USED says why

local TIER_NAMES = { "Common", "Rare", "Epic", "Legendary" }

-- Tier colours (owner, v2.5), shared by the reveal, card column, ITEMS rows and placing label. Tune here.
-- Always drawn with the tier word on or next to the colour (colour-blind safe, AGENTS.md §5).
GYB.TierColors = {
	Color(70, 200, 90),  -- 1 Common: green
	Color(60, 140, 255), -- 2 Rare: blue
	Color(175, 95, 240), -- 3 Epic: purple
	Color(245, 190, 40), -- 4 Legendary: gold
}
local TIER_TEXT = Color(15, 15, 20) -- dark word on the coloured box
-- Kind order for the list and column; unknown kinds go last, alphabetically.
local KIND_ORDER = { weapon = 1, ammo = 2, rocket = 3, cannon = 4, turret = 5, npc = 6, health = 7, entity = 8 }

-- Reveal timing (owner: about 5 s in total): cards drop into the column 0.45 s apart with a 0.25 s flip,
-- a 0.6 s beat before a Legendary flips, then a hold to read until the end.
local STEP, FADE, FLIP, SUSPENSE, FLASH = 0.45, 0.2, 0.25, 0.6, 0.3
local REVEAL_END, DROP = 5.0, 48 -- DROP: how far above its slot a new card starts (1080p pixels)
local REVEAL_SPREAD = 2.4 -- with many cards they come in faster: the last one appears by then

-- Card column under the boss card (owner; 1080p pixels): one column, this prep's batch only.
-- 5 cards end at y = 640, the key hint at 676. COL_Y sits 12 px under the boss card (114 tall, with the guard line).
local COL_X, COL_Y, COL_W, COL_H, COL_GAP, COL_SLOTS = 38, 158, 260, 90, 8, 5
local COL_PAD, COL_ICON, COL_TEXT_GAP = 9, 72, 10
local COL_SHOW, COL_FADE = 7, 0.6 -- the column stays this long after a reveal, then fades away (owner)

MI.entries = MI.entries or {} -- { index, id, used }
MI.version = MI.version or 0
local reveal = nil -- { start, cards = { { info, slot, appear, key } }, endAt, extra, takeover, keys }
local known = {} -- "index:id" keys of the previous non-empty GYB_Items message (only new ones get the reveal)
local column = {} -- cards on the HUD, top to bottom: { key, info, used }. A card never moves once placed.
local columnUntil = 0 -- when the column starts to fade out

-- Index + id, because an index can come back with another item.
local function Key(e)
	return e.index .. ":" .. e.id
end


-- Designed at 1920x1080, scaled to the real screen.
local function S(px)
	return math.Round(px * ScrH() / 1080)
end

local function CreateFonts()
	surface.CreateFont("GYB_Item_Caption", { font = "Roboto", size = S(26), weight = 800 })
	surface.CreateFont("GYB_Item_Tier", { font = "Roboto", size = S(16), weight = 800 })
	surface.CreateFont("GYB_Item_Name", { font = "Roboto", size = S(18), weight = 700 })
	surface.CreateFont("GYB_Item_Kind", { font = "Roboto", size = S(14), weight = 700 })
	surface.CreateFont("GYB_Item_Back", { font = "Roboto", size = S(48), weight = 800 })
	surface.CreateFont("GYB_Item_Tag", { font = "Roboto", size = S(20), weight = 800 })
	surface.CreateFont("GYB_Item_Small", { font = "Roboto", size = S(13), weight = 700 })
end
CreateFonts()
hook.Add("OnScreenSizeChanged", "GYB_ItemFonts", CreateFonts)

---------------------------------------------------------------------------
-- Item data
---------------------------------------------------------------------------

-- Shared item info, with a safe fallback when the id is unknown on this client.
function MI.Info(id)
	local info = GYB.Items and GYB.Items.Get and GYB.Items.Get(id)
	if info then return info end
	return { id = id, name = tostring(id), kind = "item", tier = 1, take = false }
end

function MI.TierName(tier)
	local names = (GYB.Items and GYB.Items.Tiers) or TIER_NAMES
	return names[tier] or TIER_NAMES[tier] or "Common"
end

function MI.KindWord(info)
	return string.upper(tostring(info.kind or "item"))
end

local function KindRank(info)
	return KIND_ORDER[string.lower(tostring(info.kind or ""))] or 99
end

-- List order: kind, then best tier first, then name. a and b: { index, info }.
local function ListOrder(a, b)
	local ka, kb = KindRank(a.info), KindRank(b.info)
	if ka ~= kb then return ka < kb end
	if ka == 99 and a.info.kind ~= b.info.kind then return tostring(a.info.kind) < tostring(b.info.kind) end
	if (a.info.tier or 1) ~= (b.info.tier or 1) then return (a.info.tier or 1) > (b.info.tier or 1) end
	if a.info.name ~= b.info.name then return tostring(a.info.name) < tostring(b.info.name) end
	return a.index < b.index
end

-- Unused items in list order. Each: { index, id, info }.
function MI.Unused()
	local list = {}
	for _, e in ipairs(MI.entries) do
		if not e.used then list[#list + 1] = { index = e.index, id = e.id, info = MI.Info(e.id) } end
	end
	table.sort(list, ListOrder)
	return list
end

function MI.Left()
	local n = 0
	for _, e in ipairs(MI.entries) do
		if not e.used then n = n + 1 end
	end
	return n
end

function MI.HasAny()
	return #MI.entries > 0
end

---------------------------------------------------------------------------
-- Drawing helpers (also used by the build menu)
---------------------------------------------------------------------------

-- Spawn icon material for a model, or nil. Failed lookups are retried now and then (icons get generated later).
local iconCache = {}
function MI.IconMaterial(model)
	if not model or model == "" then return nil end
	local c = iconCache[model]
	if c and c.mat then return c.mat end
	if c and CurTime() < c.retry then return nil end
	local mat = Material("spawnicons/" .. string.gsub(model, "%.mdl$", ".png"), "smooth")
	if mat and not mat:IsError() then
		iconCache[model] = { mat = mat }
		return mat
	end
	iconCache[model] = { retry = CurTime() + 5 }
	return nil
end

-- Tier colour with the alpha of col (or opaque).
function MI.TierColor(tier, col)
	local c = GYB.TierColors[tier or 1] or GYB.TierColors[1]
	return Color(c.r, c.g, c.b, col and col.a or 255)
end

-- Tier box: a filled box in the tier colour with the tier word on it (the word keeps it colour-blind safe).
-- alignX is TEXT_ALIGN_LEFT (x = left edge) or TEXT_ALIGN_CENTER (x = middle). Returns w, h.
function MI.DrawTierBox(x, y, tier, font, alignX, alpha)
	local word = string.upper(MI.TierName(tier))
	surface.SetFont(font)
	local tw, th = surface.GetTextSize(word)
	local w, h = tw + S(12), th + S(4)
	if alignX == TEXT_ALIGN_CENTER then x = x - w / 2 end
	x, y = math.Round(x), math.Round(y)
	alpha = alpha or 255
	draw.RoundedBox(S(3), x, y, w, h, MI.TierColor(tier, Color(0, 0, 0, alpha)))
	draw.SimpleText(word, font, x + w / 2, y + h / 2, Color(TIER_TEXT.r, TIER_TEXT.g, TIER_TEXT.b, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	return w, h
end

-- Tier frame in the tier colour: thin (Common), medium (Rare), thick (Epic and Legendary).
-- No inner second frame for Legendary (owner, v2.6: it covered the small tiles). col only gives the alpha.
function MI.DrawFrame(x, y, w, h, tier, col)
	surface.SetDrawColor(MI.TierColor(tier, col))
	tier = tier or 1
	if tier >= 3 then
		surface.DrawOutlinedRect(x, y, w, h, math.max(2, S(4)))
	elseif tier == 2 then
		surface.DrawOutlinedRect(x, y, w, h, math.max(1, S(2)))
	else
		surface.DrawOutlinedRect(x, y, w, h, 1)
	end
end

-- Icon, or a neutral tile with the kind word when there's no icon (Workshop items).
function MI.DrawIcon(x, y, w, h, info, font)
	local mat = MI.IconMaterial(info.model)
	if mat then
		local size = math.min(w, h)
		surface.SetDrawColor(255, 255, 255, 255)
		surface.SetMaterial(mat)
		surface.DrawTexturedRect(x + (w - size) / 2, y + (h - size) / 2, size, size)
		return
	end
	draw.RoundedBox(0, x, y, w, h, TILE_BG)
	surface.SetDrawColor(DIM)
	surface.DrawOutlinedRect(x, y, w, h, 1)
	draw.SimpleText(MI.KindWord(info), font or "GYB_Item_Small", x + w / 2, y + h / 2, WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

-- Cut text with "…" to fit maxW (font must be set).
local function Ellipsize(text, maxW)
	if surface.GetTextSize(text) <= maxW then return text end
	local base = text
	while #base > 0 do
		local cut = utf8.offset(base, -1) or #base
		base = string.sub(base, 1, cut - 1)
		if surface.GetTextSize(base .. "…") <= maxW then return base .. "…" end
	end
	return "…"
end

-- Up to 2 lines that fit maxW, the second ending in "…" when it's still too long.
function MI.WrapTwo(text, font, maxW)
	text = tostring(text or "")
	surface.SetFont(font)
	if surface.GetTextSize(text) <= maxW then return { text } end
	local words = string.Explode(" ", text)
	local line1, i = "", 1
	while i <= #words do
		local try = line1 == "" and words[i] or (line1 .. " " .. words[i])
		if surface.GetTextSize(try) > maxW then break end
		line1, i = try, i + 1
	end
	if line1 == "" then return { Ellipsize(text, maxW) } end
	return { line1, Ellipsize(table.concat(words, " ", i), maxW) }
end

---------------------------------------------------------------------------
-- Column contents
---------------------------------------------------------------------------

local function ClearColumn()
	column = {}
	columnUntil = 0
end

-- Brings the column in line with a non-empty GYB_Items message. newOnes: the unused items not seen before.
local function UpdateColumn(entries, fresh, newOnes)
	-- A whole batch replaces the cards. Fewer new items (gyb_giveitem) are added to this prep's cards instead,
	-- so a single extra item never wipes the batch.
	local batchSize = (GYB.Config and GYB.Config.ItemCount) or COL_SLOTS
	if fresh and #newOnes >= batchSize then ClearColumn() end

	-- Used flags. A card whose index:id is gone from the list is no longer a real item.
	local byKey = {}
	for _, e in ipairs(entries) do byKey[Key(e)] = e end
	for i = #column, 1, -1 do
		local e = byKey[column[i].key]
		if e then column[i].used = e.used else table.remove(column, i) end
	end
	-- Only a fresh message adds cards (a late joiner's plain list doesn't say which items are this prep's).
	if not fresh then return end
	local add = {}
	for _, e in ipairs(newOnes) do
		add[#add + 1] = { index = e.index, key = Key(e), info = MI.Info(e.id), used = false }
	end
	-- Not everything fits: the best tiers get the free slots.
	table.sort(add, function(a, b)
		if (a.info.tier or 1) ~= (b.info.tier or 1) then return (a.info.tier or 1) > (b.info.tier or 1) end
		return ListOrder(a, b)
	end)
	local free = math.max(0, COL_SLOTS - #column)
	for i = #add, free + 1, -1 do
		add[i] = nil -- the new ones without a slot are shown by the reveal and listed in the build menu
	end
	table.sort(add, ListOrder) -- same order as the build menu
	for _, card in ipairs(add) do column[#column + 1] = card end
end

-- The cards belong to one match: drop them when it ends.
-- Only the change out of the match counts: the next batch may arrive before the state global does.
local lastState = ""
hook.Add("Think", "GYB_ItemColumn", function()
	local state = GetGlobalString("GYB_State", "")
	if (lastState == "PREP" or lastState == "ACTIVE") and (state == "WAITING" or state == "ENDED") then ClearColumn() end
	lastState = state
end)

-- The reveal of the new cards, in the column itself (owner: nothing in the middle of the screen). Each new card
-- drops into its own column slot, top to bottom. If some new card has no slot (a full column), the reveal takes
-- the column over for its ~5 s and shows the new ones (the best ones, if more than fit).
local function BuildReveal(newOnes)
	if #newOnes == 0 then return nil end
	local slots = {}
	for i, card in ipairs(column) do slots[card.key] = i end

	local cards, takeover = {}, false
	for _, e in ipairs(newOnes) do
		local card = { index = e.index, key = Key(e), info = MI.Info(e.id), slot = slots[Key(e)] }
		if not card.slot then takeover = true end
		cards[#cards + 1] = card
	end
	local extra = 0
	if takeover then
		table.sort(cards, function(a, b)
			if (a.info.tier or 1) ~= (b.info.tier or 1) then return (a.info.tier or 1) > (b.info.tier or 1) end
			return ListOrder(a, b)
		end)
		for i = #cards, COL_SLOTS + 1, -1 do
			cards[i] = nil
			extra = extra + 1
		end
		table.sort(cards, ListOrder)
		for i, card in ipairs(cards) do card.slot = i end
	else
		table.sort(cards, function(a, b) return a.slot < b.slot end)
	end

	local n = #cards
	local step = n > 1 and math.min(STEP, REVEAL_SPREAD / (n - 1)) or STEP
	local keys, beat = {}, false
	for i, card in ipairs(cards) do
		card.appear = (i - 1) * step
		-- One short Legendary beat (the first Legendary), so the total stays about 5 s.
		card.wait = (not beat and (card.info.tier or 1) >= 4) and SUSPENSE or 0
		beat = beat or card.wait > 0
		keys[card.key] = true
	end
	return { start = CurTime(), cards = cards, endAt = REVEAL_END, extra = extra, takeover = takeover, keys = keys }
end

---------------------------------------------------------------------------
-- Net
---------------------------------------------------------------------------

net.Receive("GYB_Items", function()
	local fresh = net.ReadBool()
	local entries = {}
	for i = 1, net.ReadUInt(8) do
		entries[i] = { index = net.ReadUInt(8), id = net.ReadString(), used = net.ReadBool() }
	end
	MI.entries = entries
	MI.version = MI.version + 1

	-- Items new in THIS message compared to the previous non-empty message (index + id, so a reused
	-- index with another item still counts as new). The server sends an empty list at every match start: that resets it.
	local newOnes = {}
	for _, e in ipairs(entries) do
		if not e.used and not known[Key(e)] then newOnes[#newOnes + 1] = e end
	end

	if #entries == 0 then
		-- New match (or no items): forget the previous set, so the first batch gets its full reveal.
		reveal = nil
		known = {}
		ClearColumn()
		return
	end
	UpdateColumn(entries, fresh, newOnes)
	if fresh then
		reveal = BuildReveal(newOnes)
		if reveal and reveal.extra > 0 then
			hook.Run("GYB_LockedNotice", string.format("+%d more new cards in the build menu", reveal.extra))
		end
	end
	-- This message's set becomes the one the next message is compared to.
	known = {}
	for _, e in ipairs(entries) do known[Key(e)] = true end
end)

function MI.IsRevealing()
	return reveal ~= nil
end

---------------------------------------------------------------------------
-- Card column
---------------------------------------------------------------------------

local function ColumnRect(slot)
	return S(COL_X), S(COL_Y) + (slot - 1) * (S(COL_H) + S(COL_GAP)), S(COL_W), S(COL_H)
end

-- Icon left; name (up to 2 lines) and the tier box right of it.
local function DrawColumnCard(x, y, w, h, card)
	local info = card.info
	draw.RoundedBox(S(6), x, y, w, h, PANEL)
	local pad, icon = S(COL_PAD), S(COL_ICON)
	local iy = y + math.Round((h - icon) / 2)
	MI.DrawIcon(x + pad, iy, icon, icon, info)

	local nx = x + pad + icon + S(COL_TEXT_GAP)
	local lines = MI.WrapTwo(info.name, "GYB_Item_Name", x + w - S(COL_TEXT_GAP) - nx)
	surface.SetFont("GYB_Item_Tier")
	local _, th = surface.GetTextSize("X")
	local lineH, gap = S(20), S(6)
	local ty = y + math.Round((h - (#lines * lineH + gap + th + S(4))) / 2)
	for i, line in ipairs(lines) do
		draw.SimpleText(line, "GYB_Item_Name", nx, ty + (i - 1) * lineH, WHITE, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	end
	MI.DrawTierBox(nx, ty + #lines * lineH + gap, info.tier, "GYB_Item_Tier", TEXT_ALIGN_LEFT)

	if not card.used then
		MI.DrawFrame(x, y, w, h, info.tier)
		return
	end
	-- Used: shaded, plain frame, and the word on the icon (never dimming alone).
	draw.RoundedBox(S(6), x, y, w, h, USED_SHADE)
	surface.SetDrawColor(DIM)
	surface.DrawOutlinedRect(x, y, w, h, 1)
	local sw, sh = icon, S(28)
	local sy = y + math.Round((h - sh) / 2)
	draw.RoundedBox(0, x + pad, sy, sw, sh, PANEL)
	surface.SetDrawColor(WHITE)
	surface.DrawOutlinedRect(x + pad, sy, sw, sh, math.max(1, S(2)))
	draw.SimpleText("USED", "GYB_Item_Tag", x + pad + sw / 2, sy + sh / 2, WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

-- hidden: keys of cards the reveal is drawing.
local function DrawColumn(hidden)
	for i, card in ipairs(column) do
		if not (hidden and hidden[card.key]) then
			local x, y, w, h = ColumnRect(i)
			DrawColumnCard(x, y, w, h, card)
		end
	end
end

---------------------------------------------------------------------------
-- Reveal
---------------------------------------------------------------------------

local function DrawCardBack(x, y, w, h)
	draw.RoundedBox(S(6), x, y, w, h, CARD_BACK)
	if w > S(40) then
		draw.SimpleText("?", "GYB_Item_Back", x + w / 2, y + h / 2, DIM, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
end

local function DrawReveal()
	local t = CurTime() - reveal.start
	for _, c in ipairs(reveal.cards) do
		if t >= c.appear then
			local tier = c.info.tier or 1
			local flipStart = c.appear + FADE + c.wait
			local flipEnd = flipStart + FLIP
			local x, y, w, h = ColumnRect(c.slot)
			-- Drops down into its slot while fading in.
			local f = math.Clamp((t - c.appear) / FADE, 0, 1)
			y = y - math.Round((1 - f) * S(DROP))
			local alpha = f
			-- The Legendary's beat: its back pulses 3 times before it flips.
			if c.wait > 0 and t >= c.appear + FADE and t < flipStart then
				alpha = 0.4 + 0.6 * math.abs(math.cos((t - c.appear - FADE) / SUSPENSE * math.pi * 3))
			end
			surface.SetAlphaMultiplier(alpha)
			-- Flip: height squeezes 1 → 0 → 1, face shown from the middle on.
			local sy = 1
			if t >= flipStart and t < flipEnd then sy = math.abs(1 - 2 * (t - flipStart) / FLIP) end
			local dh = math.Round(h * sy)
			local dy = y + math.Round((h - dh) / 2)
			if t < flipStart + FLIP / 2 then
				if dh >= 2 then DrawCardBack(x, dy, w, dh) end
			elseif sy > 0.95 then
				DrawColumnCard(x, y, w, h, { info = c.info })
			elseif dh >= 2 then
				draw.RoundedBox(S(6), x, dy, w, dh, CARD_BG)
			end
			-- Tier extras stay within the gap around the card: Rare / Epic flash once, Legendary keeps pulsing.
			if t >= flipEnd then
				local a = nil
				if tier >= 4 then
					a = 120 + 135 * math.abs(math.sin(t * math.pi / 0.3))
				elseif tier >= 2 and t < flipEnd + FLASH then
					a = 255 * (1 - (t - flipEnd) / FLASH)
				end
				if a then
					local o = S(3)
					surface.SetDrawColor(MI.TierColor(tier, Color(0, 0, 0, a)))
					surface.DrawOutlinedRect(x - o, y - o, w + o * 2, h + o * 2, math.max(2, o))
				end
			end
			surface.SetAlphaMultiplier(1)
		end
	end
end

hook.Add("HUDPaint", "GYB_Items", function()
	-- Ended here, before drawing, so the landed cards take over in the same frame.
	if reveal and CurTime() - reveal.start >= reveal.endAt then
		reveal = nil
		columnUntil = CurTime() + COL_SHOW
	end
	-- The column shows during a reveal and COL_SHOW seconds after it, then fades; the items stay in the build menu.
	if reveal then
		if not reveal.takeover then DrawColumn(reveal.keys) end
		DrawReveal()
		return
	end
	local state = GetGlobalString("GYB_State", "")
	local alpha = math.Clamp((columnUntil + COL_FADE - CurTime()) / COL_FADE, 0, 1)
	if alpha <= 0 or (state ~= "PREP" and state ~= "ACTIVE") then return end
	surface.SetAlphaMultiplier(alpha)
	DrawColumn()
	surface.SetAlphaMultiplier(1)
end)
