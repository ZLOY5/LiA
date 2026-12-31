-- Makes an illusion of the phantom instead of modifier_illusion, paints it red, tells the hero when it disappears
modifier_knight_of_chaos_phantom = class({})

-- Survival:OnEntityKilled looks at the dead unit for one more second
local REMOVE_DELAY = 1.5

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_phantom:IsHidden()
	return true
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_phantom:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_phantom:OnCreated( kv )
	if IsServer() then
		self.outgoingDamage = kv.outgoing_damage
		self:ChangeLiving(1)
	end
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_phantom:OnDestroy()
	if IsServer() then
		self:ChangeLiving(-1)
		-- Vanishes at once, without the death animation
		local phantom = self:GetParent()
		phantom:AddNoDraw()
		Timers:CreateTimer(REMOVE_DELAY, function()
			if IsValidEntity(phantom) then
				UTIL_Remove(phantom)
			end
		end)
	end
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_phantom:ChangeLiving( change )
	local hero = self:GetCaster()
	local phantoms = hero and not hero:IsNull() and hero:FindModifierByName("modifier_knight_of_chaos_phantoms")
	if phantoms then
		phantoms:ChangeLiving(change)
	end
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_phantom:CheckState()
	return {
		[MODIFIER_STATE_NO_UNIT_COLLISION] = true,
		-- Active items of an illusion must not work
		[MODIFIER_STATE_MUTED] = true,
	}
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_phantom:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_IS_ILLUSION,
		MODIFIER_PROPERTY_DAMAGEOUTGOING_PERCENTAGE_ILLUSION,
		MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE,
	}
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_phantom:GetIsIllusion()
	return 1
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_phantom:GetModifierDamageOutgoing_Percentage_Illusion()
	return self.outgoingDamage or 0
end

--------------------------------------------------------------------------------

-- Takes no damage at all
function modifier_knight_of_chaos_phantom:GetModifierIncomingDamage_Percentage()
	return -100
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_phantom:GetStatusEffectName()
	return "particles/status_fx/chaos_knight_armageddon_illusion_status_effect.vpcf"
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_phantom:StatusEffectPriority()
	return 10000
end
