-- Personal status line at the bottom-centre (HUD design #9): "Respawning in 7" or a short notice like the locked menu.
-- One line at a time; "Respawning in N" wins. Only reads what the server and other hooks send; no game logic here.

local BOX_COLOR = Color(15, 15, 20, 220)
local TEXT_COLOR = Color(255, 255, 255)

local noticeText = nil
local noticeUntil = 0

-- Designed at 1920x1080, scaled to the real screen.
local function S(px)
	return math.Round(px * ScrH() / 1080)
end

local function CreateFonts()
	surface.CreateFont("GYB_Status", { font = "Roboto", size = S(28), weight = 700 })
end
CreateFonts()
hook.Add("OnScreenSizeChanged", "GYB_StatusFonts", CreateFonts)

local function Cfg(key)
	return GYB and GYB.Config and GYB.Config[key]
end

-- A new notice replaces the old one and restarts its timer.
local function ShowNotice(text)
	noticeText = text
	noticeUntil = CurTime() + (Cfg("LockedNoticeTime") or 2)
end

hook.Add("GYB_LockedNotice", "GYB_StatusLine", function(text)
	ShowNotice(text or Cfg("LockedText") or "Locked")
end)

-- Boss move order feedback: 1 = accepted, 2 = can't go there.
net.Receive("GYB_BossOrder", function()
	local result = net.ReadUInt(8)
	if result == 1 then
		ShowNotice(Cfg("BossOrderOkText") or "Your boss is on its way")
	elseif result == 2 then
		ShowNotice(Cfg("BossOrderFailText") or "Your boss can't go there")
	end
end)

local function DrawLine(text)
	surface.SetFont("GYB_Status")
	local tw, th = surface.GetTextSize(text)
	local w, h = tw + S(48), th + S(20)
	local x, y = math.Round((ScrW() - w) / 2), S(880)

	draw.RoundedBox(S(6), x, y, w, h, BOX_COLOR)
	draw.SimpleText(text, "GYB_Status", ScrW() / 2, y + h / 2, TEXT_COLOR, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

hook.Add("HUDPaint", "GYB_StatusLine", function()
	local ply = LocalPlayer()
	if not IsValid(ply) then return end

	if not ply:Alive() then
		local left = ply:GetNW2Float("GYB_RespawnAt", 0) - CurTime()
		if left > 0 then
			DrawLine("Respawning in " .. math.ceil(left))
			return
		end
	end

	if noticeText and CurTime() < noticeUntil then
		DrawLine(noticeText)
	end
end)
