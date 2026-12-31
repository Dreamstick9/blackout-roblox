--!strict
-- Compatibility path for standard character replication. Sampling, intent
-- resolution and assisted movement must stay in one non-yielding server step.
-- The prior accepted CFrame is independent of the replicated character.
local Guard = {}
local UP = Vector3.yAxis
local ZERO = Vector3.zero
local CORE = Vector3.new(.72, 2.42, .72)
local SLOP = .41                 -- Maximum S01 grade is .38.
-- A delayed packet can contain several steps. A second of bad line in a corridor is a second of
-- running, and whoever ran it in front of him must not be put back to where he is. It is still
-- only as far as they could have run, and never through anything.
local BUFFER_SECONDS = 1.1
local MAX_FRAME = .75
local BATCH_LIMIT = 2.4
local SEAM_OFFSETS = {Vector3.new(.08,0,0), Vector3.new(-.08,0,0), Vector3.new(0,0,.08), Vector3.new(0,0,-.08)}
local physical: {[string]: boolean} = {
	Use=true, Action=true, Drop=true, Power=true, Vault=true, Drag=true, Sign=true, Take=true,
}

type Sample = {
	pose: CFrame, previous: Vector3, at: number, credit: number, locked: Vector3?,
	rejected: boolean, corrections: number, traceAt: number, travelled: number, footPoint: Vector3,
	approach: Vector3?, approachAt: number?,
	pace: number?, fast: number?, advance: number?, slowAt: number?,
}

-- A departed occupant is no longer in the door sweep. On return, a closed
-- blade can now overlap the saved position. Its authored apron is level.
local function reentry(c: any, p: any)
	local cf: CFrame = p.root.CFrame
	local hall = c.night and c.night.hallgates
	local clear = hall and hall:reentry(cf)
	if clear then
		p.root.CFrame = clear
		p.room, p.lastPose, p.stoodAt = c.roomAt(clear.Position), clear, clear
		c.trace("Reentry",tostring(p.slot).." / Hall")
		return
	end
	for _,gate in c.world.Gates:GetChildren() do
		local b = gate.Barrier
		if not b.CanCollide then continue end
		local half, at = b.Size*.5, b.CFrame:PointToObjectSpace(cf.Position)
		if math.abs(at.X)>half.X+.8 or math.abs(at.Y)>half.Y or math.abs(at.Z)>half.Z+.83 then continue end
		local side = at.Z
		if math.abs(side)<.001 and p.validated then side = b.CFrame:PointToObjectSpace(p.validated.previous).Z end
		local x = math.clamp(at.X,1.10-half.X,half.X-1.10)
		local z = (half.Z+1.15)*(if side<0 then -1 else 1)
		local step = b.CFrame:PointToWorldSpace(Vector3.new(x,at.Y,z))
		p.root.CFrame = CFrame.new(step)*cf.Rotation
		p.room, p.lastPose = c.roomAt(step), p.root.CFrame
		c.trace("Reentry",tostring(p.slot).." / "..gate.Name)
		return
	end
	local cage = c.night and c.night.cage
	local cagePose = cage and cage:reentry(cf)
	if cagePose then
		p.root.CFrame = cagePose
		p.room, p.lastPose, p.stoodAt = c.roomAt(cagePose.Position), cagePose, cagePose
		c.trace("Reentry",tostring(p.slot).." / Cage")
	end
end

-- Session:position is the only entry point for spawns, reconnects, retries
-- and deliberate server placements. Never reseed from a movement request.
function Guard.place(c: any, p: any)
	if p.rejoining and c.phase=="Active" then reentry(c,p) end
	p.validated = {
		pose=p.root.CFrame, previous=p.root.CFrame.Position, at=c.real, credit=1.2,
		rejected=false, corrections=0, traceAt=0, travelled=0, footPoint=p.root.Position,
	} :: Sample
end

local function valid(cf: CFrame): boolean
	-- Reach uses body orientation. Require a finite right-handed frame.
	local right, up, look = cf.RightVector, cf.UpVector, cf.LookVector
	return cf.Position.Magnitude < 10000
		and math.abs(look.Magnitude - 1) < .02
		and math.abs(up.Magnitude - 1) < .02
		and math.abs(right.Magnitude - 1) < .02
		and math.abs(right:Dot(up)) < .02
		and (right:Cross(up) + look).Magnitude < .02
end

