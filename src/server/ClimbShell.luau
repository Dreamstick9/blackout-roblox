--!strict
-- The scenery of The Climb. A lift that is the lift they got into, after a very
-- bad night, the shaft it is stuck in, and whatever is outside its gate. Shape,
-- reach, travel and lamps only: nothing in here listens, waits or keeps score.
--
--   build(parent, base, seed)   all of it, once, when the server starts. base is the
--     floor in the middle of the sill, as ClimbRules has it. It gives back
--     model        the Model called Climb, under parent
--     grips        name to Part, one for each row of ClimbRules.Grips, no parent yet
--     front(name)  "Shaft", "Halt" or "Yard" in front of the gate. The others are far
--                  below with their lamps out. The gateway is shut to legs, and not to
--                  a throw, for as long as there is nothing out there to stand on
--     pose(name, at)  a moving piece to a fraction of its travel. See below
--     alarm(name, on) the small lamp beside a thing, and Alarm on its grip
--     lamps(kind)  "On", "Red" or "Out" for the car. Whatever is outside is lit by
--                  being there. Small lamps on dials and on what is broken stay
--     shutter(down)   the one across the left lane, and what stops a leg under it
--     reset()      as it was built. destroy() and it is gone
--   A dot or a colon, it does not matter which.
--
-- Pieces that move say how, the way NightShellKit has them do it: Motion, Home, Axis,
-- Travel and At, and Pitch for one that looks the same again after so many studs. The
-- ten that hands go to are called what their grips are called, and HaulView has
-- them. The rest a client moves by itself:
--   Needle NeedleL NeedleR   Height, over the gate and on the two hoists
--   Run          the shaft going by. Home * (Axis * (studs gone % Pitch))
--   HatchLid     0 shut, 1 torn open
--   Dent11 to Dent65   the roof, row by row from the gate and then left to right. The
--                belly of a plate, up inside it. Down is dented
--   PlateL PlateR   what is beaten on. It gives a little
--   Beacon1 to 7, Shutter   on the stuck floor
-- Whatever pose is told is only the last word on a thing. A client that draws the way
-- there writes it every frame until it has arrived, and nobody sees the jump. For what
-- hands go to it sets At, and puts the thing there itself only at either end of its run.
-- What stops a body at a leaf goes with every word of it. And these, with no travel:
--   Cable1 Cable2 Cable3    1 is gone. Rope is the length of it, Fray the end that is left
--   Wall         1 is come through. WallWhole and WallBroken
--   Band         1 is in the reader, 0 is not
local Kit = require(script.Parent.NightShellKit)
local Halt = require(script.Parent.ClimbShellHalt)
local Yard = require(script.Parent.ClimbShellYard)
local Rules = require(game:GetService("ReplicatedStorage").Blackout.ClimbRules)
local Shell = {}
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local V2, RGB = Vector2.new, Color3.fromRGB
local M = Enum.Material
local PI, rad = math.pi, math.rad
local P, shade = Kit.paint, Kit.shade
type Piece = Kit.Piece
local sides = {-1, 1}
local back = A(0, PI, 0)

-- The lift's own colours, which are not the night's.
local zinc, coal, brass = RGB(126, 139, 140), RGB(38, 46, 47), RGB(188, 133, 60)
local green, iron, steel = RGB(71, 95, 95), RGB(65, 79, 80), RGB(115, 129, 130)
local black, yellow, cream = RGB(32, 39, 40), RGB(195, 137, 57), RGB(219, 212, 187)
local seal, red, alloy = RGB(38, 41, 38), RGB(126, 39, 28), RGB(164, 170, 164)
local warm, alarm = RGB(255, 206, 148), RGB(222, 44, 26)
local concrete, wet, pit = RGB(84, 88, 85), RGB(52, 57, 56), RGB(9, 10, 11)

-- Lamps ----------------------------------------------------------------------------------
-- A Light hangs in an Attachment, and not in the part. The building's own lamps are
-- looked after by things that go round every part with a light in it, and those are
-- not to be told about these. Lamp on it is its group.
local function lamp(s: Piece, set: any, group: string, part: BasePart, at: CFrame, tint: Color3, level: number, range: number, angle: number?): Light
	local spot = s:point("Lamp", at, part)
	local light = Instance.new(if angle then "SpotLight" else "PointLight") :: any
	light.Color, light.Brightness, light.Range, light.Shadows, light.Enabled = tint, level, range, false, false
	if angle then light.Angle, light.Face = angle, Enum.NormalId.Front end
	light:SetAttribute("Lamp", group)
	light.Parent = spot
	local list = set.lights[group]
	if not list then list = {} set.lights[group] = list end
	table.insert(list, {light = light, tint = tint})
	return light
end
-- The glass over it. It is dark plastic whenever its group is out.
local function lens(set: any, group: string, part: BasePart, tint: Color3)
	part:SetAttribute("Glass", group)
	part:SetAttribute("Tint", tint)
	local list = set.lenses[group]
	if not list then list = {} set.lenses[group] = list end
	table.insert(list, {part = part, tint = tint})
	part.Material, part.Color = M.SmoothPlastic, shade(tint, .16)
end
local function show(set: any, group: string, tint: Color3?, on: boolean)
	-- How bright one is never changes. Whatever dims every lamp on a screen has written
	-- that down, and a second opinion about it would be lost.
	for _, row in set.lights[group] or {} do
		local light, color = row.light, tint or row.tint
		if light.Color ~= color then light.Color = color end
		if light.Enabled ~= on then light.Enabled = on end
	end
	for _, row in set.lenses[group] or {} do
		local color = if on then tint or row.tint else shade(row.tint, .16)
		local material = if on then M.Neon else M.SmoothPlastic
		if row.part.Color ~= color then row.part.Color = color end
		if row.part.Material ~= material then row.part.Material = material end
	end
end
-- A thumb of red glass in a cage, beside the thing it is about. +Z is out of the wall.
local function pilot(s: Piece, set: any, id: string, face: CFrame)
	s:box("Shoe", V(.42, .52, .08), face * C(0, 0, .04), black)
	local glass = s:blob("Pilot", V(.26, .34, .3), face * C(0, 0, .14), alarm, M.SmoothPlastic)
	glass:SetAttribute("For", id)
	for _, x in sides do s:box("Cage", V(.035, .44, .035), face * C(x * .1, 0, .3), steel) end
	lens(set, id, glass, alarm)
	lamp(s, set, id, glass, face * C(0, 0, .5), alarm, 1.5, 8)
end

