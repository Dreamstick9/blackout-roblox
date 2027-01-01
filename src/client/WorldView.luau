-- Presentation follows one authoritative clock. Changing a lens cannot move power.
local Relay=require(script.Parent.RelayView)
local World={}
World.__index=World
local C,A,V,RGB,M=CFrame.new,CFrame.Angles,Vector3.new,Color3.fromRGB,Enum.Material
local dim=RGB(89,95,95)
local green=RGB(180,232,187)
local white=RGB(248,241,208)
local amber=RGB(244,173,73)
-- Small backlit keys. By day the exposed pilot keeps its original brightness.
local keyGreen,keyAmber=RGB(103,163,115),RGB(182,112,37)
-- What they are on the long night. A seated thing is paint, a turned one an ember. White is
-- only ever the sign of a room that is safe.
local EMBER,MOSS,LENS=RGB(150,92,38),RGB(52,82,58),V(.58,.55,1)
local FLAG=RGB(54,90,58)
-- A third more light in the whole building than it was built with, and every step of Brightness
-- in the settings on top of it. In stops, so that what is black stays black and what is a shape
-- becomes a thing. The lift has a light of its own, and only the setting reaches that.
local LIFT,STEP=.4,.35
World.Lift,World.Step=LIFT,STEP
local function ease(t) t=math.clamp(t,0,1) return t*t*(3-2*t) end
local function tint(part,on,color,off)
	if not part then return end
	part.Material=if on then M.Neon else M.SmoothPlastic
	part.Color=if on then color else off or dim
end
local function seat(part,on,night,color,off)
	if not night then tint(part,on,color,off) return end
	if not part then return end
	part.Material=M.SmoothPlastic
	part.Color=if on then MOSS else (off or dim):Lerp(RGB(24,20,14),.5)
end

