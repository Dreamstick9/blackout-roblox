--!nonstrict
-- Act 6. The lift is there, the gate is open, and he is on the roof of it.
--
-- By the gate hangs a needle that counts who is in the car, and him. It never lies: what
-- it says is worked out from where everybody is, every time somebody asks. On the roof he
-- is in no other part of the building and nothing can be done to him or by him. Only this
-- module says where he is: the needle, what is heard up there, his fingers over the gate.
--
--   lit                                  he stays up. A noise makes him scratch on that side
--   dark and quiet                       he stays up
--   dark, and something loud away from   he comes down beside the car, stands and listens,
--   the car                              goes to it and takes hold of it. For as long as it
--                                        rattles or rings nobody's walk is heard over it.
--                                        After that he is only himself
--   the lamps strike and he is far       he leaves by a door, and that was that for the night
--   the lamps strike and he is near      two seconds, and he is back up
--   nothing for a while                  back up
--
-- The gate stops a hand short for as long as he is up there. Nobody is kept down here by
-- it: some time after it has first stopped, or once he has gone back up three times, he
-- has had enough and goes.
--
-- For the others, on ctx.night.rider. Without this module the act is what it was before:
--   shown      server time at which they had seen that he is up there. nil until then
--   bars()     the gate and the lever ask. True while it does not shut, and shows why
--   over       he is through with it for tonight
--   snapshot   n what the needle says. up while he is on the roof. show when the motor
--              begins, walk if he is seen to walk in. wet once his feet have been there
local Rules=require(script.Parent.HunterRules)
local Rider={}
Rider.__index=Rider
local V,UP,FLAT=Vector3.new,Vector3.yAxis,Vector3.new(1,0,1)

local HOME="L09"
-- The first sight of it. How near, how long the floor is wanted for, and when his last two
-- feet have come to rest. Twelve prints, and then a knock. Without it, LATE seconds in the bay.
-- Everybody comes by one of four ways, and walks straight in. So it begins as soon as one of
-- them can see the gate from the way there, BRIEF after that, and it does not wait for a
-- speaker. If they were quicker than that it is in front of whoever is in there: he goes past.
local SIGHT,SHOW,SETTLED,LATE=52,9,5,40
local BRIEF,EVERY_SCENE,INSIDE,ABOUT=.9,25,4,75
local LOOKING=math.cos(math.rad(58))
-- What brings him down: how loud, how far from the middle of the car, and from how far off.
local LOUD,APART,REACH=24,12,62
-- He listens a moment, drops, stands, and goes. BACK after he came down he goes home.
local HEARD,DROP,STAND,BACK=1.5,.34,5,20
-- How long he takes to get there, how far short of it he stops, and how near a step has to be
-- to be heard over something that is making a noise.
local GOES,TOUCH,NIGH={2,3.2},2.5,7
-- Lamps: further from the car than this he makes for a door. Otherwise he is up again in CLIMB.
local FAR,CLIMB,HIGH=24,2,11
-- GIVE seconds of a gate that will not shut is as long as anybody stays for it. In the light
-- that is all there is to do about him, and the screen tells them to wait: it is no longer
-- there than in the dark, whatever the pumps are doing.
local GIVE,TIMES,BEAT=60,3,20
-- With a hand on the gate and nothing else to be done about him, which is in the light, it is this
-- long. A minute of it is a minute of looking at a gate.
local SOON=20
-- Beside the car, in its own frame: which way it opens is -Z.
local SPOTS={V(11.8,0,-11),V(-11.8,0,-11),V(4,0,-13.5),V(-5,0,-13.5)}
local CHAIN,SHAKE,RATTLES,EVERY="RiderChain",.4,6,2.1

local function up(p) return p and p.connected and p.life=="Up" and not p.rejoining and p.root and p.root.Parent end

function Rider.new(ctx)
	local self=setmetatable({ctx=ctx,falls=0,stuck=0,here=0,feet={},says=0},Rider)
	-- He is on the roof, and hears what is loud in there before anybody makes anything of it.
	local carry=ctx.noise
	ctx.noise=function(pos,range,kind,slot,source)
		if ctx.night and ctx.night.rider==self then self:hear(pos,range,kind) end
		if carry then carry(pos,range,kind,slot,source) end
	end
	-- While he is up there somebody has to be in charge of him, and does nothing.
	self.seat={tick=function() end}
	return self
