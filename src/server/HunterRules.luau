--!strict
-- S01 encounter tuning and contact math. All distances are in studs.
-- No replication, wall clock, player instances or presentation in these functions.
local Rules = {
	-- Gait, studs a second. A sprint is 21 and lasts nine and a half seconds.
	Patrol = 8,
	Prowl = 7,
	Investigate = 12,
	Search = 6,
	Pursuit = 25,
	Rush = 32,
	Build = 1.6,
	Lost = 26,
	Scramble = 32,
	Startle = .3,
	-- Behind somebody it may have to hurry. Leaving, it goes head first and no
	-- faster than its arms will carry it. Backwards it can only shuffle.
	Follow = 15.5,
	Withdraw = 15,
	Back = 4.2,
	-- Getting up and getting down. It stops, it changes, and then it is still.
	-- HuskMotion draws them in the same time.
	Halt = .25,
	Rise = .95,
	Drop = .7,
	Still = 1.05,
	Stand = 2.25,
	-- The ear. Range minus route loss has to reach Hearing.
	Hearing = 8,
	Fix = 16,
	Close = 5.5,
	Pair = 1.2,
	Aware = .6,
	Silence = 1.1,
	Near = 36,
	Body = 7,
	Memory = 4,
	Approach = .32,
	Calm = 2.4,
	-- After the quiet of letting go, as long again before the next breath is heard as a hand
	-- needs to answer the word for it.
	Spare = .4,
	Panting = 1.1,
	LockerWinded = 17,
	Keen = 20,
	-- Used only where a context carries no Contracts. BlindEar compares them.
	Noise = table.freeze({
		Crouch=0, CrouchWet=12, Walk=22, WalkWet=30, Sprint=46,
		Breath=19, LowBreath=14, Winded=24, Locker=11, Gasp=30, Wind=26, Ask=34, Hide=14,
	}),
	-- The skin.
	Bump = 2.55,
	Stir = 3.2,
	-- It stops a body length short of the last thing it heard.
	Short = 3.4,
	-- Round something in the dark that it can only feel.
	Grope = 6.5,
	-- An ear on a locker door. Longer once the crew has made a habit of them.
	Check = 2.2,
	LongCheck = 5,
	Habit = 3,
	Doubt = 5,
	-- Its own lungs. The out-breath comes last in the cycle, and nothing let
	-- out under it is heard. Asleep it is slower and the out-breath longer.
	Cycle = 3.6,
	Out = 1.6,
	SleepCycle = 4.4,
	SleepOut = 2.4,
	Forgive = .2,
	-- Near enough to breathe with, and how long lungs that have just done it
	-- once will wait to do it again by themselves.
	Beside = 14,
	Wait = 1.2,
	-- Places it has walked to for nothing, by floor square.
	Square = 8,
	Learned = 2,
	-- Somebody is on the floor and there are others about.
	Settle = .1,
	Loom = 12,
	Leash = 40,
	Fetch = 40,
	Tow = 6,
	Nest = Vector3.new(82.5,12.5,75),
	-- What being caught alone is worth, by how often it has happened in the act.
	Alone = table.freeze({30, 12, 0}),
	Restart = 30,
	Finished = 20,
	-- A crew this loud is not followed. It is met at the next machine.
	Heat = 40,
	Cooled = 10,
	Quiet = 32,
	Above = 45,
	Drive = 29,
	Brake = 1.85,
	Range = 7.5,
	Tell = .08,
	Lock = .04,
	Sweep = .22,
	-- Seconds that he stands before he runs, in the first Poises chases of a night. One that he takes
	-- up again inside Cold seconds is the same one.
	Poise = 1.15, Poises = 4, Cold = 10,
	Lunge = 68,
	Reach = 8,
	Width = 1.8,
	Grip = 1.5,
	-- Blows count while the arms are still closing.
	BlowFrom = .35,
	BlowUntil = 1.95,
	BlowGap = .11,
	-- Glass in its face. So far backwards, so long, and then it goes, and is not
	-- seen again for a while.
	Reel = 1.35,
	Recoil = 2.6,
	Hurt = 14,
	Miss = .16,
	Resolved = 3,
	Stagger = 1.25,
	Resist = 6,
	Height = 1.6,
	Hitch = .15,
	Radius = 1.4,
	Turn = 8,
}

