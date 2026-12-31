--!strict
-- S01 receipt evidence. Only call at the committed transitions. This observer
-- has no timer, remotes, reward balance or influence on creature perception.
local Commendations = {}
Commendations.__index = Commendations

type Context = {now: number, epoch: number, traceId: number, trace: (string, string) -> ()}
type Drop = {generation: number, slot: number, at: number, taken: boolean}
type Rescue = "Grip" | "Revive"
type Category = "Rescue" | "Catch" | "Diversion"
export type Award = {
	id: string, slot: number, at: number, kind: Rescue | "Catch" | "Diversion",
	target: number?, item: string?, generation: number?, elapsed: number?, source: string?,
}
type State = {
	ctx: Context, drops: {[string]: Drop}, used: {[Category]: boolean}, rows: {Award},
}
export type Observer = typeof(setmetatable({} :: State, Commendations))

function Commendations.new(ctx: Context): Observer
	return setmetatable({ctx = ctx, drops = {}, used = {}, rows = {}} :: State, Commendations)
end

local function crew(slot: number): boolean
	return slot >= 1 and slot <= 4 and slot % 1 == 0
end

-- Session serializes callbacks in attempt time. Keep the first qualifying
-- event in each category, including its original order across same-step ties.
local function record(self: Observer, category: Category, kind: Rescue | "Catch" | "Diversion", slot: number): Award?
	if self.used[category] or not crew(slot) then return nil end
	self.used[category] = true
	local c = self.ctx
	c.trace("Commendation", kind .. " / slot " .. slot)
	local row: Award = {id = ("S01/%d/%d"):format(c.epoch, c.traceId), slot = slot, at = c.now, kind = kind}
	table.insert(self.rows, row)
	return row
end

function Commendations.rescue(self: Observer, kind: Rescue, slot: number, target: number)
	if slot == target or not crew(target) or (kind ~= "Grip" and kind ~= "Revive") then return end
	local row = record(self, "Rescue", kind, slot)
	if row then row.target = target end
end

-- Only a physical drop from a hostile grip arms the two-second window.
function Commendations.drop(self: Observer, item: string, generation: number, slot: number)
	if self.used.Catch or not crew(slot) or (item ~= "Stripes" and item ~= "Dots" and item ~= "Bars") then return end
	local prior = self.drops[item]
	if prior and prior.generation >= generation then return end
	self.drops[item] = {slot = slot, at = self.ctx.now, generation = generation, taken = false}
end

function Commendations.claim(self: Observer, item: string, generation: number, slot: number)
	local drop = self.drops[item]
	if not drop or drop.taken or generation < drop.generation or not crew(slot) then return end
	drop.taken = true
	local now = self.ctx.now
	if generation ~= drop.generation or slot == drop.slot or now < drop.at or now > drop.at + 2 then return end
	local row = record(self, "Catch", "Catch", slot)
	if row then
		row.item, row.generation, row.elapsed = item, generation, now - drop.at
		table.clear(self.drops)
	end
end

-- HunterSenses assigns an emitter ID to heard evidence. The caller has
-- already observed the resident walk to that point and begin searching.
function Commendations.diversion(self: Observer, emitter: string)
	if self.used.Diversion then return end
	local source, digit = string.match(emitter, "^(%a+)/([1-4])$")
	if source ~= "Impact" and source ~= "Decoy" then return end
	local slot = tonumber(digit)
	if not slot then return end
	local row = record(self, "Diversion", "Diversion", slot)
	if row then row.source = source end
end

function Commendations.report(self: Observer): {Award}
	local result = {}
	for i, row in self.rows do result[i] = table.clone(row) end
	return result
end

return Commendations
