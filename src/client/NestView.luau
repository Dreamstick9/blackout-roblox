--!nonstrict
-- The bed in Medical and everything that comes out of it, as one person sees it.
-- The four buckles are drawn here and moved by HaulView: the end of a strap comes out
-- through its frame, straight across, as far as the server measures a pull by. All of
-- it rides on the wrist it is fastened to, which goes up and down with its breath.
--
-- Nothing here says how near it is to waking. The dust in front of its mouth, the
-- little lamp on the band and the wrist itself keep its time, for anybody who
-- cannot hear it. NightView runs this: new(ctx), step, cue and destroy.
local package=script.Parent
local function need(name)
	local module=if typeof(package)=="Instance" then package:FindFirstChild(name) else package[name]
	return module and require(module)
end
local View={}
View.__index=View
local V,C,A,XY,RGB=Vector3.new,CFrame.new,CFrame.Angles,Vector2.new,Color3.fromRGB
local UP,FLAT=Vector3.yAxis,V(1,0,1)
local M=Enum.Material
local pi,sin,exp,min,max,clamp,abs=math.pi,math.sin,math.exp,math.min,math.max,math.clamp,math.abs

local BAND="Band"
local BUCKLES=4
local RUST,LEATHER,BRASS,AMBER=RGB(70,54,46),RGB(44,37,31),RGB(176,138,72),RGB(255,178,92)
local SUIT,GLOVE=RGB(128,98,36),RGB(34,32,29)
-- Radius of the wrist, and how far apart the straps are along it.
local ROUND,APART=.18,.115
local FAR=46
local AIMS,SWUNG=.34,math.cos(math.rad(5))
local BEAT={Phone=4.2,Chain=2.1,Pan=1.3}
local OWNER={Phone="Phone",Chain="LooseChain",Pan="DripPan"}

local function smooth(t) t=clamp(t,0,1) return t*t*(3-2*t) end
local function part(parent,name,size,color,material,shape)
	local p=Instance.new("Part")
	p.Name,p.Size,p.Color,p.Material=name,size,color,material or M.Metal
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	if shape then p.Shape=shape end
	p.Parent=parent
	return p
end
-- A lot of small parts that go everywhere together.
local Cluster={}
Cluster.__index=Cluster
local function cluster(name,parent)
	local model=Instance.new("Model")
	model.Name=name
	model.Parent=parent
	return setmetatable({model=model,parts={},offsets={},frames={}},Cluster)
end
function Cluster:add(name,size,offset,color,material,shape)
	local p=part(self.model,name,size,color,material,shape)
	table.insert(self.parts,p)
	table.insert(self.offsets,offset)
	self.at=nil
	return p
end
function Cluster:put(at)
	local last=self.at
	if last and (last.Position-at.Position).Magnitude<.0008 and (last.LookVector-at.LookVector).Magnitude<.001
		and (last.UpVector-at.UpVector).Magnitude<.001 then return end
	self.at=at
	for i,offset in self.offsets do self.frames[i]=at*offset end
	workspace:BulkMoveTo(self.parts,self.frames,Enum.BulkMoveMode.FireCFrameChanged)
end
function Cluster:show(on,parent)
	local want=if on then parent else nil
	if self.model.Parent~=want then self.model.Parent=want self.at=nil end
end

-- The band as it is off the wrist: a steel ring in old orange paint, rolled at both edges, with
-- a seam, a buckle, a lamp the size of a lentil in its housing and whose it is.
local ROUNDS=20
local PAINT,IRON,DULL=RGB(132,64,30),RGB(66,60,54),RGB(108,86,50)
local function cuff(group,scale,open)
	local function at(turn,up,out) return A(0,turn,0)*C(0,up*scale,-out*scale) end
	local function ring(name,wide,across,up,color,material)
		group:add(name,V(wide,across,across)*scale,C(0,up*scale,0)*A(0,0,pi/2),color,material,Enum.PartType.Cylinder)
	end
	for i=0,ROUNDS-1 do
		-- No two of them have faded alike, and three have lost their paint.
		local worn=(i*7)%ROUNDS/ROUNDS
		local bare=i%7==4
		group:add("Cuff",V(.056,.152,.02)*scale,at(i*2*pi/ROUNDS,0,.167),
			if bare then RUST else PAINT:Lerp(RGB(84,46,28),worn*.3),if bare then M.CorrodedMetal else M.Slate)
	end
	-- These are whole discs. There is an arm through them, or one could not look through it.
	if not open then
		ring("Rim",.021,.374,.079,IRON)
		ring("Rim",.021,.374,-.079,IRON)
		ring("Seam",.007,.362,.034,RGB(30,27,25))
	end
	for i=0,5 do
		group:add("Rivet",V(.012,.017,.017)*scale,at(i*pi/3+.35,.056,.18)*A(0,pi/2,0),IRON,nil,Enum.PartType.Cylinder)
	end
	group:add("Strap",V(.05,.17,.012)*scale,at(-.9,-.004,.183),LEATHER,M.Fabric)
	group:add("Buckle",V(.072,.062,.014)*scale,at(-.9,.012,.189),DULL)
	group:add("Buckle",V(.046,.036,.016)*scale,at(-.9,.012,.1905),LEATHER,M.Fabric)
	group:add("Tongue",V(.008,.06,.01)*scale,at(-.9,.012,.198),DULL)
	local tag=group:add("Tag",V(.12,.046,.006)*scale,at(1.72,-.012,.1815)*A(0,0,pi),RGB(126,116,92),M.Slate)
	local gui=Instance.new("SurfaceGui")
	gui.Name,gui.Face,gui.SizingMode,gui.CanvasSize="Print",Enum.NormalId.Front,Enum.SurfaceGuiSizingMode.FixedSize,XY(240,92)
	gui.LightInfluence,gui.MaxDistance=1,12
	gui.Parent=tag
	local ink=Instance.new("TextLabel")
	ink.Size,ink.BackgroundTransparency=UDim2.fromScale(1,1),1
	ink.Font,ink.TextSize,ink.TextColor3,ink.Text=Enum.Font.RobotoCondensed,58,RGB(42,32,24),"FOREMAN"
	ink.Parent=gui
	group:add("Housing",V(.082,.074,.02)*scale,at(1.05,.004,.184),IRON)
	return group:add("Lamp",V(.034,.034,.014)*scale,at(1.05,.008,.196),AMBER,M.Neon)
