-- The dash: Stone Giant runs through enemies, each of them is hit once
-- kv: distance, x and y - direction
modifier_stone_giant_power_dash = class({})

local HIT_PARTICLE = "particles/units/heroes/hero_tiny/tiny_craggy_hit.vpcf"
local FINISH_PARTICLE = "particles/units/heroes/hero_tiny/tiny_toss_impact.vpcf"
-- Search for a free place around the end of the dash
local SPOT_STEP = 24
local SPOT_RANGE = 480
local BARREL_SLACK = 4
-- This far around the hero there must be no wall
local WALL_GAP = 32
local LINE_STEP = 16
local LANDING_PHASED_TIME = 0.5
local MAX_PATH_CHECKS = 60

--------------------------------------------------------------------------------

function modifier_stone_giant_power_dash:IsHidden()
	return true
end

--------------------------------------------------------------------------------

function modifier_stone_giant_power_dash:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_stone_giant_power_dash:OnCreated( kv )
	if IsServer() then
		local ability = self:GetAbility()
		local parent = self:GetParent()

		self.direction = Vector(kv.x, kv.y, 0)
		self.start = parent:GetAbsOrigin()
		self.distance = kv.distance
		self.left = kv.distance
		self.speed = ability:GetSpecialValueFor("dash_speed")
		self.radius = ability:GetSpecialValueFor("dash_radius")
		self.stunDuration = ability:GetSpecialValueFor("stun_duration")
		self.hit = {}

		-- Armor and attack are taken at the start, as in Warcraft
		self.damage = ability:GetSpecialValueFor("base_damage")
			+ math.max(parent:GetPhysicalArmorValue(false), 0) * ability:GetSpecialValueFor("armor_damage_percent") * 0.01
			+ parent:GetAverageTrueAttackDamage(nil) * ability:GetSpecialValueFor("attack_damage_percent") * 0.01

		self:HitEnemies()
		if self:ApplyHorizontalMotionController() == false then
			self:Destroy()
		end
	end
end

--------------------------------------------------------------------------------

function modifier_stone_giant_power_dash:UpdateHorizontalMotion( me, dt )
	if IsServer() then
		local step = math.min(self.speed * dt, self.left)
		local origin = me:GetAbsOrigin()
		local position = origin + self.direction * step

		if not self:IsGround(position.x, position.y) then
			self:Destroy()
			return
		end

		me:SetAbsOrigin(GetGroundPosition(position, me))
		self.left = self.left - step
		self:HitEnemies()

		if self.left <= 0 then
			self:Destroy()
		end
	end
end

--------------------------------------------------------------------------------

-- Only walls stop the dash, it goes through barrels
function modifier_stone_giant_power_dash:IsGround( x, y )
	local position = Vector(x, y, 0)
	return GridNav:IsTraversable(position) and not GridNav:IsBlocked(position)
end

--------------------------------------------------------------------------------

-- The hero fits here: no wall and no barrel touches him
function modifier_stone_giant_power_dash:HasRoom( x, y )
	if not self:IsGround(x, y) or BarrelNav:Overlaps(x, y, BARREL_SLACK) then
		return false
	end
	for i = 1, 8 do
		local angle = math.pi * i / 4
		if not self:IsGround(x + math.cos(angle) * WALL_GAP, y + math.sin(angle) * WALL_GAP) then
			return false
		end
	end
	return true
end

--------------------------------------------------------------------------------

function modifier_stone_giant_power_dash:IsWallBetween( from, x, y )
	local dx, dy = x - from.x, y - from.y
	local steps = math.ceil(math.sqrt(dx * dx + dy * dy) / LINE_STEP)
	for i = 1, steps do
		if not self:IsGround(from.x + dx * i / steps, from.y + dy * i / steps) then
			return true
		end
	end
	return false
end

--------------------------------------------------------------------------------

