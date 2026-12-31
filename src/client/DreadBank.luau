--!nonstrict
-- Recordings for Dread and Voice, and the rack that plays them. All are
-- Pro Sound Effects or APM masters hosted by Roblox. Each was loaded in
-- Studio on 2026-12-27 and its trims read off the waveform, except the few
-- under Unproven, which nobody has loaded yet.
-- Gain brings the loudest 50 ms of a trim to the same level, so an amount
-- of 1 means the same thing for a tooth click and for a scream.
export type Clip = {asset: string, gain: number, start: number, stop: number?}
local function clip(id: number, gain: number, start: number, stop: number?): Clip
	return {asset = "rbxassetid://"..id, gain = gain, start = start, stop = stop}
end

local clips: {[string]: Clip} = {
	-- One breath, both ways. Thin air going in. Wet and low coming out.
	Draw = clip(9113971010, 9.5, 2.95, 3.98),
	Spill = clip(9113971010, 3.27, 4.74, 5.86),
	-- An orange cuff with a loose pin in it. Nothing else down here is this bright.
	Band = clip(9118203389, 0.468, 0.035, 0.11),
	BandTail = clip(9118203389, 0.603, 0.12, 0.25),
	-- The creature. Asthmatic breath, a lion's throat and pig screams, all slowed.
	Wheeze1 = clip(9120659004, 7.08, 0.2, 0.69),
	Wheeze2 = clip(9120659004, 6.23, 0.8, 1.42),
	Wheeze3 = clip(9120659004, 5.9, 1.48, 2.16),
	Rattle = clip(9113972334, 1.65, 0.1, 1.2),
	Purr = clip(9113971531, 1.2, 0, 1.55),
	Growl = clip(9113973128, 0.562, 0.06, 1.05),
	Sniff = clip(9119306655, 0.565, 0.15, 1.18),
	SniffLong = clip(9119306764, 2.58, 0.2, 1.3),
	Tick1 = clip(9120190741, 4.76, 0.965, 1.05),
	Tick2 = clip(9120190741, 9.5, 1.33, 1.41),
	Tick3 = clip(9120190741, 4.97, 1.69, 1.77),
	Crackle = clip(9120190741, 5.37, 3.97, 4.27),
	Croak = clip(9114688489, 2.01, 0.32, 0.5),
	Bones = clip(9119559515, 1.77, 0.36, 1.1),
	BonesWet = clip(9119558965, 3.15, 0.03, 0.8),
	Creak = clip(9125407249, 1.67, 0.05, 0.96),
	Whine = clip(9126148222, 0.769, 0.78, 1.95),
	ScreamPig = clip(9117361668, 0.682, 1.78, 3.05),
	ScreamFall = clip(9113985971, 1.61, 0, 1.42),
	ScreamMan = clip(9116454942, 1.13, 0.58, 1.16),
	ScreamTear = clip(9125474505, 1.07, 0.02, 0.72),
	Shriek = clip(9113985848, 1.09, 0, 0.95),
	Moan = clip(9113626639, 0.991, 0.22, 2.32),
	MoanGate = clip(9113985596, 1.36, 0.04, 3.02),
	MoanLow = clip(9113628670, 1.76, 0.2, 1.6),
	Nails = clip(9125682505, 2.02, 0, 1.03),
	Squeak1 = clip(9114601017, 0.442, 2.94, 3.15),
	Squeak2 = clip(9114601017, 1.08, 1.64, 1.87),
	Squeak3 = clip(9114601017, 0.68, 4.18, 4.42),
	Grit = clip(9116811354, 1.13, 0.3, 0.9),
	Pant = clip(9114855210, 4.71, 1.95, 9.74),
	Slap = clip(9114773016, 0.856, 0.005, 0.24),
	SlapWet = clip(9113519070, 0.339, 0, 0.18),
	Drag1 = clip(9118765994, 2.77, 0.5, 2.06),
	Drag2 = clip(9118766000, 3.59, 0.38, 2.12),
	-- The player's own body.
	Lub = clip(9043365727, 0.239, 0.05, 0.28),
	Dub = clip(9043365727, 0.427, 0.32, 0.61),
	Rush = clip(9125400975, 3.73, 0),
	In1 = clip(9125572989, 6.79, 1.03, 1.31),
	In2 = clip(9125572110, 2.92, 2.1, 2.53),
	In3 = clip(9125572523, 4.95, 1.56, 1.87),
	Out1 = clip(9125572989, 6.12, 1.48, 1.9),
	Out2 = clip(9125573009, 5.18, 3.6, 4.02),
	Out3 = clip(9125572701, 6.63, 3.19, 3.52),
	Let = clip(9113586280, 9.5, 0.02, 0.68),
	Gasp = clip(9125572110, 1.14, 0.35, 3.42),
	GaspSharp = clip(9125572450, 0.833, 0.05, 0.62),
	Struck = clip(9125572964, 1.07, 0, 0.24),
	Pained = clip(9114029889, 0.623, 0, 0.6),
	-- The building.
	Groan1 = clip(9120329480, 0.689, 1.15, 2.45),
	Groan2 = clip(9120329480, 0.93, 3.75, 5.25),
	Groan3 = clip(9120329648, 1.27, 6.4, 7.95),
	Groan4 = clip(9114882891, 0.78, 0.32, 2.5),
	Groan5 = clip(9126148927, 0.843, 3.7, 6.45),
	Boom1 = clip(9119388404, 2.15, 0.2, 2.25),
	Boom2 = clip(9119387133, 5.68, 0.1, 2.6),
	Boom3 = clip(9119388187, 9.5, 1.62, 4.3),
	Bump1 = clip(9113136419, 2.03, 2.8, 5.1),
	Bump2 = clip(9113135687, 1.88, 3.2, 8),
	Far = clip(9116549258, 9.5, 0.35, 2.5),
	DoorFar1 = clip(9117910079, 2.19, 8.7, 12.2),
	DoorFar2 = clip(9117911726, 4.78, 0.02, 2.4),
	DuctPull = clip(9114199890, 0.65, 0, 1.42),
	DuctPop = clip(9114200029, 0.611, 2.02, 3.05),
	DuctCrawl = clip(9125783068, 3.67, 2.5, 9.6),
	Drip1 = clip(9126179016, 3.55, 0.185, 0.74),
	Drip2 = clip(9126179400, 3.15, 0, 0.5),
	Choir = clip(9113802577, 9.5, 1.42, 9.7),
	-- Hands, doors, light and power.
	Ratchet = clip(9120875623, 1.4, 0.14, 1.02),
	Dynamo = clip(9126137119, 2.35, 0.1, 6.45),
	Blow1 = clip(9113567601, 0.801, 0, 0.18),
	Blow2 = clip(9113570667, 0.872, 0, 0.2),
	Blow3 = clip(9113534543, 0.624, 0, 0.24),
	Crack = clip(9114592252, 0.911, 0.585, 1.3),
	Hinge = clip(9116626973, 1.96, 0.3, 1.95),
	Shut = clip(9126003609, 3.01, 0.02, 0.95),
	Clang = clip(9126003290, 1.04, 0.07, 0.85),
	Slam = clip(9126003568, 0.207, 0.44, 1.75),
	Flesh1 = clip(9113734494, 1.41, 2.5, 3),
	Flesh2 = clip(9113734494, 1.67, 1.46, 2.32),
	Fall = clip(9113477069, 0.673, 0, 1),
	PowerOut = clip(1843027392, 0.263, 0, 2.7),
	MotorDown = clip(9116983706, 0.681, 0, 1.04),
	-- Plate, pawls and the plant.
	Plate1 = clip(9116642648, 0.504, 0.08, 1.1),
	Plate2 = clip(9116643024, 0.493, 0.08, 1.5),
	Pawl = clip(9114796409, 4.38, 1.76, 1.84),
	Tock = clip(9114796409, 4.75, 2.28, 2.36),
	Zip = clip(9117611663, 0.509, 0.1, 0.97),
	Wreck = clip(9120329825, 1.08, 3.8, 5.2),
	-- One player to a loop, so the same recording has a name for each place
	-- it may be running at once.
	PumpLow = clip(9125400975, 3.73, 0),
	PumpRun = clip(9114776167, 2.1, 0),
	WheelLow = clip(9125400975, 3.73, 0),
	WheelRun = clip(9114776167, 2.1, 0),
	WheelTop = clip(9126137119, 2.35, 0.1, 6.45),
	-- The Climb. All of these are recordings that are already in here or in the room
	-- bank, under a name for each place they have to run at once. What came from the
	-- room bank was levelled for a different bus: the two that both banks have are
	-- seven times apart, and so are these.
	LeafL = clip(9116893799, 2.07, 0.24, 1.66),
	LeafR = clip(9116893799, 2.07, 0.24, 1.66),
	SlipL = clip(9116893799, 2.07, 0.24, 1.66),
	SlipR = clip(9116893799, 2.07, 0.24, 1.66),
	Motor1 = clip(9125400975, 3.73, 0),
	Motor2 = clip(9114776167, 2.1, 0),
	Motor3 = clip(9126137119, 2.35, 0.1, 6.45),
	Buzz = clip(9119997818, 0.85, 0),
	Gale = clip(9125400975, 3.73, 0),
	Shaft = clip(9112775375, 1.9, 0),
	Gust = clip(9112775375, 1.9, 0),
	GateRun = clip(9112791315, 1.53, 0),
	Seep = clip(9120505101, 9.5, 0),
	Splash = clip(9125702961, 8.6, 0.002, 0.535),
	Swing = clip(9119227893, 9.5, 0.006, 0.435),
	-- Score. A low body, a tearing top and two drones without a pulse.
	Body = clip(9125484511, 0.292, 0, 3.6),
	Sub = clip(9043341776, 0.19, 0.03, 4.6),
	Tear = clip(9125685522, 0.323, 0.08, 1),
	Ronk = clip(9116799814, 1.56, 4.4, 6.4),
	Hollow = clip(9112795583, 1.89, 0),
	Eerie = clip(9114226954, 9.5, 0),
	-- Radio.
	Key = clip(9118013917, 0.402, 1.32, 1.45),
	Open = clip(9118016765, 1.51, 1.06, 1.23),
	Close = clip(9118016765, 0.404, 2.83, 2.97),
	Static = clip(9118027586, 1.13, 0.18, 0.5),
	Carrier = clip(9112839827, 2.76, 0),
	Hiss = clip(9112839827, 2.76, 0),
	Crackly = clip(9120454442, 9.5, 6.5, 9.8),
	Lift = clip(9114533164, 9.5, 2.2, 19.4),
	-- Unproven. Chosen by title and length, levels guessed. Whatever asks for
	-- one of these also asks for something above, so a refusal is not silence.
	Pump = clip(9112838396, 1.8, 0),
	Bell = clip(9113583822, 0.7, 0.05, 1.1),
	Phone = clip(9114566003, 0.7, 0, 1.7),
	Links = clip(9113757661, 0.8, 0),
	Hoist = clip(9113766302, 0.8, 0),
	Mesh = clip(9125434836, 0.6, 0, 1.9),
	Pan = clip(9120511712, 0.9, 0),
}
local unproven = {"Pump", "Bell", "Phone", "Links", "Hoist", "Mesh", "Pan"}

