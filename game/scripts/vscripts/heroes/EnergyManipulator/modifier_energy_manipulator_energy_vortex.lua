-- An enemy inside the vortex: it can attack and cast, but does not walk by itself
modifier_energy_manipulator_energy_vortex = class({})

local LANDING_TIME = 0.2

--------------------------------------------------------------------------------

function modifier_energy_manipulator_energy_vortex:IsDebuff()
	return true
end

--------------------------------------------------------------------------------

function modifier_energy_manipulator_energy_vortex:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_energy_manipulator_energy_vortex:OnDestroy()
	if IsServer() then
		local parent = self:GetParent()
		if parent:IsAlive() and not parent:HasModifier("modifier_ragnor_push") then
			-- A push without a distance: it finds a free place for everyone from the heap in the center
			parent:AddNewModifier(self:GetCaster(), self:GetAbility(), "modifier_ragnor_push",
				{ duration = LANDING_TIME, distance = 0, x = 1, y = 0 })
		end
	end
end

--------------------------------------------------------------------------------

function modifier_energy_manipulator_energy_vortex:CheckState()
	return {
		[MODIFIER_STATE_ROOTED] = true,
		[MODIFIER_STATE_NO_UNIT_COLLISION] = true,
	}
end
