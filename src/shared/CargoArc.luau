--!strict
-- Shared geometry only. The server sweeps against the current shutters on each step.
local Arc = {}

local UP = Vector3.yAxis
local GRAVITY = 64
local SPEED = 44
local RADIUS = 0.35
local MAX_FLIGHT = 1.8
local MAX_TRAVEL = 40
local EPSILON = 1e-6

export type Flight = {
	pos: Vector3,
	velocity: Vector3,
	left: number,
}
type Sweep = (origin: Vector3, radius: number, delta: Vector3) -> RaycastResult?

function Arc.filter(world: Model): RaycastParams
	local params = RaycastParams.new()
	params.IncludeInstances = {world}
	local skip: {Instance} = {}
	for _, name in {"Items", "Crawler"} do
		local instance = world:FindFirstChild(name)
		if instance then table.insert(skip, instance) end
	end
	params.ExcludeInstances = skip
	params.RespectCanCollide = true
	params.IgnoreWater = true
	return params
end

function Arc.sweeper(world: Model): Sweep
	local params = Arc.filter(world)
	return function(origin, radius, delta)
		return workspace:Spherecast(origin, radius, delta, params)
	end
end

function Arc.start(root: CFrame, direction: Vector3, sweep: Sweep): Flight
	local aim = direction.Unit
	local flat = Vector3.new(aim.X, 0, aim.Z)
	if flat.Magnitude < EPSILON then
		flat = Vector3.new(root.LookVector.X, 0, root.LookVector.Z)
	end
	local heading = if flat.Magnitude < EPSILON then -Vector3.zAxis else flat.Unit
	local pitch = math.clamp(math.asin(math.clamp(aim.Y, -1, 1)) + math.rad(12), math.rad(-40), math.rad(55))
	local horizontal = math.cos(pitch) * SPEED
	local shoulder = root.Position + UP * 0.35
	local space = sweep(shoulder, RADIUS, heading * 1.25)
	local reach = if space then math.max(0, space.Distance - 0.03) else 1.25
	return {
		pos = shoulder + heading * reach,
		velocity = heading * horizontal + UP * (math.sin(pitch) * SPEED),
		left = math.min(MAX_FLIGHT, MAX_TRAVEL / horizontal),
	}
end

-- Exact parabola endpoints. Limit each sweep to both 1/60 s and one stud.
function Arc.advance(f: Flight, dt: number, sweep: Sweep, points: {Vector3}?): (boolean, RaycastResult?)
	local remaining = math.min(dt, f.left)
	while remaining > EPSILON do
		local h = math.min(remaining, 1/60, 1 / (f.velocity.Magnitude + GRAVITY / 60))
		local delta = f.velocity * h - UP * (0.5 * GRAVITY * h * h)
		local hit = sweep(f.pos, RADIUS, delta)
		if hit then
			f.pos += delta.Unit * hit.Distance
			f.left = 0
			if points then table.insert(points, f.pos) end
			return true, hit
		end
		f.pos += delta
		f.velocity -= UP * (GRAVITY * h)
		f.left -= h
		remaining -= h
		if points then table.insert(points, f.pos) end
	end
	return f.left <= EPSILON, nil
end

function Arc.preview(world: Model, root: CFrame, aim: Vector3): ({Vector3}, Vector3?)
	local sweep = Arc.sweeper(world)
	local flight = Arc.start(root, aim, sweep)
	local points = {flight.pos}
	local _, hit = Arc.advance(flight, MAX_FLIGHT, sweep, points)
	if hit then return points, hit.Position end
	local drop = workspace:Raycast(flight.pos, -UP * 40, Arc.filter(world))
	if drop then table.insert(points, drop.Position) end
	return points, if drop then drop.Position else nil
end

-- A drop preview and the accepted placement share the same candidates and
-- support tests. The client can have stale occupants, never a placement right.
local DOWN = -UP
local DROP_OFFSETS = {
	Vector2.new(2.55, 0), Vector2.new(2.25, 1.25), Vector2.new(2.25, -1.25),
	Vector2.new(1.55, 0), Vector2.new(1, 1.72), Vector2.new(1, -1.72),
}

function Arc.horizontal(root: CFrame, aim: Vector3?): Vector3
	local dir = aim or root.LookVector
	local flat = Vector3.new(dir.X, 0, dir.Z)
	if flat.Magnitude < 0.01 then flat = Vector3.new(root.LookVector.X, 0, root.LookVector.Z) end
	return if flat.Magnitude > 0.01 then flat.Unit else -Vector3.zAxis
end

-- Where a load is held in front of somebody, drawn in from a wall. lift is how far
-- the middle of it is from the middle of them.
function Arc.carry(ray: RaycastParams, at: Vector3, forward: Vector3, lift: number, size: Vector3): CFrame
	local origin = at + UP*lift
	local reach = 1.5
	local hit = workspace:Spherecast(origin, math.min(0.8, size.Z*0.52), forward*reach, ray)
	if hit then reach = math.max(0, hit.Distance - 0.06) end
	local base = origin + forward*reach - UP*(size.Y/2)
	return CFrame.lookAt(base, base - forward)
