-- The character controller handles locomotion. Constrain accepted pace, drags
-- and short assisted moves to the same floor and collision geometry as the crew.
local Motion={}
Motion.__index=Motion
local up=Vector3.yAxis
local flat=Vector3.new(1,0,1)
local V=Vector3.new
local NUDGE,BUFFER=2.5,3
local CONTACT,SLIDE=.12,.25
local Shared=game:GetService("ReplicatedStorage").Blackout
local Path,Rules=require(Shared.RailPath),require(Shared.Contracts)
local BODY,support=Path.body,Path.support
local clearLanding,vaultLane=Path.clearLanding,Path.lane
local arc,arcClear=Path.arc,Path.arcClear
local VAULT_TIME=.55
local PRESS_WINDOW=.16
local CONTACT_WINDOW=.105
local ANGLE_45=math.cos(math.rad(45))
local GASP=1.2
local WINDOW=.2
local RACING=.5
local function live(p)
	return p and p.connected and p.root and p.root.Parent and p.hum and p.hum.Parent
end

local function present(c,p)
	return live(p) and c.crew[p.slot]==p and not p.rejoining and c.phase=="Active" and not c.paused
end

-- An anchored body belongs to the server. Hand it back at once instead of leaving
-- the first steps to the automatic assignment.
function Motion.free(p)
	local root=p.root
	if not root or not root.Parent then return end
	root.Anchored=false
	if p.player then pcall(function() root:SetNetworkOwner(p.player) end) end
end

-- An interaction may finish while Hands still owns the matching hold. No other
-- channel may coexist, and even that hold must be gone by the next motion step.
local function ownsHold(p,kind,t)
	local h=p.hold
	return not h or (h.kind==kind and h.target==t and h.part==t.root)
end
-- Their own machine already moves by the shared rule. It cannot know everything, so it is told
-- where this has come to, and what a brush with that thing leaves them. Only edges are written.
local function tell(p,name,value)
	local told=p.told
	if not told or told.root~=p.root then
		told={root=p.root}
		p.told=told
	end
	if told[name]==value then return end
	told[name]=value
	p.root.Parent:SetAttribute(name,value)
end
function Motion.new(c)
	return setmetatable({ctx=c,strapSerial=0},Motion)
end
function Motion:cancelNudges(p)
	p.nudge=nil
	for _,other in self.ctx.crew do
		if other.nudge and other.nudge.actor==p then other.nudge=nil end
		-- Withdrawing and granting consent in the same input batch must still
		-- invalidate a palm raised under the previous grant.
		local h=other.hold
		if h and h.kind=="Nudge" and (other==p or h.target==p) then self.ctx.hands:cancel(other) end
	end
end
function Motion:unlink(p,veto)
	local c=self.ctx
	p.railPress=nil
	-- Both go at their own pace again, and that is in their rows.
	if p.drag or p.pulledBy then c.dirty=true end
	if p.drag then
		local receiver=c.crew[p.drag]
		if receiver and receiver.pulledBy==p.slot then receiver.pulledBy=nil end
		p.drag,p.dragToken=nil,nil
	end
	if p.pulledBy then
		local helper=c.crew[p.pulledBy]
		if helper and helper.drag==p.slot then helper.drag,helper.dragToken=nil,nil end
		if veto then p.refuse[p.pulledBy]=c.now+10 end
		p.pulledBy=nil
	end
	self:cancelNudges(p)
	p.offer,p.offerFrom=nil,nil
end
local function floorStep(c,a,b)
	local diff=(b-a)*flat
	local landing=support(c,a+diff,1.36)
	if not landing then return nil end
	-- Follow the support height up a slope. A level sweep cuts into the ramp.
	if (landing-a).Magnitude>.001 and workspace:Blockcast(CFrame.new(a),BODY,landing-a,c.rays) then return nil end
	return landing
end

local function safeSpot(c,room,pos)
	local hunter=c.hunter.position
	local peer=c.second and c.second.position
	return c.roomAt(pos)==room and not c.nearDoor(pos,3)
		and (not hunter or ((pos-hunter)*flat).Magnitude>16)
		and (not peer or ((pos-peer)*flat).Magnitude>16)
end

local function participant(c,q,room,allowed)
	return present(c,q) and q.life=="Up" and q.consent and not q.crouch and not q.hand
		and not q.drag and not q.pulledBy and q.immuneUntil<=c.now and not q.vault and not q.hide and not q.waking
		and q.room==room and q.nudge==allowed and safeSpot(c,room,q.root.Position)
		and support(c,q.root.Position,.75)~=nil
