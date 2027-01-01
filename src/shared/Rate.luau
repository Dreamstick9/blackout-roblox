--!nonstrict
-- One floor per night, and the whole crew shares it, even when split up. Whatever is
-- made certain asks for it first, and then has it to itself. One scene at a time, four
-- quiet seconds before it, and nobody has two within fifty seconds.
--
--   local at,why=rate:may(ctx,p,"Feet",{seconds=7})
--   at     server time (ctx.now) at which it may begin. Until seconds after that
--          nothing else is dealt. Asked again it gives the same time, so whoever asks
--          every tick may simply go on asking: begin once ctx.now>=at
--   why    "early" the first 90 seconds of the night. "busy" something else has it.
--          "near" he is too close to be only imagined. "chase" he is after somebody.
--          "soon" this one had something less than fifty seconds ago. "talk" somebody
--          is telling the story. "gone" p is dead, away, hidden or not there any more
--   o      seconds=3, quiet=4, near=45 (studs from him to p, and to whoever else is in
--          that room. false where it is really him), every=50, early=90 (seconds of
--          the night before it), talk=true for something that is only seen and does not
--          have to wait until a speaker has finished, shared=true for everybody in that
--          room. kind="Still" is what clients are told, and with Still they are quiet as
--          long as it lasts. kind=false tells them nothing
--   rate:holds("Feet")   still theirs? In the quiet seconds it is lost if he comes near,
--                        if p goes, or if a line of the story begins. Then ask again
--   rate:over("Feet")    given back early
--   rate:rim(ctx)        act 2: true once a night, from third1 on
--   rate:start(ctx)      the lift motor. Rate only ends it, five seconds later
--
-- A room's own moment (offer in Moment_L0x) is asked for every tick, played as soon as
-- it is ready and the floor is free, once a night in each room, and never blank. offer
-- may say near, quiet, every, early, talk and shared in its row as well. What the dealer has
-- of its own are small noises, and one in three of them is nothing at all.
--
-- Nothing here writes to a machine, the grid, or a hunter. A real sighting
-- in the steel is information and never depends on a cosmetic draw.
local Rate={}
Rate.__index=Rate
local STILL=4
local NEAR,EVERY,LEAST,EARLY=45,50,25,90
-- Even in different rooms the crew gets a pause between scenes. The dealer's
-- small noises do not take it. Presence counts steps only once they are heard.
local big={Rail=true,Wheel=true,Open=true,Motor=true,Hats=true,Apart=true,LastBoot=true,Ahead=true}
-- The wheel by itself: once round, how long it goes on, how long the room has been empty,
-- how near somebody has to be to hear it, and how often in a night.
local PERIOD,CREEP,EMPTY,EARSHOT,TWICE=15,24,60,50,2
-- And behind whoever is on the way out, once the lamps are down: how far from it they have to
-- be by then, and how long it is quiet before it. A walk takes nobody far in that time.
local OFF,BRIEF=14,.8
-- After a death nothing is played for the ones who are left, and after a wipe they wake first.
local GRIEF,WAKING=15,20
-- The dealer waits longer than anything that is made certain: for the first of its own, and
-- for somebody who has just had something.
local FIRST,IDLE=150,{every=100}
-- An omen says for itself how long it is. This is as long as anything else waits for it.
local OMEN=12
local function available(p)
	return p.connected and p.life=="Up" and not p.hide and not p.rejoining and p.root and p.root.Parent
end

function Rate.new(roll)
	return setmetatable({roll=roll,major={},dead={},last={},retry={},due=FIRST,floor=0,elapsed=0,serial=0,cards=0,seat=0,turn=0},Rate)
end

-- Carry the deck into the next attempt. The lift resets c.now, so leave
-- live events and listeners behind and transfer only the remaining wait.
function Rate:resume(previous)
	self.roll,self.serial,self.blank=previous.roll,previous.serial,previous.blank
	self.seat,self.boots,self.cards,self.turn=previous.seat,previous.boots,previous.cards,previous.turn
	self.due=math.max(self.due,previous.due-previous.elapsed)
	self.floor,self.soundAt=WAKING,WAKING+10
	if previous.lastBig then self.lastBig=previous.lastBig-previous.elapsed end
	for slot,at in previous.last do self.last[slot]=at-previous.elapsed end
end

