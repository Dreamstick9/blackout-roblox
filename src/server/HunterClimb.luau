--!nonstrict
-- It, in The Climb. For three minutes it does not listen for anybody. It knows
-- where they are, and what it does next is told to it: HunterService steps this in
-- place of its own head for as long as it is on. A catch is still the one catch
-- there is, through HunterCombat and Session:die. Every number is in ClimbRules.
--
-- It goes where it is told by its own legs: along the lanes of the stuck floor,
-- about on the roof, and by a leap that has a beginning and an end. The graph has
-- never been up here and is not asked. It is at one person at a time.
--
-- What it says to the client is on its marker, as everything else about it is:
--   GapL, GapR     studs of nothing either side of the middle of the gate
--   Arm, Due, Wind which arm is drawn back, 1 or -1, when it comes, and how long
--                  it was held there. Nought is neither
--   Pinch          when a leaf last went home on an arm of it
--   Blow           when it last brought both hands down on something
--   Step, Stepped  how far over the sill it has got, and since when
--   Way            "Gate" or "Hatch" while it has somebody through one, or ""
local Rules = require(script.Parent.HunterRules)
local Stature = require(script.Parent.Stature)
local Set = require(game:GetService("ReplicatedStorage").Blackout.ClimbRules)
local Climb = {}
Climb.__index = Climb
local V, C = Vector3.new, CFrame.new
local up, UPRIGHT = Vector3.yAxis, V(0,Rules.Height,0)
-- As far off as a pair of arms puts somebody, and as near as it stands to do it.
local CONTACT, BESIDE, TALLER = 4.2, 2.7, 1.4
-- A leap, studs a second, and how long one may go on for before it has them anyway.
local LEAP, SURE = 46, .7
-- The least gap that a head and two arms go through, and all of it does.
local ARM, BODY = 1, 2.4
-- The hole in the roof with a body's width round it.
local HOLE = Set.HatchHalf + 1.5
local STRIDE, POUND = 3.6, 3.1

local function world(p) return Set.Base*p end
local function inCar(p) return Set.Base:PointToObjectSpace(p) end
local function toward(v) return Set.Base:VectorToWorldSpace(v) end
-- A point of the car's frame, or one that is already where it is in the world.
local function place(p) return if Set.within(p) then p else world(p) end
local function hyp(v) return math.sqrt(v.X*v.X + v.Z*v.Z) end
local IN = V(0,0,1)

function Climb.new(ctx, climb)
	return setmetatable({ctx=ctx, climb=climb, gapL=3, gapR=3, step=0, open=false, shown={}, doorAt=-9}, Climb)
end

local function able(self, p)
	return p ~= nil and self.ctx.crew[p.slot] == p and p.connected and p.life == "Up" and not p.death
		and p.root ~= nil and p.root.Parent ~= nil
end

-- True while HunterService is taking its orders from here.
function Climb:live()
	local h = self.hunter
	return h ~= nil and h.script == self and h.position ~= nil
end

-- Has somebody, or is in the air on its way to them, or on the way back from it.
function Climb:busy()
	local h = self.hunter
	return self.prey ~= nil or self.returning == true or (h ~= nil and h.combat ~= nil and h.combat.strike ~= nil)
end

local function show(self, name, value)
	if self.shown[name] == value then return end
	self.shown[name] = value
	self.hunter.root:SetAttribute(name,value)
end
local function clock(self, at) return workspace:GetServerTimeNow() - (self.ctx.now-at) end

local function mode(self, name, reason)
	self.hunter:transition(name,reason)
end
-- What it is doing now, and goes back to when it has done with somebody.
local function begin(self, doing, name)
	self.doing, self.posture = doing, name
	self.legs, self.route = nil, nil
	mode(self,name,doing)
end

-- Out of everybody's way, a long way under them.
local function away(self)
	local h = self.hunter
	self.arm, self.fall, self.queued, self.returning = nil, nil, nil, nil
	begin(self,"Away","Dormant")
	h.position, h.facing, h.attend = world(Set.Marks.Below), toward(IN), nil
end

-- Or start again: for another try, from the beginning.
function Climb:start()
	local ctx = self.ctx
	local h = ctx.hunter
	if not h.physics then h:reset() end
	self.hunter = h
	h.beats:finish("Stopped")
	h.combat.strike, h.held, h.vigil, h.task, h.tow, h.departAfter = nil, nil, nil, nil, nil, nil
	h:arrive(world(Set.Marks.Below),toward(IN),"The Climb")
	h.script = self
	h.waypoint, h.laterRetreat, h.muffled = nil, false, false
	table.clear(self.shown)
	-- No room to look round in up here, and nothing that asks for one. The band
	-- came off its wrist to get them this far.
	show(self,"Stature",Stature.scale)
	show(self,"Folded",false) show(self,"Tight",false) show(self,"Ceiling",false) show(self,"Headroom",40)
	show(self,"Banded",false) show(self,"Way","")
	self.step, self.open, self.prey, self.course, self.told = 0, false, nil, nil, nil
	self.sentAt, self.trod, self.ranAt, self.want = 0, 0, nil, nil
	away(self)
	h:publish()
