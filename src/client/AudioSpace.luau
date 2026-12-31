-- Local room responses and character foley. The server has a separate acoustic
-- graph for perception. Muting this mixer never makes an actor stealthier.
local Players = game:GetService("Players")
local Space = {}
Space.__index = Space
local V = Vector3.new
local UP = Vector3.yAxis

-- Decay (seconds), reflection level (dB), continuous ventilation and distant rumble.
local roomTone = {
	L01={0.51,-23,0.70,0.41}, L02={0.80,-20,0.85,0.24}, L03={1.16,-19,0.66,0.62},
	L04={0.84,-20,0.65,0.37}, L05={1.78,-17,0.65,0.98}, L06={0.93,-20,0.73,0.53},
	L07={0.53,-25,0.80,0.19}, L08={0.50,-25,0.54,0.24}, L09={1.27,-18,0.64,0.63},
}
local hallTone = {1.18,-19,0.39,0.97}

-- Additional local detail is tied to installed fittings. Missing props in an
-- early blockout are silent. Mechanical entries require the actual live feed.
-- Set the coil voices on the face of the lens and over the monitor vents.
-- A ray to the mount itself stops at the solid casing, even at arm's length.
local fittings = {
	{path={"L02","Induction drum","Mount_Chamber"}, key="Coil", id="induction",
		radius=22, gain=.34, pitch=.74, offset=11.6, port=V(0,4.24,3.38), powered=true},
	{path={"L03","Jacket cooler","Cowl"}, key="Steam", id="coolant",
		radius=23, gain=.27, pitch=.86, offset=16.7, powered=true},
	{path={"L04","Canteen","Galley","Plenum"}, key="Drive", id="locker",
		radius=19, gain=.37, pitch=1.21, offset=14.2, powered=true},
	{path={"L06","Extraction plenum","Trap"}, key="Trickle", id="runoff",
		radius=17, gain=.51, pitch=.89, offset=7.9, rise=.18},
	{path={"L07","DressingRoom","Washstand","Nozzle"}, key="Drip", id="tap",
		radius=14, gain=.49, pitch=1.16, offset=3.5},
	{path={"L08","Custody","Duty station","Mount_Terminal"}, key="Coil", id="monitor",
		radius=15, gain=.28, pitch=1.34, offset=17.4, port=V(0,2.13,.26), powered=true},
}
local function fixtures(world)
	local anchors = {}
	local function fitting(room,...)
		local part=world.Scenery:FindFirstChild(room)
		for _,name in {...} do
			if not part then return nil end
			part=part:FindFirstChild(name)
		end
		return part
	end
	anchors.rain=fitting("L09","Interior","Glazing")
	anchors.court=fitting("DeltaA","Transformer court","Glazing")
	anchors.cold=fitting("L09_L01","Cold store","Inspection pane")
	anchors.register=fitting("L05","Gallery","Return air","Spindle")
	anchors.drain=fitting("L06","Parts wash","Strainer")
	anchors.sink=fitting("L07","DressingRoom","Washstand","Drain")
	anchors.reader=fitting("L07","DressingRoom","Illuminator","Ballast")
	for _,item in fittings do
		local part = world.Scenery
		for _,name in item.path do
			part = part:FindFirstChild(name)
			if not part then break end
		end
		if part then anchors[item.id] = part end
	end
	local hall = world.Scenery:FindFirstChild("L05")
	local area = world.Rooms:FindFirstChild("L05")
	local rail = hall and hall:FindFirstChild("Surge guard")
	if area and rail then
		for _,part in rail:GetChildren() do
			if part.Name=="Louvre" and part:GetAttribute("Noisy") then
				anchors[if area.CFrame:PointToObjectSpace(part.Position).X < 0 then "west" else "east"] = part
			end
		end
	end
	local complete=anchors.rain and anchors.court and anchors.cold and anchors.register
		and anchors.drain and anchors.sink and anchors.reader and anchors.west and anchors.east
	if complete then
		for _,item in fittings do
			if not anchors[item.id] then return anchors,false end
		end
	end
	return anchors,complete~=nil
