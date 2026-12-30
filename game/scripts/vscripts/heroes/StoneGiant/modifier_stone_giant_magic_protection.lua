-- Less magic damage. When an enemy casts a spell near Stone Giant or on him, a wave flies at that enemy,
-- and a spell aimed at Stone Giant himself does not work on him.
modifier_stone_giant_magic_protection = class({})

local REFLECT_PARTICLE = "particles/items3_fx/lotus_orb_reflect.vpcf"
-- A spell with a projectile is blocked when it arrives, which is later than the cast
local BLOCK_TIME = 3

--------------------------------------------------------------------------------

function modifier_stone_giant_magic_protection:IsHidden()
	return true
end

--------------------------------------------------------------------------------

function modifier_stone_giant_magic_protection:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_stone_giant_magic_protection:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BONUS,
		MODIFIER_PROPERTY_ABSORB_SPELL,
		MODIFIER_EVENT_ON_ABILITY_FULLY_CAST,
	}
end

--------------------------------------------------------------------------------

function modifier_stone_giant_magic_protection:GetModifierMagicalResistanceBonus()
	local ability = self:GetAbility()
	if not ability or ability:IsNull() or self:GetParent():PassivesDisabled() then
		return 0
	end
	return ability:GetSpecialValueFor("magic_resistance")
end

--------------------------------------------------------------------------------

function modifier_stone_giant_magic_protection:IsReady()
	local parent = self:GetParent()
	return self:GetAbility():IsCooldownReady() and parent:IsAlive()
		and not parent:IsIllusion() and not parent:PassivesDisabled()
end

--------------------------------------------------------------------------------

-- Asked by a spell that is about to work on Stone Giant, before or after OnAbilityFullyCast
function modifier_stone_giant_magic_protection:GetAbsorbSpell( params )
	if not IsServer() or not params.ability then return 0 end

	local caster = params.ability:GetCaster()
	if not caster or caster:IsNull() or caster:GetTeamNumber() == self:GetParent():GetTeamNumber() then
		return 0
	end

	local blocked = self.blocked
	if blocked and blocked.index == params.ability:entindex() and GameRules:GetGameTime() <= blocked.time then
		self.blocked = nil
		return 1
	end
	if self:IsReady() then
		self:React(caster)
		return 1
	end
	return 0
end

--------------------------------------------------------------------------------

function modifier_stone_giant_magic_protection:OnAbilityFullyCast( params )
	if not IsServer() then return end

	local parent = self:GetParent()
	local enemy = params.unit
	local spell = params.ability
	if not enemy or enemy:IsNull() or enemy:GetTeamNumber() == parent:GetTeamNumber() then return end
	if not spell or spell:IsNull() or spell:IsItem() or not self:IsReady() then return end

	local isTarget = params.target == parent
	local distance = (enemy:GetAbsOrigin() - parent:GetAbsOrigin()):Length2D()
	if not isTarget and distance > self:GetAbility():GetSpecialValueFor("reaction_radius") then return end

	if isTarget then
		self.blocked = { index = spell:entindex(), time = GameRules:GetGameTime() + BLOCK_TIME }
	end
	self:React(enemy)
end

--------------------------------------------------------------------------------

function modifier_stone_giant_magic_protection:React( enemy )
	local parent = self:GetParent()
	local ability = self:GetAbility()
	ability:StartCooldown(ability:GetEffectiveCooldown(ability:GetLevel() - 1))

	local particle = ParticleManager:CreateParticle(REFLECT_PARTICLE, PATTACH_CUSTOMORIGIN, parent)
	ParticleManager:SetParticleControlEnt(particle, 0, parent, PATTACH_POINT_FOLLOW, "attach_hitloc", parent:GetAbsOrigin(), true)
	ParticleManager:ReleaseParticleIndex(particle)
	EmitSoundOn("Hero_Tiny.Toss.Target", parent)

	Timers:CreateTimer(ability:GetSpecialValueFor("wave_delay"), function()
		if ability:IsNull() or enemy:IsNull() or parent:IsNull() then return end
		ability:LaunchWave(enemy)
	end)
end