-- Whoever will see or hear it: the one it is for, and if it is shared everybody in there.
local function audience(c,p,shared)
	local out={}
	for _,q in c.crew do
		if q==p or shared and available(q) and p and q.room==p.room then table.insert(out,q) end
	end
	return out
end
-- What is imagined has no business next to the real one. A friend at the other end
-- of the building, with him at their elbow, is no reason against it here.
local function apart(c,p,near)
	local hunter=c.hunter
	if not hunter or hunter.mode=="Dormant" or not hunter.position then return true end
	for _,q in c.crew do
		if q~=p and not (available(q) and p and p.room~="" and q.room==p.room) then continue end
		if q.root and (q.root.Position-hunter.position).Magnitude<near then return false end
	end
	return true
end

-- The same for something that everybody might hear.
local function safe(c)
	local hunter=c.hunter
	if not hunter or hunter.mode=="Dormant" then return true end
	if hunter.mode=="Chase" then return false end
	if hunter.position then
		for _,p in c.crew do
			if available(p) and (p.root.Position-hunter.position).Magnitude<45 then return false end
		end
	end
	return true
end

function Rate:bind(night,modules)
	self.night,self.modules=night,modules
	for act=1,6 do self.major[act]=night.kept["Great"..act]~=nil end
end

local function soon(self,lead)
	return self.lastBig and self.elapsed+lead<self.lastBig+LEAST-1e-6
end

local function talking(self)
	local night=self.night
	return night~=nil and night.talking~=nil and night:talking()==true
end

-- A fast pump can finish the glass cue while the visitor is still walking.
-- Keep the same appointment only for that live approach and its short stop.
local function labVisit(self,c,event)
	if event.name~="Moment_L02" or event.wordAt or self.started~=event.id or c.now>=event.at+16 then return false end
	local rack=self.night.rack
	return rack and not rack.looked and not self.night.kept.Open and rack.door
		and (rack.door:coming() or rack.door:there()~=nil)
end
-- Why not, or nil. Nothing is taken by asking.
local function refusal(self,c,p,o)
	if c.climbing or p and not available(p) then return "gone" end
	if (self.night and self.night.spent or 0)+self.elapsed<(o.early or EARLY)-1e-6 then return "early" end
	if self.event or self.motor or self.elapsed<self.floor-1e-6 then return "busy" end
	local hunter=c.hunter
	if hunter and hunter.mode=="Chase" then return "chase" end
	if o.near~=false and not apart(c,p,o.near or NEAR) then return "near" end
	local at=self.elapsed+(o.quiet or STILL)
	for _,q in audience(c,p,o.shared) do
		if at<(self.last[q.slot] or -math.huge)+(o.every or EVERY)-1e-6 then return "soon" end
	end
	if not o.talk and talking(self) then return "talk" end
	return nil
end

-- They are on their way to the glass, or at it, and he has not stood behind them yet.
local function toBasin(self)
	local night=self.night
	local wash=night and night.wash
	return wash~=nil and night.act==3 and night.facts~=nil and night.facts.glass and not (wash.met or wash.key or wash.off or wash.broken)
end
-- The rag is on Hollis's glass, and he has not come yet or is on his way.
local function coming(self,c)
	local wash=self.night and self.night.wash
	return wash~=nil and (wash.phase=="Come" or self.night.act==3 and not wash.met and wash.called~=nil and c.now<wash.called+12)
end
-- The hand and the mirror come in person. They share the rooms' wait.
function Rate:sceneReady(quiet)
	return not soon(self,quiet or 0)
end

