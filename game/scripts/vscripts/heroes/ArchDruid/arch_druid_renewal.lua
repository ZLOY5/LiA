arch_druid_renewal = class({})
LinkLuaModifier("modifier_arch_druid_renewal", "heroes/ArchDruid/modifier_arch_druid_renewal.lua", LUA_MODIFIER_MOTION_NONE)

--------------------------------------------------------------------------------

-- Shown when the ability is pointed at
function arch_druid_renewal:GetCastRange()
	return self:GetSpecialValueFor("radius")
end

--------------------------------------------------------------------------------

function arch_druid_renewal:OnSpellStart()
	local caster = self:GetCaster()
	-- The modifier counts its ticks and ends by itself, the reserve keeps the last tick from being lost
	caster:AddNewModifier(caster, self, "modifier_arch_druid_renewal", {
		duration = self:GetSpecialValueFor("duration") + 0.1,
	})
	EmitSoundOn("Hero_LoneDruid.TrueForm.Cast", caster)
end
