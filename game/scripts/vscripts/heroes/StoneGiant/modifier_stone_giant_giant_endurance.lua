-- Every attack that hits Stone Giant may give him one more stack of the buff
modifier_stone_giant_giant_endurance = class({})

--------------------------------------------------------------------------------

function modifier_stone_giant_giant_endurance:IsHidden()
	return true
end

--------------------------------------------------------------------------------

function modifier_stone_giant_giant_endurance:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_stone_giant_giant_endurance:DeclareFunctions()
	return {
		MODIFIER_EVENT_ON_ATTACK_LANDED,
	}
end

--------------------------------------------------------------------------------

function modifier_stone_giant_giant_endurance:OnAttackLanded( params )
	if not IsServer() then return end

	local parent = self:GetParent()
	if params.target ~= parent or not parent:IsAlive() or parent:IsIllusion() or parent:PassivesDisabled() then return end
	if params.attacker:GetTeamNumber() == parent:GetTeamNumber() then return end

	local ability = self:GetAbility()
	if RollPercentage(ability:GetSpecialValueFor("chance")) then
		parent:AddNewModifier(parent, ability, "modifier_stone_giant_giant_endurance_buff", {
			duration = ability:GetSpecialValueFor("duration"),
		})
	end
end
