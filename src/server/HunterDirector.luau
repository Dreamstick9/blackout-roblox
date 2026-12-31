--!nonstrict
-- Admits the one resident there is. It can spend one opportunity on a legal
-- arrival, never force a hearing or pick a victim. The long night says when the
-- first one may be. A rehearsal without a night keeps its own clock, and may
-- have two of them on one tension curve.
local Rules = require(script.Parent.HunterRules)
local Director = {}
Director.__index = Director
-- Two posts x two heights x four eyes. Leave the rest of the optical
-- budget for the encounter. A delayed Heartbeat never drains a backlog.
local BATCH, SPACING, MAX_GAP = 2, .06, 1.15
local ALONE, LATEST, SECOND = 45, 75, 40
-- After a fuse is found the building goes quiet for this long. Then it is loose.
local LULL_FROM, LULL_TO, FAR = 40, 60, 70
-- It should be heard coming for a dozen seconds, whatever was asked of it.
local CALLED, LIFTED = 150, 50
-- Seconds in each stage, and how many walking studs the patrol keeps from
-- the crew while it lasts.
local stages = {
	Calm = {16,28,58,"Build"},
	Build = {30,46,46,"Hunt"},
	Hunt = {42,60,34,"Calm"},
}

local function tension(ctx)
	local t = ctx.tension
	if not t then
		local dice = Rules.dice((ctx.seed or 0)*3 + (ctx.epoch or 0)*29 + 11)
		t = {stage="Calm", since=ctx.now, span=dice:between(16,28), menace=0, run=0, restUntil=0, dice=dice}
		ctx.tension = t
	end
	return t
end

function Director.new(ctx, nav, id)
	return setmetatable({
		ctx=ctx, nav=nav, id=id or 1, tension=tension(ctx), hiddenSince={}, nextCheck=0, nextOffer=0,
		checked={}, observers={}, cursor=1, remaining=0, nextBatch=0,
		arrival=false, warnAfter=0, grantAfter=0,
		warned={}, unguarded={}, visit=0, charging=false, grabs=0, goneUntil=0,
	},Director)
end

local function awake(p)
	return p and p.connected and p.root and p.root.Parent and p.life == "Up"
end

local function enter(t, stage, now)
	t.stage, t.since = stage, now
	local row = stages[stage]
	if row then t.span = t.dice:between(row[1],row[2]) end
end

-- It goes away, and whoever is left gets to hear an empty building. Somebody
-- caught alone has that coming, and so has a crew that has just finished
-- something or begun again. Nobody buys it with a friend.
function Director:rest(seconds)
	local t, now = self.tension, self.ctx.now
	local untilAt = now + (seconds or Rules.Alone[1])
	if t.stage ~= "Rest" then enter(t,"Rest",now) else untilAt = math.max(untilAt,t.restUntil) end
	t.restUntil = untilAt
	t.closeSince = nil
	t.menace, t.run = 0, 0
end

-- Not resting, and not in the building either.
function Director:gone(seconds)
	self.goneUntil = math.max(self.goneUntil,self.ctx.now + seconds)
	table.clear(self.hiddenSince)
end

-- An empty floor after a kill. Keep the interval through a lift restart,
-- measured on the session clock because the act clock resets on a wipe.
function Director:away()
	local ctx=self.ctx
	local trip=ctx.afterKill
	return trip and ctx.night and ctx.night.act==trip.act and ctx.real<trip.untilAt
		and not (trip.goal and ctx.night.facts[trip.goal])
end

-- Distant sounds tell it where the work was, never which player made it.
-- Ordinary footsteps need a sustained walk, and fade between trips.
local clang={Wind=true,Gasp=true,Clink=true,Bang=true,Smash=true,Decoy=true,CaseAlarm=true}
local function loud(kind,range)
	return clang[kind] or range>=40
end

-- The bell in the cage is what they came back down to do, and it has always gone too
-- far off to hear one that soon. Once it has had as many of them in this act as there
-- are, and one more, it knows that sound and where it comes from, and turns round for it.
local function baited(ctx,trip,point,kind)
	local night=ctx.night
	local cage=kind=="Decoy" and trip.act==4 and trip.kills>(night.size or 1) and ctx.real>=trip.quietUntil and night.cage
	return cage and cage.phase=="Open" and cage:inside(point,.4)
