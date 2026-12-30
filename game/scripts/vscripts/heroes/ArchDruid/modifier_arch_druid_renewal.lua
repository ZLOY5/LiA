-- Every second heals the hero and damages enemies around him, both by a part of his missing health
modifier_arch_druid_renewal = class({})

local TICK_INTERVAL = 1
local BUFF_PARTICLE = "particles/units/heroes/hero_treant/treant_livingarmor.vpcf"
local BURST_PARTICLE = "particles/units/heroes/hero_furion/furion_sprout_healing_aoe_burst.vpcf"

--------------------------------------------------------------------------------

function modifier_arch_druid_renewal:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_arch_druid_renewal:OnCreated( kv )
	if not IsServer() then
		return
	end

	self:ReadValues()

	local parent = self:GetParent()
	local particle = ParticleManager:CreateParticle(BUFF_PARTICLE, PATTACH_ABSORIGIN_FOLLOW, parent)
	ParticleManager:SetParticleControlEnt(particle, 1, parent, PATTACH_ABSORIGIN_FOLLOW, nil, parent:GetAbsOrigin(), true)
	self:AddParticle(particle, false, false, -1, false, false)

	self:StartIntervalThink(TICK_INTERVAL)
end

--------------------------------------------------------------------------------

function modifier_arch_druid_renewal:OnRefresh( kv )
	if IsServer() then
		self:ReadValues()
	end
end

--------------------------------------------------------------------------------

function modifier_arch_druid_renewal:ReadValues()
	local ability = self:GetAbility()
	self.ticksLeft = ability:GetSpecialValueFor("duration") / TICK_INTERVAL
	self.radius = ability:GetSpecialValueFor("radius")
	self.damagePart = ability:GetSpecialValueFor("damage_percent") / 100
	self.healPart = ability:GetSpecialValueFor("heal_percent") / 100
	self.damageType = ability:GetAbilityDamageType()
end

--------------------------------------------------------------------------------

function modifier_arch_druid_renewal:OnIntervalThink()
	if not IsServer() then
		return
	end

	local parent = self:GetParent()
	local ability = self:GetAbility()
	if not ability or ability:IsNull() then
		self:Destroy()
		return
	end

	-- Both parts are counted from the health before this tick
	local origin = parent:GetAbsOrigin()
	local missing = parent:GetMaxHealth() - parent:GetHealth()

	local particle = ParticleManager:CreateParticle(BURST_PARTICLE, PATTACH_CUSTOMORIGIN, nil)
	ParticleManager:SetParticleControl(particle, 0, origin)
	ParticleManager:SetParticleControl(particle, 1, Vector(self.radius, 0, 0))
	ParticleManager:ReleaseParticleIndex(particle)
	EmitSoundOn("Hero_Treant.LeechSeed.Tick", parent)

	if missing > 0 then
		local enemies = FindUnitsInRadius(parent:GetTeamNumber(), origin, nil, self.radius,
			DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
			DOTA_UNIT_TARGET_FLAG_NONE, FIND_ANY_ORDER, false)
		for _, enemy in pairs(enemies) do
			ApplyDamage({
				victim = enemy,
				attacker = parent,
				ability = ability,
				damage = missing * self.damagePart,
				damage_type = self.damageType,
			})
		end
		parent:Heal(missing * self.healPart, ability)
	end

	self.ticksLeft = self.ticksLeft - 1
	if self.ticksLeft <= 0 then
		self:Destroy()
	end
end
