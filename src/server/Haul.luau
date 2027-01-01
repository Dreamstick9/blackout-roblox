-- Everything a person can get their hands on and move. A hand only says that it is
-- there and whether it is in a hurry. The thing goes by itself, on the clock in here,
-- and the noise of it going belongs to the thing and not to the person.
--
--   haul:add(id, spec)      a row on a handle, and the row back. spec has
--     solver   "Slide", "Spin" or "Trace", and dial=true for a Spin that is one
--     part     the handle. Left out, ctx.handles[id]
--     at       where it starts. catch: false for none, a number, or seeded
--     seconds  from nought to done for one quiet hand, and hurried for one that is in a
--              hurry. Left out, Contracts.Hands.Things knows it by its name, or by its kind
--     share    how much of the way those are for, if that is not all of it
--     cap      the most of the way it ever goes in a second, for one that is not in Things
--     rush     hurried from the start, and the run key does nothing
--     ends     ends=false is never done. It stops at the end with the hand still on it
--     stroke   a Slide that goes to and fro for as long as it is held
--     hum gain laps rate ratchets    a wheel. gain is what a lap is worth, against 1
--     detents wrap level found stay  a dial. found is the right place, 0 to 1, and with stay
--              a hand that has come to rest there stays there. bend    a channel
--     hands    how many may hold it: two, or one in a channel
--     can      function(p) ok, reason. Asked again for as long as they hold it
--     onMove   function(row, p, dt) while it moves. p is nil when nobody has it
--     onEvent  function(row, name, p) for every event HaulPath names
--     onDone   function(row, p) once, with the hands already off it
--     why      function(row) words, about, stands: what is in the way, in a few words, and the
--              name of the handle that it is about. nil for as long as what they do comes to
--              something. Asked ten times a second while there is a hand on it, and the screen
--              shows it there. With stands it is as true with the hand off it: then it is still
--              asked, and is there until it is not true any more
--     gauge    function(row) how much of the job is done, 0 to 1, where that is not at
--     steps step   the job has that many parts and this is one of them. step is a number, or
--              left out for a wheel, which knows its thirds
--   haul:tell(id, words, about)   the same, said by somebody else. Without a why of its own it
--              is there until somebody says something else, or nothing
--   haul:remove(id)   haul:set(id, at, level)   haul:find(id, at)   haul:take(p, id, hurry)
--   haul:feed(p, id, hurry)   haul:drop(p, cut, place)   haul:tick(dt)   haul:reset()
-- hurry is "1" or "0", and place is what Path.write says.
-- A row has id, part, at, speed, stage, state, done and hands, a list of {p=p, hurry=bool}.
local Path=require(game:GetService("ReplicatedStorage").Blackout.HaulPath)
local Haul={}
Haul.__index=Haul
local AUDIBLE=8
-- The end that judges has to be surer than the end that shows that a hand was in a
-- hurry, so nobody who had let the key go is ever told that they yanked it.
local HARD=.75
-- Seconds after a hand closes before its feet are held to where they were, and how
-- long the word that it has gone may be behind the feet that went.
local SETTLE,LAST=.8,.4
-- And how much further off than a reach somebody may be who has already got hold of it.
local LENGTH=1.5
local flat=Vector3.new(1,0,1)
-- How often it is asked why nothing comes of it, and whether that is still so.
local ASKS=.1

function Haul.new(c)
	return setmetatable({ctx=c,rows={},order={}},Haul)
end

-- Somebody else's torch on the work.
function Haul:torchSteady(part)
	return function(p)
		local at=part.CFrame.Position
		for _,q in self.ctx.crew do
			if q==p or not q.connected or q.life~="Up" or not q.lamp or not q.root or not q.root.Parent then continue end
			local to=at-q.root.Position
			local direction=to*flat
			if to.Magnitude<10 and direction.Magnitude>.1 and q.root.CFrame.LookVector:Dot(direction.Unit)>.86 then return .6 end
		end
		return 1
	end
end

local function first(row)
	local hand=row.hands[1]
	return hand and hand.p
end

local function apart(a,b)
	if a==nil or b==nil then return a~=b end
	return if typeof(a)=="Vector2" then (a-b).Magnitude>.0004 else math.abs(a-b)>.0004
end

local function grips(row)
	local one,two=row.hands[1],row.hands[2]
	row.part:SetAttribute("Held",if one then one.p.slot else 0)
	row.part:SetAttribute("Mate",if two then two.p.slot else nil)
end