-- One rack owns its players. A voice is wired to a bus for as long as it
-- sounds, so a creature, a door and a skull can share the same recording.
-- A bus is {input=Instance, gain=number}. Gain is read every step.
local Rack = {}
Rack.__index = Rack
local LATE = .16
-- The first words of the ride come down before any of this does. See AudioLine.
local Line
pcall(function() Line = require(script.Parent:WaitForChild("AudioLine",5)) end)
local TAIL = .05
-- And for something that is let go before it is over.
local LET = .22
-- As many of one new thing as there may be on top of each other.
local SAME = 3

-- soon is for a rack that is wanted as early as those words are.
function Rack.new(parent, keys: {[string]: number}, soon: boolean?)
	local folder = Instance.new("Folder")
	folder.Name = "Clips"
	folder.Parent = parent
	local self = setmetatable({folder = folder, rows = {}, pools = {}, live = {}, later = {}, beds = {}, soon = soon, clock = 0, started = 0, missed = 0,
		stolen = 0}, Rack)
	for key, copies in keys do
		for _ = 1, copies do self:add(key) end
	end
	return self
end

local function player(self, name, asset)
	local p = Instance.new("AudioPlayer")
	p.Name = name
	p.Volume = 0
	p.AutoLoad = true
	if Line and not self.soon then Line.load(p, asset) else p.Asset = asset end
	p.Parent = self.folder
	local w = Instance.new("Wire")
	w.Name = "Feed"
	w.SourceInstance = p
	w.Parent = p
	return {player = p, wire = w, active = false, volume = 0}