end

function Director:hear(point,range,kind,slot,source)
	local ctx=self.ctx
	if not ctx.night or (ctx.night.act or 1)<2 or range<=0 then return end
	local now=ctx.now
	if kind=="Step" and source~="Band" then
		local p=slot and ctx.crew[slot]
		if p and p.crouch then return end
		if range<100 and not (p and p.sprint and (p.speed or 0)>16) then
			self.walk=if now-(self.stepAt or -10)>2 then 1 else self.walk+1
			self.stepAt=now
			if self.walk<12 then return end
			self.walk=0
		end
		if range>=100 and ctx.afterKill and ctx.afterKill.act==ctx.night.act
			and (ctx.night.act>2 or ctx.night.facts and ctx.night.facts.third1) then
			-- A sprint after the first ratchet gives away the crew's fresh trail.
			-- Keep the vigil and departure, then follow the noise.
			local trip=ctx.afterKill
			trip.untilAt=math.min(trip.untilAt,trip.quietUntil)
			if trip.searchUntil and ctx.real<trip.searchUntil then self:rouse() end
		end
	elseif loud(kind,range) then
		-- Earlier noise is remembered, but only a new mistake ends the break.
		local trip=ctx.afterKill
		if trip and trip.act==ctx.night.act and trip.loudAt and (ctx.real>=trip.loudAt or baited(ctx,trip,point,kind)) then
			trip.untilAt=math.min(trip.untilAt,ctx.real)
			-- A hand winding the torch still leaves a trail. A gasp or a
			-- full-volume mistake also interrupts the restart immediately.
			if trip.searchUntil and ctx.real<trip.searchUntil and (range>=40 or kind=="Gasp") then
				self:rouse()
			end
		end
	elseif not (kind=="Drop" and range>=24) then
		return
	end
	local call=self.duct
	if not call then
		call={beat=0}
		self.duct=call
	end
	-- An unbroken run updates the destination without resetting the approach.
	if not call.point or range>=call.range or now-call.latest>3 then
		call.point,call.range,call.latest,call.source=point,range,now,source
	end
end

-- Would it turn round for this on its way out? The same sounds that carry up
-- the ducts, and close by an ordinary upright step as well.
function Director:turns(range,kind,slot,distance)
	local p=slot and self.ctx.crew[slot]
	if kind=="Step" then
		if p and p.crouch then return false end
		return range>0 and distance<=(if range>=100 then 16 else 8)
	end
	return distance<=16 and loud(kind,range) and range>=distance
end

function Director:approach()
	local ctx,call=self.ctx,self.duct
	if not call then return end
	local now=ctx.now
	if self:away() or self:resting() or now<(self.recoilUntil or 0) then
		call.due,call.beat=nil,0
		return
	end
	if not call.due then
		call.due=now+4
		self.nextOffer,self.goneUntil=0,0
	end
	if call.beat<4 and now>=call.due-4+call.beat then
		call.beat+=1
		ctx.emit("Overhead",call.point+Vector3.yAxis*9,tostring(call.beat))
	end
end

function Director:summon(point, seconds)
	if self:away() then return false end
	if self.duct then return false end
	if self.ctx.night and not self.ctx.night:admits() then return false end
	self.summoned = {point=point, untilAt=self.ctx.now + seconds}
	self.goneUntil, self.nextOffer, self.grantAfter = 0,0,0
	self:rouse()
	return true
end

-- Whatever rest it was having is over.
function Director:rouse()
	if self.tension.stage == "Rest" then enter(self.tension,"Build",self.ctx.now) end
end

-- The winch, or whoever is calling, is louder than any rest.
function Director:called()
	return self.charge ~= nil or self.summoned ~= nil
end

function Director:resting()
	return self.tension.stage == "Rest" and not self:called()
end

function Director:distance()
	local row = stages[self.tension.stage]
	return if row then row[3] else 58
end

function Director:gentle(age)
	return self.visit == 1 and age < 30 and self.tension.stage == "Calm" and not self:called()
end

