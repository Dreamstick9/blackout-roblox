--!strict
-- The heavy things: the cage in the Main Hall, the winch that drops its gate,
-- the chain that taps in the bay, and what it has built to sleep in.
local Kit = require(script.Parent.NightShellKit)
local Yard = {}
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local V2 = Vector2.new
local M = Enum.Material
local PI, rad = math.pi, math.rad
local P, shade = Kit.paint, Kit.shade
type Piece = Kit.Piece
local sides = {-1, 1}
local up = Vector3.yAxis

-- Expanded steel, drawn on both faces of a panel nobody can see. Each strand
-- is cut to the panel, so nothing has to be clipped and nothing overhangs.
local PITCH, STRAND = .5, .052
local function lattice(p: Part, face: Enum.NormalId, w: number, h: number, color: Color3)
	local ui = Kit.sheet(p, 40, face, 1, 90)
	local k = ui.PixelsPerStud
	local n = math.ceil((w + h) / PITCH)
	for i = 1, n - 1 do
		local c = i * (w + h) / n
		-- The strand x + y = c inside the panel, and its mirror image.
		local x0, x1 = math.max(0, c - h), math.min(w, c)
		local long = (x1 - x0) * math.sqrt(2)
		if long < .2 then continue end
		local x, y = (x0 + x1) / 2, c - (x0 + x1) / 2
		Kit.stroke(ui, x * k, y * k, long * k, STRAND * k, -45, color)
		Kit.stroke(ui, (w - x) * k, y * k, long * k, STRAND * k, 45, shade(color, .78))
	end
end

