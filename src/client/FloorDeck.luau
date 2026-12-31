-- Wrap the local finish on a copy of the slab. Use the original collider
-- for contact, material, occlusion queries and footsteps in both modes.
local Deck={}
Deck.__index=Deck
local function blank(mesh,size,width,depth)
	local half=size*.5
	local ids,uv={},{}
	for _,y in {1,-1} do
		for _,point in {{1,1},{-1,1},{-1,-1},{1,-1}} do
			local x,z=point[1]*half.X,point[2]*half.Z
			table.insert(ids,mesh:AddVertex(Vector3.new(x,y*half.Y,z)))
			table.insert(uv,mesh:AddUV(Vector2.new((half.X-1-x)/width,(half.Z-1-z)/depth)))
		end
	end
	local function face(a,b,c,n,u,v,w)
		local id=mesh:AddTriangle(ids[a],ids[b],ids[c])
		mesh:SetFaceUVs(id,{u or uv[a],v or uv[b],w or uv[c]})
		mesh:SetFaceNormals(id,{n,n,n})
	end
	local function panel(a,b,c,d,axis)
		local n=mesh:AddNormal(axis)
		if axis.Y~=0 then
			face(a,b,c,n)
			face(a,c,d,n)
			return
		end
		local span=if axis.X==0 then size.X/width else size.Z/depth
		local u,v=mesh:AddUV(Vector2.zero),mesh:AddUV(Vector2.new(span,0))
		local w,t=mesh:AddUV(Vector2.new(span,size.Y/depth)),mesh:AddUV(Vector2.new(0,size.Y/depth))
		face(a,b,c,n,u,v,w)
		face(a,c,d,n,u,w,t)
	end
	panel(1,4,3,2,Vector3.yAxis)
	panel(5,6,7,8,-Vector3.yAxis)
	panel(1,2,6,5,Vector3.zAxis)
	panel(2,3,7,6,-Vector3.xAxis)
	panel(3,4,8,7,-Vector3.zAxis)
	panel(4,1,5,8,Vector3.xAxis)
	mesh:RemoveUnused()
end

function Deck.new(slab)
	return setmetatable({slab=slab},Deck)
end

function Deck:apply(assets,width,depth,maps)
	local slab=self.slab
	local mesh=assert(assets:CreateEditableMesh(),"Floor mesh budget")
	self.mesh=mesh
	blank(mesh,slab.Size,width,depth)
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
	piece.Anchored=true
	piece.CanCollide=false
	piece.CanQuery=false
	piece.CanTouch=false
	piece.CastShadow=slab.CastShadow
	piece.Size=slab.Size
	piece.CFrame=slab.CFrame
	piece.Name="SealedFloor"
	piece.Color=Color3.new(1,1,1)
	piece.Material=Enum.Material.SmoothPlastic
	local finish=assets:CreateSurfaceAppearanceAsync(maps)
	if self.closed then finish:Destroy() return end
	finish.Parent=piece
	assert(slab.Parent,"Floor removed")
	piece.Parent=slab
	self.prior=slab.LocalTransparencyModifier
	slab.LocalTransparencyModifier=1
end

function Deck:destroy()
	if self.closed then return end
	self.closed=true
	if self.prior~=nil and self.slab.Parent then self.slab.LocalTransparencyModifier=self.prior end
	if self.piece then self.piece:Destroy() end
	if self.mesh then self.mesh:Destroy() end
end

return Deck
