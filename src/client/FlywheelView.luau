--!nonstrict
-- The engine in Generator while it is being turned over by hand, and after.
--
-- HaulView moves the rim for as long as there is work in it. This is everything the
-- rim is bolted to: three gauges on the board over the wheel, one for each third,
-- three flags that drop and stay down, a belt, a set of rockers, whatever comes off
-- them, and in the last third the lamps. The only current in the building is what
-- the wheel is making, so they come up dull red once in every turn and go down
-- again, and what is walking round the engine is there every time they do.
--
-- Never quicker than two in a second, whoever is turning it, and always a swell and
-- not a flash. With reduced motion they do not swell at all.
--
-- It also counts. Three cylinders thump in every turn, and CylindersView makes the noise of
-- them, but where in the round they are is in here, because a step of his in the last third
-- waits for the silence after the third of them. ctx.engine is what there is to know:
--   beat    rounds of the three beats so far. The whole part does not matter
--   pace    rounds a second, 0 when it stands still
--   kick    kick(n,amount) makes the needle of that dial jump, and it falls back
--
-- Then it catches. Nothing, for a breath and a half. Then the engine has the wheel,
-- the building strikes room by room outward from here, and twelve seconds later it
-- goes out the other way: the far end first and the room you are in last.
local package=script.Parent
local View={}
View.__index=View
local V,C,A,RGB,M=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB,Enum.Material
local UP,FLAT=Vector3.yAxis,V(1,0,1)
local pi,tau=math.pi,math.pi*2
local noise,sin,cos,abs,exp,clamp,atan2,min,max=math.noise,math.sin,math.cos,math.abs,math.exp,math.clamp,math.atan2,math.min,math.max
local ROOM,WHEEL="L03","Crank"
local REACH=90

-- Laps a second above which one swell takes two turns, and below which it goes back to
-- one. A quiet pair of hands makes one, two pairs in a hurry nearly four, and with
-- something helping them nearly five.
local TWICE,ONCE=1.5,1.3
View.Fastest=2
local STEADY=.5
local RED,COAL=RGB(196,46,26),RGB(27,24,23)
-- Two dead fittings on the far walls and the pilot on top of the engine. The first
-- is behind whoever is at the wheel, so whatever crosses the room crosses the board
-- in front of them.
local LAMPS={
	{at=V(70.38,14.85,-84.62),power=2.5,range=42,shadows=true},
	{at=V(88.22,15.11,-88.93),power=1.7,range=26},
	{at=V(83.2,12.72,-103.7),power=1.15,range=17},
}
-- Zero and full on a gauge, turned from upright. Full is in the red.
local EMPTY,FULL,ARM=1.74,-1.7,.98*.22
local DROP=.42
-- A little lamp over each dial, from the moment that its third is done and for the rest of the
-- night. It is what somebody who comes in later has to go by, and it lights the glass and not
-- the room.
local DIAL={at=C(0,1.02,.42),colour=RGB(255,178,92),power=.95,range=4.4}
-- One round of beats is a turn, or as many turns as it takes for the ear to keep up.
local QUICKEST=1.3
-- The part of a round that has nothing in it, and the middle of that. That is where the
-- fourth beat goes. A step of his is never kept for longer than LATE, and never two at once.
local GAP,SHUT,FOURTH,LATE,NEXT=.56,.90,.66,.5,.15
-- The wheel is louder than this in the last third, or there is nothing for it to be under.
local COVERS=.24
-- No quiet hands turn it this fast, not even two pairs. Above it there is fire off the
-- brushes, and that is what a hurry looks like from across the room.
local FAST=1.95
-- The belt between the two pulleys, seen from the wheel side.
local BIG,SMALL,BELT={z=-108.37,r=1.776},{z=-103.69,r=.856},V(81.36,9.542,0)
local LACES=3
local FAREST,LAST,TAIL=4.9,.35,1.7
-- How long the light lasts that it throws, as in Flywheel.
local LIT=12