local HX, HZ, H = 5, 4.8, 11.1
local GATE, LIFT = 2.5, 4.8      -- Half the gateway, and its clear height.
local CROWN = 7                  -- Nothing solid over it lower than this.
function Yard.Cage(s: Piece)
	local steel, dark = Color3.fromRGB(78, 82, 78), P.iron
	-- A wall is one unseen slab that stops legs, bodies and hands. Sound and
	-- the thing's own attention go through it, so it is marked as glass is.
	local function wall(name: string, size: Vector3, cf: CFrame, inner: Enum.NormalId, outer: Enum.NormalId?)
		local p = s:hull(name, size, cf)
		p:SetAttribute("SightGlass", true)
		local w = if size.X > size.Z then size.X else size.Z
		lattice(p, inner, w, size.Y, dark)
		if outer then lattice(p, outer, w, size.Y, steel) end
		return p
	end
	local f, b, l, r = Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right
	local rise = H / 2
	wall("Back wall", V(9.8, H - .2, .14), C(0, rise, HZ - .17), f, b)
	wall("West wall", V(.14, H - .2, 9.2), C(HX - .17, rise, 0), l, r)
	wall("East wall", V(.14, H - .2, 6.6), C(-HX + .17, rise, -1.4), r, l)
	-- 2.3 studs of nothing, and then only the corner.
	s:hull("East corner", V(.3, H - .2, .55), C(-HX + .17, rise, 4.475)):SetAttribute("SightGlass", true)
	wall("Front west", V(2.1, H - .2, .14), C(3.78, rise, -HZ + .17), b, f)
	wall("Front east", V(2.1, H - .2, .14), C(-3.78, rise, -HZ + .17), b, f)
	-- A body in the engine is 5.1 high at the crown, and a tall one 6.6. The mesh over the
	-- gateway hangs at 4.9 and gives way to them. What stops anybody begins above their heads.
	local over = wall("Over gate", V(5, H - LIFT - .1, .14), C(0, (H + LIFT + .1) / 2, -HZ + .17), f)
	over.CanCollide, over.CanQuery = false, false
	s:hull("Over head", V(5, H - CROWN - .1, .14), C(0, (H + CROWN + .1) / 2, -HZ + .17)):SetAttribute("SightGlass", true)
	local roof = s:box("Roof", V(9.8, .1, 9.4), C(0, H - .06, 0), dark)
	roof.Transparency = 1
	lattice(roof, Enum.NormalId.Bottom, 9.8, 9.4, dark)
	-- Turned on when the gate lands and off when it goes up again.
	local stop = s:hull("Barrier", V(5, LIFT, .3), C(0, LIFT / 2, -HZ + .3))
	stop.CanCollide, stop.CanQuery = false, false
	stop:SetAttribute("SightGlass", true)

	local function beam(name: string, a: Vector3, c: Vector3, size: number, color: Color3, casts: boolean?)
		local along = c - a
		local n = if math.abs(along.Y) > .1 then Vector3.zAxis else up
		s:strap(name, a, c, size, size, n, color).CastShadow = casts == true
	end
	-- Corner angle, gate guides, and one more post where the gap starts.
	for _, at in {V(HX - .16, 0, HZ - .16), V(HX - .16, 0, -HZ + .16), V(-HX + .16, 0, HZ - .16), V(-HX + .16, 0, -HZ + .16)} do
		beam("Post", at, at + up * H, .32, steel, true)
	end
	for _, x in sides do beam("Guide", V(x * (GATE + .19), 0, -HZ + .22), V(x * (GATE + .19), H, -HZ + .22), .36, dark, true) end
	beam("Post", V(-HX + .16, 0, 1.72), V(-HX + .16, H, 1.72), .32, steel, true)
	for _, y in {H - .16, 4.98} do
		beam("Girt", V(-HX, y, HZ - .14), V(HX, y, HZ - .14), .28, steel)
		beam("Girt", V(HX - .14, y, -HZ), V(HX - .14, y, HZ), .28, steel)
		beam("Girt", V(-HX + .14, y, -HZ), V(-HX + .14, y, if y > 5 then HZ else 1.8), .28, steel)
		beam("Lintel", V(-HX, y, -HZ + .1), V(HX, y, -HZ + .1), .26, steel, y > 5)
	end
	for _, z in {-1.6, 1.6} do beam("Joist", V(-HX, H - .16, z), V(HX, H - .16, z), .22, dark) end
	-- Flat bar over the mesh. Two of them have been leaned on from inside.
	local function bar(a: Vector3, c: Vector3, normal: Vector3, bulge: number?)
		if not bulge then s:strap("Bar", a, c, .2, .07, normal, steel) return end
		local mid = a:Lerp(c, .3 + s:pick(math.round(a.X * 7 + a.Z * 13) % 90, 5) * .03) + normal * bulge
		s:strap("Bar", a, mid, .2, .07, normal, steel)
		s:strap("Bar", mid, c, .2, .07, normal, shade(steel, 1.15))
	end
	for i, x in {-2.9, -.9, 1.1, 3.1} do bar(V(x, 0, HZ), V(x, H, HZ), Vector3.zAxis, if i == 3 then .16 else nil) end
	for i, z in {-3, -1, 1, 3} do bar(V(HX, 0, z), V(HX, H, z), Vector3.xAxis, if i == 2 then .5 elseif i == 3 then .34 else nil) end
	for i, z in {-4, -.7, .5} do bar(V(-HX, 0, z), V(-HX, H, z), -Vector3.xAxis, if i == 3 then .42 else nil) end
	for i, x in {-3.75, 3.75} do bar(V(x, 0, -HZ - .02), V(x, H, -HZ - .02), -Vector3.zAxis, if i == 2 then .3 else nil) end

	-- Kick plates and patches. What is inside is only ever seen in pieces.
	local function sheet(size: Vector3, cf: CFrame, color: Color3, salt: number)
		local p = s:box("Patch", size, cf, color)
		p.CastShadow = true
		local ui = Kit.sheet(p, 40, nil, nil, 60)
		s:wear(ui, salt, 16, V2(0, size.Y * .4), V2(size.X, .5), .7, .1, 0, 4, P.rust, .6)
		for i = 1, 5 do
			s:wear(ui, salt + i, 2, V2((s:pick(salt + i, 9) - 4) / 10 * size.X, (s:pick(salt * i, 7) - 3) / 9 * size.Y), V2(.3, .3), 1, .022, 40 + i * 21, 8, P.bare, .7)
		end
		for _, x in sides do for _, y in sides do
			Kit.stroke(ui, (.5 + x * .46) * size.X * 40, (.5 + y * .42) * size.Y * 40, 5, 5, 45, P.bare, .2)
		end end
	end
	local west, back, east = A(0, -PI / 2, 0), A(0, PI, 0), A(0, PI / 2, 0)
	sheet(V(4.4, 2.1, .06), C(HX + .02, 1.1, 1.7) * west, P.sage, 21)
	sheet(V(2.6, 1.7, .06), C(HX + .03, 5.7, -2.6) * west * A(0, 0, rad(4)), P.zinc, 27)
	sheet(V(4.8, 1.9, .06), C(-1.9, 1, HZ + .02) * back, P.olive, 33)
	sheet(V(1.9, 1.7, .06), C(3.74, .9, -HZ - .05), P.sage, 39)
	sheet(V(1.9, 2.2, .06), C(-3.76, 5.9, -HZ - .05) * A(0, 0, rad(-3)), Color3.fromRGB(88, 60, 48), 45)
	s:plate("Notice", V(1.7, .9, .05), C(-3.74, 3.55, -HZ - .1) * A(0, 0, rad(-2)), "NOTHING LIVE\nLEFT OVERNIGHT", .19, P.bone, P.oxide, Enum.Font.Oswald)

	-- A proper door, properly chained. The way in is the corner beside it.
	local door = C(-HX - .06, 0, -2.35) * east
	for _, x in sides do s:box("Door stile", V(.2, 6.5, .14), door * C(x * 1.2, 3.25, 0), dark) end
	for _, y in {.2, 3.3, 6.4} do s:box("Door rail", V(2.6, .22, .13), door * C(0, y, 0), dark) end
	s:rod("Chain", door * V(-1.5, 3.62, -.16), door * V(-.8, 3.5, -.2), .055, P.bare)
	s:rod("Chain", door * V(-1.5, 3.36, -.16), door * V(-.8, 3.42, -.2), .055, shade(P.bare, .7))
	s:box("Padlock", V(.42, .46, .2), door * C(-1.12, 3.24, -.27) * A(0, 0, rad(6)), P.brass)
	s:rod("Shackle", door * V(-1.12, 3.46, -.27), door * V(-1.1, 3.66, -.25), .13, P.bare)
	-- The corner of the mesh has been torn down and folded back on itself.
	s:strap("Torn", V(-HX - .02, 0, 1.95), V(-HX - .5, 3.4, 1.62), .13, .06, -Vector3.xAxis, shade(steel, 1.2))
	s:strap("Torn", V(-HX, 0, 4.12), V(-HX - .42, 2.7, 4.42), .13, .06, -Vector3.xAxis, shade(steel, 1.2))
	s:strap("Torn", V(-HX, H, 4.1), V(-HX - .28, 6.9, 3.72), .13, .06, -Vector3.xAxis, shade(steel, 1.1))

	-- The floor inside is scored down to white metal, mostly toward the gate.
	local deck = s:box("Deck", V(9.3, .05, 8.9), C(0, .03, .05), Color3.fromRGB(58, 60, 56), M.Metal)
	local ui = Kit.sheet(deck, 32, Enum.NormalId.Top, 1, 46)
	for n = 1, 9 do
		local at = V2((s:pick(60 + n, 61) - 30) / 10, (s:pick(80 + n, 61) - 34) / 10)
		local turn = 90 + s:pick(100 + n, 70) - 35
		-- Four at a time, a hand apart and never quite parallel.
		for finger = 0, 3 do
			local long = (1.1 + s:pick(120 + n * 4 + finger, 9) * .16) * 32
			Kit.stroke(ui, (4.65 + at.X + finger * .19) * 32, (4.45 + at.Y + finger * .07) * 32, long, 2.6 - finger * .3, turn + finger * 2.5, P.bare, .3 + finger * .08)
		end
	end
	s:wear(ui, 51, 22, V2(0, .6), V2(5.6, 5), 2.6, .5, 20, 90, P.coal, .8)
	for _, x in sides do s:box("Sill", V(2.3, .16, .3), C(x * 3.8, .08, -HZ + .16), dark) end
	s:box("Sill", V(9.6, .16, .24), C(0, .08, HZ - .14), dark)
	s:box("Strike", V(4.9, .06, .42), C(0, .03, -HZ + .3), P.bare)

	-- The gate rides inside the guides and hangs its teeth over your head.
	local gate = s:child("Gate")
	local g = -HZ + .3
	local foot = s:box("Foot", V(4.94, .3, .22), C(0, .5, g), P.bare, nil, gate)
	foot.CastShadow = true
	s:mover(gate, foot, "Slide", up, LIFT)
	s:box("Head", V(4.94, .24, .2), C(0, LIFT - .16, g), dark, nil, gate).CastShadow = true
	s:box("Belt", V(4.94, .2, .16), C(0, 2.6, g), dark, nil, gate)
	for i = 0, 6 do
		local tine = s:box("Tine", V(.15, LIFT - .1, .15), C((i - 3) * .77, LIFT / 2 + .02, g) * A(0, PI / 4, 0), if i % 3 == 1 then shade(steel, 1.2) else steel, nil, gate)
		tine.CastShadow = i % 2 == 0
	end
	local web = s:box("Web", V(4.9, 3.9, .04), C(0, 2.6, g), dark, nil, gate)
	web.Transparency = 1
	lattice(web, f, 4.9, 3.9, steel)
	lattice(web, b, 4.9, 3.9, dark)
	gate:SetAttribute("Clear", LIFT)
	-- Two blocks turn the chain off the gate and out toward the winch.
	s:disc("Sheave", .32, .16, C(0, H - .1, g - .26), P.brass)
	s:disc("Sheave", .32, .16, C(HX - .5, H - .1, g - .26), P.brass)
	s:rod("Lead", V(0, H + .16, g - .26), V(HX - .5, H + .16, g - .26), .055, P.bare)

	s.model:SetAttribute("Gate", s.base * C(0, 0, g))
	s.model:SetAttribute("Lead", s.base * C(HX - .3, H + .1, g - .26))
	s.model:SetAttribute("Bait", s.base * C(0, .06, HZ - 1.3))
	s.model:SetAttribute("Gap", s.base * C(-HX, 0, 3.05) * A(0, PI / 2, 0))
	s.model:SetAttribute("Room", V(7.2, H, 6.6))