end

-- Where things are ------------------------------------------------------------------
local function roof(c,toward)
	local at=c.car.CFrame.Position+UP*(c.car.Size.Y*.5+2)
	if not toward then return at end
	local d=c.car.CFrame:PointToObjectSpace(toward)
	return c.car.CFrame*V(math.clamp(d.X,-7,7),c.car.Size.Y*.5+2,math.clamp(d.Z,-7.5,7))
end
local function away(c,pos) return ((pos-c.car.CFrame.Position)*FLAT).Magnitude end
local function lit(c) return c.grid:ward(HOME) end
local function sill(c) return c.car.CFrame*V(0,-1,-c.car.Size.Z*.5) end

-- Everybody who is standing in there, and him if he is on it or in it.
local function him(self)
	if self.up then return true end
	local c=self.ctx
	local h=c.hunter
	local at=c.allowHunter~=false and type(h)=="table" and h.position
	if not at then return false end
	local d=c.car.CFrame:PointToObjectSpace(at)
	local half=c.car.Size*.5
	return math.abs(d.X)<=half.X and math.abs(d.Z)<=half.Z and math.abs(d.Y)<=half.Y
end
function Rider:count()
	local c,n=self.ctx,0
	for _,p in c.crew do
		if p.connected and (p.life=="Up" or p.life=="Grabbed") and p.root and p.root.Parent and c.inCar(p) then n+=1 end
	end
	return n+(if him(self) then 1 else 0)
end

-- Can somebody make it out from where they stand, and are they looking.
local function sees(c,p,at,range)
	local eye=p.root.Position+UP*1.5
	local to=at-eye
	if to.Magnitude>range then return false end
	local look=p.aim or p.root.CFrame.LookVector
	if (to*FLAT).Magnitude>1 and Rules.direction(look,to):Dot(Rules.direction(to,look))<LOOKING then return false end
	return c.hunter.physics:sight(eye,at)
end
local function watched(c,at)
	for _,p in c.crew do
		if not up(p) then continue end
		local near=(p.root.Position-at).Magnitude
		if near<9 then return true end
		if (p.lamp and near<46 or c.grid:ward(c.roomAt(at))) and sees(c,p,at+UP*1.2,70) then return true end
	end
	return false
end

-- Whether he can be somewhere else from one moment to the next. Not with somebody in his
-- hand or in his ear, and not in front of anybody's eyes.
local function free(self)
	local c=self.ctx
	local h=c.hunter
	if type(h)=="table" and h.script==self.seat then return true end
	if type(h)~="table" or not h.nav or not h.beats or not h.director or h.held or h.script then return false end
	if not h.position then return true end
	local memory=h.senses and h.senses.memory
	if h:busy() or h.mode=="Chase" or h.vigil or memory and memory.rush then return false end
	return not watched(c,h.position)
end

-- His ears ---------------------------------------------------------------------------------------
-- Whether there is something in the bay that a walk cannot be heard over.
local function loud(self)
	local c,row=self.ctx,self.rattle
	if row and c.now<row.untilAt then return true end
	local bell=c.night:ringing()
	return bell~=nil and c.roomAt(bell)==HOME
end
-- Over a noise he hears somebody run, and somebody who cannot hold it any longer. A walk has
-- to be all but beside him, and lungs are nothing.
local function under(kind,range)
	if kind=="Gasp" then return 0 end
	if kind~="Step" then return nil end
	return if range>100 then 0 else math.min(0,NIGH+Rules.Hearing-range)
end
local function deafened(senses) return senses.only==under end
local function ears(self)
	local senses=self.ctx.hunter.senses
	local approaching=self.visit and self.ctx.hunter.beats.row==self.visit and not self.took
	local want=if loud(self) or approaching then under else nil
	-- Whatever else has a use for his ears has had them in the meantime.
	if want then senses.only=want elseif deafened(senses) then senses.only=nil end
