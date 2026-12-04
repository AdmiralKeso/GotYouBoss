-- Boss guards (sprint 4 step 1, AGENTS.md §3.2d): GuardCount HL2 rebels per boss that roam around it and defend it.
-- They like their owner, the owner's boss and the owner's NPCs; they hate every other player and NPC; they never
-- target bosses (neutral). No damage in prep (sv_items.lua's prep block covers GYB_Guard). A dead guard comes back
-- near its boss after GuardRespawnTime, while the match runs and the boss stands. Kills count for the owner
-- (sv_stats.lua credits ent.GYB_Owner).
--
-- Orders (sprint 8, given by talking: sv_guardorders.lua): "boss" (the default, and for every returned guard),
-- "follow" (the owner, anywhere; back to the boss if they die) and "area" (patrol around a chosen spot). Without a
-- boss, guards ordered to it just stay; the others carry on.
-- The Rebel guard card adds an extra guard: same behaviour, gone for good when it dies, not part of the respawns.
--
-- For the HUD: owner NW2Int "GYB_GuardsAlive" (the free ones), "GYB_GuardsExtra" (living card guards),
-- NW2Float "GYB_GuardNext" (CurTime of the next return, 0 = none).
-- Guard: NW2Bool "GYB_Guard", NW2Entity "GYB_Owner", NW2String "GYB_GuardOrder".

GYB.Guards = GYB.Guards or {}
local Guards = GYB.Guards

-- Technical, not gameplay.
local TICK = 1                 -- seconds between checks (respawns, roaming, HUD values)
local ROAM_MIN, ROAM_MAX = 3, 6  -- seconds between roam orders
local RETURN_SHARE = 1.5       -- further than this × GuardRoamRadius from the boss: run back first
local SPAWN_RINGS = { 60, 100, 140, 190 }  -- distances tried around the boss when placing a guard
local SPAWN_DIRECTIONS = 8
local SPAWN_LIFT = 16          -- spawned this far above the floor, then DropToFloor
local NPC_MINS, NPC_MAXS = Vector(-16, -16, 0), Vector(16, 16, 72)
local ROAM_TRIES = 6
local FOLLOW_RUN = 300         -- a follower further than this runs
local FOLLOW_FIGHT = 500       -- and further than this leaves a fight to catch up
-- 1048576 = not commandable (never joins a player's squad or follows anyone)
local GUARD_FLAGS = "1048576"

-- Round.Key -> { guards = { ent, ... }, extra = { ent, ... } (card guards), pending = { CurTime, ... } }
Guards.ByKey = Guards.ByKey or {}

local function Entry(key)
	local e = Guards.ByKey[key]
	if not e then
		e = { guards = {}, extra = {}, pending = {} }
		Guards.ByKey[key] = e
	end
	return e
end

local function BossOf(key)
	local boss = GYB.Bosses.List[key]
	if IsValid(boss) and not boss.GYB_Dead then return boss end
	return nil
end

local function OwnerOf(key)
	for _, ply in ipairs(player.GetAll()) do
		if GYB.Round.Key(ply) == key then return ply end
	end
	return nil
end

local function InMatch()
	local state = GYB.Round.State
	return state == "PREP" or state == "ACTIVE"
end

local function Living(list)
	local kept = {}
	for _, g in ipairs(list or {}) do
		if IsValid(g) and g:Health() > 0 then kept[#kept + 1] = g end
	end
	return kept
end

-- The free guards still alive.
local function Alive(e)
	e.guards = Living(e.guards)
	return e.guards
end

-- The card guards still alive.
local function Extra(e)
	e.extra = Living(e.extra)
	return e.extra
end

function Guards.SetOrder(guard, order, pos)
	guard.GYB_Order = order
	guard.GYB_AreaPos = order == "area" and pos or nil
	guard.GYB_NextRoam = 0
	guard:SetNW2String("GYB_GuardOrder", order)
end

-- Placing ----------------------------------------------------------------------------------------

-- Free floor near `base` (seen from it, room for a person, nobody standing there). Nil if none.
local function FreeSpot(base, ignore)
	local filter = { ignore }
	local up, chest = Vector(0, 0, 32), Vector(0, 0, 36)
	local start = math.random(0, SPAWN_DIRECTIONS - 1)
	for _, dist in ipairs(SPAWN_RINGS) do
		for i = 0, SPAWN_DIRECTIONS - 1 do
			local angle = (start + i) / SPAWN_DIRECTIONS * math.pi * 2
			local guess = base + Vector(math.cos(angle), math.sin(angle), 0) * dist
			local floor = util.TraceLine({ start = guess + up, endpos = guess - up * 2, mask = MASK_NPCSOLID, filter = filter })
			if floor.Hit and not floor.StartSolid then
				local pos = floor.HitPos
				local sight = util.TraceLine({ start = base + chest, endpos = pos + chest, mask = MASK_NPCSOLID, filter = filter })
				local room = util.TraceHull({ start = pos + Vector(0, 0, 4), endpos = pos + Vector(0, 0, 4),
					mins = NPC_MINS, maxs = NPC_MAXS, mask = MASK_NPCSOLID, filter = filter })
				if not sight.Hit and not room.Hit and not room.StartSolid then return pos end
			end
		end
	end
	return nil
end

-- One guard standing at `pos`, ordered to the boss. Nil if it can't be made.
local function MakeGuard(key, pos, yaw)
	local guard = ents.Create("npc_citizen")
	if not IsValid(guard) then return nil end
	local weapons = GYB.Config.GuardWeapons
	guard:SetKeyValue("citizentype", "3")
	guard:SetKeyValue("spawnflags", GUARD_FLAGS)
	guard:SetKeyValue("additionalequipment", weapons[math.random(#weapons)])
	guard:SetPos(pos + Vector(0, 0, SPAWN_LIFT))
	guard:SetAngles(Angle(0, yaw, 0))
	guard:Spawn()
	guard:Activate()
	guard:DropToFloor()

	guard:SetMaxHealth(GYB.Config.GuardHealth)
	guard:SetHealth(GYB.Config.GuardHealth)
	guard.GYB_Owner = key
	guard.GYB_Guard = true
	guard:SetNW2Bool("GYB_Guard", true)
	local owner = OwnerOf(key)
	if IsValid(owner) then guard:SetNW2Entity("GYB_Owner", owner) end
	Guards.SetOrder(guard, "boss")
	guard.GYB_NextRoam = CurTime() + math.Rand(ROAM_MIN, ROAM_MAX)
	GYB.Items.AddNpc(guard)  -- friend / enemy table shared with item NPCs (bosses: own = friend, others neutral)
	return guard
end

local function SpawnGuard(key, boss)
	local pos = FreeSpot(boss:GetPos(), boss)
	if not pos then
		GYB.Log("Warning: no free place for a guard next to a boss; trying again later")
		return false
	end
	local guard = MakeGuard(key, pos, math.random(0, 359))
	if not guard then return false end
	table.insert(Entry(key).guards, guard)
	return true
end

-- HUD values ---------------------------------------------------------------------------------------

local function UpdateHud(key)
	local ply = OwnerOf(key)
	if not IsValid(ply) then return end
	local e = Guards.ByKey[key]
	local alive = e and #Alive(e) or 0
	local extra = e and #Extra(e) or 0
	local nextAt = 0
	for _, t in ipairs(e and e.pending or {}) do
		if nextAt == 0 or t < nextAt then nextAt = t end
	end
	ply:SetNW2Int("GYB_GuardsAlive", alive)
	ply:SetNW2Int("GYB_GuardsExtra", extra)
	ply:SetNW2Float("GYB_GuardNext", nextAt)
end

-- Match start / end --------------------------------------------------------------------------------

local function RemoveAll()
	for _, e in pairs(Guards.ByKey) do
		for _, list in ipairs({ e.guards, e.extra }) do
			for _, g in ipairs(list) do
				if IsValid(g) then g:Remove() end
			end
		end
	end
	Guards.ByKey = {}
	for _, ply in ipairs(player.GetAll()) do
		ply:SetNW2Int("GYB_GuardsAlive", 0)
		ply:SetNW2Int("GYB_GuardsExtra", 0)
		ply:SetNW2Float("GYB_GuardNext", 0)
	end
end

hook.Add("GYB_MatchStarting", "GYB_Guards", function()
	Guards.ByKey = {}  -- the map cleanup already removed the old guards
end)

-- First prep of a match, after the bosses (GYB_MatchStarted runs before this): GuardCount guards per boss.
hook.Add("GYB_RoundStateChanged", "GYB_Guards", function(old, new)
	if new == "WAITING" then
		RemoveAll()
		return
	end
	if new ~= "PREP" or (old ~= "WAITING" and old ~= "ENDED") then return end
	for key, boss in pairs(GYB.Bosses.List) do
		if IsValid(boss) and not boss.GYB_Dead then
			local e = Entry(key)
			for _ = 1, GYB.Config.GuardCount do
				if not SpawnGuard(key, boss) then
					table.insert(e.pending, CurTime() + TICK)  -- no room right now: try again shortly
				end
			end
			UpdateHud(key)
		end
	end
end)

-- Death and respawn --------------------------------------------------------------------------------

hook.Add("OnNPCKilled", "GYB_Guards", function(npc)
	if not IsValid(npc) or not npc.GYB_Guard or npc.GYB_GuardCounted then return end
	npc.GYB_GuardCounted = true
	local e = Guards.ByKey[npc.GYB_Owner]
	if not e then return end
	if npc.GYB_CardGuard then  -- gone for good
		timer.Simple(0, function() UpdateHud(npc.GYB_Owner) end)
		return
	end
	if not BossOf(npc.GYB_Owner) or not InMatch() then return end
	table.insert(e.pending, CurTime() + GYB.Round.GetTime("GuardRespawnTime"))
	timer.Simple(0, function() UpdateHud(npc.GYB_Owner) end)
end)

-- Roaming ------------------------------------------------------------------------------------------

-- A reachable point within `radius` of `center` (on the navmesh if the map has one). Nil if none found.
local function RoamPoint(center, radius)
	for _ = 1, ROAM_TRIES do
		local angle = math.Rand(0, math.pi * 2)
		local dist = math.Rand(radius * 0.2, radius)
		local guess = center + Vector(math.cos(angle) * dist, math.sin(angle) * dist, 0)
		if navmesh.IsLoaded() then
			local area = navmesh.GetNearestNavArea(guess, false, 200, false, true)
			if area then
				local p = area:GetClosestPointOnArea(guess)
				if p and p:Distance(center) <= radius * RETURN_SHARE then return p end
			end
		else
			local floor = util.TraceLine({ start = guess + Vector(0, 0, 64), endpos = guess - Vector(0, 0, 128), mask = MASK_NPCSOLID })
			if floor.Hit and not floor.StartSolid then return floor.HitPos end
		end
	end
	return nil
end

local function Go(guard, pos, run)
	guard:SetLastPosition(pos)
	guard:SetSchedule(run and SCHED_FORCED_GO_RUN or SCHED_FORCED_GO)
end

-- Stays with its owner. The normal combat AI decides while there's an enemy and the owner is near.
local function Follow(guard, owner)
	local dist = guard:GetPos():Distance(owner:GetPos())
	if dist <= GYB.Config.GuardFollowDistance then return end
	if IsValid(guard:GetEnemy()) and dist <= FOLLOW_FIGHT then return end
	Go(guard, owner:GetPos(), dist > FOLLOW_RUN)
end

local function Roam(guard, key, boss)
	if IsValid(guard.GYB_TalkingTo) then return end  -- sv_guardorders.lua keeps it still
	local order = guard.GYB_Order or "boss"
	if order == "follow" then
		local owner = OwnerOf(key)
		if IsValid(owner) and owner:Alive() and owner:GetObserverMode() == OBS_MODE_NONE then
			return Follow(guard, owner)
		end
		Guards.SetOrder(guard, "boss")
		order = "boss"
	end

	local center = order == "area" and guard.GYB_AreaPos or (boss and boss:GetPos())
	if not center then return end  -- its boss is gone: it stays

	local now = CurTime()
	local radius = GYB.Config.GuardRoamRadius
	local far = guard:GetPos():Distance(center) > radius * RETURN_SHARE

	-- Fighting: the normal combat AI decides (unless it is far from where it belongs: then back).
	if IsValid(guard:GetEnemy()) and not far then return end
	if not far and now < (guard.GYB_NextRoam or 0) then return end

	local target = RoamPoint(center, radius)
	if not target then
		if not far then return end
		target = center
	end
	Go(guard, target, far)
	guard.GYB_NextRoam = now + math.Rand(ROAM_MIN, ROAM_MAX)
end

-- You died: your followers go back to the boss.
local function OwnerDied(ply)
	local e = Guards.ByKey[GYB.Round.Key(ply)]
	if not e then return end
	for _, list in ipairs({ Alive(e), Extra(e) }) do
		for _, g in ipairs(list) do
			if g.GYB_Order == "follow" then Guards.SetOrder(g, "boss") end
		end
	end
end
hook.Add("PlayerDeath", "GYB_GuardFollow", function(victim) OwnerDied(victim) end)
hook.Add("PlayerSilentDeath", "GYB_GuardFollow", function(victim) OwnerDied(victim) end)

-- The Rebel guard card (sv_items.lua): an extra guard where it was placed; it walks to the boss. True if made.
function Guards.AddCard(ply, pos, yaw)
	local key = GYB.Round.Key(ply)
	local guard = MakeGuard(key, pos, yaw)
	if not guard then return false end
	guard.GYB_CardGuard = true
	guard.GYB_NextRoam = 0
	table.insert(Entry(key).extra, guard)
	UpdateHud(key)
	return true
end

-- Tick: orders, respawn what's due, keep the HUD values right --------------------------------------

timer.Create("GYB_GuardTick", TICK, 0, function()
	if not InMatch() then return end
	local now = CurTime()
	for key, e in pairs(Guards.ByKey) do
		local boss = BossOf(key)
		for _, g in ipairs(Alive(e)) do Roam(g, key, boss) end
		for _, g in ipairs(Extra(e)) do Roam(g, key, boss) end

		if not boss then
			-- Boss destroyed (or gone): no more respawns; the living guards stay, fight and obey.
			e.pending = {}
		else
			local waiting = {}
			for _, t in ipairs(e.pending) do
				if t <= now and #e.guards < GYB.Config.GuardCount then
					if not SpawnGuard(key, boss) then waiting[#waiting + 1] = now + TICK end
				else
					waiting[#waiting + 1] = t
				end
			end
			e.pending = waiting
		end
		UpdateHud(key)
	end
end)

-- Test command (gyb_killguards): kill a boss's living guards. Returns how many.
function Guards.KillAll(key)
	local e = Guards.ByKey[key]
	if not e then return 0 end
	local count, all = 0, {}
	for _, list in ipairs({ Alive(e), Extra(e) }) do
		for _, g in ipairs(list) do all[#all + 1] = g end
	end
	for _, g in ipairs(all) do
		local dmg = DamageInfo()
		dmg:SetDamage(g:Health() + 1000)
		dmg:SetDamageType(DMG_GENERIC)
		dmg:SetAttacker(game.GetWorld())
		dmg:SetInflictor(game.GetWorld())
		g:TakeDamageInfo(dmg)
		count = count + 1
	end
	return count
end
