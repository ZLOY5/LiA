knight_of_chaos_primal_chaos = class({})
LinkLuaModifier("modifier_knight_of_chaos_primal_chaos", "heroes/KnightOfChaos/modifier_knight_of_chaos_primal_chaos.lua", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_knight_of_chaos_phantoms", "heroes/KnightOfChaos/modifier_knight_of_chaos_phantoms.lua", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_knight_of_chaos_phantom", "heroes/KnightOfChaos/modifier_knight_of_chaos_phantom.lua", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_knight_of_chaos_model", "heroes/KnightOfChaos/modifier_knight_of_chaos_model.lua", LUA_MODIFIER_MOTION_NONE)

local CAST_PARTICLE = "particles/units/heroes/hero_sven/sven_spell_gods_strength.vpcf"

--------------------------------------------------------------------------------

-- The key moment of the animation is at 0.38 s, the cast point is 0.3 s
function knight_of_chaos_primal_chaos:GetPlaybackRateOverride()
	return 1.25
end

--------------------------------------------------------------------------------

function knight_of_chaos_primal_chaos:OnSpellStart()
	local caster = self:GetCaster()
	caster:SetHealth(math.max(1, caster:GetHealth() * (100 - self:GetSpecialValueFor("health_cost_percent")) * 0.01))
	caster:AddNewModifier(caster, self, "modifier_knight_of_chaos_primal_chaos", { duration = self:GetSpecialValueFor("duration") })

	local particle = ParticleManager:CreateParticle(CAST_PARTICLE, PATTACH_ABSORIGIN_FOLLOW, caster)
	ParticleManager:ReleaseParticleIndex(particle)
	EmitSoundOn("Hero_ChaosKnight.Armageddon.Cast", caster)
end