-- Ten times a second at the most, and nothing at all while it lies still.
local function publish(self,row,force)
	local now=self.ctx.now
	if not force and now+1e-6<row.nextShow then row.stale=true return end
	row.stale,row.nextShow=false,now+self.ctx.rules.Hands.Show
	local s,h,shown=row.state,row.part,row.shown
	row.at,row.speed,row.stage=Path.at(s),s.speed,s.stage
	-- What is done is all of it, and not nearly.
	if apart(row.at,shown.at) or s.done and row.at~=shown.at then shown.at=row.at h:SetAttribute("At",row.at) end
	if s.catch~=shown.catch then shown.catch=s.catch h:SetAttribute("Catch",s.catch) end
	if s.stage~=shown.stage then shown.stage=s.stage h:SetAttribute("Stage",s.stage) end
	if s.way~=shown.way then shown.way=s.way h:SetAttribute("Way",s.way) end
	if s.level and apart(s.level,shown.level) then shown.level=s.level h:SetAttribute("Level",s.level) end
	if s.rate then
		local rate=math.round(s.rate*20)/20
		if rate~=shown.rate then shown.rate=rate h:SetAttribute("Rate",rate) end
	end
end

-- Why nothing comes of it, what that is about, and how much of it is done. All of it on the
-- handle, for whoever looks at it: see WorkGauge.
local function note(row,words,about)
	local h,shown=row.part,row.shown
	if words~=shown.why then shown.why=words h:SetAttribute("Why",words) end
	if about~=shown.about then shown.about=about h:SetAttribute("About",about) end
end
local function report(self,row)
	local now=self.ctx.now
	local held=row.hands[1]~=nil
	if row.why and (held or row.shown.why) and now+1e-6>=(row.nextWhy or 0) then
		row.nextWhy=now+ASKS
		local words,about,stands=row.why(row)
		if words and (held or stands) then note(row,words,about) else note(row) end
	end
	if row.gauge then
		local done=row.gauge(row)
		done=if done then math.round(math.clamp(done,0,1)*200)/200 else nil
		if done~=row.shown.done then row.shown.done=done row.part:SetAttribute("Done",done) end
	end
end
function Haul:tell(id,words,about)
	local row=self.rows[id]
	if row then note(row,words,about) end
end

function Haul:add(id,spec)
	local c=self.ctx
	self:remove(id)
	local part=assert(spec.part or c.handles[id],"No handle for "..id)
	local plan=table.clone(spec)
	local seed=Path.seed(c.seed,id)
	if spec.solver=="Slide" and spec.catch==nil then plan.catch=Path.catch(seed) end
	if spec.solver=="Trace" then plan.bend=spec.bend or seed%997 end
	plan.hard=HARD
	local thing=Path.thing(if part:GetAttribute("BayGate") then "BayGate" else id)
	if thing then
		for _,name in {"laps","rush","stroke"} do if plan[name]==nil then plan[name]=thing[name] end end
		if not spec.seconds then plan.seconds,plan.hurried,plan.share=thing.seconds,thing.hurried,thing.share end
	end
	local state=Path.new(plan)
	local row={id=id,part=part,state=state,hands={},shown={},spare=c.rules.Hands.Late,
		most=spec.hands or (if spec.solver=="Trace" then 1 else 2),
		can=spec.can,why=spec.why,gauge=spec.gauge,onMove=spec.onMove,onEvent=spec.onEvent,onDone=spec.onDone,
		clock=c.now,loud=0,nextNoise=0,nextShow=0,done=false,
		kind=part:GetAttribute("Kind"),hold=part:GetAttribute("Hold"),proof=part:GetAttribute("Proof"),known=c.handles[id]==part}
	c.handles[id]=part
	self.rows[id]=row
	table.insert(self.order,row)
	part:SetAttribute("Kind","Haul")
	part:SetAttribute("Hold",0)
	-- Whatever it was finished with before, somebody is wanted at it now. A mark
	-- left from an older job hides it from everybody.
	part:SetAttribute("Proof",false)
	part:SetAttribute("Solver",spec.solver)
	-- What the other end needs to build the same thing.
	plan.slow,plan.fast,plan.lap=state.slow,state.fast,state.lap
	for _,name in Path.Marks do part:SetAttribute(name,plan[string.lower(name)]) end
	part:SetAttribute("Alone",if row.most==1 then true else nil)
	part:SetAttribute("Steps",spec.steps)
	part:SetAttribute("Step",spec.step)
	part:SetAttribute("Why",nil)
	part:SetAttribute("About",nil)
	if spec.gauge then part:SetAttribute("Done",nil) end
	if spec.label then part:SetAttribute("Label",spec.label) end
	if spec.room then part:SetAttribute("Room",spec.room) end
	part:SetAttribute("Occupied",false)
	grips(row)
	publish(self,row,true)
	return row
end

