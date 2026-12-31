--!nonstrict
-- The light of The Climb. Shot with a good camera, in the dark, by a few lamps that
-- are about to go.
--
-- Black in here is black, and a lamp is a lamp. There are never many and each has a
-- colour of its own: sodium in the ceiling, tungsten in the caged one that swings, red
-- from the alarm, sick green off the tubes in the shaft, and the only blue there is
-- comes at the end. What a lamp does not reach cannot be seen at all, so whatever is to
-- be frightening only has to be let into one. Read BLACKOUT-Development/TheClimbLook.md
-- first. ClimbView moves the steel and says how fast it is going, and every lamp is
-- here. ClimbAir has what the light is seen in. The glass of a sculpted lamp goes with the
-- set's own, which this writes, and ClimbModels sees to that.
--
-- Nothing in here comes up more than three times in a second, whoever asks for it. All
-- of what is changed about the world is written down first, and put back on every way out.
--
-- For anybody frightening them, by way of ctx.climbLight. at is a place in the world:
--   flash(at, colour, strength, seconds)   a burst from there. 1 is a shoe spitting, 3 is
--                    an arc across the breaker. It throws shadows if there is one to spare.
--                    false if there has only just been something, and then there is none
--   dip(seconds, depth)   the lamps of the car go down by that much of them, and back
--   lapse(index, seconds) one of them goes out and strikes again
--   kill(index)      one of them bursts, and is out until the next try. 1 is the one over
--                    the gate and they go up toward the back. The last is the one that swings.
--                    "Beacon1" to "Beacon7" are the red ones on the stuck floor, for both
--   swing(push)      at the hanging lamp. A number, or a Vector3 in the car's own frame
--   restore()        all of them whole, burning and hanging straight
--   hole(at, width)  light comes in through the roof there, until the next try
-- and to be read, not held:
--   on, count, feed  how much light is in the car, 0 to 1. alive(index)
--   pass             {y, side, level}. The tube going by now. side is 0 for the gate and
--                    1 for the slots on the right. What is by it can be seen, and nothing else
--   lamp             CFrame of the bulb that swings
--   ctx.glare        stops on top of the exposure. ctx.clear, 0 to 1, how much of the
--                    grain, the drained colour and the dark corners is to be left out
local package=script.Parent
local Light={}
Light.__index=Light
local V,C,A,RGB=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local FLAT,WHITE=V(1,0,1),Color3.new(1,1,1)
local M=Enum.Material
local noise,sin,cos,abs,clamp,exp,max,min,floor,rad=math.noise,math.sin,math.cos,math.abs,math.clamp,math.exp,math.max,math.min,math.floor,math.rad
local TAU=math.pi*2

-- By temperature, the way film sees them that has been balanced for none of them.
local SODIUM,TUNGSTEN,ALARM=RGB(255,176,104),RGB(255,210,162),RGB(255,30,14)
local SICK,FROST,ARC=RGB(190,240,200),RGB(176,204,238),RGB(170,200,255)
local COAL=RGB(24,26,26)

-- The car's own, from the gate to the back. power and reach are for the lamps that hang
-- in the set by that name, and side is which of a pair it is.
local CAR={
	{name="Work bar",power=5.4,reach=24},
	{name="Ceiling bar",side=-1,power=1.1,reach=12},
	{name="Ceiling bar",side=1,power=1.1,reach=12},
	{name="Toe light",side=-1,power=1.2,reach=8.5},
	{name="Toe light",side=1,power=1.2,reach=8.5},
}
local HUNG,TIRED,LOOSE=#CAR+1,3,2
-- How much of each there is, by what the server says about the lamps. In the red the
-- ceiling is an ember, and the one that swings is on whatever is left in its cell. The one
-- over the gate hangs on, so that there is something to go out when a leaf slams. For the
-- last of it they come up, and all of him can be seen. Falling, there is the shaft.
local MIX={
	On={gate=1,tube=1,hung=1,alarm=0,shaft=1},
	Red={gate=.4,tube=.07,hung=.62,alarm=1,shaft=1},
	Out={gate=0,tube=0,hung=0,alarm=0,shaft=0},
	Last={gate=.85,tube=.85,hung=1,alarm=0,shaft=1},
	Arms={gate=.85,tube=.85,hung=1,alarm=.55,shaft=1},
	Fall={gate=0,tube=0,hung=0,alarm=0,shaft=1},
}
-- The one that swings. Between the gate and the hatch, over everybody's head, so that it
-- is on his face from in here and on his back when he is in. LONG is the flex.
local HOOK,LONG,WIDE=V(0,11.72,4.7),2.9,rad(40)
local KEY,KEYREACH,KEYWIDE=5.6,36,150
-- He lies over the sill right under the last of them, with his face in his own shadow. The
-- plates in front of him are the brightest thing there is, and this is what comes up off them.
local BOUNCE,OFF,UP=2.4,V(0,.6,4.6),V(0,2.7,-1.4)
local PULL,DRAG=32.7,.34
-- The alarm goes round over the back wall, and throws the bars of the gate out at him.
local ALERT=V(-2.7,11.32,15.4)
local SWEEP,SWEEPREACH,TURN,SLOW=7.5,34,.42,.12
-- Off the shaft. One lamp in LIT still works and the car goes by one every REACH. The one
-- down the side goes by half way between two of those. FLASH a second is as many as may.
local LIT,REACH,FLASH,FLANK=3,48,2.6,V(11.35,0,7.6)
local TUBE,TUBEREACH,WASH=9,40,2.6
local ABOVE,BELOW,SLOT,NARROW=19,-9,11.04,6.5
-- And while they are stuck between two floors there is one just over the sill outside, behind
-- him and to one side. Whatever he puts in through the gate goes over the whole of the back
-- wall. When they are away it stays where it was.
local KNEE,KNEEL,DOORS=V(-6.3,.75,-3.05),V(3,6.4,18),.9
-- Out of the gate on the stuck floor. THROW is how far behind the gap it stands.
local SPILL,THROW=6.5,1.35
-- How bright the ones on the stuck floor are, by what they hang in.
local TURNING,GLOWING,CAGED=7,1.25,2.4
-- Two tubes nobody has changed, at the far end of what can be seen of a lane, so that
-- whatever hangs in it hangs in front of them.
local FAR={V(-22.4,8.9,-48.2),V(22.4,8.9,-48.2)}
-- He is on his way to one, and by it, in studs.
local COMING,BY=8,1.2
-- Two of anything nearer together than this are one.
local APART=.37
-- What stops the light. A sculpted wall throws no shadow, and the plain one it hides is not
-- there for a lamp any more, so without these every lamp outside is in here as well. They
-- are in the thickness of the walls and nobody sees one. Size and place. The slots are open,
-- and the hatch, and the hole that the ropes go down.
local BLINDS={{V(20.7,.1,18.6),V(0,-.12,9.1)},{V(8,.1,18.6),V(-6.45,12.46,9.1)},{V(8,.1,18.6),V(6.45,12.46,9.1)},{V(4.9,.1,6.7),V(0,12.46,3.3)},{V(4.9,.1,7.1),V(0,12.46,14.95)},
	{V(.1,10.64,18.6),V(-10.32,5.32,9)},{V(.1,10.64,18.6),V(10.32,5.32,9)},{V(.1,.7,18.6),V(-10.32,11.8,9)},{V(.1,.7,18.6),V(10.32,11.8,9)},
	{V(2.6,12.2,.1),V(-8.95,6,18.3)},{V(14.9,12.2,.1),V(2.85,6,18.3)},{V(3,2.8,.1),V(-6.15,1.4,18.3)},{V(3,2.6,.1),V(-6.15,10.85,18.3)}}
-- And on the stuck floor, everything of the set's that is as thick as a wall.
local THICK={Wall=true,Block=true,Lid=true,Drop=true,Quoin=true,Niche=true,["Shutter box"]=true}
-- What there is to spare for shadows at once, with the torch not counted. A phone has one.
local MOST,FEW=4,1
-- The morning. Seconds to let it in, and how much too much of it there is at first.
local LET,GLARE,SHUT=5,2.3,.22
-- How nearly it has to be looking at what the hand is on to be looking at that.
local AT_WORK=cos(rad(24))
-- The eye. Stops for every stop, how wide it opens and shuts, and how long that takes.
local USUAL,GIVE,OPEN,CLOSE,WIDER,QUICK=.12,.36,.62,.4,2.1,.13

