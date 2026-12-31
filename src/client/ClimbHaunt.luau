--!nonstrict
-- What there is to be seen in The Climb by somebody who has their hands full.
--
-- The mechanics are in front of them. This is all at the edge: on the wall of the shaft as
-- it goes by, through the roof, in a slot, outside the gate, in the corner when the lamps
-- are off, and behind whoever is running. Nothing in here does anything to anybody, nothing
-- in here is a warning, and nobody ever says a word about it. ClimbOmens deals out what,
-- where and for whom, from the night, the try and the slot. ClimbDread is what it sounds
-- like. ClimbLight has the lamps, and a thing is only frightening while it is in one.
--
-- He is one. There is one body in here for all of it, his own, and it is only ever shown
-- doing what he could be doing now. As soon as the server has him somewhere else it is gone.
--
-- Everything is there before the artists are. The dead are in the crew's own suits, and
-- palms, strands, boots and a torn plate are made of small parts. ClimbModels changes each
-- one for the real thing when that has come.
--
-- For whoever is judging it, on workspace.Blackout. Nothing in the game sets either:
--   ClimbShow   one of them, now: Claws Both Eye Palm Extra Breath Drip Voices, Past Stops
--               Slots Carries, Fingers Sill. Clear it before asking for the same one again.
--               ctx.climbHaunt:show(name) is the same thing
--   ClimbTry    a number. From the next black everything is as it would be on that try
local package=script.Parent
local Haunt={}
Haunt.__index=Haunt
local V,C,A,RGB=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local FLAT,UP,O=V(1,0,1),Vector3.yAxis,Vector3.zero
local M,S=Enum.Material,Enum.PartType
local sin,cos,abs,clamp,exp,max,min,floor,rad,pi=math.sin,math.cos,math.abs,math.clamp,math.exp,math.max,math.min,math.floor,math.rad,math.pi

-- His. It takes no colour, and it is wet.
local TAR,PELT,RUBBER,STEEL=RGB(13,12,12),RGB(20,17,16),RGB(17,18,18),RGB(126,130,126)
local SICK,WHITE=RGB(190,240,200),RGB(214,222,222)
-- Everything that is not wanted is here, and none of it is drawn.
local AWAY=C(0,-3000,0)
-- One lit tube to every REACH of shaft, and how high over a landing it is. Nothing is put
-- up nearer than AHEAD to being seen, or kept for longer than BEHIND after it has gone:
-- when a brake slips they come back down past it.
local REACH,TUBE,AHEAD,BEHIND=48,10.6,34,52
local FACE=-3.5
-- A body, from the crown to the soles.
local TALL=5.26
-- He goes by this long after the gate has shut on him, and is out of sight before his
-- weight comes down.
local BY,GONE=1.5,2.9
-- Between one thing for one person and the next, at first and in the end.
local REST,LESS=6,3
-- And how long one of them is waited for before the next has its turn.
local PATIENCE=6

local function smooth(t) t=clamp(t,0,1) return t*t*(3-2*t) end
local function between(t,a,b) return smooth((t-a)/(b-a)) end
local function present(name)
	return package:FindFirstChild(name)
end
local function calm(self) return self.ctx.settings.reduced==true end
local function gain(self)
	local lights=self.ctx.lights
	return lights and lights.gain and lights.gain() or 1
end
local function glow(l,value)
	if value<.012 then value=0 end
	if abs(l.Brightness-value)>.008 or value==0 and l.Brightness~=0 then l.Brightness=value end
	local on=value>0
	if l.Enabled~=on then l.Enabled=on end
end
-- Whoever makes the noise, if there is anybody.
local function say(self,name,...)
	local ear=self.ctx.climbDread
	if ear and ear[name] then ear[name](ear,...) end
end

-- What things are made of ----------------------------------------------------------------
local function bit(parent,name,size,cf,color,material,shape)
	local p=Instance.new("Part")
	p.Name,p.Size,p.Color,p.Material=name,size,color,material or M.SmoothPlastic
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	p.TopSurface,p.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
	if shape then p.Shape=shape end
	p.CFrame=cf
	p.Parent=parent
	return p
end
-- Something round that is not a ball.
local function blot(parent,name,size,cf,color,material)
	local p=bit(parent,name,size,cf,color,material)
	local round=Instance.new("SpecialMesh")
	round.MeshType=Enum.MeshType.Sphere
	round.Parent=p
	return p
end
local function rope(parent,a,b,wide,color,material)
	local d=b-a
	if d.Magnitude<.01 then return end
	local p=bit(parent,"Strand",V(d.Magnitude+wide*.4,wide,wide),CFrame.lookAt((a+b)*.5,b)*A(0,pi*.5,0),color or TAR,material,S.Cylinder)
	p.Reflectance=.05
	return p
end
-- Pulled, and stuck at both ends. sag is how far it hangs out of straight.
local function strand(parent,a,b,wide,sag,color)
	local mid=(a+b)*.5+V(.13*sin(a.X*9+b.Y),-(sag or .2),-.1)
	local one,two=a:Lerp(mid,.6)-UP*(sag or .2)*.25,b:Lerp(mid,.6)-UP*(sag or .2)*.25
	rope(parent,a,one,wide,color)
	rope(parent,one,two,wide*.72,color)
	rope(parent,two,b,wide*.9,color)
end
local function model(name)
	local m=Instance.new("Model")
	m.Name=name
	return m
end
-- It is made round the origin, and that is where it is taken hold of.
local function done(m) m.WorldPivot=C() return m end

-- Palms: long, and all the weight on the ends of the fingers. Flat, facing -Z, fingers up.
local plain={}
function plain.Palm(k)
	local m=model("Palm")
	local lean=if k==2 then .16 elseif k==3 then -.22 else 0
	blot(m,"Heel",V(.62,.5,.05),C(.03,-.34,0),TAR)
	blot(m,"Ball",V(.86,.46,.05),C(0,.06,0),TAR)
	for f=1,4 do
		local x=(f-2.5)*.21
		local a=-(f-2.5)*.13+lean
		local long=1.02-abs(f-2.7)*.13
		blot(m,"Finger",V(.13,long,.045),C(x,.2,0)*A(0,0,a)*C(0,long*.5,0),TAR)
		blot(m,"Tip",V(.19,.26,.06),C(x,.2,0)*A(0,0,a)*C(0,long*.96,0),TAR)
	end
	blot(m,"Thumb",V(.15,.7,.045),C(-.4,-.1,0)*A(0,0,.95)*C(0,.3,0),TAR)
	-- And what ran down out of it.
	for i=1,3 do blot(m,"Run",V(.05,.5+.35*i,.03),C(-.28+.2*i,-.55-.22*i,0),PELT) end
	return done(m)
end
local SMEAR=10.4
function plain.Smear(k)
	local m=model("Smear")
	for i=0,6 do
		local y=(i-3)*1.5
		local wide=.75+.32*sin(i*2.1+k*3)
		blot(m,"Drag",V(wide,2.9,.05),C(.22*sin(i*1.3+k),y,0)*A(0,0,.05*cos(i*2+k)),if i%3==2 then PELT else TAR)
	end
	for i=0,3 do bit(m,"Finger",V(.05,SMEAR*(.7+.08*i),.02),C(-.62+.42*i,.3*sin(i*4),-.012)*A(0,0,.02*(i-1.5)),TAR) end
	return done(m)
end
-- From where it hangs: the most of it at the top, and all of it a little out from the wall.
function plain.Tar(k)
	local m=model("Tar")
	for i=0,8 do
		local a=(i-4)*.36+.3*sin(i*7.3+k)
		local from=V(a*.9,.2*cos(i*3),-.12-.16*(i%3))
		local to=V(a*1.7+.5*sin(i*2.2+k),-2.3-1.9*(.5+.5*sin(i*5.1+k*2)),-.1-.3*(.5+.5*cos(i*4.4)))
		strand(m,from,to,.05+.045*((i+k)%3),.35+.2*sin(i*3))
	end
	for i=0,3 do blot(m,"Lump",V(.5+.2*(i%2),.34,.34),C(-1.1+.75*i,.08*sin(i*5),-.16),TAR) end
	for i=0,2 do strand(m,V(-1.4+1.1*i,-.6-.7*i,-.25),V(.1+.8*i,-1.4-.5*i,-.3),.045,.22) end
	return done(m)
end
-- Clean concrete, the shape of somebody, and what held them hanging off either side of it.
function plain.Place()
	local m=model("Place")
	local pale=RGB(99,102,97)
	local function shape(w,h,x,y,turn) blot(m,"Clean",V(w,h,.03),C(x,y,0)*A(0,0,turn or 0),pale,M.Concrete) end
	shape(.95,1.15,0,-.6) shape(1.65,2.5,0,-2) shape(.66,2.7,-.36,-4,.04) shape(.66,2.7,.36,-4,-.04)
	shape(.46,2.3,-.88,-2.2,-.12) shape(.46,2.3,.9,-2.1,.14)
	for i=0,6 do
		local side=if i%2==0 then -1 else 1
		local y=-.4-i*.52
		strand(m,V(side*1.35,y+.3,-.05),V(side*(.95-.1*(i%3)),y-.9-.2*(i%2),-.34),.07,.12)
		blot(m,"Root",V(.42,.3,.16),C(side*1.38,y+.3,-.05),TAR)
	end
	return done(m)
end

-- In the crew's own clothes. Everything about a suit but where its joints are is in
-- WorkwearPatterns, and the same mark is on the chest and the back of it.
local BIG={Hood=true,Cap=true,Visor=true,Seal=true,Jacket=true,Seat=true,Arm=true,Sleeve=true,Thigh=true,Shin=true,Boot=true,Palm=true,GripL=true,GripR=true}
local function tailor(self)
	if self.patterns==nil then
		local module=present("WorkwearPatterns")
		self.patterns=if module then require(module) else false
	end
	if self.patterns and not self.pattern and self.patterns.available then
		local fine,pattern,shelf=pcall(self.patterns.available,game:GetService("ReplicatedStorage"))
		if fine then self.pattern,self.shelf=pattern,shelf end
	end
	return self.patterns
end
-- Without the patterns a suit is made of balls that are not as wide as they are high.
local function soften(p)
	if not p:IsA("Part") or p.Shape~=S.Ball then return end
	p.Shape=S.Block
	local round=Instance.new("SpecialMesh")
	round.MeshType=Enum.MeshType.Sphere
	round.Parent=p
end
-- o: bound, reach, hung, thin, kneel. The crown of somebody standing is at the origin, and so
-- is the back of them.
local function suit(self,mark,o)
	local patterns=tailor(self)
	if not patterns then
		local m=model("Suit")
		blot(m,"Head",V(.9,1.1,1),C(0,-.55,-.5),RGB(60,58,50))
		blot(m,"Body",V(1.5,2.6,.95),C(0,-2.1,-.5),RGB(66,70,60))
		blot(m,"Legs",V(1.2,2.7,.8),C(0,-4,-.5),RGB(50,56,52))
		return done(m),nil
	end
	local s=patterns.new(mark,self.pattern,self.shelf,1)
	local function set(g,cf) for i=g.from,g.to do s.parts[i].CFrame=cf*s.offsets[i] end end
	local slack=o.bound or o.hung
	local waist=if o.kneel then C(0,1.46-TALL,-.52)*A(-.16,0,0) else C(0,2.5-TALL,-.52)
	local chest=waist*A(if o.kneel then -.34 elseif slack then -.10 else -.03,0,if o.bound then .05 elseif o.kneel then -.08 else 0)
	set(s.hips,waist)
	set(s.chest,chest)
	local neck=chest*C(0,1.62,-.03)
	local function nod(pitch,yaw,roll) set(s.head,neck*A(0,yaw or 0,0)*A(pitch,0,roll or 0)*C(0,.5,0)) end
	nod(if o.bound or o.kneel then -.98 elseif o.hung then -.42 else -.08,0,if o.bound then .16 else .05)
	for _,side in {-1,1} do
		local limb=s[side]
		local out=o.reach and side==1
		local shoulder=chest*C(side*.74,1.42,0)
		local upper=shoulder*(if out then A(1.25,0,.18) else A(if slack then .06 else 0,0,side*(if o.bound then .03 else .09)))
		local fore=upper*C(0,-.8,0)*A(if out then .35 elseif slack then .10 else .16,0,0)
		set(limb.upper,upper)
		set(limb.fore,fore)
		set(limb.hand,fore*C(0,-1.04,0)*A(-pi*.5+(if out then .3 else -.1),0,0))
		local thigh=waist*C(side*.31,-.12,0)*A(if slack then .05 else 0,0,side*.02)
		local shin=thigh*C(0,-.98,0)*A(if slack then -.10 else 0,0,0)
		local sole=if slack then -.55 else 0
		if o.kneel then
			-- Down on the right one, and the other foot flat in front of him.
			thigh=waist*C(side*.31,-.12,0)*A(if side==1 then .02 else 1.42,0,side*.05)
			shin=thigh*C(0,-.98,0)*A(if side==1 then -1.45 else -1.32,0,0)
			sole=if side==1 then -.9 else .06
		end
		set(limb.thigh,thigh)
		set(limb.shin,shin)
		set(limb.boot,shin*C(0,-.98,0)*A(sole,0,0))
	end
	local m=s.model
	for i,p in s.parts do
		p.CastShadow=not o.thin and p.CastShadow
		if o.thin and not BIG[p.Name] then p:Destroy() continue end
		soften(p)
		-- Wet, and dried, and wet again, for as long as they have been there.
		if slack or o.kneel then
			p.Color=p.Color:Lerp(RGB(16,14,12),if o.bound then .52+.12*sin(i*2.3) else .38+.1*sin(i*1.7))
			p.Reflectance=0
		end
	end
	if o.bound then
		-- To the chest, and up off the shoulders to whatever it is that they are stuck to.
		for i=0,7 do
			local y=-1.75-.32*i
			strand(m,V(-.95,y+.24*sin(i*2.7),-.12),V(.95,y+.3*cos(i*3.9),-.12),.09+.05*(i%2),.1)
			strand(m,V(-.86,y,-.55),V(.86,y+.34*sin(i*4.1),-.62),.10,.12-.2*(i%2))
		end
		for i=0,4 do
			local x=(i-2)*.42
			strand(m,V(x,-1.2-.12*abs(i-2),-.3),V(x*1.9,.7+.35*sin(i*2),-.02),.085,.05)
		end
		for i=0,3 do blot(m,"Lump",V(.7,.5,.42),C(-.75+.5*i,-3.1-.5*(i%2),-.45),TAR) end
	elseif o.hung then
		rope(m,V(0,-1.02,-.5),V(0,.1,-.5),.05,STEEL,M.Metal)
		rope(m,V(-.62,-1.24,-.5),V(.62,-1.24,-.5),.07,STEEL,M.Metal)
	end
	m.Name="Suit"
	s.nod,s.set=nod,set
	s.shoulder=chest*V(-.74,1.42,0)
	return done(m),s
