-- One transaction per attempt. The server samples the car at the decision time.
local Shift={}
Shift.__index=Shift
Shift.ContactEpsilon=1e-9
type Signature = {[number]:boolean}
-- How long the night's lift will stand empty before it gives up on them. It is
-- time enough to lean out of the door and think better of it.
local SILL=1.5

function Shift.new(ctx)
	local self=setmetatable({ctx=ctx},Shift)
	self:reset()
	return self
end

local function clearWeight(self)
	self.heavy,self.bait,self.clearBy,self.carrier=nil,nil,nil,nil
end

-- The same left-hand grip travels upstairs with them. The lift still
-- takes twenty seconds. The last arrival has that time to draw the gate.
local LEAF="ClimbLeafL"
local PRIORITY=7
local function clearGate(self)
	local gate=self.gate
	if not gate then return end
	local c=self.ctx
	if c.haul.rows[LEAF]==gate.row then c.haul:remove(LEAF) end
	if c.handles[LEAF]==gate.part then c.handles[LEAF]=nil end
	for _,leaf in gate.leaves do leaf:Destroy() end
	gate.part:SetAttribute("BayGate",nil)
	gate.part:SetAttribute("Travel",nil)
	gate.part.Parent=nil
	if gate.home then gate.part.CFrame=gate.home else gate.part:Destroy() end
	self.gate=nil
end

local function arriving(self)
	local c=self.ctx
	local last
	for _,p in c.crew do
		if p.connected and p.life=="Up" and c.inCar(p) then
			if not self.arrivals[p] then
				self.arrivals[p]=c.now
				if self.gate and self.gate.closed then clearGate(self) end
			end
			if not c.night:absent(p) and (not last or self.arrivals[p]>self.arrivals[last]
				or self.arrivals[p]==self.arrivals[last] and p.slot>last.slot) then last=p end
		else self.arrivals[p]=nil end
	end
	return last
end

-- Borrow the two existing skins while the real car is still downstairs.
-- They follow the accepted slide. The sill stays passable to late arrivals.
local function borrow(c,gate,shell)
	if not shell or not shell.model or not gate.home then return end
	local move=gate.part.CFrame*gate.home:Inverse()
	for _,id in {LEAF,"ClimbLeafR"} do
		local original=shell.model:FindFirstChild(id)
		if not original or not original:GetAttribute("Home") then continue end
		local leaf=original:Clone()
		leaf.Name=if id==LEAF then "BayLeaf" else "BayMate"
		local home=move*original:GetAttribute("Home")
		leaf:SetAttribute("Home",home)
		leaf:SetAttribute("Handle",move*original:GetAttribute("Handle"))
		leaf:PivotTo(home)
		leaf.Parent=c.world.Scenery
		table.insert(gate.leaves,leaf)
	end
end

local function gateStep(self)
	local c=self.ctx
	local last=arriving(self)
	if not self.armed or not last or c.grid.primary~="L09" then return end
	if self.gate then
		if self.gate.last~=last then
			self.gate.last,self.gate.offered=last,c.now
			c.dirty=true
		end
		return
	end
	local climb=c.night.climb
	local shell=climb and climb.shell
	local grip=shell and shell.grips and shell.grips[LEAF]
	local part=grip or Instance.new("Part")
	local gate={part=part,home=grip and grip.CFrame,last=last,offered=c.now,leaves={}}
	self.gate=gate
	part.Name=LEAF
	part.Size,part.Transparency=Vector3.new(.48,.48,.48),1
	part.Anchored,part.CanCollide,part.CanTouch,part.CanQuery,part.CastShadow=true,false,false,false,false
	part.CFrame=c.car.CFrame*CFrame.new(-3.1,-1.1,-8.25)*CFrame.Angles(0,math.pi,0)
	part:SetAttribute("BayGate",true)
	part:SetAttribute("Travel",3)
	borrow(c,gate,shell)
	part.Parent=c.world.Handles
	gate.row=c.haul:add(LEAF,{part=part,solver="Slide",at=0,hands=1,catch=false,
		room="L09",label="Slide gate shut",can=function(p)
			if self.gate~=gate or not c.inCar(p) then return false end
			-- Somebody else coming in behind them does not take it out of their hand.
			return p.hold~=nil and p.hold.part==part or p==gate.last or c.now-gate.offered>=PRIORITY
		end,
		onMove=function(row)
			for _,leaf in gate.leaves do
				local way=leaf:GetAttribute("Axis")*leaf:GetAttribute("Travel")
				leaf:PivotTo(leaf:GetAttribute("Home")*CFrame.new(way*row.at))
			end
		end,
		onDone=function(_,p)
			gate.closed=true
			c.trace("Gate shut",tostring(p.slot))
			c.dirty=true
		end})
