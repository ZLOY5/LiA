-- An enemy marked by Sacrifice flies up together with Ice Giant
modifier_ragnor_giant_leap_toss = class({})

-- The modifier is removed when Ice Giant lands, the margin keeps it from expiring a frame earlier
local END_DELAY = 0.1

--------------------------------------------------------------------------------

function modifier_ragnor_giant_leap_toss:IsHidden()
	return true
end

--------------------------------------------------------------------------------

function modifier_ragnor_giant_leap_toss:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_ragnor_giant_leap_toss:OnCreated( kv )
	if IsServer() then
		self.airTime = self:GetAbility():GetSpecialValueFor("air_time")
		self.height = self:GetAbility():GetSpecialValueFor("height")
		self.elapsed = 0

		if self:ApplyVerticalMotionController() == false then
			self:Destroy()
		end
	end
end

--------------------------------------------------------------------------------

function modifier_ragnor_giant_leap_toss:UpdateVerticalMotion( me, dt )
	if IsServer() then
		self.elapsed = self.elapsed + dt
		local t = math.min(self.elapsed / self.airTime, 1)

		local position = me:GetAbsOrigin()
		position.z = GetGroundHeight(position, me) + 4 * self.height * t * (1 - t)
		me:SetAbsOrigin(position)

		if self.elapsed >= self.airTime + END_DELAY then
			self:Destroy()
		end
	end
end

--------------------------------------------------------------------------------

function modifier_ragnor_giant_leap_toss:OnVerticalMotionInterrupted()
	if IsServer() then
		self:Destroy()
	end
end

--------------------------------------------------------------------------------

function modifier_ragnor_giant_leap_toss:OnDestroy()
	if IsServer() then
		local parent = self:GetParent()
		parent:RemoveVerticalMotionController(self)
		parent:SetAbsOrigin(GetGroundPosition(parent:GetAbsOrigin(), parent))
	end
end

--------------------------------------------------------------------------------

function modifier_ragnor_giant_leap_toss:CheckState()
	return {
		[MODIFIER_STATE_STUNNED] = true,
		[MODIFIER_STATE_NO_UNIT_COLLISION] = true,
	}
end

--------------------------------------------------------------------------------

function modifier_ragnor_giant_leap_toss:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_OVERRIDE_ANIMATION,
	}
end

--------------------------------------------------------------------------------

function modifier_ragnor_giant_leap_toss:GetOverrideAnimation( params )
	return ACT_DOTA_FLAIL
end