end
-- One piece of clothing out of a suit, on the floor. Boots are a pair of them.
local function cut(self,name,sides,field)
	local patterns=tailor(self)
	local m=model(name)
	if patterns then
		local s=patterns.new(1,self.pattern,self.shelf,1)
		for _,side in sides do
			local g=s[side][field]
			local at=if field=="boot" then C(side*.27,.4,0) else C(0,.1,0)*A(0,0,.15)
			for i=g.from,g.to do
				local p=s.parts[i]:Clone()
				p.CFrame=at*s.offsets[i]
				soften(p)
				p.Parent=m
			end
		end
		s.model:Destroy()
	else
		for _,side in sides do blot(m,"Shoe",V(.46,.6,.95),C(side*.27,.3,-.15),RGB(70,50,36)) end
	end
	return done(m)
end

-- Anything that stands somewhere -----------------------------------------------------------
-- What it is made of may change for the better while nobody is looking. how is what an
-- artist's model is taken hold of by: "Top" is the crown and the back of it, "Floor" is
-- what it stands on, "Pivot" is where they put it.
local function hold(m,how)
	if how=="Pivot" then return C(),0 end
	local low,high=V(1,1,1)*math.huge,V(1,1,1)*-math.huge
	local pivot=m:GetPivot()
	for _,p in m:GetDescendants() do
		if not p:IsA("BasePart") then continue end
		local cf,h=pivot:ToObjectSpace(p.CFrame),p.Size*.5
		local x,y,z=cf.XVector*h.X,cf.YVector*h.Y,cf.ZVector*h.Z
		local r=V(abs(x.X)+abs(y.X)+abs(z.X),abs(x.Y)+abs(y.Y)+abs(z.Y),abs(x.Z)+abs(y.Z)+abs(z.Z))
		low,high=low:Min(cf.Position-r),high:Max(cf.Position+r)
	end
	if low.X>high.X then return C(),0 end
	local mid=(low+high)*.5
	if how=="Top" then return C(-mid.X,-high.Y,-high.Z),high.Y-low.Y end
	if how=="Floor" then return C(-mid.X,-low.Y,-mid.Z),high.Y-low.Y end
	return C(-mid.X,-mid.Y,-mid.Z),high.Y-low.Y
end
local function library(self)
	if self.shelfOf==nil then
		local module=present("ClimbModels")
		local fine,it=pcall(function() return module and require(module) end)
		self.shelfOf=if fine and type(it)=="table" and it.get then it else false
	end
	return self.shelfOf or nil
end
local function waitFor(self,shelf,asset,fn)
	local fine,cancel=pcall(shelf.when,asset,fn)
	if fine and type(cancel)=="function" then table.insert(self.requests,cancel) end
end
local function piece(self,asset,make,how,poses)
	local p={at=AWAY,shown=false,tall=0,asset=asset}
	local function take(m,real,extra)
		if self.gone or p.gone then m:Destroy() return end
		for _,part in m:GetDescendants() do
			if part:IsA("BasePart") then part.Anchored,part.CanCollide,part.CanTouch,part.CanQuery=true,false,false,false end
		end
		local old=p.model
		p.model,p.real,p.extra=m,real,extra
		p.seat,p.tall=hold(m,if real then how or "Pivot" else "Pivot")
		if real and poses then poses[1].seat,poses[2].seat=p.seat,p.seat end
		m:PivotTo(p.at*p.seat)
		m.Parent=if p.shown then self.folder else nil
		if old then old:Destroy() end
	end
	local shelf=asset and library(self)
	local fine,real=false,nil
	if shelf then fine,real=pcall(shelf.get,asset) end
	table.insert(self.pieces,p)
	if fine and real and (not poses or poses[1] and poses[2]) then take(real,true) return p end
	local m,extra=make()
	take(m,false,extra)
	-- The bowed sculpture has no moving neck. Keep the suit until both poses arrive.
	local function arrive(clone)
		if not clone then return end
		if poses and not self.gone and not (poses[1] and poses[2]) then
			p.pending=clone
			poses.ready=function()
				p.pending=nil
				take(clone,true)
			end
		else take(clone,true) end
	end
	if fine and real then arrive(real)
	elseif shelf and shelf.when then waitFor(self,shelf,asset,arrive) end
	return p
end
local function put(self,p,cf)
	if not p.shown then
		p.shown=true
		p.model.Parent=self.folder
	end
	if p.at==cf then return end
	p.at=cf
	p.model:PivotTo(cf*p.seat)
end
local function stow(p)
	if not p or not p.shown then return end
	p.shown=false
	p.model.Parent=nil
end

-- A cloth strip on the suit. Keep it separate from the head poses and
-- the streamed sculpture, so neither can take the name away.
local names={wall_reyes="REYES",wall_pike="PIKE",wall_hollis="HOLLIS",wall_dee="DEE"}
local function namePatch(self,id)
	self.patches=self.patches or {}
	if not self.patches[id] then
		self.patches[id]=piece(self,nil,function()
			local m=model(names[id])
			local patch=bit(m,"Name",V(1,.31,.04),C(),RGB(177,164,132),M.Fabric)
			local face=Instance.new("SurfaceGui")
			face.Face,face.CanvasSize,face.LightInfluence=Enum.NormalId.Front,Vector2.new(300,93),1
			face.Parent=patch
			local text=Instance.new("TextLabel")
			text.Size,text.BackgroundTransparency=UDim2.fromScale(1,1),1
			text.Font,text.TextScaled,text.TextColor3=Enum.Font.Code,true,RGB(39,36,30)
			text.Text=names[id]
			text.Parent=face
			return done(m)
		end)
	end
	return self.patches[id]
end

-- Somebody who was here before them. which is 1 to 3, and only the third has a neck.
local function dead(self,which,mark,reach)
	local d={which=which,mark=mark,lift=0,shown=0}
	-- With their own mark on it, it is one of theirs and stays so.
	local poses=if which==3 and not mark then d else nil
	if poses then
		local shelf=library(self)
		for i,name in {"DayShift3b","DayShift3c"} do
			local function take(m)
				if not m then return end
				if self.gone then m:Destroy() return end
				local p={at=AWAY,shown=false,model=m,real=true}
				for _,part in m:GetDescendants() do
					if part:IsA("BasePart") then part.Anchored,part.CanCollide,part.CanTouch,part.CanQuery=true,false,false,false end
				end
				d[i]=p
				table.insert(self.pieces,p)
				if d[1] and d[2] and d.ready then
					d.ready()
					d.ready=nil
				end
			end
			if shelf then
				local fine,m=pcall(shelf.get,name)
				if fine and m then take(m) elseif shelf.when then waitFor(self,shelf,name,take) end
			end
		end
	end
	d.body=piece(self,if mark then nil else "DayShift"..which,function() return suit(self,mark or which,{bound=true,reach=reach}) end,"Top",poses)
	return d
end
local function lay(self,d,cf)
	local up=d.lift
	local show=d.body
	if d.body.real and d[1] and d[2] then show=if up<.3 then d.body elseif up<.72 then d[1] else d[2] end
	for _,p in {d.body,d[1],d[2]} do if p~=show then stow(p) end end
	put(self,show,cf)
	if d.patch then put(self,d.patch,cf*C(0,-2,-1.16)) end
	local s=not show.real and show.extra
	if not s or not s.nod or up==d.shown then return end
	d.shown=up
	-- Its own parts are where the last move left them, so the neck is put right from there.
	s.nod(-.98+1.22*up,d.turn or 0,.16*(1-up))
	for i=s.head.from,s.head.to do s.parts[i].CFrame=show.at*s.parts[i].CFrame end
end
local function bury(d)
	for _,p in {d.body,d[1],d[2],d.patch} do stow(p) end
	d.patch=nil
	d.lift,d.shown=0,-1
end

-- Him -----------------------------------------------------------------------------------------
-- HuskMotion walks him about on a floor of his own at nothing, and what comes out of that is
-- stood wherever it is wanted: on a wall, or head down over the edge of a roof.
local PART={HuskBody="Body",HuskHead="Head",HuskTeeth="Head",HuskHandR="HandR",HuskHandL="HandL"}
local SHOWN={All={Body=true,Head=true,HandR=true,HandL=true},Head={Head=true,HandR=true},HandR={HandR=true},HandL={HandL=true},Hands={HandR=true,HandL=true}}
local function limbOf(joint)
	if joint=="Head" or joint=="Jaw" then return "Head" end
	local side=string.match(joint,"^Hand([RL])$") or string.match(joint,"^Finger%d[AB]([RL])$")
	return if side then "Hand"..side else "Body"
end
local function summon(self)
	if self.him~=nil then return self.him or nil end
	self.him=false
	local names={"HuskBody","HuskMotion","HuskPose","HuskSkeleton"}
	local got={}
	for i,name in names do
		local module=present(name)
		if not module then return nil end
		got[i]=require(module)
	end
	local Body,Motion,Pose,Skeleton=got[1],got[2],got[3],got[4]
	local h={Pose=Pose,Skeleton=Skeleton,names=Body.names,rig=Body.new(),motion=Motion.new(6),out={},frames={},state={},clock=0,size=1.12}
	h.rig.model.Name="Him"
	for _,joint in Skeleton.joints do h.frames[joint.name]=AWAY*C(joint.at) end
	h.rig:apply(h.frames)
	h.rig:show(false)
	self.him=h
	return h
end
-- All of him, or as much of him as there is.
local function reveal(self,which)
	local h=self.him
	if not h then return end
	local rig=h.rig
	if h.which==which and h.ready==rig.ready then return end
	if which~=h.which then
		for _,joint in h.Skeleton.joints do h.frames[joint.name]=AWAY*C(joint.at) end
		table.clear(h.out)
	end
	h.which,h.ready=which,rig.ready
	local want=which and SHOWN[which] or {}
	for i,part in rig.parts or {} do
		local name=if rig.ready then PART[h.names[i]] else limbOf(rig.joints[i])
		part.Transparency=if want[name] then 0 else 1
	end
	rig:show(which~=nil)
end
local function swell(self,k)
	local rig=self.him.rig
	if self.him.big==k or not rig.resize then return end
	self.him.big=k
	rig:resize(k)
end
-- Everything there is in out, stood on to. Made bigger about the middle of his own floor.
local function stand(self,on)
	local h=self.him
	local k=h.size
	swell(self,k)
	for name,joint in h.out do h.frames[name]=on*(joint.Rotation+joint.Position*k) end
	h.rig:apply(h.frames)
end
-- One frame of him going about on it. z is how far along he has got, and attend is a place
-- in that same floor's frame.
local function move(self,dt,mode,z,pace,attend)
	local h=self.him
	h.clock+=dt
	local s=h.state
	if s.mode~=mode then s.mode,s.began=mode,h.clock end
	s.cframe,s.pace,s.attend,s.serial=C(0,1.6,z or 0),pace,attend,0
	h.motion.reduced=calm(self)
	local out=h.motion:step(dt,s,h.clock)
	for name,joint in out do h.out[name]=joint end
	return h.out
end
-- One hand and nothing else. The palm is flat on the origin, its fingers go along -Z and its
-- back is up. curl is one number, or five of them, from the thumb.
local function hand(self,side,curl,hook,spread)
	local h=self.him
	local arm=h.Pose.arms[side]
	local out=h.out
	local index=h.Skeleton.index
	out[arm.names.hand]=arm.palm
	out[arm.names.fore]=arm.palm*C(index[arm.names.fore].at-index[arm.names.hand].at)
	for j,d in arm.digits do
		local c=if type(curl)=="table" then curl[j] else curl
		local first,second=-c,-c-hook
		if j==1 then first*=.55 second=first-hook*.6 end
		local turn=C(d.at)*A(0,d.yaw*spread,0)
		out[d.a]=turn*A(first,0,0)*d.bind
		out[d.b]=turn*C(0,d.near*sin(first),-d.near*cos(first))*A(second,0,0)*d.bind
	end
