--!nonstrict
-- What The Climb sounds like when nothing is wrong. ClimbSound has everything that is
-- worth knowing, and this gets out of its way: it is the shaft with something living in
-- it, the people who are further down it, what he does when he thinks nobody is
-- listening, and nothing at all.
--
-- Nothing is what frightens them. Half a second before the worst of it the motor, the
-- score, the wind and the voices all stop at once, and only what is a warning goes on.
-- That is ctx.climbHush, 0 to 1, and ClimbSound turns down everything it has that is not
-- a warning by as much.
--
-- And nothing in here may be taken for a warning. While somebody is needed anywhere it is
-- a quarter as loud and begins nothing new, and none of what a warning is made of is used
-- for anything else on the roof. The tests hold it to that.
--
--   ctx.climbHush   0 to 1. How much of everything that is not a warning has stopped
--   ctx.climbJaw    nil, or 0 to 1: how far his mouth is open while he is talking. It goes
--                   with the ticking of the band and not with the words
--   hush(seconds)   ask for that. The rest is for ClimbHaunt, which says what there is to
--                   be heard of what it shows
--
-- Where there is a recording that was made for a thing (SoundReel) that is what is played,
-- and where there is not, the old one is.
--
-- ClimbSound plays score_dead during the first head turn, under warning ducking.
local SoundService=game:GetService("SoundService")
local package=script.Parent
local Bank=require(package:WaitForChild("DreadBank",10))
local Shop=require(package:WaitForChild("AudioBank",10))
local reel=package:WaitForChild("SoundReel",10)
local Reel=reel and require(reel)
local Dread={}
Dread.__index=Dread
local V=Vector3.new
local exp,max,min,clamp,sin,cos,floor,pi=math.exp,math.max,math.min,math.clamp,math.sin,math.cos,math.floor,math.pi
local GROUP="Blackout.S01"
local OPEN,SHUT=17000,260

local function smooth(x,a,b)
	local t=clamp((x-a)/(b-a),0,1)
	return t*t*(3-2*t)
end

-- One player for each, but for what has to come thick and fast.
Dread.Stock={Slap=6,SlapWet=2,Grit=2,Tear=1,DuctPull=2,Crackle=1,Spill=2,Wheeze3=2,Drip1=3,Drip2=2,Tick1=1,Tick2=1,
	Moan=7,MoanLow=6,MoanGate=2,Choir=1,Far=1,DoorFar1=1,DoorFar2=1,Groan4=1,Groan5=1,Boom3=1,DuctCrawl=1,Hinge=1,Swing=5,Squeak1=2,
	Drag1=2,Splash=2,PowerOut=1,Nails=1,Slam=1,Pawl=2,GateRun=1,PumpLow=1,Hollow=1,Eerie=1,Motor2=1}
-- And what is not wanted any more once all of the new ones have come down, players for those,
-- by something in each of the files, and what a place does by itself in their place:
-- recording, amount, pitch and how much of it.
Dread.Spared={"Slap","Grit","Tear","DuctPull","Crackle","Spill","Wheeze3","Tick1","DoorFar1","DuctCrawl","Squeak1","PowerOut","Slam","Pawl","GateRun",
	"PumpLow","Hollow","Eerie","Motor2"}
Dread.Pools={marsh_see=5,air_ward=4,place_knock=5,fear_low=2}
Dread.Asks={"marsh_jaw","marsh_past","marsh_palm","marsh_claws","marsh_out","marsh_joint","marsh_finger","marsh_call","marsh_back","lift_motor","air_shaft","air_voices",
	"air_ward","air_duct","place_hangers","place_hanger","place_curtain","tube_out","doors_home","place_knock","fear_low"}
local instead={DuctCrawl={"air_duct",.5,.95,6.5},DoorFar1={"place_knock",.5,1}}
-- A warning begins with one of these. None of them is ever heard from here on the roof.
Dread.Warnings={Creak=true,Groan1=true,Plate2=true,Whine=true,Squeak2=true,Clang=true,Static=true,Tock=true,Links=true,Nails=true,Blow3=true,Blow1=true,Plate1=true,Boom1=true,Slam=true,
	low_creak=true,low_knock=true,high_squeal=true,high_ping=true,spit=true,fist=true,lift_hatch_fists=true}