end

function Shift:reset()
	clearGate(self)
	self.arrivals={}
	clearWeight(self)
	self.armed=false
	self.started=nil
	self.charge=0
	self.departure=nil
	self.excluded={}
	self.signed={}
	self.lastTooth=0
	self.emptyAt=nil
	self.receipt=nil
	self.ctx.finaleDark=false
end

local function starterWait(c)
	-- It reads the foreman's band before it will take anybody anywhere. Any
	-- pocket in the lift will do, or the floor of it.
	local nest=c.night and c.night.stir
	if nest and nest.shows then
		local shown,why=nest:shows()
		if not shown then return why or "It wants the wristband" end
	end
	if c.grid.primary=="L09" and c.grid.pending then return "Feed leaving the bay" end
	return nil
end

-- Whether it would go for whoever has a hand on it, and if not, why.
function Shift:may(p)
	local c=self.ctx
	if c.phase~="Active" or p.life~="Up" or not p.connected or not c.inCar(p) then
		return false,"Stand inside the lift"
	end
	if self.armed then return false,"Already armed" end
	if not c.jobs:ready() then return false,if c.night then "It won't move yet" else "Finish the work card" end
	local reason=starterWait(c)
	if reason then return false,reason end
	return true
end

-- The lever on the wall of the car. With everybody in, the last thing anybody does is to
-- slide the gate shut by hand, and that starts it. The lever has to say so: it has PULL
-- written on it, and Dispatch sends them to it.
function Shift:lever(p)
	local c=self.ctx
	local bay=c.night and c.night.bay
	if bay and bay.row and not bay.row.done and not self.armed then
		local ok,why=self:may(p)
		if not ok then return false,why end
		local riders=self:manifest()
		if riders.aboard>=riders.count then return false,"Shut the gate" end
		-- Whoever is leaving somebody behind meets the same fingers as everybody else.
		local rider=c.night.rider
		if rider and rider.bars and rider:bars() then return false,"It won't move yet" end
	end
	return self:arm(p)
end

-- Decide once per charge, including a restart when primary comes back.
-- A death cannot move the lesson underneath the other riders mid-charge.
local function startCharge(self)
	local c=self.ctx
	self.started=c.now
	self.breatheAt=if c.night and c.night.kept and c.night.kept.LiftDeath
		then c.now+c.rules.FinaleDark-2 else nil
end

function Shift:arm(p)
	local c=self.ctx
	local ok,why=self:may(p)
	if not ok then return false,why end
	local nest=c.night and c.night.stir
	if nest and nest.signed then
		local signed,reason=nest:signed(p)
		if not signed then return false,reason end
	end
	self.armed=true
	if c.grid.primary=="L09" then startCharge(self) end
	local lever=c.handles and c.handles.Arm
	c.emit("Arm",if lever then lever.Position else c.car.Position,"L09")
	c.trace("Armed",tostring(p.slot))
	return true,if self.started then "Lift charging" else "Call power to L09"
end

-- The night's lift winds for whoever is standing in it, or being held in it, and
-- for nobody else. The dark is not something to be waited out in another room.
local function manned(c)
	for slot=1,4 do
		local p=c.crew[slot]
		if p and p.connected and (p.life=="Up" or p.life=="Grabbed") and c.inCar(p) then return true end
	end
	return false
end

-- The lever goes back up by itself and everything it had wound is lost. The lamps
-- come back with it. Somebody has to stand in there and pull it again.
function Shift:spring(why)
	clearGate(self)
	if not self.armed then return end
	local c=self.ctx
	local wound=self.started~=nil
	self.armed,self.started,self.charge,self.lastTooth=false,nil,0,0
	clearWeight(self)
	self.emptyAt,self.departure,self.signed=nil,nil,{}
	c.finaleDark=false
	if wound then c.emit("LiftReset",c.car.Position,why) end
	c.trace("Sprung",why)
	c.dirty=true
