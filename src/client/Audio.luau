-- All informative cues originate in a server action or the matching snapshot.
-- Local movement and the room response are separate, presentation-only layers.
local Mix = require(script.Parent.AudioMix)
local Space = require(script.Parent.AudioSpace)

local Audio = {}
Audio.__index = Audio

local hunterRange = {
	CrawlerBrush=19,CrawlerDrive=36,CrawlerWake=32,CrawlerStep=39,CrawlerHiss=38,CrawlerChase=40,
	CrawlerPlant=44,CrawlerLock=44,CrawlerPounce=44,CrawlerGrip=46,
	CrawlerMiss=40,CrawlerDown=40,CrawlerStun=38,CrawlerRelease=40,CrawlerRetreat=32,
	-- Dread voices these. The ranges only decide when a caption is honest.
	CrawlerListen=30,CrawlerLurk=26,CrawlerSiege=52,CrawlerCheck=40,CrawlerReach=44,CrawlerFound=46,
	CrawlerCaged=75,CrawlerSleep=24,CrawlerRouse=75,CrawlerGrope=34,CrawlerShadow=24,CrawlerLoom=30,
}
-- It goes into these without a sound. Only somebody who was already following
-- it can be told, and only by its stopping.
local silent = {CrawlerListen=true,CrawlerLurk=true,CrawlerShadow=true,CrawlerSleep=true}
local material = {
	Tin1="Tin",Tin2="Tin",Tin3="Tin",Bowl="Tray",
	Stripes="Can",Dots="Can",Bars="Can",Case="Latch",Square="Relay",Triangle="Relay",
}

function Audio.new(ctx)
	local mix = Mix.new(ctx)
	return setmetatable({
		ctx=ctx, mix=mix, space=Space.new(ctx,mix), delayed={}, batteries={}, doors={},
		epoch=ctx.state and ctx.state.epoch, lastCommit=-1, nextMechanism=0,
		nextTap=0, nextRadio=0, nextDrawer=0, clicks={}, disposed=false,
	},Audio)
end

-- Captions survive muting and slow loads. Hunter position is never a global ping.
function Audio:audible(kind, pos, detail): boolean
	if kind=="Gasp" then
		if self.disposed then return false end
		local me=self.ctx.me
		if me and tostring(detail)==tostring(me.slot) then return true end
		-- Remote GaspSharp uses Dread's near curve. Walls filter it without
		-- shortening the curve, which reaches zero at 75 studs.
		local camera=workspace.CurrentCamera
		if not pos or not camera then return false end
		return (pos-camera.CFrame.Position).Magnitude<75
	end
	local range = if kind=="Clatter" then 24 elseif kind=="RiderTakes" then 75 else hunterRange[kind]
	if not range then return true end
	if not pos or self.disposed then return false end
	if silent[kind] and self.ctx.dread and not self.ctx.known then return false end
	local heard = self.mix:audibility(pos,range)
	return heard
end

local function after(self, seconds, ...)
	local priority = select(6,...)
	local queue = self.delayed
	if #queue >= 20 then
		local weakest = priority
		local victim
		for i,row in queue do
			if row.priority < weakest then victim,weakest = i,row.priority end
		end
		if not victim then return end
		table.remove(queue,victim)
	end
	table.insert(queue, {at=self.mix.clock+seconds,priority=priority,args=table.pack(...)})
end

Audio.after = after

-- The lion was only ever standing in for him. Once he has a voice Dread has all of it.
local function growl(self, pos, range, amount, pitch, priority)
	local dread = self.ctx.dread
	if dread and dread.voiced and dread:voiced() then return end
	self.mix:shot("Growl",pos,range,amount,pitch,priority)
end

-- A genuine early contact, miss or interruption returns the room immediately
-- to its release envelope. A delayed response cannot suppress an entire shift.
local resolved = {
	CrawlerGrip=true,CrawlerMiss=true,CrawlerStun=true,CrawlerRelease=true,
	CrawlerDown=true,CrawlerRetreat=true,
}

