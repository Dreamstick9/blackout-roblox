--!strict
-- A swept shoulder against a finite exposed edge. Each side keeps an
-- independent latch. The only inputs are a path and the fixed scenery.
local RimSweep={}
RimSweep.__index=RimSweep

type Rim = {
	kind:string, cf:CFrame, half:number, radius:number,
	inside:{[number]:any},
}

local function distance(point:Vector3,h:number):number
	local x=math.max(0,math.abs(point.X)-h)
	return x*x+point.Z*point.Z
end

-- Test the straight section and the two round ends. Clip to the usable
-- side of a counter and the height band before projecting onto the rim.
local function clip(a:number,d:number,min:number,max:number,t0:number,t1:number):(number,number)
	if d==0 then
		if a<min or a>max then return 1,0 end
		return t0,t1
	end
	local u,v=(min-a)/d,(max-a)/d
	return math.max(t0,math.min(u,v)),math.min(t1,math.max(u,v))
end

local function strike(r:Rim,a:Vector3,b:Vector3):(number?,number)
	local d=b-a
	local h,q=r.half,r.radius
	local t0,t1=clip(a.Y,d.Y,-1.5,1.5,0,1)
	t0,t1=clip(a.Z,d.Z,if r.kind=="Chain" then -q else 0,q,t0,t1)
	if t0>t1 then return nil,0 end
	local x=a.X+d.X*t0
	if math.abs(x)<=h then return x,t0 end
	-- Once inside the Z band the first attainable surface must be the
	-- near semicircle. Solve the entry time, even for a bunched sample.
	local endX=if x<0 then -h else h
	local length=d.X*d.X+d.Z*d.Z
	local u=endX-a.X
	local dot=u*d.X-a.Z*d.Z
	local disc=dot*dot-length*(u*u+a.Z*a.Z-q*q)
	if disc<0 or length==0 then return nil,0 end
	local root=math.sqrt(disc)
	local entry=math.max(t0,(dot-root)/length)
	if entry<=t1 and entry<=(dot+root)/length then return endX,entry end
	return nil,0
end

function RimSweep.new(world:any,clear:(Vector3,Vector3)->boolean)
	local rims:{Rim}={}
	for _,kind in {"Cups","Washers","Chain"} do
		local marker=world.Markers["Rattle_"..kind].Value
		assert(marker:GetAttribute("Rattle")==kind,"Unseated "..kind)
		table.insert(rims,{kind=kind,cf=marker.CFrame,half=marker.Size.X*.5,
			radius=if kind=="Chain" then 1.10 else 1.35,inside={}})
	end
	return setmetatable({rims=rims,epoch=-1,clear=clear},RimSweep)
end

function RimSweep:cross(epoch:number,slot:number,token:any,from:Vector3,here:Vector3):(string?,Vector3?,number?)
	if self.epoch~=epoch then
		self.epoch=epoch
		for _,r in self.rims do table.clear(r.inside) end
	end
	local limit=(here-from).Magnitude+5
	for _,r in self.rims do
		if (here-r.cf.Position).Magnitude>limit then r.inside[slot]=nil continue end
		local a,b=r.cf:PointToObjectSpace(from),r.cf:PointToObjectSpace(here)
		local was=r.inside[slot]==token and distance(a,r.half)<9
		if was then
			if distance(b,r.half)>=9 then r.inside[slot]=nil end
			continue
		end
		local x,t=strike(r,a,b)
		r.inside[slot]=nil
		if x==nil then continue end
		local point=r.cf*Vector3.new(x,.03,if r.kind=="Chain" then 0 else .05)
		if not self.clear(from:Lerp(here,t),point) then continue end
		-- A slow entry consumes the same crossing. Pressing Sprint while
		-- already parked at the rim is quiet. Separate by 3 studs to rearm.
		if distance(b,r.half)<9 then r.inside[slot]=token end
		if r.kind=="Chain" then
			-- A positive rotation around the hanger's X axis sends the
			-- lower end toward -Z. Glancing passes push away from the hip.
			local z=b.Z-a.Z
			local direction=if math.abs(z)>.1*(here-from).Magnitude then z else -a.Z
			return r.kind,point,if direction>0 then -1 else 1
		end
		return r.kind,point,nil
	end
	return nil,nil,nil
end
return RimSweep
