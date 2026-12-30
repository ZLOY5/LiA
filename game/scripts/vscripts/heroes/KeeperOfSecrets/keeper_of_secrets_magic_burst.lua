keeper_of_secrets_magic_burst = class({})
LinkLuaModifier("modifier_keeper_of_secrets_magic_burst_thinker", "heroes/KeeperOfSecrets/modifier_keeper_of_secrets_magic_burst_thinker.lua", LUA_MODIFIER_MOTION_NONE)

--------------------------------------------------------------------------------

function keeper_of_secrets_magic_burst:GetAOERadius()
	return self:GetSpecialValueFor("radius")
end

--------------------------------------------------------------------------------

function keeper_of_secrets_magic_burst:OnSpellStart()
	local caster = self:GetCaster()
	local point = GetGroundPosition(self:GetCursorPosition(), caster)

	-- The orbs burn at once, the burst comes after a delay
	local damage = self:GetSpecialValueFor("base_damage")
	local orbs = caster:FindModifierByName("modifier_keeper_of_secrets_arcane_orb")
	if orbs then
		damage = damage + orbs:BurnOrbs() * self:GetSpecialValueFor("damage_per_orb")
	end

	CreateModifierThinker(caster, self, "modifier_keeper_of_secrets_magic_burst_thinker",
		{ duration = self:GetSpecialValueFor("delay"), damage = damage },
		point, caster:GetTeamNumber(), false)
	EmitSoundOnLocationWithCaster(point, "Hero_SkywrathMage.MysticFlare.Cast", caster)
end
