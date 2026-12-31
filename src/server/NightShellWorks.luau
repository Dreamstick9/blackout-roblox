--!strict
-- Instruments: the set in Security, the wheels, the gauge, and the small things
-- that will not stop making a noise.
local Kit = require(script.Parent.NightShellKit)
local Works = {}
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local V2 = Vector2.new
local M = Enum.Material
local PI, rad = math.pi, math.rad
local P, shade = Kit.paint, Kit.shade
type Piece = Kit.Piece
local sides = {-1, 1}
-- Clockwise to whoever is standing in front of it.
local clock = V(0, 0, 1)
local milk = Color3.fromRGB(196, 189, 160)

-- A receiver somebody built up over years, on a stand made from bed iron.
-- Speaker to the operator's left, needle over the big dial on their right.
function Works.RadioSet(s: Piece)
	s:hull("Hull", V(2.7, 4.6, 1.1), C(0, 2.3, .17))
	for _, x in sides do
		for _, z in {-.42, .62} do s:box("Leg", V(.11, 2.74, .11), C(x * 1.24, 1.37, z), P.iron) end
	end
	s:box("Shelf", V(2.8, .1, 1.36), C(0, 2.76, .06), P.iron).CastShadow = true
	s:box("Shelf", V(2.5, .07, 1.2), C(0, .62, .1), P.iron)
	-- Two accumulators below, which is why it did not go when the mains did.
	for i, x in {.62, -.28} do
		s:box("Cell", V(.72, .86, .7), C(x, 1.09, .08), if i == 1 then P.black else shade(P.olive, .7), M.SmoothPlastic).CastShadow = true
		s:post("Terminal", .06, .14, C(x + .2, 1.58, -.1), P.brass)
	end
	s:rod("Lead", V(.82, 1.62, -.1), V(1.05, 2.72, .3), .03, P.oxide, M.Rubber)
	s:rod("Lead", V(-.08, 1.62, -.1), V(-1.02, 2.72, .3), .03, P.coal, M.Rubber)

	-- Veneer over ply, with the top corners turned.
	s:box("Case", V(2.56, 1.42, 1), C(0, 3.52, .14), P.walnut, M.Wood).CastShadow = true
	s:box("Case", V(2.08, .24, 1), C(0, 4.35, .14), P.walnut, M.Wood).CastShadow = true
	for _, x in sides do s:disc("Shoulder", .24, 1, C(x * 1.04, 4.23, .14), P.walnut, M.Wood) end
	s:box("Panel", V(1.16, 1.3, .05), C(-.62, 3.54, -.375), P.black, M.SmoothPlastic)
	local cloth = s:box("Cloth", V(1.08, 1.22, .04), C(.63, 3.54, -.37), Color3.fromRGB(112, 98, 68), M.Fabric)
	local weave = Kit.sheet(cloth, 60)
	s:wear(weave, 4, 7, V2(.14, .2), V2(.5, .5), .4, .3, 0, 90, P.coal, .8)
	for i = -1, 1 do s:box("Slat", V(.075, 1.24, .06), C(.63 + i * .28, 3.54, -.41), shade(P.walnut, 1.25), M.Wood) end

	-- The scale is lit from behind. Everything else is found by touch.
	local glow = s:box("Glow", V(1.02, .3, .03), C(-.62, 3.93, -.405), P.ember, M.Neon)
	glow:SetAttribute("Lit", P.ember)
	glow:SetAttribute("Dark", Color3.fromRGB(58, 43, 29))
	local ui = Kit.sheet(glow, 150, nil, .1, 30)
	for i = 0, 24 do
		Kit.stroke(ui, 9 + i * 5.62, if i % 4 == 0 then 13 else 9, 1.4, if i % 4 == 0 then 13 else 7, 0, P.coal)
	end
	for i, n in {"5", "6", "8", "10", "12", "15"} do Kit.words(ui, n, 13, P.coal, Enum.Font.RobotoCondensed, V2(.06 + (i - 1) * .175, .72)) end
	for _, y in {-.185, .185} do s:box("Bezel", V(1.12, .06, .07), C(-.62, 3.93 + y, -.42), P.brass) end
	s:point("Lamp", C(-.62, 3.93, -.8), glow)
	s:point("Speaker", C(.63, 3.54, -.5), cloth)
	local needle = s:child("Needle")
	local blade = s:box("Blade", V(.026, .33, .02), C(-.16, 3.93, -.432), P.coal, M.SmoothPlastic, needle)
	s:mover(needle, blade, "Slide", V(-1, 0, 0), .92)

	local function dial(name: string, x: number, y: number, r: number, travel: number)
		local d = s:child(name)
		local skirt = s:disc("Skirt", r * 1.18, .05, C(x, y, -.42), P.brass, nil, d)
		s:mover(d, skirt, "Spin", clock, travel)
		local knob = s:disc("Knob", r, .2, C(x, y, -.52), P.black, M.SmoothPlastic, d)
		s:box("Grip", V(r * .34, r * 1.9, .09), C(x, y, -.645), shade(P.black, 1.5), M.SmoothPlastic, d)
		s:box("Mark", V(.03, r * .7, .012), C(x, y + r * .56, -.694), P.bone, M.SmoothPlastic, d)
		s:grip(d, C(x, y, -.86), knob, C(x, y, -.7))
	end
	dial("Tuner", -.46, 3.35, .3, 3 * PI)
	dial("Volume", -1.0, 3.2, .13, 1.5 * PI)
	-- Three valves stand out of the top where the lid used to be.
	s:box("Chassis", V(1.3, .13, .44), C(0, 4.52, .3), P.zinc)
	for i, x in {.4, 0, -.4} do
		s:post("Filament", .035, .24, C(x, 4.75, .3), P.ember, M.Neon)
		local bulb = s:post("Valve", .13, .4, C(x, 4.78, .3), Color3.fromRGB(120, 112, 98), M.Glass)
		bulb.Transparency = .5 + i * .05
	end
	s.model:SetAttribute("Handle", (s.model:FindFirstChild("Tuner") :: Model):GetAttribute("Handle"))
