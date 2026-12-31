-- The training bay has a real shutter pair and a single returnable tin.
-- Its clock, custody and two circuits never touch the paid shift.
local Practice={}
Practice.__index=Practice
local OTHER={A="B",B="A"}
local CONTROLS={SwitchNear="gate",SwitchFar="gate",FeedNear="feed",FeedFar="feed",Rack="tin"}
local GATE_CUES={GateBlocked="PracticeBlocked",GateOpen="PracticeOpen",GateClose="PracticeClose"}
local BELL_RADIUS=1.3
local WARNING,COOL=3,5

-- Independent revisions let two people work different stations from the
-- same snapshot. A second request at the changed station needs a new view.
local function changed(self,key:string)
	self.revision+=1
	self.changed[key]=self.revision
	self.ctx.dirty=true
end

local function present(c,p)
	return c.crew[p.slot]==p and p.connected and p.life=="Up" and p.root and p.root.Parent
		and p.hum and p.hum.Parent
end

-- Reuse the production door service, including its safety reversal and
-- deliberate retry. The sill extends beyond the thin physical barrier.
local function pair(self)
	local gates={}
	for _,id in {"A","B"} do
		local assembly=self.bay["Gate"..id]
		local stop=assembly.Stop
		local sill={CFrame=stop.CFrame,Position=stop.Position,Size=Vector3.new(stop.Size.X,stop.Size.Y,4)}
		table.insert(gates,{Name=assembly.Name,Barrier=stop,Sill=sill,Leaf=assembly.Leaf,
			FindFirstChild=function() return nil end})
	end
	local sim={
		now=0,phase="Active",crew=self.members,world={Gates={
			GateA=gates[1],GateB=gates[2],
			GetChildren=function()return gates end,
			FindFirstChild=function(folder,id)return folder[id]end,
		}},
		trace=function()end,noise=function()end,
		standing=function()
			local n=0
			for _ in self.members do n+=1 end
			return n
		end,
		emit=function(kind,pos,id)
			local cue=GATE_CUES[kind]
			if cue then self.ctx.emit(cue,pos,id:sub(-1)) end
		end,
	}
	return require(script.Parent.DoorService).new(sim)
end

function Practice.new(c)
	local scene=if typeof(c.world)=="Instance" then c.world:FindFirstChild("Scenery") else nil
	local bay=scene and scene:FindFirstChild("Practice")
	local self=setmetatable({ctx=c,bay=bay,members={},changed={},revision=0,nextPing={},nextEntry={}},Practice)
	if not bay then return self end
	self.doors=pair(self)
	self.arc=require(game:GetService("ReplicatedStorage").Blackout.CargoArc)
	self.sweep=self.arc.sweeper(c.world)
	self:reset()
	return self
end

local function unbind(p)
	p.practice,p.practiceTin=nil,nil
	p.speed=0
	if p.hum and p.hum.Parent then p.hum.AutoRotate=false p.hum.WalkSpeed=0 end
end

function Practice:reset()
	if not self.bay then return end
	for _,p in self.members do unbind(p) end
	table.clear(self.members)
	table.clear(self.nextPing)
	self.doors:reset()
	self.open,self.power="A","A"
	self.call,self.flight,self.carrier,self.ping=nil,nil,nil,nil
	self.coolUntil,self.nextRack=0,0
	for _,kind in {"gate","feed","tin"} do changed(self,kind) end
end

local function returnTin(self,p)
	p.practiceTin=nil
	self.carrier=nil
	changed(self,"tin")
end

function Practice:leave(p,restore:boolean)
	if self.members[p.slot]~=p then return end
	local c=self.ctx
	if self.carrier==p then returnTin(self,p) end
	if self.ping and self.ping.slot==p.slot then self.ping=nil end
	self.members[p.slot]=nil
	unbind(p)
	if restore and c.phase=="Lobby" and present(c,p) then
		c:position(p,c.world.Spawns[tostring(p.slot)].CFrame)
	end
	if not next(self.members) then self:reset() end
	c.dirty=true
end

local function enter(self,p)
	local c=self.ctx
	if p.practice then return false end
	if p.ready then return false,"Stand down first" end
	if c.real<(self.nextEntry[p.slot] or 0) then return false,"Door settling  /  Try again" end
	local start=self.bay:FindFirstChild("Start"..p.slot)
	if not start then return false,"Practice unavailable" end
	self.nextEntry[p.slot]=c.real+.35
	self.members[p.slot]=p
	p.practice,p.ready=true,false
	c:position(p,start.CFrame)
	p.speed=c.rules.Walk
	p.hum.WalkSpeed,p.hum.AutoRotate=p.speed,true
	c.dirty=true
	return true
end

-- Treat the brass face as a disk. Compare against the actual solid sweep
-- first, so even a throw aimed at its centre cannot ring through a wall.
local function launch(self,p)
	local c,arc=self.ctx,self.arc
	local bell=self.bay.Controls.Bell
	local center,normal=bell.Position,bell.CFrame.LookVector
	local function sweep(origin:Vector3,radius:number,delta:Vector3)
		local hit=self.sweep(origin,radius,delta)
		local travel=-delta:Dot(normal)
		local depth=(origin-center):Dot(normal)
		if travel<=0 or depth<0 or depth>radius+travel then return hit end
		local t=math.max(0,(depth-radius)/travel)
		local contact=origin+delta*t
		local face=contact-normal*(contact-center):Dot(normal)
		local distance=delta.Magnitude*t
		if (face-center).Magnitude<=BELL_RADIUS and (not hit or distance<hit.Distance) then
			return {Instance=bell,Distance=distance,Position=face}
		end
		return hit
	end
	local shot=arc.start(p.root.CFrame,p.aim,sweep)
	self.flight={shot=shot,sweep=sweep,slot=p.slot,last=c.real,
		view={origin=shot.pos,velocity=shot.velocity,start=c.real,finish=c.real+shot.left}}
	returnTin(self,p)
	c.emit("PracticeThrow",shot.pos,tostring(p.slot))
