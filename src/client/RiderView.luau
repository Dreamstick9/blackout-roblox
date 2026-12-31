--!nonstrict
-- The needle by the gate and the other one inside, and everything there is to be seen and
-- heard of him while he is on the roof of the lift. The server says what is true. In here
-- it is only drawn: src/server/Rider.luau has the rules.
--
-- Plain parts, each with one name, so that a sculpted one can take its place later:
--   RiderDial, RiderDialInside     a counting dial, 2.0 across, 0 to 6, with a lamp of its
--                                  own as weak as a match
--   RiderPrints                    twelve wet feet from the way in to the back wall of the car
--   RiderFingers                   four fingers over the top of the gate
-- NightView runs this: new(ctx), step, cue and destroy.
local View={}
View.__index=View
local V,C,A,RGB=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local UP,M,S=Vector3.yAxis,Enum.Material,Enum.PartType
local sin,cos,rad,exp,clamp,abs,pi=math.sin,math.cos,math.rad,math.exp,math.clamp,math.abs,math.pi

local IRON,BRASS,ENAMEL,INK,BLACK=RGB(49,54,49),RGB(143,111,62),RGB(188,178,148),RGB(38,33,27),RGB(17,16,15)
local WATER,SHEEN,TAR,PELT=RGB(20,27,26),RGB(122,140,138),RGB(13,12,12),RGB(22,19,17)
local MATCH=RGB(255,171,92)
-- In the frame of the sill, as Room_L09 has it: +X along the wall, +Z into the car, 0 on
-- the floor. Out on the post, and in on the back wall between two of its folds.
local OUTER=C(8.6,4.55,-.95)
local INNER=C(7.1,4.8,17.5)
local NEAR,GONE=84,104
-- Degrees to either side of straight up, for nought and for six.
local FROM,EACH,MOST=-120,40,6
local STEP=.3
-- Twelve feet. When the first of them comes down after the motor has begun, and the next.
local PRINTS,FIRST,PACE=12,.38,.4
local START,WALL,MIDDLE,WIDE,LONG=-27.5,16.35,1.15,.52,1.62
local MOTOR=5
local HOLD=2

local function ease(t) t=clamp(t,0,1) return t*t*(3-2*t) end
local function part(parent,name,size,cf,color,material,shape)
	local p=Instance.new("Part")
	p.Name,p.Size,p.CFrame,p.Color,p.Material=name,size,cf,color,material or M.Metal
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	p.TopSurface,p.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
	if shape then p.Shape=shape end
	p.Parent=parent
	return p
end
-- Something round that is not a ball.
local function blot(parent,name,size,cf,color,material)
	local p=part(parent,name,size,cf,color,material or M.SmoothPlastic)
	local round=Instance.new("SpecialMesh")
	round.MeshType=Enum.MeshType.Sphere
	round.Parent=p
	return p
end
-- A flat round thing that looks the way at does.
local function disc(parent,name,across,deep,at,color,material)
	return part(parent,name,V(deep,across,across),at*A(0,pi/2,0),color,material,S.Cylinder)
end

-- What it sounds like: a recording of its own if there is one, or else what comes nearest.
local function play(self,name,pos,amount,pitch,delay,other,much,high)
	local dread=self.ctx.dread
	if not dread or not dread.foley or not pos then return end
	local rack=dread.rack
	if name and rack and rack.has and rack:has(name) then dread:foley(name,pos,amount,pitch,delay)
	elseif other then dread:foley(other,pos,amount*(much or 1),pitch*(high or 1),delay) end
end

-- The dial ------------------------------------------------------------------------------
local function angle(value) return rad(FROM+EACH*clamp(value,0,MOST)) end

