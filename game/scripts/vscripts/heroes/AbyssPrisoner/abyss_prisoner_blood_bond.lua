-- Innate. Every ability of the hero ends with one turn of a colored disc around the hero, the hero does not attack.
-- The form of the hero (blue or red) is kept here too, other abilities ask it.
abyss_prisoner_blood_bond = class({})
LinkLuaModifier("modifier_abyss_prisoner_blue_form", "heroes/AbyssPrisoner/modifier_abyss_prisoner_blue_form.lua", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_abyss_prisoner_red_form", "heroes/AbyssPrisoner/modifier_abyss_prisoner_red_form.lua", LUA_MODIFIER_MOTION_NONE)

local BLUE = "modifier_abyss_prisoner_blue_form"
local RED = "modifier_abyss_prisoner_red_form"
-- One-shot twins of the disc from Juggernaut's Blade Fury (arcana), in the colors of the forms
local BLUE_SPIN_PARTICLE = "particles/custom/abyss_prisoner/spin_blue.vpcf"
local RED_SPIN_PARTICLE = "particles/custom/abyss_prisoner/spin_red.vpcf"
local HEAL_PARTICLE = "particles/generic_gameplay/generic_lifesteal.vpcf"
local SECOND_SWING_DELAY = 0.25

--------------------------------------------------------------------------------

-- The hero starts in the blue form
function abyss_prisoner_blood_bond:OnUpgrade()
	if not self:IsRed() then
		self:SetForm(false)
	end
end

--------------------------------------------------------------------------------

function abyss_prisoner_blood_bond:IsRed()
	return self:GetCaster():HasModifier(RED)
end

--------------------------------------------------------------------------------

function abyss_prisoner_blood_bond:SetForm( isRed )
	local caster = self:GetCaster()
	caster:RemoveModifierByName(isRed and BLUE or RED)
	caster:AddNewModifier(caster, self, isRed and RED or BLUE, nil)
end

--------------------------------------------------------------------------------

-- strengthPart: damage as a part of the hero's strength, without it the damage of this ability is used
function abyss_prisoner_blood_bond:Swing( strengthPart )
	strengthPart = strengthPart or self:GetSpecialValueFor("strength_damage")
	if self:IsRed() then
		self:Hit(strengthPart)
		Timers:CreateTimer(SECOND_SWING_DELAY, function()
			if not self:IsNull() and self:GetCaster():IsAlive() then
				self:Hit(strengthPart)
			end
		end)
	else
		local damage = self:Hit(strengthPart)
		local caster = self:GetCaster()
		if damage > 0 and caster:IsAlive() then
			caster:Heal(damage, self)
			SendOverheadEventMessage(caster:GetPlayerOwner(), OVERHEAD_ALERT_HEAL, caster, damage, nil)
			ParticleManager:ReleaseParticleIndex(ParticleManager:CreateParticle(HEAL_PARTICLE, PATTACH_ABSORIGIN_FOLLOW, caster))
		end
	end
end

--------------------------------------------------------------------------------

-- Returns the damage dealt
function abyss_prisoner_blood_bond:Hit( strengthPart )
	local caster = self:GetCaster()
	ParticleManager:ReleaseParticleIndex(ParticleManager:CreateParticle(self:IsRed() and RED_SPIN_PARTICLE or BLUE_SPIN_PARTICLE, PATTACH_ABSORIGIN_FOLLOW, caster))
	EmitSoundOn("Hero_Sven.GreatCleave", caster)

	local total = 0
	local enemies = FindUnitsInRadius(caster:GetTeamNumber(), caster:GetAbsOrigin(), nil, self:GetSpecialValueFor("radius"),
		DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		DOTA_UNIT_TARGET_FLAG_NONE, FIND_ANY_ORDER, false)
	for _, enemy in pairs(enemies) do
		total = total + (ApplyDamage({
			victim = enemy,
			attacker = caster,
			damage = caster:GetStrength() * strengthPart,
			damage_type = self:GetAbilityDamageType(),
			ability = self,
		}) or 0)
	end
	return total
end
