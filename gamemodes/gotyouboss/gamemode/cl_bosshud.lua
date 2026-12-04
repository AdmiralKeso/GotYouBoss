-- Boss HUD (design v9): #1 your boss card (top-left) and #4 enemy list (top-right).
-- Fixed slot order, number badges, being-hit outline, UNDER ATTACK / CRITICAL, destroyed = grey + skull + 0%.
-- Only reads what the server sends (roster net message, globals); no game logic here.

local PANEL = Color(15, 15, 20, 220)
local WHITE = Color(255, 255, 255)
local DIM = Color(255, 255, 255, 90)
local BAR_BG = Color(255, 255, 255, 30)
local BAR_FILL = Color(225, 225, 230)
local BAR_CRIT = Color(230, 80, 80)
local BADGE = Color(225, 225, 230)
local BADGE_DEAD = Color(255, 255, 255, 60)
local BADGE_TEXT = Color(15, 15, 20)
local OUTLINE = Color(255, 255, 255)

local HIT_TIME = 1.5
local CRIT_FRAC = 0.25
local NAME_CHARS = 14
local SHOW_STATES = { PREP = true, ACTIVE = true, ENDED = true }

local roster = {}

-- Designed at 1920x1080, scaled to the real screen.
local function S(px)
	return math.Round(px * ScrH() / 1080)
end

local function CreateFonts()
	surface.CreateFont("GYB_CardTitle", { font = "Roboto", size = S(20), weight = 700 })
	surface.CreateFont("GYB_CardPct", { font = "Roboto", size = S(30), weight = 800 })
	surface.CreateFont("GYB_CardBadge", { font = "Roboto", size = S(30), weight = 800 })
	surface.CreateFont("GYB_Row", { font = "Roboto", size = S(18), weight = 700 })
end
CreateFonts()
hook.Add("OnScreenSizeChanged", "GYB_BossHudFonts", CreateFonts)

net.Receive("GYB_BossRoster", function()
	roster = {}
	for i = 1, net.ReadUInt(8) do
		roster[i] = { slot = net.ReadUInt(8), name = net.ReadString(), owner = net.ReadEntity(), alive = net.ReadBool(), left = net.ReadBool() }
	end
end)

-- Health state of one slot, read from the globals.
local function BossState(e)
	local hp = GetGlobalInt("GYB_BossHP_" .. e.slot, 0)
	local max = GetGlobalInt("GYB_BossMaxHP_" .. e.slot, 0)
	local alive = e.alive and not e.left and (max <= 0 or hp > 0) -- health not received yet: trust the roster
	local frac = (alive and max > 0) and math.Clamp(hp / max, 0, 1) or 0
	local pct = (alive and max > 0) and math.max(1, math.ceil(frac * 100)) or 0
	local hit = alive and (CurTime() - GetGlobalFloat("GYB_BossHit_" .. e.slot, -100)) < HIT_TIME
	return alive, frac, pct, hit
end

-- Cut a name to NAME_CHARS characters, then to the given pixel width, adding "…".
local function FitName(name, font, maxW)
	local len = utf8.len(name) or #name
	if len > NAME_CHARS then
		name = string.sub(name, 1, (utf8.offset(name, NAME_CHARS) or NAME_CHARS) - 1) .. "…"
		len = NAME_CHARS
	end
	surface.SetFont(font)
	while len > 1 and surface.GetTextSize(name) > maxW do
		local base = string.gsub(name, "…$", "")
		local cut = utf8.offset(base, -1) or #base
		name = string.sub(base, 1, cut - 1) .. "…"
		len = len - 1
	end
	return name
end

-- A small skull from boxes (no font glyph needed).
local function DrawSkull(cx, cy, size, col)
	local h = size * 0.72
	draw.RoundedBox(math.floor(size * 0.35), cx - size / 2, cy - size / 2, size, h, col)
	draw.RoundedBox(0, cx - size * 0.3, cy - size / 2 + h - 1, size * 0.6, size * 0.28, col)
	local eye = math.max(2, math.floor(size * 0.22))
	draw.RoundedBox(0, cx - size * 0.3, cy - size * 0.12, eye, eye, PANEL)
	draw.RoundedBox(0, cx + size * 0.3 - eye, cy - size * 0.12, eye, eye, PANEL)
	local tooth = math.max(1, math.floor(size * 0.08))
	draw.RoundedBox(0, cx - tooth / 2, cy - size / 2 + h, tooth, size * 0.24, PANEL)