local function dial(self,name,at)
	local m=Instance.new("Model")
	m.Name=name
	-- It has hung here since the works were built, and somebody has always hit it to be sure.
	part(m,"Backing",V(2.28,2.5,.1),at*C(0,-.06,.17),IRON,M.CorrodedMetal)
	for _,x in {-.98,.98} do
		for _,y in {-1.14,1.02} do disc(m,"Bolt",.17,.09,at*C(x,y,.1),BRASS:Lerp(IRON,.55)) end
	end
	disc(m,"Case",2,.26,at*C(0,0,.03),IRON:Lerp(BLACK,.25))
	disc(m,"Bezel",1.94,.05,at*C(0,0,-.115),BRASS)
	disc(m,"Shadow",1.76,.02,at*C(0,0,-.145),BLACK)
	local face=disc(m,"Face",1.7,.02,at*C(0,0,-.152),ENAMEL,M.SmoothPlastic)
	face.Reflectance=.02
	-- Chipped, where the enamel has gone from the edge of it.
	for i,x in {.71,-.62,.18} do
		blot(m,"Chip",V(.2-.03*i,.13,.012),at*C(x,-.42+.2*i-(if i==3 then .95 else 0),-.163)*A(0,0,i),IRON:Lerp(BLACK,.4),M.CorrodedMetal)
	end
	local sheet=part(m,"Numbers",V(1.7,1.7,.01),at*C(0,0,-.166),ENAMEL,M.SmoothPlastic)
	sheet.Transparency=1
	local gui=Instance.new("SurfaceGui")
	gui.Name,gui.Face,gui.LightInfluence,gui.MaxDistance="Print",Enum.NormalId.Front,1,70
	gui.CanvasSize=Vector2.new(340,340)
	gui.Parent=sheet
	local function word(text,x,y,w,h,font)
		local label=Instance.new("TextLabel")
		label.BackgroundTransparency,label.TextScaled,label.Font=1,true,font or Enum.Font.SourceSansBold
		label.TextColor3,label.Text=INK,text
		label.AnchorPoint,label.Position,label.Size=Vector2.new(.5,.5),UDim2.fromScale(x,y),UDim2.fromScale(w,h)
		label.Parent=gui
	end
	for i=0,MOST*2 do
		local a=angle(i*.5)
		local whole=i%2==0
		local mark=Instance.new("Frame")
		mark.AnchorPoint,mark.BorderSizePixel,mark.BackgroundColor3=Vector2.new(.5,.5),0,INK
		mark.Size=UDim2.fromScale(if whole then .022 else .012,if whole then .09 else .055)
		local r=if whole then .435 else .45
		mark.Position,mark.Rotation=UDim2.fromScale(.5+r*sin(a),.5-r*cos(a)),math.deg(a)
		mark.Parent=gui
		if whole then word(tostring(i//2),.5+.315*sin(a),.5-.315*cos(a),.17,.17) end
	end
	word("PERSONS",.5,.82,.3,.075,Enum.Font.SourceSans)
	-- Round the middle of the dial, clockwise for whoever stands in front of it.
	local arrow={
		part(m,"Needle",V(.05,.66,.016),at,BLACK,M.Metal),
		part(m,"Needle",V(.1,.2,.016),at,BLACK,M.Metal),
	}
	local offsets={C(0,.31,-.185),C(0,-.16,-.185)}
	disc(m,"Hub",.17,.07,at*C(0,0,-.195),BRASS)
	local glass=disc(m,"Glass",1.72,.015,at*C(0,0,-.24),RGB(150,164,156),M.Glass)
	glass.Transparency,glass.Reflectance=.86,.06
	-- A tin shade with a bulb in it that nobody has changed. It is on a wire of its own.
	part(m,"Shade",V(.62,.05,.44),at*C(0,1.17,-.22)*A(rad(-24),0,0),IRON,M.CorrodedMetal)
	part(m,"Conduit",V(.07,1.3,.07),at*C(.2,1.86,.12),IRON)
	local bulb=blot(m,"Match",V(.1,.13,.1),at*C(0,1.06,-.26),MATCH,M.Neon)
	local lamp=Instance.new("PointLight")
	lamp.Name,lamp.Color,lamp.Range,lamp.Brightness,lamp.Shadows="Match",MATCH,4.6,.5,false
	lamp.Parent=bulb
	m.Parent=self.folder
	return {model=m,at=at,arrow=arrow,offsets=offsets,lamp=lamp,shown=nil}
end
local function point(row,turn)
	if row.shown and abs(row.shown-turn)<.0008 then return end
	row.shown=turn
	for i,p in row.arrow do p.CFrame=row.at*A(0,0,turn)*row.offsets[i] end
end

-- One number at a time, and one knock for each. It is hardly ever more than one.
local function count(self,dt,n)
	n=clamp(n,0,MOST)
	if not self.value then
		self.value,self.turn,self.spin=n,angle(n),0
	elseif self.value~=n and self.clock>=self.nextStep then
		self.nextStep=self.clock+STEP
		self.value+=if n>self.value then 1 else -1
		self.knocks+=1
		-- The two faces share one mechanism. Hear it at the nearer face.
		local eye=workspace.CurrentCamera.CFrame.Position
		local outer,inner=self.outer.at.Position,self.inner.at.Position
		local near=(outer-eye).Magnitude<=(inner-eye).Magnitude
		local at=if near then outer else inner
		play(self,nil,at,if near then .5 else .34,.74,0,"Tock")
		play(self,nil,at,.12,1.5,.01,"Plate1")
	end
	local want=angle(self.value)
	if self.ctx.settings.reduced then self.turn+=(want-self.turn)*(1-exp(-dt*12))
	else
		-- It goes a little too far and comes back, as a thing on a spring does.
		for _=1,3 do
			local h=dt/3
			self.spin+=((want-self.turn)*210-self.spin*17)*h
			self.turn+=self.spin*h
		end
		if abs(self.turn-want)<.001 and abs(self.spin)<.01 then self.turn,self.spin=want,0 end
	end
	point(self.outer,self.turn)
	point(self.inner,self.turn)
	-- Nobody would call it a light. It is never quite the same, and never quick.
	local gain=self.ctx.lights and self.ctx.lights.gain and self.ctx.lights.gain() or 1
	for i,row in {self.outer,self.inner} do
		row.lamp.Brightness=.5*gain*(.9+(if self.ctx.settings.reduced then 0 else .1*math.noise(self.clock*.7,i*7.3)))
	end
end

-- His feet ------------------------------------------------------------------------------------
-- Where each of them goes. The last two are side by side with their toes to the wall.
function View.steps()
	local out={}
	local gap=(WALL-START)/(PRINTS-2)
	for i=1,PRINTS do
		local side=if i%2==1 then -1 else 1
		local last=i>=PRINTS-1
		out[i]={x=MIDDLE+side*WIDE+(if last then 0 else .16*sin(i*2.3)),z=if last then WALL else START+gap*(i-1),
			yaw=side*(if last then .05 else .13)+(if last then 0 else .05*sin(i*4.1)),side=side,at=FIRST+PACE*(i-1)}
	end
	return out
end
local function print(self,i,step)
	local m=Instance.new("Model")
	m.Name="Wet foot"
	-- What the bay has for a floor there, the rail, and the plate of the car.
	local over=self.base*C(step.x,2.4,step.z)
	local hit=workspace:Raycast(over.Position,-UP*4,self.rays)
	local floor=if hit then hit.Position.Y-self.base.Position.Y else 0
	local at=self.base*C(step.x,floor+.02,step.z)*A(0,step.yaw,0)
	local k=LONG
	local function wet(name,x,z,w,h)
		-- Lying water: black, and a pale edge to it that has whatever light there is.
		local edge=blot(m,name,V((w+.07)*k,.012,(h+.07)*k),at*C(step.side*x*k,-.004,z*k),SHEEN)
		edge.Transparency,edge.Reflectance=.42,.12
		local pool=blot(m,name,V(w*k,.022,h*k),at*C(step.side*x*k,0,z*k),WATER)
		pool.Reflectance=.24
	end
	-- Toes the way he goes, which is into the car.
	wet("Heel",0,-.42,.34,.4)
	wet("Side",.12,-.08,.15,.5)
	wet("Ball",0,.24,.5,.34)
	for toe=0,4 do
		local w=.13-.013*toe
		wet("Toe",-.2+toe*.105,.52-.011*toe*toe,w,w*1.35)
	end
	m.Parent=self.prints
	self.printed=i
	return at.Position
end
local function walk(self,rider,now)
	if not rider.wet and not (rider.show and rider.walk) then return end
	local age=if rider.show and rider.walk then now-rider.show else math.huge
	-- Whoever comes later finds them there. Nobody hears a foot that came down before.
	local all=rider.wet and (not rider.walk or age>FIRST+PACE*PRINTS+1)
	for i=(self.printed or 0)+1,PRINTS do
		local step=self.feet[i]
		if not all and age<step.at and not rider.wet then return end
		if not self.prints then
			self.prints=Instance.new("Model")
			self.prints.Name="RiderPrints"
			self.prints.Parent=self.folder
		end
		local pos=print(self,i,step)
		if not all and age-step.at<1 then
			play(self,"b_step_wet",pos,.62,if i%2==1 then .8 else .9,0,"SlapWet",.8,.9)
			play(self,"marsh_palm",pos,.22,1.1,.02)
		end
	end
end

-- The chain by the far wall. For as long as the motor runs it shivers, as if in a draught.
-- Somebody pulls it, and it goes on by itself for a bit. And then a hand closes on it, and it
-- is still. Whoever has it in their own hand moves it, and nobody else.
local SWUNG=2.4
local function chain(self,rider,now)
	local world,calm=self.ctx.world,self.ctx.settings.reduced
	local motor=if rider.show then now-rider.show else -1
	local pull=self.clock-(self.pulled or -99)
	local on=motor>=0 and motor<MOTOR+1.2 or pull<SWUNG or self.clock-(self.taken or -99)<1
	if not on and not self.shaking then return end
	local scene=world:FindFirstChild("Scenery")
	local model=scene and scene:FindFirstChild("LooseChain")
	local swing=model and model:FindFirstChild("Swing")
	local home,axis=swing and swing:GetAttribute("Home"),swing and swing:GetAttribute("Axis")
	if not home or not axis then self.shaking=nil return end
	-- Some crews hung it up out of the way an hour ago. It hangs there now.
	local h=world:FindFirstChild("Handles")
	local hook=h and h:FindFirstChild("LooseChain")
	local rest=home
	if hook and swing:GetAttribute("Travel") then
		if (hook:GetAttribute("Held") or 0)~=0 then self.shaking=nil return end
		rest=home*CFrame.fromAxisAngle(axis,swing:GetAttribute("Travel")*(hook:GetAttribute("At") or 0))
	end
	if not on then
		self.shaking=nil
		swing:PivotTo(rest)
		return
	end
	if not self.shaking then
		self.shaking=true
		if motor>=0 and pull>=SWUNG then play(self,"b_chain_tremble",swing:GetPivot().Position,.5,.9,.3,"Links",.5,1.1) end
	end
	local turn=0
	if motor>=0 and motor<MOTOR+1.2 then
		local k=ease(motor/.8)*(1-ease((motor-MOTOR)/1.2))
		turn=k*(.07*sin(motor*5.1)+.03*sin(motor*8.3+1))
	end
	if pull<SWUNG then turn+=.17*exp(-pull*1.1)*sin(pull*9.4)*(1-ease((pull-SWUNG+.4)/.4)) end
	swing:PivotTo(rest*CFrame.fromAxisAngle(axis,turn*(if calm then .3 else 1)))
end

-- His hand over the gate -------------------------------------------------------------------------
local function hand(self)
	local m=Instance.new("Model")
	m.Name="RiderFingers"
	local row={model=m,fingers={}}
	for i=1,4 do
		local long=.78-.07*abs(i-2.3)
		local joints={}
		for j=1,3 do
			local size=V(.17-.022*j,long*(1.12-.14*j),.17-.022*j)
			joints[j]={part=blot(m,"Finger",size+V(0,.1,0),C(),if j==3 then PELT else TAR),long=long*(1.05-.14*j)}
		end
		local nail=blot(m,"Nail",V(.09,.2,.05),C(),RGB(46,42,34))
		row.fingers[i]={joints=joints,nail=nail,x=-.42+.29*(i-1),late=.05*((i*3)%4)}
	end
	row.palm=blot(m,"Palm",V(1.25,.8,.34),C(),TAR)
	row.back=blot(m,"Wrist",V(.6,1.5,.42),C(),PELT)
	return row
end
-- k from nought, all of it out of sight over the header, to one, right over the top rail.
local function reach(self,t)
	local row=self.hand
	local calm=self.ctx.settings.reduced
	local parts,frames={},{}
	local function put(p,cf) table.insert(parts,p) table.insert(frames,cf) end
	-- The right hand leaf, where it stops. Its top rail, and the edge that leads.
	local rail=self.base*C(2.03-1.1,9.83,-.07)
	local k=ease(t/.24)*(1-ease((t-HOLD+.3)/.3))
	local up=(1-k)*1.5
	put(row.palm,rail*C(.5,.44+up,-.52)*A(rad(8),0,0))
	put(row.back,rail*C(.55,1.4+up,-.66)*A(rad(8),0,rad(-6)))
	for _,f in row.fingers do
		-- One after the other, and now and then one of them is lifted and put down again.
		local mine=ease((t-f.late)/.26)*(1-ease((t-HOLD+.3)/.26))
		local tap=if calm then 0 else math.max(0,sin(t*5.2+f.x*7))^6*.16
		local curl=mine-tap
		-- In through the crack between the rail and the header, and then down the inside of it.
		local at=rail*C(.5+f.x,.075+up,-.36)*A(rad(4+88*curl),0,rad(f.x*5)*curl)
		for j,joint in f.joints do
			local cf=at*C(0,joint.long*.5,0)
			put(joint.part,cf)
			at=at*C(0,joint.long,0)*A(rad(if j==1 then 72 else 34)*curl,0,0)
		end
		put(f.nail,at*A(rad(-34)*curl,0,0)*C(0,-.09,-.05))
	end
	workspace:BulkMoveTo(parts,frames,Enum.BulkMoveMode.FireCFrameChanged)
end
local function fingers(self)
	if not self.handAt then return end
	local t=self.clock-self.handAt
	if t>HOLD+.1 then
		self.handAt=nil
		if self.hand then self.hand.model.Parent=nil end
		return
	end
	self.hand=self.hand or hand(self)
	if self.hand.model.Parent~=self.folder then self.hand.model.Parent=self.folder end
	reach(self,t)
end

-- What comes down out of the ceiling where his weight is ----------------------------------------------
local function sift(self,pos,many)
	local e=self.dust
	if not e then
		local p=part(self.folder,"Roof dust",V(2.4,.05,2.4),C(),BLACK)
		p.Transparency=1
		e=Instance.new("ParticleEmitter")
		e.Enabled,e.Rate,e.Texture=false,0,"rbxasset://textures/particles/smoke_main.dds"
		e.Color=ColorSequence.new(RGB(158,150,132))
		e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.05),NumberSequenceKeypoint.new(1,.12)})
		e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.35),NumberSequenceKeypoint.new(.7,.6),NumberSequenceKeypoint.new(1,1)})
		e.Lifetime,e.Speed=NumberRange.new(1.4,2.4),NumberRange.new(.6,1.6)
		e.EmissionDirection,e.SpreadAngle=Enum.NormalId.Bottom,Vector2.new(16,16)
		e.Acceleration,e.Drag,e.LightInfluence=V(0,-3.2,0),.6,1
		e.Parent=p
		self.dust,self.dusty=e,p
	end
	local at=self.base:PointToObjectSpace(pos)
	self.dusty.CFrame=self.base*C(clamp(at.X,-8,8),11.4,clamp(at.Z,1.5,16.5))
	e:Emit(if self.ctx.settings.reduced then math.ceil(many/3) else many)