end

local function pairReady(c,p,t,n)
	if not p or not t or p==t then return false end
	local room=if n then n.room else p.room
	if not room or room=="" or not participant(c,p,room,nil) or not participant(c,t,room,n)
		or t.hold then return false end
	if n then
		if p.hold or p.root~=n.source or t.root~=n.target or p.session~=n.actorSession
			or t.session~=n.targetSession then return false end
	elseif not ownsHold(p,"Nudge",t) or t.nudgeUntil>c.now or p.shoveUntil>c.now then
		return false
	end
	for _,other in c.crew do
		local active=other.nudge
		if active and active~=n and (active.actor==p or active.actor==t) then return false end
	end
	local gap=t.root.Position-p.root.Position
	local dir=gap*flat
	if dir.Magnitude<.4 or math.abs(gap.Y)>1.36 then return false end
	if n and (dir.Unit:Dot(n.dir)<ANGLE_45 or (t.root.Position-n.last):Dot(n.dir)<-.1) then
		return false
	end
	local push=if n then n.dir else dir.Unit
	-- Discount only travel already applied by this specific nudge. A 5-stud
	-- starting reach can still complete, but the giver cannot walk away.
	local allowance=if n and n.moved>0 then n.moved+.001 else 0
	return t.root.AssemblyLinearVelocity:Dot(push)>=-1.5 and (c.handRange or c.reach)(p,t.root,5+allowance)
end

local function laneClear(c,room,at,dir,moved)
	-- Re-evaluate the *remaining* path and a further three studs. One body
	-- sweep checks walls and machinery. Support samples catch gaps and seams.
	local span=NUDGE-moved+BUFFER
	if workspace:Blockcast(CFrame.new(at),BODY,dir*span,c.rays) then return false end
	local count=math.ceil(span*2)
	for i=1,count do
		local test=support(c,at+dir*(span*i/count),.75)
		if not test or not safeSpot(c,room,test) then return false end
	end
	return true
end

function Motion:nudgeSafe(p,t)
	return pairReady(self.ctx,p,t,nil)
end
function Motion:nudge(p,t)
	local c=self.ctx
	if not self:nudgeSafe(p,t) then return false,"Hands away" end
	local pos=t.root.Position
	local dir=((pos-p.root.Position)*flat).Unit
	if not laneClear(c,p.room,pos,dir,0) then return false,"Stay clear" end
	p.shoveUntil=c.now+3
	t.nudge={at=c.now+CONTACT,actor=p,source=p.root,target=t.root,slot=p.slot,room=p.room,
		actorSession=p.session,targetSession=t.session,dir=dir,last=pos,moved=0}
	t.nudgeUntil=c.now+12
	return true
end

local function nudgeStep(c,t,n)
	-- Check even during the set. An interruption cannot silently revive when
	-- a player stands again or returns to the same room before contact.
	local root=t.root
	if not pairReady(c,n.actor,t,n) or not laneClear(c,n.room,root.Position,n.dir,n.moved) then
		t.nudge=nil
		return
	end
	n.last=root.Position
	if c.now<=n.at then return end
	local distance=math.clamp((c.now-n.at)/SLIDE,0,1)*NUDGE
	if distance<=n.moved then return end
	-- Apply only this frame's delta. Never snap a moving recipient back to
	-- the point where consent was given, and never impart launch velocity.
	local from=support(c,root.Position,.75)
	local to=support(c,root.Position+n.dir*(distance-n.moved),.75)
	if not from or not to or not safeSpot(c,n.room,to) then t.nudge=nil return end
	-- Preserve the standing clearance of this avatar. A sudden change of floor
	-- must not create a vertical jump or exceed the requested travel.
	local travel=to-from
	if travel.Magnitude>distance-n.moved+.001 then t.nudge=nil return end
	to=root.Position+travel
	root.CFrame=CFrame.new(to)*root.CFrame.Rotation
	n.last,n.moved=to,distance
	if distance>=NUDGE then t.nudge=nil end
end

