--!nonstrict
-- What an act may ask of it. A beat is a stretch of behaviour it was going to
-- have anyway, at a time and a place that suit the act. It never knows where
-- anybody is for the asking, and the moment it truly hears somebody the beat is
-- over and it is only hunting. All of this is on ctx.beats and ctx.hunter.beats:
--
--   visit(spec)            comes, stands, listens, goes. Returns the beat, or nil
--                          and why when it already has somebody. spec has
--     to       the thing it came for. Noise from within twelve studs of this
--              brings it on and does not end the beat until it is standing there
--     stand    where to stop: a floor point or "Door". The door if left out
--     near     instead of stand, how many studs short of `to` to stop
--     listen   seconds, or {from,to}. 5
--     within   seconds, or {from,to}, for the walk there. It keeps to a pace
--              somebody can hear coming
--     leave    "Go", "Stay", or "Fake" for fakeLeave(steps, wait) afterwards
--     steps wait   for that
--     done     function(result), once, for this and for every beat below
--   fakeLeave(steps, wait, spec)  that many ticks of the band going away, about
--                          eighteen studs. Then it stands there without a sound.
--                          The work starting again brings it back at a run
--   summon(point, seconds) ends any rest, recess or absence, lets it in, and
--                          sends it. A clock rung by hand does this by itself
--   shadow(p)              behind somebody, thirty to forty-five studs back. Its
--                          last footfall lands just after theirs. Only a sprint
--                          or a gasp ends it
--   grope(path, pauses, spec)  deaf, round the floor points in path, a hand on
--                          whatever stands in the middle. Only skin finds anybody.
--                          spec.loud() false for three seconds gives it its ears
--                          back, and so does spec.seconds running out
--   ahead(point)           there before them by the ducts, and waiting
--   hold(mode, point, facing, spec)  Caged, Sleep or Rouse. It stays where it is
--                          put, lamps or no lamps. spec may have heard(kind,
--                          strength, point, p), touched(p) and warmed(p), for a
--                          torch kept on its face
--   free(point)            up and hunting, from there or from where it is
--   seize(p, cause)        its hand is already on them
--   hush(seconds)          stops its breath. Nobody is covered until it starts
--   gone(seconds)          not in the building at all
--   ignore(point, radius)  work it is not to come for unasked. nil forgets it
--   closest(p, act)        {position, facing, distance, at}, the floor it stood on
--                          the nearest it ever was to them. The act before this
--                          one until there is something to say about this one
--   stop()                 ends a beat where it stands
--   active()               what it is doing and which part of it, or nil
--
-- results: Left, Heard, Working, Lured, Quiet, Lost, Blocked, Replaced, Rest,
-- Lift, Held, Gone, Stopped.
local Rules = require(script.Parent.HunterRules)
local Beats = {}
Beats.__index = Beats

local UP = Vector3.yAxis
local MINE = 12
local GONE_FROM, GONE_TO = 20, 30
-- Four ticks of the band at an unhurried walk come to about eighteen studs.
local TICK, WALKED = 1.04, 18
-- Coming at it, somebody covers ten studs before it is down on its hands.
local CLOSEST, GIVE, AWAY = 30, 31, 42
local FACE = math.cos(math.rad(14))
-- Which thing in the building each piece of the night is done at. The first of
-- these that exists is where it goes to wait.
local works = {
	seat1={"SeatTriangle"}, seat2={"SeatSquare"}, third1={"Crank"}, third2={"Crank"}, third3={"Crank"},
	digits={"Radio"}, code={"Reagent"}, glass={"Rack"}, rack={"RackPump","Rack"},
	caged={"Winch"}, vane={"Return"}, fan={"Fan"},
}

local function draw(self, range)
	return if type(range) == "table" then self.actor.dice:between(range[1],range[2]) else range
end

function Beats.new(actor)
	return setmetatable({actor=actor, ctx=actor.ctx, near={}, acts=0}, Beats)
end

function Beats:reset()
	self.row, self.over, self.quiet, self.call, self.rang = nil, nil, nil, nil, nil
	self.mood, self.wordAt, self.restUntil = nil, nil, 0
	self.act, self.near, self.nextLook, self.followAfter = nil, {}, 0, 0
	self.crossNext = false
end

