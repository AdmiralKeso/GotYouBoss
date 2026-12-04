-- Money HUD (sprint 7 step 3): your money on the right, under the enemy list, with a short "+$50 Kill" pop.
-- Only shows what the server sends (NW2Int "GYB_Money", net "GYB_MoneyGain"); no game logic.

local PANEL = Color(15, 15, 20, 220)
local WHITE = Color(255, 255, 255)

local SHOW_STATES = { PREP = true, ACTIVE = true }
-- 1080p pixels. The enemy list has at most 7 rows and ends around y = 364, so this never meets it.
local TOP, RIGHT, W, H = 384, 38, 200, 52
local POP_H, POP_GAP = 34, 6
local POP_TIME, POP_FADE, POP_SLIDE = 3, 0.8, 16
local POP_MAX = 3

local pops = {} -- newest first: { text, start }

-- Designed at 1920x1080, scaled to the real screen.
local function S(px)
	return math.Round(px * ScrH() / 1080)
end

local function CreateFonts()
	surface.CreateFont("GYB_Money", { font = "Roboto", size = S(32), weight = 800 })
	surface.CreateFont("GYB_MoneyPop", { font = "Roboto", size = S(22), weight = 700 })
end
CreateFonts()
hook.Add("OnScreenSizeChanged", "GYB_MoneyFonts", CreateFonts)

net.Receive("GYB_MoneyGain", function()
	local amount, reason = net.ReadInt(32), net.ReadString()
	if amount == 0 then return end
	-- The sign carries gain or cost, so it doesn't depend on colour.
	local text = string.format("%s$%d", amount > 0 and "+" or "-", math.abs(amount))
	if reason ~= "" then text = text .. " " .. reason end
	table.insert(pops, 1, { text = text, start = CurTime() })
	pops[POP_MAX + 1] = nil
end)

hook.Add("HUDPaint", "GYB_Money", function()
	if not SHOW_STATES[GetGlobalString("GYB_State", "")] then
		if #pops > 0 then pops = {} end
		return
	end
	local ply = LocalPlayer()
	if not IsValid(ply) then return end

	local text = "$ " .. ply:GetNW2Int("GYB_Money", 0)
	surface.SetFont("GYB_Money")
	local w, h = math.max(S(W), surface.GetTextSize(text) + S(32)), S(H)
	local right, y = ScrW() - S(RIGHT), S(TOP)
	draw.RoundedBox(S(6), right - w, y, w, h, PANEL)
	draw.SimpleText(text, "GYB_Money", right - S(16), y + h / 2, WHITE, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

	local py = y + h + S(POP_GAP)
	for i = #pops, 1, -1 do
		if CurTime() - pops[i].start >= POP_TIME then table.remove(pops, i) end
	end
	for _, pop in ipairs(pops) do
		local age = CurTime() - pop.start
		local alpha = math.Clamp((POP_TIME - age) / POP_FADE, 0, 1)
		local slide = math.Round((1 - math.Clamp(age / 0.2, 0, 1)) * S(POP_SLIDE))
		surface.SetFont("GYB_MoneyPop")
		local pw = surface.GetTextSize(pop.text) + S(24)
		surface.SetAlphaMultiplier(alpha)
		draw.RoundedBox(S(6), right - pw + slide, py, pw, S(POP_H), PANEL)
		draw.SimpleText(pop.text, "GYB_MoneyPop", right - S(12) + slide, py + S(POP_H) / 2, WHITE, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		surface.SetAlphaMultiplier(1)
		py = py + S(POP_H + POP_GAP)
	end
end)
