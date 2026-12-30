item_lia_dromandon_axe = class({})

LinkLuaModifier("modifier_item_lia_dromandon_axe", "items/item_lia_dromandon_axe", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_item_lia_dromandon_axe_target", "items/item_lia_dromandon_axe", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_item_lia_poison", "items/modifiers/modifier_item_lia_poison", LUA_MODIFIER_MOTION_NONE)

function item_lia_dromandon_axe:GetIntrinsicModifierName()
	return "modifier_item_lia_dromandon_axe"
end

function item_lia_dromandon_axe:GetAOERadius()
	return self:GetSpecialValueFor("spit_radius")
end

local function FindTargets(caster, position, radius)
	return FindUnitsInRadius(
		caster:GetTeamNumber(),
		position,
		nil,
		radius,
		DOTA_UNIT_TARGET_TEAM_ENEMY,
		DOTA_UNIT_TARGET_BASIC + DOTA_UNIT_TARGET_HERO,
		DOTA_UNIT_TARGET_FLAG_NONE,
		FIND_ANY_ORDER,
		false
	)
end

-- Spits a clot of poison at the point, the clot flies to an invisible unit there
function item_lia_dromandon_axe:OnSpellStart()
	local caster = self:GetCaster()
	local point = self:GetCursorPosition()
	local speed = self:GetSpecialValueFor("projectile_speed")
	local flight_time = (point - caster:GetAbsOrigin()):Length() / speed

	local target = CreateModifierThinker(
		caster,
		self,
		"modifier_item_lia_dromandon_axe_target",
		{duration = flight_time + 3},
		point,
		caster:GetTeamNumber(),
		false
	)

	ProjectileManager:CreateTrackingProjectile({
		Target = target,
		Source = caster,
		Ability = self,
		EffectName = "particles/units/heroes/hero_viper/viper_poison_attack.vpcf",
		iMoveSpeed = speed,
		iSourceAttachment = DOTA_PROJECTILE_ATTACHMENT_ATTACK_1,
		bDodgeable = false,
		bProvidesVision = false,
	})

	caster:EmitSound("Hero_Alchemist.UnstableConcoction.Throw")
end

function item_lia_dromandon_axe:OnProjectileHit(target, location)
	local caster = self:GetCaster()
	local radius = self:GetSpecialValueFor("spit_radius")
	local position = GetGroundPosition(location, caster)

	-- The pool is only a short splash, it deals no damage by itself
	local particle = ParticleManager:CreateParticle("particles/units/heroes/hero_alchemist/alchemist_acid_spray.vpcf", PATTACH_WORLDORIGIN, caster)
	ParticleManager:SetParticleControl(particle, 0, position)
	ParticleManager:SetParticleControl(particle, 1, Vector(radius, 1, 1))
	Timers:CreateTimer(0.7, function()
		ParticleManager:DestroyParticle(particle, false)
		ParticleManager:ReleaseParticleIndex(particle)
	end)
	EmitSoundOnLocationWithCaster(position, "Hero_Viper.viperStrikeImpact", caster)

	-- Removes the invisible unit too
	if target and not target:IsNull() then
		target:RemoveModifierByName("modifier_item_lia_dromandon_axe_target")
	end

	local damage = GetAttributesSum(caster) * self:GetSpecialValueFor("spit_attributes_percentage") * 0.01
	for _, enemy in ipairs(FindTargets(caster, position, radius)) do
		if not enemy.destructable then
			ApplyDamage({
				victim = enemy,
				attacker = caster,
				damage = damage,
				damage_type = DAMAGE_TYPE_MAGICAL,
				ability = self,
			})
			ApplyItemPoison(
				caster,
				enemy,
				self,
				self:GetSpecialValueFor("poison_attributes_percentage"),
				self:GetSpecialValueFor("poison_duration")
			)
		end
	end

	return true
end

---@class modifier_item_lia_dromandon_axe:CDOTA_Modifier_Lua
modifier_item_lia_dromandon_axe = class({})

function modifier_item_lia_dromandon_axe:IsHidden() return true end
function modifier_item_lia_dromandon_axe:IsPurgable() return false end
function modifier_item_lia_dromandon_axe:GetAttributes()
	return MODIFIER_ATTRIBUTE_MULTIPLE + MODIFIER_ATTRIBUTE_PERMANENT
end

