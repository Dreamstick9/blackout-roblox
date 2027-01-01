-- The only light that goes where you go. It is held in a hand and not bolted to
-- the view: it arrives a little late and rides the stride. It is also the one thing
-- in here that can be trusted. It does not flicker, it does not shake, and it is never
-- out without somebody having been told why. TorchSign says how much is left in it.
-- The body gives a friend's beam its bearing, the head carries its pitch.
local Players=game:GetService("Players")
local V,C,R,RGB=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local sin,cos,exp,min,max,abs,clamp,rad,pi=math.sin,math.cos,math.exp,math.min,math.max,math.abs,math.clamp,math.rad,math.pi
local noise=math.noise
local FLAT=V(1,0,1)
local BASE=C(.38,-.29,-.4)*R(-.09,0,0)
-- First-person hides the fitted suit after the fall. Follow the lowered
-- viewpoint's height and keep the lamp pointed at the floor until rescued.
local FALLEN=C(.38,-2.54,-.4)*R(-.56,0,0)
local SHOULDER=V(.24,-.28,-.08)
-- Half as wide again as it is easy to hold, so that one can walk by it, and no hard edge:
-- TorchView lays a brighter core inside and the spill goes on outside of it. A cracked one
-- is smaller and weaker, and just as steady.
local WIDE,REACH=62,75
local THROW,SHARED,SPILL=2.4,1.7,.34
local MATE_WIDE,MATE_REACH=52,46
local WORSE,WORSE_REACH=.8,58
-- With nothing left in it there is still this much. It is not much, and it is always there.
local EMBER=.22
-- White paper a hand away would be a white hole. It is turned down for what is this close,
-- slowly enough that nobody sees it done.
local CLOSE,OPEN,SHY=2.2,7.5,.56
local LIMIT=rad(4.5)
-- The wrist. It goes a hair past and comes back.
local PULL,LOOSE=16,.72
-- As he comes this near it goes down once, slowly, and comes back. Not again for this long,
-- and not before he has been gone.
local NEAR,GONE=26,34
local PASS,AGAIN,DEEP=1.9,30,.5
-- Two staged ones are never closer together than this.
local APART=8
local TURNS=2.1

local Lamp={}
Lamp.__index=Lamp
Lamp.Limit,Lamp.Near,Lamp.Ember,Lamp.Again=LIMIT,NEAR,EMBER,AGAIN

local function smooth(t) t=clamp(t,0,1) return t*t*(3-2*t) end

-- Light for charge. All of it until there is a fifth left, hardly less until there is a
-- twentieth, and then down to the ember without a step anywhere.
function Lamp.power(cell:number):number
	if cell>=.2 then return 1 end
	if cell>=.05 then return .78+.22*smooth((cell-.05)/.15) end
	return EMBER+(.78-EMBER)*smooth(cell/.05)
