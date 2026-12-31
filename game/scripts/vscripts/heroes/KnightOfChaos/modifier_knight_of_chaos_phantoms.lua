-- Hidden modifier of the hero: summons the phantoms of all his abilities and counts them.
-- While the hero is invulnerable from Primal Chaos or lost in the Red Mist, the phantoms wait.
modifier_knight_of_chaos_phantoms = class({})

local THINK_INTERVAL = 0.5
-- A short red glow over the model. chaos_knight_phantasm.vpcf draws shaking copies of the model until it is stopped
local PHANTOM_PARTICLE = "particles/units/heroes/hero_bloodseeker/bloodseeker_scepter_blood_mist_activation.vpcf"
local PHANTOM_SOUND = "Hero_Terrorblade.ConjureImage"
-- Several phantoms at the same moment make one sound
local SOUND_INTERVAL = 0.3
local SPAWN_RADIUS = 100
-- A little red also in the model itself, under the status effect
local PHANTOM_COLOR = Vector(255, 110, 100)

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_phantoms:IsHidden()
	return true
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_phantoms:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_phantoms:RemoveOnDeath()
	return false
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_phantoms:OnCreated( kv )
	if IsServer() then
		self.waiting = {}
		self.living = 0
		self.summoned = 0 -- since the last permanent bonus of the Increment
		self:StartIntervalThink(THINK_INTERVAL)
	end
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_phantoms:IsBusy()
	local parent = self:GetParent()
	return parent:HasModifier("modifier_knight_of_chaos_primal_chaos") or parent:HasModifier("modifier_knight_of_chaos_red_mist")
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_phantoms:Summon( position )
	if self:IsBusy() then
		table.insert(self.waiting, position)
	else
		self:Create(position)
	end
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_phantoms:OnIntervalThink()
	if IsServer() and #self.waiting > 0 and not self:IsBusy() then
		local waiting = self.waiting
		self.waiting = {}
		for _, position in ipairs(waiting) do
			self:Create(position)
		end
	end
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_phantoms:Create( position )
	local parent = self:GetParent()
	-- The strength of a phantom depends on the level of Energy of Chaos, also for the other abilities
	local energy = parent:FindAbilityByName("knight_of_chaos_energy")
	if not parent:IsAlive() or parent.hidden or not energy then
		return
	end
	local level = math.max(energy:GetLevel(), 1) - 1
	local damage = energy:GetLevelSpecialValueFor("phantom_damage_percent", level)
	local duration = energy:GetLevelSpecialValueFor("phantom_duration", level)

	local phantom = self:CreatePhantom(position, duration, damage - 100, energy)
	if not phantom then
		return
	end
	-- LiA_GameMode.lua gives the model to every spawned Primal Beast, here only in case it has not done it yet
	if not phantom:HasModifier("modifier_knight_of_chaos_model") then
		phantom:AddNewModifier(phantom, nil, "modifier_knight_of_chaos_model", nil)
	end
	phantom:SetHealth(math.max(1, parent:GetHealth()))
	FindClearSpaceForUnit(phantom, position + RandomVector(SPAWN_RADIUS), true)
	-- Appears already facing the enemy, without a turn
	local direction = position - phantom:GetAbsOrigin()
	direction.z = 0
	if direction:Length2D() > 1 then
		phantom:SetForwardVector(direction:Normalized())
	end

	local particle = ParticleManager:CreateParticle(PHANTOM_PARTICLE, PATTACH_ABSORIGIN_FOLLOW, phantom)
	ParticleManager:ReleaseParticleIndex(particle)
	if GameRules:GetGameTime() - (self.soundTime or -SOUND_INTERVAL) >= SOUND_INTERVAL then
		self.soundTime = GameRules:GetGameTime()
		EmitSoundOnLocationWithCaster(phantom:GetAbsOrigin(), PHANTOM_SOUND, parent)
	end

	ExecuteOrderFromTable({
		UnitIndex = phantom:entindex(),
		OrderType = DOTA_UNIT_ORDER_ATTACK_MOVE,
		Position = position,
	})

	self:CountSummoned()
end

--------------------------------------------------------------------------------

-- Without Dota's modifier_illusion, it paints everybody blue over any other status effect.
-- Its other work is done by modifier_knight_of_chaos_phantom, as with the Guardian Spirits of the Minotaur
function modifier_knight_of_chaos_phantoms:CreatePhantom( position, duration, outgoingDamage, ability )
	local parent = self:GetParent()
	local player = parent:GetPlayerOwner()
	if not player then
		return
	end
	local phantom = CreateUnitByName(parent:GetUnitName(), position, false, parent, parent, parent:GetTeamNumber())
	if not phantom then
		return
	end
	phantom:SetControllableByPlayer(parent:GetPlayerID(), true)
	phantom:SetPlayerID(parent:GetPlayerID())
	phantom:SetOwner(player)
	-- The abilities stay unlearned
	phantom:SetAbilityPoints(0)

	for slot = 0, 5 do
		local item = parent:GetItemInSlot(slot)
		if item then
			phantom:AddItem(CreateItem(item:GetName(), phantom, phantom))
		end
	end
	local increment = parent:FindModifierByName("modifier_knight_of_chaos_increment")
	phantom:SetBaseStrength(parent:GetBaseStrength() + (increment and increment:GetModifierBonusStats_Strength() or 0))
	phantom:SetBaseAgility(parent:GetBaseAgility())
	phantom:SetBaseIntellect(parent:GetBaseIntellect())
	phantom:CalculateStatBonus(true)

	phantom:AddNewModifier(parent, ability, "modifier_knight_of_chaos_phantom", { outgoing_damage = outgoingDamage })
	phantom:AddNewModifier(parent, ability, "modifier_kill", { duration = duration })
	phantom:SetRenderColor(PHANTOM_COLOR.x, PHANTOM_COLOR.y, PHANTOM_COLOR.z)
	-- Without this the phantom counts as a hero
	phantom:MakeIllusion()
	return phantom
end

--------------------------------------------------------------------------------

function modifier_knight_of_chaos_phantoms:CountSummoned()
	local parent = self:GetParent()
	local increment = parent:FindAbilityByName("knight_of_chaos_increment")
	if not increment or increment:GetLevel() < 1 then
		return
	end

	self.summoned = self.summoned + 1
	if self.summoned >= increment:GetSpecialValueFor("phantoms_for_strength") then
		self.summoned = 0
		parent:ModifyStrength(1)
		parent:CalculateStatBonus(true)
	end
end

--------------------------------------------------------------------------------

-- Called by the phantoms when they appear and disappear
function modifier_knight_of_chaos_phantoms:ChangeLiving( change )
	self.living = math.max(self.living + change, 0)
	local increment = self:GetParent():FindModifierByName("modifier_knight_of_chaos_increment")
	if increment then
		increment:SetPhantoms(self.living)
	end
end