-- One clock for both residents. Whichever ticks first advances it.
function Director:pace(now)
	local t, ctx = self.tension, self.ctx
	if now < (t.nextAt or 0) then return end
	local dt = math.min(1,now-(t.at or now))
	t.at, t.nextAt = now, now + .25
	if t.stage == "Rest" then
		if now >= t.restUntil then enter(t,"Calm",now) end
		return
	end
	local nearest, chasing, here = math.huge, false, false
	for i = 1, 2 do
		local h = if i == 1 then ctx.hunter else ctx.second
		if not h or not h.position or h.mode == "Retreat" or h.mode == "Recess" then continue end
		here = true
		chasing = chasing or h.mode == "Chase" or h.mode == "Plant" or h.mode == "Lock"
		for _, p in ctx.crew do
			if awake(p) then nearest = math.min(nearest,(p.root.Position-h.position).Magnitude) end
		end
	end
	if not here then t.since, t.menace, t.run, t.closeSince = now, 0, 0, nil return end
	-- A quiet crew can wait out a search. Count time within earshot,
	-- never interrupt a strike, a rescue or somebody else's scene.
	local h = ctx.hunter
	if nearest > 36 or not ctx.night or (ctx.night.act or 1) < 2 or self:called() then
		t.closeSince = nil
	else
		t.closeSince = t.closeSince or now
		if now-t.closeSince >= 34 and not chasing and not h:busy() and not h.vigil
			and not h.held and not h.beats:active() then
			self:rest(12)
			return
		end
	end
	t.run = if chasing then t.run + dt else math.max(0,t.run-dt*.5)
	local rate = if chasing then .05 elseif nearest < 48 then .004 + .02*(1-nearest/48) else -.008
	t.menace = math.clamp(t.menace + rate*dt,0,1)
	local age = now - t.since
	if t.stage == "Hunt" then
		if age >= t.span and not chasing then t.menace = .1 enter(t,"Calm",now) end
	elseif age >= t.span or t.menace > (if t.stage == "Calm" then .4 else .75) then
		enter(t,stages[t.stage][4],now)
	end
end

function Director:observed(point)
	for _, p in self.ctx.crew do
		if not (p.connected and p.life~="Dead" and p.root and p.root.Parent) then continue end
		local eyes = p.root.Position + Vector3.yAxis * 1.5
		if self.nav.physics:sight(eyes,point) or self.nav.physics:sight(eyes,point + Vector3.yAxis * 1.3) then
			return true
		end
	end
	return false
end

-- The night knows what has been found and how loudly. Without one, nobody meets
-- it in the first three quarters of a minute, or before the crew has seen a
-- second dark room. Standing in the bay does not put it off for ever.
function Director:eligible(now)
	if self.arrival then return true end
	local night = self.ctx.night
	if night then
		local open, since = night:admits()
		if open and not self.lull then
			self.lull = (since or now) + (if since and since > 0 then self.tension.dice:between(LULL_FROM,LULL_TO) else 0)
		end
		self.arrival = self:called() or (open and (self.duct~=nil or now >= self.lull))
		return self.arrival
	end
	for _, p in self.ctx.crew do
		if awake(p) and p.room ~= "" and p.room ~= "L09" then
			if self.firstRoom and self.firstRoom ~= p.room then self.explored = true end
			self.firstRoom = self.firstRoom or p.room
		end
	end
	self.arrival = now >= LATEST or (now >= ALONE and self.explored == true) or self:called()
	return self.arrival
end

function Director:validPost(post)
	local ctx, nav = self.ctx, self.nav
	if self.peer and self.peer.position and (post.point-self.peer.position).Magnitude<32 then return false end
	if post.room == "L09" or post.gate or not nav:usable(post) then return false end
	if ctx.grid.pending and ctx.grid.pending.room == post.room then return false end
	if self.duct and nav.physics:protected(post.point) then return false end
	if not nav.physics:fitted(post.point) or not nav.physics:support(post.point) then return false end
	local first = ctx.night and self.visit == 0 and not self:called()
	local least = if first then FAR elseif self.summoned then 28 else 36
	local nearest, limit = math.huge, if self.duct or self:called() then 230 elseif first then 200 else 140
	for _, p in ctx.crew do
		if not (p.connected and p.life~="Dead" and p.root and p.root.Parent) then continue end
		if p.room == post.room and p.room ~= "" then return false end
		local point = p.root.Position - Vector3.yAxis * 1.4
		local min = if p.life == "Down" then 24 else math.min(least,48)
		if (post.point - point).Magnitude < min then return false end
		if awake(p) then
			local distance = nav:distance(post.point,point,"All",false,limit)
			nearest = math.min(distance, nearest)
		end
	end
	return nearest >= least and nearest <= limit
