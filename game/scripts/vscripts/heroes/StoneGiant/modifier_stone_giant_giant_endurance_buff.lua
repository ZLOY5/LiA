-- The number of stacks is not limited, each one has its own time. The shown time is that of the newest stack.
modifier_stone_giant_giant_endurance_buff = class({})

local THINK_INTERVAL = 0.1

--------------------------------------------------------------------------------

function modifier_stone_giant_giant_endurance_buff:IsPurgable()
	return true
end

--------------------------------------------------------------------------------

function modifier_stone_giant_giant_endurance_buff:OnCreated( kv )
	self:ReadValues()
	if IsServer() then
		self.ends = {}
		self:AddStack(kv.duration)
		self:StartIntervalThink(THINK_INTERVAL)
	end
end

--------------------------------------------------------------------------------

function modifier_stone_giant_giant_endurance_buff:OnRefresh( kv )
	self:ReadValues()
	if IsServer() then
		self:AddStack(kv.duration)
	end
end

--------------------------------------------------------------------------------

function modifier_stone_giant_giant_endurance_buff:ReadValues()
	local ability = self:GetAbility()
	self.damage = ability:GetSpecialValueFor("bonus_damage")
	self.armor = ability:GetSpecialValueFor("bonus_armor")
end

--------------------------------------------------------------------------------

function modifier_stone_giant_giant_endurance_buff:AddStack( duration )
	table.insert(self.ends, GameRules:GetGameTime() + duration)
	self:SetStackCount(#self.ends)
end

--------------------------------------------------------------------------------

function modifier_stone_giant_giant_endurance_buff:OnIntervalThink()
	if IsServer() then
		local now = GameRules:GetGameTime()
		for i = #self.ends, 1, -1 do
			if self.ends[i] <= now then
				table.remove(self.ends, i)
			end
		end

		if #self.ends == 0 then
			self:Destroy()
		elseif #self.ends ~= self:GetStackCount() then
			self:SetStackCount(#self.ends)
		end
	end
end

--------------------------------------------------------------------------------

function modifier_stone_giant_giant_endurance_buff:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE,
		MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS,
	}
end

--------------------------------------------------------------------------------

function modifier_stone_giant_giant_endurance_buff:GetModifierPreAttack_BonusDamage()
	return self.damage * self:GetStackCount()
end

--------------------------------------------------------------------------------

function modifier_stone_giant_giant_endurance_buff:GetModifierPhysicalArmorBonus()
	return self.armor * self:GetStackCount()
end
