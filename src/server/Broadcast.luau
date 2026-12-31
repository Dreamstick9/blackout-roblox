-- Act three, the first half of it. The day shift read a number out over the set in
-- Security and then stopped answering. The set has not stopped. It wants the room
-- powered and a hand on it, and that is all it wants of a hand.
--
-- Held, the needle goes to her by itself, comes to rest on her and stays there for as
-- long as the hand does. The hand is the volume as well: with one on it the set swells
-- until she can be made out, and without one it sinks to a murmur. So holding is
-- listening and letting go is turning it down. In a hurry the needle sweeps past her once,
-- loud, and stays the second time.
-- She goes round once in half a minute with three digits in it. The static takes one of
-- them, once. Where the fourth ought to be she asks whether there is somebody there, and
-- drops it. After that there is nothing on the set but the room that it fell in, and with
-- all three of them known it stays on that for as long as anybody listens. The fourth is on
-- a card, where the thing she was talking into still hangs. That is Handset's, and found()
-- is what it calls. Without a Handset in the building the last of it is on here as well.
--
-- Something else has been listening to her for longer than you have. It comes to the
-- door the set can be seen from. What it does there depends on the noise:
--   loud     the lamps falter for four seconds, and her with them, and then they fail.
--            The set goes with them. In it walks, to where the noise was.
--   quiet    let go of in time, the lamps hold. Left quiet, it goes.
-- When the lamps come back it has to leave. It never puts them out more than twice.
--
-- It says a number four times at the most and each time for a reason: once along
-- with her, once when the set has been let go of and ought to be silent, and once or
-- twice after the set is dead. If there is nobody at the set by then it does not stop at the
-- door. It goes to the set, and then whoever has the other end of the line has it in the ear.
--
-- Nobody is sent a digit they could not have heard. The times are the ones the
-- recording is cut to in the client's Voice, and tests/Broadcast.luau compares them.
local Broadcast={}
Broadcast.__index=Broadcast
local V=Vector3.new
local UP=Vector3.yAxis
local ROOM="L08"
local SITE,FACE=V(-92,0,105.5),V(1,0,0)
-- One time round, and when each digit is spoken and for how long.
Broadcast.Length=28
Broadcast.Digits={6,11.2,16.4}
Broadcast.Spoken=1
-- The last thing she says, the thing that falls, and from when to when the line is only open.
Broadcast.Hello,Broadcast.Clatter,Broadcast.Open=18.4,21.6,table.freeze({22,27.6})
local LENGTH,DIGITS,SPOKEN=Broadcast.Length,Broadcast.Digits,Broadcast.Spoken
local HELLO,OPEN=Broadcast.Hello,Broadcast.Open
-- A client has to know a digit a moment before she opens her mouth.
local EARLY,CAUGHT,ONSET=.4,.5,.15
-- How near the needle has to be. TRUE is what a clear station reads as.
local HALF,TRUE,LOUD,MUTE=.035,.85,.45,.05
local FADE=HALF/(1-TRUE)
-- The body in the doorway moves the station about by this much of the dial, and the
-- needle that is on it goes too. It is told in thousandths.
local SWAY,SWAYED,GRAIN=.01,3,1000
local BEAT=1
-- How loud it is with a hand on it and with nobody's, and how fast it goes from the one
-- to the other, per second. It comes up as the hand closes, for long enough to be heard
-- doing it, and it is down again before anybody has turned round.
local HELD,MURMUR,RISE,SINK=.6,.2,1,1.6
Broadcast.Half,Broadcast.Loud,Broadcast.Held,Broadcast.Murmur=HALF,LOUD,HELD,MURMUR
-- Seconds of a loud set before it is sent for, and how long it takes to walk there.
local CALL,WALK=1.5,{10,14}
-- Seconds of a loud set with it at the door before the lamps go. Below QUIET is let go
-- of, and that long of it is enough to send it away. When it has just had the lamps going
-- and they did as they should, half as long: it worked, and it is over.
local SPENT,QUIET,BORED,FOILED=8.4,.3,5,2.4
local FALTER,DARK,LOOK,ENOUGH=4,6.5,.8,2
-- The end of the counter, which is the only way out from behind it. That is as far as
-- it walks for a noise that has stopped. How long it stays away afterwards.
local STAND,AWAY=V(-87.5,1.6,93),12
Broadcast.Falter,Broadcast.Dark,Broadcast.Look=FALTER,DARK,LOOK
-- What it is for, before she has been found and after.
local TUNE,LISTEN="Tune the radio","Listen"
-- What letting go of it is worth.
local NOTHING,NUMBERS,LONGEST,PATIENT=2,2,1.1,5
-- With nobody there it goes to the end of the counter, as it does for a noise that has
-- stopped, with its face to the set: behind that there is no room for it. How long it takes
-- over that, and how long anybody waits for it. Dispatch has a word to say first, and is let say
-- it: two and a half seconds and then seven and a half. Then palms, then a breath, and then
-- her. How long it stays on after it has asked.
local THERE,CROSS,GETS=STAND,{4.5,7},30
local WORD,PALMS,BREATHES,ASKS,STAYS=10.6,0,1.3,2.9,4.6
Broadcast.Word,Broadcast.Asks,Broadcast.Gets,Broadcast.There=WORD,ASKS,GETS,THERE

local function between(roll,from,to) return from+(to-from)*roll(0,1000)/1000 end

