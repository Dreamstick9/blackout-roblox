-- BLACKOUT, S01. The simulation lives for one server. Entries and outcomes are
-- scoped to this test session, and all retry work is synchronous. A night that was
-- walked out of can be carried to the next server by NightKeep and resume.
local Facility=require(script.Parent.Facility)
local Shift=require(script.Parent.ShiftService)
local Grid=require(script.Parent.GridService)
local Doors=require(script.Parent.DoorService)
local Jobs=require(script.Parent.JobService)
local LightStamp=require(script.Parent.LightStamp)
local Commendations=require(script.Parent.Commendations)
local Cargo=require(script.Parent.CargoService)
local Hunter=require(script.Parent.HunterService)
local Motion=require(script.Parent.CrewMotion)
local Guard=require(script.Parent.LocomotionGuard)
local Hands=require(script.Parent.Hands)
local Radio=require(script.Parent.Radio)
local Stores=require(script.Parent.Stores)
local CheckpointStore=require(script.Parent.CheckpointStore)
local Drawers=require(script.Parent.Drawers)
local Haul=require(script.Parent.Haul)
local Returns=require(script.Parent.Returns)
local Contracts=require(game:GetService("ReplicatedStorage").Blackout.Contracts)
local RailPath=require(game:GetService("ReplicatedStorage").Blackout.RailPath)
local Session={}
Session.__index=Session
-- Letting go is never refused for arriving too fast. One slot per channel.
local stops={Sprint="sprintOff",Crouch="crouchOff",Breath="breathOff",Wind="windOff",Hide="hideOff"}
local START_CHARGE=.85
-- Four a second from a hand at work and one more each time it changes its mind, and room for
-- a second and more of that held up in the post.
local PULLS,PULL_RATE=12,10
-- How long the night stands still for somebody between two bodies, and how long a hook
-- is kept for somebody who has gone, if there is a fifth person at the door for it.
local GRACE,GONE=30,180
local milestones={seat1=true,seat2=true,third1=true,third2=true,third3=true,code=true,
	digits=true,glass=true,rack=true,caged=true,vane=true,fan=true,band=true}
local function bind(p)
	return p.connected and p.player and p.root and p.root.Parent and p.hum and p.hum.Parent
end

-- Each hook has its own ballot. New proposals invalidate votes even when
-- a previous request is still in transit and has never reached the queue.
local function revoke(p)
	p.ready=false
	p.ballot=(p.ballot or 0)+1
end

-- A module that a smaller build may do without.
local function optional(name)
	local folder=script.Parent
	local source=if typeof(folder)=="Instance" then folder:FindFirstChild(name) else folder[name]
	return source and require(source)
end

local function freeze(c)
	for _,p in c.crew do
		if c.hides then c.hides:leave(p,true) end
		c.motion:breathe(p,false)
		c.hands:wind(p,false)
		c.hands:cancel(p)
		c.motion:unlink(p)
		p.rejoining=false
		revoke(p)
		if bind(p) then p.hum.WalkSpeed=0 end
	end
	c.hunter:destroy()
	if c.second then c.second:destroy() end
	c.grid:tick(0)
	c.dirty=true
end

local function resetConsent(c)
	c.readyAt=nil
	if c.phase~="Active" or c.paused then
		for _,mate in c.crew do revoke(mate) end
		if c.phase=="Lobby" then c.stores:step(true) end
		-- Do not let an approval waiting for the next heartbeat count
		-- toward a smaller or a newly arrived group.
		for i=#c.pending,1,-1 do
			local action=c.pending[i].action
			local practiceReady=action=="Practice" and c.pending[i].id=="Ready"
			if action=="Return" or practiceReady or (action=="Ready" and c.phase~="Active") then
				table.remove(c.pending,i)
			end
		end
	end
end

local function clearDead(c)
	for key in c.night.kept do
		if string.match(key,"^Fallen%-?%d+$") or string.match(key,"^ReturnDue%-?%d+$") then
			c.night.kept[key]=nil
		end
	end
end

function Session.new(world,signal,practice)
	local c=setmetatable({
		now=0,epoch=0,phase="Lobby",crew={},world=world,rules=Contracts,
		seed=35471,random=Random.new(35471),dirty=true,traceId=0,records={},pending={},
		serial=0,real=0,preparing=false,allowHunter=true,
	},Session)
	Facility.attach(c)
	if world:GetAttribute("Detailed") then
		c.shared=game:GetService("ReplicatedStorage").Blackout
		local rims=require(c.shared.RimSweep)
		c.rattles=require(script.Parent.RattleService).new(c,rims)
	end
	c.floorJoint=RailPath.joint
	c.trace=function(kind,reason)
		c.traceId+=1
		c.records[1+(c.traceId-1)%128]={id=c.traceId,epoch=c.epoch,at=c.now,kind=kind,detail=reason}
	end
	c.emit=function(kind,pos,detail,push)
		if c.preparing then return end
		if kind~="CrawlerStep" and kind~="Clatter" and kind~="Haul" then c.dirty=true end
		if kind=="Act" then
			local act=tonumber(detail)
			if act~=c.crewAct then
				c.crewAct=act
				if world.SetAttribute then world:SetAttribute("ModelAct",act) end
				c:returnCrew(true)
			end
		elseif kind=="Overhead" and c.night and c.night.act==4 and c.night.size>1
			and c.night.tale and not c.night.facts.caged then
			-- Dread mutes Hollis for three seconds after the last heave. Give him the floor then.
			local tale=c.night.tale
			tale.free=math.max(tale.free,c.now+3)
		elseif kind=="Fact" and milestones[detail] or kind=="GlassSeat" or kind=="FanThird"
			or kind=="Buckle" or kind=="CagePin" or kind=="BandRead" or kind=="RunDown" or kind=="KeyFound"
			or kind=="GridCommit" and c.night and c.night.act==6 and c.grid.primary=="L09" then
			c:returnCrew(true)
		end
		signal(nil,kind,pos,detail or "",c.epoch,push)
	end
	c.private=function(p,kind,pos,detail)
		if p.connected and not c.preparing then signal(p.player,kind,pos,detail,c.epoch) end
	end
	c.note=function(p,msg)
		if p.connected and (msg~=p.lastNote or c.real>=(p.nextNote or 0)) then
			p.lastNote=msg p.nextNote=c.real+.55
			signal(p.player,"Note",nil,msg,c.epoch)
		end
	end
	c.noise=function(pos,range,kind,slot,source)
		if c.phase=="Active" and c.allowHunter and not c.preparing and not c.climbing then
			c.hunter:noise(pos,range,kind,slot,source)
			if c.second then c.second:noise(pos,range,kind,slot,source) end
		end
	end
	-- The music goes to the listener who was actually spotted.
	-- Send a short lease, never the hidden destination or enemy position.
	c.alarm=function(p)
		if not p.connected or not p.player or (p.nextAlarm or 0)>c.now then return end
		p.nextAlarm=c.now+.48
		signal(p.player,"Spotted",nil,"",c.epoch)
	end
	c.interrupt=function(p,reason,gripUntil)
		-- Outside the locker first, so a dropped load, a saved pose and a
		-- reconnect all belong to the floor in front of it.
		if c.hides then c.hides:leave(p,true) end
		if reason=="Grabbed" then
			c.lastCaught=p
			if c.night and gripUntil and not p.fatalAt then
				p.fatalAt=gripUntil
				p.fatalCause=p.cause or p.given or "Touched"
				p.fatalPose=p.root and p.root.CFrame or p.lastPose
			end
		end
		c.motion:breathe(p,false)
		c.hands:wind(p,false)
		-- Freeze assistance at the loss of the body, before the next step
		-- can charge rescuers for time without a reachable patient.
		for _,other in c.crew do
			if other.hold and other.hold.target==p then c.hands:cancel(other) end
		end
		c.hands:cancel(p)
		c.motion:unlink(p)
		p.sprint,p.crouch,p.selected=false,false,0
		c.cargo:drop(p,true)
		c.trace("Interrupt",p.slot.." / "..tostring(reason))
	end
	c.onResult=function(receipt)
		local committed,reason=c.checkpoint:settle(receipt)
		if not committed then
			c.receiptPending=true
			c.trace("Settlement",reason or "Check receipt")
		end
		if not receipt.won and c.night then
			-- A cross-server retry can start from the loss screen, before reset.
			clearDead(c)
			c.night:lost()
		end
		freeze(c)
	end
	c.shift=Shift.new(c)
	c.grid=Grid.new(c)
	c.motion=Motion.new(c)
	c.hands=Hands.new(c)
	c.haul=Haul.new(c)
	c.radio=Radio.new(c)
	c.stores=Stores.new(c)
	c.checkpoint=CheckpointStore.new(c)
	c.cargo=Cargo.new(c)
	c.drawers=Drawers.new(c)
	c.hunter=Hunter.new(c)
	c.doors=Doors.new(c)
	c.jobs=Jobs.new(c)
	if world:GetAttribute("Detailed") then
		c.medicine=require(script.Parent.Medical).new(c)
		c.hides=require(script.Parent.Hides).new(c)
	end
	c.practice=practice and practice.new(c)
	-- The long night. Without it this is still the old shift.
	local Night=optional("Night")
	c.night=Night and Night.new(c) or nil
	if c.night then
		c.presence=require(script.Parent.Presence).new(c,signal)
		c.stature=require(script.Parent.Stature)
	end
	c:reset("Lobby")
	return c
