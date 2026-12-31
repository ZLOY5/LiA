-- A dash that changes the form of the hero
abyss_prisoner_essence_shift = class({})
LinkLuaModifier("modifier_abyss_prisoner_essence_shift", "heroes/AbyssPrisoner/modifier_abyss_prisoner_essence_shift.lua", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_abyss_prisoner_essence_shift_roar", "heroes/AbyssPrisoner/modifier_abyss_prisoner_essence_shift_roar.lua", LUA_MODIFIER_MOTION_NONE)
LinkLuaModifier("modifier_abyss_prisoner_essence_shift_shield", "heroes/AbyssPrisoner/modifier_abyss_prisoner_essence_shift_shield.lua", LUA_MODIFIER_MOTION_NONE)

local ROAR_PARTICLE = "particles/units/heroes/hero_sven/sven_spell_warcry.vpcf"
local FORM_PARTICLE = "particles/units/heroes/hero_sven/sven_spell_gods_strength.vpcf"
-- The flash of God's Strength turned blue
local BLUE_COLOR = Vector(40, 120, 255)

--------------------------------------------------------------------------------

function abyss_prisoner_essence_shift:OnSpellStart()
	local caster = self:GetCaster()
	local point = self:GetCursorPosition()
	caster:AddNewModifier(caster, self, "modifier_abyss_prisoner_essence_shift", { x = point.x, y = point.y })
	EmitSoundOn("Hero_PhantomLancer.PhantomEdge", caster)
end

--------------------------------------------------------------------------------

-- Called at the end of the dash
function abyss_prisoner_essence_shift:ChangeForm()
	local caster = self:GetCaster()
	local bond = caster:FindAbilityByName("abyss_prisoner_blood_bond")
	if not bond then
		return
	end

	local becomesRed = not bond:IsRed()
	bond:SetForm(becomesRed)
	self:Flash(becomesRed)
	if becomesRed then
		self:Roar()
	else
		caster:AddNewModifier(caster, self, "modifier_abyss_prisoner_essence_shift_shield",
			{ duration = self:GetSpecialValueFor("shield_duration") })
		EmitSoundOn("Hero_Abaddon.AphoticShield.Cast", caster)
	end
	bond:Swing()
end

--------------------------------------------------------------------------------

function abyss_prisoner_essence_shift:Flash( isRed )
	local particle = ParticleManager:CreateParticle(FORM_PARTICLE, PATTACH_ABSORIGIN_FOLLOW, self:GetCaster())
	if not isRed then
		ParticleManager:SetParticleControl(particle, 60, BLUE_COLOR)
		ParticleManager:SetParticleControl(particle, 61, Vector(1, 0, 0))
	end
	ParticleManager:ReleaseParticleIndex(particle)
end

--------------------------------------------------------------------------------

function abyss_prisoner_essence_shift:Roar()
	local caster = self:GetCaster()
	local radius = self:GetSpecialValueFor("roar_radius")
	local particle = ParticleManager:CreateParticle(ROAR_PARTICLE, PATTACH_ABSORIGIN_FOLLOW, caster)
	ParticleManager:SetParticleControlEnt(particle, 2, caster, PATTACH_POINT_FOLLOW, "attach_head", caster:GetAbsOrigin(), true)
	ParticleManager:ReleaseParticleIndex(particle)
	EmitSoundOn("Hero_Sven.WarCry", caster)

	local enemies = FindUnitsInRadius(caster:GetTeamNumber(), caster:GetAbsOrigin(), nil, radius,
		DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		DOTA_UNIT_TARGET_FLAG_NONE, FIND_ANY_ORDER, false)
	for _, enemy in pairs(enemies) do
		enemy:AddNewModifier(caster, self, "modifier_abyss_prisoner_essence_shift_roar",
			{ duration = self:GetSpecialValueFor("roar_duration") })
		ApplyDamage({
			victim = enemy,
			attacker = caster,
			damage = math.min(enemy:GetMaxHealth() * self:GetSpecialValueFor("roar_health_percent") * 0.01, self:GetSpecialValueFor("roar_max_damage")),
			damage_type = self:GetAbilityDamageType(),
			ability = self,
		})
	end
end
