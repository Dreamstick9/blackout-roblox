--!nonstrict
-- The end of the night. It is at the door of the bay before the lamps go. Then it
-- is inside, and puts its ear to each of them in turn, the loudest first. Anybody
-- who breathes only when it does is somebody it has not found.
local Rules = require(script.Parent.HunterRules)
local Lift = {}
local UP = Vector3.yAxis
-- As close as it can stand without its skin finding a chest going up and down,
-- and as near as it will pass anybody on the way.
local EAR, SPARE, TIGHT = 4.14, 3.96, 3.3
-- After one death in the lift, and after two, he listens from this much further off, and
-- stays with each of them for half as long.
local KINDER = {6, 7.5}
local function reach(ctx)
	local mercy = ctx.night and ctx.night.act == 6 and tonumber(ctx.night.kept and ctx.night.kept.LiftDeaths) or 0
	local ear = if mercy > 0 then KINDER[math.min(mercy,#KINDER)] else EAR
	return ear, if mercy > 0 then .5 else 1
end
local CELL = 1
local ENOUGH = 700

local function hears(p)
	return p and p.connected and p.life == "Up" and not p.hide and p.root and p.root.Parent
end

-- When the lamps go, as well as it can be known.
function Lift.darkAt(ctx)
	local shift, after = ctx.shift, ctx.rules and ctx.rules.FinaleDark or 8
	if shift.started then return shift.started + after end
	local pending = ctx.grid.pending
	return (if pending and pending.room == "L09" then pending.at else ctx.now + 3) + after
end

-- Fast enough to be on the threshold in time, and no faster.
function Lift.pace(self, post)
	local left = Lift.darkAt(self.ctx) - self.ctx.now - .6
	local straight = (post.point-self.position).Magnitude
	local far = straight*math.max(1,math.min(3,(post.length or straight)/math.max(1,post.straight or straight)))
	return math.clamp(far/math.max(.4,left),Rules.Investigate,Rules.Rush)
end

local function centre(ctx)
	local marks = ctx.world:FindFirstChild("Markers")
	local car = ctx.car or (marks and marks:FindFirstChild("Car"))
	local sill = marks and marks:FindFirstChild("CarSill")
	if not car or not sill then return nil end
	local middle, front = car.CFrame.Position, sill.CFrame.Position
	local floor = middle.Y - car.Size.Y*.5
	return Vector3.new(middle.X,floor+Rules.Height,middle.Z), Vector3.new(front.X,floor+Rules.Height,front.Z),
		Rules.direction(front-middle,Vector3.zAxis)
end

-- The people in the bay, loudest of the last half minute first. The order is
-- settled when it comes in and does not depend on who is nearest.
local function order(self)
	local list = {}
	for slot = 1, 4 do
		local p = self.ctx.crew[slot]
		if hears(p) and self.ctx.roomAt(p.root.Position) == "L09" then
			table.insert(list,{p=p, loud=self.senses:loudness(slot), slot=slot})
		end
	end
	table.sort(list,function(a,b)
		if a.loud == b.loud then return a.slot < b.slot end
		return a.loud > b.loud
	end)
	return list
end

-- The bay does not change while the lamps are out, so each square of it is only
-- ever measured once.
local function open(self, task, i, j)
	local key = i*4096+j
	local known = task.floor[key]
	if known == nil then
		local at = self.physics:support(task.base + Vector3.new(i*CELL,.3,j*CELL))
		known = at and math.abs(at.Y-task.base.Y) < 1.2 and self.physics:fitted(at) and at or false
		task.floor[key] = known
	end
	return known
end

local function near(at, people, except)
	local best = math.huge
	for _, q in people do
		if q ~= except then best = math.min(best,Rules.flat(q.root.Position-at).Magnitude) end
	end
	return best
end

-- Through a dark lift full of people without brushing against any of them. Goes
-- to the nearest square with an ear's length of air between it and this one.
local function thread(self, task, p, spare, ear)
	local people = {}
	for slot = 1, 4 do if hears(self.ctx.crew[slot]) then table.insert(people,self.ctx.crew[slot]) end end
	local from, goal = self.position - task.base, p.root.Position
	local i0, j0 = math.round(from.X/CELL), math.round(from.Z/CELL)
	local function gap(i, j) return Rules.flat(task.base + Vector3.new(i*CELL,0,j*CELL) - goal).Magnitude end
	local start = {i=i0, j=j0, g=0, at=self.position}
	local heap, best = {start}, {[i0*4096+j0]=start}
	local closest, fallback, count = nil, nil, 0
	while #heap > 0 and count < ENOUGH do
		count += 1
		local pick, score = 1, math.huge
		for k, n in heap do
			local f = n.g + math.abs(gap(n.i,n.j)-ear)
			if f < score then pick,score = k,f end
		end
		local n = heap[pick]
		heap[pick] = heap[#heap]
		heap[#heap] = nil
		if n.done then continue end
		n.done = true
		local d = gap(n.i,n.j)
		-- Leave room for the last fraction of a step. At a tie it can
		-- seem to listen to the same passenger twice. Keep a fallback
		-- for two players standing on top of each other.
		n.gap = d
		if d >= spare then
			if not fallback or math.abs(d-ear) < math.abs(fallback.gap-ear) then fallback = n end
			if d + .35 <= near(n.at,people,p) then
				if not closest or math.abs(d-ear) < math.abs(closest.gap-ear) then closest = n end
				if d <= ear + .16 then break end
			end
		end
		for di = -1, 1 do
			for dj = -1, 1 do
				if di == 0 and dj == 0 then continue end
				local i, j = n.i+di, n.j+dj
				local known = best[i*4096+j]
				local g = n.g + math.sqrt(di*di+dj*dj)
				if known and known.g <= g + 1e-6 then continue end
				local at = open(self,task,i,j)
				if not at or (di ~= 0 and dj ~= 0 and not (open(self,task,n.i+di,n.j) and open(self,task,n.i,n.j+dj))) then continue end
				-- It may back away from somebody it is already too near.
				local air = near(at,people)
				if air < spare and air < near(n.at,people) + .05 then continue end
				local row = {i=i, j=j, g=g, at=at, from=n}
				best[i*4096+j] = row
				table.insert(heap,row)
			end
		end
	end
	closest = closest or fallback
	if not closest or closest == start then return {}, closest and closest.gap or math.huge end
	local route, n = {}, closest
	while n and n.from do table.insert(route,1,n.at) n = n.from end
	return route, closest.gap
end

-- One step along it. Its own legs, because the graph has never been in here.
local function along(self, task, speed, dt)
	local route = task.route
	while route[1] and Rules.flat(route[1]-self.position).Magnitude < .3 do table.remove(route,1) end
	local to = route[1]
	if not to then return true end
	if self:planted() then return false end
	local delta = to-self.position
	local axis = Rules.direction(delta,self.facing)
	self.facing = Rules.turn(self.facing,axis,math.rad(420)*dt)
	if self.facing:Dot(axis) < .1 then return false end
	local at = self.physics:step(self.position,self.position + delta.Unit*math.min(speed*dt,delta.Magnitude))
	if not at then
		task.stuck = (task.stuck or 0) + dt
		return task.stuck > .6
	end
	task.stuck = 0
	self.position = at
	self:tap(speed)
	return false
end

local function choose(self, task)
	while #task.list > 0 do
		local row = table.remove(task.list,1)
		if hears(row.p) and self.ctx.roomAt(row.p.root.Position) == "L09" then return row.p end
	end
	task.list, task.rounds = order(self), task.rounds + 1
	local row = #task.list > 0 and table.remove(task.list,1)
	return row and row.p or nil
end

function Lift.enter(self, dt, task)
	local now = self.ctx.now
	if not task.base then
		local middle, front, out = centre(self.ctx)
		if not middle then self.task = nil return end
		task.middle, task.base, task.floor = middle + UP*2, front, {}
		task.list, task.rounds = order(self), 0
		for _, off in {5,3,7,9,1} do
			local at = self.physics:support(front + out*off)
			if at and self.physics:fitted(at) then task.step = at break end
		end
		if not task.step then self.task = nil return end
		task.speed = math.clamp((task.step-self.position).Magnitude/2.4,7,16)
	end
	self.attend = task.middle
	if not task.inside then
		self:transition("Prowl","Into the bay")
		local result = self.motion:walk(self,task.step,task.speed,dt)
		-- Straight at whoever is first, from as soon as it is past the door.
		if result == "Arrived" or result == "Blocked" or (task.step-self.position).Magnitude < 8 then
			self.motion:cancel()
			task.inside = true
		end
		return
	end
	local shift = self.ctx.shift
	if shift and shift.bait then
		self.attend = shift.bait
		self:transition("Prowl","After the band")
		self.motion:walk(self,self.physics:support(shift.bait) or task.step,Rules.Rush,dt)
		return
	end
	if shift and shift.heavy then
		local band = self.ctx.cargo.records.Band
		local owner = band and band.owner
		if owner and hears(owner) and owner ~= task.person then
			task.person, task.route, task.untilAt = owner, nil, nil
		end
	end
	local p = task.person
	if p and not hears(p) then p, task.person = nil, nil end
	if not p then
		p = choose(self,task)
		if not p then
			self:transition("Listen","Nobody")
			self:face(task.middle,120,dt)
			return
		end
		task.person, task.route, task.untilAt = p, nil, nil
	end
	local ear = p.root.Position + UP*1.4
	self.attend = ear
	if not task.route or (p.root.Position-task.seen).Magnitude > 1.5 then
		task.seen, task.stuck = p.root.Position, 0
		local from = reach(self.ctx)
		local route, gap = thread(self,task,p,SPARE,from)
		if gap > from + .22 then
			local other, less = thread(self,task,p,TIGHT,from)
			if less < gap then route = other end
		end
		task.route, task.untilAt = route, nil
	end
	if not task.untilAt then
		self:transition("Prowl","Along them")
		if not along(self,task,if task.afoot then 10.5 else 12,dt) then return end
		-- It gets up to the first of them. After that it goes from one to the
		-- next on its feet.
		local _, long = reach(self.ctx)
		task.untilAt = if task.afoot then now + self.dice:between(2,3.2)*long else self:settled() + self.dice:between(0,1)*long
		task.afoot = true
		self:transition("Listen","Ear to "..p.slot)
		-- It keeps its own rule. A number for each of them, once, in the order that it comes
		-- to them, and Voice has the numbers.
		local told = task.told or {}
		task.told = told
		-- rounds is incremented only when choose refills the initial list.
		if task.rounds == 0 and not told[p.slot] then
			told[p.slot], task.count = true, (task.count or 0) + 1
			self.ctx.emit("Mimic",self.position,tostring(task.count))
		end
	end
	self:face(p.root.Position,160,dt)
	if now >= task.untilAt then task.person, task.route = nil, nil end
end

return Lift
