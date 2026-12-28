-- On the totem after its time is over: plays the death animation without a real death,
-- so it leaves no corpse and triggers no effects of killed units
modifier_ogre_commander_war_totem_death = class({})

--------------------------------------------------------------------------------

function modifier_ogre_commander_war_totem_death:IsHidden()
	return true
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_war_totem_death:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_war_totem_death:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_OVERRIDE_ANIMATION,
	}
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_war_totem_death:GetOverrideAnimation()
	return ACT_DOTA_DIE
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_war_totem_death:CheckState()
	return {
		[MODIFIER_STATE_INVULNERABLE] = true,
		[MODIFIER_STATE_UNSELECTABLE] = true,
		[MODIFIER_STATE_NO_HEALTH_BAR] = true,
		[MODIFIER_STATE_NOT_ON_MINIMAP] = true,
		[MODIFIER_STATE_NO_UNIT_COLLISION] = true,
	}
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_war_totem_death:OnDestroy()
	if IsServer() then
		UTIL_Remove(self:GetParent())
	end
end
