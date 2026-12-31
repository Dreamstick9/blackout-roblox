-- The belt is a shared, half-duplex channel. Only an opening makes noise.
local Story=require(game:GetService("ReplicatedStorage").Blackout.StoryLine)
local Set={}
Set.__index=Set

function Set.new(ctx)
	return setmetatable({ctx=ctx},Set)
end

local function alive(p)
	return p.connected and p.life=="Up" and not p.rejoining and p.root and p.root.Parent
end

local function carrier(c)
	local h=c.hunter
	if h and h.position and h.mode~="Dormant" and h.mode~="Recess" then
		return h,c.roomAt(h.position) or ""
	end
	return nil,"-"
end

function Set:stage()
	local c=self.ctx
	if self.epoch==c.epoch then return end
	self.epoch=c.epoch
	self.owner,self.session=nil,nil
	self.open,self.due,self.lastRoom,self.friend=nil,nil,nil,nil
	self.returned=nil
	self.ready,self.touched=0,c.now
	local n=c.night
	self.heard=n.kept.DeadSet=="heard"
	self.solo=n.size==1 and n.kept.MedicalMark~=nil
	if self.solo or not self.heard and n.kept.MedicalMark then
		self.due=c.now+n:dice(182)(20,40)
		self.friend=tonumber(n.kept.MedicalMark)
	end
end

local function close(self)
	local c=self.ctx
	self.open,self.owner,self.session=nil,nil,nil
	self.ready=c.now+20
	c.dirty=true
end

local function transmit(self,slot,kind)
	local c=self.ctx
	local _,room=carrier(c)
	self.lastRoom=room
	self.open={slot=slot,kind=kind,at=c.now,untilAt=c.now+(if kind=="Hand" then 3.5 else 3)}
	for _,p in c.crew do
		if alive(p) then c.noise(p.root.Position,14,"Impact",p.slot,"DeadSet") end
	end
	c.trace("DeadSet",kind.." / "..slot)
	c.dirty=true
end

function Set:press(p,id)
	local c=self.ctx
	if c.phase~="Active" or c.paused or c.climbing or c.crew[p.slot]~=p or not p.connected
		or p.rejoining or p.life~="Dead" or not p.death or self.epoch~=c.epoch then return false end
	if id=="0" then
		if self.owner==p and self.open and self.open.kind=="Hand" then close(self) end
		return true
	end
	if id~="1" or self.open or not self.heard or c.now<self.ready or c.night:talking() then return false end
	self.owner,self.session,self.touched=p,p.session,c.now
	transmit(self,p.slot,"Hand")
	return true
end

function Set:tick()
	local c=self.ctx
	local n=c.night
	local key=self.open
	if key then
		local p=self.owner
		if c.now>=key.untilAt or key.kind=="Hand" and (not p.connected or p.life~="Dead"
			or p.session~=self.session or c.crew[p.slot]~=p) then close(self) end
		return
	end
	local listener,friend
	for _,p in c.crew do
		if alive(p) then listener=p end
		if p.death then friend=p end
	end
	-- A milestone can bring the first casualty back before this tick.
	-- MedicalMark keeps their slot even after the death record is gone.
	if not self.heard and not self.due and (friend or n.kept.MedicalMark) then
		self.friend=if friend then friend.slot else tonumber(n.kept.MedicalMark)
		self.returned=not friend
		local at=if friend then friend.death.at else c.now
		self.due=at+n:dice(182)(20,40)
	end
	if not listener or c.now<self.ready or n:talking() then return end
	if self.due then
		if c.now<self.due then return end
		-- The return also starts the bay story. Speakers run later in this
		-- tick, so talking() alone misses a simultaneous opening.
		if self.returned and n.act==6 and n.tale and n.tale.bay then
			local _,said,named=Story.read(n.kept.Fed)
			if named and not said.marsh3 then return end
		end
		self.heard,self.due,self.touched=true,nil,c.now
		n.kept.DeadSet="heard"
		transmit(self,self.friend or listener.slot,"First")
		c.checkpoint:mark(n:row())
	elseif self.solo and self.heard and c.now>=self.touched+90 then
		local h,room=carrier(c)
		if h and room~="" and room~=self.lastRoom then
			self.touched=c.now
			transmit(self,listener.slot,"Lost")
		end
	elseif friend and self.heard and n.act>=4 and not n.kept.HisSet and c.now-self.touched>=30 and carrier(c) then
		local rate=n.rate
		local at=rate:may(c,listener,"HisSet",{seconds=3,near=false,shared=true})
		if not at or c.now<at then return end
		n.kept.HisSet="used"
		local heard=string.find(n.kept.Fed or "","reyes4",1,true)
		transmit(self,friend.slot,if heard then "Reyes" else "Knock")
		c.checkpoint:mark(n:row())
	end
end

function Set:snapshot()
	if self.ctx.climbing then return nil end
	local key=self.open
	if not key then return if self.heard then {ready=self.ready} else nil end
	local h,room=carrier(self.ctx)
	local row=table.clone(key)
	row.room=room
	if h then
		row.breath,row.cycle,row.out=h.breathAt,h.cycle,if h.hushUntil then 0 else h.out
		row.band=not self.ctx.night.facts.band
	end
	return row
end

return Set
