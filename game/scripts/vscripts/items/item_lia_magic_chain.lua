item_lia_magic_chain = class({})

LinkLuaModifier("modifier_item_lia_magic_chain", "items/item_lia_magic_chain", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_item_lia_magic_chain_slow", "items/item_lia_magic_chain", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_item_lia_magic_chain_shackles", "items/item_lia_magic_chain", LUA_MODIFIER_MOTION_NONE)

function item_lia_magic_chain:GetIntrinsicModifierName()
	return "modifier_item_lia_magic_chain"
end

local THROW_PARTICLE = "particles/custom/magic_chain/magic_chain_throw.vpcf"

local function GetHitLocation(unit)
	local attachment = unit:ScriptLookupAttachment("attach_hitloc")
	if attachment and attachment > 0 then
		return unit:GetAttachmentOrigin(attachment)
	end
	return unit:GetAbsOrigin()
end

-- Draws a chain held by anchor, its free end flies from the position to the target
local function CreateFlyingChain(anchor, from, target, speed)
	local particle = ParticleManager:CreateParticle(THROW_PARTICLE, PATTACH_CUSTOMORIGIN, anchor)
	ParticleManager:SetParticleAlwaysSimulate(particle)
	ParticleManager:SetParticleControlEnt(particle, 0, anchor, PATTACH_POINT_FOLLOW, "attach_hitloc", anchor:GetAbsOrigin(), true)
	ParticleManager:SetParticleControlEnt(particle, 1, target, PATTACH_POINT_FOLLOW, "attach_hitloc", target:GetAbsOrigin(), true)
	ParticleManager:SetParticleControl(particle, 2, Vector(speed, 0, 0))
	ParticleManager:SetParticleControl(particle, 4, from)
	return particle
end

local function RemoveFlyingChain(particle)
	ParticleManager:DestroyParticle(particle, true)
	ParticleManager:ReleaseParticleIndex(particle)
end

-- A reflected copy of the item can be deleted while the chain still works
local function GetValidAbility(cast)
	if cast.ability and not cast.ability:IsNull() then return cast.ability end
	return nil
end

local function Shackle(cast, target, duration)
	local modifier = target:AddNewModifier(cast.caster, GetValidAbility(cast), "modifier_item_lia_magic_chain_shackles", {duration = duration})
	if modifier then
		-- Bosses and heroes take a smaller part of shared damage
		local is_strong = target:IsBoss() or target:IsMegaboss() or target:IsHero()
		modifier.damage_share = is_strong and cast.damage_share_boss or cast.damage_share
		modifier.links = cast.links
		table.insert(cast.links, modifier)
	end
	return modifier
end

-- Links one after another the closest enemy to the last linked one
local function LinkOthers(cast)
	local target = cast.target
	local linked = {[target] = true}
	local previous = cast.links[1]

	while #cast.links < cast.max_targets do
		local enemies = FindUnitsInRadius(
			cast.caster:GetTeamNumber(),
			target:GetAbsOrigin(),
			nil,
			cast.link_radius,
			DOTA_UNIT_TARGET_TEAM_ENEMY,
			DOTA_UNIT_TARGET_BASIC + DOTA_UNIT_TARGET_HERO,
			DOTA_UNIT_TARGET_FLAG_NO_INVIS,
			FIND_CLOSEST,
			false
		)

		target = nil
		for _, enemy in ipairs(enemies) do
			if not linked[enemy] and not enemy.destructable then
				target = enemy
				break
			end
		end
		if not target then break end

		linked[target] = true
		-- All linked enemies are freed at the same time
		local modifier = Shackle(cast, target, cast.duration - cast.link_delay)
		if modifier then
			-- The first target could die or be freed during the delay
			if previous and not previous:IsNull() then modifier:ConnectTo(previous) end
			previous = modifier
		end
	end

	if #cast.links > 1 then
		cast.target:EmitSound("Hero_Shredder.TimberChain.Retract")
	end
end

local function OnChainHit(cast)
	local caster, target = cast.caster, cast.target

	-- The chain breaks off the caster and its loose end is pulled to the target
	local from = GetHitLocation(caster)
	local distance = (from - target:GetAbsOrigin()):Length()
	local particle = CreateFlyingChain(target, from, target, distance / cast.link_delay)
	target:EmitSound("Hero_Shredder.TimberChain.Impact")

	-- TriggerSpellAbsorb is true for a spell block and also starts a spell reflect like Lotus Orb
	local ability = GetValidAbility(cast)
	local blocked = target:IsMagicImmune() or target:IsInvulnerable() or (ability and target:TriggerSpellAbsorb(ability))
	if not blocked then
		Shackle(cast, target, cast.duration)
	end

	Timers:CreateTimer(cast.link_delay, function()
		RemoveFlyingChain(particle)

		if blocked or caster:IsNull() or target:IsNull() then return end
		LinkOthers(cast)
	end)
end