end
local function lamp(at,range,power,color)
	local light=Instance.new("PointLight")
	light.Name="Pilot"
	light.Color,light.Range,light.Brightness,light.Shadows=color or AMBER,range,power,false
	light.Parent=at
	return light
end

function View.new(ctx)
	local folder=Instance.new("Folder")
	folder.Name="BlackoutNest"
	folder.Parent=workspace
	return setmetatable({ctx=ctx,folder=folder,husk=need("HuskPose"),
		clock=0,nextFit=0,straps={},rung={},lit=0,swell=0,held=0,worn=0,took=-9,lastAim=-9,ticked=-9},View)
end

-- The wrist ----------------------------------------------------------------------------
local function handles(self) return self.ctx.world:FindFirstChild("Handles") end
local function scenery(self) return self.ctx.world:FindFirstChild("Scenery") end
local function bed(self)
	local model=self.bed
	if model and model.Parent then return model end
	local folder=scenery(self)
	model=folder and folder:FindFirstChild("Nest")
	self.bed=model
	return model
end
-- -Z runs on to the fingers and +Y is the side that lies uppermost. From the
-- drawn body, or from where it always lies when there is none to be seen.
local function wrist(self,stir)
	if not self.rest then
		local model=bed(self)
		local hollow=model and model:GetAttribute("Hollow")
		if not hollow then return self.ctx.hunterWrist end
		local at=V(.666,.715,-1.986)
		self.rest=hollow*C(0,-.2,0)*CFrame.lookAt(at,at+V(-.098,-.601,-.793),V(-.062,.799,-.598))
	end
	return self.ctx.hunterWrist or (if stir and stir.phase=="Asleep" then self.rest else nil)
end

-- Along a strap is to the right of whoever is kneeling there, and across it is up the arm.
local TILT=CFrame.fromMatrix(Vector3.zero,V(-1,0,0),V(0,0,1),V(0,1,0))
-- The frame is on top of the wrist, a little to their left. The end that the hand has lies
-- just past it, and MOUTH is how far back from that the leather goes through.
local FRAME,END,MOUTH=.08,-.02,.13
local HANG=.44
-- Undone, it hangs down off the near side of the arm, flat against it.
local HUNG
do
	local down=V(.25,-.58,-.77).Unit
	local off=(Vector3.xAxis-down*down.X).Unit
	HUNG=CFrame.fromMatrix(V(.17,0,-.10)+down*(HANG-.02),down,off:Cross(down),off)
end
-- Taken by the end of it between finger and thumb. -Z is into it, and the wrist hangs -Y.
local PINCH=CFrame.fromMatrix(V(.03,0,0),V(0,-.8,-.6),V(0,.6,-.8),V(1,0,0))
local HOLES=4

-- The leather between the frame and the end of it. Once it is out it is all there is.
local function tail(row,pose,long,parent)
	local p=row.tail
	if row.drawn~=pose or row.long~=long then
		row.drawn,row.long=pose,long
		p.Size=V(long,.062,.018)
		p.CFrame=pose*C(.02-long*.5,0,-.01)
		for k,hole in row.holes do hole.Transparency=if .12+.07*k<long-.04 then 0 else 1 end
	end
	if p.Parent~=parent then p.Parent=parent end
end

