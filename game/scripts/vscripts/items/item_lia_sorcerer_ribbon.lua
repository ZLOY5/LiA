item_lia_sorcerer_ribbon = class({})

LinkLuaModifier("modifier_item_lia_sorcerer_ribbon", "items/item_lia_sorcerer_ribbon", LUA_MODIFIER_MOTION_NONE)

function item_lia_sorcerer_ribbon:GetIntrinsicModifierName()
	return "modifier_item_lia_sorcerer_ribbon"
end

---@class modifier_item_lia_sorcerer_ribbon:CDOTA_Modifier_Lua
modifier_item_lia_sorcerer_ribbon = class({})

function modifier_item_lia_sorcerer_ribbon:IsHidden() return true end
function modifier_item_lia_sorcerer_ribbon:IsPurgable() return false end
function modifier_item_lia_sorcerer_ribbon:GetAttributes()
	return MODIFIER_ATTRIBUTE_MULTIPLE + MODIFIER_ATTRIBUTE_PERMANENT
end

function modifier_item_lia_sorcerer_ribbon:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE,
	}
end

function modifier_item_lia_sorcerer_ribbon:OnCreated()
	self:OnRefresh()
end

function modifier_item_lia_sorcerer_ribbon:OnRefresh()
	self.bonus_spell_damage_percentage = self:GetAbility():GetSpecialValueFor("bonus_spell_damage_percentage")
end

function modifier_item_lia_sorcerer_ribbon:GetModifierSpellAmplify_Percentage()
	return self.bonus_spell_damage_percentage
end
