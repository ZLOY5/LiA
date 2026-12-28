ogre_commander_war_totem = class({})
LinkLuaModifier("modifier_ogre_commander_war_totem", "heroes/OgreCommander/modifier_ogre_commander_war_totem.lua", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_ogre_commander_war_totem_aura", "heroes/OgreCommander/modifier_ogre_commander_war_totem_aura.lua", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_ogre_commander_war_totem_death", "heroes/OgreCommander/modifier_ogre_commander_war_totem_death.lua", LUA_MODIFIER_MOTION_NONE)

--------------------------------------------------------------------------------

function ogre_commander_war_totem:GetAOERadius()
	return self:GetSpecialValueFor("radius")
end

--------------------------------------------------------------------------------

function ogre_commander_war_totem:OnSpellStart()
	local caster = self:GetCaster()
	local position = GetGroundPosition(self:GetCursorPosition(), caster)

	local totem = CreateUnitByName("npc_lia_ogre_commander_totem", position, false, caster, caster, caster:GetTeamNumber())
	totem:SetAbsOrigin(position)
	totem:AddNewModifier(caster, self, "modifier_ogre_commander_war_totem", {
		duration = self:GetSpecialValueFor("duration"),
	})
	EmitSoundOn("Hero_EarthShaker.Totem", totem)

	self:ShareHealth(position)
end

--------------------------------------------------------------------------------

-- The current health of all allies in the area is summed up and divided equally.
-- What does not fit into the maximum health of one ally goes to the others.
function ogre_commander_war_totem:ShareHealth( position )
	local caster = self:GetCaster()
	local found = FindUnitsInRadius(caster:GetTeamNumber(), position, nil, self:GetSpecialValueFor("radius"),
		DOTA_UNIT_TARGET_TEAM_FRIENDLY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		DOTA_UNIT_TARGET_FLAG_NONE, FIND_ANY_ORDER, false)

	local allies = {}
	local total = 0
	for _, ally in pairs(found) do
		if ally:IsAlive() and not ally.hidden and not ally:IsIllusion() then
			table.insert(allies, ally)
			total = total + ally:GetHealth()
		end
	end
	if #allies < 2 then
		return
	end

	table.sort(allies, function(a, b) return a:GetMaxHealth() < b:GetMaxHealth() end)

	for i, ally in ipairs(allies) do
		local share = math.floor(total / (#allies - i + 1))
		local health = math.max(1, math.min(share, ally:GetMaxHealth()))
		total = total - health

		local gained = health - ally:GetHealth()
		ally:SetHealth(health)
		if gained > 0 then
			SendOverheadEventMessage(nil, OVERHEAD_ALERT_HEAL, ally, gained, nil)
		end
	end
end
