-- #11 End-of-round scoreboard (design: design/hud/hud-layout.md #11, sprint 3 step 5).
-- Shows the server's "GYB_Scoreboard" data in the centre for the whole end pause (state ENDED).
-- Rows arrive already in order (winner first). Only shows state; no game logic.

local PANEL = Color(15, 15, 20, 220)
local ROW_BG = Color(255, 255, 255, 10)
local WHITE = Color(255, 255, 255)
local DIM = Color(255, 255, 255, 110)
local GREY = Color(255, 255, 255, 70) -- rows of players who left
local BADGE = Color(225, 225, 230)
local BADGE_TEXT = Color(15, 15, 20)
local BAR_BG = Color(255, 255, 255, 30)

local MAX_ROWS = 32
local FULL_ROWS = 8 -- up to this many players: full-size rows; more: rows squeezed so the panel stays on screen
local LIST_MAX = 854 -- height left for the rows on a 1080p screen
local NAME_CHARS = 18

-- Panel and column layout in 1080p pixels (x from the panel's left edge).
local W, PAD = 1000, 28
local ROW_H, ROW_GAP = 52, 6
local HEAD_Y, ROWS_Y = 150, 178
local COL = {
	place = 28,     -- left
	badge = 76,     -- left, 32 px square
	name = 120,     -- left
	nameMax = 290,  -- width for name + WINNER tag
	boss = 430,     -- left: bar + % / skull + out at / exit + LEFT
	kills = 660,    -- centre
	deaths = 750,   -- centre
	bosses = 845,   -- centre
	dmg = 972,      -- right
}

local board = nil -- { title, reason, rows = { ... } }

-- Designed at 1920x1080, scaled to the real screen.
local function S(px)
	return math.Round(px * ScrH() / 1080)
end

local function CreateFonts()
	surface.CreateFont("GYB_SB_Title", { font = "Roboto", size = S(40), weight = 800 })
	surface.CreateFont("GYB_SB_Reason", { font = "Roboto", size = S(20), weight = 500 })
	surface.CreateFont("GYB_SB_Head", { font = "Roboto", size = S(14), weight = 800 })
	surface.CreateFont("GYB_SB_Small", { font = "Roboto", size = S(18), weight = 500 })
	surface.CreateFont("GYB_SB_SmallBold", { font = "Roboto", size = S(18), weight = 800 })
	surface.CreateFont("GYB_SB_Row", { font = "Roboto", size = S(20), weight = 500 })
	surface.CreateFont("GYB_SB_RowBold", { font = "Roboto", size = S(20), weight = 800 })
	surface.CreateFont("GYB_SB_Badge", { font = "Roboto", size = S(20), weight = 800 })
	surface.CreateFont("GYB_SB_Tag", { font = "Roboto", size = S(14), weight = 800 })
end
CreateFonts()
hook.Add("OnScreenSizeChanged", "GYB_ScoreboardFonts", CreateFonts)

---------------------------------------------------------------------------
-- Data (contract: sprint 3 step 5)
---------------------------------------------------------------------------

net.Receive("GYB_Scoreboard", function()
	local data = { title = net.ReadString(), reason = net.ReadString(), rows = {} }
	local count = net.ReadUInt(8)
	for i = 1, count do
		data.rows[i] = {
			slot = net.ReadUInt(8),
			name = net.ReadString(),
			player = net.ReadEntity(),
			bossAlive = net.ReadBool(),
			bossHpPct = net.ReadUInt(7),
			deathTime = net.ReadInt(16),
			kills = net.ReadUInt(10),
			deaths = net.ReadUInt(10),
			bossesDestroyed = net.ReadUInt(4),
			bossDamage = net.ReadUInt(16),
			left = net.ReadBool(),
		}
	end
	board = data
end)

-- A new round clears it.
hook.Add("Think", "GYB_Scoreboard", function()
	if not board then return end
	local state = GetGlobalString("GYB_State", "")
	if state == "PREP" or state == "WAITING" then board = nil end
end)

---------------------------------------------------------------------------
-- Drawing helpers
---------------------------------------------------------------------------

local function Clock(sec)
	sec = math.max(0, math.floor(sec))
	return string.format("%d:%02d", math.floor(sec / 60), sec % 60)
end

local function FitName(name, font, maxW)
	name = tostring(name or "?")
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

-- Skull from boxes (same as the boss HUD; no font glyph needed).
local function DrawSkull(cx, cy, size, col)
	local h = size * 0.72
	draw.RoundedBox(math.floor(size * 0.35), cx - size / 2, cy - size / 2, size, h, col)
	draw.RoundedBox(0, cx - size * 0.3, cy - size / 2 + h - 1, size * 0.6, size * 0.28, col)
	local eye = math.max(2, math.floor(size * 0.22))
	draw.RoundedBox(0, cx - size * 0.3, cy - size * 0.12, eye, eye, PANEL)
	draw.RoundedBox(0, cx + size * 0.3 - eye, cy - size * 0.12, eye, eye, PANEL)
end

-- Exit symbol: an arrow leaving an open box (player left the match).
local function DrawExit(cx, cy, size, col)
	local t = math.max(2, math.floor(size * 0.14))
	local l, top, bw, bh = cx - size / 2, cy - size / 2, size * 0.6, size
	draw.RoundedBox(0, l, top, t, bh, col)
	draw.RoundedBox(0, l, top, bw, t, col)
	draw.RoundedBox(0, l, top + bh - t, bw, t, col)
	draw.RoundedBox(0, l + bw - t, top, t, bh * 0.28, col)
	draw.RoundedBox(0, l + bw - t, top + bh * 0.72, t, bh * 0.28, col)
	local head = size * 0.3
	local tip = cx + size / 2
	draw.RoundedBox(0, cx - size * 0.2, cy - t / 2, tip - head - (cx - size * 0.2) + 1, t, col)
	draw.NoTexture()
	surface.SetDrawColor(col)
	surface.DrawPoly({
		{ x = tip - head, y = cy - head * 0.8 },
		{ x = tip, y = cy },
		{ x = tip - head, y = cy + head * 0.8 },
	})
end

-- Outlined word tag (WINNER). Returns its width.
local function DrawTag(x, cy, text, col)
	surface.SetFont("GYB_SB_Tag")
	local tw, th = surface.GetTextSize(text)
	local w, h = tw + S(12), th + S(6)
	surface.SetDrawColor(col)
	surface.DrawOutlinedRect(x, cy - h / 2, w, h, math.max(1, S(2)))
	draw.SimpleText(text, "GYB_SB_Tag", x + w / 2, cy, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	return w
end

-- BOSS column: bar + %, skull + "out at m:ss", or exit + "LEFT".
local function DrawBossCell(x, cy, r, font, col)
	local sym = S(18)
	if r.left then
		DrawExit(x + sym / 2, cy, sym, col)
		draw.SimpleText("LEFT", font, x + sym + S(10), cy, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	elseif r.bossAlive then
		local bw, bh = S(90), S(10)
		draw.RoundedBox(S(3), x, cy - bh / 2, bw, bh, BAR_BG)
		local fw = math.floor(bw * math.Clamp(r.bossHpPct / 100, 0, 1))
		if fw > 0 then draw.RoundedBox(S(3), x, cy - bh / 2, fw, bh, col) end
		draw.SimpleText(r.bossHpPct .. "%", font, x + bw + S(10), cy, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	else
		DrawSkull(x + sym / 2, cy, sym, col)
		local text = r.deathTime >= 0 and ("out at " .. Clock(r.deathTime)) or "0%"
		draw.SimpleText(text, font, x + sym + S(10), cy, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end
end

---------------------------------------------------------------------------
-- Panel
---------------------------------------------------------------------------

local function DrawScoreboard()
	local rows = board.rows
	local n = math.min(#rows, MAX_ROWS)
	local w = S(W)
	local compact = n > FULL_ROWS
	local pitch = compact and math.min(ROW_H + ROW_GAP, math.floor(LIST_MAX / n)) or (ROW_H + ROW_GAP)
	local rowGap = compact and 2 or ROW_GAP
	local rowH = pitch - rowGap
	local h = S(ROWS_Y) + n * S(pitch) + S(PAD) - S(rowGap)
	local x0 = math.Round((ScrW() - w) / 2)
	local y0 = math.Round((ScrH() - h) / 2)
	draw.RoundedBox(S(6), x0, y0, w, h, PANEL)

	-- Title, reason, next round.
	draw.SimpleText(board.title, "GYB_SB_Title", ScrW() / 2, y0 + S(48), WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	if board.reason ~= "" then
		draw.SimpleText(board.reason, "GYB_SB_Reason", ScrW() / 2, y0 + S(88), DIM, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	local left = GetGlobalFloat("GYB_StateEnd", 0) - CurTime()
	draw.SimpleText("next round in " .. Clock(left), "GYB_SB_Reason", ScrW() / 2, y0 + S(118), WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

	-- Column headers.
	local hy = y0 + S(HEAD_Y)
	local function Head(text, cx, align)
		draw.SimpleText(text, "GYB_SB_Head", x0 + S(cx), hy, DIM, align, TEXT_ALIGN_CENTER)
	end
	Head("#", COL.place, TEXT_ALIGN_LEFT)
	Head("PLAYER", COL.badge, TEXT_ALIGN_LEFT)
	Head("BOSS", COL.boss, TEXT_ALIGN_LEFT)
	Head("KILLS", COL.kills, TEXT_ALIGN_CENTER)
	Head("DEATHS", COL.deaths, TEXT_ALIGN_CENTER)
	Head("BOSSES", COL.bosses, TEXT_ALIGN_CENTER)
	Head("BOSS DMG", COL.dmg, TEXT_ALIGN_RIGHT)

	-- The top row is the winner, unless the round is a draw.
	local hasWinner = not string.find(string.upper(board.title), "DRAW", 1, true)
	local me = LocalPlayer()

	for i = 1, n do
		local r = rows[i]
		local ry = y0 + S(ROWS_Y) + (i - 1) * S(pitch)
		local cy = ry + S(rowH) / 2
		local mine = IsValid(r.player) and r.player == me
		local col = r.left and GREY or WHITE
		local font = mine and "GYB_SB_RowBold" or "GYB_SB_Row"
		if compact then font = mine and "GYB_SB_SmallBold" or "GYB_SB_Small" end

		draw.RoundedBox(S(4), x0 + S(PAD) - S(10), ry, w - S(PAD) * 2 + S(20), S(rowH), ROW_BG)
		-- Your row: bold text + a heavy outline (shape, not colour).
		if mine then
			surface.SetDrawColor(WHITE)
			surface.DrawOutlinedRect(x0 + S(PAD) - S(10), ry, w - S(PAD) * 2 + S(20), S(rowH), math.max(2, S(3)))
		end

		draw.SimpleText(tostring(i), compact and "GYB_SB_SmallBold" or "GYB_SB_RowBold", x0 + S(COL.place), cy, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

		local bs = S(math.min(32, rowH - 4))
		draw.RoundedBox(S(4), x0 + S(COL.badge), cy - bs / 2, bs, bs, r.left and GREY or BADGE)
		draw.SimpleText(tostring(r.slot), compact and "GYB_SB_Tag" or "GYB_SB_Badge", x0 + S(COL.badge) + bs / 2, cy, BADGE_TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

		local winner = hasWinner and i == 1
		local tagW = 0
		if winner then
			surface.SetFont("GYB_SB_Tag")
			tagW = surface.GetTextSize("WINNER") + S(12) + S(10)
		end
		local name = FitName(r.name, font, S(COL.nameMax) - tagW)
		draw.SimpleText(name, font, x0 + S(COL.name), cy, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		if winner then
			surface.SetFont(font)
			DrawTag(x0 + S(COL.name) + surface.GetTextSize(name) + S(10), cy, "WINNER", col)
		end

		DrawBossCell(x0 + S(COL.boss), cy, r, font, col)
		draw.SimpleText(tostring(r.kills), font, x0 + S(COL.kills), cy, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText(tostring(r.deaths), font, x0 + S(COL.deaths), cy, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText(tostring(r.bossesDestroyed), font, x0 + S(COL.bosses), cy, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText(tostring(r.bossDamage), font, x0 + S(COL.dmg), cy, col, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	end
end

hook.Add("HUDPaint", "GYB_Scoreboard", function()
	if not board then return end
	if GetGlobalString("GYB_State", "") ~= "ENDED" then return end
	DrawScoreboard()
end)