end

function Rack:add(key)
	local clip = clips[key]
	local voice = player(self, key, clip.asset)
	voice.key, voice.clip = key, clip
	local row = self.rows[key]
	if row then table.insert(row, voice) else self.rows[key] = {voice} end
	return voice
end

-- The long files that the new recordings are in. Each of these players has one of the
-- files and plays whatever is wanted out of it, so a few of them do for all of it. count
-- is how many, by the name of something that is in the file. After this a name out of
-- SoundReel is as good as one out of the bank.
function Rack:reel(reel, count)
	self.from = reel
	for name, copies in count do
		local all = reel.names[name]
		if not all then continue end
		for _,clip in all do self:pool(clip.asset,copies) end
	end
end

function Rack:pool(asset,copies)
	local pool=self.pools[asset]
	if not pool then pool={} self.pools[asset]=pool end
	for _=#pool+1,copies do table.insert(pool,player(self,"Reel",asset)) end
end

function Rack:ready(clip)
	local pool = self.pools[clip.asset]
	return pool ~= nil and self.from.sound(pool[1].player, clip.asset)
end
function Rack:has(name)
	local all = self.from and self.from.names[name]
	if not all then return false end
	for _, clip in all do if self:ready(clip) then return true end end
	return false
end
local function take(self, name)
	return self.from and self.from.pick(name, function(clip) return self:ready(clip) end)
