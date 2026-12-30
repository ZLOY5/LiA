energy_manipulator_energy_burst = class({})

local AREA_PARTICLE = "particles/units/heroes/hero_enigma/enigma_midnight_pulse.vpcf"
local WAVE_PARTICLE = "particles/units/heroes/hero_void_spirit/pulse/void_spirit_pulse.vpcf"
local BLACK_HOLE_ANIMATION_TIME = 4.3

--------------------------------------------------------------------------------

function energy_manipulator_energy_burst:GetAOERadius()
	return self:GetSpecialValueFor("radius")
end

--------------------------------------------------------------------------------

-- Enigma has no looping channel animation, so the one of Black Hole is slowed down to last the whole channel
function energy_manipulator_energy_burst:GetPlaybackRateOverride()
	return BLACK_HOLE_ANIMATION_TIME / (self:GetCastPoint() + self:GetChannelTime())
end

--------------------------------------------------------------------------------

-- The mana of the cast pays for the first wave, every next one is paid a second before it
function energy_manipulator_energy_burst:OnSpellStart()
	local caster = self:GetCaster()
	self.point = GetGroundPosition(self:GetCursorPosition(), caster)
	self.radius = self:GetSpecialValueFor("radius")
	self.interval = self:GetSpecialValueFor("wave_interval")
	self.wavesLeft = math.floor(self:GetChannelTime() / self.interval + 0.5)
	self.elapsed = 0

	self.particle = ParticleManager:CreateParticle(AREA_PARTICLE, PATTACH_CUSTOMORIGIN, nil)
	ParticleManager:SetParticleControl(self.particle, 0, self.point)
	ParticleManager:SetParticleControl(self.particle, 1, Vector(self.radius, 0, 0))
	EmitSoundOnLocationWithCaster(self.point, "Hero_Enigma.Midnight_Pulse", caster)
end

--------------------------------------------------------------------------------

function energy_manipulator_energy_burst:OnChannelThink( passed )
	if not IsServer() or not self.wavesLeft then
		return
	end

	self.elapsed = self.elapsed + passed
	if self.elapsed < self.interval or self.wavesLeft <= 0 then
		return
	end
	self.elapsed = self.elapsed - self.interval
	self:Wave()

	if self.wavesLeft > 0 then
		local caster = self:GetCaster()
		local cost = self:GetManaCost(-1)
		if caster:GetMana() < cost then
			caster:InterruptChannel()
			return
		end
		caster:SpendMana(cost, self)
	end
end

--------------------------------------------------------------------------------

function energy_manipulator_energy_burst:OnChannelFinish( interrupted )
	-- The last wave comes exactly at the end, a think may not have caught it
	if not interrupted and self.wavesLeft == 1 then
		self:Wave()
	end
	self.wavesLeft = nil
	self:GetCaster():FadeGesture(ACT_DOTA_CAST_ABILITY_4)

	if self.particle then
		ParticleManager:DestroyParticle(self.particle, false)
		ParticleManager:ReleaseParticleIndex(self.particle)
		self.particle = nil
	end
end

--------------------------------------------------------------------------------

function energy_manipulator_energy_burst:Wave()
	self.wavesLeft = self.wavesLeft - 1
	local caster = self:GetCaster()

	local particle = ParticleManager:CreateParticle(WAVE_PARTICLE, PATTACH_CUSTOMORIGIN, nil)
	ParticleManager:SetParticleControl(particle, 0, self.point)
	ParticleManager:SetParticleControl(particle, 1, Vector(self.radius * 2, 0, 0))
	ParticleManager:ReleaseParticleIndex(particle)
	EmitSoundOnLocationWithCaster(self.point, "Hero_VoidSpirit.Pulse", caster)

	local enemies = FindUnitsInRadius(caster:GetTeamNumber(), self.point, nil, self.radius,
		DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		DOTA_UNIT_TARGET_FLAG_NONE, FIND_ANY_ORDER, false)
	for _, enemy in pairs(enemies) do
		ApplyDamage({
			victim = enemy,
			attacker = caster,
			damage = self:GetSpecialValueFor("damage"),
			damage_type = self:GetAbilityDamageType(),
			ability = self,
		})
	end
end
