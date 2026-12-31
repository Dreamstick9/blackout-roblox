--!nonstrict
-- What a thing says while a hand is on it. This is the only meter there is. A quiet
-- hand is dull and low, and plainly there for whoever it belongs to, as their own steps
-- are. One in a hurry is as loud here as it is to anybody else in the building. One
-- player to an object, one fader to a player.
local package=script.Parent
local Bank=require(package:WaitForChild("DreadBank",10))
local Shop=require(package:WaitForChild("AudioBank",10))
-- Not before the first words of the ride. See AudioLine.
local Line
pcall(function() Line=require(package:WaitForChild("AudioLine",5)) end)
local Sound={}
Sound.__index=Sound
local V=Vector3.new
local exp,max,min,clamp,abs=math.exp,math.max,math.min,math.clamp,math.abs
local GROUP="Blackout.S01"
local OPEN,SHUT=17000,260
-- The least that is left of what is in my own hand, whoever is talking and whatever is
-- outside the door. Without it nobody could say if their hand is doing anything.
-- In the last lift it says from the roof where it is going to be next, and that is more
-- to them than their own crank.
local OWN,UNDER=.35,.18
-- Copies of one kind of object that may sound at once. One of each is made
-- at the start, so the first drawer of the night is already in memory.
local COPIES=3

-- Skid is a steel drum dragged over grit. Slowed to half it is a drawer that
-- wants oil, and at one and a half it is the thing nobody wanted to hear.
local reels={
	Slide=Shop.Skid,
	Chain=Bank.clips.Ratchet,
	Wheel=Bank.clips.Dynamo,
	Dial=Bank.clips.Grit,
	Thread=Bank.clips.Nails,
	-- A rag on glass. The squeaks are MirrorView's.
	Cloth=Shop.Cloth,
}

-- For each kind, how loud and how open it is with a quiet hand that is somebody else's,
-- with my own, and with any that is in a hurry, and the pitch of a quiet and a hurried one.
-- An open number under .4 is a sound that a small speaker does not have.
local voices={
	Slide={.10,.24,.30,.46,.90,.80,.62,1.08},
	Chain={.10,.24,.30,.46,.90,.80,.62,1.08},
	Dial={.08,.30,.22,.46,.45,.66,.72,1.14},
	Thread={.10,.24,.27,.45,.66,.74,.64,1.14},
	Cloth={.05,.18,.22,.40,.55,.70,.50,.95},
}
-- Level, pitch, and how open the filter is from 0 to 1. speed is travels a second
-- for anything that slides, laps for a wheel, and studs for a thread. hurry is 0 for
-- a quiet hand and 1 for one that is in a hurry, and mine is whose it is.
function Sound.tone(style,speed,hurry,mine)
	if style=="Wheel" then
		if speed<.015 then return 0,.3,0 end
		local k=speed/1.35
		return min(1.25,.62*k^.6),.30+.46*min(k,2),clamp((if mine then .24 else .12)+.42*k,0,1)
	end
	if speed<.004 then return 0,.5,0 end
	-- It comes up out of nothing with the first of the movement.
	local go=min(1,speed/.025)
	local v=voices[style] or voices.Slide
	local level,top=v[if mine then 3 else 1],v[if mine then 4 else 2]
	return go*(level+(v[5]-level)*hurry),v[7]+(v[8]-v[7])*hurry,top+(v[6]-top)*hurry
end

local function node(kind,name,parent)
	local n=Instance.new(kind)
	n.Name=name
	n.Parent=parent
	return n
end
local function wire(from,to,parent)
	local w=Instance.new("Wire")
	w.Name="Feed"
	w.SourceInstance,w.TargetInstance=from,to
	w.Parent=parent
end

