-- Shared knockback for Giant Leap and Ice Prison
-- kv: duration, distance, x and y - direction
-- border_x and border_y (optional) - a point of the line that the unit must not cross, the direction is away from this line
modifier_ragnor_push = class({})

-- The creep stops at walls and barrels: the engine does not free a creep that stands inside a barrel or another creep
local WALK_STEP = 16
local BARREL_SLACK = 4
-- Search for a free place to land around the end of the way
local SPOT_STEP = 24
local SPOT_RANGE = 384
local SPOT_GAP = 12
-- The unit is moved by a think, like in modifier_knockback_lia, and not by a motion controller
local PUSH_INTERVAL = 0.03
local LANDING_PHASED_TIME = 0.1
local HELP_PHASED_TIME = 0.6

-- Since the first push all wave creeps are watched: if one stands without a reason, it gets help
local WATCH_INTERVAL = 0.5
local WATCH_FAILS = 2
local WATCH_LED_FAILS = 6
local WATCH_MOVED = 20
local WATCH_AHEAD = 120

--------------------------------------------------------------------------------

-- There the creeps are led by BarrelNav, and a phased one would be thrown over the barrels
local function IsNearBarrels( unit )
	local origin = unit:GetAbsOrigin()
	BarrelNav:Overlaps(origin.x, origin.y, 0) -- fills BarrelNav.near for this cell
	local key = (math.floor(origin.x / 64) + 512) * 1024 + math.floor(origin.y / 64) + 512
	return BarrelNav.near[key] and true or false
end

--------------------------------------------------------------------------------

-- First it may walk through the others, and if this is not enough, the script carries it along the way to the hero
local function HelpCreep( unit, target, fails )
	unit.CanTFindPath = nil
	unit:Interrupt()

	local index = unit:entindex()
	if fails > WATCH_FAILS and not BarrelNav.squeezed[index] then
		local origin = unit:GetAbsOrigin()
		local points = BarrelNav:GetWaypoints(BarrelNav:GetFill(target), origin.x, origin.y)
		if points then
			BarrelNav:StartTick()
			BarrelNav:StartSqueeze(unit, target, GameRules:GetGameTime())
			BarrelNav:Carry({ unit = unit, index = index }, points)
			return
		end
	end

	if not IsNearBarrels(unit) then
		unit:AddNewModifier(unit, nil, "modifier_phased", { duration = HELP_PHASED_TIME })
	end
	AICreepsAttackEachUnit({ unit = unit, target = target, absTarget = target:GetAbsOrigin() })
end

--------------------------------------------------------------------------------

-- A creep that stands behind another one just waits for its turn, only the first one is helped.
-- The way is measured along the path, in a maze the straight distance means nothing.
local function IsSomebodyAhead( unit, target )
	local fill = BarrelNav:GetFill(target)
	local origin = unit:GetAbsOrigin()
	local length = BarrelNav:PathLength(fill, origin.x, origin.y)
	if not length then return false end

	for _, other in pairs(FindUnitsInRadius(unit:GetTeamNumber(), origin, nil, WATCH_AHEAD, DOTA_UNIT_TARGET_TEAM_FRIENDLY,
		DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC, DOTA_UNIT_TARGET_FLAG_NONE, FIND_ANY_ORDER, false)) do
		if other ~= unit then
			local place = other:GetAbsOrigin()
			local otherLength = BarrelNav:PathLength(fill, place.x, place.y)
			if otherLength and otherLength < length - 5 then
				return true
			end
		end
	end
	return false
end

--------------------------------------------------------------------------------

local watched = {} -- entindex -> where the creep was at the last check and how many checks it stands
local lastWatch

local function CheckCreep( unit, target )
	local index = unit:entindex()
	local origin = unit:GetAbsOrigin()
	local state = watched[index]
	if not state or unit:IsStunned() or unit:IsRooted()
	or (origin - state.origin):Length2D() > WATCH_MOVED
	or (target:GetAbsOrigin() - origin):Length2D() <= BarrelNav:GetReach(unit, target) + 10 then
		watched[index] = { origin = origin, fails = 0 }
		return
	end

	state.fails = state.fails + 1
	-- near barrels creeps may stop for a moment, BarrelNav takes care of them
	local isLed = BarrelNav.led[index] ~= nil or IsNearBarrels(unit)
	if state.fails >= (isLed and WATCH_LED_FAILS or WATCH_FAILS) and not IsSomebodyAhead(unit, target) then
		HelpCreep(unit, target, state.fails)
	end
