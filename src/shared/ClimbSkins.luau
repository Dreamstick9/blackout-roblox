--!nonstrict
-- What the sculptors made for The Climb, and what of the set each of them is the skin of.
--
-- The set (ClimbShell, ClimbShellHalt, ClimbShellYard) is what works: bodies, handles,
-- pivots, lamps. This is a list of what is drawn over it and where. ClimbModels reads it
-- and does it. tools/climb/pack.py reads it too, to say whether a model fits. An asset
-- that has not been made leaves the plain piece as it is, so nothing here is owed.
--
-- One row is one asset, or a family of them called the same but for the last letter.
-- They are in the order they are first seen in, and that is the order they are built in.
--   name, family   what it is called
--   by        somebody else puts it up: "Haunt" or "Light". It is here so that it is known
--   front     nil for the car, or "Shaft", "Halt", "Yard". Those come and go with the set's
--   on        the moving thing it rides on. Whatever moves that moves this
--   at        where it stands: a CFrame in the frame of the car, origin on the floor or
--             the mounting face, and -Z toward whoever looks at it. Or a list of them
--   made      the frame it was made in, by the names in ways(), below, and which of `at`
--             that is if it is not the first. This is what counts. It is out of the note
--             that came with each model, and every one of them has been looked at standing
--             in the set. pack.py writes it on the model, and what it can fit against the
--             plain set is there to shout and for nothing else. "Own" is somebody else's
--   twin      the second of `at` is the first in a mirror, and gets the other hand of it
--   each      instead of `at`: one for every part of that name in the set. `off` is from
--             that part to the place, `size` is which ones, `within` is how far round it
--             whatever is hidden may be. `leave`: the part itself is not
--   whole     everything that is drawn on `on` is hidden
--   still     it was made in the frame of `on`, and does not ride on it
--   hides     names of what is hidden, for certain, inside `box` (two corners, in the car)
--   maybe     and these if the model really does cover them
--   lamp      its glass is the glass of that group of lamps. prism: it is pressed in ribs
--   shows     it is seen when that is: a cable, the band, the wall before and after
--   fill      it is laid end to end, or in some other way of its own. See ClimbModels
--   every     on one in so many of the bays
--   written   it goes in a mirror, and that part of it is lettering, and does not
--   unless    it is not put up if that one is there: two people made the same thing
--   less      parts of it that are not shown, by name
--   drop      two corners, in the frame it was made in. No piece altogether in there is packed
--   shift     so far off, not to lie in one plane with something else. swell: or so much bigger
--   wears     another surface than it was handed over with: for all of it, or from one to
--             another. "Bare" is none at all: its paint is enough, or it is too far off for grain
--   tint      over its own paint, where the engine makes it paler than it was painted
--   glows     nothing lights it, and it throws no shadow. This over its own paint
--   rest      it lies on whatever is under it, at the height that `at` says
--   wall      it is flat on something. A sheet of it that looks that way was made backwards
--   about     two corners it is meant to fill, where that is not what it hides
--   loose     how far out along x, y, z does not matter, for the fitting: "x", "yz" ...
--   cast      it throws a shadow. group, most: what it counts against, and how much of it
local Rules = require(script.Parent.ClimbRules)
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local PI = math.pi
local back = A(0, PI, 0)

local Skins = {Budgets = {Car = 260000, Halt = 260000, Shaft = 160000, Yard = 150000}}
local rows = {}
Skins.rows = rows
local function add(list) for _, row in list do row.order = #rows + 1 table.insert(rows, row) end end

-- On a wall, looking into the car: left, right, back and front.
local left, right, rear, fore = A(0, -PI / 2, 0), A(0, PI / 2, 0), CFrame.identity, back
-- For cable: .152 off the wall. Along is to the right of whoever looks at that wall, which is
-- to the back on the left and to the gate on the right.
local function L(y, z) return C(-9.766, y, z) * left end
local function R(y, z) return C(9.766, y, z) * right end
local function BACK(x, y) return C(x, y, 17.848) end
local RUN = A(0, 0, -PI / 2)

