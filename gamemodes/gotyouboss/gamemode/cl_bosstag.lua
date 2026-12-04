-- Name tag above your own boss only: "Your boss". Enemy bosses get no tag.
-- Drawn on the HUD, so it also shows through walls and you can always find your boss.
-- Only reads entity state; no game logic here.

local BOX_COLOR = Color(15, 15, 20, 220)
local TEXT_COLOR = Color(255, 255, 255)
local TEXT = "Your boss"

-- Designed at 1920x1080, scaled to the real screen.
local function S(px)
	return math.Round(px * ScrH() / 1080)
end

local function CreateFonts()
	surface.CreateFont("GYB_BossTag", { font = "Roboto", size = S(22), weight = 700 })
end
CreateFonts()
hook.Add("OnScreenSizeChanged", "GYB_BossTagFonts", CreateFonts)

hook.Add("HUDPaint", "GYB_BossTag", function()
	local ply = LocalPlayer()
	if not IsValid(ply) then return end

	for _, ent in ipairs(ents.FindByClass("npc_gyb_boss")) do
		if ent:GetNW2Entity("GYB_Owner") == ply then
			local scr = (ent:GetPos() + Vector(0, 0, ent:OBBMaxs().z + 12)):ToScreen()
			if scr.visible then
				surface.SetFont("GYB_BossTag")
				local tw, th = surface.GetTextSize(TEXT)
				local w, h = tw + S(24), th + S(10)
				local x, y = math.Round(scr.x - w / 2), math.Round(scr.y - h)

				draw.RoundedBox(S(6), x, y, w, h, BOX_COLOR)
				draw.SimpleText(TEXT, "GYB_BossTag", scr.x, y + h / 2, TEXT_COLOR, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
		end
	end
end)
