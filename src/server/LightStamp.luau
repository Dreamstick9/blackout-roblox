--!strict
-- S01 · Three in the light. One observer per attempt. Inputs are committed
-- server events, never requests. Reading the card cannot affect the attempt.
local LightStamp = {}
LightStamp.__index = LightStamp

local CANS: {[string]: boolean} = {Stripes = true, Dots = true, Bars = true}
local RESPITE = 30

type Reason = "Early" | "Racker" | "Expired" | "Order"
export type Card = {
	status: "Waiting" | "Live" | "Missed" | "Complete",
	reason: Reason?, elapsed: number?,
}
export type Report = {elapsed: number, marks: {number}}
type State = {
	claimed: {[string]: boolean}, seats: {[string]: number},
	first: number?, start: number?, operator: number?, finish: number?,
	last: number, reason: Reason?,
}
export type Stamp = typeof(setmetatable({} :: State, LightStamp))

function LightStamp.new(): Stamp
	return setmetatable({claimed = {}, seats = {}, last = 0} :: State, LightStamp)
end

local function accept(self: Stamp, slot: number, now: number): boolean
	if self.finish or not (slot >= 1 and slot <= 4 and slot % 1 == 0 and now >= 0 and now < math.huge) then
		return false
	end
	if now < self.last then
		self.reason = self.reason or "Order"
		return false
	end
	self.last = now
	if self.start and now >= self.start + RESPITE then self.reason = self.reason or "Expired" end
	return true
end

function LightStamp.claim(self: Stamp, id: string, slot: number, now: number)
	if not CANS[id] or self.claimed[id] or not accept(self, slot, now) then return end
	self.claimed[id] = true
	self.first = self.first or now
end

function LightStamp.seat(self: Stamp, id: string, slot: number, now: number)
	if not CANS[id] or self.seats[id] or not accept(self, slot, now) then return end
	if not self.claimed[id] then self.reason = self.reason or "Order" end
	for _, racker in self.seats do
		if slot == racker then self.reason = self.reason or "Racker" end
	end
	self.seats[id] = slot
end

function LightStamp.proof(self: Stamp, id: string, slot: number, now: number)
	if id == "Crank" and not self.start and accept(self, slot, now) then
		self.start, self.operator = now, slot
		-- Same-instant holds resolve in slot order. A claim callback can run
		-- first and still be inside the ward at its exact starting instant.
		if self.first and self.first < now then self.reason = self.reason or "Early" end
	elseif id == "Rack" and accept(self, slot, now) then
		self.finish = now
		if not self.start then self.reason = self.reason or "Order" end
		for can in CANS do
			if not self.seats[can] then self.reason = self.reason or "Order" end
		end
	end
end

function LightStamp.card(self: Stamp, now: number?): Card
	local start, finish = self.start, self.finish
	local elapsed = if start and finish then finish - start else nil
	if self.reason then return {status = "Missed", reason = self.reason, elapsed = elapsed} end
	if finish then return {status = "Complete", elapsed = elapsed} end
	if not start then
		if self.first then return {status = "Missed", reason = "Early"} end
		return {status = "Waiting"}
	end
	if now and now >= start + RESPITE then return {status = "Missed", reason = "Expired"} end
	return {status = "Live"}
end

-- The caller may attach this impression to Chemicals only on successful departure.
function LightStamp.report(self: Stamp): Report?
	local start, finish, operator = self.start, self.finish, self.operator
	if not start or not finish or not operator or self.reason then return nil end
	local marks = {self.seats.Stripes, self.seats.Dots, self.seats.Bars}
	if not table.find(marks, operator) then table.insert(marks, operator) end
	table.sort(marks)
	return {elapsed = finish - start, marks = marks}
end

return LightStamp