-- A strap is a reversible relationship. Check both ends and the traversed floor,
-- including the helper's destination on a long frame before moving the casualty.
local function strapClear(c,p,t)
	local a,b=t.root.Position,p.root.Position
	local diff=(b-a)*flat
	local d=diff.Magnitude
	if d>5.3 or math.abs(a.Y-b.Y)>1.36 or not c.clear(a,b)
		or not support(c,a,1.36) or not support(c,b,1.36) then return false end
	if d<.01 then return true end
	if workspace:Blockcast(CFrame.new(a),BODY,b-a,c.rays) then return false end
	local steps=math.ceil(d)
	for i=1,steps-1 do
		if not support(c,a:Lerp(b,i/steps),1.36) then return false end
	end
	return true
end

function Motion:link(p,t)
	local c=self.ctx
	if not present(c,p) or not present(c,t) or p.life~="Up" or p.hand or p.vault or p.pulledBy
		or not ownsHold(p,"Drag",t) or t.life~="Down" or t.pulledBy or t.vault or t.drag or p.drag
		or (t.refuse[p.slot] or 0)>c.now or not (c.handRange or c.reach)(p,t.root,5) or not strapClear(c,p,t)
		then return false,"Cannot take strap" end
	self:cancelNudges(p)
	self:cancelNudges(t)
	self.strapSerial+=1
	p.drag,p.dragToken=t.slot,self.strapSerial
	t.pulledBy=p.slot
	p.crouch=false
	return true
end

function Motion:dragStep(p,dt)
	local c=self.ctx
	local t=c.crew[p.drag]
	if not present(c,p) or not present(c,t) or p.life~="Up" or t.life~="Down" or t.pulledBy~=p.slot
		or p.hand or p.hold or p.vault or t.vault or not strapClear(c,p,t) then
		self:unlink(p)
		return
	end
	local a=t.root.Position
	local delta=(p.root.Position-a)*flat
	if delta.Magnitude<.01 then return end
	if t.root.AssemblyLinearVelocity:Dot(delta.Unit)<-1.5 then
		self:unlink(t,true)
		return
	end
	if delta.Magnitude>2.5 then
		local to=floorStep(c,a,a+delta.Unit*math.min(delta.Magnitude-2.5,dt*16))
		if to then t.root.CFrame=CFrame.new(to)*t.root.CFrame.Rotation else self:unlink(p) end
	end
end

-- The tap and the last step to the rail come separately. Allow for a retry.
local function railLag(p)
	local ok,ping=pcall(function() return p.player:GetNetworkPing() end)
	return if ok and type(ping)=="number" then math.clamp(ping*1.5,0,.3) else 0
end

-- Hold a single explicit early press for the particular rail ahead.
-- Acceptance still requires a supported, forward approach inside three studs.
function Motion:vault(p,allowBuffer,pending)
	local c=self.ctx
	p.railPress=nil
	if pending and (pending.root~=p.root or c.now>pending.untilAt) then return false end
	if p.validated and p.validated.rejected then return false end
	if not present(c,p) or p.life~="Up" or p.hand or p.hold or p.drag or p.pulledBy
		or p.crouch or p.vault or (p.vaultUntil or 0)>c.now then return false end
	local root=p.root
	-- The marks can be there on their screen while we are still a step behind.
	local lag=if pending then pending.lag elseif allowBuffer then railLag(p) else 0
	local q=Path.find(c,root,if allowBuffer then 5.5+math.min(2.5,lag*p.speed) else 3)
	if not q or (pending and pending.rail~=q.rail) then return false end
	local dir,hit,rail=q.dir,q.hit,q.rail
	local velocity=root.AssemblyLinearVelocity*flat
	local sample=p.validated
	local moving=if velocity.Magnitude>=.5 then velocity.Unit else nil
	if not moving and sample and sample.approachAt then
		local age=c.real-sample.approachAt
		local against=hit.Distance*q.facing<=1.2
		if age>=0 and age<=(if against then CONTACT_WINDOW+lag else .04) then moving=sample.approach end
	end
	if not moving or not (moving:Dot(dir)>=ANGLE_45-1e-6 and -moving:Dot(hit.Normal)>=ANGLE_45-1e-6) then return false end
	if hit.Distance>3 then
		if not allowBuffer then return false end
		p.railPress=pending or {rail=rail,root=root,lag=lag,untilAt=c.now+PRESS_WINDOW+lag}
		return true
	end
	local v=Path.plan(c,p,q)
	if not v then return false end
	self:cancelNudges(p)
	p.vault=v
	p.vaultUntil=c.now+1
	-- Their own machine is told where they are for as long as it takes. Left to itself it goes on
	-- sending where it had them before, and over a real line they are pulled back at the far side.
	p.aloft=root
	root.Anchored=true
	return true
end

