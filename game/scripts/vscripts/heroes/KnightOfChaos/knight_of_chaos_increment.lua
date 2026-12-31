-- Strength for the living phantoms and a permanent bonus for the summoned ones, see modifier_knight_of_chaos_phantoms
knight_of_chaos_increment = class({})
LinkLuaModifier("modifier_knight_of_chaos_increment", "heroes/KnightOfChaos/modifier_knight_of_chaos_increment.lua", LUA_MODIFIER_MOTION_NONE)

--------------------------------------------------------------------------------

function knight_of_chaos_increment:GetIntrinsicModifierName()
	return "modifier_knight_of_chaos_increment"
end
