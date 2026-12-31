-- A thrown prop outlives its thrower. Jobs never enter this simulation.
local Arc = require(game:GetService("ReplicatedStorage").Blackout.CargoArc)
local Models = require(script.Parent.CargoModels)
local Throws = {}
Throws.__index = Throws
local PICKUP_DELAY = 1.5
local MERGE_IMPACTS = 2

function Throws.new(ctx, sites)
	return setmetatable({ctx = ctx, sites = sites, shots = {}, serial = 0}, Throws)
end

function Throws:clear()
	for _, shot in self.shots do
		if shot.decoy then shot.item.model:Destroy() end
	end
	table.clear(self.shots)
end

function Throws:launch(p, direction: Vector3, prop)
	local ctx = self.ctx
	local sweep = Arc.sweeper(ctx.world)
	local flight = Arc.start(p.root.CFrame, direction, sweep)
	local item = prop
	if not item then
		self.serial += 1
		local id, pose = "Decoy"..self.serial, CFrame.new(flight.pos)
		item = {id = id, pose = pose, def = Models.decoy, model = Models.build(id, Models.decoy, pose)}
		item.model.Parent = ctx.world.Items
	end
	item.state = "Flight"
	item.model:SetAttribute("State", "Flight")
	item.model:SetAttribute("Carrier", 0)
	table.insert(self.shots, {
		item = item, flight = flight, sweep = sweep, slot = p.slot, decoy = prop == nil,
		last = ctx.now, start = ctx.now, pulses = 0,
	})
	ctx.emit("Throw", flight.pos, item.id)
end

function Throws:land(shot, hit: RaycastResult?)
	local ctx, item = self.ctx, shot.item
	local center = shot.flight.pos
	local pose = self.sites:landing(item, center, if hit then hit.Normal else Vector3.yAxis)
	local impact = if hit then hit.Position elseif pose then pose.Position else center
	if shot.decoy then
		local support = not pose and workspace:Raycast(center, -Vector3.yAxis*40, self.sites.ray)
		item.pose = pose or CFrame.new(if support then support.Position else center)
		shot.landed = ctx.now
	else
		if hit or pose then
			ctx.emit("Impact", impact, item.id)
			if not item.lastImpact or ctx.now - item.lastImpact >= MERGE_IMPACTS then
				ctx.noise(impact, if item.def.quiet then 10 else ctx.rules.Noise.Tin, "Impact", shot.slot, item.id)
				item.lastImpact = ctx.now
			end
		end
		item.state = "Settling"
		item.pose = pose or item.home
		item.available = ctx.now + PICKUP_DELAY
		if not pose then ctx.emit("Returned", item.home.Position, item.id) end
	end
	if item.model and item.model.PrimaryPart then
		item.model.PrimaryPart.CFrame = item.pose
		item.model:SetAttribute("State", "Settling")
	end
end

function Throws:tick()
	local ctx = self.ctx
	for index = #self.shots, 1, -1 do
		local shot = self.shots[index]
		local item = shot.item
		if not shot.landed then
			local done, hit = Arc.advance(shot.flight, ctx.now - shot.last, shot.sweep)
			shot.last = ctx.now
			if not done then
				local spin = CFrame.Angles((ctx.now - shot.start)*11, 0, 0)
				item.pose = CFrame.new(shot.flight.pos) * spin * CFrame.new(0, -item.def.size.Y/2, 0)
				if item.model and item.model.PrimaryPart then item.model.PrimaryPart.CFrame = item.pose end
				continue
			end
			self:land(shot, hit)
			if not shot.decoy then
				table.remove(self.shots, index)
				continue
			end
		end
		if shot.pulses < 3 and ctx.now >= shot.landed + shot.pulses then
			shot.pulses += 1
			ctx.noise(item.pose.Position, ctx.rules.Noise.Decoy, "Decoy", shot.slot, item.id)
			ctx.emit("Decoy", item.pose.Position, tostring(shot.pulses))
		end
		if shot.pulses == 3 and ctx.now >= shot.landed + 2.4 then
			item.model:Destroy()
			table.remove(self.shots, index)
		end
	end
end

return Throws
