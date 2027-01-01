-- Act two. A dead engine, a wheel to turn it with, and no light at all.
--
-- The noise belongs to the wheel. What comes for it comes to the wheel, and what
-- the wheel is doing when it gets there decides what happens next:
--   let go of           inside a second there is nothing to hear. It stands and listens,
--                       and goes. Nothing is lost, and this is all anybody has to learn
--   still being turned  there is a hand on it, and somebody on the hand
-- Whoever turns it has their head free, and what comes for them comes where they can see
-- it if they look round. In a hurry the wheel goes twice as fast, and it comes for that at
-- something like a run, and is back in half the work.
--
-- Three thirds, each kept for good, and each a different thing to work round:
--   one    it stands in the doorway
--   two    it stands beside whoever turned it last, goes four steps, and waits
--   three  the wheel is louder than anything it can hear, so it comes in and goes
--          round the engine by hand, and comes back to the wheel along the wall. Let
--          go, and the light goes with the wheel, and in three seconds it can hear
-- A third is eight seconds, and it is longer than that on its way. What it does is what it
-- set out to do, in the third that it set out in.
--
-- Two other modules have a part in it, and without them it is all as it was:
--   night.cylinders   leak() is what a lap is worth for as long as one of the three spits.
--                     Then it comes for that and stands at the lid. whole() once they are shut
--   night.knife       the engine runs and lights nothing until a blade is in. arm(slot) as
--                     it catches, and Flywheel:thrown(p) is what makes the light
-- And the first time that it comes to a wheel that somebody is turning, with a third done
-- and nothing open, it lends a hand. One night, one hand.
--
-- The wheel by itself is Flywheel.drum(ctx, id, options), for anything else that
-- has to be turned over by hand. options, all of them optional:
--     at      where it starts, 0 to 1      gain    what a lap is worth, against Things
--     hums    how loud it is flat out, in each third                 {44,56,64}
--     laps    laps a second for a quiet pair of hands                         1
--     label room can      as for any Haul row
--     piece   false for a handle that already has something to hold
--     why     as for any Haul row
--     onLap(drum,kind,p) onThird(drum,n,p) onDone(drum,p)
-- and it has row, position, third, work (laps done, in wheels, and a hurried one
-- twice), last (whose hands were on it last), range(), held(), weigh(gain, light),
-- tick(dt) every step, and remove().
--
-- Cues: WheelThird(pos,"n slot"), WheelTime(pos,slots) when two pairs of hands are on
-- it, WheelCatch(pos,slot) and then a breath of nothing, WheelRun(pos), WheelDark(pos).
-- WheelHand(pos,slot) is his hand closing on the rim, WheelLook(pos,slot) somebody has seen
-- whose it is, and WheelLift(pos) is the fingers going, one by one.
local Flywheel={}
Flywheel.__index=Flywheel
local V=Vector3.new
local UP=Vector3.yAxis
local flat=V(1,0,1)
local WHEEL,ROOM="Crank","L03"
local THIRDS=3

-- What Contracts says is for the whole wheel. For one pair of hands a third takes as long.
local GAIN=1/3
-- One of them by himself has it round in 24 seconds, however many they are. With two on it
-- it goes nearly twice as fast and is this much stiffer, which makes 19: always quicker than
-- one, and long enough for what comes to lend a hand.
local PAIR=1.45
-- Dispatch says about once a second, and so it is.
local LAPS=1
-- It hangs on a wall, and three of the four ways in are behind whoever turns it. They stand
-- side on to it, so their shoulders go round with the neck. In degrees from the hub.
local ASIDE=120
local HUMS={44,56,64}
-- A lap in a hurry. What it adds to the heat, and for how many it is heard.
local HOT,HEARD_FOR=1.5,2
-- Two pairs of hands ring once a lap, and no oftener than this.
local RING=.5
-- What a hand on the rim that belongs to nobody in the crew is worth. The wheel goes
-- lighter under theirs, and gets there sooner.
local LIGHTER,SOONER=1.6,1.15
-- After the first look he stays this long, and his face comes round. Then the fingers lift.
-- Nobody looks: he has had enough of it by himself.
local LOOK,LIFT,ENOUGH=1.5,.72,8
local BANG=56

-- Where it goes when it is looking with its hands. Every round begins and ends at
-- the wheel, and may leave it by either side. It always comes back to it along the wall,
-- from the left or from the right, where somebody with both hands on the rim can see it
-- over a shoulder. The gap by the tanks, behind the engine, has room for a person and not
-- for that. Nobody is told which round it is.
local FRONT=V(66.8,6,-116.2)
local LEFT,RIGHT=V(58.1,6,-117),V(77.5,6,-114.4)
-- And the floor it has to go over to come out by either of them.
local WEST,EAST=V(55,6,-105.6),V(75.2,6,-107)
local ROUNDS={
	{FRONT,V(85.2,6,-114.6),V(74.6,6,-111.6),V(75.2,6,-102),V(80,6,-98.4),V(87,6,-97.6),V(72,6,-95.6),WEST,LEFT},
	{FRONT,RIGHT,EAST,V(68.5,6,-88.3),WEST,LEFT},
	{FRONT,LEFT,WEST,V(75.2,6,-103),EAST,RIGHT},
	{FRONT,V(84,6,-114.4),V(75.2,6,-109.4),RIGHT},
}
-- And what there is beside each of them to put a hand on.
local FEEL={V(66.7,9.2,-119),V(83.3,9.4,-108),V(83.4,9,-101),V(78,9.8,-106),V(68.5,10,-85.4),V(51.9,9.7,-105),
	V(58.1,8.5,-120.6),V(90.2,9.5,-111.3)}