function Rate:may(c,p,name,o)
	o=o or {}
	-- Scripted puzzle offers can ask for no delay. They still count as scenes, and no two
	-- of those are nearer together than this, whoever asks.
	if (o.every or EVERY)<LEAST and (o.room or name=="Open" or name=="Hats") then
		o=table.clone(o)
		o.every=LEAST
	end
	local event=self.event
	if event and event.name==name and event.slot==(if p then p.slot else 0) then return event.at end
	-- He only has the first act to come for the glass of a torch.
	if name=="Apart" and self.night and self.night.act==1 and self.night.facts.fuse1
		and not self.night.kept.Warned then return nil,"busy" end
	-- On the walk to the basin he is about to stand behind them himself.
	if (name=="LastBoot" or name=="Ahead" or name=="Apart") and toBasin(self) then return nil,"busy" end
	-- On the way home the lift gets its turn before another try at the rail.
	local rider=self.night and self.night.rider
	if name=="Rail" and self.railAt and rider and rider.phase=="Due" and not rider.shown then return nil,"busy" end
	-- The glass and the voice from the door are one continuous pump scene.
	-- Reagents still checks that the real mouth is there before speaking.
	if name=="Open" and event and event.name=="Moment_L02" and p and p.room=="L02"
		and event.slot==p.slot and c.now>=event.at and self.started==event.id then
		if event.waiting then
			if not available(p) then return nil,"gone" end
			if c.hunter and c.hunter.mode=="Chase" then return nil,"chase" end
			if not self.night:labGap((o.quiet or STILL)+5.5) then return nil,"talk" end
			event.waiting=nil
		end
		event.wordAt=event.wordAt or c.now+(o.quiet or STILL)
		event.seconds=math.max(event.seconds,event.wordAt-event.at+5.5)
		self.lastBig=self.elapsed+event.at+event.seconds+1.3-c.now
		for _,q in audience(c,p,true) do
			self.last[q.slot]=math.max(self.last[q.slot] or -math.huge,self.lastBig)
		end
		return event.wordAt
	end
	if name=="Open" and self.night and self.night.rack and self.modules and self.modules.L02 then
		local rack=self.night.rack
		if rack.band and not rack.ringAt and not self.night.kept.Moment_L02 then return nil,"busy" end
	end
	local why=refusal(self,c,p,o)
	if why then return nil,why end
	-- Friends in different rooms share the wait between big scenes.
	local large=big[name] or o.kind=="Sighting" or o.room and o.kind~="SetOut"
	if large and coming(self,c) then return nil,"busy" end
	if large and soon(self,o.quiet or STILL) then return nil,"soon" end
	self.serial+=1
	local kind=o.kind
	if kind==nil then kind="Still" end
	local at=c.now+(o.quiet or STILL)
	-- The wheel may ask before the last room's tick is over.
	self.pending,self.drawer=nil,nil
	self.event={id=self.serial,name=name,slot=if p then p.slot else 0,room=o.room or p and p.room or "",act=self.act or self.night and self.night.act or 1,
		at=at,quiet=o.quiet or STILL,kind=kind,seconds=o.seconds or 3,shared=o.shared,every=o.every or EVERY,near=if o.near==nil then NEAR else o.near,talk=o.talk,scene=true,big=large}
	c.dirty=true
	return at
end
function Rate:holds(name)
	return self.event~=nil and (self.event.name==name or name=="Open" and self.event.wordAt~=nil)
end
-- Everybody who has had it starts counting again from the end of it.
local function spend(self,c,event,rest)
	local p=c.crew[event.slot]
	for _,q in audience(c,p,event.shared) do
		self.last[q.slot]=math.max(self.last[q.slot] or -math.huge,self.elapsed+(rest or 0))
	end
end
function Rate:over(name)
	local event=self.event
	if not self:holds(name) then return false end
	self.event=nil
	if self.night and self.night.ctx then
		local c=self.night.ctx
		if self.started==event.id then
			spend(self,c,event)
			if event.big and self.lastBig and self.lastBig>self.elapsed then self.lastBig=self.elapsed end
		end
		c.dirty=true
	end
	return true
end

local reserved={Sighting=true,Still=true,Dip=true,Omen=true,Noise=true,Motor=true,Boots=true,Wheel=true}
local function offer(self,p,act,room)
	room=room or p.room
	if not self.modules then return end
	local module=self.modules[room]
	if not module or self.night.kept["Moment_"..room] then return end
	if type(module)~="table" then self.modules[room]=nil return end
	local ok,row=pcall(module.offer,self.night,p,nil)
	if ok and row==nil then return end
	if ok and type(row)=="table" and type(row.kind)=="string" and #row.kind>0 and #row.kind<=32
		and not reserved[row.kind]
		and type(row.seconds)=="number" and row.seconds>0 and row.seconds<=24
		and type(row.keep)=="string" and #row.keep<=600 then return row end
	self.modules[room]=nil
	warn("[BLACKOUT] Moment_"..room.." / offer / "..tostring(row))
end

