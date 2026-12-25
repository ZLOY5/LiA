---@class pirate_metamorphosis:CDOTA_Ability_Lua
pirate_metamorphosis = class({})
LinkLuaModifier("modifier_metamorphosis", "heroes/Pirate/pirate_metamorphosis.lua", LUA_MODIFIER_MOTION_NONE)

function pirate_metamorphosis:OnSpellStart()
	local caster = self:GetCaster()

	caster:EmitSound("Hero_Terrorblade.Metamorphosis")

	local particle = ParticleManager:CreateParticle("particles/units/heroes/hero_terrorblade/terrorblade_metamorphosis_transform.vpcf", PATTACH_ABSORIGIN_FOLLOW, caster)
	ParticleManager:ReleaseParticleIndex(particle)

	caster:AddNewModifier(caster, self, "modifier_metamorphosis", {
		duration = self:GetSpecialValueFor("duration")
	})
end

--------------------------------------------------------------------------------

local SPLASH_RADIUS = 250			-- четверть урона
local SPLASH_HALF_RADIUS = 150		-- половина урона
local SPLASH_FULL_RADIUS = 50		-- полный урон

---@class modifier_metamorphosis:CDOTA_Modifier_Lua
modifier_metamorphosis = class({})

function modifier_metamorphosis:IsHidden()		return false end
function modifier_metamorphosis:IsDebuff()		return false end
function modifier_metamorphosis:IsPurgable()	return false end
function modifier_metamorphosis:AllowIllusionDuplicate()	return true end
function modifier_metamorphosis:GetAttributes()	return MODIFIER_ATTRIBUTE_IGNORE_INVULNERABLE end

function modifier_metamorphosis:GetEffectName()
	return "particles/units/heroes/hero_terrorblade/terrorblade_metamorphosis.vpcf"
end

function modifier_metamorphosis:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end

function modifier_metamorphosis:UpdateValues()
	local ability = self:GetAbility()
	if not ability then return end

	self.bonus_range = ability:GetSpecialValueFor("bonus_range")
	self.bonus_health = ability:GetSpecialValueFor("bonus_health")
	self.base_attack_time = ability:GetSpecialValueFor("base_attack_time")
end

function modifier_metamorphosis:OnCreated()
	self:UpdateValues()

	if not IsServer() then return end

	local parent = self:GetParent()
	parent:Stop()

	-- Превращаем героя в бойца дальнего боя, прежний тип атаки вернём в OnDestroy
	self.attack_capability = parent:GetAttackCapability()
	parent:SetRangedProjectileName("particles/units/heroes/hero_terrorblade/terrorblade_metamorphosis_base_attack.vpcf")
	parent:SetAttackCapability(DOTA_UNIT_CAP_RANGED_ATTACK)

	local particle = ParticleManager:CreateParticle("particles/units/heroes/hero_terrorblade/terrorblade_metamorphosis_ambient.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
	self:AddParticle(particle, false, false, -1, false, false)
end

function modifier_metamorphosis:OnRefresh()
	self:UpdateValues()
end

function modifier_metamorphosis:OnDestroy()
	if not IsServer() then return end

	local parent = self:GetParent()
	parent:Stop()
	parent:SetAttackCapability(self.attack_capability)
end

function modifier_metamorphosis:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_MODEL_CHANGE,
		MODIFIER_PROPERTY_ATTACK_RANGE_BONUS,
		MODIFIER_PROPERTY_HEALTH_BONUS,
		MODIFIER_PROPERTY_BASE_ATTACK_TIME_CONSTANT,
		MODIFIER_EVENT_ON_ATTACK_LANDED,
	}
end

-- Модель меняется через модификатор, чтобы Дота сама прятала предметы героя и возвращала их после ульты
function modifier_metamorphosis:GetModifierModelChange()
	return "models/heroes/terrorblade/demon.vmdl"
end

-- Низкий приоритет, чтобы превращения врагов (лягушка, овца) были видны поверх ульты
function modifier_metamorphosis:GetPriority()
	return MODIFIER_PRIORITY_LOW
end

function modifier_metamorphosis:GetModifierAttackRangeBonus()
	return self.bonus_range
end

function modifier_metamorphosis:GetModifierHealthBonus()
	return self.bonus_health
end

function modifier_metamorphosis:GetModifierBaseAttackTimeConstant()
	return self.base_attack_time
end

function modifier_metamorphosis:OnAttackLanded(params)
	if not IsServer() then return end

	local parent = self:GetParent()
	local target = params.target
	if params.attacker ~= parent or not target then return end

	local attack_damage = params.damage

	local targets = FindUnitsInRadius(
		parent:GetTeamNumber(),
		target:GetAbsOrigin(),
		nil,
		SPLASH_RADIUS,
		DOTA_UNIT_TARGET_TEAM_ENEMY,
		DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC + DOTA_UNIT_TARGET_BUILDING,
		DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES,
		FIND_ANY_ORDER,
		false
	)

	for _, unit in pairs(targets) do
		local range = unit:GetRangeToUnit(target)
		local damage = attack_damage / 4

		if range <= SPLASH_FULL_RADIUS then
			damage = attack_damage
		elseif range <= SPLASH_HALF_RADIUS then
			damage = attack_damage / 2
		end

		ApplyDamage({
			victim = unit,
			attacker = parent,
			damage = damage,
			damage_type = DAMAGE_TYPE_PHYSICAL,
			ability = self:GetAbility(),
		})
	end
end