local function fit(self)
	local folder,scene=handles(self),scenery(self)
	if not folder or not scene or not bed(self) then return end
	local rules=self.ctx.rules.Hands.Trace
	local span=rules.Length/rules.Sections
	for i=1,BUCKLES do
		local h=folder:FindFirstChild("Strap"..i)
		local row=self.straps[i]
		if not h or row and row.handle==h then continue end
		if row then row.tongue:Destroy() row.loop.model:Destroy() row.tail:Destroy() end
		local z=(i-2.5)*APART
		row={handle=h,span=span,scale=span/rules.Length,fall=if h:GetAttribute("Undone") then 1 else 0,
			offset=C(END,ROUND+.03,z)*TILT*C(0,0,.02),holes={},out=0,told=0}
		self.straps[i]=row

		-- What the hand has hold of. HaulView finds it by the name of the handle.
		local tongue=Instance.new("Model")
		tongue.Name=h.Name
		local core=part(tongue,"Core",V(.02,.02,.02),BRASS)
		core.Transparency=1
		tongue.PrimaryPart=core
		part(tongue,"Tip",V(.07,.07,.024),BRASS).CFrame=C()
		for k=1,HOLES do
			local hole=part(tongue,"Hole",V(.014,.014,.02),RGB(12,11,10))
			hole.CFrame=C(-.12-.07*k,0,-.008)
			row.holes[k]=hole
		end
		local palm=Instance.new("Attachment")
		palm.Name="Hand"
		palm.CFrame=PINCH
		palm.Parent=core
		-- HaulView counts in the length of a fuse box. A strap is a third of that, and straight.
		for name,value in {Motion="Trace",Axis=V(row.scale,0,0),Across=Vector3.zero,Travel=1,Home=C()} do tongue:SetAttribute(name,value) end
		row.tongue=tongue
		row.tail=part(nil,"Tail",V(HANG,.062,.018),LEATHER,M.Fabric)

		-- Round the arm, and the frame of the buckle it goes through.
		local loop=cluster("Loop",nil)
		for k=0,6 do
			local a=(k-3)*pi/7.6
			loop:add("Leather",V(.092,.02,.066),A(0,0,a)*C(0,ROUND,0)+V(0,0,z),LEATHER,M.Fabric)
		end
		local seat=C(FRAME,ROUND+.03,z)*TILT.Rotation
		for _,s in {{V(.016,.105,.03),V(-.02,0,0)},{V(.016,.105,.03),V(.05,0,0)},{V(.08,.016,.03),V(.015,.05,0)},{V(.08,.016,.03),V(.015,-.05,0)}} do
			loop:add("Buckle",s[1],seat*C(s[2]),BRASS)
		end
		row.loop=loop
		row.shut=table.clone(loop.offsets)
	end
end

-- An opened one lets go all the way round and hangs off the far side.
local function slack(row,t)
	for k,offset in row.shut do
		local away=1+min(k,7)*.05
		row.loop.offsets[k]=C(-.02*t*k*.3,-.05*t*away,0)*offset*A(0,0,.5*t*(if k<=7 then (k-4)*.18 else .9))
	end
	row.loop.at=nil
end

local function buckles(self,dt,at,near)
	local calm=self.ctx.settings.reduced
	local scene=scenery(self)
	local hands=self.ctx.haulView
	-- When it turns over, the arm turns under the strap. What is in somebody's
	-- hand stays the way up that it was.
	local still=at and self.rest and self.rest.Rotation+at.Position or at
	for _,row in self.straps do
		local h=row.handle
		local shown=near and h.Parent~=nil and at~=nil
		row.loop:show(shown,self.folder)
		local tongue=row.tongue
		local parent=if shown then scene else nil
		if tongue.Parent~=parent then tongue.Parent=parent end
		if not shown then
			if row.tail.Parent then row.tail.Parent=nil end
			continue
		end
		local open=h:GetAttribute("Undone")==true
		local held=hands and hands.ids and hands.ids[h.Name]
		-- The arm it is on is never quite still. The hand that is working on it
		-- goes with it.
		local home=still*row.offset
		if held then held.home=home end
		if not row.home or (row.home.Position-home.Position).Magnitude>.004 then
			row.home=home
			tongue:SetAttribute("Home",home)
		end
		-- It drops as the fingers open, and not while it is still in them.
		if open and held and not held.mine then held.wait=0 end
		local theirs=held and (held.mine or hands.live and hands.live[held])
		local want=if open and not theirs then 1 else 0
		if row.fall~=want then
			row.fall=if calm then want else clamp(row.fall+(if want==1 then dt/.26 else -dt/.26),0,1)
			slack(row,smooth(row.fall))
		elseif not row.loose then
			row.loose=true
			slack(row,row.fall)
		end
		row.loop:put(at)
		-- Its own number going down is a new night. Anything else that is short of what has
		-- been seen is only late.
		local mark=h:GetAttribute("At")
		local told=if open then row.span elseif typeof(mark)=="Vector2" then mark.X*row.scale else 0
		if told<row.told-1e-4 then row.out=told end
		row.told=told
		local pose
		if theirs then
			pose=tongue.PrimaryPart.CFrame
			row.out=clamp(home:PointToObjectSpace(pose.Position).X,0,row.span)
		else
			row.out=max(row.out,told)
			pose=home*C(row.out,0,0):Lerp(HUNG,smooth(row.fall))
			if row.pose~=pose then tongue:PivotTo(pose) end
		end
		row.pose=pose
		tail(row,pose,(row.out+MOUTH)*(1-row.fall)+HANG*row.fall,self.folder)
	end