-- However it ended. Whatever else holds them by now, a locker or their death, goes on doing so.
local function touchDown(p)
	local held=p.aloft
	p.aloft=nil
	if held==p.root and not p.hide and not p.death then Motion.free(p) end
end

local function recoverAcross(c,p,v,clear)
	-- Only after crossing. Try the original reserved landing first. A small
	-- lateral adjustment must still fit entirely on the same side of the rail.
	if clear and arcClear(c,v,v.progress,1) then return v.b end
	local side=((v.b-v.a)*flat).Unit:Cross(up)
	local from=arc(v,v.progress)
	for _,n in {.55,-.55,1.1,-1.1} do
		local b=support(c,v.b+side*n,.28)
		if not b or (b-v.b):Dot(v.normal)>.34 then continue end
		if not clearLanding(c,p,{b=b}) then continue end
		if workspace:Blockcast(CFrame.new(from),BODY,b-from,v.rays) then continue end
		return b
	end
	return v.a
end

local function vaultStep(c,p,v)
	local root=p.root
	if v.root~=root then p.vault=nil return end
	local t=math.clamp((c.now-v.start)/VAULT_TIME,0,1)
	local to=arc(v,t)
	local crossed=v.progress>=v.cross
	local clear=clearLanding(c,p,v)
	if not clear or not present(c,p) or p.life~="Up" or p.hand or p.hold or p.drag or p.crouch
		or not vaultLane(c,p,v) or not arcClear(c,v,v.progress,if not crossed and t>=v.cross then 1 else t) then
		to=if crossed then recoverAcross(c,p,v,clear) else v.a
		t=1
	end
	root.CFrame=CFrame.new(to)*root.CFrame.Rotation
	root.AssemblyLinearVelocity=Vector3.zero
	v.progress=t
	-- Nobody lands at a run, and their own machine sets off by what it has been told of that.
	if t>=1 then p.vault=nil p.sprint=false c.dirty=true end
end

-- Speed over the floor the guard accepted, never a reported velocity.
-- Packets arrive in bunches, so one reading spans several of them.
local function measure(p,now)
	local s=p.validated
	if s~=p.paceOf or now<(p.paceAt or 0) then
		p.paceOf,p.paceAt,p.paceFrom,p.going=s,now,if s then s.travelled or 0 else 0,0
	elseif s and now-p.paceAt>=WINDOW then
		local travelled=s.travelled or 0
		p.going=(travelled-p.paceFrom)/(now-p.paceAt)
		p.paceAt,p.paceFrom=now,travelled
	end
	return p.going or 0
end

-- A published edge says a held breath spends one second per second. Racing
-- lungs spend two, so correct the edge twice a second while that lasts.
local function airLeft(c,p)
	local now=c.now
	local left=c.rules.airLeft(p,now)
	return if p.breath and p.racing then math.max(0,left-(now-p.airAt)) else left
end

function Motion:freshLungs(p)
	local rules=self.ctx.rules
	p.breath,p.air,p.airAt,p.airLock,p.racing=false,rules.Air,0,0,false
	p.wind,p.windAt,p.winded,p.rest,p.push=rules.SprintAir,0,false,0,false
	p.legs={wind=p.wind,at=0,gait="Still"}
	p.paceOf,p.paceAt,p.going=nil,nil,0
end

function Motion:breathe(p,on)
	local c=self.ctx
	local now=c.now
	if on==(p.breath==true) then return true end
	if on and (p.life~="Up" or now<(p.airLock or 0) or c.climbing) then return false end
	p.air,p.airAt,p.racing=airLeft(c,p),now,false
	p.breath=on
	c.dirty=true
	return true
end

-- How far a walking step of theirs carries. Company in step is louder than
-- anybody in it, and it is each of them that gets heard.
local function chorus(c,p)
	local loud=c.rules.Noise
	local range=loud.Walk
	for _,q in c.crew do
		if q~=p and live(q) and q.connected and q.life=="Up" and not q.crouch and not q.hide
			and (q.going or 0)>1.5 and (q.root.Position-p.root.Position).Magnitude<=loud.WalkNear then range+=loud.WalkMate end
	end
	return math.min(range,loud.WalkMost)
end

-- That thing is after this one. Whoever it has noticed is told twice a second while it lasts,
-- and that is what this goes by.
local ALARM=.8
local function chased(p,now) return p.nextAlarm~=nil and now<p.nextAlarm+ALARM end
local function rested(p,now)
	p.wind,p.windAt,p.rest,p.push=Rules.SprintAir,now,0,false
	if p.legs.wind~=p.wind or p.legs.gait=="Run" then p.legs={wind=p.wind,at=now,gait="Still"} end