local function smooth(t) t=clamp(t,0,1) return t*t*(3-2*t) end
local function between(t,a,b) return smooth((t-a)/(b-a)) end
-- A tube strikes with one false start and dies with one last try, and does neither twice.
local function strike(t)
	if t<=0 then return 0 end
	return .34*between(t,0,.05)*(1-between(t,.08,.17))+between(t,.27,.58)
end
local function die(t)
	if t<=0 then return 1 end
	return 1-.7*between(t,0,.06)+.46*between(t,.1,.19)-.76*between(t,.21,.44)
end
local function part(parent,name,size,color,material,shape)
	local p=Instance.new("Part")
	p.Name,p.Size,p.Color,p.Material=name,size,color,material or M.Metal
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	p.TopSurface,p.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
	if shape then p.Shape=shape end
	p.Parent=parent
	return p
end
local function light(kind,at,color,range,angle,face)
	local l=Instance.new(kind)
	l.Name="Lamp"
	l.Color,l.Range,l.Brightness,l.Shadows,l.Enabled=color,range,0,false,false
	if angle then l.Angle,l.Face=angle,face or Enum.NormalId.Front end
	l.Parent=at
	return l
end
-- On only as long as it gives anything, and written only when it is not already so.
local function glow(l,value)
	if value<.012 then value=0 end
	if abs(l.Brightness-value)>.008 or value==0 and l.Brightness~=0 then l.Brightness=value end
	local on=value>0
	if l.Enabled~=on then l.Enabled=on end
end
local function tinted(row,level)
	local q=floor(clamp(level,0,1.2)*10+.5)
	if q==row.q then return end
	row.q=q
	row.part.Color=COAL:Lerp(row.tint,min(1,q/10))
	row.part.Material=if q>0 then M.Neon else M.SmoothPlastic
end

function Light.new(ctx)
	local shared=ctx.shared
	local module=shared and shared:FindFirstChild("ClimbRules")
	local self=setmetatable({ctx=ctx,rules=module and require(module) or nil,on=false,count=HUNG,feed=0,
		pass={y=0,side=0,level=0},lamp=C(),clock=0,edge=-9,dips={},queue={},car={},levels={},groups={},kept={},
		h={x=0,z=0,vx=0,vz=0},turned=0,turns=0,pace=0,lurch=0,seen=0,way=0,rank={},slips={},alert=ALERT},Light)
	for i=1,HUNG do self.car[i]={whole=true} end
	if self.rules then
		ctx.climbLight=self
		local air=if typeof(package)=="Instance" then package:FindFirstChild("ClimbAir") else package.ClimbAir
		if air then
			local fine,result=pcall(function() return require(air).new(ctx,self) end)
			if fine then self.air=result else warn("[BLACKOUT] ClimbAir / "..tostring(result)) end
		end
	end
	return self
end

local function calm(self) return self.ctx.settings.reduced==true end
local function stood(self,at) return self.rules.Base*C(at) end
local function gain(self)
	local lights=self.ctx.lights
	return lights and lights.gain and lights.gain() or 1
end
local function eye()
	local camera=workspace.CurrentCamera
	return camera and camera.CFrame.Position
end

-- What there is to run ------------------------------------------------------------------------
-- All of it is made once, on the way there or in the black before anything can be seen.
local function wire(parent,name,at,size) local p=part(parent,name,size,RGB(74,76,72)) return {part=p,at=at} end
local function make(self)
	if self.folder then return end
	local folder=Instance.new("Folder")
	folder.Name="BlackoutClimbLight"
	self.folder=folder
	self.handheld=self.ctx.mode~=nil and self.ctx.mode()=="Touch"
	local function ghost(name,cf)
		local p=part(folder,name,V(.2,.2,.2),COAL)
		p.Transparency=1
		if cf then p.CFrame=cf end
		return p
	end
	-- An inspection lamp on a flex. The cage is what makes the shadows: four wires close to
	-- the bulb are four bars as wide as a man on the wall, and they go wherever it goes.
	local model=Instance.new("Model")
	model.Name="Work lamp"
	model.Parent=folder
	local bulb=part(model,"Bulb",V(.3,.36,.3),TUNGSTEN,M.Neon,Enum.PartType.Ball)
	local hung={bulb=bulb,parts={},offsets={},frames={},plain={},glass={part=bulb,tint=RGB(255,226,184)}}
	local function hang(row,plain)
		table.insert(hung.parts,row.part)
		table.insert(hung.offsets,row.at)
		if plain then table.insert(hung.plain,row.part) end
	end
	hang({part=bulb,at=C(0,-LONG,0)})
	hang({part=part(model,"Flex",V(LONG-.5,.07,.07),RGB(28,28,27),M.Rubber,Enum.PartType.Cylinder),at=C(0,-(LONG-.5)*.5,0)*A(0,0,math.pi*.5)},true)
	hang({part=part(model,"Grip",V(.5,.26,.26),RGB(150,74,34),M.Rubber,Enum.PartType.Cylinder),at=C(0,-LONG+.42,0)*A(0,0,math.pi*.5)},true)
	for i=0,3 do
		local a=i*TAU/4+.4
		local row=wire(model,"Cage",C(cos(a)*.27,-LONG-.03,sin(a)*.27),V(.05,.62,.05))
		row.part.CastShadow=not self.handheld
		hang(row,true)
	end
	hang(wire(model,"Hoop",C(0,-LONG-.33,0),V(.5,.05,.05)),true)
	hung.key=light("SpotLight",bulb,TUNGSTEN,KEYREACH,KEYWIDE,Enum.NormalId.Bottom)
	-- What goes up past the shade, on to the plates he is standing on.
	hung.halo=light("PointLight",bulb,TUNGSTEN,8.5)
	self.hung=hung

	local post=ghost("Alarm",stood(self,ALERT))
	part(folder,"Alarm base",V(.7,.2,.7),RGB(26,26,26)).CFrame=stood(self,ALERT+V(0,.38,0))
	local dome=part(folder,"Alarm glass",V(.56,.62,.56),ALARM,M.SmoothPlastic,Enum.PartType.Ball)
	dome.CFrame=stood(self,ALERT)
	self.alarm={part=post,spot=light("SpotLight",post,ALARM,SWEEPREACH,84),bowl=light("PointLight",dome,ALARM,7),glass={part=dome,tint=ALARM}}

	-- One lamp for whichever is going by. It is changed over while neither can be seen.
	local by=ghost("Going by")
	self.by={part=by,spot=light("SpotLight",by,SICK,TUBEREACH,118)}
	local bounce=ghost("Bounce",self.rules.Base*CFrame.lookAt(OFF,UP))
	self.bounce={part=bounce,spot=light("SpotLight",bounce,TUNGSTEN,12,96),level=0}
	local spill=ghost("Spill")
	self.spill={part=spill,spot=light("SpotLight",spill,SODIUM,64,140)}
	local pool=ghost("Pool",self.rules.Base*CFrame.lookAt(V(0,9.1,-92.2),V(0,0,-93.6)))
	self.pool={part=pool,spot=light("SpotLight",pool,TUNGSTEN,22,104)}
	self.far={}
	for i,at in FAR do
		local tube=part(folder,"Tube",V(3.2,.16,.16),COAL,M.SmoothPlastic,Enum.PartType.Cylinder)
		tube.CFrame=stood(self,at)*A(0,rad(45)*(if i==1 then 1 else -1),0)
		part(folder,"Tray",V(3.5,.12,.5),RGB(70,74,70)).CFrame=tube.CFrame*C(0,.17,0)
		self.far[i]={at=at,lamps={{lamp=light("PointLight",tube,SICK,20),live=4}},glass={{part=tube,tint=RGB(214,255,222)}}}
	end
	self.blinds,self.walls,self.twins=Instance.new("Folder"),Instance.new("Folder"),{}
	self.blinds.Name,self.walls.Name="Blinds","Walls"
	self.blinds.Parent=folder
	for _,row in BLINDS do
		local p=part(self.blinds,"Blind",row[1],RGB(8,8,8),M.SmoothPlastic)
		p.CFrame,p.CastShadow=stood(self,row[2]),true
	end
	self.bursts={}
	for i=1,3 do
		local p=ghost("Burst")
		self.bursts[i]={part=p,lamp=light("PointLight",p,ARC,20),at=-99,long=1,k=0}
	end
	local day=ghost("Morning",self.rules.Base*CFrame.lookAt(V(-3,12,-15),V(1,1.5,10)))
	self.day={part=day,spot=light("SpotLight",day,FROST,58,86)}

	-- Whatever else is on this screen has its own opinion of what a picture looks like.
	-- These are for in here, and are nowhere the rest of the time.
	local grade=Instance.new("ColorCorrectionEffect")
	grade.Name="BlackoutClimbGrade"
	grade.Brightness,grade.Contrast,grade.Saturation,grade.TintColor=0,.12,.04,WHITE
	local bloom=Instance.new("BloomEffect")
	bloom.Name="BlackoutClimbBloom"
	bloom.Intensity,bloom.Size,bloom.Threshold=.42,14,2.1
	local depth=Instance.new("DepthOfFieldEffect")
	depth.Name="BlackoutClimbDepth"
	depth.FarIntensity,depth.NearIntensity,depth.InFocusRadius,depth.FocusDistance=0,0,5,4
	depth.Enabled=false
	self.grade,self.bloom,self.depth=grade,bloom,depth
	-- The real one, when there is one, on the same hook.
	local module=if typeof(package)=="Instance" then package:FindFirstChild("ClimbModels") else package.ClimbModels
	if module then
		pcall(function()
			self.cancelLamp=require(module).when("WorkLamp",function(clone) self:dress(clone) end)
		end)
	end
	if self.air then self.air:make(folder) end
