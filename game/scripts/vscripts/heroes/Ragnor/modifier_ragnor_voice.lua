-- The growls of Ice Giant instead of a hero's voice
modifier_ragnor_voice = class({})

-- Only the player who controls the hero hears these
local MOVE_SOUND = "LiA.IceGiant.Voice.Move"
local ATTACK_SOUND = "LiA.IceGiant.Voice.Attack"
-- Everybody around hears these
local CAST_SOUND = "LiA.IceGiant.Voice.Cast"
local ULTIMATE_SOUND = "LiA.IceGiant.Voice.Ultimate"
local KILL_SOUND = "LiA.IceGiant.Voice.Kill"
local DEATH_SOUND = "LiA.IceGiant.Voice.Death"
local RESPAWN_SOUND = "LiA.IceGiant.Voice.Respawn"

-- Pauses in seconds, so that he does not growl on every click and every killed creep
local ORDER_PAUSE_MIN = 5
local ORDER_PAUSE_MAX = 8
local KILL_PAUSE = 15
-- One growl does not start over another
local GROWL_LENGTH = 2

--------------------------------------------------------------------------------

local function GetOrderSound( orderType )
	if orderType == DOTA_UNIT_ORDER_MOVE_TO_POSITION or orderType == DOTA_UNIT_ORDER_MOVE_TO_TARGET then
		return MOVE_SOUND
	elseif orderType == DOTA_UNIT_ORDER_ATTACK_MOVE or orderType == DOTA_UNIT_ORDER_ATTACK_TARGET then
		return ATTACK_SOUND
	end
end

--------------------------------------------------------------------------------

function modifier_ragnor_voice:IsHidden()
	return true
end

--------------------------------------------------------------------------------

function modifier_ragnor_voice:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_ragnor_voice:RemoveOnDeath()
	return false
end

--------------------------------------------------------------------------------

function modifier_ragnor_voice:GetAttributes()
	return MODIFIER_ATTRIBUTE_PERMANENT
end

--------------------------------------------------------------------------------

function modifier_ragnor_voice:OnCreated()
	if IsServer() then
		self.busyUntil = 0
		self.nextOrder = 0
		self.nextKill = 0
	end
end

--------------------------------------------------------------------------------

function modifier_ragnor_voice:DeclareFunctions()
	return {
		MODIFIER_EVENT_ON_ORDER,
		MODIFIER_EVENT_ON_ABILITY_FULLY_CAST,
		MODIFIER_EVENT_ON_DEATH,
		MODIFIER_EVENT_ON_RESPAWN,
	}
end

--------------------------------------------------------------------------------

function modifier_ragnor_voice:Growl( sound )
	self.busyUntil = GameRules:GetGameTime() + GROWL_LENGTH
	EmitSoundOn(sound, self:GetParent())
end

--------------------------------------------------------------------------------

function modifier_ragnor_voice:OnOrder( params )
	if IsServer() then
		local parent = self:GetParent()
		local sound = GetOrderSound(params.order_type)
		local now = GameRules:GetGameTime()
		if params.unit ~= parent or not sound or now < self.nextOrder or now < self.busyUntil
		or parent.hidden or not parent:IsAlive() then
			return
		end

		local player = PlayerResource:GetPlayer(parent:GetPlayerOwnerID())
		if player then
			self.busyUntil = now + GROWL_LENGTH
			self.nextOrder = now + RandomFloat(ORDER_PAUSE_MIN, ORDER_PAUSE_MAX)
			EmitSoundOnClient(sound, player)
		end
	end
end

--------------------------------------------------------------------------------

function modifier_ragnor_voice:OnAbilityFullyCast( params )
	if IsServer() then
		if params.unit ~= self:GetParent() or not params.ability or params.ability:IsItem() then
			return
		end

		if params.ability:GetAbilityName() == "ragnor_ice_prison" then
			self:Growl(ULTIMATE_SOUND)
		elseif GameRules:GetGameTime() >= self.busyUntil then
			self:Growl(CAST_SOUND)
		end
	end
end

--------------------------------------------------------------------------------

function modifier_ragnor_voice:OnDeath( params )
	if IsServer() then
		local parent = self:GetParent()
		if params.unit == parent then
			self:Growl(DEATH_SOUND)
			return
		end

		local now = GameRules:GetGameTime()
		if params.attacker == parent and parent:IsAlive() and not params.unit.destructable
		and now >= self.nextKill and now >= self.busyUntil then
			self.nextKill = now + KILL_PAUSE
			self:Growl(KILL_SOUND)
		end
	end
end

--------------------------------------------------------------------------------

function modifier_ragnor_voice:OnRespawn( params )
	if IsServer() and params.unit == self:GetParent() then
		self:Growl(RESPAWN_SOUND)
	end
end
