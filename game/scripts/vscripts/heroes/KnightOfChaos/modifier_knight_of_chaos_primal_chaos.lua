-- Invulnerability and lifesteal; a healthy hero gets a phantom at the end
modifier_knight_of_chaos_primal_chaos = class({})

local LIFESTEAL_PARTICLE = "particles/generic_gameplay/generic_lifesteal.vpcf"

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_primal_chaos:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_primal_chaos:GetStatusEffectName()
	return "particles/status_fx/status_effect_gods_strength.vpcf"
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_primal_chaos:StatusEffectPriority()
	return 10
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_primal_chaos:OnDestroy()
	if not IsServer() then
		return
	end

	local parent = self:GetParent()
	local ability = self:GetAbility()
	if parent:IsAlive() and ability and not ability:IsNull()
	and parent:GetHealthPercent() > ability:GetSpecialValueFor("phantom_health_percent") then
		local phantoms = parent:AddNewModifier(parent, ability, "modifier_knight_of_chaos_phantoms", nil)
		if phantoms then
			phantoms:Summon(parent:GetAbsOrigin())
		end
	end
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_primal_chaos:CheckState()
	return {
		[MODIFIER_STATE_INVULNERABLE] = true,
	}
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_primal_chaos:DeclareFunctions()
	return {
		MODIFIER_EVENT_ON_TAKEDAMAGE,
	}
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_primal_chaos:OnTakeDamage( params )
	local parent = self:GetParent()
	if not IsServer() or params.attacker ~= parent or params.inflictor
	or params.damage_category ~= DOTA_DAMAGE_CATEGORY_ATTACK or not params.unit or params.unit:GetTeamNumber() == parent:GetTeamNumber() then
		return
	end

	local heal = params.damage * self:GetAbility():GetSpecialValueFor("lifesteal_percent") * 0.01
	if heal > 0 then
		parent:Heal(heal, self:GetAbility())
		ParticleManager:ReleaseParticleIndex(ParticleManager:CreateParticle(LIFESTEAL_PARTICLE, PATTACH_ABSORIGIN_FOLLOW, parent))
	end
end
