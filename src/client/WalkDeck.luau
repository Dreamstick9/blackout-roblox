-- One visual per finish, independent of the individual ramp and wedge
-- colliders. Each turn uses the actual wall bisectors at the navigation posts.
local WalkDeck={}
WalkDeck.__index=WalkDeck
local V,uv=Vector3.new,Vector2.new
local up,flat=Vector3.yAxis,V(1,0,1)
local function sections(world,wet)
	local lanes,order,slabs={},{},{}
	for _,lane in world.Scenery:GetChildren() do
		if lane:GetAttribute("Wet")~=wet or not lane:GetAttribute("From") then continue end
		lanes[lane.Name]={}
		table.insert(order,lane.Name)
		for _,p in lane:GetChildren() do
			if p.Name=="Way" and p:IsA("BasePart") then table.insert(slabs,p) end
		end
	end
	assert(#slabs>0,"Missing passage floor")
	for _,post in world.Navigation:GetChildren() do
		local route=lanes[post:GetAttribute("SoundLane")]
		if route then route[post:GetAttribute("Knot")]=post end
	end
	table.sort(order)
	local blocks={}
	local lo,hi=V(1e6,1e6,1e6),V(-1e6,-1e6,-1e6)
	for _,key in order do
		local posts=lanes[key]
		assert(#posts>1,"Missing lane "..key)
		local length=0
		for i=1,#posts-1 do
			local a=posts[i].Position-up*1.6
			local b=posts[i+1].Position-up*1.6
			local cut=posts[i]:GetAttribute("Aperture")
			local axis=((b-a)*flat).Unit
			local right=axis:Cross(up)
			local normal=right:Cross((b-a).Unit)
			local l,r=right+axis*cut.Y,right+axis*cut.Z
			local half=cut.X
			local block={a-l*half,a+l*half,b+r*half,b-r*half}
			-- The caster is 0.36 studs deep, measured normal to the grade.
			for j=1,4 do
				block[j+4]=block[j]-normal*.36
				lo=lo:Min(block[j]):Min(block[j+4])
				hi=hi:Max(block[j]):Max(block[j+4])
			end
			block.start=length/16
			length+=(b-a).Magnitude
			block.finish=length/16
			table.insert(blocks,block)
		end
	end
	return blocks,slabs,(lo+hi)*.5
end

local function pour(mesh,block,center)
	local ids={}
	for i=1,8 do ids[i]=mesh:AddVertex(block[i]-center) end
	local function panel(a,b,c,d,start,finish)
		local cross=(block[b]-block[a]):Cross(block[d]-block[a])
		local normal=mesh:AddNormal(cross.Unit)
		local p=mesh:AddUV(uv(0,start))
		local q=mesh:AddUV(uv(1,start))
		local s=mesh:AddUV(uv(1,finish))
		local t=mesh:AddUV(uv(0,finish))
		local function triangle(i,j,k,u,v,w)
			local id=mesh:AddTriangle(ids[i],ids[j],ids[k])
			mesh:SetFaceUVs(id,{u,v,w})
			mesh:SetFaceNormals(id,{normal,normal,normal})
		end
		triangle(a,b,c,p,q,s)
		triangle(a,c,d,p,s,t)
	end
	panel(1,2,3,4,block.start,block.finish)
	panel(8,7,6,5,block.finish,block.start)
	panel(1,5,6,2,0,1)
	panel(2,6,7,3,0,1)
	panel(3,7,8,4,0,1)
	panel(4,8,5,1,0,1)
end

function WalkDeck.new(world)
	return setmetatable({world=world,hidden={}},WalkDeck)
end
function WalkDeck:apply(assets,wet,maps)
	assert(not self.closed and not self.mesh,"Walk finish already installed")
	local blocks,slabs,center=sections(self.world,wet)
	local mesh=assert(assets:CreateEditableMesh(),"Walk mesh budget")
	self.mesh=mesh
	for _,block in blocks do pour(mesh,block,center) end
	mesh:RemoveUnused()
	-- A mesh that can still be written to takes a tenth of all the room a client has for
	-- such things, whatever is in it. Where the engine will make a copy that cannot be,
	-- the floor is made of that and the room is free again.
	local shared,status,content=pcall(function() return assets:CreateDataModelContentAsync(Content.fromObject(mesh)) end)
	if not shared or status~=Enum.CreateContentResult.Success then content=nil end
	if self.closed then return end
	local piece=assets:CreateMeshPartAsync(content or Content.fromObject(mesh),{CollisionFidelity=Enum.CollisionFidelity.Box})
	if content then self.mesh=nil mesh:Destroy() end
	if self.closed then piece:Destroy() return end
	self.piece=piece
	piece.Name=if wet then "Wet return" else "Dry walk"
	piece.Anchored=true
	piece.CanCollide,piece.CanQuery,piece.CanTouch=false,false,false
	piece.CFrame=CFrame.new(center)
	piece.Color=Color3.new(1,1,1)
	piece.Material=Enum.Material.SmoothPlastic
	local finish=assets:CreateSurfaceAppearanceAsync(maps)
	if self.closed then finish:Destroy() return end
	finish.Parent=piece
	-- No yields while switching. Retain the authored surface if the renderer
	-- cannot allocate either asset or if the model was removed while loading.
	for _,p in slabs do assert(p.Parent and p.Parent.Parent==self.world.Scenery,"Walk removed") end
	piece.Parent=self.world.Scenery
	for _,p in slabs do
		self.hidden[p]=p.LocalTransparencyModifier
		p.LocalTransparencyModifier=1
	end
end
function WalkDeck:destroy()
	if self.closed then return end
	self.closed=true
	for slab,alpha in self.hidden do
		if slab.Parent then slab.LocalTransparencyModifier=alpha end
	end
	table.clear(self.hidden)
	if self.piece then self.piece:Destroy() end
	if self.mesh then self.mesh:Destroy() end
end
return WalkDeck
