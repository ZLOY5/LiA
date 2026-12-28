-- Paths for wave creeps around barrels.
-- Barrels are invisible enemies for creeps, so the engine pathfinder walks straight into them.
-- point_simple_obstruction does not fit: it closes one-barrel-wide passages even for heroes.
-- So we keep our own graph of 64x64 cells and fill it with distances from the target hero.
-- All creeps with the same target share one fill.

if IsClient() then return end

local CELL = 64
local CREEP_HULL = 30       -- AI scripts set this hull for all wave units
local SLACK = 4             -- how much closer than touching a barrel a point may be
local PRESSED = 14          -- units press into barrels a little, for a unit itself this is still fine
local BIG_HULL = 30         -- crates and lying barrels are bigger than this
local BIG_MARGIN = 18       -- creeps keep away from them: narrow gaps beside crates are traps
local CHAIN_LENGTH = 1100   -- how far ahead orders are queued, must last until the next AI think
local MAX_WAYPOINTS = 8
local REFILL_INTERVAL = 0.4
local BREAK_RANGE = 130
local BARREL_COST = 1000
local TICK = 0.15           -- how often the crowd is checked
local TOUCH_GAP = 10        -- creeps with a smaller gap between them stand in a line
local CROWD_GAP = 26
local CARRY_TICK = 0.03
local OVERLAP_ALLOWED = 14
local SEPARATE_STEP = 8
local STUCK_RADIUS = 25
local STUCK_TIME = 0.3
local FIELD_RANGE = 5         -- cells around
local FIELD_BARRELS = 12      -- so many barrels around are a field with passages, fewer are just separate crates
local STUCK_TIME_OPEN = 1.5   -- outside the fields there is room to walk around, so the crowd is not touched for longer
local SLIDES = 6
local SLIDES_REST = 4
local LOST_TIME = 0.6         -- a creep that nobody leads stands for so long before it is moved out of another one
local ROOM_REST = 0.9         -- how often a fighting creep may be asked to step aside
local ROOM_STEPS = 3          -- so many times in a row, then it fights for a while
local ROOM_PAUSE = 5
local PLUG_GAP = 70
local BAD_TIME = 6
local TOUCH_HERO = 50
local STILL_TIME = 1.2        -- a creep that has not moved for so long is a part of a line
local CROWD_COST = 25         -- one such creep is as bad as 5 more cells to walk
local BEHIND_GAP = 80
local OVER_TIME = 0.5
local ARENA_STEP = 12         -- grid around the hero
local ARENA_SIZE = 18
local ARENA_RANGE = 220
local BODY = 44                -- creeps never walk closer to each other than this, or they climb on each other
local ASIDE_MAX = 2.5
local ARRIVED = 10
local JOIN_REST = 0.45
local SPREAD_TIME = 0.8       -- a creep that spreads is left alone for this long
local SPREAD_REST = 0.6
local SPREAD_RANGE = 400
local WAIT_SHIFT = 25       -- a waiting creep goes on when the one ahead has moved this far
local SQUEEZE_TIME = 0.4
local SQUEEZE_MAX = 1.5
local SQUEEZE_REST = 0.3    -- the engine must finish with the unphased unit before we allow to move it
local UNITS_PER_COST = CELL / 5

if _G.BarrelNav == nil then
	_G.BarrelNav = {
		barrels = {}, -- cell key -> list of living barrels {x, y, hull, unit}
		home = {},    -- cell key -> position of the barrel that stood there first
		static = {},  -- cell key -> is the ground walkable
		nodes = {},   -- cell key -> point where a creep fits, or false
		links = {},   -- cell key -> list of {key, cost}
		near = {},    -- cell key -> living barrels around, or false
		fields = {},  -- cell key -> does the cell belong to a field of barrels
		fills = {},   -- target entindex -> last fill
		led = {},      -- entindex -> creep that is on its way through the graph
		entries = {},  -- entindex -> state of a wave creep on the last tick
		buckets = {},  -- cell key -> list of these states
		fights = {},   -- entindex -> when the creep was sent to attack somebody within reach
		squeezed = {}, -- entindex -> creep that ignores units now
		carried = {},  -- entindex -> creep that is moved by the script now
		steps = {},    -- entindex -> when a fighting creep has stepped aside, how many times in a row
		foes = {},     -- entindex -> whom the fighting creep goes to and since when it fights
		arenas = {},   -- target entindex -> places around it
		still = {},    -- entindex -> where the creep stands and since when
		bad = {},      -- places around the hero that turned out to be out of reach
		slides = {},   -- entindex -> how many times in a row the creep was slid out of the others
		steered = {},  -- entindex -> has been led at least once
		passing = {},  -- target entindex -> creep that goes to its place through the others
		plugs = {},    -- entindex -> creep that fights in a passage and can not let the others out by itself
		version = 0,
	}
end

local function Key(cx, cy)
	return (cx + 512) * 1024 + (cy + 512)
end

local function KeyToCell(key)
	return math.floor(key / 1024) - 512, key % 1024 - 512
end

local function CellOf(x, y)
	return math.floor(x / CELL), math.floor(y / CELL)
end

--------------------------------------------------------------------------------
-- Barrels

function BarrelNav:Add(unit)
	if not IsValidEntity(unit) or not unit:IsAlive() or unit.navBarrel then return end

	local origin = unit:GetAbsOrigin()
	local key = Key(CellOf(origin.x, origin.y))
	local hull = unit:GetHullRadius()
	local barrel = {
		x = origin.x, y = origin.y, unit = unit,
		hull = hull,
		size = hull > BIG_HULL and hull + BIG_MARGIN or hull, -- how the route sees it
	}

	unit.navBarrel = barrel
	self.barrels[key] = self.barrels[key] or {}
	table.insert(self.barrels[key], barrel)
	if not self.home[key] then
		self.home[key] = barrel
		self.fields = {}
	end
	self:Invalidate(key)
end

function BarrelNav:Remove(unit)
	local barrel = unit.navBarrel
	if not barrel then return end
	unit.navBarrel = nil

	local key = Key(CellOf(barrel.x, barrel.y))
	local list = self.barrels[key]
	for i = 1, #list do
		if list[i] == barrel then
			table.remove(list, i)
			break
		end
	end
	if #list == 0 then self.barrels[key] = nil end
	self:Invalidate(key)
end

function BarrelNav:Invalidate(key)
	local cx, cy = KeyToCell(key)
	for x = cx - 3, cx + 3 do
		for y = cy - 3, cy + 3 do
			self.nodes[Key(x, y)] = nil
			self.links[Key(x, y)] = nil
			self.near[Key(x, y)] = nil
		end
	end
	self.version = self.version + 1
end

-- Only in the fields of barrels creeps go in a line and are let through each other one by one.
-- Beside separate crates this did harm: two creeps came out standing inside each other and could not move any more.
-- Broken barrels count too, a passage in a field stays a passage.
function BarrelNav:IsField(x, y)
	local cx, cy = CellOf(x, y)
	local key = Key(cx, cy)
	local field = self.fields[key]
	if field == nil then
		local count = 0
		for i = cx - FIELD_RANGE, cx + FIELD_RANGE do
			for j = cy - FIELD_RANGE, cy + FIELD_RANGE do
				if self.home[Key(i, j)] then count = count + 1 end
			end
		end
		field = count >= FIELD_BARRELS
		self.fields[key] = field
	end
	return field
end