end

-- Up there, and down again -------------------------------------------------------------
local function clean(h)
	h.beats:finish("Gone")
	h.beats.call,h.beats.over=nil,nil
	h.director.summoned,h.director.duct=nil,nil
	h.senses.only=nil
end
-- Out of the building for everybody else.
local function board(self)
	local h=self.ctx.hunter
	h.beats:gone(2)
	clean(h)
	h.script=self.seat
	h.held={mode="Roof",spec={},warm=0}
end
local function release(self)
	local c=self.ctx
	local h=c.hunter
	if type(h)~="table" or h.script~=self.seat then return end
	h.script,h.held=nil,nil
	clean(h)
	h.nav:refresh()
	-- What he had to rest from is over, and so is the round he was about to begin.
	local trip=c.afterKill
	if trip then trip.untilAt=math.min(trip.untilAt,c.real) end
	h.director.begun=true
	h.director:rouse()
	h.beats.followAfter=c.now+STAND+BACK
end
local function settle(self,quiet)
	local c=self.ctx
	self.up,self.phase,self.upAt=true,"Roof",c.now
	self.call,self.goAt=nil,nil
	self.creakAt=c.now+4
	if not quiet then c.emit("RiderUp",roof(c)) end
	c.dirty=true
end
local function noted(self)
	local c=self.ctx
	if self.shown then return end
	self.shown=c.now
	c.trace("Rider","Shown")
	c.checkpoint:mark(c.night:keep())
end

function Rider:leave(why)
	local c=self.ctx
	local above=self.up
	self.over,self.phase,self.up,self.call=true,nil,nil,nil
	self.visit,self.goAt=nil,nil
	release(self)
	local senses=c.hunter.senses
	if senses and deafened(senses) then senses.only=nil end
	if above then
		c.emit("RiderGone",roof(c))
		c.hunter.director:gone(BACK)
	end
	c.trace("Rider",why)
	c.checkpoint:mark(c.night:keep())
	c.dirty=true
end

-- What is heard up there -------------------------------------------------------------------
local function scratch(self,pos)
	local c=self.ctx
	if c.now<(self.scratchAt or 0) then return end
	self.scratchAt=c.now+1.7
	self.creakAt=math.max(self.creakAt or 0,c.now+4)
	c.emit("RiderScratch",roof(c,pos))
end
-- A walk is quiet. Running is also measured directly while his ordinary ears are off.
function Rider:hear(pos,range,kind)
	local c=self.ctx
	if self.phase~="Roof" or not self.up or c.phase~="Active" then return end
	local far=away(c,pos)
	if far>REACH or c.roomAt(pos)~=HOME and (far>range or math.abs(pos.Y-c.car.CFrame.Position.Y)>14) then return end
	scratch(self,pos)
	if lit(c) or far<APART or range<LOUD then return end
	-- The last of it is where he goes, and the first of it is when.
	if not self.call then
		self.call={at=c.now}
		-- Reserve the overhead trip. The normal route starts at a distant post and
		-- ends out of sight. This trip can only start at the car and end beside it.
		local beats=c.hunter.beats
		if beats:above(pos,nil,HEARD) then
			local over=beats.over
			local from,to=roof(c),roof(c,pos)
			over.length,over.seconds=(to-from).Magnitude,HEARD
			over.path={{point=from-UP*9,length=0},{point=to-UP*9,length=over.length}}
		end
	end
	self.call.pos=pos
end
-- Feet that run are not told to anybody while he is not on the floor.
local function running(self,dt)
	local c=self.ctx
	for slot,p in c.crew do
		local last=self.feet[slot]
		if not up(p) or p.hide then self.feet[slot]=nil continue end
		local at=p.root.Position
		if not last then last={at=at,gone=0} self.feet[slot]=last continue end
		local d=((at-last.at)*FLAT).Magnitude
		last.at=at
		if d>8 or dt<=0 then continue end
		if p.sprint and not p.crouch and (p.speed or 0)>16 then
			last.gone+=d
			if last.gone>=8 then last.gone=0 self:hear(at,c.rules.Noise.Sprint,"Run") end
		end
	end