end

-- Count connected operators, including a downed teammate who can be
-- revived. Never delete a committed attack because someone disconnected.
function Session:population()
	-- The night has one creature in it, however many come down.
	if self.rig or self.night and not self.second then return end
	if self.phase=="Active" and self:aboard()>=3 and not self.night then
		if not self.second then
			local extra=Hunter.new(self,2)
			self.second=extra
			extra:reset()
			self.hunter.peer,extra.peer=extra,self.hunter
			if extra.director then
				extra.director.nextOffer=self.now+6
				extra.senses.peer,self.hunter.senses.peer=self.hunter,extra
				extra.director.peer,self.hunter.director.peer=self.hunter,extra
				extra.nav.flank=true
			end
			self.dirty=true
		end
	elseif self.second and not (self.second.combat and self.second.combat.strike) then
		self.second:destroy()
		self.second,self.hunter.peer=nil,nil
		if self.hunter.senses then self.hunter.senses.peer=nil self.hunter.director.peer=nil end
		self.dirty=true
	end
end

-- Save a committed grip too, in case everyone leaves before the
-- last second elapses. NightKeep carries short strings between servers.
local function rememberDead(c,p,nightAt)
	local pose=p.fatalPose or p.death.pose
	local at=pose.Position
	local _,yaw=pose:ToOrientation()
	-- A restored death and a disconnected fatal grip have already been counted.
	local kept=c.night.kept
	if not kept["Fallen"..p.userId] then
		-- The next charge teaches the crew earlier. Other deaths, including
		-- ones in the bay before the lever, do not change the lesson.
		local start=c.shift.started
		if start and not c.climbing and c.now<start+c.rules.Launch then
			kept.LiftDeath="1"
		end
		kept.BayDeaths=tostring((tonumber(kept.BayDeaths) or 0)+1)
	end
	kept["Fallen"..p.userId]=string.format("%s %.3f %.3f %.3f %.4f %.17g",
		p.fatalCause or p.cause,at.X,at.Y,at.Z,yaw,nightAt or (c.night.spent+c.now))
	c.checkpoint:mark(c.night:row())
end

local function deathRecord(c,pose,cause,nightAt)
	local death={act=if c.night then c.night.act else 1,pose=pose,at=c.now,cause=cause}
	-- Death effects use server time. Only the return wait crosses servers.
	if nightAt then death.waited=c.night.spent-nightAt end
	return death
end

local function readDeath(c,saved)
	-- Older checkpoints carry only the cause and pose.
	local cause,x,y,z,yaw,stamp=string.match(saved,"^(%a+) (%S+) (%S+) (%S+) (%S+) ?(%S*)$")
	if not (tonumber(x) and tonumber(y) and tonumber(z) and tonumber(yaw)) then return end
	local nightAt=tonumber(stamp)
	if nightAt and not (nightAt>=0 and nightAt<=c.night.spent) then nightAt=nil end
	local pose=CFrame.new(tonumber(x),tonumber(y),tonumber(z))*CFrame.Angles(0,tonumber(yaw),0)
	return pose,cause,nightAt
end

local function restoreDead(c)
	for _,p in c.crew do
		local saved=c.night.kept["Fallen"..p.userId]
		if not saved then continue end
		local pose,cause,nightAt=readDeath(c,saved)
		if pose then
			p.fatalPose=pose
			c:die(p,cause,nightAt)
		end
	end
	-- A late friend may have taken the hook. Keep the original worker's
	-- return running without applying the death to their replacement.
	for key,saved in c.night.kept do
		local id=tonumber(string.match(key,"^Fallen(%-?%d+)$"))
		if not id or c.deaths[id] then continue end
		local pose,cause,nightAt=readDeath(c,saved)
		if pose then c.deaths[id]=deathRecord(c,pose,cause,nightAt) end
	end
end

-- Where somebody who has nowhere to be is put.
local function berth(c,slot)
	local climb=c.climbing and c.night.climb
	return climb and climb:spawn(slot) or c.world.Spawns[tostring(slot)].CFrame
end