function World.new(ctx)
	local self=setmetatable({ctx=ctx,relay=Relay.new(),boards={},motors={},circuits={},drives={},flags={},proofs={},connections={},teeth={},nextAt=0},World)
	local scene=ctx.world:WaitForChild("Scenery")
	if ctx.player then
		self.display=UserSettings():GetService("UserGameSettings")
		-- Asked once. Picking up a pad does not make it a different screen.
		self.handheld=ctx.mode~=nil and ctx.mode()=="Touch"
		if not self.handheld then self.gear=require(script.Parent.LowGear).new() end
		self.relay:balance(self.display.SavedQualityLevel.Value,ctx.settings.lamps,self.handheld)
		if ctx.world:GetAttribute("Detailed") then
			self.lighting=game:GetService("Lighting")
			self.baseEV=self.lighting.ExposureCompensation
			self.ev=self.baseEV
			self.life=require(script.Parent.LampLife).new(ctx,self.relay)
			ctx.lights={
				fail=function(place,seconds) return self:fail(place,seconds) end,
				surge=function(place) return self:surge(place) end,
				room=function(at) return self.life:where(at) end,
				-- What this display is doing to every other lamp in the scene.
				gain=function() return self.relay.base end,
			}
			-- The bay also goes dark in the state. This is only the first to say so.
			local cue=ctx.shared and ctx.shared:FindFirstChild("Cue")
			if cue then
				table.insert(self.connections,cue.OnClientEvent:Connect(function(kind)
					if kind=="FinaleDark" then self.life:finale() end
				end))
			end
		end
	end
	self.car=scene:WaitForChild("Car")
	self.box=self.car:FindFirstChild("RunStation")
	if self.box then
		self.drawbar,self.drop,self.slots,self.seconds={},0,{},{}
		for i=1,4 do
			self.slots[i]={self.car:FindFirstChild("Seat"..i.."_1",true),self.car:FindFirstChild("Seat"..i.."_2",true)}
		end
		for i=1,20 do self.seconds[i]=self.box["Second"..i] end
	else
		self.pull=self.car.Pull.CFrame
	end
	self.shutter=scene:FindFirstChild("FreightSeal",true)
	if self.shutter then self.shutterOrigin=self.shutter:GetPivot() end
	self.console=scene:FindFirstChild("FreightDisplay",true)
	self.index={}
	for _,id in {"Return","Clutch"} do
		local head=scene:FindFirstChild("Index"..id)
		if not head then continue end
		local tip=head.Pointer
		local pivot=tip.CFrame*C(0,-.29,0)*A(0,0,2.5)
		self.index[id]={pointer=tip,pivot=pivot,label=head:FindFirstChild("Reference",true)}
	end
	self.header={self.car:FindFirstChild("Manifest1",true),self.car:FindFirstChild("Manifest2",true)}
	for i=1,20 do self.teeth[i]=self.car:FindFirstChild("Tick"..i) end
	local function register(obj)
		self.relay:add(obj)
		if self.drawbar and obj:IsA("BasePart") and obj:GetAttribute("Carriage") then
			self.drawbar[obj]=obj.CFrame
			obj.CFrame-=V(0,self.drop,0)
		end
		local position=obj:GetAttribute("WheelOffset")
		if position and obj:IsA("MeshPart") then obj.CFrame=obj.Parent.Parent:GetPivot()*position end
		local drive=obj:IsA("MeshPart") and obj:GetAttribute("Drive")
		-- The fitted six-blade fan follows the original cylinder, whose
		-- local negative X is the exhaust rotor axis.
		if obj.Name=="Spinner" and obj:IsA("BasePart") and obj.Parent.Name=="ExhaustCasting" then
			drive="Spinner"
		end
		local travel=obj:GetAttribute("GateTravel")
		if travel and obj:IsA("BasePart") then
			self.flags[obj]={key=obj:GetAttribute("Key"),base=obj.CFrame,travel=travel}
		end
		if drive then self.drives[obj]={kind=drive,base=obj.CFrame,casts=obj.CastShadow} end
		if obj:IsA("Light") and obj:GetAttribute("Circuit") then
			self.circuits[obj]={code=obj:GetAttribute("Circuit"),live=obj:GetAttribute("Live") or obj.Brightness,
				machineOnly=obj:GetAttribute("MachineOnly")==true,
				emission=obj.Color,delay=obj:GetAttribute("StrikeDelay"),
				at=if self.life and obj.Parent:IsA("BasePart") then obj.Parent.CFrame.Position else nil,
				color=obj.Parent:GetAttribute("LiveColor") or obj.Color}
			self.nextAt,self.ranked=0,nil
		end
		if self.life and obj:IsA("Light") then self.life:add(obj,self.circuits[obj]) end
	end
	-- The last lift hangs in here and is not the building. Nothing in it is on a circuit
	-- or a calibration, and none of it is frightened of what is standing on it. ClimbView
	-- has every lamp in there.
	local climb=scene:FindFirstChild("Climb")
	for _,obj in scene:GetDescendants() do
		if not climb or obj~=climb and not obj:IsDescendantOf(climb) then register(obj) end
	end
	table.insert(self.connections,scene.DescendantAdded:Connect(function(obj)
		if climb==nil or climb.Parent~=scene then climb=scene:FindFirstChild("Climb") end
		if climb and (obj==climb or obj:IsDescendantOf(climb)) then return end
		register(obj)
	end))
	table.insert(self.connections,scene.DescendantRemoving:Connect(function(obj)
		if self.life then self.life:remove(obj) end
		self.relay:remove(obj)
		if self.drawbar then self.drawbar[obj]=nil end
		self.circuits[obj],self.drives[obj],self.flags[obj]=nil,nil,nil
	end))
	for _,model in scene:GetChildren() do
		if model.Name:sub(1,5)=="Board" then
			local keys={}
			for j=1,9 do keys[j]=model:FindFirstChild("K"..j) end
			local strips={}
			for i=1,5 do strips[i]=model:FindFirstChild("Wait"..i) end
			table.insert(self.boards,{code=model.Name:sub(6),label=model:FindFirstChild("Primary",true),keys=keys,pilot=model.Pilot,strips=strips})
		elseif model.Name:sub(1,5)=="Motor" then
			local id=model.Name:sub(6)
			local handle=ctx.world.Handles[id]
			self.motors[id]={handle=handle,room=handle:GetAttribute("Room"),body=model,origin=model.Dial:GetPivot(),turn=0}
		end
	end
	return self
end