local function hunter(self, kind, pos, detail)
	local mix, r = self.mix,hunterRange[kind]
	if not pos then return end
	if resolved[kind] then mix:recover() end
	if kind=="CrawlerStep" then
		-- Knuckle, not claw. The only bright thing in its walk is the band.
		if mix.clock>=self.nextTap then
			mix:shot("Claw",pos,r,0.46,if detail=="L" then 0.47 else 0.53,4)
		end
	elseif kind=="CrawlerBrush" then
		mix:shot("Cloth",pos,r,.96,.69,4)
		growl(self,pos,r,.81,1.16,4)
	elseif kind=="CrawlerDrive" then
		mix:shot("AirRush",pos,r,.68,.72,4)
	elseif kind=="CrawlerWake" then
		mix:shot("Cloth",pos,r,0.53,0.72,3)
	elseif kind=="CrawlerChase" then
		growl(self,pos,r,0.46,0.91,4)
	elseif kind=="CrawlerHiss" then
		mix:shot("Hiss",pos,r,0.75,0.88,4)
		self.nextTap = mix.clock+0.74
	elseif kind=="CrawlerPlant" then
		-- The two wrists strike together. Do not synthesize further pursuit taps.
		if self:audible(kind,pos) then
			mix:duckFor(1.4)
			mix:shot("Claw",pos,r,1.2,0.9,5)
			mix:shot("Impact",pos,r,0.96,0.85,5)
		end
	elseif kind=="CrawlerLock" then
		mix:hush("Claw")
		mix:hush("Growl")
	elseif kind=="CrawlerPounce" then
		mix:shot("AirRush",pos,r,1.08,1.46,5)
	elseif kind=="CrawlerGrip" then
		mix:shot("Impact",pos,r,1.12,0.76,5)
		growl(self,pos,r,0.93,0.74,5)
	elseif kind=="CrawlerMiss" then
		mix:shot("Skid",pos,r,0.79,1.17,5)
	elseif kind=="CrawlerDown" then
		mix:shot("Impact",pos,r,0.97,0.67,5)
		mix:shot("Breath",pos,r,0.65,0.84,4)
	elseif kind=="CrawlerStun" or kind=="CrawlerRelease" then
		mix:hush("Growl")
		mix:shot("Impact",pos,r,1,1.33,5)
		mix:shot("Cloth",pos,r,0.82,1.26,4)
	elseif kind=="CrawlerRetreat" then
		mix:shot("Skid",pos,r,0.44,1.48,4)
	end
end

local function relay(self, from, to, seconds)
	if not from or not to then return end
	local a,b = self.space:panel(from),self.space:panel(to)
	local shift = (seconds-2)*0.19
	if a then self.mix:shot("Relay",a,43,1,1+shift,4) end
	if b then self.mix:shot("Relay",b,43,1,1-shift,4) end
end

local function grid(self,kind,pos,detail)
	local mix = self.mix
	if kind=="GridWarning" then
		local from,to = string.match(detail,"^(%w+)>(%w+)$")
		if from and to and (not self.warning or self.warning.to~=to) then
			relay(self,from,to,3)
			self.warning = {from=from,to=to,last=3}
		end
	elseif kind=="GridCommit" then
		self.lastCommit,self.warning = mix.clock,nil
		local from,to = string.match(detail,"^(%w+)>(%w+)$")
		local a,b = from and self.space:panel(from),to and self.space:panel(to) or pos
		local camera = workspace.CurrentCamera
		if camera and a and b then
			local eye = camera.CFrame.Position
			if (a-eye).Magnitude < (b-eye).Magnitude then b = a end
		end
		if b then mix:shot("Clunk",b,52,0.96,0.72,4) end
	elseif kind=="GridVote" then
		mix:shot("Click",nil,0,0.66,0.83,3,"radio")
		after(self,0.09,"Radio",nil,0,0.37,1.21,3,"radio")
	elseif kind=="Battery" or kind=="Splitter" then
		mix:shot("Glass",self.space:panel(detail) or pos,35,1.15,1.13,3)
	elseif kind=="Respite" then
		mix:shot("Glass",nil,0,1,0.73,3)
	end
end

