ragnor_ice_spirit = class({})
LinkLuaModifier("modifier_ragnor_ice_spirit", "heroes/Ragnor/modifier_ragnor_ice_spirit.lua", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_ragnor_ice_spirit_thinker", "heroes/Ragnor/modifier_ragnor_ice_spirit_thinker.lua", LUA_MODIFIER_MOTION_NONE)

--------------------------------------------------------------------------------

function ragnor_ice_spirit:GetIntrinsicModifierName()
	return "modifier_ragnor_ice_spirit"
end
