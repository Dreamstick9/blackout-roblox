-- One record per authored load. Its visual, grip and custodian can change
-- independently without ever creating another task ID or sale entitlement.
local Models = require(script.Parent.CargoModels)
local Sites = require(script.Parent.CargoSites)
local Throws = require(script.Parent.CargoThrows)
local Cargo = {}
Cargo.__index = Cargo

-- What is said of a glass that is no use any more, wherever it is said.
Cargo.Half = "Half gone. More in Medical"
local LOST_DELAY = 2
local STALL = 45
local RECALL = 5
local HAND_RATE = 1/24
local AUDIT_RATE = 0.2

local function up(p): boolean
	return p and p.connected and p.root and p.root.Parent and p.life == "Up"
end

local function freePocket(p): number?
	for n = 1, 2 do
		if not p.belt[n] then return n end
	end
	return nil
end

local function clearOwner(item)
	local p = item.owner
	if not p then return end
	if item.pocket then
		if p.belt[item.pocket] == item.id then p.belt[item.pocket] = nil end
		if p.selected == item.pocket then p.selected = 0 end
	elseif p.hand == item.id then
		p.hand = nil
	end
	if item.fill then p.level = nil end
	item.owner, item.pocket, item.recallAt, item.votes = nil, nil, nil, nil
	item.retryAt, item.met = nil, nil
end

local function valid(item, container): boolean
	local model = item.model
	return model ~= nil and model.Parent == container and model.PrimaryPart ~= nil
end

local function show(self, item)
	local models = self.ctx.world.Items
	if not valid(item, models) then
		if item.model then item.model:Destroy() end
		item.model = Models.build(item.id, item.def, item.pose)
	end
	local model = item.model
	model.PrimaryPart.CFrame = item.pose
	if item.fill and model:GetAttribute("Level") ~= item.eighths then Models.fill(model, item.eighths) end
	model:SetAttribute("State", item.state)
	model:SetAttribute("Carrier", if item.owner then item.owner.slot else 0)
	model:SetAttribute("Generation", item.generation)
	model.Parent = models
end

local function lockGrip(self, item)
	if not item.grip then return end
	if self.ctx.handles[item.id] == item.grip then self.ctx.handles[item.id] = nil end
	item.grip:Destroy()
	item.grip = nil
end

local function loose(self, item, pose: CFrame)
	clearOwner(item)
	lockGrip(self, item)
	item.state, item.pose, item.safe = "Loose", pose, pose
	item.missingAt, item.available = nil, nil
	item.generation += 1
	show(self, item)
	local room = self.ctx.roomAt(pose.Position + Vector3.yAxis*0.4)
	item.grip = Models.grip(item.model, item.def, room, item.generation, item.id == "Case" and not self.theft)
	if item.def.tool == "Detector" then
		item.grip:SetAttribute("Label","Take detector · "..item.charges.." left")
	end
	self.ctx.handles[item.id] = item.grip
end

local function warnHalf(ctx, item, p)
	if item.fill >= ctx.rules.Glass.Useful - 1e-6 then return end
	item.warned = item.warned or {}
	if item.warned[p] then return end
	item.warned[p] = true
	ctx.note(p, Cargo.Half)
	ctx.trace("Half gone", item.id.." / slot "..p.slot)
end

local function assign(self, item, p)
	clearOwner(item)
	lockGrip(self, item)
	local pocket = if item.def.family == "Fuse" then freePocket(p) else nil
	p.selected = 0
	item.owner = p
	item.progressAt = self.ctx.now
	local target = self.ctx.handles["Seat"..item.id]
	item.closest = if target then (target.Position - p.root.Position).Magnitude else math.huge
	item.entered = target and target:GetAttribute("Room") == p.room
	item.start, item.last, item.met = p.root.Position, p.root.Position, {}
	item.votes = {}
	item.former, item.reservedTo = nil, nil
	if pocket then
		item.state, item.pocket = "Belt", pocket
		p.belt[pocket] = item.id
		item.model:Destroy()
		item.model = nil
	else
		item.state, p.hand = "Hand", item.id
		if item.fill then
			item.sway, p.level = nil, item.eighths
			warnHalf(self.ctx, item, p)
		end
		item.pose = self.sites:carry(p, item)
		show(self, item)
	end
