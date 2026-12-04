-- Runs on both server and client. Gamemode identity + shared helpers.

GM.Name = "GotYouBoss"
GM.Author = "GotYouBoss"
GM.Email = ""
GM.Website = ""
GM.Version = "1.0"

-- Build on Sandbox so Workshop weapons and entities keep working.
DeriveGamemode("sandbox")

GYB = GYB or {}

-- Prints a tagged line to the console, e.g. GYB.Log("Round %d started", 3)
function GYB.Log(fmt, ...)
	MsgC(Color(255, 170, 0), "[GotYouBoss] ", color_white, string.format(fmt, ...), "\n")
end

include("sh_config.lua")