end

-- As reset() would have it: no body, no script, nothing remembered. Whoever is
-- already dead keeps the reason.
function Climb:stop()
	local h = self.hunter
	if not h or h.script ~= self then return end
	local why = {}
	for slot, p in self.ctx.crew do why[slot] = p.cause end
	h.script = nil
	self.prey, self.arm, self.legs, self.fall, self.queued, self.returning, self.doing = nil, nil, nil, nil, nil, nil, nil
	h:reset()
	for slot, p in self.ctx.crew do if p.death or p.life == "Grabbed" then p.cause = why[slot] end end
end

-- A clear way for as much of it as goes through a door sideways. Lamps and wards
-- belong to the building.
local function clear(self, from, to)
	return self.hunter.physics:corridor(from,to,"All",true,false,true)
end

local function turn(self, way, rate, dt)
	local h = self.hunter
	h.facing = Rules.turn(h.facing,Rules.direction(way,h.facing),math.rad(rate)*dt)
end

-- Where it stands to hold somebody, on their floor and on its own side of them. In
-- a corner that is wherever there is room.
local function beside(self, p, from)
	local at = p.root.Position - up*TALLER
	local out = Rules.direction(from-at,-Rules.direction(p.root.CFrame.LookVector,toward(IN)))
	local car = Set.inside(p.root.Position)
	for _, angle in {0,30,-30,60,-60,90,-90,135,-135,180} do
		local to = at + CFrame.Angles(0,math.rad(angle),0):VectorToWorldSpace(out)*BESIDE
		if car then
			local q = inCar(to)
			if math.abs(q.X) > Set.Half-1.6 or q.Z < 1.2 or q.Z > Set.Deep-1.6 then continue end
		end
		if clear(self,at,to) then return to end
	end
	return at + out*1.7
end

-- The middle of what there is between the leaves.
local function gap(self) return (self.gapR-self.gapL)*.5 end

local function take(self, p, cause, way)
	local h = self.hunter
	self.prey, self.arm, self.legs = nil, nil, nil
	show(self,"Arm",0)
	show(self,"Way",way or "")
	h.facing = Rules.direction(p.root.Position-h.position,h.facing)
	h.combat:seize(p,cause)
	-- What is left is under the hole it was taken to, not where the arm found them.
	if (way == "Gate" or way == "Hatch") and p.fatalPose then
		local at = if way == "Gate" then V(gap(self),3.08,2) else Set.Hatch*V(1,0,1)+V(2.3,3.08,0)
		p.fatalPose = C(world(at))*p.fatalPose.Rotation
	end
end

-- Just inside, in the middle of the gap there is by now.
local function within(self) return world(V(gap(self),Rules.Height,1.4)) end

-- It is told to. The warning has been given by whoever says so. false if it has
-- its hands full, or there is nobody there.
function Climb:seize(p, cause)
	if not self:live() or self:busy() or not able(self,p) then return false end
	local h, q, doing = self.hunter, inCar(p.root.Position), self.doing
	local aboard = q.Z > -.5 and Set.inside(p.root.Position,.6)
	-- The car has left them. Only show a catch if it can actually get there.
	if cause == "ClimbLeft" and doing ~= "Away" then
		local to = p.root.Position-up*TALLER
		if (p.root.Position-h.position).Magnitude > 22 or not clear(self,h.position,to) then return false end
	end
	self.arm, self.legs, self.fall, self.home, self.back = nil, nil, nil, nil, nil
	show(self,"Arm",0)
	local door = false
	if doing == "Door" and aboard then
		if cause ~= "ClimbThrough" and hyp(q-V(gap(self),0,0)) <= Set.ArmNear+2.4 then
			h.position = world(Set.Marks.Door)
			take(self,p,cause,"Gate")
			return true
		end
		-- By the gap, and back out of it.
		door, self.back = true, "Door"
	elseif (doing == "Roof" or doing == "Hatch") and aboard then
		if hyp(q-Set.Hatch) <= Set.HatchReach+1 then
			h.position, h.facing = world(Set.Marks.ClimbHatch), toward(V(1,0,0))
			take(self,p,cause,"Hatch")
			return true
		end
		-- Too far along for an arm. Then all of it comes.
		h.position = world(V(0,Set.Tall-1,9))
		self.home = {{to=world(V(0,Rules.Height,9)), speed=26, name="Retreat"}, {to=world(Set.Marks.ClimbHatch), speed=40, name="Pounce"}}
	else
		local at = inCar(h.position)
		-- There is one way in from out there, for something that size.
		door = aboard and at.Z < -.5 and at.Y > -8
		if door and doing ~= "Away" then
			self.after = if doing == "Sill" then "Band" else "Them"
			if doing == "Sill" then self.step = 3 end
			show(self,"Step",3)
			self.doing, self.posture = "Inside", "ClimbSill"
		elseif (h.position-p.root.Position).Magnitude > 22 then
			-- Not across half the floor in a breath. It was behind them all the time.
			local from = p.root.Position - up*TALLER
			local back = Rules.direction(-p.root.CFrame.LookVector,toward(IN))
			h.position = if aboard then world(V(math.clamp(q.X,-3,3),Rules.Height,1.4))
				elseif clear(self,from,from+back*9) then from+back*9 else beside(self,p,from+back*9)
			door = false
			if doing == "Door" then self.back = "Away" end
		elseif doing == "Door" or doing == "Left" then self.back = "Away" end
	end
	self.prey = {p=p, root=p.root, cause=cause, since=self.ctx.now, door=door}
	mode(self,"Pounce",cause)
	return true
