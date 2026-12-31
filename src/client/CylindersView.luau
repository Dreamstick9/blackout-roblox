--!nonstrict
-- The three beats of the engine, and the one of them that somebody left open.
--
-- While the wheel is turned each cylinder thumps once in every round, low, middle and high,
-- and after the third there is nothing until it begins again. That is all there is to count,
-- and nobody says so. Where in the round it is comes from FlywheelView (ctx.engine), because
-- his steps wait for the same silence. src/server/Cylinders.luau has the rules.
--
-- One that is open does not thump. It spits: high and thin where the others are low, a puff
-- of dust stands over its lid, and the needle of the second dial jumps and falls back. With
-- nobody on the wheel it is quiet, and a little dust still goes up out of it, so whoever has
-- walked over there can see which. A pipe goes from each lid down to its own lever.
--
-- Plain parts, one model a lid, so that a sculpted one can take its place: CylinderCap1 to 3.
-- NightView runs this: new(ctx), step, cue and destroy.
local Bank=require(script.Parent.DreadBank)
local View={}
View.__index=View
local V,C,A,RGB,M=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB,Enum.Material
local UP=Vector3.yAxis
local floor,exp,clamp,abs,min,pi=math.floor,math.exp,math.clamp,math.abs,math.min,math.pi
local ROOM="L03"
local LIDS={V(82.33,12.22,-108.9),V(83.32,12.22,-108.9),V(84.3,12.22,-108.9)}
-- Where in the round each of them is, and how high it sounds.
local WHEN,PITCH={0,.22,.44},{.8,1,1.25}
-- What the wheel says with a hand on it is louder on a small speaker than a low thump is, so
-- each has a click on top of it.
local LOUD,BASE,CLICK=1.2,.62,.34
local NEAR,GONE=96,116
-- How far a lid hops, and how far it stands up for as long as it is open.
local HOP,OPEN,TILT=.075,.21,math.rad(13)
local IRON,OILED,WORN,BARE=RGB(58,57,52),RGB(41,40,37),RGB(128,121,104),RGB(150,146,132)
View.When,View.Pitch,View.Lids=WHEN,PITCH,LIDS

local function part(parent,name,size,cf,colour,material,round)
	local p=Instance.new("Part")
	p.Name,p.Size,p.CFrame,p.Color,p.Material=name,size,cf,colour,material or M.Metal
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	p.TopSurface,p.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
	if round then p.Shape=Enum.PartType.Cylinder end
	p.Parent=parent
	return p
end
-- A round thing that stands up.
local function post(parent,name,radius,high,at,colour,material)
	return part(parent,name,V(high,radius*2,radius*2),at*A(0,0,pi*.5),colour,material,true)
end
local function node(kind,name,parent)
	local n=Instance.new(kind)
	n.Name,n.Parent=name,parent
	return n
end
local function wire(from,to,parent)
	local w=node("Wire","Feed",parent)
	w.SourceInstance,w.TargetInstance=from,to
end

-- What stands on the engine ----------------------------------------------------------------
local function dust(parent,name,rate)
	local e=Instance.new("ParticleEmitter")
	e.Name,e.Enabled,e.Rate=name,false,rate
	e.Texture="rbxasset://textures/particles/smoke_main.dds"
	e.Color=ColorSequence.new(RGB(176,168,148),RGB(120,116,106))
	e.EmissionDirection=Enum.NormalId.Top
	-- It is only dust, but it has to be seen from the wheel by somebody with a tired torch.
	e.LightInfluence,e.LightEmission=.8,.06
	e.Parent=parent
	return e