end
local function shake(self,pos,amount,seconds)
	local eye,camera=self.ctx.eye,workspace.CurrentCamera
	if self.ctx.settings.reduced or not eye or not eye.shake or not camera then return end
	local near=1-clamp(((camera.CFrame.Position-pos).Magnitude-8)/26,0,1)
	if near>0 then eye:shake(amount*near,seconds) end
end

-- Everything ---------------------------------------------------------------------------------------------
function View.new(ctx)
	local rays=RaycastParams.new()
	rays.IncludeInstances={ctx.world.Scenery}
	rays.RespectCanCollide=true
	return setmetatable({ctx=ctx,rays=rays,clock=0,nextStep=0,knocks=0,feet=View.steps()},View)
end

local function away(self)
	if self.folder then self.folder:Destroy() end
	if self.hand then self.hand.model:Destroy() end
	self.folder,self.outer,self.inner,self.prints,self.printed,self.hand,self.handAt,self.dust,self.dusty=nil,nil,nil,nil,nil,nil,nil,nil,nil
	self.value,self.shaking,self.pulled,self.taken=nil,nil,nil,nil
end

function View:step(dt)
	dt=clamp(dt,0,.25)
	self.clock+=dt
	local ctx=self.ctx
	local s,me=ctx.state,ctx.me
	local night=s and s.night
	local rider=night and night.rider
	local camera=workspace.CurrentCamera
	local live=rider and s.phase=="Active" and not night.climb and not (ctx.climb and ctx.climb.on) and me and camera
	local sill=live and ctx.world.Markers:FindFirstChild("CarSill")
	local far=if sill then (camera.CFrame.Position-sill.CFrame.Position).Magnitude else math.huge
	if not live or not sill or far>GONE or self.epoch~=s.epoch then
		if self.folder then away(self) end
		self.epoch=s and s.epoch
		if not live or not sill then return end
	end
	if not self.folder then
		if far>NEAR then return end
		self.base=sill.CFrame*C(0,-5,0)
		self.folder=Instance.new("Folder")
		self.folder.Name,self.folder.Parent="Rider",workspace
		self.outer=dial(self,"RiderDial",self.base*OUTER)
		self.inner=dial(self,"RiderDialInside",self.base*INNER)
	end
	if s.paused then return end
	count(self,dt,if night.before and night.act<6 then 1 else rider.n or 0)
	if night.act==6 then
		walk(self,rider,ctx.now())
		chain(self,rider,ctx.now())
	end
	fingers(self)