-- What a place does by itself. {recording, where, amount, pitch, seconds it takes to come
-- up, how much steel is in the way}. One at a time, never the same one twice running, and
-- a good while between them.
Dread.Places={
	Shaft={
		{"Far","Above",.55,.6,.01,.3},{"DoorFar2","Below",.7,.5,.02,.35},{"Groan5","Below",.5,.44,.3,.4},{"DuctCrawl","Beside",.45,.55,1.2,.35},
		{"MoanLow","Below",.55,.4,.3,.45},{"Drip2","Above",.6,.62,.01,.1},{"Boom3","Below",.7,.66,.2,.3},{"Drip1","Beside",.5,.55,.01,.15},
	},
	-- A big wet room, with nobody in it.
	Halt={
		{"Drip1","Beside",.7,.7,.01,0},{"DoorFar1","Below",.55,.62,.05,.2},{"Hinge","Beside",.4,.42,.2,.1},{"MoanGate","Below",.42,.36,.5,.35},
		{"Drip2","Above",.7,.8,.01,0},{"Choir","Below",.6,.4,1.2,.3},{"Swing","Beside",.4,.5,.05,.1},{"Groan4","Above",.4,.5,.2,.2},
	},
}
local IN={Doors="Shaft",Rise="Shaft",Roof="Shaft",Pull="Shaft",Halt="Halt"}
-- How much of each thing that never stops there is in a stage: the pulse that is too low
-- to be a note, the shaft breathing, and the room.
Dread.Beds={
	Jolt={0,0,0},Doors={.55,.5,0},Rise={.35,.75,0},Roof={.42,.62,0},Jam={0,.12,.3},Halt={.5,.16,.75},Pull={.6,.4,0},Fall={0,0,0},Dawn={0,0,0},
}
-- Two tones out of the coil, under everything that ClimbSound's strings are on.
local period=512/48000
local TONES={{34.6,1},{69.3,.55}}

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
local near={[0]=1,[10]=1,[24]=.8,[44]=.4,[80]=0}
local long={[0]=1,[16]=1,[50]=.62,[100]=.3,[150]=.1,[200]=0}
local function spot(name,parent,curve)
	local pin=Instance.new("Part")
	pin.Name=name
	pin.Anchored=true
	pin.Size=V(.1,.1,.1)
	pin.CanCollide,pin.CanTouch,pin.CanQuery=false,false,false
	pin.CastShadow,pin.Transparency=false,1
	pin.Parent=parent
	local input=node("AudioFader","In",pin)
	local wall=filter("Wall",pin,Enum.AudioFilterType.Lowpass24dB,OPEN,.7)
	local mouth=node("AudioEmitter","Mouth",pin)
	mouth.AudioInteractionGroup=GROUP
	mouth.DistanceAttenuationMode=Enum.DistanceAttenuationMode.Custom
	mouth:SetDistanceAttenuation(curve)
	wire(input,wall,pin)
	wire(wall,mouth,pin)
	return {part=pin,input=input,wall=wall,gain=1,shut=0}
end

function Dread.new(ctx)
	local shared=ctx.shared
	local function open(name)
		local module=shared and (shared.FindFirstChild and shared:FindFirstChild(name) or shared.WaitForChild and shared:WaitForChild(name,10))
		return module and require(module) or nil
	end
	local self=setmetatable({ctx=ctx,rules=open("ClimbRules"),omens=open("ClimbOmens"),clock=0,random=Random.new(),
		alarm=0,alarmUntil=0,hushed=0,hold={},later={},beat=0,lung=0},Dread)
	if self.rules and self.omens then
		ctx.climbDread=self
		ctx.climbHush=0
	else self.rules=nil end
	return self
end

-- Made on the last walk to the lift, as the rest of it is.
local function make(self)
	if self.rack then return end
	local group=node("Folder","BlackoutClimbDread",SoundService)
	local places=node("Folder","BlackoutClimbDread",workspace)
	local out=node("AudioDeviceOutput","Shaft",group)
	out.Player=self.ctx.player
	local guard=node("AudioLimiter","Guard",group)
	guard.MaxLevel=-4
	wire(guard,out,group)
	-- What is all round is dull, and stays under anybody who is talking.
	local wind=filter("Wind",group,Enum.AudioFilterType.Lowpass24dB,820,.6)
	wire(wind,guard,group)
	self.group,self.places=group,places
	self.skull={input=guard,gain=1}
	self.air={input=wind,gain=1}
	-- And a room full of water is not.
	self.room={input=guard,gain=1}
	self.spots={}
	for name,curve in {Above=long,Below=long,Beside=long,Him=near,One=near,Two=near,Three=near,Gate=long} do self.spots[name]=spot(name,places,curve) end
	self.slot=0
	self.rack=Bank.Rack.new(group,{})
	if Reel then self.rack:reel(Reel,Dread.Pools) end
	self.list,self.madeAt,self.fresh={},self.clock,nil
	self.under=node("AudioFader","Under",group)
	self.under.Volume=0
	wire(self.under,guard,group)
	self.tones={}
	for i,row in TONES do
		local s=node("AudioPlayer","Under"..i,group)
		s.AutoLoad,s.Volume,s.Looping=true,row[2],true
		s.Asset=Shop.Coil.asset
		s.PlaybackSpeed=row[1]*period
		s.PlaybackRegion,s.LoopRegion=NumberRange.new(0,1),NumberRange.new(0,period)
		local tone=filter("Tone",s,Enum.AudioFilterType.Lowpass24dB,row[1]*1.35,.8)
		wire(s,tone,s)
		wire(tone,self.under,s)
		self.tones[i]=s
	end
end
-- As ClimbSound does it: the long files have the walk to the lift to come down in.
local function stock(self,count)
	local list=self.list
	if not list then return end
	if self.fresh==nil then
		local due=Reel~=nil and next(Reel.names)~=nil
		self.fresh=due
		for _,name in Dread.Asks do if not self.rack:has(name) then self.fresh=false break end end
		if due and not self.fresh and count<100 and self.clock-self.madeAt<8 then self.fresh=nil return end
		local spared={}
		if self.fresh then for _,key in Dread.Spared do spared[key]=true end end
		for key,copies in Dread.Stock do if not spared[key] then for _=1,copies do table.insert(list,key) end end end
	end
	for _=1,count do
		local key=table.remove(list)
		if not key then self.list=nil return end
		self.rack:add(key)
	end
end
local function strip(self)
	if not self.rack then return end
	self.rack:destroy()
	self.group:Destroy()
	self.places:Destroy()
	self.rack,self.group,self.places,self.spots,self.tones,self.under,self.list=nil,nil,nil,nil,nil,nil,nil
end

-- Making a noise -------------------------------------------------------------------------
local function put(s,at,shut)
	s.part.Position=at
	shut=shut or 0
	if s.shut~=shut then
		s.shut=shut
		s.wall.Frequency=OPEN*(SHUT/OPEN)^shut
	end
	return s
