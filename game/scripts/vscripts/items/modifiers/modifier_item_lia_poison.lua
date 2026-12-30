-- Poison of Orb of Venom and Dromandon Axe, applied by ApplyItemPoison() in utils.lua
---@class modifier_item_lia_poison:CDOTA_Modifier_Lua
modifier_item_lia_poison = class({})

function modifier_item_lia_poison:IsHidden() return false end
function modifier_item_lia_poison:IsDebuff() return true end
function modifier_item_lia_poison:IsPurgable() return true end
-- Every hero has one poison of its own on a target
function modifier_item_lia_poison:GetAttributes() return MODIFIER_ATTRIBUTE_MULTIPLE end

function modifier_item_lia_poison:OnCreated(kv)
	if not IsServer() then return end

	self:Prolong(kv.attributes_percentage, kv.ticks)
	self:StartIntervalThink(1)
end

-- The time to the next tick is kept, so fast attacks do not delay the damage
function modifier_item_lia_poison:Prolong(attributes_percentage, ticks)
	self.attributes_percentage = attributes_percentage
	self.ticks = ticks
end

function modifier_item_lia_poison:OnIntervalThink()
	local caster = self:GetCaster()
	if not caster or caster:IsNull() then
		self:Destroy()
		return
	end

	-- The damage can kill the target and remove this modifier
	self.ticks = self.ticks - 1
	local is_last = self.ticks <= 0

	local ability = self:GetAbility()
	if ability and ability:IsNull() then ability = nil end

	ApplyDamage({
		victim = self:GetParent(),
		attacker = caster,
		damage = GetAttributesSum(caster) * self.attributes_percentage * 0.01,
		damage_type = DAMAGE_TYPE_MAGICAL,
		ability = ability,
	})

	if is_last and not self:IsNull() then
		self:Destroy()
	end
end

function modifier_item_lia_poison:GetEffectName()
	return "particles/units/heroes/hero_viper/viper_poison_debuff.vpcf"
end

function modifier_item_lia_poison:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end