-- Every room that somebody stands in, every tick. Medical is discovered on the way back:
-- nobody can be in sight of the cabinet, so whoever is anywhere else is asked for it.
local function rooms(self,c,act)
	if not self.modules or not self.night then return false end
	local sweep=act==5 or act==6
	for i=1,4 do
		local p=c.crew[(self.seat+i-1)%4+1]
		if not p or not available(p) or not p.room then continue end
		-- The second sitting is laid while the room is empty, at the start of act six.
		local elsewhere=if act==6 then "L04" else "L07"
		for _,room in if sweep and p.room~=elsewhere then {p.room,elsewhere} else {p.room} do
			if room=="" or self.night.kept["Moment_"..room] or self.elapsed<(self.retry[room] or 0) then continue end
			local row=offer(self,p,act,room)
			if not row then continue end
			local at=self:may(c,p,"Moment_"..room,{seconds=row.seconds,kind=row.kind,near=row.near,quiet=row.quiet,every=row.every,early=row.early,talk=row.talk,shared=room=="L02" or row.shared,room=room})
			if not at then continue end
			self.seat,self.pending=p.slot,row.keep
			if room=="L01" and row.kind=="Shelf" then self.drawer=p.hold end
			return true
		end
	end
	return false
end

local function lead(self,c)
	for i=1,4 do
		local p=c.crew[(self.seat+i-1)%4+1]
		if p and available(p) and p.room and p.room~="" and not p.hold and not refusal(self,c,p,IDLE) then return p end
	end
	return nil
end

-- For a night that is asked without the rules of this one.
local BEAM=table.freeze({Angle=62,Range=75})
local function watched(c)
	local crank=c.handles.Crank
	if not crank then return true end
	local at=crank.CFrame.Position
	for _,p in c.crew do
		if not p.connected or not p.root or not p.root.Parent or p.life=="Dead" then continue end
		local offset=at-p.root.Position
		if offset.Magnitude<10 then return true end
		if not p.lamp or offset.Magnitude>(c.rules and c.rules.Beam or BEAM).Range then continue end
		if not p.winding and c.rules and c.rules.cellLeft and c.rules.cellLeft(p,c.now)<=0 then continue end
		local character=p.root.Parent
		local head=character.FindFirstChild and character:FindFirstChild("Head")
		local eye=if head then head.Position else p.root.Position+Vector3.yAxis*1.5
		local delta=at-eye
		local aim=p.root.CFrame.LookVector
		local tilt=head and head:GetAttribute("TorchPitch")
		if tilt then
			local pitch=math.rad(tilt)
			aim=Vector3.new(aim.X*math.cos(pitch),math.sin(pitch),aim.Z*math.cos(pitch))
		elseif p.aim then aim=p.aim end
		if delta.Unit:Dot(aim)<math.cos(math.rad((c.rules and c.rules.Beam or BEAM).Angle*.5)) then continue end
		local rays=RaycastParams.new()
		rays.IncludeInstances={c.world.Scenery,c.world.Gates}
		rays.RespectCanCollide=true
		local hit=workspace:Raycast(eye,delta,rays)
		if not hit or (hit.Position-at).Magnitude<1.4 then return true end
	end
	return false
end

local function wheel(self,c,move)
	if move and not self.since then self.since=c.now
	elseif not move and self.since then
		self.turn=(self.turn+(c.now-self.since)/PERIOD)%1
		self.since=nil
	end
end

-- The long straight of GammaB runs north/south above the hall.
-- Require room for two strides in front even after the four-second lead.
local function behind(p,q)
	if not available(p) or p.room~="" or p.hold or not available(q) or q.hold or q.crouch then return false end
	local at=p.root.Position
	if math.abs(at.X-37.8)>5 or at.Y<12 or at.Y>21 or at.Z< -62 or at.Z>26 then return false end
	local aim=p.root.CFrame.LookVector
	local delta=q.root.Position-at
	if math.abs(aim.Z)<.76 or delta.Magnitude<48 or delta.Magnitude>185 or aim:Dot(delta.Unit)>-.66 then return false end
	local speed=q.root.AssemblyLinearVelocity
	return speed and speed.X^2+speed.Z^2>4
end