-- One at a time ------------------------------------------------------------------
function Beats:finish(result)
	local row = self.row
	if not row then return end
	self.row = nil
	local a = self.actor
	if a.senses then a.senses.deaf, a.senses.only = nil, nil end
	row.ended = result
	-- Whatever it was resting from, somebody is here now.
	if (result == "Heard" or result == "Working" or result == "Lured") and a.director then a.director:rouse() end
	if row.kind == "Ahead" and row.stage == "Lurk" then
		-- It has made its point. A crew that stays loud can earn another.
		local night = self.ctx.night
		if night and night.heat then night:heat(math.min(0,Rules.Cooled - night:heat())) end
		self.nextLook = self.ctx.now + 5
	end
	self.ctx.trace("Beat",row.kind.." / "..result)
	if row.done then
		local ok, why = pcall(row.done,result)
		if not ok then self.ctx.trace("BeatFault",tostring(why)) end
	end
end
function Beats:stop() self:finish("Stopped") end

function Beats:active()
	local a, row = self.actor, self.row
	if a.held then return a.held.mode, a.held.mode end
	if row then return row.kind, row.stage end
	return nil
end

local function begin(self, row, spec)
	local a = self.actor
	if a.director and a.director.duct and not (row.kind=="Visit" and row.stand=="Door" and not a.position) then return nil,"Duct" end
	if a.director and a.director:away() then return nil, "Away" end
	if a.held then return nil, a.held.mode end
	if a:busy() then return nil, "Hunting" end
	if self.ctx.finaleDark or (a.director and a.director.charge) then return nil, "Lift" end
	self:finish("Replaced")
	row.done = spec and spec.done
	self.row = row
	if a.position then
		a:letGo()
		a.motion:cancel()
		a.senses.memory, a.senses.sound, a.following, a.task, a.waypoint = nil, nil, nil, nil, nil
		if a.mode == "Retreat" or a.mode == "Recess" then a:resume("Beat") end
	end
	self.ctx.trace("Beat",row.kind)
	return row
end

-- Not here at all. A beat is reason enough to come. One that is here and having
-- a rest does this first and goes back to it afterwards.
local function fetch(self, point, seconds, want)
	local a = self.actor
	if a.position then return true end
	if not self:summon(point,seconds,want) then self:finish("Blocked") return false end
	self.call.sent = true
	return true
end

-- The floor under a point somebody gave in the air or on it.
local function floorAt(physics, point)
	for _, drop in {0,-1.5,-3,1.6} do
		local at = physics:support(point + UP*drop)
		if at then return at end
	end
	return nil
end

-- Visits -------------------------------------------------------------------------
local function beside(self, to, near)
	local a = self.actor
	local physics, best, score = a.physics, nil, nil
	local level = floorAt(physics,to)
	for _, radius in {near,near+.8,near-.8,near+2} do
		for i = 0, 15 do
			local at = physics:support((level or to) + CFrame.Angles(0,i*math.pi/8,0):VectorToWorldSpace(Vector3.new(0,0,-radius)))
			if not at or (level and math.abs(at.Y-level.Y) > 1) or not physics:fitted(at) or physics:protected(at) then continue end
			if level and physics:fitted(level) and not physics:solidClear(at,level) then continue end
			local d = (at-a.position).Magnitude
			if not score or d < score then best,score = at,d end
		end
		if best then return best end
	end
	return nil
end

local function standing(self, row)
	local a, nav = self.actor, self.actor.nav
	local room = self.ctx.roomAt(row.to)
	if room ~= "" and a.physics.wards[room] then
		local post = nav:threshold(a.position,room,nil,row.to)
		return post and post.point, post and post.length
	end
	local at = if typeof(row.stand) == "Vector3" then floorAt(a.physics,row.stand)
		elseif row.near then beside(self,row.to,row.near) else nil
	local length
	if not at and room ~= "" then
		local id
		at, length, id = nav:entrance(a.position,room,row.to)
		if at then at = nav:jamb(a.position,id,row.to + Vector3.yAxis*1.5) or at end
	end
	at = at or floorAt(a.physics,row.to)
	if not at then return nil end
	length = length or nav:distance(a.position,at,nil,false)
	return at, if length < math.huge then length else (at-a.position).Magnitude
end

function Beats:visit(spec)
	local a = self.actor
	if not a.nav or not spec or not spec.to then return nil, "Nowhere" end
	local row, why = begin(self,{kind="Visit", stage="Come", to=spec.to, stand=spec.stand, near=spec.near,
		listen=spec.listen or 5, within=spec.within, leave=spec.leave or "Go", steps=spec.steps, wait=spec.wait, tries=0},spec)
	if not row then return nil, why end
	-- A doorway scene can wait on the existing approach without a
	-- second summons that would cut short a rest or change its post.
	if a.director.duct and row.stand=="Door" then return row end
	if not fetch(self,spec.to,60) then return nil, "Not yet" end
	return row
end