end
-- One of three that go wherever they are wanted.
local function place(self,at,shut)
	self.slot=self.slot%3+1
	return put(self.spots[({"One","Two","Three"})[self.slot]],at,shut)
end
local function after(self,seconds,work,bus) table.insert(self.later,{at=self.clock+seconds,work=work,bus=bus}) end
-- cut is a part of a recording, {from, to}, in seconds of its trim. What is for later waits
-- here and not on a player: there are only a few of each, and ten slaps want six of them.
local function play(self,key,bus,amount,pitch,delay,attack,glide,cut)
	if delay and delay>0 then
		after(self,delay,function() play(self,key,bus,amount,pitch,nil,attack,glide,cut) end,bus)
		return nil
	end
	local clip=Bank.clips[key]
	local voice=self.rack:play(key,bus,amount,pitch,0,attack,glide)
	if not voice then return nil end
	if cut then
		local top=if clip.stop then clip.stop-clip.start else 60
		voice.clip={asset=clip.asset,gain=clip.gain,start=clip.start+min(cut[1],top-.05),stop=clip.start+min(cut[2],top)}
	else voice.clip=clip end
	return voice
end
local function between(self,a,b) return self.random:NextNumber(a,b) end
-- One of the new ones, if it is there. long is how much of it, and then it is any part of it.
local function made(self,key,bus,amount,pitch,delay,attack,long)
	if not self.rack:has(key) then return false end
	if delay and delay>0 then after(self,delay,function() made(self,key,bus,amount,pitch,nil,attack,long) end,bus)
	else self.rack:play(key,bus,amount,pitch or 1,0,attack,nil,if long then "any" else nil,nil,long) end
	return true
end
-- All of that, from one place.
local function still(self,bus,fade)
	for i=#self.later,1,-1 do if self.later[i].bus==bus then table.remove(self.later,i) end end
	self.rack:hush(bus,fade)
end
-- The wrong way round. Nothing here can play a recording backwards, but it can play the
-- end of it, and then what was before that, and so on back to the beginning.
local function backward(self,key,bus,amount,pitch,delay,grains)
	local clip=Bank.clips[key]
	local whole=(clip.stop or clip.start+2)-clip.start
	local n=grains or 7
	local each=whole/n
	for i=1,n do
		local to=whole-(i-1)*each
		play(self,key,bus,amount*(.55+.45*i/n),pitch,(delay or 0)+(i-1)*each/pitch*.86,each/pitch*.45,nil,{max(0,to-each*1.15),to})
	end
end

-- Asks for nothing at all, from now or from a little later.
function Dread:hush(seconds,delay)
	local from=self.clock+(delay or 0)
	table.insert(self.hold,{from=from,to=from+(seconds or .5)})
end
local function unhush(self) table.clear(self.hold) end

-- What there is to be heard of what is seen ------------------------------------------------
-- All four of him, going up wet concrete, from under them to over them.
function Dread:climbing(way,side)
	if not self.rack then return end
	local s=self.spots.Him
	local x=if way=="Slots" then side*11.5 else side*1.5
	local z=if way=="Slots" then 9 else -3
	self.goes={from=V(x,-9,z),to=V(x,17,z),at=self.clock,long=1.3,stop=way=="Stops"}
	put(s,self.rules.Base*self.goes.from,.12)
	-- And when he has gone by there is no more of anything.
	self:hush(.48,1.42)
	if way=="Stops" then
		if made(self,"marsh_past",s,1.2,1,.02,.05,.52) then made(self,"marsh_past",s,1.2,1,1.05,.02,.85) return end
	elseif made(self,"marsh_past",s,1.2,1,.02,.05) then return end
	for i=0,9 do
		local late=if way=="Stops" and i>4 then .55 else 0
		local at=.05+i*.115+late
		play(self,"Slap",s,.8,.46+.03*(i%3),at)
		if i%2==0 then play(self,"Grit",s,.4,.55,at+.03,.02) end
	end
	play(self,"SlapWet",s,.6,.6,.02)
	play(self,"Wheeze3",s,.5,.6,.25,.1)
end
-- A sheet of steel being got through without any hurry. It goes on under the warning that
-- it is a part of, and it is not one of the two that say which side.
function Dread:plate(at,seconds)
	if not self.rack then return end
	local s=place(self,at,.05)
	-- One after another of them, in as long as there is.
	if made(self,"marsh_claws",s,1,clamp(1.8/seconds,.9,1.5),.02,seconds*.15) then return end
	play(self,"DuctPull",s,.75,.42,seconds*.08,seconds*.2)
	play(self,"Tear",s,.26,.3,seconds*.3,seconds*.25,.8)
	play(self,"Crackle",s,.5,.5,seconds*.62)
	play(self,"Grit",s,.4,.5,seconds*.76,.05)
end
function Dread:touch(at)
	if not self.rack then return end
	local s=place(self,at)
	if not made(self,"marsh_palm",s,.6,.8) then play(self,"SlapWet",s,.5,.62) end
end
function Dread:breathe(at)
	if not self.rack then return end
	local s=place(self,at)
	if made(self,"marsh_out",s,.9,1,0,.06) then return end
	play(self,"Spill",s,.8,.66,0,.08)
	play(self,"Wheeze3",s,.34,.5,.05,.12)
end
-- On the top of their own helmet. It has no direction.
function Dread:helmet()
	if not self.rack then return end
	play(self,"Drip1",self.skull,.8,.52)
	play(self,"Tick2",self.skull,.35,.5,.01)
