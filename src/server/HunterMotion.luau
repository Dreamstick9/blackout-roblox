--!nonstrict
-- One asynchronous short detour may be in flight. A result carries the route
-- generation which requested it. Only a synchronous tick may consume one.
local Rules = require(script.Parent.HunterRules)
local Motion = {}
Motion.__index = Motion
local BERTH = 3.05

function Motion.new(nav)
	return setmetatable({nav=nav, generation=0, retryAt=0, attempts=0},Motion)
end

function Motion:cancel()
	self.generation += 1
	self.route, self.longWay = nil, nil
	self.progressAt = nil
	self.attempts = 0
	if self.localPath then
		self.localPath.blocked:Disconnect()
		self.localPath.path:Destroy()
		self.localPath = nil
	end
end

local function localWaypoints(path, physics, a,b,allow)
	local points = path:GetWaypoints()
	if #points < 2 or #points > 14 then return nil end
	local previous = a
	for i=2,#points do
		local point = points[i].Position + Vector3.yAxis * Rules.Height
		if not physics:allowed(previous,point,allow) then return nil end
		-- No detour can jump a gate or wind through a second room.
		local projected = math.clamp((point-a):Dot(b-a) / math.max((b-a):Dot(b-a),.001),0,1)
		if (point - a:Lerp(b,projected)).Magnitude > 8 then return nil end
		previous = point
	end
	return points
end

function Motion:solve(a,b,allow)
	local nav = self.nav
	local now = nav.ctx.now
	if self.busy or now < self.retryAt or self.attempts >= 2 or self.localPath then return end
	self.retryAt = now + .35
	self.attempts += 1
	self.busy = true
	local generation, revision = self.generation, nav.revision
	local finish = if (b-a).Magnitude > 25 then a + (b-a).Unit * 25 else b
	local path = game:GetService("PathfindingService"):CreatePath({
		AgentRadius=2, AgentHeight=5, AgentCanJump=false, AgentCanClimb=false, WaypointSpacing=4,
	})
	task.defer(function()
		local ok, problem = pcall(function() path:ComputeAsync(a,finish) end)
		self.busy = false
		if generation ~= self.generation or revision ~= nav.revision then path:Destroy() return end
		local longWay = self.longWay
		self.longWay = nil
		if not ok or path.Status ~= Enum.PathStatus.Success then
			nav.ctx.trace("CrawlerPath",if ok then "No local path" else tostring(problem))
			path:Destroy()
			if longWay then self.route, self.index = longWay, 1 end
			return
		end
		local points = localWaypoints(path, nav.physics, a, finish, allow)
		if not points then
			path:Destroy()
			if longWay then self.route, self.index = longWay, 1 end
			return
		end
		local result = {path=path,points=points,index=2}
		result.blocked = path.Blocked:Connect(function(index)
			if index >= result.index then result.invalid = true end
		end)
		self.localPath = result
	end)
end

-- The posts of a room stand clear of its furniture, so the graph can answer
-- a point behind a desk with a lap of the whole room. Ask for the way round
-- the desk first and keep the lap for when there is none.
function Motion:shorten(pos,goal,allow)
	local nav, route = self.nav, self.route
	local line = (goal-pos).Magnitude
	if #route < 2 or line > 24 or math.abs(goal.Y-pos.Y) > 1 or self.busy or self.localPath or self.attempts >= 2
		or nav.ctx.now < self.retryAt then return end
	local room = nav.ctx.roomAt(goal)
	if room == "" or nav.ctx.roomAt(pos) ~= room then return end
	local length, last = 0, pos
	for _, point in route do
		length += (point-last).Magnitude
		last = point
	end
	if length < line*1.6 + 4 then return end
	self.longWay, self.route = route, {goal}
	self:solve(pos,goal,allow)
end

-- A body which makes no sound is an obstacle it cannot name. It goes round,
-- close enough to touch, as it would go round a pillar.
local function skirt(actor, pos, axis)
	local rel = Rules.flat(actor.skirt - pos)
	local gap = rel.Magnitude
	if gap > BERTH + 4 or gap < .05 or rel:Dot(axis) <= 0 or math.abs(rel:Cross(axis).Y) >= BERTH then
		actor.skirtSide = nil
		return nil
	end
	if not actor.skirtSide then actor.skirtSide = if rel:Cross(axis).Y < 0 then -1 else 1 end
	local angle = if gap <= BERTH then math.rad(104) else math.asin(BERTH/gap) + .06
	return CFrame.Angles(0,angle*actor.skirtSide,0):VectorToWorldSpace(rel.Unit)
end