end

function Cargo.new(ctx)
	return setmetatable({ctx = ctx, records = {}}, Cargo)
end

function Cargo:reset()
	if self.throws then self.throws:clear() end
	for _, item in self.records do
		clearOwner(item)
		lockGrip(self, item)
		if item.model then item.model:Destroy() end
	end
	table.clear(self.records)
	local ctx = self.ctx
	self.sites = Sites.new(ctx, self.records)
	self.throws = Throws.new(ctx, self.sites)
	self.theft, self.nextCheck, self.nextPose = false, 0, 0
	self.serial = 8
	for id, def in Models.catalog do
		local marker = ctx.world.Markers:FindFirstChild(id)
		if not marker then continue end
		-- A real drawer pull creates the first grip. The older offline fixture
		-- keeps its direct marker path with no dependency on the drawer service.
		local drawer = marker:GetAttribute("Drawer")
		if drawer and ctx.drawers and ctx.handles[drawer] then continue end
		local item = {id = id, def = def, home = marker.CFrame, generation = 0}
		self.records[id] = item
		loose(self, item, item.home)
		if id == "Case" then marker:SetAttribute("Released", false) end
	end
end

-- The Medical inspection window contains only a visual. It grants no handle,
-- inventory entry or obstruction and is replaced on the one accepted search.
function Cargo:sample(key: string, pose: CFrame)
	local def = Models.gear[key] or Models.props[key]
	return Models.build("Sample",assert(def),pose)
end

-- Finds, loose tools and pocket drops use the same custody and support rules.
-- Each time a tool leaves a belt, a fresh pickup ID invalidates old claims.
function Cargo:reveal(key: string, pose: CFrame, charges: number?, scanAt: number?)
	local def = Models.gear[key] or Models.props[key]
	local id
	if key=="Triangle" then
		if self.records.Triangle then return nil end
		def,id = Models.catalog.Triangle,"Triangle"
	else
		if not def then return nil end
		self.serial += 1
		id = (if def.tool then "Field"..key else key)..self.serial
	end
	local item = {id=id,def=def,home=pose,generation=0,charges=charges,scanAt=scanAt}
	if key=="Detector" then item.charges=math.clamp(charges or 1,1,3) end
	if def.family=="Glass" then item.fill,item.eighths=1,self.ctx.rules.Glass.Eighths end
	self.records[id]=item
	loose(self,item,pose)
	return id
end

-- A fixed drawer has already supported this load. Its grip must exist
-- on the same tick as the sound, even between support audits.
function Cargo:uncover(id: string, saved, pose: CFrame, home: CFrame)
	local def = Models.catalog[id] or Models.props[id]
	local item = saved or {id=id,def=assert(def,id),generation=0}
	item.home = home
	self.records[id] = item
	loose(self, item, pose)
end

function Cargo:holds(p, id: string): boolean
	local item = self.records[id]
	if not item or item.owner ~= p then return false end
	if item.pocket then return p.belt[item.pocket] == id end
	return p.hand == id
end