local function loose(self,row,p)
	for i=#row.hands,1,-1 do
		local hand=row.hands[i]
		if p and hand.p~=p then continue end
		table.remove(row.hands,i)
		if hand.p.hold==hand.hold then hand.p.hold=nil end
	end
	grips(row)
	row.stale=true
	self.ctx.dirty=true
end

function Haul:remove(id)
	local row=self.rows[id]
	if not row then return end
	loose(self,row)
	self.rows[id]=nil
	table.remove(self.order,table.find(self.order,row))
	if row.paused then row.part:SetAttribute("PausedAt",nil) end
	for _,name in {"Steps","Step","Why","About"} do row.part:SetAttribute(name,nil) end
	if row.gauge then row.part:SetAttribute("Done",nil) end
	row.part:SetAttribute("Kind",row.kind)
	row.part:SetAttribute("Hold",row.hold)
	row.part:SetAttribute("Proof",row.proof)
	if not row.known and self.ctx.handles[id]==row.part then self.ctx.handles[id]=nil end
end

function Haul:reset()
	for i=#self.order,1,-1 do self:remove(self.order[i].id) end
end

-- Something other than a hand has moved it, or the second knob on it. Either can be nil.
function Haul:set(id,at,level)
	local row=self.rows[id]
	if not row then return end
	if at then Path.put(row.state,at) end
	if level then row.state.level=math.clamp(level,0,1) end
	row.at=Path.at(row.state)
	row.stale=true
end
-- The right place on a dial, or nil for none. It can be moved.
function Haul:find(id,at)
	local row=self.rows[id]
	if not row or row.state.found==at then return end
	row.state.found=at
	row.part:SetAttribute("Found",at)
end

local function sound(self,row,name,slot)
	self.ctx.emit("Haul",row.part.CFrame.Position,name.."/"..row.id.."/"..slot)
end

-- One stretch of time for one thing.
local function advance(self,row,dt)
	local c=self.ctx
	local s=row.state
	local p=first(row)
	local slot=if p then p.slot else 0
	-- Nobody works for longer than their word that they are there.
	local hands,hurry=0,false
	for _,hand in row.hands do
		if c.now-hand.heard<=c.rules.Hands.Stale then hands+=1 hurry=hurry or hand.hurry end
	end
	if hands==0 then row.spare=math.min(c.rules.Hands.Late,row.spare+dt) end
	local before,turn,level=Path.at(s),s.turn,s.level
	local _,events=Path.step(s,hands>0,dt,hands,hurry)
	if s.loud>row.loud then row.loud,row.sound=s.loud,s.sound end
	row.at,row.speed,row.stage=Path.at(s),s.speed,s.stage
	for _,name in events do
		-- The steady noise is heard on the beat below, and what is coming is for the hand
		-- that is on it.
		if name~="scrape" and name~="tick" then sound(self,row,name,slot) end
		row.stale=true
		if row.onEvent then row.onEvent(row,name,p) end
		if self.rows[row.id]~=row then return end
	end
	if row.at~=before or s.turn~=turn or s.level~=level then
		row.stale=true
		if row.onMove then row.onMove(row,p,dt) end
		if self.rows[row.id]~=row then return end
	end
	if s.done and not row.done then
		row.done=true
		loose(self,row)
		row.part:SetAttribute("Occupied",true)
		publish(self,row,true)
		c.trace("Hauled",row.id.." / "..slot)
		if row.onDone then row.onDone(row,p) end
	end
end

-- Whether this hand may close on it, and again on every step whether it may stay. Once
-- it has closed it does not matter where they look: that is what they have a neck for.
function Haul:allows(p,h)
	local c=self.ctx
	local row=self.rows[h.id]
	if not row or row.done or row.part~=h.part then return false end
	-- What is being fitted can be the load itself. Then can() has to say so.
	if p.hand and not (row.state.kind=="Trace" and row.can) then return false,"Set load down" end
	if p.hold==h then
		-- Feet let go of things. There is no carrying a drawer about. The steps that brought
		-- them here are still arriving for a moment after the hand has closed, and those do
		-- not count, and feet that have gone can overtake the word that the hand did.
		if h.from and c.now-h.start<SETTLE then h.from=p.root.Position end
		local away=h.from and ((p.root.Position-h.from)*flat).Magnitude>c.rules.Hands.Step
			or (row.part.CFrame.Position-p.root.Position).Magnitude>c.rules.Reach+LENGTH
		h.left=if away then h.left or c.now else nil
		if h.left and c.now-h.left>LAST then return false end
	elseif #row.hands>=row.most then return false,"Occupied by crew "..row.hands[1].p.slot end
	if row.paused then return p.hold==h end
	if row.can then return row.can(p) end
	return true
end

