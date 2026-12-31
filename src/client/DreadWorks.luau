--!nonstrict
-- Everything down here that is made of steel and is not the creature: the pumps,
-- the wheel, the cage, the clock, and whatever is knocking on the ducts. Dread
-- owns one of these and lends it a rack and somewhere to put things.
--
-- What each cue from the server sounds like is the table below. A cue that is
-- not in it and has no function after it is somebody else's.
local Works={}
Works.__index=Works
local UP=Vector3.yAxis
local exp,max,min,clamp,abs,sin,floor=math.exp,math.max,math.min,math.clamp,math.abs,math.sin,math.floor

-- cue = {reach, layer, layer ...}. reach is "near", a room and the one after,
-- or "far", the whole building. A layer is {recording, amount, pitch, delay,
-- attack, glide}. One that begins with @ is the mixer's own, and its last three
-- are {.., delay, radius} instead.
Works.Cues={
	-- A fist on the floor, from somebody who cannot get up.
	Bang={"near",{"Blow3",1.2,.46},{"Plate1",.62,.7},{"Blow3",.85,.42,.36},{"Plate1",.4,.66,.36}},
	-- The main breaker letting go.
	Breaker={"far",{"Slam",1.3,.82},{"Plate2",.9,.62,.015},{"PowerOut",.9,.84,.05},{"Static",.8,1.3,.02}},
	-- The gate coming down, all of it at once, and the chain after it.
	CageDrop={"far",{"Zip",1.1,.72},{"Links",.9,.8},{"Plate2",1.6,.58,.42},{"Slam",1.3,.8,.42},{"Mesh",.9,.8,.44},{"Boom1",.7,.8,.44}},
	-- It came down on something that stood up again.
	CageBounce={"far",{"Zip",.9,.8},{"Plate1",1.2,.9,.3},{"BonesWet",1,.6,.3},{"Mesh",.9,1,.32},{"Whine",.6,.7,.5}},
	-- A third of the wheel, for good. Two people on it. Then it takes, and the engine
	-- is let out into a building that has been dead all night, and then it is not.
	WheelThird={"far",{"Plate2",.8,.72},{"Boom1",.5,1.1}},
	WheelTime={"near",{"Plate1",.34,1.5}},
	WheelRun={"far",{"Boom1",1.3,.9},{"Slam",1.1,.7},{"PowerOut",1.1,1.5,.12,.3,1.5},{"Plate2",.9,.8,.5}},
	WheelDark={"far",{"MotorDown",1.2,.42},{"Boom1",.7,.7,.2}},
	-- The set in Security going off under somebody's hand, and a pencil.
	SetCut={"near",{"Tock",.9,1.1},{"Static",.7,.7}},
	DigitHeard={"near",{"Grit",.22,2.1},{"Grit",.16,2.5,.16}},
	-- One more link through the pawl.
	Winch={"near",{"Pawl",1,.72},{"Ratchet",.85,.58,.03},{"Hoist",.8,.86,.02},{"Plate1",.24,1.5,.1}},
	-- Leather giving, a tongue out of a hole. Meant for one pair of ears.
	Buckle={"near",{"Creak",.4,1.5,0,.05,1.15},{"Tock",.55,1.5,.24},{"BandTail",.22,.9,.27}},
	Phone={"far",{"Phone",1,1},{"Tock",.8,2.1},{"Tock",.8,2.2,.06},{"Tock",.8,2.1,.12},{"Tock",.8,2.2,.18},
		{"Tock",.8,2.1,.24},{"Tock",.8,2.2,.30},{"Phone",.9,1,2.1},{"Tock",.8,2.1,2.1},{"Tock",.8,2.2,2.16},{"Tock",.8,2.1,2.22}},
	Chain={"far",{"Links",1,.9},{"Zip",.42,.5,.02},{"Plate1",.5,1.3,.05},{"Pawl",.5,.6,.3},{"Pawl",.35,.55,.62}},
	Pan={"near",{"Pan",.9,.94},{"Drip1",1,.9},{"Plate1",.12,2.2,.01}},
	-- A drawer that was hanging open, a long way off, no longer is.
	Shut={"far",{"Hinge",.55,.8},{"Shut",1.2,.7,.55},{"Clang",.4,.6,.56}},
	-- The reagent over the lip of its glass, and then all of it.
	Clink={"near",{"@Glass",.8,1.5,0,24},{"Drip2",.5,1.1,.05}},
	-- By the ankle, and let go of again.
	CrawlerDrag={"near",{"SlapWet",1.2,.7},{"Drag2",1,.66,.1,.05},{"Purr",.7,.56,.2,.05}},
	CrawlerDrop={"near",{"Fall",.9,.8},{"Blow3",.7,.5,.05}},
	Smash={"near",{"Crack",1.3,.94},{"@Glass",1,.8,.03,52},{"Drip1",.6,.8,.2},{"Drip2",.6,.7,.34}},
}
-- What a drawer has in it, from the first inch.
Works.Hints={
	Metal={"near",{"Clang",.26,1.9},{"Plate1",.10,2.3,.06}},
	Paper={"near",{"@Cloth",.5,2.1,0,13},{"Grit",.10,1.9,.05,.05}},
	Glass={"near",{"@Glass",.55,1.7,0,20},{"@Glass",.3,2,.09,20}},
}
-- The gate, blow by blow. Each has everything the one before had.
Works.Blows={
	{{"Plate1",1,.92},{"Blow3",1,.5}},
	{{"Mesh",.8,.96,.01},{"Boom1",.5,1}},
	{{"Links",.8,.84,.05},{"Whine",.5,.62,.12,.05,.8}},
	{{"Wreck",1,.86,.03},{"Tear",.55,.62,.05}},
	{{"Slam",1.6,.66},{"Wreck",.9,.6,.4},{"Zip",.8,.5,.5},{"Plate2",1.2,.5,.95}},
}
-- How many of each recording all of that needs at once.
Works.Stock={PumpLow=1,PumpRun=1,Pump=1,Grit=2,Slap=5,Nails=3,WheelLow=1,WheelRun=1,WheelTop=1,Plate1=4,Plate2=3,Pawl=2,Tock=4,Zip=1,Wreck=2,
	Bell=1,Phone=2,Links=1,Hoist=1,Mesh=1,Pan=1,Clang=6,Blow3=6,Slam=2,Static=2,Whine=2,Tear=2,Boom1=2,DuctPull=2,Drag1=2}

