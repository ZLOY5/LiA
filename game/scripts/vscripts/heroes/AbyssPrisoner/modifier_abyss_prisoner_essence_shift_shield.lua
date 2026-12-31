-- Absorbs damage, the stacks show how much is left
modifier_abyss_prisoner_essence_shift_shield = class({})

local SHIELD_PARTICLE = "particles/units/heroes/hero_abaddon/abaddon_aphotic_shield.vpcf"
local SHIELD_SIZE = 110

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_essence_shift_shield:IsPurgable()
	return true
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_essence_shift_shield:OnCreated( kv )
	if IsServer() then
		local parent = self:GetParent()
		self:Fill()

		local size = Vector(SHIELD_SIZE, 0, SHIELD_SIZE)
		self.particle = ParticleManager:CreateParticle(SHIELD_PARTICLE, PATTACH_ABSORIGIN_FOLLOW, parent)
		ParticleManager:SetParticleControlEnt(self.particle, 0, parent, PATTACH_POINT_FOLLOW, "attach_hitloc", parent:GetAbsOrigin(), true)
		ParticleManager:SetParticleControl(self.particle, 1, size)
		ParticleManager:SetParticleControl(self.particle, 2, size)
		ParticleManager:SetParticleControl(self.particle, 4, size)
		ParticleManager:SetParticleControl(self.particle, 5, Vector(SHIELD_SIZE, 0, 0))
	end
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_essence_shift_shield:OnRefresh( kv )
	if IsServer() then
		self:Fill()
	end
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_essence_shift_shield:Fill()
	self.left = self:GetParent():GetMaxHealth() * self:GetAbility():GetSpecialValueFor("shield_health_percent") * 0.01
	self:SetStackCount(math.ceil(self.left))
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_essence_shift_shield:OnDestroy()
	if IsServer() and self.particle then
		ParticleManager:DestroyParticle(self.particle, false)
		ParticleManager:ReleaseParticleIndex(self.particle)
	end
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_essence_shift_shield:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_TOTAL_CONSTANT_BLOCK,
	}
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_essence_shift_shield:GetModifierTotal_ConstantBlock( params )
	if not IsServer() or not self.left or params.damage <= 0 then
		return 0
	end

	local blocked = math.min(self.left, params.damage)
	self.left = self.left - blocked
	if self.left <= 0 then
		self:Destroy()
	else
		self:SetStackCount(math.ceil(self.left))
	end
	return blocked
end
