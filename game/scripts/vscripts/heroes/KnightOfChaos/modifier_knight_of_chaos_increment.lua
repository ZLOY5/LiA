-- The stacks are the living phantoms
modifier_knight_of_chaos_increment = class({})

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_increment:IsHidden()
	return self:GetStackCount() == 0
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_increment:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_increment:OnCreated( kv )
	self.strength = self:GetAbility():GetSpecialValueFor("strength_per_phantom")
	if IsServer() then
		local phantoms = self:GetParent():FindModifierByName("modifier_knight_of_chaos_phantoms")
		self:SetStackCount(phantoms and phantoms.living or 0)
	end
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_increment:OnRefresh( kv )
	self:OnCreated(kv)
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_increment:SetPhantoms( count )
	self:SetStackCount(count)
	if self:GetParent():IsAlive() then
		self:GetParent():CalculateStatBonus(true)
	end
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_increment:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_STATS_STRENGTH_BONUS,
	}
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_increment:GetModifierBonusStats_Strength( params )
	return self.strength * self:GetStackCount()
end
