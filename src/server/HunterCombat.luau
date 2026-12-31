--!nonstrict
-- A rush commits to one incarnation. It can turn, but every step of
-- chest and hand still has to clear the floor, cover and light.
local Rules = require(script.Parent.HunterRules)
local Combat = {}
Combat.__index = Combat
local up = Vector3.yAxis
-- Keep the nominal 150 ms value when dt has been rounded to a float32.
local maxFrame = Rules.Hitch + 1e-8

function Combat.new(actor)
	return setmetatable({actor=actor, ctx=actor.ctx, physics=actor.physics, serial=0,
		retryAt=0, resistUntil=0}, Combat)
end

local function alive(p)
	return p and p.connected and p.root and p.root.Parent and p.life == "Up"
end

-- At a desk edge a person can stand where the wider chest cannot fit.
-- Keep the body's entire path clear. Only the last reach uses the narrower
-- claw cast. Sight, solid cover, ground and ward checks still apply.
local armLength=2.73
local function lane(physics,from,to,narrow)
	if physics:corridor(from,to,nil,true,false,narrow) then return 1.65 end
	local length=Rules.flat(to-from).Magnitude
	if length<.01 then return nil end
	local chest=from:Lerp(to,math.max(0,1-armLength/length))
	if physics:corridor(from,chest,nil,true,false,narrow) and physics:corridor(chest,to,nil,true,true) then
		return armLength
	end
	return nil
end

-- The player's floor may not fit our shoulders. Find the nearest
-- reachable strike lane instead of asking the graph to stand inside it.
-- Limit the search to a short detour. Longer routes use ordinary navigation.
local offsets={}
for i=-1,1 do
	for j=-1,1 do
		if i~=0 or j~=0 then table.insert(offsets,Vector3.new(i,0,j)*1.5) end
	end
end

function Combat:opening(from,goal)
	local physics=self.physics
	local open={{at=from,cost=0,score=0}}
	local seen={[0]=true}
	local function keyOf(delta)
		return math.round(delta.X*2)*1024+math.round(delta.Z*2)
	end
	for _=1,200 do
		local best=1
		if #open==0 then break end
		for i,node in open do
			if node.score<open[best].score then best=i end
		end
		local node=table.remove(open,best)
		local at=node.at
		if node.prev and Rules.flat(at-goal).Magnitude<=Rules.Range and math.abs(at.Y-goal.Y)<=2.5
			and physics:solidClear(at,goal+up*1.4) and lane(physics,at,goal,true) then
			local route={}
			while node.prev do
				table.insert(route,1,node.at)
				node=node.prev
			end
			return route
		end
		for _,offset in offsets do
			local delta=at+offset-from
			local key=keyOf(delta)
			if seen[key] then continue end
			local step=physics:step(at,at+offset,nil,true,false,true)
			if not step and (offset.X==0 or offset.Z==0) then
				step=physics:corner(at,offset)
				if step then key=keyOf(step-from) end
			end
			if step and not seen[key] and physics:fitted(step,true) then
				seen[key]=true
				local cost=node.cost+(step-at).Magnitude
				table.insert(open,{at=step,prev=node,cost=cost,score=cost+3*(goal-step).Magnitude})
			end
		end
	end
	return nil
end

function Combat:commit()
	local a, now = self.actor,self.ctx.now
	-- Reassess after a stalled Heartbeat instead of backdating a new tell.
	if (self.ctx.frameDt or 0) > maxFrame then return false end
	local p = a.senses.current
	if not p or now < self.retryAt or not a.senses:eligible(p)
		or not a.director:canWarn(p.slot) or not a.senses:ready(p.slot) then return false end
	local pos = p.root.Position
	local delta = pos - a.position
	local gap = Rules.flat(delta).Magnitude
	-- Somebody who has gone quiet cannot be struck at, however near.
	if gap > Rules.Range or not a.senses:fresh(p,a.position) then return false end
	local forward = Rules.direction(delta,a.facing)
	if gap > 3 and a.facing:Dot(forward) < .5 then return false end
	local feet = pos - up * 1.4
	local narrow=not self.physics:fitted(a.position) or (a.senses.memory and a.senses.memory.cover~=nil)
	local reach = lane(self.physics,a.position,feet,narrow)
	local reason
	if math.abs(feet.Y - a.position.Y) > 2.5 or not self.physics:fitted(a.position,narrow)
		or not reach
		or not self.physics:solidClear(a.position,pos) then reason = "Lane blocked" end
	if reason then
		self.retryAt = now + .05
		self.ctx.trace("CrawlerRefused",reason)
		return false,reason
	end
	local night = self.ctx.night
	local visit = a.senses.memory and a.senses.memory.firstVisit
	if night and (night.act == 1 or visit) and night.kept and not night.kept.Warned then
		-- An arm's length is as near as he comes for it. Where something stands between them that he
		-- cannot get round, he does not stand there for ever either.
		local short = self.short
		if gap <= 6 then short = nil
		elseif not short or short.slot ~= p.slot or now - short.last > .3 then short = {slot=p.slot, at=now} end
		self.short = short
		if short then
			short.last = now
			if now - short.at < 1.2 then return false end
			self.short = nil
		end
		self:warn(p)
		return true
	end
	self.serial += 1
	self.strike = {
		player=p, root=p.root, slot=p.slot, origin=a.position, chestGap=reach, narrow=narrow,
		lockAt=now + Rules.Lock, launchAt=now + Rules.Tell, axis=forward,
		lastAt=now, lastPos=pos,
	}
	a.director:warn(p.slot)
	a.motion:cancel()
	a.facing = forward
	a:transition("Plant","Heard")
	return true