end
-- Its pivot is the hook. The bulb of it is wherever its glass is.
function Light:dress(clone)
	if self.gone and clone then clone:Destroy() return end
	local hung=self.hung
	if not hung or hung.model or not clone then return end
	hung.model=clone
	local home,bright,caged=clone:GetPivot(),nil,false
	for _,p in clone:GetDescendants() do
		if not p:IsA("BasePart") then continue end
		p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch=true,false,false,false
		local wires=string.find(string.lower(p.Name),"cage")~=nil or string.find(string.lower(p.Name),"guard")~=nil
		p.CastShadow=wires and not self.handheld
		caged=caged or wires
		if p:GetAttribute("Surface")=="Lamp" then bright=p end
		table.insert(hung.parts,p)
		table.insert(hung.offsets,home:ToObjectSpace(p.CFrame))
	end
	if bright then
		hung.offsets[1]=C(home:ToObjectSpace(bright.CFrame).Position)
		hung.bulb.Transparency=1
		hung.glass={part=bright,tint=RGB(255,226,184)}
	end
	for _,p in hung.plain do
		-- With no cage of its own to throw a shadow it keeps the old one.
		if caged or p.Name~="Cage" then p.Transparency=1 p.CastShadow=false end
	end
	clone.Parent=self.folder
end

-- The set. ClimbView writes the same two things on a lamp when it first sees it, and
-- whoever is first writes them.
local function gather(self,parts)
	local model=self.model
	self.bound=model
	local groups={}
	self.groups,self.run,self.gate=groups,nil,{}
	for i=1,#CAR do self.car[i].lamps,self.car[i].glass={},{} end
	if not model then return end
	local function group(name)
		local g=groups[name]
		if not g then g={lamps={},glass={}} groups[name]=g end
		return g
	end
	local rail=self.rules.Base
	local function berth(name,p)
		if name~="Car" then return group(name) end
		local x=rail:PointToObjectSpace(p.CFrame.Position).X
		for i,row in CAR do
			if row.name==p.Name and (not row.side or row.side*x>0) then return self.car[i],row end
		end
		return group(name)
	end
	for _,p in parts do
		if p:IsA("Light") then
			local name=p:GetAttribute("Lamp")
			if not name then continue end
			if not p:GetAttribute("Live") then p:SetAttribute("Live",p.Brightness) p:SetAttribute("Reach",p.Range) end
			if not p:GetAttribute("Hue") then p:SetAttribute("Hue",p.Color) end
			local holder=p.Parent
			if holder:IsA("Attachment") then holder=holder.Parent end
			local g,spec=berth(name,holder)
			table.insert(g.lamps,{lamp=p,group=name,holder=holder,live=p:GetAttribute("Live"),range=p:GetAttribute("Reach"),hue=p:GetAttribute("Hue"),
				power=spec and spec.power,reach=spec and spec.reach})
		elseif p:IsA("BasePart") then
			local name=p:GetAttribute("Glass")
			if name then
				local tint=p:GetAttribute("Tint")
				if not tint then tint=p.Color p:SetAttribute("Tint",tint) end
				table.insert((berth(name,p)).glass,{part=p,group=name,tint=tint})
			end
		end
	end
	-- It is a long way below for as long as it is not wanted. Where it will be is this.
	local halt=model:FindFirstChild("Halt")
	local from=halt and halt:GetPivot()
	for _,p in halt and halt:GetChildren() or {} do
		if not THICK[p.Name] or self.twins[p] or not p:IsA("BasePart") then continue end
		local size=p.Size
		local twin=part(self.walls,"Blind",V(max(.1,size.X-.3),max(.1,size.Y-.3),max(.1,size.Z-.3)),RGB(8,8,8),M.SmoothPlastic)
		twin.CFrame,twin.CastShadow=rail*from:ToObjectSpace(p.CFrame),true
		self.twins[p]=twin
	end
	for i,name in {"ClimbLeafL","ClimbLeafR"} do
		local m=model:FindFirstChild(name,true)
		if m and m.PrimaryPart and m:GetAttribute("Home") then self.gate[i]={core=m.PrimaryPart,home=m:GetAttribute("Home").Position,travel=m:GetAttribute("Travel")} end
	end
	local run=model:FindFirstChild("Run",true)
	local core=run and run:GetAttribute("Home") and run.PrimaryPart
	local shaft=groups.Shaft
	if core and shaft then
		local home,axis=run:GetAttribute("Home"),run:GetAttribute("Axis")
		local row={core=core,home=home,axis=axis,pitch=run:GetAttribute("Pitch") or 16,lamps=shaft.lamps}
		local down=rail:VectorToObjectSpace(home:VectorToWorldSpace(axis)).Y
		for _,lamp in row.lamps do
			lamp.y=rail:PointToObjectSpace((home*core.CFrame:ToObjectSpace(lamp.holder.CFrame)).Position).Y
			lamp.down=down
			for _,glass in shaft.glass do if glass.part==lamp.holder then lamp.glass=glass end end
		end
		table.sort(row.lamps,function(a,b) return a.y<b.y end)
		self.run=row
	end
	-- Whatever is out down there is still out.
	self.floor,self.last=nil,self.floor or self.last
end

-- The world as it was ----------------------------------------------------------------------------
-- Nothing in here but what the lamps give. Metal has something to throw back, and the air
-- is only air. ClockTime is left for the morning: there is no sun in a lift.
local NIGHT={Ambient=RGB(3,4,5),OutdoorAmbient=RGB(3,4,5),Brightness=0,EnvironmentDiffuseScale=0,EnvironmentSpecularScale=.5}
local STILL={Density=0,Haze=0,Glare=0,Offset=0}
-- Low sun from in front of them and a little to the right, thin, under a sky that is still
-- nearly slate. Long shadows come across the wet toward whoever is walking out.
local DAY={Ambient=RGB(127,130,133),OutdoorAmbient=RGB(147,150,153),Brightness=2.35,ClockTime=7.17,GeographicLatitude=-36.5,
	EnvironmentDiffuseScale=.26,EnvironmentSpecularScale=.16,ColorShift_Top=RGB(22,18,10),ShadowSoftness=.92}
