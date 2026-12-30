-- On the hero: invisible while the circle is channelled
modifier_voodoo_shaman_circle_of_death = class({})

--------------------------------------------------------------------------------

function modifier_voodoo_shaman_circle_of_death:IsHidden()
	return false
end

--------------------------------------------------------------------------------

function modifier_voodoo_shaman_circle_of_death:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_voodoo_shaman_circle_of_death:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_INVISIBILITY_LEVEL,
	}
end

--------------------------------------------------------------------------------

function modifier_voodoo_shaman_circle_of_death:GetModifierInvisibilityLevel()
	return 1
end

--------------------------------------------------------------------------------

function modifier_voodoo_shaman_circle_of_death:CheckState()
	return {
		[MODIFIER_STATE_INVISIBLE] = true,
	}
end