end

function Space.new(ctx, mix)
	local anchors,complete=fixtures(ctx.world)
	return setmetatable({
		ctx = ctx, mix = mix, walkers = {}, anchors = anchors, nextScene = 0, nextMove = 0,
		recheck = if ctx.world:GetAttribute("Detailed") and not complete then 2 else nil,
		random = Random.new(), nextBreath = 0,
	},Space)
end

function Space:point(id: string, fallback: string?): Vector3?
	local world = self.ctx.world
	local obj = world.Handles:FindFirstChild(id) or world.Markers:FindFirstChild(id)
	if obj then return obj.Position end
	local area = fallback and world.Rooms:FindFirstChild(fallback)
	if area then return area.Position end
	return nil
end

function Space:panel(room: string): Vector3?
	return self:point("Panel"..room,room)
end

-- Match the pressure recorder in ReturnVane. A powered gallery, a ward
-- or a hand left on the wrong notch cannot pressurize the return.
local function pressure(self,state)
	local port,j=self.anchors.register,state.jobs
	if not port or not port.Parent or self.ctx.stale or state.paused or state.phase~="Active"
		or not state.grid.machines.L06 or not j or not j.target or not j.aligned
		or j.returnMark~=j.target or j.clutchMark~=j.target then return 0 end
	if j.ventilation then return 1 end
	for _,p in state.crew do
		local h=p.hold
		if h and h.id=="Fan" and p.connected and p.life=="Up" and not p.hand and p.room=="L06"
			and state.now>=h.start and state.now<h.finish then return .57 end
	end
	return 0
end

local tones={L02="b_tone_lab",L04="b_tone_canteen",L05="b_tone_hall",L09="b_tone_bay"}
-- The pump replicates completed pressure time every tenth of a second.
-- Its first possible sag is at .55. Leave the near bank until last.
local shelves={V(1,17,-68),V(4,17,-81),V(-2,17,-98)}
local cutoff={.40,.46,.52}
local function laboratory(self,night)
	if self.ctx.lab then return self.ctx.lab:shelves(self.mix,night) end
	local pump=self.ctx.world.Handles:FindFirstChild("RackPump")
	local rack=night.rack
	if not pump or not rack or rack.trip or (pump:GetAttribute("Steam") or 0)<.18 then return end
	local done=pump:GetAttribute("Done") or 0
	for i,at in shelves do
		if done>=cutoff[i] or rack.sag then continue end
		self.mix:loop("glass"..i,nil,at,84,0,1,nil,3,"b_glass_ring",.074+.019*i,.92+.04*i,1.52*(i-1))
	end
end

-- Addresses of the surviving corridor bulbs in Photometry. Keep the
-- source at the fitting as you pass underneath it and look back.
local bulbs={V(-77,16,-76),V(79,10,-60),V(40,13,64),V(-53,7,51),V(-56,16,3),V(50,7,-2),
	V(-53,7,-59),V(57,7,-45),V(9,19,96),V(-44,7,98),V(38,19,-46),V(51,19,48),V(-81,9,50)}
local function passage(self,eye)
	local lamp,distance
	for _,at in bulbs do
		local d=(eye-at).Magnitude
		if not distance or d<distance then lamp,distance=at,d end
	end
	self.mix:loop("ballast","Coil",lamp,78,.12,.81,3,3)
	local hit=workspace:Raycast(eye,-UP*9,self.mix.ray)
	local part=hit and hit.Instance
	if part and (part:GetAttribute("Wet") or part.Name=="Way" and part.Parent and part.Parent:GetAttribute("Wet")) then
		self.mix:loop("seep","Trickle",part.Position,55,.12,.76,6,2)
	end
end