local function deal(self,c,act,p,friend)
	self.serial+=1
	self.cards+=1
	self.seat=p.slot
	-- Shuffle a blank into each group of three.
	if self.cards%3==1 then self.blank=self.cards+self.roll(0,2) end
	local kind,seconds
	if self.cards==self.blank then kind="Still"
	elseif friend then kind="Boots"
	elseif c.grid:ward(p.room) then kind,seconds="Dip",1.25
	-- Until the building has its own way of showing him at the end of a passage.
	elseif act==1 and not self.major[act] and not (self.night and self.night.openings) then kind,seconds="Sighting",6
	else kind="Omen" end
	self.event={id=self.serial,slot=p.slot,room=p.room,act=act,at=c.now+STILL,quiet=STILL,kind=kind,seconds=seconds,near=NEAR}
	if kind=="Boots" then self.event.friend=friend.slot end
	if kind=="Dip" or kind=="Sighting" then self.event.shared=true end
	self.due=self.elapsed+(if act<=2 then 240 else 180)
end

local function commit(self,c,event)
	self.major[event.act]=true
	if not self.night then return end
	local kept=self.night.kept
	kept["Great"..event.act]=event.room
	if self.pending and event.id then kept["Moment_"..event.room]=self.pending end
	c.checkpoint:mark(self.night:row())
	c.dirty=true
end

function Rate:rooms(rate)
	local rooms={}
	for id in self.modules or {} do
		local saved=self.night.kept["Moment_"..id]
		local setting=self.night.kept["Setting_"..id]
		if saved then rooms[id]={saved=saved} end
		if setting then
			rooms[id]=rooms[id] or {}
			rooms[id].setting=setting
		end
		if rate.room==id and self.pending and rate.id==self.started then
			local row={saved=saved,setting=setting,kind=rate.kind,id=rate.id,slot=rate.slot,at=rate.at,seconds=rate.seconds,spin=rate.spin}
			if id=="L01" and rate.kind=="Shelf" then
				-- An arrival or release may follow the dealer in the same tick.
				local p=self.night.ctx.crew[rate.slot]
				if not self.drawer or not p or not available(p) then continue end
				row.pose,row.scale=self.modules[id].pose(self.night,p,self.drawer)
				if not row.pose then continue end
				row.drawer=self.drawer.id
			end
			rooms[id]=row
		end
	end
	if self.night and self.night.kept.Storage=="away" then
		rooms.L01=rooms.L01 or {}
		rooms.L01.extra=true
	end
	local storage=self.modules and self.modules.L01
	local rail=type(storage)=="table" and storage.rail and storage.rail(self)
	if rail then
		rooms.L01=rooms.L01 or {}
		rooms.L01.rail=rail
	end
	if rate.spin then
		rooms.L03=rooms.L03 or {}
		rooms.L03.spin=rate.spin
	end
	if self.motor then
		rooms.L09=rooms.L09 or {}
		rooms.L09.motor={at=self.motor,seconds=5}
	end
	return rooms
end

-- The motor of the lift, by itself. Rider says when: the time it was promised, if it has
-- asked, or four seconds from now. It is on for five, and once in a night.
function Rate:start(c)
	if self.motor then return self.motor end
	local event=self.event
	if event and event.name~="Motor" then return nil,"busy" end
	self.motor=if event and self.started~=event.id then event.at else c.now+STILL
	self.event=nil
	c.dirty=true
	return self.motor
end
local function motor(self,c,act)
	if not self.motor then return false end
	if act~=6 or c.climbing or not self.night then self.motor=nil return false end
	local kept=self.night.kept
	if c.now<self.motor and (c.hunter and c.hunter.mode=="Chase" or c.shift and c.shift.armed) then
		self.motor=nil
		return false
	end
	if c.now>=self.motor and kept.Motor~="heard" then
		self.lastBig=self.elapsed+self.motor+5-c.now
		kept.Motor="heard"
		-- They can leave or fall before the last footstep. Count the motor now.
		for _,p in c.crew do self.last[p.slot]=self.elapsed+5-(c.now-self.motor) end
		c.checkpoint:mark(self.night:row())
		c.dirty=true
	end
	if c.now>=self.motor+5 then
		self.motor=nil
		for _,p in c.crew do self.last[p.slot]=self.elapsed end
	end
	return self.motor~=nil
end
-- With nobody to ask for it, it still starts the first time that they come back to it.
local function unasked(self,c,act)
	if act~=6 or c.climbing or not self.night or self.night.rider or self.night.kept.Motor then return end
	if self.motor and c.now>=self.motor then return end
	if self.event or soon(self,STILL) or self.elapsed<(self.soundAt or 90) or not safe(c) or c.shift and c.shift.armed then
		self.motor=nil
		return
	end
	for _,p in c.crew do
		if not available(p) then continue end
		local bay=self.night.bay
		if bay and bay:approaching(p) then self:start(c) return end
	end
	self.motor=nil
