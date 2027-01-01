--!nonstrict
-- The switch on the front of the field regulator, as somebody sees and hears it. The engine
-- runs and lights nothing. Two small red lamps swell and sink with it, and while they burn
-- it roars and a bar lies across the blade. It is not dangerous to look round: whatever is
-- in the room is lit by the same two lamps. src/server/Knife.luau has the rules, and says on
-- the model what the lamps are doing, from when, and until when.
--
--   View.glow(phase,from,till,now,soft)   how bright they are, 0 to 1
--   View.bar(phase,from,now,soft)         how far the bar is up, 0 to 1
--
-- The blade itself goes with the hand that is on it, and that is HaulView's. NightView runs
-- this: new(ctx), step, cue and destroy.
local Bank=require(script.Parent.DreadBank)
local View={}
View.__index=View
local V,C,RGB,M=Vector3.new,CFrame.new,Color3.fromRGB,Enum.Material
local clamp,exp,min,max,abs,sin,pi=math.clamp,math.exp,math.min,math.max,math.abs,math.sin,math.pi
local ROOM="L03"
local AT=V(68.5,8.9,-86.75)
local ENGINE=V(82.6,10.2,-104.4)
local RED,COAL,HOT=RGB(214,42,24),RGB(46,14,11),RGB(255,92,58)
local ARC=RGB(196,214,255)
-- What throws the light into the room, and what is left of it on the slate itself. From the
-- wheel both are behind you, so what you see first is your own shadow on the wheel.
local THROW={at=V(68.5,10.4,-87.3),to=V(69.4,7.2,-112),power=2.1,range=48,angle=128}
local NEARBY={power=.85,range=8.5}
local NEAR,GONE=100,124
-- A bar of steel: how long it falls, and how long it is on its way up.
local FALL,LIFT=.12,.34
local FADE,REST=1.6,1.3

local function ease(t) t=clamp(t,0,1) return t*t*(3-2*t) end
function View.glow(phase,from,till,now,soft)
	if phase=="In" then return .55*(1-ease((now-from)/FADE)) end
	if phase~="Bright" then return 0 end
	local u=clamp((now-from)/max(.1,till-from),0,1)
	-- With reduced motion it only comes and goes. Nobody has to look away from that.
	if soft then return .7*sin(pi*u) end
	return ease(u/.32)*(1-ease((u-.70)/.30))
end
function View.bar(phase,from,now,soft)
	if phase=="Off" then return 0 end
	local t=max(0,now-from)
	-- It has done what it is for, and lies where it lay.
	if phase=="In" then return 1-ease((t-REST)/.4) end
	if phase=="Bright" then
		local u=min(1,t/(if soft then FALL*2.5 else FALL))
		return 1-u*u
	end
	return ease(t/LIFT)
end

local function node(kind,name,parent)
	local n=Instance.new(kind)
	n.Name,n.Parent=name,parent
	return n
end
local function part(parent,name,cf)
	local p=Instance.new("Part")
	p.Name,p.Size,p.CFrame,p.Transparency=name,V(.1,.1,.1),cf,1
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	p.Parent=parent
	return p
end
local function wire(from,to,parent)
	local w=node("Wire","Feed",parent)
	w.SourceInstance,w.TargetInstance=from,to
end
local CLEAR,WALLED=20000,560
local function throat(folder,at,curve)
	local pin=part(folder,"Switch outlet",C(at))
	local input=node("AudioFader","In",pin)
	local wall=node("AudioFilter","Wall",pin)
	wall.FilterType,wall.Frequency,wall.Q=Enum.AudioFilterType.Lowpass24dB,CLEAR,.7
	local mouth=node("AudioEmitter","Out",pin)
	mouth.AudioInteractionGroup="Blackout.S01"
	mouth.DistanceAttenuationMode=Enum.DistanceAttenuationMode.Custom
	mouth:SetDistanceAttenuation(curve)
	wire(input,wall,pin)
	wire(wall,mouth,pin)
	return {input=input,gain=1,wall=wall}
end

function View.new(ctx)
	return setmetatable({ctx=ctx,clock=0,level=0,phase=nil},View)
