arch_druid_natural_bulwark = class({})
LinkLuaModifier("modifier_arch_druid_natural_bulwark", "heroes/ArchDruid/modifier_arch_druid_natural_bulwark.lua", LUA_MODIFIER_MOTION_NONE)

--------------------------------------------------------------------------------

function arch_druid_natural_bulwark:OnSpellStart()
	local caster = self:GetCaster()
	local target = self:GetCursorTarget()
	-- The modifier counts its ticks and ends by itself, the reserve keeps the last tick from being lost
	target:AddNewModifier(caster, self, "modifier_arch_druid_natural_bulwark", {
		duration = self:GetSpecialValueFor("duration") + 0.1,
	})
	EmitSoundOn("Hero_Treant.LivingArmor.Cast", caster)
	EmitSoundOn("Hero_Treant.LivingArmor.Target", target)
end