end

-- Once in a night, in the first act, he takes the torch and not the one who holds it. He
-- comes to a stand six studs off and hisses. If they don't look round he gives them a
-- moment more. Then an arm comes over, the glass goes, and he is away. Whoever has had
-- that knows how near is too near, and the next one is what it looks like.
local HISS, WAIT, SWING, REACH = 1.15, 2.3, .26, 10
-- How long nothing else begins after it (Rate), and how long he is away.
local APART, AWAY = 22, 40
function Combat:warn(p)
	local a, ctx = self.actor, self.ctx
	local rate = ctx.night.rate
	-- Whoever walks into him early is still owed the visit.
	local left = rate and rate.lastBig and rate.lastBig + 25 - rate.elapsed
	if left and left > 1e-6 then
		a:withdraw("Too soon",left)
		return
	end
	ctx.night.kept.Warned = tostring(p.slot)
	if ctx.checkpoint then ctx.checkpoint:mark(ctx.night:row()) end
	if a.beats then a.beats:finish("Heard") end
	self.warned = {player=p, root=p.root, at=ctx.now}
	a.motion:cancel()
	a:transition("Lurk","First warning")
	ctx.emit("CrawlerHiss",a.position)
	ctx.trace("Warned",tostring(p.slot))
	-- It is a scene like any other. What is only imagined waits until it is well over.
	if rate and rate.floor then
		rate.lastBig = rate.elapsed
		rate.floor = math.max(rate.floor,rate.elapsed + HISS + WAIT + APART)
		if rate.last then rate.last[p.slot] = rate.elapsed + WAIT end
	end
end
function Combat:warning(dt)
	local a, ctx, now, row = self.actor, self.ctx, self.ctx.now, self.warned
	local p = row.player
	local there = alive(p) and p.root == row.root and not p.hide and ctx.crew[p.slot] == p
	if there then
		row.point = p.root.Position
		a.attend = row.point + up*1.4
		a:face(row.point,260,dt)
	end
	if not row.swung then
		local to = a.position + up*2 - (row.point or a.position)
		local seen = there and p.lamp and (p.aim or p.root.CFrame.LookVector):Dot(to.Unit) > .8
		if there and now < row.at + (if seen then HISS else WAIT) then return end
		row.swung = now
		if there and to.Magnitude <= REACH then ctx.emit("CrawlerReach",a.position) else row.swung = now - SWING end
		return
	end
	if now < row.swung + SWING then return end
	if there and (row.point-a.position).Magnitude <= REACH and ctx.hands then ctx.hands:crack(p) end
	self.warned = nil
	a.senses:forget()
	-- Time enough to look at what is left of the light, and to go on with it.
	a.director:rest(AWAY)
	a:withdraw("First warning")
end

function Combat:resolve(result, duration, reason, observedAt)
	local a, now, strike = self.actor, observedAt or self.ctx.now, self.strike
	if a.beats then a.beats:finish("Heard") end
	local withdraw = a.director:recover(result, strike and strike.slot, now)
	if strike then strike.player.struggle, a.lostAt = nil, strike.lastPos end
	self.strike = nil
	a.senses:forget()
	a.endAt = now + duration
	a.laterRetreat = a.laterRetreat or withdraw
	a:transition(result, reason, strike and strike.slot, now)
end

function Combat:miss(reason)
	self:resolve("Miss",Rules.Miss, reason)
end

-- A gap invalidates the advancing front. A secured grip has its own
-- deadline and no longer needs a contact sample.
local function discardStall(self)
	local s=self.strike
	if not s or self.actor.mode=="Grip" then return false end
	local ctx=self.ctx
	local gap=math.max(ctx.frameDt or 0,ctx.now-s.lastAt)
	if gap<=maxFrame then return false end
	-- A cut can occur early in a long frame. Show a full recovery after
	-- the first actual sample, even when the gap exceeded that recovery.
	self:resolve("Miss", math.max(2,Rules.Miss), string.format("Server hitch %.7f s",gap), ctx.frameEnd)
	return true
end

-- Old input packets can still arrive during the rollout.
function Combat:release() return false,"Caught" end
function Combat:struggle() return false end
function Combat:stun() return false,"Too late" end
function Combat:inReach() return false end
function Combat:shove() return false,"Too late" end

function Combat:down()
	local a,s = self.actor,self.strike
	local p = s.player
	-- Consume the grip before crossing into Session. It may reset the night.
	self:resolve("Down",Rules.Settle,"Killed")
	if self.ctx.crew[s.slot] ~= p then return end
	a:felled(p)
	self.ctx:die(p,p.cause)
