knight_of_chaos_red_mist = class({})
LinkLuaModifier("modifier_knight_of_chaos_red_mist_thinker", "heroes/KnightOfChaos/modifier_knight_of_chaos_red_mist_thinker.lua", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_knight_of_chaos_red_mist", "heroes/KnightOfChaos/modifier_knight_of_chaos_red_mist.lua", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_knight_of_chaos_phantoms", "heroes/KnightOfChaos/modifier_knight_of_chaos_phantoms.lua", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_knight_of_chaos_phantom", "heroes/KnightOfChaos/modifier_knight_of_chaos_phantom.lua", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_knight_of_chaos_model", "heroes/KnightOfChaos/modifier_knight_of_chaos_model.lua", LUA_MODIFIER_MOTION_NONE)

--------------------------------------------------------------------------------

function knight_of_chaos_red_mist:GetCastRange( location, target )
	return self:GetSpecialValueFor("radius")
end

--------------------------------------------------------------------------------

function knight_of_chaos_red_mist:IsFight()
	local state = Survival.State
	return state == SURVIVAL_STATE_ROUND_WAVE or state == SURVIVAL_STATE_ROUND_MEGABOSS
		or state == SURVIVAL_STATE_ROUND_FINALBOSS or state == SURVIVAL_STATE_DUEL_TIME
end

--------------------------------------------------------------------------------

function knight_of_chaos_red_mist:OnSpellStart()
	local caster = self:GetCaster()
	if not self:IsFight() then
		SendErrorMessage(caster:GetPlayerOwnerID(), "#lia_hud_error_knight_of_chaos_red_mist")
		self:RefundManaCost()
		self:EndCooldown()
		return
	end

	CreateModifierThinker(caster, self, "modifier_knight_of_chaos_red_mist_thinker",
		{ duration = self:GetSpecialValueFor("duration") },
		caster:GetAbsOrigin(), caster:GetTeamNumber(), false)
	EmitSoundOn("Hero_ChaosKnight.RealityRift", caster)
end