local AIR={Density=.30,Haze=1.08,Glare=.04,Offset=.02,Color=RGB(169,174,176),Decay=RGB(118,122,124)}
-- Which way it is and what hour is only how the light falls. Nobody is to see it go round.
local AT={ClockTime=true,GeographicLatitude=true,ShadowSoftness=true}
local function blend(a,b,k) return if type(a)=="number" then a+(b-a)*k else a:Lerp(b,k) end
local function keep(self,on,name) table.insert(self.kept,{on=on,name=name,was=on[name]}) end
local function darken(self)
	local lighting=game:GetService("Lighting")
	self.air0=nil
	-- All of it now, and what the morning is going to want as well.
	for name in DAY do keep(self,lighting,name) end
	for name,to in NIGHT do lighting[name]=to end
	for _,child in lighting:GetChildren() do
		if child:IsA("Atmosphere") then
			self.air0=child
			for name in AIR do keep(self,child,name) end
			for name,to in STILL do child[name]=to end
		elseif (child:IsA("BloomEffect") or child:IsA("ColorCorrectionEffect")) and child.Name:sub(1,8)~="Blackout" then
			keep(self,child,"Enabled")
			child.Enabled=false
		end
	end
	for _,fx in {self.grade,self.bloom,self.depth} do fx.Parent=lighting end
end
local function lighten(self)
	for i=#self.kept,1,-1 do local row=self.kept[i] row.on[row.name]=row.was end
	table.clear(self.kept)
	for _,fx in {self.grade,self.bloom,self.depth} do fx.Parent=nil end
	self.depth.Enabled=false
	self.air0,self.dawn=nil,nil
	self.ctx.glare,self.ctx.clear=nil,nil
end

-- Never too often --------------------------------------------------------------------------------------
-- Anything that is about to come up asks here first. One that is refused is part of what is
-- already going on, and nobody will have seen that there were two.
local function may(self)
	if self.clock-self.edge<APART then return false end
	self.edge=self.clock
	return true
end
function Light:flash(at,colour,strength,seconds)
	if not self.on or not at then return false end
	local k=clamp(tonumber(strength) or 1,0,4)*(if calm(self) then .35 else 1)
	local long=clamp(tonumber(seconds) or .35,.08,3)
	if not may(self) then return false end
	local row=self.bursts[1]
	for _,other in self.bursts do if other.at<row.at then row=other end end
	row.at,row.long,row.k=self.clock,long,k
	row.part.CFrame=C(at)
	row.reach=min(44,14+9*k)
	row.lamp.Color,row.lamp.Range=colour or ARC,row.reach
	return true
end
function Light:dip(seconds,depth)
	if not self.on then return end
	local d=self.dips
	local long,deep=clamp(tonumber(seconds) or .4,.1,6),clamp(tonumber(depth) or .5,0,1)*(if calm(self) then .6 else 1)
	-- One that is on its way down goes further. One that is nearly back does not start again.
	if d.at and self.clock<d.till then d.till,d.goal=max(d.till,self.clock+long*.8),max(d.goal,deep) return end
	if d.at and self.clock-d.till<APART or not may(self) then return end
	d.at,d.till,d.goal=self.clock,self.clock+long,deep
end
local function find(self,index)
	if type(index)=="number" then return self.car[index] end
	for _,row in self.floor or {} do if row.name==index then return row end end
	return nil
end
function Light:lapse(index,seconds)
	local row=find(self,index)
	if not self.on or not row or not row.whole or row.till and self.clock<row.till+.9 then return end
	row.out,row.till=self.clock,self.clock+clamp(tonumber(seconds) or .6,.2,8)
end
function Light:kill(index)
	local row=find(self,index)
	if not self.on or not row or not row.whole or row.due then return end
	row.due=true
	table.insert(self.queue,index)
end
function Light:alive(index) local row=find(self,index) return row~=nil and row.whole and not row.gone end
function Light:swing(push)
	if not self.on or calm(self) then return end
	local h=self.h
	if typeof(push)=="Vector3" then h.vx+=push.X*1.5 h.vz+=push.Z*1.5 return end
	local k=clamp(tonumber(push) or 1,-4,4)
	-- Never twice the same way.
	self.way=(self.way+2.4)%TAU
	h.vx+=cos(self.way)*k*1.5
	h.vz+=sin(self.way)*k*1.5
end
function Light:restore()
	for _,row in self.car do row.whole,row.due,row.at0,row.out,row.till=true,nil,nil,nil,nil end
	table.clear(self.queue)
	table.clear(self.dips)
	local h=self.h
	h.x,h.z,h.vx,h.vz=0,0,0,0
	for _,row in self.bursts or {} do row.at=-99 glow(row.lamp,0) end
	self.floor,self.last,self.ran,self.waited,self.wave=nil,nil,nil,nil,nil
end
function Light:hole(at,wide)
	if self.on and self.air and at then self.air:hole(self.rules.Base:PointToObjectSpace(at),wide) end
end

-- The car -----------------------------------------------------------------------------------------------------
local function pendulum(self,dt)
	local h,hung=self.h,self.hung
	if calm(self) then
		h.x*=exp(-dt*5) h.z*=exp(-dt*5) h.vx,h.vz=0,0
	else
		-- The harder it is going up the heavier the lamp is. When it drops it floats.
		local pace=self.pace
		local pull=max(5,PULL+clamp(self.lurch*.9,-26,40))
		local quick=min(1,abs(pace)/14)
		local n=max(1,math.ceil(dt*120))
		local s=dt/n
		for i=1,n do
			local t=self.clock+i*s
			h.vx+=(-pull/LONG*sin(h.x)-DRAG*h.vx+(.35+1.5*quick)*noise(t*.8,3.1))*s
			h.vz+=(-pull/LONG*sin(h.z)-DRAG*h.vz+(.35+1.2*quick)*noise(t*.7,8.6))*s
			h.x+=h.vx*s
			h.z+=h.vz*s
		end
		-- The flex is as long as it is, and there is a ceiling.
		local far=math.sqrt(h.x*h.x+h.z*h.z)
		if far>WIDE then
			h.x*=WIDE/far h.z*=WIDE/far
			local out=(h.vx*h.x+h.vz*h.z)/(WIDE*WIDE)
			if out>0 then h.vx-=h.x*out*1.3 h.vz-=h.z*out*1.3 end
		end
	end
	local at=stood(self,HOOK)*A(-h.z,0,h.x)
	for i,offset in hung.offsets do hung.frames[i]=at*offset end
	workspace:BulkMoveTo(hung.parts,hung.frames,Enum.BulkMoveMode.FireCFrameChanged)
	self.lamp=hung.frames[1]
end

-- An old transformer with a lift on the end of it, and one tube that has had enough.
local function tired(self,t)
	if calm(self) then return .92 end
	local sag=noise(t*.31,17.3)
	return .93+.07*noise(t*9,2.2)-(if sag>.2 then .55*between(sag,.2,.34) else 0)
end
local function mood(self,row,t)
	if not row.whole then
		local gone=t-(row.at0 or -9)
		if calm(self) then return 1-smooth(gone/.3) end
		return if gone<.07 then 1+1.4*smooth(gone/.07) else 2.4*(1-between(gone,.07,.17))
	end
	local k=1
	if row.till then
		local back=t-row.till
		k=if back<0 then (if calm(self) then 1-smooth((t-row.out)/.3) else die(t-row.out)) elseif calm(self) then smooth(back/.4) else strike(back)
		if back>.9 then row.till=nil end
	end
	return k
end
local function share(self,index,t)
	return mood(self,self.car[index],t)*(if index==TIRED then tired(self,t) elseif index==LOOSE then .72 else 1)
end
local function doomed(self)
	local index=self.queue[1]
	if not index or not may(self) then return end
	table.remove(self.queue,1)
	local row=find(self,index)
	if not row then return end
	row.whole,row.at0,row.due=false,self.clock,nil
	local at=if index==HUNG then self.lamp.Position elseif row.name then self.rules.Base*(row.at-V(0,.6,0)) else nil
	for _,lamp in row.lamps or {} do at=at or lamp.holder and lamp.holder.CFrame.Position end
	if at and self.air then self.air:spray(at,if calm(self) then 5 else 26) end
	self:swing(.5)
