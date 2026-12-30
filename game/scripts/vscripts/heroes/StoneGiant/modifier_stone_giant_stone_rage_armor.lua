modifier_stone_giant_stone_rage_armor = class({})

--------------------------------------------------------------------------------

function modifier_stone_giant_stone_rage_armor:IsPurgable()
	return true
end

--------------------------------------------------------------------------------

function modifier_stone_giant_stone_rage_armor:OnCreated( kv )
	self.armor = self:GetAbility():GetSpecialValueFor("bonus_armor")
end

--------------------------------------------------------------------------------

function modifier_stone_giant_stone_rage_armor:OnRefresh( kv )
	self:OnCreated(kv)
end

--------------------------------------------------------------------------------

function modifier_stone_giant_stone_rage_armor:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS,
	}
end

--------------------------------------------------------------------------------

function modifier_stone_giant_stone_rage_armor:GetModifierPhysicalArmorBonus()
	return self.armor
end
