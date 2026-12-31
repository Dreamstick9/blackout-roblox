-- Lockers a person can shut themselves in. The body is anchored where the server
-- put it and stays inside until it leaves, is pulled out, or stops existing.
-- p.hide is the only occupancy record. Every way out goes through one function.
local Shell=require(script.Parent.HideShell)
local Path=require(game:GetService("ReplicatedStorage").Blackout.RailPath)
local Hides={}
Hides.__index=Hides
local V,C=Vector3.new,CFrame.new
local flat=V(1,0,1)
local GROUP="BlackoutLocker"
-- A person steps out into STAND. A creature with its ear to the door is at
-- FRONT, near enough to hold whoever that is without standing in them.
local STAND,FRONT=2.3,3.6
local HOLD=.3

-- Floor centre and the way each one faces. The first `use` clear sites of a
-- room are built. The rest stand in if a later fixture has taken a place.
local E,W,N,S=V(1,0,0),V(-1,0,0),V(0,0,-1),V(0,0,1)
local sites={
	{room="L01",use=2,{V(-67.5,6,-85.6),N},{V(-87.4,6,-103.3),E}},
	{room="L02",use=2,{V(-22.4,12.5,-83),E},{V(-6.3,12.5,-105.4),S},{V(27,12.5,-105.4),S}},
	{room="L03",use=2,{V(87.5,6,-85.6),N},{V(91.4,6,-105),W}},
	{room="L04",use=2,{V(5,0,40.6),S},{V(10.7,0,75.4),N}},
	{room="L05",use=2,{V(24,0,24.4),N},{V(-28.4,0,-6.5),E},{V(28.4,0,9),W}},
	{room="L06",use=2,{V(86,0,18.4),N},{V(57.6,0,-12.3),E},{V(99.5,0,-18.4),S}},
	{room="L07",use=2,{V(67.2,12.5,57.6),S},{V(50.6,12.5,74.7),E},{V(81.5,12.5,90.4),N}},
	{room="L08",use=1,{V(-58.3,0,110.4),N},{V(-86,0,110.4),N},{V(-54.6,0,107.5),W}},
	{room="L09",use=2,{V(-93,12.5,22.4),N},{V(-66.6,12.5,-19.5),W},{V(-105,12.5,-22.4),S}},
}

-- Legs belong to the crew's collision group. Rays and sweeps ask as Default,
-- which this group ignores, so a closed door is still open to both.
local function legsOnly(parts)
	local physics=game:GetService("PhysicsService")
	local ok=pcall(function()
		if not physics:IsCollisionGroupRegistered(GROUP) then physics:RegisterCollisionGroup(GROUP) end
		physics:CollisionGroupSetCollidable(GROUP,"Default",false)
		for _,p in parts do p.CollisionGroup=GROUP end
	end)
	if not ok then return end
	for _,p in parts do p.CanCollide=true end
end

local function clear(filter,base)
	return #workspace:GetPartBoundsInBox(base*C(0,4.1,0),V(2.8,6.8,2.3),filter)==0
		and #workspace:GetPartBoundsInBox(base*C(0,2.7,-FRONT),V(2.8,3.7,2.8),filter)==0
end

local function place(self,group,room,site,number)
	local ctx=self.ctx
	local base=CFrame.lookAt(site[1],site[1]+site[2])
	local id=("Hide%02d"):format(number)
	-- Coat numbers run on from a hall nobody has been in for years.
	local model,threshold=Shell.build(id,number*7%89+10,base,number)
	model:SetAttribute("Room",room)
	model.Parent=group
	local inside=base*C(0,Shell.Floor+3,.25)
	local stand=base*C(0,3,-STAND)
	local h=Instance.new("Part")
	h.Name=id
	h.Size,h.CFrame=V(.9,1.4,.06),base*C(0,4.05,-1.46)
	h.Anchored,h.CanCollide,h.CanTouch,h.CanQuery=true,false,false,false
	h.CastShadow=false
	h.Transparency=1
	h:SetAttribute("Kind","Hide")
	h:SetAttribute("Label","Hide")
	h:SetAttribute("Hold",HOLD)
	h:SetAttribute("Room",room)
	h:SetAttribute("Inside",inside)
	h:SetAttribute("Stand",stand)
	h:SetAttribute("Occupied",false)
	h.Parent=ctx.world.Handles
	ctx.handles[id]=h
	local row={id=id,room=room,face=site[2],front=site[1]+site[2]*FRONT,slot=nil}
	table.insert(self.rows,row)
	self.index[id]={row=row,handle=h,model=model,inside=inside,stand=stand}
	return threshold
end

