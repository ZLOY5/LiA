item_lia_dragon_shield = class({})

LinkLuaModifier("modifier_item_lia_dragon_shield", "items/item_lia_dragon_shield", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_item_lia_dragon_shield_scales", "items/item_lia_dragon_shield", LUA_MODIFIER_MOTION_NONE)

local WAVE_PARTICLE = "particles/units/heroes/hero_dragon_knight/dragon_knight_breathe_fire.vpcf"
local WAVE_DIRECTIONS = 12
local WAVE_WIDTH = 200
local WAVE_TICK = 0.05

function item_lia_dragon_shield:GetIntrinsicModifierName()
	return "modifier_item_lia_dragon_shield"
end

function item_lia_dragon_shield:OnSpellStart()
	local caster = self:GetCaster()
	caster:AddNewModifier(caster, self, "modifier_item_lia_dragon_shield_scales", {duration = self:GetSpecialValueFor("scales_duration")})
	caster:EmitSound("Hero_EmberSpirit.FlameGuard.Cast")
end

-- Fire goes in all directions from the caster, every enemy is hit once when the fire reaches it.
-- The projectiles are only a picture, damage is dealt by the growing circle, or close enemies would be hit by several of them
local function ReleaseWaves(caster, ability, damage, radius, speed)
	local origin = caster:GetAbsOrigin()

	-- The item can be sold while the scales are active
	if ability and ability:IsNull() then ability = nil end

	if ability then
		for i = 1, WAVE_DIRECTIONS do
			local angle = 2 * math.pi * i / WAVE_DIRECTIONS
			ProjectileManager:CreateLinearProjectile({
				EffectName = WAVE_PARTICLE,
				Ability = ability,
				Source = caster,
				vSpawnOrigin = origin,
				fStartRadius = WAVE_WIDTH,
				fEndRadius = WAVE_WIDTH,
				vVelocity = Vector(math.cos(angle), math.sin(angle), 0) * speed,
				fDistance = radius,
				iUnitTargetTeam = DOTA_UNIT_TARGET_TEAM_NONE,
				iUnitTargetType = DOTA_UNIT_TARGET_NONE,
			})
		end
	end

	caster:EmitSound("Hero_DragonKnight.BreathFire")

	local hit = {}
	local current_radius = 0
	Timers:CreateTimer(WAVE_TICK, function()
		if caster:IsNull() then return end
		if ability and ability:IsNull() then ability = nil end

		current_radius = math.min(current_radius + speed * WAVE_TICK, radius)

		local enemies = FindUnitsInRadius(
			caster:GetTeamNumber(),
			origin,
			nil,
			current_radius,
			DOTA_UNIT_TARGET_TEAM_ENEMY,
			DOTA_UNIT_TARGET_BASIC + DOTA_UNIT_TARGET_HERO,
			DOTA_UNIT_TARGET_FLAG_NONE,
			FIND_ANY_ORDER,
			false
		)

		for _, enemy in pairs(enemies) do
			if not hit[enemy] and not enemy:IsNull() and enemy:IsAlive() then
				hit[enemy] = true
				ApplyDamage({
					victim = enemy,
					attacker = caster,
					damage = damage,
					damage_type = DAMAGE_TYPE_MAGICAL,
					ability = ability,
				})
			end
		end

		if current_radius < radius then return WAVE_TICK end
	end)
end

---@class modifier_item_lia_dragon_shield:CDOTA_Modifier_Lua
modifier_item_lia_dragon_shield = class({})

function modifier_item_lia_dragon_shield:IsHidden() return true end
function modifier_item_lia_dragon_shield:IsPurgable() return false end
function modifier_item_lia_dragon_shield:GetOrbPriority() return DOTA_ORB_PRIORITY_ITEM end
function modifier_item_lia_dragon_shield:GetAttributes()
	return MODIFIER_ATTRIBUTE_MULTIPLE + MODIFIER_ATTRIBUTE_PERMANENT
end

function modifier_item_lia_dragon_shield:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE,
		MODIFIER_PROPERTY_HEALTH_BONUS,
		MODIFIER_PROPERTY_MANA_BONUS,
		MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS,
		MODIFIER_EVENT_ON_ATTACK_LANDED,
		MODIFIER_EVENT_ON_TAKEDAMAGE,
	}
end

function modifier_item_lia_dragon_shield:OnCreated()
	self:OnRefresh()
	if not IsServer() then return end

	RegisterOrbEffectModifier(self)

	-- Only one item with damage return can be carried, same as in Knight's Shield and Knight's Cuirass
	Timers:CreateTimer(0.01, function()
		if self:IsNull() then return end

		local parent = self:GetParent()
		local ability = self:GetAbility()
		if not ability or not HasDamageReturnItem(parent, ability) then return end

		local swapped = false
		for i = 6, 8 do
			if parent:GetItemInSlot(i) == nil then
				parent:SwapItems(i, ability:GetItemSlot())
				swapped = true
				break
			end
		end
		if not swapped then
			parent:DropItemAtPositionImmediate(ability, parent:GetAbsOrigin())
		end
		SendErrorMessage(parent:GetPlayerOwnerID(), "#lia_hud_error_cant_have_two_items_retdmg")
	end)
