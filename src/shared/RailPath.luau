-- The HUD and server query the same rail and body dimensions. The server
-- alone decides the motion, reserves the landing and checks each time step.
local V,up=Vector3.new,Vector3.yAxis
local flat=V(1,0,1)
local BODY=V(1.62,4.6,1.62)
local ANGLE_45=math.cos(math.rad(45))-1e-6
local function live(p)
	return p and p.connected and p.root and p.root.Parent and p.hum and p.hum.Parent
end

local function unsafe(base)
	return base and (base:GetAttribute("Belt") or base:GetAttribute("Hazard")
		or base.AssemblyLinearVelocity.Magnitude>.1 or base.AssemblyAngularVelocity.Magnitude>.1)
end

-- At the exact joint a downward ray can miss both floor pieces or hit
-- the steep end face. Two safe faces must meet at the requested position.
local offsets={Vector3.xAxis*.045,Vector3.zAxis*.045}
local function edgeHeight(hit,offset)
	if not hit or hit.Normal.Y<.75 or hit.Instance.Name~="Way" or unsafe(hit.Instance) then return nil end
	return hit.Position.Y+offset:Dot(hit.Normal)/hit.Normal.Y
end
local function joint(origin,ray,filter,hit)
	if hit and (not hit.Instance or hit.Instance.Name~="Way" or unsafe(hit.Instance)) then return nil end
	for _,offset in offsets do
		local a=workspace:Raycast(origin+offset,ray,filter)
		local y=edgeHeight(a,offset)
		if not y then continue end
		local b=workspace:Raycast(origin-offset,ray,filter)
		local z=edgeHeight(b,-offset)
		if not z or a.Instance==b.Instance or a.Instance.Parent~=b.Instance.Parent then continue end
		if (a.Normal.Y>.999)==(b.Normal.Y>.999) then continue end
		if math.abs(y-z)<.005 then return V(origin.X,(y+z)*.5,origin.Z) end
	end
	return nil
end

local function support(c,at,rise,rays)
	local origin,ray,filter=at-up*.9,-up*4.4,rays or c.rays
	local hit=workspace:Raycast(origin,ray,filter)
	if hit then
		if math.abs(hit.Position.Y+3-at.Y)>rise or unsafe(hit.Instance) then return nil end
		if hit.Normal.Y>=.75 then return hit.Position+up*3 end
	end
	local point=joint(origin,ray,filter,hit)
	if point and math.abs(point.Y+3-at.Y)<=rise then return point+up*3 end
	return nil
end

local function arc(v,t)
	return v.a:Lerp(v.b,t)+up*(12*t*(1-t))
end

local function clearLanding(c,p,v)
	local b=support(c,v.b,.65)
	if not b or math.abs(b.Y-v.b.Y)>.1 or c.nearDoor(b,2)
		or workspace:Blockcast(CFrame.new(b-up*2.77),V(1.7,.18,1.7),up*5.4,c.rays) then return false end
	if c.cargo and c.cargo.obstructs and c.cargo:obstructs({CFrame=CFrame.new(b),Size=V(1.7,6,1.7)})
		then return false end
	for _,other in c.crew do
		if other==p or not live(other) then continue end
		if (other.root.Position-b).Magnitude<2.5
			or (other.vault and (other.vault.b-b).Magnitude<2.5) then return false end
	end
	return true
end

local function vaultLane(c,p,v)
	local rail=v.rail
	if not rail.Parent or not rail.CanCollide or not rail:GetAttribute("Vault")
		or rail.CFrame~=v.frame or rail.Size~=v.size or unsafe(rail) then return false end
	local mid=(v.a+v.b)*.5
	if c.nearDoor(mid,2) or not support(c,mid,.65,v.rays) then return false end
	local travel=(v.b-v.a)*flat
	local distance=travel.Magnitude
	local dir=travel.Unit
	for _,other in c.crew do
		if other==p or not live(other) then continue end
		local at=other.root.Position-v.a
		local along=at:Dot(dir)
		if along>0 and along<distance and (at-dir*along).Magnitude<1.9 then return false end
	end
	if c.cargo and c.cargo.obstructs and c.cargo:obstructs({
		CFrame=CFrame.lookAt(mid,mid+dir),Size=V(1.8,6,distance+1.65),
	}) then return false end
	return true
end

local function arcClear(c,v,from,to)
	-- Exclude the one approved rail only. A ceiling, partition or second rail
	-- on any section of the curved path invalidates the move.
	local steps=math.max(1,math.ceil((to-from)*8))
	local a=arc(v,from)
	for i=1,steps do
		local b=arc(v,from+(to-from)*i/steps)
		if (b-a).Magnitude>.001 and workspace:Blockcast(CFrame.new(a),BODY,b-a,v.rays) then return false end
		a=b
	end
	return true
end

local Path={joint=joint,support=support,body=BODY,clearLanding=clearLanding,arc=arc,arcClear=arcClear,lane=vaultLane}

function Path.find(c,root,reach)
	local forward=root.CFrame.LookVector*flat
	if forward.Magnitude<.9 then return nil end
	local a=root.Position
	local dir=forward.Unit
	local hit=workspace:Raycast(a-up*1.55,dir*reach,c.rays)
	if not hit or not hit.Instance or hit.Instance:GetAttribute("Vault")~=true then return nil end
	local rail=hit.Instance
	local facing=-dir:Dot(hit.Normal)
	if facing<ANGLE_45 or rail.CFrame.UpVector:Dot(up)<.99 then return nil end
	local start=support(c,a,.65)
	if not start or c.nearDoor(a,2) then return nil end
	local face=rail.CFrame:VectorToObjectSpace(hit.Normal)
	local depth=if math.abs(face.X)>math.abs(face.Z) then rail.Size.X else rail.Size.Z
	local height=rail.Position.Y+rail.Size.Y*.5-start.Y+3
	if height<1.5 or height>3 or depth>2 then return nil end
	return {hit=hit,rail=rail,facing=facing,dir=dir,start=start,depth=depth}
end

function Path.plan(c,p,q)
	local root=p.root
	local a=root.Position
	local hit,rail,dir,facing,start,depth=q.hit,q.rail,q.dir,q.facing,q.start,q.depth
	local distance=hit.Distance+(depth+1.35)/facing
	local b=support(c,start+dir*distance,.65)
	if not b then return nil end
	local rays=RaycastParams.new()
	rays.IncludeInstances={c.world.Scenery,c.world.Gates}
	rays.ExcludeInstances={rail}
	rays.RespectCanCollide=true
	local v={a=a,b=b,start=c.now,root=root,rail=rail,normal=hit.Normal,rays=rays,size=rail.Size,frame=rail.CFrame,
		cross=(hit.Distance+depth*.5/facing)/distance,progress=0}
	if not clearLanding(c,p,v) or not vaultLane(c,p,v) or not arcClear(c,v,0,1) then return nil end
	return v
end

return table.freeze(Path)
