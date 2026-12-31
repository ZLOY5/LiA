-- Passive, depends on the form: armor and a return swing or critical strikes
abyss_prisoner_abyss_essence = class({})
LinkLuaModifier("modifier_abyss_prisoner_abyss_essence", "heroes/AbyssPrisoner/modifier_abyss_prisoner_abyss_essence.lua", LUA_MODIFIER_MOTION_NONE)

--------------------------------------------------------------------------------

function abyss_prisoner_abyss_essence:GetIntrinsicModifierName()
	return "modifier_abyss_prisoner_abyss_essence"
end
