-- On the totem itself: the aura and the lifetime
modifier_ogre_commander_war_totem = class({})

-- Length of the "die" animation of the totem model: 41 frames, 30 per second
local DEATH_ANIMATION_DURATION = 1.3

--------------------------------------------------------------------------------

function modifier_ogre_commander_war_totem:IsHidden()
	return true
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_war_totem:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_war_totem:OnCreated( kv )
	self.radius = self:GetAbility():GetSpecialValueFor("radius")

	if IsServer() then
		-- Wave of Force looks for the totems here
		local caster = self:GetCaster()
		caster.ogreCommanderTotems = caster.ogreCommanderTotems or {}
		caster.ogreCommanderTotems[self:GetParent()] = true
	end
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_war_totem:OnDestroy()
	if IsServer() then
		local totem = self:GetParent()
		local caster = self:GetCaster()
		if caster and not caster:IsNull() and caster.ogreCommanderTotems then
			caster.ogreCommanderTotems[totem] = nil
		end

		if self:GetRemainingTime() <= 0.1 and not totem:IsNull() and totem:IsAlive() then
			-- The time is over: the totem falls apart first and is removed after that
			totem:AddNewModifier(caster, self:GetAbility(), "modifier_ogre_commander_war_totem_death", {
				duration = DEATH_ANIMATION_DURATION,
			})
		else
			UTIL_Remove(totem)
		end
	end
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_war_totem:IsAura()
	return true
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_war_totem:GetModifierAura()
	return "modifier_ogre_commander_war_totem_aura"
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_war_totem:GetAuraRadius()
	return self.radius
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_war_totem:GetAuraDuration()
	return 0.2
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_war_totem:GetAuraSearchTeam()
	return DOTA_UNIT_TARGET_TEAM_FRIENDLY
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_war_totem:GetAuraSearchType()
	return DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_war_totem:GetAuraEntityReject( unit )
	return unit == self:GetParent()
end

--------------------------------------------------------------------------------

-- Nobody can attack, select or bump into the totem
function modifier_ogre_commander_war_totem:CheckState()
	return {
		[MODIFIER_STATE_INVULNERABLE] = true,
		[MODIFIER_STATE_UNSELECTABLE] = true,
		[MODIFIER_STATE_NO_HEALTH_BAR] = true,
		[MODIFIER_STATE_NOT_ON_MINIMAP] = true,
		[MODIFIER_STATE_NO_UNIT_COLLISION] = true,
	}
end
