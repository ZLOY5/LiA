-- On allied heroes: a part of their damage goes to Ogre Commander.
-- The damage filter (filtering.lua) takes the part away from the ally, and OnTakeDamage gives it to Ogre Commander.
modifier_ogre_commander_battle_unity_ally = class({})

--------------------------------------------------------------------------------

function modifier_ogre_commander_battle_unity_ally:IsHidden()
	return false
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_battle_unity_ally:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_battle_unity_ally:GetEffectName()
	return "particles/units/heroes/hero_omniknight/omniknight_repel_buff.vpcf"
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_battle_unity_ally:GetEffectAttachType()
	return PATTACH_ABSORIGIN_FOLLOW
end

--------------------------------------------------------------------------------

-- Which part of the damage goes to Ogre Commander, from 0 to 1
function modifier_ogre_commander_battle_unity_ally:GetRedirectedPart( attacker )
	local caster = self:GetCaster()
	local ability = self:GetAbility()
	if not caster or caster:IsNull() or not caster:IsAlive() or not ability or ability:IsNull() then
		return 0
	end
	-- The aura stays on the ally a little longer than the ultimate itself
	if not caster:HasModifier("modifier_ogre_commander_battle_unity") then
		return 0
	end
	-- Damage that heroes deal to themselves or to each other is not redirected
	if not attacker or attacker:IsNull() or attacker:GetTeamNumber() == self:GetParent():GetTeamNumber() then
		return 0
	end
	return ability:GetSpecialValueFor("redirect_percent") * 0.01
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_battle_unity_ally:DeclareFunctions()
	return {
		MODIFIER_EVENT_ON_TAKEDAMAGE,
	}
end

--------------------------------------------------------------------------------

function modifier_ogre_commander_battle_unity_ally:OnTakeDamage( params )
	if not IsServer() or params.unit ~= self:GetParent() or params.damage <= 0 then
		return
	end

	local part = self:GetRedirectedPart(params.attacker)
	if part <= 0 or part >= 1 then
		return
	end

	-- params.damage is what the ally has taken without the redirected part.
	-- Armor and resistances of the ally are already counted, so the damage is pure.
	ApplyDamage({
		victim = self:GetCaster(),
		attacker = params.attacker,
		damage = params.damage * part / (1 - part),
		damage_type = DAMAGE_TYPE_PURE,
		damage_flags = DOTA_DAMAGE_FLAG_REFLECTION + DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION + DOTA_DAMAGE_FLAG_NO_DAMAGE_MULTIPLIERS,
		ability = self:GetAbility(),
	})
end
