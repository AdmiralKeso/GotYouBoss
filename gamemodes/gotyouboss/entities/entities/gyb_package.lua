-- A meth package or a bundle of cash lying around (sprint 7 step 4). Picked up with E (sv_meth.lua).
-- Networked: NW2String "GYB_Kind" ("meth" | "cash"), NW2Int "GYB_Amount" (packages, or dollars).

AddCSLuaFile()

ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "GotYouBoss package"
ENT.Spawnable = false

if CLIENT then return end

local MODELS = {
	meth = "models/props_lab/box01a.mdl",
	cash = "models/props_c17/suitcase001a.mdl",
}

-- Call before Spawn.
function ENT:SetContents(kind, amount)
	self.GYB_Kind = kind
	self.GYB_Amount = amount
end

function ENT:UpdateAmount(amount)
	self.GYB_Amount = amount
	self:SetNW2Int("GYB_Amount", amount)
end

function ENT:Initialize()
	self:SetModel(MODELS[self.GYB_Kind] or MODELS.meth)
	self:PhysicsInit(SOLID_VPHYSICS)
	self:SetMoveType(MOVETYPE_VPHYSICS)
	self:SetSolid(SOLID_VPHYSICS)
	self:SetCollisionGroup(COLLISION_GROUP_WEAPON)  -- never blocks anyone
	self:SetNW2String("GYB_Kind", self.GYB_Kind or "meth")
	self:SetNW2Int("GYB_Amount", self.GYB_Amount or 1)
	local phys = self:GetPhysicsObject()
	if IsValid(phys) then phys:Wake() end
end

-- Nothing hurts or breaks it.
function ENT:OnTakeDamage() return 0 end
