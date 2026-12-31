--!strict
-- What they see in The Climb that nobody tells them about, and when.
--
-- Everything is dealt here from three numbers: the night's, the try's and the slot's.
-- The same three give the same try, so it can be written down and looked for. Nothing
-- in here keeps time, draws or makes a sound: ClimbHaunt shows it and ClimbDread is
-- heard. Read .local/horror/climb-work/dread/plan.md for why.
--
-- Two rules are kept by the sums and not by whoever reads them. Nothing is in the same
-- place on two tries running: that is turn(). And no two of a crew have the same thing
-- to themselves at the same moment: that is the order of plan.mine.
--
-- Places are in the frame of the car, as ClimbRules has it. Studs.
local V = Vector3.new

export type Row = {kind: string, x: number, which: number, lift: boolean?, up: boolean?, back: boolean?,
	reach: boolean?, near: boolean?, mark: number?, many: number?}
export type Plan = {
	seed: number, try: number, slot: number, worse: number,
	-- The black, and what is different about the car when the lamps come up.
	breath: Vector3, tally: number, palms: number, glove: number,
	-- How he goes by, in the first three seconds of going up, and on which side.
	pass: string, side: number,
	-- Which face the wall has tonight, and whose mark is on it.
	wall: string, mark: number?,
	-- What comes through the roof the first time he strikes, the second, and on.
	claws: {string},
	-- What this one person is shown on the roof, in order, and where.
	mine: {string}, eye: number, corner: number, voice: number,
	-- The stuck floor.
	fingers: boolean, watcher: number, hello: boolean, hose: boolean, stands: number?,
}

