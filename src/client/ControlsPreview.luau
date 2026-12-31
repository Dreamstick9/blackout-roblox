-- The raised hand does the aiming. All that hangs in front of it is a little
-- dust along the first part of the flight, and scuffs where a load would stand.
-- Both use the same geometry as the simulation. The live server can still
-- reject a spot occupied after preview.
local Arc = require(game:GetService("ReplicatedStorage").Blackout.CargoArc)
local Preview = {}
Preview.__index = Preview

local function mark(folder, name, shape, size)
	local part = Instance.new("Part")
	part.Name, part.Shape, part.Size = name, shape, size
	part.Anchored, part.CastShadow = true, false
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part.Color = Color3.fromRGB(168, 160, 144)
	part.Material = Enum.Material.SmoothPlastic
	part.Transparency = 1
	part.Parent = folder
	return part
end

function Preview.new(ctx)
	local folder = Instance.new("Folder")
	folder.Name = "LocalPlacement"
	folder.Parent = workspace
	local dots, outline = {}, {}
	for i = 1, 6 do
		dots[i] = mark(folder, "Arc", Enum.PartType.Ball, Vector3.one * (0.026 + 0.007 * (i % 3)))
	end
	for i = 1, 4 do
		outline[i] = mark(folder, "Footprint", Enum.PartType.Block, Vector3.new(1, 0.025, 0.04))
	end
	return setmetatable({ctx = ctx, dots = dots, outline = outline, folder = folder, nextSample = 0}, Preview)
end

function Preview:clear()
	if not self.showing then return end
	self.showing = false
	self.ctx.preview = nil
	self.nextSample = 0
	for _, dot in self.dots do dot.Transparency = 1 end
	for _, side in self.outline do side.Transparency = 1 end
end

function Preview:destroy()
	self:clear()
	self.folder:Destroy()
end

function Preview:step(charge, root, camera)
	if not charge or not root or not camera then
		self:clear()
		return
	end
	local now = os.clock()
	if now < self.nextSample then return end
	self.showing = true
	self.nextSample = now + 1/8
	local ctx, aim = self.ctx, camera.CFrame.LookVector
	if charge.key == "Action" then
		local points = Arc.preview(ctx.world, root.CFrame, aim)
		local count = math.min(#points, #self.dots)
		for i, dot in self.dots do
			-- Never far enough to mark where it lands.
			if i <= count then dot.Position = points[math.ceil(i * #points * 0.7 / count)] end
			dot.Transparency = if i > count then 1 else 0.6 + 0.05 * i
		end
		ctx.preview = if charge.latch then "Press again to throw" else "Release to throw"
		return
	end
	local point = Arc.dropPreview(ctx.world, root.CFrame, aim, charge.id)
	if not point then
		for _, side in self.outline do side.Transparency = 1 end
		ctx.preview = "Find clear floor"
		return
	end
	local item = ctx.world.Items:FindFirstChild(charge.id)
	local size = (item and item:GetAttribute("Footprint")) or Vector3.one
	local flat = aim * Vector3.new(1, 0, 1)
	local forward = if flat.Magnitude > 0.01 then flat.Unit else root.CFrame.LookVector
	local pose = CFrame.lookAt(point, point + forward)
	for i, side in self.outline do
		local width = if i % 2 == 1 then size.X else size.Z
		local depth = if i % 2 == 1 then size.Z else size.X
		side.Size = Vector3.new(width, 0.025, 0.04)
		side.CFrame = pose * CFrame.Angles(0, (i - 1) * math.pi / 2, 0) * CFrame.new(0, 0.03, depth / 2)
		side.Transparency = 0.62
	end
	ctx.preview = if charge.belt and now < charge.started + 0.5 then "Hold to drop" else "Release to set down"
end

return Preview