end

-- As much of the end of a thing as there are seconds for, because what is getting worse is
-- at its worst there. One that is too short for that is slowed down to it. Gives how far
-- in it begins, and the pitch it begins with.
local function ending(long, pitch, glide, seconds)
	local g = glide or 1
	local bend = if math.abs(g-1) < .001 then 1 else math.log(g)/(g-1)
	if long/pitch*bend <= seconds then return 0, long*bend/seconds end
	if bend == 1 then return long-seconds*pitch, pitch end
	return (g*math.exp(-seconds*pitch*(g-1)/long)-1)/(g-1)*long, pitch
end
Rack.ending = ending

local function route(voice, bus)
	if voice.bus == bus then return end
	voice.bus = bus
	voice.wire.TargetInstance = bus.input
end

local function start(voice, clip)
	local p = voice.player
	local stop = clip.stop or p.TimeLength
	voice.start, voice.length = clip.start, math.max(.01, stop-clip.start)
	voice.at = if voice.loop then 0 else voice.offset or 0
	p.Looping = voice.loop
	p.PlaybackSpeed = voice.pitch
	local region = NumberRange.new(clip.start, stop)
	local from = clip.start+(voice.offset or 0)
	p.PlaybackRegion = region
	if voice.pooled then
		p.Name = clip.key
		-- It has been round something else since.
		p.LoopRegion = region
		-- Five minutes into a file a range is a sample out, and before the beginning of it is
		-- not in it.
		from = math.max(from, region.Min)
	end
	voice.begun = nil
	p.TimePosition = from
	p.Volume = 0
	voice.volume = 0
	p:Play()
end

local function retire(self, i, voice)
	voice.player:Stop()
	voice.player.Volume, voice.volume = 0, 0
	voice.active, voice.waiting, voice.phone = false, nil, nil
	local last = #self.live
	self.live[i] = self.live[last]
	self.live[last] = nil
end