local function localSound(self,state,zone,eye)
	local mix,night=self.mix,state.night
	local dread=self.ctx.dread
	if self.zone~=zone then
		self.zone,self.wait,self.due=zone,2.1,mix.clock+2.1
		self.valves=nil
	end
	if zone=="L02" then laboratory(self,night)
	elseif zone=="L09" and not night.rooms and night.act==6 and not state.lift.started and dread and dread.works and not dread.works.liftAlone then
		dread:cue("LiftAlone",self:point("Car","L09"))
	elseif zone=="L08" then
		local radio=self.ctx.world.Handles:FindFirstChild("Radio")
		local hot=radio and night.dial and night.dial.on
		if hot then
			self.valves=self.valves or mix.clock
			local heat=math.min(1,(mix.clock-self.valves)/2.4)
			mix:loop("valves","Coil",radio.Position,20,.05+.12*heat,.53+.43*heat,1,3)
		else self.valves=nil end
	elseif zone=="" and eye then passage(self,eye) end
	-- A cooling lift ticks more slowly with each contraction. The clothes
	-- rail moves only once on a visit. Missed sounds never queue.
	if mix.clock<self.due or not dread or (self.ctx.houseAir or 1)<.95 then return end
	if zone=="L09" and (night.act or 1)<6 and not state.lift.started then
		local car=self:point("Car","L09")
		if car then dread:foley("Tock",car+UP*2,.18,self.random:NextNumber(.71,.97)) end
		self.wait=math.min(18,self.wait*1.54)
		self.due=mix.clock+self.wait+self.random:NextNumber(.1,1.1)
	elseif zone=="L01" and dread.rack:has("place_hanger") then
		if mix.clock<(self.nextRail or 0) or self.ctx.holdSpeech then return end
		self.nextRail=mix.clock+180
		dread:foley("place_hanger",V(-75,11,-102),.19,self.random:NextNumber(.86,1.05))
		self.due=math.huge
	end
end

