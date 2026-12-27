ragnor_sacrifice = class({})
LinkLuaModifier("modifier_ragnor_sacrifice", "heroes/Ragnor/modifier_ragnor_sacrifice.lua", LUA_MODIFIER_MOTION_NONE)

--------------------------------------------------------------------------------

function ragnor_sacrifice:OnSpellStart()
	local caster = self:GetCaster()
	local target = self:GetCursorTarget()

	if not target or target:TriggerSpellAbsorb(self) then
		return
	end

	target:AddNewModifier(caster, self, "modifier_ragnor_sacrifice", { duration = self:GetSpecialValueFor("duration") })
	-- Both sounds that Invoker's Cold Snap has when it is cast
	EmitSoundOn("Hero_Invoker.ColdSnap.Cast", caster)
	EmitSoundOn("Hero_Invoker.ColdSnap", target)
end
