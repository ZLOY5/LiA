keeper_of_secrets_magic_arrows = class({})
LinkLuaModifier("modifier_keeper_of_secrets_magic_arrows_thinker", "heroes/KeeperOfSecrets/modifier_keeper_of_secrets_magic_arrows_thinker.lua", LUA_MODIFIER_MOTION_NONE)

--------------------------------------------------------------------------------

function keeper_of_secrets_magic_arrows:OnSpellStart()
	local caster = self:GetCaster()
	local target = self:GetCursorTarget()
	if target:TriggerSpellAbsorb(self) then
		return
	end

	local count = self:GetSpecialValueFor("arrows")
	local orbs = caster:FindModifierByName("modifier_keeper_of_secrets_arcane_orb")
	if orbs then
		-- The orb of this cast counts too
		orbs:AddOrb()
		count = count + math.floor(orbs:GetStackCount() / self:GetSpecialValueFor("orbs_per_arrow"))
	end

	-- The thinker launches and moves all arrows of this cast
	CreateModifierThinker(caster, self, "modifier_keeper_of_secrets_magic_arrows_thinker",
		{ count = count, target = target:entindex() },
		caster:GetAbsOrigin(), caster:GetTeamNumber(), false)
end