function Broadcast.optional(name)
	local folder=script.Parent
	local module=if typeof(folder)=="Instance" then folder:FindFirstChild(name) else folder[name]
	if not module then return nil end
	local ok,result=pcall(require,module)
	if ok then return result end
	warn("[BLACKOUT] "..name.." / "..tostring(result))
	return nil
end
-- Somewhere for a hand to go. Haul makes what it is out of it.
function Broadcast.grip(ctx,id,cf,room)
	local p=Instance.new("Part")
	p.Name=id
	p.Size,p.Transparency=V(.36,.36,.36),1
	p.CFrame=cf
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	p:SetAttribute("Room",room)
	p.Parent=ctx.world.Handles
	ctx.handles[id]=p
	return p
end
function Broadcast.ungrip(ctx,id)
	local p=ctx.handles[id]
	if not p then return end
	ctx.haul:remove(id)
	ctx.handles[id]=nil
	p:Destroy()
end

-- The doorway ----------------------------------------------------------------------
-- It stands at the edge of a lit room for as long as an act has a reason for it to.
-- It gets there on foot and has to be heard coming. Anything it truly hears takes it
-- away from here, a tin or a person, and after a while it comes back.
--   sight         set this to a point, and it takes a mouth that can be seen from there
--   want(within)  call it for as long as it should be there. Where it is, or nil
--   coming()      it has been asked and is not here yet
--   there()       where it is standing, once it has arrived
--   hush(on)      the work in the room is not news to it. On until told otherwise
--   enter(depth, toward)   the lamps are out. In it comes
--   cross(stand, toward, within, far)   all the way over, to a floor point, facing another.
--                 far is from wherever it is, and with nobody there to listen for
--   pass(within, listen)   by, once, with a stop to listen
--   bate(seconds) it holds its breath
--   fake()        four ticks of the band going away, and then it waits
--   leave()       it really goes
local Door={}
Door.__index=Door

function Broadcast.doorway(ctx,room,work,salt)
	return setmetatable({ctx=ctx,room=room,work=work,nextAsk=0,nextHush=0,
		roll=ctx.night:dice(salt+(ctx.epoch or 0)*13)},Door)
end

-- What it is asked belongs to somebody else and may not be there to ask. An act
-- goes on without it.
local function creature(self)
	local body=self.ctx.hunter
	if self.lost or not self.ctx.allowHunter or not body or not body.nav or not body.beats or not body.combat then return nil end
	return body,body.beats
end
-- It is not to be called off anybody it has just put on the floor.
local function taken(body)
	return body.vigil~=nil and not body.vigil.done or body.busy~=nil and body:busy()
end
local function ask(self,work,...)
	local ok,a,b=pcall(work,...)
	if ok then return a,b end
	self.lost=true
	self.ctx.trace("DoorFault",tostring(a))
	return nil
end

function Door:there()
	local body,beats=creature(self)
	if not body or not body.position then return nil end
	local row=self.row
	if row and beats.row==row then
		return if row.stage=="Stand" or row.stage=="Wait" then body.position else nil
	end
	-- It may have come to the light by itself.
	local task=body.task
	return if body.mode=="Siege" and task and task.kind=="Siege" and task.room==self.room and not task.moving then body.position else nil
end

function Door:coming()
	local body,beats=creature(self)
	local row=self.row
	return body~=nil and row~=nil and beats.row==row and row.stage=="Come"
end

local function seen(self,node)
	local eye=node.point+UP*5
	return not workspace:Raycast(eye,self.sight-eye,self.ctx.rays)
end
-- Left to itself it takes the nearest mouth. Where there is a sight to be had it is
-- given the nearest of those that have it, just outside, at the edge of the light.
local PACE,HURRY=7,14
local function doorstep(self,body,node)
	for _,outer in node.edges do
		if outer.lane~=node.lane or outer.room==self.room then continue end
		local span=outer.point-node.point
		local run=(span*V(1,0,1)).Magnitude
		for _,step in {1.9,2.6,3.5,5} do
			local at=body.physics:support(node.point+span*(step/run))
			if at and body.physics:allowed(at,at,nil,.3) and body.physics:fitted(at) then
				local inward=-(span*V(1,0,1)).Unit
				return body.nav:beside(body.position,at,inward,self.sight)
			end
		end
	end
	return nil
end
local function place(self,body,row)
	local best,score
	for _,node in body.nav.nodes do
		if node.room~=self.room or not node.lane or node.gate or not seen(self,node) then continue end
		local at=doorstep(self,body,node)
		local d=at and body.nav:distance(body.position,at,nil,false)
		if d and d<math.huge and (not score or d<score) then best,score=at,d end
	end
	if not best then return end
	row.post,row.speed=best,math.clamp(score/self.walk,PACE,HURRY)
	row.giveUp=self.ctx.now+score/row.speed*1.6+8
end

-- A mouth of the room, a stride inside. The one it is nearest to, if it is anywhere.
local function mouth(self,body)
	local best,score
	local box=self.ctx.rooms[self.room]
	for _,node in body.nav.nodes do
		if node.room~=self.room or not node.lane or node.gate then continue end
		if (node.point-self.work).Magnitude<16 then continue end
		local d=if body.position then (node.point-body.position).Magnitude else self.roll(0,100)
		-- One they cannot see it in is only worth having when there is no other.
		if self.sight and not seen(self,node) then d+=1000 end
		if not score or d<score then best,score=node,d end
	end
	if not best then return nil end
	local way=(box.CFrame.Position-best.point)*V(1,0,1)
	return best.point+way.Unit*3,best,way.Unit
