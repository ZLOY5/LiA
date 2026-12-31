-- Strength, size and a pulling pulse. Gifts of both forms: see modifier_abyss_prisoner_abyss_essence.
modifier_abyss_prisoner_avatar_of_chaos = class({})

-- Both forms are active, so the pulses are blue and red in turn. Twins of Marci's Unleash pulse, as at the end of Pull of Doom
local BLUE_PULSE_PARTICLE = "particles/custom/abyss_prisoner/pulseblue/pull_finish.vpcf"
local RED_PULSE_PARTICLE = "particles/custom/abyss_prisoner/pulse_red/pull_finish.vpcf"
local PULL_TIME = 0.1
-- Those who already stand near the hero are not moved
local PULL_MIN_DISTANCE = 150

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_avatar_of_chaos:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_avatar_of_chaos:OnCreated( kv )
	local ability = self:GetAbility()
	self.strength = ability:GetSpecialValueFor("bonus_strength")
	self.scale = ability:GetSpecialValueFor("model_scale")
	if IsServer() then
		self.radius = ability:GetSpecialValueFor("pulse_radius")
		self:GetParent():CalculateStatBonus(true)
		self:StartIntervalThink(ability:GetSpecialValueFor("pulse_interval"))
	end
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_avatar_of_chaos:OnDestroy()
	if IsServer() then
		self:GetParent():CalculateStatBonus(true)
	end
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_avatar_of_chaos:OnIntervalThink()
	if not IsServer() then
		return
	end

	local parent = self:GetParent()
	local ability = self:GetAbility()
	local origin = parent:GetAbsOrigin()
	local particle = ParticleManager:CreateParticle(self.isRedPulse and RED_PULSE_PARTICLE or BLUE_PULSE_PARTICLE, PATTACH_CUSTOMORIGIN, nil)
	ParticleManager:SetParticleControl(particle, 0, origin)
	ParticleManager:SetParticleControl(particle, 1, Vector(self.radius, self.radius, self.radius))
	ParticleManager:ReleaseParticleIndex(particle)
	self.isRedPulse = not self.isRedPulse
	EmitSoundOn("Hero_Marci.Unleash.Pulse", parent)

	local damage = ability:GetSpecialValueFor("pulse_damage") + parent:GetStrength() * ability:GetSpecialValueFor("pulse_strength_damage")
	local enemies = FindUnitsInRadius(parent:GetTeamNumber(), origin, nil, self.radius,
		DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES, FIND_ANY_ORDER, false)
	for _, enemy in pairs(enemies) do
		ApplyDamage({
			victim = enemy,
			attacker = parent,
			damage = damage,
			damage_type = ability:GetAbilityDamageType(),
			ability = ability,
		})
		if not enemy:IsNull() and enemy:IsAlive() then
			self:Pull(enemy, origin)
		end
	end
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_avatar_of_chaos:Pull( enemy, origin )
	local way = origin - enemy:GetAbsOrigin()
	way.z = 0
	if way:Length2D() < PULL_MIN_DISTANCE or not enemy:HasMovementCapability() or enemy.destructable
	or enemy:IsMegaboss() or enemy:HasModifier("modifier_ragnor_push") then
		return
	end
	way = way:Normalized()
	enemy:AddNewModifier(self:GetParent(), self:GetAbility(), "modifier_ragnor_push",
		{ duration = PULL_TIME, distance = self:GetAbility():GetSpecialValueFor("pulse_pull"), x = way.x, y = way.y })
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_avatar_of_chaos:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_STATS_STRENGTH_BONUS,
		MODIFIER_PROPERTY_MODEL_SCALE,
	}
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_avatar_of_chaos:GetModifierBonusStats_Strength( params )
	return self.strength
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_avatar_of_chaos:GetModifierModelScale( params )
	return self.scale
end
