--!nonstrict
-- Two residents and the figures that are only imagined. The server's marker
-- says where, HuskMotion says how, HuskBody is what is seen. Nothing here
-- writes simulation data and no client can move either of them.
local Body=require(script.Parent.HuskBody)
local Motion=require(script.Parent.HuskMotion)
local Kill=require(script.Parent.HuskKill)
local Pose=require(script.Parent.HuskPose)
local HunterView={}
HunterView.__index=HunterView
local V,C,R=Vector3.new,CFrame.new,CFrame.Angles
local up,flat=Vector3.yAxis,V(1,0,1)
local TAU=math.pi*2
-- A body takes a while to build. Have one spare before anybody needs it.
local SPARE=6

-- Wanted for the last three minutes and not before. A marker with a Way on it is on
-- the lift, whether or not it has somebody through a hole in it.
local climb
local function lift()
	climb=climb or require(script.Parent.HuskClimb)
	return climb
end

local function attribute(root,name)
	return root:GetAttribute(name)
end
local function read(s,root,now)
	s.cframe=root.CFrame
	s.mode=attribute(root,"Mode") or "Prowl"
	s.size=attribute(root,"Stature")
	s.folded=attribute(root,"Folded")
	s.tight=attribute(root,"Tight")
	s.space=attribute(root,"Headroom")
	s.ceiling=attribute(root,"Ceiling")
	s.began=attribute(root,"Began") or now
	s.serial=attribute(root,"Serial")
	s.attend=attribute(root,"Attend")
	s.pace=attribute(root,"Pace")
	s.driving=attribute(root,"Driving")==true and s.mode=="Lock"
	s.tall,s.poised,s.hurt=attribute(root,"Tall"),attribute(root,"Poised"),attribute(root,"Hurt")
	s.breath,s.cycle,s.out=attribute(root,"Breath"),attribute(root,"Cycle"),attribute(root,"Out")
	s.turn,s.turned=attribute(root,"Turn"),attribute(root,"Turned")
	s.touch=attribute(root,"Feel")
	if s.turn=="" then s.turn=nil end
	s.blow=attribute(root,"Blow")
	s.lens,s.lensAt=attribute(root,"Lens"),attribute(root,"LensAt")
	s.banded=attribute(root,"Banded")~=false
	local drag,victim=attribute(root,"Drag"),attribute(root,"Victim")
	s.drag=if drag and drag~=0 then drag else nil
	s.victim=if victim and victim~=0 then victim else nil
	s.face,s.gap,s.beside,s.stride,s.load,s.gate=nil,nil,nil,nil,nil,nil
	s.way=attribute(root,"Way")
	if s.way then
		s.arm,s.due,s.wind,s.pinch=attribute(root,"Arm"),attribute(root,"Due"),attribute(root,"Wind"),attribute(root,"Pinch")
		s.step,s.stepped=attribute(root,"Step"),attribute(root,"Stepped")
		s.gapL,s.gapR=attribute(root,"GapL"),attribute(root,"GapR")
	end
	return s
end

local Actor={}
Actor.__index=Actor
function Actor.new(name,seed,settings)
	local rig=Body.new()
	if rig.model then rig.model.Name=name end
	return setmetatable({rig=rig,motion=Motion.new(seed),settings=settings,state={},timer=0,credit=0},Actor)
end
-- Only rock and steel hold it up. Crew, cargo and its own hands do not.
function Actor:ground(world)
	local scenery=world and world:FindFirstChild("Scenery")
	if not scenery then self.motion.probe,self.motion.feel=nil,nil return end
	local rays=self.rays
	if not rays then
		rays=RaycastParams.new()
		rays.FilterType=Enum.RaycastFilterType.Include
		rays.RespectCanCollide=true
		rays.IgnoreWater=true
		self.rays=rays
	end
	if self.scenery~=scenery then
		self.scenery=scenery
		rays.FilterDescendantsInstances={scenery}
	end
	self.motion.probe=function(p)
		local hit=workspace:Raycast(p+up*1.35,-up*2.7,rays)
		if not hit or hit.Normal.Y<.88 or math.abs(hit.Position.Y-p.Y)>1.29 then return nil end
		return hit.Position,hit.Normal
	end
	-- What a hand would meet that way: a casing, a wall, a sheet of mesh.
	self.motion.feel=function(from,way)
		local hit=workspace:Raycast(from,way,rays)
		if not hit or math.abs(hit.Normal.Y)>.5 then return nil end
		return hit.Position,hit.Normal
	end
