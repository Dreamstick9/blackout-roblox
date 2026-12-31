-- Spatial bus and bounded playback lanes. The listener only hears this game's
-- emitters. No microphone, gameplay remotes or device volume changes here.
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Bank = require(script.Parent.AudioBank)
-- Everything in here waits for the first words of the ride. See AudioLine.
local Line
pcall(function() Line = require(script.Parent:WaitForChild("AudioLine",5)) end)

local Mix = {}
Mix.__index = Mix
local LIMIT, MAX_BEDS = 22, 8
local GROUP = "Blackout.S01"
local DUCK_GAIN = 10^(-6/20)
-- Reserve players, never playback lanes, for clips that often meet another
-- copy at the same instant. They share the same asset cache as the originals.
local WARM = {"Claw","Impact","Cloth","Breath","Relay","Switch","StepL","StepR","Steel","Wet"}
local function node(kind, name, parent)
	local n = Instance.new(kind)
	n.Name, n.Parent = name, parent
	return n
end

local function link(parent, from, to)
	local w = Instance.new("Wire")
	w.SourceInstance, w.TargetInstance, w.Parent = from, to, parent
	return w
end

local function source(folder: Folder, key: string, asset: string?)
	local p = Instance.new("AudioPlayer")
	p.Name = key
	p.Volume = 0
	p.AutoLoad = true
	if Line then Line.load(p, asset or Bank[key].asset) else p.Asset = asset or Bank[key].asset end
	p.Parent = folder
	return p
end

local function listener(self)
	local camera = workspace.CurrentCamera
	if not camera or (camera == self.camera and self.listener.Parent == camera) then return end
	if self.listener then self.listener:Destroy() end
	self.camera = camera
	local ear = Instance.new("AudioListener")
	ear.Name = "Meridian"
	ear.AudioInteractionGroup = GROUP
	ear.Parent = camera
	self.listener = ear
	self.earWire.SourceInstance = ear
end

function Mix.new(ctx)
	local group = node("Folder","BlackoutAudio",SoundService)
	local speakers = node("Folder","BlackoutSources",workspace)
	local output = node("AudioDeviceOutput","Headphones",group)
	output.Player = ctx.player
	local compressor = node("AudioCompressor","Headroom",group)
	compressor.Threshold, compressor.Ratio = -10, 2.7
	compressor.Attack, compressor.Release = 0.008, 0.21
	local space = node("AudioReverb","Room",group)
	space.DryLevel, space.WetLevel, space.DecayTime = 0, -21, 0.79
	-- Held breath and a blow to the head shut the ears here, after the mix.
	local ears = node("AudioEqualizer","Ears",group)
	link(group, compressor, ears)
	local master = link(group, ears, output)
	link(group, space, compressor)
	local params = RaycastParams.new()
	params.IncludeInstances = {ctx.world.Scenery, ctx.world.Gates}
	params.RespectCanCollide = true
	local self = setmetatable({
		ctx = ctx, group = group, speakers = speakers, space = space, master = master, out = compressor, ears = ears,
		earWire = link(group, nil, space), ray = params, clips = node("Folder","Clips",group),
		bank = {}, busy = {}, lanes = {}, beds = {}, spares = {}, queue = {}, candidates = {},
		count = 0, serial = 0, order = 0, clock = 0,
		duck = 1, duckUntil = 0, rejected = 0, late = 0, nextRead = 0, high = 0, steals = 0,
		still = 1, shut = 0,
		maxPeak = 0, warned = false, total = 0, decay = 0.79, wet = -21,
	},Mix)
	listener(self)
	if RunService:IsStudio() then
		self.meter = node("AudioAnalyzer","Monitor",group)
		self.meter.SpectrumEnabled = false
		link(group, compressor, self.meter)
	end
	for key in Bank do
		self.total += 1
		self.bank[key] = source(self.clips, key)
	end
	for _,key in WARM do
		local player = source(self.clips,key)
		player.Name = key.." overlap"
		table.insert(self.spares, player)
	end
	group:SetAttribute("Library",self.total)
	group:SetAttribute("Capacity",LIMIT)
	return self
end

local function stop(self, lane)
	if not lane.player then return end
	local p = lane.player
	p:Stop()
	p.Volume = 0
	lane.input.SourceInstance = nil
	self.busy[p] = nil
	if lane.bed then
		self.beds[lane.bed] = nil
		self.count -= 1
	end
	lane.bed, lane.player, lane.key, lane.sender = nil, nil, nil, nil
