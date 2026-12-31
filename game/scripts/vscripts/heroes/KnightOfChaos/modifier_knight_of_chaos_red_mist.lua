-- Lost in the mist: out of the game until it clears
modifier_knight_of_chaos_red_mist = class({})

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_red_mist:IsDebuff()
	return true
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_red_mist:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_red_mist:OnCreated( kv )
	if IsServer() then
		self:GetParent():AddNoDraw()
	end
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_red_mist:OnDestroy()
	if IsServer() then
		-- A hero hidden by the game itself stays hidden
		if not self:GetParent().hidden then
			self:GetParent():RemoveNoDraw()
		end
	end
end

--------------------------------------------------------------------------------

-- Units come out standing, not finishing the animation of the stun
function modifier_knight_of_chaos_red_mist:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_OVERRIDE_ANIMATION,
	}
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_red_mist:GetOverrideAnimation( params )
	return ACT_DOTA_IDLE
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_red_mist:CheckState()
	return {
		[MODIFIER_STATE_STUNNED] = true,
		[MODIFIER_STATE_INVULNERABLE] = true,
		[MODIFIER_STATE_OUT_OF_GAME] = true,
		[MODIFIER_STATE_NO_HEALTH_BAR] = true,
		[MODIFIER_STATE_NO_UNIT_COLLISION] = true,
		[MODIFIER_STATE_UNSELECTABLE] = true,
	}
end