-- During a practice swap only the impassable leaf can be moving. Both
-- lanes stay clear between the lift and drop and after a safety stop.
local function practiceMotor(self,state)
	local d=state.practice
	local lane
	if self.ctx.me.practice and d and d.moving then
		lane=if not d.aOpen then "A" elseif not d.bOpen then "B" else nil
	end
	if lane==self.bayMotor then return end
	self.bayMotor=lane
	if not lane then return end
	local site=self.ctx.world.Scenery:FindFirstChild("Practice")
	local gate=site and site:FindFirstChild("Gate"..lane)
	local stop=gate and gate:FindFirstChild("Stop")
	if stop then
		self.mix:shot("Gate",stop.Position,36,.69,if lane==d.moving then 2.2 else 2.08,2)
	end
end

local function mechanisms(self, state)
	if state.phase=="Lobby" then return practiceMotor(self,state) end
	if state.phase~="Active" or state.paused then return end
	local now, mix = self.ctx.now(),self.mix
	local pending = state.grid.pending
	-- Anchor to simulation time, including a join mid-transfer. Never burst
	-- skipped ticks on a late frame, resume, or receipt of an old snapshot.
	if pending and mix.clock-self.lastCommit>0.45 then
		local w = self.warning
		if not w or w.to~=pending.room then
			w = {from=state.grid.primary,to=pending.room,last=4}
			self.warning = w
		end
		local t = math.ceil(pending.at-now)
		if t>=1 and t<w.last then
			relay(self,w.from,w.to,t)
			w.last = t
		end
	end
	for room,expiry in state.grid.batteries do
		local t = math.ceil(expiry-now)
		local old = self.batteries[room]
		if t>=1 and t<=3 and (not old or old.expiry~=expiry or old.last>t) then
			local pos = self.space:panel(room)
			if pos then mix:shot("Switch",pos,32,0.93,0.72+0.15*t,4) end
			self.batteries[room] = {expiry=expiry,last=t}
		end
	end
	-- A lever warning is not evidence of a moving blade. Only run these motors
	-- while the corresponding server blade is actually rising or descending.
	for id,leaf in state.doors do
		if self.doors[id]~=leaf.phase then
			self.doors[id] = leaf.phase
			if leaf.phase=="Rising" or leaf.phase=="Closing" then
				local gate = self.ctx.world.Gates:FindFirstChild(id)
				local sill = gate and gate:FindFirstChild("Sill")
				if sill then
					local pitch=if leaf.phase=="Rising" then 1.06 else .94
					if not (state.night and mix.record and mix:record("b_door_heavy",sill.Position,62,.44,pitch,2,nil,.42)) then
						mix:shot("Gate",sill.Position,36,0.69,if leaf.phase=="Rising" then 2.2 else 2.08,2)
					end
				end
			end
		end
	end
end

local function shutters(self,kind,pos)
	local mix = self.mix
	if kind=="GateStart" then
		mix:shot("Lever",pos,19,0.47,1.62,3)
		mix:shot("Switch",pos,40,1,0.82,4)
		after(self,0.124,"Relay",pos,40,0.98,0.93,4)
	elseif kind=="GateOpen" or kind=="GateClose" then
		mix:shot("Latch",pos,40,0.96,if kind=="GateOpen" then 1.22 else 0.94,3)
	elseif kind=="GateEject" or kind=="GateWedge" then
		mix:shot("Lever",pos,25,0.76,if kind=="GateEject" then 1.42 else 0.88,2)
	elseif kind=="GateBlocked" then
		mix:shot("Clunk",pos,40,0.8,1.4,4)
	elseif kind=="GateBreak" then
		mix:shot("Clunk",pos,55,1.05,0.74,4)
		mix:shot("Skid",pos,55,0.86,0.98,4)
	elseif kind=="GateRelease" then
		-- The spring itself is on the case mat, not the centre of L08.
		mix:shot("Radio",nil,0,0.36,0.72,4,"radio")
	elseif kind=="CaseAlarm" then
		mix:shot("Latch",pos,59,1.23,0.72,4)
		mix:shot("Alarm",pos,74,0.99,0.95,4)
	end
end

