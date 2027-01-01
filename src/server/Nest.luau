-- Act five, and the way back up. It is asleep in Medical with the foreman's band
-- on its wrist, and the lift will not move without the band.
--
-- There is one rule in the room and its breathing says what it is. While it
-- breathes out it can hardly hear. While it draws one in it hears everything.
-- How near it is to waking is kept here and never sent: the clients are told
-- when it turns over, not how much more it will take.
--
-- For the lift, the view and anybody driving this without a mouse:
--   safe()        true while the strap may be moved, or a foot
--   signed(p)     the lift has been shown the band. false and why if not
--   phase         "Idle", "Coming", "Asleep", "Rouse", "Awake", "Band", "Gone"
--   undone        buckles, of four. Each is a handle of its own, Strap1 to 4. Hold it
--                 and it comes, and let go and it stays. In a hurry it pulls at the
--                 wrist it is on
-- For Hats, which has the row of them by the bed:
--   counting(on)  its hand is on the hats, or it is back. No strap for as long, and what
--                 their feet do is worth a quarter
--   lighter(by, most)  it sleeps less deeply than it did, for the rest of this try
--   counted()     the number is right. From then on a strap takes half as long and a quiet
--                 one does not wake it, and it does not turn over
--   deep(seconds) one long breath, and all of it covers them
-- The three things a crew keeps quiet are handles too: Phone, LooseChain and
-- DripPan. The band is cargo with the id Band. It rides in a pocket like a fuse,
-- so it can be set down, and anybody can lift it off whoever has it by BandHip.
--
-- Cues, with who or what after the stroke. Everything else can be read off the
-- Root (Mode, Breath, Cycle, Out, Turn, Turned, Banded) or the state:
--   NestSleep(bed)            it has lain down
--   NestStir(wrist, 1 or 2)   it is nearer to waking than it was, said as it goes up
--   NestWoke(wrist, why/slot) Strap Pulled Slipped Step Glass Breath Light Touched
--                             Lit Band, a thing's name, or the kind of a sound
--   NestTurn NestTurnOver(wrist, Clasp or Hush or Roll/slot)   NestPulled(wrist, slot)
--   Buckle(strap, n/slot)     BandOff(wrist, slot)    NestHush(bed) its breath stops
--   Crunch(floor, slot)       a foot on glass
--   Racket(thing, id/On Late Off Gone)   and one of Phone, Chain and Pan for each
--                             time it rings, knocks or drips
--   NestWarm(bed, slot)       it has felt a torch on its face. That one is free
--   BandRead(lever, slot)     Pass, Pickup and Drop carry Band as they would a fuse
local Nest={}
Nest.__index=Nest
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local UP=Vector3.yAxis
local FLAT=V(1,0,1)
local ROOM="L07"

-- What each thing is worth to a sleeper. One is awake.
local EASY,NEAR,HURRY,MOST=3.2,14,.06,.5        -- faster than EASY within NEAR, a second for each stud a second
local PULL,LOUDER,HASTE=.04,4,2                 -- the strap, a second. This many times that on the way in, and in a hurry
local HUSHED=.25                                -- feet, under its own breath
local LUNGS,CLOSE,WINDED=.05,7,3                -- somebody else's breath, a second, from this near its ear
local LIGHT,TOUCH,GLASS=.10,.35,.16             -- a torch on its face, its skin, a step on glass
local CATCH=1.2                                 -- the first time, its breath stops for this long and that is all
local EAR=90                                    -- a sound this far over the threshold would do it alone
local FALL,LEVELS=.05,{.38,.70}
local LATE,CLUMSY=.09,.12
-- Nobody lets go before they have heard it draw in, and that is a fifth of a second.
local POST,GRACE=.2,.25
-- Whoever is at the strap watches its face for the breath in which the hand is off it, and
-- sometimes for the one after that.
local WATCHED=8
-- What a foot or a piece of glass is worth to it while it counts, as low as it can still be got
-- to sleep after a night of wrong numbers, and what the strap is worth once the number is right.
local ELSEWHERE,SHALLOW,STONE=.25,.44,.5

local BUCKLES=4
local TURNS={"Clasp","Hush","Roll"}
local LAST={Clasp={5,8},Hush={4,6},Roll={5,7}}
-- Long enough to hear it turn over and let go, and then this much more of the strap.
local FLINCH,PULLED,STEP=1.2,.10,1
-- Waking, and how long it is before it can be bothered to lie down again.
local ROUSE,LULL,CALM,LONG=1.9,30,8,150
-- With the band gone. It goes on breathing until they are out of the room.
local LINGER,HELD=25,2.6
local TICK,STRIDE=12,7
-- Shut in and watched, it does not wait for them to look away for ever.
local STARED=20

local things={
	{id="Phone",cue="Phone",label="Lift receiver",beat=4.2,catch=false},
	{id="LooseChain",cue="Chain",label="Hook it up",beat=2.1},
	{id="DripPan",cue="Pan",label="Slide the pan",beat=1.3,catch=false},
}
local QUIETEN=14
-- Nobody holds a receiver for a strap that nobody has a hand on. This long after the last
-- hand on it they fall quiet, and begin again when there is one.
local NOBODY=20
local GAPS={{9,14},{6,10},{4,7}}
Nest.Things,Nest.Turns,Nest.Quieten=things,TURNS,QUIETEN

local BAND="Band"
local DEF=table.freeze({label="Foreman's wristband",size=V(.46,.24,.46),grip=V(0,.16,0),family="Fuse",hold=.25,quiet=true})
Nest.Band=DEF
local HIP="BandHip"

-- Where its bed is, if whoever built the furniture has not come in.
local BED=CFrame.lookAt(V(82.5,12.5,75),V(81.5,12.5,75))
local MARKS={Hollow=C(-.1,.2,.3)*A(0,math.rad(6),0),Wrist=C(.35,.7,-1.75),Handle=C(.35,.95,-1.95)}
-- Broken glass and paper, somewhere on every way in. Five of these.
local LITTER={{0,-7},{3.5,-6.2},{-3.5,-6.6},{5.4,-9.4},{-5,-9.2},{.6,-10.6},{7.6,-7},{-7.4,-8.2},{2.4,-12.8},{-2.6,-13}}
local PATCH,PATCHES=1.2,5
-- Across the room from the bed, in plain sight of it, and off to one side of the
-- door they will want. Both of them can be seen at once.
local BUSY={{-2,-14.5},{0,-15},{-10,-11},{-4,-14.4},{0,-15},{-7,-13},{4,-14.4},{7,-13},{10,-11},{0,-13},{0,-17}}

local function optional(name)
	local folder=script.Parent
	local module=if typeof(folder)=="Instance" then folder:FindFirstChild(name) else folder[name]
	if not module then return nil end
	local ok,result=pcall(require,module)
	if ok then return result end
	warn("[BLACKOUT] "..name.." / "..tostring(result))
	return nil
end

local function up(p)
	return p and p.connected and p.life=="Up" and p.root and p.root.Parent
end
local function piece(parent,name,size,cf,color,material)
	local p=Instance.new("Part")
	p.Name,p.Size,p.CFrame,p.Color,p.Material=name,size,cf,color,material
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	p.Parent=parent
	return p
end

-- Something to take hold of that is not ready to be. Nothing on a screen offers it.
local function idle(handle)
	handle:SetAttribute("Proof",true)
	handle:SetAttribute("Occupied",true)
end
local function grip(self,id,cf,room,label)
	local ctx=self.ctx
	local h=ctx.handles[id]
	if not h then
		h=Instance.new("Part")
		h.Name=id
		h.Size,h.Transparency=V(.4,.4,.4),1
		h.Anchored,h.CanCollide,h.CanTouch,h.CanQuery,h.CastShadow=true,false,false,false,false
		h:SetAttribute("Kind","Fixture")
		h:SetAttribute("Hold",0)
		h.Parent=ctx.world.Handles
		ctx.handles[id]=h
	end
	h.CFrame=cf
	h:SetAttribute("Label",label)
	h:SetAttribute("Room",room)
	idle(h)
	return h
end