end

-- The people it is with. Who they are comes from the server. Where their
-- faces and feet are is only known here, where they are drawn.
local function person(ctx,slot)
	local row=ctx.state and ctx.state.crew and ctx.state.crew[tostring(slot)]
	if not row then return nil end
	local mine=ctx.me and ctx.me.slot==row.slot
	local player=if mine then ctx.player else game:GetService("Players"):GetPlayerByUserId(row.userId)
	local avatar=player and player.Character
	return avatar and avatar:FindFirstChild("HumanoidRootPart"),mine,avatar
end
-- Nobody is named when it is only standing over them or walking after them.
-- Over somebody is over whoever is down there. After somebody is after
-- whoever its ear is on.
local function nearest(ctx,s,life,from,range)
	local best
	for key,row in ctx.state and ctx.state.crew or {} do
		if type(row)~="table" or row.life~=life or not row.slot then continue end
		local root=person(ctx,row.slot)
		local gap=root and (root.Position-from).Magnitude
		if gap and gap<range then best,range=row.slot,gap end
	end
	return best
end
-- One turn of phase for every two footfalls, and how many a second.
local PACE=7
local function footsteps(self,ctx,slot,root,mine,dt)
	local w=self.walk
	if not w or w.slot~=slot then
		w={slot=slot,phase=0,rate=0}
		self.walk=w
	end
	local before,own=w.phase,mine and ctx.eye and ctx.eye.walk
	if own then w.phase=own.phase/TAU%1
	else
		local at=root.Position
		local moved=if w.at then ((at-w.at)*flat).Magnitude else 0
		w.at=at
		if moved<3 then w.phase=(w.phase+moved/PACE)%1 end
	end
	local turned=(w.phase-before+.5)%1-.5
	w.rate+=(math.max(0,turned)/math.max(dt,.001)-w.rate)*(1-math.exp(-6*dt))
	return w
end
-- The lift it is on, and how wide its gate is standing. The marker only says so ten
-- times a second, in steps. A drawn leaf is where it is.
local function aboard(self,ctx,s,dt)
	local rules=lift().rules(ctx)
	s.car=rules and rules.Base
	local l,r,drawn=lift().gate(ctx,s.gapL,s.gapR)
	local g=self.gap
	if not g or drawn then
		g=g or {}
		self.gap=g
		g[1],g[2]=l,r
	else
		local w=1-math.exp(-11*dt)
		g[1]+=(l-g[1])*w
		g[2]+=(r-g[2])*w
	end
	s.gapL,s.gapR=g[1],g[2]
	-- Talking, with somebody else's voice. nil the rest of the time.
	s.speak=ctx.climbJaw
