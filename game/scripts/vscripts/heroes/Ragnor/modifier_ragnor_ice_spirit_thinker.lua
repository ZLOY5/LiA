-- The ice spirit itself: waits for Ice Giant, an allied hero or any enemy to step on it
modifier_ragnor_ice_spirit_thinker = class({})

--------------------------------------------------------------------------------

function modifier_ragnor_ice_spirit_thinker:IsHidden()
	return true
end

--------------------------------------------------------------------------------

function modifier_ragnor_ice_spirit_thinker:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_ragnor_ice_spirit_thinker:OnCreated( kv )
	if IsServer() then
		local parent = self:GetParent()
		self.triggerRadius = self:GetAbility():GetSpecialValueFor("trigger_radius")

		self.particle = ParticleManager:CreateParticle("particles/units/heroes/hero_wisp/wisp_guardian_.vpcf", PATTACH_CUSTOMORIGIN, nil)
		ParticleManager:SetParticleControl(self.particle, 0, parent:GetAbsOrigin())
		EmitSoundOn("Hero_Tusk.FrozenSigil.Cast", parent)

		self:StartIntervalThink(0.1)
	end
end

--------------------------------------------------------------------------------

function modifier_ragnor_ice_spirit_thinker:OnIntervalThink()
	if IsServer() then
		local parent = self:GetParent()
		local team = parent:GetTeamNumber()
		local units = FindUnitsInRadius(team, parent:GetAbsOrigin(), nil, self.triggerRadius,
			DOTA_UNIT_TARGET_TEAM_BOTH, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
			DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES, FIND_ANY_ORDER, false)

		-- Allied summoned units don't trigger the spirit, only heroes
		for _, unit in pairs(units) do
			if not unit.hidden and (unit:GetTeamNumber() ~= team or unit:IsRealHero()) then
				self:Explode()
				self:Destroy()
				return
			end
		end
	end
end

--------------------------------------------------------------------------------

function modifier_ragnor_ice_spirit_thinker:Explode()
	local ability = self:GetAbility()
	local caster = self:GetCaster()
	if not ability or ability:IsNull() or not caster or caster:IsNull() then
		return
	end

	local origin = self:GetParent():GetAbsOrigin()
	local radius = ability:GetSpecialValueFor("radius")
	local damage = ability:GetSpecialValueFor("damage")
	local heal = ability:GetSpecialValueFor("heal")

	local particle = ParticleManager:CreateParticle("particles/units/heroes/hero_crystalmaiden/maiden_crystal_nova.vpcf", PATTACH_CUSTOMORIGIN, nil)
	ParticleManager:SetParticleControl(particle, 0, origin)
	ParticleManager:SetParticleControl(particle, 1, Vector(radius, 1, radius))
	ParticleManager:ReleaseParticleIndex(particle)
	EmitSoundOnLocationWithCaster(origin, "LiA.IceGiant.SpiritBurst", caster)

	local enemies = FindUnitsInRadius(caster:GetTeamNumber(), origin, nil, radius,
		DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		DOTA_UNIT_TARGET_FLAG_NONE, FIND_ANY_ORDER, false)
	for _, enemy in pairs(enemies) do
		ApplyDamage({
			victim = enemy,
			attacker = caster,
			damage = damage,
			damage_type = ability:GetAbilityDamageType(),
			ability = ability,
		})
	end

	local allies = FindUnitsInRadius(caster:GetTeamNumber(), origin, nil, radius,
		DOTA_UNIT_TARGET_TEAM_FRIENDLY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		DOTA_UNIT_TARGET_FLAG_NONE, FIND_ANY_ORDER, false)
	for _, ally in pairs(allies) do
		if not ally.hidden then
			ally:Heal(heal, ability)
			SendOverheadEventMessage(nil, OVERHEAD_ALERT_HEAL, ally, heal, nil)
		end
	end

	-- A spirit collected during Ice Prison extends it
	local prison = caster.ragnorPrison
	if prison and not prison:IsNull() then
		prison:Extend()
	end
end

--------------------------------------------------------------------------------

function modifier_ragnor_ice_spirit_thinker:OnDestroy()
	if IsServer() then
		if self.particle then
			-- At once, without fading: otherwise the disappearing spirit looks like an explosion
			ParticleManager:DestroyParticle(self.particle, true)
			ParticleManager:ReleaseParticleIndex(self.particle)
		end
		UTIL_Remove(self:GetParent())
	end
end
