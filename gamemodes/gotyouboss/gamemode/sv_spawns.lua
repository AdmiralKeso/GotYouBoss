-- Spawn spots: every player gets their own random spot, spread relative to the map size.
-- You respawn at your own spot after a wait that grows with every death (resets each round).

GYB.Spawns = GYB.Spawns or {}
local Spawns = GYB.Spawns

util.AddNetworkString("GYB_Spots")

-- "or": a Lua auto-refresh keeps everyone's spot and death count mid-round.
-- Spawns.Candidates: possible spots (Vectors), worked out once per map; nil until then.
Spawns.Source = Spawns.Source or ""             -- "navmesh" or "map spawn points"
Spawns.MapSize = Spawns.MapSize or 0            -- walkable size of the map (units, across)
Spawns.Center = Spawns.Center or Vector(0, 0, 0)
Spawns.Assigned = Spawns.Assigned or {}         -- Round.Key(ply) -> Vector: the spot, where the boss stands
Spawns.PlayerPos = Spawns.PlayerPos or {}       -- Round.Key(ply) -> Vector: where the player spawns, beside the spot
Spawns.Deaths = Spawns.Deaths or {}             -- Round.Key(ply) -> deaths this round
Spawns.ClosestPair = Spawns.ClosestPair or 0

local SPAWN_POINT_CLASSES = {
	"info_player_start", "info_player_deathmatch", "info_player_combine", "info_player_rebel",
	"info_player_terrorist", "info_player_counterterrorist", "gmod_player_start",
}

-- Technical constants for placing a player next to a shared spot (not gameplay tunables).
local OFFSET_RINGS = 3        -- rings of tries around the spot, each one player-width further out
local OFFSET_DIRECTIONS = 8   -- tries per ring
local OFFSET_STEP_UP = 32     -- how far above/below the guess we look for floor (stairs, slopes)
local CHEST_HEIGHT = 36       -- line-of-sight check height, so an offset never ends up behind a wall

-- Dry, on the ground, and enough free space around it. `filter`: entities to ignore (e.g. players standing there).
local function IsSafe(pos, filter)
	if bit.band(util.PointContents(pos + Vector(0, 0, 8)), CONTENTS_WATER) ~= 0 then return false end

	local c = GYB.Config.SpawnClearance
	local room = util.TraceHull({
		start = pos + Vector(0, 0, 6), endpos = pos + Vector(0, 0, 8),
		mins = Vector(-c, -c, 0), maxs = Vector(c, c, 80), mask = MASK_PLAYERSOLID, filter = filter,
	})
	if room.Hit or room.StartSolid then return false end

	local ground = util.TraceLine({ start = pos + Vector(0, 0, 10), endpos = pos - Vector(0, 0, 40), mask = MASK_PLAYERSOLID, filter = filter })
	return ground.Hit
end