-- delay and attack are seconds. glide is the pitch it ends on, as a factor
-- of the pitch it began on. offset is how far into the trim it begins, for a
-- sound that is already late. Returns nil when nothing could sound.
-- For the new recordings there are two more. within is seconds to play the end of it in,
-- and long is how many seconds of it are enough, from anywhere in it if offset is "any".
local fresh
function Rack:play(key, bus, amount, pitch, delay, attack, glide, offset, within, long)
	local row = self.rows[key]
	if not row then return if amount > 0 then fresh(self, key, bus, amount, pitch or 1, delay or 0, attack, glide, offset, within, long) else nil end
	if amount <= 0 then return nil end
	local voice
	for _, v in row do
		if not v.active then voice = v break end
		if not voice or v.born < voice.born then voice = v end
	end
	if voice.active then
		if voice.loop then return nil end
		for i, v in self.live do if v == voice then retire(self, i, v) break end end
	end
	route(voice, bus)
	voice.active, voice.loop, voice.offset = true, false, offset
	-- A fallback clip must respect the same maximum as a reel take.
	voice.long = long
	voice.amount, voice.pitch, voice.glide = amount, pitch or 1, glide
	voice.attack, voice.cut, voice.fade = attack or 0, nil, nil
	voice.born, voice.due, voice.waiting = self.clock, self.clock+(delay or 0), true
	table.insert(self.live, voice)
	return voice
end

-- A new one gets a player when it is time for it and not before: nine things to come are
-- not to be nine players.
local function seat(self, it)
	local voice, same, count
	for _, v in self.pools[it.clip.asset] do
		if not v.active then voice = voice or v continue end
		if v.key == it.key and not v.loop then
			count = (count or 0)+1
			if not same or v.born < same.born then same = v end
		end
	end
	if count and count >= SAME then voice = same
	elseif not voice then
		for _, v in self.pools[it.clip.asset] do if not v.loop and (not voice or v.born < voice.born) then voice = v end end
		if not voice then return nil end
		self.stolen += 1
	end
	if voice.active then for i, v in self.live do if v == voice then retire(self, i, v) break end end end
	route(voice, it.bus)
	voice.active, voice.loop, voice.pooled = true, false, true
	voice.key, voice.clip, voice.offset, voice.long = it.key, it.clip, it.offset, it.long
	voice.amount, voice.pitch, voice.glide, voice.attack = it.amount, it.pitch, it.glide, it.attack
	voice.cut, voice.fade, voice.born, voice.due, voice.waiting = nil, nil, self.clock, self.clock, true
	table.insert(self.live, voice)
	return voice
end
function fresh(self, key, bus, amount, pitch, delay, attack, glide, offset, within, long)
	local clip = take(self, key)
	if not clip then return nil end
	if within then offset, pitch = ending(clip.stop-clip.start, pitch, glide, within)
	elseif offset == "any" then offset = self.from.into(clip, (long or 1)*pitch) end
	local it = {key = key, clip = clip, bus = bus, amount = amount, pitch = pitch, glide = glide, attack = attack or 0, offset = offset, long = long,
		due = self.clock+delay}
	if delay <= 0 then return seat(self, it) end
	table.insert(self.later, it)
	return it
end

-- A bed is asked for every step with the level it should have. It starts
-- itself, eases, and stops itself. rate is per second. name is one of the new loops, if
-- it is not what the bed is called, and those begin anywhere.
function Rack:bed(key, bus, level, pitch, rate, offset, name, period)
	local voice = self.beds[key]
	if not voice then
		if level <= .002 then return end
		local row, clip = self.rows[key], nil
		voice = row and row[1]
		if not row then
			clip = take(self, name or key)
			for _, v in clip and self.pools[clip.asset] or {} do if not v.active then voice = v break end end
		end
		if not voice or voice.active or not voice.player.IsReady then return end
		if clip then
			if period and period < clip.stop-clip.start then
				clip = table.clone(clip)
				clip.stop = clip.start + period
			end
			voice.key, voice.clip, voice.pooled = key, clip, true
			offset = offset or self.from.into(clip, .5)
		end
		route(voice, bus)
		voice.active, voice.loop, voice.waiting = true, true, nil
		voice.offset, voice.pitch, voice.level = offset, pitch or 1, 0
		voice.born = self.clock
		start(voice, voice.clip)
		self.beds[key] = voice
		table.insert(self.live, voice)
	end
	voice.want, voice.rate, voice.heard = level, rate or 3, self.clock
	if pitch and math.abs(voice.pitch-pitch) > .002 then
		voice.pitch = pitch
		voice.player.PlaybackSpeed = pitch
	end