end

function Arc.probe(world: Model, records: {[string]: any})
	local filter = Arc.filter(world)
	local bounds = OverlapParams.new()
	bounds.IncludeInstances = {world}
	bounds.ExcludeInstances = filter.ExcludeInstances
	bounds.MaxParts = 1
	bounds.RespectCanCollide = true
	local sills: {BasePart} = {}
	local lip = world.Markers:FindFirstChild("CarSill")
	if lip and lip:IsA("BasePart") then table.insert(sills, lip) end
	for _, gate in world.Gates:GetChildren() do
		local sill = gate:FindFirstChild("Sill")
		if sill and sill:IsA("BasePart") then table.insert(sills, sill) end
	end
	return {ray = filter, bounds = bounds, sills = sills, records = records}
end

function Arc.overlaps(zone: BasePart, base: Vector3, size: Vector3): boolean
	local q = zone.CFrame:PointToObjectSpace(base + UP * (size.Y/2))
	local half = zone.Size/2
	local pad = math.max(size.X, size.Z)/2
	return math.abs(q.X) <= half.X + pad and math.abs(q.Z) <= half.Z + pad
		and math.abs(q.Y) <= half.Y + size.Y/2
end

function Arc.fits(self: any, item: any, pose: CFrame): boolean
	local pos, size = pose.Position, item.def.size
	for _, sill in self.sills do
		if Arc.overlaps(sill, pos, size) then return false end
	end
	for _, other in self.records do
		if other == item or (other.state ~= "Loose" and other.state ~= "Settling") then continue end
		local delta = other.pose.Position - pos
		local b = other.def.size
		local gap = (math.max(size.X, size.Z) + math.max(b.X, b.Z)) / 2
		if math.abs(delta.Y) < math.max(size.Y,b.Y) and delta.X^2 + delta.Z^2 < gap^2 then return false end
	end
	local box = pose * CFrame.new(0, size.Y / 2 + 0.06, 0)
	if #workspace:GetPartBoundsInBox(box, size, self.bounds) > 0 then return false end
	-- Four points prevent balancing a case over a gap or across a ledge.
	for _, x in {-1, 1} do
		for _, z in {-1, 1} do
			local from = pose:PointToWorldSpace(Vector3.new(size.X*0.41*x, 0.17, size.Z*0.41*z))
			local hit = workspace:Raycast(from, DOWN*0.31, self.ray)
			if not hit or hit.Normal.Y < 0.98 then return false end
			-- A ray goes through a shut locker door. A load must stay outside it.
			local part = hit.Instance
			if part and part.Name == "Floor" and part.Parent and part:FindFirstAncestor("Hides") then return false end
		end
	end
	return true
end

function Arc.findDrop(self: any, root: CFrame, aim: Vector3?, item: any): CFrame?
	local forward = Arc.horizontal(root, aim)
	local right = forward:Cross(UP)
	for _, offset in DROP_OFFSETS do
		local start = root.Position + forward*offset.X + right*offset.Y
		local support = workspace:Raycast(start, DOWN*5.2, self.ray)
		if not support or support.Normal.Y < 0.98 or support.Distance < 2 then continue end
		local pos = support.Position
		local pose = CFrame.lookAt(pos, pos - forward)
		local grip = pose:PointToWorldSpace(item.def.grip)
		local eye = root.Position + UP*1.25
		if workspace:Raycast(eye, grip-eye, self.ray) then continue end
		if Arc.fits(self, item, pose) then return pose end
	end
	return nil
end

function Arc.dropPreview(world: Model, root: CFrame, aim: Vector3, heldId: string): Vector3?
	local items = world:FindFirstChild("Items")
	if not items then return nil end
	local records: {[string]: any} = {}
	for _, model in items:GetChildren() do
		if not model:IsA("Model") or not model.PrimaryPart then continue end
		local size = model:GetAttribute("Footprint")
		local grip = model:GetAttribute("GripOffset")
		if typeof(size) ~= "Vector3" or typeof(grip) ~= "Vector3" then continue end
		records[model.Name] = {def = {size = size, grip = grip},
			pose = model.PrimaryPart.CFrame, state = model:GetAttribute("State")}
	end
	local item = records[heldId]
	if not item then
		if heldId=="Square" or heldId=="Triangle" then
			item={def={size=Vector3.new(.94,1,.56),grip=Vector3.new(0,.55,-.18)}}
		else
			item={def={size=Vector3.new(1,1,.8),grip=Vector3.new(0,.45,0)}}
		end
	end
	local pose = Arc.findDrop(Arc.probe(world, records), root, aim, item)
	return if pose then pose.Position else nil
end

return table.freeze(Arc)
