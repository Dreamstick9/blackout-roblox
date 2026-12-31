-- Two scuffs in the dust show where the feet can land beyond a rail.
-- This is local guidance only. The server reserves and rechecks the arc.
local shared=game:GetService("ReplicatedStorage").Blackout
local Players=game:GetService("Players")
local Path=require(shared.RailPath)
local Cargo=require(shared.CargoArc)
local Rail={}
Rail.__index=Rail

local function inside(part,at,pad)
	local v=part.CFrame:PointToObjectSpace(at)
	local half=part.Size*.5
	return math.abs(v.X)<=half.X+pad and math.abs(v.Z)<=half.Z+pad and math.abs(v.Y)<=half.Y
end

function Rail.new(ctx)
	local world=ctx.world
	local self=setmetatable({ctx=ctx,dashes={},world=world,crew={}},Rail)
	self.nearDoor=function(at,pad)
		if inside(world.Markers.CarSill,at,pad) or inside(world.Markers.Car,at,pad) then return true end
		for _,door in world.Gates:GetChildren() do if inside(door.Sill,at,pad) then return true end end
		return false
	end
	self.cargo={obstructs=function(_,zone)
		for id,item in ctx.state.cargo do
			if item.prop or item.tool or item.state=="Belt" or item.state=="Seated" then continue end
			local m=world.Items:FindFirstChild(id)
			local footprint=m and m:GetAttribute("Footprint")
			if footprint and Cargo.overlaps(zone,m:GetPivot().Position,footprint) then return true end
		end
		return false
	end}
	for i=1,2 do
		local p=Instance.new("Part")
		p.Name="Footfall"
		p.Size=Vector3.new(.07,.012,.44)
		p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
		p.Color=Color3.fromRGB(150,144,130)
		p.Material=Enum.Material.SmoothPlastic
		p.Transparency=1
		p.Parent=workspace
		self.dashes[i]=p
	end
	return self
end

function Rail:landing(root)
	local ctx,p=self.ctx,self.ctx.me
	if not root or p.life~="Up" or p.hand or p.hold or p.drag or p.crouch or p.pulledBy or p.rejoining or p.hide
		or ctx.localHold or ctx.state.paused or ctx.stale or ctx.preview then return nil end
	self.rays=ctx.input.focus.rays
	local q=Path.find(self,root,5.5)
	if not q then return nil end
	table.clear(self.crew)
	for _,other in ctx.state.crew do
		if not other.connected or other.slot==p.slot then continue end
		local user=Players:GetPlayerByUserId(other.userId)
		local model=user and user.Character
		local r=model and model:FindFirstChild("HumanoidRootPart")
		if r then self.crew[other.slot]={root=r,hum=model:FindFirstChildOfClass("Humanoid"),connected=true} end
	end
	self.now=ctx.now()
	local v=Path.plan(self,{root=root},q)
	if v then return v.b,q.dir end
end

function Rail:step(root)
	local position,dir=self:landing(root)
	self.ctx.atRail=position~=nil
	if not position and not self.show then return end
	self.show=position~=nil
	for i,p in self.dashes do
		p.Transparency=if position then .64 else 1
		if position then
			p.CFrame=CFrame.lookAt(position,position+dir)*CFrame.new(if i==1 then -.5 else .5,-2.96,0)
		end
	end
end

function Rail:destroy()
	for _,p in self.dashes do p:Destroy() end
end
return Rail
