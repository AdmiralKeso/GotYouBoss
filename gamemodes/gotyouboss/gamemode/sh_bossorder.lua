-- Moving your boss: look at a spot and press G (or your own key); your boss walks there.
-- Server: the command gyb_boss_move. Players can also `bind <key> gyb_boss_move`.
-- Client: watches the key from the client setting gyb_boss_key (Lua can't run `bind` for players).

if SERVER then
	-- Only registered on the server: typing or binding it on a client forwards it here.
	-- The server checks everything itself (sv_bosses.lua: Bosses.Order).
	concommand.Add("gyb_boss_move", function(ply)
		GYB.Bosses.Order(ply)
	end)
	return
end

-- Client ------------------------------------------------------------------------------------------

local keyVar = CreateClientConVar("gyb_boss_key", GYB.Config.BossKey, true, false,
	"Key that sends your boss to where you look (a key name like g, h or mouse3)")

local keyCode = nil
local function ReadKey()
	local code = input.GetKeyCode(keyVar:GetString())
	keyCode = (code and code > 0) and code or nil
end
ReadKey()
cvars.AddChangeCallback("gyb_boss_key", ReadKey, "GYB_BossKey")

-- Not while typing in chat or a text field, or with the console, the main menu or another menu open.
local function CanUseKey()
	local ply = LocalPlayer()
	if not IsValid(ply) or ply:IsTyping() then return false end
	if gui.IsGameUIVisible() or gui.IsConsoleVisible() or vgui.CursorVisible() then return false end
	if IsValid(vgui.GetKeyboardFocus()) then return false end
	return true
end

local wasDown = false
hook.Add("Think", "GYB_BossKey", function()
	if not keyCode then return end
	local down = input.IsButtonDown(keyCode)
	if down and not wasDown and CanUseKey() then
		RunConsoleCommand("gyb_boss_move")
	end
	wasDown = down
end)

-- The server's answer (net "GYB_BossOrder", one byte: 1 = on its way, 2 = can't go there) is read and
-- shown by the HUD in cl_status.lua; nothing is drawn here.