end

local function dialface(ui: SurfaceGui, r: number, from: number, to: number, count: number, major: number, long: number, color: Color3)
	-- Ticks around a face. Zero is up, positive is clockwise as it is read.
	local k = ui.PixelsPerStud
	local face = ui.Parent :: BasePart
	local mid = V2(face.Size.X * k / 2, face.Size.Y * k / 2)
	for i = 0, count do
		local turn = from + (to - from) * i / count
		local big = i % major == 0
		local l = (if big then long else long * .55) * k
		local a = rad(turn)
		Kit.stroke(ui, mid.X + math.sin(a) * (r * k - l / 2), mid.Y - math.cos(a) * (r * k - l / 2), if big then 3 else 1.6, l, turn, color)
	end
end

-- Two bells, a key and a hammer. Origin under its feet, like cargo.
function Works.Clock(s: Piece)
	local tin = Color3.fromRGB(92, 104, 96)
	local body = s:disc("Body", .36, .3, C(0, .46, .02), tin)
	body.CastShadow = true
	s.model.PrimaryPart = body
	s:disc("Rim", .385, .06, C(0, .46, -.13), P.bare)
	s:disc("Face", .33, .02, C(0, .46, -.165), milk, M.SmoothPlastic)
	local print = s:box("Numbers", V(.66, .66, .008), C(0, .46, -.178), milk, M.SmoothPlastic)
	print.Transparency = 1
	local ui = Kit.sheet(print, 220, nil, .85, 26)
	dialface(ui, .31, 0, 330, 11, 3, .075, P.ink)
	for i, n in {"12", "3", "6", "9"} do
		local a = rad((i - 1) * 90)
		Kit.words(ui, n, 27, P.ink, Enum.Font.RobotoCondensed, V2(.5 + math.sin(a) * .29, .5 - math.cos(a) * .29))
	end
	local function hand(name: string, long: number, w: number, z: number, turn: number)
		local h = s:child(name)
		local hub = s:disc("Hub", .028, .014, C(0, .46, z), P.ink, M.SmoothPlastic, h)
		s:mover(h, hub, "Spin", clock, 2 * PI)
		s:box("Blade", V(w, long, .008), C(0, .46, z) * A(0, 0, turn) * C(0, long / 2 - .03, 0), P.ink, M.SmoothPlastic, h)
	end
	hand("Hour", .17, .034, -.186, rad(28))
	hand("Minute", .26, .022, -.196, rad(-124))
	for _, x in sides do
		s:blob("Bell", V(.3, .22, .3), C(x * .2, .86, .02) * A(0, 0, rad(x * -24)), P.brass).CastShadow = true
		s:rod("Foot", V(x * .2, .2, .02), V(x * .3, 0, -.04), .035, P.bare)
	end
	local hammer = s:child("Hammer")
	local stem = s:box("Stem", V(.028, .24, .028), C(0, .86, .02), P.bare, nil, hammer)
	s:mover(hammer, stem, "Slide", V(1, 0, 0), .05)
	s:roll("Head", .045, .11, C(0, .96, .02), P.iron, nil, hammer)
	s:rod("Carry", V(-.24, .93, .02), V(-.1, 1.13, .02), .02, P.bare)
	s:rod("Carry", V(-.11, 1.12, .02), V(.11, 1.12, .02), .02, P.bare)
	s:rod("Carry", V(.1, 1.13, .02), V(.24, .93, .02), .02, P.bare)
	local key = s:child("Key")
	local shank = s:disc("Shank", .03, .12, C(.08, .5, .22), P.brass, nil, key)
	s:mover(key, shank, "Spin", -clock, 4 * PI)
	s:box("Wing", V(.24, .13, .03), C(.08, .5, .28), P.brass, nil, key)
	s:grip(key, C(.08, .5, .42), shank)
	s.model:SetAttribute("Footprint", V(.8, 1.15, .52))
	s.model:SetAttribute("GripOffset", V(0, 1.12, 0))
	s.model:SetAttribute("Handle", s.base * C(0, .6, -.4))
