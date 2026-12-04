-- The boss: a NextBot that never attacks. Each player protects their own.
-- It idles where it stands and only walks when its owner sends it somewhere (sh_bossorder.lua).
-- Damage and death are handled in sv_bosses.lua.
-- Networked for the HUD: "GYB_Owner" (player), "GYB_Health" and "GYB_MaxHealth" (ints).

AddCSLuaFile()

ENT.Base = "base_nextbot"
ENT.Type = "nextbot"
ENT.PrintName = "GotYouBoss boss"
ENT.Spawnable = false   -- only the gamemode spawns bosses

-- Technical: a person-sized box, so the boss blocks like a player does.
local HULL_MINS = Vector(-16, -16, 0)
local HULL_MAXS = Vector(16, 16, 72)

-- A random model from GYB.Config.BossModels that's actually installed.
local function PickModel()
	local valid = {}
	for _, mdl in ipairs(GYB.Config.BossModels) do
		if util.IsValidModel(mdl) then valid[#valid + 1] = mdl end
	end
	if #valid == 0 then return "models/player/kleiner.mdl" end -- base GMod always has this one
	return valid[math.random(#valid)]
end

function ENT:Initialize()
	if CLIENT then return end

	self:SetModel(PickModel())
	self:SetCollisionBounds(HULL_MINS, HULL_MAXS)
	self:SetSolid(SOLID_BBOX)
	self:SetCollisionGroup(COLLISION_GROUP_NPC)

	local hp = GYB.Config.BossHealth
	self:SetMaxHealth(hp)
	self:SetHealth(hp)
	self:SetNW2Int("GYB_MaxHealth", hp)
	self:SetNW2Int("GYB_Health", hp)
end

-- The owner is set by sv_bosses.lua right after spawning.
function ENT:SetBossOwner(ply)
	self:SetNW2Entity("GYB_Owner", ply)
end

function ENT:GetBossOwner()
	return self:GetNW2Entity("GYB_Owner")
end

-- Moving ---------------------------------------------------------------------------------------------
-- The owner sends it somewhere (sv_bosses.lua checks the order first); it walks there and stays.
-- A new order replaces the old one, even halfway.

-- Technical: GMod's default player walking speed, and how close counts as "arrived".
local PLAYER_WALK_SPEED = 200
local ARRIVE_DISTANCE = 20
local LOOK_AHEAD = 300

function ENT:SetMoveTarget(pos)
	self.GYB_Target = pos
	self.GYB_OrderId = (self.GYB_OrderId or 0) + 1
end

-- True while this order is still the current one.
function ENT:IsCurrentOrder(id)
	return self.GYB_OrderId == id and not self.GYB_Dead
end

-- Over the navmesh.
function ENT:WalkPath(target, id)
	local path = Path("Follow")
	path:SetMinLookAheadDistance(LOOK_AHEAD)
	path:SetGoalTolerance(ARRIVE_DISTANCE)
	path:Compute(self, target)
	if not path:IsValid() then return end

	while path:IsValid() and self:IsCurrentOrder(id) do
		path:Update(self)
		if self.loco:IsStuck() then
			self:HandleStuck()
			return
		end
		coroutine.yield()
	end
end

-- No navmesh: a straight line.
function ENT:WalkStraight(target, id)
	local arriveSqr = ARRIVE_DISTANCE * ARRIVE_DISTANCE
	while self:IsCurrentOrder(id) and self:GetPos():DistToSqr(target) > arriveSqr do
		self.loco:FaceTowards(target)
		self.loco:Approach(target, 1)
		if self.loco:IsStuck() then
			self:HandleStuck()
			return
		end
		coroutine.yield()
	end
end

-- Never attacks: idles, and walks only when its owner sends it somewhere.
function ENT:RunBehaviour()
	self:StartActivity(ACT_IDLE)
	while true do
		if self.GYB_Target then
			local target, id = self.GYB_Target, self.GYB_OrderId
			self.loco:SetDesiredSpeed(GYB.Config.BossSpeedShare * PLAYER_WALK_SPEED)
			self:StartActivity(ACT_WALK)
			if navmesh.IsLoaded() then
				self:WalkPath(target, id)
			else
				self:WalkStraight(target, id)
			end
			-- Arrived (or gave up): stand still, unless a new order came in meanwhile.
			if self.GYB_OrderId == id then
				self.GYB_Target = nil
				self:StartActivity(ACT_IDLE)
			end
		end
		coroutine.yield()
	end
end