local function work(self,kind,pos,detail)
	local mix = self.mix
	local fit = material[detail] or (if string.match(detail or "","^Tin%d+$") then "Tin"
		elseif string.match(detail or "","^Block%d+$") then "Cloth" else "Lever")
	if self.ctx.state and self.ctx.state.night and mix.record then
		if fit=="Tin" and (kind=="Impact" or kind=="Drop") and mix:record("b_can_kick",pos,49,.54,1,3,nil,1.32) then return end
		if (detail=="Triangle" or detail=="Square") and (kind=="Pickup" or kind=="Seat") then
			local take = kind=="Pickup"
			if mix:record(if take then "b_fuse_take" else "b_fuse_seat",pos,if take then 15 else 25,
				if take then .29 else .55,1,2) then return end
		elseif kind=="Drawer" then
			if mix:record("b_rummage",pos,17,.22,1,2,0,1.65) then return end
		end
	end
	if kind=="Drawer" then
		mix:shot("Lever",pos,17,.55,.96,2)
	elseif kind=="Pickup" or kind=="Pass" then
		mix:shot("Cloth",pos,15,0.56,if kind=="Pass" then 0.85 else 1.2,1)
		mix:shot(if fit=="Relay" then "Relay" else "Switch",pos,15,0.46,1.37,1)
	elseif kind=="Drop" or kind=="Returned" then
		mix:shot(fit,pos,24,0.6,1.11,2)
	elseif kind=="Throw" then
		mix:shot("AirRush",pos,19,0.66,1.28,1)
	elseif kind=="Impact" then
		mix:shot(fit,pos,49,1.07,if fit=="Tin" then 0.93 else 0.87,3)
	elseif kind=="Decoy" then
		-- Each pulse already comes from the server's real landed decoy.
		mix:shot("Tin",pos,55,0.89,1.3,3)
	elseif kind=="Seat" then
		mix:shot(fit,pos,25,0.84,if fit=="Can" then 0.88 else 1.04,2)
	elseif kind=="Index" then
		mix:shot("Lever",pos,21,0.63,1.3,2)
	elseif kind=="Tooth" then
		mix:shot("Switch",pos,20,0.59,if detail=="Crank" then 0.84 else 1.11,2)
	elseif kind=="CycleLost" then
		mix:shot("Skid",pos,29,0.42,1.7,2)
	elseif kind=="Proof" then
		mix:shot("Relay",pos,32,0.94,1.02,2)
		after(self,0.16,"Clunk",pos,32,0.66,1.48,2)
	end
end

-- Orders across State and Cue are independent. Reset exactly once, before
-- the first sound or frame of a new shift, whichever reaches us first.
local function advance(self,epoch)
	local mix=self.mix
	if epoch and (not self.epoch or epoch>self.epoch) then
		if self.epoch~=nil then
			mix:reset()
			self.space:reset()
			table.clear(self.delayed)
			table.clear(self.doors)
			table.clear(self.batteries)
			self.warning,self.lastCommit = nil,-1
			self.bayMotor=nil
			self.lastCounter=nil
			self.nextTap,self.nextRadio,self.nextMechanism,self.nextDrawer = 0,0,0,0
		end
		self.epoch = epoch
	end
end

-- The sleeve belongs to the wearer. A listener only hears a real
-- collision when the server resolves a shove.
function Audio:cuff()
	if not self.disposed then self.mix:shot("Cloth",nil,0,.24,1.55,1) end
end

-- The switch of their own torch is under their own thumb. What the server says of it comes a
-- trip later and is the same click.
function Audio:switch(pos: Vector3)
	if self.disposed then return end
	self.mix:shot("Switch",pos,13,0.48,1.43,1)
	table.insert(self.clicks,os.clock())
end
local function clicked(self, slot): boolean
	local me=self.ctx.me
	if not me or slot~=tostring(me.slot) then return false end
	while self.clicks[1] do
		if os.clock()-table.remove(self.clicks,1)<1.2 then return true end
	end
	return false
end

