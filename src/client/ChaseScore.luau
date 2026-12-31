-- The unpublished build has no Roblox asset ID for the studio master.
-- Perform its pulse, string attacks and high swells on the room recordings,
-- filtered and pitched separately. No ambient loop needs to be interrupted.
local Bank=require(script.Parent.AudioBank)
local curve=require(script.Parent.Pursuit)
local Kill=require(script.Parent.HuskKill)
-- Not before the first words of the ride. See AudioLine.
local Line
pcall(function() Line=require(script.Parent:WaitForChild("AudioLine",5)) end)
local Score={}
Score.__index=Score
-- Split the original chord between bowed, pulsing and noisy voices.
-- 512 frames of the electrical buzz form a pitched exciter. Only read
-- the sharp attack of the coil. Long mechanical loops drift out of tune.
local period=512/48000
local parts={
	-- Clip, first frequency or playback rate, filter, Q, level, curve.
	{"Coil",46,46,5,3.02,1},
	{"Coil",110,107,6,2.91,2},
	{"Coil",146.8,143,7,3.26,3},
	{"Coil",220,214,7,3.39,4},
	{"Coil",367,357,6.5,2.67,5},
	{"Coil",875,836,6,.96,6},
	{"Skid",1.35,1580,2.7,.21,7},
	{"Hiss",1.58,5450,1.2,.23,8},
	{"Coil",330,321,7,1.61,4},
	{"Coil",615,597,7,1.16,5},
	{"Coil",586,571,7,.88,4},
}
-- Two resonant hits and a short, dry tick sit on the score bus. Each line
-- is one bar at 160 bpm, written in eighths. The opening low double beat
-- repeats under the three uneven high accents from the studio recording.
-- What Dread is to play over the last of them in place of the bite: seconds from
-- contact, recording, amount, pitch, attack, glide. It listens. It does not open
-- its mouth. One sound, once, and then the floor, and then nothing at all.
Score.Last={
	{0,"Struck",1,1},{0,"SlapWet",1.3,.7},{.05,"Blow3",1,.46},{.22,"Bones",.42,.7},
	{.46,"Tick1",.7,.6},{.74,"Tick3",.8,.55},
	{.99,"SniffLong",.85,.6,.12},{Kill.BreakAt-.20,"Creak",.5,.62,.05,1.4},
	{Kill.BreakAt,"BonesWet",1.9,.74},{Kill.BreakAt+.01,"Crackle",1.5,.9},{Kill.BreakAt+.02,"Blow1",1.1,.7},
	{Kill.LandAt,"Fall",1.5,.7},{Kill.LandAt+.02,"Blow3",1.2,.4},
}
local rhythm={
	{"Impact",.72,208,1.35,.147,{1,.92,0,0,1,0,0,0}},
	{"Clunk",1.28,1160,1.7,.064,{.91,0,0,1,0,0,.97,0}},
	{"Relay",1.8,3960,1.2,.038,{.45,.65,.57,.98,.45,.66,.58,.95}},
}

local function node(kind,name,group)
	local n=Instance.new(kind)
	n.Name=name
	n.Parent=group
	return n
end
local function wire(root,a,b)
	local w=node("Wire","Feed",root)
	w.SourceInstance,w.TargetInstance=a,b
end
local function player(root,name,asset)
	local clip=node("AudioPlayer",name,root)
	clip.AutoLoad=true
	clip.Volume=0
	if Line then Line.load(clip,asset) else clip.Asset=asset end
	clip.Looping=true
	return clip
