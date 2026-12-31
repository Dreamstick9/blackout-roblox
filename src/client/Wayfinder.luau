-- Shortest legal walk to the next work surface. The graph is shared with
-- the lab, but this route only reads public shutters and physical markers.
local Wayfinder={}
Wayfinder.__index=Wayfinder
local up=Vector3.yAxis
local body=Vector3.new(1.88,3.54,1.88)
local function clear(self,a,b)
	local delta=b-a
	if delta.Magnitude<.05 then return true end
	if math.abs(delta.Y)>delta.Magnitude*.42+.35 then return false end
	return not workspace:Blockcast(CFrame.new(a),body,delta,self.rays)
end
function Wayfinder.new(world)
	local self=setmetatable({world=world,nodes={},index={},gates={},visible={},queue={}},Wayfinder)
	local rays=RaycastParams.new()
	rays.IncludeInstances={world.Scenery,world.Gates}
	rays.RespectCanCollide=true
	rays.IgnoreWater=true
	self.rays=rays
	return self
end

-- Connect as a batch. A client that joined before the atlas arrived
-- must never route a one-way edge to a missing piece of the floor.
local function link(self)
	local folder=self.world:FindFirstChild("Navigation")
	if not folder then return false end
	local parts=folder:GetChildren()
	if self.nodeCount==#parts then return true end
	self.nodeCount,self.destination=nil,nil
	local nodes,index,gates={},{},{}
	for _,part in parts do
		if not part:IsA("BasePart") then continue end
		local n={point=part.CFrame.Position+up*1.4,id=part.Name,gate=part:GetAttribute("Gate"),
			room=part:GetAttribute("Room"),links=part:GetAttribute("Links"),edges={}}
		if not n.links then return false end
		index[n.id]=n
		table.insert(nodes,n)
		if n.gate then table.insert(gates,n) end
	end
	if not index.L09 then return false end
	local inserts={}
	for _,n in nodes do
		for id in n.links:gmatch("[^,%s]+") do
			local neighbor=index[id]
			if not neighbor then return false end
			if n.id>=id then continue end
			local length=(neighbor.point-n.point).Magnitude
			local segments=math.ceil(length/16)
			local from=n
			for i=1,segments do
				local to=neighbor
				if i<segments then
					to={point=n.point:Lerp(neighbor.point,i/segments),id=n.id.."/"..id.."/"..i,
						room=if n.room==neighbor.room then n.room else "",edges={}}
					table.insert(inserts,to)
				end
				from.edges[to],to.edges[from]=length/segments,length/segments
				from=to
			end
		end
	end
	for _,n in inserts do table.insert(nodes,n) end
	self.nodes,self.index,self.gates,self.nodeCount=nodes,index,gates,#parts
	return true
end

-- Get in front of a counter before aiming at its handle. The lift
-- lever is operated from inside the car. A loose item can move anywhere.
local function approach(self,key,room,part,goal)
	local center=self.index[room]
	if not center or not part then return goal end
	local direction=part.CFrame.LookVector
	if part:GetAttribute("Kind")=="Pickup" then
		local home=self.world.Markers:FindFirstChild(key)
		if not home or (goal-home.CFrame.Position).Magnitude>1.6 then
			return Vector3.new(goal.X,center.point.Y,goal.Z)
		end
		direction=home.CFrame.LookVector
	end
	local stand=goal+direction*(if key=="Arm" then -3.7 else 3.45)
	return Vector3.new(stand.X,center.point.Y,stand.Z)
end
local function order(a,b)
	return a.score<b.score or a.score==b.score and a.id<b.id
end

-- Cost to the goal at each junction. Queue a changed node once per
-- relaxation. Only a new target or shutter state rebuilds this table.
local function solve(self,point,room)
	local queue,candidates=self.queue,self.visible
	table.clear(queue)
	table.clear(candidates)
	for _,n in self.nodes do
		n.cost,n.queued=nil,nil
		if n.closed or room~="" and room~=n.room then continue end
		local distance=(n.point-point).Magnitude
		if distance>40 then continue end
		n.score=distance
		table.insert(candidates,n)
	end
	table.sort(candidates,order)
	for i=1,math.min(#candidates,8) do
		local n=candidates[i]
		if clear(self,n.point,point) then
			n.cost,n.queued=n.score,true
			table.insert(queue,n)
			if #queue==3 then break end
		end
	end
	-- Last-contact pings can sit against furniture. Reach the room even
	-- when no walking strip touches the exact position of the call.
	if #queue==0 and candidates[1] then
		local near=candidates[1]
		near.cost,near.queued=near.score,true
		table.insert(queue,near)
	end
	local i=1
	while i<=#queue do
		local node=queue[i]
		node.queued=nil
		i+=1
		for edge,d in node.edges do
			if edge.closed then continue end
			local nextCost=node.cost+d
			if not edge.cost or nextCost<edge.cost-.001 then
				edge.cost=nextCost
				if not edge.queued then
					edge.queued=true
					table.insert(queue,edge)
				end
			end
		end
	end
end

local function reachable(self,key,here,goal)
	if (goal-here).Magnitude>=5.6 then return false end
	-- A lever can be within arm's reach while still outside the car.
	if key=="Arm" then
		local car=self.world.Markers.Car
		local localPos=car.CFrame:PointToObjectSpace(here)
		if math.abs(localPos.X)>car.Size.X*.5-.76 or math.abs(localPos.Z)>car.Size.Z*.5-.76 then return false end
	end
	local eye=here+up*1.48
	return not workspace:Raycast(eye,goal-eye,self.rays)
end

function Wayfinder:next(here,key,room,part,goal,doors)
	if not goal or not link(self) then return end
	local point=approach(self,key,room,part,goal)
	local dirty=self.key~=key or self.room~=room or not self.destination or (self.destination-point).Magnitude>.6
	for _,n in self.gates do
		local gate=doors[n.gate]
		local closed=not gate or not gate.open or gate.phase=="Warning" or gate.phase=="Closing"
		if n.closed~=closed then n.closed=closed dirty=true end
	end
	if dirty then
		self.key,self.room,self.destination=key,room,point
		solve(self,point,room)
	end
	local left=(point-here).Magnitude
	if reachable(self,key,here,goal) then return goal,true end
	if left<=24 and clear(self,here,point) then
		if left<.25 or not part then return goal,true end
		return point,false
	end
	local candidates=self.visible
	table.clear(candidates)
	for _,n in self.nodes do
		if not n.cost then continue end
		local d=(n.point-here).Magnitude
		if d>28 or d<1.85 then continue end
		-- Favor a post farther along the same corridor, but never an
		-- unreachable one behind the wall or on the other level.
		n.score=n.cost+d*.87+math.max(0,6-d)*.65
		table.insert(candidates,n)
	end
	table.sort(candidates,order)
	for i=1,math.min(#candidates,14) do
		local n=candidates[i]
		if clear(self,here,n.point) then return n.point,false end
	end
end
return Wayfinder