function Cargo:take(p, id: string, generation: number?)
	local item = self.records[id]
	local ctx = self.ctx
	if not up(p) or p.hand then return false, "Free your hands" end
	if not item or item.state ~= "Loose" or not item.grip or not item.grip.Parent
		or ctx.handles[id] ~= item.grip or not valid(item, ctx.world.Items)
		or (generation ~= nil and generation ~= item.generation) then
		if item and item.owner then return false, "Taken by crew "..item.owner.slot end
		return false, "Grip moved"
	end
	local tool = item.def.tool
	-- A clock is the size of a fist, and nobody stands up in here without a reason.
	if p.crouch and not tool and item.def.label ~= "Clock" and not item.fill and not (item.def.family == "Fuse" and freePocket(p)) then return false, "Stand to carry" end
	if p.slot == item.former and ctx.now < item.reservedTo then return false, "Let a teammate take it" end
	if not (ctx.handRange or ctx.reach)(p, item.grip) then return false, "Move closer" end
	local origin = item.pose.Position
	if tool then
		local slot = freePocket(p)
		if not slot then return false,"Both pockets full" end
		if tool=="Detector" and (p.belt[1]=="Detector" or p.belt[2]=="Detector") then
			return false,"Already carrying a detector"
		end
		-- Return custody to the belt before the next request is considered.
		-- The issued-kit manifest stays unchanged until successful settlement.
		lockGrip(self,item)
		item.model:Destroy()
		self.records[id]=nil
		p.belt[slot],p.selected=tool,0
		if tool=="Detector" then
			p.charges,p.scanAt=item.charges,item.scanAt or 0
		end
		ctx.emit("Pickup",origin,tool)
		return true
	end
	assign(self, item, p)
	if ctx.lightStamp then ctx.lightStamp:claim(id, p.slot, ctx.now) end
	if ctx.commendations then ctx.commendations:claim(id, item.generation, p.slot) end
	if id == "Case" and not self.theft then
		self.theft = true
		ctx.world.Markers.Case:SetAttribute("Released", true)
		ctx.doors:release()
		ctx.emit("CaseAlarm", origin, "All shutters released")
		ctx.noise(origin, 58, "CaseAlarm", p.slot)
		ctx.trace("Theft", "Case / slot "..p.slot)
	else
		ctx.emit("Pickup", origin, id)
	end
	return true
end

local function moving(ctx, p): boolean
	return (p.going or 0) > ctx.rules.Glass.Still
end

function Cargo:pass(p, recipient)
	if not up(p) or not up(recipient) or p == recipient or not p.hand or not self:holds(p, p.hand) then
		return false, "Offer expired"
	end
	if recipient.hand or recipient.crouch then return false, "Hands unavailable" end
	local a, b = p.root.Position, recipient.root.Position
	if (a-b).Magnitude > 5 or not self.ctx.clear(a,b) then return false, "Move closer" end
	local item = self.records[p.hand]
	-- Four hands on one rim, and neither pair going anywhere.
	if item.fill and (moving(self.ctx, p) or moving(self.ctx, recipient)) then return false, "Stand still" end
	assign(self, item, recipient)
	self.ctx.emit("Pass", b, item.id)
	return true
end

-- held is a hand that has worked it all the way home. It was let when it closed, and by the
-- end of it the head is somewhere else.
function Cargo:seat(p, id: string, socketId: string, held: boolean?)
	local ctx = self.ctx
	local handle = ctx.handles[socketId]
	local marker = ctx.world.Markers:FindFirstChild(socketId)
	local expected = if id == "Case" then "Shelf" else "Seat"..id
	if socketId ~= expected or not handle or handle:GetAttribute("Key") ~= id or not marker then
		return false, "Check the matching mark"
	end
	if not up(p) or not self:holds(p, id) or (p.hand and p.hand ~= id) or not held and not ctx.reach(p, handle) then
		return false, "Bring "..id.." to the mark"
	end
	local item = self.records[id]
	clearOwner(item)
	item.state, item.pose = "Seated", marker.CFrame
	show(self, item)
	ctx.trace("Seat", socketId.." / slot "..p.slot)
	return true
end

-- A load the last shift had already delivered. Nobody carried it here, so it
-- leaves no trace, claim or sound. Everything else reads it as any other seat.
function Cargo:preseat(id: string): boolean
	local item = self.records[id]
	local marker = self.ctx.world.Markers:FindFirstChild("Seat"..id)
	if not item or item.state ~= "Loose" or not marker then return false end
	lockGrip(self, item)
	item.state, item.pose = "Seated", marker.CFrame
	item.missingAt = nil
	item.generation += 1
	show(self, item)
	return true
end