end

local function take(self, lane)
	if lane.player then
		self.steals += 1
		stop(self,lane)
	end
	return lane
end

local function acquire(self, priority: number, bus: string)
	local weakest, rank
	local settings = self.ctx.settings
	local quiet = settings[bus] == 0
	for _,lane in self.lanes do
		if not lane.player then return lane end
		-- Keep muted signals on their real routes, but never allow a silent
		-- channel to evict an audible one. Critical cues may replace peers in
		-- arrival order. The second wrist cannot steal the first.
		local silent = settings[lane.bus] == 0
		if quiet and not silent then continue end
		local value = if silent and not quiet then -1 else lane.priority
		if value < priority or (value == priority and priority >= 4) then
			if not weakest or value < rank or (value == rank and lane.order < weakest.order) then
				weakest, rank = lane, value
			end
		end
	end
	if #self.lanes < LIMIT then
		local lane = {input = link(self.group, nil, self.out)}
		table.insert(self.lanes, lane)
		return lane
	end
	if weakest then return take(self,weakest) end
	self.rejected += 1
	return nil
end

-- A spare can move to any lane, so an attack never takes an arbitrary
-- reassigned player while a ready copy is idle in a different lane.
local function voice(self, key, priority, bus)
	local player = self.bank[key]
	if not self.busy[player] then return player end
	local idle,loan
	for i,extra in self.spares do
		if self.busy[extra] then continue end
		if extra.Asset == Bank[key].asset then
			if extra.IsReady then return extra end
			idle = extra
		elseif i > #WARM then
			idle = idle or extra
		else
			loan = extra
		end
	end
	-- If a gait or a prior impact has used both copies, interrupt the
	-- older copy locally. Never delay a new wrist strike waiting for audio.
	if priority >= 4 then
		local prior
		for _,lane in self.lanes do
			if lane.key == key and not lane.bed and lane.priority <= priority and lane.player.IsReady
				and (self.ctx.settings[bus] ~= 0 or self.ctx.settings[lane.bus] == 0)
				and (not prior or lane.order < prior.order) then prior = lane end
		end
		if prior then
			local ready = prior.player
			take(self,prior)
			return ready
		end
	end
	if not idle and #self.spares < LIMIT then
		idle = source(self.clips,key)
		table.insert(self.spares,idle)
	end
	idle = idle or loan
	if not idle then self.rejected += 1 return nil end
	if idle.Asset ~= Bank[key].asset then idle.Asset = Bank[key].asset end
	idle.Name = key.." overlap"
	return idle
end

local function speaker(self, lane)
	if lane.emitter then return end
	local pin = Instance.new("Part")
	pin.Name = "Point"
	pin.Anchored = true
	pin.Size = Vector3.new(0.1,0.1,0.1)
	pin.CanCollide, pin.CanTouch, pin.CanQuery = false, false, false
	pin.CastShadow, pin.Transparency = false, 1
	pin.Parent = self.speakers
	local emitter = node("AudioEmitter","Source",pin)
	emitter.AudioInteractionGroup = GROUP
	emitter.DistanceAttenuationMode = Enum.DistanceAttenuationMode.Custom
	local eq = node("AudioEqualizer","Occlusion",pin)
	link(pin, eq, emitter)
	lane.emitter, lane.anchor, lane.eq = emitter, pin, eq
end

-- Only the source's own housing can be skipped. The first hit on a
-- neighbouring cabinet or the same shutter with a source beyond it stays.
local function emittingPart(self,part,pos)
	if part.Name=="Barrier" or (part.Name=="Stop" and part.Parent
		and (part.Parent.Name=="GateA" or part.Parent.Name=="GateB")) then
		return (part.CFrame.Position-pos).Magnitude<.01
	end
	if part.Name~="Housing" then return false end
	local board=part.Parent
	if board and board.Name=="Casing" then board=board.Parent end
	local room=board and board.Name:match("^Board(L%d%d)$")
	local handle=room and self.ctx.world.Handles:FindFirstChild("Panel"..room)
	return handle and handle.Position==pos
end