-- A half dial on a flat face. +Z looks at whoever reads it, and it reads left to right.
local SWEEP, FROM = rad(150), rad(165)
local function dial(s: Piece, name: string, face: CFrame, r: number)
	local w, h = 2 * r + .34, r + .38
	local plate = s:box("Scale", V(w, h, .06), face * C(0, h / 2 - .2, 0), RGB(196, 189, 158), M.SmoothPlastic)
	s:box("Bezel", V(w + .14, h + .14, .05), face * C(0, h / 2 - .2, -.03), black)
	-- Painted with something that can still be read when the lamps are out.
	local ui = Kit.sheet(plate, 90, Enum.NormalId.Back, .35, 60)
	local x0, y0 = w * 45, (h - .2) * 90
	for i = 0, 20 do
		local a = FROM - SWEEP * i / 20
		local long = if i % 5 == 0 then .22 else .11
		local far = (r - long / 2) * 90
		Kit.stroke(ui, x0 + math.cos(a) * far, y0 - math.sin(a) * far, long * 90, if i % 5 == 0 then 5 else 3, -math.deg(a), if i <= 3 then red else P.ink)
	end
	local lid = Kit.words(ui, "L 09", r * 20, P.ink, Enum.Font.Oswald, V2(.17, .9))
	lid.TextTransparency = .1
	Kit.words(ui, "00", r * 22, P.ink, Enum.Font.Oswald, V2(.86, .9))
	local hand = s:child(name)
	local pin = s:disc("Pin", .07, .1, face * C(0, 0, .07), brass, nil, hand)
	s:mover(hand, pin, "Spin", face:VectorToWorldSpace(V(0, 0, -1)), SWEEP)
	local at = face * A(0, 0, FROM - PI / 2)
	s:box("Blade", V(math.max(.045, r * .05), r * .92, .03), at * C(0, r * .4, .07), RGB(176, 32, 20), M.SmoothPlastic, hand)
	s:box("Tail", V(.1, .2, .03), at * C(0, -r * .13, .07), P.ink, M.SmoothPlastic, hand)
end

-- The gate -------------------------------------------------------------------------------
-- Two leaves of bar and mesh that go away into the front pillars. What is on the other
-- side of them can be seen through them the whole time. Taken hold of by any of three
-- upright bars, and those are as far apart as a hand goes between one hold and the next.
local HELD = 1.17
local function leaf(s: Piece, set: any, name: string, side: number)
	local row = (Rules.Grips :: any)[name]
	local m = s:child(name)
	-- Out from the middle, with the leaf wide open.
	local function at(x: number, y: number, z: number): CFrame return C(side * x, y, z) end
	local grab = s:post("Grab", .075, 1.9, C(row.at.X, row.at.Y, .6), P.bare, nil, m)
	s:mover(m, grab, "Slide", row.axis, row.travel)
	s:grip(m, CFrame.lookAt(row.at, row.at + row.out), grab, C(row.at.X, row.at.Y, .6))
	for i = 0, 2 do
		local x = 3.1 + i * HELD
		if i > 0 then s:post("Grab", .075, 1.9, at(x, 3.9, .6), shade(P.bare, .8), nil, m) end
		for _, y in sides do s:box("Lug", V(.11, .11, .56), at(x, 3.9 + y * .86, .33), black, nil, m) end
	end
	s:box("Stile", V(.2, 9.74, .18), at(3.1, 4.99, 0), steel, nil, m).CastShadow = true
	s:box("Stile", V(.2, 9.74, .18), at(10.05, 4.99, 0), black, nil, m)
	for _, y in {.24, 2.1, 5.9, 9.74} do s:box("Rail", V(6.8, .24, .16), at(6.6, y, 0), if y == 5.9 then steel else iron, nil, m) end
	-- A kick plate with the paint off it, and everything it has done to that tonight.
	local kick = s:box("Kick", V(6.8, 1.75, .07), at(6.6, 1.12, 0), green, nil, m)
	kick.CastShadow = true
	local ui = Kit.sheet(kick, 40, Enum.NormalId.Back, nil, 40)
	s:wear(ui, 6 + side, 22, V2(-side * 1.6, .1), V2(3.4, 1.4), .8, .07, 80, 16, P.bare, .45)
	for i = 1, 6 do
		local x = 3.1 + i * HELD
		-- Two of them have been leaned on from outside.
		if i == 2 or i == 3 then
			local belly = V(side * (x + .05), 4.1 + i * .3, if i == 2 then .3 else .18)
			s:strap("Bar", V(side * x, 2.1, 0), belly, .11, .11, Vector3.zAxis, steel, nil, m)
			s:strap("Bar", belly, V(side * x, 9.7, 0), .11, .11, Vector3.zAxis, steel, nil, m)
		else s:box("Bar", V(.11, 7.6, .11), at(x, 5.9, 0), steel, nil, m).CastShadow = i % 2 == 1 end
	end
	pilot(s, set, name, C(side * 8.8, 8.1, .3))
	-- What a leg meets. It is not part of what is drawn: a hand moves the drawn one on
	-- the screen it belongs to, and this one goes where the server says the leaf is.
	local stop = s:hull("Gate" .. (if side < 0 then "L" else "R"), V(7.15, 9.9, .2), at(6.575, 4.95, 0), set.solids)
	stop:SetAttribute("Handle", name)
	stop:SetAttribute("SightGlass", true)
	set.stops[name] = {part = stop, home = stop.CFrame, way = s.base:VectorToWorldSpace(row.axis) * row.travel}
end

-- What is worked ---------------------------------------------------------------------------
-- A crank on a casting. face is on the wall behind it, +Z out to whoever turns it, and
-- the handle in ClimbRules is the end of the shaft. The peg goes round that.
local function crank(s: Piece, name: string, face: CFrame, r: number, rest: number)
	local row = (Rules.Grips :: any)[name]
	local m = s:child(name)
	local far = (row.at - face.Position):Dot(face.ZVector)
	local shaft = s:disc("Shaft", .1, far - .1, face * C(0, 0, far / 2), P.bare, nil, m)
	-- Clockwise, as you face it.
	s:mover(m, shaft, "Spin", face:VectorToWorldSpace(V(0, 0, -1)), 2 * PI)
	local arm = face * A(0, 0, rest)
	s:box("Crank arm", V(.2, r + .5, .12), arm * C(0, r / 2 - .1, far - .24), black, nil, m).CastShadow = true
	s:disc("Boss", .2, .2, face * C(0, 0, far - .22), brass, nil, m)
	s:disc("Collar", .12, .08, arm * C(0, r, far - .15), P.bare, nil, m)
	local peg = s:disc("Peg", .085, .5, arm * C(0, r, far + .12), P.walnut, M.Wood, m)
	s:grip(m, CFrame.lookAt(row.at, row.at + row.out), peg, arm * C(0, r, far + .12))
end
local function starter(s: Piece, set: any)
	local face = C(0, 3.9, 17.96) * back
	s:hull("Starter hull", V(2, 2.2, .56), face * C(0, .05, .28))
	s:box("Casting", V(1.9, 2.1, .5), face * C(0, .05, .25), red).CastShadow = true
	s:disc("Cover", .78, .1, face * C(0, 0, .54), P.iron)
	for i = 0, 5 do s:disc("Bolt", .06, .06, face * A(0, 0, i * PI / 3) * C(0, .66, .6), alloy) end
	s:box("Foot", V(2.4, .22, .62), face * C(0, -1.1, .3), P.iron)
	-- The chain it drives goes up behind the capacity plate to whatever is up there.
	for _, x in sides do s:post("Drive", .06, 1.9, face * C(x * 1.2, 1.5, .1), P.bare) end
	s:plate("Card", V(1.5, .34, .03), face * C(0, .93, .52) * back, "HAND START", .2, P.ink, cream, Enum.Font.Oswald)
	crank(s, "ClimbStarter", face, .74, -rad(145))
	pilot(s, set, "ClimbStarter", face * C(-1.75, .7, 0))