end
local function car(self,dt,now)
	local clock=self.clock
	local still=calm(self)
	-- What is lit in there comes from the server by way of ClimbView, which does not let
	-- it change its mind faster than somebody may be made to look at it.
	local kind=now.lamps or "On"
	if now.stage=="Jolt" then kind="Out" elseif now.stage=="Fall" then kind="Fall" end
	if now.stage=="Pull" then kind=if (now.band or 1)==1 or self.thrown==nil then "Last" else "Arms" end
	if not MIX[kind] then kind="On" end
	if kind~=self.kind then
		self.was,self.kind,self.kindAt=self.kind or kind,kind,clock
		-- Coming on is one of the things there may only be so many of. Going off is not.
		if MIX[kind].hung>(MIX[self.was] or MIX.On).hung then self.edge=clock end
	end
	local t=if self.black then 9 else clock-self.kindAt
	local from,to=MIX[self.was] or MIX.On,MIX[kind] or MIX.On
	local function level(name,slow)
		local a,b=from[name],to[name]
		if a==b then return b end
		if slow or still then return a+(b-a)*smooth(t/slow) end
		return if b>a then a+(b-a)*strike(t) else b+(a-b)*die(t)
	end
	local sag=1
	if not still then sag=1-.12*min(1,abs(self.lurch)/50)-.05*(noise(clock*1.3,4.4)+.5) end
	local d=self.dips
	if d.at then
		local back=clock-d.till
		local k=if back<0 then smooth((clock-d.at)/(if still then .3 else .07)) else 1-smooth(back/.32)
		sag*=1-d.goal*k
		if back>.32 then d.at=nil end
	end
	local power=gain(self)
	local gate,tube=level("gate",still and .4),level("tube",still and .4)
	local hot,alarm,line=level("hung",.22),level("alarm",.35),level("shaft",.3)
	local sum=0
	for i,spec in CAR do
		local row=self.car[i]
		local k=(if i==1 then gate else tube)*sag*share(self,i,clock)
		sum+=min(1,k)*spec.power
		for _,lamp in row.lamps or {} do
			local l=lamp.lamp
			if l.Color~=SODIUM then l.Color=SODIUM end
			if i>1 and l.Range~=lamp.reach then l.Range=lamp.reach end
			glow(l,lamp.power*power*k)
		end
		-- An ember is seen a good deal better than it can be seen by.
		for _,row2 in row.glass or {} do tinted(row2,if k>0 and k<.3 then .3 else k) end
		row.level=k
	end
	-- Down to one, and it is given all there is.
	local alone=if tube>.5 and not (self.car[1].whole or self.car[2].whole or self.car[3].whole) then 1.15 else 1
	local k=hot*(.55+.45*sag)*share(self,HUNG,clock)*alone
	self.car[HUNG].level=k
	local hung=self.hung
	glow(hung.key,KEY*power*k)
	glow(hung.halo,1.1*power*k)
	-- It comes up as slowly as he does, and it is only ever as bright as the bulb it comes from.
	local up=self.bounce
	up.level+=((if kind=="Last" and not self.black then 1 else 0)-up.level)*min(1,dt*2.2)
	if up.level<.004 then up.level=0 end
	glow(up.spot,BOUNCE*power*k*up.level)
	tinted(hung.glass,k)
	-- Round and round. One sweep of any wall in more than two seconds.
	self.turned=(self.turned+dt*(if still then SLOW else TURN)*TAU)%TAU
	local a=self.alarm
	if alarm>0 or a.spot.Enabled then a.part.CFrame=stood(self,ALERT)*A(0,self.turned,0)*A(rad(-21),0,0) end
	glow(a.spot,SWEEP*power*alarm)
	glow(a.bowl,.9*power*alarm)
	tinted(a.glass,alarm)
	local levels=self.levels
	levels.alarm,levels.hung,levels.tube,levels.shaft=alarm,k,tube,line
	self.feed=clamp(.45*sum/9+.4*k+.2*alarm,0,1)
	return self.feed
end

-- What goes by ----------------------------------------------------------------------------------------------------
-- One tube and then the dark, over and over, and all that is out there is what is beside
-- the tube. It comes in through the bars and goes down the back wall, and up over the plates.
local function shaft(self,now)
	local front=now.front=="Shaft" or now.front=="Halt" and now.stage=="Rise"
	local pass,by,run=self.pass,self.by,self.run
	if not front or not run then
		pass.level=0
		glow(by.spot,0)
		for _,row in self.groups.Shaft and self.groups.Shaft.lamps or {} do glow(row.lamp,0) if row.glass then tinted(row.glass,0) end end
		return
	end
	local off=run.home:PointToObjectSpace(run.core.CFrame.Position):Dot(run.axis)%run.pitch
	-- It comes round. Which way it was going when it did says which lamp is the next.
	if self.off then
		local by2=off-self.off
		if by2<-run.pitch*.5 then self.turns+=1 elseif by2>run.pitch*.5 then self.turns-=1 end
	end
	self.off=off
	local power=gain(self)
	local rate=abs(self.pace)*1.5/REACH
	local alive=self.levels.shaft
	local quick=clamp((FLASH-rate)/.5,0,1)*alive
	local nearest,which
	for i,row in run.lamps do
		local lit=(i+self.turns)%LIT==0
		local y=row.y+row.down*off
		local level=if lit then quick*(1-between(abs(y-6),18,27)) else 0
		if row.lamp.Color~=SICK then row.lamp.Color=SICK end
		if row.lamp.Range~=11 then row.lamp.Range=11 end
		if row.lamp.Shadows then row.lamp.Shadows=false end
		glow(row.lamp,WASH*power*level)
		if row.glass then tinted(row.glass,if lit then alive else 0) end
		if lit and (not nearest or abs(y-5)<abs(nearest-5)) then nearest,which=y,row end
	end
	local gone=self.turns*run.pitch+off
	local side=-28+(7.6-gone+28)%(REACH*2)
	local a=if nearest then between(nearest,BELOW,BELOW+7)*(1-between(nearest,ABOVE-8,ABOVE)) else 0
	local b=1-between(abs(side-SLOT),NARROW-3,NARROW)
	if self.handheld then b=0 end
	-- How far it has got since the gate was let go of. The one outside it goes down with the wall.
	if now.stage=="Doors" or now.stage=="Jolt" then self.from=gone end
	local low=if self.from then self.from-gone else -99
	local c=if low>-7 and now.stage~="Pull" then DOORS*(1-between(-low,1,7)) else 0
	if c<=0 then self.from=nil end
	pass.at=nil
	if c>0 then
		pass.side,pass.y,pass.level,pass.at=0,KNEE.Y+low,c*alive*(if calm(self) then 1 else .94+.12*noise(self.clock*3.1,6.6)),KNEE+V(0,low,0)
		by.part.CFrame=self.rules.Base*CFrame.lookAt(pass.at,KNEEL)
		if by.spot.Color~=SICK then by.spot.Color=SICK end
	elseif a>=b then
		pass.side,pass.y,pass.level=0,nearest or 0,a*quick
		if a>0 then
			local at=self.rules.Base:PointToObjectSpace(which.holder.CFrame.Position)
			by.part.CFrame=self.rules.Base*CFrame.lookAt(V(at.X,nearest,-2.75),V(1.5,5+(5-nearest)*.12,9))
			if by.spot.Color~=SICK then by.spot.Color=SICK end
		end
	else
		pass.side,pass.y,pass.level=1,side,b*quick
		by.part.CFrame=self.rules.Base*CFrame.lookAt(V(FLANK.X,side,FLANK.Z),V(-2,SLOT-(side-SLOT)*2,FLANK.Z+.6))
		if by.spot.Color~=SODIUM then by.spot.Color=SODIUM end
	end
	glow(by.spot,TUBE*power*pass.level*(if pass.side==1 then 1.5 else 1))
end

-- The stuck floor ------------------------------------------------------------------------------------------------------
-- The way he comes, and how far along it anything is. Every lamp on that floor is behind him
-- sooner or later.
local function course(self)
	if self.way1 then return self.way1 end
	local rules=self.rules
	local list={rules.Burst*FLAT,rules.Out[5]}
	for i=1,#rules.Back-1 do table.insert(list,rules.Back[i]) end
	self.way1=list
	return list