-- barrels that a creep standing at the point would overlap
-- fromX, fromY: if the creep is already inside a barrel, it may go anywhere but deeper
function BarrelNav:Overlaps(x, y, slack, fromX, fromY)
	local cx, cy = CellOf(x, y)
	local key = Key(cx, cy)
	local near = self.near[key]
	if near == nil then
		near = false
		for i = cx - 2, cx + 2 do
			for j = cy - 2, cy + 2 do
				for _, b in ipairs(self.barrels[Key(i, j)] or {}) do
					near = near or {}
					table.insert(near, b)
				end
			end
		end
		self.near[key] = near
	end
	if not near then return nil end

	local result
	for _, b in ipairs(near) do
		local need = (fromX and b.hull or b.size) + CREEP_HULL - slack
		local dx, dy = x - b.x, y - b.y
		local length = dx * dx + dy * dy
		if length < need * need
		and not (fromX and length >= (fromX - b.x) ^ 2 + (fromY - b.y) ^ 2 - 1) then
			result = result or {}
			table.insert(result, b)
		end
	end
	return result
end

--------------------------------------------------------------------------------
-- Graph

function BarrelNav:IsGround(cx, cy)
	local key = Key(cx, cy)
	local ground = self.static[key]
	if ground == nil then
		local center = Vector((cx + 0.5) * CELL, (cy + 0.5) * CELL, 0)
		ground = GridNav:IsTraversable(center) and not GridNav:IsBlocked(center)
		self.static[key] = ground
	end
	return ground
end

function BarrelNav:GetNode(cx, cy)
	local key = Key(cx, cy)
	local node = self.nodes[key]
	if node ~= nil then return node end

	node = false
	if not self.barrels[key] and self:IsGround(cx, cy) then
		-- barrels do not stand exactly in cell centers, a passage goes where the barrel was
		local start = self.home[key]
		local x = start and start.x or (cx + 0.5) * CELL
		local y = start and start.y or (cy + 0.5) * CELL
		local fromX, fromY = x, y

		for _ = 1, 4 do
			local overlaps = self:Overlaps(x, y, 0)
			if not overlaps then break end
			for _, b in ipairs(overlaps) do
				local dx, dy = x - b.x, y - b.y
				local length = math.max(math.sqrt(dx * dx + dy * dy), 1)
				local push = b.size + CREEP_HULL + 1 - length
				if push > 0 then
					x = x + dx / length * push
					y = y + dy / length * push
				end
			end
		end

		local moved = math.max(math.abs(x - fromX), math.abs(y - fromY))
		if moved <= CELL * 0.75 and not self:Overlaps(x, y, SLACK) and self:IsGround(CellOf(x, y)) then
			node = { x = x, y = y, key = key }
		end
	end

	self.nodes[key] = node
	return node
end

-- fromUnit: the line starts at a real creep, which may be pressed into something
function BarrelNav:IsClear(x1, y1, x2, y2, fromUnit)
	local dx, dy = x2 - x1, y2 - y1
	local steps = math.max(1, math.ceil(math.sqrt(dx * dx + dy * dy) / 24))
	for i = 1, steps do
		local x, y = x1 + dx * i / steps, y1 + dy * i / steps
		if not self:IsGround(CellOf(x, y)) then return false end
		if fromUnit then
			if self:Overlaps(x, y, PRESSED, x1, y1) then return false end
		elseif self:Overlaps(x, y, SLACK) then
			return false
		end
	end
	return true
end

-- Is there nothing between the creep and the hero. The creep only has to touch the hero:
-- the hero may stand so close to a barrel or a wall that a creep would not fit in the very same point.
function BarrelNav:Sees(x, y, goal)
	local dx, dy = goal.x - x, goal.y - y
	local length = math.sqrt(dx * dx + dy * dy)
	if length <= TOUCH_HERO then return true end
	local part = (length - TOUCH_HERO) / length
	return self:IsClear(x, y, x + dx * part, y + dy * part, true)
end

function BarrelNav:GetLinks(key)
	local links = self.links[key]
	if links then return links end

	links = {}
	local cx, cy = KeyToCell(key)
	local node = self:GetNode(cx, cy)
	if node then
		for i = -1, 1 do
			for j = -1, 1 do
				if i ~= 0 or j ~= 0 then
					local other = self:GetNode(cx + i, cy + j)
					local corner = i ~= 0 and j ~= 0
					if other and (not corner or (self:IsGround(cx + i, cy) and self:IsGround(cx, cy + j)))
					and self:IsClear(node.x, node.y, other.x, other.y) then
						table.insert(links, { key = other.key, cost = corner and 7 or 5 })
					end
				end
			end
		end
	end

	self.links[key] = links
	return links
end

-- closest graph point which can be reached from the position in a straight line
function BarrelNav:FindEntry(x, y, distance)
	local cx, cy = CellOf(x, y)
	local best, bestLength
	local closest, closestLength
	for i = cx - 2, cx + 2 do
		for j = cy - 2, cy + 2 do
			local node = self:GetNode(i, j)
			if node and (not distance or distance[node.key]) then
				local dx, dy = node.x - x, node.y - y
				local length = dx * dx + dy * dy
				if not closest or length < closestLength then
					closest, closestLength = node, length
				end
				if (not best or length < bestLength) and self:IsClear(x, y, node.x, node.y, true) then
					best, bestLength = node, length
				end
			end
		end
	end
	return best or closest
end

--------------------------------------------------------------------------------
-- Fill

-- crowd: cell key -> extra cost, creeps that stand still are there
function BarrelNav:Fill(startKey, crowd)
	local distance = { [startKey] = 0 }
	local buckets = { [0] = { startKey } }
	local current, last = 0, 0

	while current <= last do
		local bucket = buckets[current]
		if bucket then
			local i = 1
			while i <= #bucket do
				local key = bucket[i]
				if distance[key] == current then
					for _, link in ipairs(self:GetLinks(key)) do
						local d = current + link.cost + (crowd[link.key] or 0)
						if not distance[link.key] or d < distance[link.key] then
							distance[link.key] = d
							buckets[d] = buckets[d] or {}
							table.insert(buckets[d], link.key)
							if d > last then last = d end
						end
					end
				end
				i = i + 1
			end
			buckets[current] = nil
		end
		current = current + 1
	end

	return distance
end

-- A long line makes its way worse, so the tail of the line goes around if there is another way to the hero.
function BarrelNav:GetCrowd(now)
	local crowd, sign = {}, 0
	for index, still in pairs(self.still) do
		if now - still.time >= STILL_TIME and self.entries[index] then
			local key = Key(CellOf(still.x, still.y))
			crowd[key] = (crowd[key] or 0) + CROWD_COST
			sign = (sign + key * 7919) % 1000000007
		end
	end
	return crowd, sign
end

function BarrelNav:GetFill(target)
	local now = GameRules:GetGameTime()
	local index = target:entindex()
	local fill = self.fills[index]
	if fill and now - fill.time < REFILL_INTERVAL then return fill end

	local origin = target:GetAbsOrigin()
	local entry = self:FindEntry(origin.x, origin.y)
	local startKey = entry and entry.key
	local crowd, sign = self:GetCrowd(now)
	if fill and fill.startKey == startKey and fill.version == self.version and fill.sign == sign then
		fill.time = now
		return fill
	end

	fill = { time = now, version = self.version, startKey = startKey, sign = sign, distance = startKey and self:Fill(startKey, crowd) }
	self.fills[index] = fill
	return fill
end

--------------------------------------------------------------------------------
-- Crowd at narrow places
-- Two creeps pushing into a one-barrel-wide passage block each other forever.
-- So the one closest to the hero along the path goes first: for a moment it ignores other units.
-- It gets this only when nobody is ahead, so creeps still walk in a line and do not pile up.
-- The others wait still behind the one ahead, without orders, or they would twitch in place.