-- Throws the chain at the target, everything else happens when it hits.
-- The flight is not a projectile of the item, because projectiles of a reflected copy may never hit
function item_lia_magic_chain:OnSpellStart()
	local caster = self:GetCaster()
	local target = self:GetCursorTarget()
	if not target then return end

	local cast = {
		ability = self,
		caster = caster,
		target = target,
		links = {}, -- shared by all modifiers of this cast
		max_targets = self:GetSpecialValueFor("max_targets"),
		link_radius = self:GetSpecialValueFor("link_radius"),
		link_delay = self:GetSpecialValueFor("link_delay"),
		duration = self:GetSpecialValueFor("duration"),
		damage_share = self:GetSpecialValueFor("damage_share_percentage") * 0.01,
		damage_share_boss = self:GetSpecialValueFor("damage_share_percentage_boss") * 0.01,
	}

	local speed = self:GetSpecialValueFor("projectile_speed")
	local position = GetHitLocation(caster)
	local particle = CreateFlyingChain(caster, position, target, speed)
	local last_time = GameRules:GetGameTime()

	caster:EmitSound("Hero_Shredder.TimberChain.Cast")

	Timers:CreateTimer(FrameTime(), function()
		if caster:IsNull() or target:IsNull() or not target:IsAlive() then
			RemoveFlyingChain(particle)
			return
		end

		local time = GameRules:GetGameTime()
		local step = speed * (time - last_time)
		last_time = time

		local path = GetHitLocation(target) - position
		if path:Length() > step then
			position = position + path:Normalized() * step
			return FrameTime()
		end

		RemoveFlyingChain(particle)
		OnChainHit(cast)
	end)
end

---@class modifier_item_lia_magic_chain:CDOTA_Modifier_Lua
modifier_item_lia_magic_chain = class({})

function modifier_item_lia_magic_chain:IsHidden() return true end
function modifier_item_lia_magic_chain:IsPurgable() return false end
function modifier_item_lia_magic_chain:GetOrbPriority() return DOTA_ORB_PRIORITY_ITEM end
function modifier_item_lia_magic_chain:GetAttributes()
	return MODIFIER_ATTRIBUTE_MULTIPLE + MODIFIER_ATTRIBUTE_PERMANENT
end

function modifier_item_lia_magic_chain:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE,
		MODIFIER_PROPERTY_HEALTH_BONUS,
		MODIFIER_PROPERTY_MANA_BONUS,
		MODIFIER_PROPERTY_STATS_INTELLECT_BONUS,
		MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE,
	}
end

function modifier_item_lia_magic_chain:OnCreated()
	if IsServer() then RegisterOrbEffectModifier(self) end

	self:OnRefresh()
end

function modifier_item_lia_magic_chain:OnRefresh()
	local ability = self:GetAbility()
	self.bonus_damage = ability:GetSpecialValueFor("bonus_damage")
	self.radius = ability:GetSpecialValueFor("radius")
	self.orb_duration = ability:GetSpecialValueFor("orb_duration")
	self.bonus_health = ability:GetSpecialValueFor("bonus_health")
	self.bonus_mana = ability:GetSpecialValueFor("bonus_mana")
	self.bonus_intelligence = ability:GetSpecialValueFor("bonus_intelligence")
	self.bonus_spell_damage_percentage = ability:GetSpecialValueFor("bonus_spell_damage_percentage")
end

function modifier_item_lia_magic_chain:GetModifierHealthBonus()
	return self.bonus_health
end

function modifier_item_lia_magic_chain:GetModifierManaBonus()
	return self.bonus_mana
end

function modifier_item_lia_magic_chain:GetModifierBonusStats_Intellect()
	return self.bonus_intelligence
end

function modifier_item_lia_magic_chain:GetModifierSpellAmplify_Percentage()
	return self.bonus_spell_damage_percentage
end

function modifier_item_lia_magic_chain:GetModifierPreAttack_BonusDamage()
	return self.bonus_damage
end

function modifier_item_lia_magic_chain:GetOrbProjectileName()
	return "particles/items2_fx/skadi_projectile.vpcf"
end

-- Same rules as Orb of Fire and Fire Rod, with a smaller area, plus the slow of Orb of Frost
function modifier_item_lia_magic_chain:OnOrbImpact(event)
	local parent = self:GetParent()
	event.target:AddNewModifier(parent, self:GetAbility(), "modifier_item_lia_magic_chain_slow", {duration = self.orb_duration})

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

---@class modifier_item_lia_magic_chain_slow:CDOTA_Modifier_Lua
modifier_item_lia_magic_chain_slow = class({})

function modifier_item_lia_magic_chain_slow:IsHidden() return false end
function modifier_item_lia_magic_chain_slow:IsDebuff() return true end
function modifier_item_lia_magic_chain_slow:IsPurgable() return true end

function modifier_item_lia_magic_chain_slow:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
		MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,
	}
end

function modifier_item_lia_magic_chain_slow:OnCreated()
	local ability = self:GetAbility()
	self.orb_movespeed_slow = ability and ability:GetSpecialValueFor("orb_movespeed_slow") or 0
	self.orb_attack_slow = ability and ability:GetSpecialValueFor("orb_attack_slow") or 0
