-- Owner-only presentation. No outbound messages, no write to the world pose
-- of a carried object, no gameplay decision derived from these glove poses.
local Leather=require(script.Parent.GripLeather)
local Parts=require(script.Parent.GripParts)
local Kit=require(script.Parent.GripKit)
local Pose=require(script.Parent.GripPose)
local Grip={}
Grip.__index=Grip
local C,A,V= CFrame.new,CFrame.Angles,Vector3.new
local function scaled(frame,scale)
	return frame+frame.Position*(scale-1)
end
local function mirror(frame)
	local x,y,z,a,b,c,d,e,f,g,h,i=frame:GetComponents()
	return CFrame.new(-x,y,z,a,-b,-c,-d,e,f,-g,h,i)
end

-- The hand dynamo, wired to the lamp on the shoulder. Its four tell-tales are
-- the only place the charge is ever written down.
local amber,dull=Color3.fromRGB(232,190,120),Color3.fromRGB(38,33,26)
local function dynamo()
	local M,RGB=Enum.Material,Color3.fromRGB
	local rubber,shell,steel,worn=RGB(30,33,33),RGB(47,54,51),RGB(116,122,117),RGB(150,146,132)
	local round=Enum.PartType.Cylinder
	local g=Parts.new("Hand dynamo")
	local upright=A(0,0,math.pi*.5)
	g:make("Bar",upright,V(.46,.15,.15),rubber,M.Rubber,round)
	g:make("Lead",C(-.02,-.62,.03)*upright,V(.82,.045,.045),rubber,M.Rubber,round)
	g:make("Yoke",C(0,.235,0),V(.27,.05,.21),steel)
	g:make("Drum",C(0,.47,0),V(.46,.43,.43),shell,M.SmoothPlastic,round)
	for _,x in {-.2,.2} do g:make("Band",C(x,.47,0),V(.05,.455,.455),steel,M.Metal,round) end
	g:make("Hub",C(.27,.47,0),V(.1,.15,.15),worn,M.Metal,round)
	g:make("Maker",C(0,.70,.0),V(.25,.02,.13),worn)
	g.lamps={}
	for i=1,4 do
		table.insert(g.lamps,g:make("Charge",C(-.135+(i-1)*.09,.57,.196)*A(-.48,0,0),V(.05,.05,.02),dull,M.SmoothPlastic))
	end
	g.crank=#g.parts+1
	g:make("Crank",C(),V(.035,Pose.Throw+.08,.065),worn)
	g:make("Knob",C(),V(.19,.105,.105),rubber,M.Rubber,round)
	g.grip=A(0,0,math.pi*.5)
	return g
end
local function wind(g,turn,charge)
	-- Parts skips a submit when nothing moved. The crank counts as moving.
	g.step=turn
	g.offsets[g.crank]=Pose.crank(turn)*C(0,Pose.Throw*.5,0)
	g.offsets[g.crank+1]=C(.44,.47+math.cos(turn)*Pose.Throw,math.sin(turn)*Pose.Throw)
	local lit=math.clamp(math.ceil(charge*4-.15),0,4)
	if lit==g.lit then return end
	g.lit=lit
	for i,lamp in g.lamps do
		lamp.Material=if i<=lit then Enum.Material.Neon else Enum.Material.SmoothPlastic
		lamp.Color=if i<=lit then amber else dull
	end
end

function Grip.new(ctx)
	local group=Instance.new("Model")
	group.Name="Work gloves"
	local rays=RaycastParams.new()
	rays.IncludeInstances={ctx.world.Scenery,ctx.world.Gates}
	rays.RespectCanCollide=true
	return setmetatable({
		ctx=ctx,rig=Leather.new(),kits={},hidden={},tags={},rays=rays,
		batch={model=group,parts={},frames={}},nextCheck=0,scale=1,
		sway=C(),yaw=0,pitch=0,stride=0,going=0,cover=0,raise=0,turn=0,rate=0,
	},Grip)