-- since is how long ago they closed it, when it could only be allowed now.
function Haul:take(p,id,hurry,since)
	local c=self.ctx
	local row=self.rows[id]
	if not row then return false,"Nothing to hold" end
	local h={kind="Haul",id=id,part=row.part}
	local ok,why=c.hands:hold(p,h,math.huge)
	if not ok then return false,why end
	h.from=p.root.Position
	table.insert(row.hands,{p=p,hold=h,hurry=hurry=="1",heard=c.now})
	grips(row)
	c.trace("Take",id.." / "..p.slot)
	-- The first click of a wheel with numbers is the tap, though the finger is up again
	-- before the clock has moved.
	if row.state.detents and #row.hands==1 then
		-- Another hand can take it before the clock sees it let go. A retry is the same hand.
		if row.clicker~=p.slot then row.state.grip=0 end
		row.clicker=p.slot
	end
	since=math.max(since or 0,if row.state.detents then .001 else 0)
	if since>0 and #row.hands==1 then advance(self,row,since) end
	return true
end

function Haul:feed(p,id,hurry)
	local h=p.hold
	local row=h and h.kind=="Haul" and h.id==id and self.rows[id]
	if not row or hurry~="0" and hurry~="1" then return false end
	for _,hand in row.hands do
		if hand.hold==h then
			hand.hurry,hand.heard=hurry=="1",self.ctx.now
			return true
		end
	end
	return false
end

-- Where it was on their own screen when they let go of it. Post is never even, and what
-- they saw is what they did. It is made good out of the time that nobody had it, so
-- there is nothing to be gained by saying more than that.
local function owed(self,row,h,place)
	local s=row.state
	local at=Path.read(place)
	if not at or s.stroke or s.done then return end
	for _,hand in row.hands do if hand.hold==h then hand.heard=self.ctx.now end end
	if s.kind=="Dial" then
		local off=at-(if s.detents then s.goal else s.pos)
		if s.wrap then off=(off+.5)%1-.5 end
		if s.detents then
			local clicks=math.round(off/s.tooth)
			if clicks==0 or math.abs(clicks)>2 then return end
			s.goal+=clicks*s.tooth
			s.stage+=clicks
			if s.wrap then s.stage%=s.detents end
			local p=first(row)
			sound(self,row,"notch",p.slot)
			if row.onEvent then row.onEvent(row,"notch",p) end
		elseif math.abs(off)<=s.fast*.5 then Path.put(s,at) end
		row.stale=true
		return
	end
	-- A hundred steps a second, until it is there. Home is home, and not a hair short of it.
	local near=if at>=1 then 0 else 1e-6
	while row.spare>0 and s.at<at-near and self.rows[row.id]==row and not row.done do
		row.spare-=.01
		advance(self,row,.01)
	end
end

-- cut is somebody else taking their hand off it. Then it is as it is.
function Haul:drop(p,cut,place)
	local h=p.hold
	if not h or h.kind~="Haul" then return false end
	local row=self.rows[h.id]
	if row and not row.paused and place and not cut and not row.done and p.life=="Up" then owed(self,row,h,place) end
	if p.hold==h then p.hold=nil end
	if row and self.rows[h.id]==row then loose(self,row,p) end
	-- The next tap can come before the clock moves again.
	if row and not cut and row.state.detents and #row.hands==0 then Path.step(row.state,false,0) end
	return true
end

function Haul:tick(_dt)
	local c=self.ctx
	local rules=c.rules.Hands
	for _,row in table.clone(self.order) do
		if self.rows[row.id]~=row then continue end
		-- A hold can end anywhere. The grip never outlives it, and neither of them outlives
		-- somebody who has stopped answering.
		for i=#row.hands,1,-1 do
			local hand=row.hands[i]
			if hand.p.hold~=hand.hold or c.now-hand.heard>rules.Gone then loose(self,row,hand.p) end
		end
		local dt=c.now-row.clock
		row.clock=c.now
		-- Heartbeats and departures still count. No elapsed work or release credit accrues.
		if row.paused then continue end
		if row.done or #row.hands==0 and Path.still(row.state) then
			row.speed=0
			row.spare=math.min(rules.Late,row.spare+math.max(0,dt))
		elseif dt>0 then advance(self,row,dt) end
		if self.rows[row.id]~=row then continue end
		if row.loud>=AUDIBLE and c.now+1e-6>=row.nextNoise then
			local at=row.part.CFrame.Position
			row.nextNoise=c.now+rules.Beat
			c.noise(at,math.round(row.loud),"Haul",nil,row.id)
			local name=row.sound
			if name and name~="hum" then sound(self,row,name,if row.hands[1] then row.hands[1].p.slot else 0) end
			row.loud,row.sound=0,nil
		elseif row.loud<AUDIBLE then row.loud,row.sound=0,nil end
		report(self,row)
		if row.stale then publish(self,row) end
	end
end

return Haul