function Nest.new(ctx)
	local self=setmetatable({ctx=ctx,phase="Idle",level=0,shown=0,undone=0,wakes=0,floor=0,pace={},
		straps={},racket={},patches={},underfoot={},skin={},walked={},worked={},exposed=0},Nest)
	local shell=optional("NightShell")
	local scenery=ctx.world.Scenery
	local base={}
	for _,site in if shell then shell.Sites else {} do base[site.kind]=base[site.kind] or site end
	local function stand(kind)
		local site=base[kind]
		if not site then return nil end
		local ok,made=pcall(shell.build,kind,site.base,1)
		if not ok then warn("[BLACKOUT] "..tostring(made)) return nil end
		made.Name=kind
		made.Parent=scenery
		return made,site
	end
	local bed=stand("Nest")
	self.base=if base.Nest then base.Nest.base else BED
	local function mark(name) return bed and bed:GetAttribute(name) or self.base*MARKS[name] end
	self.hollow,self.wrist,self.handle=mark("Hollow"),mark("Wrist"),mark("Handle")
	for i=1,BUCKLES do
		-- Side by side on the back of the wrist, the nearest first.
		local h=grip(self,"Strap"..i,self.handle*C(0,0,.05*(i-1)),ROOM,"Undo buckle")
		h:SetAttribute("Undone",false)
		self.straps[i]=h
	end
	for _,row in things do
		local model,site=stand(row.id)
		local mark
		for _,m in if model then model:GetChildren() else {} do mark=mark or m:GetAttribute("Handle") end
		if not mark then continue end
		if row.id=="LooseChain" then
			-- Up onto the hook it should have been left on.
			local swing=model:FindFirstChild("Swing")
			if swing then swing:SetAttribute("Travel",-.19) end
		end
		table.insert(self.racket,{id=row.id,row=row,model=model,handle=grip(self,row.id,mark,site.room,row.label),room=site.room,on=false})
	end
	self.litter=Instance.new("Folder")
	self.litter.Name="Litter"
	self.litter.Parent=scenery
	-- Lifting it off somebody goes through the jobs, like every ordinary press.
	local jobs=ctx.jobs
	local canStart,complete=jobs.canStart,jobs.complete
	jobs.canStart=function(j,p,handle)
		if handle and handle.Name==HIP then return self:canLift(p) end
		return canStart(j,p,handle)
	end
	jobs.complete=function(j,p,handle)
		if handle and handle.Name==HIP then return self:lift(p) end
		return complete(j,p,handle)
	end
	return self
end

-- The sleeper ------------------------------------------------------------------------
local function beats(self)
	local h=self.ctx.hunter
	local b=h and h.beats
	return if b and b.hold and b.free then b else nil
end

-- Whether that instant was under its own out-breath. Without a creature to
-- ask, the bed keeps the same time by itself.
function Nest:under(at,slack)
	if self.deepUntil and at<self.deepUntil then return true end
	local h=self.ctx.hunter
	if h and h.hushUntil and at<h.hushUntil then return false end
	if h and h.breathAt and h.exhaling then return h:exhaling(at,slack) end
	local t=(at-(self.sleptAt or 0))%4.4
	return t>=2-slack or t<=slack
end
local function covered(self)
	local ctx=self.ctx
	return ctx.cover~=nil and ctx.cover(self.wrist.Position)>=20
end
function Nest:safe(lag)
	return covered(self) or self:under(self.ctx.now-(lag or 0),GRACE)
end
local function late(p)
	local player=p and p.player
	local ok,ping=pcall(function() return player:GetNetworkPing() end)
	return POST+(if ok and type(ping)=="number" then math.clamp(ping,0,.2) else 0)
end

local function dice(self,salt)
	local ctx=self.ctx
	return ctx.night:dice(500+salt*37+(ctx.epoch or 0)*11)
end

function Nest:stirBy(amount,why,p)
	if self.phase~="Asleep" and self.phase~="Band" or amount<=0 then return end
	self.level=math.min(1,self.level+amount)
	self.busyAt=self.ctx.now
	if self.level>=1 then self:rouse(why,p) end
end

function Nest:heard(kind,strength,point,p)
	-- Lungs are counted by the second, in feet().
	if kind=="Breath" then return
	-- And its own strap by how far it comes, in drawn(). It has that on its wrist.
	elseif kind=="Haul" and (p and p.hold and string.match(p.hold.id,"^Strap%d$")
		or point and (point-self.handle.Position).Magnitude<.3) then return
	elseif kind=="Haul" then self:stirBy((strength-8)/EAR,"Slipped",p)
	else self:stirBy(math.max(.02,(strength-8)/EAR),kind or "Noise",p) end
end

function Nest:warmed(p)
	-- Both hands on the strap and the torch is hanging from a wrist. To see it breathe
	-- they have to look at it, and when it turns over they keep still. Neither wakes it.
	if p.hold and p.hold.kind=="Haul" or self.turn and self.turn.p==p
		or self.ctx.now-(self.worked[p.slot] or -9)<WATCHED then return end
	local to=self.ctx.hunter.position+UP*.6-p.root.Position-UP*(if p.crouch then .75 else 1.48)
	if p.aim and to.Magnitude>.1 and p.aim:Dot(to.Unit)<.85 then return end
	local ctx=self.ctx
	local now=ctx.now
	if not self.felt then
		-- It cannot see it. It can feel it. Its face comes round to the warmth and
		-- its breath catches, and nothing else happens, once.
		self.felt=now
		local held=ctx.hunter.held
		if held then held.ear,held.earUntil=p.root.Position+UP*1.2,now+CATCH+1.2 end
		if ctx.hunter.root and not self.turn then
			ctx.hunter.root:SetAttribute("Turn","Warm")
			ctx.hunter.root:SetAttribute("Turned",workspace:GetServerTimeNow())
		end
		beats(self):hush(CATCH)
		ctx.emit("NestWarm",self.hollow.Position,tostring(p.slot))
		ctx.trace("Nest","Warm / "..p.slot)
		return
	end
	if now<self.felt+CATCH+.6 then return end
	self:stirBy(LIGHT,"Light",p)
end
function Nest:touched(p)
	if self.ctx.now<(self.skin[p.slot] or 0) then return end
	self.skin[p.slot]=self.ctx.now+1.2
	self:stirBy(TOUCH,"Touched",p)
end

local function lit(self)
	return self.ctx.grid:ward(ROOM)==true
end
local function away(self,point,p)
	return ((p.root.Position-point)*FLAT).Magnitude
end

-- Down it goes. Whoever may be looking has been asked already.
local function lie(self)
	local ctx=self.ctx
	local b=beats(self)
	if b then
		local ok=b:hold("Sleep",self.hollow.Position+UP*1.4,self.hollow.LookVector,{
			heard=function(...) self:heard(...) end,
			touched=function(p) self:touched(p) end,
			warmed=function(p) self:warmed(p) end,
		})
		if not ok then return false end
	end
	self.returning,self.bedded=nil,true
	self.blockedHome=nil
	self.phase,self.sleptAt,self.home,self.calmAt="Asleep",ctx.now,nil,nil
	self.felt,self.stared=nil,nil
	for _,ring in self.racket do
		if ring.on then ring.due,ring.late=ctx.now+QUIETEN,nil end
	end
	self.floor=math.min(.3,.12*self.wakes)
	self.away,self.deepUntil=nil,nil
	self.level=if self.wakes>0 then self.floor+.12 else 0
	self.shown=0
	self.rowAt=ctx.now+.3
	ctx.emit("NestSleep",self.hollow.Position)
	ctx.trace("Nest","Asleep / "..self.undone)
	ctx.dirty=true
	return true
end

-- Up. Anything on its wrist is let go of first. A bell goes on ringing, and now
-- there is something to be got out of that.
function Nest:rouse(why,p)
	if self.phase~="Asleep" and self.phase~="Band" then return end
	local ctx=self.ctx
	self:release()
	self.wakes+=1
	self.phase,self.level,self.shown="Rouse",0,0
	self.upAt=ctx.now+ROUSE
	local b=beats(self)
	if b then b:hold("Rouse",ctx.hunter.position or self.hollow.Position+UP*1.4,self.hollow.LookVector,{}) end
	ctx.emit("NestWoke",self.wrist.Position,tostring(why).."/"..(if p then p.slot else 0))
	ctx.trace("Nest","Woke / "..tostring(why).." / "..(if p then p.slot else 0))
	ctx.dirty=true
end

-- Off the strap, and nothing of it left holding anybody.
function Nest:release()
	local haul=self.ctx.haul
	self:turnOver()
	self.strap=nil
	for _,h in self.straps do
		if haul.rows[h.Name] then haul:remove(h.Name) end
		idle(h)
	end