end
local function brake(s: Piece, set: any, name: string, side: number)
	local row = (Rules.Grips :: any)[name]
	local m = s:child(name)
	local at, drop, out = row.at, row.travel / 2, 1.75
	local x, y, z = side * 9.5, at.Y - drop, at.Z - out
	s:hull("Brake hull", V(.66, 2, 1.5), C(side * 9.7, y, z - .1))
	local axle = s:roll("Axle", .15, .9, C(side * 9.45, y, z), P.bare, nil, m)
	-- About the axle, and the end of it comes down as far as the grip says.
	s:mover(m, axle, "Spin", V(1, 0, 0), 2 * math.atan2(drop, out))
	local tip = V(x, at.Y, at.Z)
	s:strap("Lever", V(x, y, z) - (tip - V(x, y, z)).Unit * .5, tip + (tip - V(x, y, z)).Unit * .16, .3, .16, Vector3.xAxis, P.ochre, nil, m).CastShadow = true
	local handle = s:roll("Handle", .12, 1.05, C(at.X, at.Y, at.Z), red, M.Rubber, m)
	s:roll("Cap", .15, .08, C(at.X - side * .55, at.Y, at.Z), P.bare, nil, m)
	s:grip(m, CFrame.lookAt(at, at + row.out), handle, C(at))
	-- Drum, band and the rod up to the shoes.
	s:roll("Drum", .74, .34, C(side * 9.78, y, z), iron).CastShadow = true
	s:roll("Lining", .78, .16, C(side * 9.78, y, z), P.rust)
	s:rod("Pull rod", V(side * 9.78, y + .7, z - .5), V(side * 9.78, 11.4, z - .5), .06, P.bare)
	-- The quadrant it runs in front of, worn bright where it stops.
	local from, last = rad(34), nil
	for i = 0, 4 do
		local a = from - rad(68) * i / 4
		local p = V(side * 9.72, y + math.sin(a) * 1.62, z + math.cos(a) * 1.62)
		if last then s:strap("Quadrant", last, p, .3, .08, Vector3.xAxis, if i == 4 then P.bare else black) end
		last = p
	end
	local wall = C(side * 9.9, 0, at.Z) * A(0, -side * PI / 2, 0)
	s:plate("Card", V(1.5, .42, .03), wall * C(0, 5.95, .03) * back, "SHAFT BRAKE", .24, P.oxide, cream, Enum.Font.Oswald)
	pilot(s, set, name, wall * C(0, 6.6, 0))
end
local function breaker(s: Piece, set: any)
	local row = Rules.Grips.ClimbBreaker
	local at = row.at
	local face = C(at.X, 0, 18) * back
	local rise, out = row.travel / 2, .62
	local y, z = at.Y + rise, at.Z + out
	s:hull("Breaker hull", V(2.3, 3.3, .3), C(at.X, y, 17.85))
	s:box("Slate", V(2.2, 3.2, .32), face * C(0, y, .18), RGB(40, 44, 48), M.Slate).CastShadow = true
	s:box("Frame", V(2.4, .16, .34), face * C(0, y + 1.62, .16), steel)
	s:box("Frame", V(2.4, .16, .34), face * C(0, y - 1.62, .16), steel)
	local m = s:child("ClimbBreaker")
	local bar = s:roll("Hinge", .07, 1.5, C(at.X, y, z), brass, nil, m)
	s:mover(m, bar, "Spin", V(1, 0, 0), 2 * math.atan2(rise, out))
	local handle = s:roll("Handle", .1, 1.6, C(at), P.walnut, M.Wood, m)
	s:grip(m, CFrame.lookAt(at, at + row.out), handle, C(at))
	for i = -1, 1 do
		local x = at.X + i * .56
		s:strap("Blade", V(x, y, z), V(x, at.Y, at.Z), .16, .05, Vector3.xAxis, brass, nil, m)
		-- The jaws it closes in are above. The ones it falls into are not wired.
		for _, up in sides do s:box("Jaw", V(.2, .3, .34), C(at.X + i * .56, y + up * .62, 17.7), if up > 0 then brass else P.iron) end
		s:box("Fuse", V(.26, .5, .2), C(at.X + i * .56, y + 1.2, 17.64), P.bone, M.SmoothPlastic)
	end
	s:plate("Card", V(1.9, .36, .03), face * C(0, y - 1.3, .36) * back, "LAMPS + MOTOR", .22, red, cream, Enum.Font.Oswald)
	pilot(s, set, "ClimbBreaker", face * C(-1.6, y + .4, 0))
end
local function hoist(s: Piece, set: any, name: string, side: number)
	local at = (Rules.Grips :: any)[name].at
	local wall = C(side * 9.92, at.Y, at.Z) * A(0, -side * PI / 2, 0)
	s:hull("Hoist hull", V(1.7, 1.9, .5), wall * C(0, 0, .25))
	for _, x in sides do s:box("Cheek", V(.14, 1.8, .5), wall * C(x * .78, 0, .25), P.ochre).CastShadow = true end
	s:roll("Barrel", .34, 1.4, wall * C(0, 0, .2), P.iron)
	for i = -2, 2 do s:roll("Wrap", .39, .16, wall * C(i * .2, 0, .2), if i % 2 == 0 then P.bare else shade(P.bare, .6)) end
	-- The fall goes up through the ceiling and takes hold of the car.
	s:rod("Fall", wall * V(.36, .3, .4), wall * V(.36, 7.8, .3), .05, P.bare)
	s:box("Fairlead", V(.5, .3, .4), wall * C(.36, 7.4, .3), P.iron)
	crank(s, name, wall, .75, rad(135))
	dial(s, "Needle" .. (if side < 0 then "L" else "R"), wall * C(-.35, 1.66, .06), .62)
	pilot(s, set, name, wall * C(1.25, 1.5, 0))
end
local function bangs(s: Piece, set: any, name: string, side: number)
	local at = (Rules.Grips :: any)[name].at
	local wall = C(side * 9.88, at.Y, at.Z) * A(0, -side * PI / 2, 0)
	local m = s:child("Plate" .. (if side < 0 then "L" else "R"))
	local sheet = s:box("Sheet", V(2.3, 1.5, .1), wall * C(0, -.05, .16), RGB(134, 138, 130), nil, m)
	sheet.CastShadow = true
	s:mover(m, sheet, "Slide", wall:VectorToWorldSpace(V(0, 0, -1)), .11)
	local ui = Kit.sheet(sheet, 50, Enum.NormalId.Back, nil, 40)
	s:wear(ui, 31 + side, 26, V2(0, 0), V2(1.4, 1), .34, .06, 30, 60, P.rust, .5)
	-- Knuckles, spanners, and the heel of somebody's boot.
	for i = 1, 4 do
		local x, y = (s:pick(40 + i + side, 13) - 6) * .13, (s:pick(50 + i + side, 9) - 4) * .1
		s:blob("Dent", V(.62, .5, .12), wall * C(x + (i - 2.5) * .03, y - .05, .2), shade(RGB(134, 138, 130), .62), nil, m)
	end
	for _, x in sides do for _, y in sides do s:disc("Rivet", .05, .04, wall * C(x * 1.05, y * .64 - .05, .22), alloy, nil, m) end end
	pilot(s, set, name, wall * C(-1.55, .3, 0))