end
local function company(self,ctx,s,dt)
	local mode=s.mode
	if s.way and lift().modes[mode] then aboard(self,ctx,s,dt) return end
	self.gap=nil
	if mode=="Caged" then
		-- The gate is the cage's to describe. Ask until it is there.
		local cage=self.cage
		if not cage or not cage.Parent then
			self.asked=(self.asked or 0)-dt
			if self.asked<=0 then
				self.asked=1.5
				local scenery=ctx.world and ctx.world:FindFirstChild("Scenery")
				cage=scenery and scenery:FindFirstChild("Cage")
				self.cage=cage
			end
		end
		s.gate=cage and cage:GetAttribute("Gate")
	end
	if mode=="Loom" and s.victim and not s.drag then
		-- The strap says who is pulling. Nought is its own hand.
		local row=ctx.state and ctx.state.crew and ctx.state.crew[tostring(s.victim)]
		if row and row.pulledBy==0 then s.drag=s.victim end
	end
	local slot=s.drag
	if not slot and mode=="Loom" then slot=s.victim or nearest(ctx,s,"Down",s.cframe.Position,9)
	elseif not slot and mode=="Shadow" then slot=s.victim or nearest(ctx,s,"Up",s.attend or s.cframe.Position,60) end
	if not slot then return end
	local root,mine,avatar=person(ctx,slot)
	if not root then return end
	if s.drag then s.load=root.Position
	elseif mode=="Loom" then
		local camera=workspace.CurrentCamera
		local helmet=ctx.workFace and ctx.workFace[slot]
		if mine and camera then
			-- As near as a lens can be to anything.
			s.face,s.gap=camera.CFrame.Position,.44
		elseif helmet then s.face,s.gap=helmet*V(0,.36,-.06),.74
		else
			local head=avatar:FindFirstChild("Head")
			s.face,s.gap=(if head then head.Position else root.Position)-up*.9,.74
		end
	else
		local w=footsteps(self,ctx,slot,root,mine,dt)
		s.beside=w.phase
		s.stride=if w.rate>.25 then self.motion.speed/w.rate else nil
	end
end

-- The band is cast into the right hand and cannot be taken out of it. When
-- it has been stolen, what it was fastened over is wound round the place: the
-- end of the sleeve that arm went to work in.
local wraps={{V(.125,.402,.398),V(.004,-.002,.074),.06,-.05},{V(.13,.41,.404),V(-.003,.004,-.004),-.07,.04},{V(.12,.392,.396),V(.002,0,-.080),.03,.09}}
local function sleeve(self,out,off)
	local parts=self.rags
	if not off then
		if parts then
			for _,row in parts do row.part:Destroy() end
			self.rags=nil
		end
		return
	end
	if not parts then
		parts={}
		local function strip(name,size,offset,shape)
			local p=Instance.new("Part")
			p.Name=name
			p.Size=size
			p.Shape=shape
			p.Material=Enum.Material.Fabric
			p.Color=Color3.fromRGB(38,42,31)
			p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
			p.TopSurface,p.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
			p.Parent=self.rig.model
			table.insert(parts,{part=p,offset=offset})
		end
		for _,row in wraps do
			strip("Sleeve end",row[1],C(row[2])*R(row[3],math.pi/2+row[4],0),Enum.PartType.Cylinder)
		end
		-- Two ends that hang on down over the back of the hand.
		strip("Sleeve thread",V(.06,.014,.30),C(.10,-.165,-.21)*R(-.16,.10,.55),Enum.PartType.Block)
		strip("Sleeve thread",V(.035,.012,.22),C(-.06,-.185,-.17)*R(-.10,-.22,-.30),Enum.PartType.Block)
		self.rags=parts
	end
	local at=Pose.wrist(out)
	for _,row in parts do row.part.CFrame=at*row.offset end
end

