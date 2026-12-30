-- Limits every damage to the unit and heals it each second.
-- As in Warcraft, the damage is dealt in full and everything above the limit is given back at once,
-- so a hit that takes all the health still kills
modifier_arch_druid_natural_bulwark = class({})

local TICK_INTERVAL = 1
local ARMOR_PARTICLE = "particles/units/heroes/hero_treant/treant_livingarmor.vpcf"

--------------------------------------------------------------------------------

function modifier_arch_druid_natural_bulwark:IsPurgable()
	return true
end

--------------------------------------------------------------------------------

function modifier_arch_druid_natural_bulwark:OnCreated( kv )
	self.limit = self:GetAbility():GetSpecialValueFor("damage_limit")
	if not IsServer() then
		return
	end

	self:ReadValues()

	local parent = self:GetParent()
	local particle = ParticleManager:CreateParticle(ARMOR_PARTICLE, PATTACH_ABSORIGIN_FOLLOW, parent)
	ParticleManager:SetParticleControlEnt(particle, 1, parent, PATTACH_ABSORIGIN_FOLLOW, nil, parent:GetAbsOrigin(), true)
	self:AddParticle(particle, false, false, -1, false, false)

	self:StartIntervalThink(TICK_INTERVAL)
end

--------------------------------------------------------------------------------

function modifier_arch_druid_natural_bulwark:OnRefresh( kv )
	self.limit = self:GetAbility():GetSpecialValueFor("damage_limit")
	if IsServer() then
		self:ReadValues()
	end
end

--------------------------------------------------------------------------------

function modifier_arch_druid_natural_bulwark:ReadValues()
	local ability = self:GetAbility()
	self.ticksLeft = ability:GetSpecialValueFor("duration") / TICK_INTERVAL
	self.heal = ability:GetSpecialValueFor("heal")
end

--------------------------------------------------------------------------------

function modifier_arch_druid_natural_bulwark:OnIntervalThink()
	if not IsServer() then
		return
	end

	self:GetParent():Heal(self.heal, self:GetAbility())

	self.ticksLeft = self.ticksLeft - 1
	if self.ticksLeft <= 0 then
		self:Destroy()
	end
end

--------------------------------------------------------------------------------

function modifier_arch_druid_natural_bulwark:DeclareFunctions()
	return {
		MODIFIER_EVENT_ON_TAKEDAMAGE,
		MODIFIER_PROPERTY_TOOLTIP,
	}
end

--------------------------------------------------------------------------------

function modifier_arch_druid_natural_bulwark:OnTooltip()
	return self.limit
end

--------------------------------------------------------------------------------

function modifier_arch_druid_natural_bulwark:OnTakeDamage( params )
	if not IsServer() then
		return
	end

	local parent = self:GetParent()
	if params.unit ~= parent or params.damage <= self.limit then
		return
	end
	-- Health that is paid for spells and items is not damage
	if bit.band(params.damage_flags or 0, DOTA_DAMAGE_FLAG_HPLOSS) ~= 0 then
		return
	end

	local health = parent:GetHealth()
	if health > 0 and parent:IsAlive() then
		parent:SetHealth(math.min(health + params.damage - self.limit, parent:GetMaxHealth()))
	end
end