end

function Shift:manifest(signatures)
	local signed=signatures or self.signed
	local night=self.ctx.night
	local dead=0
	local n,up,idle,aboard,operators,votes,case=0,0,0,0,0,0,self.ctx.jobs.stowed
	local missed:Signature={}
	local names={}
	for slot=1,4 do
		local p=self.ctx.crew[slot]
		if p and p.connected and night and (p.life=="Dead" or p.life=="Down") then
			dead+=1
			signed[slot]=nil
		elseif p and p.connected then
			n+=1
			local standing=p.life=="Up"
			if standing then
				up+=1
				if night and night:absent(p) then idle+=1 end
			end
			if p.life~="Grabbed" and self.ctx.inCar(p) then
				aboard+=1
				if p.hand=="Case" then case=true end
				if standing then
					operators+=1
					if signed[slot] then votes+=1 end
				else signed[slot]=nil end
			else
				missed[slot]=true
				table.insert(names,tostring(slot))
				signed[slot]=nil
			end
		else signed[slot]=nil end
	end
	return {count=n,dead=dead,up=up,idle=idle,aboard=aboard,operators=operators,votes=votes,case=case,
		missed=missed,missing=table.concat(names,", ")}
end

function Shift:sign(p)
	local c=self.ctx
	if not self.armed or p.life~="Up" or not c.inCar(p) then return false,"Sign inside an armed lift" end
	local m=self:manifest()
	if m.aboard==m.count then return false,"Crew secured" end
	if self.signed[p.slot] then return false,"Already signed" end
	if not next(self.signed) then self.excluded=m.missed end
	self.signed[p.slot]=true
	return true,"Signed early departure"
end

-- What gave the crew away. The creature marks each person as it takes them,
-- so a wipe is told by the last of them. The clock needs no witness.
local function cause(c)
	if not c.climbing and c.now>=c.rules.Deadline then return "Time" end
	return c.lastCaught and c.lastCaught.cause
end

function Shift:settle(won,reason,m)
	if self.receipt then return end
	local c=self.ctx
	if c.night then return self:finish(won,reason,m) end
	local case=won and m.case==true
	local crew=won and m.aboard==4
	local rates=c.rules.Wages
	local work=if not won then 0 elseif c.rig then rates.Chemicals else rates.Generator+rates.Chemicals+rates.Ventilation
	local total=work+(if case then rates.Case else 0)+(if crew then rates.Crew else 0)
	self.receipt={epoch=c.epoch,won=won,case=case,crew=crew,work=work,gross=total,share=total/4,
		reason=reason,when=c.now,aboard=m.aboard,count=m.count}
	if not won then self.receipt.cause=cause(c) end
	if won and c.lightStamp then self.receipt.lightStamp=c.lightStamp:report() end
	if won and c.commendations then
		local rows=c.commendations:report()
		if #rows>0 then self.receipt.awards=rows end
	end
	c.phase=if won then "Won" else "Lost"
	c.trace("Receipt",reason.." / "..total)
	c.emit(if won then "Depart" else "Lost",c.car.Position,reason)
	c.onResult(self.receipt)
end

-- The end of a night pays nothing. What it says is who went down, who came up,
-- and what the scale made of it. A loss is only the start of the next attempt.
function Shift:finish(won,reason,m)
	local c=self.ctx
	clearGate(self)
	if won then c.night:fact("lift") end
	self.receipt={epoch=c.epoch,won=won,night=true,case=false,crew=won and m.aboard==4,work=0,gross=0,share=0,
		reason=reason,when=c.night.spent+c.now,aboard=m.aboard,count=m.count}
	if not won then self.receipt.cause=m.cause or cause(c) end
	c.phase=if won then "Won" else "Lost"
	c.trace("Receipt",reason.." / night")
	c.emit(if won then "Depart" else "Lost",c.car.Position,reason)
	c.onResult(self.receipt)
end

