-- Every locker door in the building, and the eye behind one of them.
-- The server decides who is inside. This only swings steel, and holds the
-- camera to a slot while somebody is standing behind it.
local HideView={}
HideView.__index=HideView
local C,A,V=CFrame.new,CFrame.Angles,Vector3.new
local pi,exp,sin,noise=math.pi,math.exp,math.sin,math.noise
local function ease(t) t=math.clamp(t,0,1) return t*t*(3-2*t) end

local YAW,UP,DOWN=math.rad(50),math.rad(24),math.rad(34)
-- Turn round, and let the door come to. Both are over in about a second.
local TURN,STEP=.62,.4
local OUT=.32
-- From the body the server parks in there: the louvres are 1.45 in front of
-- it. The eye goes to within a hand of them.
local EYE=V(0,1.48,-.66)
-- A little down, at the floor in front of the door.
local LOOK=-.09
local LENS,CLOSE=13,5
local REST=.2

-- Radians open, by seconds since it was touched.
local function enter(t,from)
	if t<.15 then return from+(1.3-from)*(1-(1-t/.15)^2) end
	if t<.36 then return 1.3 end
	if t<.86 then return 1.3*(1-((t-.36)/.5)^2) end
	-- Steel meets steel, and does not quite stay met the first time.
	return .05*math.max(0,sin((t-.86)*pi/.14))*(if t<1 then 1 else 0),t>1
end
local function leave(t,from)
	if t<.26 then return from+(1.5-from)*(1-(1-t/.26)^2) end
	if t<1.2 then return 1.5+.05*sin((t-.26)*9)*exp(-(t-.26)*3) end
	return REST+(1.5-REST)*(1-ease((t-1.2)/1.7)),t>2.9
end
-- It does not open this one. It takes it.
local function rip(t,from)
	if t<.1 then return from+(2.06-from)*(t/.1) end
	return 1.92-.3*exp(-(t-.1)*4.2)*math.abs(sin((t-.1)*13)),t>1.6
end
local function shut(t,from)
	return from*(1-ease(t/.3)),t>.3
end
HideView.swing={Enter=enter,Leave=leave,Rip=rip,Shut=shut}

local function folder(self)
	if not self.folder or not self.folder.Parent then
		local scene=self.ctx.world:FindFirstChild("Scenery")
		self.folder=scene and scene:FindFirstChild("Hides")
	end
	return self.folder
end
local function row(self,id)
	if type(id)~="string" then return nil end
	local r=self.doors[id]
	if r and r.door.Parent then return r end
	self.doors[id]=nil
	local group=folder(self)
	local model=group and group:FindFirstChild(id)
	local door=model and model:FindFirstChild("Door")
	local hinge=door and door:GetAttribute("Hinge")
	local handle=self.ctx.world.Handles:FindFirstChild(id)
	local inside=handle and handle:GetAttribute("Inside")
	if not hinge or not inside then return nil end
	-- A few were never shut properly. The server built those already turned,
	-- so their pivot reads closed with the door that far open.
	local ajar=door:GetAttribute("Ajar") or 0
	r={id=id,door=door,hinge=hinge,inside=inside,ajar=ajar,angle=ajar,drawn=ajar,lean=0,hung=0,push=0}
	self.doors[id]=r
	return r
end
local function draw(r)
	local angle=r.angle-r.push
	if math.abs(angle-r.drawn)<.0012 and r.lean==r.hung then return end
	r.drawn,r.hung=angle,r.lean
	r.door:PivotTo(r.hinge*A(0,angle-r.ajar,0)*A(0,0,r.lean))
end
local function play(self,r,kind)
	r.kind,r.at,r.from=kind,self.clock,r.angle
	r.pull=nil
	self.moving[r]=true
end
local function settle(self,r,angle)
	r.kind,r.pull,r.angle,r.lean,r.push=nil,nil,angle,0,0
	self.moving[r]=nil
	draw(r)
end

function HideView.new(ctx)
	return setmetatable({ctx=ctx,doors={},moving={},clock=0,lookAt=0,fov=0,close=0,air=0,seed=(os.clock()*7)%100},HideView)
end

function HideView:cue(kind,_pos,detail)
	if kind~="HideIn" and kind~="HideOut" and kind~="CrawlerFound" then return end
	local r=row(self,detail)
	if not r then return end
	if kind=="HideIn" then
		r.lean=0
		play(self,r,"Enter")
	elseif kind=="CrawlerFound" then
		r.lean=.045
		play(self,r,"Rip")
		if self.inside and self.inside.id==detail then
			-- Whatever happens next wants an ordinary eye to start from.
			self:release(true)
		end
	elseif r.kind~="Rip" then
		play(self,r,"Leave")
	end
end

-- The lens belongs to whoever last changed it. If that was not us, let go.
local function lens(self,camera,narrow)
	if self.wide and (self.camera~=camera or math.abs(camera.FieldOfView-self.seen)>.05) then
		self.wide,self.camera,self.seen=nil,nil,nil
	end
	if not self.wide then
		if narrow<.05 then return end
		self.wide,self.camera=camera.FieldOfView,camera
	end
	local value=self.wide-narrow
	if narrow<.05 then value=self.wide end
	if camera.FieldOfView~=value then camera.FieldOfView=value end
	self.seen=camera.FieldOfView
	if narrow<.05 then self.wide,self.camera,self.seen=nil,nil,nil end
