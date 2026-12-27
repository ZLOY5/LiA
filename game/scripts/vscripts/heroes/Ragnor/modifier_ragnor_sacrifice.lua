modifier_ragnor_sacrifice = class({})

local HIT_SOUND_DELAY = 0.03

--------------------------------------------------------------------------------

function modifier_ragnor_sacrifice:IsHidden()
	return false
end

--------------------------------------------------------------------------------

function modifier_ragnor_sacrifice:IsDebuff()
	return true
end

--------------------------------------------------------------------------------

function modifier_ragnor_sacrifice:IsPurgable()
	return true
end

--------------------------------------------------------------------------------

function modifier_ragnor_sacrifice:OnCreated()
	if IsServer() then
		self:CreateMarkEffect()
	end
end

--------------------------------------------------------------------------------

function modifier_ragnor_sacrifice:OnRefresh()
	if IsServer() then
		self:DestroyMarkEffect()
		self:CreateMarkEffect()
	end
end

--------------------------------------------------------------------------------

function modifier_ragnor_sacrifice:OnDestroy()
	if IsServer() then
		self:DestroyMarkEffect()
	end
end

--------------------------------------------------------------------------------

-- The effect stops by itself after the time in control point 1 (y), so GetEffectName can't be used
function modifier_ragnor_sacrifice:CreateMarkEffect()
	self.markEffect = ParticleManager:CreateParticle("particles/units/heroes/hero_invoker/invoker_cold_snap_overhead.vpcf", PATTACH_OVERHEAD_FOLLOW, self:GetParent())
	-- All parts of the effect stand at control point 3, and the effect itself places it only once, at the start
	ParticleManager:SetParticleControlEnt(self.markEffect, 3, self:GetParent(), PATTACH_OVERHEAD_FOLLOW, "", self:GetParent():GetAbsOrigin(), true)
	ParticleManager:SetParticleControl(self.markEffect, 1, Vector(0, self:GetDuration(), 0))
end

--------------------------------------------------------------------------------

function modifier_ragnor_sacrifice:DestroyMarkEffect()
	if self.markEffect then
		ParticleManager:DestroyParticle(self.markEffect, false)
		ParticleManager:ReleaseParticleIndex(self.markEffect)
		self.markEffect = nil
	end
end

--------------------------------------------------------------------------------

function modifier_ragnor_sacrifice:DeclareFunctions()
	return {
		MODIFIER_EVENT_ON_ATTACK_LANDED,
	}
end

--------------------------------------------------------------------------------

function modifier_ragnor_sacrifice:OnAttackLanded( params )
	if IsServer() then
		local parent = self:GetParent()
		local caster = self:GetCaster()
		local ability = self:GetAbility()

		if params.target ~= parent or params.attacker ~= caster or not ability or ability:IsNull() then
			return
		end

		-- The values are read before the damage: it can kill the enemy and the modifier would be gone
		local stunDuration = ability:GetSpecialValueFor("stun_duration")

		-- No hit sound if the enemy dies from this hit
		Timers:CreateTimer(HIT_SOUND_DELAY, function()
			if IsValidEntity(parent) and parent:IsAlive() then
				EmitSoundOn("Hero_Invoker.ColdSnap.Freeze", parent)
			end
		end)

		-- The effect flashes every time control point 2 changes
		if self.markEffect then
			ParticleManager:SetParticleControl(self.markEffect, 2, Vector(GameRules:GetGameTime(), 0, 0))
		end

		ApplyDamage({
			victim = parent,
			attacker = caster,
			damage = ability:GetSpecialValueFor("bonus_damage"),
			damage_type = ability:GetAbilityDamageType(),
			ability = ability,
		})

		if not parent:IsNull() and parent:IsAlive() then
			parent:AddNewModifier(caster, ability, "modifier_stunned", { duration = stunDuration })
		end
	end
end