end

-- Cast iron wall instrument, made to be heard over plant. Origin is the middle
-- of its back, on the wall.
function Works.Phone(s: Piece)
	local shell = Color3.fromRGB(52, 57, 52)
	s:box("Backplate", V(1.06, 1.62, .07), C(0, 0, -.035), P.coal)
	s:box("Case", V(.92, 1.16, .4), C(0, -.18, -.26), shell).CastShadow = true
	s:box("Hood", V(1.08, .1, .64), C(0, .46, -.32) * A(rad(-9), 0, 0), shell).CastShadow = true
	local face = s:disc("Dial", .3, .06, C(0, -.3, -.485), P.black, M.SmoothPlastic)
	local print = s:box("Numbers", V(.62, .62, .008), C(0, -.3, -.52), P.bone, M.SmoothPlastic)
	print.Transparency = 1
	local ui = Kit.sheet(print, 200, nil, nil, 26)
	for i = 0, 9 do
		local a = rad(-128 + i * 28)
		local hole = Kit.stroke(ui, 62 + math.sin(a) * 42, 62 - math.cos(a) * 42, 19, 19, 0, milk)
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(1, 0)
		round.Parent = hole
		Kit.words(hole, tostring((i + 1) % 10), 14, P.ink)
	end
	s:disc("Hub", .11, .03, C(0, -.3, -.525), P.bone, M.SmoothPlastic)
	face.Name = "Dial"
	s:plate("Card", V(.6, .15, .02), C(0, .13, -.47), "SECURITY  14", .09, P.bone, P.oxide, Enum.Font.SpecialElite)
	-- Outside gongs. The pair of them can be stopped with one flat hand.
	for i, x in sides do
		s:blob("Gong", V(.44, .44, .24), C(x * .24, .68, -.14), P.brass).CastShadow = true
		if i == 1 then
			local striker = s:child("Striker")
			local rod = s:box("Rod", V(.03, .3, .03), C(0, .62, -.2), P.bare, nil, striker)
			s:mover(striker, rod, "Slide", V(1, 0, 0), .05)
			s:blob("Ball", V(.1, .1, .1), C(0, .78, -.2), P.bare, nil, striker)
		end
	end
	s:rod("Hook", V(.44, .2, -.24), V(.68, .24, -.24), .05, P.bare)
	s:rod("Hook", V(.68, .24, -.32), V(.68, .24, -.14), .04, P.bare)
	local handset = s:child("Receiver")
	local grip = s:post("Grip", .075, .74, C(.68, -.12, -.24), P.black, M.SmoothPlastic, handset)
	-- Lifted, not grabbed: the last half inch is where the hook lets go.
	s:mover(handset, grip, "Slide", V(0, 1, 0), .5)
	s:post("Ear", .16, .16, C(.68, .32, -.27) * A(rad(72), 0, 0), P.black, M.SmoothPlastic, handset)
	s:post("Mouth", .15, .2, C(.68, -.52, -.3) * A(rad(58), 0, 0), P.black, M.SmoothPlastic, handset)
	s:rod("Worn", V(.68, -.22, -.245), V(.68, .06, -.245), .078, shade(P.black, 1.9), M.SmoothPlastic, handset)
	s:grip(handset, C(.68, -.1, -.52), grip, C(.68, -.1, -.33))
	local last = V(.62, -.62, -.24)
	for _, to in {V(.56, -.98, -.2), V(.3, -1.08, -.16), V(.1, -.8, -.14)} do
		s:rod("Cord", last, to, .03, P.coal, M.Fabric)
		last = to
	end
	s:point("Bell", C(0, .66, -.2), print)
	s.model:SetAttribute("Handle", handset:GetAttribute("Handle"))
