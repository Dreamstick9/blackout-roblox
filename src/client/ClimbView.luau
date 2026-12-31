--!nonstrict
-- The climb, as one person sees it. The car never goes anywhere. What goes is the
-- shaft, and everybody standing in the car has to be sure that it is them.
--
-- HaulView moves whatever a hand is on. This moves what follows: the hatch on its
-- chain, the needles, the ropes, the plates it stands on, the gate when it is nobody's
-- hand that has it. It runs the shaft, it has every lamp in there, it leans the floor
-- under them, it holds the black while they are carried from one lift to the other, and
-- at the end it lets the morning in. Read BLACKOUT-Development/TheClimb.md first, then
-- ClimbRules, then the top of ClimbShell, which is where all the names come from.
--
-- The attributes on the model are the truth and the cues are only edges: a cue that
-- never came costs a jolt and nothing else. All of it is this client's own and none of
-- it can be stood on. Everything goes back where it was on every way out.
--
-- Read by anybody. The tables are kept, so read them and do not hold them:
--   ctx.climb   {on, stage, tries, lamps, pace, fell}. on while it has them. fell from
--               a loss in there until the next try is under them
--   ctx.glare   nil, or how much more light than usual has just come in on them, in
--               stops. WorldView adds it to the exposure
local View={}
View.__index=View
local V,C,A,XY,RGB=Vector3.new,CFrame.new,CFrame.Angles,Vector2.new,Color3.fromRGB
local UP,FLAT=Vector3.yAxis,V(1,0,1)
local M=Enum.Material
local noise,sin,abs,clamp,exp,max,min,floor,rad=math.noise,math.sin,math.abs,math.clamp,math.exp,math.max,math.min,math.floor,math.rad
local TAU=math.pi*2

-- The black. A fall is seen for as long as it takes to know what it is. Nobody waits
-- longer than LATE for a floor that has not come, whatever else is wrong.
local SEEN,LATE=.45,4
-- The shaft. What the set has of it comes round every sixteen studs, and that is all the
-- same shaft. So one lamp in LIT is still working, and somebody else's landing goes by
-- every REACH, with a number on it. Never quicker than FLASH a second past anybody.
local LIT,REACH,LOW,FLASH=3,48,-28,2.6
local FACE,FLANK=-3.52,11.5
-- How it takes up a speed: stiffness and how little it rings. Its own weight setting
-- off, pulling up, coming to the end of a rope, and dropping.
local MASS={start={7,4.4},ease={14,6.4},stop={150,15},drop={46,10}}
local NOMINAL={Rise=15,Roof=11,Pull=4,Fall=-70}
-- What it does to somebody standing in it. Radians, and studs a stud a second.
local HANG=rad(1.9)
local LIST={[3]=0,[2]=rad(.8),[1]=rad(-1.7),[0]=rad(3)}
local WEIGHT,SWAY,PRESS=rad(.5),rad(.42),.0085
-- Lamps. Two changes nearer together than DWELL are one change, and one that comes
-- before the last has been SETTLED with is only a change, with no stammer in it.
local DWELL,SETTLED=.45,1.3
local BLINK=1.5
local TURN=.42
local WARM,RED,COLD,EMBER=RGB(255,206,148),RGB(214,34,22),RGB(196,210,214),RGB(255,190,118)
local COAL,IRON=RGB(24,26,26),RGB(47,50,50)
-- The morning. Seconds for the light to come in, and for the last of it to go.
local LET,SHADE=4,1.2
local GLARE,BLEACH=2.2,.62
local FLOOR=.085
-- How far behind the gap the light in the gateway stands.
local THROW=1.35

local function smooth(t) t=clamp(t,0,1) return t*t*(3-2*t) end
local function between(t,a,b) return smooth((t-a)/(b-a)) end
local function part(parent,name,size,color,material,shape)
	local p=Instance.new("Part")
	p.Name,p.Size,p.Color,p.Material=name,size,color,material or M.Concrete
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	p.TopSurface,p.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
	if shape then p.Shape=shape end
	p.Parent=parent
	return p
end
local function light(kind,at,color,range,angle)
	local l=Instance.new(kind)
	l.Name="Lamp"
	l.Color,l.Range,l.Brightness,l.Shadows,l.Enabled=color,range,0,false,false
	if angle then l.Angle,l.Face=angle,Enum.NormalId.Front end
	l.Parent=at
	return l
end
-- ClimbLight has every lamp in there when it is there. Without it this has them.
local function elsewhere(self)
	local lights=self.ctx.climbLight
	return lights~=nil and lights.on==true
end
-- On only as long as it gives anything, and written only when it is not already so.
local function glow(l,value)
	if value<.012 then value=0 end
	if abs(l.Brightness-value)>.008 or value==0 and l.Brightness~=0 then l.Brightness=value end
	local on=value>0
	if l.Enabled~=on then l.Enabled=on end
end

function View.new(ctx)
	local shared=ctx.shared
	local module=shared and shared:FindFirstChild("ClimbRules")
	local rays=RaycastParams.new()
	rays.IncludeInstances={ctx.world:FindFirstChild("Scenery")}
	rays.RespectCanCollide=true
	local self=setmetatable({ctx=ctx,rules=module and require(module) or nil,rays=rays,clock=0,look=0,
		now={},share={on=false},pace=0,push=0,gone=0,tip=Vector3.zero,lean=Vector3.zero,
		height=0,needled=-1,lampAt=-9,arrivedAt=-9,stageAt=-9,rings={},nextRing=0,edges={},edged={},steps={},
		needles={},springs={},beacons={},groups={},ropes={},leaves={},sparks={},landings={},turned=0,shaken=0,feed=0,whole=0,nextCount=0,led={}},View)
	-- Without the numbers there is nothing to draw, and nobody misses it.
	if self.rules then ctx.climb=self.share end
	return self
end

-- What is so ---------------------------------------------------------------------------
local function base(self) return self.rules.Base end
-- A place in the car's own frame, and something stood there square to the car.
local function world(self,at) return self.rules.Base*at end
local function stood(self,at) return self.rules.Base*C(at) end
local function handle(self,name)
	local h=self.grips and self.grips[name]
	if h and h.Parent then return h end
	local folder=self.ctx.world:FindFirstChild("Handles")
	h=folder and folder:FindFirstChild(name)
	if self.grips then self.grips[name]=h end
	return h
end
-- Under my own hand it is where my hand is. Under anybody else's it is where HaulView
-- has drawn it, and with nobody to draw it, where the server last said.
local function reading(self,name)
	local hands=self.ctx.haulView
	local row=hands and hands.ids and hands.ids[name]
	if row and row.at then return row.at end
	local h=handle(self,name)
	local at=h and h:GetAttribute("At")
	return if type(at)=="number" then at else nil
end
local function read(self)
	local ctx,now=self.ctx,self.now
	local s=ctx.state
	local night=s and s.night
	local row=night and night.climb
	if type(row)~="table" then row=nil end
	local scene=ctx.world:FindFirstChild("Scenery")
	local model=self.model
	if not model or model.Parent==nil or model.Parent~=scene then
		model=scene and scene:FindFirstChild("Climb")
		if model~=self.model then self.model,self.bound=model,nil end
	end
	local function mark(name,or2)
		local value=model and model:GetAttribute(name)
		return if value~=nil then value else or2
	end
	local stage=mark("Stage",row and row.stage)
	if stage=="" then stage=nil end
	now.stage=stage
	now.next=mark("Next",row and row.next)
	now.began=mark("Began")
	now.portraitAt=mark("PortraitAt")
	now.portrait=mark("Portrait")
	now.front=mark("Front","Shaft")
	now.speed=mark("Speed",NOMINAL[stage or ""] or 0)
	now.lamps=mark("Lamps","On")
	now.cables=mark("Cables",row and row.cables or self.rules.Cables)
	now.height=mark("Height",row and row.height or stage and self.rules.Height[stage] or 0)
	now.at=mark("At",row and row.at or "")
	now.tries=mark("Tries",row and row.tries or 0)
	local broken=mark("Broken")
	if broken==nil and row and type(row.broken)=="table" then broken=table.concat(row.broken," ") end
	now.broken=broken or ""
	return s~=nil and s.phase=="Active" and night~=nil and stage~=nil