end

-- Its time ---------------------------------------------------------------------------------
local function root(self)
	local body=self.ctx.world:FindFirstChild("Crawler")
	return body and body:FindFirstChild("Root")
end
-- 0 to 1 into whichever half it is in, and whether that is the half that covers.
function View.lung(now,began,cycle,out)
	if not began or not cycle or not out or out<=0 or cycle<=out then return 0,false end
	local t=(now-began)%cycle
	local draw=cycle-out
	if t<draw then return t/draw,false end
	return (t-draw)/out,true
end

local function emitter(parent,way,speed,life)
	local e=Instance.new("ParticleEmitter")
	e.Enabled,e.Rate=false,0
	e.Texture="rbxasset://textures/particles/smoke_main.dds"
	e.Color=ColorSequence.new(RGB(176,164,140))
	e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.02),NumberSequenceKeypoint.new(1,.05)})
	e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.15,.35),NumberSequenceKeypoint.new(.7,.55),NumberSequenceKeypoint.new(1,1)})
	e.Lifetime,e.Speed=life,speed
	e.EmissionDirection,e.SpreadAngle=way,XY(26,26)
	e.Drag,e.Acceleration=1.4,V(0,.05,0)
	-- There is only ever as much of it as there is light to see it by.
	e.LightInfluence=1
	e.Parent=parent
	return e
end
local function dust(self,near,phase,out)
	local head=self.ctx.hunterHeads and self.ctx.hunterHeads[1]
	local on=near and head~=nil
	if not on then
		if self.mouth and self.mouth.Parent then
			self.out.Enabled,self.draw.Enabled=false,false
			self.mouth.Parent=nil
		end
		return
	end
	local p=self.mouth
	if not p then
		p=part(nil,"Breath",V(.24,.24,.05),AMBER)
		p.Transparency=1
		self.mouth=p
		self.out=emitter(p,Enum.NormalId.Front,NumberRange.new(1.1,2.3),NumberRange.new(.9,1.7))
		self.out.Name="Out"
		-- It starts a foot and a half away and is pulled in.
		self.draw=emitter(p,Enum.NormalId.Back,NumberRange.new(.9,1.3),NumberRange.new(.5,.9))
		self.draw.Name="In"
		self.draw.ShapeInOut=Enum.ParticleEmitterShapeInOut.Inward
	end
	local mouth=if self.husk and self.husk.Mouth then self.husk.Mouth else V(0,-.3,-.55)
	p.CFrame=head*C(mouth)*C(0,0,-.1)
	if p.Parent~=self.folder then p.Parent=self.folder end
	local much=if self.ctx.settings.reduced then .4 else 1
	local blow=if out then math.round(26*much*(1-phase)^.6) else 0
	local pull=if out or phase>.8 or self.caught then 0 else math.round(9*much)
	if self.out.Rate~=blow then self.out.Rate=blow end
	if self.draw.Rate~=pull then self.draw.Rate=pull end
	self.out.Enabled,self.draw.Enabled=blow>0,pull>0
end

-- One lentil of light, which is all there is to work by. It is a little brighter
-- while it is safe. Nobody could call it a flash.
local function pilot(self,dt,at,on,phase,out)
	local want=if on then .42+.30*(if out then sin(pi*min(1,phase*1.15+.08)) else 0) else 0
	self.lit+=(want-self.lit)*(1-exp(-dt*3.2))
	if self.lit<.01 and not on then
		if self.bead and self.bead.Parent then self.bead.Parent=nil end
		return
	end
	local p=self.bead
	if not p then
		p=part(nil,"Pilot",V(.045,.02,.045),AMBER,M.Neon)
		self.bead,self.glow=p,lamp(p,6.5,0)
	end
	if at then p.CFrame=at*C(.07,ROUND+.012,-.26) end
	if p.Parent~=self.folder then p.Parent=self.folder end
	self.glow.Brightness=self.lit
end

-- Its hand on yours -----------------------------------------------------------------------------
-- Gloves are lent by whoever cut them. Give one back only if nobody has taken it.
local function shed(batch,side)
	batch.model.Parent=nil
	local rig=batch.rig
	local hand=rig and rig.hands and rig.hands[side]
	batch.rig=nil
	if hand and hand.Sleeve.model.Parent==batch.model then rig:show(batch,side,C(),nil,nil,1) end
end
local function borrowed(self)
	local hands=self.ctx.haulView
	return hands and hands.rig and not hands:busy() and hands.rig or nil
