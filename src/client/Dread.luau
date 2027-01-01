--!nonstrict
-- What the building, the creature and your own body sound like, and how
-- frightened you ought to be. Owns ctx.threat, ctx.known and ctx.fear.
--
-- ctx.threat is where it is. ctx.known is where this player last saw it or
-- could have heard it, and fades over six seconds. Everything that frightens
-- reads the second one. A heart that knows more than its owner is a radar.
--
-- Two sounds are the game and nothing here may cover them: its breath, which
-- keeps the server's time to the frame, and the band on its right wrist. They
-- have an ear and a way out of their own that no held breath and no pump shuts.
--
-- He has a voice of his own now (marsh_* in SoundReel). It is said at the same moments, for
-- the same reasons and as far as what was borrowed for him before, and that is still there
-- for as long as the recordings are not. What he does not have is a new way of telling
-- anybody anything.
--
-- All the music there is outside The Climb is asked for in here as well: the title, being
-- hunted, the yard and what comes after it. See `music`.
local SoundService=game:GetService("SoundService")
local package=script.Parent
local Bank=require(package:WaitForChild("DreadBank",10))
local Works=require(package:WaitForChild("DreadWorks",10))
local function maybe(name)
	local module=package:WaitForChild(name,10)
	return module and require(module)
end
local Reel,Songs=maybe("SoundReel"),maybe("SoundScore")
local Dread={}
Dread.__index=Dread
local V=Vector3.new
local FLAT=V(1,0,1)
local exp,max,min,clamp,abs,sin=math.exp,math.max,math.min,math.clamp,math.abs,math.sin
local GROUP,CLOSE="Blackout.S01","Blackout.Close"
local OPEN=17000
local HEAR=75
-- How long a glimpse or a footstep is good for, and how much of that before it
-- begins to go. A breath comes round inside it.
local FADE,FRESH=6,2.2
-- Either side of its out-breath that is still forgiven.
local GRACE=.2
-- How far off each of its sounds can be made out in the open. A wall leaves
-- the fraction after it, and the pumps leave the one after that.
local STEP,LUNG,BAND,BEHIND=39,24,30,17
-- Near enough for a breath to be worth hiding. The server's own figure.
local BESIDE=14
-- Behind a gate it carries on for so long, and stops for company this near.
local FRENZY,WARY=14,17
local WALL,DROWNED=.57,.55

-- How bad each mode is at arm's length.
local weight={Dormant=0,Recess=.15,Retreat=.3,Prowl=.55,Investigate=.72,Search=.8,Listen=.92,Lurk=.8,
	Siege=.78,Check=1,Chase=1,Plant=1,Lock=1,Pounce=1,Grip=1,Miss=.92,Release=.8,Stun=.7,Down=.6,
	Caged=.42,Sleep=.55,Rouse=1,Grope=.95,Shadow=.6,Loom=.9,
	ClimbDoor=.95,ClimbRoof=.7,ClimbHatch=1,ClimbSill=1,ClimbDive=.2}
local strike={Plant=true,Lock=true,Pounce=true,Grip=true}
-- Players for each file that is wanted here, by something that is in it.
Dread.Pools={marsh_see=9,air_ward=3,place_knock=2,fear_low=3,b_tone_generator=5,lift_motor=2}
local copies={marsh=9,air=3,place=2,fear=3,b=5}
-- It has better things to do with its lungs, or none of it is here.
local breathless={Dormant=true,Recess=true,Chase=true,Plant=true,Lock=true,Pounce=true,Grip=true,Release=true,
	ClimbDoor=true,ClimbRoof=true,ClimbHatch=true,ClimbSill=true,ClimbDive=true}
-- Still, and only to be found by somebody who is listening for breath.
local waiting={Listen=true,Lurk=true}
-- Heard from one end of the building to the other.
local carries={Caged=true,Rouse=true}
-- In the lift nobody is wondering whether it is there. The pulse is ClimbSound's, the
-- building has gone, and this is only how badly their hands ought to be shaking. It
-- stops short of the top, because they have to be able to see what they are doing.
local nerve={Jolt=.55,Doors=.5,Rise=.3,Roof=.42,Jam=.4,Halt=.5,Pull=.55,Fall=.55,Dawn=0}
Dread.Weight=weight
Dread.Strike=strike
Dread.Fade,Dread.Grace=FADE,GRACE

local function smooth(x,a,b)
	local t=clamp((x-a)/(b-a),0,1)
	return t*t*(3-2*t)
end
Dread.smooth=smooth

-- Where fear is heading, from what is out there.
function Dread.menace(mode,distance,blocked,visible)
	local w=weight[mode] or .55
	if w<=0 or distance>=62 then return 0 end
	local near=clamp((62-distance)/55,0,1)^1.2
	local f=near*w
	if blocked then f*=.82 end
	if visible then f+=.2*near end
	return min(f,1)
end
-- One breath: in, a short stillness, out. Which part `t` seconds falls in, how
-- far into it, and how long that part is. Nil when it is holding it: the
-- server says so with an out-breath of no length.
function Dread.breath(t,cycle,out)
	if not cycle or cycle<.8 or out and out<.1 then return nil end
	out=min(out or cycle*.45,cycle-.2)
	local rest=min(.4,(cycle-out)*.3)
	local inward=cycle-out-rest
	t%=cycle
	if t<inward then return "In",t,inward end
	if t<inward+rest then return "Still",t-inward,rest end
	return "Out",t-inward-rest,out
end
-- Would a breath let go now be lost under it?
function Dread.covers(t,cycle,out)
	if not cycle or cycle<.8 or out and out<.1 then return false end
	t%=cycle
	return t>=cycle-(out or cycle*.45)-GRACE or t<GRACE
end
-- Beats per minute, and how loud. Zero loudness means the heart is left out.
function Dread.heart(fear,held,spent)
	local rate=55+95*clamp(fear,0,1)^1.1
	local loud=smooth(fear,.32,.85)
	if held then
		rate=max(rate,66)+46*spent*spent
		loud=max(loud,.6+.4*spent)
	end
	return min(rate,150),loud
end

-- Which part of The Climb they are in, if they are in it.
local function climbing(s)
	local row=s and s.phase=="Active" and s.night and s.night.climb
	local stage=type(row)=="table" and row.on~=false and row.stage
	return if stage and stage~="" then stage else nil
end

local function node(kind,name,parent)
	local n=Instance.new(kind)
	n.Name=name
	n.Parent=parent
	return n
end
local function wire(from,to,parent)
	local w=Instance.new("Wire")
	w.Name="Feed"
	w.SourceInstance,w.TargetInstance=from,to
	w.Parent=parent
end
local function filter(name,parent,kind,frequency,q)
	local f=node("AudioFilter",name,parent)
	f.FilterType=kind
	f.Frequency,f.Q=frequency,q
	return f
end

-- A place in the world that can sound. Fader, wall, room, mouth.
local function spot(name,parent,curve,group)
	local pin=Instance.new("Part")
	pin.Name=name
	pin.Anchored=true
	pin.Size=V(.1,.1,.1)
	pin.CanCollide,pin.CanTouch,pin.CanQuery=false,false,false
	pin.CastShadow,pin.Transparency=false,1
	pin.Parent=parent
	local input=node("AudioFader","In",pin)
	local wall=filter("Wall",pin,Enum.AudioFilterType.Lowpass24dB,OPEN,.7)
	local hall=node("AudioReverb","Hall",pin)
	hall.DryLevel,hall.WetLevel,hall.DecayTime=0,-26,2.2
	local mouth=node("AudioEmitter","Mouth",pin)
	mouth.AudioInteractionGroup=group or GROUP
	mouth.DistanceAttenuationMode=Enum.DistanceAttenuationMode.Custom
	mouth:SetDistanceAttenuation(curve)
	wire(input,wall,pin)
	wire(wall,hall,pin)
	wire(hall,mouth,pin)
	return {part=pin,input=input,wall=wall,hall=hall,mouth=mouth,gain=1,base=1,at=V(),shown=V(),
		shut=0,want=0,frequency=OPEN,wet=-26}
end
local near={[0]=1,[6]=1,[15]=.82,[28]=.58,[44]=.35,[60]=.16,[HEAR]=0}
local far={[0]=1,[14]=1,[50]=.62,[100]=.3,[150]=.1,[190]=0}
-- Full strength across a room and gone in the next one.
local lung={[0]=1,[10]=1,[20]=.8,[27]=.32,[36]=0}
local cuff={[0]=1,[10]=1,[20]=.8,[30]=.55,[34]=0}

