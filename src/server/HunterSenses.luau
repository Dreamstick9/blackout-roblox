--!nonstrict
-- It has no eyes. A person exists here only as a sound that reached the ear
-- or a body against the skin. A thrown object supplies a place and never the
-- hand which threw it.
local Rules = require(script.Parent.HunterRules)
local Senses = {}
Senses.__index = Senses
local up = Vector3.yAxis

-- What the receipt says gave somebody away. Anything else is work.
local causes = {Breath="Breathed", Gasp="Gasped", Wind="Wound", Ask="Asked", Impact="Threw",
	Decoy="Threw", Touch="Touched", Shove="Touched", Hide="Hid"}
-- These belong to the thing that makes them, whoever has a hand on it. It goes
-- to the drawer. Standing somewhere else by then is the whole trick.
local work = {Haul=true, Machine=true, Wheel=true, Bang=true}

function Senses.new(ctx, nav)
	return setmetatable({
		ctx=ctx, nav=nav, footsteps={}, lungs={}, inside={}, emissions={}, impacts={},
		queue={}, heard={}, lastNotice={}, noticeRoot={}, since=0, lease=0, keen=0,
		squares={}, stood={}, din={}, visits={}, came={}, spare={},
	}, Senses)
end

-- What a sound has to be worth at the ear. The pumps raise it, and so does a
-- wheel turning beside its head.
function Senses:need(here)
	local cover = self.ctx.cover
	local level = cover and cover(here)
	return if type(level) == "number" then math.max(Rules.Hearing,level) else Rules.Hearing
end

-- One it has walked behind for half the building it can pick out for a while
-- from much further off than anybody else.
function Senses:fix(p, cause, seconds)
	local now, last = self.ctx.now, self.memory
	self.current, self.since, self.lease, self.opener = p, now, now + 2, cause
	self.sound, self.aside, p.given = nil, nil, cause
	self.fixed = {slot=p.slot, untilAt=now + seconds}
	self.memory = {kind="Heard", point=last and last.point or p.root.Position - up*1.4, at=now, expires=math.huge,
		strength=last and last.strength or Rules.Hearing, slot=p.slot, id="Heard/"..p.slot, emitter="Crew/"..p.slot}
end
function Senses:strain(slot)
	local fixed = self.fixed
	return if fixed and fixed.slot == slot and self.ctx.now < fixed.untilAt then 30 else 0
end

-- Its own out-breath, at an instant, with a little forgiven at either end.
function Senses:covered(at)
	return self.actor ~= nil and self.actor:exhaling(at,Rules.Forgive)
end

-- The loudest thing each of them has done, second by second, for half a minute.
function Senses:tally(slot, range)
	local second = math.floor(self.ctx.now)
	local row = self.din[slot]
	if not row then row = {} self.din[slot] = row end
	local cell = second % 30
	local old = row[cell]
	if not old or old.at ~= second then row[cell] = {at=second, range=range}
	elseif range > old.range then old.range = range end
end
function Senses:loudness(slot)
	local best, sum = 0, 0
	for _, cell in self.din[slot] or {} do
		if self.ctx.now - cell.at > 30 then continue end
		best, sum = math.max(best,cell.range), sum + cell.range
	end
	return best + sum/1e4
end

function Senses:forget()
	self.current, self.memory, self.sound, self.opener, self.aside, self.fixed = nil, nil, nil, nil, nil, nil
	self.lease = 0
	table.clear(self.footsteps)
	table.clear(self.emissions)
	table.clear(self.impacts)
	table.clear(self.queue)
	table.clear(self.heard)
	table.clear(self.lastNotice)
	table.clear(self.noticeRoot)
end

-- He walks to where a sound was, and they are standing there. Then it was the sound
-- that gave them away and not his elbow, for as long as he may still be on his way.
local TRACE=10
function Senses:trace(p)
	local row = self.came[p.slot]
	if row and row.root == p.root and self.ctx.now - row.at <= TRACE then return row.cause end
	return nil
end
-- And if he has only walked into them, nothing they do counts until then.
function Senses:excuse(p, seconds)
	self.spare[p.slot] = {root=p.root, untilAt=self.ctx.now + seconds}
	self.queue[p.slot], self.heard[p.slot] = nil, nil
end
function Senses:excused(p)
	local row = self.spare[p.slot]
	return row ~= nil and row.root == p.root and self.ctx.now < row.untilAt