end
-- One chain through the ceiling. Twelve links go by and it has been hauled all the way,
-- and any two of them down it looks as it did.
local function hatch(s: Piece, set: any)
	local row = Rules.Grips.ClimbHatch
	local at, h, mid = row.at, Rules.HatchHalf, Rules.Hatch
	local m = s:child("ClimbHatch")
	local top, foot = V(at.X, 11.5, at.Z), V(at.X, 1.7, at.Z)
	local hold = s:box("Hold", V(.1, .1, .1), C(at), P.bare, nil, m)
	hold.Transparency = 1
	s:mover(m, hold, "Slide", row.axis, row.travel)
	local n = s:links(top, foot, .35, .27, P.bare, m)
	m:SetAttribute("Pitch", (foot - top).Magnitude / n * 2)
	s:grip(m, CFrame.lookAt(at, at + row.out), hold, C(at))
	-- Pulley, cheeks and the bracket they hang from.
	s:disc("Sheave", .4, .2, C(at.X - .4, 11.35, at.Z), brass)
	for _, z in sides do s:box("Cheek", V(.7, .8, .08), C(at.X - .4, 11.45, at.Z + z * .18), P.iron) end
	s:box("Bracket", V(1.6, .2, .5), C(at.X - .9, 11.74, at.Z), P.iron)
	s:rod("Lead", V(at.X - .5, 11.72, at.Z), V(mid.X + h, 11.8, at.Z), .06, P.bare)
	for _, x in sides do s:box("Coaming", V(.2, .62, 2 * h + .4), C(mid.X + x * (h + .02), 11.76, mid.Z), yellow).CastShadow = true end
	for _, z in sides do s:box("Coaming", V(2 * h + .4, .62, .2), C(mid.X, 11.76, mid.Z + z * (h + .02)), yellow).CastShadow = true end
	-- The lid hangs on the left and falls inward. It has been bitten, and there is a hole
	-- in one corner that the dark goes by whether it is shut or not.
	local lid = s:child("HatchLid")
	local hinge = s:disc("Hinge", .09, 2 * h - .3, C(mid.X - h + .16, 11.98, mid.Z), P.bare, nil, lid)
	s:mover(lid, hinge, "Spin", V(0, 0, -1), rad(82))
	local plate = s:box("Lid", V(2.4, .12, 2 * h - .2), C(mid.X - 1.05, 12, mid.Z), iron, M.DiamondPlate, lid)
	plate.CastShadow = true
	s:box("Lid", V(2.05, .12, 3.3), C(mid.X + 1.24, 11.98, mid.Z - .62) * A(rad(-2), rad(3), rad(-3)), shade(iron, 1.15), M.DiamondPlate, lid).CastShadow = true
	s:box("Stiffener", V(4.3, .2, .16), C(mid.X, 11.88, mid.Z - 1.5), steel, nil, lid)
	s:box("Stiffener", V(2.5, .2, .16), C(mid.X - .9, 11.88, mid.Z + 1.5) * A(0, 0, rad(-3)), steel, nil, lid)
	for i = 0, 3 do
		local x = mid.X + .4 + i * .52
		s:strap("Torn", V(x, 11.94, mid.Z + 1 + i * .04), V(x + .16, 11.4 + (i % 2) * .2, mid.Z + 1.5 + (i % 3) * .16), .4 - i * .05, .05, Vector3.zAxis, shade(P.bare, .8), nil, lid)
	end
	pilot(s, set, "ClimbHatch", C(3.2, 11.84, 10.4) * A(PI / 2, 0, 0))
end
-- Bolted on over the lever that got them this far, which is still down.
local function reader(s: Piece, set: any)
	local at = Rules.Grips.ClimbReader.at
	local base = C(8.47, 3.93, .3)
	s:box("Backing", V(2.16, 3.29, .32), base * C(0, 0, .16), black).CastShadow = true
	s:box("Enclosure", V(2.06, 3.18, .17), base * C(0, 0, .375), red)
	s:plate("Faceplate", V(1.44, .4, .03), base * C(0, 1.24, .47) * back, "FREIGHT   /   L09", .15, black, cream)
	s:plate("Notice", V(2.22, .88, .06), base * C(0, 2.76, .02) * back, "AT SHIFT END\nA charged lift leaves\nwith an operator aboard.", .15, cream, black)
	s:post("Conduit", .066, 4, base * C(-.53, 5.6, .06), black, M.Rubber)
	local bed = base * C(-.2, -1.05, 0)
	s:box("Bed", V(1.24, 1, .06), bed * C(0, 0, .48), zinc)
	s:roll("Pull", .122, .86, bed * C(0, -.24, .84), cream)
	for _, x in sides do s:box("Link", V(.087, .16, .4), bed * C(x * .38, -.24, .66), brass) end
	s:plate("Flag", V(.44, .2, .02), bed * C(0, .02, .52) * back, "PULL", .13, brass, black)
	local face = C(at.X, at.Y, 1.04)
	s:hull("Reader hull", V(2.1, 3.2, .74), base * C(0, 0, .37))
	s:box("Stand off", V(.5, .5, .5), face * C(0, -.05, -.42), P.iron)
	s:box("Box", V(1.5, 1.06, .34), face * C(0, 0, -.18), P.coal).CastShadow = true
	s:box("Lip", V(1.16, .5, .07), face * C(0, 0, 0), P.bare)
	s:box("Slot", V(1, .3, .05), face * C(0, 0, .03), pit, M.SmoothPlastic)
	s:plate("Card", V(1.3, .22, .02), face * C(0, .39, 0) * back, "MARSH  /  BAND", .13, P.coal, cream)
	-- The band, home. It has a light in it that goes on and off, and something hears that.
	local m = s:child("Band")
	s:box("Strap", V(.86, .2, .24), face * C(0, 0, .12), P.black, M.Rubber, m)
	s:box("Case", V(.42, .25, .1), face * C(0, 0, .25), P.iron, nil, m)
	local tick = s:box("Tick", V(.12, .08, .03), face * C(.08, .03, .31), alarm, M.Neon, m)
	s:point("Pulse", face * C(.08, .03, .5), tick)
	set.sets.Band = {[1] = {m}}
	s.model:SetAttribute("Slot", s.base * face * C(0, 0, .14))
	pilot(s, set, "ClimbReader", base * C(1.36, .6, 0))
end

-- What only has to be the same --------------------------------------------------------------
local function floors(s: Piece)
	s:hull("Floor hull", V(20.8, .9, 18.9), C(0, -.37, 9.19))
	s:box("Floor", V(20, .08, 18), C(0, .04, 9), RGB(84, 88, 84), M.DiamondPlate)
	s:box("Sill", V(14, .095, .52), C(0, .05, 0), brass)
	s:box("Toe guard", V(20.4, 2.4, .16), C(0, -1.24, -.18), iron)
	for i = 1, 4 do
		local c = C(if i % 2 == 1 then -2.5 else 2.5, .096, if i <= 2 then 5 else 10)
		for _, x in sides do
			s:box("Stand", V(2.24, .018, .085), c * C(0, 0, x * 1.38), yellow, M.SmoothPlastic)
			s:box("Stand", V(.087, .018, 2.73), c * C(1.09 * x, 0, 0), yellow, M.SmoothPlastic)
			s:box("Heel mark", V(.24, .005, .029), c * C(.497 * x + .045 * i, .026, if i > 2 then -.79 else .818) * A(0, .076 * x, 0), iron)
		end
		local mark = s:box("Mark", V(1.99, .016, 1.7), c * C(0, .012, 0), RGB(37, 49, 49), M.SmoothPlastic)
		local ui = Kit.sheet(mark, 50, Enum.NormalId.Top, .66, 32)
		Kit.words(ui, "0" .. i, 60, RGB(230, 221, 193))
		s:wear(ui, 60 + i, 9, V2(0, 0), V2(1.8, 1.4), .6, .05, 70, 50, P.coal, .5)
	end
	-- Somebody has bled on it and somebody else has walked through that.
	for i = 1, 5 do
		local at = C(-4.4 + i * .52, .088 + i * .001, 2 + i * 1.18) * A(0, rad(s:pick(i + 70, 90)), 0)
		s:box("Stain", V(.9 + s:pick(i, 7) * .12, .006, .34 + s:pick(i + 9, 5) * .1), at, RGB(46, 20, 16), M.SmoothPlastic)
	end