local function supported(c: any, point: Vector3): boolean
	local hit = workspace:Raycast(point, -UP * 4.62, c.rays)
	if c.floorJoint and (not hit or hit.Normal.Y<.72) then
		local seam=c.floorJoint(point,-UP*4.62,c.rays,hit)
		if seam then return point.Y-seam.Y>1.48 end
	end
	if not hit then
		-- A zero-width joint between two mitred wedges can miss an exact
		-- centre ray. Only retry misses and stay within the foot contact.
		for _,offset in SEAM_OFFSETS do
			hit = workspace:Raycast(point + offset, -UP * 4.62, c.rays)
			if hit then break end
		end
	end
	return hit ~= nil and hit.Normal.Y >= .72 and point.Y - hit.Position.Y > 1.48
end

local function segment(c: any, a: Vector3, b: Vector3, credit: number): (string?, number)
	local d = b - a
	local flat = math.sqrt(d.X*d.X + d.Z*d.Z)
	if flat > credit or math.abs(d.Y) > 1.42 + SLOP * flat then return "Travel", 0 end
	-- The torso sweep uses the same collidable scenery, glazing and dynamic
	-- barriers as Facility.reach. Keep the foot band free of ramp seams.
	if workspace:Blockcast(CFrame.new(a - UP*.24), CORE, d, c.rays) then return "Solid", 0 end
	local count = math.max(1, math.ceil(flat / BATCH_LIMIT))
	for i=1,count do
		if not supported(c, if i==count then b else a:Lerp(b, i/count)) then return "Floor", 0 end
	end
	return nil, flat
end

-- What came late may have a corner in it, and then the straight way between the two ends goes
-- through the wall. Both legs are walked like any other step, and both are paid for.
local function around(c: any, a: Vector3, b: Vector3, credit: number): number?
	local d = b - a
	if math.sqrt(d.X*d.X + d.Z*d.Z) < BATCH_LIMIT or math.min(math.abs(d.X), math.abs(d.Z)) < .5 then return nil end
	local along = math.abs(d.X)/(math.abs(d.X)+math.abs(d.Z))
	for _,elbow in {Vector3.new(b.X, a.Y+d.Y*along, a.Z), Vector3.new(a.X, a.Y+d.Y*(1-along), b.Z)} do
		local why, first = segment(c, a, elbow, credit)
		if why then continue end
		local also, second = segment(c, elbow, b, credit-first)
		if not also then return first+second end
	end
	return nil
end

local function restore(c: any, p: any, s: Sample, pose: CFrame, reason: string?)
	local root = p.root
	root.CFrame = pose
	-- CrewMotion checks gentle opposing movement as an opt-out. Preserve
	-- that signal for a tethered player during a small settling correction.
	if reason or not p.pulledBy or not (root.AssemblyLinearVelocity.Magnitude <= c.rules.Down + 1) then
		root.AssemblyLinearVelocity = ZERO
	end
	root.AssemblyAngularVelocity = ZERO
	s.pose = pose
	if reason then
		s.approach, s.approachAt = nil, nil
		s.rejected = true
		s.corrections += 1
		if c.real >= s.traceAt then
			s.traceAt = c.real + .55
			c.trace("Position", tostring(p.slot).." / "..reason)
		end
	end
end