-- The biggest group of nav areas you can walk between (by floor surface).
-- Drops islands like rooftops, closed rooms and stray areas outside the playable space.
-- Connections are treated as two-way, so one-way drops don't split a region.
-- Returns the areas of that region and how many regions the map has.
local function LargestRegion(areas)
	local byId, links = {}, {}
	for _, area in ipairs(areas) do
		local id = area:GetID()
		byId[id] = area
		links[id] = {}
	end
	for _, area in ipairs(areas) do
		local id = area:GetID()
		for _, other in ipairs(area:GetAdjacentAreas()) do
			local otherId = other:GetID()
			if links[otherId] then
				links[id][otherId] = true
				links[otherId][id] = true
			end
		end
	end

	local seen, best, bestSize, regions = {}, {}, -1, 0
	for _, area in ipairs(areas) do
		local startId = area:GetID()
		if not seen[startId] then
			regions = regions + 1
			seen[startId] = true
			local queue, head, region, size = { startId }, 1, {}, 0
			while head <= #queue do
				local id = queue[head]
				head = head + 1
				local a = byId[id]
				region[#region + 1] = a
				size = size + a:GetSizeX() * a:GetSizeY()
				for otherId in pairs(links[id]) do
					if not seen[otherId] then
						seen[otherId] = true
						queue[#queue + 1] = otherId
					end
				end
			end
			if size > bestSize then best, bestSize = region, size end
		end
	end
	return best, regions
end

local function FromNavmesh()
	local list = {}
	if not navmesh.IsLoaded() then navmesh.Load() end
	if not navmesh.IsLoaded() then return list end

	local all = navmesh.GetAllNavAreas()
	local region, regions = LargestRegion(all)
	for _, area in ipairs(region) do
		if not area:IsUnderwater() then
			local pos = area:GetCenter()
			if IsSafe(pos) then list[#list + 1] = pos end
		end
	end
	GYB.Log("Navmesh: %d areas in %d regions, using the largest (%d areas, %d safe spots)", #all, regions, #region, #list)
	return list
end

local function FromSpawnPoints(checkSafe)
	local list = {}
	for _, class in ipairs(SPAWN_POINT_CLASSES) do
		for _, ent in ipairs(ents.FindByClass(class)) do
			local pos = ent:GetPos()
			if not checkSafe or IsSafe(pos) then list[#list + 1] = pos end
		end
	end
	return list
end

-- Works out the possible spots and the map size once per map.
function Spawns.GetCandidates()
	if Spawns.Candidates then return Spawns.Candidates end

	local list, source = FromNavmesh(), "navmesh"
	if #list < GYB.Config.MaxPlayers then
		list, source = FromSpawnPoints(true), "map spawn points"
		if #list == 0 then list = FromSpawnPoints(false) end
	end

	-- Map size = the diagonal (seen from above) of the area the spots cover. Skybox and walls don't count.
	local mins, maxs = Vector(math.huge, math.huge, 0), Vector(-math.huge, -math.huge, 0)
	for _, p in ipairs(list) do
		mins.x, mins.y = math.min(mins.x, p.x), math.min(mins.y, p.y)
		maxs.x, maxs.y = math.max(maxs.x, p.x), math.max(maxs.y, p.y)
	end
	Spawns.MapSize = #list > 1 and math.sqrt((maxs.x - mins.x) ^ 2 + (maxs.y - mins.y) ^ 2) or 0
	Spawns.Center = #list > 0 and Vector((mins.x + maxs.x) / 2, (mins.y + maxs.y) / 2, list[1].z) or Vector(0, 0, 0)

	Spawns.Candidates, Spawns.Source = list, source
	GYB.Log("Spots: %d possible spots from the %s, map size %d units", #list, source, Spawns.MapSize)
	return list
end

function Spawns.Target()
	return Spawns.MapSize * GYB.Config.SpawnDistanceShare
end

-- Squared distance to the nearest already-chosen spot.
local function NearestSqr(pos, chosen)
	local best = math.huge
	for _, p in ipairs(chosen) do
		local d = pos:DistToSqr(p)
		if d < best then best = d end
	end
	return best
end

-- Big maps have thousands of spots; a random sample is plenty and keeps round start fast.
local function Sample(list, max)
	if #list <= max then return list end
	local out = {}
	for i = 1, max do out[i] = list[math.random(#list)] end
	return out
end

-- Fully random, but every spot at least `target` from the others. Returns nil if it doesn't fit.
local function PickRandomFar(cands, n, target)
	local targetSqr = target * target
	local chosen = { cands[math.random(#cands)] }
	while #chosen < n do
		local ok = {}
		for _, c in ipairs(cands) do
			if NearestSqr(c, chosen) >= targetSqr then ok[#ok + 1] = c end
		end
		if #ok == 0 then return nil end
		chosen[#chosen + 1] = ok[math.random(#ok)]
	end
	return chosen
end

-- Fallback: each next spot is a random one of the N farthest from the spots already chosen.
local function PickFarthest(cands, n)
	local chosen = { cands[math.random(#cands)] }
	while #chosen < n do
		local scored = {}
		for _, c in ipairs(cands) do scored[#scored + 1] = { pos = c, d = NearestSqr(c, chosen) } end
		table.sort(scored, function(a, b) return a.d > b.d end)
		chosen[#chosen + 1] = scored[math.random(math.min(#scored, GYB.Config.SpawnPickFromBest))].pos
	end
	return chosen
end

local function ClosestPair(spots)
	local best = math.huge
	for i = 1, #spots do
		for j = i + 1, #spots do best = math.min(best, spots[i]:Distance(spots[j])) end
	end
	return best == math.huge and 0 or best
end

function Spawns.Pick(n)
	local cands = Spawns.GetCandidates()
	if #cands == 0 then return {} end
	n = math.min(n, #cands)

	local sample = Sample(cands, 2000)
	local spots
	for _ = 1, 5 do
		spots = PickRandomFar(sample, n, Spawns.Target())
		if spots then break end
	end
	if not spots then spots = PickFarthest(sample, n) end

	Spawns.ClosestPair = ClosestPair(spots)
	if n > 1 and Spawns.ClosestPair < Spawns.Target() then
		GYB.Log("Warning: closest spots are %d units apart, target is %d (1/3 of the map): too many players for this map",
			Spawns.ClosestPair, Spawns.Target())
	else
		GYB.Log("Spots handed out: %d players, closest pair %d units, target %d", n, Spawns.ClosestPair, Spawns.Target())
	end
	return spots
end

local function FaceCenter(ply, spot)
	local dir = Spawns.Center - spot
	dir.z = 0
	if dir:LengthSqr() > 1 then ply:SetEyeAngles(dir:Angle()) end
end

-- Two players closer than this would spawn inside each other: one player-width with clearance on both sides.
local function MinGap()
	return GYB.Config.SpawnClearance * 2
end

local function IsTaken(pos, taken)
	local gapSqr = MinGap() ^ 2
	for _, p in ipairs(taken) do
		if pos:DistToSqr(p) < gapSqr then return true end
	end
	return false
end

-- A free, safe place next to `base` that you can see from it (so never behind a wall). Nil if none.
-- `rings`: how many rings to try (default OFFSET_RINGS). `ignore`: an extra entity the traces skip (e.g. the boss at `base`).
local function FreeNear(base, taken, rings, ignore)
	local filter = player.GetAll()
	if IsValid(ignore) then filter[#filter + 1] = ignore end
	local up, chest = Vector(0, 0, OFFSET_STEP_UP), Vector(0, 0, CHEST_HEIGHT)
	for ring = 1, rings or OFFSET_RINGS do
		for i = 0, OFFSET_DIRECTIONS - 1 do
			local angle = i / OFFSET_DIRECTIONS * math.pi * 2
			local guess = base + Vector(math.cos(angle), math.sin(angle), 0) * MinGap() * ring
			local floor = util.TraceLine({ start = guess + up, endpos = guess - up * 2, mask = MASK_PLAYERSOLID, filter = filter })
			if floor.Hit and not floor.StartSolid then
				local pos = floor.HitPos
				local sight = util.TraceLine({ start = base + chest, endpos = pos + chest, mask = MASK_PLAYERSOLID, filter = filter })
				if not sight.Hit and not IsTaken(pos, taken) and IsSafe(pos, filter) then return pos end
			end
		end
	end
	return nil
end

-- Gives every player in this match their own spot. Called at the start of each match (and by gyb_reroll).
-- More players than spots: extra players go to a free place next to a spot, never on top of someone.
function Spawns.AssignAll()
	Spawns.Assigned = {}
	Spawns.PlayerPos = {}
	local players = {}
	for _, ply in ipairs(player.GetAll()) do
		if GYB.Round.IsParticipant(ply) then players[#players + 1] = ply end
	end
	if #players == 0 then return end

	local spots = Spawns.Pick(#players)
	if #spots == 0 then
		GYB.Log("No usable spots on this map: using its normal spawns")
		return
	end

	local taken, shared = {}, 0
	for i, ply in ipairs(players) do
		local spot = spots[((i - 1) % #spots) + 1]
		if IsTaken(spot, taken) then
			shared = shared + 1
			local free = FreeNear(spot, taken)
			if free then
				spot = free
			else
				GYB.Log("Warning: no free place next to a shared spot for %s: they may spawn inside another player", ply:Nick())
			end
		end
		taken[#taken + 1] = spot
		Spawns.Assigned[GYB.Round.Key(ply)] = spot
	end
	if shared > 0 then
		GYB.Log("Warning: only %d separate spots for %d players on this map: %d player(s) share a spot (placed next to it)",
			#players - shared, #players, shared)
	end

	-- The spot is where the boss stands; the player spawns on a free place right beside it.
	-- `taken` already holds every boss spot, so nobody spawns inside any boss or another player.
	Spawns.PlayerPos = {}
	for _, ply in ipairs(players) do
		local key = GYB.Round.Key(ply)
		local spot = Spawns.Assigned[key]
		local pos = FreeNear(spot, taken)
		if not pos then
			GYB.Log("Warning: no free place beside the boss spot of %s: they spawn on the spot itself", ply:Nick())
			pos = spot
		end
		taken[#taken + 1] = pos
		Spawns.PlayerPos[key] = pos
	end

	Spawns.SendToWatchers()
	hook.Run("GYB_SpotsAssigned")
end

function Spawns.ResetDeaths()
	Spawns.Deaths = {}
end

-- Match start (first prep only, before everyone respawns): spots first, so everyone lands on their own.
-- Later preps keep the spots and the death counts.
hook.Add("GYB_MatchStarting", "GYB_Spawns", function()
	Spawns.AssignAll()
	Spawns.ResetDeaths()
end)

-- The player's spot: where their boss stands.
function Spawns.GetSpot(ply)
	return Spawns.Assigned[GYB.Round.Key(ply)]
end

-- Where the player spawns: beside their spot (falls back to the spot itself).
function Spawns.GetPlayerPos(ply)
	local key = GYB.Round.Key(ply)
	return Spawns.PlayerPos[key] or Spawns.Assigned[key]
end

-- gyb_reroll: new spots, everyone alive is moved beside theirs right away (bosses move along, see sv_bosses.lua).
function Spawns.Reroll()
	Spawns.AssignAll()
	for _, ply in ipairs(player.GetAll()) do
		local pos = Spawns.GetPlayerPos(ply)
		if pos and ply:Alive() then
			ply:SetPos(pos)
			ply:SetVelocity(-ply:GetVelocity())
			FaceCenter(ply, pos)
		end
	end
end

-- Marker data for gyb_showspots.
function Spawns.SendTo(ply)
	net.Start("GYB_Spots")
	net.WriteBool(ply.GYB_ShowSpots == true)
	if ply.GYB_ShowSpots then
		local list = {}
		for _, p in ipairs(player.GetAll()) do
			local spot = Spawns.GetSpot(p)
			if spot then list[#list + 1] = { pos = spot, name = p:Nick() } end
		end
		net.WriteFloat(Spawns.MapSize)
		net.WriteFloat(Spawns.Target())
		net.WriteString(Spawns.Source)
		net.WriteUInt(#list, 8)
		for _, s in ipairs(list) do
			local nearest = math.huge
			for _, o in ipairs(list) do
				if o ~= s then nearest = math.min(nearest, s.pos:Distance(o.pos)) end
			end
			net.WriteVector(s.pos)
			net.WriteString(s.name)
			net.WriteFloat(nearest == math.huge and 0 or nearest)
		end
	end
	net.Send(ply)
end

function Spawns.SendToWatchers()
	for _, ply in ipairs(player.GetAll()) do
		if ply.GYB_ShowSpots then Spawns.SendTo(ply) end
	end
end

-- A free place within RespawnNearBoss of where the boss stands now, away from the boss and other players.
local function NearBoss(ply, boss)
	local bossPos = boss:GetPos()
	local taken = { bossPos }
	for _, other in ipairs(player.GetAll()) do
		if other ~= ply and other:Alive() then taken[#taken + 1] = other:GetPos() end
	end
	local rings = math.max(1, math.floor(GYB.Config.RespawnNearBoss / MinGap()))
	return FreeNear(bossPos, taken, rings, boss)
end

-- Spawning: beside your boss's spot at the start of a match (the boss doesn't exist yet then),
-- after that near where your boss stands now. Falls back to the spot.
hook.Add("PlayerSpawn", "GYB_SpawnAtSpot", function(ply)
	ply:SetNW2Float("GYB_RespawnAt", 0)
	if not GYB.Round.IsInRound() then return end

	local boss = GYB.Bosses.Get(ply)
	local pos = boss and NearBoss(ply, boss) or Spawns.GetPlayerPos(ply)
	if not pos then return end
	ply:SetPos(pos)
	FaceCenter(ply, pos)
end)

-- Growing respawn wait: 5 s, 7 s, 9 s ... max 20 s.
-- Deaths in PREP don't count (nobody can hurt you then, only `kill` or the map) and get the base wait.
local function StartRespawnWait(ply)
	if not IsValid(ply) then return end
	if not GYB.Round.IsInRound() or not GYB.Round.IsParticipant(ply) then return end
	if GYB.Bosses.IsDestroyed(ply) then
		GYB.Log("%s died after losing their boss: spectating until the next match", ply:Nick())
		return
	end

	local cfg = GYB.Config
	local wait
	if GYB.Round.State == "PREP" then
		wait = cfg.RespawnBase
		GYB.Log("%s died during prep (not counted): respawn in %d s", ply:Nick(), wait)
	else
		local key = GYB.Round.Key(ply)
		local deaths = (Spawns.Deaths[key] or 0) + 1
		Spawns.Deaths[key] = deaths
		wait = math.min(cfg.RespawnBase + cfg.RespawnStep * (deaths - 1), cfg.RespawnMax)
		GYB.Log("%s died (%d this round): respawn in %d s", ply:Nick(), deaths, wait)
	end
	ply:SetNW2Float("GYB_RespawnAt", CurTime() + wait)
end

hook.Add("PlayerDeath", "GYB_RespawnWait", StartRespawnWait)
-- KillSilent skips PlayerDeath; without this the wait would stay 0 and you'd respawn instantly.
hook.Add("PlayerSilentDeath", "GYB_RespawnWaitSilent", StartRespawnWait)

-- Respawn automatically when the wait is over. No clicking to respawn early.
-- Boss destroyed: no more respawns, you spectate until the next match (Round.SetState unspectates everyone at prep).
hook.Add("PlayerDeathThink", "GYB_RespawnAuto", function(ply)
	if not GYB.Round.IsInRound() or not GYB.Round.IsParticipant(ply) then return end
	if GYB.Bosses.IsDestroyed(ply) then
		if ply:GetObserverMode() == OBS_MODE_NONE then ply:Spectate(OBS_MODE_ROAMING) end
		return false
	end
	if CurTime() >= ply:GetNW2Float("GYB_RespawnAt", 0) then
		-- A participant left in spectate mode would otherwise respawn without a body.
		if ply:GetObserverMode() ~= OBS_MODE_NONE then ply:UnSpectate() end
		ply:Spawn()
	end
	return false
end)