end
local function build(self,model)
	local folder=Instance.new("Folder")
	folder.Name="BlackoutSwitch"
	folder.Parent=workspace
	self.folder,self.model=folder,model
	self.lamps={}
	for i=1,2 do
		local lamp=model:FindFirstChild("Lamp"..i)
		local glass=lamp and lamp:FindFirstChild("Glass")
		if not glass then continue end
		local at=part(folder,"Lamp",glass.CFrame+V(0,0,-.3))
		local light=node("PointLight","Lamp",nil)
		light.Color,light.Range,light.Brightness,light.Enabled,light.Shadows=RED,NEARBY.range,0,false,false
		light.Parent=at
		table.insert(self.lamps,{glass=glass,light=light})
	end
	local throw=part(folder,"Throw",CFrame.lookAt(THROW.at,THROW.to))
	local light=node("SpotLight","Throw",nil)
	light.Color,light.Range,light.Angle,light.Face=RED,THROW.range,THROW.angle,Enum.NormalId.Front
	light.Brightness,light.Enabled,light.Shadows=0,false,true
	-- As much as the last of the lamps that burned with the wheel. There is only the one.
	light:SetAttribute("RoomPriority",36)
	light.Parent=throw
	self.throw=light
	self.steel=model:FindFirstChild("Bar")
	self.home,self.rise=self.steel and self.steel:GetAttribute("Home"),self.steel and self.steel:GetAttribute("Rise") or 1.5
	self.plate=throat(folder,AT,{[0]=1,[30]=.95,[50]=.6,[90]=.2,[130]=0})
	self.engine=throat(folder,ENGINE,{[0]=1,[40]=.9,[70]=.42,[110]=.12,[140]=0})
	self.rack=Bank.Rack.new(folder,{WheelRun=1,WheelTop=1,WheelLow=1,Plate1=3,Plate2=2,Slam=2,Pawl=2,Creak=1,Static=2,Boom1=1,PowerOut=1,Tock=2,SlapWet=3})
end
local function away(self)
	if self.steel and self.home and self.steel.Parent then self.steel:PivotTo(self.home) end
	for _,lamp in self.lamps or {} do
		if lamp.glass.Parent then lamp.glass.Color,lamp.glass.Material=COAL,M.SmoothPlastic end
	end
	if self.rack then self.rack:destroy() end
	if self.folder then self.folder:Destroy() end
	self.folder,self.rack,self.model,self.lamps,self.throw,self.steel,self.jet,self.flash,self.shown,self.raised=nil,nil,nil,nil,nil,nil,nil,nil,nil,nil
	self.phase,self.level=nil,0
end

-- The arc, where the jaws are. Once, and it goes out of it like a coal does.
local function strike(self)
	local spot=part(self.folder,"Jaws",C(67.3,7.85,-87.1))
	local jet=node("ParticleEmitter","Sparks",nil)
	jet.Enabled,jet.Rate=false,0
	jet.Texture="rbxasset://textures/particles/sparkles_main.dds"
	jet.Color=ColorSequence.new(RGB(255,226,170),RGB(232,96,34))
	jet.Size=NumberSequence.new(.09,.02)
	jet.Lifetime,jet.Speed=NumberRange.new(.2,.8),NumberRange.new(5,14)
	jet.EmissionDirection,jet.SpreadAngle=Enum.NormalId.Front,Vector2.new(62,62)
	jet.Acceleration,jet.Drag=V(0,-28,0),1.2
	jet.LightEmission,jet.LightInfluence=1,0
	jet.Parent=spot
	jet:Emit(if self.ctx.settings.reduced then 8 else 46)
	if self.ctx.settings.reduced then return end
	local light=node("PointLight","Arc",nil)
	light.Color,light.Range,light.Brightness,light.Shadows=ARC,26,3.4,false
	light.Parent=spot
	self.flash={light=light,at=self.clock}
end

local function lights(self,k,power)
	local ctx=self.ctx
	local gain=ctx.lights and ctx.lights.gain and ctx.lights.gain() or 1
	if self.shown and abs(self.shown-k)<.004 and (k>0)==(self.shown>0) and self.gain==gain and self.power==power then return end
	self.shown,self.gain,self.power=k,gain,power
	local on=k>.004
	for _,lamp in self.lamps do
		lamp.light.Brightness=NEARBY.power*k*power*gain
		if lamp.light.Enabled~=on then lamp.light.Enabled=on end
		if not lamp.glass.Parent then continue end
		lamp.glass.Color=COAL:Lerp(if k>.6 then RED:Lerp(HOT,(k-.6)*1.6*min(1,power/1.5)) else RED,min(1,k*1.5))
		local stuff=if on then M.Neon else M.SmoothPlastic
		if lamp.glass.Material~=stuff then lamp.glass.Material=stuff end
	end
	self.throw.Brightness=THROW.power*k*power*gain
	if self.throw.Enabled~=on then self.throw.Enabled=on end
end

-- What it says as it changes. The one that matters is the one that comes with the dark: from
-- then on it goes.
local function changed(self,phase,power)
	local bus,rack=self.plate,self.rack
	if phase=="Bright" then
		rack:play("Plate1",bus,.95*power,.78,FALL*.8)
		rack:play("Slam",bus,.55*power,1.25,FALL*.8)
		rack:play("Tock",bus,.6*power,.5,FALL*.8)
	elseif phase=="Dark" then
		rack:play("Pawl",bus,.75*power,.66,.02)
		rack:play("Creak",bus,.24*power,1.35,.02)
		rack:play("Tock",bus,.5*power,.72,LIFT)
	end
end

