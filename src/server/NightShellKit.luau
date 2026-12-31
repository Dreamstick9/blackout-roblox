--!strict
-- Shared pressings for the night's set pieces. A piece is a Model of anchored
-- parts around one base frame: origin on the floor or the mounting face, local
-- -Z toward whoever works it. Hulls are solid. Everything drawn or moved is not.
local Kit = {}
Kit.__index = Kit
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local RGB = Color3.fromRGB
local M = Enum.Material
local PI = math.pi

local paint = {
	sage = RGB(98, 109, 92), olive = RGB(84, 89, 64), slate = RGB(83, 94, 97), putty = RGB(141, 137, 112),
	cream = RGB(178, 173, 148), ochre = RGB(142, 112, 58), oxide = RGB(112, 57, 41), pale = RGB(128, 141, 128),
	bare = RGB(148, 150, 143), zinc = RGB(116, 122, 121), iron = RGB(47, 50, 50), coal = RGB(21, 23, 23),
	black = RGB(28, 25, 24), brass = RGB(158, 123, 64), rust = RGB(84, 50, 32), bone = RGB(205, 198, 172),
	tape = RGB(176, 165, 127), kraft = RGB(171, 138, 92), ink = RGB(29, 30, 38), walnut = RGB(86, 54, 33),
	ember = RGB(176, 98, 36), navy = RGB(42, 52, 70), orange = RGB(158, 82, 34), wool = RGB(98, 96, 88),
}
Kit.paint = paint

export type Piece = typeof(setmetatable({} :: {model: Model, base: CFrame, seed: number}, Kit))

function Kit.open(name: string, base: CFrame, seed: number): Piece
	local model = Instance.new("Model")
	model.Name = name
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model.WorldPivot = base
	model:SetAttribute("Piece", name)
	return setmetatable({model = model, base = base, seed = seed}, Kit)
end

function Kit.shade(c: Color3, k: number): Color3
	return Color3.new(math.clamp(c.R * k, 0, 1), math.clamp(c.G * k, 0, 1), math.clamp(c.B * k, 0, 1))
end

-- Neighbours in a site list must not share a history. This is a hash, not a
-- draw, so a piece looks the same whoever asks for it and in any order.
function Kit.pick(self: Piece, salt: number, n: number): number
	local h = (self.seed * 7919 + salt * 10473) % 65521
	return (h * h + self.seed * 31 + salt) % 65521 % n
end