function Space:ambience(state, me, flow)
	local mix = self.mix
	local zone = me.room or ""
	local tone = roomTone[zone] or hallTone
	local grid = state.grid
	local now = self.ctx.now()
	local active = state.phase == "Active" and not state.paused
	local ward = grid.wards[zone] or grid.respiteUntil > now
	local scale = if active then 1 else 0.62
	mix:scene(tone[1],tone[2])
	local eye = workspace.CurrentCamera and workspace.CurrentCamera.CFrame.Position
	-- Session reports an empty room between doors. Use the cold riser volume.
	local rooms = self.ctx.roomLight and self.ctx.roomLight.sets
	local riser = rooms and rooms.L03_L06 and rooms.L03_L06.cold
	local delta = riser and eye and (eye-riser.center)
	local ramp = zone=="L03_L06" or (zone=="" and delta and math.abs(delta.X)<riser.half.X
		and math.abs(delta.Y)<riser.half.Y and math.abs(delta.Z)<riser.half.Z)
	local plant = active and state.night and (zone=="L03" or ramp)
	local amount = if zone=="L03" then .14 else .075
	self.ctx.inPlant = plant and mix.recorded and (mix.beds.supply and mix.beds.supply.recording~=nil
		or mix:recorded("b_tone_generator")) or false
	local climb=state.night and state.night.climb
	local inside=active and state.night and not (type(climb)=="table" and climb.on~=false and climb.stage and climb.stage~="")
	local supply=mix.beds and mix.beds.supply
	local house=inside and mix.recorded and (supply and supply.recording and supply.key==tones[zone]
		or mix:recorded(tones[zone] or "b_tone_bay") or zone=="L02" and mix:recorded("b_glass_ring"))
	if inside and mix.recorded and not plant then
		local screen=state.grid.machines.L08
		if screen and not self.screen and mix.clock>=(self.nextScreens or 0) and self.ctx.dread and self.ctx.dread.cue then
			local radio=self:point("Radio","L08")
			if radio and eye and (eye-radio).Magnitude<38 and not self.ctx.holdSpeech then
				self.ctx.dread:cue("ScreensWake",radio)
				self.nextScreens=mix.clock+180
			end
		end
		self.screen=screen
	end
	if house and not plant then
		localSound(self,state,zone,eye)
		if zone=="L07" then mix:finishScene() return end
		local amount=if zone=="L09" then .043 elseif zone=="L05" or zone=="L04" then .085 else .16
		mix:loop("supply","Room",nil,0,if zone=="" then .06 else .14,.91,nil,nil,tones[zone],amount)
	else
		if inside and zone=="L02" and self.ctx.lab then laboratory(self,state.night) end
		mix:loop("supply","Room",nil,0,tone[3]*scale,if ward then 1 else .94,nil,nil,plant and "b_tone_generator",amount)
		mix:loop("outside","Air",nil,0,tone[4]*scale,.92,nil,nil,plant and "b_pumps_far",amount*.53)
	end

	local function spot(id,key,location,radius,volume,pitch,offset,motor)
		if location then mix:loop(id,key,location,radius,volume,pitch,offset,if motor then 3 else 2) end
	end

	-- The motor belongs to a real charging car. No charging bed is inferred
	-- from battery, respite, or from the normal powered loading bay.
	local car = self:point("Car","L09")
	if active and state.lift.started and state.lift.charge < 20 and grid.primary=="L09" then
		spot("winder","Lift",car and car-UP*4,52,1,0.91,math.clamp(state.lift.charge*0.91,0,18.1),true)
	end
	local carZone = self.ctx.world.Markers:FindFirstChild("Car")
	-- The sound comes through the gasket into the aisle. The full
	-- structural sweep remains behind the glass and blocks other paths.
	local pane=self.anchors.cold
	if pane and pane.Parent then
		local level=if active and grid.machines.L06 then .28 else .14
		mix:loop("coldBank","Drive",pane.CFrame:PointToWorldSpace(V(1.90,0,.30)),9.5,level,self.coldPitch or .64,27.2,1)
		mix:loop("coldGlass","Trickle",pane.CFrame:PointToWorldSpace(V(-.50,-1.17,.30)),6.75,.045,.74,12.6,1)
	end
	local glass = self.anchors.rain
	if house and zone=="L09" then glass,carZone=nil,nil end
	if glass and glass.Parent then
		spot("bayWeather","Rain",glass.CFrame:PointToWorldSpace(V(0,0,.15)),57,0.95,1)
	elseif carZone then
		spot("bayWeather","Rain",carZone.CFrame:PointToWorldSpace(V(7,6,10)),57,0.95,1)
	end
	local yard=self.anchors.court
	if yard and yard.Parent then
		-- Project onto the interior face of the sealed observation sash.
		spot("yardRain","Rain",yard.CFrame:PointToWorldSpace(V(0,0,.30)),31,.72,.91,12.5)
		spot("yardHum","Coil",yard.CFrame:PointToWorldSpace(V(-.82,-1.09,.30)),19,.21,.65,8.2)
	end

	-- Every source has a physical origin, including contacts during transfer.
	local working = {}
	for _, crew in state.crew do
		if crew.connected and crew.hold then working[crew.hold.id] = true end
	end
	for room in grid.machines do
		-- The return operator stands eight studs from the Cafeteria
		-- panel. Its steady coil must leave room for the fan trough.
		local level=if room=="L02" then .92 elseif house and (room=="L09" or room=="L04") then .034 else .48
		spot("supply"..room,"Coil",self:panel(room),29,level,.99,nil,true)
	end
	if grid.machines.L03 and not self.ctx.recordedEngine then
		local running = state.jobs.generator or working.Crank
		spot("engine","Drive",self:point("Crank","L03"),53,if running then 1 else 0.28,if running then 0.94 else 0.76,nil,true)
	end
	if grid.machines.L06 and (working.Fan or state.jobs.ventilation) then
		spot("exhaust","Steam",self:point("Fan","L06"),45,1.14,1,nil,true)
	end
	if grid.machines.L02 and working.Rack then
		spot("rack","Drive",self:point("Rack","L02"),22,0.69,1.23,nil,true)
	end

	local stored = self:point("Stripes","L01")
	if not house or zone=="L01" then
		spot("incoming","Mill",stored and stored+UP*7,38,if house then .09 else .80,0.94)
	end
	local drain,sink=self.anchors.drain,self.anchors.sink
	spot("drain","Drip",if drain and drain.Parent then drain.Position+UP*.15 else self:point("Square"),31,0.88,0.92,10.13)
	spot("sink","Trickle",if sink and sink.Parent then sink.Position+UP*.15 else self:point("PanelL07"),32,1,0.96)
	-- The upper slot nearest the drawer is 570 mm off centre, 131 mm
	-- above the ballast. Put the hum 10 mm in front of the steel rim.
	local reader = self.anchors.reader
	if active and not self.ctx.stale and grid.machines.L07 and reader and reader.Parent then
		local slot = reader.CFrame:PointToWorldSpace(V(570/280,131/280,-15/280))
		spot("reader","Coil",slot,9.5,.24,1.17,5.2,true)
	end
	local vent = self:point("Return")
	if vent then
		local flowing = grid.machines.L06 and state.jobs.ventilation
		-- The running fan has its own gusts at the grille in the joined night.
		local fan=house and state.night.facts and state.night.facts.fan
		spot("servery","Steam",vent+UP*5,35,if fan then .065 elseif flowing then .9 else .24,if flowing then 1.12 else .78)
	end
	self.flow=flow or pressure(self,state)
	if self.flow>0 then
		local port=self.anchors.register.CFrame:PointToWorldSpace(V(0,0,.12))
		mix:loop("returnAir","Steam",port,14,.20*self.flow,1.07,4.3,1)
	end
	for _,item in fittings do
		local anchor = self.anchors[item.id]
		if not anchor or not anchor.Parent then continue end
		if item.powered and not grid.machines[item.path[1]] then continue end
		local point = if item.port then anchor.CFrame:PointToWorldSpace(item.port) else anchor.Position+UP*(item.rise or 0)
		mix:loop(item.id,item.key,point,item.radius,item.gain,item.pitch,item.offset,if item.powered then 3 else 1)
	end
	-- The two raised, noisy louvres have independent air resonances. Keep
	-- the pressure sound local to the mouths, below the footfall above it.
	for i,id in {"west","east"} do
		local grate = self.anchors[id]
		if grate and grate.Parent then
			mix:loop(id,"Air",grate.Position+UP*.20,14,.31,if i==1 then .77 else 1.09,12.2*i,1)
		end
	end
	mix:finishScene()