end

function modifier_item_lia_dragon_shield:OnRefresh()
	local ability = self:GetAbility()
	self.bonus_damage = ability:GetSpecialValueFor("bonus_damage")
	self.bonus_health = ability:GetSpecialValueFor("bonus_health")
	self.bonus_mana = ability:GetSpecialValueFor("bonus_mana")
	self.bonus_armor = ability:GetSpecialValueFor("bonus_armor")
	self.radius = ability:GetSpecialValueFor("radius")
	self.damage_return = ability:GetSpecialValueFor("damage_return") * 0.01
end

function modifier_item_lia_dragon_shield:GetModifierPreAttack_BonusDamage()
	return self.bonus_damage
end

function modifier_item_lia_dragon_shield:GetModifierHealthBonus()
	return self.bonus_health
end

function modifier_item_lia_dragon_shield:GetModifierManaBonus()
	return self.bonus_mana
end

function modifier_item_lia_dragon_shield:GetModifierPhysicalArmorBonus()
	return self.bonus_armor
end

-- Fire attack, same rules as Fire Rod
function modifier_item_lia_dragon_shield:GetOrbProjectileName()
	return "particles/units/heroes/hero_phoenix/phoenix_base_attack.vpcf"
end

function modifier_item_lia_dragon_shield:OnOrbFire()
	self:GetParent():EmitSound("Hero_Jakiro.Attack")
end

function modifier_item_lia_dragon_shield:OnOrbImpact(event)
	local parent = self:GetParent()
	local targets = FindUnitsInRadius(
		parent:GetTeam(),
		event.target:GetAbsOrigin(),
		nil,
		self.radius,
		DOTA_UNIT_TARGET_TEAM_ENEMY,
		DOTA_UNIT_TARGET_BASIC + DOTA_UNIT_TARGET_HERO,
		DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES,
		FIND_ANY_ORDER,
		false
	)

	for _, target in pairs(targets) do
		ApplyDamage({
			victim = target,
			attacker = parent,
			damage = self.bonus_damage,
			damage_type = DAMAGE_TYPE_PURE,
			ability = self:GetAbility(),
		})
	end
end

-- Damage return, same rules as Knight's Shield
function modifier_item_lia_dragon_shield:OnAttackLanded(event)
	if event.target == self:GetParent() and not event.ranged_attack and not self:GetParent():IsIllusion() then
		self.attack_record = event.record
	end
end

function modifier_item_lia_dragon_shield:OnTakeDamage(event)
	local parent = self:GetParent()
	if event.unit ~= parent or self.attack_record ~= event.record then return end
	if parent:PassivesDisabled() then return end

	if parent:HasModifier("modifier_brain_storm_decrepify")
	or parent:HasModifier("modifier_hermit_decrepify")
	or parent:HasModifier("modifier_illusionist_mastery_of_illusions")
	or parent:HasModifier("modifier_decrepify_hero") then
		return
	end

	ApplyDamage({
		victim = event.attacker,
		attacker = parent,
		damage = event.original_damage * self.damage_return,
		damage_type = DAMAGE_TYPE_MAGICAL,
		damage_flags = DOTA_DAMAGE_FLAG_REFLECTION,
		ability = self:GetAbility(),
	})
end

---@class modifier_item_lia_dragon_shield_scales:CDOTA_Modifier_Lua
modifier_item_lia_dragon_shield_scales = class({})

function modifier_item_lia_dragon_shield_scales:IsHidden() return false end
function modifier_item_lia_dragon_shield_scales:IsPurgable() return false end
function modifier_item_lia_dragon_shield_scales:GetAttributes() return MODIFIER_ATTRIBUTE_MULTIPLE end

function modifier_item_lia_dragon_shield_scales:DeclareFunctions()
	return {
		MODIFIER_EVENT_ON_TAKEDAMAGE,
	}
end

function modifier_item_lia_dragon_shield_scales:GetEffectName()
	return "particles/units/heroes/hero_ember_spirit/ember_spirit_flameguard.vpcf"
end

function modifier_item_lia_dragon_shield_scales:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end

function modifier_item_lia_dragon_shield_scales:OnCreated()
	if not IsServer() then return end

	local ability = self:GetAbility()
	self.stored_damage = 0
	self.damage_part = ability:GetSpecialValueFor("scales_damage_percentage") * 0.01
	self.wave_damage = ability:GetSpecialValueFor("wave_damage")
	self.wave_radius = ability:GetSpecialValueFor("wave_radius")
	self.wave_speed = ability:GetSpecialValueFor("wave_speed")
end

function modifier_item_lia_dragon_shield_scales:OnTakeDamage(event)
	if not IsServer() or event.unit ~= self:GetParent() then return end

	self.stored_damage = self.stored_damage + event.damage * self.damage_part
	-- The buff icon shows the stored damage
	self:SetStackCount(math.floor(self.stored_damage))
end

-- Also happens when the owner dies before the time is over
function modifier_item_lia_dragon_shield_scales:OnDestroy()
	if not IsServer() then return end

	ReleaseWaves(self:GetParent(), self:GetAbility(), self.wave_damage + self.stored_damage, self.wave_radius, self.wave_speed)
end
