--!nonstrict
-- One S01 resident, stepped by the shift's ordered simulation. The replicated
-- marker is a pose source only. Hearing, locomotion and contact stay here.
-- Outside of a chase it is always doing one task: following a sound, standing
-- at the edge of a lit room, trying a locker, standing over somebody, waiting in
-- a doorway or roaming. An act may ask for something in particular instead.
-- That is HunterBeats, and any real sound ends it.
local Rules = require(script.Parent.HunterRules)
local Spatial = require(script.Parent.HunterSpatial)
local Graph = require(script.Parent.HunterGraph)
local Director = require(script.Parent.HunterDirector)
local Senses = require(script.Parent.HunterSenses)
local Motion = require(script.Parent.HunterMotion)
local Combat = require(script.Parent.HunterCombat)
local Beats = require(script.Parent.HunterBeats)
local Vigil = require(script.Parent.HunterVigil)
local Lift = require(script.Parent.HunterLift)
local Hunter = {}
Hunter.__index = Hunter

local WEDGED = 4
-- How long it is gone after a kill while one of the others is still up.
local FRIEND = 45
local recovery = {Miss=true,Stun=true,Down=true,Release=true}
-- What it does on its feet. It goes about on its hands.
local upright = {Listen=true,Lurk=true,Siege=true,Check=true,Loom=true,Grope=true,Shadow=true}
-- These throw it about however they like, and leave it on the floor.
local thrown = {Plant=true,Lock=true,Pounce=true,Grip=true,Miss=true,Stun=true,Release=true,
	Down=true,Caged=true,Sleep=true,Rouse=true,Dormant=true}
local cue = {Chase=true,Plant=true,Lock=true,Pounce=true,Grip=true,Miss=true,
	Release=true,Down=true,Stun=true,Retreat=true,
	Listen=true,Lurk=true,Siege=true,Check=true,
	Loom=true,Shadow=true,Grope=true,Caged=true,Sleep=true,Rouse=true}
local function createRoot(parent,position,id)
	local model = Instance.new("Model")
	model.Name = if id==2 then "Crawler2" else "Crawler"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local origin = Instance.new("Part")
	origin.Name = "Root"
	origin.Size = Vector3.new(1,1,1)
	origin.Transparency = 1
	origin.Anchored = true
	origin.CanCollide, origin.CanQuery, origin.CanTouch = false,false,false
	origin.CastShadow = false
	origin.Position = position
	origin.Parent = model
	model.PrimaryPart = origin
	model.Parent = parent
	return origin
end

function Hunter.new(ctx,id)
	local self = setmetatable({ctx=ctx, id=id or 1, mode="Dormant", habit=0, shutIn={}},Hunter)
	self.beats = Beats.new(self)
	return self
end

function Hunter:destroy()
	self.vigil = nil
	if self.motion then self.motion:cancel() end
	if self.root and self.root.Parent then self.root.Parent:Destroy() end
	self.root, self.position = nil,nil
end

function Hunter:reset()
	self:destroy()
	local ctx = self.ctx
	self.physics = Spatial.new(ctx)
	self.nav = Graph.new(ctx,self.physics)
	self.senses = Senses.new(ctx,self.nav)
	self.senses.actor = self
	if self.id ~= 2 then
		ctx.tension, ctx.beats = nil, self.beats
		-- True while its own out-breath covers this person. Whoever keeps the air
		-- asks, because lungs that go along with it get their breath back.
		ctx.exhale = function(p)
			return self:covers(p) or (self.peer ~= nil and self.peer:covers(p))
		end
	end
	-- What it has learned about a crew lasts as long as that crew's night does.
	local night = if ctx.night then "Night"..tostring(ctx.seed) else ctx.epoch
	if self.habitOf ~= night then self.habit, self.habitOf = 0, night end
	table.clear(self.shutIn)
	self.script = nil
	self.held, self.vigil, self.breathAt, self.hushUntil = nil, nil, nil, nil
	self.departAfter = nil
	self.cycle, self.out = Rules.Cycle, Rules.Out
	self.ticks, self.muffled, self.ducted = 0, false, nil
	self.director = Director.new(ctx,self.nav,self.id)
	self.dice = Rules.dice((ctx.seed or 0)*7 + (ctx.epoch or 0)*131 + self.id*17)
	self.motion = Motion.new(self.nav)
	self.combat = Combat.new(self)
	self.mode, self.since = "Dormant",0
	self.nextWalk,self.nextTap,self.nextPose = 0,0,0
	self.facing = Vector3.new(0,0,-1)
	self.tapLeft, self.laterRetreat = false,false
	self.lastWalk = nil
	self.brushes, self.bumps, self.growl, self.caught = {}, {}, nil, nil
	self.task,self.following,self.attend,self.lostAt = nil,nil,nil,nil
	self.stance = {tall=false, at=0, done=0, still=0}
	self.brief,self.hurt,self.recoil = nil,nil,nil
	self.beats:reset()
	if self.id==2 then return end
	for _, p in ctx.crew do
		p.shoveUntil, p.revivedAt = 0,nil
		p.given, p.cause, p.struggle = nil,nil,nil
	end
end

function Hunter:transition(mode: string, reason: string, actorSlot: number?, observedAt: number?)
	if mode == self.mode then return end
	local ctx = self.ctx
	local strike = self.combat.strike
	local target = actorSlot or (strike and strike.slot)
	ctx.trace("Crawler",string.format("%s > %s / #%d / %s / %s",
		self.mode,mode,self.combat.serial,tostring(target or "-"),reason))
	self.mode,self.since,self.brief = mode,observedAt or ctx.now,nil
	if cue[mode] then
		ctx.emit("Crawler"..mode,self.position, if target then tostring(target) else "")
	end
	self.nextPose = 0
end

-- After somebody, or on its way out. There is no time to be still.
local function urgent(self)
	local task, after, row = self.task, self.following, self.beats.row
	return self.senses.current ~= nil or self.mode == "Chase" or self.mode == "Retreat" or (row ~= nil and row.back == true)
		or (task ~= nil and task.final == true) or (after ~= nil and (after.rush == true or after.emitter == "Lit"))
end

-- Getting up and getting down. One thing at a time: it stops, it changes, and
-- it is still. True while any of that is going on, and whatever would move its
-- feet has to ask first. A pause too short to stand up in is taken as it is.
function Hunter:planted()
	local now, s = self.ctx.now, self.stance
	if thrown[self.mode] then
		if s.tall or s.done > now then s.tall, s.at, s.done = false, now, now self.nextPose = 0 end
		s.still = now
		return false
	end
	local want = if self.brief then s.tall
		else upright[self.mode] == true or (self.task ~= nil and self.task.afoot == true)
	if want ~= s.tall and s.at > now then
		-- It had only stopped.
		s.tall, s.at, s.done, s.still = want, now, now, now
		self.nextPose = 0
		return false
	end
	if now < s.done - 1e-6 then return true end
	if want ~= s.tall and now >= s.still - 1e-6 then
		s.tall = want
		s.at = now + (if want then Rules.Halt else 0)
		s.done = s.at + (if want then Rules.Rise else Rules.Drop)
		s.still = s.done + (if want or not urgent(self) then Rules.Still else 0)
		self.nextPose = 0
		return true
	end
	-- Down, and it has heard somebody since. That is enough of keeping still.
	return now < s.still - 1e-6 and (s.tall or not urgent(self))
end

-- Is it there already? Then it does not set out for it first. A step that is over
-- before it is taken is still a change of mind to whoever is watching.
function Hunter:at(point)
	return (point-self.position).Magnitude <= 1.2
end

-- When it will be standing still on its feet, if it means to.
function Hunter:settled()
	local now, s = self.ctx.now, self.stance
	return if s.tall then math.max(now,s.still) else math.max(now,s.done) + Rules.Stand
end

-- The band is on the right wrist, so it ticks on every other one of these.
function Hunter:footfall()
	self.tapLeft = not self.tapLeft
	if not self.tapLeft then self.ticks += 1 end
	self.lastTap = self.ctx.now
	-- The helping visit never advertises its approach. A hunt still does.
	local visit=self.beats and self.beats.row
	if visit and visit.rim then return end
	self.ctx.emit("CrawlerStep",self.position,if self.tapLeft then "L" else "R")
end

function Hunter:tap(speed: number)
	local now = self.ctx.now
	if self.muffled or self.nextTap > now then return end
	self.nextTap = now + (if speed > 21 then .235 elseif speed > 12 then .3
		elseif speed > 9 then .38 elseif self.tapLeft then .62 else .42)
	self:footfall()
end

-- Its breath is a clock that everybody can hear. It never hurries.
local function lungs(self)
	local now = self.ctx.now
	if self.hushUntil then
		if now < self.hushUntil then return end
		self.hushUntil, self.breathAt = nil, nil
	end
	local asleep = self.mode == "Sleep"
	local cycle = if asleep then Rules.SleepCycle else Rules.Cycle
	if not self.breathAt or cycle ~= self.cycle then self.breathAt = now
	else self.breathAt += math.floor((now-self.breathAt)/cycle + 1e-9)*cycle end
	self.cycle, self.out = cycle, if asleep then Rules.SleepOut else Rules.Out
