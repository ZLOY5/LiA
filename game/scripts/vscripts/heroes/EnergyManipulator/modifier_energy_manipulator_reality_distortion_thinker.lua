-- The hole: takes in enemies that come to it, and when it closes, all of them appear near the hero
modifier_energy_manipulator_reality_distortion_thinker = class({})

local THINK_INTERVAL = 0.1
local LANDING_TIME = 0.2
local BARREL_SLACK = 4
-- Creeps come in crowds, their sounds must not merge into noise
local ENTER_SOUND_INTERVAL = 0.2
-- Players see a moved unit slide from its old place for a moment, so it is moved first and shown a bit later
local SHOW_DELAY = 0.15
local HOLE_PARTICLE = "particles/units/heroes/hero_enigma/enigma_midnight_pulse.vpcf"
-- A smaller copy of the TI4 blink
local BLINK_PARTICLE = "particles/custom/energy_manipulator/energy_manipulator_distortion_blink.vpcf"

--------------------------------------------------------------------------------

local function PlayBlink( position )
	local particle = ParticleManager:CreateParticle(BLINK_PARTICLE, PATTACH_CUSTOMORIGIN, nil)
	ParticleManager:SetParticleControl(particle, 0, position)
	ParticleManager:ReleaseParticleIndex(particle)
end

--------------------------------------------------------------------------------

-- The thinker is already gone here, so everything comes from outside
local function Appear( caster, ability, victims, exit, damage, damageType )
	local isCaster = not caster:IsNull()
	if isCaster then
		PlayBlink(exit)
		EmitSoundOnLocationWithCaster(exit, "Hero_VoidSpirit.Dissimilate.TeleportIn", caster)
	end

	for _, enemy in pairs(victims) do
		local modifier = not enemy:IsNull() and enemy:FindModifierByName("modifier_energy_manipulator_reality_distortion")
		if modifier then
			local isInPlace = modifier:IsInPlace()
			modifier:Destroy()

			if isCaster and isInPlace and enemy:IsAlive() and enemy:GetTeamNumber() ~= caster:GetTeamNumber()
			and ability and not ability:IsNull() then
				-- A push without a distance: it finds a free place for everyone
				enemy:AddNewModifier(caster, ability, "modifier_ragnor_push",
					{ duration = LANDING_TIME, distance = 0, x = 1, y = 0 })
				ApplyDamage({
					victim = enemy,
					attacker = caster,
					damage = damage,
					damage_type = damageType,
					ability = ability,
				})
			end
		end
	end
end

--------------------------------------------------------------------------------

function modifier_energy_manipulator_reality_distortion_thinker:IsHidden()
	return true
end

--------------------------------------------------------------------------------

function modifier_energy_manipulator_reality_distortion_thinker:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_energy_manipulator_reality_distortion_thinker:OnCreated( kv )
	if IsServer() then
		local ability = self:GetAbility()
		self.radius = ability:GetSpecialValueFor("radius")
		self.maxUnits = ability:GetSpecialValueFor("max_units")
		self.damage = ability:GetSpecialValueFor("damage")
		self.damageType = ability:GetAbilityDamageType()
		self.exitDistance = ability:GetSpecialValueFor("exit_distance")

		self.origin = self:GetParent():GetAbsOrigin()
		self.victims = {}

		self.particle = ParticleManager:CreateParticle(HOLE_PARTICLE, PATTACH_CUSTOMORIGIN, nil)
		ParticleManager:SetParticleControl(self.particle, 0, self.origin)
		ParticleManager:SetParticleControl(self.particle, 1, Vector(self.radius, 0, 0))
		EmitSoundOnLocationWithCaster(self.origin, "Hero_Enigma.BlackHole.Cast", self:GetCaster())

		self:StartIntervalThink(THINK_INTERVAL)
		self:OnIntervalThink()
	end
end

--------------------------------------------------------------------------------