-- Number the tubes along the longer side of each ceiling, once. A room dies
-- and strikes in that order, never as one switch.
local function rank(self)
	self.ranked=true
	local rooms={}
	for _,data in self.circuits do
		if not data.at then continue end
		local list=rooms[data.code]
		if not list then list={} rooms[data.code]=list end
		table.insert(list,data)
	end
	for _,list in rooms do
		local lo,hi=list[1].at,list[1].at
		for _,data in list do lo,hi=lo:Min(data.at),hi:Max(data.at) end
		local span=hi-lo
		local wide=span.X>=span.Z
		local function along(p) return if wide then p.X+p.Z*.07 else p.Z+p.X*.07 end
		table.sort(list,function(a,b) return along(a.at)<along(b.at) end)
		for i,data in list do data.order=if #list>1 then (i-1)/(#list-1) else 0 end
	end
end
local function middle(world,code)
	local room=world.Rooms:FindFirstChild(code)
	return room and room.CFrame.Position
end
-- On the long night the building does it a room at a time. How many rooms are
-- nearer to `from` than this is, so that one and its walks go together.
local ROOM_UP,ROOM_DOWN=.35,.40
local function ring(world,from,d)
	local n=0
	for _,room in world.Rooms:GetChildren() do
		if room.CFrame and (room.CFrame.Position-from).Magnitude<d-1 then n+=1 end
	end
	return n
end
-- How long one tube waits, and how it goes. A transfer crosses a ceiling. The
-- generator lights the building outward from its own floor. When that runs
-- out, the dark starts where you are standing and leaves. At night it is the
-- other way about: it starts at the far end, and comes.
local function turn(self,data,old,new,floor)
	if not data.order or old>0 and new>0 then return nil,nil end
	local up=new>0
	local wait=data.order*(if up then .92 else .78)+(if up then .16 else 0)
	if floor then
		local world=self.ctx.world
		local from=middle(world,if up then "L03" else self.ctx.me and self.ctx.me.room or "") or data.at
		local to=if data.code=="" then data.at else middle(world,data.code) or data.at
		local d=(to-from).Magnitude
		if self.ctx.state.night then
			local n=ring(world,from,d)
			local last=#world.Rooms:GetChildren()
			return data.order*.3+(if up then n*ROOM_UP else math.max(0,last-n)*ROOM_DOWN),if up then "Strike" else "Die"
		end
		wait=wait*.35+(if up then math.min(2,d/95) else math.min(4.4,d/42))
	end
	return wait,if up then "Strike" else "Die"
end

-- At night the board says it in the names on its own caps. Before the generator
-- turns there is only what the bay has of its own, and none of it can be moved.
local function readout(self,g,arrow,night)
	local p=g.pending
	if not night then return if p then g.primary.." "..string.rep("›",arrow).." "..p.room else "FEED   "..g.primary end
	if g.dead then return "BAY ONLY" end
	local names=self.ctx.rules and self.ctx.rules.Rooms or {}
	local name=names[if p then p.room else g.primary] or g.primary
	return if p then name:upper().."  "..string.rep("›",arrow) elseif self.out then "OUT  "..name:upper() else "ON   "..name:upper()
end
-- The brightest thing in a black room was the lamp that says there is no power.
function World:pilots(g,night)
	for _,board in self.boards do
		local color=if g.pending then amber
			elseif night then (if g.wards[board.code] or g.machines[board.code] then white else EMBER)
			elseif board.code==g.primary then green else white
		if board.glow==color and board.small==night then continue end
		board.glow,board.small=color,night
		board.lens=board.lens or board.pilot.Size
		board.pilot.Size=if night then board.lens*LENS else board.lens
		tint(board.pilot,true,color)
	end
end

