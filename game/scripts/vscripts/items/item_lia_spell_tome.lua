item_lia_spell_tome = class({})

LinkLuaModifier("modifier_item_lia_spell_tome", "items/item_lia_spell_tome", LUA_MODIFIER_MOTION_NONE)

function item_lia_spell_tome:GetIntrinsicModifierName()
	return "modifier_item_lia_spell_tome"
end

---@class modifier_item_lia_spell_tome:CDOTA_Modifier_Lua
modifier_item_lia_spell_tome = class({})

function modifier_item_lia_spell_tome:IsHidden() return true end
function modifier_item_lia_spell_tome:IsPurgable() return false end
function modifier_item_lia_spell_tome:GetAttributes()
	return MODIFIER_ATTRIBUTE_MULTIPLE + MODIFIER_ATTRIBUTE_PERMANENT
end

function modifier_item_lia_spell_tome:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_HEALTH_BONUS,
		MODIFIER_PROPERTY_MANA_BONUS,
		MODIFIER_PROPERTY_STATS_INTELLECT_BONUS,
		MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE,
	}
end

function modifier_item_lia_spell_tome:OnCreated()
	self:OnRefresh()
end

function modifier_item_lia_spell_tome:OnRefresh()
	local ability = self:GetAbility()
	self.bonus_health = ability:GetSpecialValueFor("bonus_health")
	self.bonus_mana = ability:GetSpecialValueFor("bonus_mana")
	self.bonus_intelligence = ability:GetSpecialValueFor("bonus_intelligence")
	self.bonus_spell_damage_percentage = ability:GetSpecialValueFor("bonus_spell_damage_percentage")
end

function modifier_item_lia_spell_tome:GetModifierHealthBonus()
	return self.bonus_health
end

function modifier_item_lia_spell_tome:GetModifierManaBonus()
	return self.bonus_mana
end

function modifier_item_lia_spell_tome:GetModifierBonusStats_Intellect()
	return self.bonus_intelligence
end

function modifier_item_lia_spell_tome:GetModifierSpellAmplify_Percentage()
	return self.bonus_spell_damage_percentage
end
