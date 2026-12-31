-- The dash itself
-- kv: x and y - the chosen point
modifier_abyss_prisoner_essence_shift = class({})

local THINK_INTERVAL = 0.03
local TRAIL_PARTICLE = "particles/units/heroes/hero_phantom_lancer/phantomlancer_edge_boost.vpcf"

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_essence_shift:IsHidden()
	return true
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_essence_shift:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_essence_shift:GetEffectName()
	return TRAIL_PARTICLE
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_essence_shift:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_essence_shift:OnCreated( kv )
	if IsServer() then
		local ability = self:GetAbility()
		local origin = self:GetParent():GetAbsOrigin()
		self.direction = Vector(kv.x - origin.x, kv.y - origin.y, 0)
		self.left = math.min(self.direction:Length2D(), ability:GetSpecialValueFor("distance"))
		if self.left > 1 then
			self.direction = self.direction:Normalized()
			self:GetParent():SetForwardVector(self.direction)
		end
		self.speed = ability:GetSpecialValueFor("speed")
		self.lastThink = GameRules:GetGameTime()
		self:StartIntervalThink(THINK_INTERVAL)
	end
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_essence_shift:OnIntervalThink()
	if IsServer() then
		local now = GameRules:GetGameTime()
		local step = math.min((now - self.lastThink) * self.speed, self.left)
		self.lastThink = now
		self.left = self.left - step

		local parent = self:GetParent()
		local position = parent:GetAbsOrigin() + self.direction * step
		if step > 0 and GridNav:IsTraversable(position) then
			parent:SetAbsOrigin(GetGroundPosition(position, parent))
		else
			self.left = 0
		end

		if self.left <= 1 then
			self.isFinished = true
			self:Destroy()
		end
	end
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_essence_shift:OnDestroy()
	if IsServer() then
		local parent = self:GetParent()
		if parent:IsAlive() then
			FindClearSpaceForUnit(parent, parent:GetAbsOrigin(), true)
			if self.isFinished then
				self:GetAbility():ChangeForm()
			end
		end
	end
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_essence_shift:CheckState()
	return {
		[MODIFIER_STATE_STUNNED] = true,
		[MODIFIER_STATE_NO_UNIT_COLLISION] = true,
	}
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_essence_shift:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_OVERRIDE_ANIMATION,
	}
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_essence_shift:GetOverrideAnimation( params )
	return ACT_DOTA_RUN
end