end
-- Lungs and legs share the shift clock. Only edges reach the wire: the air
-- left at the moment a breath was taken or let go, and how much running was left in
-- them when they set off, pulled up, ran dry or found a little more.
function Motion:body(p)
	local c=self.ctx
	local now=c.now
	local speed=measure(p,now)
	if c.climbing then
		-- Up there nobody holds their breath, and nobody runs out of it.
		if p.breath then self:breathe(p,false) end
		rested(p,now)
		if p.winded then p.winded=false c.dirty=true end
		return
	end
	if p.breath then
		local left=airLeft(c,p)
		if p.life~="Up" then self:breathe(p,false)
		elseif left<=0 then
			p.breath,p.air,p.airAt,p.airLock,p.racing=false,0,now,now+GASP,false
			c.emit("Gasp",p.root.Position,tostring(p.slot))
			c.noise(p.root.Position,Rules.Noise.Gasp,"Gasp",p.slot)
			c.trace("Gasp",tostring(p.slot))
			c.dirty=true
		else
			local racing=speed>Rules.Crouch*1.15
			if racing~=p.racing or racing and now-p.airAt>=RACING then
				p.air,p.airAt,p.racing=left,now,racing
				c.dirty=true
			end
		end
	end
	p.stepRange=chorus(c,p)
	local dt=math.max(0,now-(p.windAt or now))
	p.windAt=now
	-- It is the same in every act, and there is nothing in it that is not on their screen. Running
	-- is heard as it always was. Being out of breath is the panting, and that is all it is.
	local winded,push=p.winded==true,p.push==true
	if p.boosting then
		rested(p,now)
		p.winded=false
	else
		local gait=Rules.gait(p.speed,speed,p.crouch==true or p.hide~=nil)
		Rules.tire(p,dt,gait,chased(p,now))
		local legs=p.legs
		local edge=p.winded~=winded or p.push~=push or (gait=="Run")~=(legs.gait=="Run")
		if edge or gait~=legs.gait and p.wind<Rules.SprintAir then
			p.legs={wind=p.wind,at=if gait=="Run" then now else now+p.rest,gait=gait}
			if edge then c.dirty=true end
		end
	end
	if p.winded~=winded then c.dirty=true end
end

function Motion:step(p,dt)
	if not live(p) then
		if p.nudge or p.pulledBy or p.drag then self:unlink(p) end
		return
	end
	local c=self.ctx
	local root=p.root
	if p.railPress then self:vault(p,true,p.railPress) end
	if p.vault then vaultStep(c,p,p.vault) end
	if p.aloft and not p.vault then touchDown(p) end
	if p.drag then self:dragStep(p,dt) end
	if p.nudge then nudgeStep(c,p,p.nudge) end
	p.boosting=p.boostUntil>c.now
	-- Contact checks a headlong rush. An exposed operator can still
	-- sidestep, keep their cargo and respond to the entire wind-up.
	local brushes = c.hunter and c.hunter.brushes
	local brush = brushes and brushes[p.slot]
	local second = c.second and c.second.brushes and c.second.brushes[p.slot]
	if second and (not brush or second.at>brush.at) then brush=second end
	local slowed
	if brush and brush.root==root and c.now-brush.at < .85 and p.life=="Up"
		and not p.drag and not p.vault and not c.grid:ward(p.room) then
		slowed = if c.now-brush.at < .32 then Rules.Crouch else Rules.Walk
	end
	local desired=if c.phase=="Active" and not c.paused and not p.rejoining then Rules.wanted(p,c.climbing==true,
		p.boosting,slowed,root.AssemblyLinearVelocity*flat,root.CFrame.LookVector) else 0
	p.speed=Rules.ramp(p.speed,desired,dt)
	tell(p,"Brush",slowed)
	tell(p,"Pace",desired)
	if math.abs(p.hum.WalkSpeed-p.speed)>.01 then p.hum.WalkSpeed=p.speed end
	if p.life~=p.lastLife then
		p.lastLife=p.life
		root.Parent:SetAttribute("Condition",p.life)
	end
	if p.life=="Grabbed" and root.AssemblyLinearVelocity.Magnitude>1 then root.AssemblyLinearVelocity=Vector3.zero end
end
return Motion