-- What this act sounds like where nobody has said anything better. {recording,
-- amount, pitch, delay}. Dread has its own table and its word is the last one.
View.Cues={
	WheelThird={{"Plate2",1.2,.6},{"Slam",.7,.7,.02},{"Boom1",.7,.9,.04}},
	WheelTime={{"Plate1",.32,1.5}},
	-- What this one sounds like is nothing.
	WheelCatch={},
	WheelRun={{"Boom1",1.5,.7},{"Plate2",1.4,.46,.03},{"Slam",1,.6,.10},{"Boom1",1,.92,.55}},
	WheelDark={{"MotorDown",1.1,.5},{"PowerOut",.9,.7,.08}},
	-- A wet hand on cast iron. Then a neck, and then four fingers, one after another.
	WheelHand={{"SlapWet",1.5,.60},{"Slap",1.2,.52,.015},{"Creak",.45,.62,.12}},
	WheelLook={{"Bones",.42,.74,.30}},
	WheelLift={{"Tick1",.9,.72},{"Tick2",.8,.78,.17},{"Tick3",.9,.70,.34},{"Tick1",.7,.82,.51}},
}
-- What he has of his own for those, once he has it: recording, amount and pitch.
local his={WheelHand={"marsh_palm",2,.86},WheelLift={"marsh_finger",1,.9}}

local function ease(t) t=clamp(t,0,1) return t*t*(3-2*t) end
local function wrap(a) return (a+pi)%tau-pi end
local function known(name)
	local works=typeof(package)=="Instance" and package:FindFirstChild("DreadWorks") or typeof(package)~="Instance" and package.DreadWorks
	local ok,list=pcall(function() return works and require(works).Cues end)
	return ok and list and list[name]~=nil
end
local function part(name,size,cf,colour,material,parent)
	local p=Instance.new("Part")
	p.Name,p.Size,p.CFrame,p.Color=name,size,cf,colour
	p.Material=material or M.Metal
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	p.Parent=parent
	return p
end

function View.new(ctx)
	local folder=Instance.new("Folder")
	folder.Name="BlackoutEngine"
	folder.Parent=workspace
	local self=setmetatable({ctx=ctx,folder=folder,clock=0,look=0,rate=0,phase=0,slow=false,glow=0,jolt=0,
		needles={},flags={},done={},beat=0,every=1,late={}},View)
	ctx.engine={beat=0,pace=0,kick=function(n,amount) self:kick(n,amount) end}
	return self
end