end

-- Whichever of them is the right walk away from where it is wanted.
function Director:nearest(candidates, work)
	local point = work or (if self.summoned then self.summoned.point else self.ctx.car and self.ctx.car.CFrame.Position)
	local near = point and self.nav:connect(self.nav.physics:support(point) or point,"All")
	if not near then return nil end
	local want = if work and self.duct then 0 elseif work then 24 elseif self.summoned then self.summoned.want or CALLED else LIFTED
	local costs = self.nav:solve(near,nil,"All")
	local best, score
	for _, n in candidates do
		local off = costs[n] and math.abs(costs[n]-want)
		if off and (not score or off < score) then best,score = n,off end
	end
	return best
end

local function offer(self, now, real)
	local ctx = self.ctx
	local eligible = self:eligible(now)
	local down = 0
	for _, p in ctx.crew do
		if p.connected and p.life == "Down" then down += 1 end
	end
	if self:away() or not eligible or down > 1 or self:resting() then return nil end
	if self.duct and not self.charge then
		if not self.duct.due or now<self.duct.due then return nil end
	elseif not self:called() then
		if now < self.grantAfter or now < self.nextOffer or now < self.goneUntil then return nil end
		-- A second one is something the crew finds out about later.
		local first = self.peer
		if self.id == 2 and self.visit == 0
			and not (first and first.position and now - (first.awakeAt or now) >= SECOND) then return nil end
	end
	if self.nav.physics.global then return nil end
	local candidates = {}
	for _, n in self.nav.posts do
		if not self.hiddenSince[n] or now - self.hiddenSince[n] < 2
			or real - self.checked[n] > MAX_GAP then continue end
		if self:validPost(n) then
			if n.start and self.visit == 0 and not ctx.night then candidates = {n} break end
			table.insert(candidates,n)
		end
	end
	if #candidates == 0 then
		self.nextOffer = now + 3
		ctx.trace("CrawlerOffer","No hidden dark post with approach clearance")
		return nil
	end
	local post = candidates[1]
	local lottery
	local wanted
	if self.duct and not self.charge then
		wanted=self:nearest(candidates,self.duct.point)
		if not wanted then return nil end
	elseif self:called() then
		wanted=self:nearest(candidates)
	elseif ctx.night and (ctx.night.act or 1) > 1 and ctx.beats and ctx.beats.work then
		local work = ctx.beats:work()
		if work then wanted = self:nearest(candidates,work) end
	end
	if wanted then post = wanted
	elseif #candidates > 1 then
		-- Only commit the seeded draw when the current-eye check passes.
		lottery = if ctx.random.Clone then ctx.random:Clone() else ctx.random
		local offset = lottery:NextInteger(1,#candidates)
		for i = 1,#candidates do
			post = candidates[(offset + i - 2) % #candidates + 1]
			if post ~= self.lastPost and post ~= self.beforeLast then break end
		end
	end
	-- Never materialize from cached sight. Use this batch exclusively for
	-- the chosen post and fail closed if any eye can see it right now.
	if self:observed(post.point) then
		self.hiddenSince[post] = nil
		self.nextOffer = now + 3
		ctx.trace("CrawlerOffer","Post visible at admission " .. post.id)
		return nil, true
	end
	if lottery then ctx.random = lottery end
	self.beforeLast, self.lastPost = self.lastPost, post
	self.visit += 1
	table.clear(self.hiddenSince)
	ctx.trace("CrawlerOffer","Admit " .. post.id)
	return post
end

function Director:sample(hasResident)
	local now, ctx = self.ctx.now, self.ctx
	local shift = ctx.shift
	local fed = ctx.grid.primary == "L09"
	-- It starts for the bay when the lever goes over, with or without the feed.
	-- One that has been charging and lost it is not worth waiting for.
	if not shift.armed then self.spent = nil elseif fed then self.spent = false end
	local coming = ctx.grid.pending and ctx.grid.pending.room == "L09"
	local charging = shift.armed == true and (fed or coming or self.spent == nil)
	if self.charging and not charging then
		self.spent = true
		self.grantAfter = math.max(self.grantAfter,now+5)
	end
	-- The winch is louder than any death. Whoever it killed before the lever
	-- went over buys the rest a few seconds, and never an empty ride.
	local trip = ctx.afterKill
	if charging and not self.charging and trip then trip.untilAt = math.min(trip.untilAt,math.max(trip.quietUntil,ctx.real)) end
	self.charging = charging
	self.charge = if ctx.finaleDark then math.huge
		elseif charging then (if shift.started then now-shift.started else 0) else nil
	if self.charge then self:rouse() end
	if self.summoned and now >= self.summoned.untilAt then self.summoned = nil end
	-- A crew coming back to something it has already begun gets time to walk there.
	if not self.begun then
		self.begun = true
		local night = ctx.night
		if night and ((night.mercy or 0) > 0 or (night.act or 1) > 1) then
			-- The same door can intercept the same carrier on every restart.
			-- After two losses, allow one more crossing before the next patrol.
			local rest = Rules.Restart
			-- A long failed search buys time to find the set on retry.
			-- Powering it can still bring him to the door for the call.
			if trip and trip.act==night.act and trip.lostSet then
				rest=90
				trip.searchUntil=ctx.real+rest
			end
			if night.act == 3 and (night.mercy or 0) >= 2 and night.facts.code and not night.facts.glass then
				-- A slow trip from the lift through Medical to the rack can
				-- take over two minutes. Reserve that long only after a third loss.
				rest += if night.mercy == 2 then 32 else 130
			end
			self:rest(rest)
		end
	end
	self:pace(now)
	self:approach()
	if hasResident then
		if now >= self.nextCheck then self.nextCheck = now + 1 end
		return nil
	end
	-- Session may cut one Heartbeat at several gameplay deadlines. Its
	-- real clock advances once, even when the shift clock advances often.
	local real = ctx.real or now
	if real < self.nextBatch or (now < self.nextCheck and self.remaining == 0) then return nil end
	self.nextBatch = real + SPACING
	for slot = 1, 4 do
		local p = ctx.crew[slot]
		local root = if p and p.connected and p.root and p.root.Parent then p.root else nil
		if root ~= self.observers[slot] then
			table.clear(self.hiddenSince)
			self.observers[slot] = root
		end
	end
	local posts = self.nav.posts
	if now >= self.nextCheck then
		self.nextCheck = now + 1
		self.remaining = #posts
		local post, refused = offer(self,now,real)
		if post then self.remaining = 0 return post end
		if refused then return nil end
	end
	for _ = 1, math.min(BATCH,self.remaining) do
		local n = posts[self.cursor]
		self.cursor = self.cursor % #posts + 1
		self.remaining -= 1
		if self:observed(n.point) then
			self.hiddenSince[n] = nil
		elseif not self.hiddenSince[n] or real - self.checked[n] > MAX_GAP then
			self.hiddenSince[n] = now
		end
		self.checked[n] = real
	end
	return nil
end

function Director:canWarn(slot)
	local now = self.ctx.now
	if self.peer and now < (self.peer.director.warned[slot] or -math.huge)+6 then return false end
	return now >= self.warnAfter and now >= (self.warned[slot] or -math.huge) + .5
end

function Director:warn(slot)
	self.warned[slot] = self.ctx.now
end

function Director:guard(helper, patient)
	if self.ctx.standing() ~= 1 or not awake(helper) or not patient or patient.life ~= "Down" then return end
	if self.unguarded[patient.slot] then return end
	self.unguarded[patient.slot] = true
	self.warnAfter = math.max(self.warnAfter,self.ctx.now + 4)
end

function Director:recover(result, slot, observedAt)
	local now = observedAt or self.ctx.now
	if result == "Down" then self.unguarded[slot] = nil end
	self.warnAfter = math.max(self.warnAfter,now + (if result == "Down" then .4 else .15))
	return false
end

function Director:retire()
	self.nextOffer = math.max(self.nextOffer, self.ctx.now + 3)
	table.clear(self.hiddenSince)
end

return Director