end

-- Down to it ---------------------------------------------------------------------------------
local function landing(self,pos)
	local c=self.ctx
	local physics=c.hunter.physics
	local best,score
	physics:refresh()
	for _,spot in SPOTS do
		local at=physics:support(c.car.CFrame*V(spot.X,-c.car.Size.Y*.5+Rules.Height,spot.Z))
		if not at or not physics:fitted(at) then continue end
		local v=((at-pos)*FLAT).Magnitude
		for _,p in c.crew do
			if up(p) and ((p.root.Position-at)*FLAT).Magnitude<7 then v+=200 end
		end
		if not score or v<score then best,score=at,v end
	end
	return best
end
local function landed(self)
	local c=self.ctx
	local h=c.hunter
	self.phase,self.up,self.downAt,self.goAt="Floor",nil,c.now,c.now+STAND
	h:listen(STAND,self.target+UP)
	self.visit,self.took=nil,nil
	c.emit("RiderLand",h.position)
	c.trace("Rider","Down")
	c.dirty=true
end
local function drop(self)
	local c,call=self.ctx,self.call
	self.call=nil
	local at=landing(self,call.pos)
	local h=c.hunter
	if not at then h.beats.over=nil return end
	h.held=nil
	self.target=call.pos
	local over=h.beats.over
	if over and not h.director:observed(at) and not h.physics:protected(at) then
		over.point,over.goal,over.after=at,self.target,function() landed(self) end
		c.emit("RiderDrop",roof(c,call.pos))
		h.beats:travel()
		return
	end
	-- Somebody can see the landing. Show the descent instead of teleporting
	-- behind them, which is what a normal hidden approach would do.
	h.beats.over=nil
	h:arrive(at+UP*HIGH,Rules.direction(call.pos-at,V(1,0,0)),"Off the lift")
	self.phase,self.up,self.fellAt="Fall",nil,c.now
	self.from,self.to=at+UP*HIGH,at
	c.emit("RiderDrop",roof(c,call.pos))
	c.dirty=true
end
local function falling(self)
	local c=self.ctx
	local h=c.hunter
	if not h.position then self.phase="Away" release(self) return end
	local t=math.clamp((c.now-self.fellAt)/DROP,0,1)
	h.position,h.nextPose=self.from:Lerp(self.to,t*t),0
	h:publish()
	if t<1 then return end
	landed(self)
end

-- On to the lift again, by the front of it.
local function climb(self)
	local c=self.ctx
	local h=c.hunter
	h.nav:refresh()
	local at=landing(self,h.position)
	if not at then return end
	local path=h.nav:path(h.position,at,"All") or {at}
	local list,length,last={{at=h.position,far=0}},0,h.position
	for _,point in path do
		length+=(point-last).Magnitude
		table.insert(list,{at=point,far=length})
		last=point
	end
	h.motion:cancel()
	clean(h)
	h.senses:forget()
	h.task,h.waypoint=nil,nil
	self.visit,self.goAt=nil,nil
	h.script=self.seat
	h.held={mode="Roof",spec={},warm=0}
	h:transition("Retreat","Back on the lift")
	self.phase,self.climbAt,self.way,self.length="Climb",c.now,list,length
	c.emit("CrawlerHiss",h.position)