add({
	-- The gate, which is the first thing there is to see.
	{name = "GateLeafL", made = "Home", on = "ClimbLeafL", at = C(-6.6, 0, 0) * fore, whole = true, cast = true, group = "Car"},
	{name = "GateLeafR", made = "Home", on = "ClimbLeafR", at = C(6.6, 0, 0) * fore, whole = true, cast = true, group = "Car"},
	{family = "Tar", made = "Own", by = "Haunt", group = "Haunt", times = 4}, {family = "Palm", made = "Own", by = "Haunt", group = "Haunt", times = 4}, {family = "Smear", made = "Own", by = "Haunt", group = "Haunt", times = 2},
	{name = "WorkLamp", made = "Own", by = "Light", group = "Car"},
	{name = "CarFloor", made = "Car", at = C(0, 0, 9), hides = {"Floor", "Stand", "Mark", "Heel mark", "Stain"}, box = {V(-10.3, -2.6, -.3), V(10.3, .2, 18.2)}, group = "Car", most = 24000},
	{name = "CarWallL", made = "Car", at = C(-10, 0, 9) * left, hides = {"Car wall", "Belt", "Rubber", "Toe", "Inner", "Crease", "Grip rail", "Rail foot", "Header", "Mullion", "Slat"},
		maybe = {"Recess", "Hood"}, box = {V(-10.6, -.2, -.4), V(-9.3, 12.2, 18.5)}, group = "Car", most = 30000},
	{name = "CarWallR", made = "Car", at = C(10, 0, 9) * right, hides = {"Car wall", "Belt", "Rubber", "Toe", "Inner", "Crease", "Grip rail", "Rail foot", "Header", "Mullion", "Slat"},
		maybe = {"Recess", "Hood"}, box = {V(9.3, -.2, -.4), V(10.6, 12.2, 18.5)}, group = "Car", most = 30000},
	{name = "CarBack", made = "Car", at = C(0, 0, 18) * rear, hides = {"Back", "Kick", "Fold", "Plate", "Name", "Rating", "Rubber strip", "Clawed"},
		maybe = {"Well", "Vent", "Slot bar"}, box = {V(-10.6, -.2, 17.4), V(10.6, 12.2, 18.5)}, group = "Car", most = 30000},
	{name = "CarPillarL", made = "Car", at = C(-8.6, 0, 0) * fore, hides = {"Pillar", "Pocket", "Face", "Bumper", "Chevrons", "Incline", "Sign"}, maybe = {"Marker"}, box = {V(-10.4, -.2, -.7), V(-6.9, 12.2, .5)}, group = "Car", cast = true},
	{name = "CarPillarR", made = "Car", at = C(8.6, 0, 0) * fore, hides = {"Pillar", "Pocket", "Face", "Bumper", "Chevrons", "Incline", "Sign"}, maybe = {"Marker"}, box = {V(6.9, -.2, -.7), V(10.4, 12.2, .5)}, group = "Car", cast = true},
	{name = "CarHeader", made = "Car", at = C(0, 10, 0) * fore, hides = {"Header", "Tick", "Manifest", "Slot", "Seat"}, box = {V(-7.3, 9.9, -.7), V(7.3, 12.2, .5)}, group = "Car", cast = true},
	{name = "CarSill", made = "Car", shift = V(0, .03, 0), at = C(0, 0, 0) * fore, hides = {"Sill", "Toe guard"}, box = {V(-10.5, -2.6, -.4), V(10.5, .2, .4)}, group = "Car"},
	-- The header over it is the car's own, so that of it is left out.
	{name = "GateTrack", made = "Car", less = {"Paint", "Enamel"}, at = C(0, 9.9, 0) * fore, about = {V(-10.2, 9.9, -.4), V(10.2, 12, .5)}, group = "Car"},
	-- Whoever made the leaves made pillars for them to go away in, and so did whoever made
	-- the car. The car's are the ones that go with its walls.
	{name = "GateJambL", made = "Car", unless = "CarPillarL", at = C(-7.14, 0, 0) * fore, hides = {"Pillar", "Pocket", "Face", "Bumper", "Chevrons", "Incline", "Sign", "Marker"}, box = {V(-10.4, -.2, -.7), V(-6.9, 12.2, .5)}, group = "Car"},
	{name = "GateJambR", made = "Car", unless = "CarPillarR", at = C(7.14, 0, 0) * fore, hides = {"Pillar", "Pocket", "Face", "Bumper", "Chevrons", "Incline", "Sign", "Marker"}, box = {V(6.9, -.2, -.7), V(10.4, 12.2, .5)}, group = "Car"},
	-- The roof. A to E are how bad it is. Made from the first dent, and hung from it.
	{family = "RoofPlate", made = "Dent", fill = "Roof", at = C(-8.1, 11.9, 1.65), also = {Dent = C(-8.1, 12.13, 1.65)}, hides = {}, about = {V(-9.98, 11.2, .02), V(-6.23, 11.96, 3.27)}, loose = "xy", group = "Car", most = 4000, times = 28 / 5, letters = "ABCDE"},
	{name = "RoofFrame", made = "Car", at = C(0, 12, 9), hides = {"Rib"}, maybe = {"Reflector"}, box = {V(-10.2, 11.5, -.2), V(10.2, 12.1, 18.2)}, loose = "y", group = "Car", most = 20000},
	{name = "HatchFrame", made = "Car", swell = V(.99, 1, .99), at = C(0, 12, 9), hides = {"Coaming"}, box = {V(-2.8, 11.3, 6.2), V(2.8, 12.2, 11.8)}, group = "Car"},
	{name = "HatchLid", made = "Home", on = "HatchLid", at = C(0, 12, 9), whole = true, cast = true, group = "Car"},
	{name = "HatchTorn", made = "Home", on = "HatchLid", at = C(0, 12, 9), about = {V(0, 9.8, 9.5), V(2.4, 12.1, 11.1)}, group = "Car"},
	-- What hangs from it. A chain that is hauled a link at a time and never gets anywhere.
	-- The hook at the foot of it stays where it is, or it would jump back at every link.
	{name = "ChainLink", made = "Home", fill = "Chain", on = "ClimbHatch", at = C(4.2, 11.5, 9), whole = true, run = 9.8, about = {V(4.06, 10.72, 8.86), V(4.34, 11.58, 9.14)}, loose = "y", group = "Car", most = 5000, times = 14},
	{name = "ChainWheel", made = "Car", at = C(3.8, 11.35, 9), hides = {"Sheave", "Cheek", "Bracket", "Lead"}, box = {V(2.3, 10.8, 8.6), V(4.3, 12, 9.4)}, group = "Car", cast = true},
	{name = "ChainHook", made = "Home", on = "ClimbHatch", still = true, at = C(4.2, 1.7, 9), about = {V(3.9, .85, 8.87), V(4.42, 1.79, 9.13)}, group = "Car"},
	-- A little lower than the lamps they are, or the plates over them are in them.
	{family = "TubeLamp", made = "Site", shift = V(0, -.08, 0), each = {part = "Ceiling bar", off = C(), within = 1.2}, hides = {"Reflector", "Flex"}, long = "Z", lamp = "Car", group = "Car", times = 2, cast = true},
	{family = "TubeLamp", made = "Site", shift = V(0, -.08, 0), each = {part = "Work bar", off = C(), within = 1.2}, hides = {"Reflector", "Lip"}, long = "X", lamp = "Car", group = "Car"},
	-- What a hand goes to.
	{name = "Starter", made = "Car", at = C(0, 3.9, 17.96), hides = {"Casting", "Cover", "Bolt", "Foot", "Drive", "Card"}, box = {V(-1.5, 2.5, 17.2), V(1.5, 6.5, 18.1)}, group = "Car"},
	{name = "StarterCrank", made = "Home", on = "ClimbStarter", at = C(0, 3.9, 17.96), whole = true, cast = true, group = "Car"},
	-- Made for the right, and the left is that in a mirror. What is written on it is turned
	-- round where it stands and not in the mirror, about the middle of it.
	{name = "BrakeFrame", made = {"Car", 2}, twin = true, written = {part = "cream", about = C(9.9, 0, 6.5)}, at = {C(-9.9, 4.5, 6.5) * left, C(9.9, 4.5, 6.5) * right}, hides = {"Drum", "Lining", "Quadrant", "Card"},
		box = {V(-10.2, 2, 3.8), V(-9.3, 6.4, 7.4)}, group = "Car", times = 2},
	{name = "BrakeLever", made = {"Home", 2}, twin = true, on = {"ClimbBrakeL", "ClimbBrakeR"}, at = {C(-9.45, 3.6, 4.75) * left, C(9.45, 3.6, 4.75) * right}, whole = true, cast = true, group = "Car", times = 2},
	-- Without the glass door of it. That stood open in front of the plate over the starter.
	{name = "BreakerPanel", made = "Car", drop = {V(3.1, 3.1, 15.9), V(4.95, 7.2, 17.58)}, at = C(6, 0, 18), hides = {"Slate", "Frame", "Jaw", "Fuse", "Card"}, box = {V(4.7, 3.1, 17.4), V(7.3, 6.8, 18.1)}, loose = "xz", group = "Car"},
	{name = "BreakerBar", made = "Home", on = "ClimbBreaker", at = C(6, 4.95, 17.62), whole = true, cast = true, group = "Car"},
	{name = "Hoist", made = "Back", at = {C(-9.92, 3.9, 9.6) * left, C(9.92, 3.9, 9.6) * right}, hides = {"Cheek", "Fall", "Fairlead"}, box = {V(-10.2, 2.9, 8.6), V(-9.3, 11.9, 10.6)}, group = "Car", times = 2},
	{name = "HoistDrum", made = "Back", at = {C(-9.92, 3.9, 9.6) * left, C(9.92, 3.9, 9.6) * right}, hides = {"Barrel", "Wrap"}, box = {V(-10.2, 2.9, 8.6), V(-9.3, 11.9, 10.6)}, group = "Car", times = 2},
	{name = "HoistCrank", made = "Home", on = {"ClimbHoistL", "ClimbHoistR"}, at = {C(-9.92, 3.9, 9.6) * left, C(9.92, 3.9, 9.6) * right}, whole = true, cast = true, group = "Car", times = 2},
	{name = "BangPlateL", made = "Home", on = "PlateL", at = C(-9.88, 3.9, 12.5) * left, whole = true, group = "Car"},
	{name = "BangPlateR", made = "Home", on = "PlateR", at = C(9.88, 3.9, 12.5) * right, whole = true, group = "Car"},
	{name = "Reader", made = "Car", at = C(8.4, 3.8, 1.04) * fore, hides = {"Stand off", "Box", "Lip", "Slot", "Card", "Backing", "Enclosure", "Faceplate", "Notice", "Conduit", "Bed", "Pull", "Link", "Flag"},
		box = {V(7.2, 2.2, .2), V(9.8, 11.7, 1.4)}, group = "Car"},
	{name = "WristBand", made = "Back", shows = "Band", at = C(8.4, 3.8, 1.18) * fore, whole = true, group = "Car"},
	{name = "NeedleGauge", made = "Back", at = C(0, 10.62, .42) * fore, hides = {"Scale", "Bezel"}, box = {V(-1.5, 10.2, .3), V(1.5, 12.1, .5)}, group = "Car"},
	{name = "HoistGauge", made = "Back", at = {C(-9.86, 5.56, 9.95) * left, C(9.86, 5.56, 9.25) * right}, hides = {"Scale", "Bezel"}, box = {V(-10, 5.2, 8.9), V(-9.7, 6.6, 10.9)}, group = "Car", times = 2},
	{name = "GaugeNeedle", made = "Home", on = "Needle", at = C(0, 10.62, .42) * fore, whole = true, group = "Car", most = 2000},
	{name = "HoistNeedle", made = "Home", on = {"NeedleL", "NeedleR"}, at = {C(-9.86, 5.56, 9.95) * left, C(9.86, 5.56, 9.25) * right}, whole = true, group = "Car", most = 2000, times = 2},
	{family = "Pilot", made = "Site", each = {part = "Shoe", size = V(.42, .52, .08), off = C(0, 0, -.04) * back, within = .62}, hides = {"Pilot", "Cage"}, lamp = "", prism = true, group = "Car", most = 3000, times = 13},
	-- Three ropes, each with an end to it, and what they are made off to.
	{name = "LiftRope", made = "Home", fill = "Rope", at = {C(-5.43, 4, 18.72), C(-6.15, 4, 18.72), C(-6.87, 4, 18.72)}, on = {"Cable1", "Cable2", "Cable3"}, shows = {"Cable1", "Cable2", "Cable3"}, run = 38.6, whole = true, group = "Car", times = 3},
	{name = "RopeBundle", made = "Home", unless = "LiftRope", fill = "Rope", at = {C(-5.43, 4, 18.72), C(-6.15, 4, 18.72), C(-6.87, 4, 18.72)}, on = {"Cable1", "Cable2", "Cable3"}, shows = {"Cable1", "Cable2", "Cable3"}, run = 38.6, whole = true, group = "Car", times = 3},
	{name = "RopeFray", made = {"Car", 2}, at = {C(-5.43, 4.1, 18.72), C(-6.15, 4.1, 18.72), C(-6.87, 4.1, 18.72)}, shows = {"Fray1", "Fray2", "Fray3"}, whole = true, group = "Car", times = 3},
	{name = "RopeHitch", made = "Car", at = C(-6.15, 3.2, 18.72), hides = {"Socket", "Shackle beam"}, box = {V(-7.7, 2.8, 18.2), V(-4.6, 4.3, 19.2)}, loose = "y", group = "Car"},
	-- Small things on the walls of it.
	{name = "Speaker", made = "Site", at = C(7.6, 8.2, 17.86), hides = {"Well", "Vent"}, box = {V(6.6, 7.2, 17.5), V(8.6, 9.2, 18)}, group = "Car"},
	{name = "NoticeFrame", made = "Site", at = {C(-9.8, 6.2, 12.37) * left, C(9.8, 6.2, 12.37) * right}, hides = {"Sleeve", "Map", "Flange"}, box = {V(-10, 4.4, 10.9), V(-9.6, 8, 13.8)}, group = "Car", times = 2},
	{name = "CoatHook", made = "Site", at = C(-9.87, 6.7, 2.35) * left, hides = {"Bench", "Bench leg", "Card"}, box = {V(-10, 0, 1.6), V(-8.8, 3, 3.9)}, about = {V(-9.92, 2.59, .98), V(-8.77, 7.03, 3.72)}, group = "Car", cast = true},
	-- What feeds the lamps on the brakes, and the speaker. L and R are places on the two walls,
	-- by height and how far back, and RUN is along the wall and not up it. On the right a box
	-- under the slots feeds the brake; on the left the feed comes in at one side of the box
	-- and goes on to the back. Out of both of them hangs what has been torn off. The rod that
	-- goes up from each brake is in a pipe of its own.
	{name = "CableJunction", made = "Site", at = {R(9.6, 14.8), L(9.6, 14.8)}, hides = {}, group = "Car", times = 2},
	{name = "CableConduit", made = "Own", fill = "Pipe", pipe = "zinc", at = {L(6.3, 4.25), R(6.3, 4.25), R(9.6, 14.1) * RUN, L(9.6, 8.5) * RUN, L(9.6, 15.5) * RUN, BACK(7.6, 8.9)}, long = {4.1, 4.1, 5.6, 5.7, 2.5, 3}, hides = {}, clears = {"Pull rod"}, group = "Car", times = 1},
	{name = "CableBend", made = "Site", at = {R(9.6, 7.5) * RUN, L(8.6, 6.5)}, hides = {}, group = "Car", times = 2},
	{name = "CableGland", made = "Site", at = {R(7.13, 6.5), L(7.13, 6.5), L(9.6, 14.12) * RUN * back, BACK(7.6, 9.12), L(6.45, 4.25), R(6.45, 4.25)}, hides = {}, group = "Car", times = 6},
	{name = "CableSaddle", made = "Site", at = {R(9.6, 12.9) * RUN, R(9.6, 9.3) * RUN, L(9.6, 9.3) * RUN, L(9.6, 13) * RUN, L(9.6, 16.8) * RUN, L(9.4, 4.25), R(9.4, 4.25), BACK(7.6, 11)}, hides = {}, group = "Car", times = 8},
	{name = "CableHanging", made = "Site", at = {R(8.64, 14.8), L(8.64, 14.8)}, hides = {}, group = "Car", times = 2},
	{name = "FireBucket", made = "Site", rest = true, at = C(-9, .08, 16.9), hides = {}, group = "Car"},
	{name = "Helmet", made = "Site", rest = true, at = C(8.9, .08, 15.9) * A(0, .9, 0), hides = {}, group = "Car"},
	{name = "Clipboard", made = "Site", rest = true, at = C(-6.3, .08, 16.6) * A(0, .5, 0) * A(PI / 2, 0, 0), hides = {}, group = "Car"},
	{name = "BadgeLanyard", made = "Site", at = C(9.5, 2.55, 15.3) * right, hides = {}, group = "Car"},

	-- The shaft going by. Five loops of it at a time. All of it that goes by was made in
	-- the frame of the first slab of Run, at rest.
	{family = "ShaftBay", made = "Run", front = "Shaft", fill = "Bays", at = C(0, -32, 0), hides = {"Pour", "Kerb", "Weep", "Conduit"}, maybe = {"Flank", "Girt", "Band"},
		about = {V(-12.3, -32, -3.95), V(12.3, -16, 18.2)}, group = "Shaft", most = 16000, times = 5 / 6, letters = "ABCDEF"},
	{name = "GuideRail", made = "Car", front = "Shaft", fill = "Rail", at = {C(4.6, -54, -3.43) * fore, C(-4.6, -54, -3.43) * fore}, run = 100, hides = {"Rail"}, box = {V(4, -60, -3.6), V(5.2, 50, -2.8)}, group = "Shaft", times = 2},
	{name = "RailBracket", made = {"Run", 2}, front = "Shaft", run = true, each = {part = "Fish plate", off = C(), within = 4.3}, hides = {"Clip"}, group = "Shaft", most = 2500, times = 10},
	{name = "ShaftTube", made = "Run", front = "Shaft", run = true, each = {part = "Work lamp", off = C(0, 0, -.2) * fore, within = .8}, hides = {"Shoe", "Cage"}, lamp = "Shaft", prism = true, group = "Shaft", times = 5},
	-- One in three of the bays has it, and it goes round with those.
	{name = "ShaftGrating", made = "Run", front = "Shaft", fill = "Bay", every = 3, at = C(11.7, -26, 3.5) * right, about = {V(11.5, -28.3, -.3), V(11.9, -23.7, 7.31)}, hides = {}, group = "Shaft"},
	{name = "TrailingCable", made = "Car", front = "Shaft", at = C(11.24, 0, 11.8) * right, about = {V(10.56, -13.3, 9.36), V(11.92, 19.03, 14.3)}, hides = {}, group = "Shaft"},
	-- The pit is only under them for as long as they have not gone anywhere.
	{name = "ShaftBottom", made = "Car", front = "Shaft", fill = "Pit", at = C(0, -69.8, 8.4), hides = {}, about = {V(-13.2, -70.2, -4.4), V(13.2, -67.4, 21.2)}, group = "Shaft", most = 16000},
	{name = "CounterFrame", made = "Site", front = "Shaft", fill = "Counter", at = C(0, 0, -1.27), hides = {}, group = "Shaft"},

	-- Who was here before them.
	{family = "DayShift", made = "Own", by = "Haunt", group = "Haunt", most = 16000}, {family = "SuitHung", made = "Own", by = "Haunt", group = "Haunt", times = 8},
	{name = "TarDrip", made = "Own", by = "Haunt", group = "Haunt"}, {name = "Boots", made = "Own", by = "Haunt", group = "Haunt", times = 4}, {name = "Glove", made = "Own", by = "Haunt", group = "Haunt"},

	-- The stuck floor.
	-- There is tile to the shoulder, what is left of the plaster over that, and pipes. The
	-- wall behind is the set's own. `faces` are what the set has as the sides of a block and
	-- not as a wall: the middle of the foot of each, with its face out, and how long it is,
	-- and what is to be left out of it. `strips` are plaster alone, from that high to that.
	{family = "HaltWall", made = "Site", wall = true, front = "Halt", fill = "Wall", hides = {"Dado", "Tide", "Main", "Niche"}, high = 9.4,
		plaster = "lime", strips = {{C(-25, 0, -58) * left, 8, 8.2, 9.2}, {C(0, 0, -15.8) * fore, 38, 9.2, 11.9}},
		faces = {{C(-2.4, 0, -95.7) * left, 3.4, "cream"}, {C(2.4, 0, -95.7) * right, 3.4, "cream"}, {C(0, 0, -97.4) * fore, 4.9, "cream"}, {C(-11, 0, -31.83) * right, 31.66}, {C(11, 0, -31.83) * left, 31.66}, {C(-17, 0, -66.83) * right, 26.34}, {C(17, 0, -66.83) * left, 26.34}, {C(0, 0, -80) * rear, 34}, {C(0, 0, -16) * fore, 22}}, loose = "yz", at = C(-19, 0, -30.17) * left, about = {V(-20.2, 0, -34), V(-18.55, 9.4, -26)}, group = "Halt", most = 4500, times = 7},
	{name = "HaltWallBreach", made = "Site", front = "Halt", shows = "WallWhole", at = C(-25, 0, -58) * left, whole = true, group = "Halt", most = 9000},
	{name = "HaltWallBroken", made = "Site", front = "Halt", shows = "WallBroken", at = C(-25, 0, -58) * left, whole = true, loose = "xyz", group = "Halt", most = 14000},
	-- All of the floor in one, and all of the water.
	{name = "HaltFloor", made = "Site", front = "Halt", hides = {"Floor"}, at = C(0, 0, -49.16), box = {V(-27, -1.2, -99), V(27, .1, 0)}, about = {V(-26.5, -.16, -98.06), V(26.5, .01, -.26)}, group = "Halt", most = 30000},
	{name = "HaltWater", made = "Site", front = "Halt", hides = {"Water"}, at = C(0, .06, -47.3), box = {V(-26, 0, -95), V(26, .1, 0)}, group = "Halt"},
	{family = "HaltCeiling", made = "Site", front = "Halt", fill = "Carpet", y = 9.2, hides = {}, at = C(-15, 9.2, -30), about = {V(-19, 8.2, -36), V(-11, 9.2, -24)}, loose = "y", group = "Halt", most = 7000, times = 5},
	{name = "SuitRail", made = "Site", front = "Halt", fill = "Rows", at = C(-17.9, 9.2, -30), about = {V(-18.8, 7.74, -36), V(-17, 9.2, -24)}, hides = {}, group = "Halt", times = 20},
	-- On the first beam of either lane. The drops hang from the pins on it, ten to a header.
	{name = "StripCurtainHeader", made = "Site", front = "Halt", at = {C(-15, 7.55, -18.05), C(15, 7.55, -18.05)}, about = {V(-19, 7.3, -18.2), V(-11, 7.95, -17.8)}, hides = {"Hazard"}, box = {V(-16.5, 7.2, -18.6), V(-13.5, 8, -17.8)}, group = "Halt", times = 2},
	{name = "StripCurtain", made = "Site", front = "Halt", fill = "Strips", at = {C(-15, 7.37, -17.835), C(15, 7.37, -17.835)}, pitch = .78, many = 10, hides = {}, group = "Halt", times = 20},
	{name = "Stretcher", made = "Site", front = "Halt", fill = "Stand", hulls = {{"Pump hull", 3}}, hides = {}, group = "Halt"},
	{name = "BodyRack", made = "Site", front = "Halt", fill = "Stand", hulls = {{"Pump hull", 4}}, hides = {}, group = "Halt"},
	{name = "DecontamShower", made = "Site", front = "Halt", fill = "Stand", hulls = {{"Risers hull", 1}, {"Risers hull", 3}}, hides = {}, group = "Halt", times = 2},
	{name = "EyewashStand", made = "Site", front = "Halt", fill = "Stand", hulls = {{"Risers hull", 2}}, hides = {}, group = "Halt"},
	{name = "OxygenCylinder", made = "Site", front = "Halt", fill = "Stand", hulls = {{"Crate hull", 3}, {"Crate hull", 5}, {"Pump hull", 1}, {"Cabinet hull", 1}}, hides = {}, group = "Halt", times = 4},
	{name = "WasteDrum", made = "Site", front = "Halt", fill = "Stand", hulls = {{"Crate hull", 1}, {"Crate hull", 2}, {"Crate hull", 4}, {"Crate hull", 6}, {"Crate hull", 7}, {"Crate hull", 8}, {"Pump hull", 2}, {"Cabinet hull", 2}}, hides = {}, group = "Halt", times = 8},
	{name = "ReleaseFrame", made = "Back", front = "Halt", at = C(0, 0, -94.5) * fore, hides = {"Upright", "Shoe", "Raker", "Bearing", "Crown", "Card", "Line"}, box = {V(-2.4, -.1, -97.3), V(2.4, 9.5, -93.4)}, loose = "z", group = "Halt", cast = true},
	{name = "ReleaseLever", made = "Home", front = "Halt", on = "ClimbRelease", at = C(0, 3.3, -94.5) * fore, hides = {"Beam", "Handle", "Cap", "Axle"}, group = "Halt", cast = true},
	{name = "ReleaseWeight", made = "Home", front = "Halt", on = "ClimbRelease", at = C(0, 3.3, -94.5) * fore, hides = {"Weight"}, group = "Halt", cast = true},
	-- He is on the left of it, and his glove is on the handle and goes down with it.
	{name = "DayShift4", made = "Site", front = "Halt", at = C(-1.55, 4.5, -94.5) * fore, about = {V(-3.83, -.1, -94.6), V(.32, 4.42, -92.6)}, hides = {}, group = "Halt", most = 16000, cast = true},
	{name = "DayShift4Arm", made = "Home", front = "Halt", on = "ClimbRelease", at = C(0, 3.3, -94.5) * fore, about = {V(-1.31, 3.07, -94.23), V(.02, 4.43, -92.36)}, hides = {}, group = "Halt", cast = true},
	{family = "Beacon", made = "Site", front = "Halt", each = {part = "Beacon base", off = A(0, 0, -PI / 2) * C(0, .1, 0), flat = true, within = .9}, hides = {"Beacon glass"}, lamp = "Halt", prism = true, group = "Halt", most = 6000, times = 7},
	-- Made for Beacon1, which is the last of them going down the lanes. Each of the others
	-- was left so much further round.
	{name = "BeaconReflector", made = {"Home", 7}, front = "Halt", each = {part = "Rotor", off = A(0, 0, -PI / 2) * C(0, .44, 0), flat = true, round = 1.1, within = .7}, hides = {"Reflector"}, group = "Halt", most = 4000, times = 7},
	{name = "BulkheadLamp", made = "Site", front = "Halt", each = {part = "Back", size = V(1.2, .8, .14), off = C(0, 0, -.07) * back, within = .5}, hides = {"Tube"}, lamp = "", prism = true, group = "Halt", times = 4},
	{name = "HaltShutterFrame", made = "Site", front = "Halt", at = C(-15, 0, -41), hides = {"Shutter box", "Guide", "Card"}, box = {V(-19.2, -.2, -42), V(-10.8, 9.6, -40)}, group = "Halt", cast = true},
	{name = "HaltShutter", made = "Home", front = "Halt", on = "Shutter", at = C(-15, 7.4, -41) * fore, whole = true, group = "Halt", cast = true},
	-- Its arrows go one way, and there is only one place where that is the way to the lift. The
	-- rest of them have the board of it.
	{name = "LiftSign", made = "Site", wall = true, front = "Halt", fill = "Signs", letters = "red", board = "cream", at = C(12.4, 7.2, -80.05), hides = {"Sign"}, box = {V(8.7, 6.3, -80.3), V(16.1, 8.1, -79.9)}, group = "Halt", times = 9},
	{name = "Headset", made = "Site", rest = true, front = "Halt", at = C(-22.9, .02, -69) * A(0, 2.1, 0), hides = {}, group = "Halt"},

	-- And the morning. All of it was measured where it stands.
	{name = "YardGround", made = "Car", tint = Color3.fromRGB(112, 116, 120), front = "Yard", at = C(), hides = {"Apron", "Slab", "Joint", "Puddle", "Bay line", "Guide line"}, box = {V(-30, -1.2, -61), V(30, .4, 0)}, about = {V(-29, 0, -60.66), V(29, .02, -.26)}, group = "Yard", most = 10000},
	{name = "Ironwork", made = "Car", front = "Yard", at = C(), hides = {"Drain", "Kerb"}, about = {V(-29,-1,-60.66),V(29,.3,-.26)}, group = "Yard"},
	{name = "Runoff", made = "Car", front = "Yard", at = C(), hides = {}, group = "Yard"},
	{name = "RoadRepair", made = "Car", tint = Color3.fromRGB(150, 153, 156), front = "Yard", at = C(), hides = {}, group = "Yard"},
	{name = "TruckRunningGear", made = "Car", front = "Yard", at = C(), cast = true, hides = {}, group = "Yard"},
	{name = "YardWire", made = "Car", front = "Yard", at = C(), hides = {}, group = "Yard"},
	{name = "GateScale", made = "Car", front = "Yard", at = C(), hides = {}, group = "Yard"},
	{name = "Mill", made = "Car", front = "Yard", at = C(), hides = {}, group = "Yard"},
	{name = "Chimneys", made = "Car", front = "Yard", at = C(), hides = {}, group = "Yard"},
	{name = "HeadHouse", made = "Car", front = "Yard", at = C(0, 0, -1.55), hides = {"Front", "Stain", "Gutter", "Tower", "Tower roof", "Tower louvre", "Coping", "Name", "Number", "Canopy", "Stay", "Window", "Blind", "Bollard", "Bollard band"},
		box = {V(-32, -.5, -8.5), V(32, 47.5, 23)}, group = "Yard", most = 92000},
	{name = "YardFence", made = "Car", front = "Yard", at = C(0, 0, -29.7), hides = {"Mesh", "Post", "Top rail", "Wire", "Sign"}, box = {V(-28, -.5, -59), V(28, 10, 0)}, group = "Yard", most = 118000},
	{name = "YardGate", made = "Car", front = "Yard", at = C(0, 0, -58) * fore, hides = {"Gate post", "Gate rail", "Gate stile", "Chain"}, box = {V(-6.6, -.2, -58.6), V(6.6, 10, -57.4)}, group = "Yard", most = 16000},
	{name = "LampPost", made = "Car", front = "Yard", at = C(-13, 0, -33), hides = {"Post foot", "Lamp post", "Lamp arm", "Lamp head", "Lamp glass"}, box = {V(-14, -.1, -34), V(-6, 22.4, -32)}, lamp = "Post", group = "Yard", cast = true},
	{name = "FlatTruck", made = "Car", front = "Yard", at = C(17.6, 0, -33) * A(0, math.rad(4), 0), hides = {"Body", "Skirt", "Rib", "Chassis", "Cab", "Cab roof", "Screen", "Side glass", "Lamp", "Mirror", "Wheel", "Bumper", "Back door", "Hold"},
		box = {V(11, -.2, -44), V(24.5, 11, -22)}, loose = "z", group = "Yard", most = 36000, cast = true},
	{name = "Skip", made = "Car", front = "Yard", at = C(-23.7, 0, -13), hides = {"Skip", "Skip lip"}, box = {V(-27, -.1, -15.4), V(-20, 4, -10.6)}, group = "Yard", cast = true},
	{name = "Pallets", made = "Car", front = "Yard", at = C(-24.7, 0, -20.4), hides = {"Pallets", "Gap"}, box = {V(-27, -.1, -22.6), V(-22.4, 2.6, -18.2)}, group = "Yard", most = 16000, cast = true},
	{name = "JerseyBarrier", made = "Car", front = "Yard", at = C(-17, 0, -62), about = {V(-22.1, 0, -63.5), V(-11.9, 3.1, -60.5)}, hides = {}, group = "Yard"},
	{name = "Weeds", made = "Car", front = "Yard", at = C(0, 0, -29), about = {V(-27.9, -.1, -56.8), V(26.5, 2.4, -1.2)}, hides = {}, group = "Yard", most = 26000},
	{family = "FarLine", made = "Car", wears = "Bare", front = "Yard", at = C(0, 0, 0), hides = {"Tree", "Fir", "Pole", "Cross arm", "Line", "Mist", "Verge", "Road", "Road line"}, box = {V(-200, -20, -200), V(200, 60, 70)}, about = {V(-166.5, -1, -189), V(165, 53.1, 65)}, group = "Yard", most = 10000},
	-- Nothing lights it: it is painted as it is to be seen, and the grey over it is how bright.
	{name = "SkyDome", made = "Car", wears = "Bare", glows = Color3.fromRGB(178, 168, 152), front = "Yard", at = C(0, 0, -40), hides = {"Sky"}, box = {V(-200, -40, -260), V(200, 300, 260)}, about = {V(-245, -4, -285), V(245, 241, 205)}, group = "Yard", most = 10000},
	{name = "BootRow", made = "Car", front = "Yard", by = "Haunt", group = "Yard"},
})