function Kit.box(self: Piece, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, parent: Instance?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size, p.CFrame, p.Color = size, self.base * cf, color
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Material = material or M.Metal
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent or self.model
	return p
end

-- Unseen steel. The one thing a leg, a body, a ray or an ear can meet.
function Kit.hull(self: Piece, name: string, size: Vector3, cf: CFrame): Part
	local p = self:box(name, size, cf, paint.coal)
	p.Transparency, p.CanCollide, p.CanQuery = 1, true, true
	return p
end

-- Axis along the frame's X, its Z, or between two points.
function Kit.roll(self: Piece, name: string, r: number, length: number, cf: CFrame, color: Color3, material: Enum.Material?, parent: Instance?): Part
	local p = self:box(name, V(length, r * 2, r * 2), cf, color, material, parent)
	p.Shape = Enum.PartType.Cylinder
	return p
end
function Kit.disc(self: Piece, name: string, r: number, depth: number, cf: CFrame, color: Color3, material: Enum.Material?, parent: Instance?): Part
	return self:roll(name, r, depth, cf * A(0, PI / 2, 0), color, material, parent)
end
function Kit.post(self: Piece, name: string, r: number, height: number, cf: CFrame, color: Color3, material: Enum.Material?, parent: Instance?): Part
	return self:roll(name, r, height, cf * A(0, 0, PI / 2), color, material, parent)
end
function Kit.rod(self: Piece, name: string, a: Vector3, b: Vector3, r: number, color: Color3, material: Enum.Material?, parent: Instance?): Part
	local way = (b - a).Unit
	local up = if math.abs(way.Y) > .98 then Vector3.zAxis else Vector3.yAxis
	return self:roll(name, r, (b - a).Magnitude, CFrame.lookAt((a + b) / 2, b, up) * A(0, PI / 2, 0), color, material, parent)
end
-- A strip of plate between two points, thin along the frame's normal.
function Kit.strap(self: Piece, name: string, a: Vector3, b: Vector3, w: number, t: number, normal: Vector3, color: Color3, material: Enum.Material?, parent: Instance?): Part
	local x = (b - a).Unit
	local z = (normal - x * normal:Dot(x)).Unit
	return self:box(name, V((b - a).Magnitude, w, t), CFrame.fromMatrix((a + b) / 2, x, z:Cross(x), z), color, material, parent)
end
-- Soft and cast things. The part keeps its box, the mesh rounds it.
function Kit.blob(self: Piece, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, parent: Instance?): Part
	local p = self:box(name, size, cf, color, material, parent)
	local round = Instance.new("SpecialMesh")
	round.MeshType = Enum.MeshType.Sphere
	round.Parent = p
	return p
end

-- One moving child. `Home` is the pivot at rest and `Axis` is in that frame:
--   Slide  child:PivotTo(Home * CFrame.new(Axis * Travel * at))
--   Spin   child:PivotTo(Home * CFrame.fromAxisAngle(Axis, Travel * at))
-- The first part given to `mover` carries the pivot on every machine.
function Kit.child(self: Piece, name: string, parent: Instance?): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent or self.model
	return m
end
function Kit.mover(self: Piece, child: Model, core: BasePart, motion: "Slide" | "Spin", axis: Vector3, travel: number)
	child.PrimaryPart = core
	child:SetAttribute("Motion", motion)
	child:SetAttribute("Home", core.CFrame)
	child:SetAttribute("Axis", core.CFrame:VectorToObjectSpace(self.base:VectorToWorldSpace(axis)))
	child:SetAttribute("Travel", travel)
	child:SetAttribute("At", 0)
end
-- Where a server handle goes: clear of every hull, in world space. The palm
-- is an Attachment on the metal itself, -Z into the grip and X along it.
function Kit.grip(self: Piece, owner: Instance, at: CFrame, held: BasePart?, palm: CFrame?)
	owner:SetAttribute("Handle", self.base * at)
	if held then self:point("Hand", palm or at, held) end
end
function Kit.point(self: Piece, name: string, cf: CFrame, on: BasePart): Attachment
	local a = Instance.new("Attachment")
	a.Name = name
	a.CFrame = on.CFrame:ToObjectSpace(self.base * cf)
	a.Parent = on
	return a
end

-- Printed matter. One SurfaceGui per face and as many marks on it as it takes.
function Kit.sheet(p: BasePart, density: number?, face: Enum.NormalId?, lit: number?, far: number?): SurfaceGui
	local ui = Instance.new("SurfaceGui")
	ui.Name, ui.Face = "Print", face or Enum.NormalId.Front
	ui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	ui.PixelsPerStud, ui.LightInfluence, ui.MaxDistance = density or 80, lit or 1, far or 40
	ui.Parent = p
	return ui
end
function Kit.words(ui: Instance, text: string, size: number, color: Color3, font: Enum.Font?, at: Vector2?, turn: number?): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = "Ink"
	t.BackgroundTransparency = 1
	t.AnchorPoint = Vector2.new(.5, .5)
	t.Position = UDim2.fromScale(if at then at.X else .5, if at then at.Y else .5)
	t.Size = UDim2.fromScale(1, 1)
	t.Font, t.TextSize, t.Text, t.TextColor3 = font or Enum.Font.RobotoCondensed, size, text, color
	t.Rotation = turn or 0
	t.Parent = ui
	return t
end
-- A stroke in canvas pixels, centred, turned in degrees.
function Kit.stroke(ui: Instance, x: number, y: number, w: number, h: number, turn: number, color: Color3, clear: number?): Frame
	local f = Instance.new("Frame")
	f.Name = "Stroke"
	f.BorderSizePixel = 0
	f.AnchorPoint = Vector2.new(.5, .5)
	f.Position, f.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	f.Rotation, f.BackgroundColor3, f.BackgroundTransparency = turn, color, clear or 0
	f.Parent = ui
	return f
end
-- Letters are given in studs. The canvas is only as fine as the plate needs.
function Kit.plate(self: Piece, name: string, size: Vector3, cf: CFrame, text: string, height: number, color: Color3, inkColor: Color3, font: Enum.Font?, parent: Instance?): Part
	local p = self:box(name, size, cf, color, M.SmoothPlastic, parent)
	local density = math.clamp(math.round(260 / size.X), 60, 320)
	Kit.words(Kit.sheet(p, density), text, height * density, inkColor, font)
	return p
end
-- Wear has no outline: a few dozen faint strokes around the place a hand goes.
-- `at` and `size` are studs from the middle of the sheet, turn is degrees.
function Kit.wear(self: Piece, ui: SurfaceGui, salt: number, count: number, at: Vector2, size: Vector2, long: number, thick: number, turn: number, stray: number, color: Color3, clear: number)
	local face = ui.Parent :: BasePart
	local k = ui.PixelsPerStud
	local mid = Vector2.new(face.Size.X * k / 2, face.Size.Y * k / 2)
	for i = 1, count do
		local function roll(j: number): number return self:pick(salt * 131 + i * 17 + j, 997) / 996 end
		-- Two draws averaged leave the middle worst and the edges nearly clean.
		local x, y = roll(1) + roll(2) - 1, roll(3) + roll(4) - 1
		Kit.stroke(ui, mid.X + (at.X + x * size.X / 2) * k, mid.Y + (at.Y + y * size.Y / 2) * k,
			math.max(1, long * k * (.35 + .65 * roll(5))), math.max(1, thick * k * (.4 + .6 * roll(6))),
			turn + (roll(7) - .5) * 2 * stray, color, math.clamp(clear + (roll(8) - .5) * .3, 0, .95))
	end
end

-- Links alternate broad and edge-on, which is all a chain is at four studs.
-- `pitch` is one link, so any whole number of pairs of them looks unmoved.
function Kit.links(self: Piece, a: Vector3, b: Vector3, pitch: number, width: number, color: Color3, parent: Instance?, from: number?): number
	local run = b - a
	local n = math.max(1, math.round(run.Magnitude / pitch))
	local way = run.Unit
	local side = if math.abs(way.Y) > .9 then Vector3.xAxis else way:Cross(Vector3.yAxis).Unit
	for i = 1, n do
		local at = a + run * ((i - .5) / n)
		local wide = (i + (from or 0)) % 2 == 0
		local z = if wide then way:Cross(side).Unit else side
		self:box("Link", V(width, pitch * 1.28, width * .32), CFrame.fromMatrix(at, way:Cross(z).Unit, way, z), Kit.shade(color, if wide then 1 else .72), nil, parent)
	end
	return n
end

return table.freeze(Kit)