end
local function leave(self)
	if not self.him then return end
	reveal(self,nil)
	self.him.motion:reset()
	self.him.state.mode=nil
end
-- Standing on something, facing along it. up is out of what he is on.
local function plane(self,at,up,ahead)
	return self.rules.Base*CFrame.fromMatrix(at,ahead:Cross(up),up,-ahead)
end

-- Coming and going --------------------------------------------------------------------------------
function Haunt.new(ctx)
	local shared=ctx.shared
	local function open(name)
		local module=shared and shared:FindFirstChild(name)
		return module and require(module) or nil
	end
	local self=setmetatable({ctx=ctx,rules=open("ClimbRules"),omens=open("ClimbOmens"),clock=0,far=0,pieces={},todo={},requests={},
		spent={},faults={},now={},list={},nextList=0,wall={},eye=V(0,5,9),look=V(0,0,-1),lamps={}},Haunt)
	if self.rules and self.omens then ctx.climbHaunt=self else self.rules=nil end
	return self
end

-- One thing that goes wrong is one thing nobody sees.
local function try(self,name,work,...)
	if (self.faults[name] or 0)>=2 then return end
	local fine,why=pcall(work,self,...)
	if fine then return end
	self.faults[name]=(self.faults[name] or 0)+1
	if self.faults[name]==1 then warn("[BLACKOUT] ClimbHaunt / "..name.." / "..tostring(why)) end
end

local function lamp(self,name,color,range)
	local p=bit(self.folder,name,V(.1,.1,.1),AWAY,TAR)
	p.Transparency=1
	local l=Instance.new("PointLight")
	l.Name,l.Color,l.Range,l.Brightness,l.Shadows,l.Enabled="Lamp",color,range,0,false,false
	l.Parent=p
	return {part=p,lamp=l}
end

