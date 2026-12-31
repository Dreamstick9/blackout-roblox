-- The bank of four tubes in Security, as far as it is true for everybody: that it is on, which
-- storey it shows, and which cameras have gone out. Seven cameras hang in the building, and all a
-- client needs to draw what they see it has already. BLACKOUT-Development/CameraRoom.md is the page.
--
-- It wakes the first time that Security has the power, from act three on, and from then to the lift
-- it runs on the batteries. The switch is one tap for the other storey.
--
-- Two things he does because there are cameras. He is asked for both as for any visit, the dealer
-- of scares is asked first, and neither touches a door, a lamp or anybody:
--   up        he comes past one, stops under it, gets up and lifts his face to it. He has heard it
--             whine. Three seconds later it is dark, and stays dark. Only where nobody has any more
--             work to do, never the lift, and never with anybody near. Disturbed, it lives
--   behind    once in a night, from act four on, for somebody who stays at the desk. He stands in the
--             doorway behind them, on the big tube. Without power in the room he comes to the
--             counter. What helps is what was learnt at the radio: standing still
--
-- An act module without facts. Night calls it ctx.night.eyes.
local Eyes=require(game:GetService("ReplicatedStorage").Blackout.CameraEyes)
local Rules=require(script.Parent.HunterRules)
local Cameras={}
Cameras.__index=Cameras
local V=Vector3.new
local flat=V(1,0,1)
local ROOM,ID,DOOR,COUNTER="L08","CamSwitch",Eyes.Door,Eyes.Counter
local THROW=.4
-- Who counts as somebody at the desk: this near to where one stands there.
local NEAR=9
Cameras.Near=NEAR
-- How many are dark at the most, by the act.
local MOST={0,0,1,3,4,5}
Cameras.Most=MOST
-- And how many the night owes by then. Mostly nobody sees him do it: he has had that room to himself for so many
-- seconds, with nobody in Security either, and it is dark when they come back. That is no visit, he does nothing
-- for it that he would not have done, and it asks nobody. Without this only one went dark in 48 acts four to six.
local OWED,ALONE={0,0,0,1,2,3},6
Cameras.Owed,Cameras.Alone=OWED,ALONE
-- Seconds between two of them, between two when nobody looks, into an act for that, and after
-- something has come between. How far he goes for it, and how far off everybody has to be.
local APART,UNSEEN,EARLY,AGAIN,WALK,CLEAR=150,240,90,60,60,30
-- From when he stands there: his face begins to come up, and it is dark.
local LIFT,OUT=1.6,4.6
local STAND={within={4,8},listen=5.4}
Cameras.Lift,Cameras.Out=LIFT,OUT
-- How long he takes to have his face up or down. The client's CameraStare has the same.
local RISE=.8
-- Behind somebody: so many of the last so many seconds at the desk, and how far he walks for it.
local STAYED,OF,FAR,SPENT,LATER=14,20,140,3,90
local QUIET_UP,QUIET_BEHIND=60,180
-- At a lit door he looks the way they are, and the lamps are none of his business there.
local FACE=DOOR+((Eyes.Stand-DOOR)*flat).Unit*2.1
-- What he may be in the middle of and still be asked.
local idle={Leave=true,Listen=true,Lurk=true}

local function shell()
	local folder=script.Parent
	local module=if typeof(folder)=="Instance" then folder:FindFirstChild("CameraShell") else folder.CameraShell
	local ok,made=pcall(require,module)
	return if ok then made else nil
end

function Cameras.new(ctx)
	local self=setmetatable({ctx=ctx,act=0,on=false,at=0,page="Lower",out={},here={}},Cameras)
	self.shell=shell()
	if self.shell then
		local ok,folder,blade=pcall(self.shell.build,ctx.world)
		if ok then self.folder,self.blade=folder,blade else warn("[BLACKOUT] CameraShell / "..tostring(folder)) end
	end
	return self
end

-- What is kept -----------------------------------------------------------------------------------
local function dark(self)
	local n=0
	for _ in self.out do n+=1 end
	return n
end
function Cameras:save()
	if not self.on then return "" end
	local list={}
	for id in self.out do table.insert(list,id) end
	table.sort(list)
	return ("on=1;page=%s;out=%s;last=%d;behind=%d;"):format(self.page,table.concat(list,","),math.floor(self.last or 0),if self.behind then 1 else 0)
end
local function recall(self)
	local kept={}
	for key,value in string.gmatch(self.ctx.night.kept.Cameras or "","(%w+)=([^;]*);") do kept[key]=value end
	self.on=kept.on=="1"
	-- It has been on for a long time. Nobody sees it wake twice.
	self.at=-60
	self.page=if Eyes.Pages[kept.page] then kept.page else "Lower"
	self.out={}
	for id in string.gmatch(kept.out or "","L%d%d") do if Eyes.List[id] and Eyes.List[id].under then self.out[id]=true end end
	local last=tonumber(kept.last)
	self.last=if last and last>0 then last else nil
	self.behind=kept.behind=="1"
