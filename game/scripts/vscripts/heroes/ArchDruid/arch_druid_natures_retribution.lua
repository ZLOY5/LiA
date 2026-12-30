arch_druid_natures_retribution = class({})
LinkLuaModifier("modifier_arch_druid_natures_retribution", "heroes/ArchDruid/modifier_arch_druid_natures_retribution.lua", LUA_MODIFIER_MOTION_NONE)

--------------------------------------------------------------------------------

-- Shown when the ability is pointed at
function arch_druid_natures_retribution:GetCastRange()
	return self:GetSpecialValueFor("radius")
end

--------------------------------------------------------------------------------

function arch_druid_natures_retribution:OnSpellStart()
	local caster = self:GetCaster()
	-- The modifier counts its ticks and ends by itself, the reserve keeps the last tick from being lost
	caster:AddNewModifier(caster, self, "modifier_arch_druid_natures_retribution", {
		duration = self:GetSpecialValueFor("duration") + 0.1,
	})
	EmitSoundOn("Hero_LoneDruid.SpiritLink.Cast", caster)
end
