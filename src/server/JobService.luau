-- S01 work proofs. Cargo owns custody; the interaction dispatcher owns hold lifetimes.
-- Run completed holds before applying a supply loss at the same timestamp.
local Jobs = {}
Jobs.__index = Jobs

local CANS = {"Stripes", "Dots", "Bars"}
local FUSES = {"Triangle", "Square"}
local MOTORS = {
	Rack = {room = "L02", proof = "chemicals", name = "Chemicals", verb = "Cycle rack"},
	Crank = {room = "L03", proof = "generator", name = "Generator", verb = "Wind crank"},
	Fan = {room = "L06", proof = "ventilation", name = "Ventilation", verb = "Test fan"},
}
local DIALS = {Return = "returnMark", Clutch = "clutchMark"}
local MARKS = {"I", "II", "III"}
local CYCLE = 6
local RESPITE = 30
local EPSILON = 1e-5
local BEAT = 1
-- The long night, wherever one of its acts is not there to be played. The old
-- machines stand in for it, in the order a crew would come to them.
local THIRDS = {"third1", "third2", "third3"}
local GLASS = {"digits", "code", "glass"}
local STAND_IN = {Rack = "rack", Fan = "fan", Return = "vane", Clutch = "caged", Shelf = "band"}

local function count(seated, keys): number
	local n = 0
	for _, id in keys do
		if seated[id] then n += 1 end
	end
	return n
end

local function missing(seated, keys): string
	for _, id in keys do
		if not seated[id] then return id end
	end
	return ""
end

local function updateDial(self, id)
	local h = self.ctx.handles[id]
	if not h or h:GetAttribute("Kind") == "Haul" then return end
	local n = self[DIALS[id]]
	local aligned = n == self.target
	local title = if id == "Return" then "Red wheel" else "Fan clutch"
	local hint = if aligned then "set "..MARKS[n] else "to "..MARKS[n%3 + 1].." / match "..MARKS[self.target]
	h:SetAttribute("Mark", n)
	h:SetAttribute("Target", self.target)
	h:SetAttribute("Proof", aligned)
	h:SetAttribute("Label", title.." · "..hint)
end

function Jobs.new(ctx)
	return setmetatable({ctx = ctx}, Jobs)
end