end

-- A joint that has never held, and the roasting pan somebody put under it.
-- Origin on the wall at floor level. The pan slides out from under the drip.
function Works.DripPan(s: Piece)
	local z = -.98
	s:post("Riser", .11, 5.2, C(-.7, 2.6, -.2), P.iron).CastShadow = true
	s:rod("Branch", V(-.7, 4.1, -.2), V(-.7, 4.1, z), .095, P.iron)
	s:rod("Branch", V(-.7, 4.1, z), V(.0, 4.1, z), .095, P.iron).CastShadow = true
	s:blob("Elbow", V(.3, .3, .3), C(-.7, 4.1, z), P.brass)
	s:rod("Spout", V(0, 4.16, z), V(0, 3.66, z), .095, P.brass)
	s:blob("Elbow", V(.3, .3, .3), C(0, 4.1, z), P.brass)
	-- Somebody's handkerchief, tied round it on day one.
	s:post("Rag", .16, .24, C(0, 3.84, z), P.cream, M.Fabric)
	s:strap("Rag", V(.1, 3.84, z - .1), V(.26, 3.42, z - .16), .16, .03, clock, shade(P.cream, .85), M.Fabric)
	s:roll("Valve", .22, .06, C(-.36, 4.38, z) * A(0, 0, PI / 2), P.oxide)
	s:post("Valve", .04, .3, C(-.36, 4.24, z), P.bare)
	s:blob("Damp", V(2.5, .04, 1.9), C(.1, .015, z), P.coal, M.SmoothPlastic).Transparency = .35
	local pan = s:child("Pan")
	local dish = s:box("Dish", V(1.5, .3, 1.16), C(0, .18, z), shade(P.cream, .8), nil, pan)
	dish.CastShadow = true
	s:mover(pan, dish, "Slide", V(1, 0, 0), 1.35)
	for _, x in sides do
		s:box("Rim", V(.09, .07, 1.28), C(x * .76, .35, z), P.navy, nil, pan)
		s:rod("Lug", V(x * .84, .34, z - .24), V(x * .84, .34, z + .24), .04, P.bare, nil, pan)
	end
	for _, e in sides do s:box("Rim", V(1.6, .07, .09), C(0, .35, z + e * .6), P.navy, nil, pan) end
	local water = s:box("Water", V(1.44, .02, 1.1), C(0, .345, z), Color3.fromRGB(39, 46, 44), M.Glass, pan)
	water.Transparency = .1
	s:grip(pan, C(.5, .6, z - .78), dish, C(.5, .34, z - .6))
	local drop = s:child("Drop")
	local bead = s:blob("Bead", V(.09, .14, .09), C(0, 3.58, z), Color3.fromRGB(170, 184, 178), M.Glass, drop)
	s:mover(drop, bead, "Slide", V(0, -1, 0), 3.2)
	s.model:SetAttribute("Handle", pan:GetAttribute("Handle"))
	s.model:SetAttribute("Strike", s.base * C(0, .36, z))
end

