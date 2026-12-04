-- Admin test commands (admins or the server console only).
-- Sprint 1: gyb_testmode, gyb_state, gyb_showspots, gyb_reroll, gyb_start, gyb_end.
-- Sprint 2 step 5: gyb_bossdamage, gyb_killboss.
-- Sprint 3 step 2b: gyb_giveitem, gyb_rollitems.
-- Sprint 4 step 1: gyb_killguards.
-- Sprint 5 step 2: gyb_pool, gyb_pool_set, gyb_rebuild_items.
-- Sprint 7 step 3: gyb_givemoney.
-- Sprint 7 step 4b: gyb_objective.
-- Sprint 7 step 5: gyb_destroybuildings.

-- The server console (no player) is always allowed.
local function IsAllowed(ply)
	return not IsValid(ply) or ply:IsAdmin()
end

local function Reply(ply, fmt, ...)
	local msg = string.format(fmt, ...)
	if IsValid(ply) then
		ply:PrintMessage(HUD_PRINTCONSOLE, "[GotYouBoss] " .. msg)
	else
		GYB.Log("%s", msg)
	end
end

local function FormatTime(seconds)
	seconds = math.ceil(seconds)
	return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

-- gyb_testmode 1 = short timers, 0 = normal, no argument = switch.
concommand.Add("gyb_testmode", function(ply, cmd, args)
	if not IsAllowed(ply) then return Reply(ply, "Only admins can use gyb_testmode.") end

	local on
	if args[1] == "1" then
		on = true
	elseif args[1] == "0" then
		on = false
	else
		on = not GYB.Round.TestMode
	end

	GYB.Round.SetTestMode(on)
	local t = on and GYB.Config.TestMode or GYB.Config
	local msg = string.format("Test mode %s: prep %d s, fight %d s, cycle %d s, end %d s",
		on and "ON" or "OFF", t.PrepTime, t.FightTime, t.FightCycle, t.EndTime)
	Reply(ply, "%s", msg)
	if IsValid(ply) then GYB.Log("%s (by %s)", msg, ply:Nick()) end
end)

-- gyb_state: current phase and its time left, match time left, players, bosses alive.
concommand.Add("gyb_state", function(ply)
	if not IsAllowed(ply) then return Reply(ply, "Only admins can use gyb_state.") end

	local R = GYB.Round
	local line = "State: " .. R.State
	if R.IsInRound() then line = line .. ", phase time left " .. FormatTime(R.TimeLeft()) end
	if R.MatchEnd ~= 0 then line = line .. ", match time left " .. FormatTime(R.MatchTimeLeft()) end
	line = line .. string.format(", players %d (in this match %d)", player.GetCount(), R.CountParticipants())
	line = line .. string.format(", bosses alive %d", GYB.Bosses.CountAlive())
	if R.State == "ENDED" and IsValid(R.Winner) then line = line .. ", winner " .. R.Winner:Nick() end
	if R.TestMode then line = line .. " [test mode]" end
	Reply(ply, "%s", line)
end)

-- gyb_showspots: markers on every player's spot, on/off. Only you see them.
concommand.Add("gyb_showspots", function(ply)
	if not IsAllowed(ply) then return Reply(ply, "Only admins can use gyb_showspots.") end
	if not IsValid(ply) then return Reply(ply, "gyb_showspots only works in game, not from the server console.") end

	ply.GYB_ShowSpots = not ply.GYB_ShowSpots
	GYB.Spawns.SendTo(ply)
	Reply(ply, "Spot markers %s", ply.GYB_ShowSpots and "ON" or "OFF")
end)

-- gyb_reroll: new spots for everyone in the round, alive players are moved right away.
concommand.Add("gyb_reroll", function(ply)
	if not IsAllowed(ply) then return Reply(ply, "Only admins can use gyb_reroll.") end
	local state = GYB.Round.State
	if state ~= "PREP" and state ~= "ACTIVE" then return Reply(ply, "gyb_reroll only works during prep or the fight.") end

	GYB.Spawns.Reroll()
	Reply(ply, "New spots handed out, everyone moved to theirs.")
end)

