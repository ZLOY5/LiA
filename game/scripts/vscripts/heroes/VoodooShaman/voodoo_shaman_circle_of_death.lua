voodoo_shaman_circle_of_death = class({})
LinkLuaModifier("modifier_voodoo_shaman_circle_of_death", "heroes/VoodooShaman/modifier_voodoo_shaman_circle_of_death.lua", LUA_MODIFIER_MOTION_NONE)

--------------------------------------------------------------------------------

function voodoo_shaman_circle_of_death:OnSpellStart()
	local caster = self:GetCaster()
	local center = caster:GetAbsOrigin()
	local radius = self:GetSpecialValueFor("circle_radius")
	local count = self:GetSpecialValueFor("totem_count")
	-- The totems are removed in OnChannelFinish, their own lifetime is only a safety measure
	local lifetime = self:GetChannelTime() + 1
	local scale = self:GetSpecialValueFor("totem_scale_percent") * 0.01

	caster:AddNewModifier(caster, self, "modifier_voodoo_shaman_circle_of_death", { duration = lifetime })
	EmitSoundOn("Hero_WitchDoctor.Death_WardBuild", caster)

	self.totems = {}
	local totem_ability = caster:FindAbilityByName("voodoo_shaman_death_totem")
	if not totem_ability then
		return
	end
	for i = 1, count do
		local angle = 2 * math.pi * (i - 1) / count
		local position = center + Vector(math.cos(angle), math.sin(angle), 0) * radius
		table.insert(self.totems, totem_ability:PlaceTotem(position, self:GetLevel(), lifetime, scale))
	end
end

--------------------------------------------------------------------------------

function voodoo_shaman_circle_of_death:OnChannelFinish( interrupted )
	local caster = self:GetCaster()
	caster:RemoveModifierByName("modifier_voodoo_shaman_circle_of_death")
	StopSoundOn("Hero_WitchDoctor.Death_WardBuild", caster)

	for _, totem in ipairs(self.totems or {}) do
		if not totem:IsNull() and totem:IsAlive() then
			-- The modifier removes the totem itself
			totem:RemoveModifierByName("modifier_voodoo_shaman_death_totem")
		end
	end
	self.totems = {}
end
