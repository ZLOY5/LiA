-- An enemy inside the hole: it is not in the game until the hole closes
modifier_energy_manipulator_reality_distortion = class({})

--------------------------------------------------------------------------------

function modifier_energy_manipulator_reality_distortion:IsDebuff()
	return true
end

--------------------------------------------------------------------------------

function modifier_energy_manipulator_reality_distortion:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_energy_manipulator_reality_distortion:OnCreated()
	if IsServer() then
		local parent = self:GetParent()
		self.place = parent:GetAbsOrigin()
		parent:Interrupt()
		parent:AddNoDraw()
	end
end

--------------------------------------------------------------------------------

function modifier_energy_manipulator_reality_distortion:OnDestroy()
	if IsServer() then
		self:GetParent():RemoveNoDraw()
	end
end

--------------------------------------------------------------------------------

-- False if the game itself has moved the unit meanwhile, for example a hero after a duel
function modifier_energy_manipulator_reality_distortion:IsInPlace()
	return (self:GetParent():GetAbsOrigin() - self.place):Length2D() < 50
end

--------------------------------------------------------------------------------

function modifier_energy_manipulator_reality_distortion:CheckState()
	return {
		[MODIFIER_STATE_STUNNED] = true,
		[MODIFIER_STATE_INVULNERABLE] = true,
		[MODIFIER_STATE_OUT_OF_GAME] = true,
		[MODIFIER_STATE_UNSELECTABLE] = true,
		[MODIFIER_STATE_NO_HEALTH_BAR] = true,
		[MODIFIER_STATE_NO_UNIT_COLLISION] = true,
	}
end