-- On a moving target, the caller passes only the last *heard* position.
-- No reaching into a player's live position while an old route is active.
function Motion:walk(actor, goal, speed, dt, allow)
	local nav, pos = self.nav, actor.position
	local now = nav.ctx.now
	if not goal or (pos-goal).Magnitude <= 1.2 then self:cancel() return "Arrived" end
	-- Nothing gets up, or down, on the move.
	if actor.planted and actor:planted() then
		if self.progressAt then self.progressAt = now end
		return "Wait"
	end
	if not self.route or nav.revision ~= self.revision or self.allow ~= allow or (goal - self.goal).Magnitude >= 6 then
		self:cancel()
		self.revision, self.goal, self.allow = nav.revision, goal, allow
		self.route, self.index = nav:path(pos, goal, allow, actor.mode == "Retreat"), 1
		if not self.route then return "Blocked" end
		self:shorten(pos,goal,allow)
		if not self.progressAt then self.progressAt, self.progressPos = now, pos end
	end
	if self.troubleAt and (self.troubleAt - goal).Magnitude >= 6 then self.trouble, self.troubleAt = 0, nil end
	local route, target = self.route
	-- One step may consume multiple nearby corners. Refresh the endpoint
	-- before skipping them so a fresh goal cannot report false arrival.
	if #route > 0 then route[#route] = goal end
	while route[self.index] and (pos - route[self.index]).Magnitude < 1.25 do
		-- Round the desk by the desk, not across the corner of it.
		local after = route[self.index + 1]
		if after and Rules.flat(route[self.index] - pos).Magnitude > .3 and not nav.physics:corridor(pos,after,allow) then break end
		self.index += 1
	end
	-- A corner somebody is standing on has been reached once it is beside them.
	-- Without this it would walk round and round them looking for it.
	while actor.skirt and self.index < #route
		and Rules.flat(actor.skirt - route[self.index]).Magnitude < BERTH
		and Rules.flat(actor.skirt - pos).Magnitude < BERTH + 1.5 do
		self.index += 1
	end
	target = route[self.index]
	if not target then self:cancel() return "Arrived" end
	if self.localPath then
		local path = self.localPath
		local step = path.points[path.index]
		while step do
			local left = Rules.flat(step.Position - pos).Magnitude
			if left >= 1.25 then break end
			-- Round a tight corner by the corner, not across it.
			local after = path.points[path.index + 1]
			if after and left > .3
				and not nav.physics:corridor(pos,after.Position + Vector3.yAxis * Rules.Height,allow) then break end
			path.index += 1
			step = after
		end
		if not step or path.invalid then
			-- A detour that failed on its first stride is not progress. Keep
			-- the clock running, or it would plan the same one for ever.
			local since, from, tries = self.progressAt, self.progressPos, self.attempts
			self:cancel()
			if path.invalid then
				self.progressAt, self.progressPos, self.attempts = since, from, tries
				-- Nor is walking back to try the same corner again.
				self.trouble, self.troubleAt = (self.trouble or 0) + 1, goal
				if self.trouble >= 4 then
					self.trouble = 0
					self:cancel()
					return "Blocked"
				end
			end
			return "Wait"
		end
		target = step.Position + Vector3.yAxis * Rules.Height
	end
	if (pos - self.progressPos).Magnitude >= 1 then
		self.progressAt, self.progressPos, self.attempts = now, pos, 0
	elseif now - self.progressAt > 1.5 then
		nav.ctx.trace("CrawlerPath","Stopped at "..tostring(pos).." toward "..tostring(target))
		self:cancel()
		return "Blocked"
	end
	local delta = target - pos
	local axis = Rules.direction(delta,actor.facing)
	local around = actor.skirt and skirt(actor,pos,axis)
	if around then
		-- Whatever is standing on the goal, this is as near as it gets.
		if Rules.flat(actor.skirt-goal).Magnitude < BERTH and Rules.flat(actor.skirt-pos).Magnitude < BERTH + .7 then
			self:cancel()
			return "Arrived"
		end
		local length = Rules.flat(delta).Magnitude
		axis, delta = around, around*length + Vector3.yAxis*delta.Y
		-- With a hand out, and no faster than that can be done. After somebody
		-- else it has no time for it.
		if actor.mode ~= "Chase" and Rules.flat(actor.skirt-pos).Magnitude < BERTH + 2.6 then
			actor.feeling = actor.skirt
			speed = math.min(speed,Rules.Grope)
		end
	end
	actor.facing = Rules.turn(actor.facing,axis,math.rad(if actor.mode == "Chase" then 760 else 400) * dt)
	-- Turn the shoulders before taking a step in the opposite direction. Going
	-- away it is all the way round first: it is never seen to leave backwards.
	local square = actor.facing:Dot(axis)
	if actor.mode == "Retreat" then
		if square < (if (actor.stride or 0) > 0 then .45 else .85) then return "Wait" end
		-- It slows into a corner and does not go round one sideways.
		speed *= math.clamp((square-.4)/.55,.12,1)
	elseif square < .1 then return "Wait" end
	local distance = math.min(speed * dt, delta.Magnitude)
	local wanted = pos + delta.Unit * distance
	local accepted = nav.physics:step(pos, wanted, allow)
	if not accepted and around then
		-- No room on this side. The other way round, from here.
		actor.skirtSide = -actor.skirtSide
		return "Wait"
	end
	if not accepted then
		if self.localPath then self.localPath.invalid = true else self:solve(pos,target,allow) end
		return "Wait"
	end
	actor.position = accepted
	actor:tap(speed)
	return "Walking"
end

return Motion