-- "Admin <name>", or "Admin (console)" when run from the server console.
local function AdminName(ply)
	return "Admin " .. (IsValid(ply) and ply:Nick() or "(console)")
end

-- A chat line every player sees.
local function Announce(text)
	PrintMessage(HUD_PRINTTALK, text)
	GYB.Log("%s", text)
end

-- gyb_start: start a new match right away, from waiting or the end pause.
concommand.Add("gyb_start", function(ply)
	if not IsAllowed(ply) then return Reply(ply, "Only admins can use gyb_start.") end
	local state = GYB.Round.State
	if state ~= "WAITING" and state ~= "ENDED" then
		return Reply(ply, "gyb_start only works while waiting or in the end pause (now: %s). Use gyb_end first.", state)
	end
	local count, needed = player.GetCount(), GYB.Config.MinPlayers
	if count < needed then
		return Reply(ply, "gyb_start needs at least %d players (now %d).", needed, count)
	end

	GYB.Round.SetState("PREP")
	Announce(AdminName(ply) .. " started a new match")
end)

-- gyb_end: end the match as a draw. The normal end pause follows, then a new match (or waiting).
concommand.Add("gyb_end", function(ply)
	if not IsAllowed(ply) then return Reply(ply, "Only admins can use gyb_end.") end
	local state = GYB.Round.State
	if state ~= "PREP" and state ~= "ACTIVE" then
		return Reply(ply, "gyb_end only works during prep or the fight (now: %s).", state)
	end

	GYB.Round.Winner = nil
	GYB.Log("Match ended by %s: draw", IsValid(ply) and ply:Nick() or "(console)")
	GYB.Round.SetState("ENDED")
	Announce(AdminName(ply) .. " ended the match")
end)

-- Boss test commands ---------------------------------------------------------------------------------

-- The boss behind a HUD player number, or "me" for your own. Returns entry, or nil plus the reason.
local function FindBoss(ply, arg, cmd)
	if not arg or arg == "" then return nil, string.format("Usage: %s <player number|me> ...", cmd) end

	local slot
	if string.lower(arg) == "me" then
		if not IsValid(ply) then return nil, "\"me\" only works in game, not from the server console." end
		slot = ply:GetNW2Int("GYB_Slot", 0)
		if slot == 0 then return nil, "You have no boss in this match." end
	else
		slot = tonumber(arg)
		if not slot or slot ~= math.floor(slot) then return nil, string.format("\"%s\" isn't a player number.", arg) end
	end

	local entry = GYB.Bosses.GetBySlot(slot)
	if not entry then return nil, string.format("There is no boss %d in this match.", slot) end
	if not entry.alive or not IsValid(entry.boss) or entry.boss.GYB_Dead then
		return nil, string.format("Boss %d (%s) is already destroyed.", slot, entry.name)
	end
	return entry
end

local function DamageBoss(ply, entry, amount)
	local before, after = GYB.Bosses.TestDamage(entry.boss, amount, IsValid(ply) and ply or nil, AdminName(ply))
	Reply(ply, "Boss %d (%s): %d → %d", entry.slot, entry.name, before, after)
	GYB.Log("%s used a test command on boss %d (%s): %d → %d", AdminName(ply), entry.slot, entry.name, before, after)
end

-- gyb_bossdamage <number|me> <amount>: hurt a boss, skipping the damage limit and the owner rule.
concommand.Add("gyb_bossdamage", function(ply, cmd, args)
	if not IsAllowed(ply) then return Reply(ply, "Only admins can use gyb_bossdamage.") end
	if GYB.Round.State ~= "ACTIVE" then
		return Reply(ply, "gyb_bossdamage only works during the fight (now: %s).", GYB.Round.State)
	end

	local entry, err = FindBoss(ply, args[1], "gyb_bossdamage")
	if not entry then return Reply(ply, "%s", err) end

	local amount = tonumber(args[2])
	if not amount or amount <= 0 then
		return Reply(ply, "Give an amount above 0, e.g. gyb_bossdamage %d 300.", entry.slot)
	end
	DamageBoss(ply, entry, amount)
end)