end

local function call(self,body,beats,within)
	local at=mouth(self,body)
	if not at then return nil end
	within=within or {10,14}
	self.placed,self.walk=nil,between(self.roll,within[1],within[2])
	return beats:visit({to=at,stand="Door",within=within,listen=2,leave="Stay"})
end

function Door:want(within)
	local body,beats=creature(self)
	if not body then return nil end
	local now=self.ctx.now
	local here=self:there()
	local mine=self.row~=nil and beats.row==self.row
	if here and not mine and (not self.sight or seen(self,{point=here})) then
		-- He has come to it by himself, and is where he would have been sent. Sending him all
		-- the same had him get down, turn and get up again on the one spot, and so did giving
		-- the door up while he is wanted at it. He stays, at this one.
		local task=body.task
		if task.untilAt then
			task.untilAt,task.shiftAt=math.max(task.untilAt,now+CALL),nil
			self.kept=task
		end
	elseif not mine and now>=self.nextAsk and not taken(body) then
		self.nextAsk=now+2
		self.row=ask(self,call,self,body,beats,within)
	end
	return here
end

-- Once by, with a stop at the door to listen. True when it is on its way.
function Door:pass(within,listen)
	local body,beats=creature(self)
	if not body or self.ctx.now<self.nextAsk or taken(body) then return false end
	self.nextAsk=self.ctx.now+3
	local at=mouth(self,body)
	if not at then return false end
	self.row=ask(self,beats.visit,beats,{to=at,stand="Door",within=within,listen=listen,leave="Go"})
	return self.row~=nil
end

function Door:hush(on)
	self.quiet,self.nextHush=on,0
	self:tick()
end

function Door:tick()
	local body,beats=creature(self)
	if not body then return end
	local now=self.ctx.now
	if self.quiet~=nil and now>=self.nextHush then
		self.nextHush=now+2
		ask(self,beats.ignore,beats,if self.quiet then self.work else nil)
	end
	-- It may have come to the light by itself, with a mind of its own about reaching in.
	local task=body.task
	if self.still and task and task.kind=="Siege" and task.room==self.room then task.reaches=math.huge end
	local row=self.row
	if self.sight and row and beats.row==row and row.stage=="Come" and body.position and self.placed~=row and self.walk then
		self.placed=row
		ask(self,place,self,body,row)
	end
	if row and beats.row~=row then
		self.row=nil
		-- Somebody has bought a little time.
		self.nextAsk=now+(if row.ended=="Lured" then between(self.roll,9,14) elseif row.ended=="Heard" then 3 else 5)
	elseif row and (row.stage=="Stand" or row.stage=="Wait") and body.position then
		-- With its hands round the frame, and now and then further in than that.
		if body.mode=="Listen" and body.physics and body.physics.wards[self.room] then
			ask(self,body.transition,body,"Siege",self.room)
		end
		self.reachAt=self.reachAt or now+between(self.roll,.8,1.6)
		if now>=self.reachAt and body.mode=="Siege" and not self.still then
			self.reachAt=now+between(self.roll,9,14)
			self.ctx.emit("CrawlerReach",body.position)
		end
	else self.reachAt=nil end
end

function Door:enter(depth,toward)
	local body,beats=creature(self)
	if not body or not body.position or taken(body) then return false end
	local _,node,inward=mouth(self,body)
	if not node or (node.point-body.position).Magnitude>12 then return false end
	local physics=body.physics
	local floor,best,room=physics:support(node.point) or node.point,nil,nil
	for _,d in {depth,depth-1,depth+1,depth-2} do
		local at=physics:support(floor+inward*d)
		if not at or not physics:fitted(at) or not physics:solidClear(floor,at) then continue end
		local gap=math.huge
		for _,p in self.ctx.crew do
			if p.connected and p.root and p.root.Parent then gap=math.min(gap,(p.root.Position-at).Magnitude) end
		end
		if not room or gap>=5 and room<5 then best,room=at,gap end
	end
	if not best then return false end
	self.row=ask(self,beats.visit,beats,{to=toward,stand=best,within=1.1,listen=12,leave="Stay"})
	return self.row~=nil
end

-- All the way over, on foot, to whatever was making the noise. It has stopped, and it
-- is listening harder than it does for anything: somebody breathing is enough.
local EAR=10
function Door:cross(stand,toward,within,far)
	local body,beats=creature(self)
	if not body or not body.position and not far or taken(body) then return false end
	self.walk=nil
	self.row=ask(self,beats.visit,beats,{to=toward,stand=stand,within=within,listen=DARK*2,leave="Stay"})
	if far then return self.row~=nil end
	if self.row and body.senses then
		body.senses.only=function(kind) return if kind=="Breath" then EAR else true end
	end
	return self.row~=nil
end

-- Not a breath out of it for so long.
function Door:bate(seconds)
	local _,beats=creature(self)
	if beats then ask(self,beats.hush,beats,seconds) end
end

function Door:fake()
	local body,beats=creature(self)
	local here=self:there()
	if not here then return false end
	local at=mouth(self,body)
	self.row=nil
	return ask(self,beats.fakeLeave,beats,4,{20,45},{to=at or self.work})~=nil
end

