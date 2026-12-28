---@class skeleton_thief_concentration:CDOTA_Ability_Lua
skeleton_thief_concentration = class({})
LinkLuaModifier("modifier_skeleton_thief_concentration_attack", "heroes/SkeletonThief/skeleton_thief_concentration.lua", LUA_MODIFIER_MOTION_NONE)

function skeleton_thief_concentration:GetIntrinsicModifierName()
	return "modifier_skeleton_thief_concentration_attack"
end

--------------------------------------------------------------------------------

-- The stack count is the current critical strike chance in percent
---@class modifier_skeleton_thief_concentration_attack:CDOTA_Modifier_Lua
modifier_skeleton_thief_concentration_attack = class({})

function modifier_skeleton_thief_concentration_attack:IsHidden()	return false end
function modifier_skeleton_thief_concentration_attack:IsDebuff()	return false end
function modifier_skeleton_thief_concentration_attack:IsPurgable()	return false end

function modifier_skeleton_thief_concentration_attack:UpdateValues()
	local ability = self:GetAbility()
	self.crit_mult = ability:GetSpecialValueFor("crit_mult")
	self.crit_chance = ability:GetSpecialValueFor("crit_chance")
	self.chance_per_second = ability:GetSpecialValueFor("chance_per_second")
	self.crit_chance_cap = ability:GetSpecialValueFor("crit_chance_cap")
	-- When the chance returns to the initial one, 1 = yes, 0 = no
	self.reset_on_crit = ability:GetSpecialValueFor("reset_on_crit") == 1
	self.reset_on_hit = ability:GetSpecialValueFor("reset_on_hit") == 1
end

function modifier_skeleton_thief_concentration_attack:OnCreated()
	self:UpdateValues()

	if not IsServer() then return end

	self:ResetChance()
	self:StartIntervalThink(1)
end

function modifier_skeleton_thief_concentration_attack:OnRefresh()
	self:UpdateValues()
end

function modifier_skeleton_thief_concentration_attack:ResetChance()
	self:SetStackCount(self.crit_chance)
end

function modifier_skeleton_thief_concentration_attack:OnIntervalThink()
	local parent = self:GetParent()
	-- Break stops the growth, the chance gathered before it stays
	if not parent:IsAlive() or parent:PassivesDisabled() then return end

	self:SetStackCount(math.min(self:GetStackCount() + self.chance_per_second, self.crit_chance_cap))
end

function modifier_skeleton_thief_concentration_attack:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_PREATTACK_CRITICALSTRIKE,
		MODIFIER_EVENT_ON_ATTACK_LANDED,
		MODIFIER_EVENT_ON_TAKEDAMAGE,
	}
end

function modifier_skeleton_thief_concentration_attack:GetModifierPreAttack_CriticalStrike(params)
	if not IsServer() then return end

	local parent = self:GetParent()
	local target = params.target
	if parent:PassivesDisabled() or not target or target:GetTeamNumber() == parent:GetTeamNumber() then return end

	if RollPercentage(self:GetStackCount()) then
		self.crit_record = params.record
		return self.crit_mult
	end
end

function modifier_skeleton_thief_concentration_attack:OnAttackLanded(params)
	if not IsServer() then return end

	local parent = self:GetParent()
	if params.attacker == parent and params.record == self.crit_record then
		self.crit_record = nil
		if self.reset_on_crit then
			self:ResetChance()
		end
	elseif params.target == parent then
		self.hit_record = params.record
	end
end

-- The chance grows only after a full second without damage from attacks
function modifier_skeleton_thief_concentration_attack:OnTakeDamage(params)
	if not IsServer() then return end
	if params.unit ~= self:GetParent() or params.record ~= self.hit_record or params.damage <= 0 then return end

	self.hit_record = nil
	if self.reset_on_hit then
		self:ResetChance()
	end
	self:StartIntervalThink(1)
end
