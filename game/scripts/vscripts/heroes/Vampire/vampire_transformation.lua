---@class vampire_transformation:CDOTA_Ability_Lua
vampire_transformation = class({})
LinkLuaModifier("modifier_vampire_transformation", "heroes/Vampire/vampire_transformation.lua", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_vampire_transformation_regen", "heroes/Vampire/modifier_vampire_transformation_regen.lua", LUA_MODIFIER_MOTION_NONE)

function vampire_transformation:OnSpellStart()
	local caster = self:GetCaster()
	local duration = self:GetSpecialValueFor("duration")

	caster:EmitSound("Hero_Terrorblade.Metamorphosis")

	caster:AddNewModifier(caster, self, "modifier_vampire_transformation", { duration = duration })

	self:DealInitialDamage()

	caster:AddNewModifier(caster, self, "modifier_vampire_transformation_regen", { duration = duration })
end

-- Тратит все пункты жажды и наносит за них урон вокруг героя
function vampire_transformation:DealInitialDamage()
	local caster = self:GetCaster()
	local damage = self:GetSpecialValueFor("tp_transformation_dmg_mult") * (caster.thirst_points or 0)

	if caster.thirst_points then
		caster.thirst_points = 0

		local lifesteal = caster:FindModifierByName("modifier_vampire_lifesteal")
		if lifesteal then
			lifesteal:SetStackCount(0)
		end
	end

	local targets = FindUnitsInRadius(
		caster:GetTeamNumber(),
		caster:GetAbsOrigin(),
		nil,
		self:GetSpecialValueFor("init_dmg_aoe"),
		DOTA_UNIT_TARGET_TEAM_ENEMY,
		DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		DOTA_UNIT_TARGET_FLAG_INVULNERABLE,
		FIND_ANY_ORDER,
		false
	)

	for _, unit in pairs(targets) do
		ApplyDamage({
			victim = unit,
			attacker = caster,
			damage = damage,
			damage_type = DAMAGE_TYPE_MAGICAL,
			ability = self,
		})
	end
end

--------------------------------------------------------------------------------

---@class modifier_vampire_transformation:CDOTA_Modifier_Lua
modifier_vampire_transformation = class({})

function modifier_vampire_transformation:IsHidden()		return false end
function modifier_vampire_transformation:IsDebuff()		return false end
function modifier_vampire_transformation:IsPurgable()	return false end
function modifier_vampire_transformation:AllowIllusionDuplicate()	return true end
function modifier_vampire_transformation:GetAttributes()	return MODIFIER_ATTRIBUTE_IGNORE_INVULNERABLE end

function modifier_vampire_transformation:GetEffectName()
	return "particles/units/heroes/hero_terrorblade/terrorblade_metamorphosis.vpcf"
end

function modifier_vampire_transformation:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end

function modifier_vampire_transformation:UpdateValues()
	local ability = self:GetAbility()
	if not ability then return end

	self.bonus_range = ability:GetSpecialValueFor("bonus_range")
	self.bonus_health = ability:GetSpecialValueFor("bonus_health")
	self.base_attack_time = ability:GetSpecialValueFor("base_attack_time")
	self.bonus_movement_speed = ability:GetSpecialValueFor("bonus_movement_speed")
	self.aoe_dmg_radius = ability:GetSpecialValueFor("aoe_dmg_radius")
	self.tp_aoe_dmg_mult = ability:GetSpecialValueFor("tp_aoe_dmg_mult")
	self.tp_attack_heal_mult = ability:GetSpecialValueFor("tp_attack_heal_mult")
end

function modifier_vampire_transformation:OnCreated()
	self:UpdateValues()

	if not IsServer() then return end

	local parent = self:GetParent()
	parent:Stop()

	-- Превращаем героя в бойца дальнего боя, прежний тип атаки вернём в OnDestroy
	self.attack_capability = parent:GetAttackCapability()
	parent:SetRangedProjectileName("particles/units/heroes/hero_visage/visage_familiar_base_attack.vpcf")
	parent:SetAttackCapability(DOTA_UNIT_CAP_RANGED_ATTACK)

	local particle = ParticleManager:CreateParticle("particles/units/heroes/hero_visage/visage_ambient.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
	self:AddParticle(particle, false, false, -1, false, false)
end

function modifier_vampire_transformation:OnRefresh()
	self:UpdateValues()
end

function modifier_vampire_transformation:OnDestroy()
	if not IsServer() then return end

	local parent = self:GetParent()
	parent:Stop()
	parent:SetAttackCapability(self.attack_capability)
end

function modifier_vampire_transformation:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_MODEL_CHANGE,
		MODIFIER_PROPERTY_ATTACK_RANGE_BONUS,
		MODIFIER_PROPERTY_HEALTH_BONUS,
		MODIFIER_PROPERTY_BASE_ATTACK_TIME_CONSTANT,
		MODIFIER_PROPERTY_MOVESPEED_BONUS_CONSTANT,
		MODIFIER_EVENT_ON_ATTACK_LANDED,
	}
end

-- Модель меняется через модификатор, чтобы Дота сама прятала предметы героя и возвращала их после ульты
function modifier_vampire_transformation:GetModifierModelChange()
	return "models/heroes/visage/visage_familiar.vmdl"
end

-- Низкий приоритет, чтобы превращения врагов (лягушка, овца) были видны поверх ульты
function modifier_vampire_transformation:GetPriority()
	return MODIFIER_PRIORITY_LOW
end

function modifier_vampire_transformation:GetModifierAttackRangeBonus()
	return self.bonus_range
end

function modifier_vampire_transformation:GetModifierHealthBonus()
	return self.bonus_health
end

function modifier_vampire_transformation:GetModifierBaseAttackTimeConstant()
	return self.base_attack_time
end

function modifier_vampire_transformation:GetModifierMoveSpeedBonus_Constant()
	return self.bonus_movement_speed
end

-- Урон по площади и лечение от атаки зависят от накопленных пунктов жажды
function modifier_vampire_transformation:OnAttackLanded(params)
	if not IsServer() then return end

	local parent = self:GetParent()
	local target = params.target
	if params.attacker ~= parent or not target then return end

	local thirst_points = parent.thirst_points or 0
	local damage = self.tp_aoe_dmg_mult * thirst_points
	local heal = self.tp_attack_heal_mult * thirst_points

	local targets = FindUnitsInRadius(
		parent:GetTeamNumber(),
		target:GetAbsOrigin(),
		nil,
		self.aoe_dmg_radius,
		DOTA_UNIT_TARGET_TEAM_ENEMY,
		DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES,
		FIND_ANY_ORDER,
		false
	)

	for _, unit in pairs(targets) do
		ApplyDamage({
			victim = unit,
			attacker = parent,
			damage = damage,
			damage_type = DAMAGE_TYPE_PHYSICAL,
			ability = self:GetAbility(),
		})
	end

	parent:Heal(heal, parent)
end
