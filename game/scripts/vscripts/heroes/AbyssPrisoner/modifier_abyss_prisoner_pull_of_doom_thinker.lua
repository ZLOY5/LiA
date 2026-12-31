-- The dark zone. When its time is over, it collapses into its centre or into the hero.
modifier_abyss_prisoner_pull_of_doom_thinker = class({})

-- Twins of Underlord's Pit of Malice (the zone) and Marci's Unleash pulse (the end), in the colors of the forms
local BLUE_ZONE_PARTICLE = "particles/custom/abyss_prisoner/pitblue/underlord_pitofmalice.vpcf"
local RED_ZONE_PARTICLE = "particles/custom/abyss_prisoner/pit_red/underlord_pitofmalice.vpcf"
local BLUE_COLLAPSE_PARTICLE = "particles/custom/abyss_prisoner/pulseblue/pull_finish.vpcf"
local RED_COLLAPSE_PARTICLE = "particles/custom/abyss_prisoner/pulse_red/pull_finish.vpcf"

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_pull_of_doom_thinker:IsHidden()
	return true
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_pull_of_doom_thinker:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_pull_of_doom_thinker:OnCreated( kv )
	if IsServer() then
		self.radius = self:GetAbility():GetSpecialValueFor("radius")
		local bond = self:GetCaster():FindAbilityByName("abyss_prisoner_blood_bond")
		self.particle = ParticleManager:CreateParticle(bond and bond:IsRed() and RED_ZONE_PARTICLE or BLUE_ZONE_PARTICLE, PATTACH_CUSTOMORIGIN, nil)
		ParticleManager:SetParticleControl(self.particle, 0, self:GetParent():GetAbsOrigin())
		ParticleManager:SetParticleControl(self.particle, 1, Vector(self.radius, 1, 1))
		-- The time after which the zone stops drawing itself
		ParticleManager:SetParticleControl(self.particle, 2, Vector(self:GetDuration(), 0, 0))
	end
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_pull_of_doom_thinker:OnDestroy()
	if IsServer() then
		ParticleManager:DestroyParticle(self.particle, false)
		ParticleManager:ReleaseParticleIndex(self.particle)
		local caster = self:GetCaster()
		local ability = self:GetAbility()
		if caster and not caster:IsNull() and caster:IsAlive() and ability and not ability:IsNull() then
			self:Collapse(caster, ability)
		end
		UTIL_Remove(self:GetParent())
	end
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_pull_of_doom_thinker:Collapse( caster, ability )
	local origin = self:GetParent():GetAbsOrigin()
	local bond = caster:FindAbilityByName("abyss_prisoner_blood_bond")
	local isRed = bond and bond:IsRed()

	-- As in Warcraft: in the red form the burst is at the hero, in the blue form in the zone
	local particle = ParticleManager:CreateParticle(isRed and RED_COLLAPSE_PARTICLE or BLUE_COLLAPSE_PARTICLE, PATTACH_CUSTOMORIGIN, nil)
	ParticleManager:SetParticleControl(particle, 0, isRed and caster:GetAbsOrigin() or origin)
	ParticleManager:SetParticleControl(particle, 1, Vector(self.radius, self.radius, self.radius))
	ParticleManager:ReleaseParticleIndex(particle)
	EmitSoundOnLocationWithCaster(origin, "Hero_Marci.Unleash.Pulse", caster)

	local damage = ability:GetSpecialValueFor("damage") + caster:GetStrength() * ability:GetSpecialValueFor("strength_damage")
	local enemies = FindUnitsInRadius(caster:GetTeamNumber(), origin, nil, self.radius,
		DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES, FIND_ANY_ORDER, false)
	for _, enemy in pairs(enemies) do
		ApplyDamage({
			victim = enemy,
			attacker = caster,
			damage = damage,
			damage_type = ability:GetAbilityDamageType(),
			ability = ability,
		})
		if not enemy:IsNull() and enemy:IsAlive() and not enemy:IsMagicImmune() then
			if isRed then
				enemy:AddNewModifier(caster, ability, "modifier_abyss_prisoner_pull_of_doom_slow",
					{ duration = ability:GetSpecialValueFor("slow_duration") })
			else
				enemy:AddNewModifier(caster, ability, "modifier_stunned",
					{ duration = ability:GetSpecialValueFor("stun_duration") })
			end
			ability:Pull(enemy, isRed and caster:GetAbsOrigin() or origin,
				ability:GetSpecialValueFor("pull_distance"), ability:GetSpecialValueFor("pull_duration"))
		end
	end

	if bond then
		bond:Swing()
	end
end