end
local function along(self,p)
	local list=course(self)
	local best,range,length=0,math.huge,0
	for i=2,#list do
		local a,b=list[i-1],list[i]
		local ab=b-a
		local t=clamp(((p-a)*FLAT):Dot(ab)/ab:Dot(ab),0,1)
		local d=((p-a:Lerp(b,t))*FLAT).Magnitude
		if d<range then best,range=length+ab.Magnitude*t,d end
		length+=ab.Magnitude
	end
	return best,range
end
local function floorLamps(self)
	local rows={}
	local rail=self.rules.Base
	local function row(at)
		for _,r in rows do if ((r.at-at)*FLAT).Magnitude<2 then return r end end
		local r={at=at,lamps={},glass={},far=(at*FLAT).Magnitude,whole=true}
		r.s,r.off=along(self,at)
		-- Behind the shutter, where he does not go. They go because he has come in.
		if r.off>13 or at.X<-11 and at.Z>-46 then r.behind=((at-self.rules.Burst)*FLAT).Magnitude end
		for _,old in self.last or {} do
			if ((old.at-at)*FLAT).Magnitude<2 then r.whole,r.at0,r.gone,r.cut,r.out,r.till=old.whole,old.at0,old.gone,old.cut,old.out,old.till end
		end
		table.insert(rows,r)
		return r
	end
	for _,name in {"Halt","Release"} do
		local g=self.groups[name]
		for _,lamp in g and g.lamps or {} do
			local r=row(rail:PointToObjectSpace(lamp.holder.CFrame.Position))
			local beam=lamp.lamp:IsA("SpotLight")
			table.insert(r.lamps,{lamp=lamp.lamp,live=if beam then TURNING elseif lamp.hue.G<.4 then GLOWING else CAGED})
			if beam then
				r.beam=lamp.lamp
				local m=lamp.holder.Parent
				if m and string.match(m.Name,"^Beacon%d") then r.name=m.Name end
			end
		end
		for _,glass in g and g.glass or {} do table.insert(row(rail:PointToObjectSpace(glass.part.CFrame.Position)).glass,glass) end
	end
	for _,far in self.far do
		local r=row(far.at)
		for _,lamp in far.lamps do table.insert(r.lamps,lamp) end
		for _,glass in far.glass do table.insert(r.glass,glass) end
	end
	self.floor,self.last=rows,nil
	return rows
end
local function drowned(self,now,since)
	local spill,pool=self.spill,self.pool
	if now.front~="Halt" or now.stage=="Rise" then
		glow(spill.spot,0)
		glow(pool.spot,0)
		-- What is still lit out there goes in the same breath that they leave it.
		for _,row in self.floor or {} do
			for _,lamp in row.lamps do glow(lamp.lamp,0) end
			for _,glass in row.glass do tinted(glass,0) end
		end
		if now.stage~="Rise" then self.floor,self.last,self.ran,self.waited,self.wave=nil,nil,nil,nil,nil end
		return
	end
	local power=gain(self)
	local clock,still=self.clock,calm(self)
	local rows=self.floor or floorLamps(self)
	if now.wall==1 and not self.ran then self.ran=clock end
	local ran=if self.ran then clock-self.ran else nil
	-- How far along he has got. Where he is, if anybody knows, and where he ought to be if not.
	-- When they have kept him waiting he comes in by the gate, and then it is only what he
	-- goes under.
	local him,at
	if ran or self.waited then
		local threat=self.ctx.threat
		at=threat and threat.mode~="Dormant" and threat.position and self.rules.Base:PointToObjectSpace(threat.position)
		if not at or at.Y<-6 or at.Y>14 or at.Z>-3 then at=nil end
	end
	if ran and not self.waited then
		self.him=max(self.him or 0,if at then (along(self,at)) else self.rules.Chase*max(0,ran-self.rules.ChaseFrom))
		him=self.him
	else self.him=nil end
	-- On the last straight the dark catches the runner, then passes them.
	if ran and not self.wave then
		local camera=eye()
		local runner=camera and self.rules.Base:PointToObjectSpace(camera)
		if runner and runner.X>10 and runner.Z>=-46 and runner.Z<=-20 then
			self.wave={at=clock,s=along(self,runner)}
			table.sort(rows,function(a,b) return a.s<b.s end)
		end
	end
	local lit=0
	for _,row in rows do
		-- They come on from the gate outward, one after another, as if somebody were
		-- walking away from them.
		local k=if now.stage=="Jam" then strike(since-.35-row.far/90) else 1
		if ran or self.waited then
			local flare=0
			if self.waited then
				local far=if at then ((row.at-at)*FLAT).Magnitude else 99
				flare=1-between(far,3,COMING)
				if not row.gone and far<4 then row.gone=clock end
			elseif row.behind then
				if not row.gone and ran>.12+row.behind/34 then row.gone=clock end
			elseif him then
				-- As he comes to it it burns up, and he is standing under it. Then it goes.
				flare=between(him,row.s-COMING,row.s-1)
				local wave=self.wave
				if not row.gone and wave and clock>=(wave.nextAt or 0) and row.s<=wave.s+6+(clock-wave.at)*44 then
					wave.nextAt=clock+.09
					row.gone,row.cut=clock,true
					local ear=self.ctx.climbDread
					if ear and ear.clack then ear:clack(self.rules.Base*row.at) end
				elseif not row.gone and him>row.s+BY then row.gone=clock end
			end
			if row.gone then
				-- They go too fast in the wave for any of them to strike again. That would be ten
				-- flashes in a second. A switch is thrown, and there is only less and less of it.
				k=if still then 1-smooth((clock-row.gone)/.5) elseif row.cut then 1-smooth((clock-row.gone)/.09)
					else die(clock-row.gone)*1.35
			else k*=1+.35*flare end
		end
		k*=mood(self,row,clock)
		row.k=k
		lit+=k/#rows
		for _,lamp in row.lamps do glow(lamp.lamp,lamp.live*power*k) end
		for _,glass in row.glass do tinted(glass,min(1,k)) end
		if row.at.Z<-90 then glow(pool.spot,5.5*power*k) end
	end
	self.alight=lit
	-- The light of the car, thrown out of the gate. What it lights out there is as wide as
	-- the gap is, and ten times over, so the end of the lane goes dark from the outside in.
	-- Round two corners there is no other clock.
	local left,right=self:gap()
	spill.part.CFrame=stood(self,V((left+right)*.5,5.6,THROW))
	local wide=floor(clamp(2*math.deg(math.atan((right-left)*.5/THROW)),6,150)+.5)
	if spill.spot.Angle~=wide then spill.spot.Angle=wide end
	glow(spill.spot,SPILL*power*smooth((right-left)/.8)*(if now.stage=="Halt" then between(since,0,.7) else 0))
end
-- Where the leaves are on this screen, whoever is drawing them, in studs from the middle.
function Light:gap()
	local out={}
	for i=1,2 do
		local row=self.gate and self.gate[i]
		out[i]=3*(if row then clamp(1-(row.core.CFrame.Position-row.home).Magnitude/row.travel,0,1) else 1)
	end
	return -out[1],out[2]
end

-- Everything small ---------------------------------------------------------------------------------------------------
-- Beside what is broken. It has to be found at a run, so it is brighter than it need be and
-- it beats. The breaker keeps its own for as long as there is no other light to find it by.
local BLINK=1.5
local function pilots(self,dt,now)
	local still,power=calm(self),gain(self)
	local beat=if still then .9 else .3+.7*(.5+.5*sin(self.clock*BLINK*TAU))
	local handles=self.ctx.world:FindFirstChild("Handles")
	for name in self.rules.Grips do
		local row=self.groups[name]
		if not row then continue end
		local h=handles and handles:FindFirstChild(name)
		local alarmed=not self.black and (h and h:GetAttribute("Alarm")==true or string.find(" "..now.broken.." "," "..name.." ",1,true)~=nil
			or name=="ClimbBreaker" and now.lamps=="Out" and now.stage=="Roof")
		local level=row.level or 0
		level+=((if alarmed then 1 else 0)-level)*(1-exp(-dt*(if alarmed then 16 else 7)))
		if level<.01 then level=0 end
		row.level=level
		for _,lamp in row.lamps do
			if lamp.lamp.Range~=10 then lamp.lamp.Range=10 end
			glow(lamp.lamp,3.2*power*level*beat)
		end
		for _,glass in row.glass do tinted(glass,level*beat) end
	end
	local own=self.groups.Own
	for _,lamp in own and own.lamps or {} do glow(lamp.lamp,lamp.live*1.7*power) end