end
local function walls(s: Piece)
	for _, x in sides do
		s:hull("Wall hull", V(.6, 12.4, 18.9), C(x * 10.3, 5.8, 9.19))
		s:box("Car wall", V(.4, 10.64, 18.6), C(x * 10.2, 5.32, 9), RGB(102, 111, 104)).CastShadow = true
		s:box("Car wall", V(.4, .56, 18.6), C(x * 10.2, 11.72, 9), RGB(102, 111, 104)).CastShadow = true
		local side = C(x * 9.95, 0, 9) * A(0, -x * PI / 2, 0)
		s:box("Belt", V(17.5, .5, .16), side * C(0, 3.22, .04), iron)
		s:box("Rubber", V(17.4, .17, .22), side * C(0, 3.21, .11), seal, M.Rubber)
		s:box("Toe", V(17.54, 1.46, .17), side * C(0, .76, .04), steel, M.DiamondPlate)
		for i = -2, 2 do
			local v = side * C(i * 3.37, 0, .01)
			s:box("Inner", V(3.29, 6.9, .09), v * C(0, 6.94, 0), if i % 2 == 0 then green else iron)
			for _, dir in sides do s:box("Crease", V(.147, 6.47, .13), v * C(dir * 1.27, 6.96, .079), steel) end
		end
		-- What is left of the grip rail, sawn through wherever something was bolted on.
		for _, run in {{2.2, 3.75}, {7.35, 8.55}, {14, 16.2}} do
			local mid = C(x * 9.73, 4.25, (run[1] + run[2]) / 2)
			s:box("Grip rail", V(.29, .24, run[2] - run[1]), mid, steel).CastShadow = true
			s:box("Rail foot", V(.2, .3, .2), mid * C(x * .1, 0, 0), black)
		end
		-- The old route map, in what is left of its folder.
		local at = side * C(x * 3.37, 6.22, .15)
		s:box("Sleeve", V(2.53, 3.28, .1), at, black, M.Rubber)
		local map = s:box("Map", V(2.3, 2.2, .02), at * C(-.05, .4, .06) * A(0, 0, rad(x * 3)), RGB(196, 189, 160), M.SmoothPlastic)
		local ui = Kit.sheet(map, 40, Enum.NormalId.Back, 1, 32)
		for j = 0, 4 do Kit.stroke(ui, 20 + j * 13, 44, 2, 60 - j * 6, j * 11, P.ink, .3) Kit.stroke(ui, 46, 14 + j * 15, 66, 2, j * 3, P.oxide, .4) end
		s:box("Flange", V(2.55, .126, .09), at * C(0, 1.56, .08), steel)
		s:box("Flange", V(2.55, .126, .09), at * C(.03, -1.56, .08) * A(0, 0, rad(-2)), steel)
		-- High up there are slots right through, and the shaft goes by behind them.
		s:box("Header", V(17.82, .2, .24), side * C(0, 10.5, .055), black)
		s:box("Header", V(17.82, .4, .24), side * C(0, 11.64, .055), black)
		for j = -3, 3 do s:box("Mullion", V(.42, .84, .56), side * C(j * 2.9, 11.02, -.06), black) end
		for j = -3, 2 do s:box("Slat", V(2.5, .06, .1), side * C((j + .5) * 2.9, 11.04, -.1), iron) end
		-- The toe lamps, which come and go with the rest.
		local foot = side * C(0, 1.796, .103)
		s:box("Recess", V(4.21, .508, .278), foot, iron)
		s:box("Hood", V(4.326, .094, .495), foot * C(0, .23, .084), steel)
	end
	-- The back is in four pieces round a slot in it.
	s:hull("Back hull", V(21, 12.4, .6), C(0, 5.8, 18.3))
	s:box("Back", V(2.7, 12, .4), C(-8.95, 6, 18.2), zinc).CastShadow = true
	s:box("Back", V(15, 12, .4), C(2.8, 6, 18.2), zinc).CastShadow = true
	s:box("Back", V(2.9, 2.9, .4), C(-6.15, 1.45, 18.2), zinc)
	s:box("Back", V(2.9, 2.5, .4), C(-6.15, 10.75, 18.2), zinc)
	local b = C(0, 0, 17.91) * back
	s:box("Kick", V(19.86, 2, .19), b * C(0, 1.04, .019), iron, M.DiamondPlate)
	for i = -3, 3 do if i ~= 2 then s:box("Fold", V(.19, 9.77, .196), b * C(i * 2.84, 6.83, .061), green) end end
	s:box("Plate", V(8, 2.72, .216), b * C(0, 6.8, .24), iron)
	s:plate("Name", V(7.6, 1.5, .03), b * C(0, 7.24, .36) * back, "M R C   /   09", .95, cream, black)
	s:plate("Rating", V(7.6, .7, .03), b * C(0, 5.98, .36) * back, "FOUR PERSONS     1 200 kg", .44, iron, cream)
	for _, run in {{-7.6, -2.8, 0}, {2.8, 9.9, 0}} do s:box("Rubber strip", V(run[2] - run[1], .55, .2), b * C((run[1] + run[2]) / -2, 2.6, .1), seal, M.Rubber) end
	s:box("Well", V(1.81, 1.81, .14), b * C(-7.6, 8.2, .1), black)
	s:disc("Vent", .7, .1, b * C(-7.6, 8.2, .2), brass)
	-- Four fingers down the back wall, from about where a head would be.
	local torn = s:box("Clawed", V(2.4, 4.6, .02), b * C(6.2, 7.3, .1) * C(-.4, 0, 0), zinc)
	torn.Transparency = 1
	local ui = Kit.sheet(torn, 40, Enum.NormalId.Back, 1, 40)
	for i = 0, 3 do Kit.stroke(ui, 24 + i * 13, 92 + i * 4, 4 - i * .4, 150 - i * 14, 7 + i * 2, P.bare, .15) end
	-- The bench has come off its legs and hangs by the back edge.
	local shelf = C(-9.93, 0, 2.75) * A(0, PI / 2, 0)
	s:box("Bench", V(1.7, 1.9, .14), shelf * C(0, 1.72, .28) * A(rad(-7), 0, rad(5)), P.pale).CastShadow = true
	s:box("Bench leg", V(.14, 2.1, .14), shelf * C(.5, 1.1, .5) * A(rad(24), 0, rad(-20)), steel)
	s:plate("Card", V(1.4, .3, .02), shelf * C(0, 2.3, .33) * A(rad(-7), 0, rad(5)) * back, "CASE   /   400", .18, coal, cream)