-- Validate *all* crew before any one slot may target another. Repeat before
-- detach so unsafe motion cannot become a return point or a forced drop.
function Guard.sample(c: any, p: any)
	local root, s: Sample = p.root, p.validated
	if not root or not root.Parent or not s or not p.connected then return end
	local dt = math.clamp(c.real - s.at, 0, MAX_FRAME)
	s.at, s.rejected = c.real, false
	if c.phase ~= "Active" and not (c.phase=="Lobby" and p.practice) then return end
	local cf: CFrame = root.CFrame
	local from = s.pose.Position
	if not valid(cf) then
		restore(c,p,s,s.pose,"Pose")
		return
	end
	local here = cf.Position
	if p.life == "Dead" or p.life == "Grabbed" or p.vault or p.pulledBy or p.hide or p.waking then
		-- Continue accepting look input. No client displacement accrues while
		-- the server holds a body or is supplying its exact trajectory.
		local pin = s.locked or from
		s.locked, s.credit = pin, 0
		s.pace, s.fast, s.advance, s.slowAt = nil, nil, nil, nil
		s.approach, s.approachAt = nil, nil
		local delta = (here-pin).Magnitude
		if delta > .06 then
			restore(c,p,s,CFrame.new(pin)*cf.Rotation,if delta>.75 then "Held" else nil)
		else
			s.pose = cf
		end
		return
	end
	s.locked = nil
	-- Consume the previous server-issued speed, never the client's reported
	-- velocity. A single reserve absorbs packet bunching rather than granting
	-- a fresh tolerance on every step. It cannot grow during a stall.
	local pace = if c.paused or p.rejoining then 0 else math.clamp(p.speed,0,c.rules.Sprint)
	local cap = .74 + pace*BUFFER_SECONDS
	-- The slower pace has to reach them and their last running steps have to reach us.
	-- Count those steps against the next ones. Repeated changes never add up.
	if pace>0 and s.pace and pace<s.pace then
		local ok,ping = pcall(function() return p.player:GetNetworkPing() end)
		if ok and type(ping)=="number" then
			-- Allow both ways and half a trip for a retry, even at the slowest carry.
			local lag = math.clamp(ping*2.5,0,.625)
			-- Taking the glass and going low with it can be two steps.
			local fast = if s.slowAt and c.real<s.slowAt then math.max(s.fast or 0,s.pace) else s.pace
			s.fast = fast
			s.advance = math.max(s.advance or 0, (fast-pace)*lag)
			s.slowAt = c.real+2*lag
		end
	elseif pace==0 or (s.slowAt and c.real>=s.slowAt and s.credit>=cap) then
		s.fast, s.advance, s.slowAt = nil, nil, nil
	end
	s.pace = pace
	local credit = (if pace==0 then math.clamp(s.credit,0,.74) else s.credit) + pace*dt*1.04
	if here ~= from then
		local limit = math.min(credit+(s.advance or 0), .74+c.rules.Sprint*(BUFFER_SECONDS+dt*1.04))
		local reason, distance = segment(c,from,here,limit)
		if reason=="Solid" or reason=="Floor" then
			local walked = around(c,from,here,limit)
			if walked then reason, distance = nil, walked end
		end
		if reason then
			restore(c,p,s,CFrame.new(from)*cf.Rotation,reason)
			return
		end
		-- Only the warned operator can press against the planted arms.
		-- Intervene after the requested step passed speed and cover checks.
		-- Recheck the slide itself so a turn cannot cut through a cabinet.
		local h=c.hunter
		if c.second and c.second.combat.strike and c.second.combat.strike.player==p then h=c.second end
		local strike=h and h.combat and h.combat.strike
		if strike and strike.player==p and strike.root==root and p.life=="Up"
			and (h.mode=="Plant" or h.mode=="Lock") and dt<=.15 and c.now<strike.launchAt
			and not h.physics:protected(here) and not h.physics:protected(from) then
			local slide=c.rules.brace(h.position,strike.axis,from,here-from)
			if slide and h.physics:solidClear(h.position,from) then
				local projected=from+slide
				local blocked,length=nil,0
				if slide.Magnitude>.0001 then blocked,length=segment(c,from,projected,limit) end
				here,distance=if blocked then from else projected,if blocked then 0 else length
				cf=CFrame.new(here)*cf.Rotation
				root.CFrame=cf
				local v=root.AssemblyLinearVelocity
				root.AssemblyLinearVelocity=v-strike.axis*math.min(0,v:Dot(strike.axis))
				if not strike.brushed then
					strike.brushed=true
					c.emit("CrawlerBrush",h.position,tostring(p.slot))
				end
			end
		end
		credit -= distance
		if distance > .001 then
			s.previous = from
			-- Feet follow accepted ground travel, excluding snaps, corrections
			-- and the server's own assisted displacement in commit().
			s.travelled += distance
			s.footPoint = here
			if c.rattles then c.rattles:sweep(p,from,here) end
		end
		-- Preserve a recent accepted approach if the waist rail has just
		-- removed forward velocity. Ignore contact jitter at rest.
		if distance > .052 and pace > 0 then
			s.approach = Vector3.new(here.X-from.X, 0, here.Z-from.Z).Unit
			s.approachAt = c.real
		end
		p.room = c.roomAt(here)
	end
	s.credit, s.pose = math.min(cap,credit), cf
end

-- Called after the entire CrewMotion loop. Drag changes a *different*
-- participant's root, sometimes one whose own step already ran.
function Guard.commit(c: any, p: any)
	local root, s: Sample = p.root, p.validated
	if not root or not root.Parent or not s then return end
	if c.phase ~= "Active" and not (c.phase=="Lobby" and p.practice) then return end
	local cf: CFrame = root.CFrame
	if cf.Position ~= s.pose.Position then
		s.pose = cf
		s.locked = if p.vault or p.pulledBy or p.hide or p.waking or p.life=="Grabbed" or p.life=="Dead" then cf.Position else nil
		p.room = c.roomAt(cf.Position)
	end
end

-- Never suppress a release, stop or cancellation because a sample was bad.
function Guard.reject(p: any, action: string): boolean
	if action == "Drag" and p.drag then return false end
	return p.validated ~= nil and p.validated.rejected and physical[action] == true
end
return table.freeze(Guard)