function Mix:audibility(pos: Vector3?, radius: number): (boolean, boolean)
	if not pos then return true, false end
	local camera = workspace.CurrentCamera
	if not camera then return false, false end
	local origin = camera.CFrame.Position
	local offset = pos - origin
	local d = offset.Magnitude
	if d >= radius then return false, false end
	if d <= 4 then return true, false end
	local hit = workspace:Raycast(origin, offset.Unit * (d - 0.36), self.ray)
	local part = hit and hit.Instance
	if part and emittingPart(self,part,pos) then return true, false end
	local blocked = hit ~= nil
	return not blocked or d < radius * 0.57, blocked
end

local function spatial(self, lane, pos: Vector3?, radius: number, blocked: boolean)
	if not pos then
		lane.input.TargetInstance = self.out
		return
	end
	speaker(self, lane)
	lane.input.TargetInstance = lane.eq
	if lane.anchor.Position ~= pos then lane.anchor.Position = pos end
	if lane.radius ~= radius then
		local near = math.min(6, radius*0.25)
		lane.emitter:SetDistanceAttenuation({
			[0] = 1, [near] = 1, [radius*0.46] = 0.43, [radius*0.76] = 0.115, [radius] = 0,
		})
		lane.radius = radius
	end
	if blocked ~= lane.blocked then
		lane.eq.HighGain = if blocked then -17 else 0
		lane.eq.MidGain = if blocked then -5 else 0
		lane.eq.LowGain = if blocked then -2 else 0
		lane.blocked = blocked
	end
end

-- The building reel shares the same admission, occlusion and priority limits as
-- the original library. Reserve decoders for the file, never extra mix lanes.
local function building(self)
	local dread = self.ctx.dread
	local reel = dread and dread.rack and dread.rack.from
	if self.building or not reel then return end
	self.building = {}
	for name, takes in reel.names do
		if name:sub(1,2) == "b_" then
			for _, clip in takes do
				if self.building[clip.asset] then continue end
				local pool = {}
				self.building[clip.asset] = pool
				for _ = 1, 9 do table.insert(pool,source(self.clips,"Building",clip.asset)) end
			end
		end
	end
	self.reel = reel
end

local function ready(self, clip)
	for _, player in self.building[clip.asset] or {} do
		if not self.busy[player] and self.reel.sound(player,clip.asset) then return player end
	end
end

function Mix:recorded(name)
	if not self.reel then return false end
	for _, clip in self.reel.names[name] or {} do
		if ready(self,clip) then return true end
	end
	return false
end

local featured={
	GlassQuiet={glass1=true,glass2=true,glass3=true},
	RollCall={b_chairs_turn=true}, Packing={b_paper_hand=true,b_fan_cut=true},
	SetOut={b_hat_slide=true}, LastTube={b_speaker_crackle=true},
	Shelf={b_drawer_far=true}, SecondSitting={b_chair_down=true,b_chairs_turn=true},
	Boots={StepL=true,StepR=true,b_step_dust=true,b_step_plate=true,b_step_run=true,b_step_wet=true},
}

local function level(self, lane)
	local control = self.ctx.settings[lane.bus] or 1
	local voice = self.ctx.voice
	local me = self.ctx.me
	if lane.bus ~= "radio" and me then
		if me.fatalAt then control *= math.clamp((me.fatalAt-self.ctx.now()-.17)/.45,0,1)
		elseif me.death then control *= if self.ctx.watching then .53 else 0 end
	end
	-- What my own hand is doing is never taken from me. HaulSound knows how much is left.
	if lane.own and self.ctx.haulSound then
		return math.clamp(lane.level * control * self.ctx.haulSound:share(true),0,10)
	end
	if lane.soft and lane.bus ~= "radio" and voice then
		control *= 1 - .55 * math.clamp(voice.duck or 0,0,1)
	end
	-- Ahead is the private sound inside its Still window. The other lanes stay quiet.
	local ahead=lane.cue=="Ahead" and self.ctx.moment=="Still" and not self.ctx.soundWarning
	local focus=featured[self.ctx.moment]
	local key=lane.bed or lane.key
	if self.ctx.workGain and lane.priority<5 and not ahead then
		if lane.bus=="radio" then
			-- A distress chirp still reaches a spectator, below the grip
			-- they are listening to through a survivor's helmet.
			if self.ctx.soundWarning then control*=.032 end
		elseif self.ctx.soundLead then control=0
		elseif self.ctx.soundWarning then
			-- Pressure cuts the shelves in order. Keep that countdown
			-- twenty dB below its normal level instead of losing all three.
			control*=if focus==featured.GlassQuiet and focus[key] then .1 else .00025
		elseif not (focus and focus[key]) then control*=self.ctx.workGain end
	end
	local direct=self.ctx.lab and self.ctx.lab.direct[lane.bed or lane.key]
	if direct or ahead then
		-- The rack supplies its own quiet intervals through Rate and pressure.
		return math.clamp(lane.level * control * (if lane.soft then self.duck else 1),0,10)
	elseif lane.bed and self.ctx.houseAir then
		control *= self.ctx.houseAir
	elseif lane.recording or self.ctx.houseAir and lane.soft and lane.bus~="radio" then
		control *= self.ctx.buildingGain or 1
	end
	return math.clamp(lane.level * control * (if lane.soft then self.duck else 1) * (if lane.bed then self.still else 1),0,10)
