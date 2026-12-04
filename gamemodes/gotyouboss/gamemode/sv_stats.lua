-- Match stats and the end-of-match scoreboard (sprint 3 step 5). The panel itself: cl_scoreboard.lua.
--
-- Counted per Round.Key, from the start of each match:
--   kills (players you killed, also through your turrets / rebels), deaths (every death, suicide too),
--   bossDamage (what actually landed on enemy bosses, after the 200/s limit, also from your items),
--   bossesDestroyed (the final hit on an enemy boss, also through your items),
--   deathTime (seconds into the match when YOUR boss was destroyed or you left), left (you left the match).
--
-- Contract: net "GYB_Scoreboard", broadcast once when ENDED starts (and sent to anyone joining during ENDED):
--   String title ("<name> WINS" / "DRAW"), String reason, UInt(8) count, then per row (in order):
--   UInt(8) slot, String name, Entity player (NULL if they left), Bool bossAlive, UInt(7) bossHpPct,
--   Int(16) deathTime (-1 if alive), UInt(10) kills, UInt(10) deaths, UInt(4) bossesDestroyed, UInt(16) bossDamage,
--   Bool left

GYB.Stats = GYB.Stats or {}
local Stats = GYB.Stats

util.AddNetworkString("GYB_Scoreboard")

-- Technical, not gameplay.
local JOIN_SEND_DELAY = 2      -- seconds after joining before the scoreboard is sent (client ready)

Stats.ByKey = Stats.ByKey or {}  -- Round.Key -> { kills, deaths, bossDamage, bossesDestroyed, deathTime, left }
Stats.Last = Stats.Last          -- the last scoreboard sent: { title, reason, rows }

local function Get(key)
	if key == nil then return nil end
	local s = Stats.ByKey[key]
	if not s then
		s = { kills = 0, deaths = 0, bossDamage = 0, bossesDestroyed = 0 }
		Stats.ByKey[key] = s
	end
	return s
end

local function InMatch()
	local state = GYB.Round.State
	return state == "PREP" or state == "ACTIVE"
end

-- Whose credit some damage is: a player, or the owner of the thing that did it (item turret / rebel, prop),
-- or the player who threw / fired it. Returns a Round.Key or nil.
local function CreditKey(...)
	for _, ent in ipairs({ ... }) do
		if IsValid(ent) then
			if ent:IsPlayer() then return GYB.Round.Key(ent) end
			if ent.GYB_Owner ~= nil then return ent.GYB_Owner end
			local owner = ent:GetOwner()
			if IsValid(owner) and owner:IsPlayer() then return GYB.Round.Key(owner) end
		end
	end
	return nil
end

Stats.CreditKey = CreditKey  -- sv_money.lua

local function MatchSeconds()
	return math.max(0, math.floor(CurTime() - GYB.Round.MatchStartedAt))
end

-- Counting ---------------------------------------------------------------------------------------

hook.Add("GYB_MatchStarting", "GYB_Stats", function()
	Stats.ByKey = {}
	Stats.Last = nil
end)

hook.Add("PlayerDeath", "GYB_Stats", function(victim, inflictor, attacker)
	if not InMatch() or not GYB.Round.IsParticipant(victim) then return end
	local victimKey = GYB.Round.Key(victim)
	Get(victimKey).deaths = Get(victimKey).deaths + 1
	local killer = CreditKey(attacker, inflictor)
	if killer ~= nil and killer ~= victimKey then
		local s = Get(killer)
		s.kills = s.kills + 1
	end
end)

-- sv_bosses.lua: damage that actually landed (after the limit; never the owner's own, that's blocked before).
hook.Add("GYB_BossDamaged", "GYB_Stats", function(boss, amount, attacker, inflictor)
	local key = CreditKey(attacker, inflictor)
	if key == nil or key == boss.GYB_OwnerKey then return end
	local s = Get(key)
	s.bossDamage = s.bossDamage + amount
end)

-- sv_bosses.lua: a boss was destroyed. Its owner is out at this time; the final hit counts for the killer.
hook.Add("GYB_BossDestroyed", "GYB_Stats", function(boss, attacker, inflictor)
	local owner = Get(boss.GYB_OwnerKey)
	if owner and not owner.deathTime then owner.deathTime = MatchSeconds() end

	local key = CreditKey(attacker, inflictor, boss.GYB_LastAttacker)
	if key ~= nil and key ~= boss.GYB_OwnerKey then
		local s = Get(key)
		s.bossesDestroyed = s.bossesDestroyed + 1
	end
end)

