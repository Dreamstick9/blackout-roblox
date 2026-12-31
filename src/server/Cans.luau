-- Eight loose tins on the floor, where people walk. A boot sends one six to ten studs along
-- the floor, and that is heard a long way off. Whoever goes low steps over it, and whoever
-- has a light on the floor goes round it.
--
-- Fourteen places, eight a night: three in Storage, two in the Cafeteria and three in the
-- passages. Each is beside the line that people walk and not on it, on level floor, and
-- none is within twelve studs of a locker, a power board, a string of tins or the board
-- for the fuses: nobody treads on one while they are running for their life to a door
-- that they know. One that has been kicked stays where it came to rest, all night.
--
-- When he has lain down some of them are by his bed (Hats). collect(spots, watched) takes those
-- that somebody has kicked first and puts them there, and nobody treads on one of these.
--
-- Part of Signed. snapshot() and save() are the same line, "x y z turn|" for each of them,
-- the middle of the tin on the floor and which way it lies.
local Cans={}
Cans.__index=Cans
local V,UP=Vector3.new,Vector3.yAxis
local FLAT=V(1,0,1)
Cans.Places={
	{room="L01",at=V(-56.3,6,-99.2)},
	{room="L01",at=V(-56.6,6,-108.4)},
	{room="L01",at=V(-62,6,-115.6)},
	{room="L01",at=V(-75.4,6,-117.6)},
	{room="L01",at=V(-60.4,6,-102.4)},
	{room="L04",at=V(-22.4,0,63.4)},
	{room="L04",at=V(-22.8,0,58.8)},
	{room="L04",at=V(2.6,0,60.9)},
	{room="L04",at=V(2.4,0,55.2)},
	{room="",at=V(-78.2,6,-70.5)},
	{room="",at=V(-24,6,-113.8)},
	{room="",at=V(27,6,-116.1)},
	{room="",at=V(-45.2,0,-32.2)},
	{room="",at=V(39.1,12.5,-37)},
}
Cans.Take={L01=3,L04=2,[""]=3}
Cans.Apart=12
-- How loud, how near the middle of a body has to come to it, and how fast.
Cans.Loud=40
local BOOT,MOVING=1.15,3
-- How far it goes, how fast it comes to rest, and the breath after that.
local SHORT,FAR,BRAKES,RESTS=6,10,7.5,1.2
-- It never stops this near to one of those, however often it is kicked.
local CLEAR=Cans.Apart
-- Half as thick as it is.
local THICK=.17
-- What stands this near to his bed is his.
local BED,HIS=V(80,12.5,78.7),9
local KEEP={Hide=true,Panel=true}

local function hash(...)
	local state=17
	for _,n in {...} do state=(state*48271+math.floor(n)*7919+101)%2147483647 end
	return state/2147483647
end
local function flat(v) return v*FLAT end

-- Everything that somebody goes to in a hurry.
local function havens(ctx)
	local out={}
	for id,h in ctx.handles do
		if type(h)~="userdata" and typeof(h)~="Instance" then continue end
		if KEEP[h:GetAttribute("Kind")] or string.match(id,"^Seat") then table.insert(out,h.CFrame.Position) end
	end
	return out
end
local function crowded(self,at,far)
	-- A crew can move a string after the draw. Keep the full span clear, even
	-- when a kick would send a tin past the end furthest from the handle.
	local strings=self.ctx.night.strings
	for _,row in if strings then strings.rows else {} do
		if row.place~="Up" then continue end
		local way=strings.by[row.way]
		local span=flat(way.b-way.a)
		local along=math.clamp(flat(at-way.a):Dot(span)/span:Dot(span),0,1)
		if math.abs(way.mid.Y-at.Y)<8 and flat(at-way.a-span*along).Magnitude<far then return true end
	end
	for _,h in self.havens do if math.abs(h.Y-at.Y)<8 and flat(h-at).Magnitude<far then return true end end
	return false
end
-- The floor right here, if it is level and at the height that it ought to be.
local function floor(self,at)
	local hit=workspace:Raycast(at+UP*.7,-UP*1.4,self.ctx.rays)
	return if hit and hit.Normal.Y>.99 then hit.Position else nil
end

function Cans.new(ctx,owner)
	return setmetatable({ctx=ctx,owner=owner,list={},was={},havens={}},Cans)
end

-- Tonight's, in an order that the seed makes. A place with something standing on it is
-- left out, and so is one whose floor is not there.
local function draw(self,seed)
	local left=table.clone(Cans.Take)
	local order={}
	for i in Cans.Places do table.insert(order,{i=i,s=hash(seed,i,211)}) end
	table.sort(order,function(a,b) return a.s<b.s end)
	local out={}
	for _,row in order do
		local place=Cans.Places[row.i]
		if left[place.room]<=0 or crowded(self,place.at,Cans.Apart) then continue end
		local at=floor(self,place.at)
		if not at then continue end
		left[place.room]-=1
		table.insert(out,{at=at,turn=math.floor(hash(seed,row.i,223)*180)})
	end
	return out
end

local function write(self)
	local text=""
	for _,can in self.list do text..=("%.1f %.2f %.1f %d|"):format(can.at.X,can.at.Y,can.at.Z,can.turn) end
	self.text=text
