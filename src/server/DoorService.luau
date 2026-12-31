--!strict
-- One timeline per pair. Passability, the physical barrier and the hunter route
-- change together. Nothing scheduled outside this module can finish a stale move.
local Doors = {}
Doors.__index = Doors

local RISE, DESCEND, SETTLE, COOL = 0.40, 0.90, 1.30, 2
local HEIGHT, WEDGE = 10.5, 12
local FLIP_WINDOW, FLIP_REST = 12, 6

type Crew = {slot: number, connected: boolean, life: string, hand: string?, root: any}
type Context = {
	now: number, phase: string, crew: {[number]: Crew}, world: any, rooms: {[string]: any},
	hunter: any, second: any?, cargo: any, standing: () -> number,
	emit: (string, any, string) -> (), noise: (any, number, string, number?, string?) -> (),
	trace: (string, string) -> (),
}
type Leaf = {
	id: string, model: any, barrier: any, sill: any, signal: any, closed: any,
	passable: boolean, broken: boolean, height: number, from: number, phase: string,
}
type Pair = {
	a: Leaf, b: Leaf, revision: number, mode: string, reason: string, start: number,
	operator: number?, closing: Leaf?, wedged: Leaf?, wedgeUntil: number, coolUntil: number,
	lastFlip: {[number]: number}, rest: {[number]: number}, rattle: number,
}
type State = {ctx: Context, list: {Pair}, index: {[string]: Pair}, released: boolean}
export type Service = typeof(setmetatable({} :: State, Doors))

local function readLeaf(gate: any): Leaf
	return {
		id = gate.Name, model = gate.Leaf, barrier = gate.Barrier,
		closed = gate.Barrier.CFrame, sill = gate.Sill, signal = gate:FindFirstChild("Signal"),
		passable = false, broken = false, height = -1, from = 0, phase = "",
	}
end

local function identify(pair: Pair, id: string): (Leaf, Leaf)
	if pair.a.id == id then return pair.a, pair.b end
	return pair.b, pair.a
end

local function pose(leaf: Leaf, height: number, passable: boolean, phase: string)
	if leaf.height ~= height then
		leaf.model:PivotTo(leaf.closed + leaf.closed.UpVector * (HEIGHT * height))
		leaf.height = height
	end
	if leaf.passable ~= passable or leaf.phase == "" then
		leaf.barrier.CanCollide = not passable
		leaf.barrier.CanQuery = not passable
		leaf.passable = passable
	end
	if leaf.phase == phase then return end
	leaf.phase = phase
	-- The barrier already blocks passage while the shutter is still travelling.
	if leaf.barrier.SetAttribute then
		local shut = phase == "Closed" or phase == "Wedged"
		leaf.barrier:SetAttribute("GripDoor", if shut then "Shutter_" .. leaf.id else nil)
	end
	local signal = leaf.signal
	if signal then
		if phase == "Open" then
			signal.Color = Color3.fromRGB(132, 209, 169)
		elseif phase == "Closed" or phase == "Wedged" then
			signal.Color = Color3.fromRGB(222, 85, 53)
		else
			signal.Color = Color3.fromRGB(249, 181, 65)
		end
	end
end

local function occupied(sill: any, pos: any, radius: number): boolean
	local at = sill.CFrame:PointToObjectSpace(pos)
	local half = sill.Size * 0.5
	return math.abs(at.X) <= half.X + radius and math.abs(at.Z) <= half.Z + radius
		and math.abs(at.Y) <= half.Y + 2
end

local function blocked(ctx: Context, leaf: Leaf): boolean
	for _, p in ctx.crew do
		-- Downed and dragged roots count independently of the rescuer.
		if p.connected and p.root and p.root.Parent and occupied(leaf.sill, p.root.Position, 1) then
			return true
		end
	end
	local pos = ctx.hunter and ctx.hunter.position
	if pos and occupied(leaf.sill, pos, 1.8) then return true end
	local flank=ctx.second and ctx.second.position
	if flank and occupied(leaf.sill,flank,1.8) then return true end
	return ctx.cargo ~= nil and ctx.cargo:obstructs(leaf.sill)