-- Out by The Climb. Wherever they are standing by now it is not in a lift, so whoever
-- is on their feet is who came up, out of everybody there is.
function Shift:risen()
	local n,all=0,0
	for _,p in self.ctx.crew do
		if not p.connected then continue end
		all+=1
		if p.life~="Dead" and p.life~="Down" then n+=1 end
	end
	self:settle(true,"Crew secured",{aboard=n,count=all})
end

-- The winch stalls once, only with both the band and the creature aboard.
-- A lost band, a body in the doorway or a failed route must not hold the lift.
local function loaded(self)
	local c=self.ctx
	local band=c.cargo and c.cargo.records and c.cargo.records.Band
	local at=c.hunter and c.hunter.position
	if not band or not at or not c.finaleDark then return false end
	local car=c.car
	local function inside(point,extra)
		local d=car.CFrame:PointToObjectSpace(point)
		local half=car.Size*.5
		return math.abs(d.X)<half.X+extra and math.abs(d.Z)<half.Z+extra and math.abs(d.Y)<half.Y+1
	end
	if not self.heavy then
		if not inside(at,0) or not (if band.owner then c.inCar(band.owner) else inside(band.pose.Position,0)) then return false end
		self.heavy=c.now
		c.emit("Heavy",car.CFrame.Position)
		c.trace("Heavy","Band")
	end
	if c.now-self.heavy>=24 then return false end
	-- Hold Drop with the wrist selected. Cargo has already checked custody,
	-- cleared the pocket and made the loose model. Forced drops stay put.
	local p=self.carrier
	self.carrier=band.owner
	if p and not band.owner and band.state=="Loose" and band.model and p.connected and p.life=="Up"
		and c.inCar(p) and p.aim and p.aim.Magnitude>.95 and p.aim.Magnitude<1.05 then
		if band.grip then
			c.handles.Band=nil
			band.grip:Destroy()
			band.grip=nil
		end
		c.cargo.throws:launch(p,p.aim.Unit,band)
	end
	if band.owner or band.state=="Flight" or inside(band.pose.Position,0) then
		self.bait,self.clearBy=nil,nil
		return true
	end
	self.bait=band.pose.Position
	self.clearBy=self.clearBy or c.now+6
	return inside(at,3) and c.now<self.clearBy
end