end

-- Whether it is breathing out at that instant, give or take.
function Hunter:exhaling(at: number, slack: number)
	if not self.position or not self.breathAt or self.hushUntil then return false end
	local t = (at-self.breathAt) % self.cycle
	return t >= self.cycle - self.out - slack - 1e-6 or t <= slack + 1e-6
end

-- Seconds until somebody could next let theirs go. None if they could now.
function Hunter:untilOut(at: number, slack: number)
	if not self.breathAt or self:exhaling(at,slack) then return 0 end
	return self.cycle - self.out - slack - (at-self.breathAt) % self.cycle
end

function Hunter:covers(p)
	return self.position ~= nil and p.root ~= nil and p.root.Parent ~= nil
		and (p.root.Position-self.position).Magnitude <= Rules.Beside and self:exhaling(self.ctx.now,Rules.Forgive)
end

function Hunter:hush(seconds: number)
	self.hushUntil = self.ctx.now + seconds
	self.nextPose = 0
end

function Hunter:publish()
	local now, root = self.ctx.now,self.root
	if not root or now < self.nextPose then return end
	self.nextPose = now + .05
	root.CFrame = CFrame.lookAt(self.position,self.position + self.facing)
	-- Where the ear points and how fast it is really going. Both change
	-- rarely enough to be worth sending only when they do.
	local attend, shown = self.attend, self.shownAttend
	if (attend == nil) ~= (shown == nil) or (attend and (attend-shown).Magnitude > .4) then
		self.shownAttend = attend
		root:SetAttribute("Attend",attend)
	end
	local moved = if self.posedAt and now > self.posedAt then (self.position-self.posed).Magnitude/(now-self.posedAt) else 0
	self.posed, self.posedAt = self.position, now
	self.pace = (self.pace or 0) + (moved-(self.pace or 0))*.6
	local pace = if self.pace < .3 then 0 else math.round(self.pace*2)*.5
	if pace ~= self.shownPace then
		self.shownPace = pace
		root:SetAttribute("Pace",pace)
	end
	-- Whatever it has a hand out to on its way past.
	local feel, felt = self.feeling, self.shownFeel
	if (feel == nil) ~= (felt == nil) or (feel and (feel-felt).Magnitude > .4) then
		self.shownFeel = feel
		root:SetAttribute("Feel",feel)
	end
	-- On its feet or on its hands, and when it began to change over.
	local s = self.stance
	if s.tall ~= self.shownTall or s.at ~= self.shownPoise then
		self.shownTall, self.shownPoise = s.tall, s.at
		root:SetAttribute("Tall",s.tall)
		root:SetAttribute("Poised",workspace:GetServerTimeNow() - (now-s.at))
	end
	if root:GetAttribute("Mode") ~= self.mode then
		root:SetAttribute("Mode",self.mode)
		root:SetAttribute("Serial",self.combat.serial)
		root:SetAttribute("Began",workspace:GetServerTimeNow() - math.max(0,now-self.since))
	end
	local victim = if self.combat.strike then self.combat.strike.slot elseif self.tow then self.tow.p.slot else 0
	if root:GetAttribute("Victim") ~= victim then root:SetAttribute("Victim",victim) end
	-- Breath is when this breath of its own began. The last Out seconds of every
	-- Cycle are the ones that cover somebody. A held breath has no out in it.
	local breath, out = self.breathAt or now, if self.hushUntil then 0 else self.out
	if breath ~= self.shownBreath or out ~= self.shownOut then
		self.shownBreath, self.shownOut = breath, out
		root:SetAttribute("Breath",workspace:GetServerTimeNow() - (now-breath))
		root:SetAttribute("Cycle",self.cycle)
		root:SetAttribute("Out",out)
	end
	local driving = self.mode == "Lock" and self.combat.strike ~= nil
		and self.combat.strike.run ~= nil and not self.combat.strike.stopped
	if driving ~= root:GetAttribute("Driving") then root:SetAttribute("Driving",driving) end
	local braced = now < self.combat.resistUntil
	if braced ~= root:GetAttribute("Braced") then root:SetAttribute("Braced",braced) end
end

function Hunter:snapshot()
	if not self.position then return {mode="Dormant",id=self.id} end
	local combat, s = self.combat,self.combat.strike
	return {
		id=self.id, mode=self.mode, since=self.since, serial=combat.serial,
		-- Never publish a live pursuit target, evidence or future route.
		target=if s then s.slot else 0,
		-- The replicated root owns ordinary movement. A committed strike
		-- also carries its pose so the warning works if that root arrives late.
		position=if s then self.position else nil, facing=if s then self.facing else nil,
		launchAt=if s then s.launchAt else 0, gripUntil=if s then s.gripUntil else 0,
		resistUntil=combat.resistUntil,
	}
end

-- Seconds it stands at the job when a patrol takes it there, and how much longer for more of
-- them than one.
local STAY = {6,9,crew=1.2}
local function setPost(self,kind,point,allow,far)
	local want = if kind == "Prowl" then far or self.director:distance() else nil
	local post,length = self.nav:post(self.position,kind,self.excluded,point,allow,self.fromRoom,want,
		if want or kind == "Guard" then self.dice else nil)
	if not post then return false end
	self.waypoint,self.legLength = post.point,length or 0
	self.excluded[post.id] = true
	return true
end

-- Cross the job, then sweep an approach. Only reachable dark posts qualify.
-- Keep the last crossing out of the draw instead of exhausting the whole wing.
local function patrol(self, near, far)
	local night = self.ctx.night
	local work = night and self.beats:work()
	if not work or self.director:called() then return setPost(self,"Prowl",near,nil,far) end
	if self.crossed == work then
		self.crossed = nil
		local distance = if (night.act or 1) == 1 then 58 elseif night.act == 2 then 42 else 29
		return setPost(self,"Prowl",work,nil,distance)
	end
	self.crossed = work
	self.excluded = {}
	if not setPost(self,"Listen",work) then return false end
	self.stop = {at=self.waypoint, point=work}
	return true
end

-- Somebody to stay near. It never learns where they are. Only the next
-- doorway it wanders through is chosen with them in mind. Of several people it
-- is whoever has strayed furthest from the rest.
local function company(self)
	if self.id ~= 2 then return self.beats:lonely() end
	local peer = self.peer and self.peer.position
	local best, score
	for slot=1,4 do
		local p = self.ctx.crew[slot]
		if not p or not p.connected or not p.root or not p.root.Parent or p.life ~= "Up" then continue end
		local value = if peer then -(p.root.Position-peer).Magnitude else (p.root.Position-self.position).Magnitude
		if not score or value < score then best,score = p,value end
	end
	return best
end

local function clean(self)
	self.waypoint,self.excluded,self.delay = nil,{},self.ctx.now
	self.task,self.following,self.attend,self.hiddenAt = nil,nil,nil,nil
end

-- A fresh look at the building. Lockers may be tried again.
local function settleIn(self)
	local now = self.ctx.now
	clean(self)
	self.tried = {}
	self.crossed = nil
	self.evidenceAt,self.awakeAt = now,now
	self.blocked,self.siegeAfter = 0,0
	self.near,self.patience = 0,self.dice:between(3.7,3.95)
	self.shown,self.echo = {},nil
	self.nextListen = now + self.dice:between(5,9)
	self.nextLurk = now + (if self.director.visit <= 1 then 1 else self.dice:between(6,14))
end

-- A body, there, that was not there before. One that was somewhere else is a
-- different body, so nobody sees it slide across the building.
local function appear(self,point,facing)
	local now = self.ctx.now
	if self.root and self.root.Parent then self.root.Parent:Destroy() end
	table.clear(self.brushes)
	self.position,self.facing = point,facing or self.facing
	self.director.warnAfter = math.max(self.director.warnAfter,now+2)
	self.root = createRoot(self.ctx.world,point,self.id)
	self.shownAttend,self.shownPace,self.pace,self.posedAt,self.shownBreath = nil,nil,0,nil,nil
	self.stance,self.shownTall,self.shownPoise = {tall=false, at=now, done=now, still=now},nil,nil
	self.hurt,self.recoil = nil,nil
	self.feeling,self.shownFeel = nil,nil
	self.growl, self.caught, self.bumps = nil, nil, {}
	self.senses:forget()
	self.motion:cancel()
	settleIn(self)
	self.lastTap,self.laterRetreat,self.lostAt,self.endAt = nil,false,nil,now
	self.nextWalk,self.nextTap,self.nextPose = now,now,0
	self.lastWalk,self.breathAt,self.hushUntil = nil,now,nil
	self.muffled, self.dismissed = false, nil
end