end

local function operable(ctx: Context, p: Crew): boolean
	return ctx.phase == "Active" and ctx.crew[p.slot] == p and p.connected and p.life == "Up"
		and p.root ~= nil and p.root.Parent ~= nil and not p.hand
end

local function latch(ctx: Context, pair: Pair, leaf: Leaf, raised: boolean)
	pair.revision += 1
	ctx.emit(if raised then "GateOpen" else "GateClose", leaf.sill.Position, leaf.id)
	-- A shutter it tore up itself is audible to the crew, but does not
	-- pull it off a trail and send it looking for its own hands.
	if pair.reason~="Breach" then ctx.noise(leaf.sill.Position, 32, "Gate", pair.operator, leaf.id) end
end

local function obstruction(ctx: Context, pair: Pair, leaf: Leaf)
	if ctx.now < pair.rattle then return end
	pair.rattle = ctx.now + 1
	ctx.emit("GateBlocked", leaf.sill.Position, leaf.id)
	ctx.noise(leaf.sill.Position, 24, "GateBlocked", pair.operator, leaf.id)
end

local function clearWedge(ctx: Context, pair: Pair)
	local leaf = pair.wedged
	if not leaf then return end
	pair.wedged, pair.wedgeUntil = nil, 0
	pair.revision += 1
	pose(leaf, 0, false, "Closed")
	ctx.emit("GateEject", leaf.sill.Position, leaf.id)
end

local function lift(ctx: Context, pair: Pair, leaf: Leaf, fraction: number)
	if leaf.passable then
		pose(leaf, 1, true, if leaf.broken then "Broken" else "Open")
	elseif fraction >= 1 then
		pose(leaf, 1, true, if leaf.broken then "Broken" else "Open")
		latch(ctx, pair, leaf, true)
	else
		pose(leaf, leaf.from + (1 - leaf.from) * fraction, false, "Rising")
	end
end

local function releasePair(ctx: Context, pair: Pair, reason: string)
	clearWedge(ctx, pair)
	pair.mode, pair.reason = "Release", reason
	pair.operator, pair.closing = nil, nil
	pair.start, pair.coolUntil = ctx.now, ctx.now + RISE + COOL
	pair.revision += 1
	-- Capture actual height, including a partially descended blade. An already
	-- occupied or broken leaf must stop obstructing immediately.
	for _, leaf in {pair.a, pair.b} do
		leaf.from = leaf.height
		local freeNow = leaf.broken or (not leaf.passable and blocked(ctx, leaf))
		lift(ctx, pair, leaf, if freeNow then 1 else 0)
	end
end

local function tickPair(ctx: Context, pair: Pair)
	local now = ctx.now
	if pair.wedged and now >= pair.wedgeUntil then clearWedge(ctx, pair) end
	if pair.mode == "Still" then return end
	local start = pair.start
	local raised = now >= start + RISE
	local fraction = if raised then 1 else math.clamp((now - start) / RISE, 0, 1)
	if pair.mode == "Release" then
		lift(ctx, pair, pair.a, fraction)
		lift(ctx, pair, pair.b, fraction)
		if raised then pair.mode = "Still" end
		return
	end

	local closing = assert(pair.closing)
	local _, opening = identify(pair, closing.id)
	lift(ctx, pair, opening, fraction)
	if not raised then return end
	if blocked(ctx, closing) then
		-- A safety stop is terminal. Never auto-retry after the person moves.
		local moved = closing.height < 1
		pose(closing, 1, true, "Open")
		if moved then latch(ctx, pair, closing, true) end
		obstruction(ctx, pair, closing)
		pair.mode, pair.reason, pair.closing = "Still", "Blocked", nil
		pair.operator = nil
		pair.coolUntil = now + COOL
		pair.revision += 1
		ctx.trace("GateSafety", closing.id)
		return
	end
	if now < start + DESCEND then return end
	if now < start + SETTLE then
		if closing.passable then pair.revision += 1 end
		pose(closing, math.clamp((start + SETTLE - now) / RISE, 0, 1), false, "Closing")
		return
	end

	pose(closing, 0, false, "Closed")
	latch(ctx, pair, closing, false)
	local slot = assert(pair.operator)
	local settled = start + SETTLE
	if pair.lastFlip[slot] and settled < pair.lastFlip[slot] + FLIP_WINDOW then
		pair.rest[slot] = settled + FLIP_REST
	end
	pair.lastFlip[slot] = settled
	pair.mode, pair.reason, pair.closing = "Still", "Settled", nil
	pair.operator = nil
	ctx.trace("GateClosed", closing.id)