end

--------------------------------------------------------------------------------

local function StartWatch()
	-- It is started again if it has stopped, for example because of an error
	local now = GameRules:GetGameTime()
	if lastWatch and now - lastWatch < WATCH_INTERVAL * 4 then return end
	lastWatch = now

	GameRules:GetGameModeEntity():SetContextThink("RagnorCreepWatch", function()
		if GameRules:IsGamePaused() then return WATCH_INTERVAL end
		lastWatch = GameRules:GetGameTime()

		for index, creeps in ipairs({ tCreeps1, tCreeps2 }) do
			if not AICreepsCheck_tHeroTarget_isNotHave({ index = index }) then
				for _, unit in pairs(creeps) do
					if IsValidEntity(unit) and unit:IsAlive() then
						CheckCreep(unit, tHeroTarget[index])
					end
				end
			end
		end
		return WATCH_INTERVAL
	end, WATCH_INTERVAL)
end

--------------------------------------------------------------------------------

-- Places of all units except barrels. A leap or the prison pushes a whole crowd in one frame,
-- so the units are collected once per frame: there are hundreds of barrels, and a search for every creep was slow.
-- Those that are being pushed already hold the places where they will land.
local crowd = {}
local crowdTime

local function GetCrowd()
	local now = GameRules:GetGameTime()
	if crowdTime == now then return crowd end

	crowdTime = now
	crowd = {}
	local units = FindUnitsInRadius(DOTA_TEAM_NEUTRALS, Vector(0, 0, 0), nil, FIND_UNITS_EVERYWHERE,
		DOTA_UNIT_TARGET_TEAM_BOTH, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES, FIND_ANY_ORDER, false)
	for _, unit in pairs(units) do
		-- barrels are checked by CanStand
		if not unit.destructable then
			local push = unit:FindModifierByName("modifier_ragnor_push")
			local origin = push and push.finish or unit:GetAbsOrigin()
			crowd[unit:entindex()] = { x = origin.x, y = origin.y, radius = unit:GetPaddedCollisionRadius() }
		end
	end
	return crowd
end

local function MoveInCrowd( unit, position )
	GetCrowd()[unit:entindex()] = { x = position.x, y = position.y, radius = unit:GetPaddedCollisionRadius() }
end

--------------------------------------------------------------------------------

function modifier_ragnor_push:IsHidden()
	return true
end

--------------------------------------------------------------------------------

function modifier_ragnor_push:IsPurgable()
	return false
end

--------------------------------------------------------------------------------

function modifier_ragnor_push:OnCreated( kv )
	if IsServer() then
		self.pushTime = kv.duration
		self.startTime = GameRules:GetGameTime()
		self:ResetNavigation()
		if kv.border_x then
			self.border = { x = kv.border_x, y = kv.border_y, dx = kv.x, dy = kv.y }
		end

		self.start = self:GetParent():GetAbsOrigin()
		local x, y = self:WalkTowards(self.start.x + kv.x * kv.distance, self.start.y + kv.y * kv.distance)
		self.finish = self:FindSpot(x, y)
		MoveInCrowd(self:GetParent(), self.finish)

		self:StartIntervalThink(PUSH_INTERVAL)
	end
end

--------------------------------------------------------------------------------

-- The creep forgets the way through barrels it had before the push, AI gives it a new one after the landing
function modifier_ragnor_push:ResetNavigation()
	local parent = self:GetParent()
	local index = parent:entindex()
	parent.CanTFindPath = nil

	BarrelNav.led[index] = nil
	BarrelNav.fights[index] = nil
	BarrelNav.foes[index] = nil

	local squeeze = BarrelNav.squeezed[index]
	if squeeze then
		parent:RemoveModifierByName("modifier_phased")
		squeeze.stop = GameRules:GetGameTime()
		squeeze.spot = nil
	end
end

--------------------------------------------------------------------------------

-- Negative behind the border
function modifier_ragnor_push:GetBorderDistance( x, y )
	local border = self.border
	return (x - border.x) * border.dx + (y - border.y) * border.dy
end

--------------------------------------------------------------------------------