end

local function pounce(self, dt)
	local h, prey, now = self.hunter, self.prey, self.ctx.now
	local p = prey.p
	if not able(self,p) or p.root ~= prey.root then
		self.prey = nil
		return true
	end
	local via = prey.door and within(self) or nil
	local late = now-prey.since >= SURE
	local goal = if via and not late then via else p.root.Position-up*TALLER
	local delta = goal-h.position
	local left = if via and not late then delta.Magnitude else math.max(0,delta.Magnitude-BESIDE)
	local stride = math.min(left,LEAP*dt)
	if delta.Magnitude > .01 then
		h.position += delta.Unit*stride
		h.facing = Rules.direction(delta,h.facing)
	end
	if via and not late then
		if left-stride < .05 then prey.door = false end
	elseif late or left-stride < .05 then
		h.position = beside(self,p,h.position)
		take(self,p,prey.cause,"")
	end
	return false
end

-- Legs, one after another: {to, speed or time, name, fall}.
local function travel(self, dt)
	local h, now = self.hunter, self.ctx.now
	local leg = self.legs[1]
	if not leg then return true end
	if not leg.from then
		leg.from, leg.since = h.position, now-dt
		leg.time = leg.time or math.max(.05,(leg.to-leg.from).Magnitude/leg.speed)
		if leg.name then mode(self,leg.name,"Going") end
	end
	local u = math.clamp((now-leg.since)/leg.time,0,1)
	local at = leg.from:Lerp(leg.to,if leg.fall then u*u else u) + up*((leg.arc or 0)*4*u*(1-u))
	h.position = at
	turn(self,leg.face or leg.to-leg.from,if leg.face then 620 else 900,dt)
	if u >= 1 then table.remove(self.legs,1) end
	return self.legs[1] == nil
end

-- The gate ---------------------------------------------------------------------
-- How wide it is, for whenever that matters and it is somewhere else. In studs, as
-- ClimbRules.gap has them.
function Climb:gate(gapL, gapR)
	self.gapL, self.gapR, self.doorAt = math.abs(gapL), math.abs(gapR), self.ctx.now
end
-- It is at it. Every tick for as long as that is so. If the gate shuts with it in
-- there with them, then it is in there with them.
function Climb:door(gapL, gapR)
	if not self:live() then return end
	self:gate(gapL,gapR)
	if self.doing == "Door" or self.doing == "Inside" or self:busy() then return end
	-- If it got here by the lanes there is a floor under it, and that stays with it.
	self.landed = self.doing == "Hunt" or self.doing == "Shut" or self.doing == "Burst"
	if self.landed and self.gapL+self.gapR == 0 and (self.hunter.position-world(Set.Marks.Door)).Magnitude > CONTACT then
		-- The floor goes down with it, wherever on the floor it was.
		self.fall = 0
		begin(self,"Left","Release")
		return
	end
	begin(self,"Door","ClimbDoor")
	self.arm, self.fall, self.burstAt = nil, nil, nil
	local h = self.hunter
	h.position, h.facing = world(Set.Marks.Door), toward(IN)
end

local function gapTo(self, p)
	local q = inCar(p.root.Position)
	return math.sqrt((q.X-math.clamp(q.X,-self.gapL,self.gapR))^2 + q.Z*q.Z), q
end

-- One of them is drawn back where it can be seen, for this long. Then it comes. By
-- then they are out of its reach, or somebody has shut the gate on it, or it has them.
function Climb:reach(p, wind)
	if not self:live() or self.doing ~= "Door" or self.arm or self:busy() or not able(self,p) then return false end
	local now, _, q = self.ctx.now, gapTo(self,p)
	local side = if q.X < gap(self) then 1 else -1
	wind = wind or Set.ArmWind
	-- Leave the warning on its own clock. Give the last step away time
	-- to reach us before committing a grip, at most a fifth of a second.
	local ok, ping = pcall(function() return p.player:GetNetworkPing() end)
	local post = if ok and type(ping) == "number" then math.clamp(ping*.5 + Set.Slice,0,.2) else 0
	self.arm = {p=p, root=p.root, side=side, due=now+wind, catchAt=now+wind+post}
	show(self,"Wind",wind)
	show(self,"Due",clock(self,now+wind))
	show(self,"Arm",side)
	self.ctx.emit("ClimbArm",world(V(gap(self),6.5,.8)),tostring(p.slot))
	return true
