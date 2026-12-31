--!nonstrict
-- Named walking edges from the atlas. The graph decides where to go, but
-- passing a graph test never permits movement through a real obstruction.
local Rules = require(script.Parent.HunterRules)
local Hearing = require(script.Parent.HunterHearing)
local Graph = {}
Graph.__index = Graph

local function byName(a,b) return a.id < b.id end

function Graph.new(ctx, physics)
	local self = setmetatable({
		ctx = ctx, physics = physics, nodes = {}, byId = {}, posts = {}, gates = {},
		revision = 0, wardRevision = -1,
	}, Graph)
	for _, part in ctx.world.Navigation:GetChildren() do
		if not part:IsA("BasePart") then continue end
		local gate = part:GetAttribute("Gate")
		if gate == "" then gate = nil end
		local n = {
			id = part.Name, point = part.Position, room = part:GetAttribute("Room") or "",
			start = part:GetAttribute("Start") == true, retreat = part:GetAttribute("Retreat") == true,
			gate = gate, edges = {}, links = part:GetAttribute("Links") or "",
			lane = part:GetAttribute("SoundLane"), knot = part:GetAttribute("Knot"),
			shape = part:GetAttribute("Aperture"),
		}
		assert(not self.byId[n.id], "Repeated Crawler navigation node " .. n.id)
		self.byId[n.id] = n
		table.insert(self.nodes,n)
		if n.start or n.retreat then table.insert(self.posts,n) end
		if n.gate then table.insert(self.gates,n) end
	end
	table.sort(self.nodes, byName)
	table.sort(self.posts, byName)
	for _, n in self.nodes do
		for id in n.links:gmatch("[^,%s]+") do
			local neighbor = assert(self.byId[id], "Unknown Crawler link " .. n.id .. " to " .. id)
			if neighbor == n or table.find(n.edges, neighbor) then continue end
			table.insert(n.edges, neighbor)
			table.insert(neighbor.edges, n)
		end
	end
	self.spans = {}
	for _, n in self.nodes do
		table.sort(n.edges, byName)
		for _, m in n.edges do
			if n.lane and n.lane == m.lane and n.id < m.id and (n.point-m.point).Magnitude > 4 then
				table.insert(self.spans,{n,m})
			end
		end
	end
	if #self.posts == 0 then warn("No Crawler Start or Retreat posts in Blackout.Navigation") end
	self.hearing = Hearing.new(ctx,self.nodes)
	self:refresh()
	return self
end

function Graph:refresh()
	self.physics:refresh()
	local changed = self.physics.revision ~= self.wardRevision
	self.wardRevision = self.physics.revision
	for _, n in self.gates do
		local shut = not self.ctx.doors:open(n.gate)
		if n.shut ~= shut then
			n.shut = shut
			changed = true
		end
	end
	if changed then
		self.revision += 1
		-- Most calls share the same room state. Precompute ward crossing only
		-- when the set changes, including crossings between two outdoor nodes.
		for _, n in self.nodes do
			n.forbidden = not self.physics:allowed(n.point, n.point)
			n.hiddenEdges = {}
			for _, m in n.edges do
				if not self.physics:allowed(n.point,m.point) then n.hiddenEdges[m] = true end
			end
		end
	end
end

function Graph:usable(n, allow)
	if n.shut then return false end
	if not n.forbidden then return true end
	return allow == "All" or (allow ~= nil and n.room == allow)
end