end

-- Facing the operator: drum across the frame, crank at their right hand, pin
-- at the front where it can be snatched, hand chain at their left.
function Yard.Winch(s: Piece)
	local coat = P.ochre
	s:hull("Hull", V(1.5, 2.9, 1.3), C(.06, 1.45, .2))
	s:box("Bed", V(2.16, .16, 1.96), C(0, .08, 0), P.coal).CastShadow = true
	-- Two A frames in channel, which is why it has never moved.
	for _, x in sides do
		for _, z in sides do
			s:strap("Leg", V(x * .72, .12, z * .82 + .06), V(x * .66, 3.16, z * .13 + .1), .24, .14, Vector3.xAxis, if x == 1 then coat else shade(coat, .82)).CastShadow = true
		end
		s:box("Bearing", V(.22, .5, .56), C(x * .66, 2.6, .1), P.iron).CastShadow = true
	end
	s:rod("Tie", V(-.72, .9, -.52), V(.72, .9, -.52), .06, P.iron)
	s:box("Crown", V(1.56, .13, .5), C(0, 3.2, .1), coat)
	local card = s:plate("Card", V(1.1, .62, .04), C(-.02, 3.52, .1), "GATE\nPIN  -  DROP", .17, P.bone, P.ink, Enum.Font.Oswald)
	card.CastShadow = false

	local shaft = C(0, 2.6, .1)
	local drum = s:child("Drum")
	local core = s:roll("Core", .33, 1.06, shaft, P.iron, nil, drum)
	core.CastShadow = true
	-- Positive winds the gate up: the top of the drum comes toward you.
	s:mover(drum, core, "Spin", V(-1, 0, 0), 2 * PI)
	for i = 0, 3 do s:roll("Wrap", .43 - i % 2 * .03, .15, shaft * C(.3 - i * .17, 0, 0), if i % 2 == 0 then P.bare else shade(P.bare, .6), nil, drum) end
	s:roll("Flange", .56, .06, shaft * C(.48, 0, 0), P.zinc, nil, drum)
	-- Twelve teeth, three plates.
	for i = 0, 2 do s:box("Ratchet", V(.12, .86, .86), shaft * C(-.45, 0, 0) * A(i * PI / 6, 0, 0), if i == 0 then P.bare else shade(P.bare, .75), nil, drum) end
	s:roll("Shaft", .1, .5, shaft * C(-.84, 0, 0), P.bare, nil, drum)
	s:box("Crank", V(.09, .92, .17), shaft * C(-.93, -.36, 0), P.iron, nil, drum)
	local handle = s:disc("Handle", .085, .56, shaft * C(-.93, -.74, -.32), P.walnut, M.Wood, drum)
	s:grip(drum, shaft * C(-.93, -.74, -.78), handle, shaft * C(-.93, -.74, -.4))

	local pawl = s:child("Pawl")
	local pivot = s:roll("Pivot", .09, .34, C(-.45, 3.02, -.26), P.brass, nil, pawl)
	s:mover(pawl, pivot, "Spin", V(1, 0, 0), .5)
	s:strap("Finger", V(-.45, 3.04, -.3), V(-.45, 2.78, -.42), .13, .16, Vector3.xAxis, P.bare, nil, pawl)

	-- One pin holds all of it. It has a ring on it the size of a fist.
	s:box("Lug", V(.34, .46, .2), C(.02, 2.92, -.5), P.iron)
	local pin = s:child("Pin")
	local stem = s:disc("Stem", .06, .74, C(.02, 2.95, -.52), P.bare, nil, pin)
	s:mover(pin, stem, "Slide", V(0, 0, -1), .62)
	for i = 0, 5 do
		local at = C(.02, 2.76, -.92) * A(0, 0, i * PI / 3) * C(0, .19, 0)
		s:box("Ring", V(.23, .07, .07), at, P.oxide, nil, pin)
	end
	s:grip(pin, C(.02, 2.76, -1.12), stem, C(.02, 2.6, -.92))
	s:rod("Tether", V(.3, 2.66, -.34), V(.06, 2.88, -.6), .018, P.zinc)

	-- Hauled hand over hand. Two links down and it looks as it did before.
	local chain = s:child("Chain")
	local top, foot = V(.5, 2.5, -.44), V(.5, .62, -.6)
	local ring = s:box("Clasp", V(.2, .16, .12), C(.5, 1.62, -.53), P.bare, nil, chain)
	s:mover(chain, ring, "Slide", V(0, -1, 0), 1)
	local n = s:links(top, foot, .235, .17, P.bare, chain)
	chain:SetAttribute("Pitch", (foot - top).Magnitude / n * 2)
	s:grip(chain, C(.5, 1.95, -.86), ring, C(.5, 1.95, -.52))
	s.model:SetAttribute("Lead", s.base * C(.2, 3.02, .1))
	s.model:SetAttribute("Handle", pin:GetAttribute("Handle"))