-- Told once that it is going to be wanted, and then a little of it every frame on the way
-- to the lift. In the black there is time for the rest.
local function make(self)
	if self.folder then return end
	local folder=Instance.new("Folder")
	folder.Name="BlackoutClimbHaunt"
	self.folder=folder
	self.handheld=self.ctx.mode~=nil and self.ctx.mode()=="Touch"
	local function later(work) table.insert(self.todo,work) end
	-- By what goes by, and one for him.
	self.lamps={lamp(self,"By it",SICK,9.5),lamp(self,"By it",SICK,9.5)}
	self.portraitLamp=lamp(self,"By it",SICK,9.5)
	self.glint=lamp(self,"On him",SICK,4)
	local breath=bit(folder,"Breath",V(.3,.3,.3),AWAY,TAR)
	breath.Transparency=1
	local e=Instance.new("ParticleEmitter")
	e.Name="Breath"
	e.Enabled,e.Rate=false,0
	e.Texture="rbxasset://textures/particles/smoke_main.dds"
	e.Color=ColorSequence.new(WHITE)
	e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.14),NumberSequenceKeypoint.new(1,1.25)})
	e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.62),NumberSequenceKeypoint.new(.35,.8),NumberSequenceKeypoint.new(1,1)})
	e.Lifetime,e.Speed=NumberRange.new(.9,1.7),NumberRange.new(1.2,2.6)
	e.SpreadAngle=Vector2.new(17,17)
	e.Acceleration,e.Drag=V(0,.5,0),1.8
	e.EmissionDirection=Enum.NormalId.Front
	e.LightInfluence=1
	e.Parent=breath
	self.breath={part=breath,puff=e}
	self.dead,self.own={},{}
	later(function() summon(self) end)
	for _,row in {{1},{2,true},{3},{3}} do later(function() table.insert(self.dead,dead(self,row[1],nil,row[2])) end) end
	local pools={Palm={},Smear={},Tar={},Boots={},Place={}}
	self.pools=pools
	for i=1,10 do later(function() pools.Palm[i]=piece(self,"Palm"..(i-1)%3+1,function() return plain.Palm((i-1)%3+1) end,"Middle") end) end
	for i=1,6 do later(function() pools.Smear[i]=piece(self,"Smear"..(i-1)%2+1,function() return plain.Smear((i-1)%2+1) end,"Middle") end) end
	for i=1,4 do later(function() pools.Tar[i]=piece(self,"Tar"..i,function() return plain.Tar(i) end) end) end
	for i=1,2 do later(function() pools.Place[i]=piece(self,nil,plain.Place) end) end
	later(function() pools.Boots[1]=piece(self,"Boots",function() return cut(self,"Boots",{-1,1},"boot") end,"Floor") end)
	later(function() self.glove=piece(self,"Glove",function() return cut(self,"Glove",{1},"hand") end,"Floor") end)
	later(function() self.extra=piece(self,nil,function() return suit(self,(self.ctx.me and self.ctx.me.slot) or 1,{}) end) end)
	-- The holes he leaves. Four points, and the edges of them turned in.
	self.torn={}
	for name,at in self.omens.Holes do
		later(function()
			local m=model("Torn")
			for f=1,4 do
				local x,z=(f-2.5)*.56,.16*cos(f*2.3)
				blot(m,"Hole",V(.44,.05,.5),C(x,0,z)*A(0,f*.4,0),RGB(3,3,3))
				-- What was over it has been turned down round the edge, and no two of them alike.
				for e2=0,4 do
					local a=e2*pi*.4+f*.7
					local long=.2+.13*((f*3+e2*2)%4)/3
					local w=Instance.new("WedgePart")
					w.Name,w.Size,w.Color,w.Material="Edge",V(.02,long,.2),RGB(58,62,60),M.Metal
					w.Anchored,w.CanCollide,w.CanTouch,w.CanQuery,w.CastShadow=true,false,false,false,false
					w.CFrame=C(x+cos(a)*.21,-long*.42,z+sin(a)*.23)*A(0,-a,0)*A(0,0,.35+.25*sin(e2*3+f))*A(pi,0,0)
					w.Parent=m
				end
			end
			self.torn[name]={piece=piece(self,nil,function() return done(m) end),at=at}
		end)
	end
	self.drops={}
	for i=1,6 do
		self.drops[i]={part=bit(nil,"Drop",V(.5,.045,.045),AWAY,TAR,nil,S.Cylinder),splash=blot(nil,"Splash",V(.5,.02,.5),AWAY,TAR),at=-99}
	end
	self.tally,self.printed={},{}
	-- The stuck floor.
	later(function()
		self.rail=model("Rail")
		self.suits={}
		for _,run in self.omens.Suits do
			for _,side in {-1,1} do
				local x,z0,z1=run[1]+side*self.omens.Rail.aside,run[2],run[3]
				rope(self.rail,V(x,self.omens.Rail.high+.06,z0+2*(if z0>z1 then 1 else -1)),V(x,self.omens.Rail.high+.06,z1),.11,STEEL,M.Metal)
			end
		end
		-- Suspend the lower rails beneath the existing steelwork.
		local y=self.omens.Rail.high+.06
		rope(self.rail,V(-11,y,-92),V(11,y,-92),.11,STEEL,M.Metal)
		for _,row in self.omens.rail() do
			rope(self.rail,row.at,row.at+V(0,2.4,0),.045,STEEL,M.Metal)
		end
		self.rail.WorldPivot=C()
		self.rail:PivotTo(self.rules.Base)
	end)
	for i,row in self.omens.rail() do
		later(function()
			local k=(i-1)%3+1
			table.insert(self.suits,{at=row.at,lane=row.lane,yaw=0,x=0,z=0,vx=0,vz=0,index=i,
				piece=piece(self,"SuitHung"..k,function() return suit(self,k,{hung=true,thin=true}) end)})
		end)
	end
	later(function()
		-- The last of them, at the lever. ClimbModels has him if he has been made.
		local shelf=library(self)
		self.last=piece(self,nil,function() return suit(self,4,{kneel=true}) end)
		if shelf and shelf.when then
			waitFor(self,shelf,"DayShift4",function(clone)
				if clone then clone:Destroy() end
				if self.gone then return end
				stow(self.last)
				self.last=nil
			end)
		end
	end)
	later(function() self.standing=piece(self,nil,function() return suit(self,4,{}) end) end)
	later(function()
		self.hose={parts={},points={},length=0}
		local list=self.omens.Hose
		local function at(t)
			local i=clamp(floor(t),1,#list-1)
			local u=t-i
			local a,b,c,d=list[max(1,i-1)],list[i],list[i+1],list[min(#list,i+2)]
			return .5*((2*b)+(c-a)*u+(2*a-5*b+4*c-d)*u*u+(3*b-a-3*c+d)*u*u*u)
		end
		local last
		for i=0,(#list-1)*8 do
			local p=at(1+i/8)
			if last then self.hose.length+=(p-last).Magnitude end
			table.insert(self.hose.points,{p=p,s=self.hose.length})
			last=p
		end
		self.hose.model=model("Hose")
		for i=1,26 do
			self.hose.parts[i]=bit(self.hose.model,"Hose",V(1.36,.26,.26),AWAY,RUBBER,M.Rubber,S.Cylinder)
			self.hose.parts[i].Reflectance=.1
		end
	end)
	-- The morning.
	self.row={}
	for i=1,#self.omens.Boots do later(function() self.row[i]=piece(self,"Boots",function() return cut(self,"Boots",{-1,1},"boot") end,"Floor") end) end
	later(function()
		-- Each pair stands in what has run out of it. And barefoot out of all four of them, in
		-- between whoever is coming out, back over the sill and into the lift.
		local m=model("Wet feet")
		local wet,edge=RGB(17,18,18),RGB(96,110,110)
		for n,boots in self.omens.Boots do
			local ring=boots*FLAT
			blot(m,"Rim",V(2.05+.1*(n%2),.012,1.85),C(ring+V(.06,.034,-.05)),edge).Transparency=.45
			blot(m,"Ring",V(1.9+.1*(n%2),.014,1.7),C(ring+V(.06,.037,-.05)),wet).Reflectance=.16
			local from,to=ring+V(0,0,1.25),V(boots.X*.42,0,3.4)
			local way=(to-from).Unit
			local across=V(-way.Z,0,way.X)
			for i=0,7 do
				local side=if (i+n)%2==0 then 1 else -1
				local at=from:Lerp(to,i/7)+across*side*.26
				-- Up onto the brass, and the plate behind it.
				at+=UP*(if at.Z>-.3 then .112 else .045)
				local cf=CFrame.lookAt(at,at+way)
				blot(m,"Ball",V(.34,.012,.34),cf*C(0,0,-.26),wet).Reflectance=.12
				blot(m,"Heel",V(.25,.012,.3),cf*C(0,0,.28),wet).Reflectance=.12
				for t=0,2 do blot(m,"Toe",V(.11,.012,.13),cf*C(side*(-.12+.11*t),0,-.5+.025*t),wet) end
			end
		end
		self.feet=piece(self,nil,function() return done(m) end)
	end)
	later(function()
		-- Over the gate, on the outside, for whoever is out there to see what it is doing.
		local m=model("Dial")
		bit(m,"Case",V(.16,2.1,2.1),C()*A(0,pi*.5,0),RGB(40,44,44),M.Metal,S.Cylinder)
		bit(m,"Face",V(.05,1.84,1.84),C(0,0,-.08)*A(0,pi*.5,0),RGB(196,189,158),nil,S.Cylinder)
		for i=0,10 do
			local a=rad(165-15*i)
			bit(m,"Mark",V(.05,if i%5==0 then .26 else .15,.02),C(-cos(a)*.74,sin(a)*.74,-.11)*A(0,0,a-pi*.5),RGB(34,34,32))
		end
		self.dial=piece(self,nil,function() return done(m) end)
		local n=model("Hand")
		bit(n,"Blade",V(.07,.78,.03),C(0,.3,0),RGB(176,32,20))
		blot(n,"Pin",V(.2,.2,.08),C(),RGB(60,50,40),M.Metal)
		self.needle=piece(self,nil,function() return done(n) end)
		self.reading=lamp(self,"On the dial",RGB(255,190,112),5)
	end)
end
local function work(self,count)
	for _=1,count do
		local it=table.remove(self.todo,1)
		if not it then return end
		try(self,"make",it)
	end
end

local function read(self)
	local ctx,now=self.ctx,self.now
	local share=ctx.climb
	local scene=ctx.world:FindFirstChild("Scenery")
	local set=self.model
	if not set or set.Parent~=scene or set.Parent==nil then
		set=scene and scene:FindFirstChild("Climb")
		self.model=set
	end
	local function mark(name,other)
		local v=set and set:GetAttribute(name)
		return if v~=nil then v else other
	end
	now.on=share~=nil and share.on==true
	now.stage=share and share.stage
	now.next=mark("Next","")
	now.front=mark("Front","Shaft")
	now.portraitAt=mark("PortraitAt",false)
	now.lamps=share and share.lamps or mark("Lamps","On")
	now.height=tonumber(mark("Height",0)) or 0
	now.at=mark("At","")
	now.broken=mark("Broken","")
	now.band=mark("Band",1)
	now.pace=share and share.pace or 0
	local pretend=ctx.world:GetAttribute("ClimbTry")
	now.tries=if type(pretend)=="number" then pretend else share and share.tries or 0
	return now
end
local function broken(self,name) return string.find(" "..self.now.broken.." "," "..name.." ",1,true)~=nil end

-- Everybody who is on their feet, in the frame of the car.
local function people(self)
	if self.clock<self.nextList then return self.list end
	self.nextList=self.clock+1/15
	local ctx=self.ctx
	local list={}
	local players=game:GetService("Players")
	for _,row in ctx.state.crew do
		if row.life~="Up" or row.connected==false then continue end
		local mine=ctx.me~=nil and row.slot==ctx.me.slot
		local player=if mine then ctx.player elseif row.userId and players.GetPlayerByUserId then players:GetPlayerByUserId(row.userId) else nil
		local body=player and player.Character
		local root=body and body:FindFirstChild("HumanoidRootPart")
		if root then table.insert(list,{slot=row.slot,mine=mine,at=self.rules.Base:PointToObjectSpace(root.CFrame.Position)}) end
	end
	self.list=list
	return list
end
local function looking(self,at)
	local d=at-self.eye
	local far=d.Magnitude
	return if far<.05 then 0 else math.deg(math.acos(clamp(d.Unit:Dot(self.look),-1,1))),far
end

-- The wall outside ---------------------------------------------------------------------------------
-- Everything on it is so high up a shaft that is not going anywhere. far is how far they
-- are up it. They are at every tube, because that is the only light there is.
local function free(list,want)
	for _,p in list do if not p.busy and (not want or want(p)) then return p end end
	return nil
end
local takedown
local function hangup(self,row,k,height)
	local item={row=row,k=k,put={},h=height or k*REACH}
	local pools=self.pools
	-- There are only so many of them. Whoever is furthest under the lift is wanted up here.
	local spare=0
	for _,d in if row.mark then self.own else self.dead do if not d.busy then spare+=1 end end
	if row.kind=="Dead" and spare<(row.many or 1) then
		for i=#self.wall,1,-1 do
			if self.wall[i].row.kind=="Dead" and not self.wall[i].near then takedown(table.remove(self.wall,i)) end
		end
	end
	local h=item.h
	local out=A(0,pi,0)
	local function use(list,cf,want)
		local p=free(list,want)
		if not p then return nil end
		p.busy=true
		table.insert(item.put,{p=p,cf=cf})
		return p
	end
	local x=row.x
	if row.kind=="Palms" then
		for i=0,4 do
			local side=if i%2==0 then 1 else -1
			use(pools.Palm,C(x+side*.78+.2*sin(k+i*2),h+TUBE-3+i*2.5,FACE)*out*A(0,0,side*.18+.1*sin(i*3+k)))
		end
	elseif row.kind=="Smear" then
		local tall=max(4,if pools.Smear[1] and pools.Smear[1].real then pools.Smear[1].tall*.94 else SMEAR*.94)
		for i=0,2 do use(pools.Smear,C(x+.16*sin(k*2+i),h+TUBE-7+i*tall,FACE)*out) end
		use(pools.Palm,C(x+.3,h+TUBE-8+3*tall,FACE)*out*A(0,0,.2))
	elseif row.kind=="Strands" then
		use(pools.Tar,C(-6.6,h+TUBE+2.6,-3.1)*out)
		use(pools.Tar,C(-5.4,h+TUBE+.4,-3.2)*out*A(0,0,.5))
	elseif row.kind=="Boots" then
		-- On the sill of a landing nobody has opened, and the toes are over the edge of it.
		use(pools.Boots,C(-1.3,h+.25,-3.08)*out)
		use(pools.Tar,C(-1.3,h+9,-3.3)*out)
	elseif row.kind=="Place" then
		use(pools.Place,C(x,h+TUBE+5,FACE)*out)
	elseif row.kind=="Dead" then
		local many=row.many or 1
		for i=1,many do
			local at=if many>1 then V((i-(many+1)*.5)*2.05,h+TUBE+4.6+.7*sin(i*4),FACE+.1) else V(x,h+TUBE+4.4,if row.near then -2.2 else FACE+.1)
			-- By the feet it is the soles that are at the top.
			local cf=C(at)*(if row.back then C(0,0,.95) else out)*(if row.up then A(0,0,pi)*C(0,TALL,0) else C())
			local list=if row.mark then self.own else self.dead
			local d=use(list,cf,function(d) return if row.lift then d.which==3 elseif row.reach then d.which==2 else d.which~=3 end) or use(list,cf)
			if d then d.lift,d.shown,d.turn=0,-1,0 end
		end
		if many==1 then use(pools.Tar,C(x+.5,h+TUBE+5.4,-3.3)*out) end
	end
	item.lamp=if row.lift and self.plan.try==0 and self.now.stage=="Roof" then self.portraitLamp
		elseif row.kind=="Palms" or row.kind=="Smear" or row.kind=="Strands" then nil else free(self.lamps)
	if item.lamp then item.lamp.busy=true end
	return item
end
function takedown(item)
	for _,row in item.put do
		row.p.busy=nil
		if row.p.body then bury(row.p) else stow(row.p) end
	end
	if item.lamp then item.lamp.busy=nil glow(item.lamp.lamp,0) end
end
local function clear(self)
	for _,item in self.wall do takedown(item) end
	table.clear(self.wall)
	for _,list in self.pools or {} do for _,p in list do p.busy=nil stow(p) end end
	for _,d in self.dead or {} do d.busy=nil bury(d) end
	for _,d in self.own or {} do d.busy=nil bury(d) end
end
local ALONG={Roof=true,Pull=true,Rise=true,Fall=true}
local function shaft(self,dt)
	local now=self.now
	local share=self.ctx.climb
	self.far=if share.gone then share.gone else self.far+(share.pace or 0)*dt
	local gone=self.far
	local open=now.front=="Shaft" or now.front=="Halt" and now.stage=="Rise"
	if not open or not ALONG[now.stage] then
		if self.wall[1] and not open then clear(self) end
		if not open then self.passed=nil end
		return
	end
	-- He is in the gate for the first half of the last of it, and nobody looks past that.
	local wanted=now.stage=="Roof" or now.stage=="Pull" and self.dived~=nil
	local first=now.stage=="Roof" and self.plan.try==0
	local k=floor((gone+AHEAD-TUBE)/REACH)
	if not self.passed then self.passed=k end
	if wanted and not self.todo[1] then
		while self.passed<k do
			self.passed+=1
			-- Nothing is ever put up where it can be seen being put up.
			local high=self.passed*REACH+TUBE-gone>19
			local row=high and self.omens.wall(self.plan,now.stage,now.height,self.passed,self.seen)
			if row and not (first and row.kind=="Dead") then
				self.seen[row.kind]=(self.seen[row.kind] or 0)+(row.many or 1)
				table.insert(self.wall,hangup(self,row,self.passed))
			end
		end
	end
	-- Hang the first two by progress, independent of where the shaft seams
	-- fall after a brake slip. The third comes over the gate as the last repair takes hold.
	if first and not self.todo[1] and not self.portrait then
		local count=self.seen.Dead or 0
		-- The timestamp remains after the lamp goes out. A fresh client must
		-- never queue the two bowed rows again or start an expired pass.
		if now.portraitAt then
			count=2
			self.seen.Dead=count
		end
		local passing=share.approach or share.portrait
		if (count<2 and now.height>=self.rules.Portrait.Height-.035*(2-count)) or (count==2 and passing) then
			-- Deal these three lanes by their order in the pass. Shaft travel
			-- starts over on reconnect, but the same night keeps the same deal.
			local row=self.omens.wall(self.plan,"Roof",.46,count,self.seen)
			local y=if row.lift then 2+self.rules.Portrait.Speed*(share.approach or 0) else AHEAD
			local item=hangup(self,row,k,gone-TUBE+y)
			self.seen.Dead=count+1
			table.insert(self.wall,item)
			if row.lift then self.portrait=item end
		end
	end
	for i=#self.wall,1,-1 do
		local item=self.wall[i]
		local y=item.h+TUBE-gone
		if y<-BEHIND then
			takedown(item)
			table.remove(self.wall,i)
			continue
		end
		local seen=y>-14 and y<30
		if seen or item.near then
			-- It lifts it as it goes by. If they have stopped there it has all the time there is.
			local up=item.row.lift and clamp((15-(y+4.4))/9,0,1) or 0
			if now.stage=="Roof" and self.plan.try==0 and item.row.lift then
				up=if self.portrait==item and not share.approach then between(self.rules.Portrait.Hold-(share.portrait or 0),.3,2.2) else 0
			end
			for _,row in item.put do
				local cf=self.rules.Base*C(0,-gone,0)*row.cf
				if row.p.body then
					local d=row.p
					if item.row.lift then
						if self.plan.try~=0 and abs(now.pace)<3 and y>-3 and y<12 then up=max(up,min(1,d.lift+dt*.45)) end
						d.lift=max(d.lift,smooth(up))
						local to=self.eye-(row.cf.Position-V(0,gone,0))
						d.turn=clamp(math.atan2(to.X,max(1,to.Z)),-.7,.7)*(if item.row.up then -1 else 1)
					end
					lay(self,d,cf)
				else put(self,row.p,cf) end
			end
		end
		item.near=seen
		if item.lamp then
			local x=if item.row.many then 0 else item.row.x
			item.lamp.part.CFrame=self.rules.Base*C(clamp(x+(if x>1 then -2 else 2),-6,6),y+(if item.row.kind=="Boots" then -8 else 3.4),-1.75)
			glow(item.lamp.lamp,(if self.portrait==item then 3 elseif item.row.many then 2.4 else 1.5)*gain(self)*between(y,-12,-6)*(1-between(y,15,24)))
		end
	end
end

-- Four of them can still say something, once each in a night. It is said while they are
-- level with the gate, and only when nobody is needed anywhere: one in a try on the way
-- up the roof, whoever is left when it is by hand, and near the top the last of them, and
-- after her nobody. Voice has how quiet it is. If the recordings are not there, or
-- somebody is talking, nothing is said, and the next one along may. There are only a few
-- seconds near the top, and she is the one that nobody is to miss: at SURE it is whoever is
-- nearest, wherever they have got to, and if that is nobody it comes out of the dark.
local FAINT={"wall_reyes","wall_pike","wall_hollis"}
local LASTLY,TOP,SURE="wall_dee",.62,.75
local function mouthOf(self,row) return self.rules.Base*C(0,-self.far,0)*row.cf*V(0,-.6,-.3) end
local function murmur(self)
	local voice,now,spent=self.ctx.voice,self.now,self.spent
	if not voice or not voice.whisper then return end
	local on=self.murmurs
	if on then
		-- It goes down past them with whoever it is.
		if not voice:whisper(on.id,mouthOf(self,on.row)) then self.murmurs=nil end
		return
	end
	if spent[LASTLY] then return end
	local id
	if now.stage=="Pull" and self.dived and now.height>=TOP then id=LASTLY
	elseif now.stage=="Pull" and self.dived or now.stage=="Roof" and not self.murmured and now.broken=="" and not self.warned then
		for _,name in FAINT do if not spent[name] then id=name break end end
	end
	if not id then return end
	local sure=id==LASTLY and now.height>=SURE
	local best,off
	for _,item in self.wall do
		if item.row.kind~="Dead" or item.row.back then continue end
		local row=item.put[1]
		local y=row and row.p.body and abs(row.cf.Position.Y-self.far-10)
		if y and y<(if sure then 20 else 5) and (not off or y<off) then best,off=row,y end
	end
	best=best or sure and {cf=C(-2,self.far+8,-3.2)}
	if best and voice:whisper(id,mouthOf(self,best)) then
		if best.p and not best.p.mark then
			best.p.patch=namePatch(self,id)
		end
		spent[id],self.murmured=true,true
		self.murmurs={id=id,row=best}
	end
end

-- He goes by ----------------------------------------------------------------------------------------
-- It threw him off, and three seconds later there is something on the roof. This is what
-- there is between those two.
local passes={}
function passes.Past(self,t)
	return -8+22*(t-BY),"Chase",24
end
function passes.Carries(self,t) return -8+20*(t-BY),"Chase",18 end
-- Level with them, he stops. He turns his head. Then he goes on.
function passes.Stops(self,t)
	local u=t-BY
	if u<.55 then return -8+13.4*(1-(1-u/.55)^2),if u<.4 then "Chase" else "Investigate",22*(1-u/.55) end
	if u<1 then return 5.4,"Investigate",0 end
	return 5.4+34*(u-1)+30*(u-1)^2,"Chase",24
end
passes.Slots=passes.Past
local function passing(self,dt)
	local now=self.now
	local p=self.pass
	if not p then return end
	if self.showing then p.t+=dt else p.t=self.since end
	local t=p.t
	if now.stage~="Rise" and not self.showing or t>GONE then
		if p.on then leave(self) end
		if p.dead then p.dead.busy=nil bury(p.dead) end
		self.pass=nil
		glow(self.glint.lamp,0)
		return
	end
	if t<BY then return end
	local way=passes[p.way]
	if way and not summon(self) then way=nil end
	if not p.on then
		p.on=true
		say(self,"climbing",p.way,p.side)
		p.z=0
		if p.way=="Carries" then
			self.spent.Carries=true
			p.dead=self.dead[1]
			if p.dead then p.dead.busy=true end
		end
		if way then self.him.motion:reset() end
	end
	if not way then return end
	local y,mode,pace=way(self,t)
	local on
	if p.way=="Slots" then on=plane(self,V(p.side*11.9,y+2.4,p.side*2.9+7.55),V(-p.side,0,0),UP)
	else on=plane(self,V(p.side*1.5,y,FACE-.02),V(0,0,1),UP) end
	p.z-=pace*dt
	reveal(self,"All")
	move(self,dt,mode,p.z,pace,on:PointToObjectSpace(self.rules.Base*self.eye)/self.him.size+V(0,0,p.z))
	-- He is so far along a floor that is not moving. The wall is put under where he is.
	stand(self,on*C(0,0,-p.z*self.him.size))
	if p.dead then
		-- By the ankle, and the rest of them after it.
		lay(self,p.dead,self.rules.Base*C(p.side*1.5+.7,y-1.7,-3.2)*A(0,pi+.5*sin(t*5),0)*A(0,0,pi+.2*sin(t*7))*C(0,TALL,0))
	end
	self.glint.part.CFrame=self.rules.Base*(if p.way=="Slots" then C(p.side*10.6,y+4,p.side*2.9+7.55) else C(p.side*-1.2,y+2.4,-.9))
	self.glint.lamp.Range=9
	glow(self.glint.lamp,1.7*gain(self)*between(y,-7,-2)*(1-between(y,12,17)))
end

-- Over their heads --------------------------------------------------------------------------------------
-- Four points, and then four fingers. They have as long as the warning lasts, and what they
-- come through over is what he is going to break.
local function claws(self,dt)
	local c=self.claw
	if not c then return end
	c.t+=dt
	local t=c.t
	local hole=c.at
	-- He has thought better of it, or nobody has been told what became of it.
	if t>c.long+.7 and not c.out then c.out=0 end
	if c.out then
		c.out+=dt
		if c.out>.22 then
			self.claw=nil
			leave(self)
			glow(self.glint.lamp,0)
			return
		end
	end
	local k=clamp(t/c.long,0,1)
	-- Slow, in three goes, and a stop after each. It is steel.
	local deep=.34*between(k,.06,.22)+.38*between(k,.32,.50)+.28*between(k,.58,.74)
	local shut=between(k,.78,.97)
	local strain=if calm(self) then 0 else .02*sin(t*31)*between(k,.05,.7)*(1-shut)
	local lift=2*(1-deep)-5.2*deep*(1-clamp((c.out or 0)/.22,0,1))
	local gone=clamp((c.out or 0)/.22,0,1)
	-- It is let go of when it has gone, and pulled out the way it came.
	if c.hit then lift-=.3*between(t-c.hit,0,.05) end
	lift+=2.6*gone*gone
	local curls=c.curls
	for j=1,5 do curls[j]=.10+.1*deep+.55*shut+.10*sin(t*2.3+j*1.9)*(1-shut)*deep end
	local which=if c.style=="Both" then "Hands" else "HandR"
	if c.style=="Finger" then
		-- Only the one, and it is feeling for something.
		for j=1,5 do if j~=2 then curls[j]=1.9 end end
		curls[2]=.15+.35*sin(t*3.1)*deep
	end
	local torn=self.torn[c.name]
	if deep>.12 and torn and not torn.shown then
		torn.shown=true
		-- The plate itself, if whoever has the models can change one for another.
		local shelf=library(self)
		local fine,did=false,nil
		if shelf and shelf.swap then fine,did=pcall(shelf.swap,self.omens.Plates[c.name],"RoofPlateD") end
		if not (fine and did) then put(self,torn.piece,self.rules.Base*C(torn.at)*c.turn) end
		local light=self.ctx.climbLight
		if light and light.hole then light:hole(self.rules.Base*torn.at,.3) end
	end
	if not summon(self) then return end
	reveal(self,which)
	-- They are nearer than anybody would like, and they look it.
	local size=1.42
	for _,side in if which=="Hands" then {1,-1} else {1} do
		hand(self,side,curls,.30+.55*shut,1.45)
		local apart=if which=="Hands" then side*.95 else 0
		-- Hanging straight down, with the backs of them to the wall. Where the knuckles are is
		-- where the hole is.
		local at=C(hole.X+strain,hole.Y+.6+lift,hole.Z+apart)*c.turn*A(-pi*.5,0,0)
		local arm=self.him.Pose.arms[side]
		local function seat(name) self.him.frames[name]=self.rules.Base*at*(self.him.out[name].Rotation+self.him.out[name].Position*size) end
		seat(arm.names.hand)
		seat(arm.names.fore)
		for _,d in arm.digits do seat(d.a) seat(d.b) end
	end
	swell(self,size)
	self.him.rig:apply(self.him.frames)
	self.glint.part.CFrame=self.rules.Base*C(hole.X*.82,hole.Y-1.6,hole.Z+.9)
	self.glint.lamp.Range=12
	glow(self.glint.lamp,3*gain(self)*deep*(1-gone))
end
local TURNS={ClimbBrakeL=A(0,pi*.5,0),ClimbBrakeR=A(0,-pi*.5,0),ClimbBreaker=A(0,pi,0)}
local function begin(self,name,style,long)
	local at=self.omens.Holes[name]
	if not at then return end
	if self.beat then self:rest() end
	self.claw={name=name,style=style,t=0,long=long,at=at,turn=TURNS[name] or C(),curls={}}
	say(self,"plate",self.rules.Base*at,long)
end

-- For one person at a time ----------------------------------------------------------------------------------
-- can() is whether there is anywhere for it now. run() is true when it is over. Whatever he
-- is in goes as soon as he has somewhere else to be.
local beats={}
local SIDE={ClimbBrakeL=-1,ClimbBangL=-1,ClimbBrakeR=1,ClimbBangR=1}
-- He has stopped, and is listening to them run about.
local function idle(self)
	return self.clock-(self.stepAt or -9)>.4 and not self.warned and not self.claw and self.now.at~="" and not broken(self,"ClimbHatch")
end
-- A face in one of the slots on the far side from them, upside down.
beats.Eye={}
function beats.Eye.can(self,forced)
	local side=SIDE[self.now.at]
	if forced then side=if self.eye.X>0 then -1 else 1 elseif not side or not idle(self) then return nil end
	for i=0,#self.omens.Slots-1 do
		local z=self.omens.Slots[(self.plan.eye+i-1)%#self.omens.Slots+1]
		local at=V(side*11,11,z)
		local off,far=looking(self,at)
		if off>7 and off<46 and far>5.5 then return {side=side,z=z,at=at} end
	end
	return nil
end
function beats.Eye.run(self,b,dt)
	local t=b.t
	if not summon(self) then return true end
	local on=self.rules.Base
	if not b.out then
		local off=looking(self,b.at)
		b.caught=if off<6 then (b.caught or 0)+dt else 0
		if off<30 then b.seen=true end
		-- Looked straight at, or wanted somewhere. Up, and there is a slot with nothing in it.
		if b.caught>.28 or t>4.2 or not b.forced and not idle(self) then b.out=0 end
	else b.out+=dt end
	if b.out and b.out>.14 then return true end
	local down=between(t,0,.4)*(1-(b.out or 0)/.14)
	local z=b.z+clamp((self.eye.Z-b.z)*.12,-.55,.55)*between(t,.5,1.8)
	local at=V(b.side*10.92,11.3+1.7*(1-down),z)
	b.at=V(b.side*10.4,11,z)
	reveal(self,"Head")
	local h=self.him
	swell(self,h.size)
	-- Square to the slot, or no more than an eye of it would be in there, and then round to
	-- whoever it is by as much as a neck goes.
	local toward=clamp((self.eye.Z-z)*.05,-.45,.45)*between(t,.45,1.2)
	local face=on*CFrame.lookAt(at,at+V(-b.side,-.30,toward+.10*sin(t*.9)),-UP)
	local index=h.Skeleton.index
	for _,name in {"Head","Neck2","Neck1","Chest"} do h.frames[name]=face*C((index[name].at-index.Head.at)*h.size) end
	h.frames.Jaw=face*C((index.Jaw.at-index.Head.at)*h.size)*A(-.35-.35*between(t,1.2,2.6),0,.05)
	-- One hand has hold of the edge of it, by the ends of the fingers.
	hand(self,1,{.5,.62+.1*sin(t*1.3),.7,.72,.66+.1*sin(t*1.1)},.85,1.3)
	local grip=on*C(b.side*(10.86+.4*(1-down)),10.72+1.5*(1-down),z+(if b.side>0 then -.95 else .95))*CFrame.fromMatrix(O,V(b.side,0,0):Cross(UP)*-1,UP,V(b.side,0,0))
	local arm=h.Pose.arms[1]
	local function seat(name) h.frames[name]=grip*(h.out[name].Rotation+h.out[name].Position*h.size) end
	seat(arm.names.hand)
	seat(arm.names.fore)
	for _,d in arm.digits do seat(d.a) seat(d.b) end
	h.rig:apply(h.frames)
	self.glint.part.CFrame=on*C(b.side*9.95,10.55,z+(if b.side>0 then .7 else -.7))
	self.glint.lamp.Range=3.2
	glow(self.glint.lamp,2.2*gain(self)*down)
	return false
end
-- A hand laid flat on the outside of the gate, opposite whoever is nearest to it.
beats.Palm={}
function beats.Palm.can(self,forced)
	if not forced and not idle(self) then return nil end
	local best,range
	for _,p in people(self) do if p.at.Z>.5 and p.at.Z<18 and (not range or p.at.Z<range) then best,range=p,p.at.Z end end
	if not best then return nil end
	local x=clamp(best.at.X,-5.2,5.2)
	local off,far=looking(self,V(x,7.6,-.3))
	if not forced and (off>44 or far<2.6 or far>15) then return nil end
	return {x=x,slot=best.slot}
end
function beats.Palm.run(self,b,dt)
	local t=b.t
	if not summon(self) then return true end
	if not b.out then
		if looking(self,V(b.x,7.6,-.3))<40 then b.seen=true end
		if t>4 or not b.forced and not idle(self) then b.out=0 end
	else b.out+=dt end
	if b.out and b.out>.34 then return true end
	for _,p in people(self) do if p.slot==b.slot then b.to=clamp(p.at.X,-5.2,5.2) end end
	-- It goes with them, a little late, and it does not come off the steel to do it.
	if t>.6 and not calm(self) then b.x+=clamp((b.to or b.x)-b.x,-1,1)*min(1,dt*3.2) end
	local down=between(t,0,.3)*(1-between(b.out or 0,0,.3))
	reveal(self,"All")
	local on=plane(self,V(b.x-.95,13.1+1.6*(1-down),-.46),V(0,0,-1),-UP)
	local h=self.him
	local out=move(self,dt,"Investigate",0,0,on:PointToObjectSpace(self.rules.Base*self.eye)/h.size)
	local Pose=h.Pose
	-- That arm is taken off whatever it was doing and put where it is wanted, in his own frame.
	local palm=on:ToObjectSpace(self.rules.Base*C(b.x,8.15+2.6*(1-down),-.27-.5*(1-down)))
	palm=C(palm.Position/h.size)
	local flat=Pose.palm(palm.Position,V(.06*sin(t*.8),0,-1),UP)
	local shoulder=Pose.shoulder(out,1,.1,.2)
	Pose.arm(out,1,shoulder,flat,V(1,.5,.2),0,nil,.02+.04*sin(t*1.7),.10,1.5,0)
	stand(self,on)
	if t>.27 and not b.landed then
		b.landed=true
		say(self,"touch",self.rules.Base*V(b.x,7.6,-.3))
	end
	self.glint.part.CFrame=self.rules.Base*C(b.x+.9,6.4,-1.1)
	self.glint.lamp.Range=5
	glow(self.glint.lamp,1.1*gain(self)*down)
	return false
end
-- Only his breath, through the mesh, as high up as their own face is.
local function exhale(self,at,way,much)
	self.breath.part.CFrame=self.rules.Base*CFrame.lookAt(at,at+way)
	self.breath.puff:Emit(if calm(self) then math.ceil(much*.6) else much)
end
beats.Breath={}
function beats.Breath.can(self,forced)
	local e=self.eye
	if not forced and (not idle(self) or e.Z>8 or self.look.Z>-.4) then return nil end
	return {x=clamp(e.X+.5,-5.5,5.5)}
end
function beats.Breath.run(self,b,dt)
	if b.t>(b.next or .3) and (b.count or 0)<3 then
		b.count=(b.count or 0)+1
		b.next=b.t+2.3
		b.left=.8
		say(self,"breathe",self.rules.Base*V(b.x,5,-.4))
	end
	if b.left and b.left>0 then
		b.left-=dt
		if self.clock>=(b.puff or 0) then
			b.puff=self.clock+.09
			exhale(self,V(b.x,5+.1*sin(b.t),-.35),V(0,.05,1),3)
		end
		if looking(self,V(b.x,5,0))<40 then b.seen=true end
	end
	return b.t>6.4 or not b.forced and not idle(self)
end
-- There are five of them in here. Only while there is no light to count by.
beats.Extra={}
function beats.Extra.can(self,forced)
	if not self.extra then return nil end
	if not forced and (self.now.lamps~="Out" or not broken(self,"ClimbBreaker") or self.clock-(self.outAt or -9)<.3) then return nil end
	local list=self.omens.Corners
	for i=0,#list-1 do
		local at=list[(self.plan.corner+i-1)%#list+1]
		local off,far=looking(self,at+V(0,3.6,0))
		local room=true
		for _,p in people(self) do if ((p.at-at)*FLAT).Magnitude<3.6 then room=false end end
		if room and far>4.5 and off>9 and off<56 then return {at=at} end
	end
	return nil
end
function beats.Extra.run(self,b)
	-- With its face to the wall, and it is not quite still.
	local out=b.at*FLAT-V(0,0,9)
	local sway=if calm(self) then 0 else .02*sin(b.t*1.1)
	put(self,self.extra,self.rules.Base*CFrame.lookAt(b.at,b.at+V(out.X,0,out.Z*.35))*C(0,TALL+.08,.5)*A(0,0,sway))
	if looking(self,b.at+V(0,3.6,0))<34 then b.seen=true end
	if b.forced then return b.t>4 end
	-- The lamp has one false start before it takes. It is there in that, and not after.
	if self.now.lamps~="Out" then b.lit=(b.lit or 0)+self.dt return calm(self) or b.lit>.13 end
	return b.t>7
end
function beats.Extra.stop(self) stow(self.extra) end
-- From the seam over their head, down past the face. The second one does not miss.
beats.Drip={}
local function drop(self,at)
	local row=self.drops[1]
	for _,other in self.drops do if other.at<row.at then row=other end end
	row.at,row.from,row.landed=self.clock,at,nil
	row.part.Parent,row.splash.Parent=self.folder,nil
end
function beats.Drip.can(self,forced)
	if not forced and (self.still or 0)<1.7 then return nil end
	if self.eye.Y>9 or self.eye.Z<1 or self.eye.Z>17.4 then return nil end
	return {}
end
function beats.Drip.run(self,b)
	local e=self.eye
	local ahead=self.look*FLAT
	ahead=if ahead.Magnitude>.1 then ahead.Unit else V(0,0,-1)
	if not b.one and b.t>.1 then
		b.one=true
		drop(self,V(clamp(e.X+ahead.X*1.15,-9,9),11.7,clamp(e.Z+ahead.Z*1.15,.8,17.4)))
	elseif not b.two and b.t>1.9 then
		b.two=true
		say(self,"helmet")
		if ((e-b.from)*FLAT).Magnitude<2.5 then b.seen=true end
	elseif not b.three and b.t>2.5 then
		b.three=true
		drop(self,V(clamp(e.X+ahead.X*.7,-9,9),11.7,clamp(e.Z+ahead.Z*.7,.8,17.4)))
	end
	b.from=b.from or e
	return b.t>3.6
end
-- Their own trade, a long way down. It stops when they stop to listen.
beats.Voices={}
function beats.Voices.can(self) return if self.plan.wall=="Nobody" then nil else {} end
function beats.Voices.run(self,b)
	if not b.on then b.on=true b.seen=true say(self,"voices",self.plan.voice,self.plan.worse) end
	if b.t>1.2 and (self.still or 0)>1 then say(self,"unvoice") return true end
	return b.t>4.5
end
function Haunt:rest()
	local b=self.beat
	self.beat=nil
	if not b then return end
	if beats[b.id].stop then beats[b.id].stop(self,b) end
	if b.id=="Eye" or b.id=="Palm" then leave(self) glow(self.glint.lamp,0) end
end
local function start(self,id,b,forced)
	b.id,b.t,b.forced=id,0,forced
	self.beat=b
	-- Once in a try. The second time it is only a trick.
	if not forced and (id=="Eye" or id=="Extra") then self.had[id]=true end
	if self.him then self.him.motion:reset() self.him.state.mode=nil end
end
local function mine(self,dt)
	local b=self.beat
	if b then
		b.t+=dt
		local over=beats[b.id].run(self,b,dt)
		if over and self.beat==b then
			self:rest()
			self.nextBeat=self.clock+(REST-LESS*self.plan.worse)*(if b.seen then 1 else .4)
		end
		return
	end
	if self.now.stage~="Roof" or self.claw or self.clock<(self.nextBeat or 0) then return end
	local me=self.ctx.me
	if not me or me.life~="Up" or self.ctx.biteCamera or self.armed and self.clock<self.armed then return end
	-- Two of them need him, or the dark, to be just so, and that does not come round. Whoever
	-- has one of those near the top of their list has it when it can be had.
	for i=1,3 do
		local id=self.plan.mine[i]
		if (id=="Eye" or id=="Extra") and not self.had[id] then
			local found=beats[id].can(self)
			if found then
				start(self,id,found)
				return
			end
		end
	end
	local id=self.plan.mine[self.turnOf]
	local found=not self.had[id] and beats[id].can(self)
	if found then
		start(self,id,found)
		self.turnOf=self.turnOf%#self.plan.mine+1
		self.waited=nil
	else
		-- What cannot be had now is had another time. Nobody waits for it.
		self.waited=self.waited or self.clock
		if self.clock-self.waited>PATIENCE/3 then
			self.turnOf=self.turnOf%#self.plan.mine+1
			self.waited=nil
		end
	end
end
local function drips(self)
	for _,row in self.drops do
		if row.at<0 then continue end
		local t=self.clock-row.at
		local y=row.from.Y-34*t*t
		if y>.12 then
			row.part.CFrame=self.rules.Base*C(row.from.X,y,row.from.Z)*A(0,0,pi*.5)
		elseif not row.landed then
			row.landed=true
			row.part.Parent=nil
			row.splash.Parent=self.folder
			row.splash.CFrame=self.rules.Base*C(row.from.X,.095,row.from.Z)
			say(self,"tick",self.rules.Base*V(row.from.X,.1,row.from.Z))
		end
	end
end

-- What is different about the car ------------------------------------------------------------------------------
-- All of it is done in the black. Nobody ever sees anything arrive.
local function scratches(self,count)
	if self.drawnDeaths==count then return end
	self.drawnDeaths=count
	local t=self.omens.Tally
	-- Keep the same patch of wall even on a very long night.
	local density=math.max(1,math.ceil(math.sqrt(count/self.omens.Most)))
	local across=t.fives*density
	for i=1,count do
		local five,n=(i-1)//5,(i-1)%5
		local x=(five%across)*t.five+(if n<4 then n else 1.5)*t.step
		local at=t.at-V(x,(five//across)*t.row,0)/density
		local lean=.09*sin(i*7.7)
		local size=V(.028/density,t.tall*(if n<4 then .9+.16*sin(i*3.1) else 1.15)/density,.012)
		local cf=self.rules.Base*C(at)*A(0,0,if n<4 then lean else 1.02+lean)
		local p=self.tally[i]
		if p then p.Size,p.CFrame,p.Transparency=size,cf,0
		else self.tally[i]=bit(self.folder,"Scratch",size,cf,RGB(178,182,174),M.Metal) end
	end
	for i=count+1,#self.tally do self.tally[i].Transparency=1 end
end

local HELD=4
local function dress(self)
	local plan,omens=self.plan,self.omens
	local night=self.ctx.state and self.ctx.state.night
	scratches(self,if night and night.bay then night.bay.deaths else plan.tally)
	for i=1,#omens.Palms do
		local row=self.printed[i]
		if i>plan.palms then stow(row) continue end
		if not row then
			row=piece(self,"Palm"..(i-1)%3+1,function() return plain.Palm((i-1)%3+1) end,"Middle")
			self.printed[i]=row
		end
		local spec=omens.Palms[i]
		local way=spec[2]
		put(self,row,self.rules.Base*CFrame.lookAt(spec[1],spec[1]+way,if abs(way.Y)>.5 then V(0,0,-1) else UP)*A(0,0,spec[3]))
	end
	local glove=self.glove
	if glove then
		local n=plan.glove
		local spec=omens.Glove[n]
		if n==0 then stow(glove) else put(self,glove,self.rules.Base*CFrame.lookAt(spec[1],spec[1]+spec[2]*FLAT)) end
		-- And from the fifth try on it has hold of the handle, and goes round with it.
		self.held=plan.try>=HELD
	end
	if plan.mark and #self.own<2 then for _=#self.own+1,2 do table.insert(self.own,dead(self,3,plan.mark)) end end
end
local function gripping(self)
	if not self.held or not self.glove then return end
	local peg=self.peg
	if not peg or not peg.Parent then
		local m=self.model and self.model:FindFirstChild("ClimbStarter",true)
		peg=m and m:FindFirstChild("Peg",true)
		self.peg=peg
	end
	if peg then put(self,self.glove,peg.CFrame*A(0,pi*.5,0)*C(0,-.2,-.05)*A(-.3,0,pi)) end
end

-- The gate opens --------------------------------------------------------------------------------------------------
-- He has hold of the edge of it, on the outside. Then he has not, one finger after another.
local function leafAt(self)
	local m=self.leaf
	if not m or not m.Parent then
		m=self.model and self.model:FindFirstChild("ClimbLeafL",true)
		self.leaf=m
	end
	local core=m and m.PrimaryPart
	local home=m and m:GetAttribute("Home")
	if not core or not home then return -3 end
	return -3+(core.CFrame.Position-home.Position).Magnitude
end
local function edge(self,dt)
	local f=self.fingers
	if not f then return end
	f.t+=dt
	local t=f.t
	if t>2.15 or not self.showing and self.now.stage~="Jam" and self.now.stage~="Halt" or not summon(self) then
		self.fingers=nil
		leave(self)
		glow(self.glint.lamp,0)
		return
	end
	local x=leafAt(self)
	local curls=f.curls
	for j=1,5 do
		-- The little one is the last.
		local open=between(t,.95+.17*j,1.2+.17*j)
		curls[j]=.72*(1-open)+.02
	end
	local back=between(t,1.85,2.12)
	reveal(self,"HandR")
	hand(self,1,curls,1.05*(1-between(t,1.1,1.9)),1.2)
	stand(self,self.rules.Base*C(x-.92-1.5*back,4.9,-.34-.5*back)*CFrame.fromMatrix(O,UP,V(0,0,-1),V(-1,0,0)))
	self.glint.part.CFrame=self.rules.Base*C(x+1.2,5.6,1)
	self.glint.lamp.Range=4.5
	glow(self.glint.lamp,.9*gain(self)*between(t,.2,.7)*(1-back))
end
-- He has gone, and four of them are still over the sill.
local function sill(self,dt)
	local f=self.over
	if not f then return end
	f.t+=dt
	local t=f.t
	if t<0 then return end
	if t>3.1 or not self.showing and self.now.stage~="Pull" or not summon(self) then
		self.over=nil
		leave(self)
		glow(self.glint.lamp,0)
		return
	end
	if not f.on then f.on=true say(self,"sill",self.rules.Base*V(f.x,.2,0)) end
	local curls=f.curls
	local gone=0
	for j=1,5 do
		local open=between(t,1.1+.3*j,1.3+.3*j)
		gone+=open
		curls[j]=1.02-.75*open
	end
	local slip=between(t,2.55,3.05)
	reveal(self,"HandR")
	hand(self,1,curls,.42*(1-gone/5)+.1,1.3)
	stand(self,self.rules.Base*C(f.x,-.72+.12*between(t,0,.2)-2.4*slip,-.50)*CFrame.fromMatrix(O,V(-1,0,0),V(0,0,-1),V(0,-1,0)))
	self.glint.part.CFrame=self.rules.Base*C(f.x+.8,1.3,1.4)
	self.glint.lamp.Range=4
	glow(self.glint.lamp,.8*gain(self)*between(t,0,.3)*(1-slip))
end

-- The stuck floor ----------------------------------------------------------------------------------------------------
-- How far out by the left somebody is: along the way there, and nothing once they are home.
local function outward(self,at)
	local best,range,length=0,math.huge,0
	local list=self.rules.Out
	for i=2,#list do
		local a,b=list[i-1],list[i]
		local ab=b-a
		local u=clamp(((at-a)*FLAT):Dot(ab)/ab:Dot(ab),0,1)
		local d=((at-a:Lerp(b,u))*FLAT).Magnitude
		if d<range then best,range=length+ab.Magnitude*u,d end
		length+=ab.Magnitude
	end
	return best,range
end
local function angle(a) return (a+pi)%(2*pi)-pi end
local function suits(self,dt)
	local still=calm(self)
	local list=people(self)
	local turned=self.released~=nil
	for _,s in self.suits do
		if s.index==self.stood then stow(s.piece) continue end
		local to=self.eye-s.at
		local far=(to*FLAT).Magnitude
		-- They have their backs to whoever it is. From when the lever comes down they have not.
		local face=math.atan2(-to.X,-to.Z)+(if turned then 0 else pi)
		local d=(s.at-V(0,3,0)-self.eye)
		local seen=far<60 and d.Unit:Dot(self.look)>.58
		local by=angle(face-s.yaw)
		if not s.set or s.lane==5 and not turned then s.yaw,s.set=face,true
		elseif turned and far<24 then
			-- And then it goes on, with whoever is going past.
			s.yaw+=by*(1-exp(-dt*(if still then 1.5 else 3.4)))
		elseif not seen or far>46 then s.yaw=face
		elseif turned then s.yaw+=by*(1-exp(-dt*.8)) end
		if not still then
			for _,p in list do
				local off=(p.at-s.at)*FLAT
				if off.Magnitude>3.6 then s[p.slot]=nil continue end
				local was=s[p.slot]
				s[p.slot]=p.at
				if was and p.at~=was then
					-- Somebody has gone by it. It goes after them, and then it comes back.
					local go=(p.at-was)*FLAT
					local k=min(3.2,go.Magnitude*1.5)*(1-off.Magnitude/3.6)
					if go.Magnitude>.02 then s.vx+=go.Unit.X*k s.vz+=go.Unit.Z*k end
				end
			end
			if s.vx~=0 or s.vz~=0 or s.x~=0 or s.z~=0 then
				local h=min(dt,1/30)
				s.vx+=(-7.5*s.x-.55*s.vx)*h
				s.vz+=(-7.5*s.z-.55*s.vz)*h
				s.x=clamp(s.x+s.vx*h,-.55,.55)
				s.z=clamp(s.z+s.vz*h,-.55,.55)
				if abs(s.vx)+abs(s.vz)<.01 and abs(s.x)+abs(s.z)<.004 then s.x,s.z,s.vx,s.vz=0,0,0,0 end
				if abs(s.vx)+abs(s.vz)>1.5 and self.clock>(s.creak or 0) then
					s.creak=self.clock+1.3
					say(self,"hanger",self.rules.Base*s.at)
				end
			end
		end
		-- Nobody is to find themselves inside one.
		if far<.9 then stow(s.piece) continue end
		put(self,s.piece,self.rules.Base*C(s.at)*A(s.z,0,-s.x)*A(0,s.yaw,0)*C(0,0,if s.piece.real then 0 else .5))
	end
end
local function hosing(self,dt)
	local hose=self.hose
	if not hose or not hose.model then return end
	local me=self.me
	if self.plan.hose and not self.spent.Hose and me and self.released==nil and me.X<-15 and me.Z<-61 and me.Z>-76 and not hose.at then
		hose.at=0
		self.spent.Hose=true
		say(self,"hose",self.rules.Base*V(-17.7,.1,-66))
	end
	if hose.at then hose.at=min(9,hose.at+dt*(5+10*between(hose.at,1,6))) end
	local by=hose.at or 0
	if hose.drawn==by and hose.model.Parent then return end
	hose.drawn=by
	hose.model.Parent=self.folder
	-- Along itself, toward the bricks, and in under them.
	local points=hose.points
	local function where(s)
		if s<0 then return points[1].p+V(-1,-.1,1).Unit*-s end
		for i=2,#points do
			if points[i].s>=s then return points[i-1].p:Lerp(points[i].p,(s-points[i-1].s)/max(1e-3,points[i].s-points[i-1].s)) end
		end
		return points[#points].p
	end
	local n=#hose.parts
	for i,p in hose.parts do
		local a,b=where((i-1)/n*hose.length-by),where(i/n*hose.length-by)
		p.CFrame=self.rules.Base*CFrame.lookAt((a+b)*.5,b+V(0,0,1e-3))*A(0,pi*.5,0)
	end
end
-- He got this far, and he has still got hold of it. They pull it down with his hand on it.
local LAST=V(1.34,.02,-91.85)
local function holding(self)
	local l=self.last
	if not l then return end
	put(self,l,self.rules.Base*C(LAST+V(0,TALL,0)))
	local s=l.extra
	if not s or not s.set then return end
	local lever=self.lever
	if not lever or not lever.Parent then
		local m=self.model and self.model:FindFirstChild("ClimbRelease",true)
		lever=m and m:FindFirstChild("Handle",true)
		self.lever=lever
	end
	if not lever then return end
	local grip=lever.CFrame.Position+self.rules.Base:VectorToWorldSpace(V(.62,.1,.06))
	if l.grip and (l.grip-grip).Magnitude<.002 then return end
	local began=l.grip~=nil
	l.grip=grip
	-- From the shoulder to whatever that is by now, and the elbow goes out to the side.
	local from=l.at*s.shoulder
	local far=grip-from
	local long=min(far.Magnitude,1.8)
	local way=far.Unit
	local out=self.rules.Base:VectorToWorldSpace(V(-.5,-.3,1))
	out=(out-way*out:Dot(way)).Unit
	local along=(.64-1.0816+long*long)/(2*long)
	local elbow=from+way*along+out*math.sqrt(max(0,.64-along*along))
	local hands=from+way*long
	local function bone(a,b)
		local up=(a-b).Unit
		local across=up:Cross(out).Unit
		return CFrame.fromMatrix(a,across,up,across:Cross(up))
	end
	local limb=s[-1]
	s.set(limb.upper,bone(from,elbow))
	local fore=bone(elbow,hands)
	s.set(limb.fore,fore)
	s.set(limb.hand,C(hands)*self.rules.Base.Rotation*A(.5,0,0))
	-- As it goes down it brings his head up. It is only the weight of it.
	if not began then return end
	local down=clamp((self.rules.Grips.ClimbRelease.at.Y-self.rules.Base:PointToObjectSpace(lever.CFrame.Position).Y)/1.8,0,1)
	s.nod(-.98+.86*down,-.5*down,.1*down)
	for i=s.head.from,s.head.to do s.parts[i].CFrame=l.at*s.parts[i].CFrame end
end
-- The lamps go behind whoever is last, one after another, and one of the crew is shown who
-- is standing under each of them while it goes.
local function lanes(self,dt)
	local light=self.ctx.climbLight
	local set=self.model
	-- Without somebody to put a lamp out he would only be standing there.
	if self.released==nil and set and light and light.kill then
		local least,out,waiting
		for _,p in people(self) do
			if p.at.Z>-5 then waiting=true continue end
			local s=outward(self,p.at)
			out=true
			if not least or s<least then least=s end
		end
		for _,i in self.omens.Out do
			if self.dark[i] or not out then continue end
			local spot=self.beacon[i]
			if not spot then
				local m=set:FindFirstChild("Beacon"..i,true)
				local core=m and m.PrimaryPart
				if not core then continue end
				spot=self.rules.Base:PointToObjectSpace(core.CFrame.Position)
				self.beacon[i]=spot
			end
			local s=outward(self,spot)
			if least>s+11 then
				self.dark[i]=self.clock
				self.under={at=spot*FLAT,t=0,i=i,waiting=waiting}
				say(self,"lampdown",self.rules.Base*spot)
			end
		end
	end
	local u=self.under
	if not u then return end
	u.t+=dt
	local watcher=self.plan.watcher==self.plan.slot or #people(self)<2 or self.ctx.state.crew[tostring(self.plan.watcher)]==nil
	local off,far=looking(self,u.at+V(0,6,0))
	-- He is there before it goes, and he is not there after.
	if watcher and not u.on and u.t<.3 and off<58 and far>12 and summon(self) then u.on=true self.him.motion:reset() self.him.state.mode=nil end
	if u.t>.42 and not u.cut then
		u.cut=true
		-- For good, unless there is somebody who may still have to come this way.
		if u.waiting and light.lapse then light:lapse("Beacon"..u.i,8) else light:kill("Beacon"..u.i) end
	end
	if u.on then
		local on=plane(self,u.at+V(0,.02,0),UP,((self.eye-u.at)*FLAT).Unit)
		reveal(self,"All")
		move(self,dt,"Lurk",0,0,on:PointToObjectSpace(self.rules.Base*self.eye)/self.him.size)
		stand(self,on)
	end
	if u.t>.66 then
		if u.on then leave(self) end
		self.under=nil
	end
end
local function halted(self,dt)
	local now=self.now
	local on=now.front=="Halt" and now.stage~="Rise" and self.suits~=nil
	if not on then
		if self.flooded then
			self.flooded=nil
			for _,s in self.suits or {} do stow(s.piece) s.set=nil end
			if self.rail then self.rail.Parent=nil end
			if self.hose and self.hose.model then self.hose.model.Parent=nil self.hose.at=nil end
			stow(self.standing)
			if self.last then stow(self.last) self.last.grip=nil end
			if self.under then self.under=nil leave(self) end
		end
		return
	end
	if not self.flooded then
		self.flooded=true
		self.released,self.dark,self.beacon,self.stood=nil,{},self.beacon or {},nil
		if self.rail then self.rail.Parent=self.folder end
		if self.plan.stands and not self.spent.Stands and self.standing then self.stood=self.plan.stands end
	end
	self.me=nil
	for _,p in people(self) do if p.mine then self.me=p.at end end
	suits(self,dt)
	hosing(self,dt)
	holding(self)
	lanes(self,dt)
	local stood=self.stood and self.suits[self.stood]
	if stood then
		-- One of them has got down.
		if not self.released then
			put(self,self.standing,self.rules.Base*C(stood.at.X,TALL+.08,stood.at.Z)*C(0,0,.5))
			if self.me and ((self.me-stood.at)*FLAT).Magnitude<12 then self.spent.Stands=true end
		else stow(self.standing) self.stood=nil stood.vx=1.4 end
	end
	if self.plan.hello and not self.spent.Hello and self.me and not self.released and self.since>5 then
		local at=self.rules.Burst
		if ((self.me-at)*FLAT).Magnitude<20 and self.me.X<-14 then
			self.spent.Hello=true
			say(self,"hello",self.rules.Base*(at+V(-1.5,5,0)))
		end
	end
end

-- The morning ---------------------------------------------------------------------------------------------------------------
-- He has a needle on his desk as well, and it is going round. It is the last thing that
-- anybody says.
local function lastly(self)
	local r,voice=self.risen,self.ctx.voice
	-- Dawn calls after the gates shut. Won also calls for riders still aboard and spectators.
	if not r or r.told then return end
	r.told=true
	if voice and voice.last then voice:last() end
end
-- And the very last of it, if the pass that says MARSH was in the row: whoever is counting
-- down there has got to five, and the number is right. It is all black by then, so it is
-- drawn on the black. The dial over the doors and its one lamp, a motor, and the needle, which
-- has gone down with nobody in there, begins to come up. Nothing is written on it anywhere.
local RISES,BLACKS=2.5,.8
local function picture(self)
	local home=self.ctx.gui and self.ctx.gui.Parent
	if not home or not self.dial or not self.needle then return nil end
	local gui=Instance.new("ScreenGui")
	gui.Name,gui.ResetOnSpawn,gui.ScreenInsets="LastNeedle",false,Enum.ScreenInsets.None
	-- Over the page that is waiting, and under what he says.
	gui.DisplayOrder=35
	local black=Instance.new("Frame")
	black.Name,black.Size,black.BackgroundColor3,black.BorderSizePixel="Black",UDim2.fromScale(1,1),Color3.new(),0
	black.Parent=gui
	local view=Instance.new("ViewportFrame")
	view.Name,view.BackgroundTransparency,view.ImageTransparency="Dial",1,1
	view.AnchorPoint,view.Position,view.Size=Vector2.new(.5,.5),UDim2.fromScale(.5,.4),UDim2.fromScale(.46,.46)
	view.SizeConstraint=Enum.SizeConstraint.RelativeYY
	-- From over it, and warm, like the lamp that hangs there.
	view.Ambient,view.LightColor,view.LightDirection=RGB(30,22,14),RGB(236,172,100),V(.25,-1,.7)
	view.Parent=gui
	local camera=Instance.new("Camera")
	camera.FieldOfView,camera.CFrame=32,CFrame.lookAt(V(.35,-.9,-4.6),V(0,-.06,0))
	camera.Parent=view
	view.CurrentCamera=camera
	local dial=self.dial.model:Clone()
	dial:PivotTo(C(0,0,0)*self.dial.seat)
	dial.Parent=view
	local needle=self.needle.model:Clone()
	needle.Parent=view
	gui.Parent=home
	return {at=0,gui=gui,view=view,needle=needle,seat=self.needle.seat}
end
local function rising(self,dt)
	local ctx,r=self.ctx,self.again
	local five=ctx.voice and ctx.voice.fifth
	if five~=self.five then
		self.five=five
		if r then r.gui:Destroy() end
		r=if five then picture(self) else nil
		self.again=r
	end
	if not r then return end
	local s=ctx.state
	r.at+=dt
	local t=r.at
	if t>RISES+BLACKS or s.phase~="Won" and s.phase~="Active" then
		r.gui:Destroy()
		self.again=nil
		return
	end
	if t>=RISES then
		-- Not faded. It is gone.
		if r.view.Visible then
			r.view.Visible=false
			if ctx.dread and ctx.dread.rack and ctx.dread.rack.cut then ctx.dread.rack:cut("lift_start",.05) end
		end
		return
	end
	if not r.motor and t>.35 and ctx.dread and ctx.dread.foley then
		r.motor=true
		ctx.dread:foley("lift_start",nil,.5,.9)
	end
	r.view.ImageTransparency=1-smooth(t/.4)
	-- Down is as far round as it goes. It sticks, and then it comes.
	local k=1-.3*smooth((t-.75)/(RISES-.6))
	local shiver=if calm(self) or t<.4 then 0 else .012*sin(t*23)*(1-smooth((t-.4)/.6))
	r.needle:PivotTo(C(0,-.15,-.15)*A(0,pi,0)*A(0,0,rad(-75+150*k)+shiver)*r.seat)
end
local function frame(m,amount)
	return m:GetAttribute("Home")*C(m:GetAttribute("Axis")*(m:GetAttribute("Travel")*amount))
end
local function dawn(self,dt)
	local now=self.now
	local s=self.ctx.state
	local on=now.on and now.stage=="Dawn" or s.phase=="Won" and self.risen~=nil
	if not on then
		if self.risen then
			self.risen=nil
			for _,p in self.row do stow(p) end
			stow(self.feet) stow(self.dial) stow(self.needle)
			if self.reading then glow(self.reading.lamp,0) end
		end
		return
	end
	local B=self.rules.Base
	local r=self.risen
	if not r then
		r={shut=0,fall=0,leaves={}}
		self.risen=r
		for i,at in self.omens.Boots do if self.row[i] then put(self,self.row[i],B*C(at)*A(0,pi+.05*sin(i*3),0)) end end
		if self.feet then put(self,self.feet,B) end
		if self.dial then put(self,self.dial,B*C(0,12.25,-1.68)) end
		for i,name in {"ClimbLeafL","ClimbLeafR"} do
			local m=self.model and self.model:FindFirstChild(name,true)
			if m and m:GetAttribute("Home") and m.PrimaryPart then r.leaves[i]=m end
		end
	end
	-- As far out as the boots, and nobody still inside. Then it shuts, and nobody has.
	if not r.going then
		local all,any=true,false
		for _,p in people(self) do
			if p.at.Z>-11 then all=false end
			if p.mine and p.at.Z<-15 then any=true end
		end
		if any and all and self.since>1.6 then
			r.going=true
			say(self,"doors",B*V(0,5,0))
		end
	else
		r.shut=min(1,r.shut+dt/1.55)
		local k=if r.shut<1 then .97*smooth(r.shut) else 1
		for _,m in r.leaves do if m.Parent then m:PivotTo(frame(m,k)) end end
		if r.shut>=1 then
			if not r.landed then r.landed=true say(self,"latched",B*V(0,5,0)) end
			r.fall=min(1,r.fall+dt/6)
			if r.fall>.2 then lastly(self) end
		end
	end
	if self.needle then
		local swing=smooth(r.fall)
		put(self,self.needle,B*C(0,12.1,-1.83)*A(0,pi,0)*A(0,0,rad(-75+150*swing)))
	end
	if self.reading then
		self.reading.part.CFrame=B*C(0,12.5,-3)
		glow(self.reading.lamp,1.6*gain(self))
	end
end

-- From one stage to the next ---------------------------------------------------------------------------------------------------
local enter={}
-- The roof as it was, and the floor dry.
local function whole(self)
	local shelf=library(self)
	for name,torn in self.torn do
		if torn.shown and shelf and shelf.swap then pcall(shelf.swap,self.omens.Plates[name],nil) end
		torn.shown=nil
		stow(torn.piece)
	end
	for _,row in self.drops do row.at=-99 row.part.Parent,row.splash.Parent=nil,nil end
end
local function deal(self)
	local s,me=self.ctx.state,self.ctx.me
	local night=s.night
	local seed=night and night.omens or 0
	-- Another night, and they have seen nothing.
	if seed~=self.seed then self.seed,self.spent=seed,{} end
	self.plan=self.omens.plan(seed,self.now.tries or 0,me and me.slot or 1,self.spent)
	self.seen,self.had,self.strikes,self.turnOf,self.waited={},{},0,1,nil
	self.nextBeat=0
	self.portrait=nil
	return self.plan
end
function enter.Jolt(self)
	-- Another try. Whatever is left of the last one is taken away while it is dark.
	clear(self)
	self:rest()
	deal(self)
	self.passed,self.dived,self.claw,self.over,self.fingers,self.released=nil,nil,nil,nil,nil,nil
	self.murmurs,self.murmured=nil,nil
	leave(self)
	whole(self)
	work(self,1000)
	dress(self)
end
function enter.Rise(self)
	-- Only when it is the doors they have come away from.
	if self.now.next=="Roof" then self.pass={way=self.plan.pass,side=self.plan.side} end
end
function enter.Roof(self) self.nextBeat,self.warned=self.clock+3-1.5*self.plan.worse,nil end
function enter.Jam(self)
	self:rest()
	if self.claw then self.claw=nil leave(self) end
	if self.plan.fingers then self.fingers={t=0,curls={}} end
end
function enter.Pull(self) self.dived=nil end
function enter.Fall(self) self:rest() end
local function away(self)
	if not self.out then return end
	self.out=nil
	clear(self)
	self:rest()
	self.claw,self.over,self.fingers,self.pass,self.under,self.stage,self.passed,self.dived=nil,nil,nil,nil,nil,nil,nil,nil
	self.far,self.showing=0,nil
	leave(self)
	for _,p in self.pieces do stow(p) end
	for _,p in self.printed do stow(p) end
	stow(self.glove) stow(self.extra)
	whole(self)
	for _,row in self.lamps do glow(row.lamp,0) end
	glow(self.portraitLamp.lamp,0)
	glow(self.glint.lamp,0)
	if self.reading then glow(self.reading.lamp,0) end
	if self.rail then self.rail.Parent=nil end
	if self.hose and self.hose.model then self.hose.model.Parent=nil end
	for _,s in self.suits or {} do s.set=nil end
	self.flooded=nil
	self.folder.Parent=nil
end

function Haunt:step(dt)
	if not self.rules then return end
	dt=clamp(dt,0,.25)
	self.clock+=dt
	self.dt=dt
	local ctx=self.ctx
	local s,me=ctx.state,ctx.me
	if not s or not me then return end
	local now=read(self)
	local act=s.night and s.night.act
	if s.phase=="Active" and (now.on or act and act>=6) then make(self) end
	if not self.folder then return end
	try(self,"again",rising,dt)
	if self.todo[1] then work(self,if now.on then 6 else 1) end
	if not now.on then
		-- They are still standing in it when it is over.
		if s.phase=="Won" and self.risen then
			if not self.left then
				self.left=self.clock+1.2
				-- It is about to go dark. He says it all the same.
				try(self,"lastly",lastly)
			end
			if self.clock<self.left then try(self,"dawn",dawn,dt) return end
		end
		self.left=nil
		if self.risen then self.risen=nil for _,p in self.row do stow(p) end end
		away(self)
		if s.phase=="Lobby" then self.seed=nil end
		return
	end
	self.left=nil
	self.out=true
	if self.folder.Parent~=workspace then self.folder.Parent=workspace end
	if s.paused then return end
	local camera=workspace.CurrentCamera
	if camera then
		local cf=self.rules.Base:ToObjectSpace(camera.CFrame)
		local was=self.eye
		self.eye,self.look=cf.Position,cf.LookVector
		local quick=((self.eye-was)*FLAT).Magnitude/max(dt,1/500)
		self.still=if quick<1.2 then (self.still or 0)+dt else 0
	end
	if not self.plan then deal(self) work(self,1000) dress(self) end
	if self.stage~=now.stage then
		self.stage,self.stageAt=now.stage,self.clock
		if enter[now.stage] then try(self,"enter "..now.stage,enter[now.stage]) end
	end
	-- The set can enter Jolt before the last roster packet crosses the wire.
	if now.stage=="Jolt" and s.night and s.night.bay then scratches(self,s.night.bay.deaths) end
	local began=self.model and self.model:GetAttribute("Began")
	self.since=if began and workspace.GetServerTimeNow then max(0,workspace:GetServerTimeNow()-began) else self.clock-self.stageAt
	if now.lamps~=self.lampsWere then
		self.lampsWere=now.lamps
		if now.lamps=="Out" then self.outAt=self.clock end
	end
	local ask=ctx.world:GetAttribute("ClimbShow")
	if ask~=self.asked then
		self.asked=ask
		if ask then try(self,"show",self.show,ask) end
	end
	try(self,"wall",shaft,dt)
	try(self,"murmur",murmur)
	try(self,"pass",passing,dt)
	try(self,"claws",claws,dt)
	try(self,"mine",mine,dt)
	try(self,"drips",drips)
	try(self,"glove",gripping)
	try(self,"edge",edge,dt)
	try(self,"sill",sill,dt)
	try(self,"halt",halted,dt)
	try(self,"dawn",dawn,dt)
	-- Out of his mouth while he is hanging in the gate, in the light of the lamp. Not while he
	-- has them: it stands between the eye and the teeth, and it is the palest thing there.
	if ctx.biteCamera then self.breath.puff:Clear()
	elseif now.stage=="Doors" or now.stage=="Pull" and not self.dived then
		if self.clock>=(self.nextPant or 0) then
			self.nextPant=self.clock+.12
			local head=ctx.hunterHeads and ctx.hunterHeads[1]
			local beat=(self.clock*.52)%1
			if head and beat<.42 then
				local mouth=self.rules.Base:PointToObjectSpace(head*V(0,-.3,-.75))
				if mouth.Z>-3 and mouth.Z<9 and mouth.Y>0 and mouth.Y<11 then exhale(self,mouth,V(0,-.1,1),2) end
			end
		end
	end
end

-- News ------------------------------------------------------------------------------------------------------------------------------
local act={}
-- How long there is before a thing he is standing over goes.
local function notice(self)
	local rules=self.rules
	local n=max(1,#people(self))
	return rules.by(rules.Warn,n)*rules.ease(self.now.tries or 0)
end
function act.ClimbStep(self) self.stepAt=self.clock end
function act.ClimbWarn(self,_,name)
	self.warned=name
	if not self.plan or not self.omens.Holes[name or ""] then return end
	self.strikes+=1
	local style=self.plan.claws[self.strikes] or ""
	if style~="" then begin(self,name,style,if self.strikes==1 then 3 else notice(self)) end
end
local function off(self,hit)
	self.warned=nil
	local c=self.claw
	if not c or c.out then return end
	c.hit=if hit then c.t else nil
	c.out=if hit then -.12 else 0
end
function act.ClimbBreak(self,_,name)
	off(self,self.claw~=nil and self.claw.name==name)
	self.brokeAt=self.clock
	local c=self.claw
	-- And what was on them comes off on to whoever is under it.
	if c and c.at then
		drop(self,c.at+V(.2,-.1,.1))
		drop(self,c.at+V(-.35,-.1,-.2))
	end
end
function act.ClimbLure(self) off(self,false) end
function act.ClimbArm(self) self.armed=self.clock+1.4 end
function act.ClimbRelease(self)
	self.released=self.clock
	say(self,"hanger",self.rules.Base*self.rules.Grips.ClimbRelease.at)
end
function act.ClimbBurst(self) self.released=self.released or self.clock end
function act.ClimbDive(self)
	self.dived=self.clock
	self.passed=nil
	local plan=self.plan
	if plan then self.over={t=-1.7,x=self.omens.Lanes[self.omens.turn(plan.seed,83,plan.try,3)]*.9,curls={}} end
end
function act.ClimbClamber(self,_,detail)
	-- Where they came down there are two of them on the floor, and they stay there.
	if tostring(detail)~="2" or not self.pools or not self.pools.Palm[10] then return end
	for i,side in {-1,1} do
		local p=self.pools.Palm[8+i]
		p.busy=true
		put(self,p,self.rules.Base*CFrame.lookAt(V(side*1.45,.1,1.3+.3*i),V(side*1.45,1,1.3+.3*i),V(0,0,1))*A(0,0,side*.1))
	end
end

function Haunt:cue(kind,pos,detail,_epoch)
	if not self.rules or not self.folder or not self.plan or string.sub(kind,1,5)~="Climb" then return end
	local s=self.ctx.state
	if not s or s.phase~="Active" then return end
	local fn=act[kind]
	if fn then try(self,kind,fn,pos,if detail~=nil then tostring(detail) else nil) end
end

-- For somebody standing in the set with a camera. It goes on for as long as it would, and
-- whatever he is really doing is not asked.
function Haunt:show(name)
	if not self.folder or not self.plan then return false end
	work(self,1000)
	self:rest()
	self.showing=nil
	if name=="Claws" then begin(self,"ClimbBrakeL","Hand",2.5) return true end
	if name=="Both" then begin(self,"ClimbBreaker","Both",2.5) return true end
	if name=="Pass" or passes[name] then self.showing=true self.pass={way=if name=="Pass" then "Past" else name,side=self.plan.side,t=0} return true end
	if name=="Fingers" then self.showing=true self.fingers={t=0,curls={}} return true end
	if name=="Sill" then self.showing=true self.over={t=0,x=0,curls={}} return true end
	if not beats[name] then return false end
	local b=beats[name].can(self,true)
	if b then start(self,name,b,true) end
	return b~=nil
end

-- For ClimbTries: one of the suits, with nobody in it. Whoever asks for it has to put it away.
function Haunt:stranger(o) return (suit(self,4,o)) end

function Haunt:destroy()
	for _,cancel in self.requests do cancel() end
	table.clear(self.requests)
	self.out=true
	if self.folder then away(self) end
	if self.again then self.again.gui:Destroy() self.again=nil end
	self.gone=true
	for _,p in self.pieces do
		if p.model then p.model:Destroy() end
		if p.pending then p.pending:Destroy() end
		p.gone=true
	end
	if self.him then self.him.rig:destroy() end
	if self.rail then self.rail:Destroy() end
	if self.hose and self.hose.model then self.hose.model:Destroy() end
	for _,row in self.drops or {} do row.part:Destroy() row.splash:Destroy() end
	if self.folder then self.folder:Destroy() end
	table.clear(self.todo)
	if self.ctx.climbHaunt==self then self.ctx.climbHaunt=nil end
end

Haunt.Plain,Haunt.Beats,Haunt.Passes=plain,beats,passes
return Haunt