function modifier_ragnor_push:CanStand( x, y )
	-- A fast unit may already be a bit behind the border, then it must be able to come back
	if self.border and self:GetBorderDistance(x, y) < math.min(0, self:GetBorderDistance(self.start.x, self.start.y)) then
		return false
	end
	local position = Vector(x, y, 0)
	return GridNav:IsTraversable(position) and not GridNav:IsBlocked(position)
		and not BarrelNav:Overlaps(x, y, BARREL_SLACK, self.start.x, self.start.y)
end

--------------------------------------------------------------------------------

-- The farthest point on the straight way to the given one, true if the way is free up to the end
function modifier_ragnor_push:WalkTowards( toX, toY )
	local x, y = self.start.x, self.start.y
	local dx, dy = toX - x, toY - y
	local steps = math.max(1, math.ceil(math.sqrt(dx * dx + dy * dy) / WALK_STEP))
	for i = 1, steps do
		local nextX, nextY = self.start.x + dx * i / steps, self.start.y + dy * i / steps
		if not self:CanStand(nextX, nextY) then
			return x, y, false
		end
		x, y = nextX, nextY
	end
	return x, y, true
end

--------------------------------------------------------------------------------

-- The nearest place to the given point where the creep does not stand inside another unit.
function modifier_ragnor_push:FindSpot( x, y )
	local parent = self:GetParent()
	local index = parent:entindex()
	local radius = parent:GetPaddedCollisionRadius() + SPOT_GAP
	local others = {}
	for otherIndex, other in pairs(GetCrowd()) do
		if otherIndex ~= index and math.abs(other.x - x) < SPOT_RANGE + 200 and math.abs(other.y - y) < SPOT_RANGE + 200 then
			table.insert(others, { x = other.x, y = other.y, need = (other.radius + radius) ^ 2 })
		end
	end

	local function IsFree( spotX, spotY )
		if self.border and self:GetBorderDistance(spotX, spotY) < 0 then
			return false
		end
		for _, other in ipairs(others) do
			if (other.x - spotX) ^ 2 + (other.y - spotY) ^ 2 < other.need then
				return false
			end
		end
		return true
	end

	for radius = 0, SPOT_RANGE, SPOT_STEP do
		local count = math.max(1, math.floor(2 * math.pi * radius / SPOT_STEP))
		for i = 1, count do
			local angle = 2 * math.pi * i / count
			local spotX, spotY = x + math.cos(angle) * radius, y + math.sin(angle) * radius
			if IsFree(spotX, spotY) and select(3, self:WalkTowards(spotX, spotY)) then
				return Vector(spotX, spotY, 0)
			end
		end
	end
	return Vector(x, y, 0)
end

--------------------------------------------------------------------------------

function modifier_ragnor_push:OnIntervalThink()
	if IsServer() then
		local me = self:GetParent()
		self.elapsed = GameRules:GetGameTime() - self.startTime
		local t = math.min(self.elapsed / self.pushTime, 1)

		-- Fast at the start, slowing down towards the end
		local passed = 1 - (1 - t) * (1 - t)
		local position = Vector(self.start.x + (self.finish.x - self.start.x) * passed,
			self.start.y + (self.finish.y - self.start.y) * passed, 0)
		me:SetAbsOrigin(GetGroundPosition(position, me))

		if t >= 1 then
			self:Destroy()
		end
	end
end

--------------------------------------------------------------------------------

function modifier_ragnor_push:OnDestroy()
	if IsServer() then
		local parent = self:GetParent()
		if parent:IsAlive() then
			-- Somebody could have come to the landing place during the push
			self.start = parent:GetAbsOrigin()
			local spot = self:FindSpot(self.start.x, self.start.y)
			parent:SetAbsOrigin(GetGroundPosition(spot, parent))
			MoveInCrowd(parent, spot)

			if not IsNearBarrels(parent) then
				parent:AddNewModifier(parent, nil, "modifier_phased", { duration = LANDING_PHASED_TIME })
			end
			StartWatch()
		end
	end
end

--------------------------------------------------------------------------------

function modifier_ragnor_push:CheckState()
	return {
		[MODIFIER_STATE_STUNNED] = true,
		[MODIFIER_STATE_NO_UNIT_COLLISION] = true,
	}
end

--------------------------------------------------------------------------------

function modifier_ragnor_push:DeclareFunctions()
	return {
		MODIFIER_PROPERTY_OVERRIDE_ANIMATION,
	}
end

--------------------------------------------------------------------------------

function modifier_ragnor_push:GetOverrideAnimation( params )
	return ACT_DOTA_FLAIL
end