end
local function sparks(self)
	local power=gain(self)
	local sum=0
	for _,row in self.bursts do
		local t=self.clock-row.at
		local k=if t>=row.long then 0 else smooth(t/.03)*(1-smooth((t-.05)/max(.05,row.long-.05)))^2
		sum+=k*row.k
		glow(row.lamp,k*row.k*6*power)
	end
	return sum
end
-- Shadows ------------------------------------------------------------------------------------------------------------------
-- The lamps that are to have them, and what matters most is first. One that has no wall
-- between it and somebody without a shadow does without. One that has goes out.
local function first(a,b) return a.rank<b.rank end
local function shadows(self)
	local at=eye()
	local here=at and self.rules.Base:PointToObjectSpace(at) or V(0,5,9)
	local inside=here.Z>-4
	local list,slips=self.rank,self.slips
	table.clear(list)
	-- One that is not given any is not let through a wall either. It goes as far as near.
	local function want(l,rank,long,near)
		if not l.Enabled then return end
		local n=#list+1
		local row=slips[n] or {}
		slips[n],list[n]=row,row
		row.l,row.rank,row.long,row.near=l,rank,long,near
	end
	want(self.hung.key,if inside then 1 else 9,KEYREACH,13)
	want(self.by.spot,if inside then 2 else 9,TUBEREACH,5)
	want(self.alarm.spot,if inside then 3 else 9,SWEEPREACH,16)
	for _,lamp in self.car[1].lamps or {} do
		want(lamp.lamp,if not inside then 9 elseif lamp.lamp.Brightness>1 then 2.5 else 7,lamp.reach,11)
	end
	want(self.day.spot,2,58,20)
	want(self.spill.spot,if inside then 4 else 1.2,64,20)
	want(self.pool.spot,if here.Z<-66 then 1.5 else 9,22,22)
	for _,row in self.floor or {} do
		if row.beam then
			local far=((row.at-here)*FLAT).Magnitude
			-- The one that has it keeps it until another is a good deal nearer.
			want(row.beam,if far<48 then 2+(far-(if row.beam.Shadows then 5 else 0))/40 else 9,30,13)
		end
	end
	for _,row in self.bursts do want(row.lamp,if row.k>.9 then 3.5 else 9,row.reach or 20,row.reach or 20) end
	table.sort(list,first)
	local most=if self.handheld then FEW else MOST
	local n=0
	for i,row in list do
		local on=i<=most and row.rank<9
		if on then n+=1 end
		if row.l.Shadows~=on then row.l.Shadows=on end
		local reach=if on then row.long else row.near
		if row.l.Range~=reach then row.l.Range=reach end
	end
	self.shadowed=n
end

-- The eye --------------------------------------------------------------------------------------------------------------------
-- It takes a long time to open and no time at all to shut. For a moment a burst is too
-- much, and after it the dark is darker than it was.
local function pupil(self,dt,lux)
	local want=math.log(max(.05,lux),2)
	local open=want<self.seen
	self.seen+=(want-self.seen)*(1-exp(-dt/(if open then WIDER else QUICK)))
	if self.black then self.seen=want end
	return clamp(USUAL-GIVE*self.seen,-CLOSE,OPEN)
end
-- And what it looks at. Only with a hand on something, and only what is a long way behind it.
-- The head is their own while the hand works. Whatever they have turned it to is sharp.
local function focus(self,dt)
	local hands=self.ctx.haulView
	local at=hands and hands.held and hands.held.point
	local camera=workspace.CurrentCamera
	local to=if at and camera then at-camera.CFrame.Position else nil
	local near=if to and to.Magnitude>.05 and camera.CFrame.LookVector:Dot(to.Unit)>AT_WORK then to.Magnitude else nil
	self.near=(self.near or 0)+((if near and near<9 then 1 else 0)-(self.near or 0))*(1-exp(-dt*(if near then 5 else 8)))
	local k=floor(self.near*20+.5)/20
	local d=self.depth
	if d.Enabled~=(k>0) then d.Enabled=k>0 end
	if k==0 then return end
	if self.blur~=k then self.blur=k d.FarIntensity=.2*k end
	if near then
		local to=floor(near*4+.5)/4
		if self.focal~=to then self.focal=to d.FocusDistance=to end
	end
end

-- The morning -------------------------------------------------------------------------------------------------------------------
local function morning(self,t)
	local lighting=game:GetService("Lighting")
	if not self.dawn then
		self.dawn={}
		local function row(on,list)
			for name,to in list do table.insert(self.dawn,{on=on,name=name,from=if AT[name] then to else on[name],to=to}) end
		end
		row(lighting,DAY)
		if self.air0 then row(self.air0,AIR) end
	end
	local k=smooth(t/LET)
	for _,row in self.dawn do
		local to=if k>=1 then row.to else blend(row.from,row.to,k)
		if row.on[row.name]~=to then row.on[row.name]=to end
	end
	-- There was a wall outside that gate a moment ago. All of it comes in at once and it is
	-- far too much. The eye shuts, and a little too far, and then it is only a morning.
	-- Nobody who would rather not is dazzled. They have it come up on them out of the dark.
	local flood=if calm(self) then 0 else between(t,0,.12)*exp(-max(0,t-.4)/.9)
	local over=between(t,1.6,3)*(1-between(t,3.4,7))
	self.ctx.glare=.15*k+GLARE*flood-SHUT*over*(1-flood)
	local g=self.grade
	g.Brightness=.5*flood
	g.Contrast=.12-.065*k-.3*flood
	g.Saturation=.04-.16*k-.3*flood
	g.TintColor=WHITE:Lerp(RGB(246,248,250),k)
	local power=gain(self)
	glow(self.day.spot,8*power*between(t,.1,1.4)*(1-.85*between(t,1.5,4.5)))
	for name,much in {Yard=.42,Post=1.5} do
		local group=self.groups[name]
		for _,lamp in group and group.lamps or {} do glow(lamp.lamp,lamp.live*much*power*between(t,.1,1.8)) end
		for _,glass in group and group.glass or {} do tinted(glass,1) end
	end
end

-- Coming and going ------------------------------------------------------------------------------------------------------------------
local LIT_BY={Halt="Halt",Release="Halt",Yard="Yard",Post="Yard",Shaft="Shaft"}
local function away(self)
	if not self.on then return end
	self:restore()
	self.on,self.feed=false,0
	self.pass.level=0
	lighten(self)
	-- As the set was found, which is how it hangs there with nobody in it.
	local out=self.front
	local function back(g)
		for _,row in g.lamps or {} do
			local l=row.lamp
			if not l.Parent then continue end
			l.Brightness,l.Color,l.Range,l.Shadows=row.live,row.hue,row.range,row.group=="Car" and row.holder.Name=="Work bar"
			l.Enabled=row.group=="Car" or row.group=="Own" or LIT_BY[row.group]~=nil and LIT_BY[row.group]==out
		end
		for _,row in g.glass or {} do
			row.q=nil
			if not row.part.Parent then continue end
			local lit=row.group=="Car" or row.group=="Own" or LIT_BY[row.group]~=nil and LIT_BY[row.group]==out
			row.part.Color=if lit then row.tint else Color3.new(row.tint.R*.16,row.tint.G*.16,row.tint.B*.16)
			row.part.Material=if lit then M.Neon else M.SmoothPlastic
		end
		g.level=nil
	end
	for _,g in self.groups do back(g) end
	for _,g in self.car do back(g) end
	for _,l in {self.hung.key,self.hung.halo,self.alarm.spot,self.alarm.bowl,self.by.spot,self.bounce.spot,self.spill.spot,self.pool.spot,self.day.spot} do glow(l,0) l.Shadows=false end
	for _,row in self.far do for _,lamp in row.lamps do glow(lamp.lamp,0) end end
	if self.air then self.air:away() end
	self.folder.Parent=nil
	self.from=nil
	self.kind,self.was,self.off,self.turns,self.thrown,self.him,self.left=nil,nil,nil,0,nil,nil,nil
	self.near,self.blur,self.pace,self.lurch=0,nil,0,0