function Door:leave()
	local body,beats=creature(self)
	local row,kept=self.row,self.kept
	self.row,self.kept=nil,nil
	if not body then return end
	if not row or beats.row~=row then
		if not kept or body.task~=kept then return end
	else ask(self,beats.stop,beats) end
	if body.position and body.leave then ask(self,body.leave,body,"It has stopped",self.work) end
end

-- The set ------------------------------------------------------------------------------
function Broadcast.new(ctx)
	local self=setmetatable({ctx=ctx,act=0,heard={},dark=0},Broadcast)
	self.shell=Broadcast.optional("NightShell")
	local base=CFrame.lookAt(SITE,SITE+FACE)
	self.home=base*CFrame.new(-.46,3.35,-.86)
	if self.shell then
		local ok,model=pcall(self.shell.build,"RadioSet",base,8)
		if ok then
			model.Name="Radio"
			model.Parent=ctx.world.Scenery
			self.model=model
			self.home=model:GetAttribute("Handle") or self.home
		else warn("[BLACKOUT] "..tostring(model)) end
	end
	-- Whoever asks the grid about this room is asked through here. When the set has
	-- pulled the lamps down everybody's board says so.
	local grid=ctx.grid
	local machine,ward=grid.machine,grid.ward
	grid.machine=function(g,room)
		if room==ROOM and self:out() then return false end
		return machine(g,room)
	end
	grid.ward=function(g,room)
		if room==ROOM and (self:out() or self:looking()) then return false end
		return ward(g,room)
	end
	return self
end

function Broadcast:out()
	return self.ctx.now<self.dark
end
-- The lamps are back and it is standing in the light. For less than a second that
-- is all that happens.
function Broadcast:looking()
	return self.dark>0 and self.ctx.now<self.dark+LOOK-1e-6
end

local function known(self)
	local n=0
	for i=1,4 do if self.heard[i] then n+=1 end end
	return n
end
-- All that there is to be had from the set.
local function written(self)
	for i=1,#DIGITS do if not self.heard[i] then return false end end
	return true
end
local function digit(self,i) return string.sub(self.ctx.night.code,i,i) end

function Broadcast:save()
	if not self.tune then return "" end
	local heard=""
	for i=1,4 do if self.heard[i] then heard..=i end end
	return ("heard=%s;at=%.4f;pass=%d;"):format(heard,self.tune,self.pass)
end

local function recall(self)
	local kept={}
	for key,value in string.gmatch(self.ctx.night.kept.Broadcast or "","(%w+)=([^;]*);") do kept[key]=value end
	self.heard={}
	for i in string.gmatch(kept.heard or "","[1-4]") do self.heard[tonumber(i)]=true end
	local roll=self.ctx.night:dice(311)
	-- Never near an end of the dial, and never where the needle was left. A quarter of
	-- a turn away, one way or the other.
	self.station=between(roll,.3,.7)
	local off=between(roll,.2,.28)
	-- A night from before this one says how loud it was as well. Nobody could turn that up
	-- again, so it is not asked.
	self.tune=tonumber(kept.at) or self.station+(if roll(0,1)==1 then off else -off)
	self.pass=tonumber(kept.pass) or 1
	local order={1,2,3}
	for i=#order,2,-1 do
		local j=roll(1,i)
		order[i],order[j]=order[j],order[i]
	end
	self.order=order
	self.lies={}
	for n=1,9 do
		if not string.find(self.ctx.night.code,tostring(n),1,true) then table.insert(self.lies,tostring(n)) end
	end
	self.lean=roll(0,628)/100
	self.answers=roll(1,NUMBERS)
	-- If it goes on talking, don't count up through the missing digits.
	for i=#self.lies,2,-1 do
		local j=roll(1,i)
		self.lies[i],self.lies[j]=self.lies[j],self.lies[i]
	end
end

-- Which one she cannot be heard through. What is known already goes first. It is lost once,
-- to somebody who was listening, and then it is only a matter of waiting for her to come
-- round again.
function Broadcast:veil()
	self.hidden={}
	local n=0
	for _,first in {true,false} do
		for _,i in self.order do
			if n<1 and (self.heard[i]==true)==first then self.hidden[i]=true n+=1 end
		end
	end
end

local function live(self)
	return self.ctx.grid:machine(ROOM)
end

-- Two may have hold of it. It goes no faster for that, but one of them can take it over
-- from the other and she does not sink in between.
local function plug(self)
	local ctx=self.ctx
	local part=Broadcast.grip(ctx,"Radio",self.home,ROOM)
	self.label=TUNE
	self.row=ctx.haul:add("Radio",{solver="Spin",dial=true,stay=true,found=self.station,part=part,at=self.tune,level=0,label=TUNE,
		room=ROOM,can=function() return live(self),"It's dead. No power" end})
end

local function clear(self)
	Broadcast.ungrip(self.ctx,"Radio")
	if self.door then
		self.door:leave()
		self.door:hush(false)
		self.door=nil
	end
	self.on,self.row,self.over,self.echo,self.word=false,nil,nil,nil,nil
	self.dark,self.sag,self.back,self.bated,self.call=0,nil,nil,nil,nil
	self.shown={tune=0,volume=0}
end