end

-- A leaf has gone home, and this is what is left between the two of them. True if that was
-- on an arm that was on its way to somebody. It has the arm back, and it feels that.
function Climb:pinch(left)
	local arm = self.arm
	if not self:live() or self.doing ~= "Door" or self:busy() or not arm or arm.missed or left > Set.Pinch then return false end
	self.arm = nil
	show(self,"Arm",0)
	show(self,"Pinch",clock(self,self.ctx.now))
	self.ctx.emit("ClimbPinch",world(V(gap(self),5.6,.3)),tostring(arm.p.slot))
	return true
end

local acts = {}
function acts.Door(self, dt)
	local h, now, arm = self.hunter, self.ctx.now, self.arm
	if now-self.doorAt > .3 then
		-- The lift has gone up and left it, with the gate shut on both of them.
		self.arm, self.fall = nil, 0
		show(self,"Arm",0)
		self.doing, self.posture = "Left", "Release"
		mode(self,"Release","Left behind")
		return
	end
	h.position, h.facing = world(Set.Marks.Door), toward(IN)
	if not arm then
		local p = self:nearest(V())
		h.attend = p and p.root.Position or nil
		return
	end
	if able(self,arm.p) and arm.p.root == arm.root and not arm.missed then h.attend = arm.p.root.Position end
	if arm.missed then
		if now >= arm.missed+.55 then self.arm = nil show(self,"Arm",0) end
	elseif now + 1e-6 >= arm.due then
		if able(self,arm.p) and arm.p.root == arm.root and gapTo(self,arm.p) <= Set.ArmNear
			and self.gapL+self.gapR >= ARM and Set.inside(arm.p.root.Position,1) then
			if now + 1e-6 >= arm.catchAt then take(self,arm.p,"ClimbDoor","Gate") end
		else arm.missed = now end
	end
end

function acts.Left(self, dt)
	local h = self.hunter
	if self.ctx.now-h.since < .22 then return end
	-- Down the shaft, or only left standing there while they go up.
	self.fall = if self.landed then Set.Speed.Rise else self.fall+95*dt
	h.position -= up*self.fall*dt
	if inCar(h.position).Y < -34 then away(self) end
end

-- The roof ---------------------------------------------------------------------
-- Whoever is nearest to there of the ones who can still be had.
function Climb:nearest(at, outside)
	local best, range
	for slot = 1, 4 do
		local p = self.ctx.crew[slot]
		if not able(self,p) or outside and Set.inside(p.root.Position) then continue end
		local gap = hyp(inCar(p.root.Position)-at)
		if not range or gap < range then best, range = p, gap end
	end
	return best, range
end

local corners = {V(-HOLE-.4,0,9-HOLE-.4),V(HOLE+.4,0,9-HOLE-.4),V(HOLE+.4,0,9+HOLE+.4),V(-HOLE-.4,0,9+HOLE+.4)}
local HALF = V(HOLE*2,40,HOLE*2)
local function across(a, b) return Rules.crosses(C(0,0,9),HALF,V(a.X,0,a.Z),V(b.X,0,b.Z),-.01) end
local function over(a) return across(a,a) end
-- Round the hole, once there is one. Nothing that heavy goes over it.
local function round(self, from, to)
	if not self.open then return {to} end
	local out, a, b = {}, from, to
	local function closest(p, other)
		local best, range
		for _, k in corners do
			local d = hyp(k-p) + .2*hyp(k-other)
			if not range or d < range then best, range = k, d end
		end
		return V(best.X,to.Y,best.Z)
	end
	if over(a) then a = closest(a,b) table.insert(out,a) end
	local last = if over(b) then closest(b,a) else b
	if across(a,last) then
		local best, range
		for _, k in corners do
			if across(a,k) or across(k,last) then continue end
			local d = hyp(k-a)+hyp(k-last)
			if not range or d < range then best, range = {k}, d end
		end
		if not best then
			for i, k in corners do
				for _, j in {i%4+1,(i+2)%4+1} do
					local m = corners[j]
					if across(a,k) or across(k,m) or across(m,last) then continue end
					local d = hyp(k-a)+hyp(m-k)+hyp(last-m)
					if not range or d < range then best, range = {k,m}, d end
				end
			end
		end
		for _, k in best or {} do table.insert(out,V(k.X,to.Y,k.Z)) end
	end
	if last ~= b then table.insert(out,last) end
	table.insert(out,b)
	return out
end

local function tread(self)
	self.trod = self.ctx.now
	self.ctx.emit("ClimbStep",self.hunter.position-UPRIGHT,self.mark or "")
end

