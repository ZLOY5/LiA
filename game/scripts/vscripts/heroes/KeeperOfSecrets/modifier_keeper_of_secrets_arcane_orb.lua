-- Stacks = orbs gathered by casting + orbs of the Spherical Staff, which never burn.
-- Every gathered orb lives for its own time, the buff shows the time of the one that goes out first
modifier_keeper_of_secrets_arcane_orb = class({})

-- How often the staff and the time of the orbs are checked
local CHECK_INTERVAL = 0.25

--------------------------------------------------------------------------------

function modifier_keeper_of_secrets_arcane_orb:IsHidden()
	return false
end

--------------------------------------------------------------------------------

function modifier_keeper_of_secrets_arcane_orb:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_keeper_of_secrets_arcane_orb:RemoveOnDeath()
	return false
end

--------------------------------------------------------------------------------

-- The duration belongs to an orb, not to the modifier
function modifier_keeper_of_secrets_arcane_orb:DestroyOnExpire()
	return false
end

--------------------------------------------------------------------------------

function modifier_keeper_of_secrets_arcane_orb:OnCreated( kv )
	if IsServer() then
		-- Times when the gathered orbs go out, the oldest orb is the first
		self.orbs = {}
		self:UpdateOrbs()
		self:StartIntervalThink(CHECK_INTERVAL)
	end
end

--------------------------------------------------------------------------------

function modifier_keeper_of_secrets_arcane_orb:OnIntervalThink()
	if IsServer() then
		self:UpdateOrbs()
	end
end

--------------------------------------------------------------------------------

function modifier_keeper_of_secrets_arcane_orb:UpdateOrbs()
	local ability = self:GetAbility()
	if not ability or ability:IsNull() then
		return
	end

	local now = GameRules:GetGameTime()
	while self.orbs[1] and self.orbs[1] <= now do
		table.remove(self.orbs, 1)
	end

	if self.orbs[1] ~= self.shownTime then
		self.shownTime = self.orbs[1]
		self:SetDuration(self.shownTime and self.shownTime - now or -1, true)
	end

	local orbs = #self.orbs + ability:GetSpecialValueFor("permanent_orbs")
	if orbs ~= self:GetStackCount() then
		self:SetStackCount(orbs)
		self:GetParent():CalculateStatBonus(true)
	end
end

--------------------------------------------------------------------------------

-- At the maximum the new orb takes the place of the oldest one
function modifier_keeper_of_secrets_arcane_orb:AddOrb()
	local ability = self:GetAbility()
	if ability and not ability:IsNull() then
		if #self.orbs >= ability:GetSpecialValueFor("max_orbs") then
			table.remove(self.orbs, 1)
		end
		table.insert(self.orbs, GameRules:GetGameTime() + ability:GetSpecialValueFor("orb_duration"))
		self:UpdateOrbs()
	end
end

--------------------------------------------------------------------------------

-- Returns how many orbs there were. The orbs of the staff are counted too, but they stay
function modifier_keeper_of_secrets_arcane_orb:BurnOrbs()
	self:UpdateOrbs()
	local orbs = self:GetStackCount()
	self.orbs = {}
	self:UpdateOrbs()
	return orbs
end

--------------------------------------------------------------------------------

function modifier_keeper_of_secrets_arcane_orb:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_STATS_INTELLECT_BONUS,
	}
end

--------------------------------------------------------------------------------

function modifier_keeper_of_secrets_arcane_orb:GetModifierBonusStats_Intellect()
	local ability = self:GetAbility()
	if not ability or ability:IsNull() then
		return 0
	end
	return self:GetStackCount() * ability:GetSpecialValueFor("intellect_per_orb")
end
