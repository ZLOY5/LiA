arch_druid_grove_patronage = class({})
LinkLuaModifier("modifier_arch_druid_grove_patronage", "heroes/ArchDruid/modifier_arch_druid_grove_patronage.lua", LUA_MODIFIER_MOTION_NONE)

--------------------------------------------------------------------------------

function arch_druid_grove_patronage:GetIntrinsicModifierName()
	return "modifier_arch_druid_grove_patronage"
end