local curve={[0]=1,[4]=1,[12]=.7,[26]=.38,[44]=.14,[62]=0}
local function reel(self,style)
	local clip=reels[style]
	local pin=Instance.new("Part")
	pin.Name=style
	pin.Anchored=true
	pin.Size=V(.1,.1,.1)
	pin.CanCollide,pin.CanTouch,pin.CanQuery=false,false,false
	pin.CastShadow,pin.Transparency=false,1
	pin.Parent=self.folder
	local player=node("AudioPlayer","Work",pin)
	player.AutoLoad=true
	if Line then Line.load(player,clip.asset) else player.Asset=clip.asset end
	player.Volume=clip.gain
	local fader=node("AudioFader","In",pin)
	fader.Volume=0
	local wall=node("AudioFilter","Wall",pin)
	wall.FilterType=Enum.AudioFilterType.Lowpass24dB
	wall.Frequency,wall.Q=SHUT,.7
	local mouth=node("AudioEmitter","Mouth",pin)
	mouth.AudioInteractionGroup=GROUP
	mouth.DistanceAttenuationMode=Enum.DistanceAttenuationMode.Custom
	mouth:SetDistanceAttenuation(curve)
	wire(player,fader,pin)
	wire(fader,wall,pin)
	wire(wall,mouth,pin)
	-- One-shots on this object join after its fader. A drawer that has gone
	-- quiet can still catch.
	local lane={style=style,clip=clip,part=pin,player=player,fader=fader,wall=wall,
		bus={input=wall,gain=1},level=0,want=0,shown=0,pitch=1,speed=1,open=0,frequency=SHUT,
		idle=0,blocked=false,look=0}
	table.insert(self.lanes,lane)
	return lane
end

function Sound.new(ctx)
	local folder=node("Folder","BlackoutHands",workspace)
	local self=setmetatable({ctx=ctx,folder=folder,lanes={},clock=0,
		rack=Bank.Rack.new(folder,{Ratchet=1,Clang=2,Tear=1,Slam=1,Blow3=1})},Sound)
	for style in reels do reel(self,style) end
	ctx.haulSound=self
	return self
end

-- The lane an object already has, or a free one of its kind. When there are
-- none the quietest gives way: nobody misses what they could barely hear.
local function lend(self,row)
	local lane=row.lane
	if lane and lane.row==row then return lane end
	local count,free,least=0,nil,nil
	for _,l in self.lanes do
		if l.style~=row.style then continue end
		count+=1
		if not l.row then free=free or l
		elseif not l.row.mine and (not least or l.level<least.level) then least=l end
	end
	lane=free or count<COPIES and reel(self,row.style) or least
	if not lane then return nil end
	if lane.row then lane.row.lane=nil end
	lane.row,row.lane=row,lane
	lane.idle,lane.blocked,lane.look=0,false,0
	if lane.part.Position~=row.point then lane.part.Position=row.point end
	return lane
end

local function open(lane,amount)
	local cut=SHUT*(OPEN/SHUT)^amount
	if abs(cut-lane.frequency)<=lane.frequency*.02 then return end
	lane.frequency=cut
	lane.wall.Frequency=cut
end

local function drawer(row)
	return row.style=="Slide" and row.id and (row.id:match("^Find%d+$") or row.id:match("^Drawer"))
end

-- What goes to the common mixer is marked as mine there too, so that it stays at OWN.
local function mixed(mix,row,method,...)
	mix.own=row.mine==true or nil
	local played,lane=mix[method](mix,...)
	mix.own=nil
	return played,lane
end

-- The recording of it, how far it goes, and how loud it is in my own quiet hand and in a
-- hurried one. Somebody else's quiet hand is a good deal less.
local machine={
	BayGate={"b_gate_slide",51,.34,.62},
	Radio={"b_radio_tune",25,.17,.32}, RackPump={"b_pump_hand",32,.30,.58},
	Return={"b_valve_turn",31,.24,.44}, Fan={"b_fan_start",52,.32,.56},
}
-- A drawer has recordings of its own: the runners, and the jerk of one that went
-- through its catch.
local runners={"b_drawer_open",18,.36,.78}
local THEIRS=.4
local function release(row)
	local lane=row.motionLane
	if lane and lane.order==row.motionOrder and lane.player then
		lane.ends=math.min(lane.ends,row.motionMix.clock+.06)
	end
	row.motionLane,row.motionOrder,row.motionMix=nil,nil,nil
end

