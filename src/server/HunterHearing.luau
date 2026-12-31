--!nonstrict
-- A room or one straight corridor span is a sound cell. Connect adjacent
-- cells only at the survey marks. There is no ray shortcut across other
-- rooms, and closing a shutter changes attenuation, never connectivity.
local Rules = require(script.Parent.HunterRules)
local Hearing = {}
Hearing.__index = Hearing
local flat = Vector3.new(1,0,1)

local function link(a, b, node)
	local out = {next=b,node=node}
	local back = {next=a,node=node}
	out.reverse,back.reverse = back,out
	table.insert(a,out)
	table.insert(b,back)
end

function Hearing.new(ctx,nodes)
	local lanes = {}
	for _,node in nodes do
		if not node.lane then continue end
		local lane = lanes[node.lane] or {}
		lane[node.knot]=node
		lanes[node.lane]=lane
	end
	if not next(lanes) then return nil end
	local self = setmetatable({ctx=ctx,rooms={},spans={},gates={}},Hearing)
	local names = {}
	for name in lanes do table.insert(names,name) end
	table.sort(names)
	for _,name in names do
		local lane = lanes[name]
		-- Every span on the same deck crossing shares its two signed ends,
		-- in survey order. A brass lane's internal key only names its leaf.
		local passage = lane[1].room.."–"..lane[#lane].room
		local cell
		for i=1,#lane do
			local node = lane[i]
			if node.room~="" then self.rooms[node.room]=self.rooms[node.room] or {room=node.room} end
			if i==1 then cell=self.rooms[node.room] end
			local adjacent = self.rooms[node.room]
			if i<#lane then
				local axis = lane[i+1].point-node.point
				local length = (axis*flat).Magnitude
				local dir=axis*flat/length
				adjacent = {origin=node.point,axis=axis,dir=dir,side=dir:Cross(Vector3.yAxis),
					run=length,shape=node.shape,passage=passage}
				table.insert(self.spans,adjacent)
				if node.gate then
					self.gates[node.gate]={node=node,dir=adjacent.dir}
					cell.endGate,adjacent.startGate=node,node
					cell.beyond,adjacent.behind=adjacent,cell
				end
			end
			link(cell,adjacent,node)
			cell=adjacent
		end
	end
	return self
end

-- At a high latch, use the actual sill on the same floor. A closed leaf
-- remains solid. Investigate from the near face, clear of the barrier.
function Hearing:latch(id,here)
	local edge = self.gates[id]
	if not edge then return nil end
	local n = edge.node
	if not n.shut then return n.point end
	local side = if (here-n.point):Dot(edge.dir)<0 then -1 else 1
	return n.point+edge.dir*(side*2.35)
end

function Hearing:locate(point,other)
	-- The wash room is a bulge of the passage it opens on. A sound in there is at its door.
	local lane = self.ctx.lane
	if lane then point,other = lane(point),lane(other) end
	local room = self.rooms[self.ctx.roomAt(point)]
	if room then return room end
	local best,score,alignment
	for _,span in self.spans do
		local delta = point-span.origin
		local side = delta:Dot(span.side)
		if math.abs(side)>span.shape.X+.015 then continue end
		local along = delta:Dot(span.dir)
		-- The same cut planes as the two walls. An oblique entrance
		-- can extend several studs beyond the end of its centreline.
		if along<span.shape.Y*side-.0001 or along>span.run+span.shape.Z*side+.0001 then continue end
		local t = along/span.run
		local height = delta.Y-span.axis.Y*t
		if height < -1.8 or height>9.6 then continue end
		local d2 = side*side
		-- Disambiguate at the plane itself. A latch can radiate into
		-- either side without first passing through its own shutter.
		local toward = (other-point):Dot(span.dir)*(if t<.5 then 1 else -1)
		-- On diagonal runs the two Vector3 projections of the same knot
		-- differ by a few ulps. Compare squared distances with a tolerance.
		if not score or d2<score-1e-6 or (math.abs(d2-score)<=1e-6 and toward>alignment) then
			best,score,alignment=span,d2,toward
		end
	end
	if best then
		-- The exact plane belongs to both spaces. Even a listener facing
		-- the back of the gate might arrive by the shorter, opposite route.
		local along=(point-best.origin):Dot(best.dir)
		if best.behind and math.abs(along)<.0001 then return best,best.behind end
		if best.beyond and math.abs(along-best.run)<.0001 then return best,best.beyond end
	end
	return best
end

-- The sound is at the actual collision. Place the investigation on the
-- floor inside that same cell, away from the wall and the closed blade.
function Hearing:approach(physics,point,ear)
	local span=self:locate(point,ear)
	if not span then return nil end
	local target
	if span.room then
		local box=self.ctx.rooms[span.room]
		local base=box.CFrame:PointToObjectSpace(point)
		local x,z=box.Size.X*.5-Rules.Radius-.2,box.Size.Z*.5-Rules.Radius-.2
		target=box.CFrame*Vector3.new(math.clamp(base.X,-x,x),Rules.Height-box.Size.Y*.5,math.clamp(base.Z,-z,z))
	else
		local delta=point-span.origin
		local side=span.shape.X-Rules.Radius*(math.abs(span.dir.X)+math.abs(span.dir.Z))-.18
		local offset=math.clamp(delta:Dot(span.side),-side,side)
		local lo,hi=span.shape.Y*offset,span.run+span.shape.Z*offset
		if span.startGate and span.startGate.shut then lo=2.65 end
		if span.endGate and span.endGate.shut then hi=span.run-2.65 end
		local along=math.clamp(delta:Dot(span.dir),lo,math.max(lo,hi))
		target=span.origin+span.axis*(along/span.run)+span.side*offset
	end
	local feet=physics:support(target)
	if feet and physics:fitted(feet) and not physics:protected(feet) then return feet end
	return nil
end

-- A running wheel masks its own operating area once. All three work
-- motors require primary, so at most one such area is active. A cell
-- is traversed as one segment between consecutive aperture centres.
local function segment(ctx,cell,a,b)
	local d = b-a
	local length = d.Magnitude
	local running = ctx.jobs and ctx.jobs.running
	if not cell.room or not running or length<.001 then return length end
	for id in running do
		local wheel = ctx.handles[id]
		if not wheel or wheel:GetAttribute("Room")~=cell.room then continue end
		local delta = wheel.Position-a
		local near = delta-d*math.clamp(delta:Dot(d)/(length*length),0,1)
		if near.Magnitude<=ctx.rules.Reach then return length+6 end
	end
	return length
end

local function loss(node)
	if node.gate then return if node.shut then 18 else 3 end
	return if node.room~="" then 3 else 0
end

function Hearing:distance(a,b,limit)
	local start,start2 = self:locate(a,b)
	local goal,goal2 = self:locate(b,a)
	if not start or not goal then return math.huge end
	if start==goal or start==goal2 or start2==goal or (start2 and start2==goal2) then
		return segment(self.ctx,start,a,b)
	end
	-- Bounded Dijkstra. Often a single nearby aperture can be reached
	-- before the loudness budget runs out. Search both directions at a fork.
	local best = math.huge
	local queued,dist = {},{}
	local cell,here,travel,previous = start,a,0,nil
	repeat
		if cell==goal or cell==goal2 then
			best=math.min(best,travel+segment(self.ctx,cell,here,b))
		else
			for i=1,#cell do
				local portal = cell[i]
				if portal==previous then continue end
				local nextCost = travel + segment(self.ctx,cell,here,portal.node.point) + loss(portal.node)
				if nextCost>math.min(best,limit or math.huge) or nextCost>=(dist[portal] or math.huge) then continue end
				if not dist[portal] then table.insert(queued,portal) end
				dist[portal]=nextCost
			end
		end
		if start2 then
			cell,start2=start2,nil
			continue
		end
		local index
		travel=best
		for i,entry in queued do
			if dist[entry]<travel then index,travel=i,dist[entry] end
		end
		if not index then break end
		local via=queued[index]
		queued[index]=queued[#queued]
		queued[#queued]=nil
		cell,here,previous=via.next,via.node.point,via.reverse
	until false
	return best
end

return Hearing