end
local function clasped(self,dt,stir)
	local ctx=self.ctx
	local mine=stir and stir.turn=="Clasp" and stir.who==ctx.me.slot
	local at=ctx.hunterClasp
	if mine and self.held==0 and self.wasTurn~="Clasp" then
		local eye=ctx.eye
		if eye and not ctx.settings.reduced then
			eye:kick(-.05,.02,.03)
			eye:shake(.55,.35)
		end
	end
	self.wasTurn=stir and stir.turn or nil
	self.held=clamp(self.held+(if mine and at then dt/.12 else -dt/.3),0,1)
	local camera=workspace.CurrentCamera
	local batch=self.batch
	if self.held<=0 or not camera or not (at or self.grabbed) then
		if batch and batch.model.Parent then shed(batch,1) end
		self.grabbed=nil
		return
	end
	if at then self.grabbed=at.Position end
	local eye=camera.CFrame
	local to=(eye.Position-self.grabbed)
	local back=(to*FLAT+UP*to.Y*.45)
	back=if back.Magnitude>.05 then back.Unit else -eye.LookVector
	local over=(UP-back*back.Y)
	over=if over.Magnitude>.05 then over.Unit else eye.UpVector
	-- Fingers go on into its fist. It has them by the wrist.
	local palm=CFrame.fromMatrix(self.grabbed-back*.16,over:Cross(back),over)
	local away=smooth(1-self.held)
	palm=palm:Lerp(eye*C(.6,-1.2,-1.4),away)
	if not batch then
		local model=Instance.new("Model")
		model.Name="Held arm"
		batch={model=model,parts={},frames={}}
		self.batch=batch
	end
	table.clear(batch.parts)
	table.clear(batch.frames)
	local rig=batch.rig or borrowed(self)
	if rig then
		batch.rig=rig
		rig:show(batch,1,eye,palm,"Reach",1)
	else
		local arm=self.arm
		if not arm then
			arm={hand=part(batch.model,"Glove",V(.3,.16,.44),GLOVE,M.Fabric),sleeve=part(batch.model,"Sleeve",V(.3,.3,1.7),SUIT,M.Fabric)}
			self.arm=arm
		end
		local elbow=eye*V(1.1,-1.4,-.2)
		batch.parts[1],batch.frames[1]=arm.hand,palm
		batch.parts[2],batch.frames[2]=arm.sleeve,CFrame.lookAt(palm.Position:Lerp(elbow,.5),elbow)
	end
	if batch.model.Parent~=workspace then batch.model.Parent=workspace end
	workspace:BulkMoveTo(batch.parts,batch.frames,Enum.BulkMoveMode.FireCFrameChanged)
end

-- What has to be kept quiet -------------------------------------------------------------------------
local function piece(self,cue)
	local scene=scenery(self)
	return scene and scene:FindFirstChild(OWNER[cue])
end
local function turnTo(child,amount)
	local home,axis,far=child:GetAttribute("Home"),child:GetAttribute("Axis"),child:GetAttribute("Travel")
	if not home then return end
	child:PivotTo(home*(if child:GetAttribute("Motion")=="Slide" then C(axis*far*amount) else CFrame.fromAxisAngle(axis,far*amount)))
end
local function stopPhone(self)
	self.rung.Phone=nil
	if self.bulb then self.bulb.Brightness=0 end
	local model=piece(self,"Phone")
	local striker=model and model:FindFirstChild("Striker")
	if striker then turnTo(striker,0) end
end

local function racket(self)
	local calm=self.ctx.settings.reduced
	local folder=handles(self)
	for cue,since in self.rung do
		local model=piece(self,cue)
		local h=folder and folder:FindFirstChild(OWNER[cue])
		local t=self.clock-since
		local taken=h and (h:GetAttribute("Held") or 0)~=0
		if not model or t>BEAT[cue]+.4 then
			if cue=="Phone" then stopPhone(self) continue end
			self.rung[cue]=nil
			if model and not taken then
				for _,name in {"Swing","Drop"} do
					local child=model:FindFirstChild(name)
					if child and (h:GetAttribute("At") or 0)==0 then turnTo(child,0) end
				end
			end
			continue
		end
		if cue=="Phone" then
			-- Two rings. Each is a second and a half.
			local on=t<1.5 or t>2.1 and t<3.5
			local striker=model:FindFirstChild("Striker")
			if striker then turnTo(striker,if on and not calm then .5+.5*sin(t*92) else 0) end
			local set=model:FindFirstChild("Receiver")
			if set and not taken and not calm and (h:GetAttribute("At") or 0)==0 then
				local home=set:GetAttribute("Home")
				set:PivotTo(if on then home*C(0,.008*abs(sin(t*46)),0)*A(0,0,.012*sin(t*46)) else home)
			end
			-- A line lamp, for a room with nothing else on in it.
			if not self.bulb then
				local p=part(model,"Line lamp",V(.09,.09,.03),RGB(214,86,48),M.Neon)
				local face=h and h.CFrame or model:GetPivot()
				p.CFrame=face*C(0,-.62,.1)
				self.bulb=lamp(p,9,0,RGB(214,98,56))
			end
			local want=if on then .55 else .12
			self.bulb.Brightness+=(want-self.bulb.Brightness)*.12
		elseif cue=="Chain" then
			local swing=model:FindFirstChild("Swing")
			local home=swing and swing:GetAttribute("Home")
			if home and not taken and (h:GetAttribute("At") or 0)==0 then
				-- Off the upright, out, and back into it when the next one is due.
				local a=t/BEAT.Chain
				local far=if a<1 then .105-.21*sin(pi*a)^1.2 else .105*exp(-(a-1)*6)
				swing:PivotTo(home*CFrame.fromAxisAngle(swing:GetAttribute("Axis"),if calm then far*.4 else far))
			end
		else
			local drop=model:FindFirstChild("Drop")
			-- It hangs, and then it is gone.
			if drop then turnTo(drop,if t<.06 then 1 elseif t<BEAT.Pan-.42 then 0 else min(1,((t-BEAT.Pan+.42)/.42)^2)) end
		end
	end