end
-- Written down at once, and nobody has got anywhere by it: keep() would say that they had.
local function mark(self)
	local night=self.ctx.night
	night.kept.Cameras=self:save()
	self.ctx.checkpoint:mark(night:row())
	self.ctx.dirty=true
end
-- Seconds of the whole night, with every attempt in it.
local function hour(self) return (self.ctx.night.spent or 0)+self.ctx.now end

-- The switch --------------------------------------------------------------------------------------
local function away(self)
	local ctx=self.ctx
	ctx.haul:remove(ID)
	local part=ctx.handles[ID]
	if not part then return end
	ctx.handles[ID]=nil
	-- Whoever has thrown it still has a hand on this one for a moment. The next one is new.
	part:SetAttribute("Occupied",true)
	table.insert(self.old,{part=part,at=ctx.now+1.2})
end
local function sweep(self,all)
	for i=#self.old,1,-1 do
		local row=self.old[i]
		if all or self.ctx.now>=row.at then
			table.remove(self.old,i)
			row.part:Destroy()
		end
	end
end
local function putUp(self)
	local ctx=self.ctx
	away(self)
	if self.blade then self.shell.throw(self.blade,self.page) end
	local p=Instance.new("Part")
	p.Name=ID
	p.Size,p.Transparency,p.CFrame=V(.36,.36,.36),1,Eyes.Switch
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	p:SetAttribute("Page",self.page)
	ctx.handles[ID]=p
	self.row=ctx.haul:add(ID,{solver="Slide",part=p,catch=false,hands=1,seconds=THROW,hurried=THROW,label=Eyes.Labels[self.page],room=ROOM,
		onDone=function() self:switch() end})
	-- A click and no more, however hard it is thrown. Nobody is given away by a switch.
	self.row.nextNoise=math.huge
	p.Parent=ctx.world.Handles
end
-- Everybody has the same page.
function Cameras:switch()
	self.page,self.turned=Eyes.Other[self.page],self.ctx.now
	self.row=nil
	self.ctx.emit("EyeSwitch",Eyes.Switch.Position,self.page)
	self.ctx.trace("EyeSwitch",self.page)
	mark(self)
end

-- He -----------------------------------------------------------------------------------------------
local function lens(self,point)
	local h=self.ctx.hunter
	local root=h and h.root
	if point then
		self.faced={root=root,at=self.ctx.now}
		if root then
			root:SetAttribute("LensAt",workspace:GetServerTimeNow())
			root:SetAttribute("Lens",point)
		end
		return
	end
	local was=self.faced
	if not was then return end
	self.faced=nil
	if was.root and was.root.Parent then
		-- Down again as slowly as it came up, from as far as it had got.
		local left=math.min(RISE,self.ctx.now-was.at)
		was.root:SetAttribute("LensAt",workspace:GetServerTimeNow()+left)
		self.lowering={root=was.root,untilAt=self.ctx.now+left}
	end
end
local function lowered(self,all)
	local row=self.lowering
	if not row or not all and self.ctx.now<row.untilAt then return end
	self.lowering=nil
	if row.root.Parent then
		row.root:SetAttribute("Lens",nil)
		row.root:SetAttribute("LensAt",nil)
	end
end

-- He is in the building, and nothing has his ear, his hands or his feet.
local function free(self)
	local c=self.ctx
	local h=c.hunter
	if not c.allowHunter or type(h)~="table" or not h.position or not h.beats or not h.beats.visit or not h.nav or h.script then return nil end
	if h.held or h.vigil or h:busy() or h.mode=="Retreat" or h.mode=="Recess" or h.senses.memory then return nil end
	if h.beats.row or h.beats.over or h.beats.call then return nil end
	if h.task and not idle[h.task.kind] then return nil end
	local director=h.director
	if director.duct or director.charge or director:away() or director:resting() or c.finaleDark or c.shift.armed or c.shift.started then return nil end
	return h
end
local function standing(p)
	return p.connected and p.life=="Up" and not p.hide and not p.rejoining and p.root and p.root.Parent
end
local function atDesk(p)
	return standing(p) and ((p.root.Position-Eyes.Stand)*flat).Magnitude<=NEAR and math.abs(p.root.Position.Y-Eyes.Stand.Y)<5
end
local function watched(self,id)
	local on=false
	for _,shown in Eyes.Pages[self.page] do if shown==id then on=true end end
	if not on then return false end
	for _,p in self.ctx.crew do if atDesk(p) then return true end end
	return false
