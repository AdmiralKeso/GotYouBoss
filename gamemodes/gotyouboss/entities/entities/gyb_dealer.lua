-- The meth dealer (sprint 7 step 4): stands at a random spot, can't be hurt, buys meth with E during the fight
-- (sv_meth.lua places it and handles E). Clients find it by class.

AddCSLuaFile()

ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "GotYouBoss dealer"
ENT.Spawnable = false
ENT.AutomaticFrameAdvance = true

-- Technical: a person-sized box.
local HULL_MINS = Vector(-16, -16, 0)
local HULL_MAXS = Vector(16, 16, 72)

if CLIENT then return end

function ENT:Initialize()
	local model = GYB.Config.DealerModel
	if not util.IsValidModel(model) then model = "models/player/kleiner.mdl" end  -- base GMod always has this one
	self:SetModel(model)
	self:SetMoveType(MOVETYPE_NONE)
	self:SetSolid(SOLID_BBOX)
	self:SetCollisionBounds(HULL_MINS, HULL_MAXS)
	local idle = self:SelectWeightedSequence(ACT_IDLE)
	if idle and idle >= 0 then self:ResetSequence(idle) end
end

function ENT:Think()
	self:NextThink(CurTime())
	return true
end

function ENT:OnTakeDamage() return 0 end