end

-- Focus can change after Audio:step. Cap existing lanes on that edge without
-- advancing their envelopes twice or turning a fading sound back up.
function Mix:refocus()
	for _,lane in self.lanes do
		local player=lane.player
		if player and lane.priority<5 then
			player.Volume=math.min(player.Volume,level(self,lane))
		end
	end
end

local function begin(self, key, pos, radius, amount, pitch, priority, bus, blocked, bed, offset, recording, cue)
	local clip = recording or Bank[key]
	local player
	if recording then player = ready(self,clip) else player = voice(self,key,priority,bus) end
	if not player then return nil end
	local lane = acquire(self,priority,bus)
	if not lane then return nil end
	self.order += 1
	lane.player, self.busy[player], lane.order = player, true, self.order
	spatial(self,lane,pos,radius,blocked)
	lane.recording, lane.cue = recording, cue
	lane.key, lane.bus, lane.born, lane.own = key, bus, self.clock, self.own
	lane.priority, lane.soft = priority, bed ~= nil or priority <= 2 or (bus=="radio" and priority<4)
	local target = amount * clip.gain * (if blocked then 0.6 else 1)
	lane.level = if bed then 0 else target
	lane.bed, lane.seen, lane.target = bed, self.serial, target
	lane.input.SourceInstance = player
	player.PlaybackSpeed = pitch
	player.Looping = bed ~= nil
	player.PlaybackRegion = NumberRange.new(clip.start, clip.stop or self.bank[key].TimeLength)
	if recording then
		player.Name = clip.key
		player.LoopRegion = player.PlaybackRegion
	end
	player.TimePosition = math.max(player.PlaybackRegion.Min,clip.start + (offset or 0))
	player.Volume = level(self,lane)
	if not bed then
		lane.ends = self.clock + ((clip.stop or player.TimeLength) - clip.start - (offset or 0)) / pitch
	end
	-- A reused overlap can be cold even when the original is ready.
	-- Give it one short scheduling window. Never play a late warning.
	lane.pending = not player.IsReady
	if not lane.pending then player:Play() end
	if bed then
		self.beds[bed] = lane
		self.count += 1
	end
	return lane
end

-- 1 steps, 2 physical work, 3 personal and electrical, 4 safety, 5 hunter.
function Mix:muted(sender)
	local muted = self.ctx.settings.muted
	local id = muted and muted[sender]
	if not id then return false end
	local state = self.ctx.state
	local member = state and state.crew and state.crew[sender]
	return id == true or (member ~= nil and member.userId == id)
end

function Mix:shot(key, pos, radius, amount, pitch, priority, bus, sender, cue): boolean
	if sender and self:muted(sender) then return false end
	local audible, blocked = self:audibility(pos,radius)
	if not audible or amount <= 0 then return false end
	-- A cue that arrives after a grab deadline would be actively misleading.
	if not self.bank[key].IsReady then self.late += 1 return false end
	local lane = begin(self,key,pos,radius,amount,pitch,priority,bus or "effects",blocked,nil,nil,nil,cue)
	if lane then lane.sender = sender end
	return lane ~= nil
end