end

function Cans:stage(_,_,saved)
	local ctx=self.ctx
	local seed=ctx.night.seed
	if self.epoch==ctx.epoch and self.seed==seed then return end
	self.epoch,self.seed=ctx.epoch,seed
	self.havens=havens(ctx)
	table.clear(self.was)
	self.list={}
	for x,y,z,turn in string.gmatch(saved or "","(%S+) (%S+) (%S+) (%S+)|") do
		x,y,z,turn=tonumber(x),tonumber(y),tonumber(z),tonumber(turn)
		if x and y and z and turn then table.insert(self.list,{at=V(x,y,z),turn=turn}) end
	end
	if not self.list[1] then self.list=draw(self,seed) end
	write(self)
end

-- As far as the floor goes on and nothing stands in the way of it.
local function roll(self,from,way,far)
	local hit=workspace:Raycast(from+UP*THICK,way*(far+.4),self.ctx.rays)
	if hit then far=math.min(far,flat(hit.Position-from).Magnitude-.4) end
	local got=0
	for step=.5,far,.5 do
		local at=from+way*step
		local on=floor(self,at)
		if not on or math.abs(on.Y-from.Y)>.08 or crowded(self,at,CLEAR) then break end
		got=step
	end
	return got,hit
end

function Cans:kick(i,p,from,here)
	local ctx,can=self.ctx,self.list[i]
	local way=flat(here-from).Unit
	-- Off the side of the boot, not straight ahead of whoever it was.
	local off=flat(can.at-here)
	off-=way*off:Dot(way)
	local side=if off.Magnitude>.05 then off.Unit elseif can.turn%2==0 then way:Cross(UP) else -way:Cross(UP)
	self.kicks=(self.kicks or 0)+1
	local dice=hash(self.seed,i,self.kicks,227)
	way=(way+side*(.25+.35*dice)).Unit
	local far=if p.sprint then FAR else SHORT+(FAR-SHORT)*dice
	local went,wall=roll(self,can.at,way,far)
	if went<SHORT and wall then
		-- Off the wall, and away along it.
		local n=flat(wall.Normal)
		if n.Magnitude>.5 then
			n=n.Unit
			local back=way-n*2*way:Dot(n)
			local more=roll(self,can.at,back,far)
			if more>went then way,went=back,more end
		end
	end
	-- At a refuge or the edge of a step the boot can glance either way.
	-- Keep the longest safe run if there is no clear six-stud path.
	if went<SHORT then
		local along=way
		local across=way:Cross(UP)
		for _,direction in {across,-across,-along} do
			local more=roll(self,can.at,direction,far)
			if more>went then way,went=direction,more end
			if went>=SHORT then break end
		end
	end
	local at=can.at
	can.at+=way*went
	-- Its length lies across the way that it went.
	can.turn=math.floor(math.deg(math.atan2(-way.X,-way.Z))+.5)%360
	can.free,can.kicked=ctx.now+2*went/BRAKES+RESTS,true
	write(self)
	ctx.emit("CanKick",at,tostring(i))
	ctx.noise(at,Cans.Loud,"Impact",p.slot,"Can"..i)
	ctx.trace("Can",("%d / %d / %.1f"):format(i,p.slot,went))
	self.owner:write()
end

-- A boot against it, on the way from there to here. Whoever goes low steps over it.
function Cans:tick(dt)
	local ctx=self.ctx
	local now=ctx.now
	for slot,p in ctx.crew do
		local root=p.root
		if not p.connected or p.rejoining or p.life~="Up" or p.waking or p.hide or not root or not root.Parent then self.was[slot]=nil continue end
		local here,from=root.Position,self.was[slot]
		self.was[slot]=here
		if not from or p.crouch or dt<=0 then continue end
		local d=flat(here-from)
		local went=d.Magnitude
		-- Nobody walks as far as that between two of these. They were put there.
		if went<MOVING*dt or went>40*dt+1 then continue end
		for i,can in self.list do
			if now<(can.free or 0) or (can.at-BED).Magnitude<HIS or math.abs(here.Y-3-can.at.Y)>1.3 then continue end
			local to=flat(can.at-from)
			local t=math.clamp(to:Dot(d)/(went*went),0,1)
			if (to-d*t).Magnitude<BOOT then self:kick(i,p,from,here) break end
		end
	end
end

function Cans:collect(spots,watched)
	local list={}
	for i,can in self.list do
		if (can.at-BED).Magnitude>=HIS and self.ctx.now>=(can.free or 0) and not watched(can.at) then
			table.insert(list,{can=can,s=(if can.kicked then 0 else 10)+hash(self.seed or 0,i,229)})
		end
	end
	table.sort(list,function(a,b) return a.s<b.s end)
	local n=0
	for i,at in spots do
		local row=list[i]
		if not row then break end
		-- Set down side by side, and not one of them quite like the other.
		row.can.at,row.can.turn,row.can.kicked=at,78+math.floor(hash(self.seed or 0,i,233)*24),nil
		n+=1
	end
	if n>0 then
		write(self)
		self.owner:write()
		self.ctx.dirty=true
	end
	return n
end

function Cans:save() return self.text or "" end
function Cans:snapshot() return self.text end
return Cans