end
local function wrong(self,name) return string.find(" "..self.now.broken.." "," "..name.." ",1,true)~=nil end
-- Seconds into the stage, by the server's own clock if there is one to go by.
local function since(self)
	local began=self.now.began
	if began and workspace.GetServerTimeNow then return max(0,workspace:GetServerTimeNow()-began) end
	return self.clock-self.stageAt
end
local function eye()
	local camera=workspace.CurrentCamera
	return camera and camera.CFrame.Position
end
-- How hard something there is felt here.
local function felt(at,reach)
	local e=eye()
	return if e and at then clamp(1-(e-at).Magnitude/reach,0,1) else 0
end
local function calm(self) return self.ctx.settings.reduced==true end

-- A knock. Never enough to take a hand off what it is holding.
local function knock(self,k,seconds,pitch,roll)
	local e=self.ctx.eye
	if k<=.03 or calm(self) or not e then return end
	local hands=self.ctx.haulView
	if hands and hands.active and hands:active() then k*=.55 end
	if e.kick and (pitch or roll) then e:kick((pitch or 0)*k,0,(roll or 0)*k) end
	if e.shake then e:shake(min(1.3,k),seconds) end
end
local function drop(self,k)
	local e=self.ctx.eye
	if e and e.drop and not calm(self) then e:drop(k) end
end

-- What there is to run ---------------------------------------------------------------
-- All of it is made once, before anything moves, and never again.
local function emitter(parent,name,color,opts)
	local e=Instance.new("ParticleEmitter")
	e.Name=name
	e.Enabled,e.Rate=false,0
	e.Texture=opts.texture or "rbxasset://textures/particles/smoke_main.dds"
	e.Color=ColorSequence.new(color)
	e.Size=opts.size
	e.Transparency=opts.clear or NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.1,.45),
		NumberSequenceKeypoint.new(.6,.7),NumberSequenceKeypoint.new(1,1)})
	e.Lifetime,e.Speed=opts.life,opts.speed
	e.SpreadAngle=opts.spread or XY(30,30)
	e.Acceleration,e.Drag=opts.pull or V(0,-6,0),opts.drag or 0
	e.EmissionDirection=opts.way or Enum.NormalId.Bottom
	e.LightInfluence,e.LightEmission=opts.lit or 1,opts.own or 0
	e.Parent=parent
	return e
end
local function ghost(self,name,size)
	local p=part(self.loose,name,size,COAL)
	p.Transparency=1
	return p
end

-- A landing nobody stops at. Shut, between the rails, with a line of somebody's light
-- under one of them, and a number for whoever is counting.
local function landing(self,i)
	local model=Instance.new("Model")
	model.Name="Landing"
	model.Parent=self.ahead
	local row={parts={},offsets={},frames={},from=i*REACH}
	local function add(name,size,at,color,material)
		local p=part(model,name,size,color,material)
		table.insert(row.parts,p)
		table.insert(row.offsets,C(at))
		return p
	end
	add("Sill",V(8,.5,.36),V(0,0,FACE+.16),IRON,M.DiamondPlate)
	add("Door",V(3.9,9.2,.1),V(-1.98,4.9,FACE+.05),RGB(70,76,70),M.Metal)
	add("Door",V(3.9,9.2,.1),V(1.98,4.9,FACE+.05),RGB(62,68,63),M.Metal)
	add("Light",V(7.4,.05,.05),V(0,.28,FACE+.12),RGB(150,146,120),M.Neon).Transparency=if i==0 then .3 else 1
	local plate=add("Plate",V(1.5,1.5,.06),V(6.3,6.2,FACE+.05),RGB(150,146,124),M.Metal)
	local ui=Instance.new("SurfaceGui")
	-- The side of it that is toward the car.
	ui.Name,ui.Face,ui.SizingMode,ui.PixelsPerStud="Print",Enum.NormalId.Back,Enum.SurfaceGuiSizingMode.PixelsPerStud,40
	ui.LightInfluence,ui.MaxDistance=1,60
	ui.Parent=plate
	local ink=Instance.new("TextLabel")
	ink.Name="Ink"
	ink.BackgroundTransparency,ink.Size=1,UDim2.fromScale(1,1)
	ink.Font,ink.TextSize,ink.TextColor3,ink.Text=Enum.Font.Oswald,48,RGB(34,33,30),""
	ink.Parent=ui
	row.ink=ink
	return row
end

local function make(self)
	if self.made then return end
	self.made=true
	local folder=Instance.new("Folder")
	folder.Name="BlackoutClimb"
	self.folder=folder
	local function model(name) local m=Instance.new("Model") m.Name=name m.Parent=folder return m end
	self.ahead,self.loose,self.lane=model("Shaft"),model("Loose"),model("Stuck floor")
	-- A phone has no shadows to spare.
	self.handheld=self.ctx.mode~=nil and self.ctx.mode()=="Touch"
	for i=0,1 do self.landings[i+1]=landing(self,i) end
	-- One lamp down the side, for the slots over their heads. The light of it goes across
	-- the ceiling, and it is the only thing in the car that is really moving.
	local bulb=part(self.ahead,"Side lamp",V(.3,.6,.3),EMBER,M.Neon)
	self.side={part=bulb,lamp=light("PointLight",bulb,EMBER,24)}
	self.side.lamp.Shadows=not self.handheld

	-- What comes down off the roof, and out of the shaft.
	local sift=ghost(self,"Sift",V(2.6,.05,2.6))
	self.sift=sift
	self.grit=emitter(sift,"Rust",RGB(112,76,50),{size=NumberSequence.new({NumberSequenceKeypoint.new(0,.05),NumberSequenceKeypoint.new(1,.03)}),
		life=NumberRange.new(.6,1.1),speed=NumberRange.new(1,5),pull=V(0,-22,0),spread=XY(18,18),
		clear=NumberSequence.new({NumberSequenceKeypoint.new(0,.1),NumberSequenceKeypoint.new(.8,.3),NumberSequenceKeypoint.new(1,1)})})
	self.dust=emitter(sift,"Dust",RGB(132,122,104),{size=NumberSequence.new({NumberSequenceKeypoint.new(0,.3),NumberSequenceKeypoint.new(1,1.7)}),
		life=NumberRange.new(1,2.4),speed=NumberRange.new(.6,2.6),pull=V(0,-1.4,0),drag=1.6,spread=XY(40,40)})
	local rain=ghost(self,"Weep",V(14,.05,1.8))
	self.rain=rain
	rain.CFrame=stood(self,V(0,13,-1.9))
	self.weep=emitter(rain,"Water",RGB(150,166,172),{size=NumberSequence.new(.05),life=NumberRange.new(.7,1.1),speed=NumberRange.new(9,13),
		pull=V(0,-26,0),spread=XY(3,3),clear=NumberSequence.new({NumberSequenceKeypoint.new(0,.35),NumberSequenceKeypoint.new(1,.7)})})
	self.weep.Squash=NumberSequence.new(2.4)

	-- Two shoes and a breaker. A shoe goes on spitting for as long as it is slipping.
	for _,name in {"ClimbBrakeL","ClimbBrakeR","ClimbBreaker"} do
		local p=ghost(self,"Arc",V(.2,.2,.2))
		local breaker=name=="ClimbBreaker"
		-- The jaws of the one, and the drum of the other, a little behind its lever.
		local at,side=self.rules.Grips[name].at,if name=="ClimbBrakeL" then 1 else -1
		p.CFrame=if breaker then world(self,CFrame.lookAt(at+V(0,1.2,.5),at+V(0,.6,-2)))
			else world(self,CFrame.lookAt(at+V(-side*.35,-.7,-1.75),at+V(side*3,.5,-2.6)))
		self.sparks[name]={part=p,flash=0,lamp=light("PointLight",p,if breaker then RGB(186,208,255) else RGB(255,190,110),if breaker then 16 else 12),
			bits=emitter(p,"Bits",if breaker then RGB(214,226,255) else RGB(255,206,130),{size=NumberSequence.new(.07,0),life=NumberRange.new(.18,.6),
				speed=NumberRange.new(5,15),pull=V(0,-36,0),drag=1,spread=XY(62,62),way=Enum.NormalId.Front,lit=0,own=1,
				clear=NumberSequence.new(0,.6)})}
	end

	-- When it is red in there it is a red that goes round.
	local turner=ghost(self,"Turner",V(.2,.2,.2))
	self.turner={part=turner,lamp=light("SpotLight",turner,RED,19,96)}
	-- A rope that has gone, for as long as it takes to go.
	self.lash={parts={},frames={},at=-9}
	for i=1,6 do
		self.lash.parts[i]=part(nil,"Lash",V(2.1,.22,.22),RGB(148,150,143),M.Metal,Enum.PartType.Cylinder)
		self.lash.frames[i]=C()
	end
	-- The light of the car, thrown out of the gate. It stands close behind the gap, so what
	-- it lights out there is as wide as the gap is and ten times over: the wall at the end
	-- of a lane goes dark from the outside in. Round two corners there is no other clock.
	local spill=ghost(self,"Spill",V(.2,.2,.2))
	spill.CFrame=stood(self,V(0,5.6,THROW))
	self.spill=light("SpotLight",spill,WARM,60,140)
	self.spill.Shadows=true
	for i=1,2 do self.edges[i]=part(self.lane,"Leaf edge",V(.045,9.4,.045),Color3.fromRGB(128,20,12),M.Neon) end
	-- Rings on black water, one after another under whoever is running in it.
	for i=1,10 do
		local p=part(nil,"Ring",V(.02,1,1),RGB(120,138,142),M.Glass,Enum.PartType.Cylinder)
		p.Transparency=1
		self.rings[i]={part=p,at=-9}
	end
	local wet=ghost(self,"Splash",V(1.2,.05,1.2))
	self.wet=wet
	self.splash=emitter(wet,"Splash",RGB(150,166,170),{size=NumberSequence.new(.07,.03),life=NumberRange.new(.25,.5),speed=NumberRange.new(5,10),
		pull=V(0,-40,0),spread=XY(50,50),way=Enum.NormalId.Top,clear=NumberSequence.new(.3,.8)})
	-- What is outside.
	local day=ghost(self,"Morning",V(.2,.2,.2))
	day.CFrame=world(self,CFrame.lookAt(V(0,9,-16),V(0,3,9)))
	self.day=light("SpotLight",day,COLD,60,88)
	self.day.Shadows=true
