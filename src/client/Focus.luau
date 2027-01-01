-- Client affordances only. The server rechecks distance, sight, generation and
-- the physically held object on every operation.
local Players = game:GetService("Players")
local Contracts = require(game:GetService("ReplicatedStorage").Blackout.Contracts)
local Focus = {}
Focus.__index = Focus

local CONE = math.cos(math.rad(18))
local JITTER = math.cos(math.rad(22))
-- In the last lift people are running, and what they mean is whatever is nearly in
-- front of them. What is broken is meant before what is not.
local BROAD, LOOSE = math.cos(math.rad(34)), math.cos(math.rad(42))
local URGENT = 0.07
-- Something to get hold of is offered generously, and does not go out for a blink. Of two
-- of them it is still the one that is looked at.
local WIDE, KEPT, BLINK = math.cos(math.rad(26)), math.cos(math.rad(34)), 0.3
local UP = Vector3.yAxis
local FLAT = Vector3.new(1, 0, 1)
-- The nine caps, measured from the board's own handle: three across, three down,
-- counting from the top left as they face you. PAD is how far off them the eye
-- may be and still mean one of them.
local CAP = {x = 0.8, y = 0.38, top = -0.28, face = 0.12}
local PAD = Vector2.new(1.75, 1.35)

local function classify(self, part: Instance)
	-- A handle can arrive before its Kind. Keep it in reach while the attributes catch up.
	if part:IsA("BasePart") and (part.Parent == self.ctx.world.Handles or part:GetAttribute("Kind")) then
		self.handles[part] = true
	end
end

-- Which cap a line of sight comes to, 1 to 9, and how far it has to go. Nil when it
-- misses the board. Between two of them it is the nearer one.
function Focus.cap(frame: CFrame, origin: Vector3, look: Vector3): (number?, number?)
	local from, way = frame:PointToObjectSpace(origin), frame:VectorToObjectSpace(look)
	-- From beside it the caps are edges, and nobody could say which they meant.
	if from.Z >= CAP.face or way.Z < 0.2 then return nil, nil end
	local reach = (CAP.face - from.Z) / way.Z
	local x, y = from.X + way.X * reach, from.Y + way.Y * reach
	local middle = CAP.top - CAP.y
	if math.abs(x) > PAD.X or math.abs(y - middle) > PAD.Y then return nil, nil end
	local column = math.clamp(math.round(1 - x / CAP.x), 0, 2)
	local row = math.clamp(math.round((CAP.top - y) / CAP.y), 0, 2)
	return row * 3 + column + 1, reach
end

function Focus.new(ctx)
	local rays = RaycastParams.new()
	rays.IncludeInstances = {ctx.world.Scenery, ctx.world.Gates}
	rays.RespectCanCollide = true
	rays.IgnoreWater = true
	local self = setmetatable({ctx = ctx, rays = rays, handles = {}, connections = {}, seen = 0}, Focus)
	for _, folder in {ctx.world.Handles, ctx.world.Items} do
		table.insert(self.connections, folder.DescendantAdded:Connect(function(part) classify(self, part) end))
		table.insert(self.connections, folder.DescendantRemoving:Connect(function(part) self.handles[part] = nil end))
		for _, part in folder:GetDescendants() do classify(self, part) end
	end
	return self
end

function Focus:destroy()
	for _, connection in self.connections do connection:Disconnect() end
	table.clear(self.connections)
	table.clear(self.handles)
end

-- As in Facility: the leaves of a gate are not in the way of the hand that slides it.
local function gets(rays, from: Vector3, part: BasePart): boolean
	local to = part.Position
	local way = (to - from).Unit
	for _ = 1, 8 do
		local hit = workspace:Raycast(from, to - from, rays)
		if not hit then return true end
		if hit.Instance == nil or hit.Instance:GetAttribute("Handle") ~= part.Name then return false end
		from = hit.Position + way * 0.02
		if (to - from):Dot(way) <= 0.01 then return true end
	end
	return false
end