local STOPS={.7,1.8}
local SHORT=V(70,7.6,-102.5)
-- Just inside each way in, no further from the wheel than its feet can be heard.
local DOORS={L03toL01=V(54.6,6,-113.6),L03toL02=V(56.6,6,-97.4),L03toL05=V(60.6,6,-93.6),L03toL06=V(75.6,6,-92.6)}
-- Louder than this in the last third and it has nothing else in its head.
local DEAF=30
local HEARD=20
-- Laps between one visitor and the next, in thirds of a wheel.
local FIRST={{.14,.22},{.02,.10},{0,.06}}
-- And from the last lever to the hand that helps, and to the next time that it sets out to
-- lend one, if they let go while it was on its way. There are not many laps left by then.
local HELPS,STILL_OWED,SOON={.02,.05},{.06,.12},3
local AFTER={Quiet={.36,.5},Lured={.5,.7},Hunt={.16,.26}}
-- Two of them have it round in less time than one, so it comes for more people sooner.
local CROWD={1,.7,.55,.45}
-- How long the walk there takes, by third. A third is eight seconds for one of them. The
-- last of it is slow, so that it is heard for as long as it takes to do something about it.
-- With a hand to lend it comes straight in.
local WALK={{4,5.5},{3.5,5},{3.5,5}}
local STRAIGHT={4,5}
-- And how far off it is when it first hears of it, on foot.
local FROM={60,54,50}
-- Within earshot it is slower, and still there before the wheel is round: otherwise somebody
-- who only turns has all of it done before it has had a word in it.
local EARSHOT,CREEP=50,{4,5}
-- It stands for a moment before it runs, see Poise in HunterRules.
local SURE=3.3
-- A wheel that somebody is in a hurry with is round in twelve seconds. How much of all that
-- time it takes then.
local HASTE=.6
-- Seconds in the doorway before a wheel that is still going round is a person. The second is
-- for one that is in a hurry, and can be nothing else.
local GRACE,RUSHED=3,.8
local PATIENT=40
-- Between two visits there is nobody. Not a step, not a doorway with something
-- in it. Out of sight and this far off, it has left.
local FAR,AWAY=34,90
-- Nobody is safe for doing nothing, though. Leave the wheel alone for a minute
-- and it has a look round for this long, as it would anywhere.
local LINGER,ROAM=60,40
local BREATH,LIT=1.7,12
local AMNESTY=3.5
-- After a death nobody comes for over a minute. A hand that only helps is let in sooner.
local GRIEF=26
-- Whatever spits is at the far end of the engine. It is not after anybody. It stands there
-- with its ear to the lid for as long as there is something to hear, and SILENT longer, and
-- if there still is after that, somebody has a hand on the wheel.
local LID,LIDFLOOR=V(83.3,9.6,-110.4),V(83.3,6,-112.9)
local LISTENS,SILENT={5,7},1.8
-- Let them try another lap to locate the hiss, then reach the levers.
local SATED=32
-- For as long as one of them is open it is the wheel that brings it, and nothing as small as
-- this calls it out of the ducts: whoever let go has to cross the floor now with a light
-- that is nearly out, and find out which lever. A torch that is wound is 26, a hurried hand 40.
local SMALL=36
-- In the room with it, it has that hiss in its ears, and a torch that is wound is a small hiss.
-- Steps, breath and whatever falls it hears as it always does.
local function hissed(kind) return kind~="Wind" end
-- Let go of the wheel with it as near as this, and the hand comes down on the rim all the same.
local BESIDE=8
-- The engine by itself, in laps a second: catching, with somebody leaning on the rim, and
-- then only ticking over.
local RUN,DRAGGED,IDLE=1.15,.8,.22

local function optional(name)
	local folder=script.Parent
	local module=if typeof(folder)=="Instance" then folder:FindFirstChild(name) else folder[name]
	if not module then return nil end
	local ok,result=pcall(require,module)
	if ok then return result end
	warn("[BLACKOUT] "..name.." / "..tostring(result))
	return nil
end

-- What goes along over the ceiling in act three. It is asked from here every tick, because
-- whatever has no fact of its own has no place of its own either.
local overhead=optional("Overhead")

-- The wheel ---------------------------------------------------------------------------
local Drum={}
Drum.__index=Drum

-- Cast iron over the old handwheel, where the handle says it goes.
local function bolt(ctx,id)
	local scene=ctx.world.Scenery
	local body=scene:FindFirstChild("Motor"..id) or scene
	local old=body:FindFirstChild("Flywheel")
	if old then return old end
	local shell=optional("NightShell")
	local ok,model=pcall(function()
		return shell.build("Flywheel",assert(shell.mount("Flywheel",{Crank=ctx.handles[id]})),1)
	end)
	if not ok then
		warn("[BLACKOUT] Flywheel / "..tostring(model))
		return nil
	end
	model.Parent=body
	return model
end

-- It hangs on a wall, and nothing can stand in a wall. So it is heard from the
-- floor in front of it, and that is where whatever comes for it will come.
local function sound(ctx,id,part)
	local heard=ctx.heardFrom
	if not heard then
		heard={}
		ctx.heardFrom=heard
		local carry=ctx.noise
		ctx.noise=function(pos,range,kind,slot,source)
			-- Sent for by the wheel, it is not called by the same wheel as well: a call out of
			-- the ducts takes four seconds, and begins again with every lap.
			local director=ctx.hunter and ctx.hunter.director
			local wheel=ctx.night and ctx.night.wheel
			local sent=source==WHEEL and wheel~=nil and wheel.expected==true and director~=nil and director.duct==nil
			carry(kind=="Haul" and source and heard[source] or pos,range,kind,slot,source)
			if sent then director.duct=nil end
		end
	end
	local at=part.CFrame.Position+(part.CFrame.LookVector*flat).Unit*2.1
	local floor=workspace:Raycast(at,-UP*9,ctx.rays)
	heard[id]=if floor then floor.Position+UP*.2 else nil