function Broadcast:stage(act,facts)
	local ctx=self.ctx
	if self.epoch==ctx.epoch and self.act==act then return end
	self.epoch,self.act,self.facts=ctx.epoch,act,facts
	clear(self)
	if act~=3 or facts.digits then self.tune=nil return end
	recall(self)
	self.door=Broadcast.doorway(ctx,ROOM,self.home.Position,331)
	self.door.sight=self.home.Position+FACE*2+UP*3
	self.door:hush(true)
	self.roll=ctx.night:dice(341+(ctx.epoch or 0)*13)
	self.loop,self.beatAt,self.nextShow,self.nextClear,self.pull,self.near=-1,0,0,0,0,0
	self.met,self.skip=false,nil
	self.gaveLine=false
	for i=1,#DIGITS do if self.heard[i] then self.met=true end end
	-- A trip back up in the lift needn't mean anyone has heard the set.
	-- Use the pad as it was when we came down, before learning new numbers.
	self.blankPad=not self.met
	self.missedOpening,self.released=nil,false
	-- With all of hers written down there is only the end of it left to hear.
	if written(self) then self.loop=HELLO-1 end
	self.said,self.caught,self.lost,self.wrong=0,0,0,nil
	self.gain,self.loudFor,self.quietFor,self.strain,self.outs,self.saidAt=0,0,0,0,0,-9
	self.crackle,self.strikes=0,0
	self.counted,self.down,self.last,self.spoilt,self.bored=false,true,nil,nil,nil
	self:veil()
	plug(self)
	-- They had all of it when they went down.
	if known(self)==4 then self.over={stage="Done"} end
end

local function covered(self,i) return self.hidden[i]==true end

local function changed(self) self.ctx.dirty=true end

-- The state says it in steps, because all of the night goes out with it. How near the
-- needle really is goes on the handle, ten times a second, for whoever mixes the hiss.
local function show(self,now)
	local part=self.row and self.row.part
	if part and now>=self.nextClear then
		local clear=math.round(self.near*50)/50
		if clear~=part:GetAttribute("Clear") then
			self.nextClear=now+.1
			part:SetAttribute("Clear",clear)
		end
	end
	-- On the mark is on the mark. A pulse in the thumb is not news to anybody.
	local tune=if self.near>=TRUE then 1 else math.min(.8,math.floor(self.near*20+1e-6)/20)
	local volume=math.floor(self.gain*20+1e-6)/20
	local s=self.shown
	if tune==s.tune and volume==s.volume then return end
	local edge=(tune>=TRUE)~=(s.tune>=TRUE) or (volume>=LOUD)~=(s.volume>=LOUD) or (volume>=MUTE)~=(s.volume>=MUTE)
		or volume~=s.volume and (volume==HELD or volume==MURMUR)
	if not edge and now<self.nextShow then return end
	s.tune,s.volume,self.nextShow=tune,volume,now+.4
	changed(self)
end

-- A throat, not a set ---------------------------------------------------------------------
-- lie is a number that was never read. Otherwise it is one they know.
local function borrow(self,late,lie)
	if self.echo then return end
	self.echo={at=self.ctx.now+late,lie=lie}
