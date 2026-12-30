-- The barrier: pushes away everybody who touches it, damages enemies and gives an orb for each of them
-- kv: x and y - direction across the barrier
modifier_keeper_of_secrets_mystic_barrier_thinker = class({})

local THINK_INTERVAL = 0.03
-- Units near the barrier are watched too, to notice fast ones that jump over it between two checks
local WATCH_MARGIN = 200
-- A unit that has moved farther than this in one check was teleported and does not touch the barrier
local MAX_STEP = 200
local WALL_PARTICLE = "particles/custom/keeper_of_secrets/keeper_of_secrets_barrier.vpcf"
-- Green like the ultimate
local WALL_COLOR = Vector(40, 112, 84)
local WALL_SOUND = "Hero_Dark_Seer.Wall_of_Replica_lp"
local HIT_PARTICLE = "particles/custom/keeper_of_secrets/keeper_of_secrets_hit.vpcf"
local HIT_SOUND = "Hero_SkywrathMage.ProjectileImpact"
-- A crowd comes to the barrier almost at once, so the sound is not played more often than this
local HIT_SOUND_INTERVAL = 0.15

--------------------------------------------------------------------------------

function modifier_keeper_of_secrets_mystic_barrier_thinker:IsHidden()
	return true
end

--------------------------------------------------------------------------------

function modifier_keeper_of_secrets_mystic_barrier_thinker:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_keeper_of_secrets_mystic_barrier_thinker:OnCreated( kv )
	if IsServer() then
		local ability = self:GetAbility()
		local parent = self:GetParent()

		self.origin = parent:GetAbsOrigin()
		self.x = kv.x
		self.y = kv.y
		self.halfLength = ability:GetSpecialValueFor("barrier_length") / 2
		self.width = ability:GetSpecialValueFor("barrier_width")
		self.damagePart = ability:GetSpecialValueFor("intellect_damage")
		self.damageType = ability:GetAbilityDamageType()
		self.pushDistance = ability:GetSpecialValueFor("push_distance")
		self.pushDuration = ability:GetSpecialValueFor("push_duration")
		self.pushAllies = ability:GetSpecialValueFor("push_allies") ~= 0

		-- Where each unit was at the previous check: distance from the barrier and along it
		self.before = {}

		local along = Vector(-self.y, self.x, 0) * self.halfLength
		self.particle = ParticleManager:CreateParticle(WALL_PARTICLE, PATTACH_CUSTOMORIGIN, nil)
		ParticleManager:SetParticleControl(self.particle, 0, GetGroundPosition(self.origin - along, nil))
		ParticleManager:SetParticleControl(self.particle, 1, GetGroundPosition(self.origin + along, nil))
		ParticleManager:SetParticleControl(self.particle, 2, Vector(1, 1, 0))
		ParticleManager:SetParticleControlForward(self.particle, 2, Vector(self.x, self.y, 0))
		-- Own color instead of the violet one: 60 is the color, 61 turns it on
		ParticleManager:SetParticleControl(self.particle, 60, WALL_COLOR)
		ParticleManager:SetParticleControl(self.particle, 61, Vector(1, 0, 0))
		EmitSoundOn(WALL_SOUND, parent)

		self:OnIntervalThink()
		self:StartIntervalThink(THINK_INTERVAL)
	end
end

--------------------------------------------------------------------------------