end

-- The set. Found once, and again if it is ever another one. Every one of these may be
-- missing, and then there is nothing there to move.
local function gather(self)
	local model,now=self.model,self.now
	self.bound=true
	self.grips={}
	self.needles,self.springs,self.beacons,self.groups,self.ropes,self.leaves,self.led={},{},{},{},{},{},{}
	self.lid,self.run,self.shutter,self.pulse=nil,nil,nil,nil
	if not model then return end
	local function mover(name)
		local m=model:FindFirstChild(name,true)
		return if m and m:GetAttribute("Home") then m else nil
	end
	local function group(name)
		local g=self.groups[name]
		if not g then g={lamps={},glass={}} self.groups[name]=g end
		return g
	end
	self.pieces=0
	for _,p in model:GetDescendants() do
		if p:IsA("Light") then
			local name=p:GetAttribute("Lamp")
			if not name then continue end
			-- It may be looked at again after it has been turned down. Write it on the thing.
			local live=p:GetAttribute("Live")
			if not live then live=p.Brightness p:SetAttribute("Live",live) p:SetAttribute("Reach",p.Range) end
			table.insert(group(name).lamps,{lamp=p,live=live,hue=if name=="Car" then WARM else p.Color,range=p:GetAttribute("Reach")})
		elseif p:IsA("BasePart") then
			self.pieces+=1
			local name=p:GetAttribute("Glass")
			if name then
				-- Out, it is the same glass with a sixth of the colour in it.
				local tint=p:GetAttribute("Tint")
				if not tint then
					tint=p.Color
					if name=="Car" and now.lamps=="Red" then tint=WARM
					elseif p.Material~=M.Neon then tint=Color3.new(min(1,tint.R/.16),min(1,tint.G/.16),min(1,tint.B/.16)) end
					p:SetAttribute("Tint",tint)
				end
				table.insert(group(name).glass,{part=p,tint=tint})
			end
		end
		if not p:GetAttribute("Home") then continue end
		if string.match(p.Name,"^Needle[LR]?$") then table.insert(self.needles,p)
		elseif string.match(p.Name,"^Dent%d%d$") then table.insert(self.springs,{m=p,at=p:GetAttribute("Home").Position,sunk=0,now=0,v=0})
		elseif string.match(p.Name,"^Beacon%d+$") then table.insert(self.beacons,{m=p,turn=#self.beacons*1.9})
		elseif string.match(p.Name,"^Plate[LR]$") then table.insert(self.springs,{m=p,at=p:GetAttribute("Home").Position,sunk=0,now=0,v=0,wall=true}) end
	end
	self.lid,self.shutter=mover("HatchLid"),mover("Shutter")
	for _,name in {"ClimbLeafL","ClimbLeafR"} do self.leaves[name]=mover(name) end
	for i=1,self.rules.Cables do
		local m=model:FindFirstChild("Cable"..i,true)
		local rope=m and m.PrimaryPart
		if rope then
			-- It may be trembling when it is looked at.
			if not rope:GetAttribute("Rest") then rope:SetAttribute("Rest",rope.CFrame) end
			self.ropes[i]={part=rope,home=rope:GetAttribute("Rest")}
		end
	end
	-- What is in the reader has a lamp in it, and it goes with the tick.
	local tick=model:FindFirstChild("Pulse",true)
	if tick then self.pulse=tick:FindFirstChild("Lamp") or light("PointLight",tick,RED,7) end
	-- The shaft. One piece, and the same again every so many studs.
	local run=mover("Run")
	local core=run and run.PrimaryPart
	if core and run:GetAttribute("Axis") then
		local row={home=run:GetAttribute("Home"),axis=run:GetAttribute("Axis"),pitch=run:GetAttribute("Pitch") or run:GetAttribute("Travel") or 16,
			parts={},offsets={},frames={},lamps={}}
		for _,p in run:GetDescendants() do
			if p:IsA("BasePart") then
				table.insert(row.parts,p)
				table.insert(row.offsets,core.CFrame:ToObjectSpace(p.CFrame))
			end
		end
		local shaft=self.groups.Shaft
		if shaft then
			local down=base(self):VectorToObjectSpace(row.home:VectorToWorldSpace(row.axis)).Y
			for _,lamp in shaft.lamps do
				local holder=lamp.lamp.Parent
				local p=if holder:IsA("Attachment") then holder.Parent else holder
				lamp.y=base(self):PointToObjectSpace((row.home*core.CFrame:ToObjectSpace(p.CFrame)).Position).Y
				lamp.down=down
				for _,glass in shaft.glass do if glass.part==p then lamp.glass=glass end end
			end
			table.sort(shaft.lamps,function(a,b) return a.y<b.y end)
			row.lamps=shaft.lamps
		end
		self.run=row
	end
end

-- The whole of the set, and under them: their hands, and a floor.
local function ready(self)
	if not self.model then return false end
	for name in self.rules.Grips do if not handle(self,name) then return false end end
	if not self.run or not self.lid or not self.steady then return false end
	-- A quiet wire can give us the same half of the car twice.
	if self.pieces<(self.model:GetAttribute("Pieces") or 0) then return false end
	local at=self.root
	if not at or not workspace.Raycast then return true end
	return workspace:Raycast(at,-UP*9,self.rays)~=nil
end

-- They are carried from one lift to the other in the dark. Whatever they were looking at
-- in there they are still looking at: the car faces another way and so do they. On every
-- go after that they are put down facing what is coming through the gate, and that waits
-- until the last moment of the black, because nobody stands still in it.
local function look(self,here)
	local camera=workspace.CurrentCamera
	if not here or not camera or camera.CameraType~=Enum.CameraType.Custom or self.ctx.biteCamera then return end
	camera.CFrame=here
	camera.Focus=here*C(0,0,-2)
end
local function gateward(self)
	if not self.root then return nil end
	local from,to=self.root+UP*1.48,world(self,V(0,4.6,-.4))
	return if ((to-from)*FLAT).Magnitude>1 then CFrame.lookAt(from,to) else nil
end
local function arrive(self,was)
	local ctx=self.ctx
	self.arrivedAt,self.settled=self.clock,false
	-- The body may beat both the set and the first stage packet here.
	self.await=self.clock+LATE
	-- Nobody is ever up here for any other reason, whatever has been heard about it yet.
	if ctx.veil then self.dark=true ctx.veil:cut(1,3) end
	local markers=ctx.world:FindFirstChild("Markers")
	local sill=markers and markers:FindFirstChild("CarSill")
	local camera=workspace.CurrentCamera
	local first=was and sill and (was-sill.CFrame.Position).Magnitude<24 and (self.now.tries or 0)==0 and not self.tried
	self.facing=not first or nil
	if first and camera then
		local here=camera.CFrame
		look(self,C(here.Position)*(base(self).Rotation*sill.CFrame.Rotation:Inverse()*here.Rotation))
	end
end

-- The black ---------------------------------------------------------------------------
local function cover(self,on)
	local ctx,clock,now=self.ctx,self.clock,self.now
	local veil=ctx.veil
	local hold=false
	-- The dead have no floor to wait for, and somebody coming back has a page to press.
	if ctx.me.rejoining then hold=false
	elseif on then
		if now.stage=="Jolt" then hold=true
		elseif now.stage=="Fall" then hold=clock>=(self.fallAt or 0)
		elseif ctx.me.life=="Dead" or ctx.me.death~=nil then hold=false
		elseif not self.placed then hold=clock-self.onAt<LATE
		elseif not self.settled then
			self.settled=clock-self.arrivedAt>=.12 and ready(self) or clock-self.arrivedAt>LATE
			hold=not self.settled
		end
	elseif self.await then
		hold=clock<self.await
		if not hold then self.await=nil end
	end
	if not veil then self.dark=hold return end
	-- Every frame. A lens letting go of somebody who has just been given back their life
	-- opens it, and so does anybody else who was half way through a fade.
	if hold then
		self.dark=true
		if self.faded then self.faded=nil end
		veil:cut(1,3)
	elseif self.dark then
		-- Cut in, and cut out. What there is to see by is already lit.
		self.dark,self.snap=false,true
		if on and self.facing then look(self,gateward(self)) end
		self.facing=nil
		-- Whoever is looking out of a friend's helmet has a veil of their own.
		if on then veil:cut(if ctx.watching then .29 else 0) else veil:to(0,.35) end
		if on and not calm(self) then knock(self,.8,.5,-.01,.012) end
	end
end

function View:early(_dt)
	local ctx=self.ctx
	if not self.rules or not ctx.me then return end
	local s=ctx.state
	local body=ctx.player and ctx.player.Character
	local root=body and body:FindFirstChild("HumanoidRootPart")
	if not root or not s or s.phase~="Active" then
		self.root=nil
		if s and s.phase~="Active" then self.placed=nil end
		return
	end
	local at=root.CFrame.Position
	local inside,was=self.rules.within(at),self.root
	-- This is the first anybody knows of it, if the news of the stage is still behind.
	if inside and (not self.placed or was and (at-was).Magnitude>14 and self.now.stage=="Jolt") then arrive(self,was) end
	self.placed,self.root=inside,at
end

-- Going up -----------------------------------------------------------------------------
local function moving(self,dt,on)
	local now=self.now
	local want=if on then now.speed or 0 else 0
	-- A late view joins the same pass. Account for time already spent on the
	-- approach, even when a slow frame crossed the sill.
	local share,portrait=self.share,self.rules.Portrait
	local previous=share.approach
	share.approach,share.portrait=nil,nil
	if on and now.stage=="Roof" and now.portraitAt and now.portrait and now.broken=="" then
		local elapsed=max(0,workspace:GetServerTimeNow()-now.portraitAt)
		local left=portrait.Approach-elapsed
		if left>0 then
			share.approach=left
		elseif left+portrait.Hold>0 then
			share.portrait=left+portrait.Hold
			self.pace,self.push,want=0,0,0
		end
	end
	if type(want)~="number" or want~=want then want=0 end
	want=clamp(want,-160,160)
	local pace=self.pace
	local how=if want<-2 and want<pace then MASS.drop
		elseif now.stage=="Jam" or now.stage=="Halt" then MASS.stop
		elseif abs(want)<abs(pace) or want*pace<0 then MASS.ease else MASS.start
	local n=max(1,math.ceil(dt*120))
	local h=dt/n
	for _=1,n do
		self.push+=((want-self.pace)*how[1]-self.push*how[2])*h
		self.pace+=self.push*h
	end
	if want==0 and abs(self.pace)<.02 and abs(self.push)<.1 then self.pace,self.push=0,0 end
	local step=self.pace*dt
	if share.approach then self.pace,self.push=portrait.Speed,0 end
	if previous and (share.approach or share.portrait) then
		step=portrait.Speed*(previous-(share.approach or 0))
	end
	self.gone+=step
	self.share.pace,self.share.gone=self.pace,self.gone
end

-- What this display does to every other lamp there is, it does to these.
local function gain(self)
	local lights=self.ctx.lights
	return lights and lights.gain and lights.gain() or 1
end
local function tinted(row,level,tint)
	local q=floor(level*10+.5)
	if q==row.q and tint==row.shade then return end
	row.q,row.shade=q,tint
	row.part.Color=COAL:Lerp(tint or row.tint,clamp(q/10,0,1))
	row.part.Material=if q>0 then M.Neon else M.SmoothPlastic
end

local function pass(self,force)
	-- Going up from the stuck floor there is a shaft again, whoever has put it there yet.
	local front=self.now.front=="Shaft" or self.now.front=="Halt" and self.now.stage=="Rise"
	local want=if front then self.folder else nil
	if self.ahead.Parent~=want then self.ahead.Parent=want force=true end
	local much=0
	if front then
		local gone,run=self.gone,self.run
		if force or gone~=self.shown then
			self.shown=gone
			if run then
				local at=run.home*C(run.axis*(gone%run.pitch))
				for i,offset in run.offsets do run.frames[i]=at*offset end
				workspace:BulkMoveTo(run.parts,run.frames,Enum.BulkMoveMode.FireCFrameChanged)
			end
			for _,row in self.landings do
				local turns,y=floor((row.from-gone-LOW)/(REACH*2)),LOW+(row.from-gone-LOW)%(REACH*2)
				local at=world(self,C(0,y,0))
				for i,offset in row.offsets do row.frames[i]=at*offset end
				workspace:BulkMoveTo(row.parts,row.frames,Enum.BulkMoveMode.FireCFrameChanged)
				if row.turns~=turns then
					-- A new one, coming in at the top. It says what the needle does.
					row.turns=turns
					row.ink.Text=("%02d"):format(clamp(math.ceil(9*(1-(tonumber(self.now.height) or 0))),0,9))
				end
			end
			local y=LOW+(7.6-gone-LOW)%(REACH*2)
			self.side.y=y
			self.side.part.CFrame=stood(self,V(FLANK,y,7.6))
		end
		-- Two lamps to every REACH of it, at the most, and none at all once that would be a
		-- lamp quicker than anybody may be shown one.
		local rate=abs(self.pace)*1.5/REACH
		local quick=clamp((FLASH-rate)/.5,0,1)*self.feed*gain(self)
		if run and not elsewhere(self) then
			local turns=floor(gone/run.pitch)
			local off=gone%run.pitch
			for i,lamp in run.lamps do
				local lit=(i+turns)%LIT==0
				local y=lamp.y+lamp.down*off
				local level=if lit then quick*(1-between(abs(y-6),16,26)) else 0
				if lamp.lamp.Range~=26 then lamp.lamp.Range=26 end
				local casts=lit and not self.handheld
				if lamp.lamp.Shadows~=casts then lamp.lamp.Shadows=casts end
				glow(lamp.lamp,lamp.live*1.9*level)
				if lamp.glass then tinted(lamp.glass,if lit then self.feed else 0) end
			end
		end
		glow(self.side.lamp,if elsewhere(self) then 0 else 2.4*quick*(1-between(abs(self.side.y-10),14,26)))
		much=clamp(16+self.pace*.5,0,30)*(if calm(self) then .5 else 1)
	else self.shown=nil end
	-- Water falls. In a car that is going up it falls faster, and in one that is going
	-- down with it it hangs.
	much=floor(much/4+.5)*4
	if self.weep.Rate~=much then self.weep.Rate,self.weep.Enabled=much,much>0 end
	local fall=clamp(floor((11+self.pace)/4+.5)*4,1,60)
	if self.falling~=fall then
		self.falling=fall
		self.weep.Speed=NumberRange.new(fall*.85,fall*1.15)
	end
end

-- What it is like to stand in ------------------------------------------------------------
-- Which way the floor leans, as a turn about the car's own axes: Z is one side going
-- down, X is the back of it. The head goes with the floor whichever way it is facing.
local function sway(self,dt,on)
	local ctx,now,rules=self.ctx,self.now,self.rules
	local want=Vector3.zero
	if on then
		local roll=LIST[clamp(tonumber(now.cables) or 3,0,3)] or 0
		local pitch=0
		if wrong(self,"ClimbBrakeL") then roll+=HANG end
		if wrong(self,"ClimbBrakeR") then roll-=HANG end
		local mark=(rules.Marks :: any)[now.at]
		if mark and now.stage=="Roof" then
			roll-=WEIGHT*mark.X/rules.Half
			pitch+=WEIGHT*.7*(mark.Z-rules.Deep*.5)/rules.Half
		end
		if now.stage=="Pull" then pitch-=WEIGHT end
		want=V(pitch,0,roll)
	end
	self.tip+=((want-self.lean)*30-self.tip*6.5)*min(dt,1/20)
	self.lean+=self.tip*min(dt,1/20)
	local head=ctx.eye
	local camera=workspace.CurrentCamera
	if not on or calm(self) or not head or not head.ride or not camera then return end
	local quick=min(1,abs(self.pace)/16)
	local t=self.clock
	local lean=self.lean+V(SWAY*.5*noise(t*.7,8.2),0,SWAY*(noise(t*.9,3.3)+.35*sin(t*1.7)))*(.35+.65*quick)
	local turn=camera.CFrame:VectorToObjectSpace(base(self):VectorToWorldSpace(lean))
	local hands=ctx.haulView
	local k=if hands and hands.active and hands:active() then .6 else 1
	local y=-clamp(self.push*PRESS,-.2,.2)+.014*quick*noise(t*10.5,5.1)
	head:ride(.02*quick*noise(t*3.1,1.7)*k,y*k,turn.X*k,turn.Z*k)
end

-- Steel ------------------------------------------------------------------------------------
local function frame(m,amount)
	local home,axis,far=m:GetAttribute("Home"),m:GetAttribute("Axis") or Vector3.zAxis,(m:GetAttribute("Travel") or 1)*amount
	return home*(if m:GetAttribute("Motion")=="Slide" then C(axis*far) else CFrame.fromAxisAngle(axis,far))
end
-- Straight into the stop, once off it, and still.
local function landed(t) return if t<.38 then (t/.38)^2 else 1-.05*abs(sin((t-.38)*17))*exp(-(t-.38)*9) end
local function steel(self,dt)
	local now=self.now
	local still=calm(self)
	-- They have a spring in them, and somebody has been hitting the wall they hang on.
	local want=clamp(tonumber(now.height) or 0,0,1)
	self.height+=(want-self.height)*(1-exp(-dt*7))
	local at=clamp(self.height+(if still then 0 else .008*min(1,abs(self.pace)/12+self.shaken)*noise(self.clock*17,2.8)),-.02,1.02)
	if abs(at-self.needled)>.0006 then
		self.needled=at
		for _,m in self.needles do m:PivotTo(frame(m,at)) end
	end
	if self.lid then
		-- One hand over the other on the chain, and it comes to as it is hauled. When it
		-- is torn open nobody hauls it anywhere: it is thrown.
		local open=if wrong(self,"ClimbHatch") then clamp(1-(reading(self,"ClimbHatch") or 0),0,1) else 0
		local was=self.hatch or 0
		local go=was+(open-was)*(1-exp(-dt*(if open>was then 22 else 13)))
		if abs(open-go)<.001 then go=open end
		self.hatch=go
		local shown=go+(if go>.02 and not still then .03*self.shaken*noise(self.clock*19,6.6) else 0)
		if shown~=self.lidded then
			self.lidded=shown
			self.lid:PivotTo(frame(self.lid,shown))
		end
	end
	-- A leaf that is in somebody's hands is HaulView's. With nobody's on it, it is told
	-- where to be ten times a second, and somebody has to draw the way there.
	local hands=self.ctx.haulView
	for name,m in self.leaves do
		local h=handle(self,name)
		local row=hands and hands.ids and hands.ids[name]
		if row and row.at and h and h:GetAttribute("Kind")=="Haul" then self.led[name]=row.at continue end
		local to=m:GetAttribute("At") or 0
		local was=self.led[name] or to
		local go=was+(to-was)*(1-exp(-dt*12))
		if abs(to-go)<.0008 then go=to end
		if go~=was or self.led[name]==nil then m:PivotTo(frame(m,go)) end
		self.led[name]=go
	end
	-- The shutter behind them, which does not wait.
	if self.shutter and now.front=="Halt" then
		local down=(self.shutter:GetAttribute("At") or 0)>=.5
		if down~=self.dropped then
			self.dropped,self.dropAt=down,if down and self.dropped~=nil then self.clock else -9
		end
		local t=self.clock-self.dropAt
		if down and t<1 then self.shutter:PivotTo(frame(self.shutter,if still then min(1,t/.38) else landed(t))) self.dropping=true
		elseif self.dropping then self.dropping=nil self.shutter:PivotTo(frame(self.shutter,if down then 1 else 0)) end
	else self.dropped=nil end
	-- The ropes are never quite still while there is a car on them.
	local hum=if still then 0 else .05*min(1,abs(self.pace)/14)+.09*self.shaken
	if hum>.004 or self.humming then
		self.humming=hum>.004 or nil
		for i,rope in self.ropes do
			rope.part.CFrame=if self.humming then rope.home+V(hum*noise(self.clock*23,i*4.4),0,hum*noise(self.clock*21,i*7.1)) else rope.home
		end
	end
	local lash=self.lash
	if lash.at then
		local t=self.clock-lash.at
		if t>.9 or still then
			lash.at=nil
			for _,p in lash.parts do p.Parent=nil end
		else
			-- It goes up the way it was being pulled, and round everything on the way.
			for i,p in lash.parts do
				local k=smooth(t/.10)*(1.3-.12*i)
				lash.frames[i]=lash.from*C(k*noise(t*9,i*.7),(i-1)*2+22*t*t+1.5*t,.7*k*noise(t*8,i*.9+4))
					*A(k*.7*noise(t*9,i+2),0,math.pi*.5+k*noise(t*10,i+7))
			end
			workspace:BulkMoveTo(lash.parts,lash.frames,Enum.BulkMoveMode.FireCFrameChanged)
		end
	end
	-- It is standing on this one. It goes down a hand's breadth and part of the way back.
	for _,row in self.springs do
		if row.v==0 and row.now==row.sunk then continue end
		for _=1,2 do
			row.v+=((row.sunk-row.now)*230-row.v*13)*min(dt,1/20)*.5
			row.now+=row.v*min(dt,1/20)*.5
		end
		if abs(row.v)<.02 and abs(row.now-row.sunk)<.004 then row.v,row.now=0,row.sunk end
		local cf=frame(row.m,clamp(row.now,-.2,1.25))
		if row.m:IsA("BasePart") then row.m.CFrame=cf else row.m:PivotTo(cf) end
	end
	self.shaken*=exp(-dt*3.4)
end
-- How far it goes, in travels, and how much of that is for good.
local function dent(self,at,k,wall)
	local best,far
	for _,row in self.springs do
		if (row.wall==true)~=(wall==true) then continue end
		local d=((row.at-at)*(if wall then Vector3.one else FLAT)).Magnitude
		if not far or d<far then best,far=row,d end
	end
	if not best or far>6 then return end
	if not wall then best.sunk=min(.85,best.sunk+.14*k) end
	best.v=max(best.v,(if calm(self) then 5 else 14)*k)
end
local function sift(self,at,much)
	local down=base(self):PointToObjectSpace(at)
	self.sift.CFrame=stood(self,V(clamp(down.X,-8.6,8.6),self.rules.Tall-.25,clamp(down.Z,1.4,16.6)))
	local k=if calm(self) then .4 else 1
	self.grit:Emit(math.ceil(18*much*k))
	self.dust:Emit(math.ceil(7*much*k))
end
local function spark(self,name,count)
	local s=self.sparks[name]
	if not s then return end
	s.flash=1
	s.bits:Emit(if calm(self) then math.ceil(count/3) else count)
end

-- Lamps ----------------------------------------------------------------------------------------
-- A tube strikes with one false start and dies with one last try, and does neither twice.
local function strike(t)
	if t<=0 then return 0 end
	return .34*between(t,0,.05)*(1-between(t,.08,.17))+between(t,.27,.58)
end
local function die(t)
	if t<=0 then return 1 end
	return 1-.7*between(t,0,.06)+.46*between(t,.1,.19)-.76*between(t,.21,.44)
end
local OUTSIDE={Halt="Halt",Release="Halt",Yard="Yard",Post="Yard",Own=""}
local function lamps(self,dt,on)
	local now,clock=self.now,self.clock
	local still=calm(self)
	-- What the server says, but no quicker than a person may be made to look at it.
	local want=if now.stage=="Jolt" or now.stage=="Fall" then "Out" else now.lamps or "On"
	if want~=self.kind and (clock-self.lampAt>=DWELL or self.dark or self.kind==nil) then
		self.brisk=clock-self.lampAt<SETTLED
		self.kindWas,self.kind,self.lampAt=self.kind,want,clock
	end
	if self.snap then self.snap,self.kindWas,self.kind,self.lampAt=nil,nil,want,clock-9 end
	local t=clock-self.lampAt
	if self.dark then t=9 end
	local white,red=0,0
	local plain=still or self.brisk
	if self.kind=="On" then white=if plain then smooth(t/.4) else strike(t)
	elseif self.kindWas=="On" then white=if plain then 1-smooth(t/.4) else die(t) end
	if self.kind=="Red" then red=smooth((t-.15)/.35) elseif self.kindWas=="Red" then red=1-smooth(t/.25) end
	self.share.lamps=self.kind
	-- An old transformer with a lift on the end of it.
	local sag=if still then 1 else 1-.10*min(1,abs(self.push)/14)-.05*(noise(clock*1.3,4.4)+.5)-.12*self.shaken*max(0,noise(clock*2.1,9.9)*2)
	local power=gain(self)
	self.feed=max(white,red)*sag
	local ember=red>white
	local mine=not elsewhere(self)
	local car=self.groups.Car
	if car and mine then
		-- Red is a third of the light, and the rest of it is going round.
		for _,row in car.lamps do
			local hue=if ember then RED else row.hue
			if row.lamp.Color~=hue then row.lamp.Color=hue end
			glow(row.lamp,row.live*power*(if ember then .8*red else white*sag))
		end
		for _,row in car.glass do tinted(row,if ember then red*.8 else white*sag,if ember then RED else row.tint) end
	end
	-- Round and round, one sweep of any wall in more than two seconds.
	self.turned=(self.turned+dt*(if still then .12 else TURN)*TAU)%TAU
	local turner=self.turner
	if red>0 or turner.lamp.Enabled then
		turner.part.CFrame=stood(self,V(0,10.9,9))*A(0,self.turned,0)*A(rad(-20),0,0)
		glow(turner.lamp,if mine then 3.6*power*red else 0)
	end
	local halt=now.front=="Halt" and now.stage~="Rise"
	-- What it is changed for behind the bars is changed while there is nothing to see it by.
	local seen=if now.stage=="Jam" then between(since(self),.45,1.6) elseif now.stage=="Halt" then 1
		elseif now.stage=="Dawn" then between(since(self),.1,1.8) else 1-between(clock-self.stageAt,0,.2)
	for name,at in OUTSIDE do
		local group=self.groups[name]
		if not group or not mine then continue end
		local level=if at=="" then 1 elseif at==now.front then seen else 0
		for _,row in group.lamps do glow(row.lamp,row.live*power*level) end
		if at~="" then for _,row in group.glass do tinted(row,level) end end
	end
	if self.lane.Parent~=(if halt then self.folder else nil) then self.lane.Parent=if halt then self.folder else nil end
	if halt then
		for _,row in self.beacons do
			row.m:PivotTo(row.m:GetAttribute("Home")*CFrame.fromAxisAngle(row.m:GetAttribute("Axis") or UP,self.turned+row.turn))
		end
	end
	-- Beside what is broken. The breaker keeps its own for as long as there is no other
	-- light in there to find it by.
	local beat=if still then .9 else .3+.7*(.5+.5*sin(clock*BLINK*TAU))
	for name in self.rules.Grips do
		local row=self.groups[name]
		if not row or not mine then continue end
		local h=handle(self,name)
		local alarmed=on and not self.dark and (h and h:GetAttribute("Alarm")==true or wrong(self,name)
			or name=="ClimbBreaker" and self.kind=="Out")
		local level=row.level or 0
		level+=((if alarmed then 1 else 0)-level)*(1-exp(-dt*(if alarmed then 16 else 7)))
		if level<.01 then level=0 end
		row.level=level
		for _,lamp in row.lamps do glow(lamp.lamp,1.7*lamp.live*power*level*beat) end
		for _,glass in row.glass do tinted(glass,level*beat) end
	end
	-- One small red light in the reader, that something else can hear.
	if self.pulse then
		local ticking=on and now.stage=="Pull" and (self.model:GetAttribute("Band") or 1)==1
		glow(self.pulse,if not ticking then 0 elseif still then .8*power else 2.4*power*max(0,1-(clock*2%1)*4))
	end
	-- Sparks go out quicker than they can be counted.
	for name,s in self.sparks do
		local slipping=on and name~="ClimbBreaker" and wrong(self,name) and self.pace<-.5
		if s.bits.Enabled~=slipping then
			s.bits.Enabled=slipping
			s.bits.Rate=if slipping then (if still then 14 else 60) else 0
		end
		if s.flash>0 then
			s.flash=if s.flash<.03 then 0 else s.flash*exp(-dt*13)
		end
		local steady=if slipping then .35 else 0
		glow(s.lamp,(if still then 1 else 4)*max(s.flash,steady)*power)
	end
end

-- The stuck floor --------------------------------------------------------------------------------
local function halt(self,dt)
	local now=self.now
	local on=now.front=="Halt" and now.stage~="Rise"
	if not on then
		glow(self.spill,0)
		if self.ringing then
			self.ringing=nil
			for _,row in self.rings do row.part.Parent=nil row.at=-9 end
		end
		return
	end
	self.ringing=true
	-- A leaf stands where its handle does. What is left of the gap is a strip of light,
	-- and it has a red edge on each side for whoever is too far off to see the steel.
	local left,right=self.rules.gap(clamp(self.led.ClimbLeafL or reading(self,"ClimbLeafL") or 0,0,1),clamp(self.led.ClimbLeafR or reading(self,"ClimbLeafR") or 0,0,1))
	for i,x in {left,right} do
		if self.edged[i]~=x then
			self.edged[i]=x
			self.edges[i].CFrame=stood(self,V(x+(if i==1 then -.07 else .07),4.95,-.16))
		end
	end
	self.spill.Parent.CFrame=stood(self,V((left+right)*.5,5.6,THROW))
	local wide=floor(clamp(2*math.deg(math.atan((right-left)*.5/THROW)),6,150)+.5)
	if self.spill.Angle~=wide then self.spill.Angle=wide end
	glow(self.spill,if elsewhere(self) then 0 else 5*gain(self)*smooth((right-left)/.8)*(if now.stage=="Halt" then between(self.clock-self.stageAt,0,.7) else 0))
	-- Everybody who is running in it.
	local clock=self.clock
	if clock>=self.nextRing then
		self.nextRing=clock+(if calm(self) then .5 else .24)
		local players=game:GetService("Players")
		for _,player in if players.GetPlayers then players:GetPlayers() else {self.ctx.player} do
			local body=player.Character
			local root=body and body:FindFirstChild("HumanoidRootPart")
			if not root then continue end
			local at=base(self):PointToObjectSpace(root.CFrame.Position)
			local was=self.steps[player]
			self.steps[player]=at
			if at.Z>-4 or at.Z<-120 or at.Y>7 or not was or ((at-was)*FLAT).Magnitude<.8 then continue end
			local free=self.rings[1]
			for _,row in self.rings do if row.at<free.at then free=row end end
			free.at,free.place=clock,world(self,V(at.X,FLOOR,at.Z))
			free.part.Parent=self.lane
			self.wet.CFrame=C(free.place)
			self.splash:Emit(if calm(self) then 3 else 9)
		end
	end
	for _,row in self.rings do
		local t=(clock-row.at)/1.1
		if t>=1 or not row.place then
			if row.part.Parent then row.part.Parent=nil end
			continue
		end
		local wide=.7+3.4*math.sqrt(t)
		row.part.Size=V(.02,wide,wide)
		row.part.CFrame=C(row.place)*A(0,0,math.pi*.5)
		row.part.Transparency=.62+.38*t
	end
end

-- The morning -----------------------------------------------------------------------------------------
-- Everything that is changed out there is written down first, and only what was
-- written down is ever put back.
local DAY={Ambient=RGB(112,120,130),OutdoorAmbient=RGB(142,152,164),Brightness=1.15,ClockTime=6.7,EnvironmentDiffuseScale=.55,EnvironmentSpecularScale=.45}
local AIR={Density=.36,Haze=2.1,Color=RGB(168,176,184),Decay=RGB(116,124,134)}
local function blend(a,b,k)
	return if type(a)=="number" then a+(b-a)*k else a:Lerp(b,k)
end
local function night(self)
	local kept=self.kept
	if not kept then return end
	self.kept=nil
	for _,row in kept do row.on[row.name]=row.was end
	if self.grade then self.grade.Enabled=false self.grade.Parent=nil end
	self.ctx.glare=nil
end
local function morning(self,t)
	local lighting=game:GetService("Lighting")
	if not self.kept then
		local kept={}
		self.kept=kept
		local function keep(on,list) for name,to in list do table.insert(kept,{on=on,name=name,was=on[name],to=to}) end end
		keep(lighting,DAY)
		for _,child in lighting:GetChildren() do if child:IsA("Atmosphere") then keep(child,AIR) end end
		if not self.grade then
			self.grade=Instance.new("ColorCorrectionEffect")
			self.grade.Name="BlackoutMorning"
		end
		self.grade.Parent=lighting
		self.grade.Enabled=true
	end
	local k=smooth(t/LET)
	-- The hour is only which way the light falls. Nobody is to see it go round.
	for _,row in self.kept do row.on[row.name]=if row.name=="ClockTime" then row.to else blend(row.was,row.to,k) end
	-- It is far too much, and all of it is there at once: there was a wall outside that gate
	-- a moment ago. Then it is only a morning. Nobody who would rather not is dazzled. They
	-- have it come up on them out of the dark.
	local flood=if calm(self) then 0 else between(t,0,.12)*exp(-max(0,t-.4)/.98)
	self.ctx.glare=.12*k+GLARE*flood
	self.grade.Brightness=BLEACH*flood
	self.grade.Contrast=-.22*flood+.02*k
	self.grade.Saturation=.10*k-.22*flood
	self.grade.TintColor=Color3.new(1,1,1):Lerp(RGB(226,236,248),k)
	glow(self.day,7*gain(self)*between(t,.1,1.6))
end

-- Coming and going ---------------------------------------------------------------------------------------
-- Everything here put away, and everything that is somebody else's put back.
local function away(self)
	if not self.shown and not self.kept and not self.out then return end
	self.out=nil
	night(self)
	self.shown=nil
	self.pace,self.push,self.gone=0,0,0
	self.tip,self.lean=Vector3.zero,Vector3.zero
	if self.made then
		self.folder.Parent=nil
		for _,row in self.rings do row.part.Parent=nil row.at=-9 end
		glow(self.side.lamp,0)
		glow(self.turner.lamp,0)
		for _,row in self.sparks do row.flash=0 row.bits.Enabled=false glow(row.lamp,0) end
		for _,p in self.lash.parts do p.Parent=nil end
		self.lash.at=nil
		glow(self.spill,0)
		glow(self.day,0)
		self.weep.Enabled=false
		self.weep.Rate=0
	end
	if self.pulse then glow(self.pulse,0) end
	-- As the set was found, which is how it hangs there all night with nobody in it. The
	-- lamps in it that are the server's to switch are left the way it has them.
	local out=self.now.front
	for name,group in self.groups do
		local lit=name=="Car" or name=="Own" or name=="Shaft" and out=="Shaft" or OUTSIDE[name]==out
		for _,row in group.lamps do
			local l=row.lamp
			if not l.Parent then continue end
			l.Brightness,l.Color,l.Range,l.Enabled=row.live,row.hue,row.range,lit
			if name=="Shaft" then l.Shadows=false end
		end
		for _,row in group.glass do
			if row.part.Parent then
				row.part.Color=if lit then row.tint else Color3.new(row.tint.R*.16,row.tint.G*.16,row.tint.B*.16)
				row.part.Material=if lit then M.Neon else M.SmoothPlastic
			end
			row.q,row.shade=nil,nil
		end
		group.level=nil
	end
	local function home(m) if m.Parent then m:PivotTo(m:GetAttribute("Home")) end end
	for _,row in self.springs do
		row.sunk,row.now,row.v=0,0,0
		if row.m:IsA("BasePart") then row.m.CFrame=row.m:GetAttribute("Home") else home(row.m) end
	end
	for _,m in self.needles do home(m) end
	if self.lid then home(self.lid) end
	for _,rope in self.ropes do if rope.part.Parent then rope.part.CFrame=rope.home end end
	if self.run and out=="Shaft" and self.run.parts[1] and self.run.parts[1].Parent then
		for i,offset in self.run.offsets do self.run.frames[i]=self.run.home*offset end
		workspace:BulkMoveTo(self.run.parts,self.run.frames,Enum.BulkMoveMode.FireCFrameChanged)
	end
	if self.led then table.clear(self.led) end
	self.humming,self.dropped,self.dropping=nil,nil,nil
	self.opened,self.faded=nil,nil
	self.hatch,self.lidded,self.kind,self.kindWas,self.lampAt=nil,nil,nil,nil,-9
	self.height,self.needled,self.shaken=0,-1,0
	table.clear(self.steps)
end

-- A stage has begun. Once each, from the cue or from the model, whichever is first.
local enter={}
function enter.Doors(self)
	-- Somebody going round again finds the car as it was before any of it.
	for _,row in self.springs do row.sunk=0 row.v=.03 end
end
function enter.Rise(self) knock(self,.7,.6,-.012,.006) end
function enter.Jam(self)
	-- It stops, and they do not.
	drop(self,.55)
	knock(self,1.25,.6,-.05,.016)
end
function enter.Halt(self) knock(self,.4,.7) end
function enter.Pull(self) knock(self,.8,.5,-.02,-.012) end
function enter.Fall(self)
	drop(self,1)
	knock(self,1.3,.9,.03,.03)
end
function enter.Dawn(self) drop(self,.3) knock(self,.5,.5,-.016,0) end
local function stage(self,name)
	if self.stage==name then return end
	local before=self.stage
	self.stage,self.stageAt=name,self.clock
	if name=="Fall" then
		-- Only somebody who was standing in it sees it go.
		self.fallAt=if before and before~="Jolt" and not self.dark then self.clock+SEEN else 0
	elseif name=="Jolt" and before then self.tried=true end
	if before and enter[name] then enter[name](self) end
end

function View:step(dt)
	if not self.rules then return end
	dt=clamp(dt,0,.25)
	self.clock+=dt
	local ctx=self.ctx
	local s,me=ctx.state,ctx.me
	if not s or not me then return end
	local share,now=self.share,self.now
	if self.epoch~=s.epoch then
		-- Between one try and the next it is black, and stays so until there is a car.
		if self.epoch~=nil and share.fell and s.phase=="Active" then self.await=self.clock+2.5 end
		self.epoch,self.stage=s.epoch,nil
	end
	local on=read(self)
	-- It has been taken down. What was in it is nobody's to put back.
	if not self.model and not self.bound then gather(self) end
	if s.phase=="Lost" then
		if share.on then share.fell,self.tried=true,true end
	elseif s.phase~="Active" then
		share.fell,self.tried,self.await=nil,nil,nil
	end
	local act=s.night and s.night.act
	if (on or act and act>=6) and not self.made and s.phase=="Active" then
		make(self)
	end
	if on and not share.on then
		self.onAt,self.settled=self.clock,false
		if self.arrivedAt<self.clock-1 then self.arrivedAt=self.clock end
	end
	if on then self.await=nil end
	share.on,share.stage,share.tries=on,now.stage,now.tries
	if not on then
		-- They are standing in a morning that ends when it is dark, and not before.
		if s.phase=="Won" and (self.kept or self.opened) then
			self.left=self.left or self.clock+1
			if self.clock<self.left and (not ctx.veil or ctx.veil.alpha<1) then return end
		end
		self.left=nil
		if self.dark or self.await then cover(self,false) end
		away(self)
		return
	end
	self.left=nil
	if share.fell and not self.dark and now.stage~="Jolt" and now.stage~="Fall" then share.fell=nil end
	-- It is put up while they are on their way to it, and it comes over the wire in
	-- pieces. Look again for as long as there is more of it than there was.
	if self.model and (not self.bound or self.clock>=self.nextCount) then
		if not self.bound then self.whole=self.clock+8 end
		self.nextCount=self.clock+(if self.clock<self.whole then .3 else 2)
		local count=#self.model:GetDescendants()
		self.steady=self.bound and count==self.count and self.run~=nil and self.lid~=nil
		if not self.steady then
			self.count=count
			gather(self)
			self.shown=nil
		end
	end
	self.out=true
	stage(self,now.stage)
	if self.folder.Parent~=workspace then self.folder.Parent=workspace end
	cover(self,true)
	if s.paused then return end
	moving(self,dt,on)
	pass(self,self.shown==nil)
	sway(self,dt,on)
	steel(self,dt)
	lamps(self,dt,on)
	halt(self,dt)
	-- It never stands quite still up there, and the roof never lets it forget.
	if now.stage=="Roof" and now.at~="" and self.clock>=self.look then
		self.look=self.clock+.3+.25*(noise(self.clock*3,7.7)+.5)
		local mark=(self.rules.Marks :: any)[now.at]
		if mark then sift(self,world(self,mark),.16) end
	end
	if now.stage=="Dawn" then
		local t=since(self)
		if not self.opened then
			self.opened=true
			if calm(self) and t<1 and ctx.veil then ctx.veil:cut(1,3) ctx.veil:to(0,1.7,3) end
		end
		if not elsewhere(self) then morning(self,t) end
		if t>=self.rules.Dawn-SHADE and not self.faded and not self.dark and ctx.veil then
			self.faded=true
			ctx.veil:to(1,SHADE,3)
		end
	elseif self.kept then night(self) glow(self.day,0) end
end

-- News from the server -----------------------------------------------------------------------------------------
local act={}
function act.ClimbStage(self,_,detail)
	-- The black has to be there before they are moved, and this is the first of the news.
	if detail=="Jolt" and self.ctx.veil then
		if not self.share.on and not self.await then self.await=self.clock+LATE end
		self.dark=true
		self.ctx.veil:cut(1,3)
	end
end
function act.ClimbArm(self,pos) knock(self,.22*felt(pos or world(self,V(0,4,0)),14),.3) end
function act.ClimbLatch(self,pos)
	knock(self,.75*felt(pos,22),.35,-.01,.006)
	self.shaken=max(self.shaken,.5)
	sift(self,world(self,V(0,0,1.4)),.8)
end
function act.ClimbPinch(self,pos)
	knock(self,.9*felt(pos or world(self,V(0,5,0)),24),.45,.012,-.008)
	self.shaken=1
	sift(self,world(self,V(0,0,1)),1)
end
function act.ClimbStart(self)
	-- It takes the weight of all of them at once.
	knock(self,1,.7,-.02,-.014)
	drop(self,-.5)
	self.shaken=1
	sift(self,world(self,V(0,0,4)),1)
end
function act.ClimbStep(self,pos)
	if not pos then return end
	local k=.35+.65*felt(pos,16)
	knock(self,.42*k,.28,-.008,0)
	self.shaken=max(self.shaken,.35)
	dent(self,pos,k)
	sift(self,pos,.55*k)
end
function act.ClimbWarn(self,pos,detail)
	local mark=(self.rules.Marks :: any)[detail or ""]
	local at=if mark then world(self,mark) else pos
	if at then dent(self,at,.8) sift(self,at,1.1) end
	knock(self,.3,.4)
	self.shaken=max(self.shaken,.4)
	if detail=="ClimbBreaker" then spark(self,detail,6) end
end
function act.ClimbBreak(self,pos,detail)
	self.shaken=1
	if detail=="ClimbBreaker" then
		spark(self,detail,40)
		knock(self,.45,.3)
	elseif detail=="ClimbHatch" then
		knock(self,1.1,.55,.02,.012)
		sift(self,world(self,self.rules.Hatch),2)
	else
		-- The floor goes, and it goes on one side first.
		spark(self,detail or "",34)
		drop(self,.8)
		knock(self,1.2,.7,.02,if detail=="ClimbBrakeR" then -.045 else .045)
	end
	if pos then sift(self,pos,1.2) end
end
function act.ClimbMend(self,_,detail)
	local name=string.match(detail or "","^%S+") or ""
	if name=="ClimbBreaker" then spark(self,name,18)
	elseif name=="ClimbHatch" then knock(self,.7,.35,-.014,0) sift(self,world(self,self.rules.Hatch),.8)
	else
		spark(self,name,10)
		drop(self,-.45)
		knock(self,.7,.35,-.012,if name=="ClimbBrakeR" then .016 else -.016)
	end
end
function act.ClimbSnap(self,_,detail)
	self.shaken=1
	local rope=self.ropes[(tonumber(detail) or 0)+1]
	if rope then
		self.lash.at,self.lash.from=self.clock,stood(self,V(base(self):PointToObjectSpace(rope.home.Position).X,5.4,base(self):PointToObjectSpace(rope.home.Position).Z))
		for _,p in self.lash.parts do p.Parent=self.folder end
	end
	drop(self,1)
	knock(self,1.3,1,.034,.05)
	sift(self,world(self,V(0,0,9)),2.2)
end
function act.ClimbBang(self,pos)
	knock(self,.3*felt(pos,9),.16,.006,0)
	if pos then dent(self,pos,1.4,true) end
	if pos then sift(self,pos,.3) end
end
function act.ClimbLure(self,pos) if pos then sift(self,pos,1) end end
function act.ClimbOpen(self) knock(self,.45,1.1) end
function act.ClimbRelease(self,pos) knock(self,.6*felt(pos,26),.4) end
function act.ClimbBurst(self,pos) knock(self,1.1*(.2+.8*felt(pos,60)),.8,.02,.02) end
function act.ClimbShut(self) knock(self,.9,.4,-.014,0) self.shaken=.8 end
function act.ClimbClamber(self,_,detail)
	knock(self,.35+.2*clamp(tonumber(detail) or 1,1,3),.5,-.01,.01)
	drop(self,.2)
end
function act.ClimbDive(self) drop(self,-.6) knock(self,.7,.5) end
function act.ClimbFall(self) self.shaken=1 end
function act.ClimbTop(self) drop(self,.4) knock(self,.8,.6,-.03,0) end

function View:cue(kind,pos,detail,_epoch)
	if not self.rules or string.sub(kind,1,5)~="Climb" then return end
	local s=self.ctx.state
	if not s or s.phase~="Active" or not s.night or not self.made and kind~="ClimbStage" then return end
	local fn=act[kind]
	if fn then fn(self,pos,if detail~=nil then tostring(detail) else nil) end
end

function View:destroy()
	if self.dark and self.ctx.veil then self.ctx.veil:to(0,.3) end
	self.dark=nil
	self.out=true
	away(self)
	if self.folder then self.folder:Destroy() end
	for _,row in self.rings do row.part:Destroy() end
	for _,p in self.lash and self.lash.parts or {} do p:Destroy() end
	if self.pulse then self.pulse:Destroy() end
	if self.grade then self.grade:Destroy() end
	if self.ctx.climb==self.share then self.ctx.climb=nil end
end

return View
