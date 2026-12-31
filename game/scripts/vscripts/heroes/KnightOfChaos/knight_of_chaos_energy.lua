-- A bolt that jumps between enemies and leaves phantoms near every other one
knight_of_chaos_energy = class({})
LinkLuaModifier("modifier_knight_of_chaos_phantoms", "heroes/KnightOfChaos/modifier_knight_of_chaos_phantoms.lua", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_knight_of_chaos_phantom", "heroes/KnightOfChaos/modifier_knight_of_chaos_phantom.lua", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_knight_of_chaos_model", "heroes/KnightOfChaos/modifier_knight_of_chaos_model.lua", LUA_MODIFIER_MOTION_NONE)

local BOLT_PARTICLE = "particles/units/heroes/hero_chaos_knight/chaos_knight_chaos_bolt.vpcf"
local HIT_PARTICLE = "particles/units/heroes/hero_chaos_knight/chaos_knight_chaos_bolt_explosion.vpcf"

--------------------------------------------------------------------------------

-- The key moment of the animation is at 0.38 s, the cast point is 0.3 s
function knight_of_chaos_energy:GetPlaybackRateOverride()
	return 1.25
end

--------------------------------------------------------------------------------

function knight_of_chaos_energy:OnSpellStart()
	local caster = self:GetCaster()
	-- Bolts that are flying now: number -> units they have hit
	self.bolts = self.bolts or {}
	self.lastBolt = (self.lastBolt or 0) + 1
	self.bolts[self.lastBolt] = { hits = 0, hit = {} }

	EmitSoundOn("Hero_ChaosKnight.ChaosBolt.Cast", caster)
	self:Launch(self.lastBolt, caster, caster:GetAbsOrigin(), self:GetCursorTarget())
end

--------------------------------------------------------------------------------

function knight_of_chaos_energy:Launch( number, source, origin, target )
	ProjectileManager:CreateTrackingProjectile({
		Ability = self,
		Source = source,
		vSourceLoc = origin + Vector(0, 0, 80),
		-- From the open hand of the hero, then from the body of the previous target
		iSourceAttachment = source == self:GetCaster() and DOTA_PROJECTILE_ATTACHMENT_ATTACK_2 or DOTA_PROJECTILE_ATTACHMENT_HITLOCATION,
		Target = target,
		EffectName = BOLT_PARTICLE,
		iMoveSpeed = self:GetSpecialValueFor("bolt_speed"),
		bDodgeable = false,
		bProvidesVision = false,
		ExtraData = { number = number },
	})
end

--------------------------------------------------------------------------------

function knight_of_chaos_energy:OnProjectileHit_ExtraData( target, location, data )
	local number = tonumber(data.number)
	local bolt = self.bolts and self.bolts[number]
	if not bolt then
		return true
	end

	local caster = self:GetCaster()
	bolt.hits = bolt.hits + 1
	if target then
		bolt.hit[target:entindex()] = true
		location = target:GetAbsOrigin()
		-- Only the first target can block the bolt, it stops there
		if bolt.hits == 1 and target:TriggerSpellAbsorb(self) then
			self.bolts[number] = nil
			return true
		end
		self:HitTarget(caster, target)
	end

	if bolt.hits % 2 == 1 then
		local phantoms = caster:AddNewModifier(caster, self, "modifier_knight_of_chaos_phantoms", nil)
		if phantoms then
			phantoms:Summon(location)
		end
	end

	local nextTarget = bolt.hits < self:GetSpecialValueFor("targets") and self:FindNext(bolt, location)
	if nextTarget then
		self:Launch(number, target or caster, location, nextTarget)
	else
		self.bolts[number] = nil
	end
	return true
end

--------------------------------------------------------------------------------

function knight_of_chaos_energy:HitTarget( caster, target )
	local particle = ParticleManager:CreateParticle(HIT_PARTICLE, PATTACH_ABSORIGIN_FOLLOW, target)
	ParticleManager:SetParticleControlEnt(particle, 3, target, PATTACH_POINT_FOLLOW, "attach_hitloc", target:GetAbsOrigin(), true)
	ParticleManager:ReleaseParticleIndex(particle)
	EmitSoundOn("Hero_ChaosKnight.ChaosBolt.Impact", target)

	ApplyDamage({
		victim = target,
		attacker = caster,
		damage = caster:GetStrength() * self:GetSpecialValueFor("strength_damage")
			+ caster:GetAverageTrueAttackDamage(nil) * self:GetSpecialValueFor("attack_damage_percent") * 0.01,
		damage_type = self:GetAbilityDamageType(),
		ability = self,
	})
end

--------------------------------------------------------------------------------

function knight_of_chaos_energy:FindNext( bolt, location )
	local enemies = FindUnitsInRadius(self:GetCaster():GetTeamNumber(), location, nil, self:GetSpecialValueFor("bounce_radius"),
		DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES, FIND_CLOSEST, false)
	for _, enemy in ipairs(enemies) do
		if not bolt.hit[enemy:entindex()] then
			return enemy
		end
	end
end