local function investigateDuct(self)
	local call=self.director.duct
	if not call or not call.due or self.ctx.now<call.due then return end
	self.director.duct=nil
	local night=self.ctx.night
	local wheel=night and night.wheel
	if call.source=="Crank" and wheel and wheel:approach(self.beats) then return end
	local visit=self.beats.row
	if visit and visit.stand=="Door" and self.ctx.roomAt(call.point)==self.ctx.roomAt(visit.to) then
		self.beats.call=nil
		return
	end
	self.beats:finish("Heard")
	self.beats.call,self.director.summoned=nil,nil
	local sound={kind="Noise",point=call.point,strength=30,distance=(self.position-call.point).Magnitude,
		at=self.ctx.now,id="Duct",emitter="Duct",ear=self.position,loud=call.range,pulse=true}
	self.senses:offer(sound)
	-- After a missed solo pull and two wipes, a chase for the bait
	-- itself would still drive the hand off the chain before the drop.
	local cage=night and night.cage
	if call.source=="Clock" and cage and night.act==4 and night.size==1 and night.mercy>=2
		and cage.missedPin and cage.phase=="Open" and cage.lure and cage:inside(call.point,.4) then
		sound.rush=nil
	end
	self.senses:listen(self.position)
	self.ctx.trace("Crawler","Heard through ducts")
	if call.source=="Clock" and cage and night.act==4 then cage:heardClock(call.point) end
end

function Hunter:wake(post)
	appear(self,post.point)
	self.excluded[post.id] = true
	local p = company(self)
	if patrol(self,p and p.root.Position) then
		self.facing = Rules.direction(self.waypoint - self.position,self.facing)
		-- The first time, find somewhere to be seen from before anything else.
		if self.director.visit <= 1 then self.waypoint = nil end
	end
	self:transition("Prowl","Entry "..post.id)
	self.ctx.emit("CrawlerWake",self.position)
	investigateDuct(self)
end

-- Down out of the ducts, or wherever it has been.
function Hunter:arrive(point,facing,reason)
	appear(self,point,facing)
	self:transition("Prowl",reason)
end

-- Not gone anywhere. Only not here.
function Hunter:vanish(reason)
	if self.mode == "Grip" then return end
	self.combat:interrupt()
	self.combat.strike, self.combat.warned, self.held, self.vigil = nil, nil, nil, nil
	self.senses:forget()
	clean(self)
	self:transition("Dormant",reason)
	self:destroy()
end

-- Has somebody already, or has just been hurt.
function Hunter:busy()
	return self.combat == nil or self.combat.strike ~= nil or self.combat.warned ~= nil or self.senses.current ~= nil
		or (recovery[self.mode] == true and self.ctx.now < (self.endAt or 0))
end

function Hunter:letGo()
	self.vigil = nil
end

function Hunter:withdraw(reason,seconds)
	if self.mode == "Grip" then return end
	if not self.position or self.mode == "Retreat" or self.mode == "Recess" then return end
	self.beats:finish("Rest")
	self.vigil = nil
	self.combat:interrupt()
	self.motion:cancel()
	self.senses:forget()
	clean(self)
	self.fromRoom = self.ctx.roomAt(self.position)
	self.retreatOrigin,self.laterRetreat = self.position,false
	self.leftAt,self.wedged,self.stride,self.unseenAt = self.ctx.now,0,0,nil
	table.clear(self.brushes)
	if self.ctx.night and (self.ctx.night.act or 1)>1 then
		self.director.recoilUntil=self.ctx.now+(if self.hurt then Rules.Hurt else 4)
	end
	self.breakUntil = if seconds then self.ctx.now+seconds
		else math.max(self.ctx.now+6,self.director.warnAfter,self.director.grantAfter)
	self:transition("Retreat",reason)
end

-- Backwards, on its heels and one hand, with the other over its face.
local function reel(self,dt)
	local r, now = self.recoil, self.ctx.now
	if not r or r.left <= 0 or now-self.since < .12 then return end
	local out = Rules.direction(self.position-r.from,-self.facing)
	-- It goes over on its heels and catches itself.
	local stride = math.min(r.left,Rules.Back*math.clamp(r.left/1.1,.3,1)*dt)
	local at = self.physics:step(self.position,self.position+out*stride,nil,true)
	if not at or not self.physics:fitted(at) then r.left = 0 return end
	self.position = at
	r.left -= stride
end

-- It never left the building. It only went where nobody was looking.
local function resume(self,reason)
	self.hurt, self.dismissed = nil, nil
	self.motion:cancel()
	self.senses:forget()
	settleIn(self)
	self.fromRoom = nil
	self.director.warnAfter = math.max(self.director.warnAfter,self.ctx.now+2)
	self:transition("Prowl",reason)
end

Hunter.resume = resume

-- Nobody dies of standing where he happened to walk. He stops, growls, and puts a hand
-- out to where they were. For as long as that lasts nothing they do counts, and whoever is
-- still when it is over was never there.
local GRUDGE, APART = 1.5, 9
local function grudge(self,p)
	local now = self.ctx.now
	local row = self.bumps[p.slot]
	if row and (row.root ~= p.root or now-row.at > GRUDGE and now-row.last > APART) then row = nil end
	if not row then
		row = {root=p.root, at=now, last=now}
		self.bumps[p.slot] = row
		self.senses:excuse(p,GRUDGE)
		self.growl = {at=now, untilAt=now+GRUDGE, point=p.root.Position}
		self.motion:cancel()
		return true
	end
	row.last = now
	return now-row.at < GRUDGE
end

-- Something across the way that he has gone into. He stops where he is and feels what it
-- was, whoever he is after, and they have that long. He goes on listening.
function Hunter:snag(point: Vector3, seconds: number)
	if not self.position or self.held or self.script or self.mode == "Grip" or self.combat.strike then return false end
	self.caught = {untilAt=self.ctx.now+seconds, point=point}
	self.motion:cancel()
	return true
end

-- Contact needs no sound. Whatever is against its skin is felt, and within
-- arm's reach any movement of the air is enough. Contact can turn it and check
-- a sprint. It cannot spend a hit, break a grip or reach through a barrier.
function Hunter:brush()
	local now, senses = self.ctx.now, self.senses
	local hit = nil
	for slot=1,4 do
		local p = self.ctx.crew[slot]
		if not p or not p.root or not p.root.Parent or p.life ~= "Up" then continue end
		local d = p.root.Position - self.position
		local range = Rules.flat(d).Magnitude
		local last = self.brushes[slot]
		if last and (last.root ~= p.root or (range > 4.5 and now >= last.untilAt)) then
			self.brushes[slot], last = nil,nil
		end
		if range > Rules.Stir or math.abs(d.Y-1.4)>2.5 or senses:excused(p) or not senses:eligible(p) then continue end
		-- A passing hand goes over someone folded low and silent.
		if p.crouch and not senses:moving(p) then continue end
		local against = range <= Rules.Bump
		if not against and not senses:moving(p) then continue end
		if not self.physics:allowed(self.position,p.root.Position,nil,.25)
			or not self.physics:solidClear(self.position,p.root.Position) then continue end
		-- What he was coming for anyway, he has. Anybody else he has only walked into.
		if senses.current ~= p and not senses:trace(p) then
			if grudge(self,p) then
				if not last then
					self.brushes[slot] = {root=p.root,untilAt=now+1.65,at=now}
					self.ctx.emit("CrawlerBrush",self.position,tostring(slot))
					self.ctx.trace("CrawlerBrush",string.format("In its way / %d / %.2f",slot,range))
				end
				continue
			elseif not against and not senses:moving(p) then continue end
		end
		senses:feel(p,range)
		hit = hit or p
	end
	return hit ~= nil
end

-- A locker can leave it facing a corner with every long route blocked.
-- Try one short, supported leg before asking for a distant post again.
local function backOut(self)
	local here = self.ctx.roomAt(self.position)
	local allow = if self.physics.global then "All" elseif here ~= "" then here else nil
	for i=0,7 do
		local turn = CFrame.Angles(0,i*math.pi/4,0)
		local goal = self.position - turn:VectorToWorldSpace(self.facing)*3
		local at = self.physics:step(self.position,goal,allow)
		if at and self.physics:fitted(at) then return at end
	end
	return nil
end