end

local function mark(self,p)
	local c=self.ctx
	if c.real<(self.nextPing[p.slot] or 0) then return false end
	self.nextPing[p.slot]=c.real+1.5
	local a,b=self.bay.GateA.Stop.Position,self.bay.GateB.Stop.Position
	local offset=p.root.Position-(a+b)*.5
	local t=if math.abs(p.aim.Z)>.05 then math.clamp(-offset.Z/p.aim.Z,0,38) else 8
	local lane=if offset.X+p.aim.X*t<0 then "A" else "B"
	self.ping={slot=p.slot,lane=lane,untilAt=c.real+6}
	c.emit("PracticePing",if lane=="A" then a else b,tostring(p.slot))
	c.dirty=true
	return true
end

local function pull(self,p,part)
	local doors=self.doors
	local side="Gate"..self.open
	local gate=doors:snapshot()[side]
	doors.ctx.now=self.ctx.real
	local ok,reason=doors:pull(p,side,gate.revision)
	if not ok then return false,reason end
	self.ctx.emit("PracticeGate",part.Position,OTHER[self.open])
	changed(self,"gate")
	return true
end

local function feed(self,part)
	local c=self.ctx
	if self.call or c.real<self.coolUntil then return false,"Feed busy" end
	self.call={lane=OTHER[self.power],at=c.real+WARNING,pos=part.Position,ticks=WARNING}
	c.emit("PracticeTick",part.Position,tostring(WARNING))
	changed(self,"feed")
	return true
end

function Practice:dispatch(p,id:string,_value:string?,revision:number?)
	local c=self.ctx
	if not self.bay or c.phase~="Lobby" or not present(c,p) then return false end
	if id=="Enter" then return enter(self,p) end
	if self.members[p.slot]~=p or not p.practice then return false end
	if id=="Exit" then self:leave(p,true) return true end
	if id=="Drop" and self.carrier==p then returnTin(self,p) return true end
	if p.validated and p.validated.rejected then return false,"Position adjusted" end
	if typeof(p.aim)~="Vector3" or not (math.abs(p.aim.Magnitude-1)<.02) then return false end
	if id=="Ping" then return mark(self,p) end
	if id=="Throw" and self.carrier==p then launch(self,p) return true end
	local kind=CONTROLS[id]
	if not kind then return false end
	if p.practiceTin then return false,"Return the tin first" end
	if type(revision)~="number" or revision%1~=0 or revision<self.changed[kind] or revision>self.revision then
		return false,"Changed  /  Try again"
	end
	local part=self.bay.Controls:FindFirstChild(id)
	if not part or not c.reach(p,part) then return false,"Move closer" end
	if kind=="gate" then return pull(self,p,part) end
	if kind=="feed" then return feed(self,part) end
	if self.flight or self.carrier or c.real<self.nextRack then return false,"Tin out" end
	self.carrier,p.practiceTin=p,true
	self.nextRack=c.real+.35
	c.emit("PracticeTin",part.Position,tostring(p.slot))
	changed(self,"tin")
	return true
end

function Practice:step(dt:number)
	local c=self.ctx
	if not self.bay or c.phase~="Lobby" or not next(self.members) then return end
	for _,p in self.members do
		if not present(c,p) then self:leave(p,false) end
	end
	local doors=self.doors
	local pairState=doors.index.GateA
	if pairState.mode~="Still" then
		doors.ctx.now=c.real
		local old=pairState.revision
		doors:tick(dt)
		if old~=pairState.revision then
			if pairState.reason=="Settled" then self.open=OTHER[self.open] end
			changed(self,"gate")
		end
	end
	local call=self.call
	if call then
		local ticks=math.ceil(call.at-c.real)
		if c.real>=call.at then
			self.coolUntil=call.at+COOL
			self.power,self.call=call.lane,nil
			c.emit("PracticeFeed",call.pos,self.power)
			changed(self,"feed")
		elseif ticks<call.ticks then
			call.ticks=ticks
			c.emit("PracticeTick",call.pos,tostring(ticks))
		end
	end
	local f=self.flight
	if f then
		local done,hit=self.arc.advance(f.shot,c.real-f.last,f.sweep)
		f.last=c.real
		if done then
			self.flight=nil
			local bell=hit and hit.Instance==self.bay.Controls.Bell
			c.emit(if bell then "PracticeBell" else "PracticeMiss",if hit then hit.Position else f.shot.pos,tostring(f.slot))
			changed(self,"tin")
		end
	end
	if self.ping and c.real>=self.ping.untilAt then self.ping=nil c.dirty=true end
end

function Practice:snapshot()
	if not self.bay or self.ctx.phase~="Lobby" then return nil end
	local state=self.doors:snapshot()
	local a,b,call=state.GateA,state.GateB,self.call
	return {
		real=self.ctx.real,revision=self.revision,open=self.open,aOpen=a.open,bOpen=b.open,
		moving=if a.target then OTHER[self.open] else nil,blocked=a.reason=="Blocked",gateUntil=a.coolUntil,
		power=self.power,feed=call and call.lane,at=if call then call.at else 0,coolUntil=self.coolUntil,
		carrier=if self.carrier then self.carrier.slot else 0,
		flight=if self.flight then table.clone(self.flight.view) else nil,
		ping=if self.ping then table.clone(self.ping) else nil,
	}
end
return Practice
