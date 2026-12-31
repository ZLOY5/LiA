-- Captures everybody around and decides their fate at the end
modifier_knight_of_chaos_red_mist_thinker = class({})

-- The parts of bloodseeker_scepter_blood_mist_aoe: together they start only half a second later
local MIST_PARTICLES = {
	"particles/units/heroes/hero_bloodseeker/bloodseeker_scepter_blood_mist_aoe_projected.vpcf",
	"particles/units/heroes/hero_bloodseeker/bloodseeker_scepter_blood_mist_aoe_pulse.vpcf",
	"particles/units/heroes/hero_bloodseeker/bloodseeker_scepter_blood_mist_aoe_pulse_ring.vpcf",
}
local MIST_SOUND = "Hero_Boodseeker.Bloodmist"
local END_SOUND = "hero_bloodseeker.bloodRite"
local HIT_PARTICLE = "particles/units/heroes/hero_chaos_knight/chaos_knight_chaos_bolt_explosion.vpcf"

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_red_mist_thinker:IsHidden()
	return true
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_red_mist_thinker:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_red_mist_thinker:OnCreated( kv )
	if IsServer() then
		local ability = self:GetAbility()
		local origin = self:GetParent():GetAbsOrigin()
		local radius = ability:GetSpecialValueFor("radius")

		self.particles = {}
		for _, name in ipairs(MIST_PARTICLES) do
			local particle = ParticleManager:CreateParticle(name, PATTACH_CUSTOMORIGIN, nil)
			ParticleManager:SetParticleControl(particle, 0, origin)
			ParticleManager:SetParticleControl(particle, 1, Vector(radius, radius, radius))
			table.insert(self.particles, particle)
		end
		EmitSoundOn(MIST_SOUND, self:GetParent())

		self.captured = {}
		local limit = ability:GetSpecialValueFor("max_targets")
		-- The hero is always lost in his own mist
		self:Capture(self:GetCaster())
		local units = FindUnitsInRadius(self:GetCaster():GetTeamNumber(), origin, nil, radius,
			DOTA_UNIT_TARGET_TEAM_BOTH, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
			DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES, FIND_CLOSEST, false)
		for _, unit in ipairs(units) do
			if #self.captured >= limit then
				break
			end
			-- Barrels, totems and other standing things stay
			if unit ~= self:GetCaster() and unit:HasMovementCapability() and not unit.destructable then
				self:Capture(unit)
			end
		end
	end
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_red_mist_thinker:Capture( unit )
	unit:AddNewModifier(self:GetCaster(), self:GetAbility(), "modifier_knight_of_chaos_red_mist",
		{ duration = self:GetAbility():GetSpecialValueFor("duration") + 0.5 })
	table.insert(self.captured, unit)
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_red_mist_thinker:OnDestroy()
	if not IsServer() then
		return
	end

	-- One sound for everybody, up to 14 units are hit at the same moment
	StopSoundOn(MIST_SOUND, self:GetParent())
	if IsValidEntity(self:GetCaster()) then
		EmitSoundOnLocationWithCaster(self:GetParent():GetAbsOrigin(), END_SOUND, self:GetCaster())
	end
	for _, particle in ipairs(self.particles) do
		ParticleManager:DestroyParticle(particle, false)
		ParticleManager:ReleaseParticleIndex(particle)
	end

	local units = {}
	for _, unit in ipairs(self.captured) do
		if IsValidEntity(unit) and unit:IsAlive() then
			unit:RemoveModifierByName("modifier_knight_of_chaos_red_mist")
			table.insert(units, unit)
		end
	end

	local caster = self:GetCaster()
	local ability = self:GetAbility()
	if IsValidEntity(caster) and ability and not ability:IsNull() then
		local phantoms = caster:AddNewModifier(caster, ability, "modifier_knight_of_chaos_phantoms", nil)
		-- A random half of the captured
		for i = 1, math.floor(#units / 2) do
			local unit = table.remove(units, RandomInt(1, #units))
			if IsValidEntity(unit) and unit:IsAlive() then
				self:Decide(caster, ability, phantoms, unit)
			end
		end
	end
	UTIL_Remove(self:GetParent())
end

--------------------------------------------------------------------------------

-- Heroes, megabosses and everybody in the fight with the final boss cannot be killed at once
function modifier_knight_of_chaos_red_mist_thinker:IsStrong( unit )
	return unit:IsRealHero() or unit:IsMegaboss() or (Survival.State == SURVIVAL_STATE_ROUND_FINALBOSS and unit:IsBoss())
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_red_mist_thinker:Decide( caster, ability, phantoms, unit )
	local value = ability:GetSpecialValueFor("damage")
	local position = unit:GetAbsOrigin()
	local isStrong = self:IsStrong(unit)

	local particle = ParticleManager:CreateParticle(HIT_PARTICLE, PATTACH_CUSTOMORIGIN, nil)
	ParticleManager:SetParticleControl(particle, 3, position + Vector(0, 0, 80))
	ParticleManager:ReleaseParticleIndex(particle)

	if unit:GetTeamNumber() == caster:GetTeamNumber() then
		if not unit:IsIllusion() then
			unit:Heal(value, ability)
			SendOverheadEventMessage(unit:GetPlayerOwner(), OVERHEAD_ALERT_HEAL, unit, value, nil)
		end
	elseif isStrong then
		ApplyDamage({
			victim = unit,
			attacker = caster,
			damage = value,
			damage_type = ability:GetAbilityDamageType(),
			ability = ability,
		})
	else
		unit:Kill(ability, caster)
	end

	if isStrong and phantoms then
		phantoms:Summon(position)
	end
end