local Omens = {
	-- Seconds. How long everything stops for, before the worst of it.
	Hush = .5,
	-- Strokes in the tally on the first night down. There were four of them.
	Four = 4, Most = 40,
	-- The palms on the inside, one more every try, and nearer to where they stand. Each is
	-- a place, the way it faces out of the steel, and how far round it is.
	Palms = table.freeze({
		{V(-9.84, 7, 2.2), V(1, 0, 0), .3}, {V(9.84, 7.7, 2.2), V(-1, 0, 0), -.4}, {V(-.3, 9.2, 17.93), V(0, 0, -1), .1},
		{V(-9.84, 6, 15.7), V(1, 0, 0), -.7}, {V(9.84, 8.7, 9), V(-1, 0, 0), .5}, {V(9.84, 6.2, 15.7), V(-1, 0, 0), .2},
		{V(-4.3, 11.8, 10.2), V(0, -1, 0), .4}, {V(4.3, 11.8, 12.6), V(0, -1, 0), 2.6}, {V(-4.3, 11.8, 13), V(0, -1, 0), -1.1},
		{V(2.15, 4.2, 17.93), V(0, 0, -1), -.2}, {V(-1.5, .1, 15.2), V(0, 1, 0), .2}, {V(1.6, .1, 13.4), V(0, 1, 0), -.3},
	}),
	-- The tally, on the back wall beside the starter: the first stroke of it, how far to the
	-- next and to the next row, and how many fives there are in a row.
	Tally = table.freeze({at = V(-1.36, 4.86, 17.93), step = .1, five = .56, row = .56, fives = 3, tall = .4}),
	-- And a glove, which nobody is ever seen to move. Place, and which way the fingers go.
	-- From the fifth try on it is on the handle of the starter, and goes round with it.
	Glove = table.freeze({
		{V(-5.2, .16, 1.1), V(.3, 0, 1)}, {V(-6.9, .16, 4.4), V(-.8, 0, .6)}, {V(-6.4, .16, 8.2), V(.2, 0, 1)}, {V(3.1, .16, 9.4), V(.2, 0, 1)},
		{V(2.6, .16, 12.2), V(-.5, 0, 1)}, {V(1.5, .16, 14.2), V(-.3, 0, 1)}, {V(.9, .16, 15.6), V(-.2, 0, 1)}, {V(.35, .16, 16.3), V(0, 0, 1)},
	}),
	-- The slots high in the sides that a face is seen in, front to back, and the corners
	-- there is one more of them standing in.
	Slots = table.freeze({1.75, 4.65, 7.55, 10.45, 13.35, 16.25}),
	Corners = table.freeze({V(-8.7, 0, 16.6), V(8.7, 0, 13.9), V(-8.7, 0, 1.6), V(8.6, 0, 11.6)}),
	-- Where the claws come through for each thing he breaks, which is the middle of the plate
	-- over whoever has to mend it, and what the set calls that plate.
	Holes = table.freeze({ClimbBrakeL = V(-8.1, 11.84, 4.95), ClimbBrakeR = V(8.1, 11.84, 4.95), ClimbBreaker = V(4.3, 11.84, 16.35)}),
	Plates = table.freeze({ClimbBrakeL = "Roof21", ClimbBrakeR = "Roof25", ClimbBreaker = "Roof64"}),
	-- On the wall of the shaft, between the rails, and clear of what is on it.
	Lanes = table.freeze({.2, -2.5, 2.7, 7.5}),
	-- The suits on the rail: how far to either side of the middle of a lane, how high the
	-- hook is and how far from one to the next. A run leaves out whatever stands there.
	Rail = table.freeze({aside = 2.9, high = 6.8, gap = 4.2}),
	Suits = table.freeze({
		-- x of the lane, from z, to z.
		{-15, -15.5, -45}, {-21, -54, -84}, {21, -84, -54}, {15, -45, -15.5},
	}),
	-- What is run round there, as x0, z0, x1, z1, with room for an elbow.
	Clear = table.freeze({
		{-19.5, -24.6, -16, -19}, {-13.6, -32.4, -10.5, -28}, {-19.5, -39.2, -16, -34}, {-19.6, -42.6, -10.4, -39.4},
		{-25.5, -71.4, -16.5, -66}, {-25.5, -78.4, -22, -73.6}, {-25.5, -62.8, -22.6, -53.4},
		{10.5, -25, 14, -19.8}, {16, -34.5, 19.5, -29}, {10.5, -42, 13.6, -37.6}, {22, -59.6, 25.5, -54}, {16.5, -67, 19.6, -62.6}, {22, -76.4, 25.5, -71},
	}),
	-- And the beams that are over each lane. A hanger is to one side of them.
	Beams = table.freeze({{-18.4, -26.6, -33.2}, {-65.6, -72.4, -79.4}, {-61, -69, -79.4}, {-18.4, -36, -45}}),
	-- The beacons down the way out, in the order they are run under, and the ones back.
	Out = table.freeze({1, 2, 3, 4}), Home = table.freeze({5, 6, 7}),
	-- Under the water by the wall, all along the second lane out. It is a hose.
	Hose = table.freeze({V(-18.1, .05, -53.5), V(-17.6, .05, -57), V(-18.3, .05, -61), V(-17.9, .05, -64), V(-19.4, .05, -65.9), V(-20.1, .05, -68.7), V(-19.2, .05, -71.7), V(-17.7, .05, -74), V(-17.9, .05, -78), V(-17.4, .05, -83)}),
	-- At the top, across the only way out, with their toes to the lift. There is room for one
	-- body between any two of them, and none to go round.
	Boots = table.freeze({V(-4.5, .02, -10), V(-1.5, .02, -10), V(1.5, .02, -10), V(4.5, .02, -10)}),
	-- Once in a night, and the first try each of them may be in.
	Once = table.freeze({Hello = 0, Hose = 1, Stands = 1, Carries = 1}),
	-- What there is for one person at a time.
	Kinds = table.freeze({"Eye", "Palm", "Extra", "Breath", "Drip", "Voices"}),
}

-- Dice ---------------------------------------------------------------------------------
-- 0 up to 1, from any few whole numbers, the same on every machine there is.
function Omens.hash(seed: number, a: number, b: number?, c: number?): number
	local n = 7919
	for _, k in {seed, a, b or 0, c or 0} do
		n = (n * 48271 + (k % 1000003) * 7907 + 12289) % 2147483647
		n = (n * 16807 + 3) % 2147483647
	end
	return n / 2147483647
end
local hash = Omens.hash
local function whole(seed: number, a: number, b: number?, c: number?, n: number): number
	return math.floor(hash(seed, a, b, c) * n) % n
end
-- A pack of n, shuffled.
function Omens.deal(seed: number, salt: number, n: number): {number}
	local out = table.create(n)
	for i = 1, n do out[i] = i end
	for i = n, 2, -1 do
		local j = whole(seed, salt, i, nil, i) + 1
		out[i], out[j] = out[j], out[i]
	end
	return out
