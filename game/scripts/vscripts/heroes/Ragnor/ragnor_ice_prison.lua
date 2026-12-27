ragnor_ice_prison = class({})
LinkLuaModifier("modifier_ragnor_ice_prison_thinker", "heroes/Ragnor/modifier_ragnor_ice_prison_thinker.lua", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_ragnor_push", "heroes/Ragnor/modifier_ragnor_push.lua", LUA_MODIFIER_MOTION_NONE)

--------------------------------------------------------------------------------

function ragnor_ice_prison:GetCastRange()
	return self:GetSpecialValueFor("radius")
end

--------------------------------------------------------------------------------

function ragnor_ice_prison:OnSpellStart()
	local caster = self:GetCaster()

	CreateModifierThinker(caster, self, "modifier_ragnor_ice_prison_thinker",
		{ duration = self:GetSpecialValueFor("duration") },
		caster:GetAbsOrigin(), caster:GetTeamNumber(), false)
	EmitSoundOn("Hero_Ancient_Apparition.IceVortex.TI8", caster)
end