end

-- The band, once it is yours ----------------------------------------------------------------------------
local function carries(p)
	if p.hand==BAND then return true end
	for _,item in p.belt or {} do if item==BAND then return true end end
	return false
end
local function worn(self,dt)
	local ctx=self.ctx
	local me,camera=ctx.me,workspace.CurrentCamera
	local mine=carries(me)
	if mine and not self.mine then self.took=self.clock end
	self.mine=mine
	local grip=ctx.grip
	local busy=me.life~="Up" or me.hide or me.hand and me.hand~=BAND or me.winding or ctx.localWind or me.breath or ctx.localBreath
		or me.drag or ctx.modal or ctx.biteCamera or ctx.intro or grip and grip.mode or ctx.haulView and ctx.haulView:busy()
	self.worn=clamp(self.worn+(if mine and not busy then dt/.35 else -dt/.22),0,1)
	local batch=self.sleeve
	if self.worn<=0 or not camera then
		if batch and batch.model.Parent then shed(batch,-1) end
		return
	end
	local group=self.cuffed
	if not group then
		batch={model=Instance.new("Model"),parts={},frames={}}
		batch.model.Name="Worn band"
		self.sleeve=batch
		group=cluster("Band",batch.model)
		self.cuffed=group
		lamp(cuff(group,.86),5,.35)
	end
	-- Held up to be looked at, and then carried where it cannot be forgotten.
	local look=1-smooth((self.clock-self.took-2.6)/.7)
	local tan=math.tan(math.rad(camera.FieldOfView*.5))
	local aspect=camera.ViewportSize.X/max(1,camera.ViewportSize.Y)
	local x=-min(.95,tan*aspect*1.5*.58)
	local bob=0
	if mine and self.clock-self.ticked>2.4 and ctx.dread and ctx.dread.foley then
		self.ticked=self.clock
		pcall(ctx.dread.foley,ctx.dread,"Drip1",camera.CFrame.Position,.55,1.65)
	end
	if not ctx.settings.reduced then
		local since=self.clock-self.ticked
		bob=.035*exp(-since*9)*sin(since*26)
	end
	local eye=camera.CFrame
	local palm=eye*C(x+.30*look,-tan*1.5*(.60-.36*look)-1.1*(1-smooth(self.worn))+bob,-1.5)*A(.55+.35*look,-.35-.35*look,.5+.6*look)
	local k=.8
	table.clear(batch.parts)
	table.clear(batch.frames)
	local rig=grip and grip.rig
	batch.rig=rig
	-- Over the cuff of the sleeve, and round the arm that is really in it.
	local _,fore
	if rig then _,fore=rig:show(batch,-1,eye,palm,"Grip",k) end
	local at,along
	if fore then at,along=fore.Position,fore.ZVector
	else
		at=palm*(V(-.024,.055,.349)*k)
		local arm=eye*(V(-1.19,-1.39,-.115)*k)-at
		along=if arm.Magnitude>.05 then arm.Unit else palm.ZVector
	end
	local side=along:Cross(palm.YVector)
	side=if side.Magnitude>.05 then side.Unit else palm.XVector
	group:put(CFrame.fromMatrix(at+along*.17*k,side,along))
	if batch.model.Parent~=workspace then batch.model.Parent=workspace end
	if #batch.parts>0 then workspace:BulkMoveTo(batch.parts,batch.frames,Enum.BulkMoveMode.FireCFrameChanged) end
end
-- On somebody else it is a spark on the hip. Lying about, it goes on ticking.
local function loose(self)
	local ctx=self.ctx
	local s=ctx.state
	local row=s.cargo and s.cargo[BAND]
	local at
	if row and (row.slot or 0)==0 then
		local items=ctx.world:FindFirstChild("Items")
		local model=items and items:FindFirstChild(BAND)
		at=model and model.PrimaryPart and model.PrimaryPart.CFrame*C(0,.2,0)
		if at and self.clock-self.ticked>2.4 then
			self.ticked=self.clock
			if ctx.dread and ctx.dread.tick then pcall(ctx.dread.tick,ctx.dread,at.Position,.55) end
		end
	elseif row and row.slot~=ctx.me.slot then
		local who=s.crew[tostring(row.slot)]
		local player=who and game:GetService("Players"):GetPlayerByUserId(who.userId)
		local body=player and player.Character
		local hub=body and body:FindFirstChild("HumanoidRootPart")
		at=hub and hub.CFrame*C(.95,-.55,.12)*A(0,0,.3)
	end
	local group=self.spare
	if not at then
		if group then group:show(false) end
		return
	end
	if not group then
		group=cluster("Band",nil)
		self.spare=group
		lamp(cuff(group,1,true),7,.5)
	end
	group:show(true,self.folder)
	group:put(at)
