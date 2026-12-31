-- Slowed by the collapse in the red form
modifier_abyss_prisoner_pull_of_doom_slow = class({})

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_pull_of_doom_slow:IsDebuff()
	return true
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_pull_of_doom_slow:IsPurgable()
	return true
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_pull_of_doom_slow:OnCreated( kv )
	local ability = self:GetAbility()
	self.slow = ability:GetSpecialValueFor("move_slow_percent")
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_pull_of_doom_slow:OnRefresh( kv )
	self:OnCreated(kv)
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_pull_of_doom_slow:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
	}
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_pull_of_doom_slow:GetModifierMoveSpeedBonus_Percentage()
	return -self.slow
end
