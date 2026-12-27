ragnor_giant_leap = class({})
LinkLuaModifier("modifier_ragnor_giant_leap", "heroes/Ragnor/modifier_ragnor_giant_leap.lua", LUA_MODIFIER_MOTION_VERTICAL)
LinkLuaModifier("modifier_ragnor_giant_leap_toss", "heroes/Ragnor/modifier_ragnor_giant_leap_toss.lua", LUA_MODIFIER_MOTION_VERTICAL)
LinkLuaModifier("modifier_ragnor_push", "heroes/Ragnor/modifier_ragnor_push.lua", LUA_MODIFIER_MOTION_NONE)

-- The ground hit in the pound_long animation is at frame 55, at 30 frames per second
local ANIMATION_IMPACT_TIME = 55 / 30

--------------------------------------------------------------------------------

function ragnor_giant_leap:GetCastRange()
	return self:GetSpecialValueFor("radius")
end

--------------------------------------------------------------------------------

function ragnor_giant_leap:FindEnemies( radius )
	local caster = self:GetCaster()
	return FindUnitsInRadius(caster:GetTeamNumber(), caster:GetAbsOrigin(), nil, radius,
		DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		DOTA_UNIT_TARGET_FLAG_NONE, FIND_ANY_ORDER, false)
end

--------------------------------------------------------------------------------

function ragnor_giant_leap:OnSpellStart()
	local caster = self:GetCaster()
	local airTime = self:GetSpecialValueFor("air_time")

	-- Adjust the animation speed so that the hit matches the landing
	caster:StartGestureWithPlaybackRate(ACT_DOTA_CAST_ABILITY_3, ANIMATION_IMPACT_TIME / airTime)
	caster:AddNewModifier(caster, self, "modifier_ragnor_giant_leap", nil)
	EmitSoundOn("Hero_Tusk.IceShards.Cast", caster)

	-- Enemies marked by Sacrifice fly up together with Ice Giant wherever they stand
	for _, enemy in pairs(self:FindEnemies(FIND_UNITS_EVERYWHERE)) do
		if enemy:FindModifierByNameAndCaster("modifier_ragnor_sacrifice", caster) and enemy:HasMovementCapability() then
			enemy:AddNewModifier(caster, self, "modifier_ragnor_giant_leap_toss", nil)
		end
	end
end

--------------------------------------------------------------------------------

function ragnor_giant_leap:OnLanded()
	local caster = self:GetCaster()
	local origin = caster:GetAbsOrigin()

	local damage = self:GetSpecialValueFor("land_damage")
		+ caster:GetAverageTrueAttackDamage(nil) * self:GetSpecialValueFor("attack_damage_percent") * 0.01
	local sacrificeMultiplier = self:GetSpecialValueFor("sacrifice_damage_multiplier")

	local particle = ParticleManager:CreateParticle("particles/units/heroes/hero_earthshaker/earthshaker_totem_leap_impact.vpcf", PATTACH_CUSTOMORIGIN, nil)
	ParticleManager:SetParticleControl(particle, 0, origin)
	ParticleManager:ReleaseParticleIndex(particle)
	EmitSoundOn("Hero_Tusk.WalrusKick.Target", caster)

	-- Tossed enemies take the landing damage even outside the radius
	local radius = self:GetSpecialValueFor("radius")
	local enemies = {}
	for _, enemy in pairs(self:FindEnemies(FIND_UNITS_EVERYWHERE)) do
		if (enemy:GetAbsOrigin() - origin):Length2D() <= radius or enemy:HasModifier("modifier_ragnor_giant_leap_toss") then
			table.insert(enemies, enemy)
		end
	end

	for _, enemy in pairs(enemies) do
		local multiplier = 1
		if enemy:HasModifier("modifier_ragnor_giant_leap_toss") or enemy:FindModifierByNameAndCaster("modifier_ragnor_sacrifice", caster) then
			multiplier = sacrificeMultiplier
		end

		enemy:RemoveModifierByName("modifier_ragnor_giant_leap_toss")
		ApplyDamage({
			victim = enemy,
			attacker = caster,
			damage = damage * multiplier,
			damage_type = self:GetAbilityDamageType(),
			ability = self,
		})

		if not enemy:IsNull() and enemy:IsAlive() and enemy:HasMovementCapability() then
			local direction = enemy:GetAbsOrigin() - origin
			direction.z = 0
			if direction:Length2D() < 1 then
				direction = RandomVector(1)
			end
			direction = direction:Normalized()

			enemy:RemoveModifierByName("modifier_ragnor_push")
			enemy:AddNewModifier(caster, self, "modifier_ragnor_push", {
				duration = self:GetSpecialValueFor("knockback_duration"),
				distance = self:GetSpecialValueFor("knockback_distance"),
				x = direction.x,
				y = direction.y,
			})
		end
	end
end
