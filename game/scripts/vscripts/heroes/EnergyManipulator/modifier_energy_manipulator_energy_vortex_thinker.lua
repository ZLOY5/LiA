-- Turns enemies around the point and pulls them to it, deals damage in equal parts
modifier_energy_manipulator_energy_vortex_thinker = class({})

local THINK_INTERVAL = 0.03
local VORTEX_PARTICLE = "particles/units/heroes/hero_dark_seer/dark_seer_vacuum.vpcf"
local BARREL_SLACK = 4

--------------------------------------------------------------------------------

function modifier_energy_manipulator_energy_vortex_thinker:IsHidden()
	return true
end

--------------------------------------------------------------------------------

function modifier_energy_manipulator_energy_vortex_thinker:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_energy_manipulator_energy_vortex_thinker:OnCreated( kv )
	if IsServer() then
		local ability = self:GetAbility()
		self.radius = ability:GetSpecialValueFor("radius")
		self.spin = math.rad(ability:GetSpecialValueFor("spin_speed"))
		self.hits = ability:GetSpecialValueFor("damage_hits")
		self.damage = ability:GetSpecialValueFor("damage") / self.hits
		self.damageType = ability:GetAbilityDamageType()
		-- Everyone caught at the edge reaches the center by the end
		self.pullSpeed = self.radius / kv.duration
		self.hitInterval = kv.duration / self.hits

		self.origin = self:GetParent():GetAbsOrigin()
		self.victims = {}
		self.hitsDone = 0
		self.startTime = GameRules:GetGameTime()
		self.lastThink = self.startTime

		self:PlayEffect()
		EmitSoundOnLocationWithCaster(self.origin, "Hero_Dark_Seer.Vacuum", self:GetCaster())
		self:StartIntervalThink(THINK_INTERVAL)
	end
end

--------------------------------------------------------------------------------

function modifier_energy_manipulator_energy_vortex_thinker:PlayEffect()
	local particle = ParticleManager:CreateParticle(VORTEX_PARTICLE, PATTACH_CUSTOMORIGIN, nil)
	ParticleManager:SetParticleControl(particle, 0, self.origin)
	ParticleManager:SetParticleControl(particle, 1, Vector(self.radius, 1, 1))
	ParticleManager:ReleaseParticleIndex(particle)
end

--------------------------------------------------------------------------------

function modifier_energy_manipulator_energy_vortex_thinker:OnIntervalThink()
	if not IsServer() then
		return
	end

	local caster = self:GetCaster()
	local ability = self:GetAbility()
	if not caster or caster:IsNull() or not ability or ability:IsNull() then
		self:Destroy()
		return
	end

	local now = GameRules:GetGameTime()
	local passed = now - self.lastThink
	self.lastThink = now

	local enemies = FindUnitsInRadius(caster:GetTeamNumber(), self.origin, nil, self.radius,
		DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		DOTA_UNIT_TARGET_FLAG_NONE, FIND_ANY_ORDER, false)
	for _, enemy in pairs(enemies) do
		if enemy:HasMovementCapability() and not enemy.destructable and not enemy.hidden
		and not enemy:HasModifier("modifier_ragnor_push") then
			self:Carry(caster, ability, enemy, passed)
		end
	end

	if self.hitsDone < self.hits and now - self.startTime >= self.hitInterval * (self.hitsDone + 1) - 0.001 then
		self:Hit(caster, ability, enemies)
	end
end

--------------------------------------------------------------------------------

function modifier_energy_manipulator_energy_vortex_thinker:Carry( caster, ability, enemy, passed )
	if not enemy:HasModifier("modifier_energy_manipulator_energy_vortex") then
		-- The thinker removes the modifier, its own duration is only a safety measure
		enemy:AddNewModifier(caster, ability, "modifier_energy_manipulator_energy_vortex",
			{ duration = self:GetRemainingTime() + 0.1 })
		self.victims[enemy:entindex()] = enemy
	end

	local place = enemy:GetAbsOrigin()
	local dx, dy = place.x - self.origin.x, place.y - self.origin.y
	local distance = math.max(0, math.sqrt(dx * dx + dy * dy) - self.pullSpeed * passed)
	local angle = math.atan2(dy, dx) + self.spin * passed
	local x = self.origin.x + math.cos(angle) * distance
	local y = self.origin.y + math.sin(angle) * distance

	-- Nobody is pulled into a wall or a barrel
	local position = Vector(x, y, 0)
	if GridNav:IsTraversable(position) and not GridNav:IsBlocked(position)
	and not BarrelNav:Overlaps(x, y, BARREL_SLACK, place.x, place.y) then
		enemy:SetAbsOrigin(GetGroundPosition(position, enemy))
	end
end

--------------------------------------------------------------------------------

function modifier_energy_manipulator_energy_vortex_thinker:Hit( caster, ability, enemies )
	self.hitsDone = self.hitsDone + 1
	if self.hitsDone < self.hits then
		self:PlayEffect()
	end
	for _, enemy in pairs(enemies) do
		if not enemy:IsNull() and enemy:IsAlive() then
			ApplyDamage({
				victim = enemy,
				attacker = caster,
				damage = self.damage,
				damage_type = self.damageType,
				ability = ability,
			})
		end
	end
end

--------------------------------------------------------------------------------

function modifier_energy_manipulator_energy_vortex_thinker:OnDestroy()
	if IsServer() then
		-- The last part of damage comes exactly at the end, a think may not have caught it
		local caster = self:GetCaster()
		local ability = self:GetAbility()
		if self.hitsDone == self.hits - 1 and caster and not caster:IsNull() and ability and not ability:IsNull() then
			self:Hit(caster, ability, FindUnitsInRadius(caster:GetTeamNumber(), self.origin, nil, self.radius,
				DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
				DOTA_UNIT_TARGET_FLAG_NONE, FIND_ANY_ORDER, false))
		end

		for _, enemy in pairs(self.victims) do
			if not enemy:IsNull() then
				enemy:RemoveModifierByName("modifier_energy_manipulator_energy_vortex")
			end
		end
		UTIL_Remove(self:GetParent())
	end
end
