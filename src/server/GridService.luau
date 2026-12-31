--!strict
-- The grid is a single writer. A warning reserves the feed, never its effects.
-- All deadlines use attempt time so a late server tick cannot extend a lock.
local Grid = {}
Grid.__index = Grid

local HOME = "L09"
local WARNING, COOL = 3, 5
local REPEAT, BALLOT, RETRY = 20, 4, 10
local PIN, PIN_COOL = 8, 30
local CELL_COOL = 10

type Operator = {slot: number, connected: boolean, life: string, hand: string?, root: any}
type Context = {
	now: number, phase: string, crew: {[number]: Operator}, rooms: {[string]: any},
	shift: {armed: boolean}, finaleDark: boolean?, night: any?, standing: () -> number,
	emit: (string, any, string) -> (), trace: (string, string) -> (),
}
type Transfer = {slot: number, room: string, at: number}
type Vote = {slot: number, room: string, expires: number, started: number, solo: boolean, launch: boolean}
type Pin = {room: string, expires: number, first: number, second: number}
type Call = {room: string, expires: number}
type State = {
	ctx: Context, primary: string, previous: string?, revision: number, caller: number, coolUntil: number,
	pending: Transfer?, vote: Vote?, voteRoot: any, failedUntil: {[number]: number}, history: {[number]: {number}},
	pinReady: number, pinned: Pin?, calls: {[number]: Call}, batteries: {[string]: number},
	respiteUntil: number, splitRoom: string?, splitUntil: number,
}
export type Service = typeof(setmetatable({} :: State, Grid))

local function standing(ctx: Context, slot: number): boolean
	local p = ctx.crew[slot]
	return p ~= nil and p.connected and p.life == "Up" and p.root ~= nil and p.root.Parent ~= nil
end

local function canVote(ctx: Context, p: Operator): boolean
	return ctx.phase == "Active" and ctx.crew[p.slot] == p and standing(ctx, p.slot)
end

local function charging(self: Service): boolean
	return self.primary == HOME and self.ctx.shift.armed
end

local function soloCall(self: Service): boolean
	local ctx = self.ctx
	if not ctx.night then return ctx.standing() == 1 end
	if not charging(self) then return true end
	local count = 0
	for _, p in ctx.crew do
		if p.connected then count += 1 end
	end
	return count < 2
end

-- Until the generator is
-- turning, the bay's own feed is all there is and it goes nowhere.
local function dead(self: Service): boolean
	local night = self.ctx.night
	return night ~= nil and not night.facts.third3
end

local function repeated(self: Service, slot: number): boolean
	if self.ctx.night then return false end
	local times = self.history[slot]
	return times ~= nil and times[2] ~= nil and self.ctx.now < times[2] + REPEAT
end

-- A second accepted call qualifies at that instant. Keep the response
-- available through its warning and lock, even when the first call ages
-- out during the transfer. A third call still uses the exact rolling limit.
local function answerUntil(self: Service, slot: number): number
	local t=self.history[slot]
	if not t or not t[2] or t[1]-t[2]>=REPEAT then return 0 end
	return math.max(t[1]+WARNING+COOL,t[2]+REPEAT)
end

local function validProposal(self: Service, vote: Vote): boolean
	local ctx = self.ctx
	-- A replacement body (even in the same coat slot) must make a fresh request.
	return ctx.now < vote.expires and standing(ctx, vote.slot) and ctx.crew[vote.slot].root == self.voteRoot
		and vote.solo == soloCall(self) and vote.launch == charging(self)
end

local function accept(self: Service, slot: number, room: string)
	local ctx = self.ctx
	local last = self.history[slot]
	self.history[slot] = if last then {ctx.now, last[1]} else {ctx.now}
	self.caller = slot
	self.previous = self.primary
	self.vote, self.voteRoot = nil, nil
	self.pinned = nil
	table.clear(self.calls)
	self.pending = {room = room, slot = slot, at = ctx.now + WARNING}
	self.revision += 1
	local route = self.primary .. ">" .. room
	ctx.trace("GridWarning", string.format("%s by %d until %.3f", route, slot, ctx.now + WARNING))
	ctx.emit("GridWarning", ctx.rooms[self.primary].Position, route)
end

function Grid.reset(self: Service)
	self.primary = HOME
	self.previous = nil
	self.revision += 1
	self.caller, self.coolUntil = 0, 0
	self.pending, self.vote, self.voteRoot = nil, nil, nil
	self.pinReady, self.pinned = 0, nil
	self.respiteUntil = 0
	self.splitRoom, self.splitUntil = nil, 0
	self.failedUntil, self.history = {}, {}
	self.calls, self.batteries = {}, {}
end

function Grid.new(ctx: Context): Service
	local self = setmetatable({ctx = ctx, revision = 0} :: State, Grid)
	self:reset()
	return self
end

