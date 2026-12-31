--!nonstrict
-- Each hunter uses independent collision filters. Scenery and live shutter barriers define the
-- solid world. Avatars, hair, moving items and other sensors are never cover.
local Rules = require(script.Parent.HunterRules)
local Spatial = {}
Spatial.__index = Spatial

local up = Vector3.yAxis
local BODY = Vector3.new(Rules.Radius * 2, 3.65, Rules.Radius * 2)
-- Turn sideways when a desk or a rail leaves only player-width clearance.
Spatial.squeeze = Vector3.new(1.8,3.65,1.8)
local CENTER = up * 1.0
local CLAW = Vector3.new(1.04,1.46,1.04)
local CREW = Vector3.new(2.2, 4.05, 2.2)
local MARGIN = .25

function Spatial.new(ctx)
	local filter = {ctx.world.Scenery, ctx.world.Gates}
	local rays = RaycastParams.new()
	rays.FilterType = Enum.RaycastFilterType.Include
	rays.FilterDescendantsInstances = filter
	rays.RespectCanCollide = true
	rays.IgnoreWater = true
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	overlap.FilterDescendantsInstances = filter
	overlap.RespectCanCollide = true
	overlap.MaxParts = 1
	return setmetatable({ctx = ctx, rays = rays, overlap = overlap, wards = {}, revision = 0}, Spatial)
end

function Spatial:refresh()
	local ctx = self.ctx
	local changed = false
	-- The lift takes the whole feed for its last seconds. The bay lamps go
	-- out and nothing keeps the doorway, whatever the board still says.
	local dark = ctx.finaleDark == true
	for id, room in ctx.rooms do
		local live = ctx.grid:ward(id) == true and not (dark and id == "L09")
		if live ~= (self.wards[id] ~= nil) then
			self.wards[id] = if live then room else nil
			changed = true
		end
	end
	local global = ctx.grid:ward("") == true and not dark
	if global ~= self.global then
		self.global = global
		changed = true
	end
	if changed then self.revision += 1 end
end

-- allowed may name only the room we are actively withdrawing from. 'All'
-- is used only by a noncombatant escaping a facility-wide respite.
function Spatial:allowed(a: Vector3, b: Vector3, allowed: string?, margin: number?): boolean
	if allowed == "All" then return true end
	if self.global then return false end
	for id, volume in self.wards do
		if id ~= allowed and Rules.crosses(volume.CFrame, volume.Size, a, b, margin or 0) then
			return false
		end
	end
	return true
end

function Spatial:protected(p: Vector3): boolean
	return not self:allowed(p, p, nil, MARGIN)
end

-- Which lit room that is, its doorway included.
function Spatial:lit(p: Vector3): string?
	for id, volume in self.wards do
		if Rules.crosses(volume.CFrame, volume.Size, p, p, MARGIN) then return id end
	end
	return nil
end

function Spatial:sight(a: Vector3, b: Vector3): boolean
	local here = a
	for _ = 1, 5 do
		local delta = b - here
		if delta.Magnitude <= .02 then return true end
		local result = workspace:Raycast(here, delta, self.rays)
		if not result then return true end
		if not result.Instance:GetAttribute("SightGlass") then return false end
		here = result.Position + delta.Unit * .015
	end
	return false
end

function Spatial:solidClear(a: Vector3, b: Vector3): boolean
	return (a - b).Magnitude < .01 or workspace:Raycast(a, b - a, self.rays) == nil
end

-- Prevent a cast that starts inside a newly closed blade from giving a
-- false clear. Conservative bounds are acceptable for refusing an attack.
function Spatial:fitted(p: Vector3, narrow: boolean?): boolean
	return #workspace:GetPartBoundsInBox(CFrame.new(p + CENTER), if narrow then Spatial.squeeze else BODY, self.overlap) == 0
end

local function ground(self, origin, ray)
	local floor = workspace:Raycast(origin,ray,self.rays)
	if floor and floor.Normal.Y >= .65 then return floor.Position end
	if self.ctx.floorJoint then return self.ctx.floorJoint(origin,ray,self.rays,floor) end
	return nil
end

function Spatial:support(p: Vector3): Vector3?
	local floor = ground(self,p + up * .55,-up * 3.65)
	return if floor then floor + up * Rules.Height else nil
end

function Spatial:corridor(a: Vector3, b: Vector3, allowed: string?, strike: boolean?, hand: boolean?, narrow: boolean?): boolean
	if not self:allowed(a, b, allowed, if strike then MARGIN else 0) then return false end
	if (b - a).Magnitude < .01 then return true end
	local hit = workspace:Blockcast(CFrame.new(a + CENTER), if hand then CLAW elseif narrow then Spatial.squeeze else BODY, b - a, self.rays)
	return not hit
end

-- Stop just short of a corner so the next step can slide along its face.
function Spatial:corner(at,offset)
	local hit=workspace:Blockcast(CFrame.new(at+CENTER),Spatial.squeeze,offset,self.rays)
	if not hit or hit.Distance<.12 then return nil end
	return self:step(at,at+offset.Unit*(hit.Distance-.03),nil,true,false,true)
end

-- Every actual translation, including a local path or a withdrawal, comes here.
function Spatial:step(a: Vector3, b: Vector3, allowed: string?, strike: boolean?, hand: boolean?, narrow: boolean?): Vector3?
	local supported = self:support(b)
	if not supported or math.abs(supported.Y - a.Y) > 1.0 then return nil end
	if not self:corridor(a, supported, allowed, strike, hand, narrow) then return nil end
	return supported
end

function Spatial:canDodge(p: Vector3, delta: Vector3): boolean
	local from = p
	for i = 1, 2 do
		local check = p + delta * (i / 2)
		local floor = ground(self,check,-up * 4.8)
		if not floor or math.abs(check.Y - floor.Y - 3) > 1.35 then return false end
		local landing = floor + up * 3
		if workspace:Blockcast(CFrame.new(from - up * .12), CREW, landing - from, self.rays) then return false end
		from = landing
	end
	return true
end

function Spatial:escape(origin: Vector3, forward: Vector3, playerPos: Vector3, speed: number, sideOnly: boolean?): boolean
	local offset = Rules.flat(playerPos - origin)
	local side = up:Cross(forward)
	local timeBudget = Rules.escapeDistance(speed)
	local lateral = side:Dot(offset)
	local limit = Rules.Width + .5
	local left, right = limit - lateral, limit + lateral
	if left <= 0 or right <= 0 then return true end
	if left <= timeBudget and self:canDodge(playerPos, side * left) then return true end
	if right <= timeBudget and self:canDodge(playerPos, -side * right) then return true end
	-- A running strike is optional. Never count the strip it would consume
	-- as the victim's only surviving route.
	if sideOnly then return false end
	local back = Rules.Reach + .5 - offset:Dot(forward)
	return back <= 0 or (back <= timeBudget and self:canDodge(playerPos, forward * back))
end

return Spatial