end
-- Every row off and every handle put by.
function Nest:settle()
	self.pausedPan=nil
	local haul=self.ctx.haul
	self:release()
	for _,t in self.racket do
		if haul.rows[t.id] then haul:remove(t.id) end
		t.on,t.keeper,t.slipped=false,nil,nil
		idle(t.handle)
	end
	self.nextRacket,self.ringing,self.secondRing,self.thirdRing,self.drip=nil,nil,nil,nil,nil
end

-- The strap -----------------------------------------------------------------------------
-- Hold it, and the end of it comes out through its buckle. When, and how fast, is all
-- there is to it. Somebody who has had it sit up on them three times gets an easier
-- one. Nobody says so.
local function gentle(self)
	local times=(self.ctx.night.mercy or 0)+self.wakes
	return if times>=5 then .5 elseif times>=3 then .7 else 1
end
-- While it has somebody by the wrist there is no strap to be had, by them or by anybody.
-- A word on the screen that does nothing would only be tried again. It is the same while that
-- hand is on the hats.
local function clasping(self)
	return self.away==true or self.turn~=nil and self.turn.kind=="Clasp"
end
-- The foreman's pass lies in the row.
local function complete(self)
	local hats=self.ctx.night.hats
	return hats~=nil and hats.pass==true
end
local function buckle(self)
	local ctx=self.ctx
	local i=self.undone+1
	local h=self.straps[i]
	if not h then return end
	local slot,thing=ctx.rules.Hands.Trace,ctx.rules.Hands.Things.Strap
	-- What has come out stays out, though it has been up since.
	local begun=self.begun
	local from=if begun and begun.i==i then begun.at else 0
	self.strap={i=i,at=from,long=slot.Length/slot.Sections}
	local pace=if complete(self) then STONE else 1
	ctx.haul:add(h.Name,{solver="Trace",part=h,at=from*slot.Length,bend=0,seconds=thing.seconds*pace,hurried=thing.hurried*pace,
		label="Undo buckle",hands=1,steps=#self.straps,step=i,
		can=function(p)
			-- Nobody needs telling why.
			if self.phase~="Asleep" or clasping(self) then return false end
			if p.hand then return false,"Free your hands" end
			return true
		end,
		onMove=function(row,p) self:drawn(row,p) end,
		onDone=function(_,p) self:unfasten(i,p) end})
	h:SetAttribute("Proof",clasping(self))
end

-- It moved. What that costs depends on what it was doing at the time.
function Nest:drawn(row,p)
	local s,turn=self.strap,self.turn
	if not s then return end
	local now,at=self.ctx.now,row.state.at
	local far=(at-s.at)*s.long
	s.at=at
	if far<=0 or far>.4 then return end
	self.begun={i=s.i,at=at}
	self.pulledAt=now
	if p then self.worked[p.slot]=now end
	if turn then
		if now>turn.at+FLINCH then turn.moved+=far end
		if turn.moved>PULLED then self:pulled(p or turn.p) return end
	end
	local worth=PULL*far/self.ctx.rules.Hands.Trace.Pace*(1+(HASTE-1)*row.state.hurry)*gentle(self)
	-- With the number right it hears no quiet hand at all, whichever way it is breathing.
	local right=complete(self)
	if right and row.state.hurry<.5 then return
	elseif not covered(self) and not self:under(now-late(p),GRACE) then worth*=LOUDER end
	self:stirBy(worth,"Strap",p)
	if self.phase=="Asleep" and p and s.i>=self.turnBuckle and s.i<BUCKLES and not self.turn and not self.passed and not right and beats(self)
		and at>=(self.turnFrom or .45) then self:turnTo(p) end
end

local function hands(self)
	local n=0
	for _,p in self.ctx.crew do if up(p) and not p.hide and not self.ctx.night:absent(p) then n+=1 end end
	return n
end

function Nest:unfasten(i,p)
	if self.phase~="Asleep" or self.undone>=i then return end
	local ctx=self.ctx
	local h=self.straps[i]
	self.undone=i
	self.strap,self.begun=nil,nil
	ctx.haul:remove(h.Name)
	idle(h)
	h:SetAttribute("Undone",true)
	ctx.emit("Buckle",h.CFrame.Position,i.."/"..(if p then p.slot else 0))
	ctx.trace("Buckle",i.." / "..(if p then p.slot else 0).." / "..("%.2f"):format(self.level))
	self.rowAt=ctx.now+.25
	-- This is the consequence of the saved second click, once. A disconnected
	-- crew never has to cover two posts with one pair of hands.
	if i==2 and hands(self)==1 and beats(self) and not complete(self) then
		for _,t in self.racket do
			if t.id=="DripPan" then self:begin(t,true) break end
		end
	end
	-- The middle clasp snaps back. In shallow sleep it hears the racket
	-- through the open strap. A quiet pull between rings gets away with it.
	if i==2 and not complete(self) and self.calmHome and (self.ringing or self.drip and self.level>=.3) then
		local alarm=self.ringing or self.drip
		alarm.late=true
		ctx.emit("Racket",alarm.handle.CFrame.Position,alarm.id.."/Late")
		self:rouse(alarm.id,p)
		-- Follow the ringing out first. Come back by the Maintenance door,
		-- where somebody may have stepped out to wait for the bed.
		self.returning={by=ctx.now+ROUSE+24,index=1,search=true}
	end
	if i<BUCKLES then
		ctx.checkpoint:mark(ctx.night:keep())
		ctx.dirty=true
	else self:off(p) end
end

-- For Hats -------------------------------------------------------------------------------
function Nest:counting(on)
	on=on==true or nil
	if self.away==on then return end
	self.away=on
	local s=self.strap
	local h=s and self.straps[s.i]
	if h then
		local row=self.ctx.haul.rows[h.Name]
		-- The wrist moves away, but an established grip waits at its exact notch.
		if row then
			row.paused=on
			h:SetAttribute("PausedAt",if on then row.state.at else nil)
		end
		h:SetAttribute("Proof",clasping(self))
	end
	self.ctx.dirty=true
end
function Nest:lighter(by,most)
	self.light=math.min(most,(self.light or 0)+by)
end
function Nest:counted()
	self.light=0
	self.level=math.min(self.level,.2)
	-- The one they are at is easier from here on as well.
	if self.strap then
		local h=self.straps[self.strap.i]
		local row=self.ctx.haul.rows[h.Name]
		if row and row.hands[1] then
			-- Somebody has it in their hand. It goes easier from here, and the hand stays on it.
			local state=row.state
			state.slow,state.fast=state.slow/STONE,state.fast/STONE
			h:SetAttribute("Slow",state.slow)
			h:SetAttribute("Fast",state.fast)
			return
		end
		self.ctx.haul:remove(h.Name)
		idle(h)
		self.strap=nil
		self.rowAt=self.ctx.now+.25
	end
end
function Nest:deep(seconds)
	if self.phase~="Asleep" then return end
	self.deepUntil=self.ctx.now+seconds
	local b=beats(self)
	if b then b:hush(seconds) end
	self.ctx.dirty=true
end
-- How deeply it can still sleep.
local function bottom(self)
	return math.min(SHALLOW,self.floor+(self.light or 0))
end

