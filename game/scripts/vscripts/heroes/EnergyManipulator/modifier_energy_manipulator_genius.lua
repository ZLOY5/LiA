-- Compares mana with the last check, so it reacts to spells and to mana burnt by enemies alike
modifier_energy_manipulator_genius = class({})

local RESTORE_PARTICLE = "particles/units/heroes/hero_obsidian_destroyer/obsidian_destroyer_essence_effect.vpcf"

--------------------------------------------------------------------------------

function modifier_energy_manipulator_genius:IsHidden()
	return true
end

--------------------------------------------------------------------------------

function modifier_energy_manipulator_genius:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_energy_manipulator_genius:OnCreated()
	if IsServer() and not self:GetParent():IsIllusion() then
		self:Remember()
		self:StartIntervalThink(self:GetAbility():GetSpecialValueFor("check_interval"))
	end
end

--------------------------------------------------------------------------------

function modifier_energy_manipulator_genius:Remember()
	local parent = self:GetParent()
	self.mana = parent:GetMana()
	self.maxMana = parent:GetMaxMana()
end

--------------------------------------------------------------------------------

function modifier_energy_manipulator_genius:OnIntervalThink()
	if IsServer() then
		local parent = self:GetParent()
		local lost = self.mana - parent:GetMana()
		-- Taking off an item with mana is not a loss
		if lost >= 1 and parent:IsAlive() and parent:GetMaxMana() == self.maxMana
		and RollPercentage(self:GetAbility():GetSpecialValueFor("chance")) then
			self:Restore(lost * self:GetAbility():GetSpecialValueFor("mana_return_percent") / 100)
		end
		self:Remember()
	end
end

--------------------------------------------------------------------------------

function modifier_energy_manipulator_genius:Restore( amount )
	local parent = self:GetParent()
	parent:GiveMana(amount)
	SendOverheadEventMessage(nil, OVERHEAD_ALERT_MANA_ADD, parent, amount, nil)

	local particle = ParticleManager:CreateParticle(RESTORE_PARTICLE, PATTACH_ABSORIGIN_FOLLOW, parent)
	ParticleManager:ReleaseParticleIndex(particle)
end
