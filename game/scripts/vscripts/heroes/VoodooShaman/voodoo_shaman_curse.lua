voodoo_shaman_curse = class({})
LinkLuaModifier("modifier_voodoo_shaman_curse", "heroes/VoodooShaman/modifier_voodoo_shaman_curse.lua", LUA_MODIFIER_MOTION_NONE)

--------------------------------------------------------------------------------

function voodoo_shaman_curse:GetAOERadius()
	return self:GetSpecialValueFor("radius")
end

--------------------------------------------------------------------------------

function voodoo_shaman_curse:OnSpellStart()
	local caster = self:GetCaster()
	local position = GetGroundPosition(self:GetCursorPosition(), caster)
	local radius = self:GetSpecialValueFor("radius")

	-- One damage limit for all targets of this cast, every modifier keeps a link to it
	self.pool = { left = self:GetSpecialValueFor("damage_limit") }

	local enemies = FindUnitsInRadius(caster:GetTeamNumber(), position, nil, radius,
		DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		DOTA_UNIT_TARGET_FLAG_NONE, FIND_ANY_ORDER, false)
	for _, enemy in pairs(enemies) do
		-- The Voodoo Doll is an enemy too, but there is no sense in cursing it
		if not enemy:HasModifier("modifier_voodoo_shaman_doll") then
			enemy:AddNewModifier(caster, self, "modifier_voodoo_shaman_curse", {
				duration = self:GetSpecialValueFor("duration"),
			})
		end
	end

	local particle = ParticleManager:CreateParticle("particles/units/heroes/hero_witchdoctor/witchdoctor_maledict_aoe.vpcf", PATTACH_CUSTOMORIGIN, nil)
	ParticleManager:SetParticleControl(particle, 0, position)
	ParticleManager:SetParticleControl(particle, 1, Vector(radius, 0, 0))
	ParticleManager:ReleaseParticleIndex(particle)

	EmitSoundOnLocationWithCaster(position, "Hero_WitchDoctor.Maledict_Cast", caster)
end
