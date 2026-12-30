-- On a cursed enemy: every damage it takes adds more and more damage.
-- The stack count is the step which the next damage will use.
modifier_voodoo_shaman_curse = class({})

--------------------------------------------------------------------------------

function modifier_voodoo_shaman_curse:IsHidden()
	return false
end

--------------------------------------------------------------------------------

function modifier_voodoo_shaman_curse:IsDebuff()
	return true
end

--------------------------------------------------------------------------------

function modifier_voodoo_shaman_curse:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_voodoo_shaman_curse:OnCreated( kv )
	if not IsServer() then
		return
	end

	self:ReadValues()

	local particle = ParticleManager:CreateParticle("particles/units/heroes/hero_witchdoctor/witchdoctor_maledict.vpcf", PATTACH_ABSORIGIN_FOLLOW, self:GetParent())
	ParticleManager:SetParticleControl(particle, 1, Vector(2, 0, 0))
	self:AddParticle(particle, false, false, -1, false, false)
end

--------------------------------------------------------------------------------

function modifier_voodoo_shaman_curse:OnRefresh( kv )
	if IsServer() then
		self:ReadValues()
	end
end

--------------------------------------------------------------------------------

function modifier_voodoo_shaman_curse:ReadValues()
	local ability = self:GetAbility()
	self.pool = ability.pool
	self.step_damage = ability:GetSpecialValueFor("step_damage")
	self.max_steps = ability:GetSpecialValueFor("max_steps")
	self:SetStackCount(1)
end

--------------------------------------------------------------------------------

function modifier_voodoo_shaman_curse:DeclareFunctions()
	return {
		MODIFIER_EVENT_ON_TAKEDAMAGE,
	}
end

--------------------------------------------------------------------------------

function modifier_voodoo_shaman_curse:OnTakeDamage( params )
	if not IsServer() then
		return
	end

	local parent = self:GetParent()
	local ability = self:GetAbility()
	if params.unit ~= parent or params.damage <= 0 or not parent:IsAlive() then
		return
	end
	if not ability or ability:IsNull() or params.inflictor == ability then
		return
	end

	local step = self:GetStackCount()
	local damage = math.min(self.step_damage * step, self.pool.left)
	if damage <= 0 then
		return
	end
	self.pool.left = self.pool.left - damage
	self:SetStackCount(math.min(step + 1, self.max_steps))

	ApplyDamage({
		victim = parent,
		attacker = self:GetCaster(),
		damage = damage,
		damage_type = DAMAGE_TYPE_MAGICAL,
		ability = ability,
	})
end

--------------------------------------------------------------------------------

function modifier_voodoo_shaman_curse:OnDestroy()
	if not IsServer() or self:GetRemainingTime() > 0.1 then
		return
	end

	-- The time is over: the weakened enemy dies
	local parent = self:GetParent()
	local ability = self:GetAbility()
	local caster = self:GetCaster()
	if parent:IsNull() or not parent:IsAlive() or not ability or ability:IsNull() or not caster or caster:IsNull() then
		return
	end

	local limit = "execute_percent"
	if parent:IsMegaboss() then
		limit = "execute_percent_megaboss"
	elseif parent:IsHero() then
		limit = "execute_percent_hero"
	end
	if parent:GetHealth() > parent:GetMaxHealth() * ability:GetSpecialValueFor(limit) * 0.01 then
		return
	end

	EmitSoundOn("Hero_WitchDoctor.Maledict_Tick", parent)
	ApplyDamage({
		victim = parent,
		attacker = caster,
		damage = parent:GetHealth() + 100,
		damage_type = DAMAGE_TYPE_PURE,
		damage_flags = DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION,
		ability = ability,
	})
end