end
local function cap(folder,i)
	local at=C(LIDS[i])
	local m=node("Model","CylinderCap"..i,folder)
	post(m,"Collar",.24,.10,at*C(0,.02,0),IRON)
	post(m,"Seat",.17,.07,at*C(0,.10,0),BARE)
	for k=0,3 do post(m,"Bolt",.035,.14,at*A(0,k*pi*.5+.4,0)*C(.19,.05,0),WORN) end
	local soot=post(m,"Soot",.38,.012,at*C(0,.004,0),RGB(24,23,21),M.SmoothPlastic)
	soot.Transparency=.35
	local lid=node("Model","Lid",m)
	local rows={
		{post(lid,"Plate",.205,.07,at,OILED),C(0,.17,0)*A(0,0,pi*.5)},
		{post(lid,"Stem",.055,.24,at,BARE),C(0,.05,0)*A(0,0,pi*.5)},
		{post(lid,"Nut",.075,.09,at,WORN),C(0,.25,0)*A(0,0,pi*.5)},
	}
	local mouth=part(m,"Mouth",V(.34,.05,.34),at*C(0,.2,0),OILED)
	mouth.Transparency=1
	local puff,wisp=dust(mouth,"Puff",0),dust(mouth,"Wisp",2.6)
	puff.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.22),NumberSequenceKeypoint.new(.35,.95),NumberSequenceKeypoint.new(1,1.9)})
	puff.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.42),NumberSequenceKeypoint.new(.5,.74),NumberSequenceKeypoint.new(1,1)})
	puff.Lifetime,puff.Speed,puff.SpreadAngle=NumberRange.new(.7,1.5),NumberRange.new(4.5,8.5),Vector2.new(13,13)
	puff.Drag,puff.Acceleration=3.4,V(0,.5,0)
	wisp.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.12),NumberSequenceKeypoint.new(1,.85)})
	wisp.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.78),NumberSequenceKeypoint.new(1,1)})
	wisp.Lifetime,wisp.Speed,wisp.SpreadAngle=NumberRange.new(1.6,2.6),NumberRange.new(.35,.7),Vector2.new(9,9)
	return {model=m,at=at,rows=rows,puff=puff,wisp=wisp,hop=0,up=0,shown=-1}
end

-- One mouth for each of them. From the next room it is a dull thing behind a wall.
local curve={[0]=1,[24]=1,[44]=.72,[80]=.3,[120]=.08,[150]=0}
local CLEAR,WALLED=20000,620
local function throat(folder,i)
	local pin=part(folder,"Cylinder outlet",V(.1,.1,.1),C(LIDS[i]),IRON)
	pin.Transparency=1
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
	return setmetatable({ctx=ctx,clock=0,open={},caps={},mouths={}},View)
end
local function build(self)
	local folder=Instance.new("Folder")
	folder.Name="BlackoutCylinders"
	folder.Parent=workspace
	self.folder=folder
	for i=1,3 do self.caps[i],self.mouths[i]=cap(folder,i),throat(folder,i) end
	self.rack=Bank.Rack.new(folder,{Blow3=4,Boom1=3,Tock=4,Swing=4,Static=2,Plate1=2,Plate2=1,Slam=1,Creak=1})
end
local function away(self)
	if self.rack then self.rack:destroy() end
	if self.folder then self.folder:Destroy() end
	self.folder,self.rack=nil,nil
	table.clear(self.caps)
	table.clear(self.mouths)
end

-- What each of them says ----------------------------------------------------------------------
-- Which of the three come between two places in the round, in the order that they come in.
function View.due(from,to)
	local out={}
	-- Too much at once is somebody who has only just come in, and not a drum roll.
	if to<=from or to-from>.9 then return out end
	for n=1,3 do if floor(to-WHEN[n])>floor(from-WHEN[n]) then table.insert(out,n) end end
	if #out>1 then
		local function at(n) return (WHEN[n]-from)%1 end
		table.sort(out,function(a,b) return at(a)<at(b) end)
	end
	return out
end
local function thump(self,n,much)
	local bus,rack=self.mouths[n],self.rack
	local high=PITCH[n]
	rack:play("Blow3",bus,LOUD*much,BASE*high)
	rack:play("Boom1",bus,.62*much,1.15*high,0,nil,nil,nil,nil,.24)
	rack:play("Tock",bus,CLICK*much,.62*high)
	self.caps[n].hop=1
end
-- Nothing else on that engine is as high as this.
local function spit(self,n,much,delay)
	local bus,rack=self.mouths[n],self.rack
	rack:play("Swing",bus,1.05*much,1.75,delay)
	rack:play("Static",bus,.30*much,.62,delay,.02)
	local row=self.caps[n]
	row.hop=1.6
	if not self.near then return end
	row.puff:Emit(if self.ctx.settings.reduced then 5 else 11)
end