function World:feed(s)
	local g=s.grid
	if self.life and not self.ranked then rank(self) end
	local floor=self.floor~=nil and self.floor~=(g.wards[""]==true)
	self.floor=g.wards[""]==true
	-- A new shift, the title card and a rejoin are cuts, not events.
	local event=self.life and s.phase=="Active" and self.fed==s.epoch and not self.ctx.settings.reduced
	self.fed=if s.phase=="Active" then s.epoch else nil
	if s.phase=="Active" and s.lift and s.lift.started and self.life
		and not g.machines.L09 and not g.wards.L09 and g.primary=="L09" then self.life:finale() end
	local gain=self.relay:balance(if self.display then self.display.SavedQualityLevel.Value else 0,
		self.ctx.settings and self.ctx.settings.lamps,self.handheld,self.behind)
	for light,data in self.circuits do
		local primary=g.machines[data.code]
		local ward=g.wards[data.code]
		local factor=gain*(if primary then 1 elseif ward and not data.machineOnly then .54 else 0)
		if data.value==factor then continue end
		if data.value and Relay.slight(data.value,factor) then
			-- LowGear, a hundredth at a time. That is not something that happens to a lamp.
			if not self.relay.ramp[light] then
				light.Brightness*=factor/data.value
				data.value=factor
			end
			continue
		end
		local source=data.emission or data.color
		local colour=if factor==0 or primary then source else source:Lerp(RGB(159,224,202),.46)
		local glass=if not light.Parent:IsA("BasePart") then nil
			elseif factor==0 then dim elseif primary then data.color else RGB(159,215,191)
		data.glass=if factor>0 then glass else nil
		if data.value==nil then
			light.Enabled=factor>0
			light.Brightness=data.live*factor
			light.Color=colour
			if glass then tint(light.Parent,factor>0,glass) end
		else
			local wait,style
			if event then wait,style=turn(self,data,data.value,factor,floor) end
			self.relay:rescale(light,data.live*factor,colour,glass,
				if style then wait elseif self.ctx.settings and self.ctx.settings.reduced then nil else data.delay,style)
		end
		data.value=factor
	end
	local p=g.pending
	local lock=math.clamp(math.ceil(g.coolUntil-self.ctx.now()),0,5)
	local arrow=if p then math.clamp(4-math.ceil(p.at-self.ctx.now()),1,3) else 0
	self.relay:update(g,arrow)
	self:pilots(g,s.night~=nil)
	local out=s.night~=nil and not g.dead and g.machines~=nil and not g.machines[g.primary]
	if self.out~=out or self.lastPrimary~=g.primary or self.nextFeed~=(p and p.room) or self.lock~=lock or self.arrow~=arrow or self.dead~=g.dead then
		self.dead,self.out=g.dead,out
		self.lock,self.arrow=lock,arrow
		self.lastPrimary=g.primary
		self.nextFeed=p and p.room
		local words=readout(self,g,arrow,s.night)
		for _,board in self.boards do
			board.label.Text=words
			-- A name is longer than a number.
			if s.night then board.label.TextSize=17 end
			for i,b in board.strips do tint(b,i<=lock,amber) end
			for i,k in board.keys do
				local code="L0"..i
				tint(k,(not out and g.primary==code) or (p and p.room==code),if g.primary==code then keyGreen else keyAmber,RGB(207,204,182))
			end
		end
	end
end