-- Move the solved joints about the actual support plane. A hand planted
-- on a gate, the sleeping wrist and the hands on a helmet stay on their marks.
local function grow(self,out,s,grip)
	local k=s.size
	local base=self.motion.base
	local big=self.big or {}
	self.big=big
	if s.way and not grip and lift().modes[s.mode] then return lift().grow(base,out,k,big) end
	-- The marker fits down a lane before the elbows of a gallop do. Feel
	-- ahead and behind so the trailing leg clears the same stack as the hand.
	local left,right=4,4
	if s.way and s.mode=="Chase" and self.motion.feel then
		for _,z in {-6,-4,-2,0,2,4} do
			local from=s.cframe*V(0,0,z)
			local across=base.RightVector*4
			local l=self.motion.feel(from,-across)
			local r=self.motion.feel(from,across)
			if l then left=math.min(left,(l-from).Magnitude) end
			if r then right=math.min(right,(r-from).Magnitude) end
		end
	end
	local along=if s.folded then 1 else k
	local upBy=if s.mode=="Sleep" or grip then 1 else k
	local crown=base:PointToObjectSpace(out.Head.Position).Y
	local room=(s.space or 12)-1.02*k
	if crown>1 then upBy=math.min(upBy,math.max(.5,room/crown)) end
	for name,joint in out do
		local localAt=base:PointToObjectSpace(joint.Position)
		local shift=V(localAt.X*(along-1),localAt.Y*(upBy-1),localAt.Z*(along-1))
		local arm=name:find("Hand") or name:find("Finger") or name:find("ForeArm")
		if grip or s.mode=="Sleep" or arm and (s.touch or s.mode=="Caged" or s.mode=="Siege") then
			shift=V()
		elseif localAt.Y<.7 and not s.tight then
			-- Across a stair edge, do not carry a planted toe or palm into the riser.
			shift=V(0,shift.Y,0)
		end
		local x=localAt.X+shift.X
		local space=math.max(1.25,if x<0 then left else right)
		if space<4 and math.abs(x)>space*.5 then
			local reach=space*.5
			local tucked=reach+reach*(1-math.exp(1-math.abs(x)/reach))
			shift+=V(math.sign(x)*tucked-x,0,0)
		end
		big[name]=joint+base:VectorToWorldSpace(shift)
	end
	return big
end

-- Turn the same rim as HaulView. Take the nearest shoulder and let the
-- fingers run round a short arc, taking a fresh purchase each revolution.
function HunterView.rim(out,frame,turn)
	local right=out.UpperArmR.Position
	local left=out.UpperArmL.Position
	local side=if (right-frame.Position).Magnitude<(left-frame.Position).Magnitude then 1 else -1
	local shoulder=if side==1 then right else left
	local across=if frame:PointToObjectSpace(shoulder).X>0 then 1 else -1
	local angle=turn*TAU
	local lift=across*.42*math.sin(angle)
	local at=frame*V(across*math.sqrt(.98^2-lift^2),lift,-.16)
	local palm=Pose.palm(at,-frame.UpVector,frame.LookVector)
	Pose.arm(out,side,shoulder,palm,-up+frame.RightVector*across,0,nil,.6,.4,.88,0)
end

function Actor:pose(dt,s,now,grip)
	self.motion.reduced=self.settings~=nil and self.settings.reduced==true
	if s.folded and not grip then s.tall,s.poised=false,nil end
	local out=self.motion:step(dt,s,now,grip)
	if self.rig.resize then self.rig:resize(s.size or 1) end
	if s.size then out=grow(self,out,s,grip) end
	if self.rim then HunterView.rim(out,self.rim,self.turn) end
	if s.lens then require(script.Parent.CameraStare).lift(out,s.lens,now-(s.lensAt or now)) end
	self.rig:apply(out)
	self.head=out.Head
	local banded=s.banded~=false
	self.torchWrist=Pose.wrist(out)
	self.wrist=if banded then self.torchWrist else nil
	self.clasp=if s.turn=="Clasp" and s.mode=="Sleep" then out.HandR*Pose.arms[1].palm:Inverse()*C(0,-.42,-.72) else nil
	if not banded or self.rags then sleeve(self,out,not banded) end
	return out
end
function Actor:hide()
	if self.shown then
		self.rig:show(false)
		self.shown=false
	end
	self.marker,self.head,self.wrist,self.clasp,self.torchWrist=nil,nil,nil,nil,nil
	self.walk=nil
	self.motion:reset()
end
function Actor:destroy() self.rig:destroy() end