end

-- Hands arrive a little after the head, ride each step, and shake when their
-- owner is afraid. Holding a breath steadies them until the air runs short.
-- On a real handle nearly all of it goes, so the fingers stay on the metal.
local flat=Vector3.new(1,0,1)
local function living(self,eye,root,p,dt,steady)
	local ctx=self.ctx
	local before=self.head
	self.head=eye
	if ctx.settings.reduced then
		self.yaw,self.pitch,self.sway,self.spent=0,0,C(),0
		return
	end
	local clock=os.clock()
	local ease=1-math.exp(-13*dt)
	local turn,nod=0,0
	if before then
		local look=before:VectorToObjectSpace(eye.LookVector)
		-- A respawn or a corrected pose is not a turn of the head.
		if look.Z<-.55 then turn,nod=look.X,look.Y end
	end
	local rate=1/math.max(dt,1/240)
	self.yaw+=(math.clamp(turn*rate*.021,-.075,.075)-self.yaw)*ease
	self.pitch+=(math.clamp(nod*rate*.017,-.055,.055)-self.pitch)*ease
	-- The real travel, not a reported velocity. A placed body did not walk.
	local at=root.Position
	local speed=if self.rootAt then ((at-self.rootAt)*flat).Magnitude*rate else 0
	self.rootAt=at
	if speed>40 then speed=0 end
	self.going+=(speed-self.going)*(1-math.exp(-9*dt))
	-- One swing to a pair of footfalls, on the strides the feet are heard at.
	self.stride=(self.stride+speed*dt/(if speed>16 then 4 elseif p.crouch then 2.7 else 3.5)*math.pi)%(math.pi*2)
	local walk=self.going/14
	local held=p.breath==true or ctx.localBreath==true
	local spent=0
	if held then
		local rules=ctx.rules
		spent=if ctx.air then math.clamp(1-ctx.air()/3,0,1) elseif p.breath and rules and rules.airLeft then math.clamp(1-rules.airLeft(p,ctx.now())/3,0,1) else 0
	end
	self.spent=spent
	local breath=if held then 0 else math.sin(clock*(1.5+1.4*(ctx.fear or 0)))*.0065
	local shake=math.max((ctx.fear or 0)^1.6*(if held then .55 else 1),spent*.8)
	local x=math.sin(self.stride)*.019*walk-self.yaw*.9
	local y=breath-math.abs(math.cos(self.stride))*.021*walk-self.pitch*.7
	local z=0
	local roll,tip=self.yaw*.8+math.sin(self.stride)*.012*walk,self.pitch*.6
	if shake>.01 then
		x+=math.noise(clock*8.3,3.1)*.026*shake
		y+=math.noise(clock*9.1,7.7)*.024*shake
		roll+=math.noise(clock*7.4,11.9)*.045*shake
	end
	-- A start: in toward the chest at once, then slowly let out again.
	local since=clock-(ctx.flinchAt or -9)
	if since>=0 and since<.62 then
		local pull=math.min(1,since/.05)*(1-math.clamp((since-.09)/.53,0,1))^2
		y-=.075*pull
		z+=.17*pull
		tip+=.11*pull
		roll+=.05*pull
	end
	local k=if steady then .12 else 1
	self.sway=C(x*k,y*k,z*k)*A(tip*k,-self.yaw*.7*k,roll*k)
end

local function release(self)
	self.extend=nil
	if self.finishAdded then
		self.finishAdded:Disconnect()
		self.finishRemoving:Disconnect()
		self.finishAdded,self.finishRemoving=nil,nil
	end
	self.finishDirty=nil
	for p,old in self.hidden do
		if p.Parent and p.LocalTransparencyModifier==1 then p.LocalTransparencyModifier=old end
	end
	for tag,enabled in self.tags do
		if tag.Parent then tag.Enabled=enabled end
	end
	table.clear(self.hidden)
	table.clear(self.tags)
	if self.skin then self.skin:destroy() end
	self.skin,self.source=nil,nil
