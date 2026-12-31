--!strict
-- One personnel locker, in enamelled steel that has been kicked for twenty years.
-- The base frame sits on the floor under its middle and looks out of the door.
-- The carcass is solid. The door is drawn, never felt: a ray, a reaching hand
-- and a listening ear all pass through it, and only legs are stopped.
local Shell = {}
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local RGB = Color3.fromRGB
local M = Enum.Material
local PI = math.pi

local FACE = -1.2          -- Centre plane of the closed door.
local HINGE = -1.3
local SLATS, PITCH = 7, .205
Shell.Size = V(3, 7.6, 2.5)
-- Eye height of a standing body on the raised floor falls mid louvre.
Shell.Floor = .45
Shell.Swing = 1.9

local enamel = {RGB(82, 87, 64), RGB(101, 106, 101), RGB(75, 82, 62), RGB(92, 98, 96), RGB(88, 90, 71)}
local bare = RGB(142, 145, 138)
local rust = RGB(83, 50, 33)
local coal = RGB(17, 19, 18)
local bone = RGB(204, 198, 172)
local tape = RGB(178, 167, 128)
local dried = RGB(41, 22, 18)
-- Whoever hid here last learned one thing, and had time to scratch it. These
-- are the only instructions a locker comes with.
local scratched = {"KEEP THE GATE SHUT", "CAMERA TWO IS EMPTY", "COUNT TO EIGHT", "WAIT TILL IT WALKS", "HOLLIS IS THAT YOU?"}
local names = {"Hollis", "Dee", "Marsh", "Reyes", "Pike"}
local hands: {[string]: Enum.Font} = {Marsh=Enum.Font.PermanentMarker, Dee=Enum.Font.SpecialElite, Hollis=Enum.Font.PatrickHand, Reyes=Enum.Font.IndieFlower, Pike=Enum.Font.Bangers}

local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, solid: boolean?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size, p.CFrame, p.Color = size, cf, color
	p.Anchored, p.CanTouch = true, false
	p.CanCollide, p.CanQuery = solid == true, solid == true
	p.CastShadow = solid == true
	p.Material = material or M.Metal
	p.Parent = parent
	return p
end

local function shade(c: Color3, k: number): Color3
	return Color3.new(math.clamp(c.R * k, 0, 1), math.clamp(c.G * k, 0, 1), math.clamp(c.B * k, 0, 1))
end

-- The seed chooses among a handful of histories. No two neighbours in the
-- site list share a paint, a dent and a missing piece.
local function pick(seed: number, salt: number, n: number): number
	local h = (seed * 7919 + salt * 10473) % 65521
	return (h * h + seed * 31 + salt) % 65521 % n
end

local function ink(p: BasePart, face: Enum.NormalId, text: string, size: number, color: Color3, font: Enum.Font, density: number?, lit: number?)
	local ui = Instance.new("SurfaceGui")
	ui.Name, ui.Face = "Print", face
	ui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	ui.PixelsPerStud, ui.LightInfluence, ui.MaxDistance = density or 80, lit or 1, 34
	ui.Parent = p
	local label = Instance.new("TextLabel")
	label.Name = "Ink"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font, label.TextSize, label.Text, label.TextColor3 = font, size, text, color
	label.Parent = ui
end

local function carcass(model: Model, base: CFrame, paint: Color3, seed: number)
	local dark = shade(paint, .82)
	part(model, "Back", V(3, 7, .1), base * C(0, 3.95, 1.2), dark, M.Metal, true)
	for _, side in {-1, 1} do
		part(model, "Side", V(.1, 7, 2.3), base * C(side * 1.45, 3.95, 0), paint, M.Metal, true)
		part(model, "Jamb", V(.2, 6.74, .1), base * C(side * 1.4, 3.82, FACE), paint, M.Metal, true)
		part(model, "Swage", V(.03, 5.9, .62), base * C(side * 1.507, 4.05, .1), shade(paint, .93))
		-- Mop water has had the bottom hand's width of every panel.
		part(model, "Rust", V(.014, .34 + pick(seed, 2 + side, 3) * .13, 2.28), base * C(side * 1.504, .68, 0), rust, M.CorrodedMetal)
	end
	part(model, "Top", V(3.04, .12, 2.5), base * C(0, 7.51, 0), shade(paint, .74), M.Metal, true)
	part(model, "Header", V(2.6, .24, .1), base * C(0, 7.33, FACE), paint, M.Metal, true)
	part(model, "Floor", V(2.9, .12, 2.4), base * C(0, Shell.Floor - .06, 0), shade(paint, .5), M.Metal, true)
	-- One foot has been lost and packed with a folded shim.
	local short = pick(seed, 5, 7)
	for i = 0, 3 do
		local x, z = if i % 2 == 0 then -1.28 else 1.28, if i < 2 then -.98 else .98
		local gone = i == short
		part(model, if gone then "Shim" else "Foot", V(if gone then .52 else .24, .33, if gone then .4 else .24),
			base * C(x, .165, z), if gone then tape else coal, if gone then M.Cardboard else M.Metal)
	end
	part(model, "Shelf", V(2.78, .05, 1.1), base * C(0, 6.86, .6), dark)
	part(model, "Rail", V(2.78, .07, .07), base * C(0, 6.5, .72), bare)