-- In the last seconds of a charge the lift takes the whole feed. The bay keeps
-- its circuit and loses the light, whatever was holding it, and the passages
-- lose any respite they had left. Nothing bought or cranked buys those back.
local function drained(self: Service, room: string): boolean
	return (room == HOME or room == "") and self.ctx.finaleDark == true
end

function Grid.machine(self: Service, room: string): boolean
	if drained(self, room) then return false end
	return self.primary == room or (self.splitRoom == room and self.ctx.now < self.splitUntil)
end

function Grid.ward(self: Service, room: string): boolean
	local now = self.ctx.now
	if drained(self, room) then return false end
	return now < self.respiteUntil or self:machine(room) or now < (self.batteries[room] or 0)
end

-- Dispatch before ordinary requests and after validating the preceding job interval.
function Grid.tick(self: Service, _dt: number)
	local ctx = self.ctx
	local now = ctx.now
	if ctx.phase ~= "Active" then
		self.vote, self.voteRoot, self.pinned = nil, nil, nil
		return
	end
	local transfer = self.pending
	-- Session resolves rounded contacts before validating either side of a cut.
	if transfer and now >= transfer.at then
		local route = self.primary .. ">" .. transfer.room
		self.primary = transfer.room
		self.pending = nil
		self.coolUntil = transfer.at + COOL
		self.revision += 1
		if self.splitRoom == self.primary then
			self.splitRoom, self.splitUntil = nil, 0
		end
		ctx.trace("GridCommit", string.format("%s at %.3f", route, transfer.at))
		ctx.emit("GridCommit", ctx.rooms[self.primary].Position, route)
	end
	if self.splitRoom and now >= self.splitUntil then
		self.splitRoom, self.splitUntil = nil, 0
	end
	local vote = self.vote
	if vote then
		local expired = now >= vote.expires
		if not validProposal(self, vote) then
			self.failedUntil[vote.slot] = (if expired then vote.expires else now) + RETRY
			self.vote, self.voteRoot = nil, nil
			self.revision += 1
			ctx.trace("GridVoteEnded", vote.room)
		end
	end
	local pin = self.pinned
	if pin and (now >= pin.expires or charging(self)
		or not standing(ctx, pin.first) or not standing(ctx, pin.second)) then
		self.pinned = nil
		self.revision += 1
	end
	for slot, call in self.calls do
		if now >= call.expires or not standing(ctx, slot) then self.calls[slot] = nil end
	end
end

-- Integration validates panel reach, intent sequence/epoch, input rate and batch order.
function Grid.request(self: Service, p: Operator, room: string, revision: number): (boolean, string?)
	local ctx = self.ctx
	local now = ctx.now
	if not canVote(ctx, p) or p.hand then return false, "Free your hands" end
	if not ctx.rooms[room] then return false, "Unknown circuit" end
	if dead(self) then return false, "Nothing left in it" end
	local pending = self.pending
	if pending then
		return false, string.format("%s in %.1f s", pending.room, math.max(0, pending.at - now))
	end
	if room == self.primary then
		if not self:machine(room) then return false, "Power out" end
		return false, room .. " already powered"
	end
	if now < self.coolUntil then
		return false, string.format("%s  ·  wait %.1f s", self.primary, self.coolUntil - now)
	end
	if self.vote then return false, "Vote pending  ·  " .. self.vote.room end
	if revision ~= self.revision then return false, "Panel changed  ·  select again" end
	if self.pinned and self.pinned.room ~= room then return false, "Crew called " .. self.pinned.room end
	if now < (self.failedUntil[p.slot] or 0) then return false, "Another operator can call" end
	local launch = charging(self)
	local solo = soloCall(self)
	if launch or (not solo and repeated(self, p.slot)) then
		self.voteRoot = p.root
		self.vote = {
			slot = p.slot, room = room, expires = now + BALLOT, started = now,
			launch = launch, solo = solo,
		}
		self.revision += 1
		ctx.emit("GridVote", nil, room)
		return true, nil
	end
	accept(self, p.slot, room)
	return true, nil
end

function Grid.confirm(self: Service, p: Operator, heldSeconds: number?, revision: number?): (boolean, string?)
	local ctx = self.ctx
	local vote = self.vote
	if not vote or not canVote(ctx, p) or ctx.now >= vote.expires
		or (revision ~= nil and self.revision ~= revision) then return false, "Vote ended" end
	if not validProposal(self, vote) then return false, "Conditions changed" end
	if vote.solo then
		-- Both hold time and vote age are server measured. No client clock assertion.
		if p.slot ~= vote.slot or not (heldSeconds and heldSeconds >= 1 and ctx.now >= vote.started + 1) then
			return false, "Hold to reset lift"
		end
	elseif vote.slot == p.slot then
		return false, "Another operator must agree"
	end
	accept(self, vote.slot, vote.room)
	return true, nil