-- Match Facility.inCar at the local root, since the last crew snapshot can lag a step.
function Focus:inCar(root: BasePart): boolean
	local world = self.ctx.world
	local markers = world and world.FindFirstChild and world:FindFirstChild("Markers")
	local car = markers and markers:FindFirstChild("Car")
	if not car then return self.ctx.me.aboard ~= false end
	local at = car.CFrame:PointToObjectSpace(root.Position)
	local half = car.Size * 0.5
	return math.abs(at.X) <= half.X - 0.76 and math.abs(at.Z) <= half.Z - 0.76 and math.abs(at.Y) <= half.Y
end

-- ShiftService borrows the left leaf until Climb takes it back.
function Focus.liftGate(part: BasePart): boolean
	return part.Name == "BayGate" or (part.Name == "ClimbLeafL" and part:GetAttribute("BayGate") == true)
end

local function starterWait(lift)
	if lift.starterWait == "It wants the wristband" then return "needs the wristband" end
	if lift.starterWait then return string.lower(lift.starterWait) end
	return nil
end

function Focus.canArm(state): boolean
	local lift, night = state.lift, state.night
	if lift.armed then return false end
	if not night then return true end
	return night.act >= 6 and not lift.starterWait and not lift.barred
		and (night.act ~= 6 or not lift.count or lift.aboard ~= lift.count)
end

-- Only new presses need the last rider's permission. A new arrival
-- cannot remove the hand that is already sliding the gate.
function Focus.gateWait(ctx, part: BasePart): string?
	if not Focus.liftGate(part) then return nil end
	local slot = ctx.me.slot
	local held = part:GetAttribute("Held")
	if held and held ~= 0 then return if held == slot then nil else "someone has it" end
	local lift = ctx.state.lift
	if not lift then return nil end
	if part.Name == "BayGate" then
		if lift.count and lift.aboard < lift.count then return "wait for the crew" end
		return starterWait(lift)
	elseif lift.gatePriority and lift.gatePriority ~= slot then
		return "last one in shuts the gate"
	end
	return nil
end

function Focus:near(root: BasePart, part: BasePart, reach: number?, twinAim: Vector3?): boolean
	if not root or not part or not part.Parent then return false end
	if (part.Name == "Arm" or Focus.liftGate(part)) and not self:inCar(root) then return false end
	if (part.Position - root.Position).Magnitude > (reach or Contracts.Reach) then return false end
	local origin = root.Position + UP * (if self.ctx.me.crouch then 0.75 else 1.48)
	local ray = part.Position - origin
	local flat = ray * FLAT
	-- A companion socket can sit outside the viewing cone. Match Facility's
	-- haul limits on the actual destination, including the server eye ray.
	local heading = if twinAim then -0.5 else 0.04
	if flat.Magnitude > 1.1 and root.CFrame.LookVector:Dot(flat.Unit) < heading then return false end
	if twinAim and ray.Magnitude > 1.4 and twinAim:Dot(ray.Unit) < -0.2 then return false end
	return ray.Magnitude < 0.01 or gets(self.rays, origin, part)
end

-- One noun for a load. Which can or which fuse is painted on the thing itself.
local nouns = {
	Triangle = "fuse", Square = "fuse", Stripes = "can", Dots = "can", Bars = "can", Case = "case", Bowl = "basin",
	Band = "wristband", Wedge = "wedge", Decoy = "decoy", Battery = "cell", Adrenaline = "syringe", Detector = "meter",
}
local machines = {Crank = "Wind crank", Fan = "Run fan", Rack = "Run rack", Return = "Turn red wheel", Clutch = "Turn clutch"}
local numerals = {"I", "II", "III"}
local spoken = {["Turn vane"] = "Turn red wheel"}
local function noun(id)
	return nouns[id] or if id:match("^Tin") then "tin" elseif Contracts.isGlass(id) then "chemical" elseif id:match("^Block") then "stopper" else id:lower()
end

local function gift(from, to)
	if from.hand or to.hand or from.hold or to.hold or from.drag or to.drag
		or from.crouch or to.crouch or from.rejoining or to.rejoining then return nil end
	local item = from.belt and from.belt[from.selected]
	if not item or not Contracts.Stock[item] or not to.belt or (to.belt[1] ~= "" and to.belt[2] ~= "") then return nil end
	return item, if item == "Detector" then "Meter "..from.charges else item
