-- kv: duration - delay before the burst, damage
modifier_keeper_of_secrets_magic_burst_thinker = class({})

local CHARGE_PARTICLE = "particles/units/heroes/hero_skywrath_mage/skywrath_mage_mystic_flare_ambient.vpcf"
local BURST_PARTICLE = "particles/units/heroes/hero_obsidian_destroyer/obsidian_destroyer_sanity_eclipse_area.vpcf"

--------------------------------------------------------------------------------

function modifier_keeper_of_secrets_magic_burst_thinker:IsHidden()
	return true
end

--------------------------------------------------------------------------------

function modifier_keeper_of_secrets_magic_burst_thinker:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_keeper_of_secrets_magic_burst_thinker:OnCreated( kv )
	if IsServer() then
		self.damage = kv.damage
		self.radius = self:GetAbility():GetSpecialValueFor("radius")

		self.particle = ParticleManager:CreateParticle(CHARGE_PARTICLE, PATTACH_CUSTOMORIGIN, nil)
		ParticleManager:SetParticleControl(self.particle, 0, self:GetParent():GetAbsOrigin())
		ParticleManager:SetParticleControl(self.particle, 1, Vector(self.radius, kv.duration, 1))
	end
end

--------------------------------------------------------------------------------

function modifier_keeper_of_secrets_magic_burst_thinker:OnDestroy()
	if IsServer() then
		ParticleManager:DestroyParticle(self.particle, false)
		ParticleManager:ReleaseParticleIndex(self.particle)

		local caster = self:GetCaster()
		local ability = self:GetAbility()
		if caster and not caster:IsNull() and ability and not ability:IsNull() then
			self:Burst(caster, ability)
		end
		UTIL_Remove(self:GetParent())
	end
end

--------------------------------------------------------------------------------

function modifier_keeper_of_secrets_magic_burst_thinker:Burst( caster, ability )
	local origin = self:GetParent():GetAbsOrigin()

	local particle = ParticleManager:CreateParticle(BURST_PARTICLE, PATTACH_CUSTOMORIGIN, nil)
	ParticleManager:SetParticleControl(particle, 0, origin)
	ParticleManager:SetParticleControl(particle, 1, Vector(self.radius, 1, 1))
	ParticleManager:SetParticleControl(particle, 2, Vector(self.radius, 1, 1))
	ParticleManager:ReleaseParticleIndex(particle)
	EmitSoundOnLocationWithCaster(origin, "Hero_ObsidianDestroyer.SanityEclipse", caster)

	local enemies = FindUnitsInRadius(caster:GetTeamNumber(), origin, nil, self.radius,
		DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		DOTA_UNIT_TARGET_FLAG_NONE, FIND_ANY_ORDER, false)
	for _, enemy in pairs(enemies) do
		ApplyDamage({
			victim = enemy,
			attacker = caster,
			damage = self.damage,
			damage_type = ability:GetAbilityDamageType(),
			ability = ability,
		})
	end
end
