--!strict
-- Shared geometric predicates for hands, the car manifest and rescue movement.
local Facility={}
local up=Vector3.yAxis
-- What a sprint covers while the news of it gets here.
local STRIDE=2.5
-- The word stays on the screen a moment after they have looked away or stepped back, and
-- as long as it does a press takes. This is how far off, and how far round, that can be.
local PACE,TURNED,AWAY=1,-.5,-.2
local function inside(p:BasePart,pos:Vector3,pad:number):boolean
	local v=p.CFrame:PointToObjectSpace(pos)
	local s=p.Size*.5
	return math.abs(v.X)<=s.X+pad and math.abs(v.Z)<=s.Z+pad and math.abs(v.Y)<=s.Y
end

function Facility.attach(ctx:any)
	local world=ctx.world
	ctx.car=world.Markers.Car
	ctx.rig=world:GetAttribute("Rig")==true
	ctx.handles={}
	ctx.rooms={}
	for _,h in world.Handles:GetChildren() do
		assert(not ctx.handles[h.Name],h.Name)
		ctx.handles[h.Name]=h
	end
	for _,part in world.Rooms:GetChildren() do ctx.rooms[part.Name]=part end
	local filter=RaycastParams.new()
	filter.FilterType=Enum.RaycastFilterType.Include
	filter.FilterDescendantsInstances={world.Scenery,world.Gates}
	filter.RespectCanCollide=true
	ctx.rays=filter
	ctx.roomAt=function(pos:Vector3,pad:number?):string
		for id,part in ctx.rooms do
			if inside(part,pos,pad or 0) then return id end
		end
		return ""
	end
	ctx.inCar=function(p:any):boolean
		return p.root~=nil and p.root.Parent~=nil and inside(ctx.car,p.root.Position,-.76)
	end
	ctx.nearDoor=function(pos:Vector3,margin:number):boolean
		if inside(world.Markers.CarSill,pos,margin) or inside(ctx.car,pos,margin) then return true end
		for _,door in world.Gates:GetChildren() do
			if inside(door.Sill,pos,margin) then return true end
		end
		return false
	end
	ctx.clear=function(a:Vector3,b:Vector3):boolean
		local ray=b-a
		return ray.Magnitude<.01 or workspace:Raycast(a,ray,filter)==nil
	end
	-- A gate that is half across lies between the eye and its own handle. What a hand is
	-- sliding is not in its way. Anything else is. Focus on the client does the same.
	local function gets(eye:Vector3,part:BasePart):boolean
		local from,to=eye,part.Position
		if (to-from).Magnitude<.01 then return true end
		local way=(to-from).Unit
		for _=1,8 do
			local hit=workspace:Raycast(from,to-from,filter)
			if not hit then return true end
			if hit.Instance==nil or hit.Instance:GetAttribute("Handle")~=part.Name then return false end
			from=hit.Position+way*.02
			if (to-from):Dot(way)<=.01 then return true end
		end
		return false
	end
	-- A closed hand only notices a real door, and only as the first hit.
	-- A prop, a missed sample or the gate being worked clears the timer.
	ctx.gripClear=function(p:any,part:BasePart):(boolean,string?)
		local root,h=p.root,p.hold
		if not root or not root.Parent or not part or not part.Parent or not h then return true,nil end
		local eye=root.Position+up*(if p.crouch then .75 else 1.48)
		local ray=part.Position-eye
		if ray.Magnitude<.01 then return true,nil end
		local hit=workspace:Raycast(eye,ray,filter)
		local leaf=hit and hit.Instance
		if not leaf then return true,nil end
		local door=leaf:GetAttribute("GripDoor")
		if type(door)~="string" or door=="" then return true,nil end
		local owner=leaf:GetAttribute("Handle")
		local id=h.id
		if door==id or door==part.Name or (owner and (owner==id or owner==part.Name)) then return true,nil end
		if door=="ClimbLeaves" and (id=="ClimbLeafL" or id=="ClimbLeafR") then return true,nil end
		if door=="Cage" and (id=="Winch" or id=="WinchChain") then return true,nil end
		if door=="ClimbShutter" and id=="ClimbRelease" then return true,nil end
		if h.kind=="Lever" or h.kind=="Eject" or h.tool=="Wedge" then
			local key=h.key or part:GetAttribute("Key")
			if key and door=="Shutter_"..key then return true,nil end
		end
		return false,door
	end
	local function reachable(p:any,part:BasePart,d:number?,held:boolean):boolean
		local root=p.root
		if not part or not part.Parent or not root or not root.Parent or not p.connected then return false end
		local delta=part.Position-root.Position
		-- In the last lift people get to things at a run, and the body that is seen here is a
		-- stride behind the one that has its hand out, and has not turned as far.
		local rushed=d==nil and ctx.climbing==true and string.sub(part.Name,1,5)=="Climb"
		local haul=d==nil and part:GetAttribute("Kind")=="Haul"
		-- What takes less than half a second was begun by a tap and finishes by itself. Nobody
		-- has to go on looking at it, or to stop dead in front of it.
		local h=p.hold
		local begun=d==nil and h~=nil and h.part==part and h.finish~=nil and h.finish-h.start<.5
		if delta.Magnitude>(d or ctx.rules.Reach)+(if rushed or begun then STRIDE elseif haul then PACE else 0) then return false end
		-- Job and rescue completion repeat this check. Keep the distance limit,
		-- but leave held sight to Hands and allow the head to turn.
		if held and h and h.part==part then return true end
		local eye=root.Position+up*(if p.crouch then .75 else 1.48)
		if begun then return gets(eye,part) end
		local target=part.Position-eye
		-- Server uses the replicated body heading for the horizontal cone.
		-- A near-vertical grip is reachable at arm's length even with a stationary body.
		local flat=target*Vector3.new(1,0,1)
		if flat.Magnitude>1.1 and root.CFrame.LookVector:Dot(flat.Unit)<(if rushed or haul then TURNED else .04) then
			-- Right against a locker, the turn to look behind can beat the tap.
			if d or delta.Magnitude>STRIDE or part:GetAttribute("Kind")~="Hide" or not p.aim or p.aim:Dot(target.Unit)<.24 then return false end
		end
		if target.Magnitude>1.4 and p.aim and p.aim:Dot(target.Unit)<(if haul then AWAY else .24) then return false end
		return gets(eye,part)
	end
	ctx.reach=function(p:any,part:BasePart,d:number?):boolean
		return reachable(p,part,d,false)
	end
	ctx.handRange=function(p:any,part:BasePart,d:number?):boolean
		return reachable(p,part,d,true)
	end
	ctx.standing=function():number
		local n=0
		for _,p in ctx.crew do if p.connected and p.life=="Up" and p.root and p.root.Parent then n+=1 end end
		return n
	end
end
return Facility
