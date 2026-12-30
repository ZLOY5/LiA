-- On the totem: lifetime, magic immunity and the bonus for the number of totems.
-- The stack count is the number of totems at the moment this one was placed.
modifier_voodoo_shaman_death_totem = class({})

--------------------------------------------------------------------------------

function modifier_voodoo_shaman_death_totem:IsHidden()
	return self:GetStackCount() == 0
end

--------------------------------------------------------------------------------

function modifier_voodoo_shaman_death_totem:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_voodoo_shaman_death_totem:GetTexture()
	return "witch_doctor_death_ward"
end

--------------------------------------------------------------------------------

function modifier_voodoo_shaman_death_totem:OnCreated( kv )
	-- Both the server and the client need these values, the client shows them
	local ability = self:GetAbility()
	self.bonus_damage = ability and ability:GetSpecialValueFor("bonus_damage") or 0
	self.bonus_attack_speed = ability and ability:GetSpecialValueFor("bonus_attack_speed") or 0

	if not IsServer() then
		return
	end

	self:SetStackCount(ability:CountTotems())

	local totem = self:GetParent()
	-- Eight totems stand together in Circle of Death, so they have only a small flame
	local effect = kv.in_circle == 1 and "particles/custom/voodoo_shaman/voodoo_shaman_totem_flame.vpcf" or "particles/custom/voodoo_shaman/voodoo_shaman_totem_skull.vpcf"
	local particle = ParticleManager:CreateParticle(effect, PATTACH_POINT_FOLLOW, totem)
	ParticleManager:SetParticleControlEnt(particle, 0, totem, PATTACH_POINT_FOLLOW, "attach_attack1", totem:GetAbsOrigin(), true)
	ParticleManager:SetParticleControlEnt(particle, 2, totem, PATTACH_ABSORIGIN_FOLLOW, nil, totem:GetAbsOrigin(), true)
	self:AddParticle(particle, false, false, -1, false, false)
end

--------------------------------------------------------------------------------

function modifier_voodoo_shaman_death_totem:OnDestroy()
	if not IsServer() then
		return
	end

	local totem = self:GetParent()
	local caster = self:GetCaster()
	if caster and not caster:IsNull() and caster.voodooTotems then
		caster.voodooTotems[totem] = nil
	end

	if totem:IsNull() then
		return
	end
	if totem:IsAlive() then
		-- The time is over: this is not a kill, so nobody gets anything for it
		UTIL_Remove(totem)
	else
		-- The model has no death animation
		totem:AddNoDraw()
	end
end

--------------------------------------------------------------------------------

function modifier_voodoo_shaman_death_totem:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE,
		MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,
	}
end

--------------------------------------------------------------------------------

function modifier_voodoo_shaman_death_totem:GetModifierPreAttack_BonusDamage( params )
	return (self.bonus_damage or 0) * self:GetStackCount()
end

--------------------------------------------------------------------------------

function modifier_voodoo_shaman_death_totem:GetModifierAttackSpeedBonus_Constant( params )
	return (self.bonus_attack_speed or 0) * self:GetStackCount()
end

--------------------------------------------------------------------------------

function modifier_voodoo_shaman_death_totem:CheckState()
	return {
		[MODIFIER_STATE_MAGIC_IMMUNE] = true,
	}
end
