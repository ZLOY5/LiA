item_lia_helm_of_the_doom_lord = class({})

LinkLuaModifier("modifier_item_lia_helm_of_the_doom_lord", "items/item_lia_helm_of_the_doom_lord", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_item_lia_helm_of_the_doom_lord_control", "items/item_lia_helm_of_the_doom_lord", LUA_MODIFIER_MOTION_NONE)

-- Death of the controlled unit: seconds to shrink, when the fire starts (share of that time)
local COLLAPSE_DURATION = 0.35
local COLLAPSE_BURST_MOMENT = 0.6

function item_lia_helm_of_the_doom_lord:GetIntrinsicModifierName()
	return "modifier_item_lia_helm_of_the_doom_lord"
end

-- Works on everything that can walk and attack, except heroes, bosses and megabosses
local function CanControl(target)
	if string.find(target:GetUnitName(), "boss") then return false end
	if IsServer() and (target.destructable or not target:HasMovementCapability() or not target:HasAttackCapability()) then return false end
	return true
end

function item_lia_helm_of_the_doom_lord:CastFilterResultTarget(target)
	local result = UnitFilter(target, DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_BASIC, DOTA_UNIT_TARGET_FLAG_NOT_ILLUSIONS, self:GetCaster():GetTeamNumber())
	if result ~= UF_SUCCESS then return result end

	if not CanControl(target) then return UF_FAIL_CUSTOM end
	return UF_SUCCESS
end

function item_lia_helm_of_the_doom_lord:GetCustomCastErrorTarget(target)
	return "#lia_hud_error_cant_control_unit"
end

-- The unit dies as if the caster killed it (gold, experience and the round counter work as usual)
-- and its stronger copy appears in the same place under the control of the caster
function item_lia_helm_of_the_doom_lord:OnSpellStart()
	local caster = self:GetCaster()
	local target = self:GetCursorTarget()
	if not target or target:TriggerSpellAbsorb(self) or not CanControl(target) then return end

	local name = target:GetUnitName()
	local origin = target:GetAbsOrigin()
	local forward = target:GetForwardVector()
	local level = caster:GetLevel()
	-- Summoned units keep their remaining life time
	local modifier_kill = target:FindModifierByName("modifier_kill")
	local lifetime = modifier_kill and modifier_kill:GetRemainingTime()

	self:PlayEffects(caster, target)

	target.no_corpse = true
	target:AddNoDraw()
	target:Kill(self, caster)

	local unit = CreateUnitByName(name, origin, false, caster, caster, caster:GetTeamNumber())
	if not unit then return end

	-- Checked in Survival:OnEntityKilled, the copy is not a creep of the wave
	unit.doomLordControlled = true
	unit.no_corpse = true
	unit:SetControllableByPlayer(caster:GetPlayerOwnerID(), true)
	unit:SetForwardVector(forward)
	unit:SetAcquisitionRange(500)
	unit:SetMinimumGoldBounty(0)
	unit:SetMaximumGoldBounty(0)

	local health = unit:GetMaxHealth() + self:GetSpecialValueFor("control_health_per_level") * level
	unit:SetBaseMaxHealth(health)
	unit:SetMaxHealth(health)
	unit:SetHealth(health)

	local damage = self:GetSpecialValueFor("control_damage_per_level") * level
	unit:SetBaseDamageMin(unit:GetBaseDamageMin() + damage)
	unit:SetBaseDamageMax(unit:GetBaseDamageMax() + damage)

	unit:SetPhysicalArmorBaseValue(unit:GetPhysicalArmorBaseValue() + self:GetSpecialValueFor("control_armor_per_level") * level)
	unit:SetModelScale(unit:GetModelScale() * self:GetSpecialValueFor("control_model_scale"))

	unit:AddNewModifier(caster, self, "modifier_item_lia_helm_of_the_doom_lord_control", nil)
	if lifetime and lifetime > 0 then
		unit:AddNewModifier(caster, nil, "modifier_kill", {duration = lifetime})
	end

	ResolveNPCPositions(origin, 65)
end

function item_lia_helm_of_the_doom_lord:PlayEffects(caster, target)
	local origin = target:GetAbsOrigin()
	local hit_location = origin + Vector(0, 0, 96)
	local direction = (origin - caster:GetAbsOrigin()):Normalized()

	-- The target disappears at once, so the beam ends in a point and not on the unit
	local particle = ParticleManager:CreateParticle("particles/units/heroes/hero_lion/lion_spell_finger_of_death.vpcf", PATTACH_ABSORIGIN_FOLLOW, caster)
	ParticleManager:SetParticleControlEnt(particle, 0, caster, PATTACH_POINT_FOLLOW, "attach_hitloc", caster:GetAbsOrigin(), true)
	ParticleManager:SetParticleControl(particle, 1, hit_location)
	ParticleManager:SetParticleControl(particle, 2, hit_location)
	ParticleManager:SetParticleControl(particle, 3, hit_location + direction)
	ParticleManager:SetParticleControlForward(particle, 3, -direction)
	ParticleManager:ReleaseParticleIndex(particle)

	caster:EmitSound("Hero_Lion.FingerOfDeath")
	EmitSoundOnLocationWithCaster(origin, "Hero_Lion.FingerOfDeathImpact", caster)
end

---@class modifier_item_lia_helm_of_the_doom_lord:CDOTA_Modifier_Lua
modifier_item_lia_helm_of_the_doom_lord = class({})

function modifier_item_lia_helm_of_the_doom_lord:IsHidden() return true end
function modifier_item_lia_helm_of_the_doom_lord:IsPurgable() return false end
function modifier_item_lia_helm_of_the_doom_lord:GetAttributes()
	return MODIFIER_ATTRIBUTE_MULTIPLE + MODIFIER_ATTRIBUTE_PERMANENT
end

function modifier_item_lia_helm_of_the_doom_lord:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_HEALTH_BONUS,
		MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS,
		MODIFIER_PROPERTY_MANA_REGEN_CONSTANT,
		MODIFIER_PROPERTY_STATS_INTELLECT_BONUS,
	}