-- What it does in its sleep --------------------------------------------------------------
-- One of three, once in a night, and never the one these people had last time.
function Nest:turnTo(p)
	local ctx=self.ctx
	local roll=dice(self,3+self.wakes)
	local list={}
	for _,kind in TURNS do if kind~=self.last then table.insert(list,kind) end end
	local kind=list[roll(1,#list)]
	local span=LAST[kind]
	local seconds=roll(span[1]*10,span[2]*10)/10
	-- Whether or not they keep still for it, that was it.
	self.last,self.passed=kind,true
	self.turn={kind=kind,p=p,root=p.root,from=p.root.Position,at=ctx.now,untilAt=ctx.now+seconds,moved=0}
	local h=ctx.hunter
	if h.root then
		h.root:SetAttribute("Turn",kind)
		h.root:SetAttribute("Turned",workspace:GetServerTimeNow())
	end
	-- Out of their hand and into its own.
	if kind=="Clasp" then
		ctx.haul:drop(p)
		if self.strap then self.straps[self.strap.i]:SetAttribute("Proof",true) end
	elseif kind=="Hush" then beats(self):hush(seconds) end
	ctx.emit("NestTurn",self.wrist.Position,kind.."/"..p.slot)
	ctx.trace("Turn",kind.." / "..p.slot.." / "..seconds)
	ctx.dirty=true
end
function Nest:turnOver(passed)
	local turn=self.turn
	if not turn then return end
	self.turn=nil
	if turn.kind=="Clasp" and self.strap then self.straps[self.strap.i]:SetAttribute("Proof",false) end
	self.worked[turn.p.slot]=self.ctx.now
	local h=self.ctx.hunter
	if h and h.root then h.root:SetAttribute("Turn",nil) end
	if passed then
		self.ctx.emit("NestTurnOver",self.wrist.Position,turn.kind.."/"..turn.p.slot)
	end
	self.ctx.dirty=true
end
function Nest:pulled(p)
	self.ctx.emit("NestPulled",self.wrist.Position,tostring(p and p.slot or 0))
	self:rouse("Pulled",p)
end

local function turning(self,now)
	local turn=self.turn
	local p=turn.p
	if not up(p) or p.root~=turn.root then
		-- There is nobody there any more. It dreams of something else.
		self:turnOver(true)
		return
	end
	if now<=turn.at+.5 then turn.from=p.root.Position
	elseif away(self,turn.from,p)>STEP then self:pulled(p) return end
	if turn.kind=="Roll" then
		-- Its ear goes to where a face is that has leant in to see.
		local held=self.ctx.hunter.held
		if held then
			local eye=p.root.Position+UP*(if p.crouch then .75 else 1.48)
			local to=self.handle.Position-eye
			held.ear,held.earUntil=eye+to.Unit*math.clamp(to.Magnitude-1.95,0,1.4),now+.6
		end
	end
	if now>=turn.untilAt then self:turnOver(true) end
end

-- What the others are for ------------------------------------------------------------------
-- The pipe above the bed runs toward the Cafeteria. Only the pan itself
-- makes a noise for Marsh. The pipe carries the sound to the listener.
local function pipe(self,t,detail)
	local bed=self.hollow.Position
	local toward=(t.handle.CFrame.Position-bed)*FLAT
	self.ctx.emit("Pan",bed+UP*4+toward.Unit*6,detail)
end

function Nest:begin(t,solo)
	local ctx=self.ctx
	local now=ctx.now
	t.late=nil
	t.on,t.at,t.due,t.nextBeat,t.loudAt=true,now,now+(if solo then 42 else QUIETEN),now,0
	if solo then
		self.drip=t
		t.warned=nil
		pipe(self,t,"Pipe")
	elseif self.secondRing then self.thirdRing=t
	elseif self.ringing then self.secondRing=t else self.ringing=t end
	t.handle:SetAttribute("Proof",false)
	ctx.haul:add(t.id,{solver="Slide",part=t.handle,at=0,catch=t.row.catch,hands=1,
		ends=solo==true,label=if solo then t.row.label else t.row.label.." and hold",
		gauge=if solo then nil else function(row) return row.at/.8 end,
		why=if solo then nil else function(row) return if row.at>=.8 then "quiet for as long as you hold it" else nil end,
		onEvent=function(_,name,p)
			-- It goes down the pipes as well.
			if (name=="scrape" or name=="yank") and ctx.now>t.loudAt then
				t.loudAt=ctx.now+1
				-- Three of them in a hurry at once should cost the crew one loud mistake.
				self:stirBy(CLUMSY/math.max(1,hands(self)-1),t.id,p)
			end
		end,
		onDone=function(_,p) self:quiet(t,p) end})
	ctx.emit("Racket",t.handle.CFrame.Position,t.id.."/On")
	ctx.trace("Racket",t.id)
	ctx.dirty=true
end
function Nest:quiet(t,p,keeper)
	if not t.on then return end
	local ctx=self.ctx
	t.on=false
	if self.drip==t then self.drip=nil
	else
		if self.ringing==t then self.ringing,self.secondRing=self.secondRing,self.thirdRing
		elseif self.secondRing==t then self.secondRing=self.thirdRing end
		self.thirdRing=nil
	end
	if keeper then
		t.keeper=true
	else
		ctx.haul:remove(t.id)
		idle(t.handle)
	end
	local gap=GAPS[math.clamp(self.count or 1,1,#GAPS)]
	if not self.ringing and not self.nextRacket then
		self.nextRacket=ctx.now+self.racketRoll(gap[1]*10,gap[2]*10)/10
	end
	ctx.emit("Racket",t.handle.CFrame.Position,t.id.."/"..(if p then "Off" else "Gone"))
	ctx.trace("Racket",t.id.." / "..(if p then p.slot else "by itself").." / "..("%.1f"):format(ctx.now-t.at))
	ctx.dirty=true
end

-- Quiet from the last fifth of the way on, and for as long as they stay there. It
-- never latches. Only Haul's validated hand counts, even at rest.
local function attending(self,t)
	local row=self.ctx.haul.rows[t.id]
	local hand=row and row.hands[1]
	if hand and up(hand.p) and hand.p.hold==hand.hold then return hand,row.at>=.80 end
end

local function strike(ctx,t,now)
	if now<t.nextBeat then return end
	t.nextBeat=now+t.row.beat
	local at=t.handle.CFrame.Position
	ctx.emit(t.row.cue,at,t.id)
	ctx.noise(at,ctx.rules.Noise.Tin,"Decoy",nil,t.id)
end

-- True once the last hand on the strap has been gone for that long.
local function dismiss(self,now)
	if not self.strapAt or now-self.strapAt<NOBODY-1e-6 then return false end
	local ctx=self.ctx
	for _,t in self.racket do
		-- Once the solo pan has woken him, resuming it with zero time
		-- left would wake him again on every attempt at the next buckle.
		if t==self.drip and not t.late then
			self.pausedPan={pan=t,left=math.max(0,t.due-now)}
		end
		if t.on then self:quiet(t)
		elseif t.keeper then
			t.keeper,t.slipped=nil,nil
			ctx.haul:remove(t.id)
			idle(t.handle)
			ctx.emit("Racket",t.handle.CFrame.Position,t.id.."/Gone")
		end
	end
	self.nextRacket=nil
	return true
end
local function racket(self,now)
	local ctx=self.ctx
	local count=math.clamp(hands(self)-1,0,#self.racket)
	self.count=count
	if dismiss(self,now) then return end
	if self.pausedPan then
		local paused=self.pausedPan
		self.pausedPan=nil
		if count==0 and not complete(self) then
			self:begin(paused.pan,true)
			paused.pan.due=now+paused.left
		end
	end
	if count>0 and self.drip then
		local pan=self.drip
		self:quiet(pan)
		self:begin(pan)
	end
	local held=0
	for _,t in self.racket do
		if not t.keeper then continue end
		-- A replacement hand can take over between ticks without losing its grip.
		local hand,quiet=attending(self,t)
		if hand then
			held+=1
			-- Nothing goes back under a hand by itself. If something should ever push it off
			-- the end, it sounds.
			if not quiet then
				t.slipped=true
				strike(ctx,t,now)
			elseif t.slipped then
				t.slipped=nil
				ctx.emit("Racket",t.handle.CFrame.Position,t.id.."/Off")
			end
		else
			t.keeper,t.slipped=nil,nil
			ctx.haul:remove(t.id)
			idle(t.handle)
			-- Keep the same post available to the next hand. Its first
			-- beat is due immediately, even if all the others are held.
			if self.phase=="Asleep" then self:begin(t) end
		end
	end
	local free=count-held
	if self.phase=="Asleep" or free<1 then
		if free<3 and self.thirdRing then self:quiet(self.thirdRing) end
		if free<2 and self.secondRing then self:quiet(self.secondRing) end
		if free<1 and self.ringing then self:quiet(self.ringing) end
	end
	for _,t in self.racket do
		if not t.on then continue end
		local hand,quiet=attending(self,t)
		if quiet and t~=self.drip then
			self:quiet(t,hand.p,true)
			held+=1
			continue
		end
		strike(ctx,t,now)
		if t==self.drip and not t.warned and now>=t.due-12 and now<t.due and self.phase=="Asleep" then
			t.warned=true
			pipe(self,t,"PipeWarning")
		end
		if now>=t.due and self.phase=="Asleep" then
			if not t.late then
				t.late=true
				ctx.emit("Racket",t.handle.CFrame.Position,t.id.."/Late")
				if t==self.drip then self:rouse(t.id) end
			end
		end
	end
	if not self.nextRacket or now<self.nextRacket or self.phase~="Asleep" then return end
	if count<=held then self.nextRacket=now+2 return end
	self.nextRacket=nil
	local active=if self.thirdRing then 3 elseif self.secondRing then 2 elseif self.ringing then 1 else 0
	if active+held>=count then return end
	for _=1,#self.order do
		self.turnOf=(self.turnOf or 0)%#self.order+1
		local pick=self.racket[self.order[self.turnOf]]
		if pick.on or pick.keeper then continue end
		if active+held+1<count then self.nextRacket=now+(if count==3 then 4 else 7) end
		self:begin(pick)
		break
	end
end

-- The band --------------------------------------------------------------------------------------
local orange,rust,leather=Color3.fromRGB(150,66,24),Color3.fromRGB(70,54,46),Color3.fromRGB(38,33,28)
-- A cuff off a thing with thin wrists, and the straps that kept it there.
local function dress(model)
	local origin=model.PrimaryPart
	for _,p in model:GetChildren() do
		if p:IsA("BasePart") and p~=origin and not p:GetAttribute("Kind") then p:Destroy() end
	end
	local function add(name,size,at,color,material)
		local p=piece(model,name,size,origin.CFrame*at,color,material)
		p.Anchored,p.Massless=false,true
		local weld=Instance.new("WeldConstraint")
		weld.Part0,weld.Part1,weld.Parent=origin,p,p
		return p
	end
	for i=0,9 do
		local turn=A(0,i*math.pi/5,0)
		add("Cuff",V(.112,.17,.02),turn*C(0,.10,-.167),if i%4==1 then rust else orange,Enum.Material.Metal)
	end
	add("Lamp",V(.05,.05,.02),C(0,.11,-.182),Color3.fromRGB(255,178,92),Enum.Material.Neon)
	for i=1,3 do add("Tail",V(.05,.012,.3),A(0,i*2.1,0)*C(.05,.008,-.27),leather,Enum.Material.Fabric) end
	model:SetAttribute("Band",true)
end
-- The Climb has one of these too, in somebody's hand.
Nest.dress=dress

local function record(self)
	local records=self.ctx.cargo.records
	return records and records[BAND]
end
local function lay(self,pose)
	local cargo=self.ctx.cargo
	local item=record(self) or {id=BAND,def=DEF,generation=0}
	item.home,item.pose,item.safe=pose,pose,pose
	item.state,item.available="Settling",self.ctx.now
	item.owner,item.pocket,item.recallAt,item.votes,item.missingAt=nil,nil,nil,nil,nil
	cargo.records[BAND]=item
	return item
end
-- Straight into a pocket, or a hand if both of those are full.
local function give(self,item,p)
	local ctx=self.ctx
	local pocket=if not p.belt[1] then 1 elseif not p.belt[2] then 2 else nil
	if not pocket and p.hand then
		local spot=ctx.cargo.sites:drop(p,item)
		lay(self,spot or item.home)
		return false
	end
	if item.grip then
		if ctx.handles[BAND]==item.grip then ctx.handles[BAND]=nil end
		item.grip:Destroy()
		item.grip=nil
	end
	if item.model then item.model:Destroy() item.model=nil end
	item.owner,item.progressAt,item.closest=p,ctx.now,math.huge
	item.start,item.last,item.met,item.votes=p.root.Position,p.root.Position,{},{}
	item.missingAt,item.available=nil,nil
	item.generation+=1
	p.selected=0
	if pocket then
		item.state,item.pocket="Belt",pocket
		p.belt[pocket]=BAND
	else
		item.state,item.pocket,p.hand="Hand",nil,BAND
		item.pose=ctx.cargo.sites:carry(p,item)
	end
	ctx.dirty=true
	return true
end

function Nest:off(p)
	local ctx=self.ctx
	self.phase,self.bandAt,self.stopped="Band",ctx.now,nil
	self.bandRoom=ROOM
	-- There is nothing on its wrist to mind about now.
	self.level=math.min(self.level,.2)
	if self.drip then self:quiet(self.drip) end
	if self.thirdRing then self:quiet(self.thirdRing) end
	if self.secondRing then self:quiet(self.secondRing) end
	if self.ringing then self:quiet(self.ringing) end
	self:settle()
	local floor=self.base*C(.4,0,-3.4)
	local item=lay(self,floor)
	if p and up(p) then give(self,item,p) end
	local h=ctx.hunter
	if h and h.root then h.root:SetAttribute("Banded",false) end
	ctx.emit("BandOff",self.wrist.Position,tostring(p and p.slot or 0))
	ctx.trace("Band","Off / "..(p and p.slot or 0))
	ctx.night:fact("band",p and p.slot)
	-- The generator takes the feed back. A crew already working the board has priority.
	local g=ctx.grid
	if g.primary~="L03" and not g.pending and not g.vote and not g.pinned then
		g.previous,g.caller=g.primary,0
		g.pending={room="L03",at=ctx.now+3,slot=0}
		g.revision+=1
		ctx.emit("GridWarning",ctx.rooms[g.primary].Position,g.primary..">L03")
	end
end

function Nest:canLift(p)
	local item=record(self)
	local owner=item and item.owner
	if not owner or owner==p then return false,"Nothing there" end
	if p.hand then return false,"Free your hands" end
	return true
end
function Nest:lift(p)
	local ok,why=self:canLift(p)
	if not ok then return false,why end
	local ctx=self.ctx
	local item=record(self)
	local owner=item.owner
	if item.pocket then
		if owner.belt[item.pocket]==BAND then owner.belt[item.pocket]=nil end
		if owner.selected==item.pocket then owner.selected=0 end
	elseif owner.hand==BAND then owner.hand=nil end
	item.owner,item.pocket=nil,nil
	give(self,item,p)
	ctx.emit("Pass",p.root.Position,BAND)
	ctx.trace("Band",owner.slot.." to "..p.slot)
	return true
end

-- A wipe returns the crew to the car, not the unread band. Keep the last
-- room reached and put it on a clear floor there. Old saves, a blocked
-- landing and a band already in the bay use the original car fallback.
local function hang(self)
	local ctx=self.ctx
	local car=ctx.car
	local floor=car.CFrame*C(0,-car.Size.Y*.5,0)
	local item=lay(self,floor)
	local room=self.bandRoom
	local nav=ctx.hunter and ctx.hunter.nav
	local node=nav and room and nav.byId[room]
	if node and room~="L09" then
		for _,offset in {V(),V(2,0,0),V(-2,0,0),V(0,0,2),V(0,0,-2)} do
			local hit=workspace:Raycast(node.point+offset+UP,-UP*5,ctx.rays)
			if hit and hit.Normal.Y>.98 and ctx.roomAt(hit.Position+UP)==room and ctx.cargo.sites:clear(item,C(hit.Position)) then
				lay(self,C(hit.Position))
				return
			end
		end
	end
	for _,at in {{2,0},{2,3},{-1,0},{4,-3},{0,5},{-3,3},{0,0}} do
		local hit=workspace:Raycast((floor*C(at[1],2,at[2])).Position,-UP*4,ctx.rays)
		local pose=hit and C(hit.Position)
		if pose and ctx.cargo.sites:clear(item,pose) then lay(self,pose) return end
	end
end

local function aboard(ctx,at)
	local d=ctx.car.CFrame:PointToObjectSpace(at)
	local s=ctx.car.Size*.5
	return math.abs(d.X)<s.X and math.abs(d.Z)<s.Z and math.abs(d.Y)<=s.Y+.3
end
-- Whether it would be, for anybody who wants to know before they put their back into it.
function Nest:shows()
	local ctx=self.ctx
	if self.read or not ctx.night.facts.band then return true end
	local item=record(self)
	local owner=item and item.owner
	if item and not (if owner then ctx.inCar(owner) else aboard(ctx,item.pose.Position)) then return false,"It wants the wristband" end
	return true
end
function Nest:signed(p)
	local ctx=self.ctx
	if self.read or not ctx.night.facts.band then return true end
	local ok,why=self:shows()
	if not ok then return false,why end
	self.read=true
	local lever=ctx.handles.Arm
	ctx.emit("BandRead",if lever then lever.CFrame.Position else ctx.car.CFrame.Position,tostring(p.slot))
	ctx.trace("Band","Read / "..p.slot)
	ctx.checkpoint:mark(ctx.night:keep())
	return true
end

-- The carrier can hear the shortcut in the ducts. Never steal the actor
-- from a chase, a decoy, a watched corner or the lift.
local function returning(self,p,now)
	local ctx=self.ctx
	local h,b=ctx.hunter,beats(self)
	if self.read or ctx.shift.armed or self.phase~="Gone" or not b or not h.nav or not up(p) then return end
	if ctx.allowHunter==false or p.hide or h.held or h:busy() or h.senses.memory or h.vigil or b.over or b.call then return end
	local kind=b:active()
	if kind and kind~="Shadow" then return end
	local at=p.root.Position
	local mouth=h.nav.byId.L05toL09
	if mouth and not self.crossed and h.position and p.room~="L09" then
		local gap=(mouth.point-at).Magnitude
		if gap>=42 and gap<=102 and not h.director:observed(h.position) then
			local post=if ctx.grid:ward("L05") then h.nav.byId.L09toL05 else mouth
			local function listen()
				local band=record(self)
				if ctx.shift.armed or self.read or not band or not band.owner or h.senses.memory or b:active() then return end
				b:visit({to=post.point,stand=post.point,within=4,listen={12,16}})
			end
			if post and not h.physics:protected(post.point) and b:above(post.point,listen) then
				b:finish("Cut off")
				self.crossed=true
				return
			end
		end
	end
	if ctx.inCar(p) then return end
	-- The band falls quiet under a lamp. The room is safe, its threshold
	-- is not. Listen at the live feed once per island, until a decoy wins.
	if ctx.grid:ward(p.room) then
		if self.island~=p.room and h.position and ctx.rooms[p.room] then
			self.island=p.room
			b:visit({to=ctx.rooms[p.room].Position,listen={9,14}})
		end
		return
	end
	if kind=="Shadow" and b.row.person==p then
		-- Only the standing tick carries. A carrier who crept and stopped
		-- before the backswing made no noise for him to investigate.
		local last=self.answer
		if last and last.ticked and last.root==p.root and now-last.at>2 and now-last.at<4
			and (at-last.point).Magnitude<6 and h.position then
			b:visit({to=last.point,within=5,listen={5,9}})
		end
		return
	end
	if now>=(self.nextTrail or 0) and (not h.position or (at-h.position).Magnitude>26) then
		self.nextTrail=now+6
		b:shadow(p)
	end
end

-- Each machine coasts until the band leaves its end of the building.
-- Crossing by either route works. Running the whole way spends the cover faster.
local function runDown(self,at)
	local ctx=self.ctx
	local distance=(at-self.hollow.Position).Magnitude
	if not self.fanOut and distance>=42 then
		self.fanOut=true
		self.exposed=1
		ctx.jobs.ventilation=false
		if not self.lastCut then
			self.lastCut="Fan"
			ctx.emit("RunDown",ctx.rooms.L06.Position,"Fan")
		end
	elseif not self.wheelOut and distance>=110 then
		self.wheelOut=true
		self.exposed=3
		ctx.jobs.generator=false
		local crank=ctx.handles.Crank
		if crank then crank:SetAttribute("Rate",0) end
		if self.lastCut~="Crank" then
			self.lastCut="Crank"
			ctx.emit("RunDown",ctx.rooms.L03.Position,"Crank")
		end
		local night=ctx.night
		if night.pumps.on then
			night.pumps={on=false,at=ctx.now}
			ctx.emit("Pumps",nil,"Off")
		end
		night.pumpAt=math.huge
	end
end

-- A second stride before the answer fades carries through the shadow.
-- Leave the beat alive so it can recognise a loud step by its own carrier.
local function knock(self,p)
	local ctx=self.ctx
	if self.exposed>0 then self.exposed-=1 end
	self.answer=nil
	ctx.emit("BandLoud",p.root.Position)
	ctx.noise(p.root.Position,if p.sprint then 96 elseif p.crouch then 48 else 72,"Step",p.slot,"Band")
end

local function answer(self,p,now)
	local ctx=self.ctx
	local b=beats(self)
	local h=ctx.hunter
	if self.read or p.hide or ctx.inCar(p) or self.phase~="Gone" or not b then return end
	local last=self.answer
	if last and last.root==p.root and now-last.at<=(if p.crouch then 5 else 4) then
		knock(self,p)
	else
		self.answer={root=p.root,at=now,point=p.root.Position,ticked=not p.crouch}
		ctx.emit("BandStep",p.root.Position)
		if h.position then ctx.emit("BandAnswer",h.position) end
	end
end

local function carried(self,now)
	local ctx=self.ctx
	local item=record(self)
	if not item then
		if not self.read and ctx.night.act==6 then hang(self) end
		return
	end
	item.progressAt=now
	if item.model and item.model~=self.dressed and item.model.PrimaryPart then
		self.dressed=item.model
		if not item.model:GetAttribute("Band") then dress(item.model) end
	end
	local p=item.owner
	if ctx.night.act==6 then
		if up(p) and ctx.rooms[p.room] then self.bandRoom=p.room end
		runDown(self,if up(p) then p.root.Position else item.pose.Position)
	end
	local hip=self.hip
	if not up(p) then
		self.answer=nil
		if hip and hip.Parent then hip.Parent,ctx.handles[HIP]=nil,nil end
		return
	end
	if now>=(self.listenAt or 0) then
		self.listenAt=now+.4
		-- A ramp has no level floor to drop it on. Keep the last place that had.
		local spot=ctx.cargo.sites:drop(p,item)
		if spot then item.safe=spot end
		returning(self,p,now)
	end
	local s=p.validated
	local walked=s and s.travelled
	if walked then
		local last=self.walked
		-- A cut exposes the first few rattles, then the clasp settles.
		local swing=if self.exposed>0 then STRIDE*.5 else STRIDE
		if last.root~=p.root or last.guard~=s then
			self.answer=nil
			self.walked={root=p.root,guard=s,at=walked}
		elseif self.answer and now-self.answer.at<=.9 and walked-last.at>=swing then
			-- The loose clasp hits the case on the backswing. Check the
			-- same hand and let a stop, cover or light swallow the sound.
			if self.read or p.hide or ctx.inCar(p) or ctx.grid:ward(p.room) then
				self.answer=nil
			else
				knock(self,p)
			end
		elseif walked-last.at>=STRIDE*2 then
			-- The right foot, and that hand with it.
			last.at=walked
			if not p.crouch then ctx.noise(p.root.Position,TICK,"Step",p.slot,"Band") end
			if not ctx.grid:ward(p.room) then answer(self,p,now) else self.answer=nil end
		end
	end
	if now<(self.hipAt or 0) then return end
	self.hipAt=now+.1
	local near=false
	for _,q in ctx.crew do
		if q~=p and up(q) and not q.hand and (q.root.Position-p.root.Position).Magnitude<9 then near=true end
	end
	if not near or p.hide and not ctx.night:absent(p) then
		if hip and hip.Parent then hip.Parent,ctx.handles[HIP]=nil,nil end
		return
	end
	if not hip then
		hip=Instance.new("Part")
		hip.Name=HIP
		hip.Size,hip.Transparency=V(.4,.4,.4),1
		hip.Anchored,hip.CanCollide,hip.CanTouch,hip.CanQuery,hip.CastShadow=true,false,false,false,false
		for name,value in {Kind="Work",Label="Take the wristband",Hold=.5} do hip:SetAttribute(name,value) end
		self.hip=hip
	end
	-- Behind the hip, where nobody looks at their own.
	hip.CFrame=(if p.hide then p.lastPose else p.root.CFrame)*C(.95,-.55,.55)
	hip:SetAttribute("Room",p.room or "")
	if not hip.Parent then hip.Parent,ctx.handles[HIP]=ctx.world.Handles,hip end
end

-- Beginning and going back ---------------------------------------------------------------------------
local function strew(self)
	local ctx=self.ctx
	if self.strewn==ctx.night.seed then return end
	self.strewn=ctx.night.seed
	self.litter:ClearAllChildren()
	table.clear(self.patches)
	local roll=ctx.night:dice(61)
	local list=table.clone(LITTER)
	for i=#list,2,-1 do
		local j=roll(1,i)
		list[i],list[j]=list[j],list[i]
	end
	for _,at in list do
		if #self.patches==PATCHES then break end
		local spot=self.base*C(at[1],0,at[2])
		local hit=workspace:Raycast(spot.Position+UP*2,-UP*3,ctx.rays)
		if not hit or math.abs(hit.Position.Y-self.base.Y)>.2 then continue end
		table.insert(self.patches,hit.Position)
		for k=1,8 do
			local glass=k%4~=0
			local size=if glass then V(.14+roll(0,30)/100,.02,.1+roll(0,22)/100) else V(.62,.01,.84)
			local p=piece(self.litter,if glass then "Shard" else "Sheet",size,
				C(hit.Position+V(roll(-100,100)/100,.012+k*.003,roll(-100,100)/100))*A(0,roll(0,628)/100,0),
				if glass then Color3.fromRGB(150,172,165) else Color3.fromRGB(156,148,122),if glass then Enum.Material.Glass else Enum.Material.Cardboard)
			if glass then p.Transparency=.4 end
		end
	end
end

local function unpackState(self,text)
	self.undone,self.passed,self.wakes,self.read,self.bandRoom,self.lastCut=0,false,0,false,nil,nil
	-- It is only as light a sleeper as this attempt has made it.
	for key,value in string.gmatch(text or "","(%w+)=(%w*);") do
		if key=="undone" then self.undone=math.clamp(tonumber(value) or 0,0,BUCKLES-1)
		elseif key=="passed" then self.passed=value=="1"
		elseif key=="room" and self.ctx.rooms[value] then self.bandRoom=value
		elseif key=="cut" and (value=="Fan" or value=="Crank") then self.lastCut=value
		elseif key=="read" then self.read=value=="1"
		elseif key=="last" and table.find(TURNS,value) then self.last=value end
	end
end
-- Buckles stay undone. It does not do them up again.
function Nest:save()
	-- Restoring a machine that already stopped earns no second return. A wipe starts both again.
	local cut=if self.lastCut and self.ctx.phase~="Lost" then "cut="..self.lastCut..";" else ""
	return ("undone=%d;passed=%d;read=%d;last=%s;room=%s;"):format(math.min(self.undone,BUCKLES-1),
		if self.passed then 1 else 0,if self.read then 1 else 0,self.last or "",self.bandRoom or "")..cut
end

function Nest:stage(act,facts)
	local ctx=self.ctx
	local fresh=self.epoch~=ctx.epoch
	if fresh then
		self.epoch=ctx.epoch
		self:settle()
		-- The attempt clock starts over, including the trip back to bed.
		self.lookAt,self.homeAt,self.returning,self.bedded,self.calmHome=nil,nil,nil,nil,nil
		self.blockedHome=nil
		self.strapAt,self.light,self.away,self.deepUntil=nil,nil,nil,nil
		unpackState(self,ctx.night.kept.Nest)
		strew(self)
		table.clear(self.pace)
		table.clear(self.skin)
		table.clear(self.underfoot)
		self.phase,self.dressed,self.home="Idle",nil,nil
		self.hipAt=nil
		if self.hip then self.hip.Parent=nil end
		ctx.handles[HIP]=nil
		self.listenAt,self.island=nil,nil
		table.clear(self.worked)
		self.begun=nil
		for _,h in self.straps do h:SetAttribute("At",nil) end
		self.answer,self.crossed,self.nextTrail=nil,nil,nil
		self.fanOut,self.wheelOut,self.exposed=nil,nil,0
		self.walked={}
	end
	for i,h in self.straps do h:SetAttribute("Undone",facts.band==true or i<=self.undone) end
	if act==5 and (fresh or self.phase=="Idle") then
		local roll=dice(self,1)
		self.turnFrom=roll(30,60)/100
		-- Leave the first one to learn on. An old save may already be past the second.
		self.turnBuckle=ctx.night:dice(71)(2,3)
		self.racketRoll=dice(self,2)
		self.order={}
		for i=1,#self.racket do table.insert(self.order,roll(1,i),i) end
		self.turnOf=0
		-- A bent gate means it got out before the fan stopped. It still has to
		-- come home, unless this is a fresh start at the Medical checkpoint.
		local h,cage=ctx.hunter,ctx.night.cage
		local captive=h and h.held and h.held.mode=="Caged"
		local escaped=not fresh and cage and cage.bent
		self.returning=if captive or escaped then {by=ctx.now+45,index=1} else nil
		self.calmHome=self.returning~=nil
		self.phase,self.awakeAt="Coming",ctx.now-LULL
		self:retire(ctx.now)
	elseif act==6 and self.phase~="Band" then
		self:settle()
		self.phase="Gone"
		if not self.read and facts.band and not facts.lift then hang(self) end
	end
end

-- Lying down again ----------------------------------------------------------------------------------------
-- Somebody standing, and near enough to see a bed or a cage. Whoever is on the
-- floor is not looking at anything.
local function watched(self,point)
	local sight=self.ctx.hunter.physics
	for _,p in self.ctx.crew do
		if not up(p) then continue end
		local eye=p.root.Position+UP*1.5
		if sight:sight(eye,point) or sight:sight(eye,point+UP*1.3) then return true end
	end
	return false
end
-- The first person inside hears it on the way back. A noise can turn the
-- walk into an ordinary hunt. Never keep a broken route between them and the wrist.
local function coming(self,now,trip,h,b)
	local ctx=self.ctx
	if not trip.start then
		if trip.search and now<trip.by then return true end
		if h.held and h.held.mode=="Caged" and not watched(self,h.position) then
			b:free()
			b:gone(46)
		end
		local inside=false
		for _,p in ctx.crew do
			if up(p) and ctx.roomAt(p.root.Position)==ROOM then inside=true break end
		end
		if not inside and now<trip.by then return true end
		if h.held and h.held.mode=="Caged" then b:free() end
		trip.start=now
		local door=h.nav.byId.L07toL06
		ctx.emit("HomeStep",if door then door.point else self.hollow.Position)
		ctx.trace("Nest","Coming home")
	end
	if now-trip.start>65 then return false end
	if now-trip.start<6 then return true end
	local visit=trip.visit
	if visit then
		if visit.ended then return false end
		if visit.stage~="Wait" then return true end
		trip.index+=1
	end
	local stops=if trip.search then {"L06toL07","L07toL06","Gurney"} else {"L07toL06","Gurney","Sink"}
	local stop=stops[trip.index]
	if not stop then return false end
	local node=h.nav.byId[stop]
	if not node then return false end
	trip.visit=b:visit({to=node.point,stand=node.point,listen=if trip.search then 6 else 3,leave="Stay"})
	return trip.visit~=nil
end

-- Not while it has somebody, and not in front of anybody.
function Nest:retire(now)
	local ctx=self.ctx
	local h,b=ctx.hunter,beats(self)
	if not b then return lie(self) end
	if not h.director then return false end
	-- Not with the lamps on. The night says so, and brings it as far as the light.
	if lit(self) or ctx.grid.pending and ctx.grid.pending.room==ROOM then return false end
	if self.returning then
		if h.combat and h.combat.strike or not h.held and h:busy() or h.senses and h.senses.memory then
			self.calmAt=nil
			return false
		end
		if coming(self,now,self.returning,h,b) then return false end
		self.returning=nil
		self.homeAt=nil
	end
	local shut=h.held and h.held.mode=="Caged"
	if h.combat and (h.combat.strike or not shut and h:busy()) or h.senses and h.senses.memory and (self.phase~="Coming" or self.calmHome) then
		self.calmAt=nil
		return false
	end
	self.calmAt=self.calmAt or now
	local since=now-self.awakeAt
	if since<LULL then return false end
	if (self.phase=="Awake" or self.calmHome) and now-self.calmAt<CALM then return false end
	local bed=self.hollow.Position+UP
	local near=false
	for _,p in ctx.crew do
		if up(p) and away(self,bed,p)<18 and math.abs(p.root.Position.Y-bed.Y)<8 then near=true end
	end
	local seen=h.position~=nil and watched(self,h.position) or watched(self,bed)
	-- Whatever is in the cage tonight can wait until somebody has looked away.
	if not seen and (not near or since>LONG) then return lie(self) end
	if shut then
		-- But not for ever. It is let out, and then it walks home like anything else.
		self.stared=self.stared or now
		if now-self.stared>=STARED then
			self.stared=nil
			ctx.trace("Nest","Let out")
			b:free()
		end
		return false
	end
	if b.over then return false end
	-- Somebody is watching one place or the other. It walks.
	local home=self.home
	if home and not home.ended then
		if home.stage=="Stand" or home.stage=="Wait" then return lie(self) end
		return false
	end
	if now<(self.homeAt or 0) then return false end
	self.homeAt=now+9
	-- Two failed approaches with the bed in sight. The ducts can bring it
	-- back from a different entrance, only if both ends are out of sight.
	if home and home.ended=="Blocked" then
		self.blockedHome=(self.blockedHome or 0)+1
		if self.blockedHome>=2 and b.above and b:above(bed) then
			self.blockedHome,self.home=nil,nil
			return false
		end
	end
	-- A friend died and the survivor can see the empty bed. Once noise could
	-- call him back, let him walk home without making them break the quiet.
	local trip=ctx.afterKill
	if not h.position and ctx.night.size>1 and trip and trip.act==5 and trip.loudAt and ctx.real>=trip.loudAt then
		trip.untilAt=math.min(trip.untilAt,ctx.real)
	end
	self.home=b:visit({to=bed,stand=self.hollow.Position,listen=.8,leave="Stay"})
	return false
end

-- One instant -----------------------------------------------------------------------------------------------------
local function feet(self,dt,now)
	local ctx=self.ctx
	local bed=self.hollow.Position
	local still=true
	for slot=1,4 do
		local p=ctx.crew[slot]
		if not up(p) or p.hide then self.pace[slot],self.underfoot[slot]=nil,nil continue end
		local d=away(self,bed,p)
		if d>26 or math.abs(p.root.Position.Y-bed.Y)>8 then self.pace[slot]=nil continue end
		-- Half a second of it. A step and a rest is slower than a long slide.
		local v=self.pace[slot] or 0
		v+=((p.going or 0)-v)*(1-math.exp(-dt/.25))
		self.pace[slot]=v
		if v>.8 then still=false end
		if d<=NEAR and v>EASY then
			local worth=math.min(MOST,HURRY*(v-EASY))*dt
			self:stirBy(worth*math.min(if self:safe() then HUSHED else 1,if self.away then ELSEWHERE else 1),"Step",p)
		end
		-- What it does not cover, it hears, as long as it goes on.
		if not ctx.rules.quiet(p,now) and (p.root.Position-self.wrist.Position).Magnitude<CLOSE and not covered(self) and not self:under(now,GRACE) then
			self:stirBy(LUNGS*dt*(if p.winded then WINDED else 1)*(if self.turn then 2 else 1),"Breath",p)
		end
		-- Glass is glass, however slowly.
		local on
		for i,at in self.patches do if ((p.root.Position-at)*FLAT).Magnitude<PATCH then on=i end end
		local last=self.underfoot[slot]
		if not on then self.underfoot[slot]=nil
		elseif not last or last.i~=on or ((p.root.Position-last.at)*FLAT).Magnitude>1.5 then
			self.underfoot[slot]={i=on,at=p.root.Position}
			if (p.going or 0)>.5 then
				ctx.emit("Crunch",p.root.Position-UP*3,tostring(slot))
				self:stirBy(GLASS*(if p.crouch then 1 else 1.8)*(if self.away then ELSEWHERE elseif covered(self) then .4 else 1),"Glass",p)
				if self.phase~="Asleep" and self.phase~="Band" then
					ctx.noise(p.root.Position-UP*2.6,if p.crouch then ctx.rules.Noise.CrouchWet else ctx.rules.Noise.WalkWet,"Step",slot,"Glass")
				end
			end
		end
	end
	return still
end

local function levels(self)
	local ctx=self.ctx
	local n=if self.level>=LEVELS[2] then 2 elseif self.level>=LEVELS[1] then 1 else 0
	-- It has to go well down again before it can be said a second time.
	if n<self.shown and self.level>LEVELS[self.shown]-.1 then return end
	if n==self.shown then return end
	if n>self.shown then ctx.emit("NestStir",self.wrist.Position,tostring(n)) end
	self.shown=n
	ctx.dirty=true
end

local function leaving(self,now)
	local ctx=self.ctx
	local b=beats(self)
	if not b then self.phase="Gone" return end
	local near,item=false,record(self)
	for _,p in ctx.crew do
		if up(p) and (p.room==ROOM or (p.root.Position-self.hollow.Position).Magnitude<24) then near=true end
	end
	if not self.stopped then
		if near and now<self.bandAt+LINGER or now<self.bandAt+3 then return end
		self.stopped=now
		b:hush(HELD)
		ctx.emit("NestHush",self.hollow.Position)
		return
	end
	if now<self.stopped+HELD then return end
	if near then
		self:rouse("Band",item and item.owner)
		return
	end
	self.phase="Gone"
	b:free()
	local p=item and item.owner
	if b.shadow and up(p) then b:shadow(p) end
	ctx.trace("Nest","Empty")
end

function Nest:tick(dt)
	local ctx=self.ctx
	local now,facts=ctx.now,ctx.night.facts
	local h=ctx.hunter
	if facts.band then
		if h and h.root and h.root:GetAttribute("Banded")~=false then h.root:SetAttribute("Banded",false) end
		carried(self,now)
	end
	local phase=self.phase
	if phase=="Idle" or phase=="Gone" then return end
	if phase=="Rouse" then
		racket(self,now)
		if now<self.upAt then return end
		local b=beats(self)
		self.phase,self.awakeAt,self.calmAt=if facts.band then "Gone" else "Awake",now,nil
		if b then b:free() end
		-- The last thing it knew was a hand on its wrist.
		local alarm=self.drip or self.ringing
		if alarm and alarm.late and b and b.summon then
			b:summon(alarm.handle.CFrame.Position,24)
		else
			ctx.noise(self.wrist.Position,30,"Haul",nil,"Strap")
		end
		if self.phase=="Gone" then self:settle() end
		return
	end
	if phase=="Awake" or phase=="Coming" then
		if self.drip and (now-self.awakeAt>=24 or h.position and (h.position-self.drip.handle.CFrame.Position).Magnitude<6) then
			self:quiet(self.drip)
		end
		racket(self,now)
		if now>=(self.lookAt or 0) then
			self.lookAt=now+.5
			self:retire(now)
		end
		return
	end
	-- Something else has had it out of bed.
	local b=beats(self)
	if b and not (h.held and h.held.mode=="Sleep") then
		self:settle()
		self.phase,self.awakeAt,self.calmAt=if facts.band then "Gone" else "Awake",now,nil
		return
	end
	if lit(self) then self:rouse("Lit") return end
	local still=feet(self,dt,now)
	if self.phase~=phase then return end
	if phase=="Band" then
		levels(self)
		leaving(self,now)
		return
	end
	if self.turn then turning(self,now) end
	if self.phase~="Asleep" then return end
	if self.felt and now>=self.felt+CATCH+1 and h and h.root and h.root:GetAttribute("Turn")=="Warm" then h.root:SetAttribute("Turn",nil) end
	if not self.strap and now>=self.rowAt then buckle(self) end
	local row=self.strap and ctx.haul.rows[self.straps[self.strap.i].Name]
	if row and not row.paused and row.hands[1] then self.strapAt=now end
	if row and not row.paused and row.hands[1] and not self.nextRacket and not self.thirdRing then
		-- Not before somebody has started something they cannot put down.
		self.nextRacket=now+self.racketRoll(30,60)/10
	end
	racket(self,now)
	if self.phase~="Asleep" then return end
	local late=false
	for _,ring in self.racket do
		if ring.on and ring.late then
			late=true
			self:stirBy(LATE*dt/math.max(1,self.count or 1),ring.id)
			if self.phase~="Asleep" then return end
		end
	end
	if not late and still and not self.turn and now-(self.pulledAt or -1)>.2 then
		self.level=math.max(bottom(self),self.level-FALL*dt)
	end
	levels(self)
end

function Nest:snapshot()
	local turn,ring,phase=self.turn,self.ringing or self.drip,self.phase
	if phase=="Idle" and self.undone==0 then return nil end
	return {phase=phase,bareAt=if phase=="Band" then self.bandAt else nil,stir=self.shown,undone=self.undone,turn=if turn then turn.kind else nil,who=if turn then turn.p.slot else nil,
		deep=if self.deepUntil and self.deepUntil>self.ctx.now then self.deepUntil else nil,
		racket=if ring then ring.id else nil,second=self.secondRing and self.secondRing.id,third=self.thirdRing and self.thirdRing.id,read=self.read or nil}
end

return Nest