end

local function skin(self,source,profile)
	local panels=source:GetAttribute("TransitPanels") or 0
	if source~=self.source or self.panels~=panels then
		release(self)
		self.panels=panels
		self.skin=Parts.cargo(source)
		self.source=source
		-- A bake can finish after pickup without changing the panel count.
		-- Practice already publishes a fresh copy whenever its finish changes.
		if panels>0 and self.mode~="Drill" and self.ctx.world:GetAttribute("Detailed") then
			local function changed(child)
				if self.source~=source then return end
				-- A panel arriving behind the count also needs its world copy hidden.
				if child:IsA("BasePart") then self.panels=nil
				elseif child:IsA("SurfaceAppearance") then self.finishDirty=true end
			end
			self.finishAdded=source.DescendantAdded:Connect(changed)
			self.finishRemoving=source.DescendantRemoving:Connect(changed)
		end
		if profile then return self.skin end
		for _,p in source:GetChildren() do
			if p:IsA("BasePart") and p.Transparency<1 then
				self.hidden[p]=p.LocalTransparencyModifier
				p.LocalTransparencyModifier=1
				local tag=p:FindFirstChild("Stamp")
				if tag and tag:IsA("SurfaceGui") then
					self.tags[tag]=tag.Enabled
					tag.Enabled=false
				end
			end
		end
	elseif self.finishDirty then
		self.finishDirty=nil
		self.skin:destroy()
		self.skin=Parts.cargo(source)
	end
	return self.skin
end

local function putAway(self)
	release(self)
	self.ctx.castCue=nil
	self.lastPalm,self.castAge,self.awaiting=nil,nil,nil
	if self.tool then self.tool:hide() self.tool=nil end
	self.item,self.mode,self.source=nil,nil,nil
	self.nextCheck,self.scale=0,1
	self.lowered,self.raised,self.working=0,0,0
	-- The next pair of hands must not lag behind a turn made without them.
	self.head,self.rootAt=nil,nil
	for _,side in {-1,1} do self.rig:show(self.batch,side,C(),nil,nil,1) end
	if self.batch.model.Parent then self.batch.model.Parent=nil end
	table.clear(self.batch.parts)
	table.clear(self.batch.frames)
end

function Grip:destroy()
	if self.closed then return end
	self.closed=true
	putAway(self)
	for _,bag in self.kits do bag:destroy() end
	table.clear(self.kits)
	self.rig:destroy()
	self.batch.model:Destroy()
end

-- Pull the assembly in before a wall reaches the item. Move the physical
-- scale with the depth to preserve the sight line and keep both grips seated.
local function clearance(self,eye,cf,radius,now)
	local last=self.last
	if now<self.nextCheck and last and last.LookVector:Dot(eye.LookVector)>.99
		and (eye.Position-last.Position).Magnitude<.25 then return self.scale end
	self.last=eye
	self.nextCheck=now+.045
	local travel=eye:VectorToWorldSpace(cf.Position)
	local hit=workspace:Spherecast(eye.Position,radius,travel,self.rays)
	local target=if hit then math.clamp((hit.Distance+radius-.084)/(travel.Magnitude+radius),.43,1) else 1
	-- Discrete scale levels avoid continuous size invalidations in a doorway.
	target=if target<.6 then .43 elseif target<.79 then .6 elseif target<.96 then .79 else 1
	self.scale=target
	return target
end

local function tool(self,id,side)
	local g=self.kits[id]
	if not g then
		g=Kit.new(id)
		if not g then return nil end
		g.side=1
		self.kits[id]=g
	end
	-- One geometry cache per selection even when input hands change.
	if g.side~=side then
		for i,cf in g.offsets do g.offsets[i]=mirror(cf) end
		g.grip=mirror(g.grip)
		g.model:SetAttribute("GripMirror",side<0)
		g.side=side
	end
	if self.tool~=g then
		if self.tool then self.tool:hide() end
		self.tool=g
	end
	return g