-- What the bays are, going up. The first of it has to be plain. After the end of this it
-- goes on as the last few of it were.
Skins.Climbs = "ABAEBACBAEABCABEACBAEBDABCEADBECAFBDECFADBEFCDFBEFDCFEFD"
-- How the plates hang when they are first seen, by how they were dealt: one in so many.
Skins.Sag = "AAABAACAAB"

-- Looking things up ---------------------------------------------------------------------
Skins.names, Skins.families = {}, {}
for _, row in rows do
	if row.name then Skins.names[row.name] = row
	elseif not Skins.families[row.family] then Skins.families[row.family] = row end
end
-- Things that were only said to be somebody's own, and what they may have been called.
Skins.known = {Needle = "GaugeNeedle", NeedleHand = "GaugeNeedle", NeedleGaugeNeedle = "GaugeNeedle", NeedleGaugeHand = "GaugeNeedle", NeedlePointer = "GaugeNeedle",
	HoistGaugeNeedle = "HoistNeedle", HoistGaugeHand = "HoistNeedle", HoistNeedleHand = "HoistNeedle", BeaconRotor = "BeaconReflector", BeaconMirror = "BeaconReflector",
	DayShiftArm = "DayShift4Arm", DayShift4Hand = "DayShift4Arm", ShutterCurtain = "HaltShutter", HaltShutterCurtain = "HaltShutter",
	-- The lengths there are of the wall down there, and the other two ceilings.
	HaltWallShort = "HaltWall", HaltWallCorner = "HaltWall", HaltWallLong = "HaltWall", HaltWallTall = "HaltWall", HaltCeilingBroken = "HaltCeiling", HaltCeilingDuct = "HaltCeiling"}
