--!strict
-- The top. Early, wet and cold, and nobody about: an apron in front of a goods lift, a
-- truck nobody has moved, a fence, and a lamp that has not noticed it is morning. It is
-- the only place in the game with a sky, and it is built to be looked at from the gate
-- and walked out into. There is nothing to do here.
--
-- The night's own air is dark and thick. A client that wants this to be a morning has
-- to change that for itself. Everything here is pale enough to be found without it, and
-- the sky is printed, so it is the same grey whatever the hour is said to be.
local Kit = require(script.Parent.NightShellKit)
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local RGB = Color3.fromRGB
local M = Enum.Material
local PI, rad = math.pi, math.rad
local P, shade = Kit.paint, Kit.shade
local sides = {-1, 1}
local up, back = Vector3.yAxis, A(0, PI, 0)

local tarmac, kerb, render = RGB(66, 69, 71), RGB(112, 115, 113), RGB(118, 121, 118)
local steel, black, line = RGB(124, 131, 134), RGB(30, 33, 35), RGB(158, 156, 142)
local low, high = RGB(178, 186, 188), RGB(96, 110, 126)
local day, sodium = RGB(196, 210, 224), RGB(255, 176, 92)

return function(s: any, set: any): Model
	local front = s:child("Yard")
	local function solid(name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): Part
		return s:solid(name, size, cf, color, material or M.Concrete, front)
	end
	local function box(name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): Part
		return s:box(name, size, cf, color, material, front)
	end
	local function rod(name: string, a: Vector3, b: Vector3, r: number, color: Color3, material: Enum.Material?): Part
		return s:rod(name, a, b, r, color, material, front)
	end
	local FAR, WIDE = -58, 27

	-- Ground ----------------------------------------------------------------------------------
	solid("Apron", V(58, 1, 60.4), C(0, -.5, -30.46), tarmac)
	box("Slab", V(24, .03, 26), C(0, .005, -13.5), shade(kerb, .8), M.Concrete)
	for i = -1, 1 do box("Joint", V(.09, .04, 26), C(i * 6, .006, -13.5), black, M.SmoothPlastic) end
	for i = 0, 2 do box("Joint", V(24, .04, .09), C(0, .006, -5 - i * 8.6), black, M.SmoothPlastic) end
	-- It rained until an hour ago.
	for i, row in {{-4, -9, 7, 3.4}, {6.5, -17, 5.4, 6}, {-9, -27, 9, 4.2}, {3, -36, 11, 5}, {-15, -44, 6, 7}, {13, -47, 8, 4}} do
		local pool = box("Puddle", V(row[3], .02, row[4]), C(row[1], .03 + i * .001, row[2]) * A(0, rad(i * 31), 0), RGB(84, 94, 104), M.Glass)
		pool.Transparency, pool.Reflectance = .35, .22
	end
	for i = -1, 2 do box("Bay line", V(.3, .025, 15), C(8 + i * 6.4, .012, -29), line, M.SmoothPlastic) end
	for _, x in sides do box("Guide line", V(.3, .03, 26), C(x * 7.4, .012, -14), shade(P.ochre, .9), M.SmoothPlastic) end
	solid("Kerb", V(58, .36, .5), C(0, .12, FAR + .9), kerb)
	for _, x in {-12, 12} do box("Drain", V(2, .03, 1.1), C(x, .02, -23.4), black) end

	-- What they have come up through ------------------------------------------------------------
	for _, x in sides do
		solid("Front", V(20.6, 26, 1.2), C(x * 20.7, 12.6, -.95), render)
		box("Stain", V(3, 13, .04), C(x * 14.4, 15, -1.57), shade(render, .8), M.Concrete)
		solid("Bollard", V(.9, 3.6, .9), C(x * 11.4, 1.8, -2.6), P.ochre, M.Metal)
		box("Bollard band", V(.94, .4, .94), C(x * 11.4, 2.9, -2.6), black)
		box("Gutter", V(.5, 25, .5), C(x * 22, 12.5, -1.8), steel)
	end
	solid("Front", V(20.8, 13.4, 1.2), C(0, 18.9, -.95), render)
	-- The hoist tower, which is as much of the shaft as shows.
	box("Tower", V(27.6, 21, .5), C(0, 35.8, -.7), shade(render, .9), M.Concrete)
	for _, x in sides do box("Tower", V(.5, 21, 22.4), C(x * 13.6, 35.8, 10.4), shade(render, .84), M.Concrete) end
	box("Tower roof", V(28.8, .7, 23.6), C(0, 46.5, 10.2), kerb, M.Concrete)
	for i = -1, 1 do box("Tower louvre", V(5, 2.6, .1), C(i * 7.4, 41, -.98), black) end
	box("Coping", V(63, .7, 2.2), C(0, 25.9, -1.1), kerb, M.Concrete)
	s:plate("Name", V(15, 2.2, .1), C(0, 16.4, -1.6), "M E R I D I A N", 1.7, shade(render, .72), P.bone, Enum.Font.RobotoCondensed, front)
	s:plate("Number", V(6.4, 1.5, .1), C(-17, 9.4, -1.6), "GOODS  /  09", .9, black, P.bone, Enum.Font.RobotoCondensed, front)
	box("Canopy", V(24, .4, 6.4), C(0, 13.4, -4.6) * A(rad(3), 0, 0), black).CastShadow = true
	for _, x in {-11, 0, 11} do rod("Stay", V(x, 13.6, -7.4), V(x, 17, -1.6), .08, steel) end
	-- A window with a blind down, and nobody behind it.
	box("Window", V(6, 3.4, .1), C(17.4, 9.4, -1.6), RGB(38, 46, 52), M.Glass)
	for i = 0, 5 do box("Blind", V(5.6, .1, .06), C(17.4, 8.2 + i * .5, -1.64), shade(P.cream, .7), M.SmoothPlastic) end

	-- The fence --------------------------------------------------------------------------------------
	-- One unseen wall a side, a lattice drawn on it, and posts. The gate is chained.
	local function mesh(a: Vector3, b: Vector3)
		local long = (b - a).Magnitude
		local way = (b - a).Unit
		local at = CFrame.fromMatrix((a + b) / 2 + up * 4.5, way, up, way:Cross(up))
		s:hull("Fence hull", V(long, 13, .6), at * C(0, 2, 0), front):SetAttribute("SightGlass", true)
		local bays = math.round(long / 9)
		for i = 1, bays do
			local w = long / bays
			local web = box("Mesh", V(w, 8.4, .05), at * C((i - .5) * w - long / 2, -.2, 0), steel)
			web.Transparency = 1
			-- On the side it is seen from.
			local ui = Kit.sheet(web, 16, Enum.NormalId.Back, .9, 140)
			local k, h = ui.PixelsPerStud, 8.4
			local n = math.floor((w + h) / .82)
			for j = 1, n - 1 do
				local c = j * (w + h) / n
				local x0, x1 = math.max(0, c - h), math.min(w, c)
				local span = (x1 - x0) * math.sqrt(2)
				if span < .3 then continue end
				local x, y = (x0 + x1) / 2, c - (x0 + x1) / 2
				Kit.stroke(ui, x * k, y * k, span * k, 1.4, -45, steel)
				Kit.stroke(ui, (w - x) * k, y * k, span * k, 1.4, 45, steel)
			end
		end
		-- The side runs already put a post at each far corner.
		local inset = if a.Z == b.Z then 1 else 0
		for i = inset, bays - inset do s:post("Post", .14, 9.6, at * C(i * long / bays - long / 2, .3, 0), steel, nil, front) end
		rod("Top rail", a + up * 8.5, b + up * 8.5, .08, steel)
		for i = 0, 1 do rod("Wire", a + up * (8.9 + i * .4), b + up * (8.9 + i * .4), .03, shade(steel, .7)) end
	end
	mesh(V(-WIDE, 0, FAR), V(WIDE, 0, FAR))
	mesh(V(-WIDE, 0, -1.5), V(-WIDE, 0, FAR))
	mesh(V(WIDE, 0, FAR), V(WIDE, 0, -1.5))
	for _, x in sides do box("Gate post", V(.5, 9.8, .5), C(x * 6.2, 4.9, FAR), black).CastShadow = true end
	for _, y in {.7, 4.4, 8.3} do box("Gate rail", V(12, .18, .16), C(0, y, FAR), black) end
	box("Gate stile", V(.3, 8, .2), C(0, 4.4, FAR), black)
	rod("Chain", V(-.5, 4.2, FAR + .2), V(.5, 4, FAR + .24), .07, P.bare)
	s:plate("Sign", V(3.6, 1.6, .06), C(-10.6, 5.6, FAR + .2) * back, "NIGHT ACCESS\nBY LIFT ONLY", .46, P.bone, P.oxide, Enum.Font.Oswald, front)

	-- The truck, backed up and cold ------------------------------------------------------------------------
	local t = C(17.6, 0, -33) * A(0, rad(4), 0)
	s:hull("Truck hull", V(7.6, 10, 19.4), t * C(0, 5, 0), front)
	box("Body", V(7.4, 7.2, 13), t * C(0, 6, 3), RGB(148, 152, 148)).CastShadow = true
	box("Skirt", V(7.2, .5, 13), t * C(0, 2.2, 3), black)
	for i = -2, 2 do for _, x in sides do box("Rib", V(.08, 6.8, .16), t * C(x * 3.72, 6, 3 + i * 2.7), shade(steel, .86)) end end
	box("Chassis", V(3, .7, 18.4), t * C(0, 1.7, 0), black)
	box("Cab", V(7, 3.2, 4.4), t * C(0, 3.4, -6.9), P.navy).CastShadow = true
	box("Cab roof", V(6.7, 2.4, 3.6), t * C(0, 6.1, -6.5), P.navy).CastShadow = true
	box("Screen", V(6, 1.9, .1), t * C(0, 6, -8.36) * A(rad(-6), 0, 0), RGB(30, 38, 44), M.Glass)
	for _, x in sides do
		box("Side glass", V(.1, 1.6, 2), t * C(x * 3.38, 6, -6.4), RGB(30, 38, 44), M.Glass)
		box("Lamp", V(.9, .6, .1), t * C(x * 2.6, 3, -9.14), P.bone, M.Glass)
		box("Mirror", V(.5, 1, .14), t * C(x * 3.58, 6.2, -8), black)
		for _, z in {-6.4, 3.6, 6.8} do s:roll("Wheel", 1.35, .8, t * C(x * 3.33, 1.35, z), black, M.Rubber, front) end
	end
	box("Bumper", V(7.2, .8, .3), t * C(0, 1.6, -9.3), steel)
	for i, x in sides do
		-- One of the doors at the back is open, and it is empty.
		box("Back door", V(3.6, 6.6, .12), t * (if i == 1 then C(-3.7, 6, 9.6) * A(0, rad(-100), 0) * C(-1.8, 0, 0) else C(1.84, 6, 9.56)), RGB(140, 144, 140))
	end
	box("Hold", V(3.5, 6.4, .06), t * C(-1.84, 6, 9.52), RGB(16, 18, 20), M.SmoothPlastic)

	-- And the rest of what gets left in a yard ----------------------------------------------------------------
	solid("Skip", V(6, 3.6, 4), C(-23.7, 1.8, -13), P.oxide, M.Metal)
	box("Skip lip", V(6, .3, 4.4), C(-23.5, 3.6, -13), shade(P.oxide, .7))
	solid("Pallets", V(4, 2.4, 4), C(-24.7, 1.2, -20.4), P.kraft, M.WoodPlanks)
	for i = 0, 2 do box("Gap", V(4.04, .22, 3.4), C(-24.7, .5 + i * .8, -20.4), shade(P.kraft, .3), M.SmoothPlastic) end
	local post = V(-13, 0, -33)
	solid("Post foot", V(1.4, .8, 1.4), C(post + up * .4), kerb)
	s:hull("Post hull", V(.8, 8, .8), C(post + up * 4), front)
	s:post("Lamp post", .24, 21, C(post + up * 10.5), steel, nil, front).CastShadow = true
	rod("Lamp arm", post + up * 20.8, post + V(4.2, 21.7, 0), .13, steel)
	box("Lamp head", V(2.4, .4, .9), C(post + V(5, 21.8, 0)), steel)
	local bulb = box("Lamp glass", V(1.9, .16, .66), C(post + V(5, 21.54, 0)), sodium, M.SmoothPlastic)
	set.lens(set, "Post", bulb, sodium)
	set.lamp(s, set, "Post", bulb, C(post + V(5, 21, 0)) * A(-PI / 2, 0, 0), sodium, 1.4, 34, 110)
	set.lamp(s, set, "Post", bulb, C(post + V(5, 20.4, 0)), sodium, .6, 9)

	-- Everything past the wire ----------------------------------------------------------------------------------
	box("Verge", V(330, 1, 130), C(0, -.9, -124), RGB(66, 74, 62), M.Grass)
	for _, x in sides do box("Verge", V(134, 1, 124), C(x * 95, -.9, 3), RGB(66, 74, 62), M.Grass) end
	box("Road", V(330, .1, 11), C(0, -.36, -72), shade(tarmac, .92), M.Asphalt)
	box("Road line", V(330, .1, .2), C(0, -.34, -72), line, M.SmoothPlastic)
	-- Two rows of trees with the morning between them. The far one has less of itself left.
	-- Broad ones run together into a bank, and here and there a fir stands up out of it.
	for i = 0, 27 do
		local r, q = s:pick(i + 500, 97) / 96, s:pick(i + 540, 89) / 88
		local x = -164 + i * 12.2 + r * 5
		s:blob("Tree", V(20 + r * 9, 17 + q * 15, 9), C(x, 4 + q * 3, -164 - r * 8), RGB(122, 134, 138), M.SmoothPlastic, front)
		s:blob("Tree", V(16 + q * 8, 12 + r * 9, 9), C(x * .86, 2.4 + r * 2, -128 - q * 9), shade(RGB(70, 81, 79), .92 + q * .16), M.SmoothPlastic, front)
		if i % 3 == 1 then s:blob("Fir", V(5 + r * 2, 30 + q * 14, 5), C(x * .86 + 6, 2, -131 - r * 6), RGB(58, 69, 68), M.SmoothPlastic, front) end
	end
	for i = 0, 6 do
		local x = -140 + i * 46
		s:post("Pole", .28, 24, C(x, 11.6, -80), RGB(60, 62, 62), nil, front)
		box("Cross arm", V(4.4, .24, .24), C(x, 22.4, -80), RGB(60, 62, 62))
	end
	for _, dx in sides do rod("Line", V(-160, 22.5, -80 + dx * .02), V(160, 22.2, -80 + dx * .02), .05 + dx * .01, black) end
	for i = 0, 1 do
		local mist = box("Mist", V(330, 5 + i * 4, .2), C(0, 1.6 + i * 1.6, -112 - i * 36), RGB(188, 196, 198), M.SmoothPlastic)
		mist.Transparency = .74
	end
	-- Sky, printed on what holds it up. The paper is the colour of the middle of it.
	local function sky(size: Vector3, cf: CFrame, a: Color3, b: Color3)
		local p = box("Sky", size, cf, a:Lerp(b, .4), M.SmoothPlastic)
		local ui = Instance.new("SurfaceGui")
		ui.Name, ui.Face = "Print", Enum.NormalId.Front
		ui.SizingMode, ui.CanvasSize = Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(64, 256)
		ui.LightInfluence, ui.MaxDistance = 0, 900
		ui.Parent = p
		local f = Kit.stroke(ui, 32, 128, 64, 256, 0, Color3.new(1, 1, 1))
		local blend = Instance.new("UIGradient")
		blend.Rotation, blend.Color = 90, ColorSequence.new(b, a)
		blend.Parent = f
	end
	local tall = 118
	sky(V(330, tall, 1), C(0, tall / 2 - 8, -184) * back, low, high)
	sky(V(330, tall, 1), C(0, tall / 2 - 8, 66), low, high)
	for _, x in sides do sky(V(252, tall, 1), C(x * 164, tall / 2 - 8, -59) * A(0, x * PI / 2, 0), low, high) end
	sky(V(330, 252, 1), C(0, tall - 8, -59) * A(-PI / 2, 0, 0), high, high)

	-- Daylight, as far as lamps can do it: over all of the apron, cold, from everywhere.
	local rig = box("Daylight", V(.2, .2, .2), C(0, 40, -30), day, M.SmoothPlastic)
	rig.Transparency = 1
	for _, x in sides do for _, zed in {-12, -34, -54} do
		set.lamp(s, set, "Yard", rig, C(x * 13, 34, zed) * A(-PI / 2, 0, 0), day, 1.5, 58, 140)
	end end
	-- And the first of it, along the ground and in at the gate.
	set.lamp(s, set, "Yard", rig, CFrame.lookAt(V(6, 13, -46), V(0, 3, 6)), RGB(214, 218, 214), 1.6, 60, 60)
	return front
end