end
local function mouth(s: Piece)
	for _, x in sides do
		-- Two skins with room between them for a leaf.
		s:hull("Pillar hull", V(3.4, 12.4, .6), C(x * 8.8, 5.8, 0))
		for _, z in sides do
			s:box("Pillar", V(3.2, 12, .18), C(x * 8.6, 6, z * .23), coal).CastShadow = true
			s:box("Marker", V(.22, 9.9, .25), C(x * 7.14, 5, z * .29), brass)
		end
		s:box("Pocket", V(.1, 12, .3), C(x * 10.15, 6, 0), pit)
		-- The side of it they come back to.
		local b = C(x * 8.62, 0, -.34)
		s:box("Face", V(2.6, 11.7, .1), b * C(0, 5.9, 0), green)
		s:box("Bumper", V(2.09, 2.87, .19), b * C(0, 1.67, -.12), black, M.Rubber)
		s:box("Chevrons", V(1.94, 3.1, .07), b * C(0, 8.4, -.07), black)
		for j = 1, 4 do s:box("Incline", V(1.66, .28, .05), b * C(0, 6.98 + j * .57, -.12) * A(0, 0, .53 * x), yellow) end
		s:plate("Sign", V(2.18, .95, .04), b * C(0, 5.9, -.09), if x == 1 then "4   MAX" else "L  09", .5, black, cream)
	end
	s:hull("Header hull", V(14.4, 2.4, .7), C(0, 11.2, 0))
	s:box("Header", V(14, 1.99, .65), C(0, 11, 0), coal).CastShadow = true
	for i = 1, 20 do if math.abs(i - 10.5) > 2.6 then s:box("Tick", V(.42, .16, .69), C((i - 10.5) * .61, 10.47, 0), zinc) end end
	s:plate("Manifest", V(12, 1.17, .04), C(0, 11.26, -.37), "FREIGHT     /     L09", .7, black, cream)
	s:plate("Manifest", V(4.1, 1, .04), C(-4.2, 11.2, .36) * back, "FREIGHT", .66, black, cream)
	s:plate("Manifest", V(4.1, 1, .04), C(4.2, 11.2, .36) * back, "L 09", .66, black, cream)
	for i = 1, 4 do
		local at = C((i - 2.5) * 2.68, 10.2, 0)
		s:box("Slot", V(2.22, .34, .76), at, black)
		s:plate("Seat", V(1.64, .28, .03), at * C(0, 0, .39) * back, "0" .. i .. "  -", .2, black, cream)
	end
	dial(s, "Needle", C(0, 10.62, .42), 1.12)
end
local function ceiling(s: Piece, set: any)
	-- Four of them round the hatch. An arm comes in by it, and nobody is tall enough to go
	-- out that way.
	local h, mid = Rules.HatchHalf, Rules.Hatch.Z
	for _, x in sides do s:hull("Roof hull", V(10.5 - h, .6, 18.9), C(x * (10.5 + h) / 2, 12.28, 9.19)) end
	for _, run in {{-.26, mid - h}, {mid + h, 18.64}} do s:hull("Roof hull", V(2 * h, .6, run[2] - run[1]), C(0, 12.28, (run[1] + run[2]) / 2)) end
	-- A grid of plates round the hatch, each with a belly up inside it.
	local xs, zs = {-10, -6.2, -2.4, 2.4, 6.2, 10}, {0, 3.3, 6.6, 9, 11.4, 14.7, 18}
	for r = 1, 6 do
		for c = 1, 5 do
			if c == 3 and (r == 3 or r == 4) then continue end
			local x, z = (xs[c] + xs[c + 1]) / 2, (zs[r] + zs[r + 1]) / 2
			local w, d = xs[c + 1] - xs[c], zs[r + 1] - zs[r]
			local tone = shade(coal, .86 + s:pick(r * 7 + c, 6) * .06)
			s:box("Roof" .. r .. c, V(w - .05, .12, d - .05), C(x, 11.9, z), tone).CastShadow = true
			local dish = s:blob("Dent" .. r .. c, V(w * .66, .42, d * .72), C(x, 12.13, z), shade(tone, 1.12), M.Metal)
			dish:SetAttribute("Motion", "Slide")
			dish:SetAttribute("Home", dish.CFrame)
			dish:SetAttribute("Axis", V(0, -1, 0))
			dish:SetAttribute("Travel", .4)
			dish:SetAttribute("At", 0)
		end
	end
	for _, x in {-6.2, -2.4, 2.4, 6.2} do s:box("Rib", V(.16, .2, 18), C(x, 11.76, 9), black) end
	for _, z in {3.3, 14.7} do s:box("Rib", V(20, .2, .16), C(0, 11.75, z), black) end
	for i, x in sides do
		-- One of the two long bars has come down at the front end.
		local over = C(x * 6, 11.827, 9)
		s:box("Reflector", V(1.5, .1, 10.68), over, steel)
		local bar = if i == 1 then C(x * 6, 11.18, 9) * A(rad(4.6), 0, 0) else C(x * 6, 11.65, 9)
		local tube = s:box("Ceiling bar", V(.7, .19, 10), bar, RGB(238, 232, 201), M.Neon)
		lens(set, "Car", tube, RGB(255, 226, 184))
		for _, z in sides do lamp(s, set, "Car", tube, bar * C(0, -.5, z * 2.6), warm, .5, 13) end
		if i == 1 then for _, d in sides do s:rod("Flex", V(x * 6 + d * .2, 11.8, 4.3), V(x * 6 + d * .24, 10.86, 4.2), .02, P.coal, M.Rubber) end end
		local foot = C(x * 9.95, 0, 9) * A(0, -x * PI / 2, 0) * C(0, 1.78, .25) * A(-1.274, 0, 0)
		local glass = s:box("Toe light", V(3.96, .042, .215), foot, RGB(196, 176, 140), M.SmoothPlastic)
		lens(set, "Car", glass, RGB(196, 150, 96))
		lamp(s, set, "Car", glass, C(x * 9.3, 1.3, 9), warm, .35, 8)
	end
	local key = C(0, 11.44, 1.7)
	s:box("Reflector", V(7.94, .1, .94), key * C(0, .24, 0), steel)
	for _, z in sides do s:box("Lip", V(7.94, .32, .086), key * C(0, .066, z * .425), black) end
	local tube = s:box("Work bar", V(7.4, .19, .78), key, RGB(255, 232, 190), M.Neon)
	lens(set, "Car", tube, RGB(255, 222, 176))
	lamp(s, set, "Car", tube, key * C(0, -.3, 0) * A(-PI / 2, 0, 0), warm, .8, 15, 128).Shadows = true
	-- Over the scale. This one has a cell of its own.
	local small = s:box("Dial lamp", V(.9, .06, .12), C(0, 11.96, .62), warm, M.SmoothPlastic)
	lens(set, "Own", small, RGB(236, 170, 92))
	lamp(s, set, "Own", small, C(0, 11.7, .9), RGB(255, 190, 112), .5, 3.4)
end
-- Three ropes down the back, in a slot with bars across it. They are made off to the
-- frame at the bottom of it, each with a number, so anybody can see how many there are.
local function cables(s: Piece, set: any)
	local x0, z = -6.15, 18.72
	s:box("Trough", V(3.6, 7, .08), C(x0, 6.2, 19.75), pit, M.SmoothPlastic)
	for _, x in sides do s:box("Trough side", V(.1, 7, 1.42), C(x0 + x * 1.55, 6.2, 19.04), pit, M.SmoothPlastic) end
	for _, y in {4.2, 5.7, 7.2, 8.7} do s:box("Slot bar", V(3, .13, .1), C(x0, y, 18.05), steel) end
	s:box("Shackle beam", V(2.9, .5, .8), C(x0, 3.2, z), yellow)
	local glass = s:box("Cable lamp", V(1.6, .08, .16), C(x0, 9.36, 18.5), warm, M.SmoothPlastic)
	lens(set, "Own", glass, RGB(236, 170, 92))
	lamp(s, set, "Own", glass, C(x0, 8.9, 18.45), RGB(255, 190, 112), .7, 5)
	for i = 1, 3 do
		local x = x0 + (2 - i) * .72
		local m = s:child("Cable" .. i)
		local rope = s:post("Rope", .12, 38.6, C(x, 23.3, z), P.bare, nil, m)
		m.PrimaryPart = rope
		s:post("Socket", .19, .7, C(x, 3.85, z), P.iron)
		s:plate("Tag", V(.34, .3, .02), C(x, 3.42, z - .42), tostring(i), .22, P.bone, P.ink)
		-- What is left in the socket when it has gone.
		local fray = s:child("Fray" .. i)
		s:rod("Stub", V(x, 4.1, z), V(x + .05, 4.7, z - .02), .11, shade(P.bare, .8), nil, fray)
		for j = 0, 4 do
			local a = j * PI * .4 + i
			s:rod("Strand", V(x + .05, 4.66, z), V(x + .05 + math.cos(a) * .3, 5.1 + (j % 3) * .16, z + math.sin(a) * .22), .025, P.bare, nil, fray)
		end
		set.sets["Cable" .. i] = {[0] = {m}, [1] = {fray}}
	end