end
-- Something wet, on the floor. It is not water.
function Dread:tick(at) if self.rack then play(self,"Drip1",place(self,at),.55,.46+.05*sin(self.clock*7)) end end
function Dread:hanger(at)
	if not self.rack then return end
	local s=place(self,at)
	if made(self,"place_hanger",s,.45,between(self,.9,1.1),0,.02) then return end
	play(self,"Swing",s,.35,.62)
	play(self,"Squeak1",s,.2,.44,.06)
end
function Dread:hose(at)
	if not self.rack then return end
	local s=place(self,at)
	play(self,"Drag1",s,.9,.62,0,.12)
	play(self,"Splash",s,.4,.5,.1)
	play(self,"Drag1",s,.8,.5,.9,.1)
	play(self,"SlapWet",s,.6,.5,1.7)
end
-- A tube that has gone, and what was under it does not say anything.
function Dread:clack(at)
	if self.rack then play(self,"Tick1",place(self,at),1,.8) end
end
function Dread:lampdown(at)
	if not self.rack then return end
	local s=place(self,at,.1)
	if made(self,"tube_out",s,.55,1,.02) then return end
	play(self,"PowerOut",s,.3,1.7,.4)
	play(self,"Tick1",s,.5,.8,.42)
end
-- She is dead. It is behind the bricks, and in a minute it will come through them.
function Dread:hello(at)
	local voice=self.ctx.voice
	if voice and voice.say then voice:say("echo_her",{mimic=true,takes={"log4"},from=at,keep=3,again=true}) end
end
function Dread:sill(at)
	if not self.rack then return end
	local s=place(self,at)
	play(self,"Nails",s,.45,.42,.1,.1,.8)
	local fingers=self.rack:has("marsh_finger")
	for i=1,5 do
		if fingers then made(self,"marsh_finger",s,.5,1,1.13+.3*i) else play(self,"Pawl",s,.25,.5,1.15+.3*i) end
	end
	play(self,"Nails",s,.6,.6,2.6,.02,.7)
	-- What he says about it is a recording of its own, and ClimbSound has that.
	if fingers then return end
	play(self,"MoanLow",put(self.spots.Below,self.rules.Base*V(0,-30,-2.4),.4),.6,.5,3.2,.2)
end
-- Behind them, by itself. Then it goes back down, and it is a good long way.
function Dread:doors(at)
	if not self.rack then return end
	local s=put(self.spots.Gate,at,.08)
	-- The rollers, the latch just as the leaves meet, and then a motor, a long way in.
	self.homely=made(self,"doors_home",s,.85,1,0,.12)
	if self.homely then return end
	play(self,"GateRun",s,.55,.6,0,.25,1.25,{0,1.7})
	play(self,"Hinge",s,.3,.5,.1,.2)
end
function Dread:latched(at)
	if not self.rack then return end
	local s=put(self.spots.Gate,at,.22)
	if self.homely then self.down=self.clock+1.7 return end
	play(self,"Slam",s,.7,.62)
	play(self,"Pawl",s,.7,.7,.09)
	self.down=self.clock+.9
end

-- Nearly words -----------------------------------------------------------------------------------
-- A mouth is a run of short noises with a tune to it. These are cut out of two people who
-- are only groaning, and put back together the way somebody talks: quick, and down at the
-- end. At the bottom of a shaft nobody could swear that it was not.
local function syllable(self,s,when,seconds,pitch,amount)
	local key=if self.random:NextInteger(1,3)==1 then "MoanLow" else "Moan"
	local clip=Bank.clips[key]
	local whole=clip.stop-clip.start
	local from=between(self,.15,max(.2,whole-seconds*pitch-.15))
	play(self,key,s,amount,pitch,when,.035,.94,{from,from+seconds*pitch})
end
local function sentence(self,s,when,count,key,amount)
	local at=when
	for i=1,count do
		local long=between(self,.10,.21)*(if i==count then 1.7 else 1)
		syllable(self,s,at,long,key*(1.12-.22*i/count+between(self,-.06,.06)),amount*between(self,.7,1))
		-- Two run together, and then there is a gap between words.
		at+=long+(if self.random:NextInteger(1,3)==1 then between(self,.09,.17) else .015)
	end
	return at
end
local TALK={}
-- Somebody telling somebody something. Two of them. Somebody counting, and it is how many
-- times this has been done. And one who only ever says the one thing.
TALK[1]=function(self,s,amount)
	local at=sentence(self,s,0,self.random:NextInteger(6,9),1.02,amount)
	sentence(self,s,at+.5,self.random:NextInteger(4,7),.98,amount)
end
TALK[2]=function(self,s,amount)
	local at=sentence(self,s,0,self.random:NextInteger(4,6),1.05,amount)
	at=sentence(self,s,at+.25,self.random:NextInteger(3,5),.76,amount)
	sentence(self,s,at+.3,self.random:NextInteger(4,6),1.05,amount)
end
TALK[3]=function(self,s,amount)
	for i=1,clamp(self.tries+1,3,9) do syllable(self,s,(i-1)*.52,.2,.9,amount) end
end
TALK[4]=function(self,s,amount)
	for k=0,2 do
		for i,note in {.92,1.08,.84} do syllable(self,s,k*1.35+(i-1)*.23,if i==3 then .34 else .16,note,amount) end
	end
end
function Dread:voices(kind,worse)
	if not self.rack or self.alarm>.3 then return end
	-- Nearer every time.
	local s=put(self.spots.Below,self.rules.Base*V(if kind%2==0 then 3 else -3,-30+17*(worse or 0),-2.6),.42-.16*(worse or 0))
	self.talking=s
	kind=clamp(kind or 1,1,4)
	-- Whoever is counting still has to be put together: it is how many tries there have been.
	-- There is seldom more than a second and a half of it before they stop to listen, so it is
	-- there nearly at once.
	if kind~=3 and made(self,"air_voices",s,1,1,0,.2,4.6) then return end
	TALK[kind](self,s,1.1)