function World:instruments(s,now)
	local night=s.night~=nil
	for tab,info in self.flags do
		local leaf=s.doors[info.key]
		if leaf and info.open~=leaf.open then
			info.open=leaf.open
			tab.CFrame=info.base+V(0,if leaf.open then info.travel else 0,0)
		end
	end
	local lift=s.lift
	if self.console then
		local readout=if s.phase=="Won" then "CAR AWAY" elseif lift.armed then "ARMED"
			elseif s.jobs.stowed then "CASE IN" else "STANDBY"
		local message=("09  FREIGHT\n %s\n%d OF %d"):format(readout,lift.aboard,lift.count)
		if self.console.Text~=message then self.console.Text=message end
	end
	if self.armed~=lift.armed then
		self.armed=lift.armed
		if self.pull then self.car.Pull.CFrame=self.pull*C(0,if lift.armed then -.55 else 0,0) end
	end
	for i=1,4 do
		local p=s.crew[tostring(i)]
		local aboard=p and p.connected and p.aboard and p.life~="Grabbed"
		local connected=p and p.connected
		seat(self.car:FindFirstChild("Hook"..i),aboard,night,keyGreen,if connected then RGB(168,104,42) else dim)
		if self.slots then
			local note=if not connected then "─" elseif not aboard then "OUT" elseif p.life=="Down" then "BENCH"
				elseif lift.signed and lift.signed[tostring(i)] then "SIGNED" else "IN"
			local words="0"..i.."   "..note
			for _,label in self.slots[i] do if label.Text~=words then label.Text=words end end
		end
	end
	for i,id in {"generator","chemicals","ventilation"} do
		seat(self.car:FindFirstChild("Proof"..i),s.jobs[id],night,keyGreen,RGB(45,56,47))
	end
	for id,ref in self.index do
		local mark=if id=="Return" then s.jobs.returnMark else s.jobs.clutchMark
		if ref.current~=mark or ref.target~=s.jobs.target then
			ref.target=s.jobs.target
			ref.current=mark
			local goal=if mark==0 then -2.5 else (mark-2)*math.rad(58)
			ref.targetAngle=goal
			ref.from=if mark==0 or self.epoch~=s.epoch then nil else ref.angle
			ref.at=0
			if not ref.from then
				ref.angle=goal
				ref.pointer.CFrame=ref.pivot*A(0,0,goal)*C(0,.29,0)
			end
			ref.label.Text=(if mark==s.jobs.target then "SET   /   " else "MATCH   /   ")..string.rep("I",s.jobs.target)
			ref.label.TextColor3=if mark==s.jobs.target then green else white
		end
	end
	local scene=self.ctx.world.Scenery
	local bus=scene:FindFirstChild("Bus")
	if bus then
		for _,id in {"Triangle","Square"} do
			local part=bus["Flag"..id]
			local ref=self.proofs[id]
			if not ref or ref.part~=part then
				ref={part=part,base=part.CFrame}
				self.proofs[id]=ref
			end
			local seated=s.jobs.seated[id]==true
			if ref.up~=seated or ref.night~=night then
				ref.up,ref.night=seated,night
				part.CFrame=ref.base+V(0,if seated then .20 else 0,0)
				seat(part,seated,night,RGB(95,171,123),RGB(176,132,88))
				-- It comes up right beside the face of whoever is fitting the next one. Old paint on
				-- old iron, and not a card.
				if night then
					part.Material=if seated then M.Slate else M.CorrodedMetal
					if seated then part.Color=FLAG end
				end
			end
		end
	end
	local mat=scene:FindFirstChild("Evidence")
	if mat and (self.theft~=s.jobs.theft or self.pinned~=night) then
		for i=1,4 do seat(mat["Lamp"..i],s.jobs.theft or not night,night,if s.jobs.theft then green else RGB(240,88,40),RGB(150,62,34)) end
		self.pinned=night
		self.spring=self.spring or mat.Spring.CFrame
		mat.Spring.CFrame=self.spring+CFrame.identity.UpVector*(if s.jobs.theft then .062 else 0)
		self.theft=s.jobs.theft
	end
	local n=if lift.started then math.clamp(math.floor(math.max(lift.charge or 0,now-lift.started)),0,20) else 0
	if self.n~=n then
		for j,part in self.teeth do tint(part,j<=n,amber) end
		if self.box then
			for j,part in self.seconds do tint(part,j<=n,if n==20 then keyGreen else keyAmber,RGB(50,51,43)) end
			self.car.Elapsed.Print.Ink.Text=("%02d"):format(n)
		end
		self.n=n
	end
	if self.box then
		local flag=self.car.Flag.Print.Ink
		local words=if n==20 then "FULL" elseif lift.armed then (if lift.started then "RUN" else "WAIT") else "PULL"
		if flag.Text~=words then flag.Text=words end
	end
	local title=if lift.armed then ("L09    /    %02d S     ·     %d OF %d"):format(n,lift.aboard,lift.count)
		else ("FREIGHT     /     %d OF %d"):format(lift.aboard,lift.count)
	for _,label in self.header do if label.Text~=title then label.Text=title end end
	for _,motor in self.motors do
		local count=motor.handle:GetAttribute("Teeth") or 0
		if motor.count~=count or motor.night~=night then
			for i=1,6 do
				tint(motor.body["Tooth"..i],i<=count,if night then (if i==6 then MOSS else EMBER) elseif count==6 then green else amber)
			end
			motor.count,motor.night=count,night
		end
	end
	local d=self.ctx.world.Scenery:FindFirstChild("Cradles")
	if d then
		for _,id in {"Bars","Stripes","Dots"} do
			local on=s.jobs.seated[id]==true
			if self[id]~=on or self.locks~=night then seat(d["Lock"..id],on,night,green,RGB(185,136,64)) self[id]=on end
		end
		self.locks=night
	end