end

-- The shaft ---------------------------------------------------------------------------------
-- Three studs out from the sill and not a thing in it to put a foot on. Everything that
-- goes by is one piece that is the same again every sixteen studs, so it never has to go
-- any further than that.
local LOOP, LOOPS, LOW = 16, 5, -32
local function shaft(s: Piece, set: any): Model
	local front = s:child("Shaft")
	-- Behind it all, so that nothing at the edges is ever sky.
	s:box("Dark", V(26, 116, .4), C(0, -12, -4.4), pit, M.SmoothPlastic, front)
	for _, x in sides do s:box("Dark", V(.4, 116, 4.2), C(x * 12.6, -12, -2.3), pit, M.SmoothPlastic, front) end
	for _, x in sides do
		-- Planed rail. It is the one bright line all the way up, and it does not move.
		s:box("Rail", V(1, 100, .14), C(x * 4.6, -4, -3.36), P.zinc, nil, front)
		s:box("Rail", V(.18, 100, .44), C(x * 4.6, -4, -3.1), P.bare, nil, front)
	end
	local run = s:child("Run", front)
	local core
	for i = 0, LOOPS - 1 do
		local y = LOW + i * LOOP
		for j = 0, 1 do
			local slab = s:box("Pour", V(24.6, 7.9, .4), C(0, y + 4 + j * 8, -3.75), if j == 0 then concrete else shade(concrete, .84), M.Concrete, run)
			core = core or slab
			if j == 1 then
				-- It has been up and down here before.
				local ui = Kit.sheet(slab, 16, Enum.NormalId.Back, 1, 60)
				for n = 0, 3 do Kit.stroke(ui, 150 + n * 9, 60 + n * 3, 2.4, 74 - n * 9, 14 + n * 2, P.bare, .35) end
				for n = 1, 7 do Kit.stroke(ui, 24 * n * 2 + s:pick(n, 17), 70, 7 + s:pick(n + 9, 14), 128, 0, pit, .55) end
			end
		end
		s:box("Kerb", V(24.4, .44, .36), C(0, y + .1, -3.42), wet, M.Concrete, run)
		for _, x in sides do
			s:box("Clip", V(1.7, .3, .3), C(x * 4.6, y + 5, -3.4), P.iron, nil, run)
			s:box("Clip", V(1.7, .3, .3), C(x * 4.6, y + 13, -3.4), P.iron, nil, run)
			s:box("Fish plate", V(.5, 1.5, .5), C(x * 4.6, y + 9, -3.12), P.rust, nil, run)
			-- The sides of it, for the slots and the hatch.
			s:box("Flank", V(.3, 15.8, 21.6), C(x * 12.1, y + 8, 7.4), if x < 0 then concrete else shade(concrete, .84), M.Concrete, run)
			s:box("Girt", V(.5, .7, 21.4), C(x * 11.8, y + 2, 7.4), P.rust, nil, run)
			s:box("Band", V(.06, 1.5, 21.4), C(x * 11.92, y + 9.4, 7.4), shade(yellow, .7), M.SmoothPlastic, run)
		end
		s:post("Conduit", .13, 15.9, C(-8.3, y + 8, -3.42), P.iron, nil, run)
		s:box("Weep", V(1.5, 11, .03), C(1.3, y + 7, -3.535), shade(wet, .6), M.SmoothPlastic, run)
		-- A work lamp nobody has been sent to change.
		local at = C(-7.1, y + 10.6, -3.5)
		s:box("Shoe", V(.7, 1, .12), at, P.coal, nil, run)
		local glass = s:box("Work lamp", V(.44, .72, .26), at * C(0, 0, .2), warm, M.SmoothPlastic, run)
		lens(set, "Shaft", glass, RGB(255, 196, 120))
		lamp(s, set, "Shaft", glass, at * C(0, 0, .9), RGB(255, 190, 118), 1.3, 15)
		for _, x in sides do s:box("Cage", V(.05, .9, .05), at * C(x * .16, 0, .38), P.iron, nil, run) end
	end
	s:mover(run, core :: BasePart, "Slide", V(0, -1, 0), LOOP)
	run:SetAttribute("Pitch", LOOP)
	return front
end
-- What the car is standing in, whatever is in front of it.
local function well(s: Piece)
	for _, x in sides do s:box("Well", V(.4, 114, 21.2), C(x * 13, -13, 10.3), pit, M.SmoothPlastic) end
	s:box("Well", V(26.4, 114, .4), C(0, -13, 20.9), pit, M.SmoothPlastic)
	s:box("Well", V(26.4, .4, 25.6), C(0, 44, 8.4), pit, M.SmoothPlastic)
	s:box("Well", V(26.4, .4, 25.6), C(0, -70, 8.4), pit, M.SmoothPlastic)
end

-- All of it ------------------------------------------------------------------------------------
-- Where the two that are not in use are kept. Under the car, over the building, and
-- apart from each other, so nothing of one is ever in another.
local park = {Shaft = C(-300, -200, 0), Halt = C(0, -200, 0), Yard = C(300, -236, 0)}
-- What a client is told about a leaf comes in hundredths. More often than that is noise.
local FINE = 100