function Hunter:retreat(dt)
	local now, director = self.ctx.now, self.director
	self.attend = nil
	local free = not self.physics:protected(self.position) and not self.physics.global
	-- The winch calls it back from wherever it went to sulk, and so does whoever
	-- is winding clocks.
	if director:away() and not director:observed(self.position) and now-self.leftAt>=1 then
		self:vanish("Left after kill")
		return
	end
	if director.duct and director.duct.due and now>=director.duct.due and free and not director:away() and not director:resting() then
		resume(self,"Duct")
		investigateDuct(self)
		return
	end
	if director:called() and not director.duct and not director:away() and free and now-self.leftAt >= (if director.charge then 1 else 4)*(if self.hurt then 2 else 1) then
		resume(self,"Called")
		return
	end
	-- A player could follow a retreat forever, keeping it visible and
	-- permanently harmless. After the full rest, lose the old target and
	-- require a new, audible approach if somebody crowds it in darkness.
	if not director:away() and not director.duct and self.breakUntil and now >= math.max(self.breakUntil,director.warnAfter,director.grantAfter)
		and not director:resting() and free and self:brush() then
		resume(self,"Fresh contact after withdrawal")
		return
	end
	if self.hurt then
		-- Round the first corner, and as far again as it takes for the sound of
		-- it to go. Then there is nothing there to follow.
		if director:observed(self.position) then self.unseenAt = nil else self.unseenAt = self.unseenAt or now end
		if self.unseenAt and now-self.unseenAt >= .9 and free and not director:called() then
			director:retire()
			director:gone(Rules.Hurt)
			self:vanish("Hurt")
			return
		end
	end
	if self.mode == "Recess" then
		if director:observed(self.position) then
			self.hiddenAt = nil
			if now - self.since > 2 then
				self.delay = now + .35
				self.waypoint = if self.wedged >= WEDGED then backOut(self) else nil
				if self.waypoint then self.wedged,self.excluded = 0,{} end
				self:transition("Retreat","Find unseen bend")
			end
			return
		end
		self.hiddenAt = self.hiddenAt or now
		if now-self.hiddenAt >= 2 then
			if director:away() or director:resting() or not free or self.wedged >= WEDGED then
				director:retire()
				self:transition("Dormant","Left unseen")
				self:destroy()
			elseif not director.duct and now >= self.breakUntil then resume(self,"Back into the dark") end
		end
		return
	end
	if now < self.delay then return end
	-- One-way exception for exiting the current ward. Revoke on crossing.
	local here = self.ctx.roomAt(self.position)
	local allow = if self.physics.global then "All" elseif here ~= "" then here else nil
	if not self.waypoint then
		local corner = if self.hurt then self.nav:corner(self.position,self.hurt,director,allow,self.excluded) else nil
		if corner then self.waypoint, self.excluded[corner.id] = corner.point, true
		elseif not setPost(self,"Retreat",self.retreatOrigin,allow) then
			self.excluded = {}
			self.delay = now + 1
			self.ctx.trace("CrawlerPath","No reachable retreat at "..tostring(self.position))
			self.wedged += 1
			if self.wedged >= WEDGED then self:transition("Recess","Nowhere to go") end
			return
		end
	end
	-- From a standstill. It has to get all four of them going.
	local result = self.motion:walk(self,self.waypoint,Rules.Withdraw*math.clamp(.35+self.stride*1.3,.35,1),dt,allow)
	self.stride = if result == "Walking" then self.stride+dt else math.max(0,self.stride-dt*3)
	if result == "Arrived" and self.hurt and director:observed(self.position) then
		-- They have come after it. A little further on.
		self.waypoint,self.delay = nil,now
	elseif result == "Arrived" then
		self.hiddenAt = nil
		self:transition("Recess","At recess")
	elseif result == "Blocked" then
		self.waypoint,self.delay = nil,now + .35
		self.wedged += 1
		-- Squeezed in behind something. It may only leave from here unseen.
		if self.wedged >= WEDGED then self:transition("Recess","Nowhere to go") end
	end
end

local function face(self,toward,rate,dt)
	self.facing = Rules.turn(self.facing,Rules.direction(toward-self.position,self.facing),math.rad(rate)*dt)
end

-- The whole body faces the wall beside a sound, because the ear is on the
-- side of the head. Clients turn the skull from Attend.
Hunter.face = face
local function listen(self,seconds,attend,after)
	self.motion:cancel()
	self.task = {kind="Listen", untilAt=self.ctx.now+seconds, attend=attend, after=after}
	self.attend = attend
	self:transition("Listen","Stopped")
	-- On its hands, one of them still in the air.
	self.brief = seconds < Rules.Stand
end
Hunter.listen = listen

local tasks = {}

function tasks.Listen(self,dt,task)
	self.attend = task.attend
	if task.attend then face(self,task.attend,70,dt) end
	if self.ctx.now < task.untilAt then return end
	self.task = task.after
	self.nextListen = self.ctx.now + self.dice:between(8,14)
	self.nextLurk = math.max(self.nextLurk,self.ctx.now+6)
end

-- Walk away from a doorway without having found anybody.
function tasks.Leave(self,dt,task)
	self:transition("Prowl",task.reason)
	if not self.waypoint then
		self.excluded = {}
		if not setPost(self,"Prowl",task.from,nil,95) then self.task = nil return end
	end
	if self.motion:walk(self,self.waypoint,task.speed,dt) ~= "Arrived" and self.ctx.now < task.untilAt then return end
	self.waypoint,self.task = nil,nil
end

local function leave(self,reason,from)
	self.motion:cancel()
	self.waypoint = nil
	self.task = {kind="Leave", reason=reason, from=from or self.position, speed=9, untilAt=self.ctx.now+8}
end
Hunter.leave = leave

-- Lockers near a search, nearest first. One that was tried and stayed quiet
-- counts as empty until somebody is heard climbing in.
local function locker(self,near)
	local hides = self.ctx.hides
	if not hides or not hides.list then return nil end
	local best, score
	for _, row in hides:list() do
		if self.tried[row.id] or not row.front or self.physics.wards[row.room] then continue end
		if math.abs(row.front.Y+Rules.Height-self.position.Y) > 4 then continue end
		local d = math.min((row.front-self.position).Magnitude,(row.front-near).Magnitude)
		if d <= 12 and (not score or d < score) then best,score = row,d end
	end
	return best
end

-- A crew that keeps climbing into them is a crew worth waiting for.
local function climbed(self)
	if self.lastClimb and self.ctx.now-self.lastClimb > 90 then self.habit,self.lastClimb = 0,nil end
	for slot=1,4 do
		local p = self.ctx.crew[slot]
		local hide = p and p.hide or false
		if hide and self.shutIn[slot] ~= hide then
			self.habit += 1
			self.lastClimb = self.ctx.now
		end
		self.shutIn[slot] = hide
	end
end

local function check(self,row,entered,after)
	local at = self.physics:support(row.front+Vector3.yAxis*Rules.Height)
	self.tried[row.id] = true
	if not at then return false end
	self.motion:cancel()
	self.waypoint = nil
	self.task = {kind="Check", row=row, at=at, entered=entered, after=after, giveUp=self.ctx.now+14,
		length=if self.habit < Rules.Habit then Rules.Check else Rules.LongCheck, doubt=self.habit >= Rules.Doubt}
	return true
end

local function occupant(self,id)
	for slot=1,4 do
		local p = self.ctx.crew[slot]
		if p and p.hide == id and p.connected and p.life == "Up" and p.root and p.root.Parent then return p end
	end
	return nil
end

local function open(self,task,p)
	local ctx, row = self.ctx, task.row
	ctx.emit("CrawlerFound",row.front,row.id)
	ctx.trace("CrawlerCheck","Opened "..row.id.." / "..p.slot)
	ctx.hides:evict(p)
	self.task,self.waypoint = nil,nil
	if p.hide or not p.root or not p.root.Parent then return end
	-- Two bodies cannot share the doorstep. Step back with them at arm's length.
	local victim, out = p.root.Position, Rules.direction(row.face,-self.facing)
	for _, gap in {2.7,2.2,1.7} do
		local goal = Vector3.new(victim.X,self.position.Y,victim.Z) + out*gap
		local to = self.physics:step(self.position,goal,nil,true)
		if to then self.position = to break end
	end
	self.facing = Rules.direction(victim-self.position,-out)
	-- In the first act the first one that he gets to loses the glass of a torch, wherever that is.
	local night = ctx.night
	if night and night.act == 1 and night.kept and not night.kept.Warned then
		self.combat:warn(p)
		return
	end
	p.given = "Hid"
	self.combat:seize(p,"Hid")
end

-- Three steps away from the door, and then none.
local function doubt(self,dt,task)
	local now, row = self.ctx.now, task.row
	if not task.back then
		local out = Rules.direction(row.face,-self.facing)
		for _, turn in {0,25,-25,50,-50,75,-75} do
			local way = CFrame.Angles(0,math.rad(turn),0):VectorToWorldSpace(out)
			local at = self.physics:support(row.front+way*5.7+Vector3.yAxis*Rules.Height)
			if at and self.physics:fitted(at) and self.physics:corridor(self.position,at) then task.back = at break end
		end
		if not task.back then self.task = task.after return end
		-- Slow enough for all three of them to land.
		task.steps, task.pace = 0, math.max(2,((task.back-self.position).Magnitude-1.2)/1.15)
	end
	if not task.waitUntil then
		self:transition("Prowl","Leaves the locker")
		local before = self.lastTap
		self.muffled = task.steps >= 3
		local result = self.motion:walk(self,task.back,task.pace,dt)
		if self.lastTap ~= before then task.steps += 1 end
		if result == "Arrived" or result == "Blocked" then
			task.waitUntil = now + self.dice:between(6,10)
			self:transition("Lurk",row.id)
		end
		return
	end
	face(self,self.attend,160,dt)
	-- The door is what it is waiting for.
	local p = occupant(self,row.id)
	local was = task.inside
	task.inside = p
	if was and was ~= p and was.connected and was.life == "Up" and was.root and was.root.Parent then
		local d = (was.root.Position-self.position).Magnitude
		self.senses.queue[was.slot] = {kind="Hide", point=was.root.Position, strength=40, distance=d, at=now,
			root=was.root, cause="Hid"}
		self.task = nil
	elseif now >= task.waitUntil then self.task = task.after end
