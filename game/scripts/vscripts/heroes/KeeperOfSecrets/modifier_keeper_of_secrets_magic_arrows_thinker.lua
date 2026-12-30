-- Launches the arrows of one cast one by one and moves them.
-- An arrow follows the target along an arc: right and left in turn. It hits everybody on its way once, and the target at the end.
modifier_keeper_of_secrets_magic_arrows_thinker = class({})

local THINK_INTERVAL = 0.03
local ARROW_PARTICLE = "particles/custom/keeper_of_secrets/keeper_of_secrets_arrow.vpcf"
local HIT_PARTICLE = "particles/custom/keeper_of_secrets/keeper_of_secrets_hit.vpcf"
local ARROW_HEIGHT = 100
-- The particle flies by itself to control point 1, so this point is kept ahead of the arrow
local LEAD_TIME = 0.1
-- Hits come in crowds, so the sound is not played more often than this
local HIT_SOUND_INTERVAL = 0.1

--------------------------------------------------------------------------------

function modifier_keeper_of_secrets_magic_arrows_thinker:IsHidden()
	return true
end

--------------------------------------------------------------------------------

function modifier_keeper_of_secrets_magic_arrows_thinker:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_keeper_of_secrets_magic_arrows_thinker:OnCreated( kv )
	if IsServer() then
		local ability = self:GetAbility()
		self.damage = ability:GetSpecialValueFor("damage")
		self.damageType = ability:GetAbilityDamageType()
		self.radius = ability:GetSpecialValueFor("arrow_radius")
		self.speed = ability:GetSpecialValueFor("arrow_speed")
		self.arc = ability:GetSpecialValueFor("arrow_arc")
		self.launchInterval = ability:GetSpecialValueFor("arrow_interval")

		self.left = kv.count
		self.target = EntIndexToHScript(kv.target)
		self.finish = self.target:GetAbsOrigin()
		self.arrows = {}
		self.side = 1

		self.lastThink = GameRules:GetGameTime()
		self.nextLaunch = self.lastThink
		self:StartIntervalThink(THINK_INTERVAL)
	end
end

--------------------------------------------------------------------------------

function modifier_keeper_of_secrets_magic_arrows_thinker:IsTargetAlive()
	local target = self.target
	return target and not target:IsNull() and target:IsAlive() and not target.hidden
end

--------------------------------------------------------------------------------

function modifier_keeper_of_secrets_magic_arrows_thinker:OnIntervalThink()
	if not IsServer() then
		return
	end

	local caster = self:GetCaster()
	local ability = self:GetAbility()
	if not caster or caster:IsNull() or not ability or ability:IsNull() then
		self:Destroy()
		return
	end

	local now = GameRules:GetGameTime()
	local passed = now - self.lastThink
	self.lastThink = now

	-- If the target is dead, the arrows fly to the place where it was
	if self:IsTargetAlive() then
		self.finish = self.target:GetAbsOrigin()
	end

	if not caster:IsAlive() or caster.hidden then
		self.left = 0
	end
	if self.left > 0 and now >= self.nextLaunch - 0.001 then
		self.left = self.left - 1
		self.nextLaunch = self.nextLaunch + self.launchInterval
		self:Launch(caster)
	end

	for i = #self.arrows, 1, -1 do
		if self:MoveArrow(self.arrows[i], passed) then
			table.remove(self.arrows, i)
		end
	end

	if self.left <= 0 and #self.arrows == 0 then
		self:Destroy()
	end
end

--------------------------------------------------------------------------------

function modifier_keeper_of_secrets_magic_arrows_thinker:Launch( caster )
	local arrow = {
		start = caster:GetAbsOrigin(),
		travelled = 0,
		side = self.side,
		hit = {},
	}
	self.side = -self.side
	table.insert(self.arrows, arrow)

	local hand = caster:GetAttachmentOrigin(caster:ScriptLookupAttachment("attach_attack1"))
	arrow.particle = ParticleManager:CreateParticle(ARROW_PARTICLE, PATTACH_CUSTOMORIGIN, nil)
	ParticleManager:SetParticleControl(arrow.particle, 0, hand)
	ParticleManager:SetParticleControl(arrow.particle, 3, hand)
	ParticleManager:SetParticleControl(arrow.particle, 9, hand)
	self:UpdateParticle(arrow)
	EmitSoundOn("Hero_SkywrathMage.ArcaneBolt.Cast", caster)