end

function Rack:cut(key, fade)
	for _, v in self.live do
		if v.key == key and not v.loop and not v.cut then v.cut, v.fade = self.clock, fade or .06 end
	end
	for i = #self.later, 1, -1 do if self.later[i].key == key then table.remove(self.later, i) end end
end

-- Everything on one bus, for a throat that shuts.
function Rack:hush(bus, fade)
	for _, v in self.live do
		if v.bus == bus and not v.loop and not v.cut then
			if v.waiting then v.amount = 0 end
			v.cut, v.fade = self.clock, fade or .06
		end
	end
	for i = #self.later, 1, -1 do if self.later[i].bus == bus then table.remove(self.later, i) end end
end

-- Every bed at once, whatever it was doing.
function Rack:drain(rate)
	for _, v in self.live do
		if v.loop then v.want, v.rate = 0, rate end
	end
end

function Rack:step(dt)
	self.clock += dt
	local clock, live, later = self.clock, self.live, self.later
	for i = #later, 1, -1 do
		local it = later[i]
		if clock >= it.due then
			table.remove(later, i)
			seat(self, it)
		end
	end
	for i = #live, 1, -1 do
		local v = live[i]
		local p = v.player
		if v.waiting then
			if clock < v.due and not v.cut then continue end
			if v.cut or v.amount <= 0 then retire(self, i, v) continue end
			-- A late listener may join a long breath after the shortest
			-- recording has ended, even at its slowest allowed pitch.
			if v.offset and v.clip.stop and v.clip.start+v.offset >= v.clip.stop then
				retire(self, i, v)
				continue
			end
			if not p.IsReady then
				if clock-v.due > LATE then self.missed += 1 retire(self, i, v) end
				continue
			end
			v.waiting = nil
			self.started += 1
			start(v, v.clip)
			if v.offset then v.at -= dt*v.pitch end
		end
		local level
		if v.loop then
			-- Nobody asked for it this step. Let it go.
			if clock-v.heard > .3 then v.want, v.rate = 0, math.max(v.rate,1.2) end
			v.level += (v.want-v.level)*(1-math.exp(-dt*v.rate))
			level = v.level
			if v.want <= .002 and level < .002 then
				self.beds[v.key] = nil
				retire(self, i, v)
				continue
			end
			if not p.IsPlaying and clock-v.born > .5 then
				self.beds[v.key] = nil
				retire(self, i, v)
				continue
			end
		else
			local speed = v.pitch
			if v.glide then
				speed *= 1+(v.glide-1)*math.min(1, v.at/v.length)
				p.PlaybackSpeed = speed
			end
			v.at += dt*speed
			local left = (v.length-v.at)/speed
			local shape = math.min(1, math.max(0, left)/TAIL)
			if v.long then
				v.begun = v.begun or clock
				local more = v.long-(clock-v.begun)
				left, shape = math.min(left, more), math.min(shape, math.max(0, more)/LET)
			end
			if v.attack > 0 then shape *= math.min(1, (v.at/speed)/v.attack) end
			if v.cut then shape *= 1-math.min(1, (clock-v.cut)/v.fade) end
			if left <= 0 or v.cut and clock-v.cut >= v.fade then retire(self, i, v) continue end
			level = v.amount*shape
		end
		if v.pooled and v.clip.key:sub(1,2)=="b_" and v.key~="b_palm_locker" then level *= self.buildingGain or 1 end
		local volume = math.clamp(level*v.clip.gain*v.bus.gain, 0, 10)
		if math.abs(volume-v.volume) > .0004 or volume == 0 and v.volume ~= 0 then
			v.volume = volume
			p.Volume = volume
		end
	end
end

function Rack:silence()
	for i = #self.live, 1, -1 do retire(self, i, self.live[i]) end
	table.clear(self.beds)
	table.clear(self.later)
end

function Rack:destroy()
	self:silence()
	self.folder:Destroy()
	table.clear(self.rows)
	table.clear(self.pools)
end

return table.freeze({clips = table.freeze(clips), Rack = Rack, unproven = table.freeze(unproven)})
