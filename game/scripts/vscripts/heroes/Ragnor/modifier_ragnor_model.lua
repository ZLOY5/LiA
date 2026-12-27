-- The ice golem model instead of Pangolier
modifier_ragnor_model = class({})

--------------------------------------------------------------------------------

function modifier_ragnor_model:IsHidden()
	return true
end

--------------------------------------------------------------------------------

function modifier_ragnor_model:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_ragnor_model:RemoveOnDeath()
	return false
end

--------------------------------------------------------------------------------

function modifier_ragnor_model:GetAttributes()
	return MODIFIER_ATTRIBUTE_PERMANENT
end

--------------------------------------------------------------------------------

-- So that transformations from enemies take priority
function modifier_ragnor_model:GetPriority()
	return MODIFIER_PRIORITY_LOW
end

--------------------------------------------------------------------------------

function modifier_ragnor_model:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_MODEL_CHANGE,
	}
end

--------------------------------------------------------------------------------

function modifier_ragnor_model:GetModifierModelChange()
	return "models/creeps/ice_biome/frostbitten/n_creep_frostbitten_swollen01.vmdl"
end