function BarrelNav:PathLength(fill, x, y)
	local distance = fill.distance
	if not distance then return nil end

	local cx, cy = CellOf(x, y)
	local best, closest
	for i = cx - 1, cx + 1 do
		for j = cy - 1, cy + 1 do
			local node = self:GetNode(i, j)
			local d = node and distance[node.key]
			if d then
				local length = d * UNITS_PER_COST + math.sqrt((node.x - x) ^ 2 + (node.y - y) ^ 2)
				if not closest or length < closest then closest = length end
				if (not best or length < best) and self:IsClear(x, y, node.x, node.y, true) then best = length end
			end
		end
	end
	return best or closest
end

function BarrelNav:EntryLength(fill, entry)
	if entry.fill ~= fill then
		entry.fill = fill
		entry.length = self:PathLength(fill, entry.x, entry.y) or false
	end
	return entry.length
end

function BarrelNav:Tick()
	local now = GameRules:GetGameTime()
	local dt = now - (self.lastTick or now)
	self.lastTick = now
	if dt <= 0 then return end

	-- all wave creeps, the ones that already fight are obstacles too
	local buckets, entries, crowd = {}, {}, {}
	for _, creeps in pairs({ tCreeps1, tCreeps2 }) do
		for _, unit in pairs(creeps) do
			if IsValidEntity(unit) and unit:IsAlive() then
				local origin = unit:GetAbsOrigin()
				local entry = {
					unit = unit, index = unit:entindex(), x = origin.x, y = origin.y,
					radius = unit:GetPaddedCollisionRadius(), hull = unit:GetHullRadius(),
				}
				local last = self.entries[entry.index]
				local moved = last and math.sqrt((entry.x - last.x) ^ 2 + (entry.y - last.y) ^ 2) or 9999
				entry.moving = moved >= unit:GetIdealSpeed() * dt * 0.4

				local key = Key(CellOf(entry.x, entry.y))
				buckets[key] = buckets[key] or {}
				table.insert(buckets[key], entry)
				table.insert(crowd, entry)
				entries[entry.index] = entry

				local still = self.still[entry.index]
				if not still or (still.x - entry.x) ^ 2 + (still.y - entry.y) ^ 2 > 40 ^ 2 then
					self.still[entry.index] = { x = entry.x, y = entry.y, time = now }
				end
			end
		end
	end
	self.buckets = buckets
	self.entries = entries

	self:UpdateSqueezed(crowd, now)

	for _, entry in ipairs(crowd) do
		local led = self.led[entry.index]
		if led then
			if now - led.time > 2.5 or not IsValidEntity(led.target) or not led.target:IsAlive() then
				self.led[entry.index] = nil
			else
				self:UpdateLed(entry, led, now)
			end
		elseif now - (self.fights[entry.index] or -10) < 2.5 then
			self:UpdateFighter(entry, now)
		elseif not self.squeezed[entry.index] and now - self.still[entry.index].time > LOST_TIME then
			-- came out of a passage inside another one and stands there, nobody controls it any more
			self:Separate(entry, true)
		end
	end
end

-- the longest distance from which the unit really hits: at range + 60 it only stands and looks
function BarrelNav:GetReach(unit, target)
	return unit:Script_GetAttackRange() + unit:GetHullRadius() + target:GetHullRadius() - 3
end

function BarrelNav:UpdateLed(entry, led, now)
	local unit = entry.unit

	if led.spread and now - led.spread < SPREAD_TIME then return end

	-- has come to the hero: do not wait for the next AI think
	if not entry.moving and (led.direct or (unit:IsAttacking() and now - led.time > 0.6)) then
		local goal = led.target:GetAbsOrigin()
		if (goal.x - entry.x) ^ 2 + (goal.y - entry.y) ^ 2 <= self:GetReach(unit, led.target) ^ 2 then
			self:Lead(unit, led.target)
			return
		end
	end

	local walk = self.squeezed[entry.index]
	if walk and walk.aside and now < walk.stop then return end

	if led.wait then
		if self:Join(entry, led, now) then return end
		if led.direct and self:Spread(entry, led, now) then return end
		self:Separate(entry)
		local ahead = self.entries[led.wait.index]
		if not ahead or (ahead.x - led.wait.x) ^ 2 + (ahead.y - led.wait.y) ^ 2 > WAIT_SHIFT ^ 2
		or not self:IsWithin(entry, ahead, CROWD_GAP) then
			self:Lead(unit, led.target)
		end
		return
	end

	if self.squeezed[entry.index] and now < self.squeezed[entry.index].stop then return end

	local field = self:IsField(entry.x, entry.y)
	local blocker = field and self:FindBlocker(entry, led)
	if blocker then
		self:Wait(unit, led, blocker)
		return
	end
	if not field and now - self.still[entry.index].time > LOST_TIME then self:Separate(entry, true) end

	-- compare with a place, not with the last tick: stuck units may tremble
	if not led.anchorX or (entry.x - led.anchorX) ^ 2 + (entry.y - led.anchorY) ^ 2 > STUCK_RADIUS ^ 2
	or unit:IsStunned() or unit:IsRooted() or (unit:IsAttacking() and not self:IsLate(entry, led)) then
		led.anchorX, led.anchorY, led.anchorTime = entry.x, entry.y, now
		return
	end

	if now - led.anchorTime >= (field and STUCK_TIME or STUCK_TIME_OPEN) and self:IsFirst(entry, led.target, CROWD_GAP) then
		led.anchorTime = now
		-- has already tried to squeeze from this very place and has not moved
		local again = led.tryX and (entry.x - led.tryX) ^ 2 + (entry.y - led.tryY) ^ 2 < 20 ^ 2
		led.tryX, led.tryY = entry.x, entry.y
		self:StartSqueeze(unit, led.target, now)
		self:Lead(unit, led.target)
		if again or unit:IsAttacking() then self:StartCarry(entry, led) end
	end
end

-- It was told to walk on, but hits the hero over the barrels: near the hero the engine often drops the move
-- and goes on to the attack. The way ahead is free, so it must walk, or the next ones climb onto it.
function BarrelNav:IsLate(entry, led)
	local goal = led.target:GetAbsOrigin()
	return not led.wait and not led.direct and not self:Sees(entry.x, entry.y, goal)
end