end

local function read(self)
	local share=self.ctx.climb
	local model=self.model
	local scene=self.ctx.world:FindFirstChild("Scenery")
	if not model or model.Parent==nil or model.Parent~=scene then
		model=scene and scene:FindFirstChild("Climb")
		self.model=model
	end
	local now=self.now or {}
	self.now=now
	local function say(name,other) local v=model and model:GetAttribute(name) return if v~=nil then v else other end
	now.stage=share.stage
	now.lamps=share.lamps or say("Lamps","On")
	now.front=say("Front","Shaft")
	now.band=say("Band",1)
	now.wall=say("Wall",0)
	now.broken=say("Broken","")
	now.at=say("At","")
	now.began=say("Began")
	now.tries=share.tries
	return now
end

local enter={}
function enter.Jolt(self) self:restore() end
function enter.Doors(self) if not self.black then self:swing(1.2) end end
function enter.Rise(self) self:swing(V(.1,0,1.1)) end
function enter.Jam(self) self:swing(2) end
function enter.Pull(self) self.thrown=nil self:swing(1) end
function enter.Fall(self) self:swing(2.5) end

function Light:step(dt)
	if not self.rules then return end
	dt=clamp(dt,0,.25)
	self.clock+=dt
	local ctx=self.ctx
	local s,share=ctx.state,ctx.climb
	if not s or not share then return end
	-- Put together on the way there, so that nothing has to be once they can see it.
	local act=s.night and s.night.act
	if not self.folder and s.phase=="Active" and (share.on or act and act>=6) then make(self) end
	if not share.on then
		-- They are standing in a morning that ends when it is dark, and not before.
		if self.on and s.phase=="Won" and self.dawn then
			self.left=self.left or self.clock+1
			if self.clock<self.left and (not ctx.veil or ctx.veil.alpha<1) then return end
		end
		away(self)
		return
	end
	local now=read(self)
	self.black=ctx.veil~=nil and ctx.veil.alpha>=1
	if not self.on then
		self.on,self.stage,self.kindAt,self.seen,self.began=true,nil,self.clock-9,0,self.clock
		self.pace,self.lurch=share.pace or 0,0
		-- Count the pieces while we have them in hand.
		local parts=if self.model then self.model:GetDescendants() else {}
		self.whole,self.recount=#parts,self.clock+.5
		gather(self,parts)
		darken(self)
		self:restore()
	end
	-- It comes over the wire in pieces, and so do the models that go on it.
	if self.model~=self.bound or self.clock>=(self.recount or 0) then
		self.recount=self.clock+(if self.clock-(self.began or 0)<10 then .5 else 3)
		local parts=if self.model then self.model:GetDescendants() else {}
		if self.model~=self.bound or #parts~=self.whole then
			self.whole=#parts
			gather(self,parts)
		end
	end
	if self.folder.Parent~=workspace then self.folder.Parent=workspace end
	local shut=if now.front=="Halt" then self.folder else nil
	if self.walls.Parent~=shut then self.walls.Parent=shut end
	if s.paused then return end
	if self.stage~=now.stage then
		self.stage,self.stageAt=now.stage,self.clock
		if enter[now.stage] then enter[now.stage](self) end
	end
	self.front=now.front
	local since=if now.began and workspace.GetServerTimeNow then max(0,workspace:GetServerTimeNow()-now.began) else self.clock-self.stageAt
	local pace=share.pace or 0
	local lurch=if dt>0 then (pace-self.pace)/dt else 0
	self.pace=pace
	self.lurch+=(clamp(lurch,-160,160)-self.lurch)*(1-exp(-dt*14))

	doomed(self)
	pendulum(self,dt)
	local feed=car(self,dt,now)
	shaft(self,now)
	drowned(self,now,since)
	pilots(self,dt,now)
	local burst=sparks(self)
	focus(self,dt)
	ctx.clear=1
	if now.stage=="Dawn" then
		morning(self,since)
	else
		if self.dawn then lighten(self) darken(self) glow(self.day.spot,0) end
		-- How much there is to see by where they are standing.
		local at=eye()
		local out=at~=nil and now.front=="Halt" and self.rules.Base:PointToObjectSpace(at).Z<-1
		local lux=(if out then .10+.34*(self.alight or 0) else .05+.85*feed+.25*self.pass.level)+burst*1.6
		ctx.glare=pupil(self,dt,lux)
	end
	shadows(self)
	if self.air then self.air:step(dt,now,self.black) end
end

-- News ----------------------------------------------------------------------------------------------------------------------------------
local act={}
local function away2(self,pos)
	local p=if pos then self.rules.Base:PointToObjectSpace(pos)-HOOK else V(0,0,1)
	local flat=p*FLAT
	return if flat.Magnitude>.2 then -flat.Unit else V(0,0,1)
end
-- It slams, and the lamp over it goes. When that comes back he is nearer.
function act.ClimbLatch(self,pos) self:lapse(1,.5) self:swing(away2(self,pos)*.8) end
function act.ClimbStart(self) self:swing(V(.2,0,1.6)) end
function act.ClimbStep(self,pos) self:swing(away2(self,pos)*.35) end
function act.ClimbWarn(self,pos) self:swing(away2(self,pos)*.5) self:dip(.35,.3) end
function act.ClimbBreak(self,pos,detail)
	local grip=(self.rules.Grips :: any)[detail or ""]
	local at=grip and self.rules.world(grip.at) or pos
	self:swing(away2(self,at)*1.6)
	if detail=="ClimbBreaker" then self:flash(self.rules.Base*(grip.at+V(0,1.2,-.6)),ARC,3,.5)
	elseif detail=="ClimbHatch" then self:dip(.5,.55)
	elseif grip then self:flash(self.rules.Base*(grip.at+V(if grip.at.X>0 then -.6 else .6,-.7,-2)),RGB(255,186,104),2,.7) end
end
function act.ClimbMend(self,_,detail)
	local name=string.match(detail or "","^%S+") or ""
	local grip=(self.rules.Grips :: any)[name]
	if name=="ClimbBreaker" then self:flash(self.rules.Base*(grip.at+V(0,1.3,-.6)),ARC,1.4,.25)
	elseif grip then self:swing(away2(self,self.rules.world(grip.at))) end
end
function act.ClimbSnap(self) self:dip(.55,.92) self:swing(2.6) end
function act.ClimbBang(self,pos) self:swing(away2(self,pos)*.3) end
function act.ClimbBurst(self,pos)
	local at=if pos then self.rules.Base:PointToObjectSpace(pos) else self.rules.Burst
	if at.Z<-30 then self.ran=self.ran or self.clock else self.waited=true end
	self:dip(.4,.5)
	if pos and at.Z<-30 then self:flash(pos+Vector3.yAxis*5,RGB(255,120,70),1.6,.5) end
end
function act.ClimbShut(self) self:lapse(1,.7) self:swing(1.6) end
-- Keep him in full light until the band comes out.
function act.ClimbClamber(self) self:swing(V(0,0,.9)) end
function act.ClimbBand(self)
	for i=1,HUNG-1 do self:kill(i) end
end
function act.ClimbThrown(self) self.thrown=self.clock end
function act.ClimbDive(self) self.thrown=self.thrown or self.clock self:swing(V(0,0,-3)) self:dip(.5,.6) end
function act.ClimbTop(self) self:swing(1.4) end

function Light:cue(kind,pos,detail,_epoch)
	if not self.on or string.sub(kind,1,5)~="Climb" then return end
	local fn=act[kind]
	if fn then fn(self,pos,if detail~=nil then tostring(detail) else nil) end
end

function Light:destroy()
	self.gone=true
	if type(self.cancelLamp)=="function" then self.cancelLamp() self.cancelLamp=nil end
	away(self)
	if self.air then self.air:destroy() end
	if self.folder then self.folder:Destroy() self.walls:Destroy() end
	for _,fx in {self.grade or false,self.bloom or false,self.depth or false} do if fx then fx:Destroy() end end
	if self.ctx.climbLight==self then self.ctx.climbLight=nil end
end

return Light