end

-- The words, then the exact wording behind them. Scans left on a meter change
-- the bargain without changing the word, so a press checks the second.
local function teammate(me, other)
	if not other.connected or other.slot == me.slot or other.fatalAt or other.death then return nil end
	if other.life == "Down" then
		if me.medkit and not me.hand then return "Revive",1.2,false end
		return "Revive", 3, false
	end
	if other.life == "Grabbed" then return "Shove", 0, true end
	if me.offerFrom == other.slot then
		if not me.offerToken then return "Take " .. noun(other.hand or "load"), 0, false end
		local item, exact = gift(other, me)
		if item then return "Take " .. noun(item), 0, false, "TakeTool", item, me.offerToken, exact end
		return nil
	end
	if me.hand and not other.hand and not other.hold and not other.drag then
		return "Pass " .. noun(me.hand), 0, false
	end
	if not me.offerFrom and not other.offerFrom then
		local item, exact = gift(me, other)
		if item then return "Offer " .. noun(item), 0, false, "OfferTool", me.selected.."/"..item, other.session, exact end
	end
	if me.consent and other.consent and not me.hand and not other.hand and me.selected == 0
		and not me.crouch and not other.crouch and not other.drag and not other.hold then
		return "Nudge", Contracts.NudgeHold, true
	end
	return nil
end

-- Recheck state on the press too. The last visible word can outlive the
-- pocket space, a pause in counting, or the removal of a jam.
function Focus.unavailable(ctx, part: BasePart): boolean
	if part:GetAttribute("Occupied") or part:GetAttribute("Proof") or part:GetAttribute("PausedAt") then return true end
	local tool = part:GetAttribute("Tool")
	if tool and ctx.me.belt then
		if not table.find(ctx.me.belt, "") then return true end
		if tool == "Detector" and table.find(ctx.me.belt, tool) then return true end
	end
	if part.Name == "Fan" then
		local night = ctx.state.night
		if night and night.act == 4 and night.facts then
			return not night.facts.vane or part.Parent:FindFirstChild("Rag") ~= nil
		end
	end
	return false
end

