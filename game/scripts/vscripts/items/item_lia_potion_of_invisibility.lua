---@class item_lia_potion_of_invisibility:CDOTA_Item_Lua
item_lia_potion_of_invisibility = class({})

LinkLuaModifier("modifier_lia_potion_of_invisibility_windwalk", "items/item_lia_potion_of_invisibility.lua", LUA_MODIFIER_MOTION_NONE)

function item_lia_potion_of_invisibility:OnSpellStart()
	local caster = self:GetCaster()

	caster:EmitSound("Hero_BountyHunter.WindWalk")

	local particle = ParticleManager:CreateParticle("particles/units/heroes/hero_bounty_hunter/bounty_hunter_windwalk.vpcf", PATTACH_ABSORIGIN, caster)
	ParticleManager:ReleaseParticleIndex(particle)

	-- No ability is passed: the last charge removes the item, and the client would lose the modifier with it
	caster:AddNewModifier(caster, nil, "modifier_lia_potion_of_invisibility_windwalk", { duration = self:GetSpecialValueFor("duration") })

	self:SetCurrentCharges(self:GetCurrentCharges() - 1)
	if self:GetCurrentCharges() <= 0 then
		self:RemoveSelf()
	end
end

--------------------------------------------------------------------------------

---@class modifier_lia_potion_of_invisibility_windwalk:CDOTA_Modifier_Lua
modifier_lia_potion_of_invisibility_windwalk = class({})

function modifier_lia_potion_of_invisibility_windwalk:IsHidden()	return false end
function modifier_lia_potion_of_invisibility_windwalk:IsDebuff()	return false end
function modifier_lia_potion_of_invisibility_windwalk:IsPurgable()	return true end
function modifier_lia_potion_of_invisibility_windwalk:GetTexture()	return "custom/lia_potion_of_invisibility" end

function modifier_lia_potion_of_invisibility_windwalk:OnDestroy()
	if not IsServer() then return end

	-- The hero could walk through units, so he may end up inside one
	local parent = self:GetParent()
	FindClearSpaceForUnit_IgnoreNeverMove(parent, parent:GetAbsOrigin(), true)
end

function modifier_lia_potion_of_invisibility_windwalk:CheckState()
	return {
		[MODIFIER_STATE_INVISIBLE] = true,
		[MODIFIER_STATE_NO_UNIT_COLLISION] = true,
	}
end

function modifier_lia_potion_of_invisibility_windwalk:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_INVISIBILITY_LEVEL,
		MODIFIER_EVENT_ON_ATTACK_LANDED,
		MODIFIER_EVENT_ON_ABILITY_EXECUTED,
	}
end

function modifier_lia_potion_of_invisibility_windwalk:GetModifierInvisibilityLevel()
	return 1
end

function modifier_lia_potion_of_invisibility_windwalk:OnAttackLanded(params)
	if not IsServer() then return end

	if params.attacker == self:GetParent() then
		self:Destroy()
	end
end

function modifier_lia_potion_of_invisibility_windwalk:OnAbilityExecuted(params)
	if not IsServer() then return end
	if params.unit ~= self:GetParent() then return end

	local ability = params.ability
	if ability and not ability:IsNull() then
		-- Drinking the potion itself must not end the invisibility
		if ability:GetAbilityName() == "item_lia_potion_of_invisibility" then return end
	elseif self:GetElapsedTime() < 0.1 then
		-- The potion that has just been drunk may already be removed
		return
	end

	self:Destroy()
end