function Session:reset(phase)
	local previous=self.phase
	self.readyAt=nil
	self.preparing=true
	self.now=0
	self.lastCaught=nil
	self.quarry=nil
	self.deaths={}
	if previous~="Lost" or phase~="Active" then self.losses,self.afterKill={},nil end
	if self.presence then self.presence:reset(previous=="Lost" and phase=="Active") end
	-- Three cans need three pairs of hands. A smaller crew finds some of the
	-- rack loaded, and has no Three in the light to earn.
	self.lightStamp=if self.rig or (phase=="Active" and self:aboard()<3) then nil else LightStamp.new()
	self.commendations=if self.rig then nil else Commendations.new(self)
	self.paused=nil
	self.recoveryUsed=false
	-- Before any of it. What The Climb has hold of is put back by The Climb.
	if self.night and self.night.down then self.night:down(phase=="Active" and previous=="Lost") end
	self.phase=phase
	if phase=="Active" then self.epoch+=1 end
	self.random=Random.new(self.seed)
	self.pending={}
	self.shift:reset()
	self.grid:reset()
	self.hunter:destroy()
	if self.second then self.second:destroy() self.second=nil self.hunter.peer=nil end
	if self.practice then self.practice:reset() end
	if self.hides then self.hides:reset() end
	self.haul:reset()
	-- The long ride is for whoever has not been down yet, and not for the first night of a
	-- building. Title goes by the same: it has forgotten everything when somebody comes in anew.
	self.firstRide=false
	for _,p in self.crew do
		if phase=="Active" and p.connected and not p.ridden then self.firstRide=true end
	end
	for _,p in self.crew do
		p.practice,p.practiceTin=nil,nil
		revoke(p)
		p.participating=phase=="Active" and p.connected
		if phase=="Active" then p.lastSeq=0 end
		p.lampSeq=nil
		p.terminal=nil p.unclip=nil p.nextSupport=0
		for _,key in stops do p[key]=nil end
		p.belt={} p.selected=0 p.hand=nil p.partial=nil p.hold=nil
		if p.life=="Dead" and bind(p) then Motion.free(p) end
		p.life="Up" p.immuneUntil=0 p.nudgeUntil=0 p.speed=0 p.boosting=false
		p.refuse={} p.sprint=false p.crouch=false
		p.fatalAt,p.fatalCause,p.fatalPose,p.death=nil,nil,nil,nil
		p.hide=nil p.cause=nil p.struggle=nil
		p.waking=nil p.bangAt=nil p.level=nil
		self.motion:freshLungs(p)
		p.airTo=0
		self.hands:freshTorch(p,START_CHARGE)
		if self.night and phase=="Active" then
			-- As long as the doors can stay shut. The landing shortens it, and nearly always does.
			p.cellAt=if not p.ridden then 53 elseif previous=="Lost" then .6 else 1.7
		end
		if phase=="Active" then p.ridden=true end
		p.lastLife=nil p.workRetry=nil p.gripAway=nil p.rejoining=false p.recovery=nil p.vault=nil p.vaultUntil=nil p.railPress=nil
		p.medkit=nil p.selfAidUntil=nil p.selfAidUsed=nil p.nextAlarm=nil
		p.revivedAt=nil p.lastPose=nil p.reload=false p.shoveUntil=0
		p.drag,p.dragToken,p.pulledBy,p.offerFrom,p.nudge=nil,nil,nil,nil,nil
		if bind(p) then
			p.hum.AutoRotate=phase=="Active"
			self:position(p,self.world.Spawns[tostring(p.slot)].CFrame)
		end
	end
	self.cargo:reset()
	self.drawers:reset()
	self.jobs:reset()
	self.doors:reset()
	self.radio:reset()
	self.hunter:reset()
	self:population()
	if self.medicine then self.medicine:reset() end
	for _,p in self.crew do self.stores:equip(p) end
	-- Every load, drawer, machine and body is back in its place. The night now
	-- puts out what is different about it.
	if self.night then
		self.crewAct=self.night.act
		if self.world.SetAttribute then self.world:SetAttribute("ModelAct",self.crewAct) end
		if previous=="Lost" then
			clearDead(self)
			self.checkpoint:mark(self.night:row())
		end
		self.night:stage()
		if phase=="Active" and previous=="Recovery" then
			-- Everybody starts a try at the last of the way up.
			if self.climbing then
				clearDead(self)
			else
				restoreDead(self)
				for id,death in self.deaths do
					if self.night.kept["ReturnDue"..id] then death.due=true end
				end
			end
		end
	end
	self.preparing=false
	self.dirty=true
	self.trace("Phase",phase)
end

local function hook(c,userId,slot)
	local p={userId=userId,slot=slot,session=0,connected=false,ready=false,room="L09",life="Up",speed=0,
		consent=false,lamp=true,airTo=0,immuneUntil=0,shoveUntil=0,nudgeUntil=0,refuse={},sprint=false,crouch=false}
	c.motion:freshLungs(p)
	c.hands:freshTorch(p,START_CHARGE)
	return p
end

function Session:aboard()
	local n=0
	for _,p in self.crew do if p.connected then n+=1 end end
	return n
end

-- Whether somebody without a hook may still get one. As long as there are not four of them down
-- here one is free or is being kept for somebody who has gone, and it is only kept for so long.
Session.Kept=GONE
function Session:vacant()
	return self.night~=nil and self:aboard()<4
end

-- Optional startup path for a previously committed server record. Run
-- before accepting connections. No client supplies a record or seat.
function Session:resume(cell)
	if self.phase~="Lobby" or self.epoch~=0 or next(self.crew) or self.checkpoint.writer~=0
		or self.checkpoint.cell.entry~=nil or type(cell)~="table" then
		return false,"Start with an empty booking"
	end
	local store=CheckpointStore.new(self,cell)
	local ok,reason=store:reopen()
	if not ok then return false,reason end
	self.checkpoint=store
	for slot,saved in cell.entry.hooks do
		if saved.userId~=nil then self.crew[slot]=hook(self,saved.userId,slot) end
	end
	if self.night then self.night:load(cell.entry.night,cell.entry.seed) end
	self:reset(if cell.entry.open then "Recovery" else "Lobby")
	return true
end

