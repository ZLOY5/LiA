-- Innate: the orbs themselves are the stacks of the modifier, other abilities work with it
keeper_of_secrets_arcane_orb = class({})
LinkLuaModifier("modifier_keeper_of_secrets_arcane_orb", "heroes/KeeperOfSecrets/modifier_keeper_of_secrets_arcane_orb.lua", LUA_MODIFIER_MOTION_NONE)

--------------------------------------------------------------------------------

function keeper_of_secrets_arcane_orb:GetIntrinsicModifierName()
	return "modifier_keeper_of_secrets_arcane_orb"
end