function modifier_item_lia_dromandon_axe:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE,
		MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,
		MODIFIER_PROPERTY_STATS_STRENGTH_BONUS,
		MODIFIER_PROPERTY_STATS_AGILITY_BONUS,
		MODIFIER_PROPERTY_STATS_INTELLECT_BONUS,
		MODIFIER_PROPERTY_PROCATTACK_FEEDBACK,
	}
end

function modifier_item_lia_dromandon_axe:OnCreated()
	self:OnRefresh()
end

function modifier_item_lia_dromandon_axe:OnRefresh()
	local ability = self:GetAbility()
	self.bonus_damage = ability:GetSpecialValueFor("bonus_damage")
	self.bonus_all_stats = ability:GetSpecialValueFor("bonus_all_stats")
	self.bonus_attack_speed = ability:GetSpecialValueFor("bonus_attack_speed")
	self.cleave_percent = ability:GetSpecialValueFor("cleave_percent")
	self.cleave_start_width = ability:GetSpecialValueFor("cleave_start_width")
	self.cleave_end_width = ability:GetSpecialValueFor("cleave_end_width")
	self.cleave_length = ability:GetSpecialValueFor("cleave_length")
	self.poison_attributes_percentage = ability:GetSpecialValueFor("poison_attributes_percentage")
	self.poison_duration = ability:GetSpecialValueFor("poison_duration")
end

function modifier_item_lia_dromandon_axe:GetModifierPreAttack_BonusDamage()
	return self.bonus_damage
end

function modifier_item_lia_dromandon_axe:GetModifierAttackSpeedBonus_Constant()
	return self.bonus_attack_speed
end

function modifier_item_lia_dromandon_axe:GetModifierBonusStats_Strength()
	return self.bonus_all_stats
end

function modifier_item_lia_dromandon_axe:GetModifierBonusStats_Agility()
	return self.bonus_all_stats
end

function modifier_item_lia_dromandon_axe:GetModifierBonusStats_Intellect()
	return self.bonus_all_stats
end

-- Poison Cleave: the target and everyone hit by the cleave are poisoned. Melee heroes only
function modifier_item_lia_dromandon_axe:GetModifierProcAttack_Feedback(params)
	if not IsServer() then return end

	local parent = self:GetParent()
	local target = params.target
	if parent:GetAttackCapability() ~= DOTA_UNIT_CAP_MELEE_ATTACK then return end
	-- The second axe adds only its bonuses
	if parent:FindModifierByName("modifier_item_lia_dromandon_axe") ~= self then return end

	local ability = self:GetAbility()

	-- The same area as in DoCleaveAttack_IgnorePhysicalArmor()
	local direction = parent:GetForwardVector()
	local start_position = parent:GetAbsOrigin() + direction
	local end_position = parent:GetAbsOrigin() + direction * self.cleave_length
	local cleave_targets = FindUnitsInTrapezoid_TwoPoints(
		parent:GetTeam(),
		start_position,
		end_position,
		nil,
		self.cleave_start_width,
		self.cleave_end_width,
		DOTA_UNIT_TARGET_TEAM_ENEMY,
		DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES
	)

	-- Same cleave as Blood Moon, they do not stack. Huge Axe does not cleave next to either of them
	if not parent:HasModifier("modifier_item_lia_blood_moon_cleave") then
		DoCleaveAttack_IgnorePhysicalArmor(
			parent,
			target,
			ability,
			params.damage * self.cleave_percent * 0.01,
			self.cleave_start_width,
			self.cleave_end_width,
			self.cleave_length,
			"particles/custom/items/cleave.vpcf"
		)
	end

	ApplyItemPoison(parent, target, ability, self.poison_attributes_percentage, self.poison_duration)
	for _, enemy in ipairs(cleave_targets) do
		if enemy ~= target then
			ApplyItemPoison(parent, enemy, ability, self.poison_attributes_percentage, self.poison_duration)
		end
	end
end

-- Only marks the point where the clot flies
---@class modifier_item_lia_dromandon_axe_target:CDOTA_Modifier_Lua
modifier_item_lia_dromandon_axe_target = class({})

function modifier_item_lia_dromandon_axe_target:IsHidden() return true end
function modifier_item_lia_dromandon_axe_target:IsPurgable() return false end

function modifier_item_lia_dromandon_axe_target:OnDestroy()
	if IsServer() then UTIL_Remove(self:GetParent()) end
end
