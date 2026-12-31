abyss_prisoner_pull_of_doom = class({})
LinkLuaModifier("modifier_abyss_prisoner_pull_of_doom_thinker", "heroes/AbyssPrisoner/modifier_abyss_prisoner_pull_of_doom_thinker.lua", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_abyss_prisoner_pull_of_doom_slow", "heroes/AbyssPrisoner/modifier_abyss_prisoner_pull_of_doom_slow.lua", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_ragnor_push", "heroes/Ragnor/modifier_ragnor_push.lua", LUA_MODIFIER_MOTION_NONE)

--------------------------------------------------------------------------------

function abyss_prisoner_pull_of_doom:GetAOERadius()
	return self:GetSpecialValueFor("radius")
end

--------------------------------------------------------------------------------

function abyss_prisoner_pull_of_doom:OnSpellStart()
	local caster = self:GetCaster()
	CreateModifierThinker(caster, self, "modifier_abyss_prisoner_pull_of_doom_thinker",
		{ duration = self:GetSpecialValueFor("delay") },
		self:GetCursorPosition(), caster:GetTeamNumber(), false)
	EmitSoundOn("Hero_AbyssalUnderlord.PitOfMalice.Start", caster)
end

--------------------------------------------------------------------------------

-- Moves the enemy towards the position, stops next to it
function abyss_prisoner_pull_of_doom:Pull( enemy, position, maxDistance, duration )
	if not enemy:HasMovementCapability() or enemy.destructable or enemy:IsMegaboss() then
		return
	end

	local way = position - enemy:GetAbsOrigin()
	way.z = 0
	local distance = math.min(way:Length2D(), maxDistance)
	if distance < 1 then
		return
	end
	way = way:Normalized()
	enemy:RemoveModifierByName("modifier_ragnor_push")
	enemy:AddNewModifier(self:GetCaster(), self, "modifier_ragnor_push",
		{ duration = duration, distance = distance, x = way.x, y = way.y })
end