-- Over there, by name, as fast as something that size gets about on a roof. Say it
-- as often as you like. true when it is standing at it.
function Climb:roof(mark)
	if not self:live() or self:busy() then return false end
	local h, to = self.hunter, Set.Marks[mark]
	if not to then return false end
	if self.doing ~= "Roof" and self.doing ~= "Hatch" then
		-- All of it comes down on the roof at once, at the other end from there.
		begin(self,"Roof","ClimbRoof")
		self.fall, self.arm, self.mark, self.open = nil, nil, mark, false
		show(self,"Arm",0)
		h.position = world(V(if to.X > 0 then -5 else 5,to.Y,if to.Z > 9 then 4 else 14))
		h.attend = nil
		tread(self)
	end
	if self.mark ~= mark or not self.route and (h.position-world(to)).Magnitude > .05 then
		self.mark = mark
		if self.doing == "Hatch" then begin(self,"Roof","ClimbRoof") end
		local from = inCar(h.position)
		self.route = round(self,from,to)
		local length = 0
		for _, k in self.route do length, from = length+hyp(k-from), k end
		self.pace = math.clamp(length/.75,10,28)
	end
	return self.route == nil
end
function Climb:there(mark) return self.route == nil and self.mark == mark and (self.doing == "Roof" or self.doing == "Hatch") end

-- Both hands, and whatever it is standing over.
function Climb:strike(mark)
	if not self:live() or self:busy() then return false end
	if not self:there(mark) then
		if not Set.Marks[mark] then return false end
		self:roof(mark)
		self.route = nil
		self.hunter.position = world(Set.Marks[mark])
	end
	show(self,"Blow",clock(self,self.ctx.now))
	tread(self)
	self.hunter.nextPose = 0
	if mark == "ClimbHatch" then self:hatch(true) end
	return true
end

-- Torn open, with its head and an arm down through it. Shut, and it is a roof again.
function Climb:hatch(open)
	if not self:live() then return end
	self.open = open == true
	if self:busy() then return end
	if self.open then
		if self.doing ~= "Roof" and self.doing ~= "Hatch" then self:roof("ClimbHatch") end
		if self.mark ~= "ClimbHatch" then return end
		self.route = nil
		begin(self,"Hatch","ClimbHatch")
		self.hunter.position, self.hunter.facing = world(Set.Marks.ClimbHatch), toward(V(1,0,0))
	elseif self.doing == "Hatch" then
		begin(self,"Roof","ClimbRoof")
		tread(self)
	end
end

function acts.Roof(self, dt)
	local h, now = self.hunter, self.ctx.now
	local to = self.route and self.route[1]
	h.attend = nil
	if not to then
		-- Standing at it. It faces what it has come for.
		local grip = (Set.Grips :: any)[self.mark]
		local at = Set.Marks[self.mark]
		if grip and at then turn(self,toward((grip.at-at)*V(1,0,1)),500,dt) end
		if self.mark == "ClimbHatch" and self.open then self:hatch(true) end
		return
	end
	to = world(to)
	local delta = to-h.position
	local stride = math.min(delta.Magnitude,self.pace*dt)
	if stride > .001 then
		h.position += delta.Unit*stride
		turn(self,delta,620,dt)
		self.trek = (self.trek or 0)+stride
		if self.trek >= STRIDE and now-(self.trod or 0) >= .15 then
			self.trek = 0
			tread(self)
		end
	end
	if delta.Magnitude-stride < .02 then
		table.remove(self.route,1)
		if not self.route[1] then
			self.route = nil
			tread(self)
		end
	end
end
function acts.Hatch(self, dt)
	local p = self:nearest(Set.Hatch)
	self.hunter.position = world(Set.Marks.ClimbHatch)
	self.hunter.attend = p and p.root.Position+up*1.6 or nil
end

-- The stuck floor -------------------------------------------------------------
-- Out of the wall, or down on to the landing if somebody says where. It is there,
-- and it lets them know it, and it stays where it is for ChaseFrom.
function Climb:burst(at)
	if not self:live() or self:busy() then return false end
	local h = self.hunter
	begin(self,"Burst","Lock")
	self.arm, self.fall, self.course, self.told = nil, nil, nil, nil
	show(self,"Arm",0)
	self.gapL, self.gapR, self.burstAt = 3, 3, self.ctx.now
	h.position = place(at or Set.Burst)+UPRIGHT
	h.facing = toward(if inCar(h.position).Z < -30 then V(0,0,-1) else IN)
	local p = self:nearest(inCar(h.position),true) or self:nearest(inCar(h.position))
	h.attend = p and p.root.Position or nil
	return true
end

