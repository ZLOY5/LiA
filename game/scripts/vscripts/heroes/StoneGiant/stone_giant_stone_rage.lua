stone_giant_stone_rage = class({})
LinkLuaModifier("modifier_stone_giant_stone_rage", "heroes/StoneGiant/modifier_stone_giant_stone_rage.lua", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_stone_giant_stone_rage_armor", "heroes/StoneGiant/modifier_stone_giant_stone_rage_armor.lua", LUA_MODIFIER_MOTION_NONE)

--------------------------------------------------------------------------------

function stone_giant_stone_rage:GetCastRange()
	return self:GetSpecialValueFor("radius")
end

--------------------------------------------------------------------------------

function stone_giant_stone_rage:OnSpellStart()
	local caster = self:GetCaster()
	EmitSoundOn("Tiny.Grow", caster)
	caster:AddNewModifier(caster, self, "modifier_stone_giant_stone_rage", {
		duration = self:GetSpecialValueFor("rage_duration"),
	})
end
