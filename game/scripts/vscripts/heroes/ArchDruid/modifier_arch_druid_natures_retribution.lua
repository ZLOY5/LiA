-- Every second spends the hero's mana, heals allies around him and damages enemies
modifier_arch_druid_natures_retribution = class({})

local TICK_INTERVAL = 1
local AREA_PARTICLE = "particles/units/heroes/hero_furion/furion_sprout_healing_aoe.vpcf"

--------------------------------------------------------------------------------

function modifier_arch_druid_natures_retribution:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_arch_druid_natures_retribution:OnCreated( kv )
	if not IsServer() then
		return
	end

	self:ReadValues()

	local parent = self:GetParent()
	self.particle = ParticleManager:CreateParticle(AREA_PARTICLE, PATTACH_ABSORIGIN_FOLLOW, parent)
	ParticleManager:SetParticleControl(self.particle, 1, Vector(self.radius, 0, 0))
	self:AddParticle(self.particle, false, false, -1, false, false)

	self:StartIntervalThink(TICK_INTERVAL)
end

--------------------------------------------------------------------------------

function modifier_arch_druid_natures_retribution:OnRefresh( kv )
	if IsServer() then
		self:ReadValues()
		ParticleManager:SetParticleControl(self.particle, 1, Vector(self.radius, 0, 0))
	end
end

--------------------------------------------------------------------------------

function modifier_arch_druid_natures_retribution:ReadValues()
	local ability = self:GetAbility()
	self.ticksLeft = ability:GetSpecialValueFor("duration") / TICK_INTERVAL
	self.radius = ability:GetSpecialValueFor("radius")
	self.manaPart = ability:GetSpecialValueFor("mana_percent") / 100
	self.baseHeal = ability:GetSpecialValueFor("base_heal")
	self.damagePart = ability:GetSpecialValueFor("damage_percent") / 100
	self.damageType = ability:GetAbilityDamageType()
end

--------------------------------------------------------------------------------

function modifier_arch_druid_natures_retribution:OnIntervalThink()
	if not IsServer() then
		return
	end

	local parent = self:GetParent()
	local ability = self:GetAbility()
	-- As in Warcraft, any rest of mana is enough for a full tick
	if not ability or ability:IsNull() or parent:GetMana() <= 0 then
		self:Destroy()
		return
	end

	local mana = parent:GetMaxMana() * self.manaPart
	local heal = mana + self.baseHeal
	parent:SpendMana(math.min(mana, parent:GetMana()), ability)

	local origin = parent:GetAbsOrigin()
	local team = parent:GetTeamNumber()
	local types = DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC

	local allies = FindUnitsInRadius(team, origin, nil, self.radius,
		DOTA_UNIT_TARGET_TEAM_FRIENDLY, types, DOTA_UNIT_TARGET_FLAG_NONE, FIND_ANY_ORDER, false)
	for _, ally in pairs(allies) do
		ally:Heal(heal, ability)
	end

	local enemies = FindUnitsInRadius(team, origin, nil, self.radius,
		DOTA_UNIT_TARGET_TEAM_ENEMY, types, DOTA_UNIT_TARGET_FLAG_NONE, FIND_ANY_ORDER, false)
	for _, enemy in pairs(enemies) do
		ApplyDamage({
			victim = enemy,
			attacker = parent,
			ability = ability,
			damage = heal * self.damagePart,
			damage_type = self.damageType,
		})
	end

	self.ticksLeft = self.ticksLeft - 1
	if self.ticksLeft <= 0 then
		self:Destroy()
	end
end