end

local function present(p)
	return p and p.connected and not p.rejoining and p.root and p.root.Parent and p.life == "Up"
end

-- Somebody it could take hold of. Anyone standing can still be heard.
function Senses:eligible(p)
	if not present(p) or p.hide or p.immuneUntil > self.ctx.now or self:excused(p) then return false end
	-- Sharing the rim brings both bodies within the ordinary touch radius.
	-- The other crew and anyone who steps away are still fair game.
	local visit=self.actor and self.actor.beats and self.actor.beats.row
	if visit and visit.rim and p.hold and p.hold.id=="Crank" then return false end
	-- The other resident can search the same room, but must choose a
	-- different body while its partner tracks or has committed to one.
	local b = self.peer
	if b and ((b.combat.strike and b.combat.strike.player == p) or
		(b.mode == "Chase" and b.senses.current == p)) then return false end
	return not self.nav.physics:protected(p.root.Position)
end

-- Keep the bedside noise budget and the two teaching fuses separate.
local function huntingAct(self)
	local held = self.actor and self.actor.held
	if held and held.mode == "Sleep" then return 1 end
	return self.ctx.night and self.ctx.night.act or 1
end

local function carrying(self,range,need)
	if need >= 20 and huntingAct(self) > 1 then
		-- At most half the ordinary distance beyond the hearing threshold.
		return math.min(range,need + (range-Rules.Hearing)*.5)
	end
	return range
end

local function causeOf(kind, range, source, p)
	if kind == "Step" then return if range > 40 then "Ran" else "Walked" end
	if source and string.sub(source,1,6) == "Rattle" then
		return if p and p.sprint and (p.speed or 0) > 16 then "Ran" else "Walked"
	end
	-- Neither of them was thrown by anybody: a can that a boot has found, and the set of
	-- somebody who is dead, opening on a belt.
	if source and string.match(source,"^Can%d+$") then return "Kicked" end
	if source == "DeadSet" then return "SetOpened" end
	return causes[kind] or "Worked"
end