-- Borrow a single ordinary effects lane while a grip travels. The first
-- two seconds of the fan are the drag. Save the break for completion.
local function moving(self,row,take)
	local ctx=self.ctx
	local mix=ctx.audio and ctx.audio.mix
	if not mix or not mix.record or not ctx.state or not ctx.state.night then return false end
	-- The jerk is still going, and that is what there is to hear of it.
	if row.jerkedAt and mix.clock-row.jerkedAt<1.1 then return true end
	local hurry=row.hurry or 0
	local quiet=take[3]*(if row.mine then 1 else THEIRS)
	local speed=clamp(.80+.10*min(1,row.pace)+.30*hurry,.64,1.32)
	local gain=quiet+(take[4]-quiet)*hurry
	local slid=take==runners
	-- One that has begun to hurry can be heard from further off.
	if slid and (hurry>.5)~=(row.motionFast==true) then release(row) end
	local lane=row.motionLane
	if lane and lane.player and lane.order==row.motionOrder and lane.ends>mix.clock then
		lane.player.PlaybackSpeed=speed
		lane.level=gain*lane.recording.gain*(if lane.blocked then .6 else 1)
		return true
	end
	local fan=row.id=="Fan"
	-- The first of the runners is the front of it coming free. After that it only rolls.
	local offset=if fan then mix.clock%.28 elseif slid then (if (row.at or 0)<.08 then 0 else 1.15+mix.clock%.35) else mix.clock%1.75
	local played,voice=mixed(mix,row,"record",take[1],row.point,if slid and hurry>.5 then 44 else take[2],gain,speed,2,offset,if fan then 1.5 else 2.4)
	if voice then row.motionLane,row.motionOrder,row.motionMix,row.motionFast=voice,voice.order,mix,hurry>.5 end
	return played
end
local function jerk(self,row)
	local mix=self.ctx.audio and self.ctx.audio.mix
	if not mix or not mix.record or not self.ctx.state or not self.ctx.state.night then return false end
	local played=mixed(mix,row,"record","b_drawer_yank",row.point,44,1.1,1.03,2,0,1.8)
	if played then
		release(row)
		row.jerkedAt=mix.clock
	end
	return played
end

-- Every step for every object that is moving or has a hand on it.
--   row.style  Slide, Chain, Wheel, Dial or Thread
--   row.point  where it is
--   row.pace   how fast it is going, evened out
--   row.rate   and this instant
--   row.hurry  0 to 1, how much of a hurry the hand on it is in
--   row.mine   my own hand
function Sound:feed(row)
	-- Once the car lands the two manual hoists are disconnected, even on a failed pull.
	local climb=self.ctx.climb
	if (row.id=="ClimbHoistL" or row.id=="ClimbHoistR") and climb and climb.stage~="Pull" then
		self:free(row)
		return
	end
	local pace,rate=row.pace,row.rate
	local level,pitch,top=Sound.tone(row.style,pace,row.hurry or 0,row.mine)
	local rolls=drawer(row)
	local take=machine[row.id] or rolls and runners
	if take and rate>.01 and moving(self,row,take) then
		-- The loop goes at once and with the hand, and the recording when it is ready.
		level=if rolls and row.mine then level*.5 else 0
	elseif take then release(row)
	elseif row.id=="Crank" and self.ctx.recordedEngine then level=0 end
	if level<=0 and not row.lane then return end
	local lane=lend(self,row)
	if not lane then return end
	-- A hand that has stopped has stopped. It must not trail its own average.
	if rate<pace*.2 then level*=.35 end
	if row.gain then level*=row.gain end
	lane.want,lane.aim,lane.speed,lane.fed,lane.own=level,top,pitch,true,row.mine==true
	if (lane.part.Position-row.point).Magnitude>.02 then lane.part.Position=row.point end
end

local function shop(self,key,row,radius,amount,pitch)
	local mix=self.ctx.audio and self.ctx.audio.mix
	if mix and mix.shot then mixed(mix,row,"shot",key,row.point,radius,amount,pitch,if row.mine then 4 else 2) end
end

