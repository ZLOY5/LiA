item_lia_orb_of_venom = class({})

LinkLuaModifier("modifier_item_lia_orb_of_venom", "items/item_lia_orb_of_venom", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_item_lia_poison", "items/modifiers/modifier_item_lia_poison", LUA_MODIFIER_MOTION_NONE)

function item_lia_orb_of_venom:GetIntrinsicModifierName()
	return "modifier_item_lia_orb_of_venom"
end

---@class modifier_item_lia_orb_of_venom:CDOTA_Modifier_Lua
modifier_item_lia_orb_of_venom = class({})

function modifier_item_lia_orb_of_venom:IsHidden() return true end
function modifier_item_lia_orb_of_venom:IsPurgable() return false end
function modifier_item_lia_orb_of_venom:GetAttributes()
	return MODIFIER_ATTRIBUTE_MULTIPLE + MODIFIER_ATTRIBUTE_PERMANENT
end

function modifier_item_lia_orb_of_venom:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_PROCATTACK_FEEDBACK,
	}
end

-- Not a unique attack modifier, so it works together with orbs. Melee heroes only
function modifier_item_lia_orb_of_venom:GetModifierProcAttack_Feedback(params)
	if not IsServer() then return end

	local parent = self:GetParent()
	if parent:GetAttackCapability() ~= DOTA_UNIT_CAP_MELEE_ATTACK then return end
	-- Dromandon Axe has a stronger version of the same poison
	if parent:HasModifier("modifier_item_lia_dromandon_axe") then return end

	local ability = self:GetAbility()
	ApplyItemPoison(
		parent,
		params.target,
		ability,
		ability:GetSpecialValueFor("poison_attributes_percentage"),
		ability:GetSpecialValueFor("poison_duration")
	)
end
