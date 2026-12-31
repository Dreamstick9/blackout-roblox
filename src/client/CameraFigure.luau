--!nonstrict
-- Who is on a tube. He is black and they are pale, so that anybody can tell at the size of a
-- thumbnail which is which. Plain parts and nothing else: that is all a ViewportFrame draws again
-- when it moves.
--
--   Figure.him(parent)      :set(joints,size)  joints as HunterView draws them, in the world
--   Figure.friend(parent)   :set(character,lamp,life,crouch)
--   both                    :park()  gone from the picture. set brings it back. False from set if
--                           nothing has moved by as much as a point on the glass
--   Figure.last(parent,lens,floor,size)  he with his head lifted to that lens, as he looked at the
--                           end. It stays burnt into the glass and does not move
local Shape=require(script.Parent.CameraShape)
local Skeleton=require(script.Parent.HuskSkeleton)
local Stare=require(script.Parent.CameraStare)
local Figure={}
local V,C,A,RGB=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local up,flat=Vector3.yAxis,V(1,0,1)
Figure.Black,Figure.Tooth,Figure.Pale,Figure.Lamp=11,158,204,255
-- Studs that count as having moved. A picture is only drawn again when something in it is.
local MOVED=.02
-- Forms, as in CameraPlates.
local BLOCK,BALL=0,2

function Figure.part(parent,kind,size,grey,name)
	local p=Instance.new(if kind==3 then "WedgePart" else "Part")
	p.Name=name or "Piece"
	p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
	p.Material=Enum.Material.SmoothPlastic
	if kind==1 then p.Shape=Enum.PartType.Cylinder
	elseif kind==BALL then
		local round=Instance.new("SpecialMesh")
		round.MeshType,round.Parent=Enum.MeshType.Sphere,p
	end
	p.Size,p.Color=size,RGB(grey,grey,grey)
	p.Parent=parent
	return p
end
local part=Figure.part

local Body={}
Body.__index=Body
local function body(parent,name)
	local folder=Instance.new("Folder")
	folder.Name=name
	return setmetatable({folder=folder,parent=parent,on=false},Body)
end
function Body:park()
	if not self.on then return false end
	self.on=false
	self.folder.Parent=nil
	return true
end
local function show(self)
	if self.on then return end
	self.on=true
	self.folder.Parent=self.parent
end
function Body:destroy() self.folder:Destroy() end

-- Him ----------------------------------------------------------------------------------
local rows={}
for _,r in Shape.Body do
	table.insert(rows,{joint=r[1],size=V(r[2],r[3],r[4]),at=V(r[5],r[6],r[7]),
		turn=CFrame.fromMatrix(V(),V(r[8],r[9],r[10]),V(r[11],r[12],r[13])):Orthonormalize()})
end
-- A tooth is two points wide on the glass. As pegs, and half as wide again, they are a row of teeth
-- there and not a few grains.
local PEG=V(1.65,1.12,1.3)
for _,r in Shape.Teeth do table.insert(rows,{joint=r[1],size=V(r[2],r[3],r[4])*PEG,at=V(r[5],r[6],r[7]),turn=C(),tooth=true}) end
Figure.Pieces=#rows

local Him=setmetatable({},{__index=Body})
Him.__index=Him
local function husk(parent,name,dark,tooth)
	local self=setmetatable(body(parent,name),Him)
	self.parts,self.offsets,self.size={},{},nil
	for i,r in rows do
		self.parts[i]=part(self.folder,if r.tooth then BLOCK else BALL,r.size,if r.tooth then tooth else dark,r.joint)
	end
	return self
end
-- He is bigger than he was carved, and everything grows from its own joint.
local function fit(self,size)
	if self.size==size then return end
	self.size=size
	for i,r in rows do
		self.parts[i].Size=r.size*size
		self.offsets[i]=C(r.at*size)*r.turn
	end
end
-- The ends that can move by themselves while the rest stands still.
local ends={"Head","Hips","HandR","HandL","FootR","FootL","Jaw"}
local function still(self,joints)
	local last=self.last
	if not last then self.last={} return false end
	for i,name in ends do
		local a,b=joints[name],last[i]
		if not b or (a.Position-b.Position).Magnitude>MOVED or a.LookVector:Dot(b.LookVector)<.9999 then return false end
	end
	return true
end
function Him:set(joints,size)
	size=size or 1
	if self.on and self.size==size and still(self,joints) then return false end
	fit(self,size)
	self.last=self.last or {}
	for i,name in ends do self.last[i]=joints[name] end
	local parts,offsets=self.parts,self.offsets
	for i,r in rows do parts[i].CFrame=joints[r.joint]*offsets[i] end
	show(self)
	return true
end
function Figure.him(parent) return husk(parent,"He",Figure.Black,Figure.Tooth) end

-- The last look -------------------------------------------------------------------------
-- The same joints that HuskMotion gives him when he stands and listens, on the floor under that
-- lens. Nobody has to have been there: whoever comes back later finds it in the glass.
function Figure.last(parent,lens,floor,size)
	size=size or 1
	local to=(lens-floor)*flat
	to=if to.Magnitude>.05 then to.Unit else V(0,0,-1)
	local joints
	pcall(function()
		local motion=require(script.Parent.HuskMotion).new(1)
		motion.reduced=true
		joints=motion:step(1/30,{cframe=CFrame.lookAt(V(0,1.6,0),V(0,1.6,0)+to),mode="Listen",tall=true,poised=1e6-9,began=1e6-9,
			attend=V(0,5,0)+to*30,serial=1,cycle=3.6,out=1.6,breath=1e6},1e6)
	end)
	local out={}
	for _,joint in Skeleton.joints do
		local cf=joints and joints[joint.name] or CFrame.lookAt(V(),to)*C(joint.at)
		-- Grown from the floor he stands on.
		out[joint.name]=C(V(floor.X,floor.Y,floor.Z)+cf.Position*size)*cf.Rotation
	end
	Stare.lift(out,lens,Stare.Rise)
	-- What was dark there is worn into the glass as light, and his teeth more than that.
	local self=husk(parent,"Last look",96,255)
	self:set(out,size)
	self.joints=out
	return self
