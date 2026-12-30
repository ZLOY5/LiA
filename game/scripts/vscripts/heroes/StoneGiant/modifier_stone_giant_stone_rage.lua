-- Stone Giant stands still, attacks those who are near and stores a part of the damage he takes.
-- At the end, or when he dies, everybody around takes it back. The stacks show the damage of the burst.
modifier_stone_giant_stone_rage = class({})

local THINK_INTERVAL = 0.1
local START_PARTICLE = "particles/units/heroes/hero_tiny/tiny_transform.vpcf"
local BURST_PARTICLE = "particles/units/heroes/hero_elder_titan/elder_titan_echo_stomp.vpcf"

--------------------------------------------------------------------------------

function modifier_stone_giant_stone_rage:IsHidden()
	return false
end

--------------------------------------------------------------------------------

function modifier_stone_giant_stone_rage:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_stone_giant_stone_rage:OnCreated( kv )
	if IsServer() then
		local ability = self:GetAbility()
		self.radius = ability:GetSpecialValueFor("radius")
		self.storedPart = ability:GetSpecialValueFor("stored_damage_percent") * 0.01
		self.damage = ability:GetSpecialValueFor("base_damage")
		self:SetStackCount(math.floor(self.damage))

		local particle = ParticleManager:CreateParticle(START_PARTICLE, PATTACH_ABSORIGIN_FOLLOW, self:GetParent())
		ParticleManager:ReleaseParticleIndex(particle)

		self:OnIntervalThink()
		self:StartIntervalThink(THINK_INTERVAL)
	end
end

--------------------------------------------------------------------------------

-- A second cast (after a cooldown reset) keeps what has been stored
function modifier_stone_giant_stone_rage:OnRefresh( kv )
end

--------------------------------------------------------------------------------

-- The player gives no orders now, so the script chooses whom to attack
function modifier_stone_giant_stone_rage:OnIntervalThink()
	if IsServer() then
		local target = self.target
		if target and self:CanAttack(target) then return end

		local parent = self:GetParent()
		self.target = nil
		local enemies = FindUnitsInRadius(parent:GetTeamNumber(), parent:GetAbsOrigin(), nil, self:GetReach(),
			DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
			DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES + DOTA_UNIT_TARGET_FLAG_NO_INVIS + DOTA_UNIT_TARGET_FLAG_NOT_ATTACK_IMMUNE,
			FIND_CLOSEST, false)
		for _, enemy in pairs(enemies) do
			if not enemy.destructable and self:CanAttack(enemy) then
				self.target = enemy
				break
			end
		end
		parent:SetForceAttackTarget(self.target)
	end
end

--------------------------------------------------------------------------------

function modifier_stone_giant_stone_rage:GetReach()
	local parent = self:GetParent()
	return parent:Script_GetAttackRange() + parent:GetHullRadius()
end

--------------------------------------------------------------------------------

function modifier_stone_giant_stone_rage:CanAttack( enemy )
	if enemy:IsNull() or not enemy:IsAlive() or enemy:IsAttackImmune() or enemy:IsInvulnerable() or enemy:IsInvisible() then
		return false
	end
	local distance = (enemy:GetAbsOrigin() - self:GetParent():GetAbsOrigin()):Length2D()
	return distance <= self:GetReach() + enemy:GetHullRadius()
end

--------------------------------------------------------------------------------

function modifier_stone_giant_stone_rage:DeclareFunctions()
	return {
		MODIFIER_EVENT_ON_TAKEDAMAGE,
		MODIFIER_PROPERTY_TOOLTIP,
	}
end

--------------------------------------------------------------------------------

function modifier_stone_giant_stone_rage:OnTakeDamage( params )
	if IsServer() and params.unit == self:GetParent() and params.damage > 0 then
		self.damage = self.damage + params.damage * self.storedPart
		self:SetStackCount(math.floor(self.damage))
	end
end

--------------------------------------------------------------------------------

function modifier_stone_giant_stone_rage:OnTooltip()
	return self:GetStackCount()
end

--------------------------------------------------------------------------------

function modifier_stone_giant_stone_rage:CheckState()
	return {
		[MODIFIER_STATE_COMMAND_RESTRICTED] = true,
		[MODIFIER_STATE_ROOTED] = true,
	}
end

--------------------------------------------------------------------------------

function modifier_stone_giant_stone_rage:OnDestroy()
	if IsServer() then
		local parent = self:GetParent()
		parent:SetForceAttackTarget(nil)

		local ability = self:GetAbility()
		if not ability or ability:IsNull() then return end

		self:Burst(parent, ability)
		if parent:IsAlive() then
			parent:StartGesture(ACT_TINY_AVALANCHE)
			parent:AddNewModifier(parent, ability, "modifier_stone_giant_stone_rage_armor", {
				duration = ability:GetSpecialValueFor("armor_duration"),
			})
		end
	end
end

--------------------------------------------------------------------------------

function modifier_stone_giant_stone_rage:Burst( parent, ability )
	local origin = parent:GetAbsOrigin()

	local particle = ParticleManager:CreateParticle(BURST_PARTICLE, PATTACH_CUSTOMORIGIN, nil)
	ParticleManager:SetParticleControl(particle, 0, origin)
	ParticleManager:SetParticleControl(particle, 1, Vector(self.radius, 1, 1))
	ParticleManager:ReleaseParticleIndex(particle)
	EmitSoundOnLocationWithCaster(origin, "Ability.TossImpact", parent)

	local enemies = FindUnitsInRadius(parent:GetTeamNumber(), origin, nil, self.radius,
		DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES, FIND_ANY_ORDER, false)
	for _, enemy in pairs(enemies) do
		ApplyDamage({
			victim = enemy,
			attacker = parent,
			damage = self.damage,
			damage_type = ability:GetAbilityDamageType(),
			ability = ability,
		})
	end
end