end

local function carried(self,p)
	local source=self.ctx.world.Items:FindFirstChild(self.item)
	if not source or not source.PrimaryPart or source:GetAttribute("State")~="Hand" then return end
	local owner=source:GetAttribute("Carrier")
	if owner==p.slot or self.awaiting and source==self.source and owner==0 then return source end
end

-- The cargo snapshot and the weld's State attribute can arrive in either
-- order. Only the very same prop last held here can start a follow-through.
local function followThrow(self,state,p,mode,id,dt)
	if not self.lastPalm or self.ctx.settings.reduced or (mode and (mode~="Cargo" or id~=self.item)) then return end
	local row=state.cargo and state.cargo[self.item]
	if self.mode=="Cast" then
		-- During skew the player row may still show the original grip.
		-- End the cast early only on a confirmed fresh pickup.
		if mode and row and row.state=="Hand" and row.slot==p.slot and carried(self,p) then return end
		self.castAge+=dt
		return if self.castAge<.303 then "Cast" else nil
	end
	local m=self.source
	if not m or m.Parent~=self.ctx.world.Items or not row or not row.prop then return end
	local carrier=m:GetAttribute("Carrier")
	if row.slot~=0 and row.slot~=p.slot or carrier~=0 and carrier~=p.slot then return end
	if m:GetAttribute("State")=="Flight" then
		-- Keep the pending instruction hidden if Flight arrives a frame
		-- before the empty inventory. putAway retires the cue with the palm.
		release(self)
		self.mode,self.castAge="Cast",0
		return "Cast"
	end
	local pending=if mode then carrier==0 else row.state=="Flight"
	if pending and m:GetAttribute("State")=="Hand" then
		-- Keep the duplicate hidden until the real prop leaves the hand.
		self.awaiting=(self.awaiting or 0)+dt
		if self.awaiting<.225 then return "Cargo" end
	end
	-- Carrier alone never confirms a throw.
	self.awaiting=nil
end

local function beltLink(self,id)
	if (id~="Triangle" and id~="Square") or not self.ctx.shared then return nil end
	local profiles=self.ctx.shared:FindFirstChild("Profiles")
	local link=profiles and profiles:FindFirstChild(id)
	if not link or not link.PrimaryPart then return nil end
	if link~=self.source and #link:GetChildren()~=link:GetAttribute("Count") then return nil end
	return link
end