-- The two lanes as one line that joins up at both ends.
local lanes = {}
for _, p in Set.Out do table.insert(lanes,p) end
for i = 2, #Set.Back-2 do table.insert(lanes,Set.Back[i]) end
local function along(p, line, closed)
	local best, range, k, point
	for i = 1, if closed then #line else #line-1 do
		local a, b = line[i], line[i%#line+1]
		local ab = (b-a)*V(1,0,1)
		local t = math.clamp(((p-a)*V(1,0,1)):Dot(ab)/math.max(1e-6,ab:Dot(ab)),0,1)
		local on = a:Lerp(b,t)
		local d = hyp(p-on)
		if not range or d < range-1e-6 then best, range, k, point = i, d, t, on end
	end
	return best, range, k, point
end
-- From where it is to where the points it was given begin, the short way round.
local function join(from, to)
	local i, _, _, a = along(from,lanes,true)
	local j, _, _, b = along(to,lanes,true)
	if i == j then return {a,b} end
	local best, range
	for _, way in {1,-1} do
		local line, k, length = {a}, i, 0
		while k ~= j do
			table.insert(line,lanes[if way == 1 then k%#lanes+1 else k])
			k = (k+way-1)%#lanes+1
		end
		table.insert(line,b)
		for n = 2, #line do length += hyp(line[n]-line[n-1]) end
		if not range or length < range then best, range = line, length end
	end
	return best
end

local function plot(self, points)
	local here, line = inCar(self.hunter.position)*V(1,0,1), {}
	local given = {}
	for i, p in points do given[i] = inCar(place(p)) end
	-- On it already, or a way round to where it begins.
	local _, off = along(here,given,false)
	if not off or off > Set.Lane*.5 then line = join(here,given[1]) end
	for _, p in given do table.insert(line,p) end
	local clean = {line[1]}
	for i = 2, #line do if hyp(line[i]-clean[#clean]) > .1 then table.insert(clean,line[i]) end end
	local length, sums = 0, {0}
	for i = 2, #clean do
		length += hyp(clean[i]-clean[i-1])
		sums[i] = length
	end
	return {line=clean, sums=sums, length=length}
end
local function spot(course, s)
	local line, sums = course.line, course.sums
	if #line < 2 then return line[1] end
	for i = 2, #line do
		if s <= sums[i] or i == #line then
			return line[i-1]:Lerp(line[i],math.clamp((s-sums[i-1])/math.max(1e-6,sums[i]-sums[i-1]),0,1))
		end
	end
	return line[#line]
end
-- How far along that line somebody is, and how far off it. near: where to look
-- first, for a line that comes back past itself.
local function mark(course, p, near)
	local line, sums = course.line, course.sums
	local s, range
	for i = 1, #line-1 do
		local a, b = line[i], line[i+1]
		local ab = (b-a)*V(1,0,1)
		local t = math.clamp(((p-a)*V(1,0,1)):Dot(ab)/math.max(1e-6,ab:Dot(ab)),0,1)
		local d, at = hyp(p-a:Lerp(b,t)), sums[i]+t*(sums[i+1]-sums[i])
		if near and math.abs(at-near) > 14 then continue end
		if not range or d < range-1e-3 then s, range = at, d end
	end
	return s, range or 99
end

-- After whoever is nearest, along these. Points of the car's frame or the world's.
-- It keeps to them until it is close enough to go straight, and it does not go
-- through anything that is shut.
function Climb:hunt(points, speed, cause)
	if not self:live() then return false end
	self.speed, self.cause = speed or Set.Chase, cause or "ClimbChase"
	if points and points ~= self.told or not self.course then
		self.told = points or Set.Back
		self.course, self.blocked, self.waited = nil, 0, nil
	end
	if self:busy() or self.doing == "Hunt" or self.doing == "Shut" or self.doing == "Inside" then return true end
	if self.doing ~= "Burst" then self:burst(if self.doing == "Away" or self.doing == nil then nil else self.hunter.position-UPRIGHT) end
	self.doing = "Hunt"
	return true
end

function acts.Burst(self, dt)
	turn(self,(self.hunter.attend or self.hunter.position+self.hunter.facing)-self.hunter.position,90,dt)
end
-- Whoever is nearest to it by the way it would have to go.
local function quarry(self, at)
	local course = self.course
	local prey, range
	for slot = 1, 4 do
		local p = self.ctx.crew[slot]
		if not able(self,p) then continue end
		local q = inCar(p.root.Position)
		local s, off = mark(course,q)
		if not s or off > Set.Lane*.5+3 then continue end
		local d = math.max(math.abs(s-self.along),hyp(q-at))
		if not range or d < range then prey, range = {p=p,s=s,at=q}, d end
	end
	return prey
end
-- Room for all of it between the leaves, there.
local function admits(self, x)
	return self.gapL+self.gapR >= BODY and x > .9-self.gapL and x < self.gapR-.9
end
function acts.Hunt(self, dt)
	local h, now = self.hunter, self.ctx.now
	if self.burstAt and now-self.burstAt < Set.ChaseFrom then return acts.Burst(self,dt) end
	self.posture = "Chase"
	mode(self,"Chase","After them")
	if not self.course then
		self.course = plot(self,self.told)
		self.along = mark(self.course,inCar(h.position)) or 0
	end
	local course, at = self.course, inCar(h.position)
	if at.Z > 1 then
		-- In here with them. When it has the next one is not for its legs to say.
		self.after = "Them"
		show(self,"Step",3)
		begin(self,"Inside","ClimbSill")
		return
	end
	local prey = quarry(self,at)
	h.attend = prey and prey.p.root.Position or nil
	local near = prey and hyp(prey.at-at) or 99
	if near <= CONTACT and prey.at.Z < -.5 and math.abs(prey.at.Y-at.Y) < 4 and h.physics:solidClear(h.position,prey.p.root.Position) then
		h.position = beside(self,prey.p,h.position)
		take(self,prey.p,self.cause,"")
		return
	end
	local goal
	if near < 13 and prey.at.Z < -1.5 and clear(self,h.position,world(V(prey.at.X,Rules.Height,prey.at.Z))) then
		goal = V(prey.at.X,Rules.Height,prey.at.Z)
	else
		local want = if prey then prey.s else course.length
		goal = spot(course,math.clamp(self.along+(if want >= self.along-1 then 3.2 else -3.2),0,course.length))+UPRIGHT
		if goal.Z > -6 then goal = V(gap(self),goal.Y,goal.Z) end
	end
	local delta = (goal-at)*V(1,0,1)
	if delta.Magnitude > .02 then
		local function try(way)
			local d = way.Magnitude
			if d < .02 then return nil end
			local to = at + way*(math.min(d,self.speed*dt)/d)
			-- At the gate it stops, once, with both arms in it. That is the last there
			-- is by way of a warning. Then it comes in, if there is room to.
			if at.Z < -1.5 and to.Z > -2.4 and not (self.waited and admits(self,to.X)) then return nil end
			return if clear(self,h.position,world(to)) then world(to) else nil
		end
		local to = try(delta)
		-- It holds the middle if there is something at its shoulder.
		if not to and at.Z < -6 then to = try((spot(course,self.along)+UPRIGHT-at)*V(1,0,1)) end
		if to then
			h.position, self.blocked = to, 0
			turn(self,toward(delta),540,dt)
			if h.nextTap <= now then
				-- Every hand and foot of it is an event.
				h.nextTap = now + POUND/self.speed
				h:footfall()
			end
		else self.blocked += dt end
	end
	local s, off = mark(course,inCar(h.position),self.along)
	if s and off < Set.Lane then self.along = s end
	if self.blocked > .1 and at.Z < -1.5 and at.Z > -8 then
		self.waited = now
		begin(self,"Shut","ClimbDoor")
	end
end
-- At the gate from outside, whether it is shut or shutting.
function acts.Shut(self, dt)
	local h, now = self.hunter, self.ctx.now
	local delta = world(Set.Marks.Door)-h.position
	if delta.Magnitude > .01 then h.position += delta.Unit*math.min(delta.Magnitude,self.speed*dt) end
	turn(self,toward(IN),620,dt)
	local p = self:nearest(V())
	h.attend = p and p.root.Position or nil
	-- Somebody it went past, who is out here with it.
	local out, range = self:nearest(V(0,0,-6),true)
	if out and range < 9 and clear(self,h.position,out.root.Position-up*TALLER) or now-self.waited >= Set.ArmWind and admits(self,gap(self)) and p then
		self.doing, self.blocked = "Hunt", 0
	end
end

-- Over the sill ----------------------------------------------------------------
-- 1 its hands, 2 its head and shoulders, 3 all of it.
function Climb:clamber(k)
	if not self:live() or self:busy() then return false end
	local h = self.hunter
	if self.doing == "Inside" then self.after = "Band" return true end
	if self.doing == "Sill" and k <= self.step then return true end
	if self.doing ~= "Sill" then
		begin(self,"Sill","ClimbSill")
		self.arm, self.fall, self.want = nil, nil, nil
		show(self,"Arm",0)
		h.position, h.facing = world(Set.Marks.Sill), toward(IN)
	end
	self.step = k
	show(self,"Stepped",clock(self,self.ctx.now))
	show(self,"Step",k)
	h.nextPose = 0
	if k >= 3 then
		self.doing, self.after = "Inside", "Band"
		-- Up on its hands first. The edge of the floor is in the way of anything else.
		self.legs = {{to=world(Set.Marks.Sill*V(1,0,1)+V(0,Rules.Height+.15,.3)), time=.3, face=toward(IN)},
			{to=world(Set.Marks.Inside), time=.5, face=toward(IN)}}
	end
	return true
end
function acts.Sill(self, dt)
	local h = self.hunter
	h.position, h.facing = world(Set.Marks.Sill), toward(IN)
	local band = self.ctx.cargo and self.ctx.cargo.records and self.ctx.cargo.records.Band
	local p = if band and able(self,band.owner) then band.owner else self:nearest(V())
	h.attend = p and p.root.Position or nil
end

-- What it is in here for. A person, a place, or nil for the band wherever that is.
function Climb:mind(what) self.want = what end
local function wanted(self)
	if self.after == "Them" then
		local p = self:nearest(inCar(self.hunter.position))
		return if p then p.root.Position else world(Set.Zone), p ~= nil
	end
	local what = self.want
	if type(what) == "table" and what.root then
		if able(self,what) then return what.root.Position, true end
	elseif what then return place(what), false end
	local cargo = self.ctx.cargo
	local band = cargo and cargo.records and cargo.records.Band
	if band and able(self,band.owner) then return band.owner.root.Position, true end
	for _, p in self.ctx.crew do if able(self,p) and p.hand == "Band" then return p.root.Position, true end end
	return world(Set.Grips.ClimbReader.at), false
end
-- Low and slow, and always at whoever or whatever has the ticking. If it got in by the
-- lanes it is only at whoever is nearest.
function acts.Inside(self, dt)
	local h = self.hunter
	local goal, person = wanted(self)
	h.attend = goal
	local to, at = inCar(goal), inCar(h.position)
	to = V(math.clamp(to.X,2.2-Set.Half,Set.Half-2.2),Rules.Height,math.clamp(to.Z,1.8,Set.Deep-2.4))
	local delta = (to-at)*V(1,0,1)
	turn(self,goal-h.position,260,dt)
	local left = delta.Magnitude-(if person then 5 else 2.6)
	if left <= .05 then return end
	local step = at + delta.Unit*math.min(left,Rules.Prowl*dt)
	for _, p in self.ctx.crew do
		-- Round nobody and over nobody. It stops, and turns its head to them.
		if able(self,p) then
			local q = inCar(p.root.Position)
			if hyp(q-step) < 3.4 and hyp(q-step) < hyp(q-at) then return end
		end
	end
	h.position = world(step)
	h:tap(Rules.Prowl)
end

-- It has heard it go. Round, out, and down after it, head first.
function Climb:dive()
	if not self:live() then return false end
	if self:busy() then self.queued = "dive" return true end
	local h = self.hunter
	local at = inCar(h.position)
	begin(self,"Dive","ClimbDive")
	h.attend = world(Set.Marks.Below)
	local x = math.clamp(at.X,-2,2)
	local out = toward(-IN)
	self.legs = {
		{to=h.position, time=Set.Dive*.24, face=(world(V(x,0,-1))-h.position)*V(1,0,1)},
		{to=world(V(x,Rules.Height+.3,.4)), time=Set.Dive*.30, arc=.5},
		{to=world(V(x,Rules.Height-1,-2.4)), time=Set.Dive*.12, face=out},
		{to=world(V(x,Set.Marks.Below.Y,Set.Marks.Below.Z)), time=1.35, fall=true, face=out},
	}
	return true
end

-- -----------------------------------------------------------------------------
-- It has let go of what is left. Back to what it was at, by the way it came.
local function resume(self)
	local h = self.hunter
	show(self,"Way","")
	self.doorAt = self.ctx.now
	if self.doing == "Hatch" and not self.open then self.doing, self.posture = "Roof", "ClimbRoof" end
	if self.back == "Away" then self.back = nil away(self) return end
	if self.back == "Door" then
		self.back = nil
		self.home = {{to=within(self), speed=30, name="Retreat"}, {to=world(Set.Marks.Door), speed=30, name="Retreat"}}
	end
	if self.home then self.legs, self.home, self.returning = self.home, nil, true
	else mode(self,self.posture or "Dormant","Goes on") end
	if self.queued == "dive" then self.queued = nil self:dive() end
	h.nextPose = 0
end

-- The leaves are the climb's, and it knows how far they are open.
local function measure(self)
	local leaves = self.climb and self.climb.leaves
	local l, r = leaves and leaves.ClimbLeafL, leaves and leaves.ClimbLeafR
	if not l or not r then return end
	local a, b = Set.gap(l.at,r.at)
	self.gapL, self.gapR = math.abs(a), math.abs(b)
end
local function publish(self)
	local now = self.ctx.now
	if now >= (self.sentAt or 0) then
		self.sentAt = now+.1
		show(self,"GapL",math.floor(self.gapL*20+.5)*.05)
		show(self,"GapR",math.floor(self.gapR*20+.5)*.05)
	end
	self.hunter:publish()
end

-- HunterService calls this and so may Climb. It is one step whoever asks.
function Climb:tick(dt)
	local ctx, h = self.ctx, self.hunter
	if ctx.phase ~= "Active" or not self:live() or self.ranAt == ctx.now then return end
	self.ranAt = ctx.now
	dt = math.clamp(dt or 0,0,.1)
	measure(self)
	local combat = h.combat
	if combat.strike then
		combat:update()
		-- That may have been the last of them, and the end of all this.
		if not self:live() then return end
		if not combat.strike then resume(self) end
	elseif self.prey then
		if pounce(self,dt) then resume(self) end
	elseif self.legs then
		if travel(self,dt) and self:live() then
			self.legs, self.returning = nil, nil
			if self.doing == "Dive" then away(self) else mode(self,self.posture or "Dormant","There") end
		end
	else
		local act = acts[self.doing]
		if act then act(self,dt) end
	end
	if self:live() then publish(self) end
end

return Climb
