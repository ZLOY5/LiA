keeper_of_secrets_mystic_barrier = class({})
LinkLuaModifier("modifier_keeper_of_secrets_mystic_barrier_thinker", "heroes/KeeperOfSecrets/modifier_keeper_of_secrets_mystic_barrier_thinker.lua", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_ragnor_push", "heroes/Ragnor/modifier_ragnor_push.lua", LUA_MODIFIER_MOTION_NONE)

--------------------------------------------------------------------------------

function keeper_of_secrets_mystic_barrier:OnSpellStart()
	local caster = self:GetCaster()
	local point = GetGroundPosition(self:GetCursorPosition(), caster)

	-- The barrier stands across the way from the hero to the point
	local direction = point - caster:GetAbsOrigin()
	direction.z = 0
	if direction:Length2D() < 1 then
		direction = caster:GetForwardVector()
		direction.z = 0
	end
	direction = direction:Normalized()

	local orbs = caster:FindModifierByName("modifier_keeper_of_secrets_arcane_orb")
	if orbs then
		orbs:AddOrb()
	end

	CreateModifierThinker(caster, self, "modifier_keeper_of_secrets_mystic_barrier_thinker",
		{ duration = self:GetSpecialValueFor("duration"), x = direction.x, y = direction.y },
		point, caster:GetTeamNumber(), false)
	EmitSoundOnLocationWithCaster(point, "Hero_Dark_Seer.Wall_of_Replica_Start", caster)
end