function modifier_keeper_of_secrets_mystic_barrier_thinker:OnIntervalThink()
	if not IsServer() then
		return
	end

	local caster = self:GetCaster()
	local ability = self:GetAbility()
	if not caster or caster:IsNull() or not ability or ability:IsNull() then
		self:Destroy()
		return
	end

	local team = self.pushAllies and DOTA_UNIT_TARGET_TEAM_BOTH or DOTA_UNIT_TARGET_TEAM_ENEMY
	local units = FindUnitsInRadius(caster:GetTeamNumber(), self.origin, nil, self.halfLength + WATCH_MARGIN,
		team, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES, FIND_ANY_ORDER, false)

	local now = {}
	for _, unit in pairs(units) do
		if unit:HasMovementCapability() and not unit.destructable and not unit.hidden then
			local index = unit:entindex()
			local place = unit:GetAbsOrigin() - self.origin
			local current = {
				distance = place.x * self.x + place.y * self.y,
				along = place.y * self.x - place.x * self.y,
			}
			now[index] = current

			local side = self:GetTouchedSide(self.before[index], current, unit:GetHullRadius())
			if side then
				self:OnTouched(unit, side)
			end
		end
	end
	self.before = now
end

--------------------------------------------------------------------------------

-- 1 or -1: from which side the unit touches the barrier, nil if it does not
function modifier_keeper_of_secrets_mystic_barrier_thinker:GetTouchedSide( before, current, hull )
	if math.abs(current.along) > self.halfLength + hull then
		return nil
	end

	if before and (before.distance >= 0) ~= (current.distance >= 0)
	and math.abs(before.distance - current.distance) + math.abs(before.along - current.along) <= MAX_STEP then
		return before.distance >= 0 and 1 or -1
	end
	if math.abs(current.distance) <= self.width + hull then
		return current.distance >= 0 and 1 or -1
	end
	return nil
end

--------------------------------------------------------------------------------

function modifier_keeper_of_secrets_mystic_barrier_thinker:OnTouched( unit, side )
	-- Already flying away from this barrier
	local push = unit:FindModifierByName("modifier_ragnor_push")
	if push and push:GetAbility() == self:GetAbility() then
		return
	end

	local caster = self:GetCaster()
	if unit:GetTeamNumber() ~= caster:GetTeamNumber() then
		self:PlayHitEffect(unit)
		ApplyDamage({
			victim = unit,
			attacker = caster,
			damage = caster:GetIntellect(false) * self.damagePart,
			damage_type = self.damageType,
			ability = self:GetAbility(),
		})

		local orbs = caster:FindModifierByName("modifier_keeper_of_secrets_arcane_orb")
		if orbs then
			orbs:AddOrb()
		end
		if unit:IsNull() or not unit:IsAlive() then
			return
		end
	end

	unit:RemoveModifierByName("modifier_ragnor_push")
	unit:AddNewModifier(caster, self:GetAbility(), "modifier_ragnor_push", {
		duration = self.pushDuration,
		distance = self.pushDistance,
		x = self.x * side,
		y = self.y * side,
		-- In a crowd the push looks for a free place around, and it must not be behind the barrier
		border_x = self.origin.x,
		border_y = self.origin.y,
	})
end

--------------------------------------------------------------------------------

function modifier_keeper_of_secrets_mystic_barrier_thinker:PlayHitEffect( unit )
	local position = unit:GetAbsOrigin() + Vector(0, 0, 64)
	local particle = ParticleManager:CreateParticle(HIT_PARTICLE, PATTACH_CUSTOMORIGIN, nil)
	ParticleManager:SetParticleControl(particle, 0, position)
	ParticleManager:SetParticleControl(particle, 3, position)
	ParticleManager:ReleaseParticleIndex(particle)

	local now = GameRules:GetGameTime()
	if not self.lastHitSound or now - self.lastHitSound >= HIT_SOUND_INTERVAL then
		self.lastHitSound = now
		EmitSoundOnLocationWithCaster(position, HIT_SOUND, self:GetCaster())
	end
end

--------------------------------------------------------------------------------

function modifier_keeper_of_secrets_mystic_barrier_thinker:OnDestroy()
	if IsServer() then
		local parent = self:GetParent()
		if self.particle then
			ParticleManager:DestroyParticle(self.particle, false)
			ParticleManager:ReleaseParticleIndex(self.particle)
		end
		StopSoundOn(WALL_SOUND, parent)
		UTIL_Remove(parent)
	end
end
