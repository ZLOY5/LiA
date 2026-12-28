-- The skeleton model instead of Wraith King
modifier_skeleton_thief_model = class({})

--------------------------------------------------------------------------------

function modifier_skeleton_thief_model:IsHidden()
	return true
end

--------------------------------------------------------------------------------

function modifier_skeleton_thief_model:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_skeleton_thief_model:RemoveOnDeath()
	return false
end

--------------------------------------------------------------------------------

function modifier_skeleton_thief_model:GetAttributes()
	return MODIFIER_ATTRIBUTE_PERMANENT
end

--------------------------------------------------------------------------------

-- So that transformations from enemies take priority
function modifier_skeleton_thief_model:GetPriority()
	return MODIFIER_PRIORITY_LOW
end

--------------------------------------------------------------------------------

function modifier_skeleton_thief_model:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_MODEL_CHANGE,
	}
end

--------------------------------------------------------------------------------

function modifier_skeleton_thief_model:GetModifierModelChange()
	return "models/items/wraith_king/frostivus_wraith_king/frostivus_wraith_king_skeleton.vmdl"
end