end

function Doors.reset(self: Service)
	self.released = false
	for _, pair in self.list do
		pair.mode, pair.reason, pair.start = "Still", "Reset", 0
		pair.revision += 1
		pair.operator, pair.closing, pair.wedged = nil, nil, nil
		pair.coolUntil, pair.wedgeUntil, pair.rattle = 0, 0, 0
		pair.lastFlip, pair.rest = {}, {}
		pair.a.broken, pair.b.broken = false, false
		pose(pair.a, 1, true, "Open")
		pose(pair.b, 0, false, "Closed")
	end
end

function Doors.new(ctx: Context): Service
	local self = setmetatable({ctx = ctx, list = {}, index = {}, released = false} :: State, Doors)
	local gates = ctx.world.Gates
	local ids: {string} = {}
	for _, gate in gates:GetChildren() do
		local id = gate.Name
		assert(string.match(id, "^[A-Za-z]+[AB]$"), "Unexpected gate " .. id)
		table.insert(ids, id)
	end
	table.sort(ids)
	for _, id in ids do
		if id:sub(-1) == "A" then
			local mate = id:sub(1, -2) .. "B"
			assert(not self.index[id] and gates:FindFirstChild(mate), "Invalid shutter pair " .. id)
			local pair = {
				a = readLeaf(gates[id]), b = readLeaf(gates[mate]), revision = 0,
				mode = "Still", reason = "Reset", start = 0, coolUntil = 0,
				wedgeUntil = 0, rattle = 0, lastFlip = {}, rest = {},
			} :: Pair
			self.index[id], self.index[mate] = pair, pair
			table.insert(self.list, pair)
		end
	end
	assert(#self.list > 0 and 2 * #self.list == #ids, "Missing or duplicate shutter")
	self:reset()
	return self
end

-- A moving leaf changes physical and acoustic passage at these two
-- instants. Expose them to the shift clock while a projectile is live.
function Doors.nextEdge(self: Service): number?
	local now=self.ctx.now
	local edge: number?=nil
	for _,pair in self.list do
		if pair.mode=="Still" then continue end
		local at=pair.start+RISE
		if now>=at then
			if not pair.closing then continue end
			at=pair.start+DESCEND
		end
		if at>now and (not edge or at<edge) then edge=at end
	end
	return edge
end

function Doors.tick(self: Service, _dt: number)
	if self.ctx.phase ~= "Active" then return end
	for _, pair in self.list do tickPair(self.ctx, pair) end
end

function Doors.open(self: Service, id: string): boolean
	local pair = self.index[id]
	if not pair then return false end
	local leaf = identify(pair, id)
	return leaf.passable
end

-- Both lever faces express one orientation. Even with both raised, the local
-- open leaf is the one the operator is choosing to close.
function Doors.pull(self: Service, p: Crew, id: string, revision: number): (boolean, string?)
	local ctx, pair = self.ctx, self.index[id]
	if not pair or not operable(ctx, p) then return false, "Lever unavailable" end
	if pair.a.broken or pair.b.broken then return false, "Broken link" end
	if pair.mode ~= "Still" then return false, "Shutter moving" end
	if pair.wedged then return false, "Wedge  ·  release first" end
	if ctx.now < pair.coolUntil then return false, "Shutter cooling" end
	if revision ~= pair.revision then return false, "Shutter changed  ·  pull again" end
	if ctx.now < (pair.rest[p.slot] or 0) and ctx.standing() > 1 then return false, "Let a friend pull" end
	local leaf, mate = identify(pair, id)
	local closing = if leaf.passable then leaf else mate
	if blocked(ctx, closing) then
		obstruction(ctx, pair, closing)
		return false, "Clear sill  ·  pull again"
	end
	pair.mode, pair.reason, pair.closing = "Swap", "Swap", closing
	pair.operator = p.slot
	pair.start, pair.coolUntil = ctx.now, ctx.now + SETTLE + COOL
	pair.revision += 1
	for _, side in {leaf, mate} do
		side.from = side.height
		if side == closing then
			pose(side, 1, true, "Warning")
		elseif not side.passable then
			pose(side, 0, false, "Rising")
		end
		ctx.emit("GateStart", side.sill.Position, side.id)
	end
	ctx.trace("GatePull", string.format("%d closes %s", p.slot, closing.id))
	return true, nil
end

function Doors.wedge(self: Service, p: Crew, id: string, revision: number?): (boolean, string?)
	local ctx, pair = self.ctx, self.index[id]
	if not pair or not operable(ctx, p) or (revision and revision ~= pair.revision) then
		return false, "Wedge unavailable"
	end
	local leaf, mate = identify(pair, id)
	if pair.mode ~= "Still" or pair.wedged or leaf.passable or not mate.passable
		or leaf.broken or mate.broken then return false, "Choose a closed shutter" end
	pair.wedged, pair.wedgeUntil = leaf, ctx.now + WEDGE
	pair.revision += 1
	pose(leaf, 0, false, "Wedged")
	ctx.emit("GateWedge", leaf.sill.Position, id)
	return true, nil
end

function Doors.eject(self: Service, p: Crew, id: string, revision: number): (boolean, string?)
	local ctx, pair = self.ctx, self.index[id]
	if not pair or not operable(ctx, p) or not pair.wedged or revision ~= pair.revision then
		return false, "No wedge to release"
	end
	clearWedge(ctx, pair)
	return true, nil
end

function Doors.release(self: Service): boolean
	local ctx = self.ctx
	if self.released or ctx.phase ~= "Active" then return false end
	self.released = true
	for _, pair in self.list do releasePair(ctx, pair, "Case") end
	local security = ctx.rooms.L08
	ctx.emit("GateRelease", if security then security.Position else nil, "L08")
	ctx.trace("GateRelease", "Case")
	return true
end

-- Server-only transitions. A broken pair is never restored by a timer or theft.
function Doors.breach(self: Service, id: string): boolean
	local pair = self.index[id]
	if not pair or self.ctx.phase ~= "Active" then return false end
	local leaf = identify(pair, id)
	if leaf.broken then return false end
	leaf.broken = true
	releasePair(self.ctx, pair, "Breach")
	self.ctx.emit("GateBreak", leaf.sill.Position, id)
	return true
end

function Doors.repair(self: Service, id: string): boolean
	local pair = self.index[id]
	if not pair or self.ctx.phase ~= "Active" then return false end
	local leaf = identify(pair, id)
	if not leaf.broken then return false end
	leaf.broken = false
	releasePair(self.ctx, pair, "Repair")
	return true
end

function Doors.snapshot(self: Service)
	local result = {}
	for id, pair in self.index do
		local leaf, mate = identify(pair, id)
		result[id] = {
			open = leaf.passable, revision = pair.revision, mate = mate.id,
			phase = leaf.phase, coolUntil = pair.coolUntil,
			wedgeUntil = pair.wedgeUntil, wedged = pair.wedged == leaf, broken = leaf.broken,
			target = if pair.closing then pair.closing.id else nil,
			at = pair.start, reason = pair.reason,
		}
	end
	return result
end

return Doors
