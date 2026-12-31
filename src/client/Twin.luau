--!nonstrict
-- The same thing again, on the other side of a mirror. Nothing in the engine can be
-- mirrored. But whatever is the same on both sides of its own middle can be reflected
-- twice, in the glass and across that middle, and two reflections are an ordinary turn:
--
--   frame' = fromMatrix(M(p), -M(x), M(y), M(z))        M is the reflection in the glass
--
-- So furniture is turned, one piece at a time. His left side is moved by the frames of his
-- right, and the two gloves are changed for each other.
--
--   Twin.new(plane)          a number is the glass x = plane. Or a CFrame on it, X out of it
--   point(p) frame(cf)       one of either
--   static(list, folder)     copies of parts and models that do not move. Gives how many
--   marsh()                  a second body for him: step(rig) from what the first was last
--                            told, hide(), destroy()
--   crew(slot)               a second suit. step(rig, batch) for a friend's, own(ctx, rig, p,
--                            batch, dt) for my own, which nobody poses in first person, and
--                            stand(ctx, rig, p, dt) for the pose without the picture
--   Twin.swap(name)          the joint on the other side
--   Twin.joints(rig, kind)   the places the steel wants, of "Marsh" or of a suit
local package=script.Parent
local function need(id) return require(package:WaitForChild(id,10)) end
local Skeleton=need("HuskSkeleton")
local Twin={}
Twin.__index=Twin
local V,C=Vector3.new,CFrame.new

-- Across its own middle, seen from its own frame.
local function flip(cf,twiceX)
	local x,y,z,a,b,c,d,e,f,g,h,i=cf:GetComponents()
	return C((twiceX or 0)-x,y,z,a,-b,-c,-d,e,f,-g,h,i)
end
Twin.flip=flip

function Twin.new(plane)
	local square=type(plane)=="number"
	local glass=if square then C(plane,0,0) else plane
	return setmetatable({glass=glass,back=glass:Inverse(),twiceX=if square then 2*plane else nil,copies={}},Twin)
end
function Twin:point(p)
	local q=self.back*p
	return self.glass*V(-q.X,q.Y,q.Z)
end
function Twin:frame(cf)
	-- The panes have their normal along X. No need to move into and
	-- out of the glass frame for every joint of every suit.
	if self.twiceX then return flip(cf,self.twiceX) end
	return self.glass*flip(self.back*cf)
end

-- What does not move ------------------------------------------------------------------------
local drawn={SpecialMesh=true,SurfaceAppearance=true,Decal=true,Texture=true,WrapTexture=true}
local function copy(self,p,folder)
	-- What a sculpture has replaced is still there, and not to be seen.
	if p.Transparency>=1 or p.LocalTransparencyModifier>=1 then return 0 end
	local n=p:Clone()
	for _,child in n:GetChildren() do if not drawn[child.ClassName] then child:Destroy() end end
	n.Anchored,n.CanCollide,n.CanTouch,n.CanQuery=true,false,false,false
	n.CFrame=self:frame(p.CFrame)
	n.Parent=folder
	return 1
end
function Twin:static(list,folder)
	local count=0
	for _,item in list do
		if item:IsA("BasePart") then count+=copy(self,item,folder) end
		for _,p in item:GetDescendants() do if p:IsA("BasePart") then count+=copy(self,p,folder) end end
	end
	return count
end

-- Him -----------------------------------------------------------------------------------------
local other={}
for _,joint in Skeleton.joints do
	local base,side=string.match(joint.name,"^(.-)([RL])$")
	local name=if base then base..(if side=="R" then "L" else "R") else joint.name
	other[joint.name]=if Skeleton.index[name] then name else joint.name
end
function Twin.swap(name) return other[name] or name end

local Marsh={}
Marsh.__index=Marsh
function Twin:marsh()
	local body=need("HuskBody").new()
	if body.model then body.model.Name="CrawlerPicture" end
	return setmetatable({twin=self,body=body,pose={}},Marsh)
end
function Marsh:step(rig,batch)
	local last=rig and rig.last
	if not last then self:hide() return false end
	local pose,twin=self.pose,self.twin
	for name,from in other do
		local cf=last[from]
		if cf then pose[name]=twin:frame(cf) end
	end
	if self.body.resize then self.body:resize(rig.size or 1) end
	self.body:apply(pose,batch)
	if not self.on then self.on=true self.body:show(true) end
	return true
end
function Marsh:hide()
	if self.on then self.on=false self.body:show(false) end
end
function Marsh:destroy() self.body:destroy() end

-- The crew --------------------------------------------------------------------------------------
local LIMBS={"upper","fore","hand","thigh","shin","boot"}
local Suit={}
Suit.__index=Suit
function Twin:crew(slot)
	return setmetatable({twin=self,slot=slot},Suit)
end
-- A turned part keeps its own middle, and its seat in the limb goes to the other side.
local function build(self,rig,pattern,shelf)
	local suit=need("WorkwearPatterns").new(self.slot,pattern,shelf,rig.scale)
	if self.suit then self.suit.model:Destroy() end
	suit.model.Name="Picture"..self.slot
	self.suit,self.scale,self.frames=suit,rig.scale,{}
	local rows={}
	local function row(at,side,group,crossed)
		local seats={}
		for j=group.from,group.to do seats[j]=if crossed then suit.offsets[j] else flip(suit.offsets[j]) end
		table.insert(rows,{at=at,side=side,from=group.from,to=group.to,seats=seats})
	end
	for _,name in {"head","chest","hips"} do row(name,nil,suit[name]) end
	-- A left limb is cut to be the picture of a right one, and a left glove even more so.
	for side=-1,1,2 do for _,name in LIMBS do row(name,side,suit[-side][name],true) end end
	self.rows=rows
	return suit
