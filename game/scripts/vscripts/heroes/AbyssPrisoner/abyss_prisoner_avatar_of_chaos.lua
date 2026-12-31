abyss_prisoner_avatar_of_chaos = class({})
LinkLuaModifier("modifier_abyss_prisoner_avatar_of_chaos", "heroes/AbyssPrisoner/modifier_abyss_prisoner_avatar_of_chaos.lua", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_ragnor_push", "heroes/Ragnor/modifier_ragnor_push.lua", LUA_MODIFIER_MOTION_NONE)

--------------------------------------------------------------------------------

function abyss_prisoner_avatar_of_chaos:OnSpellStart()
	local caster = self:GetCaster()
	caster:AddNewModifier(caster, self, "modifier_abyss_prisoner_avatar_of_chaos", { duration = self:GetSpecialValueFor("duration") })
	EmitSoundOn("Hero_Sven.GodsStrength", caster)

	local bond = caster:FindAbilityByName("abyss_prisoner_blood_bond")
	if bond then
		bond:Swing()
	end
end
