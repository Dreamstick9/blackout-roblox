--!strict
-- The floor it stops at. Nobody has been down here for a long time and nobody was
-- told there was one. An inch of water, two lanes round a block of concrete, and at
-- the far end of it the one lever that lets the lift go.
--
-- The walls are where ClimbRules.Out and Back say, half a lane to either side of them.
-- Things to run round stand against a wall and come out from it no further than leaves
-- five clear studs, and a stride and a half from the middle. Everything is a step apart
-- or it touches: there is nowhere in here to be stuck.
local Kit = require(script.Parent.NightShellKit)
local Rules = require(game:GetService("ReplicatedStorage").Blackout.ClimbRules)
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local RGB = Color3.fromRGB
local M = Enum.Material
local PI, rad = math.pi, math.rad
local P, shade = Kit.paint, Kit.shade
local sides = {-1, 1}
local up, back = Vector3.yAxis, A(0, PI, 0)

local wash, block, paint, slab = RGB(92, 97, 90), RGB(76, 80, 77), RGB(58, 72, 66), RGB(56, 60, 58)
local steel, black, yellow, hot = RGB(98, 108, 107), RGB(27, 31, 32), RGB(158, 112, 44), RGB(226, 36, 22)
local pit = RGB(8, 9, 10)

return function(s: any, set: any): Model
	local front = s:child("Halt")
	local function solid(name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): Part
		return s:solid(name, size, cf, color, material or M.Concrete, front)
	end
	local function box(name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, into: Instance?): Part
		return s:box(name, size, cf, color, material, into or front)
	end
	-- From one place to another along the foot of it. The face is on that line, and the
	-- rest of it is to the right of anybody walking along there.
	local HIGH = 9.4
	local function wall(ax: number, az: number, bx: number, bz: number, tall: number?)
		local a, b = V(ax, 0, az), V(bx, 0, bz)
		local way = (b - a).Unit
		local out = way:Cross(up)
		local h = tall or HIGH
		local long = (b - a).Magnitude
		local at = CFrame.fromMatrix((a + b) / 2, way, up, out)
		solid("Wall", V(long, h + .6, 1.2), at * C(0, h / 2 - .3, .6), wash)
		-- Painted to the shoulder, and a line where the water has stood.
		box("Dado", V(long, 3.4, .05), at * C(0, 1.7, -.02), paint, M.SmoothPlastic)
		box("Tide", V(long, .2, .06), at * C(0, 1.06 + (s:pick(math.round(math.abs(ax * 3 + az)), 5) - 2) * .05, -.03), P.rust, M.SmoothPlastic)
	end
	-- The same on the other side of the middle, walked the other way.
	local function both(ax: number, az: number, bx: number, bz: number, tall: number?)
		wall(ax, az, bx, bz, tall)
		wall(-bx, bz, -ax, az, tall)
	end

	-- The ground, the lids and the block in the middle ----------------------------------------
	solid("Floor", V(53, 1, 97.8), C(0, -.5, -49.16), slab)
	local sheet = box("Water", V(50, .02, 93.4), C(0, .055, -47.3), RGB(20, 27, 27), M.Glass)
	sheet.Transparency, sheet.Reflectance = .42, .12
	solid("Lid", V(41, .8, 16.2), C(0, 12.3, -8.4), black)
	solid("Lid", V(53, .8, 82), C(0, 9.6, -56.9), black)
	solid("Drop", V(41, 3.2, .8), C(0, 10.8, -16.2), block)
	solid("Block", V(22, HIGH, 37.66), C(0, HIGH / 2, -34.83), block)
	solid("Block", V(34, HIGH, 26.34), C(0, HIGH / 2, -66.83), block)
	both(-11, -47.66, -17, -53.66)

	-- Round the outside -------------------------------------------------------------------------
	for _, x in sides do
		solid("Wall", V(9.8, 12, 1), C(x * 15.3, 6, -.85), wash)
		box("Dado", V(8.6, 3.4, .05), C(x * 14.7, 1.7, -1.37), paint, M.SmoothPlastic)
	end
	both(-19, -16, -19, -1.35, 12)
	both(-19, -44.34, -19, -16)
	both(-25, -50.34, -19, -44.34)
	wall(-25, -54, -25, -50.34)
	wall(-25, -94, -25, -62)
	wall(25, -50.34, 25, -94)
	wall(-2.4, -94, -25, -94)
	wall(25, -94, 2.4, -94)
	-- Outside corners, where two faces meet and their backs do not.
	for _, x in sides do
		solid("Quoin", V(1.6, 10, 1.6), C(x * 25.8, 4.4, -50) * A(0, PI / 8, 0), block)
		solid("Quoin", V(1.6, 10, 1.6), C(x * 25.8, 4.4, -94.8), block)
		solid("Quoin", V(1.4, 12.6, 1.4), C(x * 19.7, 5.9, -.6), block)
	end

	-- Where it comes in ---------------------------------------------------------------------------
	local hole = Rules.Burst.Z
	-- A leg is stopped here before and after. It is not a leg.
	local stop = s:hull("Breach", V(1, HIGH, 8.2), C(-25.6, HIGH / 2, hole), front)
	stop:SetAttribute("SightGlass", true)
	solid("Lintel", V(1.2, 1.4, 8), C(-25.6, 8.9, hole), wash)
	for _, z in sides do box("Recess", V(6, 9, .3), C(-29.2, 4.4, hole + z * 4.15), pit, M.SmoothPlastic) end
	box("Recess", V(.3, 9, 8.6), C(-32.1, 4.4, hole), pit, M.SmoothPlastic)
	for _, y in {-.2, 8.35} do box("Recess", V(6, .3, 8.6), C(-29.2, y, hole), pit, M.SmoothPlastic) end
	s:rod("Dead main", V(-28.6, 5.6, hole - 4), V(-28.2, 4.9, hole + 4), .34, P.rust, nil, front)
	local whole = s:child("WallWhole", front)
	box("Infill", V(.9, 8.2, 8), C(-25.45, 4.1, hole), RGB(104, 104, 96), M.Brick, whole)
	box("Infill dado", V(.05, 3.4, 8), C(-24.98, 1.7, hole), shade(paint, .92), M.SmoothPlastic, whole)
	-- Somebody bricked it up in a hurry. It has been at the other side before.
	for i = 0, 3 do s:strap("Crack", V(-24.95, 2.2 + i * 1.5, hole + 1.4 - i * .7), V(-24.95, 3.6 + i * 1.5, hole + .4 - i * .5), .09, .03, Vector3.xAxis, pit, M.SmoothPlastic, whole) end
	local broken = s:child("WallBroken", front)
	for i = 0, 13 do
		local a = rad(200) + i * rad(260) / 13
		local y, z = 4.3 + math.sin(-a) * 3.9, hole + math.cos(a) * 3.8
		local r = s:pick(i + 300, 90)
		box("Stump", V(.9 + r % 5 * .06, 1 + r % 7 * .14, 1.1 + r % 3 * .3), C(-25.5, math.clamp(y, .4, 7.9), z) * A(rad(r - 45), rad(r % 13), rad(r % 11)), RGB(104, 104, 96), M.Brick, broken)
	end
	for i = 0, 10 do
		local r, q = s:pick(i + 320, 97), s:pick(i + 340, 89)
		box("Rubble", V(.7 + r % 6 * .16, .3 + q % 4 * .07, .6 + q % 5 * .15), C(-24.7 + r * .022, .16, hole - 3.6 + q * .08) * A(rad(r % 19 - 9), rad(r * 4), rad(q % 17 - 8)), RGB(98, 98, 91), M.Brick, broken)
	end
	for i = 0, 3 do s:rod("Bar", V(-25.4, 2.4 + i * 1.4, hole - 4.2), V(-24.5, 2 + i * 1.5, hole - 2.4 + i * .1), .05, P.rust, nil, broken) end
	set.sets.Wall = {[0] = {whole}, [1] = {broken}}

	-- Things to run round ----------------------------------------------------------------------------
	-- Two corners of it on the floor and how high. The hull is all of that and no more.
	local function stand(name: string, x0: number, z0: number, x1: number, z1: number, h: number): (CFrame, Vector3)
		local size = V(math.abs(x1 - x0), h, math.abs(z1 - z0))
		local at = C((x0 + x1) / 2, 0, (z0 + z1) / 2)
		s:hull(name .. " hull", size, at * C(0, h / 2, 0), front)
		return at, size
	end
	local lot = 0
	local function crate(x0: number, z0: number, x1: number, z1: number, h: number)
		lot += 1
		-- No foothold above a drop the movement guard cannot follow.
		local at, size = stand("Crate", x0, z0, x1, z1, HIGH)
		local tone = ({RGB(98, 88, 66), RGB(84, 80, 64), P.sage})[lot % 3 + 1]
		local low = h * (if lot % 2 == 0 then .56 else .62)
		box("Crate", V(size.X, low, size.Z), at * C(0, low / 2, 0), tone, M.WoodPlanks).CastShadow = true
		box("Crate", V(size.X - .3, h - low, size.Z - .4), at * C(0, (h + low) / 2, 0) * A(0, rad(lot % 5 - 2), 0), shade(tone, .82), M.WoodPlanks).CastShadow = true
		for _, z in sides do box("Batten", V(size.X + .04, low, .3), at * C(0, low / 2, z * (size.Z / 2 - .3)), shade(tone, .66), M.Wood) end
		box("Band", V(size.X + .05, .12, size.Z + .05), at * C(0, low * .7, 0), P.rust)
		-- On the side that faces the lane.
		local out = if math.abs(x0) > math.abs(x1) then x1 else x0
		local way = if out > at.Position.X then 1 else -1
		s:plate("Stencil", V(1.3, .5, .02), C(out + way * .04, low * .42, at.Position.Z) * A(0, way * PI / 2, 0) * back, "M R C  " .. 200 + lot * 7, .26, tone, black, Enum.Font.Oswald, front)
	end
	local function risers(x0: number, z0: number, x1: number, z1: number)
		local at, size = stand("Risers", x0, z0, x1, z1, HIGH)
		for i = -1, 1 do
			local r = if i == 0 then .52 else .36
			local x = (if i == 0 then .18 else -.1) * (if at.Position.X > 0 then -1 else 1)
			local p = at * C(x, HIGH / 2, i * (size.Z / 2 - .4))
			s:post("Riser", r, HIGH, p, if i == 0 then P.oxide else steel, nil, front).CastShadow = true
			s:post("Flange", r + .16, .16, p * C(0, -1.2 + i, 0), black, nil, front)
		end
		for _, y in {1.4, 6.2} do box("Clamp", V(size.X, .2, size.Z), at * C(0, y, 0), black) end
	end
	local function pump(x0: number, z0: number, x1: number, z1: number)
		local at, size = stand("Pump", x0, z0, x1, z1, 3.1)
		local long = size.Z >= size.X
		local cf = if long then at * A(0, PI / 2, 0) else at
		local w, d = math.max(size.X, size.Z), math.min(size.X, size.Z)
		box("Plinth", V(w, .6, d), cf * C(0, .3, 0), block, M.Concrete)
		s:roll("Motor", d * .36, w * .5, cf * C(-w * .2, 1.7, 0), P.sage, nil, front).CastShadow = true
		for i = 0, 3 do s:roll("Fin", d * .39, .06, cf * C(-w * (.36 - i * .1), 1.7, 0), shade(P.sage, .7), nil, front) end
		s:roll("Volute", d * .46, w * .2, cf * C(w * .24, 1.75, 0), P.oxide, nil, front).CastShadow = true
		s:roll("Shaft", .1, w * .5, cf * C(.1, 1.7, 0), P.bare, nil, front)
		s:post("Outlet", d * .16, HIGH - 2.4, cf * C(w * .3, HIGH / 2 + 1.2, 0), P.oxide, nil, front)
	end
	local function cabinet(x0: number, z0: number, x1: number, z1: number)
		local at, size = stand("Cabinet", x0, z0, x1, z1, 7)
		local way = if at.Position.X < 0 then 1 else -1
		box("Cabinet", size, at * C(0, 3.5, 0), P.slate).CastShadow = true
		for _, z in sides do
			box("Door", V(.08, 6.3, size.Z / 2 - .12), at * C(way * (size.X / 2 + .03), 3.6, z * size.Z / 4) * A(0, if z > 0 then rad(way * 3) else 0, 0), shade(P.slate, .82))
			box("Louvre", V(.1, .7, .8), at * C(way * (size.X / 2 + .06), 5.8, z * size.Z / 4), black)
		end
	end
	-- Out by the left.
	crate(-19, -23.6, -16.6, -20, 4.6)
	risers(-13.1, -31.4, -11, -29)
	pump(-19, -38.2, -16.5, -35)
	crate(-19.5, -70.4, -17, -67, 3.9)
	cabinet(-25, -77.4, -22.7, -74.6)
	-- And back by the right, which is not the same.
	pump(11, -24, 13.5, -20.8)
	crate(16.5, -33.5, 19, -30, 5.1)
	risers(11, -41, 13.1, -38.6)
	crate(22.5, -58.6, 25, -55, 4.3)
	risers(17, -66, 19.1, -63.6)
	crate(22.6, -75.4, 25, -72, 3.6)
	-- The ends, clear of either.
	pump(-14.4, -94, -8, -91.6)
	pump(8, -94, 14.4, -91.6)
	crate(-25, -94, -21.4, -90.6, 5.2)
	cabinet(21.8, -94, 25, -90.8)
	crate(-19, -5.4, -15, -1.35, 6.4)
	crate(15, -5, 19, -1.35, 4.8)

	-- Overhead ----------------------------------------------------------------------------------------
	local function beam(x: number, z: number, w: number)
		solid("Low beam", V(w, .7, .5), C(x, 7.6, z), black, M.Metal)
		box("Beam foot", V(w, .1, .9), C(x, 7.26, z), shade(steel, .7))
		box("Hazard", V(2, .4, .04), C(x, 7.6, z + .28), yellow, M.SmoothPlastic)
	end
	for _, z in {-18.4, -26.6, -33.2} do beam(-15, z, 8.4) end
	for _, z in {-18.4, -36, -45} do beam(15, z, 8.4) end
	for _, z in {-65.6, -72.4, -79.4} do beam(-21, z, 8.4) end
	for _, z in {-61, -69, -79.4} do beam(21, z, 8.4) end
	for _, x in sides do
		for i = 0, 1 do
			s:rod("Main", V(x * (18.4 - i * .8), 8.7 - i * .2, -16.4), V(x * (18.4 - i * .8), 8.7 - i * .2, -44.6), .3 - i * .08, if i == 0 then P.rust else steel, nil, front)
			s:rod("Main", V(x * (24.4 - i * .8), 8.7 - i * .2, -50.6), V(x * (24.4 - i * .8), 8.7 - i * .2, -93.8), .3 - i * .08, if i == 0 then P.rust else steel, nil, front)
			s:rod("Main", V(x * (18.4 - i * .8), 8.7 - i * .2, -44.6), V(x * (24.4 - i * .8), 8.7 - i * .2, -50.6), .3 - i * .08, if i == 0 then P.rust else steel, nil, front)
		end
	end
	s:rod("Main", V(-24.8, 8.3, -80.6), V(24.8, 8.3, -80.6), .34, P.rust, nil, front)
	s:rod("Main", V(-19.1, 11, -14.8), V(19.1, 11, -14.8), .4, P.rust, nil, front)

	-- What the shutter is, up and out of the way ----------------------------------------------------
	local sx, sz, drop = Rules.Shutter.X, Rules.Shutter.Z, 7.2
	solid("Shutter box", V(8, 2.2, 1.4), C(sx, 8.3, sz), P.slate, M.Metal)
	for _, x in sides do box("Guide", V(.36, 7.4, .6), C(sx + x * 3.82, 3.6, sz), P.iron).CastShadow = true end
	s:plate("Card", V(3.4, .6, .04), C(sx, 8.1, sz + .74) * back, "FLOOD SHUTTER", .36, yellow, black, Enum.Font.Oswald, front)
	local curtain = s:child("Shutter", front)
	local foot = box("Foot", V(7.5, .34, .34), C(sx, drop + .2, sz), yellow, nil, curtain)
	foot.CastShadow = true
	s:mover(curtain, foot, "Slide", V(0, -1, 0), drop)
	box("Curtain", V(7.5, 7.2, .14), C(sx, drop + 3.9, sz), steel, nil, curtain).CastShadow = true
	for i = 0, 8 do box("Seam", V(7.5, .1, .22), C(sx, drop + .9 + i * .78, sz), shade(steel, .6), nil, curtain) end
	local gate = s:hull("Shutter stop", V(8, HIGH, .5), C(sx, HIGH / 2, sz), front)
	gate.CanCollide, gate.CanQuery = false, false
	set.shutter = gate

	-- What is holding the lift ------------------------------------------------------------------------
	local row = Rules.Grips.ClimbRelease
	local at, fall, reach = row.at, row.travel / 2, 1.9
	local y, z = at.Y - fall, at.Z - reach
	s:hull("Release hull", V(4.8, HIGH, 3.4), C(0, HIGH / 2, -95.75), front)
	for _, x in sides do solid("Niche", V(1, HIGH, 3.8), C(x * 2.95, HIGH / 2, -95.8), block) end
	solid("Niche", V(6.8, HIGH, .8), C(0, HIGH / 2, -97.8), block)
	for _, x in sides do
		box("Upright", V(.42, 7.4, .8), C(x * 1.55, 3.7, z), yellow).CastShadow = true
		box("Shoe", V(.9, .3, 1.3), C(x * 1.55, .15, z), black)
		s:strap("Raker", V(x * 1.55, 6.6, z - .3), V(x * 1.55, .3, z - 2.4), .3, .2, Vector3.xAxis, shade(yellow, .7), nil, front)
		s:roll("Bearing", .42, .34, C(x * 1.2, y, z), P.iron, nil, front)
	end
	box("Crown", V(3.9, .6, .9), C(0, 7.5, z), yellow).CastShadow = true
	s:plate("Card", V(3, .74, .05), C(0, 8.14, z + .47) * back, "LIFT  RELEASE", .52, P.oxide, P.bone, Enum.Font.Oswald, front)
	for _, x in sides do s:rod("Line", V(x * .5, 7.2, z - 1.7), V(x * .5, HIGH, z - 1.7), .09, P.bare, nil, front) end
	local lever = s:child("ClimbRelease", front)
	local axle = s:roll("Axle", .22, 2.7, C(0, y, z), P.bare, nil, lever)
	s:mover(lever, axle, "Spin", V(1, 0, 0), 2 * math.atan2(fall, reach))
	local hub = V(0, y, z)
	local tip = (at - hub).Unit
	for _, x in sides do s:strap("Beam", V(x * .5, y, z) - tip * 1.7, V(x * .5, at.Y, at.Z), .36, .16, Vector3.xAxis, P.oxide, nil, lever).CastShadow = true end
	local bar = s:roll("Handle", .12, 1.9, C(at), hot, M.Rubber, lever)
	for _, x in sides do s:roll("Cap", .17, .12, C(at + V(x * .95, 0, 0)), P.bare, nil, lever) end
	-- The other end of it, which has kept the lift where it is all night.
	local mass = CFrame.lookAt(hub, at)
	box("Weight", V(1.9, 1.5, 1.3), mass * C(0, 0, 1.75), P.coal, nil, lever).CastShadow = true
	box("Weight", V(2, .2, 1.4), mass * C(0, .3, 1.75), yellow, nil, lever)
	s:grip(lever, CFrame.lookAt(at, at + row.out), bar, C(at))
	set.pilot(s, set, "ClimbRelease", C(1.55, 5.8, z + .4))

	-- Lamps ------------------------------------------------------------------------------------------
	-- Seven red ones that turn, each with a glow under it that does not, so that a floor
	-- can be seen between one sweep and the next.
	local turning = {V(-15, 9.2, -21), V(-15, 9.2, -43), V(-21, 9.2, -62), V(-11, 9.2, -86.4), V(11, 9.2, -86.4), V(21, 9.2, -66.4), V(15, 9.2, -27)}
	for i, spot in turning do
		local cf = C(spot)
		s:post("Beacon base", .5, .22, cf * C(0, -.1, 0), black, nil, front)
		local glass = s:blob("Beacon glass", V(.78, 1, .78), cf * C(0, -.5, 0), hot, M.SmoothPlastic, front)
		glass.Transparency = .3
		set.lens(set, "Halt", glass, hot)
		set.lamp(s, set, "Halt", glass, cf * C(0, -1.3, 0), hot, .8, 15)
		local rotor = s:child("Beacon" .. i, front)
		local core = s:post("Rotor", .16, .4, cf * C(0, -.44, 0), P.iron, nil, rotor)
		s:mover(rotor, core, "Spin", up, 2 * PI)
		local shell = box("Reflector", V(.44, .5, .05), cf * A(0, i * 1.1, 0) * C(0, -.5, .2), P.bare, nil, rotor)
		set.lamp(s, set, "Halt", shell, cf * A(0, i * 1.1, 0) * A(rad(-17), 0, 0) * C(0, -.4, -.45), hot, 2.6, 30, 74)
	end
	local function bulkhead(cf: CFrame, group: string, tint: Color3, level: number, range: number)
		box("Back", V(1.2, .8, .14), cf * C(0, 0, .07), black)
		local glass = box("Tube", V(.94, .3, .2), cf * C(0, 0, .22), tint, M.SmoothPlastic)
		set.lens(set, group, glass, tint)
		set.lamp(s, set, group, glass, cf * C(0, -.3, .8), tint, level, range)
	end
	bulkhead(C(0, 8.8, -15.98), "Halt", RGB(255, 184, 112), 1, 13)
	bulkhead(C(-24.96, 6.8, -88) * A(0, PI / 2, 0), "Halt", RGB(255, 170, 96), .7, 11)
	bulkhead(C(24.96, 6.8, -88) * A(0, -PI / 2, 0), "Halt", RGB(255, 170, 96), .7, 11)
	bulkhead(C(0, 9, z + 1.2) * A(PI / 2, 0, 0), "Release", RGB(255, 212, 150), 1.5, 13)

	-- What it says on the walls -----------------------------------------------------------------------
	-- Only what a works would have painted there: the way to the release, the way to the
	-- lift, and what floor this is.
	local function sign(cf: CFrame, w: number, h: number, text: string, size: number, paper: Color3, ink: Color3)
		s:plate("Sign", V(w, h, .06), cf * back, text, size, paper, ink, Enum.Font.Oswald, front)
	end
	sign(C(-4.4, 7.2, -15.95), 9.4, 1.7, "<<    LIFT RELEASE", 1.1, P.bone, P.oxide)
	sign(C(6.4, 7.2, -15.95), 5, 1.7, "L 10", 1.4, block, P.bone)
	sign(C(15, 10.8, -15.75), 5.6, 1.3, "NO ENTRY", .9, P.oxide, P.bone)
	sign(C(-15, 10.8, -15.75), 5.6, 1.3, "PUMPS   1 - 4", .8, P.slate, P.bone)
	sign(C(12.4, 7.2, -80.05) * back, 7, 1.5, "<<    LIFT", 1, P.bone, P.oxide)
	sign(C(-13, 7.2, -80.05) * back, 6, 1.5, "PUMPS   1 - 4", .8, P.slate, P.bone)
	sign(C(-24.94, 6, -84) * A(0, PI / 2, 0), 5, 1.4, "RELEASE    >>", .9, P.bone, P.oxide)
	sign(C(24.94, 6, -83.4) * A(0, -PI / 2, 0), 4, 1.4, "LIFT    >>", .9, P.bone, P.oxide)
	-- Arrows on the floor, under the water. Out one side and back the other.
	local function arrow(x: number, zed: number, way: Vector3)
		local right = way:Cross(up)
		for _, side in sides do
			s:strap("Arrow", V(x, .014, zed) + way * .7, V(x, .014, zed) - way * .5 + right * side * 1.1, .32, .02, up, shade(yellow, .8), M.SmoothPlastic, front)
		end
	end
	local out, home = V(0, 0, -1), V(0, 0, 1)
	for _, k in {-14.2, -25.6, -34} do arrow(-15, k, out) end
	for _, k in {-55, -64.4, -72.6} do arrow(-21, k, out) end
	for _, k in {-78.6, -69.4, -60.6} do arrow(21, k, home) end
	for _, k in {-44.8, -35.6, -26.6} do arrow(15, k, home) end
	arrow(-10, -86.1, V(1, 0, -.19).Unit)
	arrow(10, -86.1, V(1, 0, .19).Unit)
	-- What the water has carried, and it all lies flat.
	for i = 1, 10 do
		local zed = -12 - i * 7.4
		local x = (if i % 2 == 0 then 1 else -1) * (if zed < -52 then 21 else 15) + (s:pick(i + 400, 40) - 20) * .12
		box("Litter", V(.7 + s:pick(i + 410, 5) * .1, .02, .5), C(x, .075, zed) * A(0, i * 1.7, 0), if i % 3 == 0 then P.kraft else P.bone, M.Cardboard)
	end
	return front
end