-- Its habits must not move the shared shift generator, and they have to
-- repeat offline from the same seed.
local Dice = {}
Dice.__index = Dice
export type Dice = typeof(setmetatable({} :: {state: number}, Dice))
function Dice.roll(self: Dice): number
	self.state = self.state * 48271 % 2147483647
	return self.state / 2147483647
end
function Dice.between(self: Dice, low: number, high: number): number
	return low + (high - low) * self:roll()
end
function Rules.dice(seed: number): Dice
	local start = math.floor(math.abs(seed)) % 2147483629 * 7919 % 2147483646 + 1
	local dice = setmetatable({state = start}, Dice)
	for _ = 1, 3 do dice:roll() end
	return dice
end

-- As in Contracts: lungs that are held, or have just been let go of in time.
function Rules.quiet(p: any, now: number): boolean
	return p.breath == true or (p.airTo or 0) > now
end

function Rules.flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

function Rules.direction(v: Vector3, fallback: Vector3): Vector3
	local flat = Rules.flat(v)
	return if flat.Magnitude > 1e-4 then flat.Unit else fallback
end

function Rules.turn(a: Vector3, b: Vector3, amount: number): Vector3
	local phi = math.atan2(a:Cross(b).Y, a:Dot(b))
	return CFrame.Angles(0, math.clamp(phi, -amount, amount), 0):VectorToWorldSpace(a)
end

-- Signed forward separation is linearly interpolated between two samples.
-- There is no contact after a body has already crossed the passing front.
function Rules.crossing(
	before: Vector3, after: Vector3, forward: Vector3, startDistance: number, endDistance: number
): (number?, number?)
	local gap0 = before:Dot(forward) - startDistance
	local gap1 = after:Dot(forward) - endDistance
	if gap0 < -1e-5 or gap1 > 1e-5 then return nil, nil end
	local t = if gap0 - gap1 > 1e-5 then math.clamp(gap0 / (gap0 - gap1), 0, 1) else 0
	local p = before:Lerp(after, t)
	local lateral = math.abs(p:Dot(Vector3.yAxis:Cross(forward)))
	if lateral > Rules.Width + 1e-5 or math.abs(p.Y) > 2.5 then return nil, nil end
	return t, lateral
end

-- Only travel measured during the visible, unlocked part of the warning
-- can extend the run-up. Once committed it has one direction and a hard end.
function Rules.runUp(distance: number, moved: number): number
	local rate = math.clamp(moved / Rules.Lock, 0, 21)
	if rate < 5 then return 0 end
	local projected = distance + rate * (Rules.Tell - Rules.Lock + Rules.Sweep)
	return math.clamp(projected - (Rules.Reach - 1.35), 0, Rules.Drive)
end

function Rules.escapeDistance(speed: number): number
	-- Reserve .35 s reaction + .15 input + .10 acceleration, even on a local server.
	return speed * (Rules.Tell - Rules.Lock - .60)
end

-- Do not integrate a strike through an entire room just because both endpoints
-- are outside. Clip the segment analytically against the actual oriented bands.
local axes = table.freeze({"X", "Y", "Z"})
function Rules.crosses(frame: CFrame, size: Vector3, a: Vector3, b: Vector3, margin: number): boolean
	local start = frame:PointToObjectSpace(a)
	local delta = frame:VectorToObjectSpace(b - a)
	local lo, hi = 0, 1
	for _, axis in axes do
		local r = (size :: any)[axis] / 2 + margin
		local p = (start :: any)[axis]
		local d = (delta :: any)[axis]
		if math.abs(d) < 1e-5 then
			if math.abs(p) > r then return false end
		else
			local t0, t1 = (-r - p) / d, (r - p) / d
			lo = math.max(lo, math.min(t0,t1))
			hi = math.min(hi, math.max(t0,t1))
			if lo > hi then return false end
		end
	end
	return true
end

return table.freeze(Rules)
