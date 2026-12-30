voodoo_shaman_death_totem = class({})
LinkLuaModifier("modifier_voodoo_shaman_death_totem", "heroes/VoodooShaman/modifier_voodoo_shaman_death_totem.lua", LUA_MODIFIER_MOTION_NONE)

--------------------------------------------------------------------------------

function voodoo_shaman_death_totem:OnSpellStart()
	local totem = self:PlaceTotem(self:GetCursorPosition(), self:GetLevel(), self:GetSpecialValueFor("duration"))
	-- Don't put it into a unit or another totem
	FindClearSpaceForUnit(totem, totem:GetAbsOrigin(), true)
	EmitSoundOn("Hero_WitchDoctor.Voodoo_Restoration", totem)
end

--------------------------------------------------------------------------------

-- Circle of Death places its totems with this function too, even if this ability is not learned yet.
-- circle_scale is given only by Circle of Death: its totems are smaller and dimmer
function voodoo_shaman_death_totem:PlaceTotem( position, level, duration, circle_scale )
	local caster = self:GetCaster()
	position = GetGroundPosition(position, caster)

	local totem = CreateUnitByName("npc_lia_voodoo_shaman_totem", position, false, caster, caster, caster:GetTeamNumber())
	if GridNav:IsTraversable(position) and not GridNav:IsBlocked(position) then
		totem:SetAbsOrigin(position)
		-- Units which stand here step aside
		ResolveNPCPositions(position, 65)
	else
		FindClearSpaceForUnit(totem, position, true)
	end
	totem:SetControllableByPlayer(caster:GetPlayerOwnerID(), false)
	totem.no_corpse = true

	local damage = self:GetLevelSpecialValueFor("totem_damage", level - 1)
	local health = self:GetLevelSpecialValueFor("totem_health", level - 1)
	totem:SetBaseDamageMin(damage)
	totem:SetBaseDamageMax(damage)
	totem:SetBaseAttackTime(self:GetLevelSpecialValueFor("totem_attack_time", level - 1))
	totem:SetBaseMaxHealth(health)
	totem:SetMaxHealth(health)
	totem:SetHealth(health)
	totem:SetModelScale(self:GetLevelSpecialValueFor("totem_scale", level - 1) * (circle_scale or 1))

	-- The model itself is a bit darker too
	totem:SetRenderColor(185, 175, 195)

	caster.voodooTotems = caster.voodooTotems or {}
	caster.voodooTotems[totem] = true

	totem:AddNewModifier(caster, self, "modifier_voodoo_shaman_death_totem", {
		duration = duration,
		in_circle = circle_scale and 1 or 0,
	})

	return totem
end

--------------------------------------------------------------------------------

-- How many living totems of the hero are near him now
function voodoo_shaman_death_totem:CountTotems()
	local caster = self:GetCaster()
	local radius = self:GetSpecialValueFor("bonus_radius")
	local count = 0
	for totem in pairs(caster.voodooTotems or {}) do
		if not totem:IsNull() and totem:IsAlive() and (totem:GetAbsOrigin() - caster:GetAbsOrigin()):Length2D() <= radius then
			count = count + 1
		end
	end
	return count
end