function Skins.row(asset: string)
	asset = Skins.known[asset] or asset
	local row = Skins.names[asset] or Skins.families[asset]
	if row then return row end
	local base = asset:match("^(.-)_?%d+%l?$") or asset:match("^(.-)_?%u$")
	return base and Skins.families[base] or nil
end
-- The other hand of a frame. Left of the car is right, and left of the thing is right.
function Skins.twin(cf: CFrame): CFrame
	local x, y, z, a, b, c, d, e, f, g, h, i = cf:GetComponents()
	return C(-x, y, z, a, -b, -c, -d, e, f, -g, h, i)
end
-- What there may be two of, so that the other hand of it has to be made.
function Skins.twinned(asset: string): boolean
	local row = Skins.row(asset)
	return row ~= nil and row.twin == true
end
-- The frame an asset was made in, and at which of its places. Nothing for what is not known.
function Skins.made(row): (string?, number)
	local made = row and row.made
	if type(made) == "table" then return made[1], made[2] end
	return made, 1
end
local function list(v) return if v == nil then {} elseif type(v) == "table" then v else {v} end
Skins.list = list

-- The set, measured ---------------------------------------------------------------------
-- Wherever its pieces have got to, this is where they are when they are at rest and in use,
-- in the frame of the car. parts() is everything in it that is drawn, or was meant to be.
local Set = {}
Set.__index = Set
function Skins.measure(model, pause)
	local self = setmetatable({model = model, base = Rules.Base, rows = {}, at = {}, movers = {}, by = {}, frames = {}}, Set)
	for _, name in {"Shaft", "Halt", "Yard"} do self.frames[name] = model:FindFirstChild(name) end
	local seats = {}
	-- From the thing it hangs on: that at rest, and it from that.
	local function seat(p)
		local up = p
		while up and up ~= model do
			local home = up:GetAttribute("Home")
			if home then
				local now = if up:IsA("BasePart") then up.CFrame elseif up.PrimaryPart then up.PrimaryPart.CFrame else up:GetPivot()
				return self.base:ToObjectSpace(home) * now:Inverse(), up
			end
			if self.frames[up.Name] == up then return up:GetPivot():Inverse(), nil end
			up = up.Parent
		end
		return self.base:Inverse(), nil
	end
	for _, p in model:GetDescendants() do
		if p:GetAttribute("Home") and not self.movers[p.Name] then self.movers[p.Name] = p end
		if not p:IsA("BasePart") then continue end
		local owner = if p:GetAttribute("Home") then p else p.Parent
		local found = seats[owner]
		if not found then
			local by, mover = seat(p)
			local up, front = p.Parent, nil
			while up and up ~= model do
				if self.frames[up.Name] == up then front = up.Name end
				up = up.Parent
			end
			found = {by, mover, front}
			seats[owner] = found
		end
		-- A body that is not drawn and has nothing written on it is nobody's skin.
		local hull = p.Transparency >= 1 and (p.CanCollide or p.CanQuery or p.Name:match("hull$") ~= nil)
		local row = {part = p, name = p.Name, cf = found[1] * p.CFrame, size = p.Size, mover = found[2], front = found[3], hull = hull}
		table.insert(self.rows, row)
		self.at[p] = row
		if pause and #self.rows % 32 == 0 then pause() end
		local same = self.by[p.Name]
		if not same then same = {} self.by[p.Name] = same end
		table.insert(same, row)
	end
	return self