end

local function louvres(door: Model, base: CFrame, paint: Color3, seed: number)
	-- Outer edge low. From outside it is a striped shadow. From the inside it
	-- is a floor, a pair of hands, and whatever stands on them.
	local lost = pick(seed, 3, 11)
	local hung = pick(seed, 4, 9)
	for i = 0, SLATS - 1 do
		if i == lost then continue end
		local y = 4.3 + i * PITCH
		local cf = base * C(0, y, FACE) * A(math.rad(55), 0, 0)
		if i == hung then cf = base * C(.02, y - .05, FACE) * A(math.rad(49), 0, math.rad(-3.4)) end
		local slat = part(door, "Slat", V(2.2, .17, .035), cf, shade(paint, if i % 2 == 0 then .92 else .86))
		slat.CastShadow = true
	end
end

local function door(model: Model, base: CFrame, paint: Color3, seed: number, number: number): Model
	local d = Instance.new("Model")
	d.Name = "Door"
	local function rail(name: string, w: number, h: number, x: number, y: number)
		local p = part(d, name, V(w, h, .1), base * C(x, y, FACE), paint)
		p.CastShadow = true
	end
	for _, side in {-1, 1} do rail("Stile", .2, 6.74, side * 1.18, 3.82) end
	rail("Kick", 2.16, .22, 0, .56)
	rail("Rail", 2.16, .16, 0, 4.11)
	rail("Rail", 2.16, .16, 0, 5.74)
	rail("Head", 2.16, .22, 0, 7.08)
	louvres(d, base, paint, seed)

	-- Low vents over a dark void. Nobody is meant to see through these.
	part(d, "Void", V(2.18, .92, .03), base * C(0, 1.12, FACE + .03), coal)
	for i = 0, 2 do
		part(d, "Vent", V(1.94, .24, .03), base * C(0, .86 + i * .27, FACE - .01) * A(math.rad(24), 0, 0), shade(paint, .9))
	end
	-- The main panel. A shoulder has gone into most of them: two plates that
	-- meet along a crease, with their outer edges still under the rails.
	local dent = pick(seed, 6, 4)
	if dent == 0 then
		part(d, "Panel", V(2.18, 2.5, .05), base * C(0, 2.81, FACE + .01), paint).CastShadow = true
	else
		local at = ({-.34, .3, .12})[dent]
		local depth = ({.13, .1, .16})[dent]
		for _, side in {-1, 1} do
			local edge = side * 1.09
			local run = math.abs(at - edge)
			local tilt = side * math.atan2(depth, run)
			-- Its top edge just ends behind the rail, and stays clear of the
			-- writing on the other side of it.
			local plate = part(d, "Panel", V(math.sqrt(run * run + depth * depth) + .01, 2.5, .05),
				base * C((at + edge) / 2, 2.81, FACE + .01 + depth / 2) * A(0, tilt, 0),
				shade(paint, if side == 1 then 1.03 else .95))
			plate.CastShadow = true
		end
		part(d, "Scuff", V(.07, 1.7, .012), base * C(at, 2.9, FACE + depth - .012) * A(0, 0, math.rad(dent * 2 - 3)), bare)
	end
	part(d, "Panel", V(2.18, 1.2, .05), base * C(0, 6.4, FACE + .01), paint).CastShadow = true
	for i = 0, 1 do
		part(d, "Hood", V(1.42, .11, .035), base * C(0, 6.72 + i * .17, FACE - .045) * A(math.rad(38), 0, 0), shade(paint, .84))
	end

	-- Number plate, or the clean paint where one used to be.
	local plated = pick(seed, 8, 5) ~= 0
	local plate = part(d, if plated then "Number" else "Ghost", V(.74, .4, if plated then .035 else .006),
		base * C(-.02, 6.26, FACE - (if plated then .035 else .02)), if plated then bone else shade(paint, 1.24), M.SmoothPlastic)
	if plated then
		ink(plate, Enum.NormalId.Front, ("%02d"):format(number), 27, coal, Enum.Font.RobotoCondensed)
	end
	if pick(seed, 9, 3) == 0 then
		local strip = part(d, "Tape", V(1.02, .25, .008), base * C(.24, 3.78, FACE - .024) * A(0, 0, math.rad(pick(seed, 1, 5) - 2)),
			tape, M.Fabric)
		local name = names[pick(seed, 10, #names) + 1]
		ink(strip, Enum.NormalId.Front, name, 17, RGB(28, 31, 48), hands[name])
	end

	-- Latch on the free edge. A few have lost the lever and show the hole.
	part(d, "Keep", V(.2, .8, .04), base * C(1.13, 3.3, FACE - .065), bare)
	local lever = pick(seed, 11, 4) ~= 1
	part(d, if lever then "Lever" else "Hole", if lever then V(.085, .46, .11) else V(.09, .13, .012),
		base * C(1.13, 3.34, FACE - (if lever then .13 else .088)) * A(0, 0, if lever then math.rad(-7) else 0),
		if lever then shade(bare, .8) else coal)
	for _, y in {1.2, 6.4} do
		local pin = part(d, "Pin", V(.46, .1, .1), base * C(HINGE, y, FACE - .055) * A(0, 0, PI / 2), shade(bare, .7))
		pin.Shape = Enum.PartType.Cylinder
	end
	-- Cut through to bright steel on the rail under the slats, which is as far
	-- down as anybody looks. A little of it shows without a lamp, because
	-- nobody has one lit in here.
	local writer = pick(seed, 25, 8) + 1
	local message = scratched[writer]
	if message then
		local note = part(d, "Scratches", V(2.1, .16, .01), base * C(0, 4.11, FACE + .057), paint)
		note.Transparency = 1
		-- The longest line has to stay on the steel in a wide marker face.
		ink(note, Enum.NormalId.Back, message, math.min(28, math.floor(386 / (#message * .64))),
			shade(bare, .78), hands[names[writer]], 200, .55)
	end
	-- Hinges weep. On some doors four fingers once held this edge from inside.
	for _, y in {.93, 6.12} do
		part(d, "Weep", V(.045, .2 + pick(seed, 14 + math.round(y), 4) * .07, .006), base * C(-1.2, y - .06, FACE - .052), rust, M.CorrodedMetal)
	end
	if pick(seed, 14, 4) == 3 then
		for i = 0, 3 do
			part(d, "Grip", V(.2 - i * .018, .052, .006), base * C(1.17 + i * .008, 4.94 - i * .083, FACE - .052) * A(0, 0, math.rad(4 - i * 3)), dried, M.SmoothPlastic)
		end
		part(d, "Drag", V(.06, .78, .006), base * C(1.115, 4.27, FACE - .0515) * A(0, 0, math.rad(-2)), dried, M.SmoothPlastic)
	end

	-- Turn about the hinge's own Y. A positive angle brings the door out.
	local hinge = base * C(HINGE, 3.8, FACE)
	d:SetAttribute("Hinge", hinge)
	d:SetAttribute("Swing", Shell.Swing)
	-- A few never pulled shut. A client that closes one behind somebody turns
	-- it back by this much.
	local ajar = if pick(seed, 15, 6) == 5 then .13 else 0
	d:SetAttribute("Ajar", ajar)
	if ajar > 0 then
		local swung = hinge * A(0, ajar, 0) * hinge:Inverse()
		for _, p in d:GetDescendants() do
			if p:IsA("BasePart") then p.CFrame = swung * p.CFrame end
		end
	end
	d.WorldPivot = hinge
	d.Parent = model
	return d
end

-- Legs stop at the door and nothing else does. The caller moves this into a
-- collision group that only a crew body can touch.
local function threshold(model: Model, base: CFrame): Part
	local p = part(model, "Threshold", V(2.6, 6.7, .1), base * C(0, 3.8, FACE), coal)
	p.Transparency = 1
	return p
end

function Shell.build(id: string, number: number, base: CFrame, seed: number): (Model, Part)
	local model = Instance.new("Model")
	model.Name = id
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local paint = enamel[seed % #enamel + 1]
	carcass(model, base, paint, seed)
	door(model, base, paint, seed, number)
	model.WorldPivot = base
	return model, threshold(model, base)
end

return table.freeze(Shell)