end

-- A real visit replaces the next approach. It has no false sighting
-- to keep at a distance. Every night has one, once a third of the wheel is done.
function Rate:canRim(c)
	local facts=c.night.facts
	-- It is himself and no scene, so after a death it only waits until they are on their feet.
	return not c.night.kept.Rim and not self.event and self:sceneReady() and c.night.act==2 and facts~=nil and facts.third1==true
		and self.elapsed>=(self.floor or 0) and (self.night and self.night.spent or 0)+self.elapsed>=EARLY
end

function Rate:rim(c)
	if not self:canRim(c) then return false end
	c.night.kept.Rim="spent"
	self.lastBig=self.elapsed
	c.night.kept.RimAt=tostring((c.night.spent or 0)+c.now)
	commit(self,c,{act=2,room="L03"})
	self.due=math.max(self.due,self.elapsed+180)
	self.floor=math.max(self.floor,self.elapsed+10)
	for _,p in c.crew do if p.room=="L03" then self.last[p.slot]=self.elapsed+8 end end
	return true
end

-- On a later visit the unattended wheel can creep without taking a
-- card or changing the next appointment. Reset the lead if interrupted.
-- A later visit is the one with the second fuse, or any from the third act on. Hardly anybody
-- has to come by again after that. So the first time that it does it is behind the backs of
-- those who have made the light with it, as they go.
-- It stops dead as a torch comes onto it, and goes on when the torch has gone.
local function vacant(self,c,crank)
	local at,near=crank.CFrame.Position,nil
	for _,p in c.crew do
		if not p.connected or p.life=="Dead" or not p.root or not p.root.Parent then continue end
		if p.room=="L03" then self.emptyAt,self.been=nil,true return nil end
		if available(p) and (p.root.Position-at).Magnitude<=EARSHOT then near=near or p end
	end
	self.emptyAt=self.emptyAt or self.elapsed
	return if self.elapsed-self.emptyAt>=EMPTY then near else nil
end
local function leaving(self,c,crank)
	local night=self.night
	local wheel=night.wheel
	if self.act~=3 or not wheel or not wheel.dark or (tonumber(night.kept.Turns) or 0)>0 then return nil end
	local at,found=crank.CFrame.Position,nil
	for _,p in c.crew do
		if not available(p) or p.room~="L03" and p.room~="" then continue end
		local far=(p.root.Position-at).Magnitude
		if not p.hold and far>=OFF and far<=EARSHOT then found=found or p end
	end
	return if found and not watched(c) then found else nil
end
local function returning(self,c,act)
	local night,crank=self.night,c.handles and c.handles.Crank
	if not night or not night.kept or act==2 or c.climbing or not crank then
		if self.returnAt then self.returnAt=nil wheel(self,c,false) self:over("Wheel") end
		return
	end
	local near=vacant(self,c,crank)
	if self.returnAt then
		if not self:holds("Wheel") or c.now>=self.returnAt+CREEP then
			self.returnAt=nil
			wheel(self,c,false)
			self:over("Wheel")
			return
		end
		if c.now<self.returnAt then return end
		local move=not watched(c)
		wheel(self,c,move)
		if move and not self.crept then
			self.crept=true
			local kept=night.kept
			kept.Turns=tostring((tonumber(kept.Turns) or 0)+1)
			kept.Moment_L03="turned"
			c.checkpoint:mark(night:row())
			c.dirty=true
		end
		return
	end
	local rimAt=tonumber(night.kept.RimAt)
	local behindThem=not near and leaving(self,c,crank) or nil
	-- A walk through the Generator before the first socket is no return.
	if act==1 and (not self.been or not night.facts or not night.facts.seat1) then near=nil end
	if not near and not behindThem or (tonumber(night.kept.Turns) or 0)>=TWICE
		or rimAt and (night.spent or 0)+c.now<rimAt+(if behindThem then LEAST else 180) then return end
	-- Steps can be heard on any walk. The wheel has just this doorway.
	-- Give it a try while the steps are still in their quiet seconds.
	local event=self.event
	if behindThem and event and event.id~=self.started and (event.name=="Ahead" or event.name=="LastBoot") then
		self.event=nil
	end
	-- Not told to anybody as a scene. It has to be heard from the passage, over the building.
	self.returnAt=if behindThem then self:may(c,behindThem,"Wheel",{seconds=CREEP,quiet=BRIEF,every=LEAST,talk=true,kind=false})
		else self:may(c,near,"Wheel",{seconds=CREEP,kind=false})
	self.crept=nil
	if self.returnAt then self.emptyAt=nil else self.event=event end