local steps = {}

function steps.Visit(self, dt, row)
	local a, now = self.actor, self.ctx.now
	a.attend = row.to
	if row.stage == "Come" then
		if not row.post then
			local at, length = standing(self,row)
			if not at then self:finish("Blocked") return false end
			row.post = at
			local seconds = draw(self,row.within)
			row.speed = if seconds then math.clamp(length/seconds,Rules.Prowl,14) else Rules.Investigate
			row.giveUp = row.giveUp or now + length/row.speed*1.6 + 8
		end
		if not a:at(row.post) then a:transition("Investigate","Visit") end
		local result = a.motion:walk(a,row.post,row.speed,dt)
		if result == "Arrived" then
			local seconds = draw(self,row.listen)
			row.stage, row.at, row.untilAt = "Stand", now, now + seconds
			a:transition("Listen","Visit")
			a.brief = seconds < Rules.Stand
		elseif result == "Blocked" then
			row.tries, row.post = row.tries + 1, nil
			if row.tries >= 3 then self:finish("Blocked") return false end
		elseif now >= row.giveUp then self:finish("Blocked") return false end
		return true
	end
	a:face(row.to,120,dt)
	if not row.rim and row.workedAt and row.workedAt > row.at + .6 then
		-- Still at it, with it standing there. That is a hand on a handle.
		self:back(row,false)
		self:finish("Working")
		return false
	end
	if now < row.untilAt then return true end
	if row.leave == "Stay" then row.stage = "Wait" return true end
	if row.leave == "Fake" then
		self:pretend(row,row.steps,row.wait)
		return true
	end
	a:leave("Visit over",row.to)
	self:finish("Left")
	return false
end

-- The work it came for has started again. It knows the way.
function Beats:back(row, rush)
	local a, sound = self.actor, row.sound
	if not sound then return end
	a.motion:cancel()
	sound.rush, sound.room, sound.at = rush, nil, self.ctx.now
	a.senses.sound = nil
	a.senses:offer(sound)
end

-- Walking away is something else it can do with its feet.
function Beats:pretend(row, count, wait)
	local a = self.actor
	row.kind, row.stage = "Fake", "Go"
	row.count, row.wait = count or 4, wait or {12,20}
	row.from, row.ticks, row.post, row.workedAt = a.position, a.ticks, nil, nil
	row.pace, row.giveUp = math.clamp(WALKED/(row.count*TICK),3.5,9), self.ctx.now + row.count*TICK + 9
	a.motion:cancel()
end

function Beats:fakeLeave(count, wait, spec)
	local a = self.actor
	if not a.position then return nil, "Not here" end
	local to = spec and spec.to or self.row and self.row.to or a.attend or a.position
	local row, why = begin(self,{kind="Fake", to=to},spec)
	if row then self:pretend(row,count,wait) end
	return row, why
end

function steps.Fake(self, dt, row)
	local a, now = self.actor, self.ctx.now
	if row.workedAt then
		self:back(row,true)
		self:finish("Working")
		return false
	end
	if row.stage == "Go" then
		if not row.post then
			local post = a.nav:post(a.position,"Away",row.used,row.to)
			if not post then self:finish("Blocked") return false end
			row.used = row.used or {}
			row.used[post.id], row.post = true, post.point
		end
		a:transition("Prowl","Going, going")
		-- Counted in ticks, not in studs. That is what they are counting.
		local gone = a.ticks - row.ticks >= row.count
		a.muffled = gone
		local result = a.motion:walk(a,row.post,row.pace,dt)
		if result == "Arrived" or result == "Blocked" then row.post = nil end
		if gone and (a.position-row.from).Magnitude >= 12 or now >= row.giveUp then
			row.stage, row.untilAt = "Wait", now + draw(self,row.wait)
			a.motion:cancel()
			a:transition("Lurk","Not gone")
		end
		return true
	end
	a.attend = row.to
	a:face(row.to,140,dt)
	if now < row.untilAt then return true end
	a:leave("Really gone",row.to)
	self:finish("Left")
	return false
end

-- Behind them ---------------------------------------------------------------------
function Beats:shadow(p)
	local a = self.actor
	if not p or not p.root or not p.root.Parent or p.life ~= "Up" then return nil, "Nobody" end
	local row, why = begin(self,{kind="Shadow", stage="Follow", person=p, root=p.root, gap=a.dice:between(33,40),
		seen=p.root.Position, movingAt=self.ctx.now})
	if not row then return nil, why end
	if a.senses then
		-- Far enough back that it has to strain for either of them.
		a.senses.only = function(kind, range)
			return if kind == "Gasp" then 24 elseif kind == "Step" and range > 40 then 8 else nil
		end
	end
	if not fetch(self,p.root.Position,30,60) then return nil, "Not yet" end
	return row
