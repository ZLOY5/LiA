-- A part of the damage taken comes back as mana
modifier_arch_druid_grove_patronage = class({})

--------------------------------------------------------------------------------

function modifier_arch_druid_grove_patronage:IsHidden()
	return true
end

--------------------------------------------------------------------------------

function modifier_arch_druid_grove_patronage:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_arch_druid_grove_patronage:DeclareFunctions()
	return {
		MODIFIER_EVENT_ON_TAKEDAMAGE,
	}
end

--------------------------------------------------------------------------------

function modifier_arch_druid_grove_patronage:OnTakeDamage( params )
	if not IsServer() then
		return
	end

	local parent = self:GetParent()
	if params.unit ~= parent or params.damage <= 0 or not parent:IsAlive() then
		return
	end
	if parent:IsIllusion() or parent:PassivesDisabled() then
		return
	end
	-- Health that is paid for spells and items is not damage
	if bit.band(params.damage_flags or 0, DOTA_DAMAGE_FLAG_HPLOSS) ~= 0 then
		return
	end

	parent:GiveMana(params.damage * self:GetAbility():GetSpecialValueFor("mana_percent") / 100)
end
