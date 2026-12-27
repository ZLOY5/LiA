modifier_ragnor_ice_prison_thinker = class({})

local THINK_INTERVAL = 0.03
-- Enemies outside the circle are tracked too, to notice when they cross the border
local OUTER_MARGIN = 300
local WALL_PARTICLE = "particles/custom/ragnor/ragnor_ice_prison.vpcf"
local DAMAGE_PARTICLE = "particles/custom/ragnor/ragnor_ice_prison_hit.vpcf"
local WALL_SOUND = "Hero_Ancient_Apparition.IceVortex.lp"
local CROSS_SOUND = "LiA.IceGiant.PrisonCross"
-- A crowd crosses the border almost at once, so the sound is not played more often than this
local CROSS_SOUND_INTERVAL = 0.15

--------------------------------------------------------------------------------

function modifier_ragnor_ice_prison_thinker:IsHidden()
	return true
end

--------------------------------------------------------------------------------

function modifier_ragnor_ice_prison_thinker:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_ragnor_ice_prison_thinker:OnCreated( kv )
	if IsServer() then
		local ability = self:GetAbility()
		local parent = self:GetParent()

		self.origin = parent:GetAbsOrigin()
		self.radius = ability:GetSpecialValueFor("radius")
		self.damage = ability:GetSpecialValueFor("damage")
		self.damageType = ability:GetAbilityDamageType()
		self.pushDistance = ability:GetSpecialValueFor("push_distance")
		self.pushDuration = ability:GetSpecialValueFor("push_duration")
		self.spiritBonusDuration = ability:GetSpecialValueFor("spirit_bonus_duration")

		-- Where each enemy was at the previous check: true - inside the circle, false - outside
		self.wasInside = {}

		self.particle = ParticleManager:CreateParticle(WALL_PARTICLE, PATTACH_CUSTOMORIGIN, nil)
		ParticleManager:SetParticleControl(self.particle, 0, self.origin)
		ParticleManager:SetParticleControl(self.particle, 1, Vector(self.radius, 0, 0))
		EmitSoundOn(WALL_SOUND, parent)

		self:GetCaster().ragnorPrison = self

		self:OnIntervalThink()
		self:StartIntervalThink(THINK_INTERVAL)
	end
end

--------------------------------------------------------------------------------

-- Called when an ice spirit is collected during the prison
function modifier_ragnor_ice_prison_thinker:Extend()
	self:SetDuration(self:GetRemainingTime() + self.spiritBonusDuration, true)
end

--------------------------------------------------------------------------------

function modifier_ragnor_ice_prison_thinker:OnIntervalThink()
	if IsServer() then
		local caster = self:GetCaster()
		if not caster or caster:IsNull() then
			self:Destroy()
			return
		end

		local enemies = FindUnitsInRadius(caster:GetTeamNumber(), self.origin, nil, self.radius + OUTER_MARGIN,
			DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
			DOTA_UNIT_TARGET_FLAG_NONE, FIND_ANY_ORDER, false)

		local nowInside = {}
		for _, enemy in pairs(enemies) do
			local index = enemy:entindex()
			local before = self.wasInside[index]
			local inside = (enemy:GetAbsOrigin() - self.origin):Length2D() <= self.radius
			nowInside[index] = inside

			if before ~= nil and before ~= inside and enemy:HasMovementCapability() then
				self:OnBorderCrossed(enemy)
			end
		end
		self.wasInside = nowInside
	end
end

--------------------------------------------------------------------------------

-- A burst of ice and a short sound where the enemy ran into the wall
function modifier_ragnor_ice_prison_thinker:PlayDamageEffect( enemy )
	local position = enemy:GetAbsOrigin()
	local particle = ParticleManager:CreateParticle(DAMAGE_PARTICLE, PATTACH_CUSTOMORIGIN, nil)
	ParticleManager:SetParticleControl(particle, 0, position)
	ParticleManager:SetParticleControl(particle, 1, position + Vector(0, 0, 64))
	ParticleManager:SetParticleControl(particle, 3, position + Vector(0, 0, 64))
	ParticleManager:ReleaseParticleIndex(particle)

	local now = GameRules:GetGameTime()
	if not self.lastCrossSound or now - self.lastCrossSound >= CROSS_SOUND_INTERVAL then
		self.lastCrossSound = now
		EmitSoundOnLocationWithCaster(position, CROSS_SOUND, self:GetCaster())
	end
end

--------------------------------------------------------------------------------

function modifier_ragnor_ice_prison_thinker:OnBorderCrossed( enemy )
	-- Already flying to the center because of this prison
	local push = enemy:FindModifierByName("modifier_ragnor_push")
	if push and push:GetAbility() == self:GetAbility() then
		return
	end

	local caster = self:GetCaster()

	-- Both those who try to leave and those who enter take damage
	self:PlayDamageEffect(enemy)
	ApplyDamage({
		victim = enemy,
		attacker = caster,
		damage = self.damage,
		damage_type = self.damageType,
		ability = self:GetAbility(),
	})
	if enemy:IsNull() or not enemy:IsAlive() then
		return
	end

	local toCenter = self.origin - enemy:GetAbsOrigin()
	toCenter.z = 0
	local distance = toCenter:Length2D()
	local direction = toCenter:Normalized()

	enemy:RemoveModifierByName("modifier_ragnor_push")
	enemy:AddNewModifier(caster, self:GetAbility(), "modifier_ragnor_push", {
		duration = self.pushDuration,
		distance = math.min(self.pushDistance, distance),
		x = direction.x,
		y = direction.y,
	})
end

--------------------------------------------------------------------------------

function modifier_ragnor_ice_prison_thinker:OnDestroy()
	if IsServer() then
		local parent = self:GetParent()
		local caster = self:GetCaster()

		if caster and not caster:IsNull() and caster.ragnorPrison == self then
			caster.ragnorPrison = nil
		end

		if self.particle then
			-- The beams live until this moment and then fade in a quarter of a second
			ParticleManager:DestroyParticle(self.particle, false)
			ParticleManager:ReleaseParticleIndex(self.particle)
		end
		StopSoundOn(WALL_SOUND, parent)
		UTIL_Remove(parent)
	end
end