-- One thing that happened, at the object it happened to. k is how hard.
local strikes={
	Take=function(self,row) shop(self,"Cloth",row,9,.34,1.32) shop(self,"Click",row,9,.16,.62) end,
	Let=function(self,row) shop(self,"Cloth",row,9,.22,1.5) end,
	-- It is coming. Three of these, and then it is there.
	Tick=function(self,row,k) shop(self,"Click",row,8,.30*k,1.15) end,
	-- Carried over it, and set down. Nobody else needs to know.
	Catch=function(self,row,k) shop(self,"Clunk",row,9,.42*k,.86) end,
	Yank=function(self,row,k,bus)
		self.rack:play("Clang",bus,1.0*k,.74)
		self.rack:play("Tear",bus,.62*k,1.12,.015,0,.8)
		shop(self,"Impact",row,44,.8*k,.82)
	end,
	-- The end of its runners.
	Stop=function(self,row,k,bus)
		if row.id=="BayGate" then
			release(row)
			-- The place reel belongs to Dread. Play only the latch on the hand bus.
			local dread=self.ctx.dread
			local rack=dread and dread.rack
			if rack and rack:play("doors_home",bus,.38,1,0,.01,nil,nil,.48) then return end
		end
		shop(self,"Clunk",row,34,.35+.65*k,.92)
		if k>.45 then self.rack:play("Slam",bus,.55*k,1.25) end
	end,
	Notch=function(self,row,k) shop(self,"Click",row,14,.75*k,.66) end,
	Seat=function(self,row,k)
		-- The end of a strap out of its frame. The buckle has sounds of its own.
		if string.match(row.id,"^Strap%d$") then shop(self,"Click",row,9,.5*k,.7) return end
		shop(self,"Relay",row,30,.8*k,.72)
		shop(self,"Clunk",row,30,.7*k,.7)
	end,
	-- The pawl that never lets a third go back.
	Ratchet=function(self,row,k,bus)
		self.rack:play("Ratchet",bus,1.05*k,.62)
		shop(self,"Clunk",row,52,1.15*k,.58)
	end,
	Tooth=function(self,row,k) shop(self,"Click",row,20,.2+.22*k,.5+.18*k) end,
	Detent=function(self,row,k) shop(self,"Switch",row,12,.42*k,1.16) end,
	-- The bottom of a pump, and a dial that has come to the place it belongs.
	Stroke=function(self,row,k) shop(self,"Clunk",row,16,.40*k,.78) end,
	Found=function(self,row,k) shop(self,"Click",row,9,.34*k,.60) end,
	Knock=function(self,row,k,bus)
		self.rack:play("Clang",bus,.9*k,.52)
		self.rack:play("Blow3",bus,1.1*k,.44)
	end,
}
function Sound:strike(row,kind,k)
	-- The recorded rim already has its own tooth. Keep the larger pawl
	-- at each saved third on the filtered wheel bus.
	if row.id=="Crank" and self.ctx.recordedEngine=="b_wheel_turn" then
		if kind=="Tooth" then return end
		if kind=="Ratchet" then
			local lane=lend(self,row)
			if lane then self.rack:play("Ratchet",lane.bus,.6,.62) end
			return
		end
		-- One for every lap in a hurry. It is the beat of the thing, and not a blow each time.
		if kind=="Knock" then k=(k or 1)*.35 end
		-- The pawl has just said that a third is done. This is only the weight of it.
		if kind=="Stop" then k=(k or 1)*.6 end
	end
	if kind=="Seat" and (row.id=="SeatTriangle" or row.id=="SeatSquare") then
		local mix=self.ctx.audio and self.ctx.audio.mix
		if mix and mix.recorded and mix:recorded("b_fuse_seat") then return end
	end
	if kind=="Yank" and drawer(row) and jerk(self,row) then return end
	local play=strikes[kind]
	if not play then return end
	local lane=lend(self,row)
	if not lane then return end
	lane.idle,lane.own=0,row.mine==true
	k=clamp(k or 1,0,1.5)
	-- A shut filter is for the loop. What just happened is not that quiet.
	lane.lift=max(lane.lift or 0,.42+.4*k)
	play(self,row,k,lane.bus)
end

local function drop(lane)
	if lane.playing then lane.player:Stop() lane.playing=false end
	if lane.row then lane.row.lane=nil end
	lane.row,lane.level,lane.want,lane.lift=nil,0,0,nil
	if lane.shown~=0 then lane.shown=0 lane.fader.Volume=0 end
end

-- The object has gone, and whatever it was saying goes with it.
function Sound:free(row)
	release(row)
	row.jerkedAt=nil
	if row.lane then drop(row.lane) end
end

