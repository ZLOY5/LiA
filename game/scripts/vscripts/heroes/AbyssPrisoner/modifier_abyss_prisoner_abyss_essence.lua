modifier_abyss_prisoner_abyss_essence = class({})

local RED = "modifier_abyss_prisoner_red_form"
local AVATAR = "modifier_abyss_prisoner_avatar_of_chaos"

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_abyss_essence:IsHidden()
	return true
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_abyss_essence:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_abyss_essence:OnCreated( kv )
	self.hits = 0
	self:OnRefresh(kv)
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_abyss_essence:OnRefresh( kv )
	local ability = self:GetAbility()
	self.armor = ability:GetSpecialValueFor("bonus_armor")
	self.critChance = ability:GetSpecialValueFor("crit_chance")
	self.critDamage = ability:GetSpecialValueFor("crit_damage")
end

--------------------------------------------------------------------------------

-- The Avatar of Chaos has the gifts of both forms
function modifier_abyss_prisoner_abyss_essence:HasForm( isRed )
	local parent = self:GetParent()
	return not parent:PassivesDisabled() and (parent:HasModifier(AVATAR) or parent:HasModifier(RED) == isRed)
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_abyss_essence:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS,
		MODIFIER_PROPERTY_PREATTACK_CRITICALSTRIKE,
		MODIFIER_EVENT_ON_ATTACK_LANDED,
	}
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_abyss_essence:GetModifierPhysicalArmorBonus( params )
	return self:HasForm(false) and self.armor or 0
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_abyss_essence:GetModifierPreAttack_CriticalStrike( params )
	if not IsServer() or not self:HasForm(true) then
		return
	end

	local target = params.target
	if target and target:GetTeamNumber() ~= self:GetParent():GetTeamNumber() and RollPercentage(self.critChance) then
		return self.critDamage
	end
end

--------------------------------------------------------------------------------

-- Heroes and bosses may cause the return swing with every attack, the others with every 20th
function modifier_abyss_prisoner_abyss_essence:OnAttackLanded( params )
	local parent = self:GetParent()
	if not IsServer() or params.target ~= parent or parent:IsIllusion() or not self:HasForm(false) then
		return
	end

	local attacker = params.attacker
	if not attacker or attacker:IsNull() or attacker:GetTeamNumber() == parent:GetTeamNumber() then
		return
	end

	local ability = self:GetAbility()
	local isSwing
	if attacker:IsRealHero() or attacker:IsBoss() or attacker:IsMegaboss() then
		isSwing = RollPercentage(ability:GetSpecialValueFor("return_chance"))
	else
		self.hits = self.hits + 1
		isSwing = self.hits >= ability:GetSpecialValueFor("return_hits")
		if isSwing then
			self.hits = 0
		end
	end

	local bond = isSwing and parent:FindAbilityByName("abyss_prisoner_blood_bond")
	if bond then
		bond:Swing(ability:GetSpecialValueFor("return_strength_damage"))
	end
end
