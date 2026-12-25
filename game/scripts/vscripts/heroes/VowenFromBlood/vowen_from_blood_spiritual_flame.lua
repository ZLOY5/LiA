vowen_from_blood_spiritual_flame = class({})
LinkLuaModifier("modifier_vowen_from_blood_spiritual_flame","heroes/VowenFromBlood/modifier_vowen_from_blood_spiritual_flame.lua",LUA_MODIFIER_MOTION_NONE)

function vowen_from_blood_spiritual_flame:OnSpellStart()
	self:GetCursorTarget():AddNewModifier(self:GetCaster(),self,"modifier_vowen_from_blood_spiritual_flame",{duration = self:GetSpecialValueFor("duration")})
	EmitSoundOn("Hero_EmberSpirit.FireRemnant.Activate",self:GetCursorTarget())
end