end

function Rate:step(c,act,dt)
	self.elapsed+=dt
	self.act=act
	local event=self.event
	local storage=self.modules and self.modules.L01
	self.floor=self.floor or 0
	if type(storage)=="table" and storage.visit then storage.visit(self.night,self) end
	if self.drawer then
		local p=event and c.crew[event.slot]
		if not p or not available(p) or not storage or not storage.pose(self.night,p,self.drawer) then
			self.drawer,self.pending,self.event,event=nil,nil,nil,nil
		end
	end
	for _,p in c.crew do
		local dead=p.life=="Dead"
		if dead and not self.dead[p.slot] then
			self.soundAt=math.max(self.soundAt or 90,self.elapsed+60)
			self.floor=math.max(self.floor,self.elapsed+GRIEF)
			self.due=math.max(self.due,self.soundAt)
			self.event,event,self.pending,self.drawer=nil,nil,nil,nil
		end
		self.dead[p.slot]=dead
	end
	-- A silent change in an empty room needs to see departures between draws.
	-- Never consume the dealer's dice or award a moment from this callback.
	for id,module in self.modules or {} do
		if type(module)~="table" or not module.watch then continue end
		local allowed=not event and not c.climbing and self.elapsed>=(self.soundAt or 90) and safe(c)
		local ok,err=pcall(module.watch,self.night,allowed)
		if not ok then
			warn("[BLACKOUT] Moment_"..id.." / watch / "..tostring(err))
			self.modules[id]=nil
		end
	end
	unasked(self,c,act)
	if motor(self,c,act) then
		if self.returnAt then self.returnAt=nil wheel(self,c,false) end
		return
	end
	event=self.event
	local duration=event and (event.seconds or OMEN) or 0
	if event and event.shared then duration+=1.3 end
	-- A tick can straddle onset. Recheck before committing the first frame.
	if event and (event.act~=act or c.climbing or c.now<event.at-event.quiet-1e-6) then
		self.event=nil
		event=nil
	elseif event and c.now>=event.at+duration then
		if labVisit(self,c,event) then
			event.waiting=true
		else
			self.event,event=nil,nil
		end
	end
	-- What was booked before the glass was in its place gives way to him at the basin.
	if event and self.started~=event.id and ((event.name=="LastBoot" or event.name=="Ahead" or event.name=="Apart") and toBasin(self)
		or event.big and coming(self,c)) then
		self.event,event=nil,nil
	end
	-- In the quiet seconds it can still be lost. Afterwards it is happening.
	if event and self.started~=event.id then
		local p=c.crew[event.slot]
		local h=c.hunter
		local tooSoon=false
		if event.shared and p then
			for _,q in audience(c,p,true) do
				if self.elapsed+event.at-c.now<(self.last[q.slot] or -math.huge)+(event.every or EVERY)-1e-6 then
					tooSoon=true
					break
				end
			end
		end
		if self.elapsed<self.floor-1e-6 or tooSoon or event.slot>0 and (not p or not available(p)) or h and h.mode=="Chase"
			or event.near~=false and not apart(c,p,event.near) or not event.talk and talking(self) then
			self.event,self.pending,event=nil,nil,nil
		end
	end
	if event and c.now>=event.at then
		if self.started~=event.id then
			if self.pending then
				local module=self.modules[event.room]
				local fine=module~=nil
				if fine and module.confirm then
					local ok,valid=pcall(module.confirm,self.night,c.crew[event.slot],self.pending)
					fine=ok and valid==true
				elseif fine and event.kind=="SetOut" then fine=offer(self,c.crew[event.slot],act,"L07")~=nil end
				if not fine then
					-- Four more quiet seconds straight away would be noticed.
					self.event,self.pending=nil,nil
					self.retry[event.room]=self.elapsed+12
					return
				end
			end
			-- Openings keeps looking a little longer if the torch has turned away.
			-- An empty passage costs nobody their next turn.
			if event.name=="Figure" and self.night and self.night.openings and not self.night.openings.show then return end
			self.started=event.id
			if event.big and event.name~="LastBoot" and event.name~="Ahead" then
				self.lastBig=self.elapsed+event.at+duration-c.now
			end
			if event.scene or event.kind~="Still" then spend(self,c,event,event.at+duration-c.now) end
			if event.scene and not self.pending then self.due=math.max(self.due,self.elapsed+duration+60) end
			if event.kind=="Sighting" or self.pending then commit(self,c,event) end
		end
		if event.kind=="Boots" then
			local p,q=c.crew[event.slot],c.crew[event.friend]
			if c.now>=event.at+2.4 or not p or not q or not behind(p,q) then
				self.event=nil
			else
				self.boots=true
			end
		end
	end
	returning(self,c,act)
	if self.event then return end
	self.pending,self.drawer=nil,nil
	if rooms(self,c,act) then return end
	-- The dealer's own: a noise somewhere, a lamp, a friend's boots.
	if act>=5 or act==2 and self.night and not self.night.kept.Rim then return end
	-- Leave a clear approach for the tubes, the pressure band and the empty ward.
	if self.night and self.night.facts then
		local facts=self.night.facts
		if act==3 and not facts.rack or act==4 and facts.caged then return end
	end
	if self.elapsed<self.due or c.climbing then return end
	if c.now<(c.grid.respiteUntil or 0) or act==2 and c.handles.Crank and (c.handles.Crank:GetAttribute("Rate") or 0)>0 then return end
	if not self.boots then
		for _,listener in c.crew do
			for _,friend in c.crew do
				if listener~=friend and behind(listener,friend) and not refusal(self,c,listener,IDLE) then
					deal(self,c,act,listener,friend)
					return
				end
			end
		end
	end
	local p=lead(self,c)
	if p then deal(self,c,act,p) end