local function returned(self, item, pose)
	loose(self, item, pose)
	self.ctx.emit("Returned", pose.Position, item.id)
	self.ctx.trace("Returned", item.id.." / "..item.generation.." / "..item.grip:GetAttribute("Room"))
end

local function recover(self, item)
	local pose = item.safe
	if item.placed and not self.sites:clear(item,pose) then
		pose = self.sites:recoverTool(item)
		if not pose then
			-- Do not duplicate a tool or simulate support over a missing floor.
			-- Recheck the original site after the next normal recovery interval.
			if item.model then item.model:Destroy() item.model=nil end
			item.missingAt=self.ctx.now
			return
		end
	elseif pose ~= item.home and not self.sites:clear(item, pose) then pose = item.home end
	returned(self,item,pose)
end

-- Gone for good. Whoever set it out hears of it and may set out another.
local function smash(self, item, p)
	local ctx, at = self.ctx, item.pose.Position
	clearOwner(item)
	lockGrip(self, item)
	if item.model then item.model:Destroy() end
	self.records[item.id] = nil
	ctx.emit("Smash", at, item.id)
	ctx.noise(at, ctx.rules.Noise.Smash, "Smash", p.slot, item.id)
	ctx.trace("Smash", item.id.." / slot "..p.slot)
	if self.broke then self.broke(item.id, at, p) end
end

local function place(self, item, p, forced)
	if item.fill and forced and p.life ~= "Up" then smash(self, item, p) return true end
	local pose = self.sites:drop(p, item)
	if not pose then
		if not forced then return false, "Find clear floor" end
		recover(self, item)
		return true
	end
	loose(self, item, pose)
	if forced and p.life == "Grabbed" and self.ctx.commendations then
		self.ctx.commendations:drop(item.id, item.generation, p.slot)
	end
	self.ctx.emit("Drop", pose.Position, item.id)
	self.ctx.noise(pose.Position, if item.fill then self.ctx.rules.Noise.SetDown elseif item.def.quiet then 10 else 24,
		"Drop", p.slot, item.id)
	return true
end

function Cargo:drop(p, forced: boolean?)
	if forced then
		-- A disconnect or catch also releases both quest pockets, never shop gear.
		for _, item in self.records do
			if item.owner == p then place(self, item, p, true) end
		end
		return true
	end
	if not up(p) then return false, "Cannot set down" end
	local id = p.hand or p.belt[p.selected]
	if not p.hand and id and Models.gear[id] then
		if p.selected~=1 and p.selected~=2 then return false,"Select equipment" end
		local detector = id=="Detector"
		if detector and (p.charges or 0)<1 then return false,"No scans left" end
		local pose = self.sites:drop(p,{def=Models.gear[id]})
		if not pose then return false,"Find clear floor" end
		local pickup = self:reveal(id,pose,if detector then p.charges else nil,if detector then p.scanAt else nil)
		if not pickup then return false,"Cannot put down tool" end
		self.records[pickup].placed=true
		if detector then p.charges,p.scanAt=0,0 end
		p.belt[p.selected],p.selected=nil,0
		self.ctx.emit("Drop",pose.Position,id)
		self.ctx.noise(pose.Position,24,"Drop",p.slot,pickup)
		return true
	end
	if not id or not self:holds(p, id) then return false, "Hands empty" end
	return place(self, self.records[id], p, false)
end

local function validDirection(direction: Vector3): boolean
	return typeof(direction) == "Vector3" and direction.Magnitude > 0.95 and direction.Magnitude < 1.05
end

function Cargo:throw(p, direction: Vector3)
	if not up(p) or not validDirection(direction) then return false, "Check aim" end
	local item = self.records[p.hand]
	if not item or item.owner ~= p or item.def.family ~= "Prop" then return false, "Set down or pass" end
	if not valid(item, self.ctx.world.Items) then show(self, item) end
	clearOwner(item)
	self.throws:launch(p, direction, item)
	return true
end