-- The nearest place to the end of the dash where the hero is not stuck in a barrel, a wall or another unit.
-- FindClearSpaceForUnit is not used: it may choose a place in the wall from which there is no way out.
function modifier_stone_giant_power_dash:FindSpot()
	local parent = self:GetParent()
	local finish = parent:GetAbsOrigin()

	-- Something else could have moved the hero during the dash, for example a duel. Then the start means nothing.
	local isMoved = (finish - self.start):Length2D() > self.distance + 100
	local pathChecks = isMoved and 0 or MAX_PATH_CHECKS

	local others = {}
	local units = FindUnitsInRadius(parent:GetTeamNumber(), finish, nil, SPOT_RANGE + 200,
		DOTA_UNIT_TARGET_TEAM_BOTH, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES, FIND_ANY_ORDER, false)
	for _, unit in pairs(units) do
		-- Barrels are checked by HasRoom
		if unit ~= parent and not unit.destructable then
			local origin = unit:GetAbsOrigin()
			local need = unit:GetPaddedCollisionRadius() + parent:GetPaddedCollisionRadius()
			table.insert(others, { x = origin.x, y = origin.y, need = need * need })
		end
	end

	local crowded
	for radius = 0, SPOT_RANGE, SPOT_STEP do
		local count = math.max(1, math.floor(2 * math.pi * radius / SPOT_STEP))
		for i = 1, count do
			local angle = 2 * math.pi * i / count
			local x, y = finish.x + math.cos(angle) * radius, finish.y + math.sin(angle) * radius
			if self:HasRoom(x, y) and not self:IsWallBetween(finish, x, y) then
				local isFree = true
				for _, other in ipairs(others) do
					if (other.x - x) ^ 2 + (other.y - y) ^ 2 < other.need then
						isFree = false
						break
					end
				end

				local spot = Vector(x, y, 0)
				if isFree or not crowded then
					-- If no path is found again and again, the start itself was a bad place
					if pathChecks > 0 and not GridNav:CanFindPath(self.start, spot) then
						pathChecks = pathChecks - 1
					elseif isFree then
						return spot, true
					else
						crowded = spot
					end
				end
			end
		end
	end
	-- He can stand among units, but not in a wall
	return crowded or (isMoved and finish or self.start), false
end

--------------------------------------------------------------------------------

function modifier_stone_giant_power_dash:HitEnemies()
	local parent = self:GetParent()
	local ability = self:GetAbility()
	if not ability or ability:IsNull() then return end

	local enemies = FindUnitsInRadius(parent:GetTeamNumber(), parent:GetAbsOrigin(), nil, self.radius,
		DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		DOTA_UNIT_TARGET_FLAG_NONE, FIND_ANY_ORDER, false)
	for _, enemy in pairs(enemies) do
		local index = enemy:entindex()
		if not self.hit[index] then
			self.hit[index] = true

			local particle = ParticleManager:CreateParticle(HIT_PARTICLE, PATTACH_CUSTOMORIGIN, nil)
			ParticleManager:SetParticleControl(particle, 0, enemy:GetAbsOrigin() + Vector(0, 0, 64))
			ParticleManager:SetParticleControl(particle, 1, enemy:GetAbsOrigin() + Vector(0, 0, 64))
			ParticleManager:ReleaseParticleIndex(particle)
			EmitSoundOn("Hero_Tiny.CraggyExterior.Stun", enemy)

			ApplyDamage({
				victim = enemy,
				attacker = parent,
				damage = self.damage,
				damage_type = ability:GetAbilityDamageType(),
				ability = ability,
			})
			if not enemy:IsNull() and enemy:IsAlive() then
				enemy:AddNewModifier(parent, ability, "modifier_stunned", { duration = self.stunDuration })
			end
		end
	end
end

--------------------------------------------------------------------------------

function modifier_stone_giant_power_dash:OnHorizontalMotionInterrupted()
	if IsServer() then
		self:Destroy()
	end
end

--------------------------------------------------------------------------------

function modifier_stone_giant_power_dash:OnDestroy()
	if IsServer() then
		local parent = self:GetParent()
		parent:RemoveHorizontalMotionController(self)

		local particle = ParticleManager:CreateParticle(FINISH_PARTICLE, PATTACH_CUSTOMORIGIN, nil)
		ParticleManager:SetParticleControl(particle, 0, parent:GetAbsOrigin())
		ParticleManager:ReleaseParticleIndex(particle)
		EmitSoundOn("Ability.TossImpact", parent)

		if parent:IsAlive() then
			local spot, isFree = self:FindSpot()
			parent:SetAbsOrigin(GetGroundPosition(spot, parent))
			-- There are units everywhere, let him walk out
			if not isFree then
				parent:AddNewModifier(parent, nil, "modifier_phased", { duration = LANDING_PHASED_TIME })
			end
		end
	end
end

--------------------------------------------------------------------------------

function modifier_stone_giant_power_dash:CheckState()
	return {
		[MODIFIER_STATE_STUNNED] = true,
		[MODIFIER_STATE_NO_UNIT_COLLISION] = true,
	}
end

--------------------------------------------------------------------------------

function modifier_stone_giant_power_dash:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_OVERRIDE_ANIMATION,
		MODIFIER_PROPERTY_OVERRIDE_ANIMATION_RATE,
	}
end

--------------------------------------------------------------------------------

function modifier_stone_giant_power_dash:GetOverrideAnimation()
	return ACT_DOTA_RUN
end

--------------------------------------------------------------------------------

function modifier_stone_giant_power_dash:GetOverrideAnimationRate()
	return 2
end