-- The pumps ---------------------------------------------------------------------
-- Up in under a second, eight seconds flat, and then plainly going. The server
-- stops covering for anybody at eight, so the drop is the first thing heard.
local RISE,RUN,FALL=.8,8,1.9
Works.Run,Works.Fall=RUN,FALL
function Works.pump(t)
	if t<0 or t>=RUN+FALL then return 0,.4 end
	if t<RISE then
		local k=t/RISE
		k=k*k*(3-2*k)
		return k,.42+.58*k
	end
	if t<RUN then return 1,1 end
	local k=1-(t-RUN)/FALL
	return .72*k^1.4,.36+.5*k
end

function Works.new(dread,make)
	local rack=dread.rack
	local self=setmetatable({dread=dread,rack=rack,random=Random.new(),cover=0},Works)
	-- The plant is under the floor and in the walls. It has no direction and
	-- nothing up where the band is.
	local group=dread.group
	local input=make.filter("Plant",group,Enum.AudioFilterType.Lowpass24dB,1500,.7)
	local guard=make.node("AudioLimiter","Plant guard",group)
	guard.MaxLevel=-5
	local out=make.node("AudioDeviceOutput","Plant out",group)
	out.Player=dread.ctx.player
	make.wire(input,guard,group)
	make.wire(guard,out,group)
	self.plant,self.floor={input=input,gain=1},input
	self.deep=1500
	self.hub=make.spot("Wheel",dread.places,make.far)
	self.crawl=make.spot("Overhead",dread.places,make.near)
	self.tock=make.spot("Clock",dread.places,{[0]=1,[3]=1,[9]=.5,[16]=0})
	self:reset()
	return self
end

function Works:reset()
	self.began,self.thrown,self.opened,self.closed=nil,nil,nil,nil
	self.wound,self.nextTock,self.lap=false,0,0
	self.wheels,self.nextWheels,self.turn,self.held=nil,0,0,-1
	self.cover=0
	self.nextWall,self.driving,self.ran,self.nextTick=0,nil,nil,self.dread.clock+4
	self.overhead,self.hushUntil,self.liftAlone=nil,nil,nil
	self.cough=nil
	self.dread.ctx.recordedEngine=nil
end
function Works:stop()
	for _,bus in {self.plant,self.hub,self.crawl,self.tock} do self.rack:hush(bus,.3) end
	self:reset()