function Audio:cue(kind: string, pos: Vector3?, detail: string?, epoch: number?)
	if self.disposed then return end
	if epoch and self.epoch and epoch<self.epoch then return end
	advance(self,epoch or (self.ctx.state and self.ctx.state.epoch))
	local mix = self.mix
	detail = detail or ""
	-- The proving floor shares switch, gate and throw sounds with the
	-- working lab. Keep them out of the other players' counter mix.
	if kind:sub(1,8)=="Practice" then
		local ctx=self.ctx
		if not ctx.me or not ctx.me.practice or not ctx.state or ctx.state.phase~="Lobby" then return end
		if kind=="PracticePing" then self:cue("Ping",pos,detail,epoch)
		elseif kind=="PracticeTick" then mix:shot("Relay",pos,45,.89,1.12,3)
		elseif kind=="PracticeFeed" then mix:shot("Switch",pos,52,.72,.77,3)
		elseif kind=="PracticeGate" then
			mix:shot("Lever",pos,23,.85,1.12,2)
		elseif kind=="PracticeOpen" or kind=="PracticeClose" then
			shutters(self,if kind=="PracticeOpen" then "GateOpen" else "GateClose",pos)
		elseif kind=="PracticeBlocked" then
			mix:hush("Gate")
			mix:shot("Clunk",pos,40,1,.61,3)
		elseif kind=="PracticeTin" then mix:shot("Can",pos,22,.82,1.32,2)
		elseif kind=="PracticeThrow" then mix:shot("Cloth",pos,15,.61,1.4,2)
		elseif kind=="PracticeMiss" then mix:shot("Can",pos,36,.86,.9,2)
		elseif kind=="PracticeBell" then
			mix:shot("Glass",pos,32,.71,1.38,2)
			after(self,.027,"Tin",pos,42,1.15,1.13,2)
		end
	elseif kind=="Clatter" then
		if not self:audible(kind,pos) then return end
		if detail=="Cups" then
			mix:shot("Glass",pos,24,.52,1.48,2)
			after(self,.230,"Glass",pos,24,.26,1.25,2)
		elseif detail=="Chain" then
			mix:shot("Lever",pos,24,.38,1.78,2)
			after(self,.085,"Switch",pos,24,.22,1.53,2)
		elseif detail=="Washers" then
			mix:shot("Tray",pos,24,.37,1.71,2)
		end
	elseif hunterRange[kind] then
		hunter(self,kind,pos,detail)
	elseif kind:sub(1,4)=="Gate" or kind=="CaseAlarm" then
		shutters(self,kind,pos)
	elseif kind:sub(1,4)=="Grid" or kind=="Battery" or kind=="Respite" or kind=="Splitter" then
		grid(self,kind,pos,detail)
	elseif kind=="Distress" then
		-- One receiver chirp per new emergency, even when the speaker's
		-- ordinary pings are muted. Still respect the listener's radio bus.
		mix:shot("Radio",nil,0,.71,.86,4,"radio")
		after(self,.095,"Click",nil,0,.55,1.38,4,"radio")
	elseif kind=="Ping" then
		if mix.clock>=self.nextRadio and not mix:muted(detail) then
			self.nextRadio = mix.clock+0.16
			mix:shot("Radio",nil,0,0.64,1.07,3,"radio",detail)
			after(self,0.064,"Click",nil,0,0.52,1.23,3,"radio",detail)
		end
	elseif kind=="Strap" and pos then
		-- Tension in the webbing, then a short spring contact at the casualty.
		mix:shot("Cloth",pos,13,.51,1.26,2)
		after(self,.134,"Relay",pos,13,.25,1.59,2)
	elseif kind=="Medkit" then
		mix:shot("Latch",pos,14,.56,1.46,3)
		after(self,.18,"Cloth",pos,15,.71,1.2,2)
	elseif kind=="Boost" or kind=="Revive" then
		-- A confirmed revive outranks chatter. A purchased movement boost is
		-- ordinary kit feedback and can yield to a simultaneous warning.
		local priority = if kind=="Revive" then 4 else 2
		mix:shot("Cloth",pos,19,0.71,1.21,priority)
		after(self,0.12,"Breath",pos,19,0.84,if kind=="Revive" then 0.94 else 1.12,priority)
	elseif kind=="Scan" then
		mix:shot("Click",pos,20,0.68,1.45,3)
	elseif kind=="Lamp" then
		if clicked(self,detail) then return end
		mix:shot("Switch",pos,13,0.48,1.43,1)
	elseif kind=="Start" then
		mix:shot("Lever",pos,34,0.65,0.83,2)
	elseif kind=="Arm" then
		mix:shot("Latch",pos,36,0.85,1.12,3)
	elseif kind=="LiftTick" then
		mix:shot("Relay",pos,34,0.79,0.73,3)
	elseif kind=="LiftReset" then
		mix:shot("Clunk",pos,44,1.02,0.57,4)
	elseif kind=="LeaveWarning" then
		mix:shot("Alarm",nil,0,0.69,1.13,4)
	elseif kind=="Depart" then
		-- Nothing shuts behind anybody who has walked out at the top.
		local night = self.ctx.state and self.ctx.state.night
		if night and type(night.climb)=="table" and night.climb.stage=="Dawn" then return end
		mix:shot("Latch",nil,0,0.93,0.78,3)
		after(self,0.35,"Gate",nil,0,0.54,0.84,2)
	elseif kind=="Lost" then
		mix:shot("Radio",nil,0,0.57,0.71,3,"radio")
		after(self,0.17,"Lever",nil,0,0.74,0.68,2)
	else
		work(self,kind,pos,detail)
	end