end
-- Whoever is there, on their feet or not. A dead one does not see it go.
local function crowded(self,id,at)
	for _,p in self.ctx.crew do
		if not p.connected or p.life=="Dead" or not p.root or not p.root.Parent then continue end
		if p.room==id or (p.root.Position-at).Magnitude<CLEAR then return true end
	end
	return false
end
function Cameras:may(id)
	local eye,night=Eyes.List[id],self.ctx.night
	if not eye.under or not eye.after or self.out[id] then return false end
	return night.facts[eye.after]==true or id=="L04" and self.stood==true
end

local function up(self,h)
	local c=self.ctx
	local now=c.now
	if now<self.nextUp or dark(self)>=(MOST[self.act] or 0) then return end
	local since=if self.last then hour(self)-self.last else math.huge
	if since<APART then return end
	local best,length
	for _,name in Eyes.Order do
		for _,page in Eyes.Pages do
			local id=page[name]
			if not id or not self:may(id) then continue end
			local at=Eyes.List[id].under
			if (at-h.position).Magnitude>WALK or c.grid:ward(id) or crowded(self,id,at) then continue end
			if not watched(self,id) and (since<UNSEEN or now-self.began<EARLY) then continue end
			local d=h.nav:distance(h.position,at,nil,false)
			if d<=WALK and (not length or d<length) then best,length=id,d end
		end
	end
	if not best or not c.night.rate:real(c,QUIET_UP) then return end
	local eye=Eyes.List[best]
	local visit={kind="Up",id=best}
	visit.row=h.beats:visit({to=eye.at,stand=eye.under,within=STAND.within,listen=STAND.listen,leave="Go",done=function() visit.over=true end})
	self.nextUp=now+AGAIN
	if visit.row then
		self.visit=visit
		c.trace("EyeUp",best)
	end
end

local function blind(self,id)
	local c=self.ctx
	self.out[id]=true
	self.last=math.max(1,hour(self))
	c.emit("EyeOut",Eyes.List[id].at,id)
	c.trace("EyeOut",id)
	mark(self)
end
local function alone(self,h)
	local c=self.ctx
	if type(h)~="table" or not c.allowHunter or not h.position or not h.beats or not h.nav or h.script or h.held or h:busy() or h.mode=="Grip"
		or c.finaleDark or c.shift.armed or c.shift.started or dark(self)>=(OWED[self.act] or 0) then
		self.aloneFor=0
		return
	end
	local id=c.roomAt(h.position)
	if id~=self.aloneIn then self.aloneIn,self.aloneFor=id,0 end
	local eye=Eyes.List[id]
	local seen=not eye or not self:may(id) or c.grid:ward(id) or crowded(self,id,eye.under)
	for _,p in c.crew do if p.connected and p.life~="Dead" and p.room==ROOM then seen=true end end
	self.aloneFor=if seen then 0 else (self.aloneFor or 0)+.5
	if self.aloneFor<ALONE or c.now-self.began<EARLY or self.last and hour(self)-self.last<APART then return end
	self.aloneFor=0
	blind(self,id)
end

local function lifting(self,h,visit)
	local c=self.ctx
	local row=visit.row
	if visit.over or h.beats.row~=row then
		lens(self)
		if self.look then self.look=nil c.dirty=true end
		self.visit,self.nextUp=nil,c.now+AGAIN
		return
	end
	if row.stage~="Stand" or visit.out then return end
	local age=c.now-row.at
	-- Somebody is coming. It is theirs then, and he only stands there.
	if crowded(self,visit.id,Eyes.List[visit.id].under) then
		visit.over=true
		return
	end
	if age>=LIFT and not self.faced then
		lens(self,Eyes.List[visit.id].at)
		self.look={room=visit.id,at=c.now}
		c.dirty=true
	end
	if age>=OUT then
		visit.out=true
		blind(self,visit.id)
	end
end

-- Seconds out of the last twenty that somebody has stood at the desk, one look a second.
local function stay(self)
	local c=self.ctx
	if c.now<self.nextLook then return end
	self.nextLook=c.now+1
	for slot=1,4 do
		local p=c.crew[slot]
		local seen=self.here[slot]
		-- A replacement or returning player starts their own watch.
		if not p or not p.connected or p.rejoining or p.life~="Up" then
			self.here[slot]=nil
			continue
		end
		if not seen or seen.user~=p.userId or seen.session~=p.session then
			seen={user=p.userId,session=p.session,samples={}}
			self.here[slot]=seen
		end
		table.insert(seen.samples,1,if atDesk(p) then 1 else 0)
		seen.samples[OF+1]=nil
	end
end
local function stayed(self)
	for slot=1,4 do
		local p,seen=self.ctx.crew[slot],self.here[slot]
		if not seen or not p or seen.user~=p.userId or seen.session~=p.session then continue end
		local n=0
		for _,k in seen.samples do n+=k end
		if n>=STAYED and atDesk(p) then return p end
	end
	return nil