end

local function between(self,a,b) return self.random:NextNumber(a,b) end

local function pumps(self,dt,now)
	local dread,rack,bus=self.dread,self.rack,self.plant
	local night=dread.ctx.state.night
	local row=night and night.pumps
	local began
	if row and (row.at or 0)>0 then began=if row.on then row.at else row.at-RUN end
	-- The cue can be here before the state is.
	if self.thrown and (not began or self.thrown>began+RUN) then began=self.thrown end
	local t=if began then now-began else -1
	local level,pitch=Works.pump(t)
	self.level=level
	self.cover=if t>=0 and t<RUN then min(1,level*1.2) else 0
	-- Two reports of one throw are never quite the same number.
	if began and abs((self.opened or -99)-began)>4 and t>=0 and t<2 then
		self.opened=began
		rack:play("Plate2",bus,1.3,.46)
		rack:play("Boom1",bus,1.1,.9,.02)
	end
	if began and abs((self.closed or -99)-began)>4 and t>=RUN and t<RUN+1 then
		self.closed=began
		rack:play("MotorDown",bus,1.5,.5)
		rack:play("Plate1",bus,1.2,.5,.02)
	end
	if level<=0 and not rack.beds.PumpLow and not rack.beds.PumpRun and not rack.beds.Pump then return end
	-- A held breath takes it down with the rest of the building.
	local deep=1500*(1-.55*(dread.muffle or 0))
	if abs(deep-self.deep)>40 then
		self.deep=deep
		self.floor.Frequency=deep
	end
	local rate=if t<RISE then 40 else 24
	local beat=.86+.14*sin(now*7.4)
	rack:bed("PumpLow",bus,level*1.1,.8*pitch,rate)
	rack:bed("PumpRun",bus,level*.95*beat,.62*pitch,rate)
	rack:bed("Pump",bus,level*.9,pitch,rate)
end

-- The wheel -----------------------------------------------------------------------
-- What HaulSound gives a rim under a hand is the rim. This is the shaft, then
-- the engine it is dragging round, then all of it at once.
local function smooth(x,a,b)
	local t=clamp((x-a)/(b-a),0,1)
	return t*t*(3-2*t)
end
function Works.wheel(at,rate)
	local k=min(rate/1.15,1.25)
	if k<.04 then return 0,0,0 end
	return k*.85,k*smooth(at,.26,.42)*.85,k*smooth(at,.60,.74)*1.15
end
-- The driven rim is one nominal second per revolution on the recording.
-- Use one revolution of it, not the whole 6.73 s trim as a single turn.
-- HaulView knows the moving hand before its ten-Hz echo comes back.
local function recorded(self,eye)
	local dread,rack,hub=self.dread,self.rack,self.hub
	local ctx=dread.ctx
	local night=ctx.state.night
	local crank=night and not dread.climb and ctx.world:FindFirstChild("Handles") and ctx.world.Handles:FindFirstChild("Crank")
	local name,level,pitch,offset,period
	if crank then
		local spin=night.act~=2 and night.rate and night.rate.spin
		local hauled=crank:GetAttribute("Kind")=="Haul"
		local rate=abs(crank:GetAttribute("Rate") or 0)
		-- The cue can arrive before the replicated handle changes hands.
		if self.ran and night.act==2 then rate=1.15 end
		local row=ctx.haulView and ctx.haulView.rows and ctx.haulView.rows[crank]
		local distance=(crank.Position-eye).Magnitude
		if spin and not hauled and ctx.roomLight and ctx.roomLight.on and rack:has("b_wheel_alone") and distance<54 then
			name="b_wheel_alone"
			level=if spin.since and not ctx.stale then .45 else 0
			pitch=.9
			local elapsed=if spin.since then max(0,ctx.now()-spin.since) else 0
			local clip=rack.from.names[name][1]
			offset=((spin.turn*spin.period+elapsed)*pitch)%(clip.stop-clip.start)
		elseif night.act==2 and not self.ran and hauled and rack:has("b_wheel_turn") then
			if row and row.rate and (row.mine or row.rate>0) then rate=row.rate end
			if dread.clock<self.held then rate=0 end
			name="b_wheel_turn"
			pitch=clamp(rate,.02,8)
			offset,period=if row then abs(row.turn or 0)%1 else 0,1
			level=if rate>.015 then .48*min(1,rate^.57) else 0
		elseif (self.ran or night.facts and night.facts.third3) and rate>0 and rack:has("b_generator_run") then
			name="b_generator_run"
			level,pitch,offset=if rate>.5 then .34 else .17,if rate>.5 then 1 else .81,0
		end
		if name then
			hub.at=crank.Position
			if dread.clock>=self.nextWall then
				self.nextWall=dread.clock+.21
				hub.want=dread:obstruction(eye,hub.at)
			end
			if distance>112 then level=0 end
			local _,_,top=Works.wheel(crank:GetAttribute("At") or 0,rate)
			self.roar=if name=="b_wheel_turn" then top else 0
		end
	end
	if self.driving and name~=self.driving then rack:bed(self.driving,hub,0,nil,36) end
	if not name then
		if self.driving then self.rim,self.turn,self.roar,self.nextWheels=nil,0,0,0 end
		self.driving,ctx.recordedEngine=nil,nil
		return false
	end
	if not self.driving then
		for _,key in {"WheelLow","WheelRun","WheelTop"} do rack:bed(key,hub,0,nil,32) end
	end
	self.driving,ctx.recordedEngine=name,name
	rack:bed(name,hub,level,pitch,if level==0 then 30 else 12,offset,nil,period)
	return true
