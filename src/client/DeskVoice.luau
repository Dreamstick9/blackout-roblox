--!nonstrict
-- The microphone on the desk in Security. Whoever stands at it is heard over the works radio by
-- everybody who is too far away to hear them by themselves, thin and dry.
--
-- Only for those who have voice, and only if the engine gives an AudioDeviceInput for them. There
-- is none in Studio, so nobody has ever tried this. Whatever goes wrong in here is only silence.
-- He hears none of it.
--
--   DeskVoice.new(ctx)   :step(dt)   :destroy()
local Players=game:GetService("Players")
local Eyes=require(game:GetService("ReplicatedStorage").Blackout.CameraEyes)
local Desk={}
Desk.__index=Desk
local flat=Vector3.new(1,0,1)
-- At the desk, and too far off for a voice in a corridor. A step more to lose it than to get it.
Desk.Near,Desk.Far,Desk.Slack=9,60,3
local LOUD,FADE=.85,.35

local function node(kind,name,parent)
	local n=Instance.new(kind)
	n.Name,n.Parent=name,parent
	return n
end
local function wire(from,to,parent)
	local w=node("Wire","Feed",parent)
	w.SourceInstance,w.TargetInstance=from,to
	return w
end

function Desk.new(ctx)
	return setmetatable({ctx=ctx,level=0,due=0,clock=0},Desk)
end

local function close(self)
	if self.group then self.group:Destroy() end
	self.group,self.fader,self.input,self.level=nil,nil,nil,0
end
function Desk:destroy()
	self.closed=true
	pcall(close,self)
end

local function open(self,input)
	local group=node("Folder","BlackoutDesk",game:GetService("SoundService"))
	self.group=group
	local take=node("AudioFader","Take",group)
	take.Volume=0
	local thin=node("AudioFilter","Thin",group)
	thin.FilterType,thin.Frequency,thin.Q=Enum.AudioFilterType.Highpass12dB,420,.7
	local band=node("AudioFilter","Band",group)
	band.FilterType,band.Frequency,band.Q=Enum.AudioFilterType.Lowpass12dB,2900,.8
	local out=node("AudioDeviceOutput","Handset",group)
	out.Player=self.ctx.player
	wire(input,take,group)
	wire(take,thin,group)
	wire(thin,band,group)
	wire(band,out,group)
	self.fader,self.input=take,input
end

local function body(ctx,p)
	local player=if ctx.me and p.slot==ctx.me.slot then ctx.player else Players:GetPlayerByUserId(p.userId)
	local character=player and player.Character
	return character and character:FindFirstChild("HumanoidRootPart"),player
end
-- Who is at it, if that is not me, and I am far enough away to want it.
local function speaker(self)
	local ctx=self.ctx
	local s,me=ctx.state,ctx.me
	if not s or not me or s.phase~="Active" or s.paused or ctx.stale or me.life~="Up" or me.rejoining or ctx.climb and ctx.climb.on then return nil end
	local eyes=s.night and s.night.eyes
	if not eyes or not eyes.on or ctx.settings.speech==false then return nil end
	local mine=body(ctx,me)
	if not mine then return nil end
	for slot,p in s.crew do
		if type(p)~="table" or not p.slot or p.slot==me.slot or not p.connected or p.rejoining or p.life~="Up" or p.hide then continue end
		local muted=ctx.settings.muted and ctx.settings.muted[slot]
		if muted and (muted==true or muted==p.userId) then continue end
		local root,player=body(ctx,p)
		if not root then continue end
		local at=root.CFrame.Position
		local input=player:FindFirstChildOfClass("AudioDeviceInput")
		local slack=if input and input==self.input then Desk.Slack else 0
		if ((at-Eyes.Stand)*flat).Magnitude>Desk.Near+slack or math.abs(at.Y-Eyes.Stand.Y)>5 then continue end
		if (at-mine.CFrame.Position).Magnitude<Desk.Far-slack then continue end
		if input and input.Active~=false and not input.Muted then return input end
	end
	return nil
end

local function step(self,dt)
	self.clock+=dt
	if self.clock>=self.due then
		self.due=self.clock+.25
		self.want=speaker(self)
	end
	local want=self.want
	if self.input and (want~=self.input or not self.input.Parent) then
		self.level=math.max(0,self.level-dt/FADE)
		if self.level<=0 or not self.input.Parent then close(self) return end
	elseif want and not self.input then open(self,want)
	elseif self.input then self.level=math.min(1,self.level+dt/FADE) end
	if self.fader then self.fader.Volume=self.level*LOUD*(self.ctx.settings.radio or 1) end
end
function Desk:step(dt)
	if self.closed then return end
	local fine,why=pcall(step,self,dt)
	if fine then return end
	-- It is not there, on this machine. Once is enough to know that.
	self.fault=tostring(why)
	self:destroy()
end
return Desk
