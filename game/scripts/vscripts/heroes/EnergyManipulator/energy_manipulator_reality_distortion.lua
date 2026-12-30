energy_manipulator_reality_distortion = class({})
LinkLuaModifier("modifier_energy_manipulator_reality_distortion_thinker", "heroes/EnergyManipulator/modifier_energy_manipulator_reality_distortion_thinker.lua", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_energy_manipulator_reality_distortion", "heroes/EnergyManipulator/modifier_energy_manipulator_reality_distortion.lua", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_ragnor_push", "heroes/Ragnor/modifier_ragnor_push.lua", LUA_MODIFIER_MOTION_NONE)

--------------------------------------------------------------------------------

function energy_manipulator_reality_distortion:GetAOERadius()
	return self:GetSpecialValueFor("radius")
end

--------------------------------------------------------------------------------

function energy_manipulator_reality_distortion:OnSpellStart()
	local caster = self:GetCaster()
	local point = GetGroundPosition(self:GetCursorPosition(), caster)
	CreateModifierThinker(caster, self, "modifier_energy_manipulator_reality_distortion_thinker",
		{ duration = self:GetSpecialValueFor("duration") }, point, caster:GetTeamNumber(), false)
end