function Shell.build(parent: Instance, base: CFrame, seed: number?): any
	local s = Kit.open("Climb", base, math.floor(seed or 1))
	-- It is a place and not a piece. A hand looking for its handle need not go through it.
	s.model:SetAttribute("Piece", nil)
	s.model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	-- Rays and rests aside, the two that legs meet and hands do not are kept by themselves.
	local kit = setmetatable({}, {__index = s}) :: any
	function kit.hull(_: any, name: string, size: Vector3, cf: CFrame, into: Instance?): Part
		local p = Kit.hull(s, name, size, cf)
		if into then p.Parent = into end
		return p
	end
	-- Walls and ground, which are what they look like.
	function kit.solid(_: any, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, into: Instance?): Part
		local p = s:box(name, size, cf, color, material, into)
		p.CanCollide, p.CanQuery, p.CastShadow = true, true, true
		return p
	end
	local set: any = {lights = {}, lenses = {}, stops = {}, sets = {}, solids = s:child("Solids"), lamp = lamp, lens = lens, pilot = pilot}

	floors(kit)
	walls(kit)
	mouth(kit)
	ceiling(kit, set)
	leaf(kit, set, "ClimbLeafL", -1)
	leaf(kit, set, "ClimbLeafR", 1)
	starter(kit, set)
	for i, side in sides do
		local hand = if i == 1 then "L" else "R"
		brake(kit, set, "ClimbBrake" .. hand, side)
		hoist(kit, set, "ClimbHoist" .. hand, side)
		bangs(kit, set, "ClimbBang" .. hand, side)
	end
	breaker(kit, set)
	hatch(kit, set)
	reader(kit, set)
	cables(kit, set)
	well(kit)
	-- Nobody falls out of it. A throw goes through this and a leg does not.
	local stop = kit:hull("Gateway", V(14.4, 10.2, .3), C(0, 5.1, -.1), set.solids)
	stop.CanQuery = false
	stop:SetAttribute("SightGlass", true)
	local fronts: {[string]: Model} = {Shaft = shaft(kit, set), Halt = Halt(kit, set), Yard = Yard(kit, set)}
	for _, front in fronts do front.WorldPivot = base end
	-- What is on a front goes wherever that is, and Home is where it is when it is in use.
	local owner: {[Instance]: string} = {}

	local grips: {[string]: Part} = {}
	for name, row in Rules.Grips :: any do
		local h = Instance.new("Part")
		h.Name = name
		h.Size, h.Transparency = V(.48, .48, .48), 1
		h.Anchored, h.CanCollide, h.CanTouch, h.CanQuery, h.CastShadow = true, false, false, false, false
		h.CFrame = base * CFrame.lookAt(row.at, row.at + row.out)
		h:SetAttribute("Label", row.label)
		h:SetAttribute("Room", "L09")
		h:SetAttribute("Hold", 0)
		grips[name] = h
	end
	-- A chain says how far it is hauled on the handle, because it never goes anywhere.
	grips.ClimbHatch:SetAttribute("Length", Rules.Grips.ClimbHatch.travel)

	local moving: {[string]: any} = {}
	local pieces = 0
	for _, m in s.model:GetDescendants() do
		if m:IsA("BasePart") then pieces += 1 end
		if m:GetAttribute("Motion") then moving[m.Name] = m end
	end
	s.model:SetAttribute("Pieces", pieces)
	for id, front in fronts do
		for _, m in front:GetDescendants() do if m:GetAttribute("Motion") then owner[m] = id end end
	end

	local shell: any = {model = s.model, grips = grips}
	local here: string, kind: string = "", "On"
	local stowed: {[Instance]: boolean} = {}

	local function put(m: any, at: number)
		local far = m:GetAttribute("Travel") * at
		local pitch = m:GetAttribute("Pitch")
		if pitch then far %= pitch end
		local axis = m:GetAttribute("Axis")
		local cf = m:GetAttribute("Home") * (if m:GetAttribute("Motion") == "Slide" then C(axis * far) else CFrame.fromAxisAngle(axis, far))
		local on = owner[m]
		if on and on ~= here then cf = base * park[on] * base:ToObjectSpace(cf) end
		if m:IsA("BasePart") then m.CFrame = cf else m:PivotTo(cf) end
	end
	-- Things that are one way or the other. The one that is not wanted is out of sight.
	local function hide(m: Instance, on: boolean)
		if stowed[m] == on or not on and stowed[m] == nil then return end
		stowed[m] = on
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then p.Transparency = if on then 1 else 0 end
		end
	end
	local function light()
		show(set, "Car", if kind == "Red" then RGB(178, 34, 22) else nil, kind ~= "Out")
		-- The shaft is on the same feed as the car. The other two are not.
		show(set, "Shaft", nil, here == "Shaft" and kind ~= "Out")
		show(set, "Halt", nil, here == "Halt")
		show(set, "Release", nil, here == "Halt")
		show(set, "Yard", nil, here == "Yard")
		show(set, "Post", nil, here == "Yard")
	end
	local wards = {Car = true, Shaft = true, Halt = true, Release = true, Yard = true, Post = true, Own = true}

	local function front(name: string)
		assert(fronts[name], "No such front " .. tostring(name))
		if here == name then return end
		local last = here
		here = name
		for id, m in fronts do
			if last == "" or id == last or id == name then m:PivotTo(if id == name then base else base * park[id]) end
		end
		stop.CanCollide = name == "Shaft"
		s.model:SetAttribute("Front", name)
		light()
	end
	local function shutter(down: boolean)
		local m, bar = moving.Shutter, set.shutter
		if bar.CanCollide == down then return end
		bar.CanCollide, bar.CanQuery = down, down
		bar:SetAttribute("GripDoor", if down then "ClimbShutter" else nil)
		m:SetAttribute("At", if down then 1 else 0)
		put(m, if down then 1 else 0)
	end
	local function pose(name: string, at: number)
		local gate, pair = set.stops[name], set.sets[name]
		if grips[name] and moving[name] then
			local k, m = math.clamp(at, 0, 1), moving[name]
			if gate then
				local cf = gate.home + gate.way * k
				if gate.part.CFrame ~= cf then gate.part.CFrame = cf end
				-- Both stops belong to one door. Use exact travel before rounding for display.
				if gate.shut ~= (k == 1) then
					gate.shut = k == 1
					local shut = set.stops.ClimbLeafL.shut and set.stops.ClimbLeafR.shut
					for _, sibling in set.stops do
						sibling.part:SetAttribute("GripDoor", if shut then "ClimbLeaves" else nil)
					end
				end
			end
			-- Thirty links going down a wire at every step, to be drawn over by the hand
			-- that is on them. It is put where it ends up and the way there is a number.
			local told = math.round(k * FINE) / FINE
			if m:GetAttribute("At") == told then return end
			m:SetAttribute("At", told)
			if told == 0 or told == 1 then put(m, told) end
		elseif pair then
			local on = if at >= .5 then 1 else 0
			for way, list in pair do for _, m in list do hide(m, way ~= on) end end
			s.model:SetAttribute(name, on)
		elseif name == "Shutter" then shutter(at >= .5)
		else
			local m = assert(moving[name], "Nothing called " .. tostring(name) .. " moves")
			if m:GetAttribute("At") == at then return end
			m:SetAttribute("At", at)
			put(m, at)
		end
	end
	local function ring(name: string, on: boolean)
		local grip = assert(grips[name], "No such grip " .. tostring(name))
		if (grip:GetAttribute("Alarm") == true) == on then return end
		grip:SetAttribute("Alarm", if on then true else nil)
		show(set, name, nil, on)
	end
	local function lamps(to: string)
		assert(to == "On" or to == "Red" or to == "Out", "No such lamps " .. tostring(to))
		if kind == to then return end
		kind = to
		light()
	end
	local function reset()
		for name in grips do ring(name, false) end
		lamps("On")
		front("Shaft")
		shutter(false)
		for name in set.sets do pose(name, 0) end
		for name, m in moving do
			if set.stops[name] or m:GetAttribute("At") ~= 0 then pose(name, 0) end
		end
	end
	local function destroy()
		for _, h in grips do h:Destroy() end
		s.model:Destroy()
	end
	-- shell.front("Halt") and shell:front("Halt") are the same thing to say.
	local function either(f: (...any) -> ...any): (...any) -> ...any
		return function(first: any, ...: any)
			if first == shell then return f(...) end
			return f(first, ...)
		end
	end
	shell.front, shell.pose, shell.alarm = either(front), either(pose), either(ring)
	shell.lamps, shell.shutter, shell.reset, shell.destroy = either(lamps), either(shutter), either(reset), either(destroy)

	for group in set.lights do if not wards[group] then show(set, group, nil, false) end end
	show(set, "Own", nil, true)
	reset()
	s.model.Parent = parent
	return shell
end

return table.freeze(Shell)
