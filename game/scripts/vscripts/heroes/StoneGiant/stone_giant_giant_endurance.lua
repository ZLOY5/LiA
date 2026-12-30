stone_giant_giant_endurance = class({})
LinkLuaModifier("modifier_stone_giant_giant_endurance", "heroes/StoneGiant/modifier_stone_giant_giant_endurance.lua", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_stone_giant_giant_endurance_buff", "heroes/StoneGiant/modifier_stone_giant_giant_endurance_buff.lua", LUA_MODIFIER_MOTION_NONE)

--------------------------------------------------------------------------------

function stone_giant_giant_endurance:GetIntrinsicModifierName()
	return "modifier_stone_giant_giant_endurance"
end
