voodoo_shaman_doll = class({})
LinkLuaModifier("modifier_voodoo_shaman_doll", "heroes/VoodooShaman/modifier_voodoo_shaman_doll.lua", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_voodoo_shaman_doll_bound", "heroes/VoodooShaman/modifier_voodoo_shaman_doll_bound.lua", LUA_MODIFIER_MOTION_NONE)

--------------------------------------------------------------------------------

function voodoo_shaman_doll:GetAOERadius()
	return self:GetSpecialValueFor("radius")
end

--------------------------------------------------------------------------------

-- Another doll is in the team of the creeps too, so it is left out
function voodoo_shaman_doll:FindEnemies( position )
	local enemies = {}
	for _, enemy in pairs(FindUnitsInRadius(self:GetCaster():GetTeamNumber(), position, nil, self:GetSpecialValueFor("radius"),
		DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		DOTA_UNIT_TARGET_FLAG_NONE, FIND_ANY_ORDER, false)) do
		if not enemy:HasModifier("modifier_voodoo_shaman_doll") then
			table.insert(enemies, enemy)
		end
	end
	return enemies
end

--------------------------------------------------------------------------------

-- No cast, mana or cooldown spent when there is nobody to bind
function voodoo_shaman_doll:OnAbilityPhaseStart()
	if #self:FindEnemies(self:GetCursorPosition()) == 0 then
		SendErrorMessage(self:GetCaster():GetPlayerOwnerID(), "#lia_hud_error_keeper_of_the_grove_natures_curse_no_targets")
		return false
	end

	return true
end

--------------------------------------------------------------------------------

function voodoo_shaman_doll:OnSpellStart()
	local caster = self:GetCaster()
	local position = GetGroundPosition(self:GetCursorPosition(), caster)
	local duration = self:GetSpecialValueFor("duration")

	-- The enemies are found first, so that the doll doesn't bind itself
	local enemies = self:FindEnemies(position)

	-- The doll is in the team of the creeps, so that all heroes can attack it
	local doll = CreateUnitByName("npc_lia_voodoo_shaman_doll", position, false, nil, nil, DOTA_TEAM_NEUTRALS)
	doll:SetAbsOrigin(position)
	doll.no_corpse = true

	local doll_modifier = doll:AddNewModifier(caster, self, "modifier_voodoo_shaman_doll", { duration = duration })
	for _, enemy in pairs(enemies) do
		doll_modifier:Bind(enemy, duration)
	end

	EmitSoundOn("Hero_WitchDoctor.Voodoo_Restoration", doll)
end