-- Getting up can be heard, from near enough, and so can getting down. It is the
-- same body and there is a good deal of it.
local CREAK=30
local function joints(view,actor,now)
	local s,ctx=actor.state,view.ctx
	local tall,at=s.tall,s.poised
	if not actor.marker or not actor.head or tall==nil or not at then actor.stood=nil return end
	if actor.stood==nil then actor.stood=tall return end
	if tall==actor.stood or now<at then return end
	actor.stood=tall
	local dread,camera=ctx.dread,workspace.CurrentCamera
	if not dread or not dread.foley or not camera or now-at>.5 then return end
	local head=actor.head.Position
	if (head-camera.CFrame.Position).Magnitude>CREAK then return end
	if tall then
		-- Three efforts, and the last of them is the neck.
		pcall(dread.foley,dread,"Creak",head,.42,.52)
		pcall(dread.foley,dread,"Bones",head,.5,.60,.18)
		pcall(dread.foley,dread,"Tick1",head,.4,.7,.78)
	else
		local floor=s.cframe.Position-up*1.4
		pcall(dread.foley,dread,"Bones",head,.4,.72)
		pcall(dread.foley,dread,"Slap",floor,.75,.52,.50)
		pcall(dread.foley,dread,"Blow3",floor,.6,.42,.52)
	end
end

-- marker identifies a body on screen. A new one starts from its own pose.
local function draw(self,dt,world,marker,now,grip,s,ctx)
	if not marker then
		if self.marker then self:hide() end
		return
	end
	local cam=workspace.CurrentCamera
	local place=if s then s.cframe.Position else marker.Position
	local distance=if cam then (place-cam.CFrame.Position).Magnitude else 0
	-- Separate time since the last pose from fractional scheduling credit.
	-- Otherwise 75 Hz renders only 37.5 near poses per second, and clamping
	-- several small frames together loses gait time on a distant rig.
	local elapsed=math.min(dt,.1)
	if self.marker==marker then
		-- Whoever he runs at has him close by. It is the others who see it from across a hall,
		-- and at a run every picture that is left out is a yard and more of floor.
		local run=self.state.mode=="Chase"
		local fps=if distance>80 then (if run then 24 else 10) elseif distance>36 and not run then 24 else 60
		local period=1/fps
		self.timer+=elapsed
		if grip and distance<36 then
			-- Hands on a helmet share the suit's render clock.
			self.credit=0
		else
			self.credit+=elapsed
			if self.credit+1e-5<period then return end
			self.credit=math.min(period-1e-5,self.credit-period)
		end
	else
		self.timer,self.credit=elapsed,0
		self.marker=marker
		self.motion:reset()
		self:ground(world)
	end
	if not s then
		s=read(self.state,marker,now)
		if ctx then company(self,ctx,s,self.timer) end
	end
	if s.mode=="Grip" and not grip then
		-- The victim's character has not arrived. Hold the space it left.
		local foot=s.cframe*C(0,-1.6,-2.4)
		local held,far
		if s.way and ctx then held,far=lift().hold(ctx,marker,s.way,foot.Position,-s.cframe.LookVector) end
		grip=Kill.sample(held or foot,math.clamp(now-s.began,0,Kill.Length),1,s.serial,nil,true,nil,nil,far)
	end
	s.emptyHand=if ctx and marker.Parent==world:FindFirstChild("Crawler") then ctx.emptyHand else nil
	self.rim=nil
	if ctx and not grip and marker.Parent and marker.Parent.Name=="Crawler" and not s.way then
		local hands=ctx.haulView
		local row=hands and hands.ids and hands.ids.Crank
		if row and row.handle:GetAttribute("Helping") then
			-- The hub is a cylinder. Its local X is the axle.
			self.rim,self.turn=row.home*R(0,-math.pi/2,0),row.turn
		end
	end
	self:pose(self.timer,s,now,grip)
	self.timer=0
	if not self.shown then
		self.rig:show(true)
		self.shown=true
	end
end