end

-- A radio pin restricts the next call, it can never move power itself.
function Grid.pin(self: Service, p: Operator, room: string): (boolean, string?)
	local ctx = self.ctx
	local now = ctx.now
	if ctx.night then return false, "Nobody reads the board" end
	if not canVote(ctx, p) or not ctx.rooms[room] or room == self.primary
		or (self.pending and self.pending.room == room) then return false, "Choose a dark room" end
	if now < self.pinReady or self.vote or charging(self) then return false, "Pin unavailable" end
	for slot in ctx.crew do
		if slot ~= p.slot and now < answerUntil(self, slot) then
			for other, call in self.calls do
				if other ~= p.slot and other ~= slot and call.room == room
					and now < call.expires and standing(ctx, other) then
					self.pinned = {room = room, first = other, second = p.slot, expires = now + PIN}
					self.pinReady = now + PIN_COOL
					self.revision += 1
					table.clear(self.calls)
					return true, nil
				end
			end
			self.calls[p.slot] = {room = room, expires = math.min(now + PIN,answerUntil(self, slot))}
			return true, "One more mark to pin " .. room
		end
	end
	return false, "No repeat caller"
end

function Grid.respite(self: Service, seconds: number?): (boolean, string?)
	if self.ctx.phase ~= "Active" or self.respiteUntil > 0 then return false, "Respite spent" end
	local duration = seconds or 30
	if not (duration > 0 and duration <= 30) then return false, "Invalid respite" end
	self.respiteUntil = self.ctx.now + duration
	self.ctx.emit("Respite", nil, tostring(duration))
	return true, nil
end

function Grid.battery(self: Service, room: string, seconds: number?): (boolean, string?)
	local ctx = self.ctx
	local duration = seconds or 10
	if ctx.phase ~= "Active" or not ctx.rooms[room] or not (duration > 0 and duration <= 10) then
		return false, "No socket"
	end
	if dead(self) then return false, "Nothing left in it" end
	-- Kept in the pocket. Spending it here would be a lie about the light.
	if drained(self, room) then return false, "The lift takes it all" end
	local expiry = self.batteries[room]
	if expiry and ctx.now < expiry + CELL_COOL then return false, "Battery cooling" end
	self.batteries[room] = ctx.now + duration
	ctx.emit("Battery", ctx.rooms[room].Position, room)
	return true, nil
end

function Grid.splitter(self: Service, room: string, seconds: number?): (boolean, string?)
	local ctx = self.ctx
	local duration = seconds or 12
	if ctx.phase ~= "Active" or room == HOME or room == self.primary or not ctx.rooms[room]
		or not (duration > 0 and duration <= 12) then return false, "Choose an ordinary room" end
	if ctx.now < self.splitUntil then return false, "Splitter in use" end
	self.splitRoom, self.splitUntil = room, ctx.now + duration
	ctx.emit("Splitter", ctx.rooms[room].Position, room)
	return true, nil
end

-- Match the radio's affordance to the server rule. Sending an ordinary
-- destination ping never supplies either of the two required pin marks.
type Options = {eligible: {[string]: boolean}, calls: {[string]: Call}, previous: string?}
local function pinOptions(self: Service): Options?
	local c=self.ctx
	if c.night or c.now < self.pinReady or self.vote or charging(self) or c.phase~="Active" then return nil end
	local options: {[string]: boolean}={}
	local requests: {[string]: Call}={}
	for i,p in c.crew do
		if not canVote(c,p) then continue end
		for caller in c.crew do
			if caller~=i and c.now < answerUntil(self,caller) then
				options[tostring(i)]=true
				local call=self.calls[i]
				if call and c.now<call.expires then requests[tostring(i)]=table.clone(call) end
				break
			end
		end
	end
	if not next(options) then return nil end
	return {eligible=options,calls=requests,previous=if not self.pending then self.previous else nil}
end

function Grid.snapshot(self: Service)
	local wards, machines, batteries = {}, {}, {}
	for room in self.ctx.rooms do
		if self:ward(room) then wards[room] = true end
		if self:machine(room) then machines[room] = true end
		local expiry = self.batteries[room]
		if expiry and self.ctx.now < expiry and not drained(self, room) then batteries[room] = expiry end
	end
	if self:ward("") then wards[""] = true end
	return {
		primary = self.primary, caller = self.caller, revision = self.revision,
		pending = if self.pending then table.clone(self.pending) else nil,
		vote = if self.vote then table.clone(self.vote) else nil,
		pin = if self.pinned then table.clone(self.pinned) else nil,
		pinOptions = pinOptions(self),
		dead = dead(self) or nil,
		coolUntil = self.coolUntil, respiteUntil = self.respiteUntil,
		wards = wards, machines = machines, batteries = batteries,
		splitRoom = self.splitRoom, splitUntil = self.splitUntil,
	}
end

return Grid