end

-- Only restore a displaced counter camera if it still shows our shot.
-- Another scripted view may have taken it over without changing its mode.
local function releaseCounter(self)
	local camera=self.camera
	if camera and self.previous and camera.CameraType==Enum.CameraType.Scriptable
		and camera.CFrame==self.counterPose then
		camera.CameraType=self.previous
	end
	self.camera,self.previous,self.counterPose,self.counterRest=nil,nil,nil,nil
end

-- The title card. Low on the floor at the far end of the bay, with the lift a
-- small lit box and everything beside it left to the imagination.
local EYE,AIM=V(32.2,-3.7,-9.4),V(0,.1,3.6)
function World:counter(size)
	local world=self.ctx.world
	if not world.Markers:FindFirstChild("Arrival") then
		local car=world.Markers.Car.CFrame
		return CFrame.lookAt(car:PointToWorldSpace(V(14,1.4,-25)),car:PointToWorldSpace(V(7,-.9,-1)))
	end
	local sill=world.Markers.CarSill.Position
	-- A phone held upright only has room for the car itself.
	local tall=size.X<550 and size.Y>size.X
	return CFrame.lookAt(sill+EYE,sill+(if tall then V(0,.4,0) else AIM))
end
-- Slower than anyone can see it move, and never on the same path twice.
local function drift(t)
	return C(.32*math.sin(t*.071),.08*math.sin(t*.113),0)
		*A(.0042*math.sin(t*.059),.0068*math.sin(t*.083),.0022*math.sin(t*.047))
end
function World:updateCamera(s)
	local camera=workspace.CurrentCamera
	if not camera then return end
	local training=s.phase=="Lobby" and self.ctx.me.practice==true
	local boarding=self.training and s.phase=="Active"
	self.training=training
	local lobby=s.phase=="Lobby" and not training
	if lobby and (self.camera~=camera or camera.CameraType~=Enum.CameraType.Scriptable or self.viewport~=camera.ViewportSize) then
		if self.camera~=camera then releaseCounter(self) end
		self.camera=camera
		if camera.CameraType~=Enum.CameraType.Scriptable then self.previous=camera.CameraType end
		self.viewport=camera.ViewportSize
		local cf=self:counter(self.viewport)
		camera.CameraType=Enum.CameraType.Scriptable
		camera.CFrame=cf
		self.counterRest,self.counterAt=cf,os.clock()
		self.counterPose=camera.CFrame
		camera.Focus=cf*C(0,0,-20)
	elseif lobby and self.counterRest and not self.ctx.settings.reduced and not self.ctx.intro
		and camera.CFrame==self.counterPose then
		-- Only while the shot is still ours. A film rail may have taken it.
		camera.CFrame=self.counterRest*drift(os.clock()-self.counterAt)
		self.counterPose=camera.CFrame
	elseif not lobby and (self.camera or boarding) then
		local character=self.ctx.player.Character
		if character and character:FindFirstChildOfClass("Humanoid") then camera.CameraSubject=character:FindFirstChildOfClass("Humanoid") end
		local slot=tostring(self.ctx.me.slot)
		local site=self.ctx.me.practice and self.ctx.world.Scenery:FindFirstChild("Practice")
		local spawn=if site then site["Start"..slot] else self.ctx.world.Spawns[slot]
		camera.CFrame=spawn.CFrame*C(0,1.48,0)
		camera.CameraType=Enum.CameraType.Custom
		releaseCounter(self)
	end
end
-- The job stamp survives power loss. Only a live machine can turn.
-- A released handwheel returns to its stop over the shorter arc.
local rate=2*math.pi/3
local function spin(m,t)
	if t==m.turn then return end
	m.turn=t
	m.body.Dial:PivotTo(m.origin*A(0,0,t*rate))
end