-- Gear inventory validates the selected decoy and spends it only on success.
function Cargo:decoy(p, direction: Vector3)
	if not up(p) or p.hand or not validDirection(direction) then return false, "Free hands and aim" end
	self.throws:launch(p, direction)
	return true
end

function Cargo:obstructs(zone: BasePart): boolean
	for _, item in self.records do
		if item.def.family == "Prop" or item.def.tool or item.state == "Belt" or item.state == "Seated" then continue end
		if Sites.overlaps(zone, item.pose.Position, item.def.size) then return true end
	end
	return false
end

local function stalled(self, item): boolean
	return item.owner ~= nil and (item.def.family == "Can" or item.def.family == "Fuse")
		and self.ctx.now - item.progressAt >= STALL
end

-- A receiver walking up to a motionless carrier cannot erase a vote. Credit
-- the carrier crossing into actual offer range once per receiver per grip.
local function approach(self, item, at, last)
	local p = item.owner
	if p.hand ~= item.id or p.hold or p.drag or p.vault or (at-last).Magnitude < .1 then return false end
	local reached = false
	for slot, q in self.ctx.crew do
		if q == p or item.met[slot] or not up(q) or q.rejoining or q.hand or q.hold or q.drag
			or q.crouch or q.vault then continue end
		local to = q.root.Position
		local gap = (at-to).Magnitude
		if gap <= 5 and (last-to).Magnitude > 5 and (item.start-to).Magnitude > gap+2
			and self.ctx.reach(p,q.root,5) then
			item.met[slot], reached = true, true
		end
	end
	return reached
end

local function progress(self, item)
	local goal = self.ctx.handles["Seat"..item.id]
	if not goal then return end
	local at = item.owner.root.Position
	local moved = approach(self,item,at,item.last)
	item.last = at
	-- A longer route can enter the right room farther from the socket
	-- than the previous closest point. Re-crossing its sill buys no time.
	if not item.entered and item.owner.room == goal:GetAttribute("Room") then
		item.entered, moved = true, true
	end
	local distance = (goal.Position - at).Magnitude
	if distance + 2 < item.closest then item.closest, moved = distance, true end
	if moved then
		item.progressAt = self.ctx.now
		table.clear(item.votes)
	end
end

-- A committed recall belongs to the item. An unsigned request expires
-- with its voter, even if the same slot returns before the next heartbeat.
function Cargo:withdraw(slot: number)
	for _,item in self.records do
		if item.votes and not item.recallAt then item.votes[slot]=nil end
	end
end

function Cargo:recall(p, id: string)
	local item = self.records[id]
	if not up(p) or not item or not stalled(self,item) or p == item.owner or not up(item.owner) then
		return false, "Return unavailable"
	end
	if item.recallAt then return false, "Return pending" end
	-- Session validates movement before dispatching queued votes. The next
	-- ordinary support audit may still be several frames away.
	progress(self,item)
	if not stalled(self,item) then return false, "Return unavailable" end
	item.votes[p.slot] = true
	local n = 0
	for slot in item.votes do
		if up(self.ctx.crew[slot]) then n += 1 end
	end
	if n < 2 then return true, "One more vote" end
	item.recallAt = self.ctx.now + RECALL
	self.ctx.trace("Recall", item.id.." / slot "..item.owner.slot)
	return true
end

local function monitor(self, item)
	local p = item.owner
	local ctx = self.ctx
	if not up(p) then
		place(self, item, p, true)
		return
	end
	if item.recallAt then
		if ctx.now >= (item.retryAt or item.recallAt) then
			local pose = self.sites:recall(p,item)
			if not pose then
				-- Keep the one grip until legal support returns. Never scan
				-- all landings at render frequency on a missing floor.
				if not item.retryAt then ctx.trace("RecallBlocked", item.id.." / "..p.room) end
				item.retryAt = ctx.now + AUDIT_RATE
				return
			end
			item.former, item.reservedTo = p.slot, ctx.now + RECALL
			returned(self,item,pose)
		end
		return
	end
	progress(self,item)
	-- In a pair there is nobody else to vote a missing friend's fuse back.
	if ctx.night and ctx.night.act == 1 and (item.id == "Triangle" or item.id == "Square")
		and stalled(self, item) and ctx.night:absent(p) then
		for _, other in ctx.crew do
			if up(other) and not ctx.night:absent(other) then
				returned(self, item, item.home)
				break
			end
		end
	end