-- A figure nobody else can see. It has no marker, makes no sound, touches
-- nothing, and is gone when the scene that wanted it says so.
local Figure={}
Figure.__index=Figure
local function settle(view,cframe)
	-- Callers have a spot on the floor or a point above it. Take either.
	local world=workspace:FindFirstChild("Blackout")
	local scenery=world and world:FindFirstChild("Scenery")
	if not scenery then return cframe end
	local rays=view.figureRays
	if not rays then
		rays=RaycastParams.new()
		rays.FilterType=Enum.RaycastFilterType.Include
		rays.RespectCanCollide=true
		rays.IgnoreWater=true
		view.figureRays=rays
	end
	if view.figureScenery~=scenery then
		view.figureScenery=scenery
		rays.FilterDescendantsInstances={scenery}
	end
	local p=cframe.Position
	local hit=workspace:Raycast(p+up*2.4,-up*7,rays)
	if not hit or hit.Normal.Y<.88 then return cframe end
	return cframe+up*(hit.Position.Y+1.6-p.Y)
end
function Figure:to(cframe)
	if self.gone then return end
	self.state.cframe=settle(self.view,cframe)
end
function Figure:mode(name,attend)
	if self.gone then return end
	if attend then self.state.attend=attend end
	if self.state.mode==name then return end
	self.state.mode,self.state.began=name,workspace:GetServerTimeNow()
end
function Figure:head()
	return if self.gone or not self.actor then nil else self.actor.head
end
function Figure:remove()
	if self.gone then return end
	self.gone=true
	local view=self.view
	local at=table.find(view.figures,self)
	if at then table.remove(view.figures,at) end
	if self.actor then
		self.actor:hide()
		table.insert(view.pool,self.actor)
		self.actor=nil
	end
end
local function appear(view,cframe,mode)
	local self=setmetatable({view=view,state={size=1.22,cframe=settle(view,cframe),mode=mode or "Lurk",
		began=workspace:GetServerTimeNow(),serial=0}},Figure)
	view.count+=1
	if view.closed then self.gone=true return self end
	self.actor=table.remove(view.pool) or Actor.new("CrawlerSkin3",3,view.settings)
	self.actor.motion.seed,self.actor.motion.told=11+view.count%7,nil
	table.insert(view.figures,self)
	return self
end

function HunterView.new(ctx)
	local self=setmetatable({ctx=ctx,settings=ctx and ctx.settings,pool={},figures={},count=0,age=0},HunterView)
	self.first=Actor.new("CrawlerSkin",1,self.settings)
	if not ctx then return self end
	self.lens=require(script.Parent.HunterLens).new(ctx)
	ctx.lens=self.lens
	ctx.hunterView=self
	ctx.hunterHeads,ctx.drags={},{}
	ctx.apparition=function(cframe,mode) return appear(self,cframe,mode) end
	-- Its attempts on the light are announced once and never replicated.
	local remote=ctx.shared and ctx.shared:FindFirstChild("Cue")
	if remote then
		self.told=true
		self.first.motion.told=true
		self.cues=remote.OnClientEvent:Connect(function(kind,at,detail)
			local me=ctx.me
			if kind=="NestWake" then
				local slot,x,y,z=string.match(tostring(detail),"^(%d+)/([%d.-]+)/([%d.-]+)/([%d.-]+)$")
				if slot and me and tonumber(slot)==me.slot then self.lens:way(V(tonumber(x),tonumber(y),tonumber(z))) end
				return
			elseif kind=="TorchCrack" then
				self:shatter(tonumber(detail),at)
				return
			end
			if kind~="CrawlerReach" or typeof(at)~="Vector3" then return end
			local best,range
			for _,actor in {self.first,self.second or nil} do
				local gap=actor.marker and (actor.marker.Position-at).Magnitude
				if gap and gap<14 and (not range or gap<range) then best,range=actor,gap end
			end
			if best then best.motion:reach(workspace:GetServerTimeNow()) end
		end)
	end
	return self
end