end

local function counter(self,state)
	local me=self.ctx.me
	local rows=state and state.phase=="Lobby" and state.counter
	if not rows or not me then self.lastCounter=nil return end
	if self.lastCounter==rows then return end
	local a,b=0,0
	for _,listing in rows do
		for _,unit in listing.units do
			if unit.slot~=me.slot or not unit.ticket then continue end
			if unit.pocket==1 then a=unit.ticket else b=unit.ticket end
		end
	end
	if self.lastCounter and (a~=self.first or b~=self.second) then
		local issued=(a~=0 and a~=self.first) or (b~=0 and b~=self.second)
		self.mix:shot(if issued then "Click" else "Cloth",nil,0,.52,if issued then 1.12 else .96,1)
	end
	self.lastCounter,self.first,self.second=rows,a,b
end

-- Re-seat only the local fixture transient. Its reflection may still be
-- queued when a second runner reaches the opposite end of the tray.
function Audio:seatImpact(estimate: Vector3, actual: Vector3)
	if estimate==actual or self.disposed then return end
	for _,l in self.mix.lanes do
		if l.player and not l.bed and l.priority==2 and l.radius==24 and l.anchor and l.anchor.Position==estimate then
			l.anchor.Position=actual
		end
	end
	for _,q in self.delayed do
		local a=q.args
		if q.priority==2 and a[3]==24 and a[2]==estimate then a[2]=actual end
	end
end

-- Once Dispatch has named the room, let the shut drawer knock on its
-- runners. Use the same replicated handle as the numbered brass tag.
local function drawer(self,state)
	local ctx,mix=self.ctx,self.mix
	local night=state and state.night
	local plain=night and night.plain
	if not plain or plain.fact~="fuse1" or plain.tray or plain.recover or plain.search
		or night.task~="fuse1" or not night.plainAt or ctx.now()<night.plainAt+5 then return end
	local me=ctx.me
	if state.phase~="Active" or state.paused or ctx.intro or not me or me.life~="Up"
		or me.rejoining or me.hold or ctx.localHold or ctx.soundWarning then return end
	local id=night.signed and night.signed.drawer
	if not id then return end
	self.nextDrawer=mix.clock+.5
	local handle=ctx.world.Handles:FindFirstChild(id)
	if not handle or handle:GetAttribute("Occupied") then return end
	local at=handle.CFrame.Position
	if not mix:audibility(at,66) then return end
	if mix:record("b_drawer_shut",at,66,.58,1,2) or mix:shot("Clunk",at,66,.45,1.1,2,"effects") then
		self.nextDrawer=mix.clock+14
	end
end

function Audio:step(dt: number)
	if self.disposed then return end
	local mix,state = self.mix,self.ctx.state
	advance(self,state and state.epoch)
	mix:step(dt)
	if state and self.epoch and state.epoch<self.epoch then return end
	counter(self,state)
	self.space:step()
	if mix.clock>=self.nextDrawer then drawer(self,state) end
	if state and state.grid and mix.clock>=self.nextMechanism then
		self.nextMechanism = mix.clock+1/30
		mechanisms(self,state)
	end
	local i = 1
	while i<=#self.delayed do
		local row = self.delayed[i]
		if mix.clock<row.at then i+=1 continue end
		table.remove(self.delayed,i)
		if mix.clock-row.at<0.16 then
			mix:shot(table.unpack(row.args,1,row.args.n))
		end
	end
end

function Audio:destroy()
	if self.disposed then return end
	self.disposed = true
	self.space:reset()
	self.mix:destroy()
	table.clear(self.delayed)
end

return Audio