end

-- They ----------------------------------------------------------------------------------
-- A coverall and a helmet over the fifteen parts that everybody has. Two parts make one limb:
-- from the far end of the one to the far end of the other. The fifth number is how much longer it
-- is than that, and the last how far it is drawn in to the body: the suit has the shoulders of a
-- person, and what is under it has those of a toy.
local limbs={
	{"Torso","UpperTorso","LowerTorso",V(1.52,0,.96),.1,0},
	{"ArmR","RightUpperArm",nil,V(.60,0,.62),.2,-.46},{"ArmL","LeftUpperArm",nil,V(.60,0,.62),.2,.46},
	{"ForeR","RightLowerArm","RightHand",V(.52,0,.54),0,-.46},{"ForeL","LeftLowerArm","LeftHand",V(.52,0,.54),0,.46},
	{"ThighR","RightUpperLeg",nil,V(.72,0,.78),.2,-.08},{"ThighL","LeftUpperLeg",nil,V(.72,0,.78),.2,.08},
	{"ShinR","RightLowerLeg","RightFoot",V(.60,0,.68),0,-.08},{"ShinL","LeftLowerLeg","LeftFoot",V(.60,0,.68),0,.08},
}
local HELMET,FACE,LAMP=V(1.38,1.0,1.54),V(1.0,1.2,1.0),V(.34,.34,.34)
local Friend=setmetatable({},{__index=Body})
Friend.__index=Friend
function Figure.friend(parent)
	local self=setmetatable(body(parent,"Friend"),Friend)
	self.head=part(self.folder,BALL,FACE,Figure.Pale,"Head")
	self.helmet=part(self.folder,BALL,HELMET,Figure.Pale,"Helmet")
	self.lamp=part(self.folder,BALL,LAMP,Figure.Lamp,"Lamp")
	self.limbs={}
	for i,row in limbs do self.limbs[i]=part(self.folder,BLOCK,V(row[4].X,1,row[4].Z),Figure.Pale,row[1]) end
	self.last={}
	return self
end
-- How high the body they carry about stands over the floor, how low somebody goes who crouches,
-- and how high off the floor somebody is who lies on it.
local STAND,LOW,LYING=3,.74,.62
local function frame(root,life,crouch)
	if life=="Down" then
		local at=root.Position
		-- On their face, with their head the way they were looking.
		return C(at-up*(STAND-LYING))*root.Rotation*A(-math.pi/2,0,0)*root:Inverse(),1
	end
	return nil,if crouch then LOW else 1
end
function Friend:set(character,lamp,life,crouch)
	local root,head=character:FindFirstChild("HumanoidRootPart"),character:FindFirstChild("Head")
	if not root or not head then return self:park() end
	local base=root.CFrame
	local turn,low=frame(base,life,crouch)
	local floor=base.Position.Y-STAND
	local function place(cf)
		if turn then return turn*cf end
		if low==1 then return cf end
		return cf-up*((cf.Position.Y-floor)*(1-low))
	end
	-- Whoever breathes and does nothing else is not a new picture.
	local here=head.CFrame
	local hand,foot=character:FindFirstChild("RightHand"),character:FindFirstChild("RightFoot")
	local now={base.Position,here.Position,if hand then hand.CFrame.Position else here.Position,
		if foot then foot.CFrame.Position else here.Position,base.LookVector*2,here.LookVector}
	local same=self.on and self.lit==lamp and self.life==life and self.low==low
	for i,at in now do if not self.last[i] or (at-self.last[i]).Magnitude>MOVED*2 then same=false end end
	if same then return false end
	self.last,self.life,self.low=now,life,low
	self.head.CFrame=place(here)
	self.helmet.CFrame=place(here*C(0,.3,-.06))
	for i,row in limbs do
		local a,b=character:FindFirstChild(row[2]),row[3] and character:FindFirstChild(row[3])
		local p=self.limbs[i]
		if not a then p.CFrame=place(base) continue end
		local top=a.CFrame*V(0,a.Size.Y/2,0)
		local bottom=if b then b.CFrame*V(0,-b.Size.Y/2,0) else a.CFrame*V(0,-a.Size.Y/2,0)
		local drawn=(character:FindFirstChild("UpperTorso") or root).CFrame.RightVector*row[6]
		top+=drawn
		bottom+=drawn
		local along=top-bottom
		local length=math.max(.2,along.Magnitude)
		local y=if along.Magnitude>.05 then along.Unit else a.CFrame.UpVector
		local x=a.CFrame.RightVector
		x=(x-y*x:Dot(y))
		x=if x.Magnitude>.05 then x.Unit else a.CFrame.RightVector
		local tall=math.round((length*(if low<1 then .5+.5*low else 1)+row[5])*20)/20
		if math.abs(p.Size.Y-tall)>.04 then p.Size=V(row[4].X,tall,row[4].Z) end
		p.CFrame=place(CFrame.fromMatrix((top+bottom)/2,x,y))
	end
	-- Off is not dark. It is not there.
	if self.lit~=lamp then
		self.lit=lamp
		self.lamp.Transparency=if lamp then 0 else 1
	end
	local chest=character:FindFirstChild("UpperTorso") or root
	self.lamp.CFrame=place(chest.CFrame*C(.42,.35,-.62))
	show(self)
	return true
end

return table.freeze(Figure)
