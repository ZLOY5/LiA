-- On Ogre Commander: the aura for allied heroes, the stored damage and the burst at the end
modifier_ogre_commander_battle_unity = class({})

-- The ground drawing of Bloodlust, kept until the modifier ends (the original one fades in less than a second)
local GROUND_PARTICLE = "particles/custom/ogre_commander/ogre_commander_battle_unity_ground.vpcf"

--------------------------------------------------------------------------------

function modifier_ogre_commander_battle_unity:IsHidden()
	return false
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_battle_unity:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_battle_unity:OnCreated( kv )
	self.radius = self:GetAbility():GetSpecialValueFor("radius")
	self.storedDamage = 0

	if IsServer() then
		self:UpdateShownDamage()

		local particle = ParticleManager:CreateParticle(GROUND_PARTICLE, PATTACH_ABSORIGIN_FOLLOW, self:GetParent())
		self:AddParticle(particle, false, false, -1, false, false)
	end
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_battle_unity:GetEffectName()
	return "particles/units/heroes/hero_ogre_magi/ogre_magi_bloodlust_buff.vpcf"
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_battle_unity:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_battle_unity:IsAura()
	return true
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_battle_unity:GetModifierAura()
	return "modifier_ogre_commander_battle_unity_ally"
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_battle_unity:GetAuraRadius()
	return self.radius
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_battle_unity:GetAuraDuration()
	return 0.2
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_battle_unity:GetAuraSearchTeam()
	return DOTA_UNIT_TARGET_TEAM_FRIENDLY
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_battle_unity:GetAuraSearchType()
	return DOTA_UNIT_TARGET_HERO
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_battle_unity:GetAuraEntityReject( unit )
	return unit == self:GetParent() or not unit:IsRealHero()
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_battle_unity:DeclareFunctions()
	return {
		MODIFIER_EVENT_ON_TAKEDAMAGE,
		MODIFIER_PROPERTY_TOOLTIP,
	}
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_battle_unity:OnTooltip()
	return self:GetStackCount()
end

--------------------------------------------------------------------------------

-- Damage of the burst at the end, before the resistances of enemies
function modifier_ogre_commander_battle_unity:GetBurstDamage()
	local ability = self:GetAbility()
	if not ability or ability:IsNull() then
		return 0
	end
	return ability:GetSpecialValueFor("base_damage")
		+ self.storedDamage * ability:GetSpecialValueFor("stored_damage_percent") * 0.01
end

--------------------------------------------------------------------------------

-- The stack count on the icon is the damage of the burst
function modifier_ogre_commander_battle_unity:UpdateShownDamage()
	self:SetStackCount(math.floor(self:GetBurstDamage() + 0.5))
end

--------------------------------------------------------------------------------

-- Both his own damage and the damage taken from allies are stored
function modifier_ogre_commander_battle_unity:OnTakeDamage( params )
	if IsServer() and params.unit == self:GetParent() then
		self.storedDamage = self.storedDamage + params.damage
		self:UpdateShownDamage()
	end
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_battle_unity:OnDestroy()
	if IsServer() then
		local parent = self:GetParent()
		local ability = self:GetAbility()
		if not parent:IsAlive() or parent.hidden or not ability or ability:IsNull() then
			return
		end

		local origin = parent:GetAbsOrigin()
		local radius = ability:GetSpecialValueFor("burst_radius")
		local damage = self:GetBurstDamage()

		local particle = ParticleManager:CreateParticle("particles/units/heroes/hero_centaur/centaur_warstomp.vpcf", PATTACH_CUSTOMORIGIN, nil)
		ParticleManager:SetParticleControl(particle, 0, origin)
		ParticleManager:SetParticleControl(particle, 1, Vector(radius, radius, radius))
		ParticleManager:ReleaseParticleIndex(particle)
		EmitSoundOn("Hero_Centaur.HoofStomp", parent)

		local enemies = FindUnitsInRadius(parent:GetTeamNumber(), origin, nil, radius,
			DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
			DOTA_UNIT_TARGET_FLAG_NONE, FIND_ANY_ORDER, false)
		for _, enemy in pairs(enemies) do
			ApplyDamage({
				victim = enemy,
				attacker = parent,
				damage = damage,
				damage_type = ability:GetAbilityDamageType(),
				ability = ability,
			})
		end
	end
end
