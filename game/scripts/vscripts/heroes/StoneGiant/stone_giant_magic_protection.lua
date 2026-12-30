stone_giant_magic_protection = class({})
LinkLuaModifier("modifier_stone_giant_magic_protection", "heroes/StoneGiant/modifier_stone_giant_magic_protection.lua", LUA_MODIFIER_MOTION_NONE)

local WAVE_PARTICLE = "particles/units/heroes/hero_tiny/tiny_avalanche_projectile.vpcf"
local HIT_PARTICLE = "particles/units/heroes/hero_tiny/tiny_craggy_hit.vpcf"

--------------------------------------------------------------------------------

function stone_giant_magic_protection:GetIntrinsicModifierName()
	return "modifier_stone_giant_magic_protection"
end

--------------------------------------------------------------------------------

-- The wave flies to the place where the enemy stands now
function stone_giant_magic_protection:LaunchWave( enemy )
	local caster = self:GetCaster()
	local origin = caster:GetAbsOrigin()
	local direction = enemy:GetAbsOrigin() - origin
	direction.z = 0
	direction = direction:Length2D() >= 1 and direction:Normalized() or caster:GetForwardVector()

	ProjectileManager:CreateLinearProjectile({
		Ability = self,
		Source = caster,
		EffectName = WAVE_PARTICLE,
		vSpawnOrigin = origin,
		vVelocity = direction * self:GetSpecialValueFor("wave_speed"),
		fDistance = self:GetSpecialValueFor("wave_distance"),
		fStartRadius = self:GetSpecialValueFor("wave_radius"),
		fEndRadius = self:GetSpecialValueFor("wave_radius"),
		iUnitTargetTeam = DOTA_UNIT_TARGET_TEAM_ENEMY,
		iUnitTargetType = DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		iUnitTargetFlags = DOTA_UNIT_TARGET_FLAG_NONE,
	})
	EmitSoundOn("Hero_Tiny.CraggyExterior", caster)
end

--------------------------------------------------------------------------------

function stone_giant_magic_protection:OnProjectileHit( target, location )
	if not target then return end

	local particle = ParticleManager:CreateParticle(HIT_PARTICLE, PATTACH_CUSTOMORIGIN, nil)
	ParticleManager:SetParticleControl(particle, 0, target:GetAbsOrigin() + Vector(0, 0, 64))
	ParticleManager:SetParticleControl(particle, 1, target:GetAbsOrigin() + Vector(0, 0, 64))
	ParticleManager:ReleaseParticleIndex(particle)

	ApplyDamage({
		victim = target,
		attacker = self:GetCaster(),
		damage = self:GetSpecialValueFor("damage"),
		damage_type = self:GetAbilityDamageType(),
		ability = self,
	})
	return false
end
