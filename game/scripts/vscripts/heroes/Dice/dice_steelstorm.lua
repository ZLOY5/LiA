---@class dice_steelstorm:CDOTA_Ability_Lua
dice_steelstorm = class({})
LinkLuaModifier("modifier_steelstorm", "heroes/Dice/dice_steelstorm.lua", LUA_MODIFIER_MOTION_NONE)

function dice_steelstorm:OnSpellStart()
	local caster = self:GetCaster()

	caster:AddNewModifier(caster, self, "modifier_steelstorm", {
		duration = self:GetSpecialValueFor("duration")
	})
end

--------------------------------------------------------------------------------

local SPIN_ACTIVITY = ACT_DOTA_CAST_ABILITY_3	-- Counter Helix, один оборот на 360 градусов
local SPIN_RATE = 1.0							-- скорость вращения: 1.0 - оборот за 0.47 секунды

---@class modifier_steelstorm:CDOTA_Modifier_Lua
modifier_steelstorm = class({})

function modifier_steelstorm:IsHidden()		return false end
function modifier_steelstorm:IsDebuff()		return false end
function modifier_steelstorm:IsPurgable()	return false end

function modifier_steelstorm:OnCreated()
	if not IsServer() then return end

	local parent = self:GetParent()
	local radius = self:GetAbility():GetSpecialValueFor("steelstorm_radius")

	local particle = ParticleManager:CreateParticle("particles/units/heroes/hero_juggernaut/juggernaut_blade_fury.vpcf", PATTACH_ABSORIGIN_FOLLOW, parent)
	ParticleManager:SetParticleControl(particle, 5, Vector(radius, 0, 0))
	self:AddParticle(particle, false, false, -1, false, false)

	parent:EmitSound("Hero_Juggernaut.BladeFuryStart")

	self:StartIntervalThink(self:GetAbility():GetSpecialValueFor("steelstorm_damage_tick"))
	self:StartSpin()
end

-- Анимация сама не повторяется, поэтому перезапускаем её после каждого оборота
function modifier_steelstorm:StartSpin()
	local parent = self:GetParent()

	-- counter_helix_smooth есть только в нашей модели game/models/heroes/axe/axe.vmdl_c, где оборот ровный.
	-- В модели Valve оборот замедляется к концу, поэтому там перезапускаем чуть раньше.
	local duration = parent:SequenceDuration("counter_helix_smooth") or 0
	local smooth = duration > 0 and duration == parent:SequenceDuration("counter_helix_anim")
	local frames = smooth and 14 or 12
	print("[steelstorm] axe model: " .. (smooth and "LiA (smooth)" or "Valve"))

	-- минус 0.01, чтобы из-за округления не пропустить нужный тик
	local period = frames / 30 / SPIN_RATE - 0.01

	parent:SetContextThink("dice_steelstorm_spin", function()
		if self:IsNull() or self.spin_stopped then
			return nil
		end

		parent:StartGestureWithPlaybackRate(SPIN_ACTIVITY, SPIN_RATE)
		return period
	end, 0)
end

function modifier_steelstorm:OnIntervalThink()
	local parent = self:GetParent()
	local ability = self:GetAbility()
	if not ability then return end

	local targets = FindUnitsInRadius(
		parent:GetTeamNumber(),
		parent:GetAbsOrigin(),
		nil,
		ability:GetSpecialValueFor("steelstorm_radius"),
		DOTA_UNIT_TARGET_TEAM_ENEMY,
		DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES,
		FIND_ANY_ORDER,
		false
	)

	-- AbilityDamage - урон в секунду
	local damage = ability:GetAbilityDamage() * ability:GetSpecialValueFor("steelstorm_damage_tick")

	for _, unit in pairs(targets) do
		ApplyDamage({
			victim = unit,
			attacker = parent,
			damage = damage,
			damage_type = DAMAGE_TYPE_PURE,
			ability = ability,
		})
	end
end

function modifier_steelstorm:OnDestroy()
	if not IsServer() then return end

	local parent = self:GetParent()

	self.spin_stopped = true
	parent:FadeGesture(SPIN_ACTIVITY)

	parent:StopSound("Hero_Juggernaut.BladeFuryStart")
	parent:EmitSound("Hero_Juggernaut.BladeFuryStop")
end

function modifier_steelstorm:CheckState()
	return {
		[MODIFIER_STATE_MAGIC_IMMUNE]	= true,
		[MODIFIER_STATE_SILENCED]		= true,
		[MODIFIER_STATE_DISARMED]		= true,
	}
end
