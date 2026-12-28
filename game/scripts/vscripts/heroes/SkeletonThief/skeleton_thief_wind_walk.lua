---@class skeleton_thief_wind_walk:CDOTA_Ability_Lua
skeleton_thief_wind_walk = class({})
LinkLuaModifier("modifier_skeleton_thief_wind_walk", "heroes/SkeletonThief/skeleton_thief_wind_walk.lua", LUA_MODIFIER_MOTION_NONE)

function skeleton_thief_wind_walk:OnSpellStart()
	local caster = self:GetCaster()

	caster:EmitSound("Hero_BountyHunter.WindWalk")

	local particle = ParticleManager:CreateParticle("particles/units/heroes/hero_bounty_hunter/bounty_hunter_windwalk.vpcf", PATTACH_ABSORIGIN, caster)
	ParticleManager:ReleaseParticleIndex(particle)

	caster:AddNewModifier(caster, self, "modifier_skeleton_thief_wind_walk", { duration = self:GetSpecialValueFor("duration") })
end

--------------------------------------------------------------------------------

---@class modifier_skeleton_thief_wind_walk:CDOTA_Modifier_Lua
modifier_skeleton_thief_wind_walk = class({})

-- The buff bar shows modifier_invisible instead
function modifier_skeleton_thief_wind_walk:IsHidden()		return true end
function modifier_skeleton_thief_wind_walk:IsDebuff()		return false end
function modifier_skeleton_thief_wind_walk:IsPurgable()		return false end
function modifier_skeleton_thief_wind_walk:GetAttributes()	return MODIFIER_ATTRIBUTE_IGNORE_INVULNERABLE end

function modifier_skeleton_thief_wind_walk:GetEffectName()
	return "particles/units/heroes/hero_bounty_hunter/bounty_hunter_windwalk.vpcf"
end

function modifier_skeleton_thief_wind_walk:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end

function modifier_skeleton_thief_wind_walk:OnCreated()
	local ability = self:GetAbility()
	self.bonus_movespeed = ability:GetSpecialValueFor("bonus_movespeed")
	self.bonus_damage = ability:GetSpecialValueFor("bonus_damage")
	self.cleave_percent = ability:GetSpecialValueFor("cleave_percent")
	self.cleave_radius = ability:GetSpecialValueFor("cleave_radius")

	if not IsServer() then return end

	-- Dota's own invisibility look, the same as the Potion of Invisibility gives
	local parent = self:GetParent()
	parent:AddNewModifier(parent, ability, "modifier_invisible", { duration = ability:GetSpecialValueFor("duration") })
end

function modifier_skeleton_thief_wind_walk:OnRefresh()
	self:OnCreated()
end

function modifier_skeleton_thief_wind_walk:OnDestroy()
	if not IsServer() then return end

	-- The hero could walk through units, so he may end up inside one
	local parent = self:GetParent()
	parent:RemoveModifierByName("modifier_invisible")
	FindClearSpaceForUnit_IgnoreNeverMove(parent, parent:GetAbsOrigin(), true)
end

function modifier_skeleton_thief_wind_walk:CheckState()
	return {
		[MODIFIER_STATE_INVISIBLE] = true,
		[MODIFIER_STATE_NO_UNIT_COLLISION] = true,
	}
end

function modifier_skeleton_thief_wind_walk:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
		MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE,
		MODIFIER_EVENT_ON_ATTACK_LANDED,
		MODIFIER_EVENT_ON_ABILITY_EXECUTED,
	}
end

function modifier_skeleton_thief_wind_walk:GetModifierMoveSpeedBonus_Percentage()
	return self.bonus_movespeed
end

-- Part of the attack damage, so critical strikes multiply it
function modifier_skeleton_thief_wind_walk:GetModifierPreAttack_BonusDamage()
	return self.bonus_damage
end

-- The damage of this attack is already calculated here, so the bonus works for one hit only
function modifier_skeleton_thief_wind_walk:OnAttackLanded(params)
	if not IsServer() then return end

	local parent = self:GetParent()
	if params.attacker ~= parent then return end

	local target = params.target
	if target and target:GetTeamNumber() ~= parent:GetTeamNumber() then
		self:PlayHitEffect(target)
		self:Splash(target, params.damage * self.cleave_percent / 100)
	end

	self:Destroy()
end

-- Same damage type as Blood Moon's cleave, but around the target and not only in front of the hero.
-- Plain damage, so it triggers no attack effects
function modifier_skeleton_thief_wind_walk:Splash(target, damage)
	local parent = self:GetParent()
	local enemies = FindUnitsInRadius(parent:GetTeamNumber(), target:GetAbsOrigin(), nil, self.cleave_radius,
		DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES,
		FIND_CLOSEST, false)

	for _, enemy in ipairs(enemies) do
		if enemy ~= target then
			ApplyDamage({
				victim = enemy,
				attacker = parent,
				damage = damage,
				damage_type = DAMAGE_TYPE_PHYSICAL,
				damage_flags = DOTA_DAMAGE_FLAG_IGNORES_PHYSICAL_ARMOR + DOTA_DAMAGE_FLAG_NO_SPELL_LIFESTEAL + DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION,
				ability = self:GetAbility(),
			})
		end
	end
end

-- Wraith King's Mortal Strike, only the burst and the sparks: the full effect also shows a heal, which this hit doesn't give
function modifier_skeleton_thief_wind_walk:PlayHitEffect(target)
	local parent = self:GetParent()

	for _, name in ipairs({ "skeletonking_mortalstrike_explosion", "skeletonking_mortalstrike_b" }) do
		local particle = ParticleManager:CreateParticle("particles/units/heroes/hero_skeletonking/" .. name .. ".vpcf", PATTACH_CUSTOMORIGIN, nil)
		ParticleManager:SetParticleControl(particle, 0, parent:GetAbsOrigin())
		ParticleManager:SetParticleControl(particle, 2, target:GetAbsOrigin())
		ParticleManager:ReleaseParticleIndex(particle)
	end

	target:EmitSound("Hero_SkeletonKing.CriticalStrike")
end

function modifier_skeleton_thief_wind_walk:OnAbilityExecuted(params)
	if not IsServer() then return end

	if params.unit == self:GetParent() and params.ability ~= self:GetAbility() then
		self:Destroy()
	end
end
