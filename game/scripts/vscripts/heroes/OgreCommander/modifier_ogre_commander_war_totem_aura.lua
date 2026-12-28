-- On allies near the totem: less damage taken
modifier_ogre_commander_war_totem_aura = class({})

--------------------------------------------------------------------------------

function modifier_ogre_commander_war_totem_aura:IsHidden()
	return false
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_war_totem_aura:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_war_totem_aura:GetEffectName()
	return "particles/units/heroes/hero_sven/sven_warcry_buff.vpcf"
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_war_totem_aura:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_war_totem_aura:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE,
	}
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_war_totem_aura:GetModifierIncomingDamage_Percentage( params )
	local ability = self:GetAbility()
	if not ability or ability:IsNull() then
		return 0
	end

	local reduction = ability:GetSpecialValueFor("damage_reduction")

	if not IsServer() then
		return -reduction
	end

	-- Battle Unity makes all totems of its owner stronger
	local caster = ability:GetCaster()
	local unity = caster and caster:FindModifierByName("modifier_ogre_commander_battle_unity")
	if unity and unity:GetAbility() then
		reduction = reduction * unity:GetAbility():GetSpecialValueFor("totem_multiplier")
	end

	return -reduction
end