-- Between the torch and the face it was put into, whoever's torch it was.
function HunterView:shatter(slot,at)
	if typeof(at)~="Vector3" then return end
	local best,range
	for _,actor in {self.first,self.second or nil} do
		local gap=actor.head and (actor.head.Position-at).Magnitude
		if gap and gap<9 and (not range or gap<range) then best,range=actor,gap end
	end
	if not best then return end
	local face=best.head*Pose.Face
	local out=at+up*1.4-face
	self.lens:burst(face+(if out.Magnitude>.1 then out.Unit*.35 else V()),out*.6+best.head.RightVector*.4)
end

function HunterView:step(dt: number)
	local world=workspace:FindFirstChild("Blackout")
	local first=world and world:FindFirstChild("Crawler")
	local second=world and world:FindFirstChild("Crawler2")
	local one=first and first:FindFirstChild("Root")
	local two=second and second:FindFirstChild("Root")
	local now=workspace:GetServerTimeNow()
	local a,b
	if self.lens then a,b=self.lens:step(one,two,now,dt) end
	draw(self.first,dt,world,one,now,a,nil,self.ctx)
	if two and not self.second then
		self.second=table.remove(self.pool) or Actor.new("CrawlerSkin2",2,self.settings)
		self.second.motion.seed,self.second.motion.told=2,self.told
		self.spare,self.age=nil,0
	end
	if self.second then draw(self.second,dt,world,two,now,b,nil,self.ctx) end
	for _,figure in self.figures do
		draw(figure.actor,dt,world,figure,now,nil,figure.state)
	end
	if self.ctx then
		joints(self,self.first,now)
		if self.second then joints(self,self.second,now) end
		-- His joints as they are drawn, for the cameras. Nil while he isn't here.
		self.ctx.husk=if self.first.marker then self.first.rig.last else nil
		local heads=self.ctx.hunterHeads
		if heads then
			heads[1]=self.first.head
			heads[2]=self.second and self.second.head or nil
		end
		-- The band, for whoever is working on it, and the wrist that has been
		-- taken hold of, for whoever's it is.
		local wrist,clasp,met,torch
		local drags=self.ctx.drags
		if drags then table.clear(drags) end
		for i=1,2 do
			local actor=if i==1 then self.first else self.second
			if not actor or not actor.marker then continue end
			if not met then met,wrist,clasp,torch=true,actor.wrist,actor.clasp,actor.torchWrist end
			local s,motion=actor.state,actor.motion
			if drags and s.drag and motion.mode=="Haul" and motion.towed then
				drags[s.drag]={ankle=motion.towed,behind=motion.towing,floor=motion.base.Position.Y,id=i}
			end
		end
		self.ctx.hunterWrist,self.ctx.hunterClasp=wrist,clasp
		self.ctx.torchWrist=torch
		-- Build the spare in a quiet moment, never on the frame of a scare.
		if not self.spare and not (self.ctx.climb and self.ctx.climb.on) then
			self.age+=dt
			if self.age>SPARE and not one and #self.figures==0 or self.age>SPARE*5 then
				self.spare=true
				if #self.pool==0 then table.insert(self.pool,Actor.new("CrawlerSkin3",3,self.settings)) end
			end
		end
	end
end

function HunterView:destroy()
	self.closed=true
	if self.cues then self.cues:Disconnect() self.cues=nil end
	if self.lens then self.lens:destroy() end
	while self.figures[1] do self.figures[1]:remove() end
	self.first:destroy()
	if self.second then self.second:destroy() end
	for _,actor in self.pool do actor:destroy() end
	table.clear(self.pool)
	if self.ctx then
		self.ctx.hunterHeads,self.ctx.apparition,self.ctx.lens=nil,nil,nil
		self.ctx.drags,self.ctx.hunterWrist,self.ctx.hunterClasp,self.ctx.torchWrist=nil,nil,nil,nil
	end
end

HunterView.Actor=Actor
return HunterView
