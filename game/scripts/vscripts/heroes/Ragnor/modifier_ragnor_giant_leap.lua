modifier_ragnor_giant_leap = class({})

-- How long the animation keeps playing after the landing
local GESTURE_TAIL = 0.35

--------------------------------------------------------------------------------

function modifier_ragnor_giant_leap:IsHidden()
	return true
end

--------------------------------------------------------------------------------

function modifier_ragnor_giant_leap:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_ragnor_giant_leap:OnCreated( kv )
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

function modifier_ragnor_giant_leap:UpdateVerticalMotion( me, dt )
	if IsServer() then
		self.elapsed = self.elapsed + dt
		local t = math.min(self.elapsed / self.airTime, 1)

		local position = me:GetAbsOrigin()
		position.z = GetGroundHeight(position, me) + 4 * self.height * t * (1 - t)
		me:SetAbsOrigin(position)

		if t >= 1 then
			self:Destroy()
		end
	end
end

--------------------------------------------------------------------------------

function modifier_ragnor_giant_leap:OnVerticalMotionInterrupted()
	if IsServer() then
		self:Destroy()
	end
end

--------------------------------------------------------------------------------

function modifier_ragnor_giant_leap:OnDestroy()
	if IsServer() then
		local parent = self:GetParent()
		local ability = self:GetAbility()

		parent:RemoveVerticalMotionController(self)

		if not parent:IsAlive() then
			parent:SetAbsOrigin(GetGroundPosition(parent:GetAbsOrigin(), parent))
			parent:RemoveGesture(ACT_DOTA_CAST_ABILITY_3)
			return
		end

		FindClearSpaceForUnit(parent, GetGroundPosition(parent:GetAbsOrigin(), parent), true)

		Timers:CreateTimer(GESTURE_TAIL, function()
			if not parent:IsNull() then
				parent:FadeGesture(ACT_DOTA_CAST_ABILITY_3)
			end
		end)

		if ability and not ability:IsNull() then
			ability:OnLanded()
		end

		-- Otherwise the hero runs after the enemies he has just knocked back
		if not self.hasNewOrder and parent:IsAlive() then
			parent:Hold()
		end
	end
end

--------------------------------------------------------------------------------

function modifier_ragnor_giant_leap:DeclareFunctions()
	return {
		MODIFIER_EVENT_ON_ORDER,
	}
end

--------------------------------------------------------------------------------

-- An order given during the leap is kept after the landing
function modifier_ragnor_giant_leap:OnOrder( params )
	if IsServer() and params.unit == self:GetParent() then
		self.hasNewOrder = true
	end
end

--------------------------------------------------------------------------------

function modifier_ragnor_giant_leap:CheckState()
	return {
		[MODIFIER_STATE_STUNNED] = true,
		[MODIFIER_STATE_NO_UNIT_COLLISION] = true,
	}
end