end

-- Coming round ---------------------------------------------------------------------------------------------
-- The way up --------------------------------------------------------------------------------------------------
-- The gate lands, and a lamp comes up on an empty lift.
local function gate(self,dt)
	local ctx=self.ctx
	local won=ctx.state.phase=="Won"
	if not won then
		self.shut=nil
		if self.car and self.car.Parent then self.car.Parent=nil end
		return
	end
	local markers=ctx.world:FindFirstChild("Markers")
	local car,sill=markers and markers:FindFirstChild("Car"),markers and markers:FindFirstChild("CarSill")
	if not car then return end
	local before=self.shut or 0
	self.shut=before+dt
	if not self.car then
		self.car=part(nil,"Car lamp",V(.1,.1,.1),AMBER)
		self.car.Transparency=1
		self.cage=lamp(self.car,24,0,RGB(255,214,160))
		self.grit=emitter(self.car,Enum.NormalId.Bottom,NumberRange.new(2,7),NumberRange.new(.4,1.1))
		self.grit.SpreadAngle=XY(80,80)
	end
	self.car.CFrame=C(car.Position+UP*3.6)
	if self.car.Parent~=self.folder then self.car.Parent=self.folder end
	self.cage.Brightness=1.15*smooth((self.shut-.35)/.7)
	if before<.94 and self.shut>=.94 then
		if sill then self.car.CFrame=C(sill.Position-UP*(sill.Size.Y*.5-.3)) end
		self.grit:Emit(if ctx.settings.reduced then 8 else 34)
		if ctx.eye then ctx.eye:shake(.7,.4) end
	end
end

-- Where the torch is really pointing. The server only knows as of the last thing
-- they did, and one pointed at the floor in there is not one in its face.
local function aim(self,dt,stir)
	local ctx=self.ctx
	local me,camera=ctx.me,workspace.CurrentCamera
	if not stir or stir.phase~="Asleep" and stir.phase~="Band" or not me.lamp or me.life~="Up" or me.hold or ctx.modal or not camera then return end
	local model=bed(self)
	if not model or self.clock-self.lastAim<AIMS then return end
	local eye=camera.CFrame
	if (model:GetPivot().Position-eye.Position).Magnitude>28 then return end
	if self.told and self.told:Dot(eye.LookVector)>SWUNG then return end
	self.lastAim,self.told=self.clock,eye.LookVector
	ctx.send("Release","Look")
end

-- It draws a breath in, and something moves, and the breath catches. That is the
-- whole of the lesson, and it is given at the moment it is wanted.
local function catch(self,dt,stir,phase,out)
	local ctx=self.ctx
	local body=ctx.player.Character
	local hub=body and body:FindFirstChild("HumanoidRootPart")
	local model=bed(self)
	if not hub or not model or not stir or stir.phase~="Asleep" and stir.phase~="Band" then self.stood=nil return end
	local at=hub.Position
	local v=if self.stood then ((at-self.stood)*FLAT).Magnitude/max(dt,1/240) else 0
	self.stood=at
	self.pace=(self.pace or 0)+(min(v,30)-(self.pace or 0))*(1-exp(-dt/.25))
	if out or phase<=0 then self.caught=nil return end
	if self.caught or phase<.12 or phase>.92 then return end
	local held=ctx.haulView and ctx.haulView.held
	local pulling=held and held.state and string.match(held.id,"^Strap") and (held.state.speed or 0)>.02
	local far=((at-model:GetPivot().Position)*FLAT).Magnitude
	if not pulling and not (far<14 and self.pace>3.4) then return end
	self.caught=true
	local head=ctx.hunterHeads and ctx.hunterHeads[1]
	local dread=ctx.dread
	if head and dread and dread.foley then
		pcall(dread.foley,dread,"Wheeze1",head.Position,if pulling then .8 else .5,.74)
		pcall(dread.foley,dread,"Tick2",head.Position,.35,.7,.16)
	end
end

function View:step(dt)
	dt=clamp(dt,0,.25)
	self.clock+=dt
	local ctx=self.ctx
	local s,me=ctx.state,ctx.me
	if not s or not me then return end
	gate(self,dt)
	local night=s.night
	if s.phase~="Active" or not night or s.paused then
		self:hide()
		return
	end
	local stir=night.stir
	local camera=workspace.CurrentCamera
	local at=if night.act==5 or stir and stir.phase=="Band" then wrist(self,stir) else nil
	local near=at~=nil and camera~=nil and (camera.CFrame.Position-at.Position).Magnitude<FAR
	if self.clock>=self.nextFit then
		self.nextFit=self.clock+.4
		if night.act==5 then fit(self) end
	end
	local body=root(self)
	local asleep=stir~=nil and (stir.phase=="Asleep" or stir.phase=="Band")
	local phase,out=0,false
	if asleep then
		if body then phase,out=View.lung(workspace:GetServerTimeNow(),body:GetAttribute("Breath"),body:GetAttribute("Cycle"),body:GetAttribute("Out"))
		else phase,out=View.lung(workspace:GetServerTimeNow(),0,4.4,2.4) end
		-- One long breath, once his own pass lies with the others.
		if stir.deep and ctx.now and ctx.now()<stir.deep then phase,out=clamp(1-(stir.deep-ctx.now())/6,0,1),true end
	end
	buckles(self,dt,at,near and night.act==5)
	pilot(self,dt,at,near and asleep and stir.phase=="Asleep",phase,out)
	dust(self,near and asleep,phase,out)
	catch(self,dt,stir,phase,out)
	clasped(self,dt,stir)
	racket(self)
	worn(self,dt)
	loose(self)
	aim(self,dt,stir)
