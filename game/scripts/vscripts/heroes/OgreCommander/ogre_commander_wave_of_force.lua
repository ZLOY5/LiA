ogre_commander_wave_of_force = class({})
LinkLuaModifier("modifier_ogre_commander_wave_of_force", "heroes/OgreCommander/modifier_ogre_commander_wave_of_force.lua", LUA_MODIFIER_MOTION_NONE)

local WAVE_PARTICLE = "particles/custom/ogre_commander/ogre_commander_wave.vpcf"
local HIT_PARTICLE = "particles/custom/ogre_commander/ogre_commander_wave_hit.vpcf"

--------------------------------------------------------------------------------

function ogre_commander_wave_of_force:OnSpellStart()
	local caster = self:GetCaster()

	local point = self:GetCursorPosition()
	local direction = self:GetWaveDirection(caster:GetAbsOrigin(), point, caster:GetForwardVector())

	local damage = self:GetSpecialValueFor("damage")
	self:LaunchWave(caster:GetAbsOrigin(), direction, damage)
	EmitSoundOn("Hero_Magnataur.ShockWave.Cast", caster)

	-- Every War Totem sends its own wave to the same point
	local totemDamage = damage * self:GetSpecialValueFor("totem_damage_percent") * 0.01
	for totem in pairs(caster.ogreCommanderTotems or {}) do
		if not totem:IsNull() and totem:IsAlive() then
			local origin = totem:GetAbsOrigin()
			self:LaunchWave(origin, self:GetWaveDirection(origin, point, direction), totemDamage)
			EmitSoundOn("Hero_Magnataur.ShockWave.Cast", totem)
		end
	end
end

--------------------------------------------------------------------------------

-- fallback is used when the wave starts right at the point
function ogre_commander_wave_of_force:GetWaveDirection( origin, point, fallback )
	local direction = point - origin
	direction.z = 0
	if direction:Length2D() < 1 then
		direction = Vector(fallback.x, fallback.y, 0)
	end
	return direction:Normalized()
end

--------------------------------------------------------------------------------

function ogre_commander_wave_of_force:LaunchWave( origin, direction, damage )
	local radius = self:GetSpecialValueFor("wave_radius")

	ProjectileManager:CreateLinearProjectile({
		EffectName = WAVE_PARTICLE,
		Ability = self,
		Source = self:GetCaster(),
		vSpawnOrigin = origin,
		vVelocity = direction * self:GetSpecialValueFor("wave_speed"),
		fDistance = self:GetSpecialValueFor("wave_distance"),
		fStartRadius = radius,
		fEndRadius = radius,
		iUnitTargetTeam = DOTA_UNIT_TARGET_TEAM_ENEMY,
		iUnitTargetType = DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		ExtraData = { damage = damage },
	})
end

--------------------------------------------------------------------------------

function ogre_commander_wave_of_force:OnProjectileHit_ExtraData( target, location, data )
	if not target or target:IsMagicImmune() or target:IsInvulnerable() then
		return false
	end

	local caster = self:GetCaster()

	local particle = ParticleManager:CreateParticle(HIT_PARTICLE, PATTACH_CUSTOMORIGIN, target)
	ParticleManager:SetParticleControlEnt(particle, 0, target, PATTACH_ABSORIGIN_FOLLOW, nil, target:GetAbsOrigin(), true)
	ParticleManager:SetParticleControlEnt(particle, 1, target, PATTACH_POINT_FOLLOW, "attach_hitloc", target:GetAbsOrigin(), true)
	ParticleManager:SetParticleControlEnt(particle, 2, caster, PATTACH_ABSORIGIN_FOLLOW, nil, caster:GetAbsOrigin(), true)
	ParticleManager:ReleaseParticleIndex(particle)
	EmitSoundOn("Hero_Magnataur.ShockWave.Target", target)

	target:AddNewModifier(caster, self, "modifier_ogre_commander_wave_of_force", {
		duration = self:GetSpecialValueFor("slow_duration"),
	})
	ApplyDamage({
		victim = target,
		attacker = caster,
		damage = data.damage,
		damage_type = self:GetAbilityDamageType(),
		ability = self,
	})

	return false
end