function Hides.new(ctx)
	local self=setmetatable({ctx=ctx,rows={},index={}},Hides)
	local group=Instance.new("Folder")
	group.Name="Hides"
	local filter=OverlapParams.new()
	filter.FilterType=Enum.RaycastFilterType.Include
	filter.FilterDescendantsInstances={ctx.world.Scenery,ctx.world.Gates}
	filter.RespectCanCollide=true
	filter.MaxParts=1
	local doors={}
	for _,room in sites do
		if not ctx.rooms[room.room] then continue end
		local left=room.use
		for _,site in ipairs(room) do
			if left==0 then break end
			if not clear(filter,CFrame.lookAt(site[1],site[1]+site[2])) then
				warn("[BLACKOUT] Locker site taken",room.room,site[1])
				continue
			end
			left-=1
			table.insert(doors,place(self,group,room.room,site,#self.rows+1))
		end
	end
	legsOnly(doors)
	group.Parent=ctx.world.Scenery
	return self
end

-- One live table, in a fixed order: {id, room, front, face, slot}. front is
-- clear floor with space for a creature to stand on it facing the door. face
-- points out of the door and slot is whoever is inside. Read it, never write.
function Hides:list()
	return self.rows
end

function Hides:canEnter(p,id)
	local spot=self.index[id]
	if not spot then return false,"Nothing to open" end
	if spot.row.slot and spot.row.slot~=p.slot then return false,"Somebody is in there" end
	return p.life=="Up" and not p.hide and not p.hand and not p.drag and not p.pulledBy and not p.vault
end

local function anchor(p,yes)
	local root=p.root
	if not root or not root.Parent then return end
	root.Anchored=yes
	-- An anchored body belongs to the server. Hand it back at once instead of
	-- leaving the first steps out of the door to the automatic assignment.
	if not yes and p.player then pcall(function() root:SetNetworkOwner(p.player) end) end
end

function Hides:enter(p,id)
	local ok,why=self:canEnter(p,id)
	if not ok then return false,why end
	local c=self.ctx
	local spot=self.index[id]
	c.motion:cancelNudges(p)
	c.hands:wind(p,false)
	p.lampBefore=p.lamp
	c.hands:setLamp(p,false)
	p.sprint,p.crouch,p.railPress,p.selected=false,false,nil,0
	p.hide,spot.row.slot=id,p.slot
	spot.handle:SetAttribute("Occupied",true)
	anchor(p,true)
	c:position(p,spot.inside)
	-- A reconnect comes back to the floor outside, never through steel.
	p.lastPose=spot.stand
	c.emit("HideIn",spot.handle.CFrame.Position,id)
	c.noise(spot.handle.CFrame.Position,c.rules.Noise.Hide,"Hide",p.slot,id)
	c.trace("Hide",id.." / slot "..p.slot)
	c.dirty=true
	return true
end

-- The authored place first, then a step to either side. A person may walk out
-- into the dark beside the creature, but not into the middle of it.
local function exit(c,spot)
	local best,most=spot.stand,-math.huge
	for _,x in {0,-1.5,1.5} do
		local at=spot.stand*C(x,0,0)
		if x~=0 then
			local floor=Path.support(c,at.Position,.75)
			if not floor or workspace:Blockcast(spot.stand,Path.body,at.Position-spot.stand.Position,c.rays) then continue end
			at=CFrame.new(floor)*at.Rotation
		end
		local room=4
		for _,body in {c.hunter,c.second} do
			if body.position then room=math.min(room,((body.position-at.Position)*flat).Magnitude) end
		end
		for _,q in c.crew do
			if q.connected and not q.hide and q.root and q.root.Parent then
				room=math.min(room,1.5+((q.root.Position-at.Position)*flat).Magnitude)
			end
		end
		if room>most+.05 then best,most=at,room end
	end
	return best
end

-- forced covers every way out that nobody chose. It cannot fail, and it does
-- not need a body: a character that is already gone only gives up its place.
function Hides:leave(p,forced)
	local id=p.hide
	if not id then return false end
	local c=self.ctx
	local spot=self.index[id]
	p.hide=nil
	local lamp=p.lampBefore
	p.lampBefore=nil
	if spot then
		spot.row.slot=nil
		spot.handle:SetAttribute("Occupied",false)
	end
	if spot and p.root and p.root.Parent then
		c:position(p,if forced then spot.stand else exit(c,spot))
		p.speed=0
	end
	anchor(p,false)
	c.dirty=true
	if spot then
		c.emit("HideOut",spot.handle.CFrame.Position,id)
		if not forced then
			c.noise(spot.handle.CFrame.Position,c.rules.Noise.Hide,"Hide",p.slot,id)
			if lamp then c.hands:setLamp(p,true) end
		end
	end
	return true
end

-- The creature has opened the door. Its victim is on the floor in front of it
-- when this returns, free to be held, and the light stays out.
function Hides:evict(p)
	self:leave(p,true)
	return if p.root then p.root.CFrame else CFrame.identity
end

function Hides:reset()
	for _,p in self.ctx.crew do
		if p.hide then
			p.hide,p.lampBefore=nil,nil
			anchor(p,false)
		end
	end
	for _,spot in self.index do
		spot.row.slot=nil
		spot.handle:SetAttribute("Occupied",false)
	end
end
return Hides
