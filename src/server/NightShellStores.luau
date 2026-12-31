--!strict
-- Things a person opens: trays, the reagent cabinet, and what comes out of them.
local Kit = require(script.Parent.NightShellKit)
local Stores = {}
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local V2 = Vector2.new
local M = Enum.Material
local rad = math.rad
local P, shade = Kit.paint, Kit.shade
type Piece = Kit.Piece
local sides = {-1, 1}

local coats = {P.sage, P.slate, P.olive, P.putty, P.pale}
local stencils = {"C 14", "C 07", "B 22", "D 03", "B 19", "C 31", "A 08"}
local scrawls = {"DO NOT FORCE", "STICKS", "PULL", "NIGHT SHIFT", "RETURN KEYS"}

-- Somebody's shoulder or somebody's trolley: two plates that meet in a crease,
-- their outer edges still held by the frame.
local function dented(s: Piece, parent: Instance, w: number, h: number, at: CFrame, depth: number, crease: number, color: Color3)
	for _, side in sides do
		local edge = side * w / 2
		local run = math.abs(crease - edge)
		local plate = s:box("Panel", V(math.sqrt(run * run + depth * depth) + .012, h, .05),
			at * C((crease + edge) / 2, 0, depth / 2) * A(0, side * math.atan2(depth, run), 0), shade(color, if side == 1 then 1.04 else .93), nil, parent)
		plate.CastShadow = true
		local ui = Kit.sheet(plate, 60)
		-- The inner end of either plate is its low, polished one.
		local inner = side * run / 2
		s:wear(ui, 40 + side, 12, V2(inner, 0), V2(.3, h), .4, .028, 82, 16, P.bare, .62)
		s:wear(ui, 60 + side, 16, V2(0, h * .46), V2(run * 1.7, .12), .5, .07, 0, 3, P.rust, .6)
	end
end

-- Hauled right out by somebody in a hurry, and left hanging off its runners. The
-- hole behind it is the point: one look from the door rules the drawer out.
local function hang(tray: Model, s: Piece, travel: number, y: number, z: number, droop: number)
	local pivot = s.base * C(0, y, z)
	local swung = pivot * A(rad(-droop), 0, rad(s:pick(31, 3) - 1)) * C(0, 0, -travel) * pivot:Inverse()
	for _, p in tray:GetDescendants() do
		if p:IsA("BasePart") then p.CFrame = swung * p.CFrame end
	end
	tray:SetAttribute("At", 1)
end