end
-- Half of what it takes up, square to the car.
local function reach(cf, size)
	local x, y, z = cf.XVector, cf.YVector, cf.ZVector
	local h = size * .5
	return V(math.abs(x.X) * h.X + math.abs(y.X) * h.Y + math.abs(z.X) * h.Z, math.abs(x.Y) * h.X + math.abs(y.Y) * h.Y + math.abs(z.Y) * h.Z,
		math.abs(x.Z) * h.X + math.abs(y.Z) * h.Y + math.abs(z.Z) * h.Z)
end
Skins.reach = reach
local function inside(p, box, pad)
	local a, b = box[1], box[2]
	pad = pad or 0
	return p.X >= a.X - pad and p.Y >= a.Y - pad and p.Z >= a.Z - pad and p.X <= b.X + pad and p.Y <= b.Y + pad and p.Z <= b.Z + pad
end
Skins.inside = inside
-- Every part by one of those names in there. from is the thing they hang on, if only its.
function Set:named(names, box, front, from)
	local out = {}
	for _, name in names do
		for _, row in self.by[name] or {} do
			if row.hull or row.front ~= front then continue end
			if from and not row.part:IsDescendantOf(from) then continue end
			if box and not inside(row.cf.Position, box) then continue end
			table.insert(out, row)
		end
	end
	return out