end

-- What the server has heard of him ------------------------------------------------------------------------
local cues={}
function cues.RiderCreak(self,pos)
	play(self,"low_creak",pos,.62,.8,0,"Creak",.8,.7)
	play(self,"marsh_joint",pos,.3,.7,.5)
	sift(self,pos,7)
end
function cues.RiderScratch(self,pos)
	play(self,"marsh_claws",pos,1.1,.82,0,"Nails",1,.7)
	play(self,"marsh_fingers",pos,.7,.8,.45)
	sift(self,pos,12)
end
-- All of his weight, on tin.
function cues.RiderUp(self,pos)
	play(self,"marsh_drop",pos,1.25,.78,0,"Fall",1,.6)
	play(self,nil,pos,.95,.42,0,"Boom1")
	play(self,"low_creak",pos,.7,.7,.4,"Creak",.8,.6)
	sift(self,pos,26)
	shake(self,pos,.5,.35)
end
function cues.RiderDrop(self,pos)
	play(self,"marsh_claws",pos,1,1.05,0,"Nails",1,.9)
	sift(self,pos,14)
end
function cues.RiderLand(self,pos)
	play(self,"marsh_drop",pos,1.4,.9,0,"Fall",1.1,.7)
	play(self,nil,pos,1.1,.5,0,"SlapWet")
	play(self,"marsh_joints",pos,.7,.85,.35,"Bones",.8,.7)
	shake(self,pos,.6,.4)