local function present(self,eye,camera,p,now,reduced,dt)
	local ctx=self.ctx
	local id=self.item
	local size=camera.ViewportSize
	local aspect=size.X/math.max(size.Y,1)
	local tan=math.clamp(math.tan(math.rad(camera.FieldOfView*.5)),.47,1)
	local touch=ctx.mode()=="Touch"
	local side=if touch and not ctx.settings.lefty then -1 else 1
	local charge=ctx.input.charge
	local placing=charge and charge.key=="Drop"
	local armed=charge and charge.key=="Action"
	local cue,cast=ctx.castCue,0
	if cue then
		cue.age+=dt
		local row=ctx.state.cargo and ctx.state.cargo[id]
		if reduced or charge or cue.age>=.32 or cue.id~=id or self.mode~="Cargo" or not self.source
			or self.source.Parent~=ctx.world.Items or self.source:GetAttribute("Generation")~=cue.generation
			or not row or not row.prop or row.generation~=cue.generation
			or not ((row.state=="Hand" and row.slot==p.slot) or (row.state=="Flight" and row.slot==0)) then
			ctx.castCue,self.extend=nil,nil
		else
			armed=cue.age<=.2
			cast=math.min(Pose.prepare(cue.age),(self.extend or 0)+.5)
		end
	end
	-- Re-aim/cancel can interrupt the inward stroke. Ease out while the
	-- same prop is still held. A real release discards this offset outright.
	if self.extend and not reduced and self.source and self.source.Parent==ctx.world.Items then
		cast=math.max(cast,self.extend-dt*10)
	end
	if cast>0 or self.extend then self.nextCheck=0 end
	self.extend=if cast>0 then cast else nil
	local age=math.max(0,now-self.since)
	local t=math.clamp(age/.128,0,1)
	local owner=ctx.state.hunter
	local danger=owner and owner.target==p.slot and (owner.mode=="Plant" or owner.mode=="Lock" or owner.mode=="Pounce")
	-- Only a server-confirmed tool hold drives the insertion gesture.
	local apply=p.hold and (id=="Wedge" or id=="Battery") and not reduced
	local function follow(value,goal)
		local delta=goal-(value or 0)
		if reduced or math.abs(delta)<.002 then return goal end
		-- Up in a snatch, down at the weight of the thing.
		return goal-delta*math.exp((if delta>0 then -32 else -20)*dt)
	end
	local place=follow(self.lowered,if danger or placing then 1 else 0)
	local raise=follow(self.raised,if armed then 1 else 0)
	local work=follow(self.working,if apply and not danger then 1 else 0)
	self.lowered,self.raised,self.working=place,raise,work
	local function locate(frame,radius)
		local dip=if reduced then 0 else .44*(1-t)^2
		local tilt=if reduced then 0 else .042*(1-t)
		frame=(frame-Vector3.yAxis*dip)*A(-tilt,0,.4*tilt)
		local scale=clearance(self,eye,frame,radius,now)
		return eye*self.sway*scaled(frame,scale),scale
	end
	local profile=if self.mode=="Drill" then ctx.practice.tin else self.mode=="Kit" and beltLink(self,id)
	if self.mode=="Cargo" or profile then
		local source=profile or carried(self,p)
		if not source then return nil end
		if self.tool then self.tool:hide() self.tool=nil end
		local bag=skin(self,source,profile)
		local pose,radius,item,right,left,shape=Pose.load(id,aspect,tan,touch,side,place,raise,cast)
		if string.match(id,"^Glass%d*$") then
			if bag.side~=side then
				for i,part in bag.parts do
					if part.Name~="Handle" then continue end
					bag.handle=bag.handle or bag.offsets[i]
					bag.offsets[i]=A(0,Pose.handle(side),0)*bag.handle
				end
				bag.side=side
			end
			-- What is in it lies level, wherever its owner is looking.
			pose=C(pose.Position)*A(math.clamp(-math.asin(math.clamp(eye.LookVector.Y,-1,1)),-.75,.75),0,0)*pose.Rotation
		end
		local frame,scale=locate(pose,radius)
		bag:draw(self.batch,frame*scaled(item,scale),scale)
		return right and frame*scaled(right,scale),left and frame*scaled(left,scale),shape,scale
	end
	if self.skin then release(self) end
	local g=tool(self,id,side)
	if not g then return nil end
	if id=="Detector" then Kit.read(g,p.charges or 0,(p.scanAt or 0)-now,side) end
	local pose,radius=Pose.tool(id,aspect,tan,touch,side,place,raise,work)
	local frame,scale=locate(pose,radius)
	g:draw(self.batch,frame,scale)
	local hand=frame*scaled(g.grip,scale)
	return if side>0 then hand else nil,if side<0 then hand else nil,"Grip",scale
end