end

function Rate:snapshot()
	local event=self.event
	local out={}
	if event and event.kind then
		out={id=event.id,slot=event.slot,room=event.room,act=event.act,at=event.at,kind=event.kind,
			seconds=event.seconds,shared=event.shared,friend=event.friend}
	end
	-- Let the listener's own stops set the rhythm between appointments.
	-- No new roll or live cue, and no second clock after a wipe.
	local night=self.night
	if night and night.act<=2 and not event and self.elapsed>=(self.soundAt or 90)
		and not (night.pumps and night.pumps.on) then
		local age=(night.spent or 0)+self.elapsed
		if age<540 then out.answer=age end
	end
	if self.returnAt and self.crept then
		out.spin={turn=self.turn,since=self.since,period=PERIOD}
	end
	return out
end

-- Something he really does where somebody can see it. It wants the floor to itself, and
-- nothing else is dealt for so long after it. It is not the act's one great moment.
function Rate:real(c,seconds)
	if self.event or self.motor or c.climbing or self.elapsed<(self.soundAt or 90) then return false end
	self.due=math.max(self.due,self.elapsed+seconds)
	return true
end

-- Work that is a great moment by itself. It asks nobody, and the dealer only makes room for it.
function Rate:great(c,act,room)
	self.lastBig=self.elapsed
	commit(self,c,{act=act,room=room})
	self.due=math.max(self.due,self.elapsed+240)
end
-- A small change that nobody has to see. False while anything else is on or he is near.
function Rate:small(c)
	if self.event or self.motor or self.elapsed<(self.soundAt or 90) or not safe(c) then return false end
	self.due=math.max(self.due,self.elapsed+60)
	return true
end

-- The camera room and the wash room bring real, great and small with them. What they take
-- is taken from the same floor.
for _,name in {"real","small"} do
	local ask=Rate[name]
	if not ask then continue end
	Rate[name]=function(self,c,...)
		if name=="real" and soon(self,0) then return false end
		if self.elapsed<self.floor or talking(self) or not ask(self,c,...) then return false end
		if name=="real" then self.lastBig=self.elapsed end
		self.floor=self.elapsed+(if name=="real" then 20 else 8)
		for _,p in c.crew do
			if name=="real" and p.room=="L08" then self.last[p.slot]=self.elapsed+10 end
		end
		return true
	end
end
if Rate.great then
	local take=Rate.great
	Rate.great=function(self,c,act,room)
		take(self,c,act,room)
		self.floor=math.max(self.floor,self.elapsed+20)
		for _,p in c.crew do
			if p.room==room or p.room=="" then self.last[p.slot]=self.elapsed+10 end
		end
	end
end
return Rate