end

local function audit(self, item)
	local ctx = self.ctx
	local present = valid(item, ctx.world.Items)
	if item.state == "Loose" then
		local intact = present and item.grip and item.grip.Parent == item.model
			and (item.model.PrimaryPart.CFrame.Position - item.pose.Position).Magnitude < 0.08
		-- Authored trays are fixed. Recheck player-created resting places when
		-- a moving part or disappearing support could invalidate the footprint.
		if intact and ((not item.placed and item.pose == item.home) or self.sites:clear(item,item.pose)) then return end
		lockGrip(self, item)
		item.missingAt = item.missingAt or ctx.now
		if ctx.now >= item.missingAt + LOST_DELAY then recover(self, item) end
	elseif item.state == "Settling" and ctx.now >= item.available then
		loose(self, item, item.pose)
	elseif item.state == "Seated" and (not present or (item.model.PrimaryPart.CFrame.Position - item.pose.Position).Magnitude >= 0.08) then
		show(self, item)
	end
	if item.owner then monitor(self, item) end
end

-- A glass is judged on the floor its carrier was allowed to cover, read every
-- twentieth of a second whatever the frame rate. Velocity over one fifth of a
-- second against the fifth before it, how far the body came round in it, and
-- whether it was a run.
local GRID = 0.05
local function slosh(self, item)
	local ctx, p = self.ctx, item.owner
	local rule, now = ctx.rules.Glass, ctx.now
	local root, guard = p.root, p.validated
	local at = (if guard then guard.pose.Position else root.Position) * Vector3.new(1, 0, 1)
	local look = root.CFrame.LookVector
	local s = item.sway
	-- Hands that are letting it down into something hold it level, wherever the head goes.
	if p.hold then
		item.sway, item.tilt = nil, 0
		return
	end
	-- New hands, or a body the server has put somewhere else.
	if not s or s.root ~= root or s.guard ~= guard then
		item.sway = {root = root, guard = guard, last = now, at = at, look = look, yaw = 0, wound = 0, due = now, marks = {}, beat = if s then s.beat else 0}
		return
	end
	local yaw = s.yaw + math.atan2(s.look.X*look.Z - s.look.Z*look.X, s.look.X*look.X + s.look.Z*look.Z)
	local span = math.round(rule.Over / GRID)
	while s.due <= now + 1e-6 do
		local part = if now > s.last then math.clamp((s.due - s.last) / (now - s.last), 0, 1) else 1
		local marks = s.marks
		table.insert(marks, {at = s.at:Lerp(at, part), yaw = s.yaw + (yaw - s.yaw)*part, speed = p.speed})
		s.due += GRID
		local n = #marks
		if n > span*2 + 1 then table.remove(marks, 1) n -= 1 end
		if n <= span then continue end
		local a, b = marks[n], marks[n - span]
		-- A few steps can arrive together. Count at most the pace they
		-- were allowed, and remember it for when they stop.
		local going = (a.at - b.at) / rule.Over
		local limit = ctx.rules.Carry
		for i = n - span, n do limit = math.max(limit, marks[i].speed or 0) end
		if going.Magnitude > limit then going = going.Unit * limit end
		a.going = going
		local was = b.going or going
		-- A thing going twice as fast is four times the trouble to stop.
		local tilt = (going*going.Magnitude - was*was.Magnitude).Magnitude / ctx.rules.Carry / rule.Push
		local spin = math.deg(math.abs(a.yaw - b.yaw)) / rule.Over / rule.Turn
		tilt += spin
		-- A head goes one way and comes back. It is only when it goes on round that the arms
		-- are left behind, and what is in them.
		local by = a.yaw - marks[n - 1].yaw
		s.wound = if by*s.wound < 0 or math.deg(math.abs(by)) < rule.Turn*GRID*.5 then by else s.wound + by
		tilt += math.max(0, going.Magnitude - rule.Fast) / rule.Run
		item.tilt = tilt
		-- The lip rings first. A steady hand can ride out a single jolt.
		-- Use real sample arrival time so a long frame cannot eat the warning.
		if item.fill == 0 or tilt <= rule.Level then
			if s.warn and now-(s.unsteady or now)>.25 then s.warn=nil end
			continue
		end
		s.unsteady=now
		if not s.warn then
			s.warn=now
			if ctx.private then ctx.private(p,"DrawerHint",item.pose.Position,"Glass")
			else ctx.emit("DrawerHint",item.pose.Position,"Glass") end
		end
		if now-s.warn<.55 then continue end
		if math.deg(math.abs(s.wound)) < rule.Round then tilt -= spin end
		if tilt <= rule.Level then continue end
		item.fill = math.max(0, item.fill - math.min(tilt - rule.Level, rule.Most)^2*rule.Spill*GRID)
		if now >= s.beat then
			s.beat = now + rule.Beat
			ctx.emit("Clink", item.pose.Position, item.id)
			ctx.noise(item.pose.Position, ctx.rules.Noise.Clink, "Clink", p.slot, item.id)
		end
	end
	s.last, s.at, s.look, s.yaw = now, at, look, yaw
	-- Said as it happens, and once. The far end of the building is no place to hear
	-- that it was all for nothing.
	warnHalf(ctx, item, p)
	local eighths = math.ceil(item.fill*rule.Eighths - 1e-9)
	if item.fill < rule.Useful - 1e-6 then
		eighths = math.min(eighths, math.ceil(rule.Useful * rule.Eighths) - 1)
	end
	if eighths ~= item.eighths then
		item.eighths, p.level = eighths, eighths
		if item.model then Models.fill(item.model, eighths) end
		ctx.dirty = true
	end