end
-- The bodies by that name, nearest the gate first and then from the left.
function Set:hulls(name, front)
	local out = {}
	for _, row in self.by[name] or {} do if row.hull and row.front == front then table.insert(out, row) end end
	table.sort(out, function(a, b)
		local p, q = a.cf.Position, b.cf.Position
		if math.abs(p.Z - q.Z) > .1 then return p.Z > q.Z end
		return p.X < q.X
	end)
	return out
end
-- Everything that hangs on something.
function Set:under(name, front)
	local at = if front and self.frames[front] then self.frames[front] else self.model
	local owner = at:FindFirstChild(name, true) or self.model:FindFirstChild(name, true)
	local out = {}
	if owner then
		for _, row in self.rows do if not row.hull and (row.part == owner or row.part:IsDescendantOf(owner)) then table.insert(out, row) end end
	end
	return out, owner
end
function Skins.bounds(parts)
	local low, high = V(1, 1, 1) * math.huge, V(1, 1, 1) * -math.huge
	for _, row in parts do
		local h = reach(row.cf, row.size)
		low, high = low:Min(row.cf.Position - h), high:Max(row.cf.Position + h)
	end
	return low, high
end
-- A box on the other side of the car, by turning it round where it stands or in a mirror.
local function moved(box, by)
	local a, b = box[1], box[2]
	local low, high = V(1, 1, 1) * math.huge, V(1, 1, 1) * -math.huge
	for _, x in {a.X, b.X} do for _, y in {a.Y, b.Y} do for _, z in {a.Z, b.Z} do
		local p = by(V(x, y, z))
		low, high = low:Min(p), high:Max(p)
	end end end
	return {low, high}