end
local envelopes={}
for i,line in curve do
	local values=table.create(#line/2)
	for k=1,#line,2 do values[(k+1)/2]=tonumber(line:sub(k,k+1),16)/255 end
	envelopes[i]=values
end

function Score.new(ctx,mix)
	local group=node("Folder","Pursuit",mix.group)
	local bus=node("AudioFader","Chase",group)
	bus.Volume=0
	wire(group,bus,mix.out)
	local self=setmetatable({ctx=ctx,mix=mix,bus=bus,group=group,stems={},clock=0,level=0},Score)
	-- A future approved upload can use the exact recorded mix.
	local id=ctx.world:GetAttribute("PursuitAudio")
	if type(id)=="string" and (id:match("^rbxassetid://%d+$") or id:match("^rbxtemp://")) then
		self.master=player(group,"Master",id)
		wire(group,self.master,bus)
	end
	for i,voice in parts do
		local sample,rate,frequency,q=table.unpack(voice)
		local s=player(group,"Voice"..i,Bank[sample].asset)
		if sample=="Coil" then
			s.PlaybackSpeed=rate*period
			s.LoopRegion=NumberRange.new(0,period)
		else s.PlaybackSpeed=rate end
		local tone=node("AudioFilter","Resonator",s)
		tone.FilterType=Enum.AudioFilterType.Bandpass
		tone.Frequency,tone.Q=frequency,q
		wire(s,s,tone)
		wire(s,tone,bus)
		self.stems[i]=s
	end
	self.drums={}
	for i,row in rhythm do
		local s=player(group,"Pulse"..i,Bank[row[1]].asset)
		s.Looping=false
		local tone=node("AudioFilter","Damp",s)
		tone.FilterType=Enum.AudioFilterType.Lowpass24dB
		tone.Frequency,tone.Q=row[3],row[4]
		wire(s,s,tone)
		wire(s,tone,bus)
		self.drums[i]=s
	end
	return self
end

local function beat(self,t)
	local pulse=math.floor(t/.1875)
	if self.lastBeat==pulse then return end
	self.lastBeat=pulse
	-- Skip crossed pulses after a stall instead of replaying the backlog.
	local index=pulse%8+1
	for i,s in self.drums do
		local row=rhythm[i]
		local strength=row[6][index]
		if strength==0 or not s.IsReady then continue end
		local clip=Bank[row[1]]
		s:Stop()
		s.PlaybackSpeed=row[2]*(if i==1 and index==2 then .89 elseif index==7 then 1.08 else 1)
		s.Volume=row[5]*strength
		s.PlaybackRegion=NumberRange.new(clip.start,clip.stop)
		s.TimePosition=clip.start
		s:Play()
	end
end

function Score:step(dt)
	local ctx,mix=self.ctx,self.mix
	local state,me=ctx.state,ctx.watching or ctx.me
	local now=ctx.now()
	local live=state and me and state.phase=="Active" and not state.paused and not ctx.stale
	local current=live and ctx.bites and ctx.bites[me.slot]
	local age=current and current.at
	local dread=ctx.dread
	if dread and dread.rack then
		-- Dread keeps the order of these in one table and makes its own when it
		-- finds none there.
		if current and current.last then dread.plan=Score.Last
		elseif dread.plan==Score.Last and not current then dread.plan=nil end
	end
	if age and current.last then
		local last=self.lastAge or -1
		if last<Kill.LandAt and age>=Kill.LandAt and age<Kill.LandAt+.24 then mix:shot("Cloth",nil,0,1.1,.6,5) end
	elseif age then
		local last=self.lastAge or -1
		if last<Kill.BiteAt and age>=Kill.BiteAt and age<Kill.BiteAt+.22 then
			mix:shot("Wet",nil,0,.69,.74,5)
			mix:shot("Clunk",nil,0,.61,.56,5)
			if not (dread and dread.voiced and dread:voiced()) then mix:shot("Growl",nil,0,.86,.88,5) end
		elseif last<Kill.FloorAt and age>=Kill.FloorAt and age<Kill.FloorAt+.24 then
			mix:shot("Impact",nil,0,1.17,.72,5)
			mix:shot("Cloth",nil,0,1.1,.66,5)
		end
	end
	self.lastAge=age
	local threat=live and state.hunter
	local locked=threat and threat.target==me.slot and (threat.mode=="Plant" or threat.mode=="Lock" or threat.mode=="Pounce")
	-- The lift has a score of its own, and one of them at a time is enough.
	local climb=live and state.night and state.night.climb
	local lift=type(climb)=="table" and climb.on~=false and climb.stage~=nil and climb.stage~=""
	local chasing=live and not lift and me.life=="Up" and (locked or (ctx.chaseUntil or 0)>now)
	local level=if chasing then (if locked then .37 else 1) else 0
	local amount=if not live then 25 elseif current then 13 elseif level>self.level then 15 elseif locked then 14 else 2.1
	self.level+=(level-self.level)*(1-math.exp(-amount*dt))
	local volume=math.clamp(ctx.settings.score or .8,0,1)
	if ctx.workGain then volume*=ctx.workGain end
	if (self.level<.005 and not chasing) or not live or volume<=0 then
		self.level=0
		if self.running then
			self.bus.Volume=0
			for _,s in self.stems do s:Stop() end
			for _,s in self.drums do s:Stop() end
			if self.master then self.master:Stop() end
			self.running=false
			self.group:SetAttribute("Playing",false)
		end
		return
	end
	local speech=ctx.voice and ctx.voice.duck or 0
	self.bus.Volume=self.level*volume*(if ctx.watching then .53 else 1)*(1-.55*math.clamp(speech,0,1))
	if not self.running then
		self.clock,self.lastBeat=0,nil
		self.running=true
		self.group:SetAttribute("Playing",true)
		self.recorded=self.master and self.master.IsReady
		if self.recorded then
			self.master.Volume=.77 self.master.TimePosition=0 self.master:Play()
		else
			for _,s in self.stems do s.TimePosition=0 s:Play() end
		end
	end
	if self.recorded then return end
	local t=self.clock
	if chasing then beat(self,t) end
	self.clock=(t+dt)%24
	local frame=t*32
	local index=math.floor(frame)
	local alpha=frame-index
	for i,s in self.stems do
		local row=envelopes[parts[i][6]]
		local a,b=row[index+1],row[(index+1)%#row+1]
		s.Volume=parts[i][5]*(a+(b-a)*alpha)
	end
	-- Slide down a semitone on alternate two-bar phrases. Keep the low
	-- pulse fixed while upper partials beat against one another.
	local drop=math.clamp((t%3)*14,0,1)
	local shift=if t%6<3 then (if t<.1 then 1 else .9439+.0561*drop) else 1-.0561*drop
	for i,voice in parts do
		if i==1 or voice[1]~="Coil" then continue end
		local bow=.005*math.sin(t*31+i)+.003*math.sin(t*6.21+i)
		local freq=voice[2]*shift
		if i==6 then
			local arc=math.min(t/3.2,1)
			freq=803+78*arc+21*math.sin(t*2.1)
			self.stems[i].Volume*=1+1.16*arc
		end
		self.stems[i].PlaybackSpeed=period*freq*(1+bow)
	end
end

return Score
