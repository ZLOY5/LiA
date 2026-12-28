---@class skeleton_thief_fury:CDOTA_Ability_Lua
skeleton_thief_fury = class({})
LinkLuaModifier("modifier_skeleton_thief_fury", "heroes/SkeletonThief/skeleton_thief_fury.lua", LUA_MODIFIER_MOTION_NONE)

function skeleton_thief_fury:OnSpellStart()
	local caster = self:GetCaster()

	caster:AddNewModifier(caster, self, "modifier_skeleton_thief_fury", { duration = self:GetSpecialValueFor("duration") })

	-- Removes debuffs only
	caster:Purge(false, true, false, false, false)
end

--------------------------------------------------------------------------------

---@class modifier_skeleton_thief_fury:CDOTA_Modifier_Lua
modifier_skeleton_thief_fury = class({})

function modifier_skeleton_thief_fury:IsHidden()		return false end
function modifier_skeleton_thief_fury:IsDebuff()		return false end
function modifier_skeleton_thief_fury:IsPurgable()		return false end
function modifier_skeleton_thief_fury:GetAttributes()	return MODIFIER_ATTRIBUTE_IGNORE_INVULNERABLE end

function modifier_skeleton_thief_fury:GetEffectName()
	return "particles/units/heroes/hero_skeletonking/wraith_king_ghosts_ambient.vpcf"
end

function modifier_skeleton_thief_fury:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end

function modifier_skeleton_thief_fury:OnCreated()
	self.bonus_attackspeed = self:GetAbility():GetSpecialValueFor("bonus_attackspeed")
end

function modifier_skeleton_thief_fury:OnRefresh()
	self:OnCreated()
end

function modifier_skeleton_thief_fury:CheckState()
	return {
		[MODIFIER_STATE_INVULNERABLE] = true,
	}
end

function modifier_skeleton_thief_fury:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,
	}
end

function modifier_skeleton_thief_fury:GetModifierAttackSpeedBonus_Constant()
	return self.bonus_attackspeed
end