-- Return false for cold, invalid or missing files so the caller can play the
-- old sound immediately. An inaudible event should stay inaudible.
function Mix:record(name,pos,radius,amount,pitch,priority,offset,duration)
	if not self.reel or not self.reel.names[name] then return false end
	local heard,blocked = self:audibility(pos,radius)
	if not heard then return self:recorded(name) end
	local clip = self.reel.pick(name,function(c) return ready(self,c) ~= nil end)
	if not clip then return false end
	-- Even a single take has two slightly different attacks. Keep steps,
	-- which already vary by foot, and timed slices on their own clocks.
	if offset==nil then
		self.alternate=self.alternate or {}
		self.alternate[name]=not self.alternate[name]
		pitch*=if self.alternate[name] then 1.014 else .986
	end
	local lane = begin(self,name,pos,radius,amount,pitch,priority,"effects",blocked,nil,offset,clip)
	if lane and duration then lane.ends = math.min(lane.ends,self.clock+duration) end
	return lane ~= nil,lane
end

function Mix:duckFor(seconds: number)
	self.duckUntil = math.max(self.duckUntil,self.clock + seconds)
end

-- How much of the room is left, 1 to 0. Beds only. Nothing that informs
-- ever goes through it, and the caller does the easing.
function Mix:quiet(amount: number)
	self.still = math.clamp(amount,0,1)
end

-- 0 open, 1 underwater. Everything but the player's own body.
function Mix:muffle(amount: number)
	amount = math.clamp(amount,0,1)
	if math.abs(amount-self.shut) < .01 and (amount > 0 or self.shut == 0) then return end
	self.shut = amount
	self.ears.HighGain = -36*amount
	self.ears.MidGain = -12*amount
	self.ears.LowGain = -3*amount
end

function Mix:recover()
	self.duckUntil = self.clock
end

function Mix:hush(key: string)
	for _,lane in self.lanes do
		if lane.player and lane.key==key and not lane.bed then
			lane.ends = math.min(lane.ends,self.clock+0.035)
		end
	end
end

function Mix:scene(decay: number, wet: number)
	self.serial += 1
	self.decay, self.wet = decay, wet
	table.clear(self.queue)
end

-- The supply, live machinery, plumbing and secondary details share eight
-- channels. Rank before admission. A distant prop or a fading bed must not
-- lock out an incoming motor. Keep a small bias for the current nearer source.
function Mix:loop(id, key, pos, radius, amount, pitch, offset, rank, replacement, gain, speed, start)
	local recording
	if replacement and self.reel then
		local lane = self.beds[id]
		if lane and lane.key == replacement and self.reel.sound(lane.player,lane.recording.asset) then
			recording = lane.recording
		else
			recording = self.reel.pick(replacement,function(c) return ready(self,c) ~= nil end)
		end
	end
	if recording then key,amount,pitch,offset = replacement,gain,speed or 1,start or 0
	elseif not key or not self.bank[key].IsReady then return end
	if amount <= .001 then return end
	local heard, blocked = self:audibility(pos,radius)
	if not heard then return end
	local q = self.candidates[id]
	if not q then q={id=id} self.candidates[id]=q end
	local distance = if pos then (pos-workspace.CurrentCamera.CFrame.Position).Magnitude/radius else 0
	q.recording = recording
	q.key,q.pos,q.radius,q.amount,q.pitch,q.offset = key,pos,radius,amount,pitch,offset
	q.blocked,q.rank = blocked,rank or (if pos then 2 else 4)
	q.score = q.rank-distance*0.6-(if blocked then 0.18 else 0)+(if self.beds[id] then 0.04 else 0)
	table.insert(self.queue,q)
end

local function louder(a,b)
	if a.score == b.score then return a.id < b.id end
	return a.score > b.score
end

