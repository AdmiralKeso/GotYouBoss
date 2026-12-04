-- Meth (sprint 7 step 4), server side. Entities: gyb_package, gyb_dealer. The HUD: cl_meth.lua.
--
-- A placed meth station makes a package every MethInterval (prep and fight), up to MethPackagesMax waiting.
-- E picks up a package (carry at most MethCarryMax) or cash (no limit); anyone's, so stealing works.
-- In the fight only: E on a dealer turns your meth into cash; E on your own boss turns your cash into money.
-- Dying or leaving drops what you carry. Everything is cleared when the match ends.
--
-- Contract:
--   ply NW2Int "GYB_Meth" (packages carried), NW2Int "GYB_Cash" (dollars carried)
--   global vectors "GYB_Dealer1", "GYB_Dealer2": where the dealers stand, zero without one (new spots every fight cycle)
--   server -> player  net "GYB_MethMsg": String (why something didn't happen)

GYB.Meth = GYB.Meth or {}
local Meth = GYB.Meth

util.AddNetworkString("GYB_MethMsg")

-- Technical, not gameplay.
local TICK = 1                 -- seconds between production checks
local USE_RANGE = 100          -- how far E reaches (from your eyes)
local USE_CONE = 0.9           -- looking this closely at a small package also picks it up
local DROP_HEIGHT = 30
local NPC_MINS, NPC_MAXS = Vector(-16, -16, 0), Vector(16, 16, 72)
local SPOT_TRIES = 80
local SPOT_GAPS = { 600, 300, 0 }  -- preferred distance of a dealer from boss spots and the other dealer
-- Where waiting packages sit on the station's table (local to the building).
local SLOTS = { Vector(14, -26, 41), Vector(14, -13, 41), Vector(14, 0, 41), Vector(-12, -8, 41), Vector(-12, 6, 41) }

Meth.Stations = Meth.Stations or {}  -- building -> { next = CurTime, packages = { slot -> entity } }
Meth.Dealers = Meth.Dealers or {}

local function InMatch()
	local state = GYB.Round.State
	return state == "PREP" or state == "ACTIVE"
end

local function Say(ply, text)
	net.Start("GYB_MethMsg")
	net.WriteString(text)
	net.Send(ply)
end

-- Carrying ----------------------------------------------------------------------------------------

local function Carried(ply)
	return ply.GYB_Meth or 0, ply.GYB_Cash or 0
end

local function SetCarried(ply, meth, cash)
	ply.GYB_Meth, ply.GYB_Cash = meth, cash
	ply:SetNW2Int("GYB_Meth", meth)
	ply:SetNW2Int("GYB_Cash", cash)
end

local function CreatePackage(kind, amount, pos, ang)
	local ent = ents.Create("gyb_package")
	if not IsValid(ent) then return nil end
	ent:SetContents(kind, amount)
	ent:SetPos(pos)
	ent:SetAngles(ang or Angle(0, math.random(0, 359), 0))
	ent:Spawn()
	return ent
end

local function Drop(ply)
	local meth, cash = Carried(ply)
	if meth <= 0 and cash <= 0 then return end
	SetCarried(ply, 0, 0)
	if not InMatch() then return end
	local pos = ply:GetPos() + Vector(0, 0, DROP_HEIGHT)
	if meth > 0 then CreatePackage("meth", meth, pos + Vector(8, 0, 0)) end
	if cash > 0 then CreatePackage("cash", cash, pos - Vector(8, 0, 0)) end
	GYB.Log("%s dropped %d meth and $%d", ply:Nick(), meth, cash)
end

hook.Add("PlayerDeath", "GYB_Meth", function(victim) Drop(victim) end)
hook.Add("PlayerSilentDeath", "GYB_Meth", function(victim) Drop(victim) end)
hook.Add("PlayerDisconnected", "GYB_Meth", function(ply) Drop(ply) end)

local function PickUp(ply, ent)
	if ent.GYB_Taken then return end
	local meth, cash = Carried(ply)
	local amount = ent.GYB_Amount or 0
	if ent.GYB_Kind == "cash" then
		SetCarried(ply, meth, cash + amount)
		amount = 0
	else
		local room = GYB.Config.MethCarryMax - meth
		if room <= 0 then
			return Say(ply, string.format("You can only carry %d meth packages", GYB.Config.MethCarryMax))
		end
		local take = math.min(room, amount)
		SetCarried(ply, meth + take, cash)
		amount = amount - take
	end
	ply:EmitSound("items/itempickup.wav")
	if amount > 0 then
		ent:UpdateAmount(amount)
	else
		ent.GYB_Taken = true
		ent:Remove()
	end
end

local function Sell(ply)
	if GYB.Round.State ~= "ACTIVE" then return Say(ply, "Dealers only buy during the fight") end
	local meth, cash = Carried(ply)
	if meth <= 0 then return Say(ply, "You have no meth to sell") end
	SetCarried(ply, 0, cash + meth * GYB.Config.MethPrice)
	ply:EmitSound("items/ammo_pickup.wav")
	hook.Run("GYB_MethSold", ply, meth)  -- sv_objectives.lua
	GYB.Log("%s sold %d meth for $%d cash", ply:Nick(), meth, meth * GYB.Config.MethPrice)
end

local function HandIn(ply, boss)
	local meth, cash = Carried(ply)
	if boss.GYB_OwnerKey ~= GYB.Round.Key(ply) then
		if cash > 0 then Say(ply, "That isn't your boss") end
		return
	end
	if boss.GYB_Dead then return end
	if GYB.Round.State ~= "ACTIVE" then return Say(ply, "You can only hand in cash during the fight") end
	if cash <= 0 then return Say(ply, "You have no cash to hand in") end
	if GYB.Money.Add(ply, cash, "Cash handed in") then
		SetCarried(ply, meth, 0)
		ply:EmitSound("items/suitchargeok1.wav")
	end
end

-- E -----------------------------------------------------------------------------------------------

local function IsTarget(ent)
	if not IsValid(ent) then return false end
	local class = ent:GetClass()
	return class == "gyb_package" or class == "gyb_dealer" or class == "npc_gyb_boss"
end

-- What E points at: the thing under the crosshair, else a package you're nearly looking at.
local function UseTarget(ply)
	local eye, aim = ply:EyePos(), ply:GetAimVector()
	local tr = util.TraceLine({ start = eye, endpos = eye + aim * USE_RANGE, filter = ply })
	if IsTarget(tr.Entity) then return tr.Entity end
	local best, bestDot = nil, USE_CONE
	for _, ent in ipairs(ents.FindByClass("gyb_package")) do
		local to = ent:WorldSpaceCenter() - eye
		if to:Length() <= USE_RANGE then
			local dot = aim:Dot(to:GetNormalized())
			if dot > bestDot then
				local sight = util.TraceLine({ start = eye, endpos = ent:WorldSpaceCenter(), filter = { ply, ent }, mask = MASK_SOLID_BRUSHONLY })
				if not sight.Hit then best, bestDot = ent, dot end
			end
		end
	end
	return best
end

hook.Add("KeyPress", "GYB_Meth", function(ply, key)
	if key ~= IN_USE or not InMatch() then return end
	if not ply:Alive() or ply:GetObserverMode() ~= OBS_MODE_NONE or not GYB.Round.IsParticipant(ply) then return end
	local ent = UseTarget(ply)
	if not ent then return end
	local class = ent:GetClass()
	if class == "gyb_package" then
		PickUp(ply, ent)
	elseif class == "gyb_dealer" then
		Sell(ply)
	else
		HandIn(ply, ent)
	end
end)

-- Stations ----------------------------------------------------------------------------------------

local function Interval()
	return GYB.Round.GetTime("MethInterval")
end

local function ClearStation(building)
	local station = Meth.Stations[building]
	if not station then return end
	for _, ent in pairs(station.packages) do
		if IsValid(ent) then ent:Remove() end
	end
	Meth.Stations[building] = nil
end

hook.Add("GYB_BuildingPlaced", "GYB_Meth", function(ply, building)
	if building.id ~= "meth" then return end
	Meth.Stations[building] = { next = CurTime() + Interval(), packages = {} }
end)
hook.Add("GYB_BuildingRemoved", "GYB_Meth", function(ply, building) ClearStation(building) end)
hook.Add("GYB_BuildingDestroyed", "GYB_Meth", function(building) ClearStation(building) end)

local function Produce(building, station, now)
	local waiting, free = 0, nil
	for slot = 1, #SLOTS do
		local ent = station.packages[slot]
		if IsValid(ent) and not ent.GYB_Taken then
			waiting = waiting + 1
		else
			station.packages[slot] = nil
			free = free or slot
		end
	end
	if waiting >= GYB.Config.MethPackagesMax or not free then
		station.next = now + Interval()  -- full: the next one takes a whole interval after there is room
		return
	end
	if now < station.next then return end
	station.next = now + Interval()
	local pos, ang = LocalToWorld(SLOTS[free], Angle(0, 0, 0), building.origin, building.yaw)
	local ent = CreatePackage("meth", 1, pos, ang)
	if not ent then return end
	local phys = ent:GetPhysicsObject()
	if IsValid(phys) then phys:EnableMotion(false) end
	station.packages[free] = ent
end

timer.Create("GYB_MethTick", TICK, 0, function()
	if not InMatch() then return end
	local now = CurTime()
	for building, station in pairs(Meth.Stations) do
		if building.broken then
			ClearStation(building)
		else
			Produce(building, station, now)
		end
	end
end)

-- Dealers -----------------------------------------------------------------------------------------

local function RemoveDealers()
	for _, ent in ipairs(ents.FindByClass("gyb_dealer")) do ent:Remove() end
	Meth.Dealers = {}
	for i = 1, GYB.Config.DealerCount do SetGlobalVector("GYB_Dealer" .. i, vector_origin) end
end

local function FarEnough(pos, others, gap)
	for _, other in pairs(others) do
		if pos:Distance(other) < gap then return false end
	end
	return true
end

-- A random reachable spot (the spawn candidates: navmesh, or map spawn points) with room to stand.
local function DealerSpot(taken)
	local cands = GYB.Spawns.GetCandidates()
	if #cands == 0 then return nil end
	for _, gap in ipairs(SPOT_GAPS) do
		for _ = 1, SPOT_TRIES do
			local pos = cands[math.random(#cands)]
			if FarEnough(pos, taken, math.max(gap, 64)) and FarEnough(pos, GYB.Spawns.Assigned, gap) then
				local room = util.TraceHull({ start = pos + Vector(0, 0, 4), endpos = pos + Vector(0, 0, 4),
					mins = NPC_MINS, maxs = NPC_MAXS, mask = MASK_PLAYERSOLID })
				if not room.Hit and not room.StartSolid then return pos end
			end
		end
	end
	return nil
end

local function PlaceDealers()
	RemoveDealers()
	local taken = {}
	for i = 1, GYB.Config.DealerCount do
		local pos = DealerSpot(taken)
		local ent = pos and ents.Create("gyb_dealer")
		if IsValid(ent) then
			ent:SetPos(pos)
			ent:SetAngles(Angle(0, math.random(0, 359), 0))
			ent:Spawn()
			taken[#taken + 1] = pos
			Meth.Dealers[#Meth.Dealers + 1] = ent
			SetGlobalVector("GYB_Dealer" .. i, pos)
		else
			GYB.Log("Warning: no free spot for dealer %d", i)
		end
	end
end

-- Match flow --------------------------------------------------------------------------------------

local function ResetCarried()
	for _, ply in ipairs(player.GetAll()) do SetCarried(ply, 0, 0) end
end

local function ClearAll()
	for building in pairs(Meth.Stations) do ClearStation(building) end
	for _, ent in ipairs(ents.FindByClass("gyb_package")) do ent:Remove() end
	ResetCarried()
	RemoveDealers()
end

hook.Add("GYB_MatchStarting", "GYB_Meth", function()
	Meth.Stations = {}  -- the map cleanup already removed the entities
	ResetCarried()
end)

hook.Add("GYB_RoundStateChanged", "GYB_Meth", function(old, new)
	if new == "PREP" then
		PlaceDealers()
	elseif new == "ENDED" or new == "WAITING" then
		ClearAll()
	end
end)

hook.Add("GYB_FightCycle", "GYB_Meth", PlaceDealers)  -- new spots every cycle of the fight

hook.Add("PlayerInitialSpawn", "GYB_Meth", function(ply) SetCarried(ply, 0, 0) end)