end

local function restoreRunning(track)
	local sound = track.running
	if sound and sound.Parent and sound.Volume == track.managed then sound.Volume = track.original end
	track.running, track.original, track.managed = nil, nil, nil
end

local function running(track,root,gain)
	-- Keep stock locomotion available during a cold start or bank failure.
	-- Only touch the duplicate running loop, including when effects are muted.
	local sound = root:FindFirstChild("Running")
	if track.running and track.running ~= sound then restoreRunning(track) end
	if not sound or not (sound:IsA("Sound") or sound:IsA("AudioPlayer")) then return end
	if not track.running or sound.Volume ~= track.managed then
		track.running, track.original = sound, sound.Volume
	end
	local target = track.original*gain
	if sound.Volume ~= target then sound.Volume = target end
	track.managed = sound.Volume
end

-- Match HunterSenses: the material of the contact, not a room-wide guess.
-- Alternate disjoint bands even if the random source gives us the same draw.
local function boot(self,hit,pos,p,sprint,near,far)
	local mix = self.mix
	if not mix.record or not mix.reel or not self.ctx.state.night or self.ctx.state.phase~="Active" then return false end
	local climb = self.ctx.state.night.climb
	if type(climb)=="table" and climb.on~=false and climb.stage and climb.stage~="" then return false end
	local part,m = hit.Instance,hit.Material
	local wet = part:GetAttribute("Wet") or m==Enum.Material.Water
	local plate = part:GetAttribute("Noisy") or m==Enum.Material.Metal or m==Enum.Material.DiamondPlate or part.Name=="Stair run"
	local paper = part:GetAttribute("Paper") or part.Name=="Paper" or part.Name=="Page" or part.Name=="Pages"
	local tile = m==Enum.Material.CeramicTiles or m==Enum.Material.Marble
	local damp = part.Name=="Way" and part.Parent and part.Parent:GetAttribute("Wet")
	local surface = if sprint then "run" elseif wet then "wet" elseif plate then "plate" elseif paper then "paper"
		elseif tile then "tile" elseif damp then "wet" else "dust"
	local loud = wet or plate
	local amount = if p.crouch then .012 elseif sprint then .66 elseif loud then .36 else .21
	local radius = if p.crouch then 9 elseif sprint then 38 elseif loud then 24 else 17
	if far then
		amount*=.46
		radius=340
	end
	local sign = if self.lastBoot then -1 else 1
	local pitch = 1 + sign*self.random:NextNumber(.019,.052)
	local volume = amount*(1 + sign*self.random:NextNumber(.023,.061))
	local offset = (if sign==1 then .012 else 0)+self.random:NextNumber(0,.008)
	local played,lane = mix:record("b_step_"..surface,pos,radius,volume,pitch,if near then 2 else 1,offset,if sprint then .24 else .32)
	if lane then self.lastBoot = not self.lastBoot end
	return played