end

function tasks.Check(self,dt,task)
	local now, row = self.ctx.now, task.row
	self.attend = row.front + Vector3.yAxis*3.5 - Rules.direction(row.face,self.facing)*1.5
	if task.leaving then doubt(self,dt,task) return end
	if not task.since then
		self:transition(if task.entered then "Investigate" else "Search","Locker "..row.id)
		local result = self.motion:walk(self,task.at,if task.entered then Rules.Investigate else Rules.Search,dt)
		if result == "Arrived" then
			task.since = now
			self:transition("Check",row.id)
		elseif result == "Blocked" or now >= task.giveUp then self.task = task.after end
		return
	end
	face(self,self.position-Rules.direction(row.face,-self.facing)*4,300,dt)
	local age, p = now-task.since, occupant(self,row.id)
	-- A person gets half a second to understand what has stopped outside. After
	-- that it hears everything in there that its own breath does not cover, and it
	-- does not go before it has breathed in at the door. Late by Spare is not too late.
	local bare = age >= .5 and not self:exhaling(now,Rules.Forgive)
	if bare then task.bare = (task.bare or 0) + dt end
	local loud = p and not Rules.quiet(p,now-Rules.Spare) and bare
	if p and p.immuneUntil <= now and (loud or (task.entered and age >= (if task.sure then .5 else task.length-.05))) then
		open(self,task,p)
	elseif age >= task.length and (task.bare or 0) >= .3 then
		if task.doubt then task.leaving = true return end
		self.task = task.after
		if not task.after then self.senses.memory,self.following = nil,nil end
	end
end

-- Follow a sound to where it was, stand and listen there, then look about.
function tasks.Evidence(self,dt,task)
	local now, senses, memory = self.ctx.now, self.senses, task.memory
	-- A machine is worth more of its time than a drawer that slipped.
	local heft = if memory.place then math.clamp((memory.loud or 44)/44,.5,1.5) else 1
	self.attend = memory.point
	if task.stage == "Turn" then
		-- One ear to the tin. Then slowly round to where it was thrown from.
		if senses.memory ~= memory then self.task = nil return end
		self:transition("Listen","Not again")
		self.brief = true
		if now < task.turnAt then self.attend = memory.lure end
		face(self,self.attend,160,dt)
		memory.expires = math.max(memory.expires,now+2)
		if now >= task.turnAt+1.2 then task.stage = "Go" end
		return
	end
	if task.stage == "Go" then
		if senses.memory ~= memory then self.task = nil return end
		local gap = memory.point-self.position
		-- Stop a body length short of a person. Somebody who froze on the
		-- spot has to have a chance to stay there.
		local short = memory.slot and Rules.flat(gap).Magnitude <= Rules.Short and math.abs(gap.Y) <= 2.5
			and self.physics:solidClear(self.position,memory.point)
		if not short and not self:at(memory.point) then
			self:transition(if memory.rush then "Chase" else "Investigate",memory.kind)
		end
		local result
		if short then
			self.motion:cancel()
			result = "Arrived"
		else
			result = self.motion:walk(self,memory.point,if memory.rush then Rules.Scramble
				elseif memory.kind == "Lost" then Rules.Lost else Rules.Investigate,dt)
		end
		if result == "Walking" then
			if not memory.slot then memory.followed = true end
			-- It is on its way. It does not forget where to half way there.
			task.began = task.began or now
			if now < task.began+16 then memory.expires = math.max(memory.expires,now+.6) end
		elseif result == "Wait" and now < self.stance.still then
			-- Getting down to it.
			memory.expires = math.max(memory.expires,now+1.5)
		end
		if result ~= "Arrived" and result ~= "Blocked" then return end
		if result == "Arrived" and memory.followed and self.ctx.commendations
			and (self.position-memory.point).Magnitude <= 1.25 then
			self.ctx.commendations:diversion(memory.id)
		end
		if not memory.arrived then senses:wasted(memory) end
		memory.arrived,memory.expires,memory.again,memory.rush = true,math.huge,nil,nil
		task.stage,task.checked = "Search",0
		self.excluded,self.waypoint,self.delay = {},nil,0
		listen(self,self.dice:between(2.4,3.2)*heft,memory.point,task)
		return
	end
	self:transition("Search","Nothing there")
	task.untilAt = task.untilAt or now+18*heft
	if memory.again then
		-- It has started again, whatever it is.
		memory.again,task.untilAt = nil,math.max(task.untilAt,now+9*heft)
		if (memory.point-self.position).Magnitude > 2.5 then
			task.stage,self.waypoint = "Go",nil
			self.motion:cancel()
			return
		end
	end
	if now < self.delay then
		self.facing = Rules.turn(self.facing,-self.facing,math.rad(55)*dt)
		return
	end
	if not self.waypoint then
		local row = locker(self,memory.point)
		if row and now < task.untilAt and check(self,row,false,task) then return end
		local legs = math.max(1,math.round((if self.director.tension.stage == "Hunt" then 3 else 2)*heft))
		if task.checked >= legs or now >= task.untilAt or not setPost(self,"Search",memory.point) then
			if senses.memory == memory then senses.memory = nil end
			self.task = nil
			return
		end
		task.checked += 1
	end
	local result = self.motion:walk(self,self.waypoint,Rules.Search,dt)
	if result == "Arrived" then self.waypoint,self.delay = nil,now+self.dice:between(.7,1.4)
	elseif result == "Blocked" then self.waypoint = nil end
end

-- The edge of a lit room. It cannot cross it, so it waits there.
local function besiege(self,room,point,final)
	local now = self.ctx.now
	if now < self.siegeAfter and not final then return false end
	local post = self.nav:threshold(self.position,room,nil,point)
	if not post then self.siegeAfter = now+4 return false end
	self.motion:cancel()
	self.waypoint = nil
	post.straight = (post.point-self.position).Magnitude
	self.task = {kind="Siege", room=room, post=post, used={[post.id]=true}, point=point, reaches=0, final=final}
	return true
end

function tasks.Siege(self,dt,task)
	local now, ctx, dice = self.ctx.now, self.ctx, self.dice
	self.attend = task.point
	if not self.physics.wards[task.room] and not task.final then
		-- The lamps in there have gone out, and it was standing at the door.
		self.siegeAfter = now+4
		local inside = self.physics:support(task.point)
		if not inside then self.task = nil return end
		self.senses.memory = {kind="Noise", point=inside, at=now, expires=now+8, strength=20, slot=0,
			id="Lit/0", emitter="Lit"}
		return
	end
	if not task.untilAt or task.moving then
		if not self:at(task.post.point) then self:transition("Investigate","Light in "..task.room) end
		local result = self.motion:walk(self,task.post.point,if task.final then Lift.pace(self,task.post) else Rules.Investigate,dt)
		if result == "Blocked" then
			self.siegeAfter = now+6
			leave(self,"No way round to the light",task.point)
		elseif result == "Arrived" then
			task.moving = nil
			local up = self:settled()
			task.untilAt = math.max(task.untilAt or now+dice:between(8,15),up+2.5)
			task.reachAt = up + dice:between(.2,1.2)
			if not task.shifted and dice:roll() < .5 then task.shiftAt = now + dice:between(4,7) end
			self:transition("Siege",task.room)
			-- No use in getting up for the last three seconds of the light.
			self.brief = task.final and Lift.darkAt(self.ctx)-now < Rules.Stand+.6 or nil
		end
		return
	end
	face(self,self.position+task.post.inward*4,220,dt)
	if now >= task.reachAt and task.reaches < 2 then
		task.reaches += 1
		task.reachAt = now + dice:between(3.5,6)
		ctx.emit("CrawlerReach",self.position)
	end
	if task.shiftAt and now >= task.shiftAt then
		task.shiftAt,task.shifted = nil,true
		local other = self.nav:threshold(self.position,task.room,task.used,task.point)
		if other and other.length <= 80 then
			task.post,task.used[other.id],task.moving = other,true,true
			return
		end
	end
	if now < task.untilAt or task.final then return end
	self.siegeAfter = now + dice:between(16,26)
	if self.senses.memory and self.senses.memory.room == task.room then self.senses.memory,self.following = nil,nil end
	leave(self,"Gave up the doorway",task.point)
end