end
function Dread:unvoice()
	if self.rack and self.talking then still(self,self.talking,.05) end
	self.talking=nil
end

-- When ----------------------------------------------------------------------------------------------
local function fact(self,name)
	local value=self.model and self.model:GetAttribute(name)
	if value~=nil then return value end
	local s=self.ctx.state
	local row=s and s.night and s.night.climb
	return if type(row)=="table" then row[name:lower()] else nil
end
-- The set, and which try it is. The news of one can be here before the next frame is.
local function found(self)
	local world=self.ctx.world
	local scene=world:FindFirstChild("Scenery")
	self.model=scene and scene:FindFirstChild("Climb")
	local pretend=world:GetAttribute("ClimbTry")
	self.tries=if type(pretend)=="number" then pretend else tonumber(fact(self,"Tries")) or 0
end
local function heed(self,seconds) self.alarmUntil=max(self.alarmUntil,self.clock+seconds) end
local function standing(self)
	local n=0
	for _,p in self.ctx.state.crew or {} do if p.connected~=false and p.life=="Up" then n+=1 end end
	return max(1,n)
end
local function plan(self)
	local haunt=self.ctx.climbHaunt
	if haunt and haunt.plan and haunt.plan.try==self.tries then return haunt.plan end
	local s,me=self.ctx.state,self.ctx.me
	return self.omens.plan(s.night and s.night.omens or 0,self.tries,me and me.slot or 1)
end

-- It goes a good deal further than a jaw does, and it cracks, and then there are words in it.
-- It opens once, however often they give him a reason to.
local function jaws(self)
	if self.jawed or not self.echoAt or self.clock<self.echoAt-.4 then return end
	self.jawed=true
	local head=self.ctx.hunterHeads and self.ctx.hunterHeads[1]
	made(self,"marsh_jaw",place(self,if typeof(head)=="CFrame" then head.Position else self.rules.world(V(0,3.4,2))),1.2,1)
end
-- With his own mouth, and somebody else's voice. It is the last thing Dispatch will say to
-- them, and they are going to hear him say it.
local function echo(self)
	local voice=self.ctx.voice
	self.echoAt=nil
	self.told=true
	if not voice or not voice.say then return end
	local head=self.ctx.hunterHeads and self.ctx.hunterHeads[1]
	local at=if typeof(head)=="CFrame" then head.Position else self.rules.world(V(0,3.4,2))
	if voice:say("echo_see",{mimic=true,takes={"climb_see"},from=at,keep=2.5,again=true})==false then return end
	self.speaks=self.clock+3.6
end
local enter={}
function enter.Jolt(self,old)
	self.told,self.echoAt,self.speaks,self.clamber,self.dived,self.goes,self.down,self.jawed=nil,nil,nil,0,nil,nil,nil,nil
	unhush(self)
	table.clear(self.later)
	self.rack:silence()
	-- Only for somebody who has been here since it went dark.
	if self.since>.4 then return end
	local first=self.tries==0
	local when=if first then 1.72 else .5
	self:hush(if first then .62 else .56,when-.12)
	after(self,when,function()
		local camera=workspace.CurrentCamera
		if not camera then return end
		local s=place(self,camera.CFrame*plan(self).breath)
		if made(self,"marsh_out",s,1.1,.9,0,.04) then
			if not first then made(self,"marsh_joint",s,.4,.8,1.5) end
			return
		end
		play(self,"Spill",s,1,.6,0,.05)
		play(self,"Wheeze3",s,.5,.48,.04,.1)
		if not first then play(self,"Tick1",s,.4,.5,.5) end
	end)
end
function enter.Rise(self)
	if fact(self,"Next")=="Pull" then
		-- That was it, they think. A long way under them he says something, and there is
		-- something over them that says it back.
		local below=put(self.spots.Below,self.rules.Base*V(0,-44,-2.5),.35)
		-- Nothing answers it yet. That is for when he has gone down there for good. It is when he
		-- has done screaming at the gate, and not if Dispatch is just saying that he can hear
		-- nothing.
		if self.rack:has("marsh_call") then
			after(self,1.7,function()
				local voice=self.ctx.voice
				-- And he is off it before there is a hand on the sill.
				if self.stage=="Rise" and not (voice and voice.speaking) then self.rack:play("marsh_call",below,1.2,.95,0,.2,nil,nil,nil,2.2) end
			end,below)
			return
		end
		local above=put(self.spots.Above,self.rules.Base*V(-3,34,-2.5),.35)
		play(self,"MoanGate",below,1,.36,.7,.3,.85)
		backward(self,"MoanLow",above,.55,.5,2,6)
	end
end
function enter.Jam(self)
	still(self,self.spots.Below,.05)
	self:hush(1.05)
	-- All of the hangers on that floor were moving when it stopped.
	after(self,.55,function()
		local s=put(self.spots.Beside,self.rules.Base*V(-15,7,-26),.2)
		if made(self,"place_hangers",s,.7,1) then return end
		for i=0,8 do
			play(self,"Swing",s,.42-.035*i,.5+.06*(i%3),i*.17)
			if i%3==0 then play(self,"Squeak1",s,.2,.36+.05*i,.05+i*.17) end
		end
	end)
