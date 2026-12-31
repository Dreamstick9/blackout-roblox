-- Physical placement and carry poses. All cargo is cosmetic to physics.
-- A validated footprint, not a loose physics body, is the pick-up authority.
local Arc = require(game:GetService("ReplicatedStorage").Blackout.CargoArc)
local Sites = {}
Sites.__index = Sites

local UP = Vector3.yAxis
local DOWN = -UP
function Sites.new(ctx, records)
	local state = Arc.probe(ctx.world, records)
	state.ctx = ctx
	return setmetatable(state, Sites)
end

Sites.overlaps = Arc.overlaps
Sites.clear = Arc.fits

function Sites:drop(p, item): CFrame?
	if not p.root or not p.root.Parent then return nil end
	return Arc.findDrop(self, p.root.CFrame, p.aim, item)
end

-- A previous pickup can be ahead of a carrier who has doubled back. Compare
-- floor positions so lowering a belt fuse does not buy progress on the map.
function Sites:recall(p, item): CFrame?
	local goal = self.ctx.handles["Seat"..item.id]
	-- A pocket fuse in a locker comes out where its owner would step out.
	local root = if p.hide and p.lastPose then p.lastPose else p.root.CFrame
	local function offset(pos)
		if not goal then return Vector3.zero end
		local v = pos - goal.Position
		return Vector3.new(v.X, 0, v.Z)
	end
	local away = offset(root.Position)
	local before = away.Magnitude
	if not item.pocket then
		before = math.max(before,offset(self:carry(p,item).Position).Magnitude)
	end
	if offset(item.safe.Position).Magnitude >= before and
		(item.safe == item.home or self:clear(item,item.safe)) then return item.safe end
	if offset(item.home.Position).Magnitude >= before then return item.home end

	-- Both trays would advance the job. Search the same supported footprint
	-- as a hand placement, facing away from the destination or across it.
	local side = away:Cross(UP)
	for _, direction in {away, side, -side} do
		local pose = Arc.findDrop(self,root,direction,item)
		if pose and offset(pose.Position).Magnitude >= before then return pose end
	end
	local floor = workspace:Raycast(root.Position, DOWN*5.2, self.ray)
	if floor and floor.Distance >= 2 and floor.Normal.Y >= .98 and offset(floor.Position).Magnitude >= before then
		local pose = CFrame.new(floor.Position)
		if self:clear(item,pose) then return pose end
	end

	-- A slope or shutter sweep has no local footprint. Use the nearest
	-- visible, level landing on this walk. Never cross a closed leaf.
	local nav = self.ctx.world:FindFirstChild("Navigation")
	local best, limit = nil, math.huge
	if nav then
		for _, node in nav:GetChildren() do
			local base = node.Position - UP*1.6
			local gap = (root.Position - base).Magnitude
			if gap >= limit or node:GetAttribute("Gate") or offset(base).Magnitude < before then continue end
			local pose = CFrame.new(base)
			if self.ctx.clear(root.Position, node.Position) and self:clear(item,pose) then
				best, limit = pose, gap
			end
		end
	end
	return best
end

-- A tool deliberately placed on the floor has no dedicated home socket.
-- Search at most one drop radius on the same accessible side and floor.
function Sites:recoverTool(item): CFrame?
	local at = item.safe.Position
	local room = self.ctx.roomAt(at + UP*0.4)
	for n=0,3 do
		local root = CFrame.new(at + UP*3)*CFrame.Angles(0,n*math.pi/2,0)
		local pose = Arc.findDrop(self,root,root.LookVector,item)
		if pose and math.abs(pose.Position.Y-at.Y)<0.65
			and self.ctx.roomAt(pose.Position + UP*0.4)==room
			and self.ctx.clear(at + UP,pose.Position + UP) then
			return pose
		end
	end
	return nil
end

function Sites:landing(item, center: Vector3, normal: Vector3): CFrame?
	-- Search away from the impact surface only. Never push a tray through a wall.
	for _, step in {0, 0.4, 0.85, 1.4} do
		local start = center + normal*step + UP*0.1
		if not self.ctx.clear(center, start) then continue end
		local support = workspace:Raycast(start, DOWN*40, self.ray)
		if not support or support.Normal.Y < 0.98 then continue end
		local pose = CFrame.new(support.Position)
		if self:clear(item, pose) then return pose end
	end
	return nil
end

function Sites:carry(p, item): CFrame
	local root = p.root.CFrame
	local lift = if item.def.family == "Prop" or item.def.family == "Glass" then 0.10 else -0.16
	lift += math.clamp((p.aim or root.LookVector).Y, -0.4, 0.4)
	return Arc.carry(self.ray, root.Position, Arc.horizontal(root, p.aim), lift, item.def.size)
end

return Sites
