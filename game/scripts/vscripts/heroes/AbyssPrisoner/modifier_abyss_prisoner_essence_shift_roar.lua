-- Frightened by the roar: deals less damage
modifier_abyss_prisoner_essence_shift_roar = class({})

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_essence_shift_roar:IsDebuff()
	return true
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_essence_shift_roar:IsPurgable()
	return true
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_essence_shift_roar:OnCreated( kv )
	local ability = self:GetAbility()
	self.reduction = ability:GetSpecialValueFor("damage_reduction")
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_essence_shift_roar:OnRefresh( kv )
	self:OnCreated(kv)
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_essence_shift_roar:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_TOTALDAMAGEOUTGOING_PERCENTAGE,
	}
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_essence_shift_roar:GetModifierTotalDamageOutgoing_Percentage()
	return -self.reduction
end
