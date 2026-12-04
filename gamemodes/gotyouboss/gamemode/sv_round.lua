-- Match flow: WAITING -> PREP -> ACTIVE -> ENDED -> PREP (new match) or WAITING.
-- One prep, one fight; the match ends with the fight (or earlier, with the last boss standing).
-- Clients read the phase through the globals "GYB_State" and "GYB_StateEnd", the match end through "GYB_MatchEnd",
-- the next fight cycle (salary, dealers) through "GYB_NextCycle" (0 = none). Server hook: GYB_FightCycle.
-- Hooks: GYB_MatchStarting (first prep, before everyone respawns), GYB_MatchStarted (first prep, after),
-- GYB_RoundStateChanged(old, new) on every phase change.

GYB.Round = GYB.Round or {}
local Round = GYB.Round

-- Which config time belongs to which state.
local DURATION_KEY = {
	PREP = "PrepTime",
	ACTIVE = "FightTime",
	ENDED = "EndTime",
}

Round.State = Round.State or "WAITING"
Round.StartedAt = Round.StartedAt or 0
Round.EndAt = Round.EndAt or 0
Round.MatchStartedAt = Round.MatchStartedAt or 0
Round.MatchEnd = Round.MatchEnd or 0       -- 0 = no match running (WAITING, ENDED)
Round.NextCycle = Round.NextCycle or 0     -- CurTime of the next fight cycle, 0 = none
Round.TestMode = Round.TestMode or false
Round.Participants = Round.Participants or {}
Round.Winner = Round.Winner -- last match's winner (player), for the scoreboard
Round.WinReason = Round.WinReason -- why it ended, e.g. "last boss left"; nil = ended by an admin (gyb_end)

-- A config time, or its short version while test mode is on.
function Round.GetTime(key)
	if Round.TestMode and GYB.Config.TestMode[key] then
		return GYB.Config.TestMode[key]
	end
	return GYB.Config[key]
end

function Round.IsInRound()
	return Round.State ~= "WAITING"
end

-- Bots all share the SteamID "BOT", so they're keyed by entity. Humans by SteamID64, so a reconnect counts as the same player.
function Round.Key(ply)
	if ply:IsBot() then return ply end
	return ply:SteamID64()
end
local ParticipantKey = Round.Key

function Round.IsParticipant(ply)
	return Round.Participants[ParticipantKey(ply)] == true
end

function Round.AddParticipant(ply)
	Round.Participants[ParticipantKey(ply)] = true
end

-- Out of this match (left the server): a reconnect spectates until the next match.
function Round.RemoveParticipant(ply)
	Round.Participants[ParticipantKey(ply)] = nil
end

-- A chat line every player sees (until the feed and scoreboard exist), also logged.
function Round.Announce(text)
	PrintMessage(HUD_PRINTTALK, text)
	GYB.Log("%s", text)
end

-- Participants that are still connected.
function Round.CountParticipants()
	local count = 0
	for _, ply in ipairs(player.GetAll()) do
		if Round.IsParticipant(ply) then count = count + 1 end
	end
	return count
end

function Round.TimeLeft()
	if Round.State == "WAITING" then return 0 end
	return math.max(0, Round.EndAt - CurTime())
end

-- Time left in the whole match (0 outside a match).
function Round.MatchTimeLeft()
	if Round.MatchEnd == 0 then return 0 end
	return math.max(0, Round.MatchEnd - CurTime())
end

-- When a phase that started at `start` ends.
local function PhaseEnd(state, start)
	local key = DURATION_KEY[state]
	if not key then return 0 end
	return start + Round.GetTime(key)
end

-- When the match running now ends: the end of its fight.
local function MatchEndFrom()
	if Round.State == "ACTIVE" then return Round.EndAt end
	return Round.EndAt + Round.GetTime("FightTime")
end

-- The next cycle moment of this fight after now; 0 outside the fight, or when the fight ends first.
local function NextCycle()
	if Round.State ~= "ACTIVE" then return 0 end
	local cycle = Round.GetTime("FightCycle")
	local at = Round.StartedAt + cycle * (math.floor((CurTime() - Round.StartedAt) / cycle) + 1)
	if at >= Round.EndAt - 1 then return 0 end
	return at
end