end

local function wheel(self,dt,eye)
	if recorded(self,eye) then return end
	local dread,rack,hub=self.dread,self.rack,self.hub
	local clock=dread.clock
	-- The moment it takes there is nothing at all, for as long as it takes to
	-- notice.
	if clock<self.held then
		self.turn,self.roar=0,0
		for _,key in {"WheelLow","WheelRun","WheelTop"} do rack:bed(key,hub,0,nil,30) end
		return
	end
	if clock>=self.nextWheels then
		self.nextWheels=clock+.8
		self.wheels={}
		local folder=dread.ctx.world:FindFirstChild("Handles")
		for _,h in if folder then folder:GetChildren() else {} do
			-- The cranks in the lift are ClimbSound's. There is no engine on those.
			if h:GetAttribute("Solver")=="Spin" and not h:GetAttribute("Dial") and h.Name:sub(1,5)~="Climb" then table.insert(self.wheels,h) end
		end
	end
	local best,rate=nil,0
	for _,h in self.wheels or {} do
		local r=h:GetAttribute("Rate") or 0
		if r>rate then best,rate=h,r end
	end
	-- The rate is told ten times a second. A flywheel does not step.
	self.turn+=(rate-self.turn)*(1-exp(-dt*(if rate>self.turn then 7 else 2.6)))
	if best then
		self.rim=best
		self.done=best:GetAttribute("At") or 0
	end
	local rim=self.rim
	if not rim or self.turn<.03 then
		self.roar=0
		return
	end
	local low,run,top=Works.wheel(self.done or 0,self.turn)
	-- An engine running by itself is company, and hides nobody.
	local alone=(self.done or 0)>=.999
	if alone then low,run,top=low*.7,run*.8,top*.55 end
	self.roar=if alone then 0 else top
	hub.at=rim.Position
	hub.want=if (hub.at-eye).Magnitude<26 then 0 else .5
	local pitch=.5+.42*min(self.turn,1.4)
	rack:bed("WheelLow",hub,low,pitch,9)
	rack:bed("WheelRun",hub,run,.9*pitch,8)
	rack:bed("WheelTop",hub,top,.8*pitch,7)
	-- One loud place in every turn, once there is something on the shaft.
	self.lap+=dt*self.turn
	if self.lap>=1 then
		self.lap%=1
		if run>.1 then rack:play("Plate1",hub,.3+.5*top,.5+.1*self.turn) end
	end
end

-- The clock ---------------------------------------------------------------------------
-- Wound by the first hand that picks it up. It runs down when it has rung.
local function clockwork(self,eye)
	local dread=self.dread
	local ctx=dread.ctx
	local row=ctx.state.cargo and ctx.state.cargo.Clock
	-- He has it, he has wound it, and it stands by his bed.
	local night=ctx.state.night
	local his=night and night.hats and night.hats.clock
	if not row and not his then return end
	if his or (row.slot or 0)>0 then self.wound=true end
	if not self.wound or dread.clock<self.nextTock then return end
	self.nextTock=dread.clock+.5
	local at
	if his then at=Vector3.new(his.x,his.y,his.z)
	elseif row.slot==ctx.me.slot then at=eye-UP*1.4
	elseif (row.slot or 0)>0 then return
	else
		local folder=ctx.world:FindFirstChild("Handles")
		local grip=folder and folder:FindFirstChild("Clock")
		at=grip and grip.Position
	end
	if not at or (at-eye).Magnitude>16 then return end
	self.beat=not self.beat
	local s=self.tock
	s.at,s.want=at,.34
	-- Wood and brass, low. The band is neither.
	self.rack:play("Tock",s,.62,if self.beat then .62 else .54)