-- Units that stand inside each other can not walk apart by themselves.
-- Slides a waiting or fighting creep out of the one it overlaps, but never into a barrel.
-- fully: until their padded hulls do not touch, 66 between two creeps. In the game creeps that stood at 60 did not move
-- for minutes although they had orders, the ones that came up by themselves stop at 66.
function BarrelNav:Separate(entry, fully)
	local function Inside(from, near)
		if not fully then return self:IsWithin(from, near, -OVERLAP_ALLOWED) end
		return (near.x - from.x) ^ 2 + (near.y - from.y) ^ 2 < (entry.radius + near.radius + 0.5) ^ 2
	end

	-- a creep inside a dense crowd has nowhere to go: a few tries, then a rest, or it would tremble
	local now = GameRules:GetGameTime()
	local slides = self.slides[entry.index]
	if fully and slides and slides.count >= SLIDES then
		if now - slides.time < SLIDES_REST then return end
		slides.count = 0
	end

	local other, closest
	self:FindNeighbour(entry, function(near)
		if Inside(entry, near) and not near.shifted
		and not self.squeezed[near.index] then -- otherwise it is already leaving
			local length = (near.x - entry.x) ^ 2 + (near.y - entry.y) ^ 2
			if not other or length < closest then other, closest = near, length end
		end
		return false
	end)
	if not other then return end

	local dx, dy = entry.x - other.x, entry.y - other.y
	local length = math.sqrt(dx * dx + dy * dy)
	if length < 1 then
		-- exactly the same place: every creep takes its own direction
		dx, dy, length = math.cos(entry.index), math.sin(entry.index), 1
	end
	-- not farther than needed, or in a dense crowd they would push each other back and forth
	local far = fully and math.min(SEPARATE_STEP, entry.radius + other.radius + 1 - length) or SEPARATE_STEP
	dx, dy = dx / length * far, dy / length * far

	-- In a passage there is no free side. The one that is farther from the hero backs away along the passage,
	-- even towards the next one: that one will back away too, up to the end of the line.
	local steps = { { dx, dy }, { -dy, dx }, { dy, -dx } }
	local goer = self.foes[entry.index] or self.led[entry.index]
	if goer and goer.target and IsValidEntity(goer.target) and length < BODY and self:IsAhead(entry, other, goer.target) then
		local back = self:GetBackStep(entry, goer.target)
		if back then table.insert(steps, back) end
	end

	for _, step in ipairs(steps) do
		local x, y = entry.x + step[1], entry.y + step[2]
		local spot = { x = x, y = y, radius = entry.radius }
		-- between two others: do not go closer to the second one than it is to the first, or it would tremble
		local tight = self:FindNeighbour(spot, function(near)
			return near.index ~= entry.index and near.index ~= other.index and Inside(spot, near)
				and (near.x - x) ^ 2 + (near.y - y) ^ 2 < length * length
		end)
		local rival = (self.foes[entry.index] or self.led[entry.index] or {}).target
		if rival and IsValidEntity(rival) then
			local goal = rival:GetAbsOrigin()
			local after = (goal.x - x) ^ 2 + (goal.y - y) ^ 2
			-- not into the hero
			tight = tight or (after < (entry.hull + rival:GetHullRadius()) ^ 2
				and after < (goal.x - entry.x) ^ 2 + (goal.y - entry.y) ^ 2)
		end
		if (not tight or step.back) and self:IsGround(CellOf(x, y)) and not self:Overlaps(x, y, SLACK, entry.x, entry.y) then
			entry.unit:SetAbsOrigin(GetGroundPosition(Vector(x, y, 0), entry.unit))
			entry.x, entry.y, entry.shifted = x, y, true
			if fully then
				slides = slides or { count = 0 }
				slides.count, slides.time = slides.count + 1, now
				self.slides[entry.index] = slides
			end
			return
		end
	end
end

-- a step along the passage away from the hero
function BarrelNav:GetBackStep(entry, target)
	local distance = self:GetFill(target).distance
	local node = distance and self:FindEntry(entry.x, entry.y, distance)
	if not node then return nil end

	local best
	for _, link in ipairs(self:GetLinks(node.key)) do
		if distance[link.key] and distance[link.key] > distance[best or node.key] then best = link.key end
	end
	local point = best and self:GetNode(KeyToCell(best))
	if not point then return nil end
	-- to the middle of the own cell first if the straight way is closed by a corner
	if not self:IsClear(entry.x, entry.y, point.x, point.y, true) then point = node end

	local dx, dy = point.x - entry.x, point.y - entry.y
	local length = math.sqrt(dx * dx + dy * dy)
	if length < 1 then return nil end
	return { dx / length * SEPARATE_STEP * 1.5, dy / length * SEPARATE_STEP * 1.5, back = true }
end

-- The engine sometimes refuses to move a unit at all although its way is free.
-- Then the script moves it along the path with its usual speed for as long as the squeeze lasts.
function BarrelNav:StartCarry(entry, led)
	local points = self:GetWaypoints(self:GetFill(led.target), entry.x, entry.y)
	if points then self:Carry(entry, points) end
end

-- the part of the way that is still ahead
function BarrelNav:RestOfWay(entry, way)
	local best, bestLength = 1, nil
	for i, point in ipairs(way) do
		local length = (point.x - entry.x) ^ 2 + (point.y - entry.y) ^ 2
		if not bestLength or length <= bestLength then best, bestLength = i, length end
	end
	local rest = {}
	for i = best, #way do table.insert(rest, way[i]) end
	return rest
end

function BarrelNav:Carry(entry, points)
	local old = self.carried[entry.index]
	self.carried[entry.index] = { unit = entry.unit, points = points, current = 1, walking = old and old.walking }
	if self.carrying then return end

	self.carrying = true
	GameRules:GetGameModeEntity():SetContextThink("BarrelNavCarry", function()
		if not GameRules:IsGamePaused() then self:CarryTick() end
		if next(self.carried) then return CARRY_TICK end
		self.carrying = false
	end, CARRY_TICK)
end

-- sees the hero and reaches it
function BarrelNav:HasCome(unit, target)
	local origin, goal = unit:GetAbsOrigin(), target:GetAbsOrigin()
	return (goal.x - origin.x) ^ 2 + (goal.y - origin.y) ^ 2 <= (self:GetReach(unit, target) - 10) ^ 2
		and self:Sees(origin.x, origin.y, goal)
end

function BarrelNav:EndCarry(index, carry)
	self.carried[index] = nil
	local unit, squeeze = carry.unit, self.squeezed[index]
	if not carry.walking or not IsValidEntity(unit) or not unit:IsAlive() then return end
	unit:RemoveGesture(ACT_DOTA_RUN)

	local target = squeeze and squeeze.target
	if target and IsValidEntity(target) and target:IsAlive() then
		local goal = target:GetAbsOrigin()
		if squeeze.aside or self:HasCome(unit, target) then
			self:Order(unit, DOTA_UNIT_ORDER_ATTACK_MOVE, goal.x, goal.y, false)
		else
			self:Lead(unit, target)
		end
	end
end

function BarrelNav:CarryTick()
	local now = GameRules:GetGameTime()
	for index, carry in pairs(self.carried) do
		local unit, squeeze = carry.unit, self.squeezed[index]
		local point = carry.points[carry.current]
		if not squeeze or now >= squeeze.stop or not IsValidEntity(unit) or not unit:IsAlive()
		or not IsValidEntity(squeeze.target) or unit:IsStunned() or unit:IsRooted() then
			self:EndCarry(index, carry)
		elseif not point or (not squeeze.aside and self:HasCome(unit, squeeze.target)) then
			self:EndCarry(index, carry)
			squeeze.stop = now
			unit:RemoveModifierByName("modifier_phased")
		else
			local origin = unit:GetAbsOrigin()
			local dx, dy = point.x - origin.x, point.y - origin.y
			local length = math.sqrt(dx * dx + dy * dy)
			local step = unit:GetIdealSpeed() * CARRY_TICK
			if not carry.walking then
				carry.walking = true
				unit:Stop() -- otherwise it slides and hits at the same time
				unit:StartGesture(ACT_DOTA_RUN)
			end
			if length > 1 then unit:SetForwardVector(Vector(dx / length, dy / length, 0)) end
			if length <= step then
				carry.current = carry.current + 1
			else
				dx, dy = dx / length * step, dy / length * step
			end
			unit:SetAbsOrigin(GetGroundPosition(Vector(origin.x + dx, origin.y + dy, 0), unit))
		end
	end
end

-- Outside a passage there may be a lot of room, but the first one that waits there closes the way out.
-- So it goes to a free place around the hero, and the next ones can come out too.
function BarrelNav:Spread(entry, led, now)
	if led.spread and now - led.spread < SPREAD_TIME + SPREAD_REST then return false end

	local behind = self:FindNeighbour(entry, function(other)
		local otherLed = self.led[other.index]
		return otherLed and otherLed.wait and self:IsWithin(entry, other, CROWD_GAP) and self:IsAhead(other, entry, led.target)
	end)
	if not behind then return false end

	local goal = led.target:GetAbsOrigin()
	local dx, dy = entry.x - goal.x, entry.y - goal.y
	local length = math.sqrt(dx * dx + dy * dy)
	if length < 1 or length > SPREAD_RANGE then return false end
	local angle = math.atan2(dy, dx)
	local closest = entry.radius + led.target:GetPaddedCollisionRadius() + 25

	for radius = closest, length + 20, 65 do
		for _, turn in ipairs({ 0.4, -0.4, 0.8, -0.8, 1.2, -1.2, 1.6, -1.6 }) do
			local x, y = goal.x + math.cos(angle + turn) * radius, goal.y + math.sin(angle + turn) * radius
			if not self:Overlaps(x, y, SLACK) and self:IsClear(entry.x, entry.y, x, y, true)
			and self:Sees(x, y, goal) and self:IsFree(entry, x, y) then
				led.wait = nil
				led.anchorX = nil
				led.spread = now
				self:Order(entry.unit, DOTA_UNIT_ORDER_MOVE_TO_POSITION, x, y, false)
				self:Order(entry.unit, DOTA_UNIT_ORDER_ATTACK_MOVE, goal.x, goal.y, true)
				return true
			end
		end
	end
	return false