end
-- Out of the slot. A person who walked out gets the step. A person who was
-- taken gets nothing.
function HideView:release(cut)
	local inside=self.inside
	if not inside then return end
	self.inside=nil
	self.torn=if cut then self.clock else nil
	if cut then
		self.fov=0
		if self.camera then lens(self,self.camera,0) end
		self.out=nil
	else self.out={at=self.clock,from=inside.eye} end
end

local function dark(self,base,want,dt)
	local wick=self.wick
	self.glow=(self.glow or 0)+(want-(self.glow or 0))*(1-exp(-dt*(if want>0 then .8 else 9)))
	if self.glow<.01 then
		if wick then wick.part:Destroy() self.wick=nil end
		return
	end
	if not wick then
		-- The eye getting used to it, and only from in here: a shape with an
		-- edge, on the other side of the slats.
		local p=Instance.new("Part")
		p.Name="Slit"
		p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
		p.Transparency=1
		p.Size=V(.2,.2,.2)
		local l=Instance.new("SpotLight")
		l.Face=Enum.NormalId.Front
		l.Angle,l.Range,l.Brightness=112,15,0
		l.Color=Color3.fromRGB(146,172,188)
		l.Shadows=false
		l.Parent=p
		p.Parent=workspace
		wick={part=p,light=l,last=0}
		self.wick=wick
	end
	if base and wick.base~=base then
		wick.base=base
		wick.part.CFrame=base*C(0,3.4,-1.7)*A(-.62,0,0)
	end
	local lights=self.ctx.lights
	local value=self.glow*.5*(if lights and lights.gain then lights.gain() else 1)
	if math.abs(value-wick.last)>.006 then
		wick.last=value
		wick.light.Brightness=value
	end
end

local function lungs(self,me,dt)
	local ctx=self.ctx
	local held=me.breath==true
	local target=if held then 0 else 1
	self.air+=(target-self.air)*(1-exp(-dt*(if held then 7 else 2.4)))
	self.breath=((self.breath or 0)+dt*2*pi/(if me.winded then 1.1 else 2.4))%(2*pi)
	if ctx.settings.reduced then return 0,0 end
	local y=.026*self.air*sin(self.breath)
	local z=.012*self.air*sin(self.breath+.6)
	if held and ctx.rules and ctx.rules.airLeft then
		-- The last three seconds are in the shoulders.
		local left=ctx.rules.airLeft(me,ctx.now())
		local shake=ease((3-left)/3)*.007
		y+=shake*noise(self.clock*6.1,self.seed)
		z+=shake*noise(self.clock*5.3,self.seed+20)
	end
	return y,z
end

-- Turn a heading back toward the slot harder the nearer it gets to the edge.
local function hold(last,want,limit)
	if want*last>=0 and math.abs(want)>math.abs(last) then
		want=last+(want-last)*(1-(math.min(1,math.abs(last)/limit))^5)
	end
	return math.clamp(want,-limit,limit)
end