end

-- Where the steel that something hangs on is at rest. What only comes and goes has no Home,
-- and is where it stands.
function Set:home(on)
	local home = on and on:GetAttribute("Home")
	if home then return self.base:ToObjectSpace(home) end
	local core = on and (if on:IsA("BasePart") then on else on.PrimaryPart)
	return core and self.at[core] and self.at[core].cf or nil
end
-- Where each of a row goes: {cf, twin, on (a moving thing or nothing), hides, box}.
function Set:sites(row)
	local out = {}
	if row.each then
		local e = row.each
		for _, p in self.by[e.part] or {} do
			if p.front ~= row.front or p.hull then continue end
			if e.size and (p.size - e.size).Magnitude > .01 then continue end
			local cf = p.cf * e.off
			-- Something that turns has been left at some angle or other.
			if e.flat then cf = C(cf.Position) end
			-- One after another by their numbers, each so much further round than the last.
			if e.round then cf *= A(0, (tonumber(string.match(p.mover and p.mover.Name or "", "%d+$")) or 1) * e.round - e.round, 0) end
			local hidden = if row.leave then {} else {p}
			for _, name in row.hides do
				for _, q in self.by[name] or {} do
					if not q.hull and q.front == row.front and (q.cf.Position - p.cf.Position).Magnitude <= e.within + (if row.long then 5.2 else 0) then
						-- Of two long things side by side, the nearer.
						local off = p.cf:PointToObjectSpace(q.cf.Position)
						if not row.long or (off * (if row.long == "X" then V(0, 1, 1) else V(1, 1, 0))).Magnitude <= e.within then table.insert(hidden, q) end
					end
				end
			end
			table.insert(out, {cf = cf, on = p.mover, hides = hidden, from = p})
		end
		-- The same order on every machine, whatever order it came over the wire in.
		table.sort(out, function(a, b)
			local p, q = a.cf.Position, b.cf.Position
			if math.abs(p.Y - q.Y) > .01 then return p.Y < q.Y end
			if math.abs(p.Z - q.Z) > .01 then return p.Z < q.Z end
			return p.X < q.X
		end)
		return out
	end
	local ats = if typeof(row.at) == "CFrame" then {row.at} else row.at or {}
	for i, cf in ats do
		local site = {cf = cf, twin = row.twin and i == 2 or false, on = nil, hides = {}, index = i}
		local on = list(row.on)[i] or (type(row.on) == "string" and row.on or nil)
		if on then site.on = self.movers[on] or self.model:FindFirstChild(on, true) end
		site.shows = list(row.shows)[i]
		-- What it hides over there is what it hides here, on the other side.
		local box = row.box
		if row.boxes then box = row.boxes[i]
		elseif box and i > 1 then
			box = moved(box, if site.twin then function(p) return V(-p.X, p.Y, p.Z) end else function(p) return cf * (ats[1]:PointToObjectSpace(p)) end)
		end
		site.box = box
		if row.whole then site.hides = self:under(on or site.shows, row.front)
		elseif row.hides then site.hides = self:named(row.hides, box, row.front, if on then site.on else nil) end
		if row.maybe then site.maybe = self:named(row.maybe, box, row.front) end
		table.insert(out, site)
	end
	return out