function modifier_energy_manipulator_reality_distortion_thinker:OnIntervalThink()
	if not IsServer() then
		return
	end

	local caster = self:GetCaster()
	if not caster or caster:IsNull() then
		self:Destroy()
		return
	end
	if #self.victims >= self.maxUnits then
		return
	end

	local enemies = FindUnitsInRadius(caster:GetTeamNumber(), self.origin, nil, self.radius,
		DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES, FIND_CLOSEST, false)
	for _, enemy in pairs(enemies) do
		if #self.victims >= self.maxUnits then
			break
		end
		if enemy:HasMovementCapability() and not enemy:IsMegaboss() and not enemy.destructable and not enemy.hidden
		and not enemy:HasModifier("modifier_energy_manipulator_reality_distortion") then
			self:Take(caster, enemy)
		end
	end
end

--------------------------------------------------------------------------------

function modifier_energy_manipulator_reality_distortion_thinker:Take( caster, enemy )
	PlayBlink(enemy:GetAbsOrigin())
	local now = GameRules:GetGameTime()
	if not self.soundTime or now - self.soundTime >= ENTER_SOUND_INTERVAL then
		self.soundTime = now
		EmitSoundOnLocationWithCaster(self.origin, "Hero_VoidSpirit.Pulse.Target", caster)
	end

	-- No other script may move the unit while it is inside
	enemy:RemoveModifierByName("modifier_ragnor_push")
	enemy:RemoveModifierByName("modifier_energy_manipulator_energy_vortex")
	enemy:RemoveModifierByName("modifier_ragnor_push")

	-- The thinker removes the modifier, its own duration is only a safety measure
	enemy:AddNewModifier(caster, self:GetAbility(), "modifier_energy_manipulator_reality_distortion",
		{ duration = self:GetRemainingTime() + 0.5 })
	table.insert(self.victims, enemy)
end

--------------------------------------------------------------------------------

-- A random point near the hero, or the hero's own place if there is a wall or a barrel
function modifier_energy_manipulator_reality_distortion_thinker:GetExit( caster )
	local origin = caster:GetAbsOrigin()
	local angle = RandomFloat(0, 2 * math.pi)
	local x = origin.x + math.cos(angle) * self.exitDistance
	local y = origin.y + math.sin(angle) * self.exitDistance
	local position = Vector(x, y, 0)
	if GridNav:IsTraversable(position) and not GridNav:IsBlocked(position)
	and not BarrelNav:Overlaps(x, y, BARREL_SLACK) then
		return GetGroundPosition(position, caster)
	end
	return origin
end

--------------------------------------------------------------------------------

function modifier_energy_manipulator_reality_distortion_thinker:OnDestroy()
	if IsServer() then
		ParticleManager:DestroyParticle(self.particle, false)
		ParticleManager:ReleaseParticleIndex(self.particle)

		local caster = self:GetCaster()
		local exit
		if caster and not caster:IsNull() then
			exit = self:GetExit(caster)
		end
		for _, enemy in pairs(self.victims) do
			if not enemy:IsNull() then
				self:MoveHidden(caster, enemy, exit)
			end
		end

		if exit and #self.victims > 0 then
			local ability, victims, damage, damageType = self:GetAbility(), self.victims, self.damage, self.damageType
			Timers:CreateTimer(SHOW_DELAY, function()
				Appear(caster, ability, victims, exit, damage, damageType)
			end)
		end
		UTIL_Remove(self:GetParent())
	end
end

--------------------------------------------------------------------------------

-- To the exit, but still inside the hole
function modifier_energy_manipulator_reality_distortion_thinker:MoveHidden( caster, enemy, exit )
	local modifier = enemy:FindModifierByName("modifier_energy_manipulator_reality_distortion")
	if not modifier then
		return
	end
	-- After a duel the enemy may already be an ally at another place
	if not exit or not enemy:IsAlive() or not modifier:IsInPlace() or enemy:GetTeamNumber() == caster:GetTeamNumber() then
		modifier:Destroy()
		return
	end
	enemy:SetAbsOrigin(exit)
	modifier.place = exit
end
