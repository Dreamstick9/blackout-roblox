--!strict
-- Every set piece of the night, by name. Shape, reach and travel only: nothing
-- in here listens, waits, scores or knows which act it is.
--
--   build(kind, cframe, seed)  an anchored, unparented Model. The frame is the
--     floor under the middle of it, or the face it is fixed to, with -Z toward
--     whoever works it. The same seed is the same piece.
--
-- On the model: Piece (its kind) and, when there is one obvious place to take
-- hold of it, Handle: a world CFrame that no hull is in front of. On each moving child, all at rest: Motion
-- ("Slide" or "Spin"), Home, Axis in Home's own frame, Travel in studs or
-- radians for At 0 to 1, and Handle again if a hand goes there. A grip has an
-- Attachment called Hand on the metal itself.
--
--   Cabinet Chest           Tray. Closed, StockPose, Travel as Drawers wants them
--   CabinetOpen ChestOpen   the same, hanging out empty for good. Open = true
--   RadioSet                Tuner, Volume, Needle. Part Glow has Lit and Dark
--   ReagentCabinet          DoorL, DoorR. Inside DoorR: Lock with Wheel1 to 4,
--                           Window1 to 4 and Latch. Flask1, Flask2 have Pose
--   Cage                    Gate, up by Travel. Barrier is the shut gateway and
--                           starts off. Gate, Gap, Bait, Lead are frames, Room
--                           is the clear floor inside
--   Winch                   Drum, Pawl, Pin, Chain (with Pitch). Lead
--   Clock                   Hour, Minute, Hammer, Key. Footprint, GripOffset
--   Nest                    Hollow, Ear, Wrist
--   Phone                   Receiver, Striker
--   LooseChain              Swing. Keeper, Strike
--   DripPan                 Pan, Drop. Strike
--   PressureRack            Needle. Sweep, Hold (a NumberRange of At), Trip
--   Flywheel                Rim, Flag1 to 3
--   VaneWheel               Wheel
--   FlaskGlass              part Liquid. Level, Footprint, GripOffset
--   FuseTag                 part Tag
local Kit = require(script.Parent.NightShellKit)
local Stores = require(script.Parent.NightShellStores)
local Yard = require(script.Parent.NightShellYard)
local Works = require(script.Parent.NightShellWorks)
local Shell = {}
local V, C = Vector3.new, CFrame.new

local makers: {[string]: (Kit.Piece) -> ()} = {}
local names = {}
for _, group in {Stores, Yard, Works} do
	for name, make in group do
		makers[name] = make
		table.insert(names, name)
	end
end
table.sort(names)
Shell.Kinds = table.freeze(names)

function Shell.build(kind: string, cf: CFrame, seed: number?): Model
	local make = assert(makers[kind], "No such piece " .. tostring(kind))
	local s = Kit.open(kind, cf, math.floor(seed or 1))
	make(s)
	return s.model
end

-- One moving child to a fraction of its travel. Wheels may go past one. A lock
-- goes with its door: Home was taken with the door shut, wherever it is now.
function Shell.frame(child: Instance, at: number): CFrame
	local home, axis = child:GetAttribute("Home"), child:GetAttribute("Axis")
	local on = child.Parent
	while on and not on:GetAttribute("Motion") do on = on.Parent end
	if on then home = ((on :: Model).PrimaryPart :: BasePart).CFrame * on:GetAttribute("Home"):Inverse() * home end
	local far = child:GetAttribute("Travel") * at
	return home * (if child:GetAttribute("Motion") == "Slide" then C(axis * far) else CFrame.fromAxisAngle(axis, far))
end
function Shell.pose(child: Model, at: number)
	child:PivotTo(Shell.frame(child, at))
	child:SetAttribute("At", at)
end

-- A thumbwheel and the number over it. Any whole number, either way round.
function Shell.digit(cabinet: Model, index: number, digit: number)
	local wheel = cabinet:FindFirstChild("Wheel" .. index, true) :: Model
	local window = cabinet:FindFirstChild("Window" .. index, true) :: Instance
	Shell.pose(wheel, digit / 10)
	local reel = window:FindFirstChild("Reel", true) :: Frame
	reel.Position = UDim2.fromScale(0, -(digit % 10))
	window:SetAttribute("Digit", math.round(digit) % 10)
end

-- Eighths of a glass. A welded part is moved by Position: writing its CFrame
-- would take the whole carrier with it.
function Shell.fill(flask: Model, eighths: number)
	local glass, liquid = flask:FindFirstChild("Glass") :: Part, flask:FindFirstChild("Liquid") :: Part
	local n = math.clamp(math.round(eighths), 0, 8)
	local full: number, seat: number = liquid:GetAttribute("Full"), liquid:GetAttribute("Seat")
	local h = math.max(.02, full * n / 8)
	local at = glass.CFrame * C(seat + h / 2, 0, 0)
	liquid.Size = V(h, liquid.Size.Y, liquid.Size.Z)
	if liquid.Anchored then liquid.CFrame = at else liquid.Position = at.Position end
	liquid.Transparency = if n == 0 then 1 else 0
	flask:SetAttribute("Level", n)