function tasks.Lurk(self,dt,task)
	local now, p = self.ctx.now, task.person
	local body = p.connected and p.root and p.root.Parent and p.root
	if not task.untilAt then
		self:transition("Prowl","Toward a doorway")
		local result = self.motion:walk(self,task.post.point,if task.post.far then Rules.Investigate else Rules.Prowl,dt)
		if result == "Arrived" then
			local gap = body and (body.Position-self.position).Magnitude
			if not gap or gap < 13 or gap > 48 then self.task = nil return end
			task.untilAt = math.max(now + self.dice:between(3.5,6),self:settled() + 1)
			task.attend,self.attend = body.Position,body.Position
			self:transition("Lurk",task.post.id)
		elseif result == "Blocked" then self.task = nil end
		return
	end
	self.attend = task.attend
	face(self,task.attend,120,dt)
	if now >= task.untilAt then
		self.nextListen = math.max(self.nextListen,now+6)
		leave(self,"Seen enough",task.attend)
	end
end

tasks.Enter = Lift.enter
tasks.Loom = Vigil.loom

-- The doorway of the bay it would choose, from wherever it is or might be.
function Hunter:doorstep()
	local ctx = self.ctx
	local car = ctx.car
	if not car then return nil end
	local from = self.position
	if not from then
		for _, post in self.nav.posts do if self.nav:usable(post) then from = post.point break end end
	end
	return from and self.nav:threshold(from,"L09",nil,car.CFrame.Position)
end

-- From the moment the lever goes over it only cares about the lift.
function Hunter:finale()
	local ctx, director, task = self.ctx, self.director, self.task
	local dark = ctx.finaleDark == true
	self.senses.keen = 0
	if not dark and director.charge == nil then
		if task and task.final then self.task = nil end
		self.ducted = nil
		return false
	end
	local peer = self.peer
	local leads = self.id ~= 2 or not (peer and peer.position) or peer.mode == "Retreat" or peer.mode == "Recess"
	if dark and leads then
		if not (task and task.kind == "Enter") then
			self.motion:cancel()
			self.waypoint = nil
			self.task = {kind="Enter", final=true}
		end
		self.senses.keen = Rules.Keen
	elseif not (task and task.final) then
		-- Too far off for legs. There are other ways across a building, and it
		-- takes one of them once.
		local post = if self.id ~= 2 and not self.ducted then self:doorstep() else nil
		local left = Lift.darkAt(ctx)-ctx.now
		if post and post.length > Rules.Rush*math.max(0,left-.6) and post.length > 60
			and self.beats:above(post.point,nil,left-1.8) then
			self.ducted = true
			return true
		end
		if not ctx.car or not besiege(self,"L09",ctx.car.CFrame.Position,true) then return false end
	end
	return true
end

function Hunter:roam(dt)
	local now, ctx, dice = self.ctx.now, self.ctx, self.dice
	-- It has just been standing with an ear up, for whatever reason. It goes on a little
	-- before it does that again.
	if self.mode == "Listen" then self.nextListen = math.max(self.nextListen,now+4) end
	self:transition("Prowl","No evidence")
	-- Leave a failed search rather than circling the empty winch.
	if ctx.night and ctx.night.act==4 and now-self.evidenceAt>=12 and not self.director:called()
		and ctx.roomAt(self.position)=="L05" and not self.director:observed(self.position) then
		self.beats:gone(20)
		return
	end
	if now < self.delay then return end
	if now >= self.nextListen then
		-- A full stop, one ear up. The last thing it heard if that was recent,
		-- otherwise nothing in particular.
		local side = CFrame.Angles(0,math.rad(dice:between(-70,70)),0):VectorToWorldSpace(self.facing)
		local toward = if self.echo and now-self.evidenceAt < 25 then self.echo else self.position+side*18+Vector3.yAxis
		listen(self,dice:between(2.5,4),toward)
		return
	end
	local p = company(self)
	-- Out of earshot of a running machine it can still feel the deck shake.
	-- It drifts that way and lets its ears do the rest.
	local running = ctx.jobs and ctx.jobs.running
	local wheel = running and next(running)
	wheel = wheel and ctx.handles and ctx.handles[wheel]
	if wheel ~= self.hum then self.hum,self.waypoint = wheel,nil end
	if not self.waypoint and not self.director:called() then
		local echo = self.senses:recall()
		if echo and not self.physics:protected(echo.point) then
			if echo.locker and ctx.hides then
				for _, row in ctx.hides:list() do
					if row.id == echo.locker and check(self,row,false) then return end
				end
			end
			self.excluded = {}
			setPost(self,"Listen",echo.point)
		end
	end
	if not self.waypoint then
		if not wheel and now >= self.nextLurk and now-self.evidenceAt >= (if self.director.visit <= 1 then 1 else 8) then
			self.nextLurk = now + dice:between(8,14)
			local stage = self.director.tension.stage
			if self.director.visit <= 1 or dice:roll() < (if stage == "Hunt" then .3 else .6) then
				local people = {}
				for slot=1,4 do
					local q = ctx.crew[slot]
					if q and q.connected and q.life == "Up" and q.root and q.root.Parent and not q.hide then table.insert(people,q) end
				end
				local post = self.nav:doorway(self.position,people,self.shown)
				if post then
					-- Never the same doorway twice running.
					self.shown = {[post.id]=true,[self.lastShown or ""]=true}
					self.lastShown = post.id
					self.nextLurk = now + dice:between(20,36)
					post.far = (post.point-self.position).Magnitude > 34
					self.task = {kind="Lurk", post=post, person=post.person}
					return
				end
			end
		end
		local near = if wheel then wheel.Position elseif p then p.root.Position else nil
		if not patrol(self,near,if wheel then 34 else nil) then
			self.excluded,self.delay = {}, now + .35
			return
		end
	end
	-- Hurry back if the crew has left it a long way behind.
	local far = wheel or (p and (p.root.Position-self.position).Magnitude > 85)
	local result = self.motion:walk(self,self.waypoint,if far then Rules.Investigate else Rules.Prowl,dt)
	if result == "Arrived" then
		-- What somebody has to come back to is where it stops and waits for them. Whoever is
		-- near it has to be still for longer than it is, or be somewhere else.
		local stop = self.stop
		if stop and stop.at == self.waypoint and (ctx.night.act or 1) < 6 then
			listen(self,dice:between(STAY[1],STAY[2])*(if (ctx.night.size or 1) > 1 then STAY.crew else 1),stop.point+Vector3.yAxis)
		end
		self.waypoint,self.delay,self.stop = nil,now+.15,nil
	elseif result == "Blocked" then
		self.waypoint = nil
		self.blocked += 1
		if self.blocked >= 3 then self:withdraw("Abandon blocked route") end
	elseif result == "Walking" then self.blocked = 0 end
end

function Hunter:pursue(dt,current)
	local now, senses, ctx = self.ctx.now, self.senses, self.ctx
	local memory, point = senses.memory, self.position
	if self.task then self.task,self.waypoint = nil,nil end
	self.vigil = nil
	self.following,self.evidenceAt,self.attend,self.echo = memory,memory.at,memory.point,memory.point
	local fresh = self.mode ~= "Chase" and now-(self.chasedAt or -math.huge) > Rules.Cold
	self.chasedAt = now
	self:transition("Chase",senses.opener or "Heard")
	if ctx.alarm then ctx.alarm(current) end
	-- He stops dead, and his head comes round, and then he runs. From twenty studs he is on them in
	-- a second, and that is no time to find out what to do. So there is a moment of it in the first
	-- few of a night, and less of it after that while the night is young.
	if fresh then
		self.chases = (self.chases or 0) + 1
		self.poise = now + (if not ctx.night then 0 elseif self.chases <= Rules.Poises then Rules.Poise elseif (ctx.night.act or 1) <= 2 then Rules.Poise * .4 else 0)
	end
	-- Whatever it was in the middle of, getting up or getting down, it finishes.
	-- It can strike from its feet. To go anywhere it has to come down off them.
	local committed, denied
	-- A newly acquired target hears the rush before the lunge, even
	-- when it changes targets in the middle of a chase.
	if self.rushMemory ~= memory then
		self.rushMemory,self.rushedAt = memory,now
		self:footfall()
	end
	if now < (self.poise or 0) then
		-- It costs him nothing of what he heard. He does run, to where it was.
		memory.at = math.max(memory.at,now)
		self.motion:cancel()
		self.facing = Rules.turn(self.facing,Rules.direction(memory.point-point,self.facing),math.rad(260)*dt)
		return
	end
	if now-self.rushedAt >= Rules.Approach then committed, denied = self.combat:commit() end
	if committed then return end
	if self:planted() then
		self.motion:cancel()
		self.facing = Rules.turn(self.facing,Rules.direction(memory.point-point,self.facing),math.rad(200)*dt)
		return
	end
	local gap = Rules.flat(memory.point - point)
	local act = ctx.night and ctx.night.act or 1
	local speed = if act == 1 then Rules.Pursuit else Rules.Rush + act
	local cover=memory.cover
	if cover and (memory.point-cover.point).Magnitude>1 then
		memory.cover,cover=nil,nil
	end
	local near=gap.Magnitude<26 and math.abs(memory.point.Y-point.Y)<6
	if (not cover or not cover.opening and now>=cover.check)
		and (denied=="Lane blocked" or near and gap.Magnitude>Rules.Range and not self.physics:corridor(point,memory.point)) then
		cover={point=memory.point,check=now+.25,opening=self.combat:opening(point,memory.point)}
		memory.cover=cover
	end
	if cover and cover.opening then
		local to=cover.opening[1]-point
		local step=math.min(speed*dt,to.Magnitude)
		local at=if step>.01 then self.physics:step(point,point+to.Unit*step,nil,true,false,true) else nil
		if at then
			self.motion:cancel()
			self.position=at
			self.facing=Rules.direction(memory.point-at,self.facing)
			self:tap(speed)
			if step>=to.Magnitude then
				table.remove(cover.opening,1)
				if #cover.opening==0 then cover.opening,cover.ready=nil,true end
			end
			return
		end
		cover.opening=nil
	end
	if (not cover and gap.Magnitude < 6.8 or cover and cover.ready and gap.Magnitude<=Rules.Range) and math.abs(memory.point.Y-point.Y) <= 2.5 then
		self.facing = Rules.turn(self.facing,Rules.direction(gap,self.facing),math.rad(760)*dt)
		return
	end
	if self.motion:walk(self,memory.point,speed,dt) == "Blocked" then
		self.blocked += 1
		if not cover then
			if self.blocked >= 3 then self:withdraw("Abandon blocked route") else senses:lose() end
		end
	end