end

-- What it sounds like where nothing else is saying it.
local function play(self,key,pos,amount,pitch,delay)
	local dread=self.ctx.dread
	if dread and dread.foley and pos then pcall(dread.foley,dread,key,pos,amount,pitch,delay) end
end
local function mouth(self,pos)
	local head=self.ctx.hunterHeads and self.ctx.hunterHeads[1]
	return if head then head.Position else pos
end
function View:cue(kind,pos,detail,_epoch)
	local s=self.ctx.state
	if not s then return end
	if kind=="Pan" and (detail=="Pipe" or detail=="PipeWarning") then return end
	if BEAT[kind] then
		self.rung[kind]=self.clock
		if self.ctx.steady then
			pcall(self.ctx.steady,OWNER[kind])
		end
	elseif kind=="Racket" then
		if detail=="Phone/Off" or detail=="Phone/Gone" then stopPhone(self) end
		if string.match(detail or "","/Off$") then play(self,"Pawl",pos,.7,.8) end
	elseif kind=="HomeStep" then
		play(self,"Drip1",pos,1,1.65)
		play(self,"Bones",pos,.7,.65,.65)
		play(self,"Drip1",pos,1,1.55,1.3)
	elseif kind=="NestWarm" then
		-- It has come round to the light. Nothing else has happened, yet.
		local head=mouth(self,pos)
		play(self,"Bones",head,.4,.55)
		play(self,"Draw",head,.9,.72,.12)
		play(self,"Tick2",head,.3,.6,.55)
	elseif kind=="NestStir" then
		-- It has not woken. It has only thought about it.
		if detail=="2" then
			play(self,"MoanLow",mouth(self,pos),.7,.62)
			play(self,"Bones",mouth(self,pos),.5,.7,.35)
		else
			play(self,"Purr",mouth(self,pos),.6,.46)
			play(self,"Creak",pos,.3,.8,.2)
		end
	elseif kind=="Heavy" then
		play(self,"Groan3",pos,1,.65)
		play(self,"Slap",pos,1,.7,.55)
		play(self,"Drip1",pos,1,1.65,1)
	elseif kind=="BandOff" then
		play(self,"Tock",pos,.8,1.2)
		play(self,"Creak",pos,.3,1.7,.05)
	elseif kind=="BandStep" then
		play(self,"Drip1",pos,.9,1.65)
	elseif kind=="BandAnswer" then
		play(self,"Drip1",pos,1,.75,.28)
		play(self,"Bones",pos,.55,.8,.4)
	elseif kind=="BandLoud" then
		play(self,"Slap",pos,1,.95)
	elseif kind=="RunDown" then
		play(self,"Groan3",pos,.85,.62)
		play(self,"Slap",pos,.7,.48,.7)
	elseif kind=="BandRead" then
		play(self,"Tock",pos,1,.8)
		play(self,"Pawl",pos,1,.6,.22)
	elseif kind=="Crunch" and pos then
		local mix=self.ctx.audio and self.ctx.audio.mix
		if mix and mix.shot then pcall(mix.shot,mix,"Glass",pos,22,.75,1.35,2) end
		play(self,"Grit",pos,.7,1.5)
	end
end

function View:hide()
	for _,row in self.straps do
		row.loop:show(false)
		row.tongue.Parent,row.tail.Parent=nil,nil
	end
	if self.spare then self.spare:show(false) end
	for _,p in {self.bead or false,self.mouth or false} do if p and p.Parent then p.Parent=nil end end
	if self.batch and self.batch.model.Parent then shed(self.batch,1) end
	if self.sleeve and self.sleeve.model.Parent then shed(self.sleeve,-1) end
	self.held,self.worn,self.lit=0,0,0
	self.mine=nil
	if self.rung.Phone then stopPhone(self) end
	table.clear(self.rung)
end

function View:destroy()
	self:hide()
	for _,row in self.straps do
		row.tongue:Destroy()
		row.tail:Destroy()
		row.loop.model:Destroy()
	end
	table.clear(self.straps)
	if self.spare then self.spare.model:Destroy() end
	for _,batch in {self.batch or false,self.sleeve or false} do if batch then batch.model:Destroy() end end
	for _,p in {self.bead or false,self.mouth or false,self.car or false} do if p then p:Destroy() end end
	if self.bulb and self.bulb.Parent then self.bulb.Parent:Destroy() end
	self.folder:Destroy()
end
return View