end

-- Their own way, from where it is to where they are. After that, wherever they go.
local function trail(self, row)
	local a = self.actor
	local feet = a.physics:support(row.root.Position - UP*1.4)
	local points = feet and a.nav:path(a.position,feet,"All")
	if not points then return false end
	row.crumbs, row.next, row.length = {}, 1, 0
	local last = a.position
	for _, point in points do
		row.length += (point-last).Magnitude
		table.insert(row.crumbs,{point=point, length=row.length})
		last = point
	end
	return true
end

function steps.Shadow(self, dt, row)
	local a, p, now = self.actor, row.person, self.ctx.now
	if not p.connected or p.life ~= "Up" or p.root ~= row.root or not row.root.Parent then self:finish("Lost") return false end
	-- Seen, or nearly. It comes down off its feet and goes like an animal.
	if row.back then a:transition("Prowl","Turned round") else a:transition("Shadow","Behind "..p.slot) end
	local at = row.root.Position
	a.attend = at
	local moved = Rules.flat(at-row.seen)
	local toward = moved.Magnitude > .06 and moved.Unit:Dot(Rules.direction(a.position-at,-moved.Unit)) > .5
	if moved.Magnitude > .06 then
		row.seen, row.movingAt, row.stopped, row.last = at, now, nil, nil
	elseif not row.stopped and now - row.movingAt > .15 then
		-- They have stopped. It hears that one step too late.
		row.stopped = true
		row.last = row.movingAt + a.dice:between(.42,.68)
	end
	if not row.crumbs and not trail(self,row) then self:finish("Blocked") return false end
	local crumbs = row.crumbs
	local feet = a.physics:support(at - UP*1.4)
	local tip = crumbs[#crumbs]
	if feet and (feet-tip.point).Magnitude >= 2.5 then
		row.length += (feet-tip.point).Magnitude
		table.insert(crumbs,{point=feet, length=row.length})
	end
	while row.next < #crumbs and (crumbs[row.next].point-a.position).Magnitude < 2.2 do row.next += 1 end
	local goal = crumbs[row.next]
	local apart = (at-a.position).Magnitude
	-- Round a bend or through a wall it is further off than it looks.
	if not row.back and (apart < 12 or (toward and apart < GIVE)) then row.back, row.post = true, nil end
	if row.back then
		-- They have turned round. There is nothing there.
		a.muffled, row.last = true, nil
		if apart > AWAY then row.back, row.crumbs = nil, nil a.motion:cancel() return true end
		if apart < 9 then self:finish("Lost") return false end
		if not row.post then
			local post = a.nav:flee(a.position,a.physics:support(at - UP*1.4) or at)
			if not post then self:finish("Lost") return false end
			row.post = post.point
		end
		local result = a.motion:walk(a,row.post,Rules.Scramble,dt)
		if result == "Arrived" or result == "Blocked" then row.post = nil end
		return true
	end
	-- Coming this way. It stands where it is and lets them think about it.
	if toward and apart < row.gap + 6 then
		row.crumbs = nil
		return true
	end
	local behind = row.length - goal.length + (goal.point-a.position).Magnitude
	if row.stopped then
		a.muffled = true
		if not row.last or now + 1e-6 < row.last then
			if row.last and behind > CLOSEST then a.motion:walk(a,goal.point,Rules.Prowl,dt) end
			return true
		end
		if row.last then
			row.last = nil
			a:footfall()
		end
		return true
	end
	-- Not one step more than they take, even before it is sure.
	a.muffled = now > row.movingAt
	local over = behind - row.gap
	if over <= .5 then return true end
	local speed = math.clamp((p.going or p.speed or 0) + over*1.2,4,Rules.Follow)
	if a.motion:walk(a,goal.point,speed,dt) == "Blocked" then row.crumbs = nil end
	return true
end

-- Round the engine ------------------------------------------------------------------
function Beats:grope(path, pauses, spec)
	local a = self.actor
	if not a.position then return nil, "Not here" end
	local points, centre = {}, Vector3.zero
	for _, point in path do
		centre += point/#path
		local at = floorAt(a.physics,point)
		if at then table.insert(points,at) end
	end
	if #points < 2 then return nil, "Nowhere" end
	local row, why = begin(self,{kind="Grope", stage="Feel", to=centre, points=points, pauses=pauses or {1,3},
		turn=if a.dice:roll() < .5 then 1 else -1, missed=0, loud=spec and spec.loud,
		untilAt=self.ctx.now + (spec and spec.seconds or 120)},spec)
	if not row then return nil, why end
	local best
	for i, point in points do
		local d = (point-a.position).Magnitude
		if not best or d < best then row.index, best = i, d end
	end
	a.senses:forget()
	a.senses.deaf = true
	return row
end

function steps.Grope(self, dt, row)
	local a, now = self.actor, self.ctx.now
	a:transition("Grope","By hand")
	a.attend = row.to
	if row.loud then
		if row.loud() then row.quietAt = nil else row.quietAt = row.quietAt or now end
	end
	if now >= row.untilAt or (row.quietAt and now - row.quietAt >= 3) then
		a:listen(a.dice:between(2.5,4),row.to)
		self:finish("Quiet")
		return false
	end
	-- A hand that has found somebody stays there until it is sure of them (Senses:feel).
	for slot, brush in a.brushes do
		local p = self.ctx.crew[slot]
		if p and p.root and p.root == brush.root and p.life == "Up" and now-brush.at < 1.65
			and Rules.flat(p.root.Position-a.position).Magnitude <= Rules.Stir then
			a:face(p.root.Position,90,dt)
			return true
		end
	end
	if row.restUntil then
		if now < row.restUntil then a:face(row.to,90,dt) return true end
		row.restUntil = nil
		-- Now and then it changes its mind about which way round to go.
		if a.dice:roll() < .2 then row.turn = -row.turn end
		row.index = (row.index - 1 + row.turn) % #row.points + 1
	end
	local result = a.motion:walk(a,row.points[row.index],5,dt)
	if result == "Arrived" then
		row.missed, row.restUntil = 0, now + draw(self,row.pauses)
	elseif result == "Blocked" then
		row.missed, row.restUntil = row.missed + 1, now
		if row.missed > #row.points then self:finish("Blocked") return false end
	end
	return true
end

-- Through the ducts -------------------------------------------------------------------
-- It leaves unseen and turns up unseen, and between the two it is only a noise
-- overhead. goal is where it wants to be. It comes down at the nearest place to
-- that which nobody is looking at.
local function landing(self, goal)
	local a = self.actor
	if a.position and a.director:observed(a.position) then return nil end
	for _, place in a.nav:hidden(goal,90) do
		local clear = true
		for _, p in self.ctx.crew do
			if p.connected and p.root and p.root.Parent and (p.root.Position-place.point).Magnitude < 14 then clear = false end
		end
		if clear and a.physics:fitted(place.point) and not a.director:observed(place.point) then return place end
	end
	return nil
end
function Beats:above(goal, after, within)
	local a, ctx = self.actor, self.ctx
	if a.director:away() then return false end
	if self.over then return true end
	local down = landing(self,goal)
	if not down then return false end
	local from = a.position
	if not from then
		-- Nobody saw where it was. It comes from the far end of the building.
		local far
		for _, post in a.nav.posts do
			local d = (post.point-down.point).Magnitude
			if not far or d > far then from, far = post.point, d end
		end
	end
	local points = a.nav:path(from,down.point,"All") or {down.point}
	local length, last, path = 0, from, {{point=from, length=0}}
	for _, point in points do
		length += (point-last).Magnitude
		table.insert(path,{point=point, length=length})
		last = point
	end
	if a.position then a:vanish("Overhead") end
	local seconds = math.clamp(length/Rules.Above,1.2,7)
	if within then seconds = math.min(seconds,math.max(1.5,within)) end
	self.over = {path=path, length=length, began=ctx.now, seconds=seconds,
		nextAt=ctx.now, beat=0, point=down.point, goal=goal, after=after}
	return true
end

function Beats:travel()
	local over, now = self.over, self.ctx.now
	if not over then return end
	local a = self.actor
	local along = math.clamp((now-over.began)/over.seconds,0,1)*over.length
	if now >= over.nextAt then
		over.nextAt = now + .55
		over.beat += 1
		local at = over.path[#over.path].point
		for i = 2, #over.path do
			local one, two = over.path[i-1], over.path[i]
			if along <= two.length then
				at = one.point:Lerp(two.point,(along-one.length)/math.max(.01,two.length-one.length))
				break
			end
		end
		self.ctx.emit("Overhead",at + UP*9,tostring(over.beat))
	end
	if now < over.began + over.seconds then return end
	self.over = nil
	-- Somebody has walked round the corner in the meantime. A little further on.
	if a.director:observed(over.point) or a.physics:protected(over.point) then
		-- Without another landing the arrival callback cannot start the ambush.
		-- A later wake elsewhere must not pick it up halfway through.
		if not self:above(over.goal,over.after) and self.row and self.row.kind == "Ahead" and self.row.stage == "Above" then
			self:finish("Blocked")
		end
		return
	end
	a:arrive(over.point,Rules.direction(over.goal-over.point,Vector3.zAxis),"Overhead")
	if over.after then over.after() end
end

-- Where the next piece of the night is done.
function Beats:work()
	local night, ctx = self.ctx.night, self.ctx
	if not night or not night.next then return nil end
	local name, room = (night.wanted or night.next)(night)
	if not name then return nil end
	-- The winch is too far from the bait to hear somebody stamping inside.
	if name == "caged" and night.cage and night.cage.sill then return night.cage.sill, name end
	for _, id in works[name] or {} do
		local h = ctx.handles and ctx.handles[id]
		if h then return h.CFrame.Position, name end
	end
	local box = room and ctx.rooms[room]
	return box and box.CFrame.Position - UP*(box.Size.Y*.5 - Rules.Height), name
end

function Beats:ahead(point)
	local a = self.actor
	if not a.position then return nil, "Not here" end
	local goal = floorAt(a.physics,point) or a.nav.hearing and a.nav.hearing:approach(a.physics,point,a.position) or point
	-- Find out first. It does not drop what it is doing for a place it cannot reach.
	if not landing(self,goal) then return nil, "Watched" end
	local row, why = begin(self,{kind="Ahead", stage="Above", to=point, goal=goal})
	if not row then return nil, why end
	local function there()
		if self.row ~= row then return end
		row.stage, row.quietAt = "Lurk", self.ctx.now
		row.cross, self.crossNext = self.crossNext, not self.crossNext
	end
	if (goal-a.position).Magnitude < 24 then there()
	elseif not self:above(goal,there) then self:finish("Blocked") return nil, "Watched" end
	return row
end

function steps.Ahead(self, dt, row)
	local a, now = self.actor, self.ctx.now
	-- On alternate arrivals walk right up to the work, listen and go.
	-- A powered room still stops the visit at its threshold.
	if row.cross then
		self:visit({to=row.to,near=5,listen={4,7}})
		return true
	end
	a.attend = row.to
	a:transition("Lurk","First")
	a:face(row.to,120,dt)
	if now >= (row.hissAt or 0) then
		self.ctx.emit("CrawlerHiss",a.position)
		row.hissAt = now + 9
	end
	if now - row.quietAt < Rules.Quiet then return true end
	a:leave("Nobody came",row.to)
	self:finish("Quiet")
	return false
end

-- Asked for --------------------------------------------------------------------------
local function beckon(self)
	local a, call = self.actor, self.call
	call.sent = true
	a.senses:offer({kind="Noise", point=call.point, strength=30, distance=call.length or 120, at=self.ctx.now,
		id="Decoy/0", emitter="Decoy/Clock", ear=a.position, loud=66, pulse=true})
end

function Beats:summon(point, seconds, want)
	local a, now = self.actor, self.ctx.now
	if a.held or not a.director or not a.director:summon(point,seconds or 30) then return false end
	a.director.summoned.want = want
	self.call = {point=point, untilAt=now + (seconds or 30)}
	if a.position and (a.mode == "Retreat" or a.mode == "Recess") then a:resume("Summoned") end
	return true
end

function Beats:ignore(point, radius)
	self.quiet = if point then {point=point, radius=radius or MINE} else nil
end

-- True for a noise that is not news. Senses asks before it thinks about one.
function Beats:takes(sound)
	if not sound.place then return false end
	local row = self.row
	if row and row.to and (row.kind == "Visit" or row.kind == "Fake") and (sound.point-row.to).Magnitude <= MINE then
		row.workedAt, row.sound = sound.at, sound
		return true
	end
	local quiet, memory = self.quiet, self.actor.senses.memory
	return quiet ~= nil and (sound.point-quiet.point).Magnitude <= quiet.radius
		and not (memory and memory.emitter == sound.emitter)
end

-- Put away ----------------------------------------------------------------------------
function Beats:hold(mode, point, facing, spec)
	assert(mode == "Caged" or mode == "Sleep" or mode == "Rouse","Cannot hold it "..tostring(mode))
	local a = self.actor
	if not a.nav or a.mode == "Grip" then return false end
	self:finish("Held")
	self.over, self.call = nil, nil
	if a.director then a.director.summoned = nil end
	return a:keep(mode,floorAt(a.physics,point) or point,facing,spec or {})
end

function Beats:free(point)
	local a = self.actor
	if not a.held then return false end
	a:loose(point and (floorAt(a.physics,point) or point))
	return true
end

function Beats:seize(p, cause)
	local a = self.actor
	if not a.position or a.combat.strike or not p or p.life ~= "Up" or not p.root or not p.root.Parent then return false end
	self:finish("Heard")
	a.held = nil
	a.facing = Rules.direction(p.root.Position-a.position,a.facing)
	a.combat:seize(p,cause or "Touched")
	return true
end

function Beats:hush(seconds)
	self.actor:hush(seconds)
end

function Beats:gone(seconds)
	if self.actor.mode == "Grip" then return end
	local a = self.actor
	if not a.director then return end
	self:finish("Gone")
	self.over, self.call = nil, nil
	a.director.summoned = nil
	a.director:gone(seconds or 0)
	if a.position then a:vanish("Gone") end
end

-- What it leaves on the floor ------------------------------------------------------------
function Beats:closest(p, act)
	local night = self.ctx.night
	act = act or (night and night.act or 1)
	local row = self.near[act] and self.near[act][p.slot]
	if not row and act > 1 then row = self.near[act-1] and self.near[act-1][p.slot] end
	return row and table.clone(row)
end

function Beats:record()
	local a, night = self.actor, self.ctx.night
	local act = night and night.act or 1
	local rows = self.near[act]
	if not rows then rows = {} self.near[act] = rows end
	for slot = 1, 4 do
		local p = self.ctx.crew[slot]
		if not p or not p.connected or not p.root or not p.root.Parent then continue end
		local d = (p.root.Position-a.position).Magnitude
		local best = rows[slot]
		if best and best.distance <= d then continue end
		rows[slot] = {position=a.position - UP*Rules.Height, facing=a.facing, distance=d, at=self.ctx.now}
	end
end

-- By itself ----------------------------------------------------------------------------------
-- An act is over. Two of them end with nobody there at all. The others get a
-- breath, except the last, which gets somebody behind them.
local function turned(self, was)
	local a = self.actor
	a.director.grabs = 0
	if a.held then return end
	if was == 2 or was == 3 then
		local seconds = a.dice:between(GONE_FROM,GONE_TO)
		a.director:rest(Rules.Finished)
		-- Every lamp in the building comes on as the engine catches, and whoever is alone has
		-- both hands on it and never saw him go.
		if a.position and (was == 3 or self.ctx.standing() > 1) and a.director:observed(a.position) then
			-- One of them had their hands full and did not see. The other one is looking at him.
			-- He goes, and nothing calls him back, and round the corner he is not there.
			self:finish("Gone")
			self.over, self.call = nil, nil
			a.director.summoned = nil
			a.director:gone(seconds)
			a:withdraw("Act over")
			a.dismissed = true
		else self:gone(seconds) end
	elseif was < 5 then a.director:rest(Rules.Finished) end
end

-- Somebody on their own with it is the one it goes after, not the nearest.
function Beats:lonely()
	local best, score
	for slot = 1, 4 do
		local p = self.ctx.crew[slot]
		if not p or not p.connected or not p.root or not p.root.Parent or p.life ~= "Up" then continue end
		local alone = math.huge
		for _, q in self.ctx.crew do
			if q ~= p and q.connected and q.life == "Up" and q.root and q.root.Parent then
				alone = math.min(alone,(q.root.Position-p.root.Position).Magnitude)
			end
		end
		if not score or alone > score then best,score = p,alone end
	end
	return best
end

-- The last of them is Dispatch, and it does not do him before Dispatch has found that out.
local WORDS = {"hello","back","duct","relief"}
-- Not while they are being told something that every night has in it. The one line that it
-- has of its own, for a door that it cannot come in by, is said in the third act, at the
-- Laboratory, and nothing that is stolen comes before it there. Where there was no room for
-- it, it is said at the first door after that.
local function stolen(self, night, now)
	local a = self.actor
	if not night or not night.facts or night.act < 3 or night.act == 3 and not night.facts.digits
		or not a.position or self.ctx.finaleDark or (a.mode ~= "Lurk" and a.mode ~= "Siege") then
		self.mood = nil
		return
	end
	if self.mood ~= a.mode then
		self.mood = a.mode
		self.wordAt = now + (if a.mode == "Lurk" then a.dice:between(3.5,7) else a.dice:between(5,11))
	end
	if now < self.wordAt or now < self.restUntil or night.talking and night:talking() then return end
	-- The pump or the shaking gate has the whole line, quiet and all.
	local rate = night.rate
	if rate and rate:holds("Open") then return end
	for _,p in self.ctx.crew do
		if not p.connected or not p.root or p.life ~= "Up" then continue end
		local gap = (p.root.Position-a.position).Magnitude
		if gap < 6 or gap > 58 or a.mode == "Lurk" and (p.speed or 0) >= 9 then continue end
		local kept = night.kept
		if a.mode == "Siege" and night.act == 3 and night.facts.glass and kept and kept.Open ~= "said" then break end
		if a.mode == "Siege" and night.act >= 4 and kept and kept.Open ~= "said" then
			if rate and not rate:may(self.ctx,p,"Open",{near=false,quiet=0,seconds=5.1,every=25,shared=true}) then continue end
			kept.Open = "said"
			self.ctx.emit("Mimic",a.position,"open")
			if self.ctx.checkpoint then self.ctx.checkpoint:mark(night:row()) end
		else
			self.word = (self.word or math.floor(a.dice:between(0,#WORDS))) % #WORDS + 1
			if WORDS[self.word] == "relief" and night.act < 5 then self.word = 1 end
			self.ctx.emit("Mimic",a.position,WORDS[self.word])
		end
		self.restUntil = now + a.dice:between(50,75)
		break
	end
end

function Beats:conduct()
	local a, ctx, now = self.actor, self.ctx, self.ctx.now
	local night, director = ctx.night, a.director
	stolen(self,night,now)
	if night and night.act ~= self.act and not a.combat.strike then
		local was = self.act
		self.act = night.act
		if was and was < night.act then turned(self,was) end
	end
	if a.held then return end
	local lift = director.charge ~= nil
	if lift and self.row then self:finish("Lift") end
	-- A clock is loud enough to be heard wherever it has got to.
	local bell = night and night.ringing and night:ringing()
	if bell and not self.rang and not lift and not a:busy() then
		self.rang = true
		if not (self.row and self.row.kind == "Visit") then
			self:finish("Lured")
			self:summon(bell,24)
		end
	elseif not bell then self.rang = nil end
	local call = self.call
	if call then
		if now >= call.untilAt or lift then self.call = nil
		elseif a.position and not call.sent and not self.row and not a:busy() and a.mode ~= "Retreat" and a.mode ~= "Recess" then
			beckon(self)
		end
	end
	if now < self.nextLook then return end
	self.nextLook = now + .5
	if self.over or self.row or a:busy() then return end
	if lift then
		-- The winch has started and it is nowhere. It will not be late.
		if not a.position and not ctx.finaleDark then
			local post = a:doorstep()
			if post and self:above(post.point,nil,3) then a.ducted = true end
		end
		return
	end
	if not night or self.call or director:resting() or now < director.goneUntil then return end
	if night.act >= 6 then
		if now >= self.followAfter and not a.vigil then
			self.followAfter = now + 6
			local p = self:lonely()
			if p and (not a.position or (p.root.Position-a.position).Magnitude > CLOSEST - 2) then self:shadow(p) end
		end
		return
	end
	if a.position and not a.vigil and night.heat and night:heat() >= Rules.Heat and not a.physics.global then
		local point = self:work()
		if point then self:ahead(point) end
	end
end

-- One thought of whatever it has been asked to do. False hands it back.
function Beats:drive(dt)
	local row = self.row
	if not row then return false end
	local senses = self.actor.senses
	local memory = senses.memory
	if memory then
		-- Somebody, or something thrown. That is always the better idea.
		self:finish(if memory.slot then "Heard" else "Lured")
		if row.kind == "Shadow" and memory.slot == row.person.slot and senses:eligible(row.person) then
			senses:fix(row.person,memory.cause or "Ran",9)
		end
		return false
	end
	return steps[row.kind](self,dt,row)
end

-- A torch held on its face. Nothing else minds the light.
function Beats:beam()
	local a, ctx = self.actor, self.ctx
	local head = a.position + UP*.6
	for slot = 1, 4 do
		local p = ctx.crew[slot]
		local cf = p and p.connected and p.life == "Up" and p.lamp and not p.hide and p.root and p.root.Parent and p.root.CFrame
		local left = ctx.rules and ctx.rules.cellLeft
		if not cf or (p.cell and left and left(p,ctx.now) <= 0) then continue end
		local eye = cf.Position + UP*(if p.crouch then .75 else 1.48)
		local flat = Rules.flat(head-eye)
		if flat.Magnitude > 24 or flat.Magnitude < .1 then continue end
		if Rules.direction(cf.LookVector,-flat.Unit):Dot(flat.Unit) >= FACE and a.physics:sight(eye,head) then return p end
	end
	return nil
end

return Beats