end

-- How much is left in a glass, from 0 to 1, or nil if there is no such glass.
function Cargo:level(id: string): number?
	local item = self.records[id]
	return item and item.fill
end

-- Used up where it stands. No sound, no trace of it, and no hands on it.
function Cargo:spend(id: string): boolean
	local item = self.records[id]
	if not item then return false end
	clearOwner(item)
	lockGrip(self, item)
	if item.model then item.model:Destroy() end
	self.records[id] = nil
	self.ctx.dirty = true
	return true
end

function Cargo:tick(_dt: number)
	self.throws:tick()
	local now = self.ctx.now
	local update, check = now >= self.nextPose, now >= self.nextCheck
	if update then self.nextPose = now + HAND_RATE end
	if check then self.nextCheck = now + AUDIT_RATE end
	for _, item in self.records do
		-- A committed return is its own deadline, independent of both the
		-- 5 Hz support audit and the 24 Hz hand animation.
		if check or (item.recallAt and now >= (item.retryAt or item.recallAt)) then audit(self, item) end
		if item.fill and item.state == "Hand" and up(item.owner) then slosh(self, item) end
		if update and item.state == "Hand" and up(item.owner) then
			local pose = self.sites:carry(item.owner, item)
			item.pose = pose
			if valid(item, self.ctx.world.Items) then
				local root = item.model.PrimaryPart
				if root.CFrame ~= pose then root.CFrame = pose end
			else
				show(self, item)
			end
		end
	end
end

function Cargo:snapshot()
	local snapshot = {}
	for id, item in self.records do
		local p = item.owner
		snapshot[id] = {
			state = item.state, slot = if p then p.slot else 0, generation = item.generation,
			prop = item.def.family=="Prop", tool=item.def.tool, charges=item.charges,
			room = if p then p.room else self.ctx.roomAt(item.pose.Position + Vector3.yAxis*0.4),
			recallAt = item.recallAt, stalled = stalled(self,item) or nil, level = item.eighths,
		}
	end
	return snapshot
end

return Cargo