-- `idle` hardware is still a valid target for a tool or a refusal, but there
-- is nothing to do with it, so it draws neither the dot nor a word.
local function control(ctx, part, camera)
	local id = part.Name
	local kind = part:GetAttribute("Kind")
	local key = part:GetAttribute("Key")
	local label = part:GetAttribute("Label") or id
	local hold = part:GetAttribute("Hold") or 0
	local revision, idle = 0, nil
	local me, state = ctx.me, ctx.state
	if kind == "Lever" then
		local gate = state.doors[key]
		if not gate then return nil end
		revision = gate.revision
		if gate.wedged then
			label, hold = "Pull wedge", 2
		elseif gate.wedgeUntil > ctx.now() or gate.broken then
			label = "Jammed"
		elseif gate.phase == "Rising" or gate.phase == "Warning" or gate.phase == "Closing" then
			label, idle = "Moving", true
		else
			label = if gate.open then "Close shutter" else "Open shutter"
		end
	elseif kind == "Arm" then
		if state.lift.armed then return nil end
		label = "Start lift"
		-- It is the last thing of the night and the first thing anybody sees. Pulled too
		-- soon it says so.
		idle = not Focus.canArm(state) or nil
		-- With everybody in it is the gate that starts it. That has a word of its own, and
		-- this has no key: a hand on the lever would only be told the same.
		if idle and state.night.act == 6 then
			label = starterWait(state.lift) or (if state.lift.barred then "it won't move yet" else "shut the gate first")
			return {id = id, part = part, kind = kind, key = key, label = label, exact = label,
				hold = 0, revision = 0, idle = true, says = true}
		end
	elseif kind == "Panel" then
		revision, label = state.grid.revision, "Route power"
		if state.night then
			-- At night the board is worked by its own caps. A dead one is steel on a wall.
			local n = Focus.cap(part.CFrame, camera.CFrame.Position, camera.CFrame.LookVector)
			if not n then return nil end
			local room = "L0" .. n
			local name = Contracts.Rooms[room]
			return {id = id, part = part, kind = kind, key = key, label = "Power to " .. name, exact = room, hold = 0,
				revision = revision, idle = state.grid.dead or nil, cap = n, room = room, name = name}
		end
	elseif kind == "Medkit" then
		if me.hand or me.medkit or me.selfAidUsed or not part:GetAttribute("Available") then return nil end
		revision=part:GetAttribute("Generation")
		if not revision then return nil end
		label = "Take medkit"
	elseif kind == "Pickup" then
		revision = part:GetAttribute("Generation")
		if not revision then return nil end
		label = "Take " .. noun(id)
	elseif kind == "Socket" then
		local fuse = noun(key or "") == "fuse"
		if me.hand == key or not me.hand and me.belt and table.find(me.belt, key) then
			label = if fuse then "Fit fuse" else "Dock can"
		elseif me.hand and noun(me.hand) == noun(key or "") then
			label = if fuse then "Wrong socket" else "Wrong cradle"
		else
			label = if fuse then "Empty socket" else "Empty cradle"
		end
	elseif kind == "Shelf" then
		label = "Stow case"
		idle = state.jobs and state.jobs.stowed or me.hand ~= "Case"
	elseif kind == "Drawer" then
		label = "Pull drawer"
	elseif kind == "Work" then
		label = machines[id] or label
		-- The work order asks for a numeral, so say which one comes next.
		local mark = part:GetAttribute("Mark")
		if mark then label = "Turn to " .. numerals[mark % 3 + 1] end
	elseif kind == "Hide" then
		label = "Hide"
	elseif kind == "Haul" and key and part:GetAttribute("Solver") == "Trace" then
		-- A channel takes one thing. Without it there is only a hole to look at.
		local near
		local hole = if noun(key) == "fuse" then "socket" else "cradle"
		for _, item in {me.hand or "", me.belt and me.belt[1] or "", me.belt and me.belt[2] or ""} do
			if item == key then near = nil break end
			near = if noun(item) == noun(key) then "Wrong "..hole else near or "Empty "..hole
		end
		label = near or label
	elseif kind == "Haul" and state.night then
		-- What a drawer was for on the day shift is no help: they have been through all of
		-- them. The rest go by what Dispatch calls them.
		label = if label:match(" drawer$") then "Pull drawer" else spoken[label] or label
		-- It can say where else they have to go first. That is no key to hold.
		local waitFor = Focus.gateWait(ctx, part)
		if waitFor then label = waitFor end
		if waitFor or part:GetAttribute("Blocked") then
			return {id = id, part = part, kind = kind, key = key, label = label, exact = label,
				hold = 0, revision = revision, idle = true, says = true}
		end
	end
	return {id = id, part = part, kind = kind, key = key, label = label, exact = label,
		hold = hold, revision = revision, idle = idle or nil}
end

local function channel(part)
	return part:GetAttribute("Kind") == "Haul" and part:GetAttribute("Solver") == "Trace" and part:GetAttribute("Key") or nil