-- HaulView steps before Dread. Catch the very first frame of a lead
-- or warning without dropping the handle or restarting its loop.
function Sound:refocus(ratio)
	local mine=(self.ctx.settings.effects or 1)*self:share(true)
	for _,lane in self.lanes do
		local was=lane.bus.gain
		local by=if not lane.own then ratio elseif was>mine then mine/was else 1
		-- A final pawl can still be ringing on a released lane.
		lane.bus.gain*=by
		if lane.row then
			lane.shown*=by
			lane.fader.Volume=lane.shown
		end
	end
	self.rack:step(0)
end

-- How much of the floor a hand has now. Everybody's work steps back for a voice, and for
-- whatever is outside the door, but nobody's own is ever taken from them. The common
-- mixer asks this as well, for what is marked as mine.
function Sound:share(mine)
	local ctx=self.ctx
	local all=ctx.workGain or 1
	if ctx.voice then
		all*=1-.55*clamp(ctx.voice.duck or 0,0,1)
		if not ctx.workGain and ctx.climb and ctx.climb.stage and ctx.voice.now then all*=.06 end
	end
	if ctx.houseAir then all*=ctx.buildingGain or 1 end
	local least=if ctx.soundWarning and ctx.climb and ctx.climb.stage then UNDER else OWN
	return if mine then max(least,all) else all
end

function Sound:step(dt)
	self.clock+=dt
	local ctx,clock=self.ctx,self.clock
	local fx=ctx.settings.effects or 1
	local theirs,mine=fx*self:share(false),fx*self:share(true)
	local mix=ctx.audio and ctx.audio.mix
	for _,lane in self.lanes do
		local row=lane.row
		fx=if lane.own then mine else theirs
		if not row then
			lane.bus.gain=min(lane.bus.gain,fx)
			continue
		end
		if lane.fed then lane.fed=false else lane.want=0 end
		if lane.lift then
			lane.lift-=dt*.8
			if lane.lift<=0 then lane.lift=nil end
		end
		-- A door shut between here and somebody else's drawer.
		if clock>=lane.look then
			lane.look=clock+.22
			local blocked=false
			if not row.mine and mix and mix.audibility then
				local _,hid=mix:audibility(row.point,62)
				blocked=hid==true
			end
			lane.blocked=blocked
		end
		local want=lane.want
		lane.level+=(want-lane.level)*(1-exp(-dt*(if want>lane.level then 55 else 30)))
		if want==0 and lane.level<.002 then lane.level=0 end
		lane.bus.gain=(if lane.blocked then .55 else 1)*fx
		local top=max(lane.aim or 0,lane.lift or 0)
		lane.open+=((if lane.blocked then min(top,.36) else top)-lane.open)*(1-exp(-dt*(if top>lane.open then 70 else 18)))
		open(lane,lane.open)
		local player=lane.player
		if lane.level>0 then
			lane.idle=0
			if not lane.playing and player.IsReady then
				local clip=lane.clip
				local stop=clip.stop or player.TimeLength
				player.Looping=true
				player.PlaybackRegion=NumberRange.new(clip.start,stop)
				-- Not the same first inch of the recording every time.
				player.TimePosition=clip.start+(stop-clip.start)*((clock*.618)%.7)
				player:Play()
				lane.playing,lane.began=true,clock
			elseif lane.playing and not player.IsPlaying and clock-lane.began>.5 then lane.playing=false end
			if abs(lane.speed-lane.pitch)>.004 then
				lane.pitch+=(lane.speed-lane.pitch)*(1-exp(-dt*32))
				player.PlaybackSpeed=lane.pitch
			end
		else lane.idle+=dt end
		local volume=min(10,lane.level*lane.bus.gain)
		if abs(volume-lane.shown)>.0006 or volume==0 and lane.shown~=0 then
			lane.shown=volume
			lane.fader.Volume=volume
		end
		-- Long enough for the last thing it said to be over.
		if lane.idle>1.6 then drop(lane) end
	end
	self.rack:step(dt)
end

-- Everything lets go at once: a death, a new shift, the end.
function Sound:hush()
	for _,lane in self.lanes do drop(lane) end
	self.rack:silence()
end

function Sound:destroy()
	if self.ctx.haulSound==self then self.ctx.haulSound=nil end
	self:hush()
	self.rack:destroy()
	self.folder:Destroy()
	table.clear(self.lanes)
end
return Sound