-- Ahead of input, so everything that reads the camera reads the held one.
-- Position is ours for one frame at a time. Heading is handed back to the
-- ordinary camera script, which carries on from wherever it was left.
function HideView:early(dt)
	local ctx=self.ctx
	local me,s=ctx.me,ctx.state
	local camera=workspace.CurrentCamera
	if not camera then return end
	local id=me and me.hide
	local free=s and s.phase=="Active" and me and me.connected~=false and me.life=="Up" and not ctx.biteCamera
		and camera.CameraType==Enum.CameraType.Custom
	local r=if id and free and not (self.torn and self.clock-self.torn<1.5) then row(self,id) else nil
	if self.inside and (not r or r~=self.inside.row) then self:release(not free) end
	if r and not self.inside then
		local rel=r.inside:VectorToObjectSpace(camera.CFrame.LookVector)
		self.inside={id=id,row=r,at=self.clock,from=self.last or camera.CFrame.Position,
			yaw0=math.atan2(-rel.X,-rel.Z),pitch0=math.asin(math.clamp(rel.Y,-1,1)),yaw=0,pitch=LOOK}
		self.out,self.torn=nil,nil
	end
	local inside=self.inside
	local want=0
	if inside then
		local t=self.clock-inside.at
		local base=r.inside
		-- Where it was last heard or seen. A face that backs away from something nobody
		-- has noticed is a detector.
		local threat=if ctx.dread then ctx.known else ctx.threat
		-- Nobody keeps their face against the slats once it is that near.
		local near=if threat and threat.distance then math.clamp((9-threat.distance)/6,0,1) else 0
		if threat and threat.mode=="Check" and near>0 then near=1 end
		self.close+=(near-self.close)*(1-exp(-dt*(if near>self.close then 2.6 else .8)))
		local y,z=lungs(self,me,dt)
		local eye=base*(EYE+V(0,y-.05*self.close,z+.34*self.close))
		local yaw,pitch
		if t<TURN then
			local k=ease(t/TURN)
			yaw,pitch=inside.yaw0*(1-k),inside.pitch0+(LOOK-inside.pitch0)*k
		else
			local rel=base:VectorToObjectSpace(camera.CFrame.LookVector)
			yaw=hold(inside.yaw,math.atan2(-rel.X,-rel.Z),YAW)
			pitch=hold(inside.pitch,math.asin(math.clamp(rel.Y,-1,1)),if rel.Y>0 then UP else DOWN)
		end
		inside.yaw,inside.pitch=yaw,pitch
		if t<STEP then eye=inside.from:Lerp(eye,ease(t/STEP)) end
		inside.eye=eye
		local frame=base.Rotation*A(0,yaw,0)*A(pitch,0,0)+eye
		camera.CFrame=frame
		camera.Focus=frame*C(0,0,-2)
		want=(LENS+CLOSE*self.close)*ease((t-.2)/.6)
		self.fov=want
		local grid=s.grid
		local room=me.room
		local lit=grid and room and (grid.machines and grid.machines[room] or grid.wards and grid.wards[room])
		dark(self,base,if lit or t<.8 then 0 else 1,dt)
	else
		self.close=0
		if self.fov>0 then
			self.fov*=exp(-dt*9)
			if self.fov<.05 then self.fov=0 end
		end
		if self.wick then dark(self,nil,0,dt) end
		local out=self.out
		if out then
			local t=(self.clock-out.at)/OUT
			if t>=1 or not free then self.out=nil else
				local cf=camera.CFrame
				camera.CFrame=cf.Rotation+out.from:Lerp(cf.Position,ease(t))
				-- Or the body turns to face where it thinks the eye is looking from.
				camera.Focus=camera.CFrame*C(0,0,-2)
			end
		end
		self.last=if free and not self.out then camera.CFrame.Position else nil
	end
	if free and (self.fov>0 or self.wide) then lens(self,camera,self.fov) end
end

-- A hand on a handle takes the door with it.
local function pull(self,hold,now)
	local r=hold and hold.id and hold.id:sub(1,4)=="Hide" and row(self,hold.id)
	if not r or r.kind and r.kind~="Shut" then return end
	local span=math.max(.05,(hold.finish or now+.3)-(hold.start or now))
	local k=math.clamp((now-(hold.start or now))/span,0,1)
	r.kind=nil
	r.pull=self.clock
	r.angle=math.max(r.angle,.62*k*k)
	self.moving[r]=true
end
-- Its weight against the door, and then the door coming back.
local function lean(self,dt)
	local threat=self.ctx.threat
	local best,range
	if threat and threat.mode=="Check" and threat.position then
		for _,r in self.doors do
			local d=(r.hinge.Position-threat.position).Magnitude
			if d<7 and (not range or d<range) then best,range=r,d end
		end
	end
	for _,r in self.doors do
		local want=0
		if r==best and not r.kind and r.angle<.02 then
			want=.017+.011*noise(self.clock*1.3,self.seed)
		elseif r.push==0 then continue end
		r.push+=(want-r.push)*(1-exp(-dt*5))
		if want==0 and r.push<.0008 then r.push=0 end
		draw(r)
	end
end

function HideView:step(dt)
	self.clock+=dt
	local ctx=self.ctx
	local s=ctx.state
	if not s then return end
	if self.epoch~=s.epoch and folder(self) then
		self.epoch=s.epoch
		for _,model in self.folder:GetChildren() do
			local r=row(self,model.Name)
			if r then settle(self,r,r.ajar) end
		end
	end
	if s.phase=="Active" then
		local now=ctx.now()
		for _,p in s.crew do
			if p.hold and p.connected then pull(self,p.hold,now) end
		end
		if ctx.localHold then pull(self,ctx.localHold,now) end
	end
	for r in self.moving do
		if r.kind then
			local angle,done=HideView.swing[r.kind](self.clock-r.at,r.from)
			r.angle=angle
			if done then
				-- It stays the way it was left.
				r.kind=nil
				self.moving[r]=nil
			end
		elseif not r.pull or self.clock-r.pull>.12 then play(self,r,"Shut") end
		draw(r)
	end
	if self.clock>=self.lookAt then
		self.lookAt=self.clock+.5
		-- A cue can be missed by somebody who has only just arrived.
		for _,r in self.doors do
			if r.kind or r.pull or r.angle<.05 then continue end
			local handle=ctx.world.Handles:FindFirstChild(r.id)
			if handle and handle:GetAttribute("Occupied")==true then play(self,r,"Shut") end
		end
	end
	lean(self,dt)
end

function HideView:destroy()
	self:release(true)
	if self.camera then lens(self,self.camera,0) end
	if self.wick then self.wick.part:Destroy() self.wick=nil end
	for _,r in self.doors do if r.door.Parent then settle(self,r,r.ajar) end end
	table.clear(self.moving)
end
return HideView