function View:step(dt)
	dt=clamp(dt,0,.25)
	self.clock+=dt
	local ctx=self.ctx
	local s,me=ctx.state,ctx.me
	local night=s and s.night
	local camera=workspace.CurrentCamera
	local live=night and me and camera and s.phase=="Active" and not night.climb and not (ctx.climb and ctx.climb.on)
	local far=if live then (camera.CFrame.Position-AT).Magnitude else math.huge
	local model=live and far<GONE and ctx.world.Scenery:FindFirstChild("Knife")
	local phase=model and model:GetAttribute("Phase") or "Off"
	-- With the lights on, or before the engine runs, it is a switch on a wall.
	local over=phase=="Off" or phase=="In" and ctx.now()-(model:GetAttribute("From") or 0)>FADE+3
	if not model or self.model and self.model~=model or over then
		if self.folder then away(self) end
		return
	end
	if not self.folder then
		if far>NEAR then return end
		build(self,model)
	end
	local now=ctx.now()
	local from,till=model:GetAttribute("From") or 0,model:GetAttribute("Till") or 0
	local power=model:GetAttribute("Power") or 1
	local soft=ctx.settings.reduced
	if phase~=self.phase or phase~="In" and from~=self.from then
		-- Nobody hears one that fell before they came in.
		if self.phase and now-from<.6 then changed(self,phase,power) end
		self.phase,self.from=phase,from
	end
	local k=View.glow(phase,from,till,now,soft)
	lights(self,k,power)
	local up=View.bar(phase,from,now,soft)
	if self.steel and self.home and (not self.raised or abs(up-self.raised)>.002) then
		self.raised=up
		self.steel:PivotTo(self.home*C(0,self.rise*up,0))
	end
	-- The engine. In the bright there is nothing else to be heard, and he does not either.
	local want=if phase=="Bright" then 1 elseif phase=="Dark" then 0 else .4*(1-ease((now-from)/FADE))
	if s.paused then want=0 end
	self.level+=(want-self.level)*(1-exp(-dt*(if want>self.level then 5.5 else 7)))
	if self.level<.003 then self.level=0 end
	local roar,rack=self.level,self.rack
	rack:bed("WheelLow",self.engine,(.18+.95*roar),.62+.22*roar,12)
	rack:bed("WheelRun",self.engine,(.05+.85*roar),.60+.24*roar,12)
	rack:bed("WheelTop",self.engine,.55*roar,.52+.26*roar,12)
	if self.flash then
		local u=(self.clock-self.flash.at)/.42
		self.flash.light.Brightness=3.4*(1-ease(u))
		if u>=1 then self.flash.light.Enabled=false self.flash=nil end
	end
	local wall=if me.room==ROOM or far<30 then CLEAR else WALLED
	for _,bus in {self.plate,self.engine} do
		bus.gain=(ctx.settings.effects or 1)*(if ctx.soundWarning then .4 else 1)
		if bus.wall.Frequency~=wall then bus.wall.Frequency=wall end
	end
	rack:step(dt)
end

-- Told at once ------------------------------------------------------------------------------------
local cues={}
local function home(self,much)
	local bus,rack=self.plate,self.rack
	rack:play("Slam",bus,1.5*much,.8)
	rack:play("Plate2",bus,1.4*much,.56,.01)
	rack:play("Static",bus,1.1*much,.72,.01)
	rack:play("PowerOut",bus,.7*much,1.5,.05,.2,1.5)
	rack:play("Boom1",bus,.9*much,.8,.04)
	strike(self)
	local eye,me=self.ctx.eye,self.ctx.me
	if eye and eye.shake and not self.ctx.settings.reduced and me and me.room==ROOM then eye:shake(.55,.5) end
end
function cues.KnifeIn(self) home(self,1) end
-- By its own weight, with nobody near it.
function cues.KnifeFall(self)
	self.rack:play("Creak",self.plate,.9,.6)
	home(self,1.15)
end
-- It is beside their head, and it listens. What it does with that nose they have heard before.
function cues.KnifeEar(self,pos)
	local dread=self.ctx.dread
	if dread and dread.foley and pos then dread:foley("Sniff",pos,.55,.78,.15) end
end
-- He has had all the light that he can take. Every lamp goes down for as long as it takes
-- him to be somewhere else.
function cues.KnifeGone(self,pos)
	local room=self.ctx.roomLight
	local me=self.ctx.me
	if me and me.room==ROOM and room and room.kit and room.kit.dip then room.kit:dip(.55,.97) end
	-- And the torch of whoever drove him off. It is the one time that it goes with the rest.
	if me and me.room==ROOM and self.ctx.torch and self.ctx.torch.cut then self.ctx.torch:cut(.5) end
	local dread=self.ctx.dread
	if not dread or not dread.foley or not pos then return end
	local listener=self.ctx.watching or me
	if listener then
		dread.knifeGone={pos=pos,start=dread.clock,index=0,folder=self.folder,slot=listener.slot,session=listener.session}
	end
	dread:foley("Bones",pos,.5,.6)
end
function View:cue(kind,pos,_,epoch)
	local work=cues[kind]
	local s=self.ctx.state
	if not work or not self.folder or not s or epoch and s.epoch and epoch<s.epoch then return end
	work(self,pos)
end

function View:destroy() away(self) end
return View