function World:motion(s,now,dt,eye)
	local reset=self.epoch~=s.epoch
	self.epoch=s.epoch
	local live=s.phase=="Active" and not s.paused
	if self.drawbar then
		local down=s.lift.armed
		if down~=self.down then
			self.dropTime=if down and not reset and live and not self.ctx.settings.reduced then 0 else 1
			self.down=down
		end
		local t=math.min(1,self.dropTime+dt/.22)
		self.dropTime=t
		local distance=if down then (176/280)*t*t*(3-2*t) else 0
		if distance~=self.drop then
			self.drop=distance
			for part,rest in self.drawbar do part.CFrame=rest-V(0,distance,0) end
		end
	end
	for _,m in self.motors do
		if reset then spin(m,0) m.home=nil end
		m.held=false
	end
	if live then
		for _,p in s.crew do
			local h=p.hold
			local m=h and not h.haul and self.motors[h.id]
			if not m or not p.connected or p.life~="Up" then continue end
			if not s.grid.machines[m.room] or now>=h.finish then continue end
			m.held=true
			m.home=nil
			local t=math.clamp(now-h.start,0,6)
			if math.abs(t-m.turn)>=1/34 then spin(m,t) end
		end
	end
	for _,m in self.motors do
		if m.held or m.turn==0 then continue end
		if not m.home then
			m.home=(m.turn+1.5)%3-1.5
			m.elapsed=0
		end
		m.elapsed+=dt
		local t=if self.ctx.settings.reduced then 1 else math.min(1,m.elapsed/.26)
		spin(m,m.home*(1-t)^3)
		if t==1 then m.home=nil end
	end
	for _,ref in self.index do
		if not ref.from then continue end
		local t=if self.ctx.settings.reduced then 1 else math.min(1,ref.at+dt/.126)
		ref.at=t
		ref.angle=ref.from+(ref.targetAngle-ref.from)*t*t*(3-2*t)
		ref.pointer.CFrame=ref.pivot*A(0,0,ref.angle)*C(0,.29,0)
		if t==1 then ref.from=nil end
	end
	for part,drive in self.drives do
		if reset then
			drive.last,drive.nextAt,drive.angle,drive.speed=now,now,0,0
			part.CFrame=drive.base
		end
		local distance=if eye then (part.Position-eye).Magnitude else math.huge
		local elapsed=now-(drive.last or now)
		if elapsed>=0 and now<(drive.nextAt or -1) then continue end
		local turbine=drive.kind=="Turbine"
		local id=if turbine then "Crank" else "Fan"
		local powered=s.grid.machines[if turbine then "L03" else "L06"]
		local proof=if turbine then s.jobs.generator else s.jobs.ventilation
		-- Turned over by hand once, at night, it is what makes the feed.
		local moving=live and (if s.night then proof else powered and (proof or (self.motors[id] and self.motors[id].held)))
		drive.last=now
		drive.nextAt=now+(if distance>74 then .15 elseif distance>42 then .06 else .025)
		local step=math.clamp(elapsed,0,.2)
		drive.speed=math.clamp((drive.speed or 0)+(if moving then 1.1 else -.92)*step,0,1)
		if not turbine and drive.casts then
			-- Never strobe the torch through six motor-driven blades.
			part.CastShadow=drive.speed==0 and not moving
		end
		if drive.speed>0 and distance<=74 then
			drive.angle=((drive.angle or 0)+step*drive.speed*(if turbine then -4.8 else 9.6))%(2*math.pi)
			part.CFrame=drive.base*(if drive.kind=="Spinner" then A(-drive.angle,0,0) else A(0,0,drive.angle))
		end
	end
end

function World:clatter(kind,push)
	if not self.rattleView then
		self.rattleView=require(script.Parent.RattleView)
		self.rattles={}
		self.ctx.rattles=self.rattles
	end
	-- Anything the pumps are shaking goes back on its seat before it is struck.
	if self.ctx.steady then self.ctx.steady(kind) end
	self.rattleView.start(self.rattles,self.ctx,kind,push)
end