-- Sweep of the pressure needle: 0 is down on the left, 1 is down on the right.
local SWEEP, HOLD, TRIP = 270, {.4, .7}, .85
-- Origin is the front of the machine at the middle of the dial.
function Works.PressureRack(s: Piece)
	s:disc("Bracket", .5, .16, C(0, 0, -.08), P.iron)
	s:disc("Case", .88, .3, C(0, 0, -.27), P.black, M.SmoothPlastic).CastShadow = true
	s:disc("Bezel", .92, .1, C(0, 0, -.41), P.brass)
	s:disc("Face", .8, .03, C(0, 0, -.462), milk, M.SmoothPlastic)
	local print = s:box("Numbers", V(1.6, 1.6, .006), C(0, 0, -.485), milk, M.SmoothPlastic)
	print.Transparency = 1
	local ui = Kit.sheet(print, 160, nil, .8, 60)
	local k = 160
	local function arc(a: number, b: number, r: number, w: number, color: Color3)
		local n = math.ceil((b - a) * 40)
		for i = 0, n - 1 do
			local turn = (a + (b - a) * (i + .5) / n - .5) * SWEEP
			local t = rad(turn)
			Kit.stroke(ui, .8 * k + math.sin(t) * r * k, .8 * k - math.cos(t) * r * k, 2 * PI * r * SWEEP / 360 * (b - a) / n * k * 1.12, w * k, turn, color)
		end
	end
	-- Shape carries it, not colour: a broad black band, and a hatched one.
	arc(HOLD[1], HOLD[2], .66, .2, P.ink)
	arc(TRIP, 1, .66, .2, P.oxide)
	for i = 0, 5 do
		local turn = (TRIP + (1 - TRIP) * (i + .5) / 6 - .5) * SWEEP
		Kit.stroke(ui, .8 * k + math.sin(rad(turn)) * .66 * k, .8 * k - math.cos(rad(turn)) * .66 * k, 4, .2 * k, turn + 34, milk)
	end
	dialface(ui, .53, -SWEEP / 2, SWEEP / 2, 20, 4, .1, P.ink)
	local a = (HOLD[1] + HOLD[2]) / 2 - .5
	Kit.words(ui, "HOLD", 25, milk, Enum.Font.Oswald, V2(.5 + math.sin(rad(a * SWEEP)) * .4125, .5 - math.cos(rad(a * SWEEP)) * .4125), a * SWEEP)
	Kit.words(ui, "RACK\nATM x 10", 17, P.ink, Enum.Font.RobotoCondensed, V2(.5, .82))
	-- A blade as long as a hand, white at the end that matters.
	local needle = s:child("Needle")
	local hub = s:disc("Hub", .1, .06, C(0, 0, -.53), P.brass, nil, needle)
	s:mover(needle, hub, "Spin", clock, rad(SWEEP))
	local rest = C(0, 0, -.52) * A(0, 0, rad(-SWEEP / 2))
	s:box("Blade", V(.055, .72, .03), rest * C(0, .28, 0), P.oxide, M.SmoothPlastic, needle)
	s:box("Tail", V(.12, .2, .03), rest * C(0, -.16, 0), P.oxide, M.SmoothPlastic, needle)
	s:rod("Stem", V(0, -.86, -.27), V(0, -1.05, -.27), .08, P.brass)
	s:rod("Vent", V(.8, .52, -.27), V(1.12, .72, -.27), .06, P.brass)
	s:roll("Relief", .11, .08, C(1.14, .74, -.27) * A(0, 0, rad(32)), P.oxide)
	s.model:SetAttribute("Sweep", rad(SWEEP))
	s.model:SetAttribute("Hold", NumberRange.new(HOLD[1], HOLD[2]))
	s.model:SetAttribute("Trip", TRIP)
	s:point("Steam", C(1.2, .78, -.27), hub)
end