end

function modifier_item_lia_magic_chain_slow:GetModifierMoveSpeedBonus_Percentage()
	return -self.orb_movespeed_slow
end

function modifier_item_lia_magic_chain_slow:GetModifierAttackSpeedBonus_Constant()
	return -self.orb_attack_slow
end

function modifier_item_lia_magic_chain_slow:GetStatusEffectName()
	return "particles/status_fx/status_effect_frost_lich.vpcf"
end

function modifier_item_lia_magic_chain_slow:StatusEffectPriority()
	return 10
end

---@class modifier_item_lia_magic_chain_shackles:CDOTA_Modifier_Lua
modifier_item_lia_magic_chain_shackles = class({})

function modifier_item_lia_magic_chain_shackles:IsHidden() return false end
function modifier_item_lia_magic_chain_shackles:IsDebuff() return true end
function modifier_item_lia_magic_chain_shackles:IsPurgable() return true end
-- Chains of different heroes work independently, like Fatal Bonds
function modifier_item_lia_magic_chain_shackles:GetAttributes() return MODIFIER_ATTRIBUTE_MULTIPLE end

function modifier_item_lia_magic_chain_shackles:CheckState()
	return {
		[MODIFIER_STATE_ROOTED] = true,
	}
end

function modifier_item_lia_magic_chain_shackles:DeclareFunctions()
	return {
		MODIFIER_EVENT_ON_TAKEDAMAGE,
	}
end

function modifier_item_lia_magic_chain_shackles:OnCreated()
	if not IsServer() then return end

	self.particles = {}
end

-- Draws the chain between two linked units, it disappears when either of them is freed
function modifier_item_lia_magic_chain_shackles:ConnectTo(other)
	local parent = self:GetParent()
	local other_parent = other:GetParent()

	local particle = ParticleManager:CreateParticle("particles/custom/magic_chain/magic_chain_link.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
	ParticleManager:SetParticleControlEnt(particle, 0, other_parent, PATTACH_POINT_FOLLOW, "attach_hitloc", other_parent:GetAbsOrigin(), true)
	ParticleManager:SetParticleControlEnt(particle, 1, parent, PATTACH_POINT_FOLLOW, "attach_hitloc", parent:GetAbsOrigin(), true)

	local link = {particle = particle}
	table.insert(self.particles, link)
	table.insert(other.particles, link)
end

function modifier_item_lia_magic_chain_shackles:OnDestroy()
	if not IsServer() then return end

	for _, link in ipairs(self.particles) do
		if link.particle then
			ParticleManager:DestroyParticle(link.particle, false)
			ParticleManager:ReleaseParticleIndex(link.particle)
			link.particle = nil
		end
	end
end

-- A dead or freed unit breaks the chain in its place, so only units still joined by links are connected.
-- self.links keeps the order of the chain
function modifier_item_lia_magic_chain_shackles:GetConnected()
	local own_index
	for index, modifier in ipairs(self.links) do
		if modifier == self then
			own_index = index
			break
		end
	end

	local connected = {}
	if not own_index then return connected end

	for _, step in ipairs({-1, 1}) do
		local index = own_index + step
		local modifier = self.links[index]
		while modifier and not modifier:IsNull() and modifier:GetParent():IsAlive() do
			table.insert(connected, modifier)
			index = index + step
			modifier = self.links[index]
		end
	end

	return connected
end

-- Same rules as Warlock's Fatal Bonds: the unit keeps its full damage, every other connected unit
-- takes a part of it, counted before reductions, with the same damage type
function modifier_item_lia_magic_chain_shackles:OnTakeDamage(event)
	if not IsServer() then return end
	if event.unit ~= self:GetParent() or not self.links then return end

	-- Shared damage has the reflection flag, so it is never shared again
	if bit.band(event.damage_flags, DOTA_DAMAGE_FLAG_REFLECTION) ~= 0 then return end
	if bit.band(event.damage_flags, DOTA_DAMAGE_FLAG_HPLOSS) ~= 0 then return end

	if event.original_damage <= 0 then return end

	local caster = self:GetCaster()
	local ability = self:GetAbility()
	if ability and ability:IsNull() then ability = nil end
	if not caster or caster:IsNull() then return end

	-- Shared damage can kill and free units, so walk over a copy
	local targets = {}
	for _, modifier in ipairs(self:GetConnected()) do
		table.insert(targets, {unit = modifier:GetParent(), damage = event.original_damage * modifier.damage_share})
	end

	for _, data in ipairs(targets) do
		local target = data.unit
		if not target:IsNull() and target:IsAlive() then
			ApplyDamage({
				victim = target,
				attacker = caster,
				damage = data.damage,
				damage_type = event.damage_type,
				ability = ability,
				damage_flags = DOTA_DAMAGE_FLAG_REFLECTION + DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION + DOTA_DAMAGE_FLAG_NO_SPELL_LIFESTEAL,
			})
		end
	end
end