end
local function climbing(self)
	local c=self.ctx
	local h=c.hunter
	if not h.position then self.phase="Away" release(self) return end
	local t=(c.now-self.climbAt)/CLIMB
	if t>=1 then
		board(self)
		self.falls+=1
		settle(self)
		c.checkpoint:mark(c.night:keep())
		return
	end
	local list=self.way
	local along=math.clamp(t/.76,0,1)*self.length
	local at=list[#list].at
	for i=2,#list do
		if along<=list[i].far then
			local a,b=list[i-1],list[i]
			at=a.at:Lerp(b.at,(along-a.far)/math.max(.01,b.far-a.far))
			h.facing=Rules.direction(b.at-a.at,h.facing)
			break
		end
	end
	local rise=math.clamp((t-.76)/.24,0,1)
	h.position,h.nextPose=at+UP*HIGH*rise*rise,0
	if rise==0 then h:tap(22) end
	h:publish()
end

-- He has gone home, if nobody is keeping him.
local function floor(self)
	local c=self.ctx
	local h,now=c.hunter,c.now
	if not h.position then
		self.phase,self.awayAt="Away",now
		return
	end
	if h.combat.strike or h.mode=="Grip" then return end
	if lit(c) then
		if away(c,h.position)>=FAR then
			h:withdraw("Lamps",BACK)
			self:leave("Out by a door")
		else climb(self) end
		return
	end
	if self.goAt and now<self.goAt then return end
	if self.goAt then
		release(self)
		self.goAt=nil
		h.beats:summon(self.target,BACK)
		-- To the thing itself, and there he stays with a hand on it until he has had enough.
		-- If there is no way to it he goes and looks for it like for anything else.
		self.visit=h.beats:visit({to=self.target,near=TOUCH,within=GOES,listen=math.max(2,self.downAt+BACK-now),leave="Stay"})
		if self.visit then h.beats.call=nil
		elseif h.beats.call then h.beats.call.sent=false end
	end
	ears(self)
	-- It stops in his hand. That can be heard from anywhere in the bay, and it is when.
	local visit=self.visit
	if visit and not self.took and h.beats.row==visit and visit.stage=="Stand" then
		self.took=now
		local chain=self.chain
		local his=chain~=nil and ((chain.CFrame.Position-self.target)*FLAT).Magnitude<6
		if his then self.rattle=nil end
		c.emit("RiderTakes",if his then chain.CFrame.Position else self.target+UP,if his then CHAIN else "")
		c.trace("Rider","Has it")
	end
	if now<self.downAt+BACK or h:busy() or h.mode=="Chase" or h.vigil then return end
	climb(self)
end
-- Left with somebody, or for good. When he is back he is back up there.
local function gone(self)
	local c=self.ctx
	local h=c.hunter
	if h.position then
		self.phase,self.downAt="Floor",c.now-BACK
		return
	end
	if lit(c) then self:leave("Gone when the lamps came") return end
	if h.director:away() or c.now<(self.awayAt or 0)+2 or not free(self) then return end
	board(self)
	self.falls+=1
	settle(self)
end

-- The first sight of it ----------------------------------------------------------------------
local function empty(c)
	for _,p in c.crew do if up(p) and c.inCar(p) then return false end end
	return true
end
local function give(self,seconds)
	local rate=self.ctx.night.rate
	if rate.over then rate:over("Motor") end
	self.promise,self.askAt=nil,self.ctx.now+(seconds or 1)
end
-- Whoever sees the open car first, or is about to.
local function promised(self)
	local c,rate=self.ctx,self.ctx.night.rate
	if not rate.may or c.now<(self.askAt or 0) then return end
	local at=sill(c)
	if not empty(c) and self.here<INSIDE then return end
	for slot=1,4 do
		local p=c.crew[slot]
		if not up(p) or p.hide or p.room~=HOME and p.room~="" then continue end
		if not sees(c,p,at,SIGHT) then continue end
		-- While he is busy or somebody has a light on him it could only be called off again, and
		-- each time the whole bay would fall silent for whoever is standing there.
		if not free(self) then self.askAt=c.now+.2 return end
		local when=rate:may(c,p,"Motor",{seconds=SHOW,quiet=BRIEF,every=EVERY_SCENE,talk=true})
		if when then self.promise={at=when,person=p} return end
		self.askAt=c.now+.2
	end
end
-- Somebody is on the way to it, and near.
local function expected(c)
	local at=sill(c)
	for _,p in c.crew do
		if up(p) and (p.room==HOME or p.room=="" and (p.root.Position-at).Magnitude<ABOUT and p.root.Position.Y>c.car.CFrame.Position.Y-14) then return true end
	end
	return false
end
-- The motor, by itself, in front of somebody. True from when it is certain until it runs.
local function showing(self)
	local c=self.ctx
	local rate,now=c.night.rate,c.now
	if self.show then
		-- Rate only ends it. If he has been called away in the last quiet second it is off.
		if now>=self.show then return false end
		if rate.motor~=self.show then self.show=nil give(self,2) return false end
		return true
	end
	local promise=self.promise
	if not promise then promised(self) return false end
	if rate.holds and not rate:holds("Motor") then self.promise=nil return false end
	if now<promise.at-.3 then return false end
	if up(promise.person) and sees(c,promise.person,sill(c),SIGHT) and (empty(c) or self.here>=INSIDE) and free(self) then
		self.promise,self.show=nil,rate:start(c)
		c.dirty=true
	else give(self) end
	return self.show~=nil
end

local function due(self)
	local c=self.ctx
	-- As the first person arrives, get him clear of the approach during the
	-- quiet interval. Never pull him out of a chase or out of sight of a witness.
	if c.hunter.script~=self.seat and expected(c) and free(self) then board(self) end
	local now=c.now
	if showing(self) then return end
	if self.show then
		if free(self) then
			board(self)
			self.phase,self.walk="Show",true
			c.dirty=true
		elseif now>self.show+1 then self.show=nil end
		return
	end
	if self.here<LATE or not free(self) then return end
	if self.promise then give(self) end
	board(self)
	noted(self)
	settle(self,true)
end

-- The gate, and the lever -----------------------------------------------------------------------
local function available(self)
	local c=self.ctx
	if not c.night or c.night.act~=6 or self.over or not self.phase or c.allowHunter==false then return false end
	return self.phase~="Due" or free(self)
end

-- Preview the result without boarding, marking the checkpoint or calling for fingers.
function Rider:wouldBar()
	return available(self) and (self.phase=="Due" or self.phase=="Show" or self.phase=="Climb" or self.up==true)
end

function Rider:bars()
	if not available(self) then return false end
	local c=self.ctx
	if self.phase=="Due" then board(self) end
	if self.promise then give(self) end
	if self.phase=="Due" or self.phase=="Show" then settle(self) end
	noted(self)
	if not self.up and self.phase~="Climb" then return false end
	self.stuck=math.max(self.stuck,.001)
	if c.now>=(self.fingersAt or 0) then
		self.fingersAt=c.now+3.4
		c.emit("RiderFingers",sill(c))
	end
	return true
end

-- The night -----------------------------------------------------------------------------------------
local function strip(self)
	if not self.chain then return end
	self.ctx.haul:remove(CHAIN)
	self.chain:Destroy()
	self.chain,self.rattle=nil,nil
end
-- What hangs by the far wall. One pull, and it goes on by itself for a bit.
local function hang(self)
	local c=self.ctx
	local grip=self.chain
	c.haul:add(CHAIN,{part=grip,room=HOME,label="Shake it",solver="Slide",hands=1,catch=false,seconds=SHAKE,hurried=SHAKE,
		onDone=function()
			self.rattle={untilAt=c.now+RATTLES,nextAt=c.now}
			self.againAt=c.now+.7
		end})
end
local function rattling(self)
	local c=self.ctx
	if not self.chain then return end
	if self.againAt and c.now>=self.againAt then
		self.againAt=nil
		hang(self)
	end
	local row=self.rattle
	if not row then return end
	if c.now>=row.untilAt then self.rattle=nil return end
	if c.now<row.nextAt then return end
	row.nextAt+=EVERY
	local at=self.chain.CFrame.Position
	c.emit("Chain",at,CHAIN)
	c.noise(at,c.rules.Noise.Tin,"Decoy",nil,CHAIN)
end

function Rider:stage(act)
	local c=self.ctx
	strip(self)
	if self.phase then release(self) end
	local kept=c.night.kept.Rider or ""
	local function saved(name) return tonumber(string.match(kept,name.."=([%d%.]+)")) end
	self.over=saved("over")~=nil
	-- The line can go down between the motor starting and the last footprint.
	self.shown=if saved("shown") or c.night.kept.Motor=="heard" then 0 else nil
	self.falls,self.stuck=saved("falls") or 0,saved("stuck") or 0
	self.up,self.phase,self.show,self.walk,self.promise,self.call=nil,nil,nil,nil,nil,nil
	self.rattle=nil
	self.goAt,self.askAt,self.fingersAt,self.scratchAt,self.creakAt,self.againAt=nil,nil,nil,nil,nil,nil
	self.here,self.feet,self.beatAt=0,{},c.now
	self.visit,self.took=nil,nil
	if act~=6 or c.climbing or c.night.kept.Climb or self.over then return end
	local grip=Instance.new("Part")
	grip.Name,grip.Size,grip.Transparency=CHAIN,V(.4,.4,.4),1
	grip.Anchored,grip.CanCollide,grip.CanTouch,grip.CanQuery,grip.CastShadow=true,false,false,false,false
	grip.CFrame=CFrame.new(-88.9,15.2,22.9)
	self.chain=grip
	hang(self)
	grip.Parent=c.world.Handles
	self.phase="Due"
end

local steps={}
steps.Due=due
function steps.Show(self)
	if self.ctx.now>=self.show+SETTLED then
		noted(self)
		settle(self)
	end
end
function steps.Roof(self)
	local c=self.ctx
	local now,dark=c.now,not lit(c)
	if self.stuck>=(if c.grid:ward("L09") then SOON else GIVE) or self.falls>=TIMES then
		self:leave("Had enough")
		return
	end
	local call=self.call
	if call and not dark then self.call,c.hunter.beats.over=nil,nil
	elseif call and now>=call.at+HEARD then drop(self) return end
	if now>=(self.creakAt or 0) and not call then
		-- From one corner to the next, for as long as nobody gives him anything better.
		self.corner=((self.corner or 0)+1)%4
		self.creakAt=now+5+3*((self.corner*.618+now*.137)%1)
		c.emit("RiderCreak",c.car.CFrame*V(if self.corner<2 then -6 else 6,c.car.Size.Y*.5+2,if self.corner==1 or self.corner==2 then -6 else 6))
	end
end
steps.Fall,steps.Floor,steps.Climb,steps.Away=falling,floor,climbing,gone

function Rider:tick(dt)
	local c=self.ctx
	local night=c.night
	if self.phase and night.act==6 and not c.climbing and c.allowHunter~=false and type(c.hunter)=="table" then
		running(self,dt)
		rattling(self)
		-- The lever has no key while he is up there and a friend is missing, so nobody's press
		-- starts this any more. Somebody in the car with him on the roof has met the gate.
		if self.stuck==0 and self.up and self:count()>1 and c.shift and c.shift:snapshot().barred then self:bars() end
		if self.stuck>0 then self.stuck+=dt end
		if not self.shown then
			for _,p in c.crew do if up(p) and p.room==HOME then self.here+=dt break end end
		end
		if c.shift.armed and self.phase~="Climb" and self.phase~="Fall" then
			self:leave("The lift has gone")
		else
			-- After a death they come back down into it, and he is where he was.
			if self.phase=="Due" and self.shown then
				if free(self) then
					board(self)
					settle(self)
				end
			else steps[self.phase](self) end
			-- Keep the lever hint out of the puzzle.
			if self.phase and c.now>=self.beatAt then
				self.beatAt=c.now+BEAT
				night:progress()
			end
		end
	elseif self.chain then
		rattling(self)
		-- There is nobody up there to be called down any more.
		if self.over and not self.rattle and (self.chain:GetAttribute("Held") or 0)==0 then strip(self) end
	end
	local n=self:count()
	if n~=self.n then self.n=n c.dirty=true end
end

function Rider:save()
	local out={}
	if self.shown then table.insert(out,"shown=1") end
	if self.falls>0 then table.insert(out,"falls="..self.falls) end
	if self.stuck>0 then table.insert(out,("stuck=%.0f"):format(math.max(1,self.stuck))) end
	if self.over then table.insert(out,"over=1") end
	return table.concat(out," ")
end

function Rider:snapshot()
	local c=self.ctx
	if c.climbing then return nil end
	return {n=self:count(),up=self.up,show=self.show,walk=self.walk,wet=if self.up and self.phase or self.shown then true else nil}
end

return Rider