end

function Combat:interrupt()
	if self.strike and not self.strike.gripUntil and not discardStall(self) then self:miss("Ward") end
end

function Combat:revive(helper, target)
	if not alive(helper) or helper.hand or not target or target.life ~= "Down" or not target.connected
		or target == helper or not target.root or not target.root.Parent then return false, "No rescue" end
	local a,b = helper.root.Position,target.root.Position
	-- Hands already checked the held rescue against its continuous door timer.
	local h = helper.hold
	local held = h and h.kind == "Revive" and h.target == target and h.part == target.root
	if (a-b).Magnitude > 5 or math.abs(a.Y-b.Y)>2.5 or (not held and not self.physics:solidClear(a,b)) then
		return false, "Move closer"
	end
	target.life = "Up"
	target.immuneUntil = self.ctx.now + 5
	target.revivedAt = self.ctx.now
	if self.ctx.commendations then self.ctx.commendations:rescue("Revive",helper.slot,target.slot) end
	self.ctx.emit("Revive", b, tostring(target.slot))
	self.ctx.trace("Revive",tostring(helper.slot).." raised "..tostring(target.slot))
	return true
end

function Combat:grab(at, point, lateral, cause)
	local a, s = self.actor, self.strike
	local person = s.player
	s.gripUntil = self.ctx.now + Rules.Grip
	-- A signed departure stops the session clock. Let the grip finish first.
	local shift = self.ctx.shift
	if shift and shift.departure then
		shift.departure = math.max(shift.departure,s.gripUntil)
	end
	s.holdPoint = point
	person.life = "Grabbed"
	person.cause = cause or person.given or "Touched"
	self.ctx.interrupt(person,"Grabbed",s.gripUntil)
	person.struggle = nil
	if a.root then a.root:SetAttribute("Last",true) end
	a:transition("Grip",string.format("Contact +%.3f, lateral %.2f", at-s.launchAt, lateral))
end

-- Hauled out of a locker. There was a whole Check to hear it coming, so
-- there is no second warning at the door.
function Combat:seize(p, cause)
	local a, now, pos = self.actor,self.ctx.now,p.root.Position
	self.serial += 1
	self.strike = {
		player=p, root=p.root, slot=p.slot, origin=a.position, chestGap=1.65, lockAt=now, launchAt=now,
		axis=a.facing, lastAt=now, lastPos=pos, startPos=pos, checkPos=pos, checkOrigin=a.position,
		speed=14, revision=a.nav.revision,
	}
	a.director:warn(p.slot)
	a.motion:cancel()
	self:grab(now,pos,0,cause)
end

-- Steer through a short lunge. Subdivide the two moving paths so that a
-- low frame rate cannot skip a shutter. No retargeting onto bystanders.
function Combat:sweep(now,pos)
	local a,s = self.actor,self.strike
	local start = math.max(s.lastAt,s.launchAt)
	local stop = math.min(now,s.launchAt + Rules.Sweep)
	local steps = math.max(1,math.ceil((stop-start)*60))
	local dt = (stop-start)/steps
	for i=1,steps do
		local at = start + i*dt
		local fraction = math.clamp((at-s.lastAt)/math.max(1e-6,now-s.lastAt),0,1)
		local target = s.lastPos:Lerp(pos,fraction)
		local feet = target-up*1.4
		local delta = Rules.flat(feet-a.position)
		s.axis = Rules.direction(delta,s.axis)
		a.facing = s.axis
		local travel = math.min(math.max(0,delta.Magnitude-s.chestGap),Rules.Lunge*dt)
		local point = self.physics:step(a.position,a.position+s.axis*travel,nil,true,false,s.narrow)
		if not point or self.physics:protected(target) or not self.physics:solidClear(point,target)
			or not self.physics:allowed(point,target,nil,.25) then
			self:miss("Blocked sweep")
			return
		end
		a.position = point
		if Rules.flat(feet-point).Magnitude <= s.chestGap+.001 then
			local ground = self.physics:support(feet)
			if not ground or math.abs(ground.Y-point.Y)>2.5 or math.abs(feet.Y-ground.Y)>2.5
				or not self.physics:step(point,feet,nil,true,true) then
				self:miss("No legal contact")
				return
			end
			self:grab(at,target,0)
			return
		end
	end
	if now >= s.launchAt+Rules.Sweep then self:miss("Out of reach") end
end

function Combat:update()
	local a, ctx, s = self.actor, self.ctx, self.strike
	local now = ctx.now
	if not s then return end
	if s.gripUntil then
		if now + 1e-6 >= s.gripUntil then self:down() end
		return
	end
	if discardStall(self) then return end
	local p = s.player
	if not a.senses:eligible(p) or p.root ~= s.root or ctx.crew[s.slot] ~= p then
		self:miss("Ineligible")
		return
	end
	local pos = p.root.Position
	if a.mode == "Plant" and now >= s.lockAt then
		a:transition("Lock","Closing")
	end
	if now >= s.launchAt then
		a:transition("Pounce","Front active")
		self:sweep(now,pos)
	end
	s.lastAt, s.lastPos = now, pos
end

return Combat
