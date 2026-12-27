-- Creates an ice spirit near Ice Giant every few seconds
modifier_ragnor_ice_spirit = class({})

-- The spirit does not appear closer than this, otherwise it would trigger at once
local MIN_SPAWN_DISTANCE = 200
local SPAWN_ATTEMPTS = 20

--------------------------------------------------------------------------------

function modifier_ragnor_ice_spirit:IsHidden()
	return true
end

--------------------------------------------------------------------------------

function modifier_ragnor_ice_spirit:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_ragnor_ice_spirit:RemoveOnDeath()
	return false
end

--------------------------------------------------------------------------------

function modifier_ragnor_ice_spirit:OnCreated( kv )
	if IsServer() then
		self.interval = self:GetAbility():GetSpecialValueFor("spawn_interval")
		self:StartIntervalThink(self.interval)
	end
end

--------------------------------------------------------------------------------

function modifier_ragnor_ice_spirit:OnIntervalThink()
	if IsServer() then
		local ability = self:GetAbility()
		if not ability or ability:IsNull() then
			return
		end

		-- The interval gets shorter with the ability level
		local interval = ability:GetSpecialValueFor("spawn_interval")
		if interval ~= self.interval then
			self.interval = interval
			self:StartIntervalThink(interval)
		end

		-- hidden is set by Survival:HideHero
		local parent = self:GetParent()
		if not parent:IsAlive() or parent.hidden or parent:IsIllusion() or parent:PassivesDisabled() then
			return
		end

		local position = self:FindSpawnPosition()
		if position then
			CreateModifierThinker(parent, ability, "modifier_ragnor_ice_spirit_thinker",
				{ duration = ability:GetSpecialValueFor("spirit_lifetime") },
				position, parent:GetTeamNumber(), false)
		end
	end
end

--------------------------------------------------------------------------------

function modifier_ragnor_ice_spirit:FindSpawnPosition()
	local origin = self:GetParent():GetAbsOrigin()
	local maxDistance = self:GetAbility():GetSpecialValueFor("spawn_radius")

	for i = 1, SPAWN_ATTEMPTS do
		local position = origin + RandomVector(RandomFloat(MIN_SPAWN_DISTANCE, maxDistance))
		if GridNav:IsTraversable(position) and not GridNav:IsBlocked(position) and GridNav:CanFindPath(origin, position) then
			return GetGroundPosition(position, nil)
		end
	end
end