end

-- Reposition two actual heel strikes. The next one answers from the
-- friend's real contact. No timer can invent a stride after they stop.
local function other(self,track,p,pos)
	local ctx=self.ctx
	local night=ctx.state.night
	local eye=workspace.CurrentCamera and workspace.CurrentCamera.CFrame
	if not night or not eye or p.life~="Up" or p.crouch or p.hide or p.hold
		or type(night.climb)=="table" and night.climb.on~=false and night.climb.stage and night.climb.stage~="" then return pos,false end
	local delta=pos-eye.Position
	if delta.Magnitude<17 then return pos,false end
	local deal=night.rate
	if not deal or deal.kind~="Boots" or deal.friend~=p.slot or deal.slot~=ctx.me.slot
		or ctx.watching or ctx.me.life~="Up" or ctx.me.hide or ctx.me.room~=""
		or ctx.now()<deal.at or ctx.now()>=deal.at+2.4 or delta.Magnitude<48 or delta.Magnitude>185
		or math.abs(eye.Position.X-37.8)>5 or eye.Position.Y<12 or eye.Position.Y>22
		or eye.Position.Z< -62 or eye.Position.Z>26 or math.abs(eye.LookVector.Z)<.76
		or eye.LookVector:Dot(delta.Unit)>-.66 then return pos,true end
	if track.deal~=deal.id then track.deal,track.strokes=deal.id,0 end
	track.strokes+=1
	if track.strokes>2 then return pos,true end
	local ahead=math.sign(eye.LookVector.Z)*(7+track.strokes*2)
	return V(37.8,12.73,eye.Position.Z+ahead),false
end