function Shift:step(wasLive:boolean)
	local c=self.ctx
	if c.phase~="Active" then return end
	if c.night and c.night.out and c.standing()>0 then
		-- The Climb came apart round them. That is nobody's fault in there.
		c.night.out=nil
		self:risen()
		return
	end
	-- It says for itself when it is over.
	if c.climbing then return end
	local m=self:manifest()
	if m.count==0 and m.dead==0 then
		if c.now>=c.rules.Deadline then self:settle(false,"No crew aboard",m) end
		return
	end
	local deadline=c.now>=c.rules.Deadline
	if (m.up==0 or c.night and c.night:deserted()) and not deadline then
		local held=false
		for _,p in c.crew do if p.life=="Grabbed" or (p.connected and p.life=="Down" and p.selfAidUntil) then held=true end end
		-- The shared session owns the loss. No dead passenger can hold the lever or vote.
		if not held and not (c.night and c.night.spare and c.night:spare()) then self:settle(false,"Crew down",m) return end
	end
	local abandoned=false
	for slot in m.missed do
		if not self.excluded[slot] then abandoned=true end
	end
	if abandoned or m.count==m.aboard then
		self.signed={} self.departure=nil
	-- Whoever has gone from the keyboard does not get a say in who waits for them.
	elseif m.votes*2>m.up-m.idle then
		if not self.departure then
			self.departure=c.now+5
			c.emit("LeaveWarning",c.car.Position,m.missing)
		end
	else self.departure=nil end
	-- While votes survive the list can only shrink. A later exit, even
	-- by a passenger named on the first card, needs fresh signatures.
	if next(self.signed) then self.excluded=m.missed end

	-- The bay slide itself arms the car. Never ask for another slide after it.
	local bay=c.night and c.night.bay
	local manual=c.night and c.night.act==6 and c.night.facts.band and c.night.stir
		and not (bay and bay.row and bay.row.done)
	if manual then gateStep(self) end
	local length=c.rules.Launch
	local empty=c.night~=nil and not manned(c)
	if not empty then self.emptyAt=nil
	elseif self.started then
		self.emptyAt=self.emptyAt or c.now
		if c.now>=self.emptyAt+SILL then self:spring("Nobody aboard") end
	end
	if self.armed then
		-- Evaluate the preceding continuous interval even if primary has just moved away.
		if wasLive and self.started then
			-- Subtraction at a fractional start can round an exact contact
			-- to 19.99999999999997. Compare absolute server instants.
			local due=self.started+length
			-- At the hard cutoff Session cannot advance to the later side
			-- of a rounded tie. Include an arm on the last legal instant.
			local complete=c.now>=due or (deadline and due-c.now<=Shift.ContactEpsilon)
			local elapsed=math.clamp(c.now-self.started,0,length)
			local teeth=math.floor(elapsed)
			if teeth<length and c.now>=self.started+(teeth+1) then teeth+=1 end
			if teeth>0 and c.now<self.started+teeth then teeth-=1 end
			if complete then teeth=length end
			self.charge=if complete then length else math.max(teeth,elapsed)
			-- The lift draws everything the bay has. Its lamps and its ward go
			-- together, and stay gone until the feed has left and come back, or the
			-- lever has gone back up on an empty lift.
			if not c.finaleDark and c.grid.primary=="L09" and self.charge>=c.rules.FinaleDark-Shift.ContactEpsilon then
				c.finaleDark=true
				local early=(tonumber(c.night and c.night.code) or 0)%3
				local lie=if c.night then ("%.3f/%d"):format(due-5.5-early,(c.epoch or 0)%6+1) else "L09"
				c.emit("FinaleDark",c.car.Position,lie)
				c.trace("FinaleDark",("%.2f"):format(self.charge))
			end
			if teeth>self.lastTooth then
				self.lastTooth=teeth
				local frame=c.car.CFrame
				local header=if frame then frame:PointToWorldSpace(Vector3.new(0,5.31,-9)) else c.car.Position
				c.emit("LiftTick",header,tostring(teeth))
			end
			if complete and (not manual or self.gate and self.gate.closed) and m.operators>0
				and (m.aboard==m.count or deadline or (self.departure and c.now>=self.departure)) then
				-- That was the quiet part. The band and the weight are its business now.
				if not deadline and c.night and c.night.take and c.night:take() then return end
				if not deadline and loaded(self) then return end
				clearWeight(self)
				self:settle(true,if m.aboard==m.count then "Crew secured" else "Departed short",m)
				return
			end
		end
		if c.grid.primary~="L09" then
			if self.started then c.emit("LiftReset",c.car.Position,"Primary lost") end
			clearGate(self)
			clearWeight(self)
			self.started=nil self.charge=0 self.lastTooth=0
			c.finaleDark=false
		elseif not self.started and not empty then startCharge(self) end
	end
	if deadline then self:settle(false,"Shift expired",m) end
end

function Shift:snapshot()
	local signed=table.clone(self.signed)
	local m=self:manifest(signed)
	local votes={}
	for key in signed do votes[tostring(key)]=true end
	local c=self.ctx
	local night=c.night
	local waitFor,barred
	if not self.armed and night and night.act==6 and not c.climbing then
		waitFor=starterWait(c)
		local bay,rider=night.bay,night.rider
		if not waitFor and m.aboard<m.count and bay and bay.row and not bay.row.done and rider and rider.wouldBar then
			barred=rider:wouldBar()
		end
	end
	-- Preview the same sale check used at departure. A hand can still leave
	-- the car or set the load down. Only settlement pays the crew.
	local gate=self.gate
	local last=gate and not gate.closed and gate.last.slot or nil
	return {starterWait=waitFor,barred=barred or nil,gate=last,gatePriority=if last and self.ctx.now-gate.offered<PRIORITY then last else nil,
		armed=self.armed,charge=self.charge,started=self.started,aboard=m.aboard,count=m.count,case=m.case or nil,
		breatheAt=self.started and self.breatheAt,missing=m.missing,operators=m.operators,departure=self.departure,signed=votes,heavy=self.heavy~=nil or nil,dark=self.ctx.finaleDark or nil}
end
return Shift