end
local tones={{0,RGB(242,152,76)},{.06,RGB(255,214,156)},{.25,RGB(255,238,208)},{1,RGB(255,244,224)}}
function Lamp.tone(cell:number):Color3
	for i=2,#tones do
		local a,b=tones[i-1],tones[i]
		if cell<b[1] then return a[2]:Lerp(b[2],clamp((cell-a[1])/(b[1]-a[1]),0,1)) end
	end
	return tones[#tones][2]
end
-- He is there. Somebody with a hand on the switch of the world takes it half way down and
-- gives it back: one wave, a good deal slower than any fault. row remembers the last one.
function Lamp.shade(row,clock:number,distance:number?,calm:boolean?):number
	local near=distance~=nil and distance<(if row.near then GONE else NEAR)
	if near and not row.near and not calm and clock-(row.passed or -math.huge)>=AGAIN then row.passed=clock end
	row.near=near
	local t=clock-(row.passed or -math.huge)
	if calm or t>=PASS then return 1 end
	return 1-DEEP*sin(pi*t/PASS)^2
end
-- One cycle to a pair of footfalls, over the lengths the feet are heard at.
function Lamp.stride(s,root,me,dt:number)
	local at=root.Position
	local moved=if s.at then ((at-s.at)*FLAT).Magnitude else 0
	s.at=at
	-- A placed body did not walk there.
	if moved>dt*30+1 then moved=0 end
	local speed=if dt>0 then moved/dt else 0
	s.speed+=(speed-s.speed)*(1-exp(-10*dt))
	local long=if me.life=="Down" then 2.2 elseif me.crouch then 2.7 elseif me.sprint and s.speed>15 then 4 else 3.5
	s.phase=(s.phase+moved/long*pi)%(2*pi)
	return s
end

local function beam(parent,name,angle,range,brightness,shadows)
	local light=Instance.new("SpotLight")
	light.Name=name
	light.Color=Lamp.tone(1)
	light.Angle,light.Range,light.Brightness=angle,range,brightness
	light.Face,light.Shadows=Enum.NormalId.Front,shadows
	light.Parent=parent
	return light
end
local function create(head,mine)
	local mount=Instance.new("Attachment")
	mount.Name="ShoulderLamp"
	mount.CFrame=BASE
	-- The shadowed cone carries. The held torch lays a brighter core inside it.
	-- The spill is the floor in front of your boots and what one brushes past.
	local main=beam(mount,"Beam",if mine then WIDE else MATE_WIDE,if mine then REACH else MATE_REACH,if mine then THROW else SHARED,true)
	if mine then main:SetAttribute("OwnTorch",true) end
	local spill=if mine then beam(mount,"Spill",124,17,SPILL,false) else nil
	if spill then spill:SetAttribute("OwnTorch",true) end
	mount.Parent=head
	return {mount=mount,main=main,spill=spill,pass={},b=main.Brightness,t=24,s=SPILL}
end

function Lamp.new(ctx,rays)
	local self=setmetatable({ctx=ctx,rays=rays,crew={},glow=0,aim=nil,vy=0,vp=0,walk={phase=0,speed=0},
		run=0,rest=0,steady=0,pant=0,lungs=0,turn=0,rate=0,wound=0,look=0,open=1,count=0,hand={},news={}},Lamp)
	-- Anybody staging something may ask what the torch is on, or put it out.
	ctx.torch=self
	return self
end

-- Only the wearer's beam can anticipate a local press. Other views
-- and the sound cue wait for the accepted action. A lost intent expires.
local function shown(self,me)
	local trial=self.trial
	if trial then
		local ctx=self.ctx
		if ctx.stale or ctx.state.paused or me.rejoining or trial.epoch~=ctx.state.epoch
			or trial.session~=me.session or (me.lampSeq or 0)>=trial.seq
			or os.clock()>=trial.expires then
			self.trial=nil
		else return trial.on end
	end
	return me.lamp==true
end

function Lamp:press(seq:number)
	local me=self.ctx.me
	local on=not shown(self,me)
	-- Give the network time for a retransmission before reconciling a
	-- dropped press. Never let an unacknowledged preview become permanent.
	local rtt=self.ctx.player:GetNetworkPing()
	local timeout=clamp(.3+2*rtt,.42,.85)
	self.trial={on=on,epoch=self.ctx.state.epoch,session=me.session,seq=seq,expires=os.clock()+timeout}
end

-- Out for this long, whatever is left in it. A staged thing is not standing
-- there when it comes back, so it is hardly ever refused: a figure that is gone between two
-- frames in plain light looks worse than a light that goes out. The slow one waits half a
-- minute after it. See hold.
function Lamp:cut(seconds:number):boolean
	local now=os.clock()
	if now-(self.cutAt or -math.huge)<APART then return now<(self.cutUntil or 0) end
	self.cutAt,self.cutUntil=now,now+seconds
	return true
end
-- Is a point inside this many degrees of the beam, and is the beam alight?
function Lamp:finds(point:Vector3,degrees:number):boolean
	local cf=self.cframe
	-- An ember finds nothing.
	if not cf or self.glow<=EMBER+.03 then return false end
	local d=point-cf.Position
	return d.Magnitude>.01 and d.Unit:Dot(cf.LookVector)>=cos(rad(degrees))
end

local function clear(self)
	if self.mist then self.mist:Destroy() self.mist=nil end
	self.trial=nil
	for _,rig in self.crew do rig.mount:Destroy() end
	table.clear(self.crew)
	if self.view then self.view:away() end
	self.aim,self.cframe,self.glow=nil,nil,0
end
function Lamp:destroy()
	clear(self)
	if self.view then self.view:destroy() end
	self.view=false
	if self.sign then self.sign:destroy() end
	self.sign=false
	if self.ctx.torch==self then self.ctx.torch=nil end
end

-- The model is a luxury. The light has to work on its own.
local function viewer(self)
	if self.view~=nil or self.clock<self.look then return self.view end
	self.look=self.clock+1
	self.looks=(self.looks or 0)+1
	local fine,view=pcall(function()
		local module=script.Parent:FindFirstChild("TorchView")
		return module and require(module).new(self.ctx,self.rays) or nil
	end)
	if not fine then
		-- A checkout without the module has nothing to report.
		if typeof(script)=="Instance" then warn("[BLACKOUT] Torch / "..tostring(view)) end
		view=false
	end
	if view~=nil or self.looks>10 then self.view=view or false end
	return self.view
end

-- And so is what is written about it.
local function signer(self)
	if self.sign~=nil then return self.sign end
	local fine,sign=pcall(function()
		local module=script.Parent:FindFirstChild("TorchSign")
		return module and require(module).new(self.ctx) or nil
	end)
	if not fine and typeof(script)=="Instance" then warn("[BLACKOUT] Torch / "..tostring(sign)) end
	self.sign=fine and sign or false
	return self.sign
end

local function charge(ctx,row)
	local rules=ctx.rules
	if row.cell==nil or not rules or not rules.cellLeft then return 1 end
	return rules.cellLeft(row,ctx.now())
end

local function put(rig,light,key,value,step)
	local last=rig[key]
	if value==last or abs(value-last)<(step or .012) and value~=0 then return end
	rig[key]=value
	light.Brightness=value
end
local function tint(rig,cell)
	local n=math.floor(clamp(cell,0,1)*24+.5)
	if n==rig.t then return end
	rig.t=n
	local tone=Lamp.tone(n/24)
	rig.main.Color=tone
	if rig.spill then rig.spill.Color=tone end
end

-- Where the wrist is, as an angle off the middle of the view. The aim is kept
-- in the world, so a turn of the head leaves it behind by itself.
local function wrist(self,eye,dt)
	local d=self.aim and eye:VectorToObjectSpace(self.aim)
	local yaw,pitch=0,0
	if not d or d.Z>-.4 or (eye.Position-self.from).Magnitude>8 then self.vy,self.vp=0,0
	else yaw,pitch=math.atan2(-d.X,-d.Z),math.asin(clamp(d.Y,-1,1)) end
	self.from=eye.Position
	local n=max(1,math.ceil(dt*120))
	local h=dt/n
	for _=1,n do
		self.vy+=(-PULL*PULL*yaw-2*LOOSE*PULL*self.vy)*h
		self.vp+=(-PULL*PULL*pitch-2*LOOSE*PULL*self.vp)*h
		yaw+=self.vy*h
		pitch+=self.vp*h
	end
	local off=math.sqrt(yaw*yaw+pitch*pitch)
	if off>LIMIT then yaw,pitch=yaw*LIMIT/off,pitch*LIMIT/off end
	self.aim=eye:VectorToWorldSpace((R(0,yaw,0)*R(pitch,0,0)).LookVector)
	return yaw,pitch
end

local function toward(self,key,want,k)
	local v=self[key]
	v+=(want-v)*(1-exp(-k))
	self[key]=v
	return v
end
-- Everything the arm does besides lag. Angles, then a shift of the hand.
local function sway(self,me,root,yaw,pitch,dt)
	local ctx,clock=self.ctx,self.clock
	local walk=ctx.eye and ctx.eye.walk
	if not walk then walk=if root then Lamp.stride(self.walk,root,me,dt) else self.walk end
	local pace=min(1.5,walk.speed/14)
	local run=toward(self,"run",if me.sprint and walk.speed>15 then 1 else 0,6*dt)
	local rest=toward(self,"rest",if walk.speed<1 then 1 else 0,1.6*dt)
	local held=me.breath==true or ctx.localBreath==true
	local still=toward(self,"steady",if held then 1 else 0,(if held then 12 else 2)*dt)
	local wound=self.wound
	-- The pace is in it already. Three degrees to either side five times a second was a beam that
	-- nobody could see by.
	local big=(1+.25*run)*pace
	local a,b=sin(walk.phase),sin(2*walk.phase)
	yaw+=rad(.8)*big*a
	pitch+=rad(.6)*big*b-rad(4.6)*run+rad(1.2)*rest
	-- Lungs under the arm, then a hand that is never quite empty of thought.
	-- Counted on from where it is. Out of breath and back again is no jump of the hand.
	local pant=toward(self,"pant",if me.winded then 1 else 0,4*dt)
	self.lungs=((self.lungs or 0)+dt*2*pi/(2.4-1.3*pant))%(2*pi)
	local breath=sin(self.lungs)*(1-still)
	pitch+=rad(.32+.3*pant)*breath
	local drift=1-.75*still
	yaw+=rad(.75)*noise(clock*.31,3.7)*drift
	pitch+=rad(.6)*noise(clock*.27,8.1)*drift
	local spent=0
	if held and ctx.rules and ctx.rules.airLeft then spent=clamp(1-ctx.rules.airLeft(me,ctx.now())/3,0,1) end
	-- Not from fear. A beam that shakes is a beam nobody can see by.
	if spent>.02 then
		yaw+=rad(1.1)*spent*noise(clock*7.3,1.3)
		pitch+=rad(.95)*spent*noise(clock*8.1,6.9)
	end
	if wound>.02 then
		yaw+=rad(1.5)*wound*cos(self.turn)
		pitch+=wound*(rad(1.3)*sin(self.turn)-rad(3))
	end
	local off=math.sqrt(yaw*yaw+pitch*pitch)
	if off>LIMIT then yaw,pitch=yaw*LIMIT/off,pitch*LIMIT/off end
	return yaw,pitch,.022*big*a,.015*big*b+.028*rest-.085*run+.006*breath
end

-- Out of the hand and hanging off an arm that is being thrown about. It ends
-- up underneath the face that is looking for yours.
function Lamp.seized(act,calm:boolean?):CFrame
	local k,side,t=act.scale or 1,act.side or 1,act.at or 0
	local from=act.stage*(V(.55*side,2.45,.72)*k)
	local aim=CFrame.lookAt(from,act.focus)
	if calm then return aim end
	local wild=exp(-2.7*t)
	return aim*R(-1.05*wild*cos(t*13.1)+.06*sin(t*23)+.22*(act.slip or 0),1.6*wild*sin(t*16.3)+.08*sin(t*29)+.5*(act.jar or 0),0)
end

local function mist(self,head,eye)
	local ctx=self.ctx
	if not ctx.frost or self.frost==ctx.frost then return end
	self.frost=ctx.frost
	if ctx.settings.reduced or self.glow<.18 or (ctx.chill or 0)<.38 or ctx.me.breath or ctx.localBreath then return end
	local pin=self.mist
	if not pin or pin.Parent~=head then
		if pin then pin:Destroy() end
		pin=Instance.new("Attachment")
		pin.Name="Cold exhale"
		local puff=Instance.new("ParticleEmitter")
		puff.Name="Vapour"
		puff.Texture="rbxasset://textures/particles/smoke_main.dds"
		puff.Rate,puff.LightEmission,puff.LightInfluence=0,0,1
		puff.Speed,puff.Lifetime=NumberRange.new(.7,1.2),NumberRange.new(.5,.76)
		puff.Size=NumberSequence.new(.13,.74)
		puff.Transparency=NumberSequence.new(.84,1)
		puff.EmissionDirection=Enum.NormalId.Front
		puff.Acceleration=V(0,.63,0)
		puff.Parent,pin.Parent=pin,head
		self.mist=pin
	end
	pin.CFrame=head.CFrame:ToObjectSpace(eye*C(.05,-.26,-.85))
	pin.Vapour:Emit(3)
end

function Lamp:step(camera,dt:number?)
	local ctx=self.ctx
	local clock=os.clock()
	dt=clamp(dt or clock-(self.clock or clock),0,.1)
	self.clock=clock
	local me=ctx.me
	local active=ctx.state and ctx.state.phase=="Active" and me and camera
	if not active then
		if self.trial or next(self.crew) then clear(self) end
		if self.sign then self.sign:away() end
		return
	end
	for slot,rig in self.crew do
		local mate=ctx.state.crew[slot]
		if not mate or not mate.connected or not rig.mount.Parent then
			rig.mount:Destroy()
			self.crew[slot]=nil
		end
	end
	for slot,mate in ctx.state.crew do
		if not mate.connected then continue end
		local mine=mate.slot==me.slot
		local player=if mine then ctx.player else Players:GetPlayerByUserId(mate.userId)
		local character=player and player.Character
		local head=character and character:FindFirstChild("Head")
		local rig=self.crew[slot]
		if rig and rig.mount.Parent~=head then
			rig.mount:Destroy()
			self.crew[slot],rig=nil,nil
		end
		if not head then
			if mine and self.view then self.view:away() end
			continue
		end
		if not rig then
			rig=create(head,mine)
			self.crew[slot]=rig
		end
		local cell=charge(ctx,mate)
		-- The close lens takes the torch for the kill. Never wash the room.
		local on=not mate.fatalAt and not mate.death and (if mine then shown(self,me) else mate.lamp==true)
		-- When the wearer is caught, the light stays fastened to their
		-- moving harness. It cannot follow the cutaway camera or wash
		-- over the rescuer when a casualty rolls onto the floor.
		local aimed=mine and mate.life=="Up"
		if mine then self:hold(rig,head,character,camera,mate,cell,on,aimed,dt)
		else self:follow(rig,head,mate,cell,on) end
	end
end

-- A torch is not a detector. It is only as nervous as whoever is holding it, who
-- knows what they have heard and seen and nothing else.
local function told(ctx) return if ctx.dread then ctx.known else ctx.threat end

-- Ran dry, and nobody has wound it. Off by choice is dark, empty is not.
local function dry(row,mate,cell)
	if mate.lamp==true or mate.hide then row.dry=false
	elseif cell<=0 then row.dry=true end
	return row.dry==true
end
-- Somebody else's light, and the first sign that they have company.
function Lamp:follow(rig,head,mate,cell,on)
	local ctx=self.ctx
	local lit=dry(rig,mate,cell) and not mate.fatalAt and not mate.death or on
	if rig.main.Enabled~=lit then rig.main.Enabled=lit end
	if not lit then return end
	local threat=told(ctx)
	local far=if threat and threat.position and threat.mode~="Dormant" and threat.mode~="Recess"
		then (threat.position-head.Position).Magnitude else nil
	put(rig,rig.main,"b",SHARED*Lamp.power(cell)*Lamp.shade(rig.pass,self.clock,far,ctx.settings.reduced)
		*(if mate.torch=="Cracked" then WORSE else 1))
	tint(rig,cell)
	self:harness(rig,head,mate)
end
function Lamp:harness(rig,head,mate)
	local ctx=self.ctx
	local lens=ctx.workLamp and ctx.workLamp[mate.slot]
	local fitted=lens and ctx.workLampHead and ctx.workLampHead[mate.slot]==head
	local tilt=mate.life=="Up" and head:GetAttribute("TorchPitch")
	rig.mount.CFrame=if fitted then head.CFrame:ToObjectSpace(lens) elseif mate.life=="Down" then FALLEN
		elseif tilt then C(BASE.Position)*R(rad(tilt),0,0) else BASE
end

-- How much of it is wanted for what is right in front of the glass, 0 to 1 in its own time.
local function shy(self,eye,dt,calm)
	self.count+=1
	if self.count%4==1 then
		local hit=workspace:Raycast(eye.Position,eye.LookVector*OPEN,self.rays)
		self.space=if self.ctx.reading then 0 else hit and hit.Distance or OPEN
	end
	local want=SHY+(1-SHY)*smooth((self.space-CLOSE)/(OPEN-CLOSE))
	self.open+=(want-self.open)*(if dt==0 then 1 else 1-exp(-(if calm then 1.6 else 2.6)*dt))
	return self.open
end

function Lamp:hold(rig,head,character,camera,me,cell,on,aimed,dt)
	local ctx,clock=self.ctx,self.clock
	local calm=ctx.settings.reduced==true
	-- The crank. It takes a moment to come up to speed and runs down again.
	local turning=aimed and not me.hide and (me.winding==true or ctx.localWind==true)
	self.rate+=((if turning then TURNS else 0)-self.rate)*(1-exp(-(if turning then 3.4 else 7)*dt))
	self.turn=(self.turn+self.rate*dt*2*pi)%(2*pi)
	self.wound=clamp(self.wound+(if turning then dt/.2 else -dt/.3),0,1)
	-- A crack is a blow first and a worse torch afterwards.
	local cracked=me.torch=="Cracked"
	if cracked~=rig.cracked then
		-- A new body gets its old torch back without the blow.
		if cracked and rig.cracked==false then
			self.shockAt=clock
			local mix=ctx.audio and ctx.audio.mix
			if mix and mix.shot then mix:shot("Glass",head.Position,40,1,.86,4) end
		end
		rig.cracked=cracked
		rig.main.Range=if cracked then WORSE_REACH else REACH
	end
	local sign=signer(self)
	-- What it will say when the other end has heard of the crank. Never less than a moment ago.
	local level=if sign then sign:level(me,cell,turning,clock) else cell
	-- A hand on the crank is a light, whatever the switch says. The server switches it on.
	local lit=(dry(rig,me,cell) or turning) and not me.fatalAt and not me.death or on
	if rig.main.Enabled~=lit then rig.main.Enabled=lit end
	if rig.spill and rig.spill.Enabled~=(lit and aimed) then rig.spill.Enabled=lit and aimed end

	local want=0
	if lit then
		-- The hand on the crank is the lamp, while it turns.
		want=max(Lamp.power(level),.8*self.wound)
		local threat=aimed and told(ctx)
		if self.cutAt~=rig.cutAt then rig.cutAt,rig.pass.passed=self.cutAt,self.cutAt-PASS end
		want*=Lamp.shade(rig.pass,clock,if threat and threat.mode~="Dormant" and threat.mode~="Recess" then threat.distance else nil,calm)
		if sign and not calm then want*=sign:nod(clock) end
		if cracked then want*=WORSE end
		if clock<(self.cutUntil or 0) then want=0 end
		if self.shockAt and not calm then
			local since=clock-self.shockAt
			want*=if since<.16 then 0 elseif since<.5 then .35+.65*(since-.16)/.34 else 1
			if since>=.5 then self.shockAt=nil end
		end
	end
	if sign then
		local h=self.news
		h.lit,h.turning,h.cracked,h.up,h.dt,h.clock=on,turning,cracked,aimed,dt,clock
		sign:step(me,cell,h)
	end
	-- A filament, not a pixel.
	self.glow+=(want-self.glow)*(1-exp(-dt*(if calm then 7 elseif want>self.glow then 24 else 34)))
	if abs(want-self.glow)<.004 then self.glow=want end
	-- Nothing has been drawn for the first press yet. Start where it will be.
	if dt==0 then self.glow=want end
	local cold=ctx.chill or 0
	local glow=self.glow*(1-.12*cold)*(if aimed then shy(self,camera.CFrame,dt,calm) else 1)
	local angle=(if cracked then WIDE-4 else WIDE)-4*cold
	if abs(rig.main.Angle-angle)>.15 then rig.main.Angle=angle end
	tint(rig,max(level,.3*self.wound))
	put(rig,rig.main,"b",(if aimed then THROW else SHARED)*glow)
	if rig.spill then put(rig,rig.spill,"s",SPILL*glow,.003) end

	local view=viewer(self)
	local act=me.life=="Grabbed" and ctx.bites and ctx.bites[me.slot]
	if act then
		if view then view:away() end
		self.cframe=Lamp.seized(act,calm)
		rig.mount.CFrame=head.CFrame:ToObjectSpace(self.cframe)
		self.aim=nil
		return
	elseif not aimed then
		if view then view:away() end
		self.aim,self.cframe=nil,nil
		if lit then self:harness(rig,head,me) end
		return
	end
	local eye=camera.CFrame
	mist(self,head,eye)
	local yaw,pitch,x,y=0,0,0,0
	if calm then self.aim=nil else
		yaw,pitch=wrist(self,eye,dt)
		yaw,pitch,x,y=sway(self,me,character:FindFirstChild("HumanoidRootPart"),yaw,pitch,dt)
	end
	self.yaw,self.pitch=yaw,pitch
	local source
	if view then
		local h=self.hand
		h.eye,h.camera,h.me,h.dt,h.calm,h.clock=eye,camera,me,dt,calm,clock
		h.yaw,h.pitch,h.x,h.y=yaw,pitch,x,y
		h.on,h.glow,h.cell,h.cracked=lit,glow,level,cracked
		h.turn,h.turning,h.tone=self.turn,turning,rig.main.Color
		-- Movement runs through here. A broken model must not take it along.
		local fine,at=pcall(view.step,view,h)
		if fine then source=at else
			warn("[BLACKOUT] Torch / "..tostring(at))
			pcall(view.destroy,view)
			self.view=false
		end
	end
	if not source then
		local at=SHOULDER+V(x,y,0)
		source=eye*(C(at)*R(0,yaw,0)*R(pitch,0,0))
		if workspace:Raycast(eye.Position,source.Position-eye.Position,self.rays) then source=eye*(R(0,yaw,0)*R(pitch,0,0)) end
	end
	self.cframe=source
	if ctx.torchPitch and clock>=(self.nextPitch or 0) then
		self.nextPitch=clock+.125
		ctx.torchPitch(math.round(math.deg(math.asin(clamp(source.LookVector.Y,-1,1)))))
	end
	if lit or glow>0 then rig.mount.CFrame=head.CFrame:ToObjectSpace(source) end
end

return Lamp