local function SetNextCycle()
	Round.NextCycle = NextCycle()
	SetGlobalFloat("GYB_NextCycle", Round.NextCycle)
end

local function MakeSpectator(ply)
	if not IsValid(ply) then return end
	if ply:Alive() then ply:KillSilent() end
	ply:Spectate(OBS_MODE_ROAMING)
end

-- Fresh start for one player: out of spectating, respawned.
local function Respawn(ply)
	if ply:GetObserverMode() ~= OBS_MODE_NONE then ply:UnSpectate() end
	ply:Spawn()
end

function Round.SetState(state)
	local old = Round.State
	Round.State = state
	Round.StartedAt = CurTime()

	-- A prep after WAITING or the end pause starts a new match (gyb_start too).
	local newMatch = state == "PREP" and (old == "WAITING" or old == "ENDED")
	local key = DURATION_KEY[state]
	Round.EndAt = PhaseEnd(state, CurTime())
	if newMatch then
		Round.MatchStartedAt = CurTime()
		Round.MatchEnd = MatchEndFrom()
	elseif state == "WAITING" or state == "ENDED" then
		Round.MatchStartedAt = 0
		Round.MatchEnd = 0
	end
	SetNextCycle()

	if newMatch then
		-- Every match starts on a clean map (props, dropped weapons, leftovers from WAITING).
		game.CleanUpMap()
		-- Everyone on the server plays this match.
		Round.Participants = {}
		Round.Winner = nil
		Round.WinReason = nil
		for _, ply in ipairs(player.GetAll()) do Round.AddParticipant(ply) end
		-- Spots, respawn waits and saved inventories are reset here (sv_spawns, sv_restrictions),
		-- before the respawn, so everyone lands straight on their own spot with the loadout.
		hook.Run("GYB_MatchStarting")
		for _, ply in ipairs(player.GetAll()) do Respawn(ply) end
	elseif state == "WAITING" then
		-- Nobody stays stuck spectating while we wait for players.
		Round.Participants = {}
		for _, ply in ipairs(player.GetAll()) do
			if ply:GetObserverMode() ~= OBS_MODE_NONE then Respawn(ply) end
		end
	end

	SetGlobalString("GYB_State", state)
	SetGlobalFloat("GYB_StateEnd", Round.EndAt)
	SetGlobalFloat("GYB_MatchEnd", Round.MatchEnd)

	if key then
		GYB.Log("State: %s -> %s (%d s)%s%s", old, state, math.ceil(Round.EndAt - CurTime()),
			newMatch and string.format(", new match (%d s)", math.ceil(Round.MatchEnd - CurTime())) or "",
			Round.TestMode and " [test mode]" or "")
	else
		GYB.Log("State: %s -> %s", old, state)
	end
	-- After the players are back: the bosses appear (sv_bosses).
	if newMatch then hook.Run("GYB_MatchStarted") end
	hook.Run("GYB_RoundStateChanged", old, state)
end

-- Switching test mode also shortens (or lengthens) the phase and the match that are running now.
function Round.SetTestMode(on)
	Round.TestMode = on
	if DURATION_KEY[Round.State] then
		Round.EndAt = PhaseEnd(Round.State, Round.StartedAt)
		SetGlobalFloat("GYB_StateEnd", Round.EndAt)
	end
	if Round.MatchEnd ~= 0 then
		Round.MatchEnd = MatchEndFrom()
		SetGlobalFloat("GYB_MatchEnd", Round.MatchEnd)
	end
	SetNextCycle()
end

