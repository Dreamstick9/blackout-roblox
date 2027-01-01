--!strict
-- The Climb. The last three minutes, in a lift, with it.
--
-- All night the way to live was to be slow and quiet. In here it knows where they
-- are, and the way to live is to be quick and loud. Read BLACKOUT-Development/
-- TheClimb.md first. This is every number and every name in it, and nothing here
-- keeps time or touches the scene. The server, the set, the creature, the view and
-- the sound all read this file and none of them keeps a copy.
--
-- One frame for everything: the car's. Its origin is on the floor in the middle of
-- the sill. +Z goes back into the car, -Z out through the gate, and +X is to the
-- right of somebody standing in the car and looking out of it. Studs and seconds.
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local PI = math.pi

local Rules = {
	-- Where the car stands in the world. High over the building, so nothing in the
	-- building can hear it, reach it or see it.
	Base = C(0, 420, 0),

	-- The car, inside. The opening is 14 wide and 10 high in the front.
	Half = 10, Deep = 18, Tall = 12, Open = 7, Head = 10,
	-- Middle and size of the zone that counts as being in it.
	Zone = V(0, 5, 9), ZoneSize = V(20, 10, 18),
	Spawns = table.freeze({V(-3, 3.35, 9), V(3, 3.35, 9), V(-3, 3.35, 13), V(3, 3.35, 13)}),

	-- What a hand goes to. at is the handle, out is the way the person faces it FROM
	-- (the handle's own -Z points at whoever works it). Every one is a Part under
	-- world.Handles with this name. Rows with a solver are Haul rows: a hand on one is all
	-- it wants, and Contracts.Hands says how long it takes. Press rows are one tap of Use.
	Grips = table.freeze({
		-- The two leaves of the gate. at 0 is wide open and 1 is shut.
		ClimbLeafL = table.freeze({at = V(-3.1, 3.9, .75), out = V(0, 0, 1), label = "Shut the door", solver = "Slide", axis = V(1, 0, 0), travel = 3}),
		ClimbLeafR = table.freeze({at = V(3.1, 3.9, .75), out = V(0, 0, 1), label = "Shut the door", solver = "Slide", axis = V(-1, 0, 0), travel = 3}),
		-- The hand starter for the motor, in the middle of the back wall.
		ClimbStarter = table.freeze({at = V(0, 3.9, 16.9), out = V(0, 0, -1), label = "Turn the crank", solver = "Spin"}),
		-- Two brakes, a breaker, and the chain that shuts the hatch.
		ClimbBrakeL = table.freeze({at = V(-9, 4.5, 6.5), out = V(1, 0, 0), label = "Pull the brake", solver = "Slide", axis = V(0, -1, 0), travel = 1.8}),
		ClimbBrakeR = table.freeze({at = V(9, 4.5, 6.5), out = V(-1, 0, 0), label = "Pull the brake", solver = "Slide", axis = V(0, -1, 0), travel = 1.8}),
		ClimbBreaker = table.freeze({at = V(6, 4.4, 17), out = V(0, 0, -1), label = "Push the breaker up", solver = "Slide", axis = V(0, 1, 0), travel = 1.1}),
		ClimbHatch = table.freeze({at = V(4.2, 5, 9), out = V(0, 0, -1), label = "Shut the hatch", solver = "Slide", axis = V(0, -1, 0), travel = 4.2}),
		-- Bare metal to beat on. It goes to where the noise is.
		ClimbBangL = table.freeze({at = V(-9.3, 3.9, 12.5), out = V(1, 0, 0), label = "Bang on the wall", press = true}),
		ClimbBangR = table.freeze({at = V(9.3, 3.9, 12.5), out = V(-1, 0, 0), label = "Bang on the wall", press = true}),
		-- The stuck floor. This is what is holding the lift.
		ClimbRelease = table.freeze({at = V(0, 4.2, -92.6), out = V(0, 0, 1), label = "Pull the red lever", solver = "Slide", axis = V(0, -1, 0), travel = 1.8}),
		-- The box beside the gate that reads the foreman's band, and two hand cranks.
		ClimbReader = table.freeze({at = V(8.4, 3.8, 1.4), out = V(0, 0, 1), label = "Take the wristband", press = true}),
		ClimbHoistL = table.freeze({at = V(-9, 3.9, 9.6), out = V(1, 0, 0), label = "Turn the crank", solver = "Spin"}),
		ClimbHoistR = table.freeze({at = V(9, 3.9, 9.6), out = V(-1, 0, 0), label = "Turn the crank", solver = "Spin"}),
	}),

	-- The hatch in the roof, and how far round its middle an arm reaches down.
	Hatch = V(0, 12, 9), HatchHalf = 2.4, HatchReach = 5.5,
	-- Where it is when it is at a thing. The root of the creature goes here: 1.6
	-- over what it stands on. On the roof nobody sees it, but for the hatch.
	Marks = table.freeze({
		Door = V(0, 1.6, -1.9),
		ClimbBrakeL = V(-7.4, 14, 6.5), ClimbBrakeR = V(7.4, 14, 6.5),
		ClimbBreaker = V(6, 14, 15.5), ClimbHatch = V(0, 14, 9),
		ClimbBangL = V(-7.4, 14, 12.5), ClimbBangR = V(7.4, 14, 12.5),
		Sill = V(0, .4, -1.5), Inside = V(0, 1.6, 2.6), Below = V(0, -60, -2.2),
	}),

	-- The stuck floor, in the same frame, level with the car. Out by the left lane,
	-- across, the release, across, and back by the right lane. The left lane is shut
	-- behind them by a shutter as the release comes down. Points are on the floor.
	Lane = 8,
	Out = table.freeze({V(0, 0, -7), V(-15, 0, -12), V(-15, 0, -46), V(-21, 0, -52), V(-21, 0, -84), V(0, 0, -88)}),
	Back = table.freeze({V(0, 0, -88), V(21, 0, -84), V(21, 0, -52), V(15, 0, -46), V(15, 0, -12), V(0, 0, -7), V(0, 0, 4)}),
	Shutter = V(-15, 0, -41),
	-- It comes in here as the release comes down, and goes the way they go.
	Burst = V(-21, 0, -58),
	-- Outside, at the top. Where they walk out to.
	Yard = V(0, 0, -34),

	-- The order of things. Stage is one of these names, on the model and in the state.
	--   Jolt   black. It has stopped and something is on it
	--   Doors  its arms are through the gate. Hold it shut, start the motor
	--   Rise   a few seconds of nothing but going up. Next says what is after it
	--   Roof   it is over their heads, breaking things. Mend each one
	--   Jam    it has stopped dead and the gate is opening on a floor
	--   Halt   out, pull the release, back before the gate shuts
	--   Pull   it is climbing in. The band goes out, and then up by hand
	--   Fall   it is over. The lift is going down
	--   Dawn   up, and the gate opens on the morning
	Stages = table.freeze({"Jolt", "Doors", "Rise", "Roof", "Jam", "Halt", "Pull", "Fall", "Dawn"}),
	Jolt = 2.4, JoltAgain = 1.1, Rise = 3.4, Jam = 1.8, Fall = 1.5,
	-- The morning, and the soonest that it can be over when they have all walked out into it:
	-- the doors have to shut behind them, and the needle has to go round.
	Dawn = 14, Walked = 12.5,
	-- How long the page of a failed try stands before the next one begins. The night's
	-- own is over three. Out of the grip or off the end of a fall, this and JoltAgain
	-- are all there is before its arms are in the gate again.
	Again = 1.1,
	-- A frame longer than this is somebody's machine and not somebody's mistake, and
	-- the rest of it never happens. Between frames nothing goes further than Slice.
	Hitch = .5, Slice = .05,
	-- After it has taken somebody, this long before it is at anything else.
	Lull = .7,
	-- What the needle over the gate says as each begins. 1 is the top.
	Height = table.freeze({Jolt = .04, Doors = .04, Rise = .04, Roof = .10, Jam = .56, Halt = .56, Pull = .72, Dawn = 1}),

	-- Everything below with four numbers is by how many are standing when the stage
	-- begins. One person is given fewer things at once and longer to hear them coming.

	-- The doors. How much of the whole way each leaf is pushed open in a second with
	-- nobody on it, and what is left of that against a hand that is shutting it. A leaf
	-- that is home stays home for a while. Alone, only one leaf gives.
	-- Shut, it stays shut for Latch, which is a good while: long enough to get to the crank and
	-- have half of it done. And from there it takes two seconds and more before an arm fits.
	-- For the first Ready seconds it only has its hands on them, so that people who have never
	-- seen this can look at it and read what is wanted of them.
	Push = table.freeze({.10, .12, .15, .17}), Brace = .3, Home = .97, Latch = 8, Ready = 3, Leaves = table.freeze({1, 2, 2, 2}),
	-- An arm comes at whoever is this near the gap once it is this wide, and it can be
	-- seen coming for Wind seconds. Open past Through, and it is coming in.
	ArmGap = .35, ArmNear = 4.6, ArmWind = 1, ArmRest = 1.6, Through = .95, ThroughFor = 1.5,
	-- A leaf that goes home with an arm of its through the gate goes home on the arm, if there
	-- is no more than Pinch of a way left for it. It has that back, and both of its hands off
	-- the leaves, and nothing pushes for Flinch seconds.
	Pinch = 1.7, Flinch = 2,
	-- Where the leaves are when the lamps come back, and once it has had somebody
	-- through them.
	Ajar = .7, Spared = .75,
	-- One lap of any crank in here, before the gain for how many there are. They all go
	-- round at one pace, and two people on one crank are worth Mate.
	Lap = .05, Mate = 1.5,
	-- Seconds on the crank for one of them by himself: 11, 14, 15 and 15.
	StarterGain = table.freeze({.94, .74, .72, .70}),

	-- The roof. Seconds of motor it takes, and the motor stands still while anything
	-- is broken. It is heard going over to a thing for Warn seconds before it breaks.
	-- It breaks as many as AtOnce with only Double between them, and then it waits until
	-- they are all mended, and Gap after that, before it is off again. There are never more
	-- than Quiet seconds up there with nothing broken and nothing about to be.
	-- The third lamp comes into sight after a repair, then stands level with the gate.
	-- Within the same 3.85 seconds, leave a stroke clear of the sill before the next strike.
	Portrait = table.freeze({Height = .43, Approach = .35, Hold = 3.2, Release = .3, Speed = 54}),
	Motor = table.freeze({37, 33, 27, 27}), Warn = table.freeze({1.5, 1.15, 1.1, 1.1}), Gap = table.freeze({1.35, .16, .6, .5}), AtOnce = table.freeze({1, 1, 2, 2}), Double = .05, Quiet = 2.4,
	-- By the end the gaps are this much shorter. And from PairFrom of the way somebody who is
	-- alone has two at once now and then as well, and nobody has more than Tight of the time
	-- to mend a thing that they had until then.
	Hurry = .55, PairFrom = 2/3, Tight = .84,
	-- How long there is to mend each thing once it is broken, and how much of that they are
	-- given. A crew has more hands, and somebody is always nearer to it.
	-- Learn is what there is more of it of every kind that nobody has mended yet. Who has never seen
	-- a hatch has to find out first what one is.
	Learn = 8,
	Window = table.freeze({ClimbBrakeL = 5, ClimbBrakeR = 5, ClimbBreaker = 5.3, ClimbHatch = 5.4}), Share = table.freeze({1.06, .92, .81, .8}),
	-- Three cables. One goes for a brake or a breaker missed, and Slip of the height
	-- with it. With none left they fall. A hatch missed costs whoever is nearest it.
	Cables = 3, Slip = .04,
	-- The motor holds what it has got, but a brake that is off lets some of it go again,
	-- in seconds of motor a second.
	Slipping = .2,
	-- Beating on the wall. It goes over there and leaves what it was about to do, and it is
	-- off again to something else. It will not be had twice running inside Deaf seconds.
	Lure = .35, Deaf = 10,

	-- The stuck floor. Seconds before it stops waiting for them to pull the release,
	-- and from then until the gate has shut by itself. A hand inside can hold a leaf.
	Dawdle = 34, Close = table.freeze({11.2, 8.8, 7.2, 6.6}), HoldOpen = .25,
	-- With everybody in who is coming, it goes this many times as fast.
	Aboard = 3,
	-- A sprint is 21. It is behind them by however far Burst is from the release.
	Chase = 26, ChaseFrom = .9,
	-- On the way back from the lever, for as long as nobody has made it: how fast he is behind them,
	-- which leaves a stop at every corner for somebody who does not know the way, and how many times
	-- as long the gate takes. Heels is how fast he is there once somebody has.
	Behind = 15, Slower = 1.7, Heels = 21,
	-- Seconds that nobody is had through the gate once all of them are back in, and the first time.
	Spare = 1.2, Spares = 6,

	-- The last of it. Hands over the sill, then a head, then all of it. After that it
	-- takes one of them every Feed seconds for as long as the band is ticking in here.
	Climbing = 5.4, Feed = 2.2,
	-- Whoever has the band in their hand is the one it wants, this long after they
	-- took it. Out past the sill, it goes after it.
	Lunge = 2.1, OutZ = -.6, Dive = 1.3,
	-- The first time a crew ever gets this far nobody is lost for not knowing what it is for.
	-- Seconds of the stage before it takes anybody, the least there is with the band in a hand,
	-- and how long after the throw the needle cannot sink under where it began. From the
	-- second time on it is as quick as the numbers above.
	First = table.freeze({Climbing = 24, Lunge = 14, Hold = 20}),
	-- The band on the floor of the car: nobody is taken for this long, so somebody can get it.
	Dropped = 4,
	-- Thrown at the front of the car, it is out of the car. This is as far home as either leaf
	-- can still be when it goes by.
	Parted = .6,
	-- And then nothing is holding the lift up but arms. Where the pull starts, what it
	-- loses in a second, and how much a lap is worth, by how many are left when it goes
	-- out. Under zero they fall. Nobody turns it better than anybody else, so what loses it
	-- is coming late. In a crew one crank by itself only holds it, and one on each of them is enough.
	-- Least is how much of a lap is kept whatever it loses: one crank by itself holds it.
	PullFrom = .15, Least = .12, Drain = table.freeze({.043, .075, .1, .11}), HoistGain = table.freeze({1, .82, .88, .82}),

	-- How fast the shaft goes by. Down is negative. Only for looking at.
	Speed = table.freeze({Rise = 15, Roof = 17, Slip = -9, Snap = -30, Pull = 8, Drop = -14, Hoist = 26, Fall = -90}),

	-- Each try after the first is given this much more time, up to Most. Nobody is told.
	Mercy = .03, MercyMost = .15,
}

-- World frame of a point or of a handle.
function Rules.world(at: Vector3): Vector3
	return Rules.Base * at
end
function Rules.grip(name: string): CFrame
	local row = (Rules.Grips :: any)[name]
	local at = Rules.Base * row.at
	return CFrame.lookAt(at, at + Rules.Base:VectorToWorldSpace(row.out))
end
function Rules.inside(at: Vector3, pad: number?): boolean
	local p = Rules.Base:PointToObjectSpace(at) - Rules.Zone
	local h, more = Rules.ZoneSize * .5, pad or 0
	return math.abs(p.X) <= h.X + more and math.abs(p.Y) <= h.Y + 1 and math.abs(p.Z) <= h.Z + more
end
-- Anywhere in the whole of the set: the car, the roof, the shaft, the floor, the yard.
function Rules.within(at: Vector3): boolean
	local p = Rules.Base:PointToObjectSpace(at)
	return math.abs(p.X) <= 60 and p.Y >= -90 and p.Y <= 70 and p.Z >= -140 and p.Z <= 40
end
-- Whether the band goes out of the gate, for somebody who is there and looks that way. Anywhere
-- in the front half of the car does, and so does the box it came out of. The server decides by
-- this and the sign on the screen is green by it, with a little less room. Looking straight up
-- or down, it is the way the body is turned.
function Rules.outward(at: Vector3, look: Vector3, body: Vector3?, spare: number?): boolean
	local way = Rules.Base:VectorToObjectSpace(look) * V(1, 0, 1)
	if way.Magnitude < .25 and body then way = Rules.Base:VectorToObjectSpace(body) * V(1, 0, 1) end
	if way.Magnitude > .01 and way.Unit.Z < .1 - (spare or 0) then return true end
	local box = Rules.Base * (Rules.Grips :: any).ClimbReader.at
	local to = box - at - V(0, 1.48, 0)
	return (box - at).Magnitude <= 7 and to.Magnitude > .01 and look:Dot(to.Unit) > .76 + (spare or 0)
end
-- And which way it goes from there: always between the posts, whichever corner they are in.
function Rules.toss(at: Vector3): Vector3
	local p = Rules.Base:PointToObjectSpace(at)
	return Rules.Base:VectorToWorldSpace(V(-p.X, 0, math.min(-2, p.Z - 3) - p.Z).Unit)
end
function Rules.by(row: any, standing: number): number
	return row[math.clamp(standing, 1, 4)]
end
-- More time for people who keep being sent back.
function Rules.ease(tries: number): number
	return 1 + math.min(Rules.MercyMost, Rules.Mercy * math.max(0, tries))
end
-- Seconds to mend a thing in, for that many people on that try. done is how much of the
-- roof is behind them.
function Rules.window(name: string, standing: number, tries: number, done: number?, fresh: boolean?): number
	local late = if (done or 0) >= Rules.PairFrom then Rules.Tight else 1
	return (Rules.Window :: any)[name] * Rules.by(Rules.Share, standing) * Rules.ease(tries) * late + (if fresh then Rules.Learn else 0)
end
-- The gap between the leaves, in studs, for how shut each of them is.
function Rules.gap(left: number, right: number): (number, number)
	return -3 * (1 - left), 3 * (1 - right)
end

-- On the Climb model in world.Scenery, as attributes. Only what a client cannot work
-- out, and never more than ten times a second:
--   Stage, Next   strings from the list above
--   Began         workspace:GetServerTimeNow() when the stage began
--   Front         "Shaft", "Halt" or "Yard": what is outside the gate
--   Height        0 to 1, the needle
--   Speed         studs a second the shaft goes by. Down is negative
--   Lamps         "On", "Red", "Out"
--   Cables        3 to 0
--   At            the name in Marks it is at, or going to, "" for nowhere
--   Broken        names of what is broken now, with spaces between
--   Tries         tries so far, from 0
-- and on every handle that has something wrong with it, Alarm = true.
--
-- Cues, by ctx.emit(kind, position, detail). Positions are in the world:
--   ClimbStage(stage)      a new one has begun
--   ClimbArm(slot)         an arm is drawn back to come at somebody
--   ClimbLatch(name)       a leaf has gone home
--   ClimbPinch(slot)       and it has gone home on its arm. slot is who that was for
--   ClimbStart             the motor has caught
--   ClimbStep(mark)        its weight comes down on the roof. Position is where
--   ClimbWarn(name)        it has got to a thing and is about to break it
--   ClimbBreak(name)       it has. ClimbMend(name, by whom as "name slot")
--   ClimbSnap(left)        a cable has gone. left is how many there are now
--   ClimbBang(slot)        somebody beating on the wall
--   ClimbLure(name)        and it has gone to look
--   ClimbDeaf              and it has not
--   ClimbOpen, ClimbRelease(slot), ClimbBurst, ClimbShut   on the stuck floor
--   ClimbLeft(slot)        the lift has gone without them
--   ClimbClamber(1 to 3)   over the sill: hands, head, all of it
--   ClimbBand(slot)        out of the box. ClimbThrown(slot). ClimbDive
--   ClimbFall, ClimbTop
return table.freeze(Rules)