-- gyb_killboss <number|me>: destroy a boss right away, through the normal death (chat line, win check).
concommand.Add("gyb_killboss", function(ply, cmd, args)
	if not IsAllowed(ply) then return Reply(ply, "Only admins can use gyb_killboss.") end
	if GYB.Round.State ~= "ACTIVE" then
		return Reply(ply, "gyb_killboss only works during the fight (now: %s).", GYB.Round.State)
	end

	local entry, err = FindBoss(ply, args[1], "gyb_killboss")
	if not entry then return Reply(ply, "%s", err) end
	DamageBoss(ply, entry, math.max(1, entry.boss:Health()))
end)

-- Item test commands (sprint 3 step 2b) ------------------------------------------------------------

local TIER_BY_NAME = { common = 1, rare = 2, epic = 3, legendary = 4 }

-- A player by (part of) their name, or yourself when no name is given.
local function FindPlayer(ply, name)
	if not name or name == "" then
		if IsValid(ply) then return ply end
		return nil, "Give a player name when using this from the server console."
	end
	name = string.lower(name)
	local found
	for _, p in ipairs(player.GetAll()) do
		if string.find(string.lower(p:Nick()), name, 1, true) then
			if found then return nil, string.format("More than one player matches \"%s\".", name) end
			found = p
		end
	end
	if not found then return nil, string.format("No player matches \"%s\".", name) end
	return found
end