end

-- Exit symbol: an arrow leaving an open box (owner left the match).
local function DrawExit(cx, cy, size, col)
	local t = math.max(2, math.floor(size * 0.14))
	local l, top, bw, bh = cx - size / 2, cy - size / 2, size * 0.6, size
	draw.RoundedBox(0, l, top, t, bh, col) -- left side
	draw.RoundedBox(0, l, top, bw, t, col) -- top
	draw.RoundedBox(0, l, top + bh - t, bw, t, col) -- bottom
	draw.RoundedBox(0, l + bw - t, top, t, bh * 0.28, col) -- right stub, top
	draw.RoundedBox(0, l + bw - t, top + bh * 0.72, t, bh * 0.28, col) -- right stub, bottom
	local head = size * 0.3
	local tip = cx + size / 2
	draw.RoundedBox(0, cx - size * 0.2, cy - t / 2, tip - head - (cx - size * 0.2) + 1, t, col) -- shaft
	draw.NoTexture()
	surface.SetDrawColor(col)
	surface.DrawPoly({
		{ x = tip - head, y = cy - head * 0.8 },
		{ x = tip, y = cy },
		{ x = tip - head, y = cy + head * 0.8 },
	})
end

-- Symbol + text for a boss that is no longer alive: exit + "LEFT", or skull + "0%".
local function DrawGone(e, rightX, cy, font, symSize, gap)
	local text = e.left and "LEFT" or "0%"
	draw.SimpleText(text, font, rightX, cy, DIM, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	surface.SetFont(font)
	local sx = rightX - surface.GetTextSize(text) - gap
	if e.left then
		DrawExit(sx, cy, symSize, DIM)
	else
		DrawSkull(sx, cy, symSize, DIM)
	end
end

local function DrawBadge(x, y, size, slot, alive, font)
	draw.RoundedBox(S(4), x, y, size, size, alive and BADGE or BADGE_DEAD)
	draw.SimpleText(tostring(slot), font, x + size / 2, y + size / 2, alive and BADGE_TEXT or PANEL, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

local function DrawBar(x, y, w, h, frac, col)
	draw.RoundedBox(S(3), x, y, w, h, BAR_BG)
	local fw = math.floor(w * frac)
	if fw > 0 then draw.RoundedBox(S(3), x, y, fw, h, col) end
end

local function DrawOutline(x, y, w, h)
	surface.SetDrawColor(OUTLINE)
	surface.DrawOutlinedRect(x, y, w, h, math.max(2, S(3)))
end

-- #1 your boss card, top-left.
local function DrawCard(e)
	local alive, frac, pct, hit = BossState(e)
	local crit = alive and frac < CRIT_FRAC
	-- 114 tall (was 88) to fit the guard line under the bar; the item strip in cl_items.lua sits below it.
	local x, y, w, h = S(38), S(32), S(460), S(114)
	local pad = S(16)

	draw.RoundedBox(S(6), x, y, w, h, PANEL)
	local bs = S(56)
	DrawBadge(x + pad, y + pad, bs, e.slot, alive, "GYB_CardBadge")

	local tx = x + pad + bs + pad
	draw.SimpleText("YOUR BOSS", "GYB_CardTitle", tx, y + pad, alive and WHITE or DIM, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

	local state = nil
	if not alive then
		state = e.left and "LEFT THE MATCH" or "DESTROYED"
	elseif hit then
		state = "UNDER ATTACK"
	elseif crit then
		state = "CRITICAL"
	end
	if state then
		draw.SimpleText(state, "GYB_CardTitle", x + w - pad, y + pad, alive and WHITE or DIM, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
	end

	local pctW = S(90)
	local barY, barH = y + S(52), S(20)
	DrawBar(tx, barY, x + w - pad - pctW - tx, barH, frac, crit and BAR_CRIT or BAR_FILL)

	local cy = barY + barH / 2
	if alive then
		draw.SimpleText(pct .. "%", "GYB_CardPct", x + w - pad, cy, WHITE, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	else
		DrawGone(e, x + w - pad, cy, "GYB_CardPct", S(22), S(18))
	end

	-- Guard line (sprint 4 step 2): "Guards 2/2", or "Guards 1/2 · next in 1:12" while one is on its way.
	-- Boss destroyed or left: no countdown, only the living count, and nothing at 0.
	local ply = LocalPlayer()
	local guards = IsValid(ply) and ply:GetNW2Int("GYB_GuardsAlive", 0) or 0
	local maxGuards = (GYB.Config and GYB.Config.GuardCount) or 2
	-- Rebel card guards count on top: "Guards 2/2 +1".
	local extra = IsValid(ply) and ply:GetNW2Int("GYB_GuardsExtra", 0) or 0
	local count = string.format("Guards %d/%d", guards, maxGuards)
	if extra > 0 then count = count .. " +" .. extra end
	local guardText = nil
	if alive then
		guardText = count
		local left = (IsValid(ply) and ply:GetNW2Float("GYB_GuardNext", 0) or 0) - CurTime()
		if left > 0 then
			local sec = math.ceil(left)
			guardText = guardText .. string.format(" · next in %d:%02d", math.floor(sec / 60), sec % 60)
		end
	elseif guards + extra > 0 then
		guardText = count
	end
	if guardText then
		draw.SimpleText(guardText, "GYB_Row", tx, y + S(93), alive and WHITE or DIM, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	if hit then DrawOutline(x, y, w, h) end
end

-- #4 enemy list, top-right; every enemy always shows (decided rule). Up to 7: one column as designed. More: two
-- columns, or three past 22, with the rows squeezed so the list ends above the money box (cl_money.lua, y = 384).
local LIST_SINGLE = 7
local LIST_H, COL_GAP = 340, 8

local function ListLayout(count)
	if count <= LIST_SINGLE then
		return { cols = 1, rows = count, w = 380, h = 44, pitch = 48, pctW = 70, barW = 96, pad = 8 }
	end
	local cols = count <= 22 and 2 or 3
	local rows = math.ceil(count / cols)
	local pitch = math.min(48, math.floor(LIST_H / rows))
	return { cols = cols, rows = rows, w = cols == 2 and 300 or 244, h = pitch - 3, pitch = pitch,
		pctW = 58, barW = cols == 2 and 62 or 40, pad = 6 }
end

local function DrawRow(e, i, l)
	local alive, frac, pct, hit = BossState(e)
	local w, h = S(l.w), S(l.h)
	-- Columns fill top to bottom, left to right, so the fixed slot order stays readable.
	local col_i, row_i = math.floor((i - 1) / l.rows), (i - 1) % l.rows
	local total = S(l.w) * l.cols + S(COL_GAP) * (l.cols - 1)
	local x = ScrW() - S(38) - total + col_i * (w + S(COL_GAP))
	local y = S(32) + row_i * S(l.pitch)
	local pad = S(l.pad)

	draw.RoundedBox(S(6), x, y, w, h, PANEL)
	local bs = S(math.min(28, l.h - 4))
	DrawBadge(x + pad, y + (h - bs) / 2, bs, e.slot, alive, "GYB_Row")

	local pctW, barW = S(l.pctW), S(l.barW)
	local pctX = x + w - pad
	local barX = pctX - pctW - barW
	local nameX = x + pad + bs + pad
	local cy = y + h / 2
	local col = alive and WHITE or DIM

	draw.SimpleText(FitName(e.name or "", "GYB_Row", barX - pad - nameX), "GYB_Row", nameX, cy, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	DrawBar(barX, cy - S(6), barW, S(12), frac, BAR_FILL)
	if alive then
		draw.SimpleText(pct .. "%", "GYB_Row", pctX, cy, col, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	else
		DrawGone(e, pctX, cy, "GYB_Row", S(math.min(16, l.h - 6)), S(l.cols == 1 and 14 or 6))
	end

	if hit then DrawOutline(x, y, w, h) end
end

hook.Add("HUDPaint", "GYB_BossHud", function()
	if #roster == 0 or not SHOW_STATES[GetGlobalString("GYB_State", "")] then return end
	local ply = LocalPlayer()
	if not IsValid(ply) then return end

	local mySlot = ply:GetNW2Int("GYB_Slot", 0)
	local enemies = {}
	for _, e in ipairs(roster) do
		if mySlot ~= 0 and e.slot == mySlot then
			DrawCard(e)
		else
			enemies[#enemies + 1] = e
		end
	end
	local layout = ListLayout(#enemies)
	for i, e in ipairs(enemies) do DrawRow(e, i, layout) end
end)
