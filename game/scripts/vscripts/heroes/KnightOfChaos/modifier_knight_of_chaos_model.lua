-- The horned knight model instead of Primal Beast, also on the phantoms
modifier_knight_of_chaos_model = class({})

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_model:IsHidden()
	return true
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_model:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_model:RemoveOnDeath()
	return false
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_model:GetAttributes()
	return MODIFIER_ATTRIBUTE_PERMANENT
end

--------------------------------------------------------------------------------

-- So that transformations from enemies take priority
function modifier_knight_of_chaos_model:GetPriority()
	return MODIFIER_PRIORITY_LOW
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_model:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_MODEL_CHANGE,
	}
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_model:GetModifierModelChange()
	return "models/creeps/omniknight_golem/omniknight_golem.vmdl"
end