function Session:admit(player)
	local p,free
	for i=1,4 do
		local test=self.crew[i]
		if test and test.userId==player.UserId then p=test break end
		-- A missing worker's balance belongs to that hook. This local
		-- rehearsal has no replacement vote, so retain its reservation.
		if not test then free=free or i end
	end
	-- A night is forty minutes long and people's lines go down. Whoever has a hook
	-- in it can always come back, and a late friend can have a free one. Both of
	-- them walk out of the lift.
	local underway=self.night~=nil and (self.phase=="Active" or self.phase=="Recovery" or self.phase=="Lost")
	if p and (p.connected or (self.phase=="Active" and not p.participating and not underway)) then return nil end
	if not p then
		local instead
		if not free and underway then
			for i=1,4 do
				local q=self.crew[i]
				if not q.connected and self.real-(q.leftAt or 0)>=GONE and (not instead or (q.leftAt or 0)<(instead.leftAt or 0)) then instead=q end
			end
			free=instead and instead.slot
		end
		if not free or self.receiptPending or (self.phase=="Active" or self.phase=="Recovery") and not underway then return nil end
		if underway and not self.checkpoint:enroll(free,player.UserId,instead and instead.userId) then return nil end
		-- A grip can outlast the hook while the night stands still. Count it against its owner now.
		if instead and instead.fatalAt then self:die(instead) end
		p=hook(self,player.UserId,free)
		if underway then p.cellAt=self.now end
		self.stores:equip(p)
		self.crew[free]=p
	end
	resetConsent(self)
	p.connected,p.player,p.name=true,player,player.DisplayName
	p.root,p.hum=nil,nil
	p.session+=1 p.lastSeq=0 p.ready=false p.lampSeq=nil
	p.aim=Vector3.new(0,0,-1)
	p.allowance,p.limitAt=15,self.real
	p.haulCredit,p.haulAt=PULLS,self.real
	p.powerCredit,p.powerAt=2,self.real
	p.tokens,p.pingAt=2,self.now
	p.rejoining=self.phase=="Active"
	-- Into a night that is going on there is no ride. For any other they have it before them.
	p.ridden=self.phase=="Active"
	p.stirred=self.real
	if underway then
		p.participating=true
		local death=self.deaths[p.userId]
		if death then
			p.life,p.death,p.cause,p.lamp="Dead",death,death.cause,false
			p.lastPose=death.pose
		end
	end
	self.dirty=true
	return p
end

function Session:position(p,cf)
	p.railPress=nil
	local root=p.root
	root.AssemblyLinearVelocity=Vector3.zero
	root.AssemblyAngularVelocity=Vector3.zero
	root.CFrame=cf
	p.aim=cf.LookVector
	p.room=self.roomAt(cf.Position)
	p.lastPose,p.stoodAt=cf,cf
	Guard.place(self,p)
end

-- A step, or a turn of the head. Everything they press says so as well. The night
-- needs to know who is only standing there because nobody is holding the mouse.
local function stir(c,p)
	local cf,was=p.root.CFrame,p.stoodAt
	if was and (was.Position-cf.Position).Magnitude<.6 and was.LookVector:Dot(cf.LookVector)>.998 then return end
	p.stoodAt,p.stirred=cf,c.real
end

-- Death belongs to the operator, not to a character instance or a hook.
local function weigh(c)
	local wheel=c.night and c.night.wheel
	if wheel and wheel.weigh then wheel:weigh() end
end

function Session:die(p,cause,nightAt)
	if self.phase~="Active" or self.crew[p.slot]~=p or p.death then return false end
	local pose=p.fatalPose or (p.root and p.root.CFrame) or p.lastPose or berth(self,p.slot)
	local death=deathRecord(self,pose,cause or p.fatalCause or p.cause or "Touched",nightAt)
	self.deaths[p.userId]=death
	-- Keep the first lost shift mark even when the next act clears Fallen.
	if self.night and not self.night.kept.MedicalMark then
		self.night.kept.MedicalMark=tostring(p.slot)
	end
	p.death,p.life,p.cause=death,"Dead",death.cause
	if self.night and self.radio then self.radio.pings[tostring(p.slot)]=nil end
	if not p.fatalAt and bind(p) then self.interrupt(p,"Death") end
	p.fatalAt,p.fatalCause,p.fatalPose,p.struggle=nil,nil,nil,nil
	p.selfAidUntil,p.waking,p.lamp,p.speed=nil,nil,false,0
	p.lastPose=pose
	self.lastCaught=p
	if bind(p) then
		p.hum.WalkSpeed,p.hum.AutoRotate=0,false
		p.root.Anchored=true
		self:position(p,pose)
		p.root.Parent:SetAttribute("Condition","Dead")
	end
	if self.night and self.checkpoint then rememberDead(self,p,nightAt) end
	weigh(self)
	self.emit("Death",pose.Position,tostring(p.slot))
	self.trace("Death",p.slot.." / "..death.cause)
	return true
end

-- Everybody there is, on their feet and with nothing in their hands, for The Climb.
-- Whoever died in the quiet part is not left behind in it. It says nothing itself.
function Session:muster()
	local quiet,back=self.preparing,{}
	self.preparing=true
	self.deaths={}
	clearDead(self)
	local combat=self.hunter.combat
	if combat then combat.strike=nil end
	for slot,p in self.crew do
		if p.life=="Dead" then table.insert(back,slot) else self.interrupt(p,"Climb") end
		if p.death and bind(p) then
			Motion.free(p)
			p.hum.AutoRotate=true
		end
		p.life,p.death,p.cause,p.lastLife="Up",nil,nil,nil
		p.fatalAt,p.fatalCause,p.fatalPose,p.struggle=nil,nil,nil,nil
		p.selfAidUntil,p.waking,p.gripAway,p.vault,p.lastPose=nil,nil,nil,nil,nil
		p.speed,p.immuneUntil=0,self.now
		self.motion:freshLungs(p)
		self.hands:freshTorch(p,1)
		p.cellAt,p.airAt,p.windAt,p.airTo=self.now,self.now,self.now,0
		if bind(p) then p.root.Parent:SetAttribute("Condition","Up") end
	end
	self.preparing=quiet
	for _,slot in back do self.emit("BackOnShift",self.car.Position,tostring(slot)) end
end

-- Progress belongs only to the people already dead when it happened. Everybody else is
-- back when Returns says, and nothing it does can make that later. how is true for
-- progress, and "Halt" from The Climb at the stuck floor.
function Session:returnCrew(how)
	if not self.night or self.phase~="Active" or not next(self.deaths) then return end
	if self.climbing and how==true then return end
	local due=false
	local earned=false
	for id,death in self.deaths do
		local back=Returns.time(self,death)
		if death.back~=back then death.back,self.dirty=back,true end
		if not death.due and (how or type(back)=="number" and self.now>=back-1e-6) then
			-- It is theirs, even across a transfer.
			self.night.kept["ReturnDue"..id]="1"
			earned=true
			death.due=true
		end
		if death.due then due=true end
	end
	if earned then self.checkpoint:mark(self.night:row()) end
	if not due or not Returns.anybody(self) then return end
	for id,death in self.deaths do
		if not death.due then continue end
		self.deaths[id]=nil
		self.night.kept["Fallen"..id]=nil
		self.night.kept["ReturnDue"..id]=nil
	end
	for _,p in self.crew do
		if not p.death or not p.death.due then continue end
		p.life,p.death,p.cause,p.lastLife="Up",nil,nil,nil
		p.stirred,p.lastPose,p.immuneUntil=self.real,nil,self.now+Returns.Safe
		self.motion:freshLungs(p)
		self.hands:freshTorch(p,START_CHARGE)
		p.cellAt,p.airAt,p.windAt=self.now,self.now,self.now
		local at=self.car.Position
		if bind(p) then
			Motion.free(p)
			p.hum.AutoRotate=true
			self:position(p,Returns.place(self,p))
			p.root.Parent:SetAttribute("Condition","Up")
			at=p.root.CFrame.Position
		elseif p.connected then
			-- Still between two bodies. The next one goes where this one would have gone.
			p.lastPose=Returns.place(self,p)
		end
		self.emit("BackOnShift",at,tostring(p.slot))
	end
	weigh(self)
	self.checkpoint:mark(self.night:row())