end

function Flywheel.drum(ctx,id,options)
	options=options or {}
	local part=assert(ctx.handles[id],"No handle for "..id)
	local hums=options.hums or HUMS
	local at=math.clamp(options.at or 0,0,1)
	local third=math.min(THIRDS,math.floor(at*THIRDS+1e-6))
	local self=setmetatable({ctx=ctx,id=id,part=part,position=part.CFrame.Position,hums=hums,
		gain=options.gain or GAIN,light=1,worth=1,
		onLap=options.onLap,onThird=options.onThird,onDone=options.onDone,third=third,work=0,nextPlace=0,
		label=part:GetAttribute("Label")},Drum)
	if options.piece~=false then self.piece=bolt(ctx,id) end
	sound(ctx,id,part)
	self.row=ctx.haul:add(id,{solver="Spin",part=part,at=at,gain=self.gain,laps=options.laps or LAPS,hum=hums[math.min(third+1,#hums)],
		label=options.label or "Turn wheel",room=options.room,can=options.can,why=options.why,steps=THIRDS,
		onEvent=function(_,name,p) self:event(name,p) end,
		onDone=function(row,p)
			-- Nothing left over from the last lap to be heard a moment later.
			row.loud,row.sound=0,nil
			self:place(0)
			if self.onDone then self.onDone(self,p) end
		end})
	self.slow,self.fast=self.row.state.slow,self.row.state.fast
	part:SetAttribute("Aside",ASIDE)
	-- What it takes to do the work is not somebody being careless.
	local night=ctx.night
	if night and night.pulls then night.pulls[id]=math.huge end
	return self
end

-- How far away it could be heard on a still night.
function Drum:range()
	local s=self.row.state
	if self.row.done then return 0 end
	return s.hum*math.min(1,math.abs(s.rate)/self.ctx.rules.Hands.Wheel.HumFull)
end
function Drum:held() return self.row.hands[1]~=nil end

-- Everything beside it is covered by it.
function Drum:place(range)
	local night=self.ctx.night
	if not night or not night.drone then return end
	if range>=8 then
		self.loud=true
		night:drone(self.position,range)
	elseif self.loud then
		self.loud=nil
		night:drone(nil)
	end
end

function Drum:event(name,p)
	local ctx,s=self.ctx,self.row.state
	if p then self.last=p end
	if name=="good" or name=="fast" then
		local hot=name=="fast"
		self.work+=s.lap*s.gain/self.worth*(if hot then HEARD_FOR else 1)
		self.lapAt=ctx.now
		if hot and ctx.night and ctx.night.heat then ctx.night:heat(HOT) end
		local mate=self.row.hands[2]
		if mate and p and ctx.now>=(self.ringAt or 0) then
			self.ringAt=ctx.now+RING
			ctx.emit("WheelTime",self.position,p.slot.." "..mate.p.slot)
		end
		if self.onLap then self.onLap(self,name,p) end
	elseif name=="ratchet" then
		self.third=s.stage
		s.hum=self.hums[math.min(self.third+1,#self.hums)]
		self.part:SetAttribute("Hum",s.hum)
		ctx.noise(self.position,BANG,"Haul",nil,self.id)
		if self.onThird then self.onThird(self,self.third,p) end
	end
end

-- What a lap is worth from here on, and how much lighter the wheel goes round than it
-- would for the same hands. Nobody has to let go of it for that. worth is how much of what
-- they do comes to anything. It is all of it, but for a lid that is open somewhere, and
-- what is listening counts the laps and not what comes of them.
function Drum:weigh(gain,light,worth)
	if gain==self.gain and light==self.light then return end
	self.gain,self.light,self.worth=gain,light,worth or 1
	local s,h=self.row.state,self.part
	s.gain,s.slow,s.fast=gain,self.slow*light,self.fast*light
	h:SetAttribute("Gain",gain)
	h:SetAttribute("Slow",s.slow)
	h:SetAttribute("Fast",s.fast)
end

function Drum:tick(_dt)
	if self.row.done then return end
	local now=self.ctx.now
	if now>=self.nextPlace then
		self.nextPlace=now+.2
		self:place(self:range())
	end
end

-- The handle as it was. The rim keeps whatever speed somebody gives it after.
function Drum:remove()
	self:place(0)
	self.ctx.heardFrom[self.id]=nil
	local haul=self.ctx.haul
	if haul.rows[self.id]==self.row then haul:remove(self.id) end
	self.part:SetAttribute("Label",self.label)
	self.part:SetAttribute("Aside",nil)
	self.part:SetAttribute("Rate",0)
end

-- The act -----------------------------------------------------------------------------
local leaking,idles
function Flywheel.new(ctx)
	local handle=assert(ctx.handles[WHEEL],"No crank in Generator")
	bolt(ctx,WHEEL)
	return setmetatable({ctx=ctx,handle=handle,position=handle.CFrame.Position,phase="Idle",facts={},above={}},Flywheel)
end

local function between(self,range)
	return range[1]+(range[2]-range[1])*self.roll(0,1000)/1000
end

-- It has not lent a hand yet, and nothing spits that would be the better idea.
local function lends(self)
	local night=self.ctx.night
	return night.rate~=nil and night.facts.third1~=nil and not night.kept.Rim and (not night.cylinders or night.cylinders:whole())
end

-- Laps until the next one. Counted in work, so it does not matter how often somebody
-- lets go of it in between.
local function owe(self,why)
	self.owed=self.wheel.work+between(self,if why=="Quiet" and lends(self) then STILL_OWED else AFTER[why])*CROWD[self.load or 1]/THIRDS
	self.promised=self.owed
end

-- One of the three spits, and the wheel does next to nothing. It is said from the first moment
-- until it is shut, with the lever that it is about. After TRIES laps of that,
-- which is long enough for him to have heard it, the handle kicks and is out of their hands:
-- nobody turns a wheel for ever to find out.
local SPITS,TRIES="a valve is open: pull its lever first",6
function leaking(self)
	local cylinders=self.ctx.night.cylinders
	if not cylinders or cylinders:leak()>=1 then return nil end
	for i=1,THIRDS do if cylinders.open and cylinders.open[i] then return SPITS,"Cylinder"..i,true end end
	return SPITS,nil,true
end
function idles(self,drum)
	local words,about=leaking(self)
	if not words then self.wasted=0 return end
	self.wasted=(self.wasted or 0)+1
	if self.wasted<TRIES then return end
	self.wasted=0
	local haul=self.ctx.haul
	for _,hand in table.clone(drum.row.hands) do haul:drop(hand.p,true) end
	haul:tell(WHEEL,words,about)
	self.ctx.emit("Haul",drum.position,"ratchet/"..WHEEL.."/0")
end

local function begin(self)
	local ctx,facts=self.ctx,self.facts
	local done=0
	for n=1,THIRDS do if facts["third"..n] then done=n end end
	local load=math.clamp(ctx.standing(),1,4)
	self.load=load
	self.wheel=Flywheel.drum(ctx,WHEEL,{at=done/THIRDS,room=ROOM,gain=GAIN,
		can=function(p) return ctx.night.act==2 and p.life=="Up","It is turning" end,
		why=function() return leaking(self) end,
		onLap=function(drum) idles(self,drum) end,
		onThird=function(drum,n,p)
			if n>=THIRDS then return end
			ctx.night:fact("third"..n,p and p.slot)
			ctx.emit("WheelThird",drum.position,n.." "..(if p then p.slot else 0))
			-- A new problem, and not much of a wait for it.
			if self.phase=="Quiet" then self.owed=drum.work+between(self,FIRST[n+1])/THIRDS end
		end,
		onDone=function(drum,p)
			self:catch(p or drum.last)
		end})
	self.phase,self.coolUntil,self.askAt,self.nextThought,self.promised="Quiet",0,0,0,nil
	self.lidUntil=nil
	self.owed=between(self,FIRST[done+1])/THIRDS
	-- Whoever has only just got here has not been idle.
	self.visits,self.sentAt,self.leftAt,self.roamAt=0,nil,ctx.now,nil
	self.came,self.sure=nil,nil
end

-- The engine has it from here. Nobody has to touch anything again.
local function engine(self,rate)
	self.handle:SetAttribute("At",1)
	self.handle:SetAttribute("Rate",rate)
end

local function releaseRim(self)
	if not self.helping then return end
	self.helping,self.lookedAt,self.liftAt,self.late=nil,nil,nil,nil
	self.handle:SetAttribute("Helping",nil)
	self.handle:SetAttribute("Lifting",nil)
	self:weigh()
end

local function putAway(self)
	releaseRim(self)
	self.expected=nil
	local senses=self.ctx.hunter and self.ctx.hunter.senses
	if senses and senses.only==hissed then senses.only=nil end
	local drum=self.wheel
	self.wheel=nil
	if drum then drum:remove() end
	local beats=self.ctx.hunter and self.ctx.hunter.beats
	if beats and beats.ignore then beats:ignore(nil) end
end

function Flywheel:stage(act,facts)
	local ctx=self.ctx
	local fresh=self.epoch~=ctx.epoch
	self.facts,self.epoch=facts,ctx.epoch
	self.roll=ctx.night:dice(211+(ctx.epoch or 0)*13)
	if fresh then self.caught,self.ran,self.dark,self.round=nil,nil,nil,nil end
	self.armed=nil
	if act==2 then
		if self.wheel then putAway(self) end
		begin(self)
		-- It had caught, and nobody was left standing to see it.
		if ctx.night.kept.Flywheel=="caught" then self:catch(nil) end
		return
	end
	putAway(self)
	self.phase="Idle"
	-- Later acts find it ticking over. A night that has not got there finds iron.
	if act<2 then
		self.handle:SetAttribute("At",0)
		self.handle:SetAttribute("Rate",0)
	elseif fresh or not self.ran then engine(self,IDLE) end
end

-- It is the engine's until there is light. If nobody lives to see that, it still caught.
function Flywheel:save()
	return if self.phase=="Catch" or self.armed then "caught" else ""
end

-- Nothing at all, for as long as it takes to notice. Whatever was going round
-- the room with its hands out can hear again.
function Flywheel:catch(p)
	if self.helping then self:spare(6) end
	releaseRim(self)
	local ctx=self.ctx
	-- Everything that the wheel has covered can be heard from this moment. Nobody in there is
	-- taken for what they were doing when it stopped.
	for _,q in ctx.crew do if q.room==ROOM then q.immuneUntil=math.max(q.immuneUntil or 0,ctx.now+AMNESTY) end end
	self.phase,self.caught,self.by="Catch",ctx.now,p and p.slot
	self.handle:SetAttribute("Rate",0)
	self.wheel:place(0)
	ctx.emit("WheelCatch",self.position,tostring(self.by or 0))
	ctx.trace("Wheel","Catches")
	local actor=ctx.hunter
	local beats=actor and actor.beats
	if beats and beats.visit and actor.position and ctx.allowHunter then
		beats:ignore(nil)
		if p and p.root and p.root.Parent and (p.root.Position-actor.position).Magnitude<40 then
			beats:visit({to=p.root.Position,stand=actor.position,listen=BREATH+3,leave="Stay"})
		end
	end
	if not ctx.preparing then ctx.checkpoint:mark(ctx.night:keep()) end
	ctx.dirty=true
end

-- This is what throws every light in the building, and ends the act.
local function light(self)
	self.armed=nil
	self.ran,self.dark=self.ctx.now,nil
	self.ctx.night:fact("third3",self.by)
	engine(self,RUN)
end
local function run(self)
	local ctx=self.ctx
	self.phase="Idle"
	ctx.emit("WheelRun",self.position)
	local knife=ctx.night.knife
	if knife then
		-- It turns, and that is all it does. Nobody is wanted at the crank any more.
		putAway(self)
		engine(self,RUN)
		self.armed=ctx.now
		if knife:arm(self.by) then
			ctx.checkpoint:mark(ctx.night:keep())
			ctx.dirty=true
			return
		end
	end
	light(self)
end
-- The blade is in, by whoever pulled it, or by itself.
function Flywheel:thrown(p)
	if not self.armed then return end
	if p then self.by=p.slot end
	light(self)
end
-- Somebody is leaning on the rim, and it is heavy going for the engine.
function Flywheel:drag(on)
	if self.armed then engine(self,if on then DRAGGED else RUN) end
end

-- Company -----------------------------------------------------------------------------
local function present(p)
	return p and p.connected and p.life=="Up" and p.root and p.root.Parent
end

-- Who it goes and stands beside. Whoever had their hands on it last, if they are
-- anywhere about, and the nearest to it if not.
local function whom(self)
	local ctx,last=self.ctx,self.wheel.last
	if present(last) and ctx.crew[last.slot]==last and (last.root.Position-self.position).Magnitude<=45 then return last end
	local best,near
	for slot=1,4 do
		local p=ctx.crew[slot]
		if not present(p) or p.room~=ROOM then continue end
		local d=(p.root.Position-self.position).Magnitude
		if not near or d<near then best,near=p,d end
	end
	return best
end

-- A locker is stood in front of, and not leaned on. That is how it hears nothing.
local function beside(self,p)
	if not p then return self.position,3.4 end
	if p.hide and self.ctx.hides then
		for _,row in self.ctx.hides:list() do if row.id==p.hide then return row.front,5 end end
	end
	return p.root.Position,4
end

local function loose(self,beats)
	self.phase,self.calmAt="Loose",nil
	beats:ignore(nil)
end

-- Its hand was next to theirs, or about to be. It goes past them and leaves them be.
function Flywheel:spare(seconds)
	local now=self.ctx.now
	for _,p in self.ctx.crew do
		if p.root and p.root.Parent and (p.root.Position-self.position).Magnitude<14 then
			p.immuneUntil=math.max(p.immuneUntil or 0,now+seconds)
		end
	end
end

-- What came of it. Only the last word about the latest beat counts.
local function ended(self,beats,serial,result)
	if serial~=self.serial or result=="Replaced" or self.phase=="Catch" or not self.wheel then return end
	local ctx=self.ctx
	releaseRim(self)
	ctx.trace("Wheel",self.phase.." / "..result)
	if result=="Left" then
		if self.phase=="Lid" then self.lidUntil=ctx.now+SATED end
		self.phase="Quiet"
		self.coolUntil=ctx.now+7
		if self.beat and self.beat.rim then
			-- The same wheel does not turn it round at arm's length.
			self.coolUntil,self.askAt=ctx.now,ctx.now+10
			beats:ignore(self.position,12)
			self:spare(6)
		end
		owe(self,"Quiet")
		if lends(self) then self.coolUntil,self.askAt=ctx.now+SOON,ctx.now+SOON end
	elseif result=="Lured" then
		loose(self,beats)
		owe(self,"Lured")
	else
		loose(self,beats)
		owe(self,"Hunt")
		-- It had been listening to them, and they are at it again. In the last third as well it
		-- has no need to feel for them: it knows. That long it has to be up and running.
		if self.came and self.came<THIRDS then self.sure=ctx.now+SURE end
	end
end

local function ask(self,beats,phase,spec)
	self.serial=(self.serial or 0)+1
	local serial=self.serial
	spec.done=function(result) ended(self,beats,serial,result) end
	local before=self.phase
	self.phase,self.since,self.late=phase,self.ctx.now,nil
	local row
	if phase=="Feint" then row=beats:fakeLeave(4,{12,20},spec)
	elseif phase=="Blind" then row=beats:grope(spec.round,STOPS,spec)
	else row=beats:visit(spec) end
	self.beat=row
	if row then return true end
	-- It has something better to do, or there is no way in just now.
	self.serial+=1
	self.phase=before
	return false
end

local come
-- The hand on the rim is owed from the first third on, to whoever is turning it with
-- nothing open. They let go while it is on its way: then it is owed for the next time.
local function owes(self)
	local ctx=self.ctx
	local night=ctx.night
	local rate,cylinders=night.rate,night.cylinders
	if not night.facts.third1 or night.kept.Rim or not rate or cylinders and not cylinders:whole() then return false end
	return self.wheel:held() and (not rate.canRim or rate:canRim(ctx))
end
local function spitting(self)
	local cylinders=self.ctx.night.cylinders
	return cylinders~=nil and cylinders:leak()<1
end

local function rushed(self) return self.wheel.row.state.hurry>.5 end

-- Somebody has to be in the building before they can walk across it.
local function send(self,beats,here)
	local now=self.ctx.now
	local trip=self.ctx.afterKill
	if trip and trip.act==2 and owes(self) and self.ctx.real>=trip.quietUntil+GRIEF then trip.untilAt=math.min(trip.untilAt,self.ctx.real) end
	if here or self.sentAt and now-self.sentAt>5 then
		self.sentAt=nil
		return come(self,beats)
	end
	if not self.sentAt then
		self.sentAt=now
		-- Only for as long as it takes to turn up. What it does then is asked for.
		beats:summon(self.position,6,FROM[math.min(self.wheel.third,THIRDS-1)+1])
		-- It is not to go for the wheel by itself, in the moment before it is asked. On a quick
		-- server that is a whole hunt.
		if beats.call then beats.call.sent=true end
	end
	return true
end

-- To the door and no further. It is asked to come for a piece of floor just short
-- of the wheel, and what the wheel is doing by then is judged here.
function come(self,beats,creeping)
	-- It does what it set out to do. A third is over in eight seconds, and it is longer than
	-- that on its way: what it meant to do in the second third it does in the last one as well.
	if not creeping or not self.came then self.came=math.min(self.wheel.third,THIRDS-1)+1 end
	local n=self.came
	if not creeping then self.visits+=1 end
	self.arrivedAt,self.creeping=nil,creeping
	local actor=self.ctx.hunter
	local within=if creeping then CREEP else WALK[n]
	if rushed(self) then
		-- Two hands turn the drum faster. Reach the door before the last
		-- third drowns out a pair that never stopped to listen.
		local haste=if self.wheel.row.hands[2] then HASTE/1.2 else HASTE
		within={within[1]*haste,within[2]*haste}
	end
	-- It is the spit that it has come for.
	if spitting(self) then
		self.quietAt=nil
		return ask(self,beats,"Lid",{to=LID,stand=LIDFLOOR,within=within,listen=LISTENS,leave="Go"})
	end
	if not creeping and actor.position and owes(self) then
		local side=self.handle.CFrame.RightVector
		local hand=self.wheel.row.hands[1].p
		if (hand.root.Position-self.position):Dot(side)>0 then side=-side end
		-- The ordinary search stops short of a body in the way. Stand
		-- beside the hub so a holder can see the arm with a sideways look.
		local post=V(66.72,6,-117.8)+side*2.35
		if ask(self,beats,"Rim",{to=self.position,stand=post,within=STRAIGHT,listen=8,leave="Go"}) then
			self.beat.rim=true
			self.ctx.trace("Wheel","Comes to lend a hand")
			return true
		end
	end
	local _,_,door
	if actor.position and actor.nav.entrance then _,_,door=actor.nav:entrance(actor.position,ROOM,SHORT) end
	return ask(self,beats,"Coming",{to=SHORT,stand=DOORS[door] or "Door",within=within,
		listen=if n==1 then {5,6.5} else 1,leave=if n==1 then "Go" else "Stay"})
end

-- When it was the crank itself that called through the ducts, take the
-- same approach to the operator as a visit summoned by the turning rim.
function Flywheel:approach(beats)
	if not beats.visit or not self.wheel or self.caught or self.ctx.night.act~=2 then return false end
	beats:ignore(self.position,12)
	return come(self,beats)
end

-- To begin with, to the wall it can reach first, and along that to where all of it is
-- coming from. After that round and round, and never the same way twice running.
local function blind(self,beats,from)
	local drum=self.wheel
	local round
	if from then
		local side,floor=LEFT,WEST
		if from.X>FRONT.X+2 then side,floor=RIGHT,EAST end
		round,self.away={FRONT,side,floor,from-UP*1.6,floor,side},true
	else
		local n=self.roll(1,if self.round then #ROUNDS-1 else #ROUNDS)
		if self.round and n>=self.round then n+=1 end
		self.round,self.away,round=n,false,ROUNDS[n]
	end
	return ask(self,beats,"Blind",{round=round,seconds=300,loud=function() return drum:range()>=DEAF end})
end

-- Whether the wheel carries as far as where it is standing. Under the pumps it
-- may not, and that is worth waiting for.
local function heard(self,at,gap,loud)
	local cover=self.ctx.cover
	return loud-gap>=math.max(8,cover and cover(at) or 0)
end

-- One thought for each thing it may be doing. s is what there is to go on.
local thoughts={}

-- Nobody here, or somebody on the way out.
function thoughts.Quiet(self,beats,actor,s)
	local ctx,drum,now,here=self.ctx,self.wheel,s.now,s.here
	-- A real report from the ducts takes priority over the scripted visit.
	if actor.director.duct or actor.senses.memory or actor.vigil or s.kind or actor:busy() then loose(self,beats) return end
	local roaming=false
	-- Sent for, and then the wheel stopped. It may as well not have come.
	if self.sentAt and now-self.sentAt>8 then self.sentAt=nil end
	if here and not self.sentAt then
		if now-math.max(drum.lapAt or 0,self.leftAt)>LINGER then self.roamAt=self.roamAt or now end
		roaming=self.roamAt~=nil and now-self.roamAt<ROAM
		if not roaming and s.gap>FAR and not actor.director:observed(here) then
			self.leftAt,self.roamAt=now,nil
			beats:gone(AWAY)
			return
		elseif not roaming and actor.leave and not actor.senses.memory and not (actor.task and actor.task.kind=="Leave") then
			actor:leave("Nothing here",self.position)
		end
	end
	if self.lidUntil and now<self.lidUntil and spitting(self) then
		beats:ignore(self.position,12)
		return
	end
	if roaming or now<self.coolUntil then beats:ignore(nil) return end
	-- From here it is asked, and does not have to be told.
	beats:ignore(self.position,12)
	-- Whoever it has just had hold of is owed the rest of that.
	if actor.director:resting() and (actor.director.grabs or 0)>0 and not owes(self) then return end
	if s.loud<HEARD or now<self.askAt then return end
	-- The hand that it owes them comes at the first chance, whatever else it had in mind.
	if lends(self) then
		self.promised=self.promised or drum.work+between(self,HELPS)/THIRDS
		self.owed=math.min(self.owed,self.promised)
	end
	if drum.work<self.owed and not (here and s.gap<44 and heard(self,here,s.gap,s.loud)) then return end
	if not send(self,beats,here) then
		self.askAt=now+2
		beats:ignore(nil)
	end
end

function thoughts.Rim(self,beats,actor,s)
	if s.kind~="Visit" then releaseRim(self) loose(self,beats) return end
	if s.stage~="Stand" then
		if s.now-self.since>PATIENT then beats:stop() return end
		-- They have let go. It comes to the door like any other time, and is heard.
		if not self.wheel:held() and not self.late then
			self.ctx.trace("Wheel",("They let go / %.0f"):format(s.gap))
			if s.gap<=BESIDE then
				-- They stand next to it, and it is there. It wants the wheel and not them.
				self.late=s.now
				self:spare(ENOUGH+4)
				return
			end
			if s.gap<14 then self:spare(4) end
			come(self,beats,true)
		end
		return
	end
	local ctx=self.ctx
	if not self.helping then
		if not self.wheel:held() and not self.late or not ctx.night.rate:rim(ctx) then
			-- No surprise attack on someone who let go on the way in.
			self.beat.untilAt=s.now
			return
		end
		self.helping,self.lookedAt,self.liftAt=s.now,nil,nil
		self.beat.untilAt=s.now+ENOUGH+LOOK+LIFT+1
		self.handle:SetAttribute("Helping",true)
		self:weigh()
		local hand=self.wheel.row.hands[1]
		local whose=hand and hand.p or self.wheel.last
		ctx.emit("WheelHand",actor.position,tostring(whose and whose.slot or 0))
		ctx.checkpoint:mark(ctx.night:keep())
		ctx.trace("Wheel","Another hand")
	end
	if self.liftAt then
		if s.now>=self.liftAt+LIFT then
			releaseRim(self)
			self.beat.untilAt=s.now
		end
		return
	end
	if not self.lookedAt then
		-- Whoever has a hand on it, and with nobody at it whoever stands there.
		local near={}
		for _,hand in self.wheel.row.hands do table.insert(near,hand.p) end
		if #near==0 then
			for slot=1,4 do
				local p=ctx.crew[slot]
				if p and p.connected and p.life=="Up" and p.root and p.root.Parent and (p.root.Position-self.position).Magnitude<14 then table.insert(near,p) end
			end
		end
		for _,p in near do
			local head=p.root.Position+UP*1.5
			local to=actor.position+UP*2.9-head
			if p.aim and p.aim:Dot(to.Unit)>.965 then
				-- There he is. And his face comes round to them.
				self.lookedAt,self.beat.to=s.now,head
				ctx.emit("WheelLook",actor.position,tostring(p.slot))
				ctx.trace("Wheel","Seen / "..p.slot)
				break
			end
		end
	end
	if self.lookedAt and s.now>=self.lookedAt+LOOK or not self.late and not self.wheel:held() or s.now-self.helping>=(if self.late then ENOUGH*.5 else ENOUGH) then
		-- One finger after another, and it is as heavy as it was.
		self.liftAt=s.now
		self.handle:SetAttribute("Lifting",s.now)
		self:weigh()
		ctx.emit("WheelLift",actor.position)
	end
end

-- Its ear on the lid. Let go of the wheel, and there is nothing there to listen to.
function thoughts.Lid(self,beats,_,s)
	if s.kind~="Visit" then loose(self,beats) return end
	if s.stage=="Come" then
		if s.now-self.since>PATIENT then beats:stop()
		-- They have shut it while it was on its way, and are at the wheel again. Then it is the
		-- wheel that it comes for, and not a lid with nothing to hear under it.
		elseif not spitting(self) and s.loud>=HEARD then come(self,beats,true) end
		return
	end
	if spitting(self) and s.loud>=HEARD then
		self.quietAt=nil
		if s.now<self.beat.untilAt-.15 then return end
		-- It has heard all there is to hear of that. What is turning it is another matter.
		beats:stop()
		self.ctx.trace("Wheel","From the lid")
		return
	end
	self.quietAt=self.quietAt or s.now
	self.beat.untilAt=math.min(self.beat.untilAt,self.quietAt+SILENT)
end

function thoughts.Coming(self,beats,_,s)
	if s.kind~="Visit" then loose(self,beats) return end
	if s.stage=="Come" then
		if s.now-self.since>PATIENT then beats:stop()
		elseif not self.creeping and s.gap<EARSHOT then come(self,beats,true) end
		return
	end
	self.arrivedAt=self.arrivedAt or s.now
	if heard(self,s.here,s.gap,s.loud) then
		-- Still being turned, or still turning. It would like to know who by.
		if s.now-self.arrivedAt>=(if rushed(self) then RUSHED else GRACE) then
			beats:stop()
			self.ctx.trace("Wheel","Going in")
		end
		return
	end
	if s.stage~="Wait" then return end
	if self.came>=THIRDS then
		ask(self,beats,"Near",{to=self.position,near=3.4,within={2,3.5},listen={4,7},leave="Stay"})
	else
		local to,near=beside(self,whom(self))
		beats:ignore(nil)
		ask(self,beats,"Near",{to=to,near=near,within={2.5,4},listen={5,6},leave="Stay"})
	end
end

function thoughts.Near(self,beats,_,s)
	if s.kind~="Visit" then loose(self,beats)
	elseif s.stage=="Come" and s.now-self.since>PATIENT then beats:stop()
	-- Steps going away. Four of them.
	elseif s.stage=="Wait" then ask(self,beats,"Feint",{to=self.position}) end
end

function thoughts.Feint(self,beats,_,s)
	if s.kind~="Fake" then loose(self,beats) end
end

function thoughts.Blind(self,beats,_,s)
	if s.kind~="Grope" then loose(self,beats) return end
	-- Its face goes with its hands, to whatever is nearest.
	local best,near
	for _,at in FEEL do
		local d=(at-s.here).Magnitude
		if not near or d<near then best,near=at,d end
	end
	self.beat.to=best
	-- Back at the wheel. Which way it goes from there is another matter, for as long as
	-- there is something in its ears. If not, it is already listening for them to come back.
	local off=((s.here-self.position)*flat).Magnitude
	if off>11 then self.away=true elseif off<6 and self.away and s.loud>=DEAF then blind(self,beats) end
end

-- After somebody, or after the wheel, or only looking about.
function thoughts.Loose(self,_,actor,s)
	-- It is nowhere, and somebody turns the wheel. That is enough to begin again with.
	if not s.here and s.loud>=HEARD and self.expected and not actor.director.duct then self.phase,self.coolUntil,self.calmAt="Quiet",0,nil return end
	if s.kind or actor:busy() or s.here and actor.senses.memory or actor.vigil then self.calmAt=nil return end
	self.calmAt=self.calmAt or s.now
	if s.now-self.calmAt>=4 then self.phase,self.coolUntil="Quiet",0 end
end

local function think(self,beats,actor)
	local here=actor.position
	local kind,stage=beats:active()
	local s={now=self.ctx.now,here=here,gap=if here then (here-self.position).Magnitude else math.huge,
		loud=self.wheel:range(),last=self.wheel.third>=THIRDS-1,kind=kind,stage=stage}
	local call=actor.director.duct
	if call and not here and s.loud<HEARD and call.source~=WHEEL and (call.range or 0)<SMALL and spitting(self) then actor.director.duct=nil end
	-- And with a hand to lend, or sent for a moment ago, it is on its way to the wheel already.
	-- The wheel that it hears then is no news.
	local listened=self.lidUntil and s.now<self.lidUntil and spitting(self)
	self.expected=s.loud>=HEARD and (owes(self) or listened==true) or self.sentAt~=nil and s.now-self.sentAt<6
	if call and call.source==WHEEL and self.expected then actor.director.duct=nil end
	-- Whatever brought it in here, there is nothing left in its ears. But whoever it has under
	-- its hands it does not let go of, to begin again with feeling for them.
	local senses=actor.senses
	local under=senses.current and senses.opener=="Touched" and senses:fresh(senses.current,here)
	-- Somebody it was already running at when the second third went in does not get away by that,
	-- and nobody does that it came to listen to.
	local sure=self.sure~=nil and s.now<self.sure
	self.after=actor.mode=="Chase" and (self.after or sure or not s.last)
	local visiting=self.came and self.came<THIRDS and (self.phase=="Coming" or self.phase=="Near" or self.phase=="Feint" or self.phase=="Lid")
	if s.last and not under and not self.after and not sure and not visiting and s.loud>=DEAF and s.gap<42 and self.phase~="Blind" and self.phase~="Rim" and self.ctx.roomAt(here)==ROOM
		and not (self.phase=="Quiet" and owes(self))
		and s.now>=self.askAt and not actor.vigil and not actor:busy()
		and blind(self,beats,if ((here-FRONT)*flat).Magnitude>5 then here else nil) then return end
	local senses=actor.senses
	if here and spitting(self) then
		if senses.only==nil then senses.only=hissed end
	elseif senses.only==hissed then senses.only=nil end
	thoughts[self.phase](self,beats,actor,s)
end

-- Somebody has come or gone, or there is another hand on it. The lap that is under way
-- goes on, and so do both of theirs.
function Flywheel:weigh()
	local drum=self.wheel
	if not drum then return end
	local gain=GAIN/(if drum.row.hands[2] then PAIR else 1)
	if self.helping and not self.liftAt then drum:weigh(gain*SOONER,LIGHTER) return end
	local cylinders=self.ctx.night.cylinders
	local worth=if cylinders then cylinders:leak() else 1
	drum:weigh(gain*worth,1,worth)
end

-- The last of the levers is home. Somebody who has not gone far comes back to the wheel,
-- and this time not to listen.
function Flywheel:sound()
	self.promised=nil
	if self.wheel and self.phase=="Quiet" then
		self.coolUntil,self.askAt=math.min(self.coolUntil,self.ctx.now),math.min(self.askAt,self.ctx.now)
	end
end

-- The switch has broken, and been put away. What is left of it is an engine that runs, and
-- that is enough for the lights. Nobody is kept here, and he is not kept either.
local function abandoned(self)
	local ctx=self.ctx
	for _,id in {"FieldSwitch","WheelHold"} do
		local part=ctx.handles[id]
		if part then
			ctx.haul:remove(id)
			ctx.handles[id]=nil
			part:Destroy()
		end
	end
	local h=ctx.hunter
	if h and h.held and h.loose and ctx.night.act==2 then
		h.muffled=false
		h:loose()
	end
	light(self)
end

function Flywheel:tick(dt)
	self:weigh()
	local ctx=self.ctx
	local now=ctx.now
	-- It is only a noise. If it breaks there is none.
	if overhead and self.above and not pcall(overhead.step,ctx,self.above) then self.above=nil end
	if self.armed and not ctx.night.knife then abandoned(self) return end
	if self.phase=="Catch" then
		if now>=self.caught+BREATH-1e-6 then run(self) end
		return
	end
	if self.ran and not self.dark and now>=self.ran+LIT then
		self.dark=true
		engine(self,IDLE)
		ctx.emit("WheelDark",self.position)
	end
	local drum=self.wheel
	if not drum then return end
	drum:tick(dt)
	if now<self.nextThought then return end
	self.nextThought=now+.1
	local actor=ctx.hunter
	local beats=actor and actor.beats
	-- Without anybody to ask, it is only a loud wheel in a dark building.
	if not ctx.allowHunter or not beats or not beats.visit or not beats.active or not actor.director then return end
	think(self,beats,actor)
end

-- Only what has changed and when. Where anything is stays here.
function Flywheel:snapshot()
	local out={caught=self.caught,ran=self.ran}
	local drum=self.wheel
	if drum then out.third=drum.third end
	return out
end

return Flywheel
