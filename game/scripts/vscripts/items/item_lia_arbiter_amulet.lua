item_lia_arbiter_amulet = class({})

if IsServer() then require("items/magic_items_util") end

LinkLuaModifier("modifier_item_lia_arbiter_amulet", "items/item_lia_arbiter_amulet", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_item_lia_arbiter_amulet_verdict", "items/item_lia_arbiter_amulet", LUA_MODIFIER_MOTION_NONE)

function item_lia_arbiter_amulet:GetIntrinsicModifierName()
	return "modifier_item_lia_arbiter_amulet"
end

local VERDICT_EFFECT = "particles/custom/items/arbiter_amulet_verdict.vpcf"

function item_lia_arbiter_amulet:CastFilterResult()
	if self:GetCurrentCharges() == 0 then return UF_FAIL_CUSTOM end
	return UF_SUCCESS
end

function item_lia_arbiter_amulet:GetCustomCastError()
	return "#lia_hud_error_item_no_charges"
end

function item_lia_arbiter_amulet:OnSpellStart()
	local caster = self:GetCaster()
	local charges = self:GetCurrentCharges()
	self:SetCurrentCharges(0)

	-- A new verdict replaces the old one
	caster:RemoveModifierByName("modifier_item_lia_arbiter_amulet_verdict")
	caster:AddNewModifier(caster, self, "modifier_item_lia_arbiter_amulet_verdict", {
		duration = self:GetSpecialValueFor("verdict_duration"),
		limit = self:GetSpecialValueFor("verdict_damage") + self:GetSpecialValueFor("verdict_damage_per_charge") * charges,
	})
	caster:EmitSound("Hero_DarkWillow.Bramble.Target")
end

---@class modifier_item_lia_arbiter_amulet:CDOTA_Modifier_Lua
modifier_item_lia_arbiter_amulet = class({})

function modifier_item_lia_arbiter_amulet:IsHidden() return true end
function modifier_item_lia_arbiter_amulet:IsPurgable() return false end
function modifier_item_lia_arbiter_amulet:GetAttributes()
	return MODIFIER_ATTRIBUTE_MULTIPLE + MODIFIER_ATTRIBUTE_PERMANENT
end

function modifier_item_lia_arbiter_amulet:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_STATS_INTELLECT_BONUS,
		MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS,
		MODIFIER_PROPERTY_HEALTH_BONUS,
		MODIFIER_EVENT_ON_ATTACK_LANDED,
		MODIFIER_EVENT_ON_TAKEDAMAGE,
		MODIFIER_EVENT_ON_ABILITY_FULLY_CAST,
	}
end

function modifier_item_lia_arbiter_amulet:OnRefresh()
	local ability = self:GetAbility()
	self.bonus_intelligence = ability:GetSpecialValueFor("bonus_intelligence")
	self.bonus_armor = ability:GetSpecialValueFor("bonus_armor")
	self.bonus_health = ability:GetSpecialValueFor("bonus_health")
	self.damage_return = ability:GetSpecialValueFor("damage_return")
	self.max_charges = ability:GetSpecialValueFor("max_charges")
end

function modifier_item_lia_arbiter_amulet:GetModifierBonusStats_Intellect()
	return self.bonus_intelligence
end

function modifier_item_lia_arbiter_amulet:GetModifierPhysicalArmorBonus()
	return self.bonus_armor
end

function modifier_item_lia_arbiter_amulet:GetModifierHealthBonus()
	return self.bonus_health
end

function modifier_item_lia_arbiter_amulet:OnCreated()
	self:OnRefresh()
	if not IsServer() then return end

	-- Only one item with damage return can be carried, same as in Knight's Shield and Knight's Cuirass
	Timers:CreateTimer(0.01, function()
		if self:IsNull() then return end

		local parent = self:GetParent()
		local ability = self:GetAbility()
		if not ability or not HasDamageReturnItem(parent, ability) then return end

		local swapped = false
		for i = 6, 8 do
			if parent:GetItemInSlot(i) == nil then
				parent:SwapItems(i, ability:GetItemSlot())
				swapped = true
				break
			end
		end
		if not swapped then
			parent:DropItemAtPositionImmediate(ability, parent:GetAbsOrigin())
		end
		SendErrorMessage(parent:GetPlayerOwnerID(), "#lia_hud_error_cant_have_two_items_retdmg")
	end)