end

-- no other creeps at the point and on the straight way to it
function BarrelNav:IsFree(entry, x, y)
	local dx, dy = x - entry.x, y - entry.y
	local length = math.sqrt(dx * dx + dy * dy)
	if length < 50 then return false end

	for passed = length, 40, -40 do
		local spot = { x = entry.x + dx * passed / length, y = entry.y + dy * passed / length, radius = entry.radius }
		local taken = self:FindNeighbour(spot, function(other)
			return other.index ~= entry.index and self:IsWithin(spot, other, -8)
				-- the one it already touches does not matter if it goes away from it
				and (spot.x - other.x) ^ 2 + (spot.y - other.y) ^ 2 < (entry.x - other.x) ^ 2 + (entry.y - other.y) ^ 2 + 1
		end)
		if taken then return false end
	end
	return true
end

-- Does somebody go to the hero behind the creep that fights
function BarrelNav:UpdateFighter(entry, now)
	if not self.squeezed[entry.index] then self:Separate(entry) end

	-- It hits over the barrels only while the way is closed by others. The hero is reached by the path,
	-- there is more room for everybody there, and the ones behind can take this place.
	local foe = self.foes[entry.index]
	if foe and IsValidEntity(foe.target) and foe.target:IsAlive() then
		local goal = foe.target:GetAbsOrigin()
		local reach = self:GetReach(entry.unit, foe.target)
		-- the hero has gone: follow at once, not at the next AI think
		if (goal.x - entry.x) ^ 2 + (goal.y - entry.y) ^ 2 > (reach + 10) ^ 2
		and not self.squeezed[entry.index] and not entry.unit:IsAttacking() then
			self:Resume(entry, foe.target)
			return
		end

		if not self:Sees(entry.x, entry.y, goal) then
			local points = self:GetWaypoints(self:GetFill(foe.target), entry.x, entry.y)
			local last = points and points[#points]
			if not last or (last.x - entry.x) ^ 2 + (last.y - entry.y) ^ 2 > 30 ^ 2 then
				if last and now - foe.start >= OVER_TIME and not self.squeezed[entry.index]
				and not self:FindBlocker(entry, { target = foe.target }) then
					self:Resume(entry, foe.target)
				else
					self.plugs[entry.index] = { time = now, target = foe.target }
				end
				return
			end
		end
	end

	if not self:IsField(entry.x, entry.y) then return end

	local waiting = self:FindNeighbour(entry, function(other)
		local plug = self.plugs[other.index]
		if plug and now - plug.time < 1 and IsValidEntity(plug.target) then
			return self:IsWithin(entry, other, PLUG_GAP) and self:IsAhead(other, entry, plug.target)
		end
		local led = self.led[other.index]
		-- it does not matter if the other one is still walking: the place must be free when it comes
		return led and IsValidEntity(led.target)
			and self:IsWithin(entry, other, BEHIND_GAP) and self:IsAhead(other, entry, led.target)
	end)
	if waiting then
		local target = (self.led[waiting.index] or self.plugs[waiting.index]).target
		local rest = self.steps[entry.index]
		if rest and now - rest.time < (rest.count >= ROOM_STEPS and ROOM_PAUSE or ROOM_REST) then return end

		-- looking for a place is not cheap, no need to repeat it every tick
		local plug = self.plugs[entry.index]
		if plug and now - plug.time < 0.5 then return end
		if not self:MakeRoom(entry, waiting, target, now) then
			self.plugs[entry.index] = { time = now, target = target }
		end
	end
end

-- stops the fight and goes on to the hero
function BarrelNav:Resume(entry, target)
	self.fights[entry.index] = nil
	self.foes[entry.index] = nil
	self:Lead(entry.unit, target)
end

function BarrelNav:CountStep(entry, now)
	local last = self.steps[entry.index]
	local count = last and now - last.time < ROOM_PAUSE and last.count + 1 or 1
	self.steps[entry.index] = { time = now, count = count }
end

--------------------------------------------------------------------------------
-- Places around the hero
-- A fine grid around the hero: where a creep fits between barrels, walls and the hero.
-- Attack-move stops a creep as soon as the hero is within reach, so without this
-- the first one hits from afar and the next ones have no place to hit from.

function BarrelNav:GetArena(target)
	local now = GameRules:GetGameTime()
	local origin = target:GetAbsOrigin()
	local index = target:entindex()
	local arena = self.arenas[index]
	if arena and arena.version == self.version
	and (now - arena.time < 0.3 or (arena.x - origin.x) ^ 2 + (arena.y - origin.y) ^ 2 < 64) then
		return arena
	end

	arena = { x = origin.x, y = origin.y, time = now, version = self.version, cells = {} }
	arena.closest = (target:GetHullRadius() + CREEP_HULL - 2) ^ 2
	self.arenas[index] = arena
	local hx, hy = CellOf(origin.x, origin.y)
	for i = -ARENA_SIZE, ARENA_SIZE do
		for j = -ARENA_SIZE, ARENA_SIZE do
			local dx, dy = i * ARENA_STEP, j * ARENA_STEP
			local x, y = origin.x + dx, origin.y + dy
			local cx, cy = CellOf(x, y)
			local length = dx * dx + dy * dy
			if length >= arena.closest and ((cx == hx and cy == hy) or self:IsGround(cx, cy))
			and not self:Overlaps(x, y, 2) then
				arena.cells[i * 100 + j] = { x = x, y = y, i = i, j = j, length = length }
			end
		end
	end
	return arena
end

-- cells that can be reached from the creep, the nearest first; through: even through the other creeps
function BarrelNav:FloodArena(arena, entry, through)
	local start, startLength
	for _, cell in pairs(arena.cells) do
		local length = (cell.x - entry.x) ^ 2 + (cell.y - entry.y) ^ 2
		if length < 35 * 35 and (not start or length < startLength) then start, startLength = cell, length end
	end
	if not start then return {} end

	local others = {}
	for _, other in pairs(through and {} or self.entries) do
		if other.index ~= entry.index and (other.x - arena.x) ^ 2 + (other.y - arena.y) ^ 2 < 400 ^ 2 then
			table.insert(others, { x = other.x, y = other.y, own = (other.x - entry.x) ^ 2 + (other.y - entry.y) ^ 2 })
		end
	end
	local function IsTaken(cell)
		for _, other in ipairs(others) do
			local length = (other.x - cell.x) ^ 2 + (other.y - cell.y) ^ 2
			-- away from the one it already touches is fine
			if length < BODY * BODY and length < other.own then return true end
		end
		return false
	end

	local list, from = { start }, { [start] = false }
	local head = 1
	while list[head] do
		local cell = list[head]
		head = head + 1
		for _, d in ipairs({ {1, 0}, {-1, 0}, {0, 1}, {0, -1}, {1, 1}, {1, -1}, {-1, 1}, {-1, -1} }) do
			local other = arena.cells[(cell.i + d[1]) * 100 + cell.j + d[2]]
			if other and from[other] == nil then
				if IsTaken(other) then
					from[other] = false
				else
					from[other] = cell
					table.insert(list, other)
				end
			end
		end
	end
	return list, from
end

-- Creeps go around each other. Only when there is no other way one of them may go through the ones that stand,
-- one at a time: several at once look like a pile.
function BarrelNav:MayPass(target, now)
	local passing = self.passing[target:entindex()]
	local walk = passing and self.squeezed[passing]
	return not (walk and walk.aside and now < walk.stop)
end

-- cells of the list from which the hero can be hit and where nobody stands or goes to
function BarrelNav:FreePlaces(arena, list, entry, target, ignored, limit)
	local now = GameRules:GetGameTime()
	local range = entry.unit:Script_GetAttackRange() + entry.hull + target:GetHullRadius() - 14
	local others = {}
	for _, other in pairs(self.entries) do
		if other.index ~= entry.index and other.index ~= ignored
		and (other.x - arena.x) ^ 2 + (other.y - arena.y) ^ 2 < (range + 80) ^ 2 then
			local walk = self.squeezed[other.index]
			-- the one that is on its way takes the place it goes to
			table.insert(others, walk and walk.spot and now < walk.stop and walk.spot or other)
		end
	end

	local places = {}
	for _, cell in ipairs(list) do
		if cell.length <= range * range then
			local free = true
			for _, other in ipairs(others) do
				if (other.x - cell.x) ^ 2 + (other.y - cell.y) ^ 2 < (entry.hull + other.hull - 4) ^ 2 then
					free = false
					break
				end
			end
			for _, bad in ipairs(self.bad) do
				if now - bad.time < BAD_TIME and (bad.x - cell.x) ^ 2 + (bad.y - cell.y) ^ 2 < 35 ^ 2 then
					free = false
					break
				end
			end
			if free and self:Sees(cell.x, cell.y, arena) then
				table.insert(places, cell)
				if #places == limit then return places end
			end
		end
	end
	return places
end

-- goes through the other creeps, but only where it could walk without them
function BarrelNav:GoToPlace(entry, target, cell, from, now)
	local way, step, length = {}, cell, 0
	while step do
		table.insert(way, 1, step)
		if from[step] then length = length + math.sqrt((step.x - from[step].x) ^ 2 + (step.y - from[step].y) ^ 2) end
		step = from[step]
	end

	self:CountStep(entry, now)
	self:StartSqueeze(entry.unit, target, now, length / entry.unit:GetIdealSpeed() + 0.35)
	self.squeezed[entry.index].spot = { x = cell.x, y = cell.y, hull = entry.hull }
	self.squeezed[entry.index].way = way
	self:OrderWay(entry.unit, target, way)
end

function BarrelNav:OrderWay(unit, target, way)
	local first = true
	for i = 1, #way do
		if i == #way or i % 3 == 0 then
			self:Order(unit, DOTA_UNIT_ORDER_MOVE_TO_POSITION, way[i].x, way[i].y, not first)
			first = false
		end
	end
	local goal = target:GetAbsOrigin()
	self:Order(unit, DOTA_UNIT_ORDER_ATTACK_MOVE, goal.x, goal.y, true)
end

-- An order given together with the phase is often lost: the unit is still blocked by the others at that moment,
-- so the engine finds no way, drops the move and goes on to the attack. So it is repeated a tick later,
-- and if this does not help either, the script moves the unit.
function BarrelNav:CheckStart(entry, squeeze, now)
	if squeeze.started then return end
	squeeze.x, squeeze.y = squeeze.x or entry.x, squeeze.y or entry.y
	if (entry.x - squeeze.x) ^ 2 + (entry.y - squeeze.y) ^ 2 > 12 ^ 2 then
		squeeze.started = true
		return
	end
	if now <= squeeze.start then return end

	squeeze.tries = (squeeze.tries or 0) + 1
	if squeeze.tries == 1 then
		if squeeze.aside then
			self:OrderWay(squeeze.unit, squeeze.target, squeeze.way)
		elseif self.led[entry.index] then
			self:Lead(squeeze.unit, squeeze.target)
		end
	elseif squeeze.tries == 3 and squeeze.aside then
		squeeze.started = true
		self:Carry(entry, self:RestOfWay(entry, squeeze.way))
	end
end

-- A waiting creep takes a free place from which it can hit the hero.
function BarrelNav:Join(entry, led, now)
	if led.join and now - led.join < JOIN_REST then return false end
	local goal = led.target:GetAbsOrigin()
	if self.squeezed[entry.index] or (goal.x - entry.x) ^ 2 + (goal.y - entry.y) ^ 2 > ARENA_RANGE ^ 2 then return false end
	led.join = now

	local arena = self:GetArena(led.target)
	-- another one has just looked for a place and found nothing
	if self.fullTime and now - self.fullTime < 0.4 and self.fullTarget == led.target then return false end

	local list, from = self:FloodArena(arena, entry)
	local place = self:FreePlaces(arena, list, entry, led.target, nil, 1)[1]
	if not place and self:MayPass(led.target, now) then
		list, from = self:FloodArena(arena, entry, true)
		place = self:FreePlaces(arena, list, entry, led.target, nil, 1)[1]
		if place then self.passing[led.target:entindex()] = entry.index end
	end
	if not place then
		self.fullTime, self.fullTarget = now, led.target
		return false
	end

	led.wait = nil
	led.anchorX = nil
	self:GoToPlace(entry, led.target, place, from, now)
	return true
end

-- The fighting creep moves so that the waiting one gets a place to hit from too.
function BarrelNav:MakeRoom(fighter, waiting, target, now)
	if self.squeezed[fighter.index] then return false end
	if self:FindRoom(fighter, waiting, target, now, false) then return true end
	if not self:MayPass(target, now) or not self:FindRoom(fighter, waiting, target, now, true) then return false end
	self.passing[target:entindex()] = fighter.index
	return true
end

function BarrelNav:FindRoom(fighter, waiting, target, now, through)
	local arena = self:GetArena(target)
	local list, from = self:FloodArena(arena, fighter, through)
	local places = self:FreePlaces(arena, list, fighter, target, waiting.index)
	local apart = (fighter.hull + waiting.hull) ^ 2

	for _, place in ipairs(places) do
		local own = (place.x - waiting.x) ^ 2 + (place.y - waiting.y) ^ 2
		for _, other in ipairs(places) do
			if (other.x - place.x) ^ 2 + (other.y - place.y) ^ 2 >= apart
			and (other.x - waiting.x) ^ 2 + (other.y - waiting.y) ^ 2 < own then
				if (place.x - fighter.x) ^ 2 + (place.y - fighter.y) ^ 2 < ARENA_STEP ^ 2 then
					return false -- there is a place already, the waiting one takes it itself
				end
				self:GoToPlace(fighter, target, place, from, now)
				return true
			end
		end
	end
	return false
end

function BarrelNav:Wait(unit, led, blocker)
	if not led.wait then unit:Hold() end
	led.anchorX = nil
	led.wait = { index = blocker.index, x = blocker.x, y = blocker.y }
end

function BarrelNav:IsWithin(entry, other, gap)
	local distance = entry.radius + other.radius + gap
	return (other.x - entry.x) ^ 2 + (other.y - entry.y) ^ 2 < distance * distance
end

-- true if the other creep goes to the same target and is closer to it along the path
function BarrelNav:IsAhead(entry, other, target)
	local led = self.led[other.index]
	if led and led.target ~= target then return false end
	-- nobody leads it and it does not fight: do not wait for it
	local now = GameRules:GetGameTime()
	if not led and now - (self.fights[other.index] or -10) > 2.5 then return false end

	local fill = self:GetFill(target)
	local own, length = self:EntryLength(fill, entry), self:EntryLength(fill, other)
	return own and length and (length < own or (length == own and other.index < entry.index))
end

-- a creep right ahead that stands still
function BarrelNav:FindBlocker(entry, led)
	return self:FindNeighbour(entry, function(other)
		return not other.moving and self:IsWithin(entry, other, TOUCH_GAP) and self:IsAhead(entry, other, led.target)
			and (not led.direct or not self:CanPass(entry, other, led.target))
	end)
end

-- with the target in sight: is there a room to walk around the other creep
function BarrelNav:CanPass(entry, other, target)
	local goal = target:GetAbsOrigin()
	local dx, dy = goal.x - entry.x, goal.y - entry.y
	local length = math.max(math.sqrt(dx * dx + dy * dy), 1)
	dx, dy = dx / length, dy / length

	local width = entry.radius + other.radius
	local side = (other.x - entry.x) * -dy + (other.y - entry.y) * dx
	if math.abs(side) >= width - 4 then return true end

	for _, sign in ipairs({ 1, -1 }) do
		local x, y = other.x - dy * sign * width, other.y + dx * sign * width
		if self:IsGround(CellOf(x, y)) and not self:Overlaps(x, y, 8) then
			local spot = { x = x, y = y, radius = entry.radius }
			local taken = self:FindNeighbour(spot, function(third)
				return third.index ~= entry.index and self:IsWithin(spot, third, -12)
			end)
			if not taken then return true end
		end
	end
	return false
end

-- time: only for a creep that steps aside, it goes through everybody and does not stop earlier
function BarrelNav:StartSqueeze(unit, target, now, time)
	-- When a unit stops being phased the engine throws it to the nearest free space, even over the barrels.
	unit:SetNeverMoveToClearSpace(true)
	unit:AddNewModifier(unit, nil, "modifier_phased", { duration = time or SQUEEZE_TIME })
	self.squeezed[unit:entindex()] = {
		unit = unit, target = target, start = now, stop = now + (time or SQUEEZE_TIME), aside = time ~= nil,
	}
end

function BarrelNav:UpdateSqueezed(crowd, now)
	for _, entry in ipairs(crowd) do
		local squeeze = self.squeezed[entry.index]
		if squeeze and now < squeeze.stop and IsValidEntity(squeeze.target) then self:CheckStart(entry, squeeze, now) end
		if squeeze and squeeze.aside and now < squeeze.stop then
			local spot = squeeze.spot
			if (entry.x - spot.x) ^ 2 + (entry.y - spot.y) ^ 2 < ARRIVED ^ 2 then
				-- it is in its place: nobody may walk through others any longer than needed
				squeeze.unit:RemoveModifierByName("modifier_phased")
				squeeze.stop = now
			elseif squeeze.stop - now <= TICK * 1.5 and now - squeeze.start < ASIDE_MAX
			and self:FindNeighbour(entry, function(other) return self:IsWithin(entry, other, -OVERLAP_ALLOWED) end) then
				-- slower than expected and still inside somebody: the script takes it to the place
				squeeze.unit:AddNewModifier(squeeze.unit, nil, "modifier_phased", { duration = SQUEEZE_TIME })
				squeeze.stop = now + SQUEEZE_TIME
				if not self.carried[entry.index] then self:Carry(entry, self:RestOfWay(entry, squeeze.way)) end
			end
		elseif squeeze and not squeeze.aside and now < squeeze.stop and IsValidEntity(squeeze.target) then
			if not self:IsFirst(entry, squeeze.target, TOUCH_GAP) then
				-- caught up with the line, do not climb onto the next one
				squeeze.unit:RemoveModifierByName("modifier_phased")
				squeeze.stop = now
			elseif squeeze.stop - now <= TICK * 1.5 and now - squeeze.start < SQUEEZE_MAX
			and self:FindNeighbour(entry, function(other) return self:IsWithin(entry, other, -6) end) then
				-- still inside somebody, let it walk out
				squeeze.unit:AddNewModifier(squeeze.unit, nil, "modifier_phased", { duration = SQUEEZE_TIME })
				squeeze.stop = now + SQUEEZE_TIME
			end
		end
	end

	for index, squeeze in pairs(self.squeezed) do
		if not IsValidEntity(squeeze.unit) then
			self.squeezed[index] = nil
		elseif now > squeeze.stop + SQUEEZE_REST then
			squeeze.unit:SetNeverMoveToClearSpace(false)
			self.squeezed[index] = nil
			-- it has not come to the place it was sent to: something is in the way, do not send others there
			local spot, origin = squeeze.spot, squeeze.unit:GetAbsOrigin()
			if spot and squeeze.unit:IsAlive() and (origin.x - spot.x) ^ 2 + (origin.y - spot.y) ^ 2 > 40 ^ 2 then
				while self.bad[1] and now - self.bad[1].time > BAD_TIME do table.remove(self.bad, 1) end
				table.insert(self.bad, { x = spot.x, y = spot.y, time = now })
			end
		end
	end
end

-- a creep near the entry for which the condition holds
function BarrelNav:FindNeighbour(entry, condition)
	local cx, cy = CellOf(entry.x, entry.y)
	for i = cx - 2, cx + 2 do
		for j = cy - 2, cy + 2 do
			for _, other in ipairs(self.buckets[Key(i, j)] or {}) do
				if other ~= entry and condition(other) then return other end
			end
		end
	end
end

-- true if no creep within the gap is closer to the hero along the path
function BarrelNav:IsFirst(entry, target, gap)
	-- lengths are remembered in entries, which are new every tick
	if not self:EntryLength(self:GetFill(target), entry) then return false end

	return not self:FindNeighbour(entry, function(other)
		return self:IsWithin(entry, other, gap) and self:IsAhead(entry, other, target)
	end)
end

function BarrelNav:StartTick()
	if self.ticking then return end
	self.ticking = true
	GameRules:GetGameModeEntity():SetContextThink("BarrelNavTick", function()
		if not GameRules:IsGamePaused() then self:Tick() end
		return TICK
	end, TICK)
end

--------------------------------------------------------------------------------
-- No passage at all

-- Very soft fill: only cells with a living barrel are closed, or cost a lot when breaking is allowed.
function BarrelNav:SoftFill(startKey, throughBarrels)
	local distance = { [startKey] = 0 }
	local queue, head = { startKey }, 1
	while queue[head] do
		local key = queue[head]
		head = head + 1
		local cx, cy = KeyToCell(key)
		for i = -1, 1 do
			for j = -1, 1 do
				local other = Key(cx + i, cy + j)
				local barrel = self.barrels[other]
				-- when looking for a barrel to break go only straight, so the wall is really opened
				if other ~= key and (barrel or self:IsGround(cx + i, cy + j)) and (not barrel or throughBarrels)
				and (not throughBarrels or i == 0 or j == 0) then
					local d = distance[key] + (barrel and BARREL_COST or 1)
					if not distance[other] or (throughBarrels and d < distance[other]) then
						distance[other] = d
						table.insert(queue, other)
					end
				end
			end
		end
	end
	return distance
end

-- Returns the barrel to break if there is surely no way from the position to the target.
function BarrelNav:FindBarrelToBreak(fill, target, x, y)
	local origin = target:GetAbsOrigin()
	local key = Key(CellOf(x, y))
	local targetKey = fill.startKey or Key(CellOf(origin.x, origin.y))

	fill.soft = fill.soft or self:SoftFill(targetKey, false)
	local cx, cy = KeyToCell(key)
	for i = -1, 1 do
		for j = -1, 1 do
			if fill.soft[Key(cx + i, cy + j)] then return nil end
		end
	end

	fill.through = fill.through or self:SoftFill(targetKey, true)
	local distance = fill.through
	if not distance[key] then return nil end

	for _ = 1, 400 do
		local list = self.barrels[key]
		if list then return list[1] end
		local bx, by = KeyToCell(key)
		local bestKey
		for _, d in ipairs({ {1, 0}, {-1, 0}, {0, 1}, {0, -1} }) do
			local other = Key(bx + d[1], by + d[2])
			if distance[other] and distance[other] < distance[bestKey or key] then bestKey = other end
		end
		if not bestKey then return nil end
		key = bestKey
	end
end

--------------------------------------------------------------------------------
-- Orders

function BarrelNav:Order(unit, orderType, x, y, queue)
	ExecuteOrderFromTable({
		UnitIndex = unit:entindex(),
		OrderType = orderType,
		Position = GetGroundPosition(Vector(x, y, 0), unit),
		Queue = queue,
	})
end

-- Points from the position to the target of the fill, straightened. Nil if there is no path.
function BarrelNav:GetWaypoints(fill, x, y)
	local distance = fill.distance
	local node = distance and self:FindEntry(x, y, distance)
	if not node then return nil end

	local points = {}
	local length = 0
	local px, py = x, y

	while #points < MAX_WAYPOINTS and length < CHAIN_LENGTH do
		local corner = node
		local probe = node
		-- the farthest point of the path visible in a straight line
		for _ = 1, 12 do
			local bestKey
			for _, link in ipairs(self:GetLinks(probe.key)) do
				if distance[link.key] and distance[link.key] < distance[bestKey or probe.key] then bestKey = link.key end
			end
			if not bestKey then break end
			probe = self:GetNode(KeyToCell(bestKey))
			if self:IsClear(px, py, probe.x, probe.y) then corner = probe end
		end

		table.insert(points, corner)
		length = length + math.sqrt((corner.x - px) ^ 2 + (corner.y - py) ^ 2)
		px, py = corner.x, corner.y

		if distance[corner.key] == 0 then break end
		-- next step of the path after the corner
		local nextKey
		for _, link in ipairs(self:GetLinks(corner.key)) do
			if distance[link.key] and distance[link.key] < distance[nextKey or corner.key] then nextKey = link.key end
		end
		if not nextKey then break end
		node = self:GetNode(KeyToCell(nextKey))
	end

	return points
end

-- Bosses notice the hero from afar and go straight at the barrels on their own, wave creeps do not (range 0).
-- So a boss gets its range back only when nothing is in the way.
function BarrelNav:SetAcquisition(unit, own)
	if own then
		if unit.navAcquisition then
			unit:SetAcquisitionRange(unit.navAcquisition)
			unit.navAcquisition = nil
		end
	elseif not unit.navAcquisition and unit:GetAcquisitionRange() > 0 then
		unit.navAcquisition = unit:GetAcquisitionRange()
		unit:SetAcquisitionRange(0)
	end
end

function BarrelNav:Fight(unit, enemy, target)
	local index, now = unit:entindex(), GameRules:GetGameTime()
	if now - (self.fights[index] or -10) > 2.5 or not self.foes[index] then
		self.foes[index] = { start = now }
	end
	self.foes[index].target = target
	self.fights[index] = now
	-- a new order would only break the attack that is already going on
	if not unit:IsAttacking() then
		local e = enemy:GetAbsOrigin()
		self:Order(unit, DOTA_UNIT_ORDER_ATTACK_MOVE, e.x, e.y, false)
	end
end

-- The creep is going to do something else, it must not get orders from here any more.
-- False if it is being let through the others right now.
function BarrelNav:Release(unit)
	local index = unit:entindex()
	if self.squeezed[index] or self.carried[index] then return false end
	self.led[index] = nil
	self.fights[index] = nil
	self.foes[index] = nil
	self.plugs[index] = nil
	self:SetAcquisition(unit, true)
	return true
end

-- Returns true if the unit is under control. False: nothing in the way, use the usual attack-move.
function BarrelNav:Lead(unit, target)
	local index = unit:entindex()
	local origin = unit:GetAbsOrigin()
	local goal = target:GetAbsOrigin()
	local x, y = origin.x, origin.y
	local led = self.led[index] or {}
	self.led[index] = nil

	local direct = self:Sees(x, y, goal)
	-- far from barrels there is enough room for the usual attack-move
	self:Overlaps(x, y, 0)
	local reach = self:GetReach(unit, target)
	if direct and not self.near[Key(CellOf(x, y))] then
		-- the ones behind it must know that it is busy, not lost
		if (goal - origin):Length2D() <= reach then
			self.fights[index] = GameRules:GetGameTime()
			self.foes[index] = nil
		end
		self:SetAcquisition(unit, true)
		return false
	end

	self:StartTick()
	self.steered[index] = true
	self:SetAcquisition(unit, false)

	local walk = self.squeezed[index]
	if walk and walk.aside and GameRules:GetGameTime() < walk.stop then return true end

	-- somebody to fight right here: do not run past
	local enemies = FindUnitsInRadius(unit:GetTeamNumber(), origin, nil, math.max(reach, 220),
		DOTA_UNIT_TARGET_TEAM_ENEMY, DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC,
		DOTA_UNIT_TARGET_FLAG_NO_INVIS + DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES, FIND_CLOSEST, false)
	local over -- within reach, but only over the barrels
	for _, enemy in pairs(enemies) do
		if not enemy.destructable and not enemy:IsInvulnerable() and not enemy:IsAttackImmune() then
			local e = enemy:GetAbsOrigin()
			local near = (e - origin):Length2D() <= self:GetReach(unit, enemy)
			if self:Sees(x, y, e) then
				if near then
					self:Fight(unit, enemy, target)
					return true
				elseif enemy ~= target then
					self:Order(unit, DOTA_UNIT_ORDER_ATTACK_MOVE, e.x, e.y, false)
					return true
				end
			elseif near then
				over = over or enemy
			end
		end
	end

	local fill = self:GetFill(target)
	local points = not direct and self:GetWaypoints(fill, x, y)

	-- there is no way to the hero at all
	if over and not direct and not points then
		self:Fight(unit, over, target)
		return true
	end

	if direct or points then
		led.target = target
		led.time = GameRules:GetGameTime()
		led.direct = direct
		self.led[index] = led

		local entry = self.entries[index]
		local squeeze = self.squeezed[index]
		if entry and not (squeeze and led.time < squeeze.stop) and self:IsField(x, y) then
			local blocker = self:FindBlocker(entry, led)
			if blocker then
				-- it can not go on now anyway, so it hits over the barrels
				if over then
					self.led[index] = nil
					self:Fight(unit, over, target)
				else
					self:Wait(unit, led, blocker)
				end
				return true
			end
		end
		led.wait = nil

		if direct then
			self:Order(unit, DOTA_UNIT_ORDER_ATTACK_MOVE, goal.x, goal.y, false)
			return true
		end

		for i, point in ipairs(points) do
			self:Order(unit, DOTA_UNIT_ORDER_MOVE_TO_POSITION, point.x, point.y, i > 1)
		end
		if fill.distance[points[#points].key] == 0 then
			self:Order(unit, DOTA_UNIT_ORDER_ATTACK_MOVE, goal.x, goal.y, true)
		end
		return true
	end

	local barrel = self:FindBarrelToBreak(fill, target, x, y)
	if barrel and IsValidEntity(barrel.unit) and barrel.unit:IsAlive() then
		if (barrel.x - x) ^ 2 + (barrel.y - y) ^ 2 <= BREAK_RANGE ^ 2 then
			unit:StartGesture(ACT_DOTA_ATTACK)
			barrel.unit:Kill(nil, unit)
		else
			self:Order(unit, DOTA_UNIT_ORDER_MOVE_TO_POSITION, barrel.x, barrel.y, false)
		end
		return true
	end

	self:SetAcquisition(unit, true)
	return false
end