function Grip:step(dt:number)
	if self.closed then return end
	local ctx=self.ctx
	local state,p,camera=ctx.state,ctx.me,workspace.CurrentCamera
	local practice=state and p and p.practice and state.phase=="Lobby"
	local active=state and p and camera and (state.phase=="Active" or practice) and p.connected and p.life=="Up"
		and not state.paused and not p.rejoining and not ctx.modal and not ctx.stale
	local epoch=state and state.epoch
	local session=p and p.session
	if not active or camera~=self.camera or epoch~=self.epoch or session~=self.session then
		ctx.castCue=nil
		if self.mode then putAway(self) end
		ctx.shoveWindup=nil
		self.cover,self.raise,self.rate=0,0,0
		self.epoch,self.session,self.camera=epoch,session,camera
		if not active then return end
	end
	local now=ctx.now()
	local hold=p.hold or ctx.localHold
	if hold and hold.haul then hold=nil end
	local selected=p.belt[p.selected]
	local age=now-((p.shoveUntil or 0)-3)
	-- Only extend fully after acknowledgement. Render time, independent of
	-- snapshot corrections, also retracts a denied request without a second swing.
	local windup=ctx.shoveWindup
	if windup then
		if p.hand or hold or (selected and selected~="") or windup>=.417 then
			ctx.shoveWindup=nil
		elseif age>=0 and age<=.314 then
			age=math.max(.064,age)
			if age>.064 then ctx.shoveWindup=nil end
		else
			age=if windup<.30 then math.min(.064,.041+windup*.43) else .197+windup-.30
			ctx.shoveWindup=windup+dt
		end
	end
	-- A hand on the mouth and a hand on the crank answer the key, not the wire.
	local live=not practice
	local hush=live and (p.breath==true or ctx.localBreath==true)
	local winding=live and not hush and (p.winding==true or ctx.localWind==true)
	self.cover=math.clamp(self.cover+(if hush then dt/.15 else -dt/.24),0,1)
	self.raise=math.clamp(self.raise+(if winding then dt/.17 else -dt/.22),0,1)
	if self.raise>0 then
		-- It comes up to speed and runs down again. Half a turn a second is a
		-- hand at rest, and all that anybody sees with reduced motion.
		local pace=if not winding then 0 elseif ctx.settings.reduced then .5 else 2.1
		self.rate+=(pace-self.rate)*(1-math.exp(-(if winding then 3.4 else 7)*dt))
		self.turn=(self.turn+self.rate*dt*math.pi*2)%(math.pi*2)
	else self.rate=0 end
	local mode,id
	if practice then
		if p.practiceTin and ctx.practice and ctx.practice.tin then mode,id="Drill","Tin1" end
	elseif hold and hold.revive then mode,id="Assist",hold.id
	elseif p.hand then mode,id="Cargo",p.hand
	elseif self.raise>0 and not hold then mode,id="Dynamo","Dynamo"
	elseif selected and selected~="" then mode,id="Kit",selected
	elseif hold and hold.id~="Sign" and hold.id~="Confirm" then mode,id="Work",hold.id
	elseif age>=0 and age<=.314 then mode,id="Palm","Shove" end
	if self.lastPalm then
		local continuation=followThrow(self,state,p,mode,id,dt)
		if continuation then mode,id=continuation,self.item end
	end
	-- HaulView has the right hand, and whatever was in it.
	if ctx.haulView and ctx.haulView:busy() then mode,id=nil,nil end
	if not mode and self.cover>0 then mode,id="Hush","Hush" end
	if not mode then
		if self.mode then putAway(self) end
		return
	end
	local eye=camera.CFrame
	local character=ctx.player.Character
	local root=character and character:FindFirstChild("HumanoidRootPart")
	if not root or (eye.Position-root.Position).Magnitude>4.65 then
		if self.mode then putAway(self) end
		return
	end
	if id~=self.item or mode~=self.mode then
		if self.mode then putAway(self) end
		self.item,self.mode,self.since=id,mode,now
	end
	local reduced=ctx.settings.reduced
	living(self,eye,root,p,dt,mode=="Work" or mode=="Assist")
	local view=eye*self.sway
	local batch=self.batch
	table.clear(batch.parts)
	table.clear(batch.frames)
	local right,left,shape,scale,leftShape
	if mode=="Assist" then
		local aspect=camera.ViewportSize.X/math.max(1,camera.ViewportSize.Y)
		local lamp=ctx.workLamp and ctx.workLamp[hold.revive]
		local hand,brace,case=Pose.assist(now,hold,reduced,aspect,lamp and eye:ToObjectSpace(lamp))
		scale=clearance(self,eye,hand,.48,now)
		if hold.medkit then
			local bag=self.kits.FirstAid or Kit.aid(ctx.world)
			self.kits.FirstAid,self.tool=bag,bag
			local frame=view*scaled(case,scale)
			bag:draw(batch,frame,scale)
			left,leftShape=frame*scaled(bag.grip,scale),"Grip"
		else
			if self.tool then self.tool:hide() self.tool=nil end
			left=view*scaled(brace,scale)
		end
		right,shape=view*scaled(hand,scale),"Reach"
	elseif mode=="Cast" then
		local hand=Pose.toss(self.lastPalm,self.side,self.castAge,self.handScale)
		local size=clearance(self,eye,scaled(hand,1/self.handScale),.29,now)
		scale=math.min(size,self.handScale)
		local frame=eye*scaled(hand,scale/self.handScale)
		if self.side==1 then right=frame else left=frame end
		shape="Reach"
	elseif mode=="Dynamo" then
		local size=camera.ViewportSize
		local unit=Pose.dynamo(self.raise,self.turn,size.X/math.max(1,size.Y),math.tan(math.rad(camera.FieldOfView*.5)))
		local g=self.kits.Dynamo or dynamo()
		self.kits.Dynamo,self.tool=g,g
		scale=clearance(self,eye,unit,.42,now)
		wind(g,self.turn,if ctx.rules and ctx.rules.cellLeft then ctx.rules.cellLeft(p,now) else 1)
		local frame=view*scaled(unit,scale)
		g:draw(batch,frame,scale)
		left,right,shape=frame*scaled(g.grip,scale),frame*scaled(Pose.knob(self.turn),scale),"Grip"
	elseif mode=="Hush" then
		scale=1
	elseif mode=="Palm" then
		right,shape,scale=Pose.shove(view,age,reduced),"Reach",1
	elseif mode=="Work" then
		right,shape=Pose.operation(ctx,eye,id,now,hold,reduced,self.since,true)
		right,scale=eye*self.sway*eye:ToObjectSpace(right),1
	else
		right,left,shape,scale=present(self,eye,camera,p,now,reduced,dt)
	end
	local leading=right or left
	if leading and mode=="Cargo" and state.cargo and state.cargo[id] and state.cargo[id].prop then
		self.lastPalm=eye:ToObjectSpace(leading)
		self.side,self.handScale=if right then 1 else -1,scale
	end
	local leftScale,rightShape,rightScale=scale,shape,scale
	if self.cover>0 and not (left and right) then
		-- Whichever hand is free. The other keeps hold of what it has.
		local side=if left then 1 else -1
		local tan=math.tan(math.rad(camera.FieldOfView*.5))
		local palm=Pose.hush(self.cover,self.spent or 0,tan,side)
		local size=clearance(self,eye,palm,.2,now)
		palm=view*scaled(palm,size)
		if side<0 then left,leftShape,leftScale=palm,"Reach",size
		else right,rightShape,rightScale=palm,"Reach",size end
	end
	if not right and not left then putAway(self) return end
	local wide=if mode=="Cargo" and right and left then Pose.Wide else 0
	self.rig:show(batch,1,eye,right,rightShape,rightScale,nil,wide)
	self.rig:show(batch,-1,eye,left,leftShape or shape,leftScale,nil,wide)
	if not batch.model.Parent then batch.model.Parent=workspace end
	if #batch.parts>0 then workspace:BulkMoveTo(batch.parts,batch.frames,Enum.BulkMoveMode.FireCFrameChanged) end
end
return Grip