end

function Shell.write(tag: Model, text: string)
	local ink = (tag:FindFirstChild("Tag") :: Instance):FindFirstChild("Ink", true) :: TextLabel
	ink.Text = text
	tag:SetAttribute("Text", text)
end

-- For what is carried. One anchored origin takes the rest along, the way every
-- piece of cargo is built.
function Shell.loosen(model: Model): Part
	local origin = Instance.new("Part")
	origin.Name = "Origin"
	origin.Size, origin.CFrame, origin.Transparency = V(.08, .08, .08), model.WorldPivot, 1
	origin.Anchored, origin.CanCollide, origin.CanTouch, origin.CanQuery, origin.CastShadow = true, false, false, false, false
	for _, p in model:GetDescendants() do
		if not p:IsA("BasePart") then continue end
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = origin, p
		weld.Parent = p
		p.Anchored, p.Massless = false, true
	end
	origin.Parent = model
	model.PrimaryPart = origin
	return origin
end

-- The chain between two Lead frames, with the weight of itself in it.
-- over is a block it is led up to first. Without one the line goes straight there, and whoever
-- works at the winch has it an inch from their eyes.
function Shell.span(from: CFrame, to: CFrame, over: Vector3?, wall: Vector3?): Model
	local s = Kit.open("Span", C(), 1)
	local a, b = from.Position, to.Position
	if over then
		s:rod("Line", a, over, .05, Kit.paint.bare)
		if wall then
			s:rod("Bracket", over, wall, .07, Kit.paint.bare)
			s:disc("Block", .3, .14, CFrame.lookAt(over, over + (wall - over).Unit), Kit.paint.brass)
		end
		a = over
	end
	local n = 5
	local sag = (b - a).Magnitude * .035
	local last = a
	for i = 1, n do
		local t = i / n
		local at = a:Lerp(b, t) - Vector3.yAxis * sag * 4 * t * (1 - t)
		s:rod("Line", last, at, .05, Kit.paint.bare)
		last = at
	end
	return s.model
end

-- Bolted onto what the building already has. The machine's own handle says
-- where it is and which way it faces.
local mounts = {
	Flywheel = {"Crank", C(0, -.04, .2)},
	PressureRack = {"Rack", C(0, 1.9, 1.08)},
	VaneWheel = {"Return", C(0, -.04, .07)},
}
-- Where the block hangs that turns the line of the gate, from where it leaves the drum.
Shell.Block, Shell.Wall = V(.75, 7.4, 0), V(-.05, 7.55, 0)
function Shell.mount(kind: string, handles: {[string]: BasePart}): CFrame?
	local row = mounts[kind]
	local handle = row and handles[row[1] :: string]
	return if handle then handle.CFrame * (row[2] :: CFrame) else nil
end

-- Floor or wall point and the way each one faces. tests/NightShell.luau stands
-- every one of these up in the saved building.
local E, W, N, S = V(1, 0, 0), V(-1, 0, 0), V(0, 0, -1), V(0, 0, 1)
local sites: {{any}} = {
	{"Cabinet", "L01", V(-81, 6, -122.5), S}, {"Cabinet", "L02", V(16.5, 12.5, -105.5), S}, {"Cabinet", "L02", V(-21, 12.5, -62.5), N},
	{"Cabinet", "L03", V(82.5, 6, -122.5), S}, {"Cabinet", "L04", V(-10, 0, 75.5), N}, {"Cabinet", "L05", V(18, 0, -24.4), S},
	{"Cabinet", "L05", V(28.4, 0, 9), W}, {"Cabinet", "L08", V(-85, 0, 110.5), N}, {"Cabinet", "L09", V(-90, 12.5, -22.4), S},
	{"Cabinet", "L09", V(-66.5, 12.5, 16), W}, {"Chest", "L06", V(101, 0, -14.5), W}, {"Chest", "L06", V(65, 0, -9.5), E},
	{"Chest", "L08", V(-72, 0, 77), S}, {"RadioSet", "L08", V(-92, 0, 105.5), E}, {"ReagentCabinet", "L07", V(80.6, 12.5, 90.7), N},
	{"Cage", "L05", V(-12, 0, -20), S}, {"Winch", "L05", V(-27.6, 0, -2.5), E}, {"Nest", "L07", V(82.5, 12.5, 75), W},
	{"Phone", "L08", V(-53.18, 4.4, 106.5), W}, {"LooseChain", "L09", V(-88.9, 12.5, 23.84), N}, {"DripPan", "L04", V(5.4, 0, 76.82), N},
}
Shell.Sites = {}
for _, row in sites do
	table.insert(Shell.Sites, table.freeze({kind = row[1], room = row[2], base = CFrame.lookAt(row[3], row[3] + row[4])}))
end
table.freeze(Shell.Sites)
return table.freeze(Shell)