-- Clamped onto the generator's own handwheel, which was never meant to be the
-- way it started. Origin is the wheel's centre, -Z out along its axle.
function Works.Flywheel(s: Piece)
	local rim = s:child("Rim")
	local hub = s:disc("Hub", .2, .16, C(0, 0, -.16), P.iron, nil, rim)
	-- Clockwise as you face it, which is the way it kicks.
	s:mover(rim, hub, "Spin", clock, 2 * PI)
	-- A dozen plates bolted round the casting for weight.
	for i = 0, 11 do
		local third = i % 4 == 0
		local seg = s:box(if third then "Mark" else "Weight", V(.58, .24, if third then .2 else .16),
			A(0, 0, i * PI / 6) * C(0, .98, 0), if third then P.bone else P.iron, if third then M.SmoothPlastic else M.Metal, rim)
		seg.CastShadow = not third
		if third then
			-- Painted thirds. One, two and three strokes, as a tally.
			local ui = Kit.sheet(seg, 80)
			for n = 0, i / 4 do Kit.stroke(ui, 21.6 + (n - i / 8) * 9, 9.6, 4, 17, 0, P.oxide) end
		end
	end
	-- Three turned grips, taped where the varnish has gone.
	for i = 0, 2 do
		local at = A(0, 0, rad(60 + i * 120)) * C(0, .98, 0)
		s:disc("Collar", .13, .1, at * C(0, 0, -.12), P.bare, nil, rim)
		local peg = s:disc("Peg", .085, .56, at * C(0, 0, -.42), P.walnut, M.Wood, rim)
		s:disc("Tape", .1, .26, at * C(0, 0, -.4), P.tape, M.Fabric, rim)
		peg.CastShadow = true
		if i == 1 then s:grip(rim, at * C(0, 0, -.62), peg, at * C(0, 0, -.42)) end
	end
	rim:SetAttribute("Handle", s.base * C(0, 0, -.72))
	-- A row of three flags over the wheel. One drops for each third it keeps.
	for _, x in sides do s:box("Stay", V(.08, .46, .06), C(x * .7, 1.06, .33), P.iron) end
	s:box("Rail", V(1.5, .09, .1), C(0, 1.26, .3), P.brass)
	for i = 1, 3 do
		local flag = s:child("Flag" .. i)
		local x = (2 - i) * .48
		local pin = s:roll("Pin", .035, .42, C(x, 1.26, .23), P.brass, nil, flag)
		s:mover(flag, pin, "Spin", V(-1, 0, 0), rad(172))
		s:plate("Tab", V(.4, .4, .03), C(x, 1.5, .23), string.rep("I", i), .28, P.bone, P.oxide, Enum.Font.Oswald, flag)
	end
	-- Fixed pointer, bent round from the side of the column.
	s:strap("Pointer", V(.98, 0, .5), V(1.24, 0, .12), .12, .05, V(1, 0, .7), P.brass)
	s:strap("Pointer", V(1.24, 0, .13), V(1.13, 0, -.12), .12, .05, V(1, 0, 0), P.brass)
	s.model:SetAttribute("Handle", rim:GetAttribute("Handle"))
end

-- A cast handwheel on the cafeteria return, over the old index knob. Origin is
-- the end of its spindle.
function Works.VaneWheel(s: Piece)
	local wheel = s:child("Wheel")
	local hub = s:disc("Hub", .17, .3, C(0, 0, -.13), P.iron, nil, wheel)
	s:mover(wheel, hub, "Spin", clock, 2 * PI)
	for i = 0, 11 do
		s:box("Rim", V(.39, .13, .13), A(0, 0, i * PI / 6) * C(0, .7, -.2), if i == 0 then P.bone else shade(P.oxide, if i % 2 == 0 then 1 else .86), nil, wheel).CastShadow = i % 3 == 0
	end
	for i = 0, 1 do s:box("Spoke", V(1.36, .12, .07), C(0, 0, -.18) * A(0, 0, i * PI / 2 + PI / 4), shade(P.oxide, .75), nil, wheel) end
	local peg = s:disc("Peg", .075, .34, A(0, 0, rad(-58)) * C(0, .7, -.42), P.black, M.SmoothPlastic, wheel)
	s:box("Wear", V(.3, .14, .135), A(0, 0, rad(-60)) * C(0, .702, -.2), P.bare, nil, wheel)
	s:grip(wheel, C(0, 0, -.62), peg, A(0, 0, rad(-58)) * C(0, .7, -.42))
	s.model:SetAttribute("Handle", wheel:GetAttribute("Handle"))
end

return table.freeze(Works)