end

-- Ways a sculptor may have measured it, and the box it ought to come out in. They were all
-- told the same thing and heard it differently. `made` says which of these each one is.
--   Car    in the frame of the car, where it stands
--   Site   from `at`, as it is written here. Back is the same with its face to the wall
--   Floor  from the floor under that. Turn and Nrut are Site with its ends to the sides
--   Grip   from the handle, as ClimbRules.grip has it
--   Run    from the first slab of the shaft that goes by, at rest
--   Home   from the thing it rides, as that is at rest, and Pivot from there but upright
-- and whatever else a row says in `also`. Something that is only stood somewhere has no box
-- to come out in, and `near` is so: it is wherever its middle is nearest to that place.
function Set:ways(row)
	local sites = self:sites(row)
	local _, mine = Skins.made(row)
	local out = {}
	for i, site in sites do
		if i > 1 and i ~= mine and (row.each or not (row.twin or row.on)) then continue end
		local low, high
		if row.about then
			low, high = row.about[1], row.about[2]
			if i > 1 then
				local box = moved(row.about, if site.twin then function(p) return V(-p.X, p.Y, p.Z) end else function(p) return site.cf * sites[1].cf:PointToObjectSpace(p) end)
				low, high = box[1], box[2]
			end
		elseif #site.hides == 0 then
			if row.each then continue end
			low, high = site.cf.Position, site.cf.Position
		else low, high = Skins.bounds(site.hides) end
		local near = low == high
		local cf = site.cf
		local function way(name, at) table.insert(out, {name = name, side = i, cf = at, low = low, high = high, near = near or nil, face = cf.LookVector}) end
		way("Car", CFrame.identity)
		way("Site", cf)
		way("Back", cf * back)
		way("Floor", C(0, -cf.Position.Y, 0) * cf)
		way("Turn", cf * A(0, PI / 2, 0))
		way("Nrut", cf * A(0, -PI / 2, 0))
		local on = list(row.on)[i] or (type(row.on) == "string" and row.on or nil)
		for name, at in row.also or {} do way(name, at) end
		local grip = on and (Rules.Grips :: any)[on]
		if grip then way("Grip", CFrame.lookAt(grip.at, grip.at + grip.out)) end
		if row.front == "Shaft" then way("Run", self:home(self.movers.Run)) end
		local home = site.on and self:home(site.on)
		if home then
			way("Home", home)
			way("Pivot", C(home.Position) * cf.Rotation)
			way("Core", C(home.Position))
		end
	end
	return out
end
-- From a site to where the model's own origin has to be put, when it was measured that way
-- at side `side` of the row, and whether it has to be the other hand of it. frame is what
-- pack.py wrote on it.
function Set:origin(row, sites, i, frame, side)
	local site = sites[i]
	local from = sites[side or 1] or sites[1]
	local other = site.twin ~= from.twin
	if not frame or frame == "Site" then return site.cf, other end
	local at
	for _, way in self:ways(row) do if way.name == frame and way.side == side then at = way.cf break end end
	if not at then return site.cf, other end
	if from == site then return at, false end
	-- The same thing over here as it was over there.
	if other then return Skins.twin(at), true end
	return site.cf * from.cf:Inverse() * at, false
end

return Skins
