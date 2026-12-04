-- gyb_showspots markers: a numbered pillar on every player's spot, with the name and the distance to the nearest other spot.
-- Test tool only. Seen through walls on purpose.

local spots = {}
local info = nil

-- 8 distinct colours; the number on each marker carries the meaning, colour only helps.
local COLORS = {
	Color(230, 80, 80), Color(80, 160, 230), Color(240, 200, 60), Color(90, 200, 110),
	Color(200, 110, 220), Color(240, 140, 60), Color(80, 210, 210), Color(230, 230, 230),
}

net.Receive("GYB_Spots", function()
	spots, info = {}, nil
	if not net.ReadBool() then return end
	info = { mapSize = net.ReadFloat(), target = net.ReadFloat(), source = net.ReadString() }
	for i = 1, net.ReadUInt(8) do
		spots[i] = { pos = net.ReadVector(), name = net.ReadString(), nearest = net.ReadFloat() }
	end
end)

hook.Add("PostDrawTranslucentRenderables", "GYB_SpotPillars", function(depth, skybox)
	if skybox or #spots == 0 then return end
	render.SetColorMaterial()
	cam.IgnoreZ(true)
	for i, s in ipairs(spots) do
		local c = COLORS[(i - 1) % #COLORS + 1]
		render.DrawBox(s.pos, angle_zero, Vector(-6, -6, 0), Vector(6, 6, 300), Color(c.r, c.g, c.b, 160))
	end
	cam.IgnoreZ(false)
end)

hook.Add("HUDPaint", "GYB_SpotLabels", function()
	if not info then return end

	local closest = 0
	for _, s in ipairs(spots) do
		if s.nearest > 0 and (closest == 0 or s.nearest < closest) then closest = s.nearest end
	end
	draw.SimpleText(string.format("Spots (%s): map size %d · target %d · closest pair %d", info.source, info.mapSize, info.target, closest),
		"DermaDefaultBold", 20, 20, color_white)

	for i, s in ipairs(spots) do
		local scr = (s.pos + Vector(0, 0, 310)):ToScreen()
		if scr.visible then
			local c = COLORS[(i - 1) % #COLORS + 1]
			draw.SimpleText("#" .. i .. " " .. s.name, "DermaLarge", scr.x, scr.y, c, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
			local ok = s.nearest >= info.target
			draw.SimpleText(string.format("nearest %d %s", s.nearest, ok and "OK" or "(too close)"), "DermaDefaultBold",
				scr.x, scr.y + 4, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
		end
	end
end)