end

function modifier_item_lia_helm_of_the_doom_lord:OnCreated()
	self:OnRefresh()
end

function modifier_item_lia_helm_of_the_doom_lord:OnRefresh()
	local ability = self:GetAbility()
	self.bonus_health = ability:GetSpecialValueFor("bonus_health")
	self.bonus_armor = ability:GetSpecialValueFor("bonus_armor")
	self.bonus_mana_regen = ability:GetSpecialValueFor("bonus_mana_regen")
	self.bonus_intelligence = ability:GetSpecialValueFor("bonus_intelligence")
end

function modifier_item_lia_helm_of_the_doom_lord:GetModifierHealthBonus()
	return self.bonus_health
end

function modifier_item_lia_helm_of_the_doom_lord:GetModifierPhysicalArmorBonus()
	return self.bonus_armor
end

function modifier_item_lia_helm_of_the_doom_lord:GetModifierConstantManaRegen()
	return self.bonus_mana_regen
end

function modifier_item_lia_helm_of_the_doom_lord:GetModifierBonusStats_Intellect()
	return self.bonus_intelligence
end

---@class modifier_item_lia_helm_of_the_doom_lord_control:CDOTA_Modifier_Lua
modifier_item_lia_helm_of_the_doom_lord_control = class({})

function modifier_item_lia_helm_of_the_doom_lord_control:IsHidden() return false end
function modifier_item_lia_helm_of_the_doom_lord_control:IsPurgable() return false end

function modifier_item_lia_helm_of_the_doom_lord_control:CheckState()
	return {
		[MODIFIER_STATE_MAGIC_IMMUNE] = true,
	}
end

function modifier_item_lia_helm_of_the_doom_lord_control:DeclareFunctions()
	return {
		MODIFIER_EVENT_ON_DEATH,
	}
end

-- The dead copy shrinks to a point in a flash of fire, so its body never sinks into the ground
function modifier_item_lia_helm_of_the_doom_lord_control:OnDeath(params)
	if not IsServer() then return end

	local parent = self:GetParent()
	if params.unit ~= parent then return end

	local origin = parent:GetAbsOrigin()
	local scale = parent:GetModelScale()
	local start_time = GameRules:GetGameTime()
	local burst = false

	parent:EmitSound("Hero_DragonKnight.ProjectileImpact")

	Timers:CreateTimer(0, function()
		local progress = (GameRules:GetGameTime() - start_time) / COLLAPSE_DURATION

		if not burst and progress >= COLLAPSE_BURST_MOMENT then
			burst = true
			local particle = ParticleManager:CreateParticle("particles/units/heroes/hero_doom_bringer/doom_infernal_blade_impact_e.vpcf", PATTACH_WORLDORIGIN, nil)
			ParticleManager:SetParticleControl(particle, 0, origin + Vector(0, 0, 32))
			ParticleManager:SetParticleControl(particle, 1, origin + Vector(0, 0, 32))
			ParticleManager:ReleaseParticleIndex(particle)
		end

		if not IsValidEntity(parent) then
			if burst then return nil end
			return 0.03
		end

		if progress >= 1 then
			parent:AddNoDraw()
			return nil
		end

		parent:SetModelScale(scale * math.max(1 - progress * progress, 0.05))
		return 0.03
	end)
end

function modifier_item_lia_helm_of_the_doom_lord_control:GetEffectName()
	return "particles/items_fx/black_king_bar_avatar.vpcf"
end

function modifier_item_lia_helm_of_the_doom_lord_control:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end