end

function Session:wake(p,cf,seconds)
	if p.death or p.fatalAt then return false end
	if not bind(p) then return false end
	self.interrupt(p,"Wake")
	p.life,p.partial,p.selfAidUntil,p.struggle,p.gripAway="Up",nil,nil,nil,nil
	p.speed,p.vault,p.nudge=0,nil,nil
	p.waking,p.stirred=self.now+seconds,self.real
	p.immuneUntil=math.max(p.immuneUntil or 0,p.waking)
	p.hum.WalkSpeed=0
	self:position(p,cf)
	self.motion:freshLungs(p)
	p.airAt,p.windAt,p.airTo=self.now,self.now,0
	self.trace("Wake",p.slot.." / "..p.room)
	self.dirty=true
	return true
end

function Session:attach(p,root,hum)
	if self.practice and p.practice then self.practice:leave(p,false) end
	if self.hides then self.hides:leave(p,true) end
	p.gripAway=nil
	p.root,p.hum,p.stirred=root,hum,self.real
	hum.WalkSpeed=0
	hum.AutoRotate=self.phase=="Active"
	hum.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
	hum.JumpPower=0
	hum.JumpHeight=0
	-- The steel stays up through the result. A replacement body belongs
	-- with the others until the lobby takes them back down.
	local climb=self.night and (self.night.climb or self.night.climbed)
	local above=self.phase=="Won" and climb and climb.shell
	local keep=above or self.phase=="Active" and (not self.climbing or p.death)
	local cf=if keep and p.lastPose then p.lastPose else berth(self,p.slot)
	-- Back into the car, with a moment to see what they have come back to.
	if self.climbing and not p.death then p.immuneUntil=self.now+1.5 end
	self:position(p,cf)
	p.lastLife=nil
	if p.death then root.Anchored,hum.AutoRotate=true,false end
	self.trace("Spawn",tostring(p.slot))
	self.dirty=true
end

local function rememberFloor(c,p)
	if not p.root or not p.root.Parent or p.vault or p.hide then return end
	local below=workspace:Raycast(p.root.Position+Vector3.yAxis*.1,-Vector3.yAxis*5.7,c.rays)
	if below and below.Normal.Y>=.75 and p.root.Position.Y-below.Position.Y>1 then
		p.lastPose=p.root.CFrame
	end
end

local function suspend(c)
	if c.paused then return end
	-- A line can go down twice in forty minutes, and so can a character.
	if c.night or not c.recoveryUsed then c.paused=c.real+GRACE c.recoveryUsed=true
	else c.paused=c.real end
	-- Nothing is left turning in somebody's hands while nobody is here.
	for _,p in c.crew do c.haul:drop(p) end
	resetConsent(c)
	c.dirty=true
end

-- Nobody is on their feet. The old shift stops for whoever has gone. In a night
-- the ones left on the floor wake up somewhere or go back to the lift, so it only
-- stops for a person who is still here and between two bodies.
local function stranded(c)
	if c.standing()>0 then return false end
	if not c.night then return true end
	local here=false
	for _,q in c.crew do
		if not q.connected then continue end
		here=true
		if q.life=="Up" then return true end
	end
	return not here
end

function Session:detach(p,leaving)
	if not p.connected then return end
	local wasUp=p.life=="Up"
	Guard.sample(self,p)
	if self.practice and p.practice then self.practice:leave(p,false) end
	rememberFloor(self,p)
	p.vault=nil
	self.interrupt(p,if leaving then "Disconnect" else "Reset")
	-- A release can precede its replacement by less than one simulation step.
	if self.shift.signed[p.slot] then
		self.shift.signed[p.slot]=nil
		self.shift.departure=nil
	end
	p.root,p.hum=nil,nil
	p.ready=false
	self.cargo:withdraw(p.slot)
	self.stores:leave(p)
	-- Re-evaluate outstanding calls, pins and proposals while the old body
	-- is absent. Never rewind a transfer already accepted.
	self.grid:tick(0)
	if leaving then
		if self.night and self.phase=="Lobby" then
			self.crew[p.slot]=nil
		else
			resetConsent(self)
		end
		p.leftAt=self.real
		p.connected=false
		p.player=nil
	else
		p.rejoining=self.phase=="Active"
		p.session+=1 p.lastSeq=0 p.lampSeq=nil
	end
	self.dirty=true
	if self.phase=="Active" then
		p.gripAway=p.life=="Grabbed" or nil
		if self.night and p.fatalAt and p.fatalPose then rememberDead(self,p) end
		local empty=true
		for _,q in self.crew do if q.connected then empty=false break end end
		if empty or (wasUp and stranded(self)) then suspend(self) end
	elseif leaving and self.night and self.phase=="Won" and self:aboard()==0 then
		-- Nobody is left to turn the page for the next crew.
		self:depart(p)
	end
end

-- Nobody in a night is sent to a page for having waited. If somebody on the floor is
-- waiting too, whoever has not come back is not coming. If nobody is, nothing has
-- moved and nothing is lost, so it can stand still for as long as the building does.
local function overdue(c)
	local waiting=false
	for _,p in c.crew do if bind(p) and not p.rejoining then waiting=true end end
	if not waiting then c.paused=c.real+GRACE return end
	c.paused=nil
	c.night:giveUp()
	for _,p in c.crew do revoke(p) end
	c.dirty=true
end

function Session:recover()
	self.paused=nil
	self.phase="Recovery"
	self.trace("Recovery","Unresolved entry")
	freeze(self)
end

function Session:depart(p)
	self.readyAt=nil
	if self.phase=="Won" or self.phase=="Lost" then
		local again=self.phase=="Lost"
		if self.receiptPending then
			local confirmed,reason=self.checkpoint:settle(self.shift.receipt)
			if not confirmed then p.ready=false return false,reason end
			self.receiptPending=nil
		end
		local ok,reason=self.checkpoint:restore()
		if not ok then p.ready=false return false,reason end
		if again then
			-- The same press that turned the page starts the next attempt.
			-- It is still an ordinary launch: the pockets of the settled
			-- entry, a new epoch and one revision. Only the bay is skipped.
			self.phase="Lobby"
			ok,reason=self.checkpoint:launch()
			if ok then
				self:reset("Active")
				self.emit("Start",self.car.Position,"L09")
				return true
			end
		end
		if self.night and not again then
			for slot,mate in self.crew do
				if not mate.connected then self.crew[slot]=nil end
			end
		end
		self:reset("Lobby")
		return ok,reason
	end
	local start=if self.phase=="Recovery" then self.checkpoint.retry else self.checkpoint.launch
	local ok,reason=start(self.checkpoint)
	if not ok then p.ready=false return false,reason end
	self:reset("Active")
	self.emit("Start",self.car.Position,"L09")
	return true