local function foot(self, track, p, root, localActor, sprint)
	local hit = workspace:Raycast(root.Position, -UP*4.3, self.mix.ray)
	if not hit or hit.Normal.Y < 0.5 then return end
	local m = hit.Material
	local metal = hit.Instance:GetAttribute("Noisy") or m == Enum.Material.Metal or m == Enum.Material.DiamondPlate
		or m == Enum.Material.CorrodedMetal or m == Enum.Material.Foil
	local wet = hit.Instance:GetAttribute("Wet") or m == Enum.Material.Water
	local drag = p.pulledBy or p.life=="Down"
	-- WalkDeck's damp finish is on the passage, not its physical support.
	-- Each third boot gets a short squeak, alternating feet. Keep the dry
	-- hearing distance and leave the full splash for standing water.
	local route = not (drag or wet or metal) and hit.Instance.Name=="Way" and hit.Instance.Parent
	track.damp = if route and route:GetAttribute("Wet") then ((track.damp or 0)+1)%3 else nil
	local damp = track.damp==0 and self.mix.bank.Wet.IsReady
	local pos = hit.Position + UP*0.23 + root.CFrame.RightVector*(if track.left then -0.45 else 0.45)
	local key = if drag then "Cloth" elseif wet or damp then "Wet" elseif metal then "Steel"
		elseif track.left then "StepL" else "StepR"
	if not self.mix.bank[key].IsReady then
		key = if self.mix.bank.StepL.IsReady then "StepL" else "StepR"
	end
	local strength = if drag then 0.54 elseif p.crouch then 0.20 elseif sprint then 1.13
		elseif p.hand then 0.79 else 0.65
	local pitch = (if sprint then 1.11 elseif p.hand then 0.93 else 1) * self.random:NextNumber(0.955,1.048)
	local radius = if p.crouch then 9 elseif sprint then 38 elseif metal or wet then 24 else 17
	local near = localActor or (workspace.CurrentCamera and (pos-workspace.CurrentCamera.CFrame.Position).Magnitude < 10)
	local boost = p.boostUntil and p.boostUntil>self.ctx.now()
	local far=false
	if not localActor and not drag then pos,far=other(self,track,p,pos) end
	if far then radius,strength=340,strength*.46 end
	if drag or not boot(self,hit,pos,p,sprint and (not p.hand or boost),near,far) then
		self.mix:shot(key,pos,radius,if damp then strength*.48 else strength,if damp then pitch*1.46 else pitch,if near then 2 else 1)
	end
	-- The foreman's band ticks for whoever is wearing it, on the same hand. Bent
	-- double with the wrist held still, it does not.
	local dread = self.ctx.dread
	local climb = self.ctx.state.night and self.ctx.state.night.climb
	if dread and dread.tick and not track.left and not p.crouch and not drag and dread.carried(p)
		and not (type(climb)=="table" and climb.stage=="Pull") then
		dread:tick(root.Position+root.CFrame.RightVector*1.1-UP*.4,if localActor then .8 else 1)
	end
	if sprint and localActor and not track.left then
		self.mix:shot("Cloth",nil,0,0.27,pitch*1.07,1)
	end
	track.left = not track.left
end

function Space:walkersStep(state,me)
	local clips = self.mix.bank
	local ready = clips.StepL.IsReady or clips.StepR.IsReady
	if not ready and state.night and state.phase=="Active" and self.mix.recorded then
		ready = self.mix:recorded("b_step_dust")
	end
	local stock = if ready then 0 else self.ctx.settings.effects or 1
	for key, track in self.walkers do
		if not state.crew[key] then restoreRunning(track) self.walkers[key]=nil end
	end
	for key, p in state.crew do
		local localActor = me.slot == p.slot
		local owner = if localActor then self.ctx.player else Players:GetPlayerByUserId(p.userId)
		local character = owner and owner.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local track = self.walkers[key]
		if track and (not p.connected or track.root ~= root) then
			restoreRunning(track)
			self.walkers[key],track = nil,nil
		end
		if not p.connected or not root then continue end
		if not track then
			track = {root=root,last=root.Position,distance=0,left=false,mutedAt=0,at=self.mix.clock}
			self.walkers[key] = track
		end
		if self.mix.clock >= track.mutedAt or stock~=track.gain then
			track.mutedAt,track.gain = self.mix.clock+0.5,stock
			running(track,root,stock)
		end
		local elapsed = self.mix.clock-track.at
		track.at = self.mix.clock
		local delta = (root.Position-track.last) * V(1,0,1)
		track.last = root.Position
		local d = delta.Magnitude
		-- A delayed frame of legitimate sprinting can cover more than five
		-- studs. Play at most the newest contact and ignore teleports.
		if not ready or d>math.clamp(elapsed*21+.75,5,9) or (state.phase~="Active" and not (state.phase=="Lobby" and p.practice and me.practice))
			or p.life=="Grabbed" or p.life=="Dead" or p.hide or state.paused or p.rejoining then
			track.distance=0
			continue
		end
		if d<0.012 then continue end
		local sprint = p.sprint and not p.crouch and root.AssemblyLinearVelocity.Magnitude>16
		local step = if p.life=="Down" then 2.2 elseif p.crouch then 2.7 elseif sprint then 4 else 3.5
		track.distance += d
		if track.distance >= step then
			track.distance %= step
			foot(self,track,p,root,localActor,sprint)
		end
	end