end
function enter.Fall(self)
	-- All of them, on one note.
	local s=put(self.spots.Beside,self.rules.Base*V(0,-6,-3),.05)
	play(self,"Moan",s,.9,1.02,.02,.05)
	play(self,"MoanGate",s,.8,1.02,.02,.06)
	play(self,"Moan",s,.7,.77,.04,.06)
	play(self,"Choir",s,.9,.9,0,.1)
	after(self,.46,function()
		table.clear(self.later)
		self.rack:silence()
	end)
	self:hush(1,.46)
end
function enter.Dawn(self)
	for _,s in self.spots do self.rack:hush(s,.3) end
	self.rack:drain(6)
	table.clear(self.later)
	unhush(self)
end
local function turn(self,stage,late)
	if stage==self.stage then return end
	local old=self.stage
	self.stage,self.since=stage,late or 0
	self.nextOne=self.clock+between(self,1.5,3)
	self.recent=nil
	if stage~="Pull" then self.echoAt=nil end
	if enter[stage] then enter[stage](self,old) end
end

local act={}
function act.ClimbStage(self,_,stage) turn(self,stage) end
function act.ClimbWarn(self,_,name)
	local long=self.rules.by(self.rules.Warn,standing(self))*self.rules.ease(self.tries)
	heed(self,long+.3)
	self:unvoice()
	-- Everything stops, but for the fist that is on the other side of it.
	if name=="ClimbHatch" then self:hush(self.omens.Hush+.04,max(0,long-self.omens.Hush)) end
end
function act.ClimbBreak(self) heed(self,1) unhush(self) end
function act.ClimbLure(self) unhush(self) end
function act.ClimbSnap(self) heed(self,1.2) end
function act.ClimbArm(self) heed(self,self.rules.ArmWind+.3) end
function act.ClimbRelease(self)
	unhush(self)
	heed(self,.6)
end
function act.ClimbBurst(self) heed(self,2) self.burst=self.clock end
function act.ClimbClamber(self,_,detail)
	self.clamber=clamp(floor(tonumber(detail) or 1),1,3)
	heed(self,1)
	unhush(self)
	if self.clamber==3 and not self.told then self.echoAt=self.clock+.8 end
end
function act.ClimbBand(self)
	-- They were quick. He is only half way in, and he has seen who it is.
	if self.clamber>=2 and not self.told and not self.echoAt then self.echoAt=self.clock+.45 end
end
function act.ClimbThrown(self) self.echoAt=nil end
function act.ClimbDive(self)
	self.dived,self.echoAt,self.speaks=self.clock,nil,nil
	-- Later, and only just: palms, a long way down, and not so far as they were.
	self.nextPalm=self.clock+5
	if self.rack:has("marsh_back") then
		-- Not before he has got to the bottom, and that has been answered, from over them.
		self.nextPalm=self.clock+9.6
		after(self,7.1,function()
			if self.stage~="Pull" then return end
			made(self,"marsh_back",put(self.spots.Above,self.rules.Base*V(-3,40,-2.5),.25),1.1,.95,0,.1)
		end)
	end
end

function Dread:cue(kind,pos,detail,epoch)
	if not self.rules or kind:sub(1,5)~="Climb" then return end
	local s=self.ctx.state
	if not s or epoch and s.epoch and epoch<s.epoch or s.phase~="Active" or not self.rack then return end
	stock(self,1000)
	found(self)
	if act[kind] then act[kind](self,pos,if detail~=nil then tostring(detail) else nil) end
end

-- What goes on ----------------------------------------------------------------------------------------
local function lever(self)
	-- Its hand is still on it, and so is theirs. From half way down there is no other sound.
	if self.stage~="Halt" or self.burst then return end
	local hands=self.ctx.haulView
	local row=hands and hands.ids and hands.ids.ClimbRelease
	local at=row and row.at
	if not at then
		local folder=self.ctx.world:FindFirstChild("Handles")
		local h=folder and folder:FindFirstChild("ClimbRelease")
		at=h and h:GetAttribute("At")
	end
	-- And on, when it is down, until there is word of it from the wall.
	if at and at>.3 and (at<1 or self.pulled) then
		self.pulled=self.pulled or self.clock
		if self.clock-self.pulled<2 then self:hush(.12) end
	else self.pulled=nil end