end
local function same(self,rig,pattern,shelf)
	local suit=self.suit
	return suit and suit.pattern==pattern and suit.shelf==shelf and self.scale==rig.scale
end
local function lay(self,source,batch)
	local twin,suit=self.twin,self.suit
	local n,parts,frames=#batch.parts,batch.parts,batch.frames
	for i,row in self.rows do
		local group=if row.side then source[row.side][row.at] else source[row.at]
		local cf=group and group.frame
		if not cf or self.frames[i]==cf and self.on then continue end
		self.frames[i]=cf
		local to=twin:frame(cf)
		local seats=row.seats
		for j=row.from,row.to do
			n+=1
			parts[n]=suit.parts[j]
			frames[n]=to*seats[j]
		end
	end
	for side=-1,1,2 do
		local mine,from=suit[-side].hand,source[side].hand
		local closed=from.closed==true
		if mine.Grip and (mine.shut~=closed or source==suit) then
			mine.shut=closed
			mine.Reach.LocalTransparencyModifier=if closed then 1 else 0
			mine.Grip.LocalTransparencyModifier=if closed then 0 else 1
		end
	end
	if not self.on then self.on=true suit.model.Parent=workspace end
end

function Suit:step(rig,batch)
	local source=rig and rig.suit
	if not source or not source.model.Parent then self:hide() return false end
	if not same(self,rig,source.pattern,source.shelf) then build(self,rig,source.pattern,source.shelf) self.on=false end
	lay(self,source,batch)
	if self.lit~=source.on then
		self.lit=source.on
		self.suit.lens.Color,self.suit.lens.Material=source.lens.Color,source.lens.Material
	end
	return true
end
-- In first person nobody poses my own suit. This one is, by the same hands as a friend's, and
-- none of what that says about a lamp or a face is told to anybody.
local scratch={parts={},frames={}}
-- stand(ctx, rig, p, dt) is only the posing, with nothing of it to be seen. The steel wants that.
function Suit:stand(ctx,rig,p,dt)
	if not rig or not rig.character or not rig.character.Parent then self:hide() return nil end
	local look=need("WorkwearPatterns")
	if not self.pattern or not self.shelf then
		self.wait=(self.wait or 0)-dt
		if self.wait<=0 then self.pattern,self.shelf=look.available(game:GetService("ReplicatedStorage")) self.wait=.5 end
	end
	if not same(self,rig,self.pattern,self.shelf) then
		build(self,rig,self.pattern,self.shelf)
		self.on=false
		self.rig=nil
	end
	if self.of~=rig or not self.rig then
		self.of=rig
		self.rig=setmetatable({suit=self.suit,low=0,down=0,phase=0,native=0,gait=0,elapsed=0,direction=Vector3.zero,crawling=0,assisting=0,towed=0},{__index=rig})
	end
	if self.told~=ctx then
		self.told=ctx
		-- What is in my own hand is where my own hand is, and not a hand's breadth beside it, as
		-- a friend's would be.
		local ids=setmetatable({},{__index=function(_,id)
			local row=ctx.haulView.ids and ctx.haulView.ids[id]
			return row and setmetatable({mine=false,rel=row.rel},{__index=row})
		end})
		local hands=setmetatable({ids=ids},{__index=function(_,key) return ctx.haulView and ctx.haulView[key] end})
		self.ctx=setmetatable({workLamp={},workLampHead={},workFace={}},{__index=function(_,key)
			if key=="haulView" and ctx.haulView then return hands end
			return ctx[key]
		end})
	end
	table.clear(scratch.parts)
	table.clear(scratch.frames)
	need("WorkwearMotion").apply(self.ctx,self.rig,p,scratch,math.min(dt,.167))
	return self.rig
end
function Suit:own(ctx,rig,p,batch,dt)
	if not self:stand(ctx,rig,p,dt) then return false end
	lay(self,self.suit,batch)
	return true
end
-- Groups of frames made by hand, for somebody who is not there.
function Suit:pose(rig,source,batch)
	if not same(self,rig,rig.pattern,rig.shelf) then build(self,rig,rig.pattern,rig.shelf) self.on=false end
	lay(self,source,batch)
end
function Suit:hide()
	if self.on then
		self.on=false
		table.clear(self.frames)
		self.suit.model.Parent=nil
	end
end
function Suit:destroy()
	if self.suit then self.suit.model:Destroy() self.suit=nil end
	self.on=false
end

-- For the steel: head, shoulders, hips, knees, feet and hands, and how broad they are.
local list={"Head","UpperArmR","UpperArmL","HandR","HandL","ThighR","ThighL","ShinR","ShinL","ToeR","ToeL"}
function Twin.joints(rig,kind,out)
	out=out or {}
	if kind=="Marsh" then
		local last=rig and rig.last
		if not last then return nil end
		for _,name in list do out[name]=last[name].Position end
		out.size=rig.size or 1
		return out
	end
	local suit=rig and rig.suit
	if not suit or not suit.head.frame then return nil end
	out.Head=suit.head.frame.Position
	for side=-1,1,2 do
		local s,limb=if side==1 then "R" else "L",suit[side]
		out["UpperArm"..s],out["Hand"..s]=limb.upper.frame.Position,limb.hand.frame.Position
		out["Thigh"..s],out["Shin"..s],out["Toe"..s]=limb.thigh.frame.Position,limb.shin.frame.Position,limb.boot.frame.Position
	end
	out.size=rig.scale or 1
	return out
end
return Twin
