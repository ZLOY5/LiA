stone_giant_power_dash = class({})
LinkLuaModifier("modifier_stone_giant_power_dash", "heroes/StoneGiant/modifier_stone_giant_power_dash.lua", LUA_MODIFIER_MOTION_HORIZONTAL)

--------------------------------------------------------------------------------

function stone_giant_power_dash:OnSpellStart()
	local caster = self:GetCaster()
	local way = self:GetCursorPosition() - caster:GetAbsOrigin()
	way.z = 0

	local distance = way:Length2D()
	local direction = distance >= 1 and way:Normalized() or caster:GetForwardVector()

	EmitSoundOn("Ability.TossThrow", caster)
	caster:AddNewModifier(caster, self, "modifier_stone_giant_power_dash", {
		distance = distance,
		x = direction.x,
		y = direction.y,
	})
end