local function cabinet(s: Piece, open: boolean)
	local travel = 1.35
	local coat = coats[s.seed % #coats + 1]
	local dark = shade(coat, .8)
	s:hull("Hull", V(3.74, 3.6, 2.1), C(0, 1.8, .13))
	for _, z in {-.72, .86} do s:box("Skid", V(3.5, .22, .3), C(0, .11, z), P.coal) end
	s:box("Base", V(3.66, 1.5, 1.8), C(0, .95, .27), dark).CastShadow = true
	s:box("Back", V(3.66, 1.8, .07), C(0, 2.6, 1.14), dark).CastShadow = true
	for _, x in sides do
		s:box("Side", V(.09, 3.3, 2.02), C(x * 1.855, 1.87, .17), shade(coat, .93)).CastShadow = true
		s:box("Stile", V(.2, 3.3, .2), C(x * 1.83, 1.87, -.93), coat)
		s:box("Runner", V(.13, .13, 1.9), C(x * 1.68, 1.86, .1), P.iron)
	end
	for _, row in {{.34, .22}, {1.73, .15}, {3.41, .2}} do
		s:box("Rail", V(3.48, row[2], .16), C(0, row[1], -.95), coat)
	end
	dented(s, s.model, 3.5, 1.22, C(0, 1.05, -.985), .15 + s:pick(6, 3) * .03, ({-.8, .5, .95, -.3})[s:pick(7, 4) + 1], coat)
	s:box("Void", V(3.5, 1.5, .02), C(0, 2.58, 1.09), P.coal, M.SmoothPlastic)
	s:box("Top", V(3.9, .13, 2.42), C(0, 3.585, .04), shade(P.iron, .9), M.SmoothPlastic).CastShadow = true
	s:roll("Nosing", .075, 3.9, C(0, 3.585, -1.17), P.bare)
	s:box("Lip", V(3.9, .12, .06), C(0, 3.68, 1.2), P.zinc)

	local tray = s:child("Tray")
	local liner = s:box("Liner", V(3.26, .07, 1.92), C(0, 1.95, -.01), P.zinc, nil, tray)
	s:mover(tray, liner, "Slide", V(0, 0, -1), travel)
	local face = s:box("Face", V(3.42, 1.42, .1), C(0, 2.555, -1.02), coat, nil, tray)
	face.CastShadow = true
	for _, x in sides do
		s:box("Wall", V(.05, .66, 1.9), C(x * 1.61, 2.28, 0), shade(P.zinc, .8), nil, tray)
		s:box("Bracket", V(.17, .32, .19), C(x * .98, 2.62, -1.12), P.iron, nil, tray)
	end
	s:box("Tail", V(3.2, .6, .05), C(0, 2.26, .93), shade(P.zinc, .7), nil, tray)
	-- Twenty years of knuckles have taken the paint off behind the bar.
	local ui = Kit.sheet(face, 60)
	s:wear(ui, 1, 34, V2(0, -.06), V2(2.3, .5), .5, .045, 0, 9, P.bare, .62)
	s:wear(ui, 2, 12, V2(0, .5), V2(3.2, .4), .6, .025, 0, 30, shade(P.bare, .8), .6)
	s:wear(ui, 3, 18, V2(0, .67), V2(3.4, .1), .6, .06, 0, 3, P.rust, .6)
	local bar = s:roll("Pull", .078, 2.2, C(0, 2.62, -1.165), P.bare, nil, tray)
	s:plate("Card", V(.92, .32, .03), C(if s:pick(8, 2) == 0 then 1.05 else -1.05, 3.03, -1.08), stencils[s:pick(9, #stencils) + 1], .22, P.bone, P.ink, Enum.Font.SpecialElite, tray)
	if s:pick(10, 2) == 0 then
		local strip = s:plate("Tape", V(1.24, .22, .01), C(-.5 + s:pick(12, 3) * .4, 2.13, -1.076) * A(0, 0, rad(s:pick(11, 5) - 2)),
			scrawls[s:pick(13, #scrawls) + 1], .17, P.tape, P.ink, Enum.Font.PermanentMarker, tray)
		strip.Material = M.Fabric
	else
		-- One corner has been levered at with something flat.
		s:box("Pry", V(.34, .3, .05), C(1.55, 1.98, -1.075) * A(rad(-9), 0, rad(13)), shade(P.bare, .7), nil, tray)
	end
	s:grip(tray, C(0, 2.62, -1.32), bar, C(0, 2.62, -1.165))
	local home = s.base * C(0, 1.985, -.22 - travel)
	s.model:SetAttribute("Closed", liner.CFrame)
	s.model:SetAttribute("StockPose", home)
	s.model:SetAttribute("Travel", travel)
	s.model:SetAttribute("Handle", tray:GetAttribute("Handle"))
	s.model:SetAttribute("Open", open)
	if open then hang(tray, s, 1.5, 1.9, -.9, 17) end
end

local function chest(s: Piece, open: boolean)
	local travel = .95
	local coat = coats[(s.seed + 2) % #coats + 1]
	local dark = shade(coat, .78)
	s:hull("Hull", V(2.26, 2.55, 1.2), C(0, 1.275, .13))
	for _, x in sides do
		for _, z in {-.5, .62} do s:box("Leg", V(.13, .7, .13), C(x * 1.06, .35, z), P.coal) end
		s:box("Side", V(.08, 1.72, 1.28), C(x * 1.1, 1.5, .08), dark).CastShadow = true
		s:box("Stile", V(.13, 1.72, .12), C(x * 1.08, 1.5, -.57), coat)
	end
	s:box("Brace", V(2.1, .09, .06), C(0, .26, -.5), P.iron)
	s:box("Pan", V(2.24, .1, 1.3), C(0, .69, .07), P.iron).CastShadow = true
	s:box("Back", V(2.18, 1.72, .06), C(0, 1.5, .7), dark)
	s:box("Rail", V(2.06, .13, .12), C(0, 2.3, -.57), coat)
	-- A crowned lid, so nobody could stand a cup on it.
	s:box("Lid", V(2.4, .1, 1.42), C(0, 2.41, .02), coat).CastShadow = true
	s:box("Crown", V(2.24, .1, .96), C(0, 2.5, .02), shade(coat, 1.08))
	s:roll("Roll", .05, 2.4, C(0, 2.41, -.7), P.bare)
	s:rod("Carry", V(-.42, 2.585, .02), V(.42, 2.585, .02), .035, P.iron)
	s:box("Void", V(2.1, 1.5, .02), C(0, 1.52, .66), P.coal, M.SmoothPlastic)

	local tray = s:child("Tray")
	local liner = s:box("Liner", V(1.96, .06, 1.18), C(0, .83, .05), P.zinc, nil, tray)
	s:mover(tray, liner, "Slide", V(0, 0, -1), travel)
	local face = s:box("Face", V(2, 1.42, .09), C(0, 1.5, -.6), shade(coat, 1.05), nil, tray)
	face.CastShadow = true
	local ui = Kit.sheet(face, 70)
	s:wear(ui, 1, 30, V2(0, -.08), V2(1.5, .6), .4, .04, 0, 14, P.iron, .62)
	s:wear(ui, 2, 18, V2(0, .66), V2(1.95, .12), .5, .06, 0, 3, P.rust, .58)
	for _, x in sides do s:box("Wall", V(.05, .6, 1.16), C(x * .96, 1.12, .05), shade(P.zinc, .8), nil, tray) end
	s:box("Tail", V(1.9, .56, .05), C(0, 1.1, .62), shade(P.zinc, .7), nil, tray)
	-- A bin pull: fingers go up behind a rolled lip.
	s:box("Cup", V(.98, .3, .11), C(0, 1.76, -.69), P.black, nil, tray)
	local bar = s:roll("Pull", .055, 1, C(0, 1.62, -.725), P.brass, nil, tray)
	s:plate("Card", V(.72, .26, .02), C(0, 2.03, -.655), stencils[s:pick(9, #stencils) + 1], .18, P.bone, P.ink, Enum.Font.SpecialElite, tray)
	s:box("Hasp", V(.13, .4, .05), C(-.78, 1.3, -.665) * A(0, 0, rad(if open then 34 else 3 + s:pick(15, 4) * 5)), P.iron, nil, tray)
	local hit = ({V(.62, 1.12, 9), V(-.3, 1.05, -14), V(.7, 2, 31)})[s:pick(14, 4) + 1]
	if hit then
		s:box("Dent", V(.46, .3, .04), C(hit.X, hit.Y, -.637) * A(rad(5), rad(7), rad(hit.Z)), shade(coat, .8), nil, tray)
	end
	s:grip(tray, C(0, 1.64, -.86), bar, C(0, 1.62, -.725))
	s.model:SetAttribute("Closed", liner.CFrame)
	s.model:SetAttribute("StockPose", s.base * C(0, .86, -.04 - travel))
	s.model:SetAttribute("Travel", travel)
	s.model:SetAttribute("Handle", tray:GetAttribute("Handle"))
	s.model:SetAttribute("Open", open)
	if open then hang(tray, s, 1, .82, -.52, 19) end
end

function Stores.Cabinet(s: Piece) cabinet(s, false) end
function Stores.CabinetOpen(s: Piece) cabinet(s, true) end
function Stores.Chest(s: Piece) chest(s, false) end
function Stores.ChestOpen(s: Piece) chest(s, true) end

-- A Winchester of reagent in a wire carrier. Origin under its base, like cargo.
-- The glass is thin, the drink inside it is a separate solid cylinder.
local amber = Color3.fromRGB(122, 66, 14)
function Stores.FlaskGlass(s: Piece)
	local glass = Color3.fromRGB(98, 114, 102)
	local shell = s:post("Glass", .37, .78, C(0, .47, 0), glass, M.Glass)
	shell.Transparency = .76
	s.model.PrimaryPart = shell
	s:post("Foot", .4, .09, C(0, .045, 0), P.iron)
	local room = .68
	local fill = s:post("Liquid", .33, room, C(0, .09 + room / 2, 0), amber, M.SmoothPlastic)
	fill:SetAttribute("Full", room)
	fill:SetAttribute("Seat", .09 - .47)
	s:blob("Shoulder", V(.74, .5, .74), C(0, .85, 0), glass, M.Glass).Transparency = .7
	s:post("Neck", .115, .3, C(0, 1.18, 0), glass, M.Glass).Transparency = .45
	s:post("Stopper", .15, .11, C(0, 1.36, 0), P.black, M.SmoothPlastic)
	s:post("Wax", .135, .08, C(0, 1.28, 0), P.oxide, M.SmoothPlastic)
	for _, y in {.2, .74} do s:post("Hoop", .392, .035, C(0, y, 0), P.zinc) end
	for _, x in sides do s:rod("Wire", V(x * .4, .05, 0), V(x * .4, 1.22, 0), .022, P.zinc) end
	local bail = s:rod("Bail", V(-.4, 1.52, 0), V(.4, 1.52, 0), .05, P.walnut, M.Wood)
	for _, x in sides do s:rod("Wire", V(x * .4, 1.22, 0), V(x * .4, 1.52, 0), .022, P.zinc) end
	-- Eighths, etched, on the side that faces whoever is carrying it.
	local scale = s:box("Eighths", V(.2, room, .006), C(0, .09 + room / 2, 0) * A(0, rad(-58), 0) * C(0, 0, -.376), P.bone, M.SmoothPlastic)
	scale.Transparency = 1
	local ui = Kit.sheet(scale, 120, nil, nil, 24)
	for i = 0, 8 do
		Kit.stroke(ui, if i % 4 == 0 then 11 else 6, (1 - i / 8) * room * 120 * .96 + 2, if i % 4 == 0 then 22 else 12, 2.4, 0, P.bone)
	end
	s:plate("Label", V(.32, .3, .02), C(0, .46, -.37), "CHEMICAL\n14 A", .1, P.bone, P.oxide, Enum.Font.Oswald)
	s:point("Hand", C(0, 1.52, 0), bail)
	s.model:SetAttribute("Footprint", V(.84, 1.6, .84))
	s.model:SetAttribute("GripOffset", V(0, 1.52, 0))
	s.model:SetAttribute("Level", 8)
end

-- Kraft tag on a loop of string. Origin is the knot and it hangs .7 below
-- that, which is the height of a tray.
function Stores.FuseTag(s: Piece)
	local hang = C(0, 0, -.02) * A(rad(-6), 0, rad(s:pick(2, 9) - 4))
	local tag = s:box("Tag", V(.38, .44, .014), hang * C(0, -.47, 0), P.kraft, M.Cardboard)
	tag.CastShadow = true
	s.model.PrimaryPart = tag
	-- Two corners cut, the way a tag has to be to hang straight.
	for _, x in sides do
		s:box("Shoulder", V(.142, .142, .0135), hang * C(x * .0896, -.25, 0) * A(0, 0, rad(45)), P.kraft, M.Cardboard)
	end
	s:box("Head", V(.18, .104, .0135), hang * C(0, -.2, 0), P.kraft, M.Cardboard)
	s:disc("Eyelet", .046, .02, hang * C(0, -.21, 0), P.oxide, M.SmoothPlastic)
	s:disc("Hole", .021, .024, hang * C(0, -.21, 0), P.coal, M.SmoothPlastic)
	local knot = hang * V(0, -.205, -.016)
	s:rod("String", V(-.034, .015, 0), knot, .009, P.bone, M.Fabric)
	s:rod("String", V(.036, .008, .015), knot, .009, P.bone, M.Fabric)
	s:rod("String", V(-.034, .015, 0), V(.036, .008, .015), .011, P.bone, M.Fabric)
	local ui = Kit.sheet(tag, 170, nil, nil, 26)
	for i = 0, 3 do Kit.stroke(ui, 32, 17 + i * 15, 52, 1, 0, P.ink, .7) end
	s:wear(ui, 4, 9, V2(.1, .15), V2(.16, .13), .1, .07, 30, 80, shade(P.kraft, .5), .72)
	Kit.words(ui, "", 15, P.ink, Enum.Font.PermanentMarker, V2(.5, .5), -2).TextWrapped = true
end

-- White enamel, wired glass, and a lock somebody bolted across the doors later.
function Stores.ReagentCabinet(s: Piece)
	local white, chip = Color3.fromRGB(176, 180, 168), P.iron
	local function solid(name: string, size: Vector3, cf: CFrame, color: Color3): Part
		local p = s:box(name, size, cf, color)
		p.CanCollide, p.CanQuery, p.CastShadow = true, true, true
		return p
	end
	s:box("Kick", V(3.6, .26, 1.6), C(0, .13, .1), P.coal)
	solid("Base", V(3.78, 2.1, 1.72), C(0, 1.31, .1), shade(white, .9))
	for _, x in sides do
		local ui = Kit.sheet(s:box("Leaf", V(1.78, 1.8, .05), C(x * .93, 1.3, -.785), white), 50)
		s:wear(ui, 5 + x, 18, V2(0, .86), V2(1.75, .12), .45, .06, 0, 3, P.rust, .6)
		s:wear(ui, 9 + x, 12, V2(x * .72, -.3), V2(.4, .6), .14, .05, 80, 30, chip, .6)
		solid("Side", V(.1, 3.78, 1.66), C(x * 1.84, 4.3, .09), white)
	end
	s:box("Knobs", V(.44, .36, .09), C(0, 1.62, -.83), P.iron)
	s:box("Counter", V(3.9, .1, 1.95), C(0, 2.41, 0), P.zinc).CastShadow = true
	solid("Back", V(3.6, 3.78, .08), C(0, 4.3, .9), shade(white, .7))
	Kit.words(Kit.sheet(solid("Cornice", V(3.9, .24, 1.95), C(0, 6.31, 0), white), 90), "CHEMICALS   /   SIGN FOR EVERYTHING", 14, P.navy)
	s:box("Shelf", V(3.58, .05, 1.36), C(0, 4.94, .16), P.zinc)
	s:box("Rack", V(3.5, .07, 1.2), C(0, 3.0, .16), P.iron)

	-- Stores nobody needs tonight, and the two that somebody does.
	local brown = Color3.fromRGB(74, 41, 21)
	for i, x in {-1.1, 1} do
		local tall = .72 + s:pick(20 + i, 3) * .13
		s:post("Bottle", .2 + s:pick(24 + i, 2) * .05, tall, C(x, 4.97 + tall / 2, .1 + i % 2 * .2), if i == 2 then shade(P.bone, .7) else brown, M.SmoothPlastic)
	end
	for i, x in {.62, -.62} do
		local flask = s:child("Flask" .. i)
		local body = s:post("Body", .33, .74, C(x, 3.41, 0), amber, M.SmoothPlastic, flask)
		flask.PrimaryPart = body
		s:post("Stopper", .13, .5, C(x, 4.02, 0), P.oxide, M.SmoothPlastic, flask)
		local pose = s.base * C(x, 3.035, 0)
		flask:SetAttribute("Pose", pose)
		flask:SetAttribute("Handle", s.base * C(x, 3.62, -.42))
		s.model:SetAttribute("FlaskPose" .. (if i == 1 then "" else "2"), pose)
	end

	-- Two doors on real hinges. A positive turn brings each one out.
	for i, x in sides do
		local leaf = s:child(if x == 1 then "DoorL" else "DoorR")
		local pin = s:roll("Pin", .04, .4, C(x * 1.83, 4.3, -.8) * A(0, 0, math.pi / 2), P.zinc, nil, leaf)
		s:mover(leaf, pin, "Spin", V(0, -x, 0), 1.9)
		for _, y in {2.6, 6.0} do s:box("Rail", V(1.82, .2, .09), C(x * .92, y, -.8), white, nil, leaf) end
		for _, e in {.1, 1.74} do s:box("Stile", V(.16, 3.22, .09), C(x * e, 4.3, -.8), white, nil, leaf) end
		local pane = s:box("Pane", V(1.5, 3.2, .03), C(x * .92, 4.3, -.8), Color3.fromRGB(150, 172, 165), M.Glass, leaf)
		pane.Transparency = .74
		-- Georgian wire. Broken, it would still hold the shape of the door.
		local ui = Kit.sheet(pane, 40, nil, nil, 26)
		for k = 1, 5 do Kit.stroke(ui, k * 10, 64, 1, 128, 0, P.zinc, .62) end
		for k = 1, 12 do Kit.stroke(ui, 30, k * 9.8, 60, 1, 0, P.zinc, .62) end
	end
	local right = s.model:FindFirstChild("DoorR") :: Model
	local lock = s:child("Lock", right)
	-- Four wheels a thumb wide, cut into a case you could kick and regret.
	s:box("Case", V(1.7, 1.02, .22), C(-.88, 3.68, -.94), P.iron, nil, lock).CastShadow = true
	for i = 1, 4 do
		local x = -.74 + (2.5 - i) * .3
		local wheel = s:child("Wheel" .. i, lock)
		-- Eight corners, so a turn can be seen, and felt for in the dark.
		local drum = s:box("Drum", V(.2, .34, .34), C(x, 3.46, -.99), P.bare, nil, wheel)
		s:box("Mill", V(.18, .34, .34), C(x, 3.46, -.99) * A(math.pi / 4, 0, 0), P.iron, nil, wheel)
		s:mover(wheel, drum, "Spin", V(1, 0, 0), math.pi * 2)
		-- The reel behind the number is ten digits long and slides in its frame.
		local window = s:box("Window" .. i, V(.24, .34, .03), C(x, 3.92, -1.06), P.bone, M.SmoothPlastic, lock)
		local face = Kit.sheet(window, 100, nil, nil, 26)
		local reel = Instance.new("Frame")
		reel.Name, reel.BackgroundTransparency = "Reel", 1
		reel.Size = UDim2.fromScale(1, 1)
		reel.Parent = face
		for d = -1, 10 do
			Kit.words(reel, tostring(d % 10), 34, P.ink, Enum.Font.RobotoCondensed, V2(.5, .5 + d))
		end
		window:SetAttribute("Digit", 0)
		s:grip(wheel, C(x, 3.46, -1.34), drum, C(x, 3.46, -1.2))
	end
	local latch = s:child("Latch", lock)
	local boss = s:disc("Boss", .1, .1, C(-1.52, 3.72, -1.09), P.brass, nil, latch)
	s:mover(latch, boss, "Spin", V(0, 0, 1), rad(80))
	local lever = s:box("Lever", V(.1, .5, .07), C(-1.52, 3.52, -1.16), P.bare, nil, latch)
	s:grip(latch, C(-1.52, 3.5, -1.32), lever, C(-1.52, 3.4, -1.16))
end

return table.freeze(Stores)