end
-- Two holes side by side, and what they have in a hand or a pocket goes into the other one.
-- Whichever they look at, it is the right one that is offered, and the hand goes there.
local NEXT = 4
local function twin(self, root, part, forward)
	local me, key = self.ctx.me, channel(part)
	if not key then return part end
	local function has(id) return me.hand == id or not me.hand and me.belt and table.find(me.belt, id) ~= nil end
	local hands = self.ctx.haulView
	if has(key) then return part end
	for other in self.handles do
		local theirs = other ~= part and other.Parent and channel(other)
		if theirs and has(theirs) and noun(theirs) == noun(key) and not other:GetAttribute("Occupied") and not other:GetAttribute("Proof")
			and (other.Position - part.Position).Magnitude <= NEXT then
			-- It has just gone home there, and only the word of that is still coming.
			if hands and hands.spent and hands:spent(other) then return nil end
			if (other.Position - root.Position).Magnitude > Contracts.Reach then return part, "too far" end
			if not self:near(root, other, nil, forward) then
				return other, if noun(key) == "fuse" then "face socket" else "face cradle"
			end
			return other
		end
	end
	-- A fuse for which there is no hole is one that is in its hole already. It is only not out of
	-- their pocket yet on this side of the wire, and nobody has done anything wrong.
	if noun(key) == "fuse" then
		for _, id in {me.hand or "", me.belt and me.belt[1] or "", me.belt and me.belt[2] or ""} do
			if noun(id) == "fuse" then return nil end
		end
	end
	-- A fuse for which there is no hole is one that is in its hole already. It is only not out of
	-- their pocket yet on this side of the wire, and nobody has done anything wrong.
	if noun(key) == "fuse" then
		for _, id in {me.hand or "", me.belt and me.belt[1] or "", me.belt and me.belt[2] or ""} do
			if noun(id) == "fuse" then return nil end
		end
	end
	return part
end

-- Something open with nothing in it has no word of its own. This is for a hand that goes
-- in all the same: what it finds there, once for each of them.
function Focus:empty(root: BasePart, camera: Camera): string?
	local origin, forward = camera.CFrame.Position, camera.CFrame.LookVector
	local found, best
	for part in self.handles do
		if not part.Parent then continue end
		local view = part.Position - origin
		if not part:GetAttribute("Empty") or view.Magnitude < 0.02 then continue end
		local dot = forward:Dot(view.Unit)
		if dot > (best or KEPT) and self:near(root, part) then found, best = part, dot end
	end
	self.tried = self.tried or setmetatable({}, {__mode = "k"})
	if not found or self.tried[found] then return nil end
	self.tried[found] = true
	return found:GetAttribute("Empty")
end

