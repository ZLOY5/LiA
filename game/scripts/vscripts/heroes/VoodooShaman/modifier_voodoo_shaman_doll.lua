-- On the doll: passes its damage to the bound enemies and pulls them back
modifier_voodoo_shaman_doll = class({})

local PULL_INTERVAL = 0.04
local FLINCH_INTERVAL = 0.3

--------------------------------------------------------------------------------

function modifier_voodoo_shaman_doll:IsHidden()
	return true
end

--------------------------------------------------------------------------------

function modifier_voodoo_shaman_doll:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_voodoo_shaman_doll:OnCreated( kv )
	if not IsServer() then
		return
	end

	local ability = self:GetAbility()
	self.shared_part = ability:GetSpecialValueFor("shared_percent") * 0.01
	self.pull_step = ability:GetSpecialValueFor("pull_speed") * PULL_INTERVAL
	self.strong_pull_step = ability:GetSpecialValueFor("strong_pull_speed") * PULL_INTERVAL
	self.leash_distance = ability:GetSpecialValueFor("leash_distance")
	self.next_flinch = 0
	self.bound = {}

	self:StartIntervalThink(PULL_INTERVAL)
end

--------------------------------------------------------------------------------

function modifier_voodoo_shaman_doll:Bind( enemy, duration )
	table.insert(self.bound, { unit = enemy, origin = enemy:GetAbsOrigin(), moved = false })
	enemy:AddNewModifier(self:GetCaster(), self:GetAbility(), "modifier_voodoo_shaman_doll_bound", {
		duration = duration,
		doll = self:GetParent():entindex(),
	})
end

--------------------------------------------------------------------------------

-- Every enemy is pulled to the point where it was bound, not to the doll
function modifier_voodoo_shaman_doll:OnIntervalThink()
	local any_alive = false
	for _, link in ipairs(self.bound) do
		local unit = link.unit
		local alive = not unit:IsNull() and unit:IsAlive()
		any_alive = any_alive or alive
		if alive and not unit:IsCurrentlyHorizontalMotionControlled() then
			local position = unit:GetAbsOrigin()
			local to_origin = link.origin - position
			to_origin.z = 0
			local distance = to_origin:Length2D()
			local step = distance > self.leash_distance and self.strong_pull_step or self.pull_step
			if distance > step then
				local target = GetGroundPosition(position + to_origin:Normalized() * step, unit)
				if GridNav:IsTraversable(target) and not GridNav:IsBlocked(target) then
					unit:SetAbsOrigin(target)
					link.moved = true
				end
			end
		end
	end

	-- The doll is useless once all bound enemies are dead; a doll that bound nobody stays for its duration
	if #self.bound > 0 and not any_alive then
		self:Destroy()
	end
end

--------------------------------------------------------------------------------

function modifier_voodoo_shaman_doll:DeclareFunctions()
	return {
		MODIFIER_EVENT_ON_TAKEDAMAGE,
		MODIFIER_PROPERTY_MIN_HEALTH,
	}
end

--------------------------------------------------------------------------------

function modifier_voodoo_shaman_doll:GetMinHealth()
	return 1
end

--------------------------------------------------------------------------------

function modifier_voodoo_shaman_doll:OnTakeDamage( params )
	if not IsServer() then
		return
	end

	local doll = self:GetParent()
	local ability = self:GetAbility()
	local caster = self:GetCaster()
	if params.unit ~= doll or params.damage <= 0 then
		return
	end

	doll:SetHealth(doll:GetMaxHealth())
	if ACT_DOTA_FLINCH and GameRules:GetGameTime() >= self.next_flinch then
		self.next_flinch = GameRules:GetGameTime() + FLINCH_INTERVAL
		doll:StartGesture(ACT_DOTA_FLINCH)
	end

	if not ability or ability:IsNull() or not caster or caster:IsNull() then
		return
	end

	for _, link in ipairs(self.bound) do
		if not link.unit:IsNull() and link.unit:IsAlive() then
			ApplyDamage({
				victim = link.unit,
				attacker = caster,
				damage = params.damage * self.shared_part,
				damage_type = DAMAGE_TYPE_MAGICAL,
				-- The damage was already amplified when the doll took it
				damage_flags = DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION,
				ability = ability,
			})
		end
	end
end

--------------------------------------------------------------------------------

function modifier_voodoo_shaman_doll:CheckState()
	return {
		[MODIFIER_STATE_NOT_ON_MINIMAP] = true,
		[MODIFIER_STATE_NO_UNIT_COLLISION] = true,
	}
end

--------------------------------------------------------------------------------

function modifier_voodoo_shaman_doll:OnDestroy()
	if not IsServer() then
		return
	end

	for _, link in ipairs(self.bound) do
		local unit = link.unit
		if not unit:IsNull() then
			unit:RemoveModifierByName("modifier_voodoo_shaman_doll_bound")
			if link.moved and unit:IsAlive() and not unit:IsCurrentlyHorizontalMotionControlled() then
				FindClearSpaceForUnit(unit, unit:GetAbsOrigin(), false)
			end
		end
	end

	local doll = self:GetParent()
	if not doll:IsNull() then
		StopSoundOn("Hero_WitchDoctor.Voodoo_Restoration", doll)
		EmitSoundOnLocationWithCaster(doll:GetAbsOrigin(), "Hero_WitchDoctor.Voodoo_Restoration.Off", doll)
		-- Removed without a kill, so it leaves no corpse and nobody gets anything for it
		UTIL_Remove(doll)
	end
end