end

-- Cues -------------------------------------------------------------------------------------
local function lay(self,row,pos,scale)
	local dread=self.dread
	local s
	for i,layer in row do
		if i==1 and type(layer)=="string" then continue end
		local key,amount,pitch=layer[1],layer[2]*(scale or 1),layer[3]
		if key:sub(1,1)=="@" then
			local audio=dread.ctx.audio
			local mix=audio and audio.mix
			local delay=layer[4] or 0
			if delay>0 and audio and audio.after then
				audio:after(delay,key:sub(2),pos,layer[5] or 24,amount,pitch,2)
			elseif mix and mix.shot then
				mix:shot(key:sub(2),pos,layer[5] or 24,amount,pitch,2)
			end
			continue
		end
		s=s or dread:place(pos,row[1]=="far")
		-- What comes out of his mouth comes out of his, once he has one.
		local his=dread.His and dread.His[key]
		if his and self.rack:has(his[1]) then self.rack:play(his[1],s,amount*his[2],pitch*his[3],layer[4],layer[5])
		else
			local voice=self.rack:play(key,s,amount,pitch,layer[4],layer[5],layer[6])
			if voice and row==Works.Cues.Phone then voice.phone=true end
		end
	end
end

local special={}
-- The answer to a loud drawer. One, then two, then three and a hand laid flat.
function special.Knock(self,pos,detail)
	local n=clamp(floor(tonumber(detail) or 1),1,3)
	local s=self.dread:place(pos,true)
	local rack=self.rack
	for i=0,n-1 do
		local late=i*(.46-.06*n)
		rack:play("Plate1",s,.75+.2*n,.50+.07*n,late)
		rack:play("Blow3",s,.7+.15*n,.44,late)
	end
	if n==3 then rack:play("DuctPull",s,.7,.55,1.5,.2) else rack:play("DuctPop",s,.4,.6,.3+n*.4) end