end

local function ballot(self,p)
	local here,votes=0,0
	for _,q in self.crew do
		if q.connected then
			here+=1
			if q.ready and (self.phase=="Won" or bind(q)) then
				votes+=1
				p=p or q
			end
		end
	end
	if votes==0 then self.readyAt=nil return true end
	if votes==here then return self:depart(p) end
	if self.night then
		-- Nor does one who has gone from the keys keep the others out of a night they came back for.
		self.readyAt=self.readyAt or self.real+30
		if self.real>=self.readyAt and votes*2>=here then return self:depart(p) end
	end
	return true
end

function Session:ready(p)
	if not bind(p) then return false end
	if self.phase=="Active" then
		p.rejoining=false
		return true
	end
	p.ballot+=1
	p.ready=not p.ready
	if self.phase=="Lobby" then self.stores:step(true) end
	return ballot(self,p)
end

local function validNumber(n)
	return type(n)=="number" and n==n and math.abs(n)<1e10
end

-- Validate and queue a bounded set of already-decoded scalar values. Never
-- enqueue client tables, arbitrary vectors, timestamps, instances or prices.
function Session:enqueue(p,x)
	if not bind(p) or type(x)~="table" or x.epoch~=self.epoch or x.session~=p.session
		or not validNumber(x.seq) or x.seq%1~=0 or x.seq<=p.lastSeq or x.seq>p.lastSeq+10000 then return end
	p.stirred=self.real
	if type(x.action)~="string" or #x.action>18 then return end
	if x.id~=nil and (type(x.id)~="string" or #x.id>48) then return end
	if x.value~=nil and (type(x.value)~="string" or #x.value>16) then return end
	if x.revision~=nil and (not validNumber(x.revision) or x.revision%1~=0) then return end
	if typeof(x.aim)~="Vector3" or not (x.aim.Magnitude>.98 and x.aim.Magnitude<1.02) then return end
	p.lastSeq=x.seq
	if x.action=="Haul" then
		-- A hand on a drawer says that it is there four times a second. That is kept apart,
		-- so it can neither crowd out the other verbs nor be crowded out by them.
		p.haulCredit=math.min(PULLS,(p.haulCredit or PULLS)+(self.real-(p.haulAt or self.real))*PULL_RATE)
		p.haulAt=self.real
		if p.haulCredit<1 or #self.pending>=80 then return end
		p.haulCredit-=1
		table.insert(self.pending,{p=p,epoch=x.epoch,session=x.session,seq=x.seq,action="Haul",id=x.id or "",
			value=x.value or "",aim=x.aim.Unit,at=self.real,phase=self.phase})
		return
	end
	local unclip=x.action=="Drag" and x.value=="Unclip"
	if unclip then
		if not p.drag or x.id~="Crew"..p.drag or not x.revision or x.revision~=p.dragToken then return end
	elseif x.action=="Drag" and (p.drag or (x.value or "")~="") then return end
	p.allowance=math.min(15,p.allowance+(self.real-p.limitAt)*15)
	p.limitAt=self.real
	local capped=p.allowance<1 or #self.pending>=80
	local key="terminal"
	if capped then
		-- Keep one final stop per channel. Resolve it in sequence after an already
		-- queued press, even if the last token was spent starting that press.
		if unclip then key="unclip"
		elseif stops[x.action] and x.id=="Off" then key=stops[x.action]
		elseif x.action~="Cancel" and x.action~="Release" then return end
		local old=p[key]
		if old and old.session==x.session then
			if unclip then return end
			if x.action=="Cancel" or old.action=="Cancel" or old.id~=(x.id or "") then
				old.action=if x.action=="Cancel" or old.action=="Cancel" then "Cancel" else "Release"
				old.id=""
			end
			old.seq=x.seq
			return
		end
	else p.allowance-=1 end
	if x.action=="Power" then
		p.powerCredit=math.min(2,p.powerCredit+(self.real-p.powerAt)*2)
		p.powerAt=self.real
		if p.powerCredit<1 then return end
		p.powerCredit-=1
	end
	local request={p=p,epoch=x.epoch,session=x.session,seq=x.seq,action=x.action,id=x.id or "",
		value=x.value or "",revision=x.revision,aim=x.aim.Unit,at=self.real,phase=self.phase}
	-- Bind crew contact to the body present when the request arrived.
	-- A same-hook reconnect can otherwise inherit a queued rescue.
	if x.action=="Use" or x.action=="Action" or (x.action=="Drag" and not unclip) then
		local hook=tonumber(request.id:match("^Crew([1-4])$"))
		if hook then
			local q=self.crew[hook]
			if not q or not bind(q) then return end
			request.target,request.body,request.targetSession=q,q.root,q.session
		end
	end
	if capped then p[key]=request end
	table.insert(self.pending,request)
end

function Session:dispatch(x)
	local p,a,id=x.p,x.action,x.id
	if not bind(p) or self.epoch~=x.epoch or p.session~=x.session or self.phase~=x.phase then return end
	if x.target and (x.target.root~=x.body or x.target.session~=x.targetSession) then
		return false,"Crew changed / aim again"
	end
	if Guard.reject(p,a) then
		if (a=="Take" or a=="Use" or a=="Action") and self.hands:later(p,a,id,x.revision,x.value) then
			p.aim=x.aim
			return true
		end
		return false,"Position adjusted"
	end
	if a=="Ready" or a=="Return" or (a=="Practice" and id=="Ready") then
		local choice,ballot=Contracts.approval(p,a,id,nil,nil)
		if x.revision~=ballot or x.value~=choice then return false,"Vote changed  /  Check again" end
	end
	if a=="Landed" and self.phase=="Active" and self.night then
		if p.cellAt>self.now then p.cellAt=self.now self.dirty=true end
		return true
	end
	p.aim=x.aim
	if a=="Ready" and not p.practice then return self:ready(p) end
	if self.phase=="Active" and self.night then
		if a=="DeadSet" and self.night.deadset then return self.night.deadset:press(p,id) end
		if p.death or p.fatalAt or a=="Struggle" then return false end
		if x.target and (x.target.death or x.target.fatalAt) then return false end
		if a=="Action" and self.hunter.mode=="Grip" and not p.hand and not p.belt[p.selected] then return false end
	end
	if a=="Practice" and self.practice and self.phase=="Lobby" then
		if id=="Ready" then
			-- Two taps sent from the bay must never toggle a counter vote.
			if not p.practice or p.ready then return false end
			self.practice:leave(p,true)
			return self:ready(p)
		end
		local ok,reason=self.practice:dispatch(p,id,x.value,x.revision)
		if ok and (id=="Enter" or id=="Exit") then revoke(p) end
		return ok,reason
	end
	if p.practice then return false end
	if a=="Return" and self.phase=="Active" and self.paused and not p.rejoining then
		p.ballot+=1
		p.ready=not p.ready
		return true
	end
	if a=="Buy" then
		if x.revision~=p.ballot then return false,"Tray changed  /  Check again" end
		return self.stores:buy(p,id)
	end
	if a=="ReturnKit" or a=="QuitLine" then return self.stores:cancel(p,a,id,x.value,x.revision) end
	if a=="Consent" and self.phase=="Lobby" then return self.hands:dispatch(p,a,id) end
	if self.phase~="Active" or self.paused or p.rejoining then return false end
	if a=="Lamp" then p.lampSeq=x.seq end
	if a=="Ping" then return self.radio:send(p,id,if x.value=="" then nil else x.value) end
	if a=="Acknowledge" then return self.radio:answer(p,id,x.revision) end
	return self.hands:dispatch(p,a,id,x.value,x.revision)
end

function Session:process()
	if #self.pending==0 then return end
	local requests=self.pending
	self.pending={}
	for _,p in self.crew do
		p.terminal=nil p.unclip=nil
		for _,key in stops do p[key]=nil end
	end
	local last=if self.phase=="Lobby" then self.stores.cursor else self.grid.caller
	-- Only resolve competing first intents in rotating order. Within each slot
	-- never move a release ahead of the press which created it.
	table.sort(requests,function(a,b)
		if a.p.slot==b.p.slot then return a.seq<b.seq end
		if a.p.slot==last then return false end
		if b.p.slot==last then return true end
		if a.at~=b.at then return a.at<b.at end
		return (a.p.slot-last-1)%4 < (b.p.slot-last-1)%4
	end)
	for _,x in requests do
		local before=x.p.hold or x.p.ahead
		local _,msg=self:dispatch(x)
		-- Two presses on the same thing can both be on their way back.
		local grip=x.p.hold or x.p.ahead
		if grip and grip~=before then
			grip.seq=x.seq
			if grip==x.p.ahead then grip.aim=x.aim end
		end
		if msg then self.note(x.p,msg) end
		-- Handles carry their own movement. State has nothing to add to it.
		if x.action~="Haul" then self.dirty=true end
	end
end

function Session:advance(dt,beforeEdge,finish)
	local wasLive=self.grid.primary=="L09"
	-- Nothing in the building goes on without them.
	local climbing=self.climbing
	if beforeEdge and dt>1e-5 then
		-- Sweep the old aperture up to its last instant. Retain ten
		-- microseconds for the new state, including an exact-boundary hit.
		-- A 15 Hz update must not close a shutter over an earlier impact.
		self.now=finish-1e-5
		self.cargo.throws:tick()
	end
	self.now=finish
	for slot=1,4 do
		local p=self.crew[slot]
		if not p or p.death or not bind(p) then continue end
		local pos=p.root.Position
		p.room=self.roomAt(pos)
		if p.waking and self.now>=p.waking then p.waking=nil self.dirty=true end
		if self.now>=(p.nextSupport or 0) then
			rememberFloor(self,p)
			p.nextSupport=self.now+.16
			stir(self,p)
		end
		self.motion:body(p)
		self.hands:light(p)
		self.hands:step(p)
	end
	if not climbing then
		self.grid:tick(dt)
		self.doors:tick(dt)
	end
	for _,p in self.crew do
		if p.hold and p.hold.kind=="Work" then self.hands:step(p) end
	end
	if not climbing then weigh(self) end
	self.haul:tick(dt)
	if not climbing then
		self.jobs:tick(dt)
		self.drawers:tick()
	end
	self.cargo:tick(dt)
	self.radio:tick()
	if not climbing then self:population() end
	if climbing then
		-- The Climb tells it what to do, and steps it.
		self.quarry=nil
	elseif self.allowHunter then
		self.hunter:tick(dt)
		if self.second then self.second:tick(dt) end
		-- Whoever he is after has to know it at once, and when it is over.
		local quarry=self.hunter.quarry and self.hunter:quarry()
		if quarry~=self.quarry then self.quarry,self.dirty=quarry,true end
	elseif self.hunter.mode=="Grip" then
		-- Disabling patrol cannot cancel a committed catch.
		self.hunter.combat:update()
	end
	if self.night then
		self.night:tick(dt)
		if self.allowHunter and not climbing then
			self.stature.step(self)
			self.presence:step()
		end
	end
	if self.medicine and not climbing then self.medicine:step() end
	-- A ward can free a missing victim exactly at the grip deadline.
	-- With nobody else standing, allow the rescued slot time to reconnect.
	for _,p in self.crew do
		if p.gripAway and p.life~="Grabbed" then
			p.gripAway=nil
			if p.life=="Up" and stranded(self) and self.now<self.rules.Deadline then suspend(self) return end
		end
	end
	-- A manifest with no living passengers cannot depart. Use the same
	-- checkpoint and automatic lift return as a normal failed attempt.
	if self.night and next(self.deaths) and self:aboard()>0 then
		local alive,loading=false,false
		for _,p in self.crew do
			if not self.climbing and p.connected and p.life=="Up" and (p.rejoining or not bind(p)) then
				loading=true
				continue
			end
			if p.fatalAt or p.connected and p.life~="Dead" then alive=true break end
		end
		-- The last helmet can go dark after its friend started loading.
		if not alive and loading and not self.night:deserted() then suspend(self) return end
		if not alive then self.shift:settle(false,"Crew down",self.shift:manifest()) return end
		self:returnCrew(false)
	end
	self.shift:step(wasLive)
end

local function motionStep(c,dt)
	for _,p in c.crew do if not p.practice and not p.death then c.motion:step(p,dt) end end
	for _,p in c.crew do Guard.commit(c,p) end
end

-- Repeated frame additions can put the same contact a few floating-point
-- units either side of a transfer. Resolve that tie once for every service.
local CONTACT_EPSILON=Shift.ContactEpsilon
local function frame(self,dt)
	-- An acknowledgment queued within the original grace period counts,
	-- even on a long frame. A second absence has no grace on entry.
	local expired=self.paused and self.real>=self.paused
	self.real+=dt
	for _,p in self.crew do Guard.sample(self,p) end
	local suspended=self.paused~=nil
	if self.phase=="Lobby" then self.stores:step(false) end
	self:process()
	if self.readyAt then ballot(self,nil) end
	-- The last of them can go home while the receipt is still being written. Whoever is at the
	-- door by now gets a night of his own.
	if self.phase=="Won" and self.night and next(self.crew) and self:aboard()==0 then self:depart({}) end
	if self.paused then
		local restored,here,votes,back=false,0,0,0
		for _,p in self.crew do
			if not p.connected then continue end
			here+=1
			if bind(p) and not p.rejoining then
				back+=1
				if p.life=="Up" then restored=true end
				if p.ready then votes+=1 end
			end
		end
		-- Everybody there is to wait for is here, on their feet or not. In a night
		-- there is always something that happens next.
		if self.night and here>0 and back==here then restored=true end
		if restored and (self.night or not expired) then
			self.paused=nil
			for _,p in self.crew do revoke(p) end
			self.dirty=true
		elseif self.night and self.real>=self.paused then overdue(self)
		elseif self.real>=self.paused or (here>0 and here==votes) then
			self:recover()
		end
	end
	if self.phase=="Lobby" and self.practice then self.practice:step(dt) end
	if self.phase~="Active" or self.paused or suspended or dt<=0 then
		motionStep(self,if suspended then 0 else dt)
		return
	end
	-- The Climb goes by in tenths of a second. No step of it is longer than Slice, and a
	-- frame longer than Hitch is a machine catching its breath and does not count. Once the
	-- lift has left them there, the end of the shift is the Climb's to say as well.
	local deadline=if self.climbing then math.huge else self.rules.Deadline
	local finish=math.min(self.now+(if self.climbing then math.min(dt,self.night.climb.Hitch) else dt),deadline)
	-- A clock cut can settle a hold or a transfer, but it cannot supply
	-- another sample of the crew's movement or display an earlier warning.
	self.frameDt,self.frameEnd=dt,finish
	while self.now<finish and self.phase=="Active" and not self.paused do
		local nextAt=finish
		local function cut(t)
			if not t or t<=self.now then return end
			if t<nextAt-CONTACT_EPSILON then
				nextAt=t
			elseif t<=nextAt+CONTACT_EPSILON then
				-- Include both legs of a tie, never run past shift expiry.
				nextAt=math.min(deadline,math.max(t,nextAt))
			end
		end
		if self.climbing then cut(self.now+self.night.climb.Slice) end
		local edge
		if self.cargo.throws and #self.cargo.throws.shots>0 then
			edge=self.doors:nextEdge()
			cut(edge)
		end
		if self.grid.pending then cut(self.grid.pending.at) end
		local function contact(combat)
			if combat and combat.strike then cut(combat.strike.gripUntil) end
			if combat and combat.pending then
				for _,hit in combat.pending do cut(hit.at) end
			end
		end
		contact(self.hunter.combat)
		if self.second then contact(self.second.combat) end
		for _,p in self.crew do
			if p.hold then cut(p.hold.finish) end
			cut(p.selfAidUntil)
			cut(p.waking)
		end
		-- Finish an on-time handoff before returning its load. A later
		-- completion must observe the return even across a long frame.
		for _,item in self.cargo.records or {} do cut(item.recallAt) end
		if self.shift.started then
			cut(self.shift.started+self.rules.FinaleDark)
			cut(self.shift.started+self.rules.Launch)
		end
		cut(self.shift.departure)
		cut(deadline)
		-- A strap only moves through the current interval. The manifest
		-- must see the patient at the charge boundary before any later pull.
		local interval=nextAt-self.now
		motionStep(self,interval)
		local climbing=self.climbing
		self:advance(interval,edge and math.abs(edge-nextAt)<=CONTACT_EPSILON,nextAt)
		-- A long frame can cross the end of the quiet ride.
		if not climbing and self.climbing then
			finish=math.min(finish,self.now+self.night.climb.Hitch)
			self.frameEnd=finish
		end
	end
	self.frameDt,self.frameEnd=nil,nil
end
function Session:step(dt)
	frame(self,dt)
	-- Nothing above moves once everybody is down. The lift still goes back up.
	if self.night then self.night:pulse() end
end

-- An edge needs a millisecond, not a full double.
local function mark(n)
	return math.round(n*1000)/1000
end

function Session:snapshot()
	self.serial+=1
	local roster={}
	for i,p in self.crew do
		local h=p.hold
		roster[tostring(i)]={
			slot=i,session=p.session,userId=p.userId,name=p.name,connected=p.connected,ready=p.ready,
			ballot=if self.phase~="Active" or self.paused then p.ballot else nil,
			practice=p.practice,practiceTin=p.practiceTin,
			life=p.life,medkit=p.medkit,selfAidUntil=p.selfAidUntil,selfAidUsed=p.selfAidUsed,hand=p.hand,belt={p.belt[1] or "",p.belt[2] or ""},selected=p.selected,
			room=p.room,consent=p.consent,lamp=p.lamp,lampSeq=p.lampSeq,sprint=p.sprint,crouch=p.crouch,
			breath=p.breath,air=mark(p.air),airAt=mark(p.airAt),airTo=mark(p.airTo),winded=p.winded,
			wind=mark(p.legs.wind),windAt=mark(p.legs.at),gait=p.legs.gait,push=p.push,
			cell=mark(p.cell),cellAt=mark(p.cellAt),winding=p.winding,torch=p.torch,hide=p.hide,
			struggle=if not self.night and p.life=="Grabbed" then p.struggle else nil,
			fatalAt=p.fatalAt,death=p.death,hunted=self.quarry==i,
			credits=self.stores.hooks[i].credits,charges=p.charges,scanAt=p.scanAt,
			waking=p.waking,cause=if p.waking or p.death then p.cause else nil,level=p.level,
			hold=if h then {id=h.id,seq=if h.kind~="Haul" then h.seq else nil,start=h.start,finish=h.finish,haul=if h.kind=="Haul" then true else nil,
				revive=if h.kind=="Revive" then h.target.slot else nil,medkit=h.medkit} else nil,aboard=self.inCar(p),
			offerToken=p.offerFrom and p.offerFrom.token,
			offerFrom=p.offerFrom and p.offerFrom.p.slot,drag=p.drag,dragToken=p.dragToken,pulledBy=p.pulledBy,
			boostUntil=p.boostUntil,shoveUntil=p.shoveUntil,immuneUntil=p.immuneUntil,rejoining=p.rejoining,
		}
	end
	return {phase=self.phase,epoch=self.epoch,now=self.now,deadline=self.rules.Deadline,serial=self.serial,
		readyIn=if self.phase=="Lobby" and self.readyAt then math.max(0,math.ceil(self.readyAt-self.real-1e-6)) else false,
		practice=self.phase=="Lobby" and self.practice and self.practice:snapshot() or nil,
		counter=self.stores:counter(),
		rig=self.rig,crew=roster,receiptPending=self.receiptPending==true,grid=self.grid:snapshot(),doors=self.doors:snapshot(),cargo=self.cargo:snapshot(),
		jobs=self.jobs:snapshot(),hunter=self.hunter:snapshot(),hunter2=if self.second then self.second:snapshot() else false,lift=self.shift:snapshot(),receipt=self.shift.receipt,
		lightStamp=self.lightStamp and self.lightStamp:card(self.now),
		night=if self.night then self.night:snapshot() else nil,
		pings=self.radio.pings,paused=if self.paused then math.max(0,math.ceil(self.paused-self.real-1e-6)) else false}
end
return Session