-- gyb_giveitem <itemId | common | rare | epic | legendary> [player]: one extra item, shown with the reveal.
concommand.Add("gyb_giveitem", function(ply, cmd, args)
	if not IsAllowed(ply) then return Reply(ply, "Only admins can use gyb_giveitem.") end
	local state = GYB.Round.State
	if state ~= "PREP" and state ~= "ACTIVE" then
		return Reply(ply, "gyb_giveitem only works during prep or the fight (now: %s).", state)
	end

	local what = string.lower(args[1] or "")
	local item
	if TIER_BY_NAME[what] then
		local list = GYB.Items.OnOfTier(TIER_BY_NAME[what])
		if #list == 0 then return Reply(ply, "No %s item is switched on.", what) end
		item = list[math.random(#list)]
	else
		item = GYB.Items.Get(what)
	end
	if not item then
		return Reply(ply, "Usage: gyb_giveitem <common|rare|epic|legendary|item id> [player]. gyb_pool lists the item ids.")
	end
	if item.locked then return Reply(ply, "%s: %s.", item.id, item.locked) end

	local target, err = FindPlayer(ply, args[2])
	if not target then return Reply(ply, "%s", err) end
	if not GYB.Round.IsParticipant(target) then
		return Reply(ply, "%s isn't in this match.", target:Nick())
	end

	local index = GYB.Items.Give(target, item)
	if not index then return Reply(ply, "%s already has 255 items this match (the most the game can send).", target:Nick()) end
	Reply(ply, "Gave %s item %d: %s (%s)", target:Nick(), index, item.name, GYB.Items.Tiers[item.tier])
	GYB.Log("%s gave %s item %d: %s", AdminName(ply), target:Nick(), index, item.id)
end)

-- gyb_rollitems <n>: roll n tiers with the real chances and print how often each came up.
concommand.Add("gyb_rollitems", function(ply, cmd, args)
	if not IsAllowed(ply) then return Reply(ply, "Only admins can use gyb_rollitems.") end
	local n = math.floor(tonumber(args[1]) or 0)
	if n < 1 or n > 100000 then return Reply(ply, "Usage: gyb_rollitems <1-100000>, e.g. gyb_rollitems 100.") end

	local counts = { 0, 0, 0, 0 }
	for _ = 1, n do
		local tier = GYB.Items.RollTier()
		counts[tier] = counts[tier] + 1
	end
	local parts = {}
	for tier, name in ipairs(GYB.Items.Tiers) do
		parts[#parts + 1] = string.format("%s %d (%.1f%%)", name, counts[tier], counts[tier] / n * 100)
	end
	Reply(ply, "%d rolls: %s", n, table.concat(parts, ", "))
end)

-- Guard test commands (sprint 4 step 1) ------------------------------------------------------------

-- gyb_killguards <number|me>: kill a boss's living guards (their normal death, so the respawn wait starts).
concommand.Add("gyb_killguards", function(ply, cmd, args)
	if not IsAllowed(ply) then return Reply(ply, "Only admins can use gyb_killguards.") end
	if GYB.Round.State ~= "ACTIVE" then
		return Reply(ply, "gyb_killguards only works during the fight (now: %s).", GYB.Round.State)
	end

	local entry, err = FindBoss(ply, args[1], "gyb_killguards")
	if not entry then return Reply(ply, "%s", err) end
	local count = GYB.Guards.KillAll(entry.key)
	Reply(ply, "Boss %d (%s): %d guard(s) killed, back in %d s.", entry.slot, entry.name, count, GYB.Round.GetTime("GuardRespawnTime"))
	GYB.Log("%s killed %d guard(s) of boss %d (%s)", AdminName(ply), count, entry.slot, entry.name)
end)

-- Item pool commands (sprint 5 step 2) -------------------------------------------------------------

local POOL_PAGE = 30  -- lines per page of gyb_pool

-- gyb_pool [search] [page]: every item with kind, tier, on/off and source.
concommand.Add("gyb_pool", function(ply, cmd, args)
	if not IsAllowed(ply) then return Reply(ply, "Only admins can use gyb_pool.") end
	local words = { unpack(args) }
	local page = 1
	if #words > 0 and tonumber(words[#words]) then page = math.floor(tonumber(table.remove(words))) end
	local search = table.concat(words, " ")

	local found = GYB.Pool.Find(search)
	local pages = math.max(1, math.ceil(#found / POOL_PAGE))
	page = math.Clamp(page, 1, pages)
	for i = (page - 1) * POOL_PAGE + 1, math.min(page * POOL_PAGE, #found) do
		local item = found[i]
		local state = GYB.Items.IsOn(item) and "ON" or "OFF"
		if item.locked then state = "OFF (" .. item.locked .. ")" end
		Reply(ply, "%s | %s | %s | %s | %s | %s", item.id, item.name, item.kind, GYB.Items.Tiers[item.tier], state, item.source)
	end
	local on = 0
	for _, item in ipairs(GYB.Items.List) do
		if GYB.Items.IsOn(item) then on = on + 1 end
	end
	Reply(ply, "%d item(s) shown of %d found, page %d / %d (gyb_pool %s%s<page>). %d on of %d. %d skipped.",
		math.min(POOL_PAGE, math.max(0, #found - (page - 1) * POOL_PAGE)), #found, page, pages,
		search, search ~= "" and " " or "", on, #GYB.Items.List, #GYB.Pool.Skipped)
end)

-- gyb_pool_set <id> on|off|common|rare|epic|legendary: saved on the server, counts from the next prep.
concommand.Add("gyb_pool_set", function(ply, cmd, args)
	if not IsAllowed(ply) then return Reply(ply, "Only admins can use gyb_pool_set.") end
	local id, what = string.lower(args[1] or ""), string.lower(args[2] or "")
	local tier = TIER_BY_NAME[what]
	if id == "" or not (tier or what == "on" or what == "off") then
		return Reply(ply, "Usage: gyb_pool_set <item id> <on|off|common|rare|epic|legendary>")
	end

	local on
	if what == "on" then on = true elseif what == "off" then on = false end
	local ok, err = GYB.Pool.Set(id, on, tier)
	if not ok then return Reply(ply, "%s", err) end
	local item = GYB.Items.Get(id)
	Reply(ply, "%s: %s, %s (from the next prep)", item.id, GYB.Items.IsOn(item) and "ON" or "OFF", GYB.Items.Tiers[item.tier])
	GYB.Log("%s set item %s to %s", AdminName(ply), item.id, what)
end)

-- gyb_rebuild_items: scan the installed content again (saved choices are kept).
concommand.Add("gyb_rebuild_items", function(ply)
	if not IsAllowed(ply) then return Reply(ply, "Only admins can use gyb_rebuild_items.") end
	local found, skipped = GYB.Pool.Build()
	Reply(ply, "Item pool rebuilt: %d Workshop item(s) found, %d skipped.", found, skipped)
	for _, s in ipairs(GYB.Pool.Skipped) do
		Reply(ply, "skipped %s (%s): %s", s.class, s.addon, s.reason)
	end
end)

-- Money test command (sprint 7 step 3) -------------------------------------------------------------

-- gyb_givemoney <amount> [player]: extra money for someone in this match (yourself without a name).
concommand.Add("gyb_givemoney", function(ply, cmd, args)
	if not IsAllowed(ply) then return Reply(ply, "Only admins can use gyb_givemoney.") end
	local amount = math.floor(tonumber(args[1]) or 0)
	if amount < 1 or amount > 1000000 then return Reply(ply, "Usage: gyb_givemoney <1-1000000> [player]") end
	local target, err = FindPlayer(ply, args[2])
	if not target then return Reply(ply, "%s", err) end
	if not GYB.Money.Add(target, amount, "Admin") then return Reply(ply, "%s isn't in a match.", target:Nick()) end
	Reply(ply, "Gave %s $%d (now $%d)", target:Nick(), amount, target:GetNW2Int("GYB_Money", 0))
	GYB.Log("%s gave %s $%d", AdminName(ply), target:Nick(), amount)
end)

-- Objective test command (sprint 7 step 4b) --------------------------------------------------------

-- gyb_objective <1-3>: completes that objective of yours.
concommand.Add("gyb_objective", function(ply, cmd, args)
	if not IsAllowed(ply) then return Reply(ply, "Only admins can use gyb_objective.") end
	if not IsValid(ply) then return Reply(ply, "gyb_objective only works in game, not from the server console.") end
	local n = math.floor(tonumber(args[1]) or 0)
	if n < 1 or n > GYB.Config.ObjectiveCount then
		return Reply(ply, "Usage: gyb_objective <1-%d>", GYB.Config.ObjectiveCount)
	end
	local text = GYB.Objectives.Complete(ply, n)
	if not text then return Reply(ply, "You have no open objective %d (in a match only).", n) end
	Reply(ply, "Completed objective %d: %s", n, text)
	GYB.Log("%s completed objective %d with a test command", AdminName(ply), n)
end)

-- Building test command (sprint 7 step 5) ----------------------------------------------------------

-- gyb_destroybuildings <shop|meth|tower>: destroys your standing buildings of that kind, as if shot down (no credit).
concommand.Add("gyb_destroybuildings", function(ply, cmd, args)
	if not IsAllowed(ply) then return Reply(ply, "Only admins can use gyb_destroybuildings.") end
	if not IsValid(ply) then return Reply(ply, "gyb_destroybuildings only works in game, not from the server console.") end
	local state = GYB.Round.State
	if state ~= "PREP" and state ~= "ACTIVE" then
		return Reply(ply, "gyb_destroybuildings only works during prep or the fight (now: %s).", state)
	end
	local id = string.lower(args[1] or "")
	if not GYB.Buildings.Get(id) then return Reply(ply, "Usage: gyb_destroybuildings <shop|meth|tower>") end

	local key, mine = GYB.Round.Key(ply), {}
	for building in pairs(GYB.Buildings.Standing) do
		if building.id == id and building.key == key and not building.broken then mine[#mine + 1] = building end
	end
	for _, building in ipairs(mine) do GYB.Buildings.Destroy(building) end
	Reply(ply, "Destroyed %d of your %s building(s).", #mine, id)
	GYB.Log("%s destroyed %d own %s building(s) with a test command", AdminName(ply), #mine, id)
end)