end
function special.CageBlow(self,pos,detail)
	local n=clamp(floor(tonumber(detail) or 1),1,#Works.Blows)
	local s=self.dread:place(pos,true)
	for i=1,n do
		for _,layer in Works.Blows[i] do
			-- What was new last time is under what is new this time.
			local worn=if i==n then 1 else .62+.08*i
			self.rack:play(layer[1],s,layer[2]*worn*(1+.07*n),layer[3]*(1.06-.05*n),layer[4],layer[5],layer[6])
		end
	end
end
-- Once a second, for as long as the server says it is ringing.
function special.ClockRing(self,pos,detail)
	local s=self.dread:place(pos,true)
	self.rack:play("Bell",s,1,1.35)
	for i=0,5 do self.rack:play("Clang",s,.5,if i%2==0 then 2.5 else 2.66,.02+i*.14) end
	if tonumber(detail)==8 then self.wound=false end
end
-- Something hauling itself along the other side of the ceiling. One cue is one
-- heave: an arm goes out, takes hold, and the rest is dragged up to it.
function special.Overhead(self,pos,detail)
	local n=tonumber(detail) or 1
	local s,rack=self.crawl,self.rack
	s.at,s.want=pos,.46
	-- The first duct sound can precede the body by several seconds.
	-- Let the last trace of floor die before the first heave.
	local delay=0
	if self.dread.ctx.state.night and not self.dread.climb then
		self.overhead=self.dread.clock
		if n==1 then delay=.22 end
	end
	rack:play("Blow3",s,1.15,between(self,.38,.46),delay)
	rack:play("Plate1",s,.42,between(self,.44,.52),delay+.02)
	rack:play(if n%2==0 then "DuctPull" else "Drag1",s,.8,between(self,.6,.72),delay+.16,.1)
	if n%3==0 then rack:play("DuctPop",s,.5,between(self,.7,.85),.3) end
	if n==1 then self.dread:hush(1.6) end
	self.dread:heardAt(pos,40)
end
function special.DrawerHint(self,pos,detail)
	local row=Works.Hints[detail]
	if row then lay(self,row,pos) end
end
function special.Pumps(self,_,detail)
	local now=self.dread.ctx.now()
	if detail=="On" then self.thrown=now
	elseif self.thrown and now-self.thrown<RUN then self.thrown=now-RUN end
end
function special.WheelCatch(self,pos)
	local s=self.dread:place(pos,true)
	local rack=self.rack
	-- Give the first sputter a short dead interval. Only WheelRun can
	-- bring the motor in, even if the server is late.
	self.cough=self.dread.ctx.state.night and rack:has("b_generator_catch")
		and rack:play("b_generator_catch",s,.68,1.14,0,.02,nil,0,nil,1.46)~=nil
	if not self.cough then
		rack:play("Plate2",s,1.6,.5)
		rack:play("Boom1",s,1.1,.7,.02)
	end
	self.held=self.dread.clock+1.6
	self.dread:hush(1.6)
end

-- True when it was ours and nobody else in Dread need hear of it.
-- Radius, level and maximum duration. Each alarm beat comes from the
-- thief's server clock. Never let a stopped alarm ring a second time.
local takes={
	Page={"b_paper_hand",15,.26}, CanKick={"b_can_kick",42,.48},
	Phone={"b_phone_ring",235,1.24,3.85}, Pan={"b_pan_drip",68,.5,1.2},
	Chain={"b_chain_loose",174,.63,1.95}, ClockRing={"b_clock_ring",174,.84,.98},
	CageDrop={"b_cage_drop",218,.94}, CageBlow={"b_cage_blow",205,.73},
	ChairDown={"b_chair_down",49,.31}, ChairsTurn={"b_chairs_turn",84,.46},
	HatSlide={"b_hat_slide",28,.22}, GateSlide={"b_gate_slide",51,.38},
	FanCut={"b_fan_cut",64,.55}, ScreensWake={"place_tube",38,.24},
	RackShift={"place_hanger",42,.34}, DrawerFar={"b_drawer_far",196,.25},
}

local function strike(self,kind,pos,detail)
	local ctx=self.dread.ctx
	local mix=ctx.audio and ctx.audio.mix
	if kind=="CageHush" then
		self.hushUntil=self.dread.clock+4
		if mix and mix.hush then
			mix:hush("b_chain_tremble")
			mix:hush("b_cage_blow")
		end
	elseif kind=="LiftAlone" and pos then
		if self.liftAlone then return true end
		self.liftAlone=true
		local sill=ctx.world.Markers:FindFirstChild("CarSill")
		local car=self.dread:place(pos,true)
		local rack=self.rack
		if not rack:play("lift_motor",car,.44,.93,0,.3,nil,0,nil,5) then
			rack:play("Lift",car,.44,.74,0,.3)
		end
		for i=1,4 do
			local offset=Vector3.new(if i%2==0 then .38 else -.38,-4.76,(i-2)*2.4)
			local at=if sill then sill.CFrame:PointToWorldSpace(offset) else pos+offset
			local step=self.dread:place(at,false)
			local pitch=if i%2==1 then .93 else 1.05
			local delay=2.37+i*.58
			if not rack:play("b_step_wet",step,.31,pitch,delay,.01,nil,0,nil,.33) then
				rack:play("SlapWet",step,.25,pitch,delay)
			end
		end
		return true
	elseif kind=="Racket" then
		local alarm,action=string.match(detail or "","^(%w+)/(%w+)$")
		if action=="Off" or action=="Gone" then
			local key=({Phone="Phone",LooseChain="Chain",DripPan="Pan"})[alarm]
			if key and mix and mix.hush then mix:hush(takes[key][1]) end
			if key=="Phone" then
				for _,voice in self.rack.live do
					if voice.phone then voice.cut,voice.fade=self.rack.clock,.06 end
				end
			end
		end
	elseif kind=="Fact" and detail=="fan" then
		local fan=ctx.world.Handles:FindFirstChild("Fan")
		pos=if fan then fan.Position else Vector3.new(101,8,-4)
		kind="FanCut"
	end
	local row=takes[kind]
	if not row or not pos then return false end
	if kind=="ScreensWake" then
		local camera=workspace.CurrentCamera
		if not camera or (camera.CFrame.Position-pos).Magnitude>row[2] or not self.rack:has(row[1]) then return false end
		for i=0,3 do
			local screen=self.dread:place(pos+Vector3.new((i-1.5)*2,0,0),false)
			self.rack:play(row[1],screen,row[3],.88+.075*i,.74+.42*i,0,nil,0,nil,.32)
		end
		return true
	end
	if kind=="RackShift" then return self.dread:foley(row[1],pos,row[3],between(self,.89,1.04)) end
	if kind=="FanCut" then
		if mix and mix.record and mix:record(row[1],pos,row[2],row[3],1,3) then return true end
		return self.dread:foley("Drag1",pos,.32,.78)
	end
	if not mix or not mix.record then return false end
	local weight=if kind=="CageBlow" then clamp(tonumber(detail) or 1,1,5) else 1
	local speed=1-.043*(weight-1)
	local played=mix:record(row[1],pos,row[2],row[3]*(.91+.09*weight),speed,3,nil,row[4])
	if played and kind=="ClockRing" and tonumber(detail)==8 then self.wound=false end
	return played
end

function Works:cue(kind,pos,detail)
	if self.dread.ctx.state.night and not self.dread.climb and strike(self,kind,pos,detail) then return true end
	if kind=="WheelRun" and self.dread.ctx.state.night then
		-- Cut the 5.98 s take on the actual server edge, even when only
		-- the old running sound is available. No second ignition.
		if self.cough then
			self.rack:cut("b_generator_catch",.12)
			self.cough=nil
		end
		self.ran=true
		self.held=-1
		if self.rack:has("b_generator_run") then return true end
	end
	local act=special[kind]
	if act then
		if pos or kind=="Pumps" then act(self,pos,detail) end
		return true
	end
	local row=Works.Cues[kind]
	if not row then return false end
	if pos then
		local ctx=self.dread.ctx
		local wheel=ctx.recordedEngine and (kind=="WheelTime" or kind=="WheelThird" or kind=="WheelDark")
		lay(self,row,pos,if wheel then .48*(ctx.buildingGain or 1) else 1)
	end
	return true
end

function Works:levels(fx)
	local ctx=self.dread.ctx
	self.plant.gain=fx*(ctx.houseAir or 1)*(ctx.workGain or 1)
	local focus=ctx.workGain or 1
	if self.driving=="b_wheel_alone" and ctx.moment=="Wheel" and not ctx.soundLead and not ctx.soundWarning then focus=1 end
	self.hub.gain=(1-.42*self.hub.shut)*fx*focus
	self.crawl.gain=(1-.3*self.crawl.shut)*fx
	self.tock.gain=fx*(ctx.houseAir or 1)*(ctx.workGain or 1)
end

function Works:step(dt,eye)
	local dread=self.dread
	pumps(self,dt,dread.ctx.now())
	wheel(self,dt,eye)
	-- In the last third there is nothing else to hear either.
	self.cover=max(self.cover,min(1,(self.roar or 0)*.8))
	clockwork(self,eye)
	local ctx=dread.ctx
	local me=ctx.watching or ctx.me
	if me and me.room=="L03" and ctx.state.night and not dread.climb and self.rack:has("b_tone_generator")
		and dread.clock>=self.nextTick and dread.still>.8 and (ctx.buildingGain or 1)>.9 and (ctx.plantAir or 1)>.9
		and not self.rack.beds.b_wheel_turn and not self.rack.beds.b_wheel_alone and dread.clock>=self.held then
		self.nextTick=dread.clock+between(self,7,16)
		local room=ctx.world.Scenery:FindFirstChild("L03")
		local tank=room and room:FindFirstChild("Lubricants")
		local tray=tank and tank:FindFirstChild("Catch tray")
		local board=room and room:FindFirstChild("Starting board")
		local gauge=board and board:FindFirstChild("Needle")
		local drip=tray and (not gauge or between(self,0,1)<.55)
		local source=if drip then tray else gauge
		if source then dread:foley(if drip then "Drip1" else "Tock",source.Position,.16,between(self,.76,1.13)) end
	end
	for _,s in {self.hub,self.crawl,self.tock} do
		if s.at~=s.shown or s.want~=s.shut then dread:settle(s,dt,(s.at-eye).Magnitude) end
	end
end

-- Every recording the tables above ask for by name.
function Works.keys()
	local keys={}
	local function add(row)
		for i,layer in row do
			if i==1 and type(layer)=="string" then continue end
			keys[layer[1]]=true
		end
	end
	for _,list in {Works.Cues,Works.Hints,Works.Blows} do for _,row in list do add(row) end end
	return keys
end
return Works