-- What is there. The iron comes with the first night and the meshes come late.
local function gather(self)
	local world=self.ctx.world
	local scene=world.Scenery
	self.handle=world.Handles:FindFirstChild(WHEEL)
	local motor=scene:FindFirstChild("Motor"..WHEEL)
	local wheel=motor and motor:FindFirstChild("Flywheel")
	if wheel and wheel~=self.wheel then
		self.wheel,self.rim=wheel,wheel:FindFirstChild("Rim")
		self.flags={}
		for n=1,3 do
			local flag=wheel:FindFirstChild("Flag"..n)
			if flag then self.flags[n]={model=flag,home=flag:GetAttribute("Home"),axis=flag:GetAttribute("Axis"),travel=flag:GetAttribute("Travel"),at=0} end
		end
		local rim=self.rim
		if rim then
			local axis=rim:GetAttribute("Axis")
			-- Any line across it will do to read it by.
			local across=axis:Cross(if abs(axis.X)<.7 then V(1,0,0) else UP).Unit
			self.axle={home=rim:GetAttribute("Home"),axis=axis,u=across,v=axis:Cross(across)}
			self.angle=nil
		end
	end
	local room=scene:FindFirstChild(ROOM)
	local board=room and room:FindFirstChild("Starting board")
	if board and board~=self.board then
		self:unlit()
		self.board,self.needles=board,{}
		for _,p in board:GetChildren() do
			if p.Name~="Needle" or not p:IsA("BasePart") then continue end
			local pivot=p.CFrame*C(0,-ARM,0)
			local out=pivot.ZVector
			table.insert(self.needles,{part=p,rest=p.CFrame,base=CFrame.fromMatrix(pivot.Position,UP:Cross(out),UP,out),shown=0,speed=0})
		end
		-- The one over the wheel is the first third.
		table.sort(self.needles,function(a,b) return a.part.CFrame.Position.X<b.part.CFrame.Position.X end)
	end
	-- Whatever stands in for the engine: the parts it was drawn with, or its mesh.
	local casting=room and room:FindFirstChild("TurbineCasting",true)
	local kit=scene:FindFirstChild("Hardware")
	local count=if kit then #kit:GetChildren() else 0
	if casting and (casting~=self.casting or count~=self.meshes) then
		self:still()
		self.casting,self.meshes,self.loose=casting,count,{}
		local function take(p,amount) table.insert(self.loose,{part=p,home=p.CFrame,amount=amount,seed=#self.loose*7.13+.5}) end
		for _,p in casting:GetChildren() do
			if not p:IsA("BasePart") or p.Transparency>=1 then continue end
			if p.Name=="Rocker" then take(p,1) elseif p.Name=="Junction" or p.Name=="Guard" or p.Name=="Belt" then take(p,.55) end
		end
		for _,model in if kit then kit:GetChildren() else {} do
			if model.Name:sub(1,7)~="Turbine" then continue end
			for _,p in model:GetChildren() do
				if p:IsA("BasePart") and not p:GetAttribute("Drive") and #self.loose<14 then take(p,.35) end
			end
		end
	end
end

-- Lamps ------------------------------------------------------------------------------
local function bulbs(self)
	if self.lamps then return self.lamps end
	self.lamps={}
	self.aimed=self.ctx.roomLight and self.ctx.roomLight.on and self.ctx.roomLight.rooms.L03~=nil
	for i,row in LAMPS do
		local p=part("Pilot",V(.3,.3,.3),C(row.at),COAL,M.SmoothPlastic,self.folder)
		p.Shape=Enum.PartType.Ball
		local set=self.ctx.roomLight
		local aimed=row.shadows and self.aimed
		local light=Instance.new(if aimed then "SpotLight" else "PointLight")
		if row.shadows then light:SetAttribute("RoomPriority",36) end
		if aimed then
			local room=set.sets.L03
			p.CFrame=CFrame.lookAt(room.pilot,room.target)
			light.Angle,light.Face=room.angle,Enum.NormalId.Front
		elseif i==2 and self.aimed then
			p.CFrame=C(set.sets.L03.back)
		end
		-- The room says how far and how strong each of the three is, see look.red in Room_L03.
		local own=self.aimed and set.sets.L03.red and set.sets.L03.red[i] or row
		light.Color,light.Range,light.Brightness,light.Enabled=RED,own.range,0,false
		light.Shadows=row.shadows==true
		light.Parent=p
		self.lamps[i]={part=p,light=light,power=own.power,lit=false,lag=(i-1)*.035}
	end
	return self.lamps
end

-- Where in the turn it is, 0 to 1, from the iron itself. The same frame the hand
-- moves it the lamps know.
local function read(self,dt)
	local axle,rim=self.axle,self.rim
	local core=rim and rim.PrimaryPart
	local by
	if axle and core and core.Parent then
		local to=axle.home:ToObjectSpace(core.CFrame):VectorToWorldSpace(axle.u)
		local angle=atan2(to:Dot(axle.v),to:Dot(axle.u))
		if self.angle then by=abs(wrap(angle-self.angle))/tau end
		self.angle=angle
	end
	-- Too quick for the frame rate to be told by looking, or nothing to look at.
	if not by or self.rate*dt>.4 then by=self.rate*dt end
	if self.slow then
		if self.rate<ONCE then self.slow=false end
	elseif self.rate>TWICE then self.slow=true end
	-- It may not run ahead of two a second even if the iron does for a moment.
	local step=min(by*(if self.slow then .5 else 1),View.Fastest*dt)
	self.phase=(self.phase+step)%1
	self.every=View.rounds(self.rate,self.every)
	self.beat+=by/self.every
end
-- Turns to a round of beats, and a little slow to go back to fewer.
function View.rounds(rate,every)
	local want=max(1,math.ceil(rate/QUICKEST))
	return if every and want<every and rate>(every-1)*QUICKEST-.2 then every else want
end
-- Seconds until a foot may fall, from where in the round it is and how fast that goes.
function View.wait(beat,pace)
	local u=beat%1
	if u>=GAP and u<=.96 or pace<=0 then return 0 end
	return min(LATE,(FOURTH-u)%1/pace)
end
-- One slow swell in every turn. Nothing in it is steeper than a breath.
function View.swell(phase) return .5-.5*cos(tau*phase) end

local function burn(self,dt,want)
	local ctx=self.ctx
	-- Filament. Up in a third of a second and down in rather more.
	self.glow+=(want-self.glow)*(1-exp(-dt*(if want>self.glow then 3.4 else 2.2)))
	if want==0 and self.glow<.004 then self.glow=0 end
	if self.glow==0 and not self.lamps then return end
	local gain=if ctx.lights and ctx.lights.gain then ctx.lights.gain() else 1
	local soft=ctx.settings.reduced
	local room=ctx.roomLight
	if self.lamps and self.aimed~=(room and room.on and room.rooms.L03~=nil) then
		for _,lamp in self.lamps do
			if room then room.kit:forget(lamp.light) end
			lamp.part:Destroy()
		end
		self.lamps=nil
	end
	for i,lamp in bulbs(self) do
		local k=self.glow*(if soft then STEADY else .10+.90*View.swell(self.phase-lamp.lag))
		if self.aimed and i>1 and not room.sets.L03.red then k*=room.sets.L03.fill end
		local on=k>.004
		if on~=lamp.lit then
			lamp.lit=on
			lamp.light.Enabled=on
			lamp.part.Material=if on then M.Neon else M.SmoothPlastic
		end
		if on or lamp.shown~=0 then
			lamp.shown=if on then k else 0
			lamp.light.Brightness=lamp.power*lamp.shown*gain
			lamp.part.Color=COAL:Lerp(RED,min(1,lamp.shown*1.15))
		end
	end
end

-- Iron -----------------------------------------------------------------------------------
function View:kick(n,amount)
	local row=self.needles[n]
	if row then row.kick=max(row.kick or 0,amount) end
end
local function gauges(self,dt,kept,at,rate)
	local quick=1-exp(-dt*5)
	for i,row in self.needles do
		if i>3 or not row.part.Parent then continue end
		local value=if i<=kept then 1 elseif i==kept+1 then clamp(at*3-kept,0,1) else 0
		-- A pointer with some weight in it.
		row.speed+=((value-row.shown)*70-row.speed*9)*min(dt,.05)
		row.shown=if self.ctx.settings.reduced then row.shown+(value-row.shown)*quick else clamp(row.shown+row.speed*min(dt,.05),-.03,1.04)
		local tremble=if self.ctx.settings.reduced then 0 else .05*min(1,rate)*noise(self.clock*9,i*5.3)*(if value>0 then 1 else .3)
		local kick=row.kick or 0
		row.kick=if kick>.004 then kick*exp(-dt*5.5) else nil
		local angle=EMPTY+(FULL-EMPTY)*(row.shown+tremble+kick*(if self.ctx.settings.reduced then .6 else 1))
		if row.angle and abs(angle-row.angle)<.002 then continue end
		row.angle=angle
		row.part.CFrame=row.base*A(0,0,angle)*C(0,ARM,0)
	end
end

-- The lamps over them. What was done before somebody got here is burning already.
local function dials(self,dt,kept,cut)
	local ctx=self.ctx
	local gain=if ctx.lights and ctx.lights.gain then ctx.lights.gain() else 1
	for i,row in self.needles do
		if i>3 then continue end
		local want=if i<=kept then 1 else 0
		local glow=row.glow
		if not glow then
			if want==0 then continue end
			local bulb=part("Dial lamp",V(.17,.17,.17),row.base*DIAL.at,COAL,M.SmoothPlastic,self.folder)
			bulb.Shape=Enum.PartType.Ball
			local light=Instance.new("PointLight")
			light.Color,light.Range,light.Brightness,light.Enabled,light.Shadows=DIAL.colour,DIAL.range,0,false,false
			light.Parent=bulb
			glow={part=bulb,light=light,k=0,shown=-1}
			row.glow=glow
		end
		glow.k=if cut then want else glow.k+(want-glow.k)*(1-exp(-dt*2.6))
		if abs(want-glow.k)<.004 then glow.k=want end
		local value=glow.k*gain
		if value==glow.shown then continue end
		glow.shown=value
		glow.light.Brightness=DIAL.power*value
		glow.light.Enabled=value>.004
		glow.part.Color=COAL:Lerp(DIAL.colour,glow.k)
		glow.part.Material=if value>.004 then M.Neon else M.SmoothPlastic
	end
end
function View:unlit()
	local room=self.ctx.roomLight
	for _,row in self.needles do
		if not row.glow then continue end
		if room and room.kit then room.kit:forget(row.glow.light) end
		row.glow.part:Destroy()
		row.glow=nil
	end
end

local function flags(self,dt,kept,cut)
	for n,row in self.flags do
		if not row.model.Parent then continue end
		local down=n<=kept
		if row.down~=down then
			-- What was already down when somebody got here does not fall again.
			row.since=if cut or row.down==nil or not down then DROP*4 else 0
			row.down=down
		end
		if not row.since then continue end
		row.since+=dt
		local u=row.since/DROP
		local at
		if not down then at=0
		elseif u>=1 and self.ctx.settings.reduced or u>=2 then at=1
		elseif u<1 then at=u*u
		else at=1-.13*sin(min(1,u-1)*pi)*(1-(u-1)*.6) end
		if at~=row.at then
			row.at=at
			row.model:PivotTo(row.home*CFrame.fromAxisAngle(row.axis,row.travel*at))
		end
		if u>=2 then row.since=nil end
	end
end

-- Along the belt from the top of the big pulley, and which way it is going there.
local run=BIG.z-SMALL.z
local span=math.sqrt(run*run-(BIG.r-SMALL.r)^2)
local lean=math.asin((BIG.r-SMALL.r)/abs(run))
local long,near=(pi+2*lean)*BIG.r,(pi-2*lean)*SMALL.r
local LOOP=2*span+long+near
function View.lace(s)
	s%=LOOP
	if s<span then
		local t=s/span
		local a,b=V(0,BIG.r*cos(lean),BIG.z+BIG.r*sin(lean)),V(0,SMALL.r*cos(lean),SMALL.z+SMALL.r*sin(lean))
		return BELT+a:Lerp(b,t),(b-a).Unit
	end
	s-=span
	if s<near then
		local angle=pi/2-lean-s/SMALL.r
		return BELT+V(0,SMALL.r*sin(angle),SMALL.z+SMALL.r*cos(angle)),V(0,-cos(angle),sin(angle))
	end
	s-=near
	if s<span then
		local t=s/span
		local a,b=V(0,-SMALL.r*cos(lean),SMALL.z+SMALL.r*sin(lean)),V(0,-BIG.r*cos(lean),BIG.z+BIG.r*sin(lean))
		return BELT+a:Lerp(b,t),(b-a).Unit
	end
	s-=span
	local angle=lean-pi/2-s/BIG.r
	return BELT+V(0,BIG.r*sin(angle),BIG.z+BIG.r*cos(angle)),V(0,-cos(angle),sin(angle))
end
View.Loop=LOOP

local function belt(self,dt,rate)
	self.along=(self.along or 0)+dt*rate*tau*BIG.r*.5
	if not self.laces then
		self.laces={}
		for i=1,LACES do self.laces[i]=part("Lace",V(.34,.05,.16),C(BELT),RGB(150,140,116),M.Fabric,self.folder) end
	end
	for i,p in self.laces do
		local at,way=View.lace(self.along+LOOP*(i-1)/LACES)
		p.CFrame=CFrame.lookAt(at,at+way,way:Cross(V(1,0,0)))
	end
end

-- Off the brushes, when somebody is in a hurry. Off the belt, when it catches.
local function sparks(self)
	if self.jet then return self.jet end
	local p=part("Brushes",V(.5,.3,.5),C(81.4,9.6,-103.7),COAL,M.SmoothPlastic,self.folder)
	p.Transparency=1
	local jet=Instance.new("ParticleEmitter")
	jet.Name="Sparks"
	jet.Enabled,jet.Rate=false,0
	jet.Texture="rbxasset://textures/particles/sparkles_main.dds"
	jet.Color=ColorSequence.new(RGB(255,206,138),RGB(226,84,30))
	jet.Size=NumberSequence.new(.07,.02)
	jet.Lifetime,jet.Speed=NumberRange.new(.16,.5),NumberRange.new(3,9)
	jet.SpreadAngle=Vector2.new(70,70)
	jet.Acceleration,jet.Drag=V(0,-26,0),1.4
	jet.LightEmission,jet.LightInfluence=1,0
	jet.EmissionDirection=Enum.NormalId.Left
	jet.Parent=p
	self.jet=jet
	return jet
end

-- Everything on the engine back where it was drawn.
function View:still()
	for _,row in self.loose or {} do if row.part.Parent then row.part.CFrame=row.home end end
	self.moved=false
end
local function rattle(self,amount)
	if amount<.02 or self.ctx.settings.reduced then
		if self.moved then self:still() end
		return
	end
	self.moved=true
	local t=self.clock
	for _,row in self.loose or {} do
		if not row.part.Parent then continue end
		local k=amount*row.amount
		row.part.CFrame=row.home*C(.010*k*noise(t*21,row.seed),.026*k*sin(t*41+row.seed*3)*(.6+.4*noise(t*3,row.seed)),.010*k*noise(t*19,row.seed+9))
	end
end

-- The dark, coming ---------------------------------------------------------------------------
-- Every room and every walk, furthest first, and the one you are in last.
local function places(self)
	local world,list=self.ctx.world,{}
	for _,room in world.Rooms:GetChildren() do table.insert(list,{name=room.Name,at=room.CFrame.Position}) end
	for _,model in world.Scenery:GetChildren() do
		if not model.Name:match("^L%d%d_L%d%d$") and not model.Name:match("^%a+[AB]$") then continue end
		local way=model:FindFirstChild("Way")
		if way then table.insert(list,{name=model.Name,at=way.CFrame.Position}) end
	end
	return list
end
local function plan(self,ends)
	local camera=workspace.CurrentCamera
	local eye=camera and camera.CFrame.Position
	if not eye then return end
	local list=places(self)
	local me=self.ctx.me
	for _,row in list do row.far=if row.name==me.room then -1 else (row.at-eye).Magnitude end
	table.sort(list,function(a,b) return if a.far==b.far then a.name<b.name else a.far>b.far end)
	for i,row in list do row.due=ends-FAREST+(FAREST-LAST)*(i-1)/max(1,#list-1) end
	self.dark={list=list,next=1,ends=ends}
end
local function dim(self,s,now)
	local ends=s.grid and s.grid.respiteUntil or 0
	local dark=self.dark
	if not dark then
		if self.ran and ends>now and ends-now<=FAREST+.6 then plan(self,ends) end
		return
	end
	local lights=self.ctx.lights
	while dark.list[dark.next] and now>=dark.list[dark.next].due do
		local row=dark.list[dark.next]
		dark.next+=1
		if lights and lights.fail then lights.fail(row.name,dark.ends+TAIL-now) end
	end
	if now>dark.ends+TAIL then self.dark=nil self.ran=false end
end

-- The fourth beat -------------------------------------------------------------------------------
-- In the last third the wheel covers him. What is left of him is a beat too many. Every
-- real step that he takes in here waits for the silence after the third thump, and the
-- needle of the last dial kicks with it. His ticking is never late: it does not lie.
local function inside(self,pos)
	local rooms=self.ctx.world:FindFirstChild("Rooms")
	local room=rooms and rooms:FindFirstChild(ROOM)
	if not room or not pos then return false end
	local p,h=room.CFrame:PointToObjectSpace(pos),room.Size*.5
	return abs(p.X)<=h.X and abs(p.Y)<=h.Y+1 and abs(p.Z)<=h.Z
end
local function covered(self)
	local ctx=self.ctx
	local s,me=ctx.state,ctx.me
	local night=s and s.phase=="Active" and not s.paused and s.night
	return night and night.act==2 and night.facts and night.facts.third2 and not night.facts.third3 and not self.caughtAt
		and me and me.room==ROOM and self.rate>COVERS and self.handle~=nil and self.handle:GetAttribute("Kind")=="Haul"
end
function View:hold(pos,detail,epoch)
	if not covered(self) or not inside(self,pos) then return false end
	local wait=View.wait(self.beat,self.rate/self.every)
	local due=max(self.clock+wait,(self.lastDue or -9)+NEXT)
	if due>self.clock+LATE then due=self.clock+LATE end
	self.lastDue=due
	if due<=self.clock then self:kick(3,.17) return false end
	-- The band ticks as that hand comes down, and that is now.
	local dread=self.hooked
	if detail=="R" then
		local actor=self.ctx.world:FindFirstChild("Crawler")
		local root=actor and actor:FindFirstChild("Root")
		if root and dread.banded and dread:banded(root) and dread.tick then dread:tick(pos+UP*.6) end
	end
	table.insert(self.late,{due=due,pos=pos,epoch=epoch})
	return true
end
local function release(self,all)
	while self.late[1] and (all or self.clock>=self.late[1].due) do
		local row=table.remove(self.late,1)
		-- A left hand has no band on it.
		if self.say then self.say(self.hooked,"CrawlerStep",row.pos,"L",row.epoch) end
		if not all then self:kick(3,.17) end
	end
end
-- Dread draws every step the moment it is told of it. It is told a little later.
local function unhook(self)
	if self.hooked and rawget(self.hooked,"cue")==self.hook then rawset(self.hooked,"cue",self.plain) end
	self.hooked,self.hook,self.say,self.plain=nil,nil,nil,nil
end
local function hook(self)
	local dread=self.ctx.dread
	if dread==self.hooked then return end
	table.clear(self.late)
	unhook(self)
	if type(dread)~="table" or type(dread.cue)~="function" then return end
	local say=dread.cue
	self.hooked,self.say,self.plain=dread,say,rawget(dread,"cue")
	self.hook=function(d,kind,pos,detail,epoch,...)
		if kind=="CrawlerStep" and self:hold(pos,detail,epoch) then return end
		return say(d,kind,pos,detail,epoch,...)
	end
	rawset(dread,"cue",self.hook)
end

-- Every frame -----------------------------------------------------------------------------------
local function away(self)
	local camera=workspace.CurrentCamera
	return if camera and self.handle then (camera.CFrame.Position-self.handle.CFrame.Position).Magnitude else math.huge
end
local function begin(self,s)
	self.epoch=s.epoch
	table.clear(self.late)
	self.lastDue=nil
	self.dark,self.caughtAt,self.jolt,self.phase=nil,nil,0,0
	self.cut=true
	local facts=s.night and s.night.facts
	-- Lamps that were already burning when this machine joined are old news.
	self.ran=false
	self.seen=facts and facts.third3==true
end

function View:step(dt)
	dt=clamp(dt,0,.25)
	self.clock+=dt
	local ctx=self.ctx
	hook(self)
	if self.late[1] then release(self) end
	local s,me=ctx.state,ctx.me
	local night=s and s.night
	if not night or not me or s.phase~="Active" then
		if self.awake then self:rest() end
		return
	end
	if self.epoch~=s.epoch then begin(self,s) end
	if self.clock>=self.look then
		gather(self)
		self.look=self.clock+(if self.rim and self.casting then 4 else 1)
	end
	local handle=self.handle
	if not handle then return end
	self.awake=true
	local facts=night.facts or {}
	local now=ctx.now()
	local hauled=handle:GetAttribute("Kind")=="Haul"
	local told=if s.paused then 0 else handle:GetAttribute("Rate") or 0
	-- It is told ten times a second. Iron does not step.
	self.rate+=(told-self.rate)*(1-exp(-dt*(if told>self.rate then 8 else 3.4)))
	if told==0 and self.rate<.01 then self.rate=0 end
	local rate=self.rate
	local room=ctx.roomLight
	local generator=room and room.on and room.rooms.L03
	-- The engine has it for as long as there is light. After that it stands, in every act, and
	-- if it goes round then it is not the engine.
	local ran=night.act==3 and night.wheel and night.wheel.ran
	local returning=generator and night.act~=2 and not hauled and not (ran and now<ran+LIT)
	local spin=returning and generator.spin(night)
	-- What he has left on it is wet for as long as anybody is about.
	if spin then self.printed=true
	elseif not returning or away(self)>54 then self.printed=nil end
	if returning then
		-- The server only sends a new phase anchor when it stops or starts.
		-- The authoritative idle rate and the Haul solver are untouched.
		rate=0
		if spin and not ctx.stale and self.rim and self.rim.Parent then
			local elapsed=if spin.since then max(0,now-spin.since) else 0
			self.driven=spin.turn+elapsed/spin.period
			self.rim:PivotTo(self.axle.home*CFrame.fromAxisAngle(self.axle.axis,tau*(self.driven%1)))
		end
	end
	if generator and self.rim and self.rim.Parent then
		if not self.finish or self.finish.rim~=self.rim then
			if self.finish then self.finish:destroy() end
			self.finish=require(package.WheelShine).new(self.rim)
		end
		self.finish:step(ctx,spin or self.printed,night.act==2 and facts.third2==true and rate>.1)
	elseif self.finish then self.finish:destroy() self.finish=nil end
	-- Nobody's hands are on it any more, and it is going round.
	if not hauled and rate>0 and self.rim and self.axle and self.rim.Parent then
		self.driven=(self.driven or (self.angle or 0)/tau)+rate*dt
		self.rim:PivotTo(self.axle.home*CFrame.fromAxisAngle(self.axle.axis,tau*(self.driven%1)))
	elseif hauled then self.driven=nil end
	read(self,dt)
	ctx.engine.beat,ctx.engine.pace=self.beat,if hauled and rate>.05 then rate/self.every else 0
	local kept=if facts.third3 then 3 elseif facts.third2 then 2 elseif facts.third1 then 1 else 0
	local at=if facts.third3 then 1 else handle:GetAttribute("At") or 0
	-- The cue is quicker, and does not reach somebody who is on the floor for it.
	if night.wheel and night.wheel.caught and night.act==2 then self.caughtAt=self.caughtAt or self.clock end
	if facts.third3 and not self.seen then
		self.seen,self.ran=true,true
		self.jolt=1
	end
	flags(self,dt,if self.caughtAt then 3 else kept,self.cut)
	dials(self,dt,if self.caughtAt then 3 else kept,self.cut)
	self.cut=false
	dim(self,s,now)

	local camera=workspace.CurrentCamera
	local eye=camera and camera.CFrame.Position
	local far=if eye then ((eye-handle.CFrame.Position)*FLAT).Magnitude else 0
	if self.dipAt and self.clock>=self.dipAt then
		self.dipAt=nil
		if me.room==ROOM and room and room.kit and room.kit.dip then room.kit:dip(.75,.82) end
	end
	self.jolt=max(0,self.jolt-dt/2.6)
	-- Between the last lap and the first stroke there is nothing at all.
	local want=if kept==2 and night.act==2 and not self.caughtAt then ease((rate-.10)/.85) else 0
	burn(self,dt,want)
	if far>REACH then
		if self.moved then self:still() end
		if self.jet and self.jet.Enabled then self.jet.Enabled=false end
		return
	end
	gauges(self,dt,if self.caughtAt then 3 else kept,at,rate)
	if rate>.02 then belt(self,dt,rate) end
	local load=(kept+1)/3
	rattle(self,min(1.6,rate)*(.25+.75*load*load)+1.4*self.jolt)
	local jet=sparks(self)
	local spray=if rate>FAST then min(2.6,rate)*5*(kept+1)*(if ctx.settings.reduced then .3 else 1) else 0
	local on=spray>.5
	if jet.Enabled~=on then jet.Enabled=on end
	if on then jet.Rate=min(34,spray) end
end

-- Told at once, before the state has gone out.
local function voice(self,kind,pos)
	local rows,dread=View.Cues[kind],self.ctx.dread
	if self.done[kind]==nil then self.done[kind]=known(kind) end
	if not rows or self.done[kind] or not dread or not dread.foley then return end
	local own=his[kind]
	if own and dread.rack and dread.rack.has and dread.rack:has(own[1]) then
		for i=1,if kind=="WheelLift" then 4 else 1 do dread:foley(own[1],pos,own[2],own[3]+.05*(i%2),(i-1)*.17) end
		return
	end
	for _,row in rows do dread:foley(row[1],pos,row[2],row[3],row[4]) end
end

function View:cue(kind,pos,detail,epoch)
	local ctx=self.ctx
	local s,me=ctx.state,ctx.me
	if not s or not me or s.phase~="Active" or epoch and s.epoch and epoch<s.epoch or not View.Cues[kind] then return end
	local here=me.room==ROOM
	voice(self,kind,pos)
	local function shake(amount,seconds) if here and ctx.eye and ctx.eye.shake then ctx.eye:shake(amount,seconds) end end
	if kind=="WheelThird" then
		self.jolt=max(self.jolt,.6)
		shake(.45,.5)
	elseif kind=="WheelCatch" then
		self.caughtAt=self.clock
		-- Everything stops. The rooms are let down with it, wherever you are.
		if ctx.dread and ctx.dread.hush then ctx.dread:hush(1.9) end
	elseif kind=="WheelRun" then
		self.jolt=1
		shake(1,1.1)
		if self.jet then self.jet:Emit(if ctx.settings.reduced then 8 else 40) end
	elseif kind=="WheelDark" then shake(.2,.5)
	elseif kind=="WheelHand" then
		self.jolt=max(self.jolt,.35)
		shake(.12,.3)
	elseif kind=="WheelLift" then
		-- And what light there is goes down with the last of them, once, and comes back.
		self.dipAt=self.clock+.42
	end
end

-- As it was built. A short shift has the same room in it.
function View:rest()
	self.awake,self.printed=false,nil
	table.clear(self.late)
	self.dipAt=nil
	self.ctx.engine.pace=0
	if self.finish then self.finish:destroy() self.finish=nil end
	self:still()
	self:unlit()
	self.dark,self.caughtAt,self.rate,self.glow=nil,nil,0,0
	for _,row in self.needles do
		if row.part.Parent then row.part.CFrame=row.rest end
		row.shown,row.speed,row.angle,row.kick=0,0,nil,nil
	end
	for _,row in self.flags do
		if row.model.Parent and row.at~=0 then row.model:PivotTo(row.home) end
		row.at,row.down,row.since=0,nil,nil
	end
	for _,lamp in self.lamps or {} do
		lamp.light.Enabled,lamp.light.Brightness=false,0
		lamp.part.Material,lamp.part.Color=M.SmoothPlastic,COAL
		lamp.lit,lamp.shown=false,0
	end
	if self.jet then self.jet.Enabled=false end
end

function View:destroy()
	self:rest()
	unhook(self)
	self.ctx.engine=nil
	local room=self.ctx.roomLight
	if room then
		for _,lamp in self.lamps or {} do room.kit:forget(lamp.light) end
	end
	self.folder:Destroy()
end
return View
