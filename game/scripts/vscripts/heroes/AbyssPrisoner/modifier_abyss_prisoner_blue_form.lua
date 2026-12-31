-- The blue form, see abyss_prisoner_blood_bond
modifier_abyss_prisoner_blue_form = class({})

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_blue_form:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_blue_form:RemoveOnDeath()
	return false
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_blue_form:GetTexture()
	return "custom/abyss_prisoner_blue_form"
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_blue_form:GetStatusEffectName()
	return "particles/custom/abyss_prisoner/status_effect_gods_strength_blue.vpcf"
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_blue_form:StatusEffectPriority()
	return 10
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_blue_form:OnCreated( kv )
	if IsServer() then
		local parent = self:GetParent()
		local origin = parent:GetAbsOrigin()
		local particle = ParticleManager:CreateParticle("particles/units/heroes/hero_sven/sven_spell_gods_strength_ambient.vpcf", PATTACH_CUSTOMORIGIN, parent)
		ParticleManager:SetParticleControlEnt(particle, 0, parent, PATTACH_POINT_FOLLOW, "attach_weapon", origin, true)
		ParticleManager:SetParticleControlEnt(particle, 2, parent, PATTACH_POINT_FOLLOW, "attach_eyes", origin, true)
		-- The color of the effect: 60 is the color itself, 61 turns it on
		ParticleManager:SetParticleControl(particle, 60, Vector(60, 64, 255))
		ParticleManager:SetParticleControl(particle, 61, Vector(1, 0, 0))
		self:AddParticle(particle, false, false, -1, false, false)
	end
end