-- A sound can leak around a table, but cannot use a nearby node through
-- a wall on an unrelated floor. Feet use a body sweep for the attachment.
function Graph:connect(point, allow, acoustic)
	if not acoustic then
		-- In a passage, hold on to that passage. Waiting at a lit end leaves
		-- only the far knot, up to 58 studs off and a storey below, with the
		-- posts of other rooms much nearer through the walls.
		for _, span in self.spans do
			local a, b = span[1], span[2]
			local along = b.point - a.point
			local t = math.clamp((point-a.point):Dot(along)/along:Dot(along),0,1)
			if (a.point + along*t - point).Magnitude > 2 then continue end
			if t > .5 then a, b = b, a end
			for _, n in {a,b} do
				if self:usable(n,allow) and self.physics:corridor(n.point,point,allow) then return n end
			end
		end
	end
	local room = self.ctx.roomAt(point)
	local nearest, candidates = nil, {}
	for _, n in self.nodes do
		if (not acoustic and not self:usable(n,allow)) or (acoustic and n.shut) then continue end
		local distance = (n.point - point).Magnitude
		if distance > 55 or math.abs(n.point.Y - point.Y) > 9 then continue end
		if distance <= .1 then return n end
		local weight = distance + (if n.room ~= room then 5 else 0)
		table.insert(candidates, {node=n, weight=weight})
	end
	table.sort(candidates, function(a,b)
		if a.weight == b.weight then return a.node.id < b.node.id end
		return a.weight < b.weight
	end)
	for i = 1, math.min(#candidates, 7) do
		local n = candidates[i].node
		if acoustic then
			if room ~= "" and n.room == room then return n end
			if self.physics:solidClear(point, n.point) then return n end
		else
			if self.physics:corridor(n.point, point, allow) then return n end
			if not nearest and n.room == room and self.physics:allowed(point,n.point,allow) then nearest = n end
		end
	end
	-- Around a cart or with a shoulder near a table the exact target may
	-- not have a straight clearance. A local solve can still reach this post.
	return nearest
end

-- Dijkstra with a bounded binary min-heap. Incoming direction provides a
-- turn cost but cannot change the permissions on the next edge.
local function less(a,b)
	return a.cost < b.cost or (a.cost == b.cost and a.node.id < b.node.id)
end

local function push(heap,node,cost)
	local i = #heap + 1
	local item = {node=node,cost=cost}
	while i > 1 do
		local parent = math.floor(i / 2)
		if not less(item, heap[parent]) then break end
		heap[i] = heap[parent]
		i = parent
	end
	heap[i] = item
end

local function pop(heap)
	local first = heap[1]
	local last = table.remove(heap)
	if #heap > 0 then
		local i = 1
		while 2*i <= #heap do
			local child = 2*i
			if child < #heap and less(heap[child + 1],heap[child]) then child += 1 end
			if not less(heap[child], last) then break end
			heap[i] = heap[child]
			i = child
		end
		heap[i] = last
	end
	return first
end

function Graph:solve(start, finish, allow, acoustic, maxDist)
	local heap = {}
	local cost, previous = {[start] = 0}, {}
	push(heap,start,0)
	while #heap > 0 do
		local nextNode = pop(heap)
		local node = nextNode.node
		if node == finish then break end
		if nextNode.cost ~= cost[node] then continue end
		if maxDist and nextNode.cost > maxDist then break end
		for _, neighbor in node.edges do
			local segment = neighbor.point - node.point
			local distance = segment.Magnitude
			if acoustic then
				if neighbor.gate then
					distance += if neighbor.shut then 18 else 3
				elseif not node.gate and node.room ~= "" and neighbor.room ~= node.room then
					distance += 3
				end
			else
				if not self:usable(neighbor, allow) then continue end
				if node.hiddenEdges[neighbor] and (not allow or not self.physics:allowed(node.point,neighbor.point,allow)) then
					continue
				end
				if previous[node] and distance > .01 then
					local prior = node.point - previous[node].point
					if prior.Magnitude > .01 and prior.Unit:Dot(segment.Unit) < .25882 then
						distance += Rules.Turn
					end
				end
			end
			local candidate = nextNode.cost + distance
			if candidate < (cost[neighbor] or math.huge) then
				cost[neighbor] = candidate
				previous[neighbor] = node
				push(heap,neighbor,candidate)
			end
		end
	end
	return cost, previous
end

function Graph:distance(a, b, allow, acoustic, maxDist)
	local line = (b-a).Magnitude
	if maxDist and line > maxDist then return math.huge end
	if acoustic and self.hearing then return self.hearing:distance(a,b,maxDist) end
	if acoustic then
		-- The small rehearsal rig predates the corridor template.
		local r1,r2 = self.ctx.roomAt(a), self.ctx.roomAt(b)
		if r1 ~= "" and r1 == r2 then return line end
		if self.physics:solidClear(a,b) then return line + (if r1 == r2 then 0 else 3) end
	elseif self.physics:corridor(a,b,allow) then
		return line
	end
	local start = self:connect(a,allow,acoustic)
	local finish = self:connect(b,allow,acoustic)
	if not start or not finish then return math.huge end
	local dist = self:solve(start, finish, allow, acoustic, maxDist)
	if not dist[finish] then return math.huge end
	return (start.point - a).Magnitude + dist[finish] + (finish.point - b).Magnitude
end

-- bolt: it does not go back to the middle of the room in order to leave it.
function Graph:path(a, b, allow, bolt)
	if self.physics:corridor(a,b,allow) then return {b} end
	local start = self:connect(a,allow)
	local finish = self:connect(b,allow)
	if not start or not finish then return nil end
	local cost, previous = self:solve(start,finish,allow)
	if not cost[finish] then return nil end
	local result = {}
	while finish do
		table.insert(result, 1, finish.point)
		finish = previous[finish]
	end
	if (result[#result] - b).Magnitude > .5 then table.insert(result, b) end
	-- Avoid retracing a segment solely to visit its endpoint.
	if #result >= 2 and self.physics:corridor(a,result[2],allow) then table.remove(result,1) end
	if bolt then
		for i = #result, 2, -1 do
			if not self.physics:corridor(a,result[i],allow) then continue end
			for _ = 2, i do table.remove(result,1) end
			break
		end
	end
	return result
end

-- Select a physical patrol, search or retreat post. A patrol keeps `want`
-- walking studs from somebody in the crew, so it is always in the building
-- and never on top of them by plan. During a facility respite only retreat.
function Graph:post(a, kind, excluded, point, allow, wantedRoom, want, dice)
	local start = self:connect(a,allow)
	if not start then return nil end
	local costs = self:solve(start,nil,allow)
	local best, bestScore
	local crew
	if kind=="Prowl" and point then
		local near = self:connect(point,"All")
		crew = near and self:solve(near,nil,"All",false,130)
	end
	for _, node in self.nodes do
		local length = costs[node]
		if not length or node.gate or (excluded and excluded[node.id]) then continue end
		local score
		if kind == "Retreat" then
			if not (node.start or node.retreat) then continue end
			local tooClose = point and (node.point - point).Magnitude < 18
			local badRoom = (node.room == wantedRoom and node.room ~= "" and allow ~= "All")
			score = length + (if tooClose then 150 else 0) + (if badRoom then 250 else 0)
		elseif kind == "Listen" then
			-- A closer post behind the protected band may be disconnected.
			-- The reachable set above excludes every closed crossing.
			score = (node.point - point).Magnitude
		elseif kind == "Search" then
			if length < 3 or length > 35 then continue end
			-- It has just stood on the spot itself. Look about, not down.
			local apart = (node.point - point).Magnitude
			score = (if apart < 9 then 30 - apart else apart) + length * .05
		elseif kind == "Guard" then
			-- Round and about whoever is on the floor, on a leash.
			local apart = (node.point - point).Magnitude
			if length < 5 or apart > Rules.Leash then continue end
			score = math.abs(apart - 20) + length * .05 + (if dice then dice:between(0,24) else 0)
		elseif kind == "Away" then
			-- Out of the room and a couple of dozen studs along, to be heard going.
			local apart = (node.point - point).Magnitude
			if length < 12 or length > 60 then continue end
			score = math.abs(length - 24) + (if apart < 15 then 40 else 0)
		else
			if length < 6 or length > 138 then continue end
			local apart = if crew then crew[node] or 130 else nil
			score = (if apart then math.abs(apart-want) + (if apart < 24 then 40 else 0) else math.abs(46-length))
				+ length*.12 + (if node.room == start.room then 12 else 0)
				+ (if dice then dice:between(0,14) else 0)
		end
		if not bestScore or score < bestScore then
			best, bestScore = node, score
		end
	end
	return best, best and costs[best]
end

-- Beside the frame of an opening and not in the middle of it, near enough for a
-- hand on the frame. The wall has to come to an end within reach, because that
-- is what a frame is. Whatever could be seen from the middle still can be.
local BESIDE, HAND = 2.9, 3.7
function Graph:beside(from, point, inward, toward)
	local physics = self.physics
	local across = Vector3.yAxis:Cross(inward)
	local open = toward and physics:sight(point + Vector3.yAxis*4,toward)
	local best, bestScore
	for _, way in {across,-across} do
		local function wall(ahead)
			local eye = point + inward*ahead + Vector3.yAxis*HAND
			local hit = workspace:Raycast(eye,way*8,physics.rays)
			return if hit and math.abs(hit.Normal.Y) < .3 then Rules.flat(hit.Position-eye).Magnitude else nil
		end
		local gap, ends = wall(0), false
		if not gap or gap <= BESIDE then continue end
		for i = 1, 6 do
			local other = wall(i*.5)
			if not other or math.abs(other-gap) > .5 then ends = true break end
		end
		local at = ends and physics:support(point + way*(gap-BESIDE))
		if not at or math.abs(at.Y-point.Y) > .6 or not physics:allowed(at,at,nil,.3) or not physics:fitted(at)
			or not physics:corridor(point,at) or (open and not physics:sight(at + Vector3.yAxis*4,toward)) then continue end
		local score = (at-from).Magnitude
		if not bestScore or score < bestScore then best,bestScore = at,score end
	end
	return best or point
end

-- Somewhere to stand at the very edge of a lit room, looking in. Each lane
-- meets the room at a mouth. The body stops a step outside of that plane.
function Graph:threshold(a, room, used, toward)
	local start = self:connect(a)
	if not start then return nil end
	local costs = self:solve(start)
	local best, bestScore
	for _, mouth in self.nodes do
		if mouth.room ~= room or not mouth.lane or mouth.gate or (used and used[mouth.id]) then continue end
		for _, outer in mouth.edges do
			local length = costs[outer]
			if not length or outer.lane ~= mouth.lane or outer.room == room then continue end
			local span = outer.point - mouth.point
			local run = Rules.flat(span).Magnitude
			local score = length + run + (if toward then (mouth.point-toward).Magnitude * .5 else 0)
			if run < .1 or (bestScore and score >= bestScore) then continue end
			for _, step in {1.9,2.6,3.5,5} do
				-- Short aprons lead straight on to the next knot.
				local at = self.physics:support(mouth.point + span * (step/run))
				if at and self.physics:allowed(at,at,nil,.3) and self.physics:fitted(at) then
					best, bestScore = {id=mouth.id, point=at, inward=Rules.direction(-span,Vector3.zAxis), length=length+run}, score
					break
				end
			end
		end
	end
	if best then
		best.point = self:beside(a,best.point,best.inward,toward)
		return best
	end
	-- The rehearsal rig has no surveyed lanes. Its nearest dark post will do.
	local node = not used and toward and self:post(a,"Listen",nil,toward)
	if not node then return nil end
	return {id=node.id, point=node.point, inward=Rules.direction(toward-node.point,Vector3.zAxis), length=costs[node] or 0}
end

-- The way into a room that is nearest on foot, and where to stand in it.
function Graph:entrance(a, room, toward)
	local start = self:connect(a)
	if not start then return nil end
	local costs = self:solve(start)
	local best, bestScore
	for _, node in self.nodes do
		if node.room ~= room or not node.lane or node.gate or not costs[node] then continue end
		local score = costs[node] + (toward and (node.point-toward).Magnitude*.1 or 0)
		if not bestScore or score < bestScore then best,bestScore = node,score end
	end
	return best and best.point, best and costs[best], best and best.id
end

-- A step back from a mouth of a dark room and to one side of it, for whoever
-- means to stand there and listen.
function Graph:jamb(from, id, toward)
	local mouth = self.byId[id]
	for _, outer in mouth and mouth.lane and mouth.edges or {} do
		if outer.lane ~= mouth.lane or outer.room == mouth.room then continue end
		local out = Rules.flat(outer.point - mouth.point)
		if out.Magnitude < 1.4 then continue end
		local at = self.physics:support(mouth.point + (outer.point-mouth.point)*(1.3/out.Magnitude))
		if not at or not self.physics:fitted(at) or not self.physics:corridor(mouth.point,at) then continue end
		local beside = self:beside(from,at,-out.Unit,toward)
		return if beside ~= at then beside else mouth.point
	end
	return mouth and mouth.point
end

-- Somewhere it would get to well before whoever is walking at it.
function Graph:flee(a, threat)
	local start, near = self:connect(a), self:connect(threat,"All")
	if not start or not near then return nil end
	local mine, theirs = self:solve(start), self:solve(near,nil,"All")
	local lead = (near.point-threat).Magnitude
	local best, bestScore
	for _, node in self.nodes do
		local length, other = mine[node], theirs[node]
		if not length or not other or node.gate or length < 6 or length + 10 > other + lead then continue end
		local score = math.min(other + lead,80) - length*.35
		if not bestScore or score > bestScore then best,bestScore = node,score end
	end
	return best
end

-- The first corner: the nearest place on foot that nobody can see, by a way that
-- does not begin past the person it is getting away from.
function Graph:corner(a, threat, eyes, allow, tried)
	local start = self:connect(a,allow)
	if not start then return nil end
	local costs, previous = self:solve(start,nil,allow,false,110)
	local list = {}
	for _, node in self.nodes do
		if costs[node] and not node.gate and not tried[node.id] and (node.point-a).Magnitude >= 9 then table.insert(list,node) end
	end
	table.sort(list,function(x,y)
		if costs[x] == costs[y] then return x.id < y.id end
		return costs[x] < costs[y]
	end)
	local out = Rules.direction(a-threat,Vector3.zAxis)
	local best, score, hidden = nil, nil, 0
	for i = 1, math.min(#list,48) do
		local node = list[i]
		if hidden >= 6 or eyes:observed(node.point) then continue end
		hidden += 1
		-- Straight at the furthest part of the way that it can get to from here.
		local first = node
		while previous[first] and not self.physics:corridor(a,first.point,allow) do first = previous[first] end
		local length = (first.point-a).Magnitude + costs[node] - costs[first]
		local past = -Rules.direction(first.point-a,out):Dot(out)
		length += if past > .3 then 60*past else 0
		-- Round the furniture first. Not if there is any other way.
		if not previous[first] and not self.physics:corridor(a,first.point,allow) then length += 80 end
		if not score or length < score then best,score = node,length end
	end
	return best
end

-- Dark places by walking distance to a goal, nearest first. Whoever asks still
-- has to look whether anybody is watching one.
function Graph:hidden(goal, most)
	local near = self:connect(goal,"All")
	if not near then return {} end
	local costs = self:solve(near,nil,"All",false,most)
	local list = {}
	for _, node in self.nodes do
		if costs[node] and not node.gate and not node.shut and not node.forbidden then
			table.insert(list,{id=node.id, point=node.point, room=node.room, length=costs[node]})
		end
	end
	table.sort(list,function(x,y)
		if x.length == y.length then return x.id < y.id end
		return x.length < y.length
	end)
	return list
end

-- An unlit doorway with somebody in view of it, near enough to notice a
-- shape and far enough to doubt it.
function Graph:doorway(a, people, used)
	local start = self:connect(a)
	if not start then return nil end
	local costs = self:solve(start)
	local list = {}
	for _, node in self.nodes do
		local length = costs[node]
		if not length or length > 75 or not node.lane or node.gate or node.room == "" or node.forbidden
			or (used and used[node.id]) then continue end
		for _, p in people do
			local d = p.root.Position - node.point
			local far = Rules.flat(d).Magnitude
			if far < 18 or far > 40 or math.abs(d.Y) > 9 then continue end
			table.insert(list,{id=node.id, point=node.point, person=p, score=math.abs(far-28) + length*.15})
		end
	end
	table.sort(list,function(x,y)
		if x.score == y.score then return x.id < y.id end
		return x.score < y.score
	end)
	for i = 1, math.min(#list,4) do
		local post = list[i]
		local eyes = post.person.root.Position + Vector3.yAxis*1.5
		if self.physics:sight(post.point + Vector3.yAxis*2.8,eyes) then
			post.point = self:jamb(a,post.id,eyes)
			return post
		end
	end
	return nil
end

return Graph
