-- The red form, see abyss_prisoner_blood_bond
modifier_abyss_prisoner_red_form = class({})

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_red_form:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_red_form:RemoveOnDeath()
	return false
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_red_form:GetTexture()
	return "custom/abyss_prisoner_red_form"
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_red_form:GetStatusEffectName()
	return "particles/status_fx/status_effect_gods_strength.vpcf"
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_red_form:StatusEffectPriority()
	return 10
end

--------------------------------------------------------------------------------

function modifier_abyss_prisoner_red_form:OnCreated( kv )
	if IsServer() then
		local parent = self:GetParent()
		local origin = parent:GetAbsOrigin()
		local particle = ParticleManager:CreateParticle("particles/units/heroes/hero_sven/sven_spell_gods_strength_ambient.vpcf", PATTACH_CUSTOMORIGIN, parent)
		ParticleManager:SetParticleControlEnt(particle, 0, parent, PATTACH_POINT_FOLLOW, "attach_weapon", origin, true)
		ParticleManager:SetParticleControlEnt(particle, 2, parent, PATTACH_POINT_FOLLOW, "attach_eyes", origin, true)
		self:AddParticle(particle, false, false, -1, false, false)
	end
end
