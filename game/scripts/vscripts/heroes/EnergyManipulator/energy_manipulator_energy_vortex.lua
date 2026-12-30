energy_manipulator_energy_vortex = class({})
LinkLuaModifier("modifier_energy_manipulator_energy_vortex_thinker", "heroes/EnergyManipulator/modifier_energy_manipulator_energy_vortex_thinker.lua", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_energy_manipulator_energy_vortex", "heroes/EnergyManipulator/modifier_energy_manipulator_energy_vortex.lua", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_ragnor_push", "heroes/Ragnor/modifier_ragnor_push.lua", LUA_MODIFIER_MOTION_NONE)

--------------------------------------------------------------------------------

function energy_manipulator_energy_vortex:GetAOERadius()
	return self:GetSpecialValueFor("radius")
end

--------------------------------------------------------------------------------

function energy_manipulator_energy_vortex:OnSpellStart()
	local caster = self:GetCaster()
	local point = GetGroundPosition(self:GetCursorPosition(), caster)
	CreateModifierThinker(caster, self, "modifier_energy_manipulator_energy_vortex_thinker",
		{ duration = self:GetSpecialValueFor("duration") }, point, caster:GetTeamNumber(), false)
end