end
-- One of n for this time round, and never the one it was the time before: every one of
-- them once, and then the pack is shuffled again. salt is what it is for.
function Omens.turn(seed: number, salt: number, time: number, n: number): number
	if n < 2 then return 1 end
	local first = whole(seed, salt, 71, nil, n)
	if n == 2 then return (first + time) % 2 + 1 end
	local round, i = time // n, time % n + 1
	local pack = Omens.deal(seed, salt * 613 + round, n)
	-- What the last one ended on is never what this one begins on.
	if round > 0 and Omens.deal(seed, salt * 613 + round - 1, n)[n] == pack[1] then pack[1], pack[2] = pack[2], pack[1] end
	return pack[i]
end
local turn = Omens.turn
-- Whether a thing that is only ever seen once may be in this try. It is put off for a
-- try or two on some nights.
function Omens.due(seed: number, id: string, try: number): boolean
	local from = (Omens.Once :: any)[id]
	return try >= from + (if from > 0 then whole(seed, 900 + #id, string.byte(id), nil, 3) else 0)
end

-- One try ------------------------------------------------------------------------------
local BREATHS = {V(1.1, .1, 1), V(-1.1, .1, 1), V(0, 1.3, .6), V(-.5, -.9, 1.2)}
-- The faces of the wall. After the first time through they are dealt again, without the
-- one that explains it.
local WALLS = {"First", "Strands", "Backs", "Feet", "Mark", "Mark", "Nobody", "Nobody", "Nobody"}
local AGAIN = {"Mark", "Backs", "Nobody", "Feet"}
local WAYS = {"Stops", "Slots", "Past", "Nobody"}
-- Out of one of those lists, on the first try that is dealt from it: not what they have
-- just had, and not what they are going to have next.
local function fresh(list: {string}, seed: number, salt: number, try: number, first: number, was: string): string
	local id = list[turn(seed, salt, try, #list)]
	if try ~= first or id ~= was then return id end
	local after = list[turn(seed, salt, try + 1, #list)]
	for _, other in list do if other ~= was and other ~= after then return other end end
	return id
end

function Omens.plan(seed: number, try: number, slot: number, spent: {[string]: boolean}?): Plan
	local done: {[string]: boolean} = spent or {}
	local function once(id: string): boolean return not done[id] and Omens.due(seed, id, try) end
	-- He goes straight up the middle of the gate the first time. They have to see what it
	-- is that lands on the roof.
	local pass = if try == 0 then "Past" elseif once("Carries") then "Carries" else fresh(WAYS, seed, 11, try, 1, "Past")
	local wall = WALLS[try + 1] or fresh(AGAIN, seed, 13, try, #WALLS, WALLS[#WALLS])
	local claws = {}
	-- One hand over the first brake, then alternate.
	for k = 1, 32 do
		local dice = hash(seed, 19, try, k)
		claws[k] = if k % 2 == 1 then (if k == 1 or try < 2 then "Hand" elseif dice < .34 then "Both" elseif dice < .58 then "Finger" else "Hand")
			else ""
	end
	-- Everybody goes round the same ring of them, from a different place in it.
	local kinds, ring = Omens.Kinds, Omens.deal(seed, 23, #Omens.Kinds)
	local start, way = turn(seed, 29, try, #kinds), if hash(seed, 31, try) < .5 then 1 else -1
	local mine = table.create(#kinds)
	for i = 0, #kinds - 1 do mine[i + 1] = kinds[ring[(start + slot + i * way) % #kinds + 1]] end
	return table.freeze({
		seed = seed, try = try, slot = slot, worse = math.min(1, try / 9),
		breath = BREATHS[turn(seed, 31 + slot, try, #BREATHS)],
		tally = math.min(Omens.Most, Omens.Four + try), palms = math.min(#Omens.Palms, try), glove = math.min(#Omens.Glove, try),
		pass = pass, side = if turn(seed, 37, try, 2) == 1 then 1 else -1,
		wall = wall, mark = if wall == "Mark" then slot else nil,
		claws = table.freeze(claws),
		mine = table.freeze(mine),
		eye = turn(seed, 41 + slot, try, #Omens.Slots), corner = turn(seed, 47 + slot, try, #Omens.Corners),
		voice = turn(seed, 53, try, 4),
		fingers = try % 2 == whole(seed, 59, nil, nil, 2) or try == 0,
		watcher = turn(seed, 61, try, 4),
		hello = once("Hello"), hose = once("Hose"), stands = if once("Stands") then whole(seed, 67, try, nil, 3) + 2 else nil,
	}) :: any
end

-- The wall outside ----------------------------------------------------------------------
-- What there is between one lit landing and the next. height is the needle, k is which
-- landing, counted from wherever they set out, and seen is how many of each kind they
-- have been past this time. nil is concrete.
-- With four of them on it the roof is ten landings long and no more, and every one of these
-- has to have been gone past by the end.
local FIRST = {{.13, nil}, {.20, "Palms"}, {.26, "Smear"}, {.32, "Strands"}, {.38, "Boots"}}
function Omens.wall(plan: Plan, stage: string, height: number, k: number, seen: {[string]: number}): Row?
	local seed, face = plan.seed, plan.wall
	local dead, boots = seen.Dead or 0, seen.Boots or 0
	local function row(kind: string, more: any?): Row
		-- A smear is all the one smear, however long it goes on for.
		local lane = if kind == "Smear" then turn(seed, 107, plan.try, #Omens.Lanes) else turn(seed, 101 + plan.try, k, #Omens.Lanes)
		local out: any = {kind = kind, x = Omens.Lanes[lane], which = (dead % 3) + 1}
		for key, value in more or {} do out[key] = value end
		return out
	end
	local dice = hash(seed, 103, plan.try, k)
	-- By the strength of their arms, at the end of it, there is somebody at every one, and
	-- they have all looked up.
	if stage == "Pull" then
		return row("Dead", {lift = true, up = face == "Feet", mark = plan.mark, reach = dice < .4})
	end
	if face == "First" then
		for _, band in FIRST do
			if height >= band[1] :: number then continue end
			if not band[2] then return nil end
			-- One pair. That is what is wrong with them.
			return row(if band[2] == "Boots" and boots > 0 then "Strands" else band[2] :: string)
		end
		-- One, and another, and the third of them.
		if dead < 3 and height >= .38 + .04 * dead - .001 then return row("Dead", {lift = dead == 2, reach = dead == 1}) end
		return if dice < .5 then row("Strands") else row("Palms")
	elseif face == "Strands" then
		if height < .14 then return row("Smear") end
		if height < .19 then return row("Place") end
		if dead < 5 and height >= .20 + .055 * dead then return row("Dead", {lift = dead >= 3, reach = dice < .5}) end
		return if dice < .3 and boots < 1 then row("Boots") elseif dice < .6 then row("Smear") else row("Strands")
	elseif face == "Backs" then
		-- With their faces to it, but for one.
		if dead < 6 and height >= .13 + .06 * dead then return row("Dead", {back = dead ~= 3, lift = dead == 3}) end
		return if dice < .5 then row("Palms") else row("Strands")
	elseif face == "Feet" then
		if dead < 6 and height >= .13 + .06 * dead then return row("Dead", {up = true, near = dead == 2 or dead == 4, lift = dead == 4, reach = true}) end
		return if dice < .4 then row("Smear") else row("Strands")
	elseif face == "Mark" then
		if dead < 7 and height >= .11 + .055 * dead then return row("Dead", {mark = plan.mark, lift = dead >= 4, reach = dead % 2 == 1}) end
		return if dice < .3 and boots < 2 then row("Boots") else row("Strands")
	end
	-- Nobody. Where they were, and then where they are.
	if height >= .46 then return if dead < 4 then row("Dead", {many = 4, lift = true, x = 0}) else row("Place") end
	return if dice < .7 then row("Place") else nil
end

-- Where a hanger is on the stuck floor, and in which lane. Nothing hangs in anything
-- else, or where somebody has to turn.
function Omens.rail(): {{at: Vector3, lane: number}}
	local out = {}
	local rail = Omens.Rail
	for lane, run in Omens.Suits do
		local x, from, to = run[1], run[2], run[3]
		local n = math.floor(math.abs(to - from) / rail.gap)
		for i = 0, n do
			local z = from + (to - from) * i / n
			for _, beam in Omens.Beams[lane] do
				if math.abs(z - beam) < 1.1 then z = beam + (if z < beam then -1.1 else 1.1) end
			end
			-- By turns to one side and the other. Two long rows, seen from either end.
			local at = V(x + (if i % 2 == 0 then -1 else 1) * rail.aside, rail.high, z)
			local free = true
			for _, box in Omens.Clear do
				if at.X > box[1] - .7 and at.X < box[3] + .7 and at.Z > box[2] - .7 and at.Z < box[4] + .7 then free = false end
			end
			if free then table.insert(out, {at = at, lane = lane}) end
		end
	end
	for _,x in {-10,-6.5,-3,3,6.5,10} do
		table.insert(out,{at=V(x,rail.high,-92),lane=5})
	end
	return out
end

return table.freeze(Omens)