function Jobs:reset()
	self.generator = false
	self.chemicals = false
	self.ventilation = false
	self.stowed = false
	self.seated = {}
	self.returnMark, self.clutchMark = 0, 0
	self.target = self.ctx.random:NextInteger(1, #MARKS)
	self.running = {}
	self.broken = {}
	self.saved, self.nextBeat = {}, {}
	for id, handle in self.ctx.handles do
		local kind = handle:GetAttribute("Kind")
		if kind == "Socket" or kind == "Shelf" then
			handle:SetAttribute("Occupied", false)
			handle:SetAttribute("Proof", false)
		elseif MOTORS[id] then
			handle:SetAttribute("Teeth", 0)
			handle:SetAttribute("Proof", false)
			handle:SetAttribute("Label", MOTORS[id].verb)
		end
	end
	for id in DIALS do updateDial(self, id) end
	-- The night puts its own loads out once everything else is back in place.
	if self.ctx.night then self.needed = 0 else self:stock() end
end

-- The first step still missing from a list, if the old work has to supply it.
local function owed(night, names): string?
	for _, name in names do
		if not night.facts[name] then return if night:handled(name) then nil else name end
	end
	return nil
end

-- What the night has done, in the terms every older view and rule reads. Work
-- that an act of its own has taken over is no longer offered at the machine.
function Jobs:rearrange()
	local ctx = self.ctx
	local night = ctx.night
	if not night or ctx.phase ~= "Active" then return end
	local facts = night.facts
	self.generator, self.chemicals, self.ventilation = facts.third3 == true, facts.rack == true, facts.fan == true
	self.stowed = facts.band == true and self.seated.Case == true
	local function idle(id, kind, done)
		local handle = ctx.handles[id]
		-- An act may keep the old handle for itself. It answers for it then.
		if handle and handle:GetAttribute("Kind") == kind then handle:SetAttribute("Proof", done == true) end
	end
	idle("Crank", "Work", self.generator or night:handled("third1"))
	idle("Rack", "Work", self.chemicals or night:handled("rack"))
	idle("Fan", "Work", self.ventilation or night:handled("fan"))
	idle("Return", "Work", facts.vane or night:handled("vane"))
	idle("Clutch", "Work", facts.caged or night:handled("caged"))
	idle("Shelf", "Shelf", facts.band or night:handled("band"))
	for _, key in CANS do idle("Seat"..key, "Socket", self.seated[key]) end
	for _, key in FUSES do idle("Seat"..key, "Socket", self.seated[key]) end
end

-- Loads the night has already used, or never asks for, are where they went.
function Jobs:replace()
	local ctx = self.ctx
	local night = ctx.night
	if ctx.phase ~= "Active" or not ctx.cargo.preseat then return end
	local function seat(key)
		local handle = ctx.handles["Seat"..key]
		if self.seated[key] or not handle then return end
		if not ctx.cargo.records[key] then ctx.cargo:reveal(key, handle.CFrame) end
		if not ctx.cargo:preseat(key) then return end
		self.seated[key] = true
		handle:SetAttribute("Occupied", true)
		handle:SetAttribute("Proof", true)
	end
	self.needed = 0
	for _, name in GLASS do
		if not night.facts[name] and not night:handled(name) then self.needed += 1 end
	end
	local first = (ctx.seed or 0) % #CANS
	for i = self.needed, #CANS - 1 do seat(CANS[(first + i) % #CANS + 1]) end
	if night.facts.seat2 then
		for _, key in FUSES do seat(key) end
	elseif night.facts.seat1 then seat(if night.kept.Seated == "Square" then "Square" else "Triangle") end
	-- A mark that was set stays set.
	if night.facts.vane then self.returnMark = self.target end
	if night.facts.caged then self.clutchMark = self.target end
	for id in DIALS do updateDial(self, id) end
	-- Nobody is going to sell anything tonight. The case is only still down
	-- here if it has to stand in for something.
	local case = ctx.cargo.records and ctx.cargo.records.Case
	if case and (night.facts.band or night:handled("band")) then
		if case.grip then case.grip:Destroy() end
		if case.model then case.model:Destroy() end
		ctx.handles.Case, ctx.cargo.records.Case = nil, nil
	end
end

-- The rack asks each person for one can. Whatever a small crew could not
-- carry was already seated by the shift before them, in the same sockets and
-- the same custody records as any other delivery. The seed picks which, by
-- arithmetic, so the draws behind the vane and the creature do not move.
function Jobs:stock()
	local ctx = self.ctx
	self.needed = #CANS
	if ctx.phase ~= "Active" or not ctx.crew or not ctx.cargo.preseat then return end
	local here = 0
	for _, p in ctx.crew do
		if p.connected then here += 1 end
	end
	if here == 0 then return end
	self.needed = math.clamp(here, 1, #CANS)
	local first = (ctx.seed or 0) % #CANS
	for i = self.needed, #CANS - 1 do
		local key = CANS[(first + i) % #CANS + 1]
		local handle = ctx.handles["Seat"..key]
		if not handle or not ctx.cargo:preseat(key) then
			self.needed += 1
			continue
		end
		self.seated[key] = true
		handle:SetAttribute("Occupied", true)
		handle:SetAttribute("Proof", true)
	end
end

-- Seconds of a pull that survived a power cut.
function Jobs:kept(id: string): number
	return if MOTORS[id] then self.saved[id] or 0 else 0
end

function Jobs:aligned(): boolean
	return self.returnMark == self.target and self.clutchMark == self.target
end

function Jobs:ready(): boolean
	if self.ctx.night then return self.ctx.night.act == 6 end
	return self.chemicals and (self.ctx.rig or (self.generator and self.ventilation))
end

-- Why this piece of old work is not wanted now, or nil.
function Jobs:early(id: string, kind: string, handle): string?
	local night = self.ctx.night
	local key = handle:GetAttribute("Key")
	if kind == "Socket" and table.find(FUSES, key) then return nil end
	if kind == "Socket" then
		return if night.act == 3 and owed(night, GLASS) then nil else "Not yet"
	end
	if id == "Crank" then
		if night.act < 2 then return "It wants both fuses" end
		return if night.act == 2 and owed(night, THIRDS) then nil else "It is turning"
	end
	local name = STAND_IN[id]
	if not name then return nil end
	if night.facts[name] then return "Done" end
	if night:handled(name) or night:next() == nil then return "Not that one" end
	local act = if id == "Rack" then 3 elseif id == "Shelf" then 5 else 4
	return if night.act == act then nil else "Not yet"
end

-- A motor turns on the room's feed, except the one which makes it.
function Jobs:fed(id: string, room: string): boolean
	return id == "Crank" and self.ctx.night ~= nil or self.ctx.grid:machine(room)
end

function Jobs:canStart(p, handle)
	local ctx = self.ctx
	if not handle or ctx.handles[handle.Name] ~= handle or not handle.Parent then
		return false, "Handle unavailable"
	end
	if not p.connected or p.life ~= "Up" or not p.root or not (ctx.handRange or ctx.reach)(p, handle) then
		return false, "Move closer"
	end
	local id = handle.Name
	local kind = handle:GetAttribute("Kind")
	local night = ctx.night
	if night then
		local refused = self:early(id, kind, handle)
		if refused then return false, refused end
	end
	if kind == "Socket" or kind == "Shelf" then
		local key = handle:GetAttribute("Key")
		if self.seated[key] then return false, "Already secured" end
		if not key or not ctx.cargo:holds(p, key) then
			if p.hand then return false, "Find the "..p.hand.." mark" end
			if key == "Case" then
				return false, if ctx.cargo.theft then "Find case on work card" else "Bring case from Security"
			end
			if key == "Triangle" or key == "Square" then return false, "Bring "..key.." fuse" end
			return false, "Bring "..tostring(key).." from Storage"
		end
		if p.hand and p.hand ~= key then return false, "Set down "..p.hand end
		return true
	end
	if kind ~= "Work" then return false, "Unknown control" end
	if night and night.search and night.search:owns(id) then return night.search:canStart(p, handle) end
	if night and night.climb and night.climb:owns(id) then return night.climb:canStart(p, handle) end
	if p.hand then return false, "Set down "..p.hand end
	if DIALS[id] then
		if self[DIALS[id]] == self.target then return false, "Mark set" end
		return true
	end
	local motor = MOTORS[id]
	if not motor then return false, "Unknown machine" end
	if self[motor.proof] then return false, motor.name.." complete" end
	if p.hold and self.broken[p.slot] == p.hold then return false, "Release and restart" end

	if night and id == "Crank" then
		-- There is no feed to call. This is what makes one.
		if p.room ~= motor.room then return false, "Stand inside "..motor.room end
		return true
	end
	if id == "Rack" and count(self.seated, CANS) < 3 then
		return false, ("%d/3 · find %s"):format(count(self.seated, CANS), missing(self.seated, CANS))
	end
	if id == "Crank" and count(self.seated, FUSES) < 2 then
		return false, "Fit "..missing(self.seated, FUSES).." fuse"
	end
	if id == "Fan" and not self:aligned() then
		local where = if self.clutchMark ~= self.target then "L06 clutch" else "L04 red wheel"
		return false, "Set "..where.." to "..MARKS[self.target]
	end
	if p.room ~= motor.room then return false, "Stand inside "..motor.room end
	if not ctx.grid:machine(motor.room) then return false, "Call power · "..motor.room end
	return true
end

-- Without a search to run, a fuse is found by picking it up. Once each: one that
-- fell with its owner and went back to its drawer has still been found.
function Jobs:watch()
	local ctx = self.ctx
	local night, records = ctx.night, ctx.cargo.records
	if night.act > 1 or night:handled("fuse1") or not records then return end
	for _, key in FUSES do
		local held = night.kept.Held or ""
		local item = records[key]
		if item and item.owner and not string.find(held, key, 1, true) then
			night.kept.Held = held..key
			night:fact(if held == "" then "fuse1" else "fuse2", item.owner.slot)
		end
	end
end

-- An interrupted motor loses teeth, never a socket or a previous stamp.
function Jobs:tick(_dt: number)
	local ctx = self.ctx
	if ctx.night then self:watch() end
	local active = {}
	for slot, p in ctx.crew do
		local hold = p.hold
		if self.broken[slot] ~= hold then self.broken[slot] = nil end
		-- Hands that move the handle themselves answer to Haul, noise and all.
		local id = hold and hold.kind ~= "Haul" and hold.id or nil
		local motor = MOTORS[id]
		if not motor or self[motor.proof] then continue end
		if not self:fed(id, motor.room) or p.life ~= "Up" or not p.connected or p.room ~= motor.room then
			self.broken[slot] = hold
		end
		if self.broken[slot] ~= hold then active[id] = hold end
	end
	for id, motor in MOTORS do
		local handle = ctx.handles[id]
		local hold = active[id]
		local previous = self.running[id]
		if not handle or (not hold and not previous) then continue end
		if self[motor.proof] then
			self.running[id] = nil
			continue
		end
		if previous and hold ~= previous then
			-- A cut leaves half of what had been wound. Letting go of the
			-- handle spends this pull, never what an earlier cut left.
			-- Hands has already dropped the hold by now, so ask the feed.
			if not self:fed(id, motor.room) then
				local wound = ctx.now - previous.start + (previous.kept or 0)
				self.saved[id] = math.max(self.saved[id] or 0, math.min(wound, CYCLE) / 2)
			end
			ctx.emit("CycleLost", handle.Position, id)
			ctx.noise(handle.Position, 24, "CycleLost", previous.slot)
		end
		-- Heard through every door for as long as it turns.
		if hold then
			local due = if hold == previous then self.nextBeat[id] or ctx.now else ctx.now
			if ctx.now + EPSILON >= due then
				self.nextBeat[id] = if ctx.now - due < BEAT then due + BEAT else ctx.now + BEAT
				ctx.noise(handle.Position, ctx.rules.Noise.Machine, "Machine", hold.slot, id)
			end
		end
		local wound = if hold then ctx.now - hold.start + (hold.kept or 0) else self.saved[id] or 0
		local teeth = math.clamp(math.floor(wound + EPSILON), 0, CYCLE - 1)
		local old = handle:GetAttribute("Teeth") or 0
		if old ~= teeth then
			handle:SetAttribute("Teeth", teeth)
			if teeth > old then ctx.emit("Tooth", handle.Position, id) end
		end
		self.running[id] = hold
	end
end

function Jobs:complete(p, handle)
	local ok, reason = self:canStart(p, handle)
	if not ok then return false, reason end
	local ctx, id = self.ctx, handle.Name
	local hold, motor = p.hold, MOTORS[id]
	local duration = if motor then CYCLE - (hold and hold.kept or 0) else (handle:GetAttribute("Hold") or 0)
	if not hold or hold.id ~= id or ctx.now + EPSILON < hold.finish
		or ctx.now - hold.start + EPSILON < duration then
		return false, "Keep holding"
	end
	local night = ctx.night
	if night and night.search and night.search:owns(id) then return night.search:open(p, handle) end
	if night and night.climb and night.climb:owns(id) then return night.climb:open(p, handle) end
	if night and id == "Crank" then
		-- A third at a time, and a third is never lost.
		self.running[id], self.saved[id] = nil, nil
		handle:SetAttribute("Teeth", 0)
		ctx.emit("Proof", handle.Position, motor.name)
		night:fact(assert(owed(night, THIRDS)), p.slot)
		p.selected = 0
		return true
	elseif motor then
		self[motor.proof] = true
		self.running[id], self.saved[id] = nil, nil
		handle:SetAttribute("Proof", true)
		handle:SetAttribute("Teeth", CYCLE)
		handle:SetAttribute("Label", motor.name.." complete")
		if id == "Crank" then ctx.grid:respite(RESPITE) end
		if ctx.lightStamp then ctx.lightStamp:proof(id, p.slot, ctx.now) end
		ctx.emit("Proof", handle.Position, motor.name)
		ctx.trace("Proof", motor.name.." / slot "..p.slot)
		if night then night:fact(STAND_IN[id], p.slot) end
	elseif DIALS[id] then
		local field = DIALS[id]
		self[field] = self[field] % #MARKS + 1
		updateDial(self, id)
		ctx.emit("Index", handle.Position, id.." · "..MARKS[self[field]])
		-- One audible contact at the fixture. The operator can leave or
		-- bait a search here without giving away their next position.
		if not ctx.rig then ctx.noise(handle.Position,24,"Index",p.slot,id) end
		if night and self[field] == self.target then night:fact(STAND_IN[id], p.slot) end
	else
		-- canStart already checked range for this hold. A second initial ray
		-- here would undo the door grace period at the instant of seating.
		return self:fit(p, handle, hold.part == handle)
	end
	p.selected = 0
	return true
end

-- A load goes home. A press ends here, and so does a fuse that was threaded in.
function Jobs:fit(p, handle, held: boolean?)
	local ctx, id = self.ctx, handle.Name
	local key = handle:GetAttribute("Key")
	local seated, why = ctx.cargo:seat(p, key, id, held)
	if not seated then return false, why end
	self.seated[key] = true
	if ctx.lightStamp then ctx.lightStamp:seat(key, p.slot, ctx.now) end
	if key == "Case" then self.stowed = true end
	handle:SetAttribute("Occupied", true)
	handle:SetAttribute("Proof", true)
	ctx.emit("Seat", handle.Position, key)
	if key ~= "Case" and not ctx.rig then ctx.noise(handle.Position, 32, "Seat", p.slot, id) end
	if ctx.night then self:seat(p, key) end
	p.selected = 0
	return true
end

-- Something of the night went home. However it was fitted, it counts here.
function Jobs:seat(p, key: string)
	local night = self.ctx.night
	self.seated[key] = true
	if table.find(FUSES, key) then
		if not night.facts.seat1 then
			night.kept.Seated = key
			night:fact("seat1", p.slot)
		else night:fact("seat2", p.slot) end
	elseif key == "Case" then night:fact("band", p.slot)
	else
		local name = owed(night, GLASS)
		if name then night:fact(name, p.slot) end
	end
	self:rearrange()
end

function Jobs:snapshot()
	return {
		generator = self.generator, chemicals = self.chemicals, ventilation = self.ventilation,
		stowed = self.stowed, theft = self.ctx.cargo.theft, seated = table.clone(self.seated),
		cans = count(self.seated, CANS), cansNeeded = self.needed, fuses = count(self.seated, FUSES),
		returnMark = self.returnMark, clutchMark = self.clutchMark,
		target = self.target, aligned = self:aligned(),
	}
end

return Jobs