end
local function utter(self,now)
	local echo=self.echo
	if not echo or now<echo.at then return end
	self.echo=nil
	local at=self.door:there()
	if not at then return end
	self.said+=1
	self.saidAt=now
	local n
	if echo.lie then
		-- Never the same wrong one twice running.
		self.wrong=(self.wrong or self.roll(1,#self.lies))%#self.lies+1
		n=self.lies[self.wrong]
	else n=digit(self,self.last) end
	self.ctx.emit("Mimic",at+UP*4.6,n)
	self.ctx.trace("Mimic",n)
end

-- at is where it was read, if that was not here.
local function learn(self,i,at)
	local ctx=self.ctx
	self.heard[i]=true
	local n=known(self)
	ctx.emit("DigitHeard",at or self.home.Position,tostring(i))
	ctx.trace("Digit",i.." / "..n)
	ctx.checkpoint:mark(ctx.night:keep())
	changed(self)
	if n==4 then self.over={stage="Hold",at=ctx.now} end
end

local function firstListen(self)
	local night=self.ctx.night
	return self.blankPad and night.size==1 and night.handset~=nil
end

-- One stretch of the loop, with no more than one thing in it.
local function listen(self,from,to)
	local clean=self.met and self.near>=TRUE and self.gain>=LOUD
	local word
	for i,at in DIGITS do
		if to<at-EARLY or from>=at+SPOKEN then continue end
		-- What is in the air, for whoever has the needle on it.
		if self.near>=TRUE and to>=at-EARLY then
			word={i=i,at=self.ctx.now-(to-at),digit=if clean and self.spoilt~=i and not covered(self,i) then digit(self,i) else nil}
		end
		local span=math.min(to,at+SPOKEN)-math.max(from,at)
		if span>0 then
			-- Nobody joins a number half way. It was heard from the start or not at all.
			if not clean then
				-- Once the listener has sat through the static it counts,
				-- even if they release the set before the end of the slot.
				self.caught=0
				if self.lost<CAUGHT-1e-6 then self.lost=0 end
				if to>at+ONSET then self.spoilt=i end
			elseif self.spoilt~=i then
				if covered(self,i) then self.lost+=span else self.caught+=span end
			end
			if self.caught>=CAUGHT-1e-6 and not self.heard[i] then learn(self,i) end
		end
		if to>=at+SPOKEN and from<at+SPOKEN then
			-- She has said it, whoever caught it. Then, once, somebody else does.
			-- When the lamps made the only listener let go, the static
			-- still took its turn. The number must be heard next time round.
			if self.lost>=CAUGHT-1e-6 or self.released then self.hidden[i]=nil end
			self.released=false
			if i==1 and firstListen(self) and self.met and not self.heard[i] then self.missedOpening=true end
			self.caught,self.lost,self.last,self.spoilt=0,0,i,nil
			-- That was the last of them. Nobody has to hear the rest of it again.
			if i<#DIGITS and written(self) then self.skip=at+SPOKEN+.45 end
			if self.said==0 and self.heard[i] and not self.over and self.door:there() then borrow(self,.02) end
		end
	end
	local old=self.word
	if (old and old.i)~=(word and word.i) or (old and old.digit)~=(word and word.digit) then
		self.word=word
		changed(self)
	end
end

-- It carries as far as it is loud, station or no station.
local function carry(self)
	local now=self.ctx.now
	if now+1e-6<self.beatAt then return end
	self.beatAt=now+BEAT
	if self.gain>=MUTE then
		self.ctx.noise(self.home.Position,math.round(14+44*self.gain),"Machine",nil,"Radio")
	end
end

local function said(self) return math.round((self.ctx.now-self.loop)*100)/100 end
local function move(self,at)
	self.loop=at
	self.began,self.skip=said(self),nil
	self.caught,self.lost,self.spoilt=0,0,nil
	changed(self)
end

local function play(self,dt)
	carry(self)
	-- While the lamps falter there is nobody on it.
	if self.sag then return end
	-- Whoever has only just found her hears who she is before anything else. A needle that is
	-- only on its way past her has not.
	if not self.met and self.held and self.near>=TRUE and self.row.state.rest then
		self.met=true
		move(self,0)
	end
	local all=written(self)
	local from,stop=self.loop,if all then OPEN[2] else LENGTH
	local to=from+dt
	if to>=stop then
		listen(self,from,stop)
		if self.met then self.gaveLine=true end
		if all then
			-- There is nothing more to come. It goes on dripping, or whatever it does there.
			move(self,OPEN[1])
			from,to=OPEN[1],OPEN[1]
		else
			self.pass+=1
			self.caught,self.lost=0,0
			from,to=0,to-LENGTH
			changed(self)
		end
	end
	self.loop=to
	self.began=said(self)
	listen(self,from,to)
	if self.skip and to>=self.skip then move(self,HELLO-.45) end
	-- Nobody has put the other end of the line anywhere. Then the last of it is on here.
	if all and not self.ctx.night.handset and not self.heard[4] and to>=OPEN[1]+1 and self.held and self.near>=TRUE and self.gain>=LOUD then
		learn(self,4)
	end
end

-- The cabinet buzzer comes through on the set. The contacts can spoil a
-- word, but nobody spinning a wheel can keep the rest of them here.
function Broadcast:rattle()
	local now=self.ctx.now
	if not self.on or not self.held or self.over or self.sag then return end
	if self.strikes>=2 or self.crackle>0 and now<self.crackle+5 then return end
	self.strikes+=1
	self.crackle=now+1.2
	self.ctx.emit("SetCrackle",self.home.Position)
end

local function dial(self,dt)
	local ctx,row=self.ctx,self.row
	local now=ctx.now
	local want=if self.door:there() then 1 else 0
	self.pull+=math.clamp(want-self.pull,-dt/SWAYED,dt/SWAYED)
	local mark=math.round((self.station+self.pull*SWAY*math.sin(now*.57+self.lean))*GRAIN)/GRAIN
	local hand
	if row then
		ctx.haul:find("Radio",mark)
		self.tune=row.state.at
		hand=row.hands[1]
		if hand then self.who=hand.p.slot end
	end
	self.held=hand~=nil
	if hand and firstListen(self) then
		if self.missedOpening==nil then
			self.missedOpening=(ctx.night.mercy or 0)==0 and self.door:there()~=nil
		end
		self.released=false
	end
	-- The hand is the volume, and the other knob on the set goes round with it.
	local gain=if hand then HELD else MURMUR
	self.gain+=math.clamp(gain-self.gain,-dt*SINK,dt*RISE)
	local off=math.abs(self.tune-mark)
	if row then
		if row.state.level~=self.gain then ctx.haul:set("Radio",nil,self.gain) end
		local label=if off<=HALF then LISTEN else TUNE
		if label~=self.label then
			self.label=label
			row.part:SetAttribute("Label",label)
		end
	end
	self.near=math.clamp(1-off/FADE,0,1)
	if now<self.crackle then self.near=0 end
	show(self,now)
end

-- What the noise costs ----------------------------------------------------------------------
local function steady(self,why)
	local ctx=self.ctx
	self.sag,self.strain=nil,.3
	self.began=said(self)
	ctx.emit("SetSteady",self.home.Position)
	ctx.trace("SetSteady",why)
	changed(self)
end
local function drop(self)
	if not self.row then return end
	for _,hand in table.clone(self.row.hands) do self.ctx.haul:drop(hand.p) end
end
local function fail(self,now)
	local ctx=self.ctx
	self.sag,self.strain,self.outs=nil,0,self.outs+1
	self.dark=now+DARK
	self.on,self.word,self.echo,self.near,self.gain=false,nil,nil,0,0
	-- It dies in the hand. Whoever had it can turn round.
	drop(self)
	self.door:hush(false)
	local inside=self.door:cross(STAND,self.home.Position,{2.6,3.2})
	ctx.emit("SetDark",self.home.Position,tostring(DARK))
	ctx.trace("SetDark",if inside then "It is coming in" else "Nobody there")
	changed(self)
end
-- Loud, with it at the door, and the lamps begin to go. True while they are out or
-- have only just come back, and there is no set to speak of.
local function lamps(self,dt,now)
	local ctx,door=self.ctx,self.door
	if self.dark>0 then
		if now<self.dark then
			-- It gets there and stops breathing, to hear better. Nothing covers anybody.
			local row=door.row
			if not self.bated and row and row.stage=="Stand" then
				self.bated=true
				door:bate(self.dark-now+LOOK)
			end
			return true
		end
		if not self.back then
			self.back=true
			local body=ctx.hunter
			local at=if ctx.allowHunter and body and body.position and ctx.roomAt(body.position)==ROOM then body.position else nil
			ctx.emit("SetLight",at,if at then "Inside" else "")
			ctx.trace("SetLight",if at then "Inside" else "Nothing")
			changed(self)
		end
		if now<self.dark+LOOK then return true end
		-- Lit again from this instant, and it cannot stay for that.
		self.dark,self.back,self.bated=0,nil,nil
		door:leave()
		door:hush(true)
		door.nextAsk=now+AWAY
		self.quietFor,self.loudFor=0,0
		return false
	end
	if self.over then
		if self.sag then steady(self,"It is over") end
		return false
	end
	local here=door:there()
	local loud=self.gain>=LOUD
	if self.sag then
		if not (self.row and self.row.hands[1]) then
			self.released=firstListen(self) and self.met and self.loop<DIGITS[#DIGITS]
			steady(self,"Let go")
			self.bored=FOILED
		elseif not here then steady(self,"It has gone")
		elseif now>=self.sag+FALTER then fail(self,now) return true end
		return false
	end
	if here and loud then self.strain+=dt/SPENT
	else self.strain=math.max(0,self.strain-dt/8) end
	-- Never in the middle of a word. There is a breath after every number, and once she has
	-- dropped it there are no more words.
	if self.strain<1 or self.outs>=ENOUGH or self.echo or now<self.saidAt+1 or not here or not loud then return false end
	local gap=self.loop>=OPEN[1]
	for _,at in DIGITS do gap=gap or self.loop>=at+SPOKEN and self.loop<at+SPOKEN+.4 end
	-- Give the room its full turn if the first number was lost or
	-- Marsh was already waiting on the first approach.
	if self.missedOpening and not self.gaveLine then
		gap=self.loop>=OPEN[2]
	end
	if gap then
		self.gaveLine=true
		self.sag,self.word=now,nil
		ctx.emit("SetFalter",self.home.Position,tostring(FALTER))
		ctx.trace("SetFalter",("%.2f"):format(self.gain))
		changed(self)
	end
	return false
end

-- Let go of, it is quiet in the room. If anybody is still reading out numbers it is
-- not the set. After a while of that it goes to look elsewhere.
local function quiet(self,dt)
	local ctx=self.ctx
	local down=self.gain<QUIET
	local here=self.door:there()
	if down and not self.down and here and known(self)>=1 and not self.counted then
		self.counted,self.echo=true,nil
		borrow(self,between(self.roll,1.1,1.7),true)
	end
	self.down=down
	self.quietFor=if down and here then self.quietFor+dt else 0
	if not down then self.bored=nil end
	if self.quietFor>=(self.bored or BORED) and not self.echo then
		self.door:leave()
		self.door.nextAsk=ctx.now+AWAY
		self.quietFor=0
	end
end

local function cut(self)
	local ctx=self.ctx
	Broadcast.ungrip(ctx,"Radio")
	self.row,self.on,self.word,self.echo,self.sag=nil,false,nil,nil,nil
	ctx.emit("SetCut",self.home.Position)
	ctx.trace("SetCut",self.pass.." passes")
	changed(self)
end

-- They have all four and somebody lets go of it. The hiss stops, and there is
-- nothing at all, and then the numbers go on.
local function ending(self,now)
	local over=self.over
	if over.stage=="Hold" then
		local held=self.row and self.row.hands[1]~=nil
		over.free=if held then nil else over.free or now
		if over.free and now>=math.max(over.free+.35,over.at+.45) or now>=over.at+LONGEST or not self.on then
			cut(self)
			self.door.still=true
			over.stage,over.said,over.nextAt,over.by="Voice",0,now+NOTHING,now+PATIENT
		end
	elseif over.stage=="Voice" then
		if now<over.nextAt then return end
		if over.said<self.answers and self.door:there() then
			over.said+=1
			over.nextAt=now+between(self.roll,2,2.8)
			self.echo={at=now,lie=true}
			utter(self,now)
			return
		end
		-- Still on its way. They are listening to somebody walk up to an empty door.
		if over.said==0 and now<over.by and self.door:coming() then over.nextAt=now+1.1 return end
		over.stage="Done"
		if over.said>0 then self.door:fake() end
	else
		self.over={stage="Known"}
		if self.row then cut(self) end
		self.door:hush(false)
		self.ctx.night:fact("digits",self.who)
	end
end

-- The other end of the line --------------------------------------------------------------------
-- Somebody has picked up what she dropped, and read the last number off the card. p is who.
-- With people at the set it ends as it always has: it dies in the hand, there is nothing for
-- a moment, and then a number from the door. With nobody there it howls, the lamps fail, and
-- what was at the door goes in and stands at it.
function Broadcast:found(p)
	local ctx=self.ctx
	if self.act~=3 or not self.door or self.facts.digits or self.heard[4] then return false end
	if p then self.who=p.slot end
	learn(self,4,ctx.night.handset and ctx.night.handset.at)
	if known(self)<4 then return true end
	for _,q in ctx.crew do if q.connected and q.life=="Up" and q.room==ROOM then return true end end
	local lit=live(self)
	cut(self)
	self.over={stage="Known"}
	-- If it is at the door already it stays there until it goes in.
	self.door.row=nil
	self.door:hush(false)
	self.call={at=ctx.now,askAt=ctx.now+.7,lit=lit}
	ctx.emit("SetHowl",self.home.Position)
	ctx.trace("SetHowl",if lit then "Lit" else "Dark already")
	ctx.night:fact("digits",self.who)
	return true
end

-- True for as long as he is standing at the set, with his face to it.
function Broadcast:answered()
	return self.call~=nil and self.door~=nil and self.door:there()~=nil and self.door:coming()==false
end
local function hangUp(self,why)
	local ctx,door=self.ctx,self.door
	self.call=nil
	local at=door:there()
	if self.dark>0 then
		self.dark=0
		if live(self) then ctx.emit("SetLight",at,if at then "Inside" else "") end
	end
	door:leave()
	self.door=nil
	ctx.trace("SetHowl",why)
	changed(self)
end
-- He is only heard if there is somebody to hear it, and never before Dispatch has said what
-- it is that they are about to hear. If he cannot get there, or somebody else has his ear by
-- then, there is a hiss on the line and that is all.
local function calling(self,now)
	local ctx,call,door=self.ctx,self.call,self.door
	door:tick()
	local line=ctx.night.handset
	if now>=call.at+GETS or not line then hangUp(self,"Nobody came") return end
	if not door.row then
		if call.there or now<call.askAt or now>=call.at+GETS-8 then
			if call.there then hangUp(self,if call.said then "Gone" else "Called away") end
			return
		end
		call.askAt=now+1.5
		local dark=self.dark
		if call.lit then self.dark=call.at+GETS+STAYS end
		if not door:cross(THERE,self.home.Position,CROSS,true) then self.dark=dark return end
		if dark==0 and self.dark>0 then
			ctx.emit("SetDark",self.home.Position,"4")
			changed(self)
		end
		return
	end
	local position=door:there()
	if not position or ctx.roomAt(position)~=ROOM or (position-THERE).Magnitude>8 then return end
	call.there=call.there or now
	if call.said then
		if now>=call.said+STAYS then hangUp(self,"Asked") end
		return
	end
	if not call.from then
		if now<call.at+WORD or now<call.there+.8 or not line:near() then return end
		call.from,call.step=now,0
	end
	for i,after in {PALMS,BREATHES,ASKS} do
		if call.step<i and now>=call.from+after then
			call.step=i
			line:say(({"Palms","Breath","Hello"})[i])
			if i==3 then call.said=now end
		end
	end
end

function Broadcast:tick(dt)
	local ctx=self.ctx
	if self.act~=3 or not self.door then return end
	local now=ctx.now
	if self.call then calling(self,now) return end
	self.door:tick()
	-- A good guess in Medical beats the last word. Finish any walk in the
	-- dark first, including giving the room its light back.
	if self.facts.digits and self.row then
		if self.dark>0 and lamps(self,dt,now) then return end
		cut(self)
		clear(self)
		return
	end
	local over=self.over
	if over and (over.stage~="Hold" or not self.on) then
		if over.stage~="Known" then ending(self,now) end
		return
	end
	if lamps(self,dt,now) then return end
	local on=live(self)
	if on~=self.on then
		self.on,self.word,self.caught,self.lost=on,nil,0,0
		if self.sag then self.sag=nil end
		self.began=said(self)
		ctx.trace("Radio",if on then "On" else "Off")
		changed(self)
	end
	if not on then
		-- The valves are cold. It has nothing to come to.
		drop(self)
		self.near,self.gain,self.held=0,0,false
		self.door:leave()
		return
	end
	dial(self,dt)
	play(self,dt)
	quiet(self,dt)
	utter(self,now)
	self.loudFor=if self.gain>=LOUD and self.held then self.loudFor+dt else math.max(0,self.loudFor-dt)
	-- Once the lone listener sets out for the handset there is nobody
	-- left to call him back. Let an existing visit run its course.
	if firstListen(self) and ((ctx.night.mercy or 0)==0 or self.missedOpening) and written(self) and self.gain<QUIET then
		self.loudFor=0
	end
	if not self.over and (self.loudFor>=CALL or self.gain>=QUIET and self.door:there()) then
		self.door:want(WALK)
	end
	if self.over then ending(self,now) end
end

function Broadcast:snapshot()
	if self.act~=3 or not self.shown or self.facts.digits then return nil end
	local heard,digits="",""
	local word=self.word
	for i=1,4 do
		local n=if self.heard[i] then digit(self,i) else "-"
		heard..=n
		if self.on and covered(self,i) then digits..="-"
		elseif word and word.i==i and word.digit then digits..=word.digit
		else digits..=n end
	end
	return {on=self.on==true,tune=self.shown.tune,volume=self.shown.volume,pass=self.pass,sag=self.sag,
		dark=if self:out() then self.dark else nil,
		at=if self.on then self.began else nil,digits=digits,heard=heard,
		word=if word then {i=word.i,digit=word.digit,at=math.round(word.at*100)/100} else nil}
end

return Broadcast