local function square(point)
	return string.format("%d/%d/%d",point.X//Rules.Square,(point.Y+2)//6,point.Z//Rules.Square)
end

-- With its face against a thing that moves, there is a hand on it, and at the
-- other end of the hand there is somebody.
local function operator(self, here, source, id)
	if not id or (source - here).Magnitude > Rules.Close then return nil end
	local best, nearest
	for slot=1,4 do
		local p = self.ctx.crew[slot]
		if not present(p) or not p.hold or p.hold.id ~= id then continue end
		local d = (p.root.Position - here).Magnitude
		if not nearest or d < nearest then best,nearest = p,d end
	end
	return best
end

-- Only sounds that actually reached the ear. A continuous rattle counts
-- once. Keep one detour, with neither a victim nor a licence to strike.
local function remember(self, point, kind, id)
	local ctx = self.ctx
	if not ctx.night or (ctx.night.act or 1) < 2 then return end
	local key, locker
	if kind == "Step" then key = square(point)
	elseif kind == "Hide" and id then key, locker = id, id
	elseif work[kind] or kind == "Decoy" or kind == "Impact" or kind == "Ask" then
		key = ctx.roomAt(point)
		if key == "" then return end
	else return end
	local now = ctx.now
	if now >= (self.sweepAt or 0) then
		self.sweepAt = now + 20
		for place, at in self.visits do
			if now-at > 90 then self.visits[place] = nil end
		end
	end
	local last = self.visits[key]
	self.visits[key] = now
	if last and now-last >= 12 and now-last <= 90 then
		self.detour = {point=point, locker=locker, at=now, act=ctx.night.act}
	end
end

function Senses:recall()
	local row = self.detour
	self.detour = nil
	if row and self.ctx.now-row.at <= 45 and self.ctx.night and self.ctx.night.act == row.act then return row end
	return nil
end

-- Every sound passes the acoustic graph. One made at a crew member's own
-- body can start a hunt. Everything else is only somewhere to go and look.
function Senses:noise(here, source, range, kind, slot, instanceId, gait)
	-- His own hand is making the same noise on the crank. Other sounds still count.
	local visit=self.actor and self.actor.beats and self.actor.beats.row
	if visit and visit.rim and instanceId=="Crank" and kind=="Haul" then return end
	local now = self.ctx.now
	if range <= 0 then return end
	local p = slot and self.ctx.crew[slot]
	local cause = gait or causeOf(kind,range,instanceId,p)
	local act = huntingAct(self)
	if act > 1 then
		if kind == "Haul" and range >= 40 or kind == "Gasp" or kind == "Wind"
			or kind == "Drop" and range >= 24 or kind == "Impact" and range >= 24 then
			range = math.max(range,62+act*3)
		end
		-- A loud walk still leaves a walking rhythm.
		if not gait and kind == "Step" and range > 40 and range < 100 then cause = "Walked" end
	end
	if (kind == "Gate" or kind == "GateBlocked") and self.ctx.night and (self.ctx.night.act or 1) > 1 then
		range += 14
	end
	if slot then self:tally(slot,range) end
	if self.deaf then return end
	-- Listening for one thing in particular. A number is how hard.
	if self.only then
		local extra = self.only(kind,range)
		if not extra then return end
		if type(extra) == "number" then range += extra end
	else range += self:strain(slot) end
	local need = self:need(here)
	range = carrying(self,range,need)
	if range < need or (source - here).Magnitude > range - need + .001 then return end
	local distance = self.nav:distance(here,source,"All",true,range - need)
	local strength = range - distance
	if strength < need then return end
	remember(self,source,kind,instanceId)
	-- Heard, whatever it was they did. It is what they did if he finds them there.
	if present(p) and not self:excused(p) then self.came[slot] = {at=now, root=p.root, cause=cause} end
	local belongs = work[kind] == true
	if belongs then
		p = operator(self,here,source,instanceId)
		if p then slot, source = p.slot, p.root.Position end
	end
	if present(p) and (source - p.root.Position).Magnitude <= Rules.Body then
		-- The next thought may come after the growl. The noise was under it.
		if self:excused(p) then return end
		local last = self.queue[slot]
		if last and last.at == now and last.strength >= strength then return end
		self.queue[slot] = {kind=kind, point=source, strength=strength, distance=distance, at=now,
			root=p.root, cause=cause}
		return
	end
	-- Credit follows the operator. Echo suppression, tie breaks and fatigue
	-- follow the physical object, even if a second operator picks it up.
	local credit = kind .. "/" .. tostring(slot or 0)
	local emitter = if instanceId then kind .. "/" .. instanceId elseif belongs then kind .. "/" .. square(source) else credit
	-- An audible collision happened even if another impact wins this pass.
	-- Remember it separately from the quota for actual investigations.
	if kind == "Impact" then
		local last = self.impacts[emitter]
		if last and now - last < 2 then return end
		self.impacts[emitter] = now
	end
	local isGate = kind == "Gate" or kind == "GateBlocked"
	local sound = {kind="Noise", point=source, strength=strength, distance=distance, at=now, id=credit,
		emitter=emitter, gate=isGate and instanceId or nil, ear=here, loud=range, place=belongs or nil,
		pulse=belongs or kind=="Decoy" and instanceId~=nil}
	if kind == "Impact" then
		sound.square = square(source)
		if (self.squares[sound.square] or 0) >= Rules.Learned then sound.thrower = self:threw(slot,instanceId) end
	end
	-- Somebody may have asked it to come for exactly this.
	if self.actor and self.actor.beats and self.actor.beats:takes(sound) then return end
	self:offer(sound)
end

-- Where they were standing when it left the hand.
function Senses:threw(slot, id)
	local p = slot and self.ctx.crew[slot]
	if not present(p) then return nil end
	local at = self.ctx.now - 1.1
	local throws = self.ctx.cargo and self.ctx.cargo.throws
	for _, shot in throws and throws.shots or {} do
		if shot.slot == slot and shot.item.id == id then at = shot.start end
	end
	local best, gap
	for _, row in self.stood[slot] or {} do
		if row.root == p.root and (not gap or math.abs(row.at-at) < gap) then best,gap = row.point,math.abs(row.at-at) end
	end
	return best or p.root.Position
end

-- It went there and there was nothing. It remembers the floor, not the tin.
function Senses:wasted(memory)
	if memory.square then self.squares[memory.square] = (self.squares[memory.square] or 0) + 1 end
end

-- The clearest sound since the last thought is the one it thinks about.
function Senses:offer(sound)
	local best = self.sound
	if best and (best.strength > sound.strength or
		(best.strength == sound.strength and best.at == sound.at and best.emitter <= sound.emitter)) then return end
	if huntingAct(self) > 1 and not sound.room and not sound.locker then sound.rush = true end
	sound.expires = sound.at + math.max(Rules.Memory, sound.distance / Rules.Investigate + 2.5)
	self.sound = sound
end

local function settle(self, sound, position, shielded)
	-- Project a floor impact onto the walk height. A target at Y=0 is 1.6
	-- studs below the body and otherwise can never be inside its arrival radius.
	local nav = self.nav
	local latch = sound.gate and nav.hearing and nav.hearing:latch(sound.gate,sound.ear)
	local supported = if shielded then nil else latch or nav.physics:support(sound.point)
	if nav.hearing and not shielded and (not supported or not nav.physics:fitted(supported)) then
		supported = nav.hearing:approach(nav.physics,sound.point,sound.ear) or supported
	end
	if not supported or not nav.physics:fitted(supported) then
		local outside = nav:post(position or sound.ear,"Listen",nil,sound.point)
		if not outside then return false end
		supported = outside.point
	end
	sound.point = supported
	return true
end

function Senses:listen(position)
	local sound, now, prior = self.sound, self.ctx.now, self.memory
	self.sound = nil
	if not sound or sound.expires <= now then return end
	local current = self.current
	if current then
		-- Something thrown has to beat the memory of the last footfall, and
		-- that memory fades quickly once the feet stop.
		local last = self.heard[current.slot]
		local quiet = now - (if last then last.at else self.since)
		local need = (if last then last.strength else 0) + 6 - 24*math.max(0,quiet-.25)
		if sound.room or sound.slot == current.slot then return end
		-- Extra sprint range must not make a footfall last longer. Once
		-- the attack window closes, an audible impact wins over silence.
		if sound.strength < need and (quiet + 1e-6 < Rules.Aware or not sound.square) then
			if not sound.slot then self.aside = sound end
			return
		end
		self.current, self.opener, prior = nil, nil, nil
	elseif prior and prior.kind == "Noise" and sound.emitter ~= prior.emitter
		and sound.at - prior.at <= 1 and sound.strength < prior.strength + 4 then return end
	-- A machine or a pair of lungs is one source however often it sounds.
	local source = sound.slot
	if not source then
		local history = self.emissions[sound.emitter] or {}
		-- Measure from the physical event. A slower sample must not turn an
		-- exact two-second rethrow into a bounce. All kicks of one casing
		-- refresh evidence, but only its first investigation spends a turn.
		while history[1] and sound.at - history[1] >= 10 do table.remove(history,1) end
		if not sound.pulse or #history==0 then
			if #history>=2 then sound.expires = sound.at + Rules.Memory * .5 end
			table.insert(history,sound.at)
			self.emissions[sound.emitter] = history
		end
	end
	-- Third time in the same place. The tin is only where a hand sent it.
	if sound.thrower then
		sound.lure, sound.point = sound.point, sound.thrower
		sound.expires = math.max(sound.expires,now + (sound.point-(position or sound.point)).Magnitude/Rules.Investigate + 4.5)
	end
	-- A source in the light is never a goal. The hunter picks a doorway.
	if not sound.room and not sound.locker then
		local physics = self.nav.physics
		local shielded = physics:protected(sound.point)
		if shielded then sound.room = physics:lit(sound.point) end
		if not sound.room and not settle(self,sound,position,shielded) then return end
	end
	if prior and prior.kind == "Noise" and prior.emitter == sound.emitter and (sound.pulse or not prior.arrived)
		and (source or sound.room or sound.pulse) and prior.room == sound.room and prior.locker == sound.locker then
		prior.point, prior.at, prior.strength = sound.point, sound.at, sound.strength
		prior.expires = math.max(if prior.arrived then prior.expires else 0,sound.expires)
		prior.entered = prior.entered or sound.entered
		if sound.pulse then prior.loud, prior.again = math.max(prior.loud or 0,sound.loud), prior.arrived end
	else self.memory = sound end
end

-- Soles between two counted footfalls are still audible to an ear this
-- close. The counted ones carry across a room and are what starts a hunt.
local function follow(tracker, now, delta, loud, at)
	local dt = now - (tracker.readAt or now)
	tracker.readAt = now
	tracker.rate = if dt > 0 then delta/dt else 0
	if loud >= Rules.Hearing and tracker.rate > 2.5 then
		tracker.loud, tracker.loudAt, tracker.loudFrom = loud, now, at
	end
end

-- Several people in step are louder than any one of them. The legs service
-- works out how much, and it reaches the ear as part of each step.
local function company(p, loud)
	return math.max(0,(p.stepRange or loud.Walk) - loud.Walk)
end

function Senses:feet(p, here)
	local now = self.ctx.now
	local guard = if p.validated and p.validated.travelled ~= nil then p.validated else nil
	local point = if guard then guard.footPoint else p.root.Position
	local tracker = self.footsteps[p.slot]
	if not tracker or tracker.root ~= p.root or tracker.guard ~= guard then
		self.footsteps[p.slot] = {root=p.root, guard=guard, travelled=guard and guard.travelled, point=point,
			distance=0, readAt=now}
		return
	end
	if now <= tracker.readAt then return end
	local loud = self.ctx.rules and self.ctx.rules.Noise or Rules.Noise
	local sprint = p.sprint and not p.crouch and (not p.hand or p.boosting) and (p.speed or 0) > 16
	-- A sample can span several accepted moves. Only the guard's walking
	-- distance advances across turns, corrections and assisted moves.
	local delta
	if guard then
		delta = guard.travelled - tracker.travelled
		tracker.travelled = guard.travelled
	else
		delta = Rules.flat(point - tracker.point).Magnitude
		tracker.point = point
		if delta > 6 then tracker.distance, tracker.readAt, tracker.rate = 0, now, 0 return end
	end
	local act = huntingAct(self)
	-- Asleep, he hears a step for what it is. In the first act a walk carries across a room
	-- and a run through three of them. After that he hears nearly all of it.
	local bed = act == 1 and self.actor and self.actor.held ~= nil
	local walk = if bed then 0 elseif act == 1 then 8 else 32+act*2
	local run = if bed then loud.Sprint elseif act == 1 then 70 else 126+act*6
	local upright = loud.Walk + walk + company(p,loud)
	follow(tracker,now,math.max(0,delta),if sprint then run elseif p.crouch then loud.Crouch
		else upright,p.root.Position - up*1.4)
	if delta <= 0 then return end
	tracker.distance += delta
	local interval = if sprint then 8 else 7
	if tracker.distance < interval then return end
	tracker.distance %= interval
	local floor = workspace:Raycast(point,-up * 5,self.nav.physics.rays)
	if not floor then return end
	local noisy = floor.Instance:GetAttribute("Noisy") or floor.Instance:GetAttribute("Wet")
		or floor.Material == Enum.Material.Metal or floor.Instance.Name == "Stair run"
		or floor.Material == Enum.Material.DiamondPlate or floor.Material == Enum.Material.Water
	local range = if sprint then run
		elseif p.crouch then loud.Crouch
		elseif noisy then upright + loud.WalkWet - loud.Walk else upright
	-- Lift the source clear of the slab. A contact exactly on the room's
	-- lower face rounds to either side of it.
	if here then
		-- A wet floor and company can make a walk as loud as a run.
		self:noise(here, floor.Position + up*.2, range, "Step", p.slot, nil, if sprint then "Ran" else "Walked")
	elseif not p.crouch then
		-- The hunter may still be walking out past this footfall.
		self.actor:noise(floor.Position+up*.2,range,"Step",p.slot)
	end
end

-- Lungs run on the shift clock. Holding them stops every sound at once. Let go of
-- before they are empty they are silent until airTo, and a little over. Under its own
-- out-breath it hears none of them.
function Senses:breathe(p, here)
	local now, slot = self.ctx.now, p.slot
	local lungs = self.lungs[slot]
	if not lungs or lungs.root ~= p.root then
		lungs = {root=p.root, at=now + Rules.Calm*.5}
		self.lungs[slot] = lungs
	end
	if p.breath then lungs.held, lungs.edge = true, p.airAt return end
	-- With its ear to them it hears them breathe in as well as out.
	local period = if p.winded or self.keen > 0 then Rules.Panting else Rules.Calm
	local at
	if lungs.held then
		-- The instant they let go, not the thought that noticed it.
		at = if p.airAt and p.airAt ~= lungs.edge and p.airAt <= now then math.max(p.airAt,now-.2) else now
		lungs.held, lungs.timed = nil, self:covered(at)
		if Rules.quiet(p,at) then
			-- What has been saved up is what they have: a tap saves nothing.
			lungs.rest = p.airTo + math.min(Rules.Spare,p.airTo - at)
			lungs.at = math.max(lungs.at,lungs.rest)
			return
		end
	else
		if now + 1e-6 < (lungs.rest or 0) then return end
		lungs.at = math.min(lungs.at,now + period)
		if now + 1e-6 < lungs.at then return end
		at = lungs.at
		-- Lungs that have just gone along with it once are ready to do it again.
		-- That happens one time. After it they have to be held and let go.
		if lungs.timed then
			lungs.timed = nil
			local wait = if (p.root.Position-here).Magnitude <= Rules.Beside then self.actor:untilOut(at,Rules.Forgive) else 0
			if wait > 0 and wait <= Rules.Wait + 1e-6 then lungs.at = at + wait return end
		end
	end
	lungs.at = at + period
	local loud = self.ctx.rules and self.ctx.rules.Noise or Rules.Noise
	local range = if p.hide then (if p.winded then Rules.LockerWinded else loud.Locker)
		elseif p.winded then loud.Winded elseif p.crouch then loud.LowBreath else loud.Breath
	if self:covered(at) then return end
	-- Eight studs from a door it has only pretended to leave.
	if p.hide and p.hide == self.ear then range += 12 end
	self:noise(here, p.root.Position, range + self.keen, "Breath", slot)
end

-- A door closing on somebody is a sound even if nobody reports one.
local function doors(self, p, here)
	local slot, hide = p.slot, p.hide or false
	local before = self.inside[slot]
	self.inside[slot] = hide
	if hide and before == false then
		local loud = self.ctx.rules and self.ctx.rules.Noise or Rules.Noise
		self:noise(here, p.root.Position, loud.Hide, "Hide", slot, hide)
	end
end

-- Contact needs no sound. Called every thought while a body is that close.
function Senses:feel(p, distance)
	local h,slot,now=self.actor,p.slot,self.ctx.now
	local memory,pending=self.memory,self.queue[slot]
	-- Going by its hands (the last third of the wheel) it has heard nothing of anybody.
	local blind=h.mode=="Grope"
	local cause=not blind and (self.current==p and self.opener or self:trace(p))
	if not blind and not cause and pending and pending.root==p.root then cause=pending.cause end
	if not blind and not cause and memory and memory.slot==slot and memory.expires>now
		and (not memory.root or memory.root==p.root) then cause=memory.cause end

	local warning=h.brushes[slot]
	if not warning or warning.root~=p.root then
		warning={root=p.root,at=now,untilAt=now+1.65}
		h.brushes[slot]=warning
		self.ctx.emit("CrawlerBrush",h.position,tostring(slot))
		self.ctx.trace("CrawlerBrush",string.format("Dark contact / %d / %.2f",slot,distance))
	end
	-- It growls first, and whoever stands still then is a thing in the dark. Not to the hands:
	-- they stay on what they have found, and that is as long as there is to get out from under.
	if not cause and (now-warning.at<1.5 or not blind and not self:moving(p)) then return end
	-- From where it stands there may be no way to them, with the wheel between. It feels its
	-- way on from there before it tries again.
	if blind then
		if warning.from and Rules.flat(h.position-warning.from).Magnitude<1.5 then return end
		warning.from=h.position
	end
	self.queue[slot] = {kind="Touch", point=p.root.Position, strength=60, distance=distance,
		at=now, root=p.root, cause=cause or "Touched", touch=true}
end

function Senses:moving(p)
	local tracker = self.footsteps[p.slot]
	return tracker ~= nil and tracker.root == p.root and self.ctx.now - tracker.readAt <= .15 and (tracker.rate or 0) > 1.2
end

local function audible(self, p, here)
	local tracker = self.footsteps[p.slot]
	if not tracker or tracker.root ~= p.root or not tracker.loudAt or self.ctx.now - tracker.loudAt > .15 then return false end
	local last = self.heard[p.slot]
	local need = self:need(here)
	return carrying(self,tracker.loud+self:strain(p.slot),need) - (p.root.Position-here).Magnitude
		- (if last then last.detour or 0 else 0) >= need
end

local function feet(p) return p.root.Position - up * 1.4 end

local function person(self, p, e, here)
	local now, slot, nav = self.ctx.now, p.slot, self.nav
	local prior = self.heard[slot]
	-- Extra route over the straight line. A leaf or a corner stays between.
	e.detour = math.max(0, e.distance - (e.point-here).Magnitude)
	self.heard[slot] = e
	local personal = {kind="Noise", point=e.point, strength=e.strength, distance=e.distance, at=e.at,
		id=e.kind.."/"..slot, emitter="Crew/"..slot, slot=slot, ear=here, root=p.root, cause=e.cause}
	if nav.physics:protected(p.root.Position) or nav.physics:protected(e.point) then
		personal.room = nav.physics:lit(p.root.Position) or nav.physics:lit(e.point)
		if personal.room then self:offer(personal) end
		return
	end
	if p.hide then
		if self.current == p then self.current, self.opener = nil, nil end
		personal.locker, personal.entered = p.hide, e.kind ~= "Breath"
		self:offer(personal)
		return
	end
	if not self:eligible(p) then return end
	-- Give the open cage the first sound inside it. Its visit owns the
	-- approach to the lip. The next sound there breaks the visit as usual.
	local cage = self.ctx.night and self.ctx.night.cage
	if cage and cage.phase == "Open" and cage.passable and not e.touch
		and now >= (cage.sure or 0) and cage:inside(e.point,.4) and not cage:inside(here)
		and (not cage.lure or cage.lure.stage == "Call") then
		if not cage.lure or not cage.lure.row then
			self:offer(personal)
			personal.rush = nil
		end
		return
	end
	local current = self.current
	if current == p then
		self.memory.point, self.memory.at, self.memory.strength = nav.physics:support(e.point) or feet(p), e.at, e.strength
		return
	end
	local pair = prior and prior.root == p.root and e.at > prior.at and e.at - prior.at <= Rules.Pair + 1e-6
	local fix = huntingAct(self) > 1 and e.distance <= 36 or e.touch or self.keen > 0 or pair or e.distance <= Rules.Close
		or (e.distance <= Rules.Fix and e.strength >= self:need(here) + Rules.Hearing)
	-- The first visit has to be met before it is run from.
	if fix and self.gentle and huntingAct(self) == 1 and not e.touch and e.distance > 11 then fix = false end
	if fix and current then
		local last = self.heard[current.slot]
		local quiet = now - (if last then last.at else self.since)
		fix = (e.touch and not self:touching(current)) or quiet > .8 or (now >= self.lease and last ~= nil and e.distance < last.distance - 6)
	end
	if fix then
		self.current, self.since, self.lease, self.opener = p, now, now + 2, e.cause
		self.sound, self.aside = nil, nil
		p.given = e.cause
		self.memory = {kind="Heard", point=nav.physics:support(e.point) or feet(p), at=e.at, expires=math.huge,
			strength=e.strength, slot=slot, id=e.kind.."/"..slot, emitter="Crew/"..slot, touch=e.touch}
	elseif not current then self:offer(personal) end
end

-- Silence. It keeps the last point and nothing about where they went.
-- Something that fell after their last footstep is a better idea than that.
function Senses:lose()
	local p, memory, aside, cause = self.current, self.memory, self.aside, self.opener
	self.current, self.opener, self.aside = nil, nil, nil
	if not p or not memory then return end
	if aside and aside.at > memory.at then self.sound = aside end
	self.memory = {kind="Lost", point=memory.point, at=memory.at, expires=self.ctx.now + 8, strength=0,
		slot=p.slot, root=p.root, cause=cause, id="Lost/"..p.slot, emitter="Lost/"..p.slot}
end

-- They crossed into the light. It knows which doorway they went through.
function Senses:shelter(p)
	self.current, self.opener = nil, nil
	self.memory = {kind="Noise", point=p.root.Position, at=self.ctx.now, expires=self.ctx.now + 8, strength=0,
		slot=p.slot, room=self.nav.physics:lit(p.root.Position), id="Lit/"..p.slot, emitter="Crew/"..p.slot}
end

-- Where they have been for the last few seconds. Only a thrown thing asks.
function Senses:follow(p)
	local now, list = self.ctx.now, self.stood[p.slot]
	if not list then list = {} self.stood[p.slot] = list end
	local last = list[#list]
	if last and now - last.at < .2 then return end
	table.insert(list,{at=now, point=p.root.Position, root=p.root})
	while now - list[1].at > 4 do table.remove(list,1) end
end

-- Shut in, or asleep. It hears as well as ever and can do nothing about it.
-- Everything since the last thought, and nothing kept.
function Senses:overhear(position)
	local found = {}
	for slot=1,4 do
		local p = self.ctx.crew[slot]
		if not present(p) then self.footsteps[slot], self.queue[slot] = nil,nil continue end
		if not p.hide then self:feet(p,position) end
		self:breathe(p,position)
		doors(self,p,position)
		local e = self.queue[slot]
		self.queue[slot] = nil
		if e then table.insert(found,{kind=e.kind, strength=e.strength, point=e.point, person=p, cause=e.cause}) end
	end
	local sound = self.sound
	self.sound, self.memory, self.current = nil,nil,nil
	if sound then table.insert(found,{kind=string.match(sound.id,"^%a+"), strength=sound.strength, point=sound.point}) end
	return found
end

function Senses:sample(position)
	local now, ctx = self.ctx.now, self.ctx
	local tracked = self.current
	for slot=1,4 do
		local p = ctx.crew[slot]
		if not present(p) or p.immuneUntil > now then
			self.lastNotice[slot], self.noticeRoot[slot] = nil,nil
			self.footsteps[slot], self.queue[slot], self.heard[slot] = nil,nil,nil
			self.inside[slot] = nil
			continue
		end
		-- A rejoining body cannot inherit the warning time earned against
		-- a previous incarnation in the same hook.
		if self.noticeRoot[slot] ~= p.root then
			self.lastNotice[slot], self.heard[slot] = nil,nil
			self.noticeRoot[slot] = p.root
		end
		-- It must have been within earshot itself for a while before it
		-- may commit to anybody.
		if (p.root.Position-position).Magnitude < Rules.Near then
			self.lastNotice[slot] = self.lastNotice[slot] or now
		else self.lastNotice[slot] = nil end
		self:follow(p)
		if not p.hide then self:feet(p,position) end
		self:breathe(p,position)
		doors(self,p,position)
	end
	for slot=1,4 do
		local e = self.queue[slot]
		if not e then continue end
		self.queue[slot] = nil
		local p = ctx.crew[slot]
		if p.root == e.root and now - e.at <= .3 and not self:excused(p) then person(self,p,e,position) end
	end
	self:listen(position)
	local current = self.current
	if current then
		local last = self.heard[current.slot]
		if not self:eligible(current) then self:lose()
		elseif last and audible(self,current,position) then
			-- The place of the last sole that made a sound, not of the person.
			local tracker = self.footsteps[current.slot]
			last.at = math.max(last.at,tracker.loudAt)
			self.memory.at, self.memory.point = last.at, tracker.loudFrom
		elseif self.memory.cover and self.memory.cover.opening and last and now-last.at<2 then
			-- Finish the short detour to the sound, even between footfalls.
			-- A fresh report is still required before planting.
			return false
		elseif not last or now - last.at > Rules.Silence*(if self.keen > 0 then 2 else 1) + 1e-6 then self:lose() end
	end
	return tracked and not self.current
end

function Senses:ready(slot)
	local stamp = self.lastNotice[slot]
	return stamp and self.ctx.now - stamp >= Rules.Approach
end

-- Heard or felt within the last beat. The only licence to attack.
function Senses:fresh(p, here)
	if self.noticeRoot[p.slot] ~= p.root or self.ctx.crew[p.slot] ~= p then return false end
	local last = self.heard[p.slot]
	return last ~= nil and last.root == p.root and self.ctx.now - last.at <= Rules.Aware + 1e-6
		or audible(self,p,here)
end

function Senses:touching(p)
	local last = self.heard[p.slot]
	return last ~= nil and last.touch == true and last.root == p.root and self.ctx.now - last.at <= .3
end

-- Thought stops while the arms are planted. The ear does not.
function Senses:track(p, here)
	self:feet(p,here)
	self:breathe(p,here)
	local e = self.queue[p.slot]
	if e and e.root == p.root then
		self.queue[p.slot] = nil
		self.heard[p.slot] = e
	end
	return self:fresh(p,here)
end

return Senses
