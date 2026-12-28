ogre_commander_ogre_armor = class({})
LinkLuaModifier("modifier_ogre_commander_ogre_armor", "heroes/OgreCommander/modifier_ogre_commander_ogre_armor.lua", LUA_MODIFIER_MOTION_NONE)
-- The knockback of Ice Giant: it already works with barrels and with the way finding of wave creeps
LinkLuaModifier("modifier_ragnor_push", "heroes/Ragnor/modifier_ragnor_push.lua", LUA_MODIFIER_MOTION_NONE)

--------------------------------------------------------------------------------

function ogre_commander_ogre_armor:GetIntrinsicModifierName()
	return "modifier_ogre_commander_ogre_armor"
end