-- Only one player of this round left during PREP/ACTIVE: the round ends right away and they win.
-- Nobody left: straight back to WAITING. Returns true if the state changed.
local function CheckLastPlayer()
	if Round.State ~= "PREP" and Round.State ~= "ACTIVE" then return false end

	local left = {}
	for _, ply in ipairs(player.GetAll()) do
		if Round.IsParticipant(ply) then left[#left + 1] = ply end
	end
	if #left >= 2 then return false end

	if #left == 1 then
		Round.Winner = left[1]
		Round.WinReason = "last player left"
		Round.Announce(string.format("%s wins: last player left", left[1]:Nick()))
		Round.SetState("ENDED")
	else
		GYB.Log("No players left: round stopped")
		Round.SetState("WAITING")
	end
	return true
end

-- Winning by bosses, during prep or the fight: one boss left → its owner wins; none left → draw.
-- Returns true if the match ended.
function Round.CheckBosses()
	if Round.State ~= "PREP" and Round.State ~= "ACTIVE" then return false end

	local alive = GYB.Bosses.GetAlive()
	if #alive >= 2 then return false end

	if #alive == 1 then
		Round.Winner = alive[1].owner
		Round.WinReason = "last boss left"
		Round.Announce(string.format("%s wins: last boss left", Round.Winner:Nick()))
	else
		Round.Winner = nil
		Round.WinReason = "no bosses left"
		Round.Announce("Draw: no bosses left")
	end
	Round.SetState("ENDED")
	return true
end

-- Called by sv_bosses.lua when a boss dies. The check waits one tick, so bosses killed by the same
-- blast all count: if that leaves no boss at all, it's a draw instead of a win for whoever was hit first.
function Round.OnBossKilled(owner, attacker)
	hook.Run("GYB_BossKilled", owner, attacker)
	timer.Create("GYB_BossCheck", 0, 1, Round.CheckBosses)
end

-- The fight ran out: the highest boss health % wins; the top two less than DrawMargin % apart is a draw.
local function DecideTimeout()
	local alive = GYB.Bosses.GetAlive()
	for _, entry in ipairs(alive) do
		local max = entry.boss:GetMaxHealth()
		entry.pct = max > 0 and entry.boss:Health() / max * 100 or 0
	end
	table.sort(alive, function(a, b) return a.pct > b.pct end)

	if #alive == 0 then
		Round.Winner = nil
		Round.WinReason = "no bosses left"
		Round.Announce("Draw: no bosses left")
	elseif #alive >= 2 and alive[1].pct - alive[2].pct < GYB.Config.DrawMargin then
		Round.Winner = nil
		Round.WinReason = "equal boss health"
		Round.Announce("Draw: equal boss health")
	else
		Round.Winner = alive[1].owner
		Round.WinReason = string.format("most boss health (%d%%)", math.floor(alive[1].pct))
		Round.Announce(string.format("%s wins: most boss health (%d%%)", Round.Winner:Nick(), math.floor(alive[1].pct)))
	end
end

function Round.Tick()
	if Round.State == "WAITING" then
		if player.GetCount() >= GYB.Config.MinPlayers then Round.SetState("PREP") end
		return
	end

	if CheckLastPlayer() then return end
	if Round.NextCycle ~= 0 and CurTime() >= Round.NextCycle then
		SetNextCycle()
		GYB.Log("Fight cycle: salary and new dealer spots")
		hook.Run("GYB_FightCycle")
	end
	if CurTime() < Round.EndAt then return end

	if Round.State == "PREP" then
		Round.SetState("ACTIVE")
	elseif Round.State == "ACTIVE" then
		-- The fight ran out: the match is over.
		DecideTimeout()
		Round.SetState("ENDED")
	elseif Round.State == "ENDED" then
		if player.GetCount() >= GYB.Config.MinPlayers then
			Round.SetState("PREP")
		else
			Round.SetState("WAITING")
		end
	end
end

hook.Add("Initialize", "GYB_RoundInit", function()
	Round.SetState("WAITING")
	timer.Create("GYB_RoundTick", 0.5, 0, Round.Tick)
end)

-- Joining mid-round: spectate until the next round.
hook.Add("PlayerSpawn", "GYB_RoundSpectate", function(ply)
	if Round.IsInRound() and not Round.IsParticipant(ply) then
		-- Next tick, so Sandbox finishes its own spawn first. Check again then: if a new match started
		-- in between (joined right at end pause -> prep), they're in it now and must keep their body.
		timer.Simple(0, function()
			if IsValid(ply) and Round.IsInRound() and not Round.IsParticipant(ply) then MakeSpectator(ply) end
		end)
	end
end)

-- Spectators can't click to respawn during a round.
hook.Add("PlayerDeathThink", "GYB_RoundNoRespawn", function(ply)
	if Round.IsInRound() and not Round.IsParticipant(ply) then return false end
end)

-- PREP: every player is invincible (bosses too, once they exist).
hook.Add("EntityTakeDamage", "GYB_PrepInvincible", function(target, dmg)
	if Round.State == "PREP" and target:IsPlayer() then return true end
end)
