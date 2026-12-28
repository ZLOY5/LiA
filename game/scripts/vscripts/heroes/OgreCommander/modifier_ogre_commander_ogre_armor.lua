-- A chance to return the damage of an attack and to knock the attacker back
modifier_ogre_commander_ogre_armor = class({})

local RETURN_PARTICLE = "particles/custom/ogre_commander/ogre_commander_return.vpcf"

--------------------------------------------------------------------------------

function modifier_ogre_commander_ogre_armor:IsHidden()
	return true
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_ogre_armor:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_ogre_armor:DeclareFunctions()
	return {
		MODIFIER_EVENT_ON_ATTACK_LANDED,
		MODIFIER_EVENT_ON_TAKEDAMAGE,
	}
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_ogre_armor:OnAttackLanded( params )
	if IsServer() and params.target == self:GetParent() then
		self.attackRecord = params.record
	end
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_ogre_armor:OnTakeDamage( params )
	if not IsServer() then return end

	local parent = self:GetParent()
	if params.unit ~= parent or params.record ~= self.attackRecord or params.damage <= 0 then
		return
	end
	self.attackRecord = nil

	local attacker = params.attacker
	if parent:IsIllusion() or parent:PassivesDisabled() then return end
	if not attacker or attacker:IsNull() or not attacker:IsAlive() or attacker:GetTeamNumber() == parent:GetTeamNumber() then return end

	local ability = self:GetAbility()
	if not RollPercentage(ability:GetSpecialValueFor("chance")) then return end

	local damage = ability:GetSpecialValueFor("return_damage")
		+ params.original_damage * ability:GetSpecialValueFor("return_percent") * 0.01
	if attacker:IsMegaboss() then
		damage = damage * ability:GetSpecialValueFor("megaboss_percent") * 0.01
	elseif attacker:IsBoss() or attacker:IsHero() then
		damage = damage * ability:GetSpecialValueFor("boss_percent") * 0.01
	end

	SendOverheadEventMessage(nil, OVERHEAD_ALERT_DAMAGE, attacker, damage, nil)
	EmitSoundOn("Hero_Centaur.Retaliate.Target", attacker)
	self:PlayReturnEffect(attacker)
	ApplyDamage({
		victim = attacker,
		attacker = parent,
		damage = damage,
		damage_type = ability:GetAbilityDamageType(),
		damage_flags = DOTA_DAMAGE_FLAG_REFLECTION,
		ability = ability,
	})

	if not attacker:IsNull() and attacker:IsAlive() and attacker:HasMovementCapability() and not attacker:IsMagicImmune() then
		self:PushBack(attacker)
	end
end

--------------------------------------------------------------------------------

-- A dimmer copy of Centaur's Return, from Ogre Commander to the attacker
function modifier_ogre_commander_ogre_armor:PlayReturnEffect( enemy )
	local parent = self:GetParent()
	local particle = ParticleManager:CreateParticle(RETURN_PARTICLE, PATTACH_CUSTOMORIGIN, parent)
	ParticleManager:SetParticleControlEnt(particle, 0, parent, PATTACH_POINT_FOLLOW, "attach_hitloc", parent:GetAbsOrigin(), true)
	ParticleManager:SetParticleControlEnt(particle, 1, enemy, PATTACH_POINT_FOLLOW, "attach_hitloc", enemy:GetAbsOrigin(), true)
	ParticleManager:ReleaseParticleIndex(particle)
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_ogre_armor:PushBack( enemy )
	local parent = self:GetParent()
	local ability = self:GetAbility()

	local direction = enemy:GetAbsOrigin() - parent:GetAbsOrigin()
	direction.z = 0
	if direction:Length2D() < 1 then
		direction = RandomVector(1)
	end
	direction = direction:Normalized()

	enemy:RemoveModifierByName("modifier_ragnor_push")
	enemy:AddNewModifier(parent, ability, "modifier_ragnor_push", {
		duration = ability:GetSpecialValueFor("knockback_duration"),
		distance = ability:GetSpecialValueFor("knockback_distance"),
		x = direction.x,
		y = direction.y,
	})
end
