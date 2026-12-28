-- Movement slow from Wave of Force
modifier_ogre_commander_wave_of_force = class({})

--------------------------------------------------------------------------------

function modifier_ogre_commander_wave_of_force:IsHidden()
	return false
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_wave_of_force:IsDebuff()
	return true
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_wave_of_force:IsPurgable()
	return true
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_wave_of_force:OnCreated( kv )
	self.slow = self:GetAbility():GetSpecialValueFor("slow_percent")
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_wave_of_force:OnRefresh( kv )
	self:OnCreated(kv)
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_wave_of_force:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
	}
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_wave_of_force:GetModifierMoveSpeedBonus_Percentage()
	return -self.slow
end