end

-- Something new to think about. Returns with a task that answers it.
local function consider(self,memory)
	self.following = memory
	if not memory then return end
	local now = self.ctx.now
	self.evidenceAt,self.echo = memory.at,memory.point
	self.vigil = nil
	local task = self.task
	if memory.room then
		if task and task.kind == "Siege" and task.room == memory.room then task.point = memory.point return end
		if not besiege(self,memory.room,memory.point) then self.senses.memory,self.following = nil,nil end
	elseif memory.locker then
		if task and task.kind == "Check" and task.row.id == memory.locker then
			-- Already outside. This only makes it surer.
			task.entered = task.entered or memory.entered
			self.senses.memory,self.following = nil,nil
			-- It had only pretended to go, and somebody has let out a breath.
			if task.leaving and check(self,task.row,true,task.after) then self.task.sure = true end
			return
		end
		local rows = self.ctx.hides and self.ctx.hides:list() or {}
		for _, row in rows do
			if row.id == memory.locker then
				if check(self,row,memory.entered) then return end
				break
			end
		end
		self.senses.memory,self.following = nil,nil
	else
		self.motion:cancel()
		self.waypoint,self.excluded,self.delay = nil,{},0
		self.task = {kind="Evidence", stage=if memory.lure then "Turn" else "Go", turnAt=now+.5, memory=memory}
	end
end

-- One thought, at most twenty a second.
function Hunter:prowl(dt)
	local now, senses, beats = self.ctx.now, self.senses, self.beats
	self.attend,self.skirt,self.feeling,self.muffled = nil,nil,nil,false
	senses.gentle = self.director:gentle(now-self.awakeAt)
	senses.ear = if self.task and self.task.waitUntil then self.task.row.id else nil
	beats:record()
	-- They made it into the light. It follows as far as the door.
	local tracked = senses.current
	if tracked and tracked.root and tracked.root.Parent and self.physics:protected(tracked.root.Position) then
		self.motion:cancel()
		senses:shelter(tracked)
		self.ctx.emit("CrawlerHiss",self.position)
	end
	self:brush()
	if senses:sample(self.position) then
		self.motion:cancel()
		self.ctx.emit("CrawlerHiss",self.position)
	end
	local caught = self.caught
	if caught then
		if now >= caught.untilAt then
			-- One careful step out of the loose line before he can sprint again.
			if now < caught.untilAt + .75 then dt *= .12 else self.caught = nil end
		else
			self.motion:cancel()
			self.attend, self.feeling = caught.point, caught.point
			self.facing = Rules.turn(self.facing,Rules.direction(caught.point-self.position,self.facing),math.rad(150)*dt)
			return
		end
	end
	local growl = self.growl
	if growl then
		if now >= growl.untilAt or senses.current then self.growl = nil
		else
			self.motion:cancel()
			self.attend, self.feeling = growl.point, growl.point
			self.facing = Rules.turn(self.facing,Rules.direction(growl.point-self.position,self.facing),math.rad(150)*dt)
			return
		end
	end
	-- Somebody still is in its way without its knowing it. That goes for anyone
	-- standing between it and the one it is after. What it finds with a hand it
	-- goes round, as long as it has not also just heard it breathe.
	local gap, out, silent = 9, self:exhaling(now,Rules.Forgive), false
	for slot=1,4 do
		local p = self.ctx.crew[slot]
		if not p or p == senses.current or senses.deaf or not senses:eligible(p) or senses:moving(p) then continue end
		local hush, last = Rules.quiet(p,now) or out, senses.heard[slot]
		if not hush and last and last.root == p.root and now-last.at <= Rules.Silence then continue end
		local d = p.root.Position-self.position
		if d.Magnitude < gap and math.abs(d.Y-1.4) < 3 then gap,self.skirt,silent = d.Magnitude,p.root.Position,hush == true end
	end
	if senses.current then
		-- They can seat the last fuse as he comes for the glass. It is still the same visit.
		if beats.row and self.ctx.presence and self.ctx.presence.sent == beats.row then
			senses.memory.firstVisit = true
		end
		beats:finish("Heard")
		self:pursue(dt,senses.current)
		return
	end
	if self:finale() then
		if self.position and self.task then tasks[self.task.kind](self,dt,self.task) end
		return
	end
	local memory = senses.memory
	if memory and now >= memory.expires then senses.memory,memory = nil,nil end
	if beats:drive(dt) then return end
	if senses.current then
		self:pursue(dt,senses.current)
		return
	end
	-- It may stand over somebody silent for a few seconds, never for longer
	-- than a pair of lungs. Then there is nothing here and it says so by going.
	if self.skirt and silent and gap < 6.5 then
		self.near += dt
		local task = self.task
		if self.near >= self.patience and not (task and (task.kind == "Leave" or task.kind == "Siege" or task.kind == "Loom"
			or task.kind == "Drag" or task.leaving)) then
			self.near,self.patience = 0,self.dice:between(3.7,3.95)
			self.nextListen = math.max(self.nextListen,now+7)
			senses.memory,self.following = nil,nil
			leave(self,"Nothing here",self.skirt)
		end
	else self.near = math.max(0,self.near-dt*.5) end
	memory = senses.memory
	if memory ~= self.following then consider(self,memory) end
	local task = self.task
	if task then tasks[task.kind](self,dt,task) else self:roam(dt) end
end

-- Shut in, asleep or half awake. It stays where it was put whatever the lamps
-- do, and only whoever put it there knows what waking it takes.
function Hunter:keep(mode,point,facing,spec)
	if self.mode == "Grip" then return false end
	local far = not self.position or (self.position-point).Magnitude > 6
	if self.position then
		self.combat:interrupt()
		self.combat.strike = nil
	end
	if far then appear(self,point,facing) else self.position = point end
	self.vigil = nil
	self.motion:cancel()
	self.senses:forget()
	clean(self)
	if facing then self.facing = Rules.direction(facing,self.facing) end
	self.held = {mode=mode, point=point, spec=spec, warm=0}
	self:transition(mode,"Held")
	return true
end

function Hunter:loose(point)
	local ear = self.held and self.held.ear
	self.held = nil
	-- Woken or let out, it is here. End the old departure as well as the rest.
	self.departAfter = nil
	local trip = self.ctx.afterKill
	if trip then trip.untilAt = math.min(trip.untilAt,self.ctx.real) end
	self.director:rouse()
	if point and (point-self.position).Magnitude > 6 then appear(self,point) else
		self.position = point or self.position
		self.senses:forget()
		settleIn(self)
	end
	self:transition("Prowl","Loose")
	-- Before anything else it finds out who is there.
	listen(self,self.dice:between(1.8,3),ear or self.position+self.facing*8)
end

local function tell(self,fn,...)
	if not fn then return end
	local ok, why = pcall(fn,...)
	if not ok then self.ctx.trace("BeatFault",tostring(why)) end
end