function Dread.new(ctx)
	local group=node("Folder","BlackoutDread",SoundService)
	local places=node("Folder","BlackoutDread",workspace)
	local out=node("AudioDeviceOutput","Skull",group)
	out.Player=ctx.player
	local limit=node("AudioCompressor","Limit",group)
	limit.Threshold,limit.Ratio,limit.Attack,limit.Release=-9,6,.004,.17
	-- A tooth on a microphone gets past any compressor. Nothing gets past this.
	local ceiling=node("AudioLimiter","Ceiling",group)
	ceiling.MaxLevel=-1.5
	wire(limit,ceiling,group)
	wire(ceiling,out,group)
	-- A narrow slot of hiss. What is left after a blow to the head.
	local ring=filter("Ring",group,Enum.AudioFilterType.Bandpass,3900,10)
	wire(ring,limit,group)
	-- The way out for the two sounds that are never shut, turned up once for a
	-- recording that is mostly air.
	local clear=node("AudioDeviceOutput","Close",group)
	clear.Player=ctx.player
	local guard=node("AudioLimiter","Guard",group)
	guard.MaxLevel=-1.5
	wire(guard,clear,group)
	local ear=node("Wire","Ear",group)
	ear.TargetInstance=guard
	local ray=RaycastParams.new()
	ray.IncludeInstances={ctx.world.Scenery,ctx.world.Gates}
	ray.RespectCanCollide=true
	local bite,floor=1.85,2.17
	local module=package:FindFirstChild("HuskKill")
	if module then
		local fine,kill=pcall(require,module)
		if fine and type(kill)=="table" then bite,floor=kill.BiteAt or bite,kill.FloorAt or floor end
	end
	local rack=Bank.Rack.new(group,{
		Draw=2,Spill=2,Band=3,BandTail=3,
		Wheeze1=3,Wheeze2=2,Wheeze3=4,Rattle=4,Purr=1,Growl=2,Sniff=1,SniffLong=2,
		Tick1=1,Tick2=1,Tick3=1,Crackle=2,Croak=1,Bones=2,BonesWet=1,Creak=2,Whine=1,
		ScreamPig=1,ScreamFall=1,ScreamMan=1,ScreamTear=2,Shriek=2,Moan=1,MoanGate=1,MoanLow=1,
		Nails=2,Squeak1=1,Squeak2=1,Squeak3=1,Grit=1,Pant=1,Slap=4,SlapWet=2,Drag1=1,Drag2=1,
		Lub=2,Dub=2,Rush=1,In1=1,In2=1,In3=1,Out1=1,Out2=1,Out3=1,Let=1,Gasp=1,GaspSharp=2,Struck=2,Pained=1,
		Groan1=1,Groan2=1,Groan3=1,Groan4=1,Groan5=1,Boom1=1,Boom2=1,Boom3=1,Bump1=1,Bump2=1,Far=1,
		DoorFar1=1,DoorFar2=1,DuctPull=1,DuctPop=1,DuctCrawl=1,Drip1=1,Drip2=1,Choir=1,
		Ratchet=2,Dynamo=1,Blow1=1,Blow2=1,Blow3=3,Crack=1,Hinge=1,Shut=1,Clang=2,Slam=1,Flesh1=1,Flesh2=1,Fall=1,
		PowerOut=1,MotorDown=1,Body=2,Sub=1,Tear=1,Ronk=1,Hollow=1,Eerie=1,Lift=1,Carrier=1,Static=2,
	})
	-- Partial or split packs can lack the representative take entirely.
	if Reel then
		rack:reel(Reel,Dread.Pools)
		-- One pool per long file, even when only part of the reel is present.
		for name,takes in Reel.names do
			local count=copies[name:match("^([^_]+)_")]
			if count then
				for _,clip in takes do rack:pool(clip.asset,count) end
			end
		end
	end
	for key,copies in Works.Stock do
		for _=1+(if rack.rows[key] then #rack.rows[key] else 0),copies do rack:add(key) end
	end
	local self=setmetatable({ctx=ctx,group=group,places=places,rack=rack,ray=ray,limit=limit,
		skull={input=limit,gain=1},score={input=limit,gain=1},shell={input=limit,gain=1},
		fright={input=limit,gain=1},hall={input=limit,gain=1},ring={input=ring,gain=1},
		beasts={},ghost={id=0},events={},yards={},rooms={spot("Far1",places,far),spot("Far2",places,far)},
		band=spot("Band",places,cuff,CLOSE),earWire=ear,cover=0,
		random=Random.new(),whim=Random.new(),clock=0,bite=bite,floor=floor,row={},memory={}},Dread)
	for i=1,4 do self.events[i]=spot("Event"..i,places,near) end
	for i=1,3 do self.yards[i]=spot("Yard"..i,places,far) end
	self.works=Works.new(self,{spot=spot,wire=wire,node=node,filter=filter,near=near,far=far})
	if Songs then self.songs=Songs.new(group,limit) end
	self:reset()
	ctx.fear=0
	ctx.threat,ctx.known=nil,nil
	return self
end

local function clearFocus(ctx)
	ctx.soundWarning,ctx.moment,ctx.soundLead,ctx.holdSpeech,ctx.workGain=nil,nil,nil,nil,nil
end

local function clearTrail(self)
	for _,hand in self.trail or {} do hand.model:Destroy() end
	self.trail,self.prints={},nil
end

function Dread:reset()
	self.lastBody=nil
	local clock=self.clock
	self.rack:silence()
	self.knifeGone=nil
	for _,b in self.beasts do
		b.root,b.mode,b.side,b.crying,b.fresh=nil,nil,nil,nil,nil
		b.spot.shut,b.spot.want=0,0
	end
	self.ghost.fresh=nil
	self.works:reset()
	self.feint,self.nextFeint=0,clock+self.whim:NextNumber(90,180)
	self.under,self.close=false,false
	self.fear,self.spike,self.dreadful=0,0,0
	self.still,self.muffle,self.hushed=1,0,0
	self.ctx.chill,self.ctx.frost,self.ctx.coldRun=0,nil,nil
	clearFocus(self.ctx)
	self.ctx.buildingGain,self.ctx.recordedEngine,self.ctx.plantAir,self.ctx.houseAir=nil,nil,nil,nil
	self.mask,self.exhaleAt,self.slowLung=nil,nil,nil
	clearTrail(self)
	self.nextBeat,self.pulse,self.pulseAt=clock,0,-9
	self.effort,self.nextBreath,self.inhale=0,clock,false
	self.held,self.heldAt,self.gaspAt,self.strainAt=false,-9,-9,0
	self.nextHabit=self.nextHabit or {}
	self.nextGroan,self.recent,self.walk=clock+self.whim:NextNumber(9,15),{},nil
	self.seenFor,self.sighted,self.glimpseAt,self.stungAt,self.omened=0,false,-99,-99,false
	self.biteAge,self.blackAt,self.endedAt=nil,-99,clock
	self.lift,self.wound,self.live,self.climb=nil,nil,false,nil
	self.eventSlot,self.yardSlot,self.farSlot,self.nextRay,self.rayTurn=0,0,0,0,1
	self.hunted,self.hunting=0,false
	self.brushed,self.tongue=0,0
end

-- Ask for the room to be let down for this long, from now. Anything that
-- is about to happen should ask a second or two before it does.
function Dread:hush(seconds)
	local listener=self.ctx and (self.ctx.watching or self.ctx.me)
	local room=listener and listener.room
	if self.hushRoom~=room then self.hushed=0 end
	self.hushRoom=room
	self.hushed=max(self.hushed,self.clock+(seconds or 2))
end

-- Rare. A low body, and something tearing over it. Never two together.
-- In a night there are two of these and no more, once each: the first time that it is he and he
-- is in this torch, and when it is this locker that he opens. mine says that it is one of
-- those. A figure, a screen or a pane of glass never does, and gets nothing.
function Dread:sting(kind,mine)
	local clock,rack,bus=self.clock,self.rack,self.score
	local night=self.ctx.state and self.ctx.state.night
	if night then
		if not mine or self.ctx.moment or self.climb then return false end
		if kind=="sight" then
			if self.metal or self.nightSight or not self.ctx.me.lamp or self.ctx.torch and (self.ctx.torch.glow or 1)<.05 then return false end
		elseif kind~="found" or self.strings or self.nightFound then return false end
	else
		local hard=kind=="grab" or kind=="found"
		if clock-self.stungAt<(if hard then 1.2 else 7) then return false end
	end
	if kind=="sight" then
		if self.sighted and not mine then return false end
		self.sighted=true
		if night then self.nightSight=true end
		-- Once a night, and it is really there. An omen is not, and gets nothing of the sort. After
		-- they have been sent back to the lift the first sight of it is a fright, and not news.
		if not self.metal and rack:play("fear_hit_metal",self.fright,1.5,1) then self.metal=true
		else
			rack:play("Body",bus,1.25,.86)
			rack:play("Tear",bus,.72,.74,.03,.02,.8)
			rack:play("Ronk",bus,.55,.52,.10,.05)
			if mine then self.metal=true end
		end
		self.spike=max(self.spike,.85)
	elseif kind=="omen" then
		if self.omened then return false end
		self.omened=true
		-- It is a long way off and in no hurry. Swell, do not strike.
		rack:play("Body",bus,1,.5,0,.7)
		rack:play("Ronk",bus,.42,.34,.25,1.1)
		rack:play("Choir",bus,.75,.42,.1,1.6)
		self.spike=max(self.spike,.6)
	elseif kind=="glimpse" then
		if clock-self.glimpseAt<45 then return false end
		rack:play("Body",bus,.75,.62,0,.03)
		self.spike=max(self.spike,.7)
	elseif kind=="found" then
		if night then self.nightFound=true end
		if not rack:play("fear_hit_strings",self.fright,1.7,1,0,nil,nil,nil,nil,1.7) then
			rack:play("Body",bus,1.35,1)
			rack:play("Tear",bus,.9,1.06,.02)
			rack:play("ScreamTear",bus,.85,.76,.04)
		end
		self.strings=mine or self.strings
		self.spike=1
	elseif kind=="grab" then
		rack:play("Body",bus,1.3,.78)
		rack:play("Tear",bus,.75,.62,.02,.01,.7)
		self.spike=1
	else return false end
	self.glimpseAt,self.stungAt=clock,clock
	return true
end

-- Wet movement under borrowed words. Voice asks for it. Never a breath of his own: that is
-- when they let go of theirs, and there is one going already.
function Dread:murmur(seconds)
	local b=self.nearest
	if not b then return end
	local n=max(1,math.floor(seconds/1.5))
	local bones=self:voiced()
	for i=0,min(n,2)-1 do
		if bones then self.rack:play("marsh_joint",b.spot,.4,.72+.05*i,.2+i*1.45)
		else self.rack:play("Rattle",b.spot,.34,.64+.05*i,.2+i*1.45,.15) end
	end
	if not bones then self.rack:play("Wheeze2",b.spot,.5,.5,seconds+.12,.1) end
	-- One throat. It cannot moan and talk.
	b.cryAt=max(b.cryAt,self.clock+seconds+3)
	self:hear(b,58)
end

local function pick(self,a,b,c)
	local n=self.random:NextInteger(1,if c then 3 else 2)
	return if n==1 then a elseif n==2 then b else c
end
local function between(self,a,b) return self.random:NextNumber(a,b) end
-- The building rolls its own dice. What the creature does to pass the time
-- must not be readable in when a pipe knocks.
local function drift(self,a,b) return self.whim:NextNumber(a,b) end

-- Walls between two points, up to three. Not a yes or a no.
local function walls(self,from,to)
	local n=0
	for _=1,3 do
		local d=to-from
		local m=d.Magnitude
		if m<1.2 then break end
		local hit=workspace:Raycast(from,d.Unit*(m-.5),self.ray)
		if not hit then break end
		n+=1
		from=hit.Position+d.Unit*.9
		if (to-from):Dot(d)<=0 then break end
	end
	return n
end
Dread.walls=walls
local shutter={[0]=0,.55,.8,1}

-- Highs go first, and what is left arrives by way of the corridor.
local function settle(self,s,dt,distance)
	s.shut+=(s.want-s.shut)*(1-exp(-dt*7))
	if abs(s.want-s.shut)<.004 then s.shut=s.want end
	local shut=s.shut
	local cut=OPEN*(230/OPEN)^(shut^.62)
	if s.close then cut=min(cut,2600) end
	if abs(cut-s.frequency)>s.frequency*.015 or cut==OPEN and s.frequency~=OPEN then
		s.frequency=cut
		s.wall.Frequency=cut
	end
	local wet=-25+17*clamp(max(shut,(distance-12)/60),0,1)
	if abs(wet-s.wet)>.5 then
		s.wet=wet
		s.hall.WetLevel=wet
	end
	if (s.at-s.shown).Magnitude>.03 then
		s.shown=s.at
		s.part.Position=s.at
	end
end

Dread.settle=settle
function Dread:obstruction(from,to)
	return shutter[walls(self,from,to)]
end
local function position(self,s,pos)
	s.at=pos
	local eye=workspace.CurrentCamera and workspace.CurrentCamera.CFrame.Position
	if eye then
		s.want=shutter[walls(self,eye,pos)]
		s.shut=s.want
		settle(self,s,0,(pos-eye).Magnitude)
	end
	return s
end

-- A spot at a point in the world, from a small pool. yard is one that carries
-- through the building.
function Dread:place(pos,yard)
	local s
	if yard then
		self.yardSlot=self.yardSlot%#self.yards+1
		s=self.yards[self.yardSlot]
	else
		self.eventSlot=self.eventSlot%#self.events+1
		s=self.events[self.eventSlot]
	end
	return position(self,s,pos)
end
local function event(self,pos) return self:place(pos) end

-- One recording from the bank for anybody else's hands. pos nil is so close
-- that it has no direction. Something that goes on is rack:bed on self.shell.
-- What is asked for by the name of something that was borrowed for his mouth comes out of
-- his own, if there is that: whoever asks does not have to know. Recording, and what to
-- make of the amount and the pitch that were right for the other one.
local his={Draw={"marsh_in",.95,1.1},Wheeze1={"marsh_in",1.1,1.2},Spill={"marsh_out",1.2,1.1},Wheeze3={"marsh_out",1.1,1.5},
	MoanLow={"marsh_growl",1.1,1.35},Purr={"marsh_growl",1.1,1.7}}
Dread.His=his
-- Whether he has a voice yet. The mixer has a lion for him for as long as he has not.
function Dread:voiced() return self.rack:has("marsh_growl") end
function Dread:foley(key,pos,amount,pitch,delay)
	local bus=self.shell
	if pos then
		-- Layers at one point share an emitter. Otherwise the Hall slam
		-- can wrap the pool and move the fan crash before either plays.
		local last=self.events[self.eventSlot]
		if last and last.foleyAt==self.clock and last.at==pos then
			bus=last
		else
			bus=event(self,pos)
			bus.foleyAt=self.clock
		end
	end
	local new=his[key]
	if new and self.rack:has(new[1]) then return self.rack:play(new[1],bus,(amount or 1)*new[2],(pitch or 1)*new[3],delay,.03) end
	return self.rack:play(key,bus,amount or 1,pitch or 1,delay)
end

local function headOf(ctx,id,root)
	local at=ctx.hunterHeads and ctx.hunterHeads[id]
	local origin=root.Position
	if at then
		local kind=typeof(at)
		local point=if kind=="CFrame" then at.Position elseif kind=="Vector3" then at else nil
		if kind=="Instance" then
			if at:IsA("Attachment") then point=at.WorldPosition elseif at:IsA("BasePart") then point=at.Position end
		end
		-- The drawn body can be a visit behind the root.
		if point and (point-origin).Magnitude<14 then return point end
	end
	return origin+Vector3.yAxis*1.2
end

-- What this player knows ---------------------------------------------------------
local function learn(self,b,seen)
	b.fresh,b.learned,b.last,b.seen,b.wall=self.clock,b.at,b.mode,seen==true,(b.hits or 1)>0
end
-- Could the person at this keyboard have made it out from there?
function Dread:audible(distance,blocked,range)
	return distance<=range*(if blocked then WALL else 1)*(1-(1-DROWNED)*self.cover)
end
-- It made a sound that carries this far in the open.
function Dread:hear(b,range)
	if not b.root or not self:audible(b.distance or math.huge,(b.hits or 1)>0,range) then return false end
	learn(self,b)
	return true
end
-- The same for a sound that did not come out of the body in the world: it has
-- gone up into the ceiling and there is no root to follow.
function Dread:heardAt(pos,range)
	local camera=workspace.CurrentCamera
	if not camera then return end
	local d=(pos-camera.CFrame.Position).Magnitude
	if not self:audible(d,false,range) then return end
	local b=self.ghost
	b.fresh,b.learned,b.last,b.seen,b.wall=self.clock,pos,"Investigate",false,true
end
-- What is left of it, 1 to 0.
local function grasp(self,b) return if b.fresh then clamp((FADE-(self.clock-b.fresh))/(FADE-FRESH),0,1) else 0 end

local function recall(self,eye,best)
	local pick,most
	local function weigh(b)
		local s=grasp(self,b)
		if s<=0 then b.fresh=nil return end
		local rank=s-(b.learned-eye).Magnitude/200
		if not most or rank>most then pick,most=b,rank end
	end
	for _,b in self.beasts do weigh(b) end
	weigh(self.ghost)
	if not pick then return nil end
	local row=self.memory
	row.position,row.strength,row.age=pick.learned,grasp(self,pick),self.clock-pick.fresh
	row.at=self.ctx.now()-row.age
	row.distance=(pick.learned-eye).Magnitude
	row.mode,row.seen,row.blocked=pick.last,pick.seen,pick.wall
	row.visible=pick==best and pick.seen and row.age<.3
	row.id,row.mine=pick.id,pick.mine==true
	return row
end

-- Its throat --------------------------------------------------------------------------
-- Every noise it makes on purpose goes through here, so that what the player
-- is told and what the player is frightened of cannot come apart.
local function say(self,b,range,key,amount,pitch,delay,attack,glide)
	if range>0 then self:hear(b,range) end
	return self.rack:play(key,b.spot,amount,pitch,delay,attack,glide)
end

-- With his own voice. Nothing, if there is not one yet, and then it is said the old way.
-- long is how much of it, and then it is any part of it.
local function own(self,b,range,name,amount,pitch,delay,attack,long)
	if not self.rack:has(name) then return nil end
	if range>0 then self:hear(b,range) end
	return self.rack:play(name,b.spot,amount,pitch or 1,delay,attack,nil,if long then "any" else nil,nil,long)
end
-- And not again before he has finished, and a little after that.
local function rested(self,b,voice,a,c)
	local clip=voice.clip
	local whole=(clip.stop-clip.start)/voice.pitch
	b.cryAt=max(b.cryAt,self.clock+(if voice.long then min(voice.long,whole) else whole)+between(self,a,c))
end

local function ticking(self,b,amount)
	if own(self,b,0,"marsh_joint",amount,between(self,.75,.95)) then
		-- Sometimes the second bone follows the first.
		if self.random:NextInteger(1,3)==1 then own(self,b,0,"marsh_joint",amount*.8,between(self,.68,.8),between(self,.11,.2)) end
		return
	end
	local n=self.random:NextInteger(1,5)
	if n<=3 then
		say(self,b,0,"Tick"..n,amount,between(self,.5,.68))
		-- Sometimes the second bone follows the first.
		if n==2 then say(self,b,0,"Tick3",amount*.8,between(self,.46,.58),between(self,.11,.2)) end
	elseif n==4 then say(self,b,0,"Crackle",amount*.75,between(self,.5,.66))
	else say(self,b,0,"Croak",amount*.55,between(self,.5,.66)) end
end

-- One recording stretched to fill one part of a breath exactly, begun as far
-- in as that part already is.
local function drawn(self,b,key,amount,length,at,attack)
	if at>length-.05 then return end
	local clip=Bank.clips[key]
	local pitch=(clip.stop-clip.start)/length
	self.rack:play(key,b.lungs,amount,pitch,0,if at>.07 then .1 else attack,nil,at*pitch)
end
-- The same with a breath of his own. Which one it is going to be is not known until it has
-- been taken, so how fast it has to go is worked out then. One that would have to be drawn
-- out until it was somebody else's is over a little before the time is: what is heard is
-- never more than there is.
local SLOWEST=.7
local function breathes(self,b,name,amount,length,at,attack)
	if at>length-.05 or not self.rack:has(name) then return false end
	local voice=self.rack:play(name,b.lungs,amount,1,0,if at>.07 then .1 else attack)
	if not voice then return false end
	voice.pitch=max(SLOWEST,(voice.clip.stop-voice.clip.start)/length)
	voice.offset=at*voice.pitch
	return true
end

-- The server's clock, or our own for a creature that has never been given one.
local function pulse(self,b)
	local root=b.root
	local began,cycle,out=root:GetAttribute("Breath"),root:GetAttribute("Cycle"),root:GetAttribute("Out")
	if b.duct and not (began and cycle and out) then return nil end
	if cycle then b.timed=true end
	if b.timed then
		if not began or not cycle then return nil end
		-- Either the server's own clock or seconds of this attempt.
		return (if began>1e6 then workspace:GetServerTimeNow() else self.ctx.now())-began,cycle,out
	end
	if b.mode=="Sleep" then return self.clock,4.4,2.4 end
	return self.clock,3.6,1.6
end

-- Breathing, in step. Returns the part that has just begun, if one has.
local function lungs(self,b)
	local clock=self.clock
	local t,cycle,out
	if not breathless[b.mode] then t,cycle,out=pulse(self,b) end
	local side,at,length
	if t then side,at,length=Dread.breath(t,cycle,out) end
	b.phase,b.cycle,b.out=if side then t else nil,cycle,out
	if not side then
		if b.side then
			b.side=nil
			self.rack:hush(b.lungs,.14)
		end
		return nil
	end
	local due=clock-at
	local jumped=b.side==side and abs(due-b.sideAt)>.12
	if b.side==side and not jumped then return nil end
	if jumped or b.sideEnd and clock<b.sideEnd-.12 then self.rack:hush(b.lungs,.1) end
	b.side,b.sideAt,b.sideEnd=side,due,due+length
	local asleep=b.mode=="Sleep"
	if side=="In" then
		-- Thin, and going up.
		if not breathes(self,b,if asleep then "marsh_sleep_in" else "marsh_in",.95,length,at,.15) then
			drawn(self,b,"Draw",1.05,length,at,.22)
			drawn(self,b,"Wheeze1",.34,length,at,.3)
		end
		-- Something in it shuts, asleep, and then it begins again.
		if asleep and at<.12 then own(self,b,0,"marsh_click",.4,.9) end
	elseif side=="Out" then
		if not breathes(self,b,if asleep then "marsh_sleep_out" else "marsh_out",1.45,length,at,.03) then
			drawn(self,b,"Spill",1.25,length,at,.03)
			drawn(self,b,"Wheeze3",.8,length,at,.05)
			drawn(self,b,"Rattle",.5,length,at,.08)
		end
	end
	if side~="Still" then self:hear(b,LUNG) end
	if side~="Out" and b.crying then
		self.rack:hush(b.spot,.25)
		b.crying=nil
	end
	return if at<.12 then side else nil
end

local function enter(self,b,old,new,mine,aware)
	local clock,rack=self.clock,self.rack
	b.since,b.count=clock,0
	b.tickAt,b.cryAt=clock+1.2,clock+2
	-- Coming through a wall on the stuck floor. ClimbSound has the wall and the scream.
	if self.climb and new=="Lock" then rack:hush(b.spot,.05) return end
	local wide=carries[new]==true
	if wide~=(b.wide==true) then
		b.wide=wide
		b.spot.mouth:SetDistanceAttenuation(if wide then far else near)
	end
	if waiting[new] then
		-- It stops because it heard something. Whoever was following it hears
		-- the stop. Whoever was not is not told that anything has changed.
		rack:hush(b.spot,.12)
		b.aware=aware
		if aware then b.last=new end
		b.tickAt=clock+between(self,1.1,2.2)
	elseif new=="Search" then
		b.cryAt=clock+.1
		b.tickAt=clock+between(self,1.6,2.6)
	elseif new=="Siege" then
		b.cryAt=clock+between(self,.7,1.6)
		b.tickAt=clock+between(self,3,5)
	elseif new=="Check" then
		rack:hush(b.spot,.1)
		local listener=self.ctx.watching or self.ctx.me
		if listener.hide and b.distance<10 and self.ctx.state.night and rack:has("b_palm_locker") then
			rack:play("b_palm_locker",b.spot,1.25,between(self,.93,1.03),.35,.05)
		else
			say(self,b,44,"Nails",.95,.5,.45,.05,.8)
			say(self,b,0,"Squeak2",.45,.5,1.1)
		end
		if not own(self,b,0,"marsh_sniff_long",1.05,.9,2.5,.05) then say(self,b,0,"SniffLong",1,.6,2.5,.1) end
		b.tickAt=clock+between(self,4.2,5)
		b.cryAt=clock+6
	elseif new=="Chase" then
		if not strike[old or ""] and old~="Miss" and old~="Chase" then
			rack:hush(b.spot,.05)
			local seen=own(self,b,HEAR,"marsh_see",1.6,.96,0,.01)
			if seen then rested(self,b,seen,.4,1.2) return end
			say(self,b,HEAR,"Wheeze3",1.5,.94)
			say(self,b,0,"Shriek",1,.5,.32,.02,.7)
			say(self,b,0,"Growl",1.1,.6,.34)
		end
		b.cryAt=clock+between(self,1.2,2)
	elseif new=="Plant" then
		-- Tendon, winding. It is still rising when the voice arrives.
		rack:hush(b.spot,.05)
		say(self,b,HEAR,"Creak",1.25,.6,0,.04,2.1)
		say(self,b,0,"Bones",.8,.62,.03)
	elseif new=="Lock" then
		if old~="Plant" then say(self,b,0,"Creak",1,.8,0,.04,1.7) end
		-- As loud as the four of them were together.
		if not own(self,b,HEAR*1.6,"marsh_attack",2.7,.92,.03,.01) then
			say(self,b,HEAR*1.6,"ScreamPig",1.7,.79,.03,.01,.86)
			say(self,b,0,"ScreamFall",1.45,.58,.03,.02)
			say(self,b,0,"ScreamTear",1.3,.5,.04)
			say(self,b,0,"ScreamMan",1,.66,.06,.01,.8)
		end
		if mine then
			-- Too close to come from anywhere.
			rack:play("Body",self.score,.8,1.05,.03)
			rack:play("Whine",self.skull,.4,1.5,.05,.05,.6)
			self.spike=1
		end
	elseif new=="Grip" then
		self:hear(b,HEAR)
		rack:cut("ScreamPig",.18) rack:cut("ScreamFall",.2) rack:cut("ScreamMan",.15) rack:cut("ScreamTear",.15)
		rack:cut("marsh_attack",.18) rack:cut("marsh_see",.12)
	elseif new=="Miss" then
		if not own(self,b,60,"marsh_growl",1.4,1,.05,.03) then
			say(self,b,60,"Growl",1.2,.84,.05)
			say(self,b,0,"Purr",1,.8,.6)
		end
	elseif new=="Stun" or new=="Release" then
		rack:hush(b.spot,.05)
		if self.climb and self:voiced() then
			-- The lift has pulled the gate off him, and he is a floor under them before he is done.
			-- What there is after that is nothing. When it is the stuck floor's gate that has shut on
			-- him, ClimbSound has it.
			if old=="ClimbDoor" and clock>=self.tongue then
				self:hear(b,60)
				rack:play("marsh_fury",b.spot,1.4,1.08,0,.01,nil,nil,nil,1.2)
			end
			return
		end
		if not own(self,b,60,"marsh_fury",1.4,1.08,0,.01) then
			say(self,b,60,"Shriek",1.35,.64,0,.01,.72)
			say(self,b,0,"Wheeze3",.9,.7,.9)
		end
	elseif new=="Retreat" then
		if not own(self,b,36,"marsh_growl",.8,.9,0,.1) then say(self,b,36,"Purr",.8,.62) end
	elseif new=="Caged" then
		-- The gate comes down and it finds out what a gate is.
		b.cryAt=clock+between(self,1.6,2.6)
		local shut=own(self,b,190,"marsh_fury",1.9,.95,.35,.01)
		if shut then rested(self,b,shut,.7,1.4) return end
		say(self,b,190,"Shriek",1.4,.56,.35,.02,.75)
		say(self,b,0,"Growl",1.3,.6,.4)
	elseif new=="Grope" then
		if not own(self,b,30,"marsh_palm",.9,.75) then say(self,b,30,"Slap",.7,.5) end
		b.cryAt,b.tickAt=clock+between(self,.8,1.6),clock+between(self,.5,.9)
	elseif new=="Rouse" then
		b.cryAt=clock+between(self,1.4,2)
		if own(self,b,120,"marsh_joints",1.3,1,0,.01,1.6) then
			local voice=own(self,b,0,"marsh_growl",1.4,1,.35,.08)
			if voice then rested(self,b,voice,.2,.6) end
			return
		end
		say(self,b,120,"BonesWet",1.2,.5)
		say(self,b,0,"Growl",1.25,.5,.35,.08,1.3)
	elseif new=="Loom" then
		if not own(self,b,30,"marsh_growl",.8,.85,.4,.1) then say(self,b,30,"Purr",.8,.5,.4,.1) end
		b.tickAt=clock+between(self,2,3.4)
	elseif new=="Recess" or new=="Sleep" or new=="Shadow" then rack:hush(b.spot,.8)
	elseif new=="ClimbDoor" or new=="ClimbHatch" or new=="ClimbSill" then
		b.cryAt,b.tickAt=clock+between(self,.5,1),clock+between(self,.2,.6)
	elseif new=="ClimbRoof" then
		rack:hush(b.spot,.25)
		b.cryAt=clock+between(self,1.6,2.6)
	elseif new=="ClimbDive" then rack:hush(b.spot,.05) end
end

-- edge is the part of a breath that has just begun. It sniffs going in and
-- moans coming out, so whatever it says still tells the time.
-- What he is saying somewhere else in the lift, and for how long. He has one throat, and
-- these are ClimbSound's: whatever he was at in here stops for it.
local aloud={ClimbArm=.9,ClimbPinch=2.3,ClimbLure=2.2,ClimbBurst=3.4,ClimbShut=1.8,ClimbDive=7,ClimbBreakHatch=1.6,ClimbMendHatch=2.1,ClimbClamber2=2,ClimbClamber3=1.8,
	ClimbStageJolt=1.4}
local function elsewhere(self,kind,detail)
	if self.biteAge or not self:voiced() then return end
	local what=tostring(detail):match("^%S*"):gsub("^Climb","")
	local seconds=aloud[kind] or aloud[kind..what]
	if not seconds then return end
	-- The first time it is a good deal longer.
	local climb=self.ctx.climb
	if what=="Jolt" and (climb and climb.tries or 0)==0 then seconds=3.3 end
	self.tongue=max(self.tongue,self.clock+seconds)
	for _,name in {"marsh_growl","marsh_attack","marsh_fury"} do self.rack:cut(name,.1) end
end
local function throat(self,b,edge)
	local mode,clock,rack=b.mode,self.clock,self.rack
	local s=b.spot
	if clock<self.tongue then b.cryAt=max(b.cryAt,self.tongue) end
	if mode=="Investigate" then
		if edge=="In" and clock>=b.cryAt then
			b.cryAt=clock+between(self,2.4,4)
			-- All three of the short ones are over before the breath is.
			if not own(self,b,30,"marsh_sniff",.8,1) then say(self,b,30,"Sniff",.7,.7) end
		end
	elseif mode=="Search" then
		if edge=="In" and clock>=b.cryAt then
			b.cryAt=clock+between(self,2.1,3.4)
			if not own(self,b,34,pick(self,"marsh_sniff","marsh_sniff_long"),1.05,between(self,.94,1.04)) then
				say(self,b,34,pick(self,"Sniff","SniffLong"),.95,between(self,.56,.68))
			end
		elseif edge=="Out" then
			b.count+=1
			if b.count%3==0 then
				-- It is let go of with the breath that it is in.
				if own(self,b,34,"marsh_growl",.9,.95,0,.1) then b.crying=true else say(self,b,34,"Purr",.85,.7,0,.1) end
			end
		end
		if clock>=b.tickAt then
			b.tickAt=clock+between(self,.9,2.3)
			ticking(self,b,.8)
		end
	elseif waiting[mode] then
		-- A neck, turning. Only for somebody who already knows where to look.
		if clock>=b.tickAt then
			b.tickAt=clock+(if mode=="Lurk" then between(self,2.6,5) else between(self,1.2,3.2))
			if b.aware and grasp(self,b)>0 or b.plain and b.seen then ticking(self,b,.9) end
		end
	elseif mode=="Siege" then
		if edge=="Out" and clock>=b.cryAt then
			b.cryAt=clock+between(self,5.5,9)
			-- It asks, and every third time or so it has a go at how they talk. There is a tune to
			-- it and there are no words, so there is nothing to be read under it.
			if own(self,b,52,if self.random:NextInteger(1,3)==1 then "marsh_words" else "marsh_growl",1.15,1,0,.08,1.6) then
				b.crying=true
				return
			end
			local key=pick(self,"Moan","MoanLow","MoanGate")
			if key==b.last then key=if key=="Moan" then "MoanLow" else "Moan" end
			b.last=key
			say(self,b,52,key,1.05,if key=="MoanGate" then .62 else between(self,.58,.7),0,.12,.82)
			b.crying=true
		end
		if clock>=b.tickAt then
			b.tickAt=clock+between(self,4,8)
			say(self,b,44,pick(self,"Squeak1","Squeak2","Squeak3"),.42,between(self,.42,.6))
		end
	elseif mode=="Check" then
		if clock>=b.tickAt then
			b.tickAt=clock+between(self,1.4,2.6)
			ticking(self,b,.9)
		end
		if clock>=b.cryAt then
			b.cryAt=clock+between(self,3,4.5)
			say(self,b,40,"Nails",.7,between(self,.44,.56),0,.05,.85)
		end
	elseif mode=="Chase" then
		self:hear(b,60)
		rack:bed("Pant",s,1.15,.68,7,between(self,0,5))
		if clock>=b.cryAt then
			b.cryAt=clock+between(self,1.5,2.8)
			local voice=own(self,b,60,"marsh_growl",1.2,between(self,.95,1.1),0,.04)
			if voice then rested(self,b,voice,.5,1.4) else say(self,b,60,pick(self,"Growl","Purr"),1.05,between(self,.68,.86)) end
		end
	elseif mode=="Caged" then
		-- It stops when somebody comes to look.
		if b.duct then return end
		if clock>=b.cryAt then
			local mad=clock-b.since<FRENZY
			b.cryAt=clock+(if mad then between(self,1.5,2.8) else between(self,5,9))
			local voice=b.distance>WARY and own(self,b,190,if mad then pick(self,"marsh_fury","marsh_growl","marsh_attack") else "marsh_growl",if mad then 1.6 else 1,
				between(self,.92,1.04),0,.02)
			if voice then rested(self,b,voice,if mad then .3 else 4,if mad then 1.4 else 7)
			elseif b.distance>WARY then
				local key=pick(self,"Growl","Shriek","ScreamTear")
				say(self,b,190,key,if mad then 1.25 else .8,if key=="Growl" then between(self,.5,.64) else between(self,.42,.54),0,.03,.8)
			end
		end
	elseif mode=="Grope" then
		-- It has the wheel in its ears. This is all it has left.
		if clock>=b.tickAt then
			b.tickAt=clock+between(self,.7,1.3)
			if not own(self,b,30,"marsh_palm",.85,between(self,.68,.82)) then say(self,b,30,"Slap",.62,between(self,.42,.56)) end
		end
		if clock>=b.cryAt then
			b.cryAt=clock+between(self,1.8,3.2)
			say(self,b,34,"Nails",.85,between(self,.4,.6),0,.08,.8)
		end
	elseif mode=="Rouse" then
		if clock>=b.cryAt then
			b.cryAt=clock+between(self,1.3,2.1)
			local voice=own(self,b,90,"marsh_growl",1.2,between(self,.92,1.05),0,.05)
			if voice then rested(self,b,voice,.2,.7) else say(self,b,90,"Purr",1.1,between(self,.62,.78),0,.05,1.15) end
		end
	elseif mode=="Loom" then
		if edge=="Out" then
			b.count+=1
			if b.count%3==1 and not own(self,b,30,"marsh_growl",.65,.85,0,.15,1.6) then say(self,b,30,"Purr",.6,.5,0,.15) end
		end
		if clock>=b.tickAt then
			b.tickAt=clock+between(self,2.4,4.4)
			ticking(self,b,.7)
		end
	elseif mode=="ClimbDoor" then
		-- Both arms and its face, in a gap. It is not listening for anything.
		if clock>=b.cryAt then
			b.cryAt=clock+between(self,1.5,2.7)
			local voice=own(self,b,60,pick(self,"marsh_growl","marsh_growl","marsh_attack"),1.1,between(self,.92,1.05),0,.03)
			if voice then rested(self,b,voice,.5,1.6) else say(self,b,60,pick(self,"Growl","Purr","ScreamTear"),1,between(self,.56,.74),0,.04,.85) end
		end
		if clock>=b.tickAt then
			b.tickAt=clock+between(self,.7,1.4)
			say(self,b,0,"Nails",.75,between(self,.46,.66),0,.05,.8)
		end
	elseif mode=="ClimbRoof" then
		-- Through a sheet of steel, and only now and then. Its feet say the rest.
		if clock>=b.cryAt then
			b.cryAt=clock+between(self,2.6,4.6)
			local voice=own(self,b,60,"marsh_growl",.8,between(self,.85,.95),0,.08)
			if voice then rested(self,b,voice,2,3.6) else say(self,b,60,pick(self,"Purr","Rattle"),.75,between(self,.5,.62),0,.08) end
		end
	elseif mode=="ClimbHatch" then
		if clock>=b.cryAt then
			b.cryAt=clock+between(self,1,1.9)
			local voice=own(self,b,60,pick(self,"marsh_growl","marsh_attack"),1.3,between(self,.92,1.05),0,.03)
			if voice then rested(self,b,voice,.3,1) else say(self,b,60,pick(self,"Growl","Shriek","Purr"),1.15,between(self,.54,.7),0,.03,.8) end
		end
	elseif mode=="ClimbSill" then
		if clock>=b.cryAt then
			b.cryAt=clock+between(self,1.1,1.9)
			local voice=own(self,b,60,"marsh_growl",1.25,between(self,.92,1.05),0,.04)
			if voice then rested(self,b,voice,.3,1) else say(self,b,60,pick(self,"Growl","Purr","Wheeze3"),1.1,between(self,.56,.7),0,.04) end
		end
		if clock>=b.tickAt then
			b.tickAt=clock+between(self,.5,1)
			local key=pick(self,"Slap","Nails")
			if key=="Nails" or not own(self,b,0,"marsh_palm",.9,between(self,.7,.84)) then say(self,b,0,key,.7,between(self,.44,.56)) end
		end
	elseif mode=="Sleep" then
		local turn=b.root:GetAttribute("Turn")
		if turn~=b.turn then
			b.turn=turn
			if turn=="Clasp" then
				-- A hand, shutting.
				say(self,b,24,"Slap",.5,.42)
				say(self,b,0,"Bones",.6,.62,.05)
			elseif turn=="Roll" then
				say(self,b,24,"Drag1",.7,.74,0,.1)
				if own(self,b,0,"marsh_joints",.6,.9,.35,.02,1.1) then own(self,b,0,"marsh_growl",.55,.8,1.1,.2)
				else
					say(self,b,0,"Bones",.6,.5,.35)
					say(self,b,0,"Purr",.55,.44,.8,.15)
				end
			end
		elseif edge=="Out" then
			b.count+=1
			-- His own breath has enough in it.
			if b.count%4==0 and not rack:has("marsh_sleep_out") then say(self,b,24,"MoanLow",.32,.42,.1,.3) end
		end
	end
end

local function lose(self,b)
	if not b.root then return end
	b.root,b.mode,b.side,b.crying,b.phase=nil,nil,nil,nil,nil
	self.rack:hush(b.spot,.35)
	self.rack:hush(b.lungs,.35)
end

local function powered(self,at)
	local ctx=self.ctx
	local grid=ctx.state.grid
	if not grid then return false end
	if (grid.respiteUntil or 0)>ctx.now() then return true end
	local rooms=ctx.world:FindFirstChild("Rooms")
	for _,area in if rooms then rooms:GetChildren() else {} do
		local d,h=at-area.Position,area.Size*.5
		if abs(d.X)<=h.X and abs(d.Z)<=h.Z and abs(d.Y)<=h.Y+3 then
			return (grid.machines and grid.machines[area.Name] or grid.wards and grid.wards[area.Name])==true
		end
	end
	return false
end

-- Follow both roots. Returns the nearest one that matters.
local function track(self,dt,eye,look)
	local ctx,clock=self.ctx,self.clock
	local best,range
	for id=1,2 do
		local model=ctx.world:FindFirstChild(if id==1 then "Crawler" else "Crawler2")
		local root=model and model:FindFirstChild("Root")
		local b=self.beasts[id]
		if not root then
			if b then lose(self,b) end
			continue
		end
		if not b then
			b={id=id,spot=spot("Throat"..id,self.places,near),lungs=spot("Lungs"..id,self.places,lung,CLOSE),
				tickAt=clock,cryAt=clock,since=clock,count=0,steps=0}
			-- Air recorded close is still quiet. The rack only goes to ten.
			b.lungs.input.Volume=1.6
			self.beasts[id]=b
		end
		local head=headOf(ctx,id,root)
		if b.root~=root then
			b.root,b.mode,b.at,b.hits,b.timed=root,nil,head,nil,nil
			b.spot.shut,b.lungs.shut=1,1
		end
		b.at+=(head-b.at)*(if (head-b.at).Magnitude>9 then 1 else 1-exp(-dt*17))
		b.distance=(b.at-eye).Magnitude
		local mode=root:GetAttribute("Mode") or "Prowl"
		if mode~=b.mode then
			local old,aware=b.mode,grasp(self,b)>0
			b.mode=mode
			enter(self,b,old,mode,root:GetAttribute("Victim")==ctx.me.slot,aware)
		end
		b.mine=strike[mode]==true and root:GetAttribute("Victim")==ctx.me.slot
		local rank=b.distance-(if b.mine then 100 else 0)
		if mode~="Dormant" and (not best or rank<range) then best,range=b,rank end
	end
	if clock>=self.nextRay then
		self.nextRay=clock+.14
		self.rayTurn=3-self.rayTurn
		local b=self.beasts[self.rayTurn]
		if not b or not b.root then b=self.beasts[3-self.rayTurn] end
		if b and b.root then
			b.hits=walls(self,eye,b.at)
			b.lit=b.hits==0 and powered(self,b.at)
		end
	end
	self.under,self.close=false,false
	-- A torch that has run down is a torch in the hand and no more.
	local me=ctx.watching or ctx.me
	local torch=not ctx.watching and ctx.torch
	local beam=me.lamp and not (torch and torch.glow and torch.glow<.05)
	for _,b in self.beasts do
		if not b.root then continue end
		local s,l=b.spot,b.lungs
		local d=b.at-eye
		local dot=if b.distance>.5 then d.Unit:Dot(look) else 1
		-- In view is not seen. Something has to be shining on it.
		b.dot=dot
		b.plain=b.hits==0 and dot>.62 and b.distance<70 and b.mode~="Dormant"
			and (b.distance<13 or b.lit==true or beam and dot>.89 and b.distance<56)
		-- He himself, and in the light that is in this hand.
		b.caught=beam==true and not ctx.watching and b.hits==0 and dot>.93 and b.distance<=60 and b.mode~="Dormant"
		if b.plain then learn(self,b,true) end
		s.want=shutter[b.hits or 1]
		-- A gate with its arms in it is not a wall, and neither is that roof.
		if self.climb then s.want=min(s.want,.3) end
		-- Through walls you know the side of the building, not the tile.
		local stray=s.shut*min(6,b.distance*.13)
		s.at=b.at+V(sin(clock*.31+b.id)*stray,0,sin(clock*.23+b.id*2)*stray)
		s.close=me.hide~=nil and b.distance<14
		-- Holding your breath deafens the building. It does not deafen this.
		s.base=1+(if b.distance<13 then 1.5*self.muffle*(1-b.distance/16) else 0)
		settle(self,s,dt,b.distance)
		-- A wall takes the edge off its breath and leaves the time of it.
		l.want,l.at=s.want*.52,s.at
		l.base=1+.45*self.muffle
		-- A continuous duct runs from the cage to the serving hatch.
		-- Move his actual lung emitter, never start a second breath clock.
		local night=ctx.state.night
		b.duct=b.id==1 and b.mode=="Caged" and me.room=="L04" and night and night.act==4 and night.facts and night.facts.vane
		if b.duct then
			l.at,l.want=V(-17,5.4,52.24),.38
			l.base=.65
		end
		l.distance=if b.duct then (eye-l.at).Magnitude else b.distance
		settle(self,l,dt,l.distance)
		throat(self,b,lungs(self,b))
		if b.phase and b.distance<=BESIDE and self:audible(b.distance,(b.hits or 1)>0,LUNG) then
			self.close=true
			self.under=self.under or Dread.covers(b.phase,b.cycle,b.out)
		end
	end
	self.nearest=best
	if not best then return nil end
	local row=self.row
	row.distance,row.mode,row.position,row.blocked=best.distance,best.mode,best.at,(best.hits or 1)>0
	row.visible=not row.blocked and best.dot>.62 and best.distance<70
	row.dot,row.id,row.mine=best.dot,best.id,best.mine
	return row
end

-- How far down the rooms have been let, and how fast to go there. Listening
-- has one depth and one speed, whether or not there is anything to listen for.
local HUSH,HUSHED=.05,2.4
local function silence(self,known,threat,dt)
	local want,rate=1,.32
	if known then
		local mode,d=known.mode,known.distance
		if strike[mode] then want,rate=0,14
		elseif mode=="Listen" then want,rate=if d<52 then HUSH else .6,HUSHED
		elseif mode=="Lurk" or mode=="Loom" then want,rate=if d<46 then .1 else .7,1.8
		elseif mode=="Check" or mode=="Rouse" then want,rate=.06,3
		elseif mode=="Sleep" then want=if d<44 then .12 else .7
		elseif mode=="Siege" or mode=="Grope" then want=if d<50 then .3 else .8
		elseif mode=="Chase" then want,rate=.5,3
		elseif mode=="Caged" then want=.7
		elseif mode~="Recess" and mode~="Dormant" then want=.22+.78*smooth(d,14,52) end
		want=1-(1-want)*min(1,known.strength*1.6)
	end
	-- The loss of sound is itself the first evidence. It gives a distance
	-- band, never a bearing. Real footsteps, voices and the pumps keep time.
	local ctx=self.ctx
	local d=threat and threat.mode~="Recess" and threat.distance
	local cold=0
	if d and ctx.state.night then
		cold=1-smooth(d+(if threat.blocked then 9 else 0),24,59)
		want=min(want,1-cold)
	end
	local k=if cold>(ctx.chill or 0) then 2.8 else .68
	ctx.chill=(ctx.chill or 0)+(cold-(ctx.chill or 0))*(1-exp(-dt*k))
	if threat and threat.mine then want,rate=0,14 end
	if self.clock<self.feint then want,rate=min(want,HUSH),HUSHED end
	if self.hushRoom and (self.ctx.watching or self.ctx.me).room~=self.hushRoom then
		self.hushed,self.hushRoom=0,nil
	end
	if self.clock<self.hushed then want,rate=0,2.6 end
	if want<self.still then rate=max(rate,1.5) end
	self.still+=(want-self.still)*(1-exp(-dt*rate))
end
-- In the acts in which they listen and wait, the building is half as loud in itself, for as long
-- as nobody in there has a hand on a machine. It is the rooms and whatever hums in them. His
-- steps, his breath and the band are not on these and are never turned down.
local BATED={[1]=.5,[2]=.5,[4]=.5}
local function bate(self,night,dt)
	local want=night and not self.climb and BATED[night.act] or 1
	if want<1 then
		for _,p in self.ctx.state.crew do
			if p.connected and p.life=="Up" and p.hold and p.hold.id then want=1 break end
		end
	end
	local at=self.bated or want
	at+=(want-at)*(1-exp(-dt*(if want<at then .9 else 3)))
	self.bated=if abs(want-at)<.004 then want else at
end
-- Now and then the building holds its breath for nothing at all.
local function feint(self,known,threat)
	local clock=self.clock
	if clock<self.nextFeint then return end
	if known or self.cover>.02 or clock<self.hushed or self.fear>.3 or self.ctx.me.life~="Up"
		or threat and threat.distance<80 and threat.mode~="Recess" then
		-- Not the moment it leaves. That would be telling.
		self.nextFeint=clock+drift(self,18,50)
		return
	end
	self.feint=clock+drift(self,3,5)
	self.nextFeint=self.feint+drift(self,90,180)
end

local function sight(self,threat,dt)
	local b=self.nearest
	local night=self.ctx.state.night
	if night then
		-- Once, so there is nothing to keep count of after it. As the lamps come back in the
		-- Laboratory there is something else to hear, and it is left for another time.
		local clear=not self.metal and threat and b and b.id==1 and b.caught and threat.mode~="Recess" and self.ctx.me.life=="Up"
			and not (night.rack and night.rack.sag and self.ctx.me.room=="L02")
		self.seenFor=if clear then self.seenFor+dt else 0
		if self.seenFor>=.14 then self:sting("sight",true) end
		return
	end
	local clear=threat and b.plain and threat.mode~="Recess" and self.ctx.me.life=="Up"
	if not clear then self.seenFor=max(0,self.seenFor-dt*2) return end
	self.seenFor=min(1,self.seenFor+dt)
	if self.seenFor<.14 then return end
	if not self.sighted then self:sting("sight")
	elseif self.clock-self.glimpseAt>=45 and not strike[threat.mode] and threat.mode~="Chase" and threat.mode~="Sleep" then self:sting("glimpse") end
	-- Keep looking and it stays a sight, not a new one.
	self.glimpseAt=self.clock
end

local function airOf(self,me,held)
	local rules=self.ctx.rules
	local full=rules and rules.Air or 8
	if me.breath and me.air and me.airAt then return clamp(me.air-(self.ctx.now()-me.airAt),0,full),full end
	local left=me.air or full
	if me.airAt and not me.breath then left=min(full,left+(self.ctx.now()-me.airAt)*(rules and rules.AirGain or .9)) end
	-- The server has not heard about this breath yet.
	if held then left-=self.clock-self.heldAt end
	return clamp(left,0,full),full
end

local function release(self,amount,pitch,attack)
	local rack=self.rack
	-- The take contains a held silence. Only play its tail when the
	-- player actually releases. The gasp for an empty lung stays distinct.
	if self.mask and rack:has("b_mask_hold") and rack:play("b_mask_hold",self.skull,amount*.54,pitch,0,attack,nil,nil,1.04) then return end
	rack:play("Let",self.skull,amount,pitch,0,attack)
end

local function body(self,dt,me,threat)
	local ctx,clock,rack,skull=self.ctx,self.clock,self.rack,self.skull
	local fear=self.fear
	local up=me.life=="Up"
	local held=if ctx.watching then me.breath else ctx.localBreath
	if held==nil then held=me.breath end
	held=up and held and true or false
	local air,full
	if held and not self.held then
		self.held,self.heldAt,self.strainAt=true,clock,clock
		for _,key in {"In1","In2","In3","Out1","Out2","Out3","Let"} do rack:cut(key,.05) end
		self.exhaleAt,self.slowLung=nil,nil
		rack:cut("b_breath_slow",.045)
		rack:cut("b_breath_fast",.045)
		rack:cut("b_mask_hold",.03)
		self.mask=ctx.state.night and not self.climb and rack:has("b_mask_hold")
			and rack:play("b_mask_hold",skull,.27,1,0,.025,nil,0,nil,.78)~=nil
		if not self.mask then rack:play("In2",skull,.5,1.16) end
	end
	air,full=airOf(self,me,held)
	local spent=if held then clamp(1-air/full,0,1) else 0
	if self.held and not held then
		self.held=false
		if self.mask then rack:cut("b_mask_hold",.035) end
		ctx.frost=clock
		local long=clock-self.heldAt
		if up and clock-self.gaspAt>1.3 then
			if air<=.3 then
				self.gaspAt=clock
				rack:play("Gasp",skull,1.15,1)
			elseif self.close and long>.25 then
				if self.under then
					-- In time. Yours goes under it and its own comes up.
					release(self,.2,.74,.09)
					self.swell=clock+.9
				else
					-- Out of time, in a room that has gone quiet to hear it.
					release(self,1.25,1.05)
					self:hush(.7)
				end
			elseif long>.9 or self.mask and long>.25 then release(self,.75,.94) end
		end
		self.nextBreath=clock+(if air<=.3 then 3.1 else .9)
		self.effort=max(self.effort,.55*clamp(1-air/full,0,1))
	end
	self.spent=spent
	-- Heart. Down it is slow and enormous. Dying it is only slow.
	local rate,loud=Dread.heart(fear,held,spent)
	-- In the lift there is one pulse for all of them and it is not in anybody's chest.
	if self.climb then loud=0 end
	if me.life=="Grabbed" then rate,loud=148,1 end
	if me.life=="Down" then rate,loud=max(38,62-3*(clock-self.blackAt)),.85 end
	-- In its hands there is nothing left to be told by it, and it is all of it: the blood and
	-- what is getting in through the nose. Anywhere else it is a dial, and that is beats.
	local taken=me.life=="Grabbed" and rack:has("fear_heart")
	if taken then loud=0 end
	rack:bed("heart",skull,if taken then 1.2 else 0,1.08,if taken then 9 else 14,nil,"fear_heart")
	if loud<.04 then self.nextBeat=max(self.nextBeat,clock+.2)
	elseif clock>=self.nextBeat then
		local beat=60/rate
		self.nextBeat=if clock-self.nextBeat>.5 then clock+beat else self.nextBeat+beat*between(self,.985,1.015)
		local pitch=.94+.12*fear
		rack:play("Lub",skull,1.3*loud,pitch)
		rack:play("Dub",skull,.85*loud,pitch*.95,clamp(beat*.36,.13,.31))
		self.pulse,self.pulseAt,self.rate=loud,clock,rate
	end
	-- Blood in the ears, and the shudder when there is nothing left.
	local shake=if held and spent>.6 and not ctx.settings.reduced then 1+.35*sin(clock*23) else 1
	rack:bed("Rush",skull,if held then (.22+.6*spent)*shake elseif me.life=="Down" then .3 else 0,.92+.3*spent,if held then 9 else 4,between(self,0,16))
	if held and spent>.58 and clock>=self.strainAt then
		self.strainAt=clock+between(self,.16,.3)+.6*(1-spent)
		rack:play("Croak",skull,.1+.4*(spent-.58),between(self,1.15,1.5))
	end
	-- Lungs.
	local wearer=if ctx.watching then game:GetService("Players"):GetPlayerByUserId(me.userId) else ctx.player
	local avatar=wearer and wearer.Character
	local root=avatar and avatar:FindFirstChild("HumanoidRootPart")
	local speed=if root then (root.AssemblyLinearVelocity*FLAT).Magnitude else 0
	local run=me.sprint and speed>15
	-- As hard as the line says: all the way up when there is nothing left to run with, and as
	-- long in coming down as that takes to come back.
	local rules=ctx.rules
	self.effort=clamp(self.effort+(if run then dt/(rules and rules.SprintAir or 9.5) else -dt/(rules and rules.SprintWalk or 6)),0,1)
	if me.winded then self.effort=max(self.effort,.78) end
	if held or not up then
		if not up then rack:cut("b_breath_fast") rack:cut("b_breath_slow") end
		return
	end
	-- Nobody in there is ever out of breath. At the top they get it back.
	if self.climb then
		if self.climb~="Dawn" then self.effort=.62 self.nextBreath=max(self.nextBreath,clock+.9) return end
		if self.effort<.2 then return end
	end
	-- In the ward the only cycle to follow is the one against the glass.
	-- Don't leave a muted personal breath running to emerge halfway on exit.
	if ctx.state.night and me.room=="L07" and threat and threat.mode=="Sleep" then
		rack:cut("b_breath_slow",.045)
		rack:cut("b_breath_fast",.045)
		self.exhaleAt,self.slowLung=nil,nil
		return
	end
	local level=max(self.effort,(fear-.26)*.9,if me.hide or self.close then .34 else 0)
	if self.exhaleAt and clock>=self.exhaleAt then ctx.frost,self.exhaleAt=clock,nil end
	if self.slowLung and (run or me.winded or level>.48) then
		rack:cut("b_breath_slow",.09)
		self.slowLung=nil
		self.nextBreath=clock
	end
	if clock<self.nextBreath then return end
	local fast=level>.48 or run or me.winded
	local name=if fast then "b_breath_fast" else "b_breath_slow"
	if ctx.state.night and not self.climb and rack:has(name) then
		-- Still and safe is quiet. A sprint or a scare can interrupt a
		-- slow cycle instead of waiting for a fixed breathing interval.
		if level<.09 and not run then return end
		local pitch=.94+.17*level
		local voice=rack:play(name,skull,(.055+.245*level)*(if self.under then .28 else 1),pitch,0,.075)
		if voice then
			local length=(voice.clip.stop-voice.clip.start)/pitch
			self.slowLung=not fast
			self.exhaleAt=clock+length*.45
			self.nextBreath=clock+length+(if fast then .09 else 1.46)*(1-level)
			return
		end
	end
	if level<.17 then self.nextBreath=clock+.4 return end
	self.inhale=not self.inhale
	if not self.inhale then ctx.frost=clock end
	local n=self.random:NextInteger(1,3)
	-- With it in earshot your own lungs are either lost under it or they are not.
	local bare=if not self.close then 1 elseif self.under then .34 else 1.3
	rack:play((if self.inhale then "In" else "Out")..n,skull,(.1+.62*level)*(if self.inhale then .85 else 1)*bare,
		(1+.1*level)*between(self,.95,1.06),0,if self.inhale then .08 else .02)
	self.nextBreath=clock+1.45-1.02*level+between(self,-.04,.08)
end

-- Things the building does by itself. key, second key, amounts and pitch.
local habits={
	{id="Groan",weight=5,keys={"Groan1","Groan2","Groan3","Groan5"},amount=.95,low=.5,high=.72},
	{id="Hull",weight=5,keys={"Boom1","Boom2","Boom3"},amount=1.1,low=.8,high=1},
	{id="Iron",weight=3,keys={"Groan4","Far"},amount=.9,low=.62,high=.9},
	{id="Door",weight=3,keys={"DoorFar1","DoorFar2"},amount=1,low=.8,high=.95},
	-- new is what is played for it once that has been recorded, and how loud and how high.
	{id="Knock",weight=2,keys={"Bump1","Bump2"},amount=.95,low=.72,high=.9,new={"place_knock",.8,.96}},
	{id="Duct",weight=3,keys={"DuctCrawl"},amount=.55,low=.72,high=.9,moves=true,new={"air_duct",.7,.96}},
	{id="Vent",weight=2,keys={"DuctPop","DuctPull"},amount=.6,low=.62,high=.85},
	{id="Water",weight=3,keys={"Drip1","Drip2"},amount=.8,low=.7,high=1},
	{id="Above",weight=1.5,walk=true},
	{id="Air",weight=1,keys={"Choir"},amount=.5,low=.4,high=.5},
}
local function placeFor(self,eye)
	local rooms=self.ctx.world:FindFirstChild("Rooms")
	local list={}
	for _,area in if rooms then rooms:GetChildren() else {} do
		if area.Name==self.ctx.me.room then continue end
		local d=(area.Position-eye).Magnitude
		if d>26 and d<130 then table.insert(list,area) end
	end
	if #list>0 then
		local area=list[self.whim:NextInteger(1,#list)]
		local size=area.Size
		return area.Position+V(drift(self,-.34,.34)*size.X,drift(self,.1,.45)*size.Y,drift(self,-.34,.34)*size.Z)
	end
	local a=drift(self,0,math.pi*2)
	return eye+V(math.cos(a)*48,9,sin(a)*48)
end
-- Spacing opens up as it gets near, until there is nothing at all.
function Dread.gap(distance)
	if distance and distance<34 then return nil end
	return if distance then 1+1.6*(1-smooth(distance,34,70)) else 1
end
local function building(self,dt,known,eye)
	local clock,rack=self.clock,self.rack
	for _,s in self.rooms do
		if s.glide then
			s.at+=s.glide*dt
			if clock>s.stopAt then s.glide=nil end
		end
		if s.at~=s.shown then settle(self,s,dt,(s.at-eye).Magnitude) end
	end
	local walk=self.walk
	if walk then
		if known and known.distance<40 or clock<self.hushed then self.walk=nil
		elseif clock>=walk.at then
			walk.left-=1
			walk.at=clock+drift(self,.6,.72)+(if walk.left==1 then .75 else 0)
			walk.spot.at+=walk.way
			-- Weight through the ceiling, without the palm on the floor.
			rack:play("Blow3",walk.spot,drift(self,.75,.95),drift(self,.3,.34))
			if walk.left<=0 then
				rack:play("Drag2",walk.spot,.4,.5,.5,.3)
				self.walk=nil
			end
		end
	end
	if clock<self.nextGroan then return end
	local gap=Dread.gap(known and known.distance)
	if self.ctx.holdSpeech or not gap or self.still<.45 or self.walk or self.fear>.6 then
		self.nextGroan=clock+drift(self,4,8)
		return
	end
	self.nextGroan=clock+drift(self,15,38)*gap
	local total=0
	local function ready(h)
		return not table.find(self.recent,h.id) and (self.nextHabit[h.id] or 0)<=clock
	end
	for _,h in habits do if ready(h) then total+=h.weight end end
	if total==0 then return end
	local roll=drift(self,0,total)
	for _,h in habits do
		if not ready(h) then continue end
		roll-=h.weight
		if roll>0 then continue end
		self.nextHabit[h.id]=clock+180
		table.insert(self.recent,h.id)
		if #self.recent>4 then table.remove(self.recent,1) end
		self.farSlot=self.farSlot%2+1
		local s=self.rooms[self.farSlot]
		s.glide=nil
		s.want,s.shut=.42,.42
		if h.walk then
			-- Someone upstairs. There is no upstairs.
			local a=drift(self,0,math.pi*2)
			local way=V(math.cos(a),0,sin(a))
			s.at=eye+V(0,13,0)-way*drift(self,6,14)
			s.want,s.shut=.62,.62
			self.walk={spot=s,way=way*2.5,left=self.whim:NextInteger(5,8),at=clock+.3}
		else
			s.at=placeFor(self,eye)
			local key=h.keys[self.whim:NextInteger(1,#h.keys)]
			local pitch=drift(self,h.low,h.high)
			local new=h.new
			-- Somebody knocks like that once. Any more of it and it is a pipe.
			if h.id=="Knock" and self.polite then new=nil end
			if new and h.id=="Knock" and rack:has(new[1]) then self.polite=true end
			if not new or not rack:play(new[1],s,new[2]*drift(self,.75,1.05),new[3],0,if h.moves then .8 else nil) then
				rack:play(key,s,h.amount*drift(self,.75,1.05),pitch,0,if h.moves then .8 else .01)
			end
			if h.moves then
				local a=drift(self,0,math.pi*2)
				s.glide,s.stopAt=V(math.cos(a)*4.6,0,sin(a)*4.6),clock+9
			end
			if h.id=="Water" then rack:play("Drip1",s,.5,drift(self,.8,1.1),drift(self,1.1,2.4)) end
		end
		settle(self,s,0,(s.at-eye).Magnitude)
		break
	end
end

-- Seconds from contact, then recording, amount, pitch, attack and glide.
-- It listens to you before it opens. That part must stay empty.
local function timeline(bite,floor,own)
	-- The same, and in the same places, with his own mouth. The crack in it is .36 in.
	if own then return {
		{0,"Struck",1,1},{0,"SlapWet",1.3,.7},{.05,"Blow3",1,.46},{.22,"marsh_joint",.5,.8},
		{.46,"marsh_joint",.7,.75},{.74,"marsh_joint",.8,.7},
		{bite-.86,"marsh_sniff_long",.95,1,.05},
		{bite-.36,"marsh_jaw",2,1},
		{bite+.03,"marsh_attack",1.8,.9},{bite+.06,"Flesh2",1,.78},
		{floor-.07,"Flesh1",1.4,.6},{floor,"Fall",1.4,.66},{floor,"Sub",.9,.8},
	} end
	return {
		{0,"Struck",1,1},{0,"SlapWet",1.3,.7},{.05,"Blow3",1,.46},{.22,"Bones",.42,.7},
		{.46,"Tick1",.7,.6},{.74,"Tick3",.8,.55},
		{bite-.86,"SniffLong",.85,.6,.12},
		{bite-.36,"Creak",.85,.55,.05,1.9},{bite-.32,"Crackle",1.15,.66},{bite-.20,"Bones",1.1,.58},{bite-.10,"BonesWet",1.3,.5},
		{bite,"ScreamTear",1.35,.56},{bite+.02,"Rattle",1.2,.8},{bite+.06,"Flesh2",1,.78},
		{floor-.07,"Flesh1",1.4,.6},{floor,"Fall",1.4,.66},{floor,"Sub",.9,.8},
	}
end
local function mauling(self)
	local ctx=self.ctx
	local me=ctx.me
	local bites=ctx.bites
	local age,mine,slot
	if bites then
		for k,act in bites do
			if act and act.at and (not age or k==me.slot) then age,slot=act.at,k end
		end
	end
	mine=slot==me.slot
	if not age then
		if self.biteAge then self.biteAge,self.biteSlot=nil,nil end
		return false
	end
	if self.biteSlot~=slot then self.biteAge,self.biteSlot=-1,slot end
	local last=self.biteAge or -1
	self.biteAge=age
	local bus=self.skull
	if not mine then
		local b=self.nearest
		if not b then return false end
		bus=b.spot
	end
	local spoken=self.rack:has("marsh_jaw") and self.rack:has("marsh_attack") and self.rack:has("marsh_sniff_long") and self.rack:has("marsh_joint")
	if not self.plan or self.mine==self.plan and spoken~=self.spoken then
		self.plan=timeline(self.bite,self.floor,spoken)
		self.mine,self.spoken=self.plan,spoken
	end
	if last<0 and mine then
		self.rack:hush(self.skull,.04)
		self:sting("grab")
	end
	for _,row in self.plan do
		if last<row[1] and age>=row[1] and age<row[1]+.25 then
			if row[2]=="Sub" and not mine then continue end
			self.rack:play(row[2],bus,row[3],row[4],0,row[5] or 0,row[6])
		end
	end
	if mine and last<self.floor and age>=self.floor then self.blackAt=self.clock end
	return mine
end

-- Title runs the ride and its motor. This is the weight of the car under
-- that, and what the shaft says when it has stopped.
local function descent(self)
	local ctx,rack=self.ctx,self.rack
	local title=ctx.title
	if ctx.intro and not self.lift then
		self.lift="Riding"
		return
	end
	if self.lift=="Riding" then
		if ctx.intro and not (title and title.halted) then
			-- It is the same lift that they will be going up in. Title's own motor stands back for it.
			self.rides=rack:has("lift_motor")
			if self.rides then rack:bed("ride",self.shell,.9,.8,.9,nil,"lift_motor") else rack:bed("Lift",self.shell,.6,.74,.9,0) end
			rack:bed("Hollow",self.score,.55,.6,.8)
			return
		end
		self.lift="Stopped"
		if rack.beds.ride then rack:bed("ride",self.shell,0,nil,5) end
		if not rack:play("lift_slam",self.shell,.9,.9) then
			rack:play("Slam",self.shell,.7,.5)
			rack:play("Groan2",self.shell,.42,.52,1.5,.3)
		end
	end
	if self.lift=="Stopped" and (not ctx.intro or title and title.dark) then
		self.lift="Dark"
		rack:play("PowerOut",self.shell,.85,.8)
		rack:play("MotorDown",self.shell,.6,.42)
		self:hush(5)
	end
	if self.lift=="Dark" and not ctx.intro then self.lift="Out" end
end

-- While somebody is speaking everything else gets out of the way, to less than half.
-- Its breath and the band do not. What it is doing is worth more than any sentence.
local DUCK=.55
function Dread:levels(phase)
	local set=self.ctx.settings
	local voice=self.ctx.voice
	local open=1-DUCK*clamp(voice and voice.duck or 0,0,1)
	if self.ctx.soundWarning then open=1 end
	self.open=open
	local me=self.ctx.me
	local listener=self.ctx.watching or me
	local night=self.ctx.state and self.ctx.state.night
	if me and me.fatalAt then
		open*=smooth(me.fatalAt-self.ctx.now(),.17,.62)
	elseif me and me.death then
		open*=if self.ctx.watching then .53 else 0
	end
	local fx=(set.effects or 1)*open
	self.skull.gain,self.ring.gain,self.shell.gain=fx,fx,fx
	self.score.gain=(set.score or .8)*1.1*open*(1-(self.ctx.chill or 0))
	local room=self.ctx.houseAir or 1
	self.score.gain*=room*(self.ctx.workGain or 1)
	-- What goes quiet because it is near is the rooms. This is for when it has been seen.
	self.fright.gain=(set.score or .8)*1.1*open*room
	local air=(set.ambience or 1)*open*(1-(self.ctx.chill or 0))*(self.ctx.workGain or 1)
	if self.ctx.houseAir then
		air*=room
		self.shell.gain*=self.ctx.buildingGain or 1
		-- The two halves of the heartbeat can otherwise sit on the
		-- intake at the wheel, even after all the room beds have gone.
		if me and not me.fatalAt and listener.life=="Up" then
			self.skull.gain*=min(1,5*(self.ctx.buildingGain or 1),self.ctx.workGain or 1)
			if listener.room=="L07" and self.nearest and self.nearest.mode=="Sleep" then
				self.skull.gain=0
			end
		end
	end
	local swell=if self.clock<(self.swell or 0) then 1.22 else 1
	for _,b in self.beasts do
		b.spot.gain=b.spot.base*(1-.42*b.spot.shut)*fx
		if b.duct or b.mode=="Caged" and self.works.hushUntil and self.clock<self.works.hushUntil then
			b.spot.gain=0
		end
		local breath=if night then 1-smooth(b.lungs.distance or b.distance or 99,19,28) else 1
		-- Keep the clock running through a hold. Open on the current stroke.
		if b.duct and (not b.phase or b.side=="Still" or listener.breath
			or not self.ctx.watching and self.ctx.localBreath) then breath=0 end
		local locker=listener and listener.hide and b.mode=="Check" and (b.distance or 99)<10
		b.lungs.gain=b.lungs.base*(1-.42*b.lungs.shut)*fx*swell*breath*(if locker then 1.45 else 1)
	end
	local work=fx*(if self.ctx.houseAir then self.ctx.buildingGain or 1 else 1)
	if self.ctx.soundWarning or self.ctx.soundLead then
		self.ring.gain,self.shell.gain=if self.ctx.soundLead then 0 else fx*.004,0
	end
	if self.ctx.soundWarning then work*=.012
	elseif not self.ctx.moment then work*=self.ctx.workGain or 1 end
	for _,s in self.events do s.gain=(1-.42*s.shut)*work end
	for _,s in self.yards do s.gain=(1-.42*s.shut)*work end
	if self.chain then
		-- The last clink is his contact with the chain. While he listens,
		-- keep the metal audible when the rest of the room falls away.
		local threat=self.ctx.threat
		local listening=threat and threat.mode=="Listen" and not self.ctx.soundLead
		local gain=if listening then max(work,.18*fx) else work
		self.chain.gain=(1-.42*self.chain.shut)*gain
	end
	self.band.gain=(1-.3*self.band.shut)*fx
	if self.climb then
		self.skull.gain*=self.ctx.workGain or 1
		self.shell.gain*=self.ctx.workGain or 1
	end
	if not self.ctx.soundWarning and voice and (voice.now or voice.wall and voice.wall.word) then
		self.band.gain*=.08
	end
	self.works:levels(fx)
	for _,s in self.rooms do s.gain=(1-.42*s.shut)*air end
	self.hall.gain=air*self.still*(self.bated or 1)
end

-- The ear that is never shut goes wherever the camera does.
local function listen(self,camera)
	if self.ear and self.ear.Parent==camera then return end
	if self.ear then self.ear:Destroy() end
	local ear=node("AudioListener","Close",camera)
	ear.AudioInteractionGroup=CLOSE
	self.ear=ear
	self.earWire.SourceInstance=ear
end

local function mixer(self) return self.ctx.audio and self.ctx.audio.mix end

-- The music --------------------------------------------------------------------------
-- There is hardly any. Nothing is what most of this game sounds like, and a tune would tell
-- them that somebody is looking after them. How loud each is, where 1 is the chase, how
-- long it is before the title is played again, and for how long it goes on after he has lost
-- them. Whoever has got into a locker has it in there as well.
Dread.Music={title=.58,hunt=.66,dawn=.52,credits=.74}
local REST,LASTS=25,10
-- The yard is let be for this long, and for as long as anybody is still saying something to
-- them. What is played there is over at a breath in it, 17.6 in, wherever they have got to by
-- then, and there is nothing again before the end of the night.
local YARD,BREATH,AFTER=7.5,17.6,3
local function music(self,dt,s,phase,threat)
	local songs=self.songs
	if not songs then return end
	local ctx,clock,loud=self.ctx,self.clock,Dread.Music
	local me=ctx.me
	local heard=1
	if phase=="Active" and me then
		if me.fatalAt then heard=smooth(me.fatalAt-ctx.now(),.17,.62) elseif me.death then heard=if ctx.watching then .53 else 0 end
	end
	local name,amount,rise,fall,rest=nil,0,2,1.4,nil
	if phase=="Lobby" then
		self.hunted,self.hunting=0,false
		if self.ended~=nil or self.risenAt then songs:clear() end
		self.ended,self.risenAt,self.satAt,self.rose,self.metal,self.strings,self.polite=nil,nil,nil,nil,nil,nil,nil
		if not (me and me.practice) then name,amount,rise,rest="score_title",loud.title,3,REST end
	elseif phase=="Active" and s and not s.paused then
		self.ended=nil
		if self.climb=="Dawn" then self.risenAt=self.risenAt or clock elseif self.climb then self.risenAt=nil end
		-- So that they are there when they are wanted, which is at once.
		if songs.load and not self.climb then songs:load("score_hunt") end
		if s.night and (s.night.act or 1)>=6 then songs:load("score_dawn") songs:load("score_credits") end
		-- The last pursuit carries into the first seconds of hiding.
		local run=not self.climb and me and me.life=="Up" and ((ctx.chaseUntil or 0)>ctx.now() or threat and threat.mode=="Chase")
		self.hunted=if run then LASTS else max(0,self.hunted-dt)
		if self.climb or not me or me.life~="Up" or threat and threat.mine then self.hunted=0 end
		self.hunting=self.hunted>0
		if self.hunting then name,amount,rise="score_hunt",loud.hunt,1.5 end
		-- The lift is away, and there is somebody on the radio in less than a second.
		fall=if threat and threat.mine then .3 elseif songs.name=="score_title" then .9 else 3
	elseif phase=="Won" then
		-- Not over the ride up, if there is one.
		if not self.ended or ctx.title and ctx.title.up then self.ended=clock end
	end
	if self.risenAt and (phase=="Won" or phase=="Active" and self.climb=="Dawn") then
		-- They have been told nothing for a while, and then somebody very tired sits down to it.
		fall=1.2
		local over=songs.name=="score_dawn" and songs.clock-songs.began>=BREATH
		local voice=ctx.voice
		-- Nobody says anything over the first of it, and once it has begun it is not put off.
		if voice and (voice.speaking or voice.closing and voice:closing()) then self.spokeAt=clock end
		if over then self.risenAt,self.ended=nil,clock
		elseif songs.name=="score_dawn" or clock-self.risenAt>=YARD and clock-(self.spokeAt or -9)>=1 then
			name,amount,rise="score_dawn",loud.dawn,1.5
			self.satAt=self.satAt or clock
		end
		-- It never came down. The end of the night does not wait for it.
		if name and not songs.name and clock-self.satAt>3 then self.risenAt,name=nil,nil end
	elseif phase=="Won" and clock-self.ended>=AFTER then
		name,amount,rise,fall="score_credits",loud.credits,1.5,2.5
	end
	songs:want(name,amount,rise,fall,rest)
	songs:step(dt,clamp(ctx.settings.score or .8,0,1)*heard*(ctx.houseAir or 1)*(1-DUCK*clamp(ctx.voice and ctx.voice.duck or 0,0,1)))
	-- One of them at a time. The one that every chase begins with stands back as this comes up.
	local other=ctx.score
	if other and other.running and other.bus and songs.name=="score_hunt" then other.bus.Volume*=1-.9*songs.k end
end

-- Rate is global. Only the ear at the appointment loses its room.
-- Read the live draw rather than arming a timer that survives a cancellation,
-- room change, spectator handoff or retry.
local function appointment(ctx,night,listener)
	local room=listener.room
	local deal=night.rate
	local motor=night.rooms and night.rooms.L09 and night.rooms.L09.motor
	local now=ctx.now()
	if motor and workspace.CurrentCamera and (workspace.CurrentCamera.CFrame.Position-V(-100,23.85,2)).Magnitude<132 then
		if now<motor.at+motor.seconds then return "Motor",now<motor.at end
	end
	if not deal or not deal.at or deal.room~=room then return end
	if not deal.shared and (deal.kind=="Boots" or deal.kind=="Omen" or deal.kind=="Noise" or deal.kind=="Still")
		and deal.slot~=listener.slot then return end
	local age=now-deal.at
	if age<(deal.seconds or 3) then return deal.kind,age<0 end
end

-- Score and hands have already run this frame. Clamp a falling edge
-- immediately. Their ordinary envelopes handle the release.
local function refocus(ctx,previous)
	if ctx.workGain>=(previous or 1) then return end
	local ratio=ctx.workGain/(previous or 1)
	if ctx.score and ctx.score.bus then ctx.score.bus.Volume*=ratio end
	if ctx.haulSound then ctx.haulSound:refocus(ratio) end
	local mix=ctx.audio and ctx.audio.mix
	if mix and mix.refocus then mix:refocus() end
end

local function focus(self,night,listener,near,quiet)
	local ctx=self.ctx
	local moment,lead=appointment(ctx,night,listener)
	local previous=ctx.workGain
	local overhead=self.works.overhead
	local warning=near or overhead and self.clock-overhead<3
	ctx.soundWarning=warning
	-- All the glass in the Laboratory, for as long as it rings. It goes on under everything but a
	-- step of his, and even then there is enough of it left to hear it stop. The pump and the
	-- rest of the room are half as loud beside it.
	local glass=not moment and listener.room=="L02" and ctx.lab and ctx.lab.ringing and ctx.lab:ringing(night)
	ctx.moment=moment or glass and "GlassQuiet" or nil
	ctx.soundLead=lead or quiet or moment=="Still"
	ctx.holdSpeech=warning or moment or quiet
	local voice=ctx.voice
	-- The desk opens downstream of this pass. Reserve the gaps between
	-- digits as well so a pump attack cannot get a frame ahead of the word.
	local wall=voice and voice.wall
	-- An ear can enter range midway through a tape, before Voice next polls
	-- distance. Leave one stride of headroom around the 38-stud pickup.
	local approaching=wall and wall.warm and workspace.CurrentCamera and wall.pos
		and (workspace.CurrentCamera.CFrame.Position-wall.pos).Magnitude<46
	local talking=voice and (voice.speaking or voice.now or voice.air and (voice.air.clear or voice.air.word)
		or wall and (wall.word or approaching))
	-- A hand keeps its own timing. Only the level changes. A warning or a
	-- lead takes the whole floor, then only the featured source comes back.
	ctx.workGain=if warning or ctx.soundLead then 0 elseif moment then .018 elseif talking then .016 elseif glass then .5 else 1
	if moment or quiet or warning then ctx.houseAir=0 end
	if ctx.soundLead then ctx.buildingGain=0 end
	refocus(ctx,previous)
end

function Dread:step(dt)
	dt=min(dt,.25)
	self.clock+=dt
	local trail=self.trail
	while trail[1] and self.clock-trail[1].at>180 do table.remove(trail,1).model:Destroy() end
	for _,hand in trail do
		local age=self.clock-hand.at
		if age>=6 and hand.done then continue end
		local t=min(1,age/6)
		hand.drip.Size=V(.045,.1+1.08*t,.024)
		hand.drip.CFrame=hand.start*CFrame.new(0,-.54*t,0)
		hand.done=t==1
	end
	local ctx,rack,clock=self.ctx,self.rack,self.clock
	local s,me=ctx.state,ctx.watching or ctx.me
	local phase=s and s.phase
	if s and (s.epoch~=self.epoch or phase~=self.phase and phase=="Lobby") then
		self.epoch=s.epoch
		self:reset()
	end
	if phase=="Lobby" then self.nightSight,self.nightFound=nil,nil end
	self.phase=phase
	local camera=workspace.CurrentCamera
	local mix=mixer(self)
	local live=phase=="Active" and me and camera and not s.paused and not me.rejoining
	if camera then listen(self,camera) end
	if not live then
		clearFocus(ctx)
		self.knifeGone=nil
		ctx.buildingGain,ctx.recordedEngine,ctx.plantAir,ctx.houseAir=nil,nil,nil,nil
		ctx.threat,ctx.known,ctx.fear,self.fear,self.nearest=nil,nil,0,0,nil
		if self.live then
			self.live,self.endedAt=false,clock
			for _,b in self.beasts do lose(self,b) end
			rack:hush(self.skull,.4)
			for _,q in self.rooms do rack:hush(q,.6) end
			for _,q in self.events do rack:hush(q,.3) end
			for _,q in self.yards do rack:hush(q,.5) end
			if self.chain then rack:hush(self.chain,.3) end
			rack:hush(self.band,.1)
			for _,b in self.beasts do b.fresh=nil end
			self.ghost.fresh=nil
			self.works:stop()
			-- A lost shift is nothing at all, first.
			rack:hush(self.score,.3) rack:hush(self.shell,.3)
			rack:drain(if phase=="Active" then 6 else 16)
			self.held,self.walk=false,nil
		end
		-- The title has a bed. A lost shift keeps the lowest part of it.
		music(self,dt,s,phase)
		if phase=="Lobby" and self.songs and self.songs:has("score_title") then
			-- And that is all there is under it, and between one time and the next.
		elseif phase=="Lobby" and not (me and me.practice) then
			rack:bed("Hollow",self.score,.62,.58,.5)
			rack:bed("Eerie",self.score,.85,.34,.35)
		elseif phase=="Lost" and clock-self.endedAt>4 then
			rack:bed("Hollow",self.score,.5,.5,.3)
		end
		self.muffle+=(0-self.muffle)*(1-exp(-dt*4))
		-- They walked out into the morning. The loading bay does not come back for them.
		self.still+=((if phase=="Lost" then .1 elseif phase=="Lobby" then .55 elseif self.climb=="Dawn" then 0 else 1)-self.still)*(1-exp(-dt*1.4))
		self:levels()
		if mix and mix.quiet then mix:quiet(self.still*self.open) mix:muffle(self.muffle) end
		rack:step(dt)
		return
	end
	self.live=true
	local look=camera.CFrame
	local eye=look.Position
	local threat=track(self,dt,eye,look.LookVector)
	local known=recall(self,eye,self.nearest)
	ctx.threat,ctx.known=threat,known
	local climb=climbing(s)
	if climb~=self.climb then
		-- Whatever the quiet part of it left behind is over.
		if climb and not self.climb then self.dreadful,self.hushed,self.feint,self.walk=0,0,0,nil end
		self.climb=climb
	end
	if climb then self.lift="Out" else descent(self) end
	-- The far edge of the palm emitter is 75 studs. Leave a gap before
	-- it, then bring back a little of the player's own hand as he closes.
	local house=s.night and not climb
	local listener=ctx.watching or me
	local fixed=threat and (threat.mode=="Caged" or threat.mode=="Sleep")
	local distance=house and threat and threat.mode~="Recess" and not fixed and threat.distance
	ctx.plantAir=if distance then smooth(distance,79,94) else 1
	if house and self.works.overhead then
		local age=clock-self.works.overhead
		-- Four knocks, about a second apart. The last gives way to
		-- physical distance, or to a slow return if he changes course.
		local hush=smooth(age,0,.09)*(1-smooth(age,3,4.5))
		ctx.plantAir=min(ctx.plantAir,1-hush)
	end
	local medical=house and listener.room=="L07"
	local held=house and threat and threat.mode=="Caged"
	local quiet=house and listener.room=="L05" and self.works.hushUntil and self.works.hushUntil>clock
	ctx.houseAir=if house then ctx.plantAir else nil
	-- At the mesh the man is still breathing between blows. Clear the
	-- same space for that breath on the way in as on the way out.
	if held then ctx.houseAir*=smooth(threat.distance,28,43) end
	if medical or quiet or held and listener.room=="L04" and s.night.facts and s.night.facts.vane then
		ctx.houseAir=0
	end
	if house then
		-- The overhead warning can precede the arrival of a body. Keep
		-- the rim down through the outer edge of his breath in both
		-- directions, including when he walks away from a spectator.
		local hand=if distance then .04*(1-smooth(distance,19,27)) else 0
		ctx.buildingGain=ctx.plantAir+hand
		if fixed and (threat.distance<28 or self.nearest.duct) then
			-- Leave a close leather buckle or the chain in the hand.
			local d=self.nearest.lungs.distance
			ctx.buildingGain=min(ctx.buildingGain,.075*(1-smooth(d,16,25)))
		end
		if quiet then ctx.buildingGain=0 end
		-- A retreat can leave a short audible tail behind it.
		if threat and threat.mode=="Recess" and self.lastBody and clock-self.lastBody<1.2 then
			distance=threat.distance
		elseif distance then self.lastBody=clock end
		local near=distance and distance<32 or fixed and (threat.distance<28 or self.nearest.duct)
		focus(self,s.night,listener,near,quiet)
	elseif climb then
		-- The lift has its own warning buses. Keep them live while the
		-- hoist, gate and ordinary contact sounds yield to the roof.
		local previous=ctx.workGain
		clearFocus(ctx)
		local close=threat and threat.distance<28 and threat.mode~="Recess"
		ctx.soundWarning=close
		ctx.workGain=if close then .00025 elseif ctx.voice and ctx.voice.now then .04 else 1
		refocus(ctx,previous)
		ctx.buildingGain=1
	else
		clearFocus(ctx)
		ctx.buildingGain=1
	end
	rack.buildingGain=ctx.buildingGain
	self.works:step(dt,eye)
	self.cover=self.works.cover
	if not s.night then feint(self,known,threat) end
	if climb then
		-- Nothing in the building is near enough to be heard, and the cold that goes
		-- in front of it is no news to anybody.
		ctx.chill=0
		self.still+=(0-self.still)*(1-exp(-dt*9))
	else silence(self,known,threat,dt) end

	local want=if known then Dread.menace(known.mode,known.distance,known.blocked,known.visible)*known.strength else 0
	want=max(want,(ctx.chill or 0)*.54)
	local h=s.hunter
	local chased=(ctx.chaseUntil or 0)>ctx.now() or threat and threat.mine or h and h.target==me.slot and strike[h.mode]
	if chased and me.life=="Up" then want=max(want,.93) end
	if me.life=="Grabbed" then want=1 elseif me.life=="Down" then want=max(want,.45) end
	if me.hide and known and known.mode=="Check" and known.distance<12 then want=max(want,.96) end
	want=max(want,self.dreadful)
	if climb and not (threat and threat.mine) and me.life~="Grabbed" then want,self.spike=nerve[climb] or .5,0 end
	if clock<self.hushed or clock<self.feint then want=max(want,.3) end
	-- Fright is quick to come and slow to leave.
	self.spike=max(0,self.spike-dt*.35)
	want=max(want,self.spike)
	local rate=if want>self.fear then (if want-self.fear>.35 then 5 else 1.8) elseif climb then .8 else .16
	self.fear=clamp(self.fear+(want-self.fear)*(1-exp(-dt*rate)),0,1)
	if self.fear<.002 then self.fear=0 end
	ctx.fear=self.fear

	local killed=mauling(self)
	if not climb and not (medical and threat and threat.mode=="Sleep") then sight(self,threat,dt) end
	body(self,dt,me,threat)
	local inPlant=not climb and s.night and (ctx.inPlant or me.room=="L03") and rack:has("b_tone_generator")
	if not climb and not inPlant and not medical then building(self,dt,known,eye)
	else self.walk=nil end
	music(self,dt,s,phase,threat)
	-- What the building sounds like with nobody in it. It goes when the rest of the room does.
	local ward=listener.room=="L07"
	if not climb and self.lift~="Riding" then
		local tape=house and rack:has("b_tone_bay")
		local walk=tape and listener.room=="" and not (mix and mix.beds and mix.beds.seep)
		local basement=not inPlant and not ward and (not tape or listener.room=="L01" or listener.room=="L06")
		if rack:has("air_basement") then rack:bed("basement",self.hall,if basement then .16 else 0,1,if tape and not basement then 18 else .7,nil,"air_basement") end
		if rack:has("air_ward") then rack:bed("ward",self.hall,if ward and not medical then .26 else 0,1,.7,nil,"air_ward") end
		if rack:has("air_duct") then rack:bed("passage",self.hall,if walk and not inPlant then .085 else 0,.87,if walk then 3 else 18,nil,"air_duct") end
	end
	-- From when the lever goes over until the lamps do. It gets no further than that: either it
	-- has stopped by itself a moment before, or it stops there. Nothing comes after it.
	if not self.rose and not climb and s.night and (s.night.act or 1)>=6 and s.lift and (s.lift.charge or 0)>0 and not s.lift.dark then
		self.rose=rack:play("fear_rise",self.fright,1.2,1,0,.5)~=nil
	end

	bate(self,s.night,dt)
	-- Two low voices with no beat in them. Contact takes them away.
	local still=self.still
	local chase=if climb then 0 elseif chased then .55 else 1
	if self.lift~="Riding" then
		rack:bed("Hollow",self.score,smooth(self.fear,.08,.8)*.46*chase*(.25+.75*still),.72+.1*self.fear,1.1)
	end
	rack:bed("Eerie",self.score,smooth(self.fear,.36,.95)*.7*chase*still,.4+.07*self.fear,.8,8)

	local close=if ctx.watching then .52 elseif self.held then .84 elseif me.hide then .24 elseif me.life=="Down" then .4 else 0
	if killed and (self.biteAge or 0)>=self.bite-.86 and self.biteAge<self.bite-.36 then close=.6 end
	local after=clock-self.blackAt
	if after<5 then close=max(close,1-.6*smooth(after,2.2,5)) end
	self.muffle+=(close-self.muffle)*(1-exp(-dt*(if close>self.muffle then 11 else 5)))
	rack:bed("Carrier",self.ring,if after<6 then 1.6*(1-smooth(after,1,6)) else 0,1,if after<.4 then 20 else 3)
	if mix and mix.quiet then mix:quiet(still*(self.open or 1)*self.bated) mix:muffle(self.muffle) end

	-- The dynamo, for as long as the hand is on it.
	local turning=if ctx.watching then me.winding else ctx.localWind
	if turning==nil then turning=me.winding end
	if turning then self.wound=min(1,(self.wound or 0)+dt/2.6) else self.wound=nil end
	local speed=if not ctx.watching and ctx.torch then ctx.torch.rate else nil
	if speed==nil then speed=if turning then 2.1 else 0 end
	local wind=s.night and not climb and rack:has("b_torch_wind")
	if wind or rack.beds.b_torch_wind then
		rack:bed("b_torch_wind",self.shell,if wind and turning then .17*min(1,speed) else 0,clamp(speed/2,.12,1.3),19,0)
	end
	rack:bed("Dynamo",self.shell,if turning and not wind then .34+.1*self.wound else 0,.62+.85*(self.wound or 0),if turning then 12 else 9)

	-- Four retreat steps share two SlapWet players. Reserving them all
	-- at once would replace the first steps before they ever start.
	local gone=self.knifeGone
	if gone then
		if not house or not gone.folder.Parent or listener.slot~=gone.slot or listener.session~=gone.session then
			self.knifeGone=nil
		else
			while gone.index<4 and clock>=gone.start+.06+.13*gone.index do
				local i=gone.index
				-- The first step starts at Bones. Share its emitter so
				-- the fourth step cannot move the still-playing rattle.
				local origin=self.events[self.eventSlot]
				if i==0 and origin and origin.at==gone.pos then
					self.rack:play("SlapWet",origin,1.1,.62)
				else
					self:foley("SlapWet",gone.pos+V(-4*i,0,3*i),1.1-.2*i,.62)
				end
				gone.index+=1
			end
			if gone.index==4 then self.knifeGone=nil end
		end
	end
	self:levels()
	rack:step(dt)
end

local function mineIs(self,detail)
	local me=self.ctx.me
	return me and tostring(me.slot)==tostring(detail)
end

-- Whoever has it, it says where they are. Nobody has it twice.
local function carried(p)
	if p.band==true or p.hand=="Band" then return true end
	for _,item in p.belt or {} do if item=="Band" then return true end end
	return false
end
Dread.carried=carried
function Dread:banded(root)
	if root:GetAttribute("Banded")==false then return false end
	local s=self.ctx.state
	if s.night and s.night.facts and s.night.facts.band then return false end
	for _,p in s.crew do if carried(p) then return false end end
	return true
end
-- One tick of the band. Thirty studs in the open and seventeen round a corner,
-- both exactly, because people are going to pace it out.
function Dread:tick(pos,amount)
	local camera=workspace.CurrentCamera
	if not camera then return false end
	local eye=camera.CFrame.Position
	local d=(pos-eye).Magnitude
	if d>BAND then return false end
	local hits=walls(self,eye,pos)
	if hits>0 and d>BEHIND then return false end
	local s=self.band
	s.at,s.want=pos,if hits>0 then .3 else 0
	s.shut=s.want
	settle(self,s,0,d)
	local pitch=between(self,.985,1.015)
	if self.ctx.state.night and not self.climb and self.rack:has("b_band_tick")
		and self.rack:play("b_band_tick",s,(amount or 1)*.8,pitch,0,0,nil,0) then return true end
	-- Start at trim zero this frame. Charging the previous frame against
	-- the 75 ms tick can put it straight into silence at 15 Hz.
	self.rack:play("Band",s,(amount or 1)*1.6,1.12*pitch,nil,nil,nil,0)
	self.rack:play("BandTail",s,(amount or 1)*.5,1.34*pitch,.055)
	return true
end

local function footfall(self,pos,detail)
	local best,range=nil,14
	for _,b in self.beasts do
		if b.root and (b.at-pos).Magnitude<range then best,range=b,(b.at-pos).Magnitude end
	end
	if not best then return end
	local rack=self.rack
	best.steps+=1
	local pace=best.root:GetAttribute("Pace") or 8
	local left=detail=="L"
	local hard=clamp((pace-6)/16,0,1)
	local soft=if best.mode=="Shadow" then .62 else 1
	local pitch=(if left then .57 else .63)*between(self,.95,1.06)*(1+.12*hard)
	self:hear(best,STEP*soft)
	-- A wet foot behind the operator must still be a real CrawlerStep.
	-- Keep the existing positional bus, occlusion and hearing updates.
	local ctx=self.ctx
	local night=ctx.state and ctx.state.night
	if night and night.bay and night.bay.moving and not self.climb and ctx.me and ctx.me.room=="L09" then
		local camera=workspace.CurrentCamera
		if camera then
			local offset=pos-camera.CFrame.Position
			if offset.Magnitude<24 and offset:Dot(camera.CFrame.LookVector)<0
				and rack:play("b_step_wet",best.spot,.31*soft,if left then .93 else 1.05) then return end
		end
	end
	-- An open palm, the arm behind it, and sometimes what it drags after.
	local weight=best.root:GetAttribute("Stature") or 1
	if weight>1 then
		pitch/=math.sqrt(weight)
		if not rack:play("marsh_joint",best.spot,.4*soft,pitch*1.4,.075) then rack:play("Bones",best.spot,.36*soft,pitch,.075) end
	end
	-- His own hands are wet enough. They are low, so there is more of them, and a small
	-- loudspeaker has something left of it.
	local palm=rack:play("marsh_palm",best.spot,1.55*(.85+.35*hard)*soft,pitch*1.45)
	if not palm then rack:play("Slap",best.spot,(.85+.35*hard)*soft,pitch) end
	rack:play("Blow3",best.spot,(.7+.5*hard)*soft,pitch*.72)
	if not palm and best.steps%3==0 then rack:play("SlapWet",best.spot,.6*soft,pitch*1.05,.02) end
	if hard<.35 and best.steps%2==0 then
		rack:play(if best.steps%4==0 then "Drag1" else "Drag2",best.spot,.42*soft,between(self,.72,.84),.1,.12)
	end
	-- What it has by the ankle comes along behind.
	if best.mode=="Loom" then rack:play(if left then "Drag1" else "Drag2",best.spot,.95,between(self,.62,.72),.14,.08) end
	if not left and self:banded(best.root) and self:tick(pos+Vector3.yAxis*.6) then learn(self,best) end
end

-- A wet palm catches the torch obliquely, without emitting any light.
local normals={V(-1,0,0),V(1,0,0),V(0,0,-1),V(0,0,1)}
function Dread:printAt(pos,i)
	local normal=normals[i]
	if not normal then return end
	local trail=self.trail
	if #trail==8 then table.remove(trail,1).model:Destroy() end
	local last=trail[#trail]
	if not last or self.clock-last.at>.3 then self:foley("SlapWet",pos,.72,.8) end
	local group=Instance.new("Model")
	group.Name="Wet hand"
	self.prints=group
	local hand={model=group,at=self.clock}
	table.insert(trail,hand)
	local base=CFrame.lookAt(pos+normal*.018,pos+normal)*CFrame.Angles(0,0,.26)
	local function smear(cf,x,y)
		local p=Instance.new("Part")
		p.Name="Water"
		p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery=true,false,false,false
		p.Size,p.CFrame=V(x,y,.024),base*cf
		p.Color,p.Material,p.Transparency=Color3.fromRGB(16,24,21),Enum.Material.SmoothPlastic,.28
		p.CastShadow,p.Reflectance=false,.35
		p.Parent=group
		return p
	end
	smear(CFrame.new(),.64,.62)
	for j=-2,2 do
		local length=if j==-2 then .45 else 1.28-.15*math.abs(j)
		smear(CFrame.new(j*.2,.22+length*.47,0)*CFrame.Angles(0,0,-.12*j),.1,length)
	end
	hand.drip=smear(CFrame.new(.12,-.3,0),.045,.1)
	hand.start=hand.drip.CFrame
	group.Parent=workspace
end

function Dread:cue(kind,pos,detail,epoch)
	local ctx,rack=self.ctx,self.rack
	local s=ctx.state
	if not s or epoch and s.epoch and epoch<s.epoch then return end
	if s.phase~="Active" then return end
	if kind:sub(1,5)=="Climb" then elsewhere(self,kind,detail) end
	if kind=="RiderTakes" and detail=="RiderChain" and pos then
		-- A separate point keeps the other event sounds at their ordinary level.
		self.chain=self.chain or spot("RiderChain",self.places,near)
		local chain=position(self,self.chain,pos)
		rack:play("Plate1",chain,1,.62,0)
		rack:play("Links",chain,.9,.6,.03)
		rack:play("Links",chain,.5,.5,.7)
		return
	elseif kind=="ColdRun" and pos then
		ctx.coldRun={at=tonumber(detail) or ctx.now(),from=pos}
		return
	elseif kind=="WetPalm" and pos then
		self:printAt(pos,tonumber(detail))
		return
	elseif kind=="LastBoot" or kind=="DeadAir" then
		local voice=ctx.voice
		if voice and (voice.speaking or voice.queue and #voice.queue>0) then return end
		local mix=ctx.audio and ctx.audio.mix
		if kind=="LastBoot" and pos then
			-- Whoever walks with them, before or behind, is in Omens. It knows how they walk.
			local omens=ctx.omens
			if detail=="Ahead" then
				if omens and omens.sent then omens:sent("Ahead",pos) end
				return
			elseif detail=="Run" and omens and omens.sent and omens:sent("Footsteps") then return
			elseif detail=="Apart" then
				self:foley("Growl",pos,.85,.82)
				return
			end
			if mix and mix.shot then mix:shot("StepL",pos,18,.9,.84,1) end
			self:foley("Drag1",pos,.32,.85,.38)
		elseif kind=="DeadAir" then
			rack:play("Static",self.ring,.62,.9)
			if ctx.hud then ctx.hud:note(detail.." …",1.45) end
			rack:play("Static",self.ring,.28,1.2,1.42)
		end
		return
	elseif kind=="LiftKnock" then
		local k=tonumber(detail) or 0
		-- Three, politely, and after a while one more.
		if not self:foley("place_knock",pos,.55,.92+.02*(k%6)) then
			self:foley("DoorFar2",pos,.42,.62+.04*(k%6))
			self:foley("Slap",pos,.52,.74,.4+.21*(k%5))
		end
		return
	elseif kind=="Death" and pos and tonumber(detail)~=ctx.me.slot then
		self:foley("Bones",pos,1,.64)
		self:foley("Slap",pos,1.2,.56,.14)
		self:foley("Drag1",pos,.7,.52,.31)
	elseif kind=="CrawlerStep" then
		-- What it does on the stuck floor is ClimbSound's. It is up to its elbows in water.
		if pos and self.climb~="Halt" then footfall(self,pos,detail) end
		return
	end
	if s.night and not self.climb and pos and (kind=="HideIn" or kind=="HideOut" or kind=="Shut") then
		local mix=mixer(self)
		local shut=kind=="Shut"
		local distant=shut and workspace.CurrentCamera and (workspace.CurrentCamera.CFrame.Position-pos).Magnitude>34
		if distant and mix and mix.record and mix:record("b_drawer_far",pos,215,.24,between(self,.9,1.02),2) then return end
		if mix and mix.record and mix:record(if shut then "b_drawer_shut" else "b_locker",pos,
			if shut then 85 else 32,.36,(if kind=="HideOut" then 1.08 else .96)*between(self,.98,1.02),2) then return end
	end
	if self.works:cue(kind,pos,detail) then return end
	local mine=mineIs(self,detail)
	if kind=="Gasp" then
		if mine then
			if self.clock-self.gaspAt>1.3 then
				self.gaspAt=self.clock
				rack:cut("Let",.03)
				rack:cut("b_mask_hold",.03)
				rack:play("Gasp",self.skull,1.15,1)
			end
			self.nextBreath=self.clock+3.1
		elseif pos then rack:play("GaspSharp",event(self,pos),1,.96) end
	elseif kind=="Wind" then
		if s.night and not self.climb and rack:has("b_torch_wind") then
			if mine then return end
			local mix=mixer(self)
			if pos and mix and mix.record and mix:record("b_torch_wind",pos,34,.21,1.05,2,0,ctx.rules.WindBeat) then return end
		end
		if mine then rack:play("Ratchet",self.shell,.62,between(self,1.45,1.6))
		elseif pos then rack:play("Ratchet",event(self,pos),.85,1.5) end
	elseif kind=="HideIn" and pos then
		local e=event(self,pos)
		rack:play("Hinge",e,.42,1.2)
		rack:play("Shut",e,.85,.94,.72)
	elseif kind=="HideOut" and pos then
		local e=event(self,pos)
		rack:play("Clang",e,.6,.92)
		rack:play("Hinge",e,.3,1.4,.1)
	elseif kind=="Struggle" and pos then
		local e=if mine then self.skull else event(self,pos)
		rack:play(pick(self,"Blow1","Blow2","Blow3"),e,if mine then 1.2 else 1.1,between(self,.68,.86))
		if self.nearest and not own(self,self.nearest,50,"marsh_growl",.9,1.05,.05,.03,1.2) then
			say(self,self.nearest,50,pick(self,"Growl","Purr"),.8,between(self,.85,1.05),.05)
		end
	elseif kind=="TorchCrack" then
		local e=if mine then self.shell elseif pos then event(self,pos) else nil
		if e then
			rack:play("Crack",e,if mine then .7 else .9,.92)
			rack:play("Clang",e,.2,1.7)
		end
	elseif kind=="CrawlerReach" and pos then
		local e=if self.nearest then self.nearest.spot else event(self,pos)
		if self.nearest then self:hear(self.nearest,50) end
		rack:play("Nails",e,1.05,.58,0,.04,.7)
		if not rack:play("marsh_growl",e,1.2,1.05,.5,.05) then
			rack:play("Shriek",e,.7,.46,.55,.02,.75)
			rack:play("Wheeze3",e,1,.75,1.2)
		end
	elseif kind=="CrawlerFound" and pos then
		rack:play("Slam",event(self,pos),1.7,.86)
		if self.nearest then self:hear(self.nearest,HEAR) end
		if ctx.me.hide==detail then self:sting("found",true)
		elseif self.nearest and self.nearest.distance<7 then self:sting("found") end
	elseif kind=="CrawlerBrush" then
		-- It has walked into somebody in the dark. The mixer says it, until he can.
		if self.nearest and self.clock>=(self.brushed or 0) and own(self,self.nearest,50,"marsh_growl",.9,1.1,0,.03,1.1) then self.brushed=self.clock+1.6 end
	elseif kind=="CrawlerHiss" then
		rack:cut("marsh_see",.08)
		if self.nearest and not own(self,self.nearest,50,"marsh_attack",1.1,1.1) then
			say(self,self.nearest,50,"Shriek",.75,.7,0,.01,.8)
			rack:play("Wheeze2",self.nearest.spot,1,.9,.3)
		end
	elseif kind=="CrawlerWake" and pos then
		-- Something has come loose, a long way in. Then leave it alone.
		local q=self.rooms[1]
		q.glide,q.at,q.want,q.shut=nil,pos,.5,.5
		rack:play("DuctPop",q,1,.62)
		rack:play("DuctPull",q,.75,.5,1.1,.05)
		self.nextGroan=max(self.nextGroan,self.clock+20)
		self.walk=nil
		self:hush(4.5)
		local camera=workspace.CurrentCamera
		if camera then settle(self,q,0,(pos-camera.CFrame.Position).Magnitude) end
	elseif kind=="FinaleDark" then
		rack:cut("fear_rise",.03)
		rack:play("PowerOut",self.shell,1.35,.92)
		if pos then
			local e=event(self,pos)
			rack:play("MotorDown",e,1.2,.42)
			rack:play("Clang",e,1,.6,.02)
		end
		self.dreadful=.7
		self:hush(4.5)
	elseif kind=="LiftReset" or kind=="SetLight" then
		if kind=="LiftReset" then rack:cut("fear_rise",.05) end
		self.dreadful=0
	elseif kind=="SetFalter" then
		-- Something has its hand on the feed. Everybody who can see the lamps knows it.
		if ctx.me.room=="L08" then self.dreadful=.5 end
	elseif kind=="SetSteady" then self.dreadful=0
	elseif kind=="SetDark" then
		-- And then nothing, but for whatever is walking.
		if ctx.me.room=="L08" then
			self.dreadful=.75
			self:hush(tonumber(detail) or 6)
		end
	elseif kind=="CrawlerDown" and pos then
		if (self.biteAge or 0)<self.floor-.1 then rack:play("Fall",event(self,pos),1,.8) end
	end
end

function Dread:destroy()
	clearFocus(self.ctx)
	clearTrail(self)
	self.ctx.threat,self.ctx.known,self.ctx.fear=nil,nil,0
	if self.ear then self.ear:Destroy() end
	local mix=mixer(self)
	if mix and mix.quiet then mix:quiet(1) mix:muffle(0) end
	self.rack:destroy()
	if self.songs then self.songs:destroy() end
	self.group:Destroy()
	self.places:Destroy()
	table.clear(self.beasts)
	self.nearest=nil
end

return Dread