-- Leaving during the match: the row stays, marked LEFT; their boss is gone at this time.
hook.Add("PlayerDisconnected", "GYB_Stats", function(ply)
	if not InMatch() then return end
	local key = GYB.Round.Key(ply)
	local s = Stats.ByKey[key]
	if not s and ply:GetNW2Int("GYB_Slot", 0) == 0 then return end  -- not in this match
	s = Get(key)
	s.left = true
	if not s.deathTime then s.deathTime = MatchSeconds() end
end)

-- Scoreboard -------------------------------------------------------------------------------------

local function BuildRows()
	local winnerKey = IsValid(GYB.Round.Winner) and GYB.Round.Key(GYB.Round.Winner) or nil
	local rows = {}
	for slot, entry in pairs(GYB.Bosses.Roster) do
		local s = Get(entry.key) or {}
		local alive = entry.alive == true and IsValid(entry.boss) and not entry.boss.GYB_Dead
		local pct = 0
		if alive then
			local max = entry.boss:GetMaxHealth()
			pct = max > 0 and math.Clamp(math.ceil(entry.boss:Health() / max * 100), 0, 100) or 0
		end
		local left = entry.left == true or s.left == true
		rows[#rows + 1] = {
			slot = slot,
			name = entry.name or "?",
			player = (not left and IsValid(entry.owner)) and entry.owner or NULL,
			winner = winnerKey ~= nil and entry.key == winnerKey,
			alive = alive,
			pct = pct,
			deathTime = (not alive) and (s.deathTime or 0) or -1,
			kills = s.kills or 0,
			deaths = s.deaths or 0,
			bossesDestroyed = s.bossesDestroyed or 0,
			bossDamage = math.floor(s.bossDamage or 0),
			left = left,
		}
	end

	-- Winner; then living bosses by health %; then destroyed ones, the one that lasted longest first;
	-- ties by boss damage, then kills (then player number, so the order never flickers).
	table.sort(rows, function(a, b)
		if a.winner ~= b.winner then return a.winner end
		if a.alive ~= b.alive then return a.alive end
		if a.alive then
			if a.pct ~= b.pct then return a.pct > b.pct end
		elseif a.deathTime ~= b.deathTime then
			return a.deathTime > b.deathTime
		end
		if a.bossDamage ~= b.bossDamage then return a.bossDamage > b.bossDamage end
		if a.kills ~= b.kills then return a.kills > b.kills end
		return a.slot < b.slot
	end)
	return rows
end

local function Title(rows)
	if rows[1] and rows[1].winner then return rows[1].name .. " WINS" end
	return "DRAW"
end

local function Write(board)
	net.WriteString(board.title)
	net.WriteString(board.reason)
	net.WriteUInt(math.min(#board.rows, 255), 8)
	for i, row in ipairs(board.rows) do
		if i > 255 then break end
		net.WriteUInt(math.Clamp(row.slot, 0, 255), 8)
		net.WriteString(row.name)
		net.WriteEntity(row.player)
		net.WriteBool(row.alive)
		net.WriteUInt(math.Clamp(row.pct, 0, 100), 7)
		net.WriteInt(math.Clamp(row.deathTime, -1, 32767), 16)
		net.WriteUInt(math.Clamp(row.kills, 0, 1023), 10)
		net.WriteUInt(math.Clamp(row.deaths, 0, 1023), 10)
		net.WriteUInt(math.Clamp(row.bossesDestroyed, 0, 15), 4)
		net.WriteUInt(math.Clamp(row.bossDamage, 0, 65535), 16)
		net.WriteBool(row.left)
	end
end

local function Send(board, ply)
	net.Start("GYB_Scoreboard")
	Write(board)
	if IsValid(ply) then net.Send(ply) else net.Broadcast() end
end

hook.Add("GYB_RoundStateChanged", "GYB_Stats", function(old, new)
	if new ~= "ENDED" then return end
	local rows = BuildRows()
	Stats.Last = {
		title = Title(rows),
		reason = GYB.Round.WinReason or "ended by admin",  -- gyb_end sets no reason
		rows = rows,
	}
	Send(Stats.Last)
	GYB.Log("Scoreboard: %s · %s (%d rows)", Stats.Last.title, Stats.Last.reason, #rows)
end)

-- Joining during the end pause: the scoreboard too.
hook.Add("PlayerInitialSpawn", "GYB_Stats", function(ply)
	timer.Simple(JOIN_SEND_DELAY, function()
		if IsValid(ply) and GYB.Round.State == "ENDED" and Stats.Last then Send(Stats.Last, ply) end
	end)
end)