end
-- Not over their heads any more, and going.
function cues.RiderGone(self,pos)
	play(self,"marsh_steps_roof",pos,.9,.85,0,"Nails",.8,.6)
	for i=1,4 do play(self,nil,pos+UP*(3*i),.8-.15*i,.42,.4+.55*i,"Blow3") end
	sift(self,pos,16)
end
function cues.RiderFingers(self,pos)
	self.handAt=self.clock
	local at=self.base*V(1.4,9.8,-.1)
	play(self,nil,at,.8,.62,0,"Plate1")
	play(self,"marsh_fingers",at,1.2,.85,.02,"Nails",.9,1.1)
	play(self,"marsh_claws",at,.7,1.1,HOLD-.4,"Nails",.6,1.3)
	shake(self,pos,.3,.2)
end
-- The one by the far wall is going, or somebody has shaken it again. What it sounds like is
-- DreadWorks', like for the other times that it does this.
function cues.Chain(self,_,detail)
	if detail=="RiderChain" then self.pulled,self.taken=self.clock,nil end
end
-- He is there, and has it. A rattle that is cut off short, then links running once through a
-- wet hand, and then nothing.
function cues.RiderTakes(self,pos,detail)
	if detail=="RiderChain" then
		self.pulled,self.taken=nil,self.clock
	else play(self,"marsh_claws",pos,.8,.7,0,"Nails",.8,.7) end
	play(self,"marsh_palm",pos,.8,.8,.02,"SlapWet",.8,.7)
	play(self,"marsh_joints",pos,.55,.8,.9,"Bones",.7,.7)
end
function View:cue(kind,pos,detail)
	local work=cues[kind]
	if work and self.folder and pos then work(self,pos,detail) end
end

function View:destroy() away(self) end
View.Prints,View.Angle,View.Dials=PRINTS,angle,{OUTER,INNER}
return View
