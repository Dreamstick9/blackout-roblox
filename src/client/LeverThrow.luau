-- The fixed handle in Handles is the sole input target. Both decorative
-- grips on a shutter follow the same server snapshot as its enamel register.
local Lever={}
Lever.__index=Lever
local C,A,V=CFrame.new,CFrame.Angles,Vector3.new
local throw=math.rad(-53)
local brass,steel=Color3.fromRGB(190,143,72),Color3.fromRGB(64,67,61)

local function fitting(parent:Model,name:string,size:Vector3,cf:CFrame,color:Color3,round:boolean)
	local p=Instance.new("Part")
	p.Name=name
	p.Anchored=true
	p.CanCollide=false
	p.CanQuery,p.CanTouch,p.CastShadow=false,false,false
	p.Material=Enum.Material.Metal
	if round then p.Shape=Enum.PartType.Cylinder end
	p.Size,p.CFrame,p.Color=size,cf,color
	p.Parent=parent
	return p
end

-- Match the two mirrored sets by position. Child replication order does
-- not identify a face. A missing or solid part leaves the stock assembly.
local function find(parts,name:string,at:Vector3,radius:number)
	for _,p in parts do
		if p.Name==name and p:IsA("BasePart") and p.Anchored and not p.CanCollide
			and not p.CanTouch and not p.CanQuery and (p.CFrame.Position-at).Magnitude<radius then
			return p
		end
	end
end

local function station(gate:Model,trim:Model)
	local pieces,faces=trim:GetChildren(),{}
	for _,part in gate:GetChildren() do
		if part.Name~="Grip" or not part:IsA("BasePart") or not part.Anchored
			or part.CanQuery or part.CanTouch or part.CanCollide then continue end
		local at=part.CFrame
		local collar=find(pieces,"Grip collar",at.Position,.08)
		local foot=find(pieces,"Fulcrum",at*V(0,-.66,.045),.08)
		if not collar or not foot then continue end
		local axis=foot.CFrame
		table.insert(faces,{axis=axis,grip=part,home=at,collar=collar,seat=collar.CFrame,
			head=axis:ToObjectSpace(at),rim=axis:ToObjectSpace(collar.CFrame)})
	end
	if #faces~=2 then return end
	local added=Instance.new("Model")
	added.Name="Lever links"
	for _,face in faces do
		local axis=face.axis
		-- A brass dog sits just outboard of the stationary stem and spans
		-- from the cross pin to the underside of the grip casting.
		local y,z=face.head.Y,face.head.Z
		face.arm=C(-.176,y*.5,z*.5)*A(math.atan2(z,y),0,0)
		face.link=fitting(added,"Link",V(.091,math.sqrt(y*y+z*z),.119),axis*face.arm,brass,false)
		fitting(added,"Thrust washer",V(.071,.212,.212),axis*C(-.195,0,0),brass,true)
		fitting(added,"Pin",V(.025,.106,.106),axis*C(-.235,0,0),steel,true)
	end
	added.Parent=gate
	return {faces=faces,added=added}
end

local function set(s,position:number)
	if s.position==position then return end
	s.position=position
	local rotation=A(throw*position,0,0)
	for _,f in s.faces do
		local axis=f.axis*rotation
		f.grip.CFrame=if position==0 then f.home else axis*f.head
		f.collar.CFrame=if position==0 then f.seat else axis*f.rim
		f.link.CFrame=axis*f.arm
	end
end

function Lever.new(ctx)
	local self=setmetatable({ctx=ctx,stations={},moving={}},Lever)
	local world=ctx.world
	if not world:GetAttribute("Detailed") or world:GetAttribute("Rig") then return self end
	for _,gate in world.Gates:GetChildren() do
		local passage=world.Scenery:FindFirstChild(gate.Name)
		local trim=passage and passage:FindFirstChild("PortalTrim")
		if trim then self.stations[gate.Name]=station(gate,trim) end
	end
	return self
end

local function change(self,s,leaf,now,reset,reduced)
	local phase=leaf.phase
	if not reset and s.phase==phase and s.at==leaf.at and s.reduced==reduced then return end
	s.phase,s.at,s.reduced=phase,leaf.at,reduced
	local target=if leaf.open then 1 else 0
	local start,travel=leaf.at,0
	if phase=="Rising" then
		target,travel=1,.34
	elseif phase=="Warning" and not reduced then
		-- Take up slack during the knock. The lane is still clear.
		target,travel=.74,.16
	elseif phase=="Closing" then
		start,travel=leaf.at+.9,.34
	elseif (leaf.reason=="Blocked" or phase=="Broken") and leaf.open and not reset then
		-- The blade can reopen instantly for safety. Relax the opposing
		-- linkage from its current angle, without finishing the old stroke.
		start,travel=now,.14
	end
	self.moving[s]=nil
	if travel==0 or now>=start+travel or s.position==target then
		set(s,target)
		return
	end
	s.origin=if reset then (if leaf.open or phase=="Closing" then 1 else 0) else s.position
	s.start,s.travel,s.target=start,travel,target
	self.moving[s]=true
end

function Lever:step(_dt:number)
	local ctx=self.ctx
	local state=ctx and ctx.state
	if not state or not state.doors or ctx.stale or state.paused then return end
	local reduced=ctx.settings.reduced
	local reset=self.epoch~=state.epoch
	local refresh=reset or state.doors~=self.doors or self.reduced~=reduced
	if not refresh and not next(self.moving) then return end
	local now=ctx.now()
	if refresh then
		self.doors,self.epoch,self.reduced=state.doors,state.epoch,reduced
		for id,s in self.stations do
			local leaf=state.doors[id]
			if leaf then change(self,s,leaf,now,reset or s.position==nil,reduced) end
		end
	end
	for s in self.moving do
		local t=math.clamp((now-s.start)/s.travel,0,1)
		if t>=1 then
			set(s,s.target)
			self.moving[s]=nil
		else
			set(s,s.origin+(s.target-s.origin)*(t*t*(3-2*t)))
		end
	end
end

function Lever:destroy()
	for _,s in self.stations do
		set(s,0)
		s.added:Destroy()
	end
	table.clear(self.stations)
	table.clear(self.moving)
	self.ctx,self.doors=nil,nil
end
return Lever