end
-- By a way that does not cross the room they are in. Nobody is walked into from behind.
local function round(self,h)
	local points=h.nav:path(h.position,DOOR)
	if not points or self.ctx.roomAt(h.position)==ROOM then return nil end
	local length,last=0,h.position
	for _,point in points do
		local leg=(point-last).Magnitude
		for i=1,math.ceil(leg/3) do
			if self.ctx.roomAt(last:Lerp(point,i/math.ceil(leg/3)))==ROOM then return nil end
		end
		length+=leg
		last=point
	end
	return if length<=FAR then length else nil
end
local function behind(self,h)
	local c=self.ctx
	if self.behind or self.act<4 or c.now<self.nextBehind or not stayed(self) then return end
	if not round(self,h) or not c.night.rate:real(c,QUIET_BEHIND) then return end
	local visit={kind="Behind",stage="Door"}
	visit.row=h.beats:visit({to=if c.grid:ward(ROOM) then FACE else Eyes.Stand,stand=DOOR,within={9,14},listen=7,leave="Stay",done=function() visit.over=true end})
	self.nextBehind=c.now+LATER
	if visit.row then
		self.visit=visit
		c.trace("EyeBehind","It is coming")
	end
end
local function waiting(self,h,visit)
	local c=self.ctx
	local row=visit.row
	if visit.over or h.beats.row~=row then
		self.visit,self.nextBehind=nil,c.now+LATER
		return
	end
	if visit.stage=="Counter" then return end
	if row.stage=="Stand" and not self.behind and c.now-row.at>=SPENT then
		self.behind=true
		c.trace("EyeBehind","At the door")
		mark(self)
	end
	if row.stage~="Wait" then return end
	local there=false
	for _,p in c.crew do if standing(p) and p.room==ROOM then there=true end end
	if c.grid:ward(ROOM) or not there then
		h.beats:stop()
		h:leave("Visit over",Eyes.Stand)
		return
	end
	local on={kind="Behind",stage="Counter"}
	on.row=h.beats:visit({to=Eyes.Stand,stand=COUNTER,within={7,9},listen=8,leave="Go",done=function() on.over=true end})
	self.visit=if on.row then on else nil
end

-- The act ---------------------------------------------------------------------------------------------
function Cameras:stage(act)
	local ctx=self.ctx
	local fresh=self.epoch~=ctx.epoch
	self.act,self.began=act,ctx.now
	if not fresh then return end
	self.epoch=ctx.epoch
	-- He is a new body, and whatever was going on is over.
	self.faced,self.lowering,self.visit,self.look,self.turned,self.row,self.stood=nil,nil,nil,nil,nil,nil,nil
	self.here,self.nextLook,self.nextUp,self.nextBehind=self.here,0,0,0
	self.aloneIn,self.aloneFor=nil,0
	table.clear(self.here)
	self.old=self.old or {}
	sweep(self,true)
	if ctx.handles[ID] then
		local part=ctx.handles[ID]
		ctx.haul:remove(ID)
		ctx.handles[ID]=nil
		part:Destroy()
	end
	recall(self)
	if self.on and ctx.phase=="Active" then putUp(self) end
end

function Cameras:tick()
	local c=self.ctx
	if not self.old then return end
	sweep(self)
	lowered(self)
	if not self.on then
		if self.act<3 or not c.grid:machine(ROOM) then return end
		self.on,self.at=true,c.now
		c.trace("EyeWake","")
		mark(self)
		putUp(self)
	elseif not self.row then putUp(self) end
	stay(self)
	if self.act==3 and not self.stood then
		local dial=c.night.dial
		local door=dial and dial.door
		if door and door:there() then self.stood=true end
	end
	local h=c.hunter
	local visit=self.visit
	if visit then
		-- The lift takes precedence even halfway through a stare or a doorway wait.
		if c.shift.armed or c.shift.started or c.finaleDark or c.climbing then
			if h.beats.row==visit.row then h.beats:stop() end
			lens(self)
			lowered(self,true)
			self.visit,self.look=nil,nil
			c.dirty=true
			return
		end
		if visit.kind=="Up" then lifting(self,h,visit) else waiting(self,h,visit) end
		return
	end
	-- Twice a second is often enough to think of something.
	if c.now<(self.nextThought or 0) and c.now>=(self.nextThought or 0)-1 then return end
	self.nextThought=c.now+.5
	alone(self,h)
	h=free(self)
	if not h then return end
	behind(self,h)
	if not self.visit then up(self,h) end
end

function Cameras:snapshot()
	local out={}
	for id in self.out do out[id]=true end
	return {on=self.on,at=if self.on then self.at else nil,page=self.page,turned=self.turned,out=out,
		look=if self.look then {room=self.look.room,at=self.look.at} else nil}
end

return Cameras
