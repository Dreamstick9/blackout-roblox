-- A local tap on the platform's existing voice route. Never change its mute.
local Microphone={}
Microphone.__index=Microphone
local notice="It hears mic volume. We record nothing."

function Microphone.new(ctx)
	return setmetatable({ctx=ctx,nextSend=0},Microphone)
end

function Microphone:destroy()
	if self.wire then self.wire:Destroy() end
	if self.meter then self.meter:Destroy() end
	self.input,self.meter,self.wire,self.level=nil,nil,nil,nil
end

local function attach(self,input)
	self.input=input
	self.meter=Instance.new("AudioAnalyzer")
	self.meter.SpectrumEnabled=false
	self.meter.Parent=self.ctx.gui
	self.wire=Instance.new("Wire")
	self.wire.SourceInstance=input
	self.wire.TargetInstance=self.meter
	self.wire.Parent=self.meter
	self.level={age=0,low=math.huge,high=0,soft=0,talk=0,loud=0}
end

local function classify(level,rms,dt)
	-- Learn a steady room at startup. Follow quieter gaps immediately,
	-- but raise the floor slowly so speech doesn't mask the next syllable.
	level.age+=dt
	level.low=math.min(level.low,rms)
	level.high=math.max(level.high,rms)
	if not level.floor then
		if level.age<.35 then return "silent" end
		-- Push-to-talk may open in the middle of a word.
		level.floor=if level.high>level.low*1.5 then 0 else level.low
	elseif rms<level.floor then
		level.floor=rms
	end
	if level.age>=1 then
		if level.high<=level.low*1.3 then
			level.floor+=(level.low-level.floor)*.5
		end
		level.age,level.low,level.high=0,math.huge,0
	end
	local volume=rms-level.floor*1.4
	-- Separate clocks: a cough in the middle of speech cannot borrow
	-- the time already spent talking. Allow a brief dip between syllables.
	local function held(seconds,threshold)
		if volume>=threshold then return math.min(.35,seconds+dt) end
		return math.max(0,seconds-2*dt)
	end
	level.soft=held(level.soft,.006)
	level.talk=held(level.talk,.025)
	level.loud=held(level.loud,.15)
	if level.loud>=.25 then return "shouting" end
	if level.talk>=.25 then return "talking" end
	if level.soft>=.25 then return "whisper" end
	return "silent"
end

function Microphone:step(dt)
	local ctx=self.ctx
	local s=ctx.state
	if not s or not ctx.me then return end
	local now=os.clock()
	if not self.told and not ctx.intro and not ctx.stale and not s.paused then
		if ctx.modal=="Lobby" or ctx.modal=="Recovery" then
			ctx.hud.reply,ctx.hud.replyUntil=notice,now+6
			self.told=true
		elseif s.phase=="Active" and not ctx.modal and not ctx.me.rejoining then
			ctx.hud:note(notice,6)
			self.told=true
		end
	end
	if not self.told or not ctx.settings.mic or ctx.stale or s.phase~="Active" or s.paused
		or ctx.me.rejoining or (ctx.me.life~="Up" and ctx.me.life~="Down") or dt>.2 then
		if self.input then self:destroy() end
		return
	end
	local input=ctx.player:FindFirstChildOfClass("AudioDeviceInput")
	if self.input and self.input~=input then self:destroy() end
	if not input or input.Player~=ctx.player or not input.IsReady or not input.Active or input.Muted then
		if self.input then self:destroy() end
		return
	end
	if not self.input then attach(self,input) return end
	local rms=self.meter.RmsLevel
	if not (rms>=0 and rms<math.huge) then self:destroy() return end
	local word=classify(self.level,rms,math.min(dt,.1))
	if now<self.nextSend then return end
	local remote=ctx.shared:FindFirstChild("MicLevel")
	if remote then
		self.nextSend=now+.25
		remote:FireServer(word)
	end
end
return Microphone