function Mix:finishScene()
	local wants = self.queue
	table.sort(wants,louder)
	local count = math.min(MAX_BEDS,#wants)
	for i=1,count do
		local q = wants[i]
		local lane = self.beds[q.id]
		if lane and lane.key ~= q.key then stop(self,lane) lane = nil end
		if not lane then continue end
		lane.target = q.amount * (q.recording or Bank[q.key]).gain * (if q.blocked then 0.6 else 1)
		lane.seen, lane.rank = self.serial,q.rank
		if lane.player.PlaybackSpeed ~= q.pitch then lane.player.PlaybackSpeed = q.pitch end
		spatial(self,lane,q.pos,q.radius,q.blocked)
	end
	for i=1,count do
		local q = wants[i]
		if self.beds[q.id] then continue end
		if self.count >= MAX_BEDS then
			local retiring
			for _,lane in self.beds do
				if lane.seen ~= self.serial and (not retiring or lane.level < retiring.level) then
					retiring = lane
				end
			end
			if not retiring then break end
			stop(self,retiring)
		end
		local lane=begin(self,q.key,q.pos,q.radius,q.amount,q.pitch,0,"ambience",q.blocked,q.id,q.offset,q.recording)
		if lane then lane.rank = q.rank end
	end
end

function Mix:reset()
	for _, lane in self.lanes do stop(self,lane) end
	table.clear(self.queue)
	table.clear(self.candidates)
	self.duck, self.duckUntil = 1,0
	self.still = 1
	self:muffle(0)
end

local function report(self, active)
	local ready, missing = 0, {}
	for key, p in self.bank do
		if p.IsReady then ready += 1 else table.insert(missing,key) end
	end
	local g = self.group
	g:SetAttribute("Ready",ready)
	g:SetAttribute("Playing",active)
	g:SetAttribute("Beds",self.count)
	g:SetAttribute("MaxVoices",self.high)
	g:SetAttribute("Dropped",self.rejected)
	g:SetAttribute("Late",self.late)
	g:SetAttribute("Stolen",self.steals)
	g:SetAttribute("Missing",table.concat(missing,", "))
	g:SetAttribute("Connected",self.master.Connected and self.earWire.Connected)
	if self.meter then
		g:SetAttribute("Rms",self.meter.RmsLevel)
		g:SetAttribute("MaxPeak",self.maxPeak)
	end
	if #missing > 0 and self.clock >= 20 and not self.warned then
		self.warned = true
		warn("BLACKOUT audio unavailable after 20 s",table.concat(missing,", "))
	end
end

function Mix:step(dt: number)
	building(self)
	self.clock += dt
	listener(self)
	local duck = if self.clock < self.duckUntil then DUCK_GAIN else 1
	self.duck += (duck-self.duck) * (1-math.exp(-dt * (if duck < self.duck then 72 else 6)))
	local recovery = 1-math.exp(-dt*4.6)
	local brake = 1-math.exp(-dt*26)
	local space = self.space
	if math.abs(space.WetLevel-self.wet) > 0.05 then space.WetLevel += (self.wet-space.WetLevel)*recovery end
	if math.abs(space.DecayTime-self.decay) > 0.01 then space.DecayTime += (self.decay-space.DecayTime)*recovery end
	local active = 0
	for _, lane in self.lanes do
		local player = lane.player
		if not player then continue end
		if lane.sender and self:muted(lane.sender) then
			stop(self,lane)
			continue
		end
		if lane.pending then
			if self.clock-lane.born > 0.085 then
				self.late += 1
				stop(self,lane)
				continue
			end
			if not player.IsReady then continue end
			lane.pending = false
			player:Play()
		end
		local envelope = 1
		if lane.bed then
			-- Reclaim a stopped stream after a device reset or asset eviction.
			-- The next scene pass re-admits it only if it is ready and relevant.
			if self.clock-lane.born>0.35 and not player.IsPlaying then
				stop(self,lane)
				continue
			end
			local target = if lane.seen == self.serial then lane.target else 0
			local response = if target==0 and (lane.rank==3 or lane.recording) then brake else recovery
			lane.level += (target-lane.level)*response
			if target == 0 and lane.level < 0.001 then stop(self,lane) continue end
		else
			local left = lane.ends-self.clock
			if left <= 0 or (self.clock-lane.born > 0.10 and not player.IsPlaying) then
				stop(self,lane)
				continue
			end
			envelope = math.min(1, left/0.072)
		end
		local volume = level(self,lane)*envelope
		if (volume==0 and player.Volume~=0) or math.abs(player.Volume-volume) > 0.0003 then
			player.Volume = volume
		end
		if player.IsPlaying and player.IsReady then active += 1 end
	end
	self.high = math.max(self.high,active)
	if self.meter then self.maxPeak = math.max(self.maxPeak,self.meter.PeakLevel) end
	if self.clock >= self.nextRead then
		self.nextRead = self.clock + 1
		report(self,active)
	end
end

function Mix:destroy()
	self:reset()
	if self.listener then self.listener:Destroy() end
	self.group:Destroy()
	self.speakers:Destroy()
end

return Mix