-- Only candidates in the short interaction cone reach a ray test. Treat small
-- boundary tremors independently from genuine changes of handle or occlusion.
function Focus:scan(root: BasePart, camera: Camera)
	local ctx = self.ctx
	local me, old = ctx.me, ctx.focus
	local origin, forward = camera.CFrame.Position, camera.CFrame.LookVector
	local now, best, choice = ctx.now(), math.huge, nil
	local rushed = ctx.climb ~= nil and ctx.climb.on == true
	local function candidate(part: BasePart, other)
		if not part.Parent then return end
		local dist = (part.Position - root.Position).Magnitude
		local reach = if other then Contracts.CrewReach else Contracts.Reach
		if dist > reach then return end
		local view = part.Position - origin
		if view.Magnitude < 0.02 then return end
		local dot = forward:Dot(view.Unit)
		-- Let the eye pick out a rag at either end of its stroke. Reach and the
		-- sightlines to the pane still go through the usual tests below.
		if not other and part:GetAttribute("MirrorEye") and ctx.haulView then
			local row = ctx.haulView.ids and ctx.haulView.ids[part.Name]
			local cloth = row and row.point and row.point - origin
			if cloth and cloth.Magnitude > 0.02 then dot = math.max(dot, forward:Dot(cloth.Unit)) end
		end
		-- The caps hang below the middle of the board. Looking at one is looking at it.
		if not other and ctx.state.night and part:GetAttribute("Kind") == "Panel" and Focus.cap(part.CFrame, origin, forward) then dot = 1 end
		-- The collision root remains upright while the suit crawls on the
		-- floor. Accept the visible harness too, with the same range and rays.
		if other and other.life=="Down" then
			local harness = self.ctx.workLamp and self.ctx.workLamp[other.slot]
			local point = if harness then harness.Position else part.Position - UP*1.46 + part.CFrame.LookVector*.85
			local low = point - origin
			if low.Magnitude>.02 and forward:Dot(low.Unit)>dot and not workspace:Raycast(origin,low,self.rays) then
				view,dot = low,forward:Dot(low.Unit)
			end
		end
		local same = old and (old.part == part or old.via == part)
		-- The wristband on the floor in there is as urgent as anything that is fixed to the wall.
		local quick = rushed and not other and (string.sub(part.Name, 1, 5) == "Climb" or part.Name == "Band")
		local grip = not other and part:GetAttribute("Kind") == "Haul"
		local cone = if quick then BROAD elseif grip then WIDE else CONE
		if dot < cone and not (same and dot >= (if quick then LOOSE elseif grip then KEPT else JITTER)
			and now - self.seen <= (if grip then BLINK else 0.15)) then return end
		-- Four wheels a thumb apart: there it is the one under the sight, and not the last one.
		-- So are the pin and the chain of a winch, and there it does not matter which is nearer.
		local beside = grip and part:GetAttribute("Beside") == true
		local score = (1 - dot) + 0.001 * (if beside then 3 else dist)
			- (if not same then 0 elseif beside or grip and part:GetAttribute("Detents") then 0.0002 else 0.003)
		if quick and part:GetAttribute("Alarm") == true then score -= URGENT end
		local label, hold, actionOnly, trade, item, revision, exact, needsStand
		if other then
			if other.life == "Down" then
				if other.pulledBy then return end
				-- Hands reserves the same target for Revive and Drag.
				local id = "Crew" .. other.slot
				for _, helper in ctx.state.crew do
					if helper.slot ~= me.slot and helper.hold and helper.hold.id == id then return end
				end
			end
			label, hold, actionOnly, trade, item, revision, exact = teammate(me, other)
			if not label then return end
			if other.life ~= "Up" then score -= 0.016 end
			needsStand = other.life == "Up" and other.crouch and me.hand ~= nil
			-- Keep rescue and nearby grips ahead of optional gifts and posture hints.
			if trade or needsStand then score += 0.06 end
			if needsStand then label = "they must stand" end
		else
			if part:GetAttribute("Sets") and (not me.hand or me.hand ~= part:GetAttribute("ClockId")) then return end
			if Focus.unavailable(ctx, part) then return end
			-- It is done, and they have seen it done. Only the word of it is still coming.
			if grip and ctx.haulView and ctx.haulView.spent and ctx.haulView:spent(part) then return end
			local kind = part:GetAttribute("Kind")
			-- Somewhere an act will want a hand later. Now it is only furniture.
			if not kind or kind == "Fixture" then return end
			-- Nothing in the night opens or shuts one of these, and nobody has said why
			-- anyone would. The shutters stay as the day shift left them.
			if kind == "Lever" and ctx.state.night then return end
			if kind == "Socket" or kind == "Shelf" or kind == "Haul" and part:GetAttribute("Solver") == "Trace" then
				local key = part:GetAttribute("Key")
				if me.hand == key or (not me.hand and table.find(me.belt, key)) then score -= 0.028 end
			elseif kind == "Pickup" and me.hand then return end
		end
		if score >= best or not self:near(root, part, reach) then return end
		if other then
			-- A rescue may be aimed at the harness below the root.
			if workspace:Raycast(origin, view, self.rays) then return end
		elseif not gets(self.rays, origin, part) then return end
		local value
		if other then
			value = {
				id = "Crew" .. other.slot, part = part, kind = "Crew", key = tostring(other.slot),
				idle = needsStand or nil, says = needsStand or nil,
				label = label, exact = exact or label, hold = hold, revision = revision or 0,
				trade = trade, item = item,
				actionOnly = actionOnly, life = other.life,
			}
		else
			local right, hint = twin(self, root, part, forward)
			value = right and control(ctx, right, camera)
			if value and hint then value.label, value.idle, value.says = hint, true, true end
			if value and right ~= part then value.via = part end
		end
		if not value then return end
		value.onAxis = dot >= cone
		choice, best = value, score
	end
	for part in self.handles do candidate(part, nil) end
	for _, other in ctx.state.crew do
		if other.slot == me.slot or not other.connected then continue end
		local player = Players:GetPlayerByUserId(other.userId)
		local body = player and player.Character
		local part = body and body:FindFirstChild("HumanoidRootPart")
		if part then candidate(part, other) end
	end
	if choice and choice.onAxis then self.seen = now end
	return choice
end

return Focus