function Hunter:dwell(dt)
	local held, now = self.held, self.ctx.now
	local spec = held.spec
	self.beats:record()
	self.attend = if held.ear and now < held.earUntil then held.ear else nil
	for _, e in self.senses:overhear(self.position) do
		held.ear, held.earUntil = e.point, now + 2.5
		tell(self,spec.heard,e.kind,e.strength,e.point,e.person,e.cause)
		if self.held ~= held then return end
	end
	if held.mode == "Caged" and held.ear then face(self,held.ear,60,dt) end
	for slot=1,4 do
		local p = self.ctx.crew[slot]
		if not p or not p.connected or p.life ~= "Up" or not p.root or not p.root.Parent or p.hide then continue end
		local d = p.root.Position-self.position
		if Rules.flat(d).Magnitude > Rules.Bump or math.abs(d.Y-1.4) > 2.5 then continue end
		tell(self,spec.touched,p)
		if self.held ~= held then return end
	end
	if held.mode ~= "Sleep" then return end
	-- The one time that it minds a torch.
	local p = self.beats:beam()
	held.warm = if p then held.warm + dt else math.max(0,held.warm-dt)
	if p and held.warm >= .7-1e-6 then
		held.warm = 0
		tell(self,spec.warmed,p)
	end
end

-- The slot of whoever he is after, or on his way to where he last heard. Their own screen
-- tells them what to do about it. Once he is there and stands and listens he is after nobody.
function Hunter:quarry(): number?
	local senses, strike = self.senses, self.combat and self.combat.strike
	if not self.position or not senses or self.held or self.script then return nil end
	if strike then return strike.slot end
	if senses.current then return senses.current.slot end
	local memory = senses.memory
	if memory and memory.slot and not memory.arrived and not memory.room and not memory.locker
		and memory.expires > self.ctx.now and (memory.kind == "Lost" or memory.rush) then return memory.slot end
	return nil
end

function Hunter:listeningFromDucts()
	return not self.position or self.mode=="Retreat" or self.mode=="Recess"
		or (self.vigil and self.director:away())
end

function Hunter:tick(dt: number)
	if self.ctx.phase ~= "Active" then return end
	-- The last three minutes are HunterClimb's. It has no mind of its own in them.
	if self.script then self.script:tick(dt) return end
	local now = self.ctx.now
	self.nav:refresh()
	climbed(self)
	if self.ctx.night and (self.ctx.night.act or 1)>1 and self:listeningFromDucts() then
		for slot,p in self.ctx.crew do
			if p.connected and p.life=="Up" and not p.hide and p.root and p.root.Parent then
				self.senses:feet(p,nil)
			else self.senses.footsteps[slot]=nil end
		end
	end
	if self.id ~= 2 then self.beats:conduct() end
	local post = self.director:sample(self.position ~= nil or self.beats.over ~= nil)
	if post then self:wake(post) end
	if not self.position then self.beats:travel() end
	if not self.position then return end
	lungs(self)
	if self.held then
		if now + 1e-6 >= self.nextWalk then
			local step = math.clamp(now - (self.lastWalk or (now - dt)),0,.1)
			self.lastWalk,self.nextWalk = now,now+.05
			self:dwell(step)
		end
		if self.position then self:publish() end
		return
	end
	if self.mode ~= "Grip" and self.physics:protected(self.position) then self:withdraw("Ward") end
	if self.director.duct and self.mode~="Retreat" and self.mode~="Recess" and not self:busy() then
		investigateDuct(self)
	end
	self.combat:update()
	if self.combat.warned then self.combat:warning(dt) end
	if not self.position then return end
	if self.combat.strike or self.combat.warned then
		self:publish()
		self.nextWalk = now
		return
	end
	if recovery[self.mode] then
		if now < self.endAt then
			reel(self,dt)
			self:publish()
			return
		end
		if self.laterRetreat then self:withdraw(if self.hurt then "Hurt" else "Pressure rest")
		elseif self.mode == "Miss" then
			clean(self)
			self:transition("Prowl","Back on its feet")
		elseif self.mode == "Down" and self.vigil then
			clean(self)
			self.task = Vigil.task(self)
		else
			-- It missed. Before anything else it stands and listens for them.
			clean(self)
			listen(self,self.dice:between(1.6,2.6),self.lostAt)
		end
	end
	-- Finish the vigil before opening a fresh hunt. During this time the
	-- same ear that listens from the ducts keeps track of new mistakes.
	if self.director:away() and self.departAfter then
		if now<self.departAfter and self.vigil and self.task and self.task.kind=="Loom" then
			Vigil.loom(self,dt,self.task)
			self:publish()
			return
		end
		self:withdraw("Left the body")
	end
	if self.director:resting() and not self.beats.row and self.mode ~= "Retreat" and self.mode ~= "Recess" then
		self:withdraw("Pressure rest")
	end
	if now + 1e-6 >= self.nextWalk then
		local step = math.clamp(now - (self.lastWalk or (now - dt)),0,.1)
		self.lastWalk,self.nextWalk = now,now+.05
		if self.mode == "Retreat" or self.mode == "Recess" then self:retreat(step)
		else self:prowl(step) end
		-- Whatever it has decided to stand and do, it gets up to do it.
		if self.position then self:planted() end
	end
	if self.position then self:publish() end
end

function Hunter:felled(p)
	if self.script then return end
	Vigil.begin(self,p)
	local ctx=self.ctx
	if not ctx.losses or not ctx.night or not ctx.night.act or not ctx.real then return end
	local act=ctx.night.act
	local last=ctx.losses[p.userId]
	local repeated=last and last.room==p.room and last.cause==p.cause
	ctx.losses[p.userId]={room=p.room,cause=p.cause}
	-- Long enough to walk back to it and take hold again. Where most of the work is a hand on
	-- something quiet this is shorter, or half of an act would be done with nobody about.
	local interval=if act==2 then 75 elseif act==4 then 120 elseif act==3 or act==5 then 105 else 165
	if repeated then interval=math.max(interval,150) end
	-- With a friend still up they are back in twenty seconds. The long quiet is for a crew that
	-- begins again. This is enough to walk back to what was dropped, and no death is worth it.
	for _,q in ctx.crew do
		if q~=p and q.connected and q.life=="Up" and q.root and q.root.Parent then interval=math.min(interval,FRIEND) break end
	end
	local before=ctx.afterKill
	local kills=if before and before.act==act then before.kills+1 else 1
	ctx.afterKill={act=act,kills=kills,untilAt=ctx.real+interval,quietUntil=ctx.real+6,loudAt=ctx.real+75}
	if act==3 and ctx.night.size==1 then
		local night=ctx.night
		local trip=ctx.afterKill
		if night.facts.code and not night.facts.glass and not repeated then
			-- One quiet crossing from the lift through Medical to the rack.
			trip.untilAt=ctx.real+150
			trip.goal="glass"
		elseif not night.facts.digits and night.openAt and ctx.now-night.openAt>=90 then
			-- Still looking for the set a minute and a half after Dispatch.
			trip.lostSet=true
		end
	end
	self.departAfter=ctx.now+4
	self.director.summoned,self.beats.call=nil,nil
end

-- Leaving is not the same as gone. It passes people in the dark on its way out,
-- and whoever makes a sound beside it has called it back.
function Hunter:turnsBack(pos,range,kind,slot)
	local ctx,director=self.ctx,self.director
	if not director or not self.position or self.hurt or self.held or self.dismissed then return false end
	if self.mode~="Retreat" and self.mode~="Recess" then return false end
	local night=ctx.night
	if not night or (night.act or 1)<2 or not night:admits() then return false end
	local trip=ctx.afterKill
	if trip and trip.act==night.act and ctx.real<=trip.quietUntil then return false end
	local gap=pos-self.position
	if math.abs(gap.Y)>8 or not director:turns(range,kind,slot,gap.Magnitude) then return false end
	self.physics:refresh()
	if self.physics.global or self.physics:protected(self.position) or self.physics:protected(pos) then return false end
	if trip and trip.act==night.act then trip.untilAt=math.min(trip.untilAt,ctx.real) end
	director.duct,director.goneUntil,self.departAfter=nil,0,nil
	director:rouse()
	resume(self,"Called back")
	return true
end

function Hunter:noise(pos: Vector3,range: number,kind: string,slot: number?,source: string?)
	if self.script then return end
	if slot and self.senses then self.senses:tally(slot,range) end
	if self:listeningFromDucts() and not self:turnsBack(pos,range,kind,slot) then
		if self.director then self.director:hear(pos,range,kind,slot,source) end
		return
	end
	if self.combat.strike then return end
	self.nav:refresh()
	if self.physics.global then return end
	self.senses:noise(self.position,pos,range,kind,slot,source)
end

function Hunter:shove(p,aim: Vector3) return self.combat:shove(p,aim) end
function Hunter:revive(p,target) return self.combat:revive(p,target) end
function Hunter:stun(seconds: number?) return self.combat:stun(seconds or 2.5,false) end
function Hunter:struggle(p) return self.combat:struggle(p) end
function Hunter:release(reason: string?) return self.combat:release(reason or "Counter") end
function Hunter:guardRescue(p,target)
	self.director:guard(p,target)
	if self.peer then self.peer.director:guard(p,target) end
end

function Hunter:worked(p)
	if p.revivedAt and p.immuneUntil > self.ctx.now then
		p.immuneUntil = math.min(p.immuneUntil, math.max(self.ctx.now,p.revivedAt + 1))
		p.revivedAt = nil
	end
end

return Hunter