end

-- Match the normalized shaft speed in ColdStoreView, including travel
-- outside the window. No extra scene queries or playback lanes. Reduced
-- motion suppresses the blade movement, but the supply still sounds live.
local function trackRotor(self,state,now)
	if not self.anchors.cold then return end
	local dt=now-(self.rotorAt or now)
	self.rotorAt=now
	if state.phase~="Active" then
		self.coldLoad=nil
	elseif not (self.ctx.stale or state.paused) then
		local live=state.grid.machines.L06
		local target=if live then 1 else 0
		local old=self.coldLoad or target
		if old~=target then
			local tau=if live then .78 else 1.63
			old=target+(old-target)*math.exp(-dt/tau)
		end
		self.coldLoad=if math.abs(old-target)<.0005 then target else old
	end
	-- Update only the admitted player at the movement cadence. The same
	-- value seeds a late admission without re-cueing the recording.
	if now<self.nextMove then return end
	local pitch=.64+.32*(self.coldLoad or 0)
	if pitch==self.coldPitch then return end
	self.coldPitch=pitch
	local lane=self.mix.beds.coldBank
	if lane and lane.seen==self.mix.serial then lane.player.PlaybackSpeed=pitch end
end

function Space:step()
	local state, me = self.ctx.state,self.ctx.me
	if not state or not me or not state.grid then return end
	local now = self.mix.clock
	-- Only retry while the persistent scenery is still arriving.
	-- Reposition existing sound lanes without restarting their loops.
	if self.recheck and now >= self.recheck then
		local anchors,complete=fixtures(self.ctx.world)
		self.anchors=anchors
		self.recheck=if complete then nil else now+2
		self.nextScene=now
	end
	trackRotor(self,state,now)
	local flow=pressure(self,state)
	if now >= self.nextScene or self.live ~= state.grid.primary or self.winding ~= state.lift.started or flow~=self.flow
		or self.paused ~= state.paused or self.phase ~= state.phase then
		self:ambience(state,self.ctx.watching or me,flow)
		self.live,self.winding,self.paused,self.phase = state.grid.primary,state.lift.started,state.paused,state.phase
		self.nextScene = now+0.14
	end
	if now >= self.nextMove then
		self.nextMove = now+1/30
		self:walkersStep(state,me)
	end
	if now >= self.nextBreath and state.phase=="Active" and not state.paused and me.life=="Down" then
		self.nextBreath = now + self.random:NextNumber(4.2,6.2)
		self.mix:shot("Breath",nil,0,0.75,self.random:NextNumber(0.89,1.02),2)
	end
end

function Space:reset()
	self.zone,self.valves,self.screen=nil,nil,nil
	self.ctx.inPlant=nil
	self.coldLoad,self.rotorAt,self.coldPitch=nil,nil,nil
	self.nextScene,self.nextBreath,self.nextMove = 0,0,0
	for _,track in self.walkers do restoreRunning(track) end
	table.clear(self.walkers)
end

return Space