end

-- A drop chain with a hook on it, a hand's width from a steel upright, in a
-- draught. Origin on the wall behind it at floor level.
function Yard.LooseChain(s: Piece)
	local top, z = 7.4, -.5
	for _, at in {-.05, -.78} do s:box("Flange", V(.42, 6.6, .09), C(.86, 3.3, at), P.ochre).CastShadow = true end
	s:box("Stanchion", V(.12, 6.6, .66), C(.86, 3.3, -.42), shade(P.ochre, .7))
	-- Where it has been hitting, the paint is gone.
	local ui = Kit.sheet(s:box("Struck", V(.43, 1.2, .1), C(.86, 2.45, -.78), shade(P.bare, .9)), 60)
	s:wear(ui, 8, 20, V2(0, 0), V2(.42, 1.2), .3, .06, 80, 30, P.rust, .55)
	s:box("Pad", V(.8, .8, .2), C(0, top, .03), P.iron)
	s:box("Arm", V(.18, .24, .62), C(0, top, -.35), P.iron).CastShadow = true
	local swing = s:child("Swing")
	local eye = s:disc("Eye", .14, .2, C(0, top - .16, z), P.brass, nil, swing)
	-- Positive throws the hook against the upright.
	s:mover(swing, eye, "Spin", V(0, 0, 1), .105)
	s:links(V(0, top - .26, z), V(0, 2.95, z), .3, .21, P.zinc, swing)
	s:box("Block", V(.36, .52, .28), C(0, 2.68, z), P.oxide, nil, swing).CastShadow = true
	s:rod("Hook", V(0, 2.44, z), V(0, 2.04, z), .075, P.bare, nil, swing)
	s:rod("Hook", V(0, 2.06, z), V(.24, 1.92, z), .075, P.bare, nil, swing)
	local tip = s:rod("Hook", V(.24, 1.92, z), V(.36, 2.14, z), .065, P.bare, nil, swing)
	s:grip(swing, C(0, 2.68, -.96), tip, C(0, 2.68, -.66))
	-- The ring it should have been hung on.
	s:box("Keep pad", V(.34, .5, .06), C(-.86, 2.5, -.03), P.iron)
	s:rod("Keeper", V(-.86, 2.45, -.05), V(-.86, 2.36, -.38), .055, P.bare)
	s:rod("Keeper", V(-.86, 2.36, -.36), V(-.86, 2.64, -.46), .055, P.bare)
	s.model:SetAttribute("Keeper", s.base * C(-.86, 2.45, -.5))
	s.model:SetAttribute("Strike", s.base * C(.62, 2.6, z))
	s.model:SetAttribute("Handle", swing:GetAttribute("Handle"))