end

function modifier_item_lia_arbiter_amulet:OnAbilityFullyCast(event)
	if not IsServer() then return end

	local parent = self:GetParent()
	if event.unit ~= parent or parent:IsIllusion() or not MagicItems.IsCountedSpell(event.ability) then return end

	local ability = self:GetAbility()
	if ability:GetCurrentCharges() < self.max_charges then
		ability:SetCurrentCharges(ability:GetCurrentCharges() + 1)
	end
end

-- Damage return, same rules as Knight's Shield
function modifier_item_lia_arbiter_amulet:OnAttackLanded(event)
	if event.target == self:GetParent() and not event.ranged_attack and not self:GetParent():IsIllusion() then
		self.attack_record = event.record
	end
end

function modifier_item_lia_arbiter_amulet:OnTakeDamage(event)
	local parent = self:GetParent()
	if event.unit ~= parent or self.attack_record ~= event.record then return end
	if parent:PassivesDisabled() then return end

	if parent:HasModifier("modifier_brain_storm_decrepify")
	or parent:HasModifier("modifier_hermit_decrepify")
	or parent:HasModifier("modifier_illusionist_mastery_of_illusions")
	or parent:HasModifier("modifier_decrepify_hero") then
		return
	end

	ApplyDamage({
		victim = event.attacker,
		attacker = parent,
		damage = event.original_damage * self.damage_return * 0.01,
		damage_type = DAMAGE_TYPE_MAGICAL,
		damage_flags = DOTA_DAMAGE_FLAG_REFLECTION,
		ability = self:GetAbility(),
	})
end

-- Everything the hero takes is dealt to the attacker too, until the limit is spent. The stack count is what is left
---@class modifier_item_lia_arbiter_amulet_verdict:CDOTA_Modifier_Lua
modifier_item_lia_arbiter_amulet_verdict = class({})

function modifier_item_lia_arbiter_amulet_verdict:IsHidden() return false end
function modifier_item_lia_arbiter_amulet_verdict:IsPurgable() return false end

function modifier_item_lia_arbiter_amulet_verdict:DeclareFunctions()
	return {
		MODIFIER_EVENT_ON_TAKEDAMAGE,
	}
end

function modifier_item_lia_arbiter_amulet_verdict:GetEffectName()
	return VERDICT_EFFECT
end

function modifier_item_lia_arbiter_amulet_verdict:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end

function modifier_item_lia_arbiter_amulet_verdict:OnCreated(kv)
	if IsServer() then
		self:SetStackCount(kv.limit)
	end
end

function modifier_item_lia_arbiter_amulet_verdict:OnTakeDamage(event)
	local parent = self:GetParent()
	local attacker = event.attacker
	if event.unit ~= parent or not attacker or attacker:IsNull() then return end
	if attacker:GetTeamNumber() == parent:GetTeamNumber() or not attacker:IsAlive() then return end
	-- Returned damage is not returned again
	if bit.band(event.damage_flags, DOTA_DAMAGE_FLAG_REFLECTION) ~= 0 then return end

	local left = self:GetStackCount()
	local damage = math.min(event.damage, left)
	if damage < 1 then return end

	local ability = self:GetAbility()
	if ability and ability:IsNull() then ability = nil end

	left = left - math.floor(damage)
	self:SetStackCount(left)
	ApplyDamage({
		victim = attacker,
		attacker = parent,
		damage = damage,
		damage_type = DAMAGE_TYPE_PURE,
		damage_flags = DOTA_DAMAGE_FLAG_REFLECTION + DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION,
		ability = ability,
	})

	if left <= 0 and not self:IsNull() then
		self:Destroy()
	end
end