-- The eye does not get used to this. Leaving a lit room costs a second or two
-- of near blindness, and eight seconds of dark buys back almost nothing.
-- Use the operator's room rather than camera direction, so looking at a
-- warning lamp cannot pump the exposure or illuminate a distant corridor.
function World:expose(s,dt)
	if not self.lighting then return end
	local me=self.ctx.me
	local offset=0
	if me and s.phase=="Active" and not self.ctx.settings.reduced then
		local lit=s.grid.machines[me.room] or s.grid.wards[me.room]
		local step=math.min(dt,.1)
		if (lit==true)~=self.lit then
			-- The opening frame of a shift is neither an entrance nor an exit.
			self.iris=if self.lit==nil then 9 else 0
			self.stale=if lit then self.shade or 0 else 0
			self.lit,self.shade=lit==true,0
		end
		self.iris+=step
		self.shade+=step
		if lit then
			-- Tubes are white for a moment after enough of the other thing.
			offset=.11*ease(self.stale/5)*math.exp(-self.iris/.42)
		else
			offset=-.17*ease(self.iris/.28)*math.exp(-self.iris/1.35)+.03*ease((self.shade-2)/6)
		end
	else self.lit=nil end
	local ctx=self.ctx
	local lift=if s.phase=="Active" and s.night and not (ctx.climb and ctx.climb.on or ctx.climbLight and ctx.climbLight.on) then LIFT else 0
	-- Into a shift and into the lift it comes on slower than anybody can see.
	self.lifted=if self.lifted==nil or s.phase~="Active" or self.raised~=s.epoch then lift
		else self.lifted+math.clamp(lift-self.lifted,-.25*dt,.25*dt)
	self.raised=s.epoch
	local own=STEP*math.clamp(ctx.settings.brightness or 0,-1,2)
	-- And whatever has just been let in on them from outside.
	self.ev=self.baseEV+self.lifted+own+offset+(ctx.glare or 0)
	local now=self.lighting.ExposureCompensation
	if math.abs(now-self.ev)>.0015 or offset==0 and not self.ctx.glare and now~=self.ev then
		self.lighting.ExposureCompensation=self.ev
	end
end
-- On Automatic, a desk that does not keep up. See LowGear.
local function strain(self,s,dt)
	if not self.gear or self.display.SavedQualityLevel.Value~=0 then return end
	local ctx=self.ctx
	local shut=ctx.veil~=nil and ctx.veil.alpha>=1
	local hands=ctx.input and ctx.input.bindings
	local seen=not shut and not s.paused and not (hands and hands.inactive)
	local amount=self.gear:step(dt,seen,shut,next(self.relay.ramp)==nil)
	self.behind=if amount>0 then amount else nil
end
-- Scripted trouble in a room or a walk, by code, name or position.
function World:fail(place,seconds) return self.life~=nil and self.life:fail(place,seconds) end
function World:surge(place) return self.life~=nil and self.life:surge(place) end

function World:step(dt)
	self.relay:fade(dt)
	local ctx=self.ctx
	local s,now=ctx.state,ctx.now()
	self:expose(s,dt)
	strain(self,s,dt)
	if self.rattles and next(self.rattles) then self.rattleView.step(self.rattles,s,dt,ctx.settings.reduced) end
	self:updateCamera(s)
	if self.shutter and (s.phase=="Won" or self.closeAt) then
		if s.phase=="Won" then
			self.closeAt=self.closeAt or os.clock()
			local t=math.min(1,(os.clock()-self.closeAt)/.96)
			if t~=(self.closed or -1) then
				self.shutter:PivotTo(self.shutterOrigin-V(0,t*t*(3-2*t)*9.94,0))
				self.closed=t
			end
		else
			self.shutter:PivotTo(self.shutterOrigin)
			self.closeAt,self.closed=nil,nil
		end
	end
	if os.clock()>=self.nextAt then
		self.nextAt=os.clock()+.1
		self:feed(s)
		self:instruments(s,now)
	end
	if self.life then self.life:step(s,dt) end
	local camera=workspace.CurrentCamera
	self:motion(s,now,dt,camera and camera.CFrame.Position)
end
function World:destroy()
	for part,drive in self.drives do part.CastShadow=drive.casts end
	if self.lighting then self.lighting.ExposureCompensation=self.baseEV end
	if self.life then self.life:destroy() self.ctx.lights=nil end
	if self.rattles then self.rattleView.step(self.rattles,nil,0,true) end
	self.relay:balance(0,nil)
	for light,data in self.circuits do
		if data.value and data.value>0 then light.Brightness=data.live end
	end
	for _,c in self.connections do c:Disconnect() end
	releaseCounter(self)
end
return World