local function beats(self,engine)
	local now=engine and engine.beat or 0
	local from=self.beat or now
	self.beat=now
	if not engine or engine.pace<=0 then return end
	-- A slow wheel is a soft one. It is never so soft that it cannot be counted.
	local much=.62+.38*min(1,engine.pace/.85)
	for _,n in View.due(from,now) do
		if self.open[n] then
			spit(self,n,much)
			engine.kick(2,.30)
		else thump(self,n,much) end
	end
end

local function lids(self,dt)
	for i,row in self.caps do
		local open=self.open[i]==true
		row.hop=if row.hop<.01 then 0 else row.hop*exp(-dt*11)
		row.up+=((if open then 1 else 0)-row.up)*(1-exp(-dt*9))
		if abs(row.up-(if open then 1 else 0))<.004 then row.up=if open then 1 else 0 end
		local on=open and self.near
		if row.wisp.Enabled~=on then row.wisp.Enabled=on end
		local value=row.up+row.hop*2
		if abs(value-row.shown)<.004 then continue end
		row.shown=value
		local at=row.at*C(0,HOP*row.hop+OPEN*row.up,0)*A(TILT*row.up,0,TILT*.4*row.up)
		for _,p in row.rows do p[1].CFrame=at*p[2] end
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
	local far=if live then (camera.CFrame.Position-LIDS[2]).Magnitude else math.huge
	if not live or far>GONE then
		if self.folder then away(self) end
		self.beat=nil
		return
	end
	if not self.folder then
		if far>NEAR then return end
		build(self)
	end
	self.near=far<NEAR
	local said=night.act==2 and night.cylinders and night.cylinders.open or "000"
	for i=1,3 do self.open[i]=string.sub(said,i,i)=="1" end
	if s.paused then self.beat=nil else beats(self,ctx.engine) end
	lids(self,dt)
	local wall=if me.room==ROOM or far<34 then CLEAR else WALLED
	for _,bus in self.mouths do
		bus.gain=(ctx.settings.effects or 1)*(if ctx.soundWarning then .4 else 1)
		if bus.wall.Frequency~=wall then bus.wall.Frequency=wall end
	end
	self.rack:step(dt)
end

-- Told at once ------------------------------------------------------------------------------------
local cues={}
-- Whatever held it shut has gone. It comes a moment after the noise of the first third.
function cues.CylinderOpen(self,n)
	local bus=self.mouths[n]
	self.rack:play("Plate1",bus,1.1,.72,.55)
	self.rack:play("Creak",bus,.7,.8,.35)
	self.rack:play("Swing",bus,1.6,.82,.6)
	spit(self,n,1.2,.6)
	if self.near and not self.ctx.settings.reduced then self.caps[n].puff:Emit(16) end
end
-- A lever at its other end. One that has opened something says so where that is.
function cues.CylinderTurn(self,n,open)
	local bus=self.mouths[n]
	self.rack:play("Plate1",bus,.8,.84)
	self.rack:play("Tock",bus,.7,.6,.03)
	if open then
		self.rack:play("Swing",bus,1.45,.95,.14)
		spit(self,n,1.1,.16)
	else
		self.rack:play("Blow3",bus,1.15,.5,.1)
		self.rack:play("Boom1",bus,.5,.9,.1,nil,nil,nil,nil,.4)
		self.caps[n].hop=1.4
	end
end
function cues.CylinderJam(self,n)
	local bus=self.mouths[n]
	self.rack:play("Slam",bus,1.3,.74)
	self.rack:play("Plate2",bus,1.1,.62,.02)
	self.rack:play("Swing",bus,1,.7)
	self.caps[n].hop=2
	if self.near then self.caps[n].puff:Emit(if self.ctx.settings.reduced then 4 else 14) end
	local eye,me=self.ctx.eye,self.ctx.me
	if eye and eye.shake and me and me.room==ROOM then eye:shake(.3,.4) end
end
function View:cue(kind,_,detail,epoch)
	local work=cues[kind]
	local s=self.ctx.state
	if not work or not self.folder or not s or epoch and s.epoch and epoch<s.epoch then return end
	local n,open=string.match(tostring(detail or ""),"^(%d) ?(%d?)")
	n=tonumber(n)
	if n and self.caps[n] then work(self,n,open=="1") end
end

function View:destroy() away(self) end
return View
