ogre_commander_battle_unity = class({})
LinkLuaModifier("modifier_ogre_commander_battle_unity", "heroes/OgreCommander/modifier_ogre_commander_battle_unity.lua", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_ogre_commander_battle_unity_ally", "heroes/OgreCommander/modifier_ogre_commander_battle_unity_ally.lua", LUA_MODIFIER_MOTION_NONE)

--------------------------------------------------------------------------------

function ogre_commander_battle_unity:GetCastRange()
	return self:GetSpecialValueFor("radius")
end

--------------------------------------------------------------------------------

function ogre_commander_battle_unity:OnSpellStart()
	local caster = self:GetCaster()

	caster:AddNewModifier(caster, self, "modifier_ogre_commander_battle_unity", {
		duration = self:GetSpecialValueFor("duration"),
	})

	local particle = ParticleManager:CreateParticle("particles/units/heroes/hero_sven/sven_spell_warcry.vpcf", PATTACH_ABSORIGIN_FOLLOW, caster)
	ParticleManager:ReleaseParticleIndex(particle)
	EmitSoundOn("Hero_Sven.WarCry", caster)
end