end

-- What it sleeps in. Everything here belonged to somebody on the day shift. It
-- has kept their clothes together, and it has put their hats in a row with the
-- right pass in front of each. Origin at the middle of the hollow. The row, and
-- the way most people come in, is toward -Z. Nothing here stops a leg.
function Yard.Nest(s: Piece)
	local felt, glass, dirt = Color3.fromRGB(83, 80, 70), Color3.fromRGB(134, 117, 74), Color3.fromRGB(26, 23, 20)
	local moss, faded = Color3.fromRGB(66, 71, 52), Color3.fromRGB(62, 69, 80)
	-- Blankets trodden flat, and the shape that trod them: on its side, knees
	-- up, head tucked. It would not fit in a bed.
	s:box("Blanket", V(5.28, .1, 3.96), C(.05, .06, .05) * A(0, rad(7), 0), felt, M.Fabric)
	s:box("Blanket", V(3.96, .1, 3.12), C(-.4, .1, .2) * A(0, rad(-13), 0), moss, M.Fabric)
	for _, row in {{V(2.6, .12, 1.15), -.25, .22, 4}, {V(1, .12, .85), -1.68, -.1, 30}, {V(1.9, .12, .7), .9, -.05, -34}} do
		s:blob("Hollow", row[1], C(row[2], .15, row[3]) * A(0, rad(row[4]), 0), dirt, M.Fabric)
	end

	-- Bedding, folded or rolled, and lagging, jammed in end to end as a wall.
	local wall: {any} = {
		{6, 2.35, .4, 1.9, felt}, {-44, 2.6, .52, 1.6, shade(faded, .8)}, {-88, 2.65, .44, 1.8, moss}, {-134, 2.6, .4, 1.5, felt},
		{134, 2.6, .56, 1.5, moss}, {88, 2.7, .42, 1.8, shade(felt, 1.15)}, {48, 2.6, .6, 1.6, shade(felt, .8)},
	}
	for i, row in wall do
		local at = A(0, rad(row[1]), 0) * C(0, 0, 1.2 * row[2] * (1 - .16 * math.abs(math.cos(rad(row[1])))))
			* A(0, rad(s:pick(i + 9, 17) - 8), rad(s:pick(i + 20, 9) - 4))
		local p = if i % 3 == 1 then s:roll("Roll", row[3], row[4], at * C(0, row[3] * .8, 0), row[5], M.Fabric)
			else s:box("Folded", V(row[4], row[3], .95), at * C(0, row[3] / 2 + .02, 0) * A(rad(s:pick(i + 30, 15) - 4), 0, 0), row[5], M.Fabric)
		p.CastShadow = i % 2 == 1
	end
	-- Batts of insulation torn off a duct and folded over the top.
	s:box("Lagging", V(1.9, .26, 1.1), C(2.5, .78, .7) * A(rad(10), rad(78), rad(-9)), glass, M.Fabric).CastShadow = true
	s:box("Lagging", V(1.4, .2, .9), C(-2.45, .66, .9) * A(rad(-12), rad(-64), rad(7)), shade(glass, .8), M.Fabric)
	local last = V(-2.2, .76, 1.5)
	for _, to in {V(-1.1, .88, 2.1), V(.4, .84, 2.3), V(1.6, .7, 1.95)} do
		s:rod("Hose", last, to, .075, P.coal, M.Rubber)
		last = to
	end

	-- Coveralls, still done up. Two of them lie either side of the hollow the
	-- way people lie, each with an arm put over whoever is in between.
	local function worn(at: CFrame, color: Color3, over: number, knees: number, name: string)
		local back = s:box("Coverall", V(1.06, .16, 1.42), at, color, M.Fabric)
		local ui = Kit.sheet(back, 60, Enum.NormalId.Top, 1, 40)
		for _, y in {.16, .3} do Kit.stroke(ui, 32, (.5 + y) * 85, 64, 5, 0, P.bone, .3) end
		Kit.words(ui, name, 13, P.bone, Enum.Font.SpecialElite, V2(.5, .3)).TextTransparency = .2
		s:wear(ui, 12, 9, V2(.1, .1), V2(.9, 1.2), .3, .2, 0, 90, dirt, .75)
		for _, x in sides do
			local hip = at * C(x * .26, -.02, .6) * A(0, rad(knees + x * 5), 0)
			s:box("Leg", V(.46, .12, 1.75), hip * C(0, 0, .86), shade(color, .86 + x * .05), M.Fabric)
			local arm = if x * over > 0 then over else -x * -24
			s:box("Sleeve", V(.34, .12, 1.35), at * C(x * .4, .05, -.5) * A(0, rad(arm), 0) * C(0, .02, .62), shade(color, 1.06), M.Fabric)
		end
	end
	worn(C(-.75, .22, 1.18) * A(rad(-2), rad(84), rad(-3)), Color3.fromRGB(118, 74, 45), 78, -9, "REYES")
	worn(C(-.55, .24, -1.12) * A(rad(2), rad(97), rad(3)), shade(faded, 1.1), -74, 8, "DEE")
	-- The third has been pulled up over the wall like a cover.
	worn(C(1.85, .74, -.7) * A(rad(5), rad(163), rad(-21)), Color3.fromRGB(106, 63, 38), 20, -6, "HOLLIS")

	-- Four hats for five people. Marsh's place is empty. Every one is square to the next.
	local crew = {"Hollis", "Dee", "Marsh", "Reyes", "Pike"}
	local hands: {[string]: Enum.Font} = {Marsh=Enum.Font.PermanentMarker, Dee=Enum.Font.SpecialElite, Hollis=Enum.Font.PatrickHand, Reyes=Enum.Font.IndieFlower, Pike=Enum.Font.Bangers}
	for i, name in crew do
		local x = (3 - i) * 1.02
		if i ~= 3 then
			s:blob("Hat", V(.72, .74, .86), C(x, .04, -2.58), if i == 2 then P.ochre else P.cream, M.SmoothPlastic).CastShadow = true
			local brim = s:blob("Brim", V(.86, .09, 1.1), C(x, .06, -2.64), if i == 2 then shade(P.ochre, .8) else shade(P.cream, .8), M.SmoothPlastic)
			Kit.words(Kit.sheet(brim, 150, Enum.NormalId.Top), name, 18, P.ink, hands[name], V2(.5, .14))
		end
		s:plate("Pass", V(.44, .56, .02), C(x, .03, -3.36) * A(-PI / 2, 0, 0) * A(0, PI, 0) * A(0, 0, PI), name, .085, P.bone, P.ink, hands[name])
	end

	-- Where a sleeper's root, its ear and its wrist go. The wrist lies out over the near rim.
	s.model:SetAttribute("Hollow", s.base * C(-.1, .2, .3) * A(0, rad(6), 0))
	s.model:SetAttribute("Ear", s.base * C(-1.62, .75, -.4))
	s.model:SetAttribute("Wrist", s.base * C(.35, .7, -1.75))
	s.model:SetAttribute("Handle", s.base * C(.35, .95, -1.95))
	s.model:SetAttribute("Radius", 3.72)
end

return table.freeze(Yard)