end
local function room(self)
	local list=Dread.Places[IN[self.stage] or ""]
	if not list or self.clock<(self.nextOne or 0) then return end
	local quiet=self.alarm<.25 and self.hushed<.1 and not (self.ctx.voice and (self.ctx.voice.duck or 0)>.3)
	-- From when he is through the wall there is him, and there is the gate.
	if not quiet or self.burst or self.stage=="Pull" and not self.dived then self.nextOne=self.clock+.8 return end
	local i=self.random:NextInteger(1,#list)
	if i==self.recent then i=i%#list+1 end
	self.recent=i
	local worse=min(1,self.tries/9)
	self.nextOne=self.clock+between(self,4.5,8)*(1-.4*worse)
	local row=list[i]
	local side=if self.random:NextInteger(1,2)==1 then 1 else -1
	local at=if row[2]=="Above" then V(side*between(self,2,9),between(self,22,40),between(self,-3,16))
		elseif row[2]=="Below" then V(side*between(self,0,6),-between(self,20,44)+12*worse,-2.5)
		else V(side*12,between(self,-4,14),between(self,-2,16))
	if self.stage=="Halt" then
		at=if row[2]=="Above" then V(side*between(self,8,20),9,-between(self,16,70)) else V(side*between(self,14,24),between(self,1,6),-between(self,30,90))
	end
	local s=put(self.spots[row[2]],self.rules.Base*at,row[6])
	local new=instead[row[1]]
	if new and made(self,new[1],s,new[2]*between(self,.8,1.05),new[3],0,row[5],new[4]) then return end
	play(self,row[1],s,row[3]*between(self,.8,1.05),row[4]*between(self,.92,1.08),0,row[5])
end
-- He went a long way after it. He is coming back up.
local function returning(self)
	if self.stage~="Pull" or not self.dived or not self.nextPalm or self.clock<self.nextPalm then return end
	local t=self.clock-self.dived
	local deep=max(26,120-8*t)
	self.nextPalm=self.clock+max(.34,.62-.02*t)
	local s=put(self.spots.Below,self.rules.Base*V(0,-deep,-2.6),clamp(deep/160,.2,.7))
	if made(self,"marsh_palm",s,.9*smooth(t,9,14),.7) then return end
	play(self,"Slap",s,.7*smooth(t,5,11),.44+.03*sin(t*9))
end
-- The strips across both of the lanes, and whoever goes through them. That is as good as a
-- bell on a cat: the second time, it may not be one of them.
local CURTAIN,WIDE=-17.835,{-19.2,-10.8,10.8,19.2}
local function curtain(self)
	local models=self.ctx.climbModels
	if self.stage~="Halt" or not models or not models.strips or not self.rack:has("place_curtain") then self.sides=nil return end
	local sides=self.sides or {}
	self.sides=sides
	local function by(who,root)
		if not root then return end
		local at=self.rules.Base:PointToObjectSpace(root.Position)
		local was,side=sides[who],at.Z<CURTAIN
		sides[who]=side
		if was==nil or was==side or not (at.X>WIDE[1] and at.X<WIDE[2] or at.X>WIDE[3] and at.X<WIDE[4]) then return end
		made(self,"place_curtain",place(self,self.rules.Base*V(at.X,4.6,CURTAIN)),.8,between(self,.94,1.08),0,.02)
	end
	local players=game:GetService("Players")
	for _,player in if players.GetPlayers then players:GetPlayers() else {} do
		by(player,player.Character and player.Character:FindFirstChild("HumanoidRootPart"))
	end
	local him=self.ctx.world:FindFirstChild("Crawler")
	by("him",him and him:FindFirstChild("Root"))
end
local function sink(self)
	if not self.sounding then return end
	self.sounding=false
	self.under.Volume=0
	for _,s in self.tones do s:Stop() end
end
local function beds(self,dt)
	local row=Dread.Beds[self.stage or ""] or Dread.Beds.Dawn
	local back=(1-self.hushed)*(1-.72*self.alarm)
	local height=tonumber(fact(self,"Height")) or 0
	local worse=min(1,self.tries/9)
	-- It is there for some time before anybody could say so.
	local up=smooth(self.since,.5,9)
	-- Two beats and a rest, and it is not theirs.
	self.beat+=dt*(.78+.3*height+.2*worse)
	local b=self.beat%1
	local throb=exp(-b*9)+.7*exp(-max(0,b-.28)*10)*(if b>.28 then 1 else 0)
	local under=if self.stage then row[1]*(.35+.65*up)*(.22+.78*min(1,throb)) else 0
	-- The first of them in a night is longer than the rest (Climb), and it goes quiet at the end.
	local rising=self.since-max(0,(tonumber(fact(self,"Whole")) or 0)-self.rules.Rise)
	if self.stage=="Rise" then under*=1-smooth(rising,2.2,2.7) end
	local taped=self.rack:has("fear_low")
	if taped then
		-- Blood in somebody's ears. It has a beat of its own, and that is not theirs either.
		local low=if self.stage then row[1]*(.35+.65*up)*back*(if self.stage=="Rise" then 1-smooth(rising,2.2,2.7) else 1) else 0
		self.rack:bed("ears",self.air,low,.9+.25*height+.15*worse,if self.hushed>.4 then 30 else 9,nil,"fear_low")
		under=0
	end
	local want=under*back*self.fx
	self.low=(self.low or 0)+(want-(self.low or 0))*(1-exp(-dt*26))
	if self.low<.004 and want<=0 then
		sink(self)
	else
		if not self.sounding then
			self.sounding=true
			for _,s in self.tones do
				s.TimePosition=0
				s:Play()
			end
		end
		local v=floor(clamp(self.low*1.6,0,3)*200+.5)/200
		if self.under.Volume~=v then self.under.Volume=v end
	end
	-- In, and out. Slower than anybody, and it gets shallower the further up they are.
	self.lung+=dt/(6.4-1.6*height-.8*worse)
	local l=self.lung%1
	local breath=if l<.42 then sin(l/.42*pi*.5)^2 else cos((l-.42)/.58*pi*.5)^2
	local rack=self.rack
	if rack:has("air_shaft") then rack:bed("draught",self.air,row[2]*(.12+.88*breath)*back,.9+.06*breath,if self.hushed>.4 then 30 else 7,nil,"air_shaft")
	else rack:bed("PumpLow",self.air,row[2]*(.12+.88*breath)*back,.40+.05*breath,if self.hushed>.4 then 30 else 7,3) end
	if rack:has("air_ward") then rack:bed("ward",self.room,row[3]*.8*back,1,if self.hushed>.4 then 30 else 1.6,nil,"air_ward")
	else
		rack:bed("Hollow",self.air,row[3]*.5*back,.46,if self.hushed>.4 then 30 else 1.6)
		rack:bed("Eerie",self.air,row[3]*.55*(.6+.4*sin(self.clock*.21))*back,.3,if self.hushed>.4 then 30 else 1.2,8)
	end
	-- And in the end, going home without them.
	local gone=if self.down then self.clock-self.down else -1
	local going=if gone>0 and gone<9 then .34*smooth(gone,0,1.2)*(1-smooth(gone,3,8)) else 0
	if rack:has("lift_motor") then rack:bed("down",self.spots and self.spots.Gate or self.air,going*1.5,.7-.025*max(0,gone),4,nil,"lift_motor")
	else rack:bed("Motor2",self.spots and self.spots.Gate or self.air,going,.5-.02*max(0,gone),4,1) end
end
-- His mouth goes when the band does. It has nothing to do with what is coming out of it.
local function jaw(self,dt)
	local ctx=self.ctx
	if not self.speaks or self.clock>self.speaks then
		ctx.climbJaw=nil
		self.speaks=nil
		return
	end
	local ticks=ctx.climbTick
	if ticks and ticks~=self.ticks then self.ticks,self.snapAt=ticks,self.clock
	elseif not ticks and self.clock-(self.snapAt or -9)>=.2 then self.snapAt=self.clock end
	local t=self.clock-(self.snapAt or -9)
	ctx.climbJaw=if t<.045 then t/.045 else max(0,1-(t-.045)/.13)
end

function Dread:levels(dt)
	local ctx=self.ctx
	local set,me=ctx.settings,ctx.me
	local duck=clamp(ctx.voice and ctx.voice.duck or 0,0,1)
	local wrong=self.stage=="Roof" and tostring(fact(self,"Broken") or "")~=""
	local want=if wrong or self.clock<self.alarmUntil then 1 else 0
	self.alarm+=(want-self.alarm)*(1-exp(-dt*(if want>self.alarm then 20 else 1.6)))
	local heard=1
	if me and me.fatalAt then heard=smooth(me.fatalAt-ctx.now(),.17,.62)
	elseif me and me.death then heard=if ctx.watching then .53 else 0 end
	-- Down at once, and back a good deal slower.
	local hush=0
	for i=#self.hold,1,-1 do
		local row=self.hold[i]
		if self.clock>=row.to then table.remove(self.hold,i) elseif self.clock>=row.from then hush=1 end
	end
	self.hushed+=(hush-self.hushed)*(1-exp(-dt*(if hush>self.hushed then 48 else 5)))
	if self.hushed<.01 and hush==0 then self.hushed=0 end
	ctx.climbHush=self.hushed
	self.fx=(set.ambience or 1)*heard*(1-.55*duck)
	local fx=(set.effects or 1)*heard*(1-.55*duck)
	self.air.gain,self.room.gain,self.skull.gain=self.fx,self.fx,fx
	-- What has been begun is let finish, a long way back.
	local back=1-.6*self.alarm
	for _,s in self.spots do s.gain=fx*back end
end

function Dread:step(dt)
	if not self.rules then return end
	dt=clamp(dt,0,.25)
	self.clock+=dt
	local ctx=self.ctx
	local s,me=ctx.state,ctx.me
	if not s then return end
	local phase=s.phase
	local act6=s.night and (s.night.act or 1)>=6
	if phase=="Active" and act6 then
		make(self)
		stock(self,if self.stage then 1000 else 4)
	elseif phase=="Lobby" then strip(self) end
	if not self.rack then return end
	if s.paused then
		if not self.held then
			self.held=true
			self.rack:silence()
			table.clear(self.later)
			self.low=0
			sink(self)
			ctx.climbHush=0
		end
		return
	end
	self.held=nil
	found(self)
	if s.epoch~=self.epoch then self.epoch,self.stage,self.burst=s.epoch,nil,nil end
	local share=ctx.climb
	local on=phase=="Active" and me~=nil and not me.rejoining and (share==nil or share.on)
	if on then
		local told=fact(self,"Stage")
		if told=="" or told=="Fall" and not self.stage then told=nil end
		if told and told~=self.stage then
			local began=self.model and self.model:GetAttribute("Began")
			if told~=self.seen or self.stage==nil then turn(self,told,if began then max(0,workspace:GetServerTimeNow()-began) else nil) end
		end
		self.seen=told
	elseif self.stage and not (phase=="Won" and self.stage=="Dawn") then
		self.stage,self.seen=nil,nil
		unhush(self)
		table.clear(self.later)
		for _,q in self.spots do self.rack:hush(q,.12) end
		self.rack:drain(14)
	end
	self.since=(self.since or 0)+dt
	if self.stage~="Halt" then self.burst=nil end
	self:levels(dt)
	local i=1
	while i<=#self.later do
		local row=self.later[i]
		if self.clock>=row.at then
			table.remove(self.later,i)
			row.work()
		else i+=1 end
	end
	if self.stage then
		jaws(self)
		if self.echoAt and self.clock>=self.echoAt then echo(self) end
		-- Half a second before all of him is in here.
		if self.stage=="Pull" and self.clamber==2 and not self.dived and not self.stopped
			and self.since>=self.rules.Climbing*self.rules.ease(self.tries)-self.omens.Hush then
			self.stopped=true
			self:hush(self.omens.Hush+.25)
		elseif self.stage~="Pull" then self.stopped=nil end
		lever(self)
		room(self)
		curtain(self)
		returning(self)
		local goes=self.goes
		if goes then
			local t=self.clock-goes.at
			if goes.stop and t>.5 then t=max(.5,t-.5) end
			put(self.spots.Him,self.rules.Base*goes.from:Lerp(goes.to,clamp(t/goes.long,0,1)),.12)
			if t>goes.long then self.goes=nil end
		end
	end
	beds(self,dt)
	jaw(self,dt)
	self.rack:step(dt)
end

function Dread:destroy()
	strip(self)
	local ctx=self.ctx
	if ctx.climbDread==self then ctx.climbDread,ctx.climbHush,ctx.climbJaw=nil,nil,nil end
end
Dread.Talk=TALK
return Dread