end

--------------------------------------------------------------------------------

-- Where the arrow is after the given way along the straight line
function modifier_keeper_of_secrets_magic_arrows_thinker:GetArrowPosition( arrow, travelled )
	local way = self.finish - arrow.start
	way.z = 0
	local length = way:Length2D()
	if travelled >= length then
		return Vector(self.finish.x, self.finish.y, 0), true
	end

	local x, y = way.x / length, way.y / length
	local offset = 4 * self.arc * (travelled / length) * (1 - travelled / length) * arrow.side
	return Vector(arrow.start.x + x * travelled - y * offset, arrow.start.y + y * travelled + x * offset, 0), false
end

--------------------------------------------------------------------------------

function modifier_keeper_of_secrets_magic_arrows_thinker:UpdateParticle( arrow )
	local position = self:GetArrowPosition(arrow, arrow.travelled)
	local ahead = self:GetArrowPosition(arrow, arrow.travelled + self.speed * LEAD_TIME)
	local speed = math.max((ahead - position):Length2D() / LEAD_TIME, self.speed)
	ParticleManager:SetParticleControl(arrow.particle, 1, GetGroundPosition(ahead, nil) + Vector(0, 0, ARROW_HEIGHT))
	ParticleManager:SetParticleControl(arrow.particle, 2, Vector(speed, 0, 0))
end

--------------------------------------------------------------------------------

-- Returns true when the arrow has reached the end of its way
function modifier_keeper_of_secrets_magic_arrows_thinker:MoveArrow( arrow, passed )
	arrow.travelled = arrow.travelled + self.speed * passed
	local position, isFinished = self:GetArrowPosition(arrow, arrow.travelled)
	self:UpdateParticle(arrow)

	local enemies = FindUnitsInRadius(self:GetCaster():GetTeamNumber(), position, nil, self.radius,
		DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		DOTA_UNIT_TARGET_FLAG_NONE, FIND_ANY_ORDER, false)
	for _, enemy in pairs(enemies) do
		local index = enemy:entindex()
		if enemy ~= self.target and not arrow.hit[index] then
			arrow.hit[index] = true
			self:Hit(enemy)
		end
	end

	if isFinished then
		if self:IsTargetAlive() and not self.target:IsMagicImmune() and not self.target:IsInvulnerable() then
			EmitSoundOn("Hero_SkywrathMage.ArcaneBolt.Impact", self.target)
			self:Damage(self.target)
		end
		self:RemoveParticle(arrow)
	end
	return isFinished
end

--------------------------------------------------------------------------------

-- An enemy on the way
function modifier_keeper_of_secrets_magic_arrows_thinker:Hit( enemy )
	local position = enemy:GetAbsOrigin() + Vector(0, 0, ARROW_HEIGHT)
	local particle = ParticleManager:CreateParticle(HIT_PARTICLE, PATTACH_CUSTOMORIGIN, nil)
	ParticleManager:SetParticleControl(particle, 0, position)
	ParticleManager:SetParticleControl(particle, 3, position)
	ParticleManager:ReleaseParticleIndex(particle)

	local now = GameRules:GetGameTime()
	if not self.lastHitSound or now - self.lastHitSound >= HIT_SOUND_INTERVAL then
		self.lastHitSound = now
		EmitSoundOn("Hero_SkywrathMage.ProjectileImpact", enemy)
	end

	self:Damage(enemy)
end

--------------------------------------------------------------------------------

function modifier_keeper_of_secrets_magic_arrows_thinker:Damage( enemy )
	ApplyDamage({
		victim = enemy,
		attacker = self:GetCaster(),
		damage = self.damage,
		damage_type = self.damageType,
		ability = self:GetAbility(),
	})
end

--------------------------------------------------------------------------------

function modifier_keeper_of_secrets_magic_arrows_thinker:RemoveParticle( arrow )
	-- The flash of the hit is played by the particle itself
	ParticleManager:DestroyParticle(arrow.particle, false)
	ParticleManager:ReleaseParticleIndex(arrow.particle)
end

--------------------------------------------------------------------------------

function modifier_keeper_of_secrets_magic_arrows_thinker:OnDestroy()
	if IsServer() then
		for _, arrow in pairs(self.arrows or {}) do
			self:RemoveParticle(arrow)
		end
		self.arrows = {}
		UTIL_Remove(self:GetParent())
	end
end
