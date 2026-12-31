--!nonstrict
-- What is seen of the creature: four skinned meshes that hang from one set of
-- joints, and plain dark limbs until those have arrived. The sculpture itself
-- is in tools/husk, packed into HuskData. Nothing here decides how it moves.
local Skeleton=require(script.Parent.HuskSkeleton)
local Data=require(script.Parent.HuskData)
local Body={}
Body.__index=Body
local V,C=Vector3.new,CFrame.new
local index=Skeleton.index
local readu8,readu16=buffer.readu8,buffer.readu16

Body.names={}
Body.meshes={}
for i,mesh in Data.meshes do
	Body.names[i]=mesh.name
	Body.meshes[mesh.name]=mesh
end

-- Base 85 text to one buffer. Kept until release() because all four meshes
-- are cut from it.
local bytes:buffer?
local function open(pause)
	if bytes then return bytes end
	local digit=table.create(256,0)
	for i=1,#Data.alphabet do digit[string.byte(Data.alphabet,i)]=i-1 end
	local out=buffer.create(Data.bytes)
	local at=0
	for part=1,Data.count do
		for i,line in require(script.Parent["HuskData"..part]) do
			for j=1,#line,5 do
				local a,b,c,d,e=string.byte(line,j,j+4)
				buffer.writeu32(out,at,digit[a]+85*(digit[b]+85*(digit[c]+85*(digit[d]+85*digit[e]))))
				at+=4
			end
			if pause and i%12==0 then pause() end
		end
	end
	assert(at==Data.bytes,"Husk data is incomplete")
	bytes=out
	return out
end
function Body.release() bytes=nil end

-- Unpack one mesh. Positions are in the bind pose, in studs.
function Body.decode(name,pause)
	local mesh=assert(Body.meshes[name],name)
	local b=open(pause)
	local n,at=mesh.vertices,mesh.offset
	local low,high,uv0,uv1=mesh.low,mesh.high,mesh.uv0,mesh.uv1
	local sx,sy,sz=(high[1]-low[1])/65535,(high[2]-low[2])/65535,(high[3]-low[3])/65535
	local su,sv=(uv1[1]-uv0[1])/65535,(uv1[2]-uv0[2])/65535
	local normals,colors,charts,skins,weights=at+6*n,at+8*n,at+11*n,at+15*n,at+17*n
	local palette=at+20*n
	local out={mesh=mesh,position=table.create(n),normal=table.create(n),color=table.create(n),uv=table.create(n),
		skin=table.create(n),weight=table.create(n),sets=table.create(mesh.sets),faces=table.create(mesh.faces*3)}
	for i=0,mesh.sets-1 do
		local k=palette+5*i
		local count=readu8(b,k)
		local set=table.create(count)
		for j=1,count do set[j]=readu8(b,k+j)+1 end
		out.sets[i+1]=set
	end
	for i=0,n-1 do
		local p,q=at+6*i,normals+2*i
		out.position[i+1]=V(low[1]+readu16(b,p)*sx,low[2]+readu16(b,p+2)*sy,low[3]+readu16(b,p+4)*sz)
		local x,y=readu8(b,q)/127-1,readu8(b,q+1)/127-1
		local z=1-math.abs(x)-math.abs(y)
		if z<0 then
			x,y=(1-math.abs(y))*(if x<0 then -1 else 1),(1-math.abs(x))*(if y<0 then -1 else 1)
		end
		out.normal[i+1]=V(x,y,z).Unit
		q=colors+3*i
		out.color[i+1]=Color3.fromRGB(readu8(b,q),readu8(b,q+1),readu8(b,q+2))
		q=charts+4*i
		out.uv[i+1]=Vector2.new(uv0[1]+readu16(b,q)*su,uv0[2]+readu16(b,q+2)*sv)
		local set=out.sets[readu16(b,skins+2*i)+1]
		q=weights+3*i
		local rest=255
		local w=table.create(#set)
		for j=2,#set do
			local v=readu8(b,q+j-2)
			rest-=v
			w[j]=v/255
		end
		w[1]=rest/255
		out.skin[i+1],out.weight[i+1]=set,w
		if pause and i%256==255 then pause() end
	end
	local k,top=palette+5*mesh.sets,0
	for i=1,mesh.faces*3 do
		local v,shift=0,1
		while true do
			local c=readu8(b,k)
			k+=1
			v+=(c%128)*shift
			if c<128 then break end
			shift*=128
		end
		local id=top-v
		if v==0 then top+=1 end
		out.faces[i]=id+1
		if pause and i%3072==0 then pause() end
	end
	return out
end

-- Editable meshes that a part is still reading from.
local kept={}
-- Every bone hangs straight from the part. The joints are solved in world
-- space, so a hierarchy here would only have to be undone each frame.
-- still(assets,edit) is given by a server. What it makes is for others to see, so it has to be
-- stored, and if it cannot be there is no part.
function Body.assemble(assetService,name,pause,still)
	-- Asked for first. Where nobody may have one there is nothing to unpack for.
	local edit=assert(assetService:CreateEditableMesh(),"No room for a mesh")
	local ok,part=xpcall(function()
		local data=Body.decode(name,pause)
		local mesh=data.mesh
		local low,high=V(1,1,1)*math.huge,V(1,1,1)*-math.huge
		for _,p in data.position do low,high=low:Min(p),high:Max(p) end
		local centre=(low+high)/2
		local ids=table.create(#mesh.bones)
		for i,joint in mesh.bones do
			ids[i]=edit:AddBone({Name=joint,CFrame=C(index[joint].at-centre),Virtual=false})
		end
		local sets=table.create(#data.sets)
		for i,set in data.sets do
			local row=table.create(#set)
			for j,k in set do row[j]=ids[k] end
			sets[set]=row
		end
		local vertex,normal,color,uv={},{},{},{}
		for i,p in data.position do
			local id=edit:AddVertex(p-centre)
			vertex[i],normal[i],color[i],uv[i]=id,edit:AddNormal(data.normal[i]),edit:AddColor(data.color[i],1),edit:AddUV(data.uv[i])
			edit:SetVertexBones(id,sets[data.skin[i]])
			edit:SetVertexBoneWeights(id,data.weight[i])
			if pause and i%64==0 then pause() end
		end
		local faces=data.faces
		for i=1,#faces,3 do
			local a,b,c=faces[i],faces[i+1],faces[i+2]
			local face=edit:AddTriangle(vertex[a],vertex[b],vertex[c])
			edit:SetFaceNormals(face,{normal[a],normal[b],normal[c]})
			edit:SetFaceColors(face,{color[a],color[b],color[c]})
			edit:SetFaceUVs(face,{uv[a],uv[b],uv[c]})
			if pause and i%192==1 then pause() end
		end
		-- A server can share one immutable copy with every client. On a client the
		-- part may keep reading from the editable mesh it was made from.
		local content
		if still then content=assert(still(assetService,edit))
		else
			local shared,status
			shared,status,content=pcall(function()
				return assetService:CreateDataModelContentAsync(Content.fromObject(edit))
			end)
			if not shared or status~=Enum.CreateContentResult.Success then
				content=Content.fromObject(edit)
				kept[name]=edit
			end
		end
		local part=assetService:CreateMeshPartAsync(content,{
			CollisionFidelity=Enum.CollisionFidelity.Box,RenderFidelity=Enum.RenderFidelity.Precise})
		part.Name=name
		part.Anchored,part.CanCollide,part.CanTouch,part.CanQuery=true,false,false,false
		part.Material,part.Color,part.Reflectance=Enum.Material.SmoothPlastic,Color3.new(1,1,1),.03
		part:SetAttribute("Faces",mesh.faces)
		for _,joint in mesh.bones do
			local bone=Instance.new("Bone")
			bone.Name=joint
			bone.CFrame=C(index[joint].at-centre)
			bone.Parent=part
		end
		return part
	end,debug.traceback)
	-- What a server makes has to be stored, or nobody else sees anything of him. Without it they
	-- keep the stand-in, and that they do see.
	if ok and kept[name]==edit and game:GetService("RunService"):IsServer() then
		part:Destroy()
		ok,part=false,name.." could not be stored"
	end
	if not ok and kept[name]==edit then kept[name]=nil end
	if kept[name]~=edit then edit:Destroy() end
	if not ok then error(part,0) end
	return part
end

-- Templates by name. A server that may (Makes) builds them once for everybody. Without one, or
-- where it could not, a client has to build its own, and may be refused.
local own={}
local function common()
	return game:GetService("ReplicatedStorage"):FindFirstChild("Blackout")
end
local function stocks(patience)
	local folder=common()
	local makes=folder and folder:FindFirstChild("Makes")
	if makes then
		local policy=require(makes)
		return policy.client(folder,patience),policy.saved(folder)
	end
	return game:GetService("RunService"):IsStudio()
end
-- A part can be here before its bones are. Half of him is not to be put on.
local function entire(part,name)
	if not part then return nil end
	for _,joint in Body.meshes[name].bones do
		if not part:FindFirstChild(joint) then return nil end
	end
	return part
end
-- From the shelf, for as long as something may still come to it.
local LONGEST=180
local function shelved(name,saved)
	local folder=common()
	local shelf=folder and folder:WaitForChild("Profiles",if saved then LONGEST else 40)
	if not shelf then return nil end
	local over=os.clock()+LONGEST
	while true do
		local part=entire(shelf:FindFirstChild(name),name)
		if part then return part end
		if os.clock()>=over then return nil end
		-- Complete on a saved shelf can be here long before the parts and their bones.
		if not saved and shelf:GetAttribute("Complete")~=nil then over=math.min(over,os.clock()+(if shelf:FindFirstChild(name) then 20 else 5)) end
		task.wait(.2)
	end
end
local function template(name)
	local stocked,saved=stocks(20)
	if stocked then
		local part=shelved(name,saved)
		if part or saved then return part end
	end
	while own[name]=="busy" do task.wait(.2) end
	if own[name]==nil then
		own[name]="busy"
		local last=os.clock()
		local ok,part=pcall(Body.assemble,game:GetService("AssetService"),name,function()
			if os.clock()-last>.0015 then
				task.wait()
				last=os.clock()
			end
		end)
		if not ok then
			warn("[BLACKOUT] Husk / "..tostring(part))
			Body.release()
		end
		own[name]=ok and part or false
	end
	if name==Body.names[#Body.names] then Body.release() end
	return own[name] or nil
end
-- All four, if they are here already. A second body need not start as a
-- stand-in.
local function stocked()
	local shelf
	local available,saved=stocks(0)
	if available then
		shelf=common()
		shelf=shelf and shelf:FindFirstChild("Profiles")
	end
	local found={}
	for i,name in Body.names do
		local part=shelf and entire(shelf:FindFirstChild(name),name) or own[name]
		if not part or part=="busy" then return nil,saved end
		found[i]=part
	end
	return found,saved
end

-- The bones can be here and the shape itself still on the line, and then there is nothing to see
-- of him. Send for it once, for him and his reflection. Keep the stand-in on a refusal.
local fetched
local function fetch(parts,saved,owner)
	if fetched==nil then
		fetched="busy"
		task.spawn(function()
			local failed=false
			local ok=pcall(function()
				game:GetService("ContentProvider"):PreloadAsync(parts,function(_,status)
					if status~=Enum.AssetFetchStatus.Success then failed=true end
				end)
			end)
			fetched=ok and not failed
		end)
	end
	-- Only the deferred fitting waits. There is a body to see meanwhile.
	if owner and fetched=="busy" then
		local over=os.clock()+(if saved then LONGEST else 8)
		while fetched=="busy" and not owner.closed and os.clock()<over do task.wait(.1) end
	end
	return not saved or fetched==true
end

-- Girth of the stand-in at each joint, and the joint its far end is read from.
local rough={
	Hips={.50,"Spine1"},Spine1={.34,"Spine2"},Spine2={.62,"Chest"},Chest={.94,"Neck1"},
	Neck1={.30,"Neck2"},Neck2={.28,"Head"},Clavicle={.24,"UpperArm"},
	UpperArm={.22,"ForeArm"},ForeArm={.19,"Hand"},Hand={.20,"Finger3A"},
	Finger1A={.10,"Finger1B"},Finger2A={.09,"Finger2B"},Finger3A={.09,"Finger3B"},Finger4A={.09,"Finger4B"},Finger5A={.08,"Finger5B"},
	Thigh={.28,"Shin"},Shin={.19,"Foot"},Foot={.17,"Toe"},
}
local ends={Head={V(.66,1.10,.92),V(0,.40,-.12)},Jaw={V(.44,.28,.62),V(0,-.46,-.24)},Toe={V(.30,.10,.44),V(.02,-.04,-.20)}}
local clawed={.36,.60,.70,.62,.48}
local function stand(self,name,size,offset)
	local part=Instance.new("Part")
	part.Name=name
	part.Size=size
	part.Material=Enum.Material.SmoothPlastic
	part.Color=Color3.fromRGB(38,34,34)
	part.Anchored,part.CanCollide,part.CanTouch,part.CanQuery=true,false,false,false
	part.CastShadow=size.Magnitude>.6
	local round=Instance.new("SpecialMesh")
	round.MeshType=Enum.MeshType.Sphere
	round.Parent=part
	part.Parent=self.model
	table.insert(self.parts,part)
	table.insert(self.joints,name)
	table.insert(self.offsets,offset)
end
local function along(a,b,girth)
	local v=b-a
	local length=v.Magnitude
	local side=if math.abs(v.Unit.Y)>.9 then Vector3.zAxis else Vector3.yAxis
	return V(girth,length+girth*.8,girth),CFrame.fromMatrix(v/2,side:Cross(v.Unit).Unit,v.Unit)
end
local function silhouette(self)
	for _,joint in Skeleton.joints do
		local name=joint.name
		local side=string.match(name,"[RL]$") or ""
		local base=if side=="" then name else string.sub(name,1,-2)
		local row,cap=rough[base],ends[base]
		if row then
			local far=index[row[2]..side] or index[row[2]]
			local size,offset=along(joint.at,far.at,row[1])
			stand(self,name,size,offset)
		elseif cap then
			stand(self,name,cap[1],C(cap[2]))
		else
			-- Last joint of a finger: keep going the way it was going.
			local digit=tonumber(string.match(base,"%d"))
			local way=(joint.at-index[joint.parent].at).Unit*clawed[digit]
			local size,offset=along(Vector3.zero,way,.06)
			stand(self,name,size,offset)
		end
	end
end

local function resized(cf,k)
	return cf+cf.Position*(k-1)
end

-- Mesh bounds, bone bind offsets and the temporary silhouette must change
-- together. A late mesh replaces the silhouette at its current size.
function Body:resize(size)
	local ratio=size/(self.size or 1)
	if ratio==1 then return end
	self.size=size
	for i,part in self.parts do
		part.Size*=ratio
		if self.ready then
			local piece=self.pieces[i]
			piece.seat=resized(piece.seat,ratio)
			part:FindFirstChild(piece.root).CFrame=piece.seat:Inverse()
			for j,bone in piece.bones do
				piece.unbind[j]=resized(piece.unbind[j],ratio)
				bone.CFrame=piece.unbind[j]:Inverse()
			end
		else
			self.offsets[i]=resized(self.offsets[i],ratio)
		end
	end
end

local function dress(self,templates)
	for _,part in self.parts do part:Destroy() end
	self.parts,self.joints,self.offsets,self.frames={},{},{},{}
	self.pieces={}
	for i,name in Body.names do
		local mesh=Body.meshes[name]
		local part=templates[i]:Clone()
		part.CastShadow=true
		local piece={root=mesh.root,joints={},bones={},unbind={}}
		for _,joint in mesh.bones do
			local bone=part:FindFirstChild(joint)
			if joint==mesh.root then
				-- The part follows this joint, so its own bone never moves.
				piece.seat=bone.CFrame:Inverse()
				continue
			end
			table.insert(piece.joints,joint)
			table.insert(piece.bones,bone)
			table.insert(piece.unbind,bone.CFrame:Inverse())
		end
		self.parts[i],self.pieces[i]=part,piece
		part.Parent=self.model
	end
	self.ready,self.near=true,nil
	local size=self.size
	self.size=1
	if size then self:resize(size) end
	if self.last then self:apply(self.last) end
end

-- templates: parts to use at once instead of waiting for the shelf.
function Body.new(templates)
	local self=setmetatable({model=Instance.new("Model"),parts={},joints={},offsets={},frames={},ready=false,closed=false},Body)
	self.model.Name="CrawlerSkin"
	local saved
	if not templates then templates,saved=stocked() end
	if templates and fetch(templates,saved) then
		dress(self,templates)
	else silhouette(self) end
	task.defer(function()
		local found={}
		for i,name in Body.names do
			if self.ready or self.closed then break end
			found[i]=template(name)
			if not found[i] then return end
		end
		if self.closed then return end
		if not self.ready and not fetch(found,saved,self) then return end
		if self.closed then return end
		if not self.ready then dress(self,found) end
		-- Shape first. The skin maps are a refinement and may be refused.
		require(script.Parent.HuskHide).apply(self)
	end)
	return self
end

-- He is painted for the moment his face is in yours, when there has to be flesh to see.
-- From three studs and further he is what he always was, and that is darker. Between the
-- two it comes up with him, by sixteenths.
Body.Dim,Body.Near,Body.Far=.82,1.9,3.1
local function nearness(self,at)
	local camera=workspace.CurrentCamera
	if not camera or not self.ready then return end
	local near=1-math.clamp(((camera.CFrame.Position-at).Magnitude-Body.Near)/(Body.Far-Body.Near),0,1)
	near=math.round(near*16)/16
	if near==self.near then return end
	self.near=near
	local level=Body.Dim+(1-Body.Dim)*near
	for _,part in self.parts do part.Color=Color3.new(level,level,level) end
end

-- pose: joint name to world CFrame, bind rotation identity.
function Body:apply(pose,batch)
	self.last=pose
	if pose.Head then nearness(self,pose.Head.Position) end
	local frames=self.frames
	if self.ready then
		for i,piece in self.pieces do
			local frame=pose[piece.root]*piece.seat
			frames[i]=frame
			local inverse=frame:Inverse()
			local joints,unbind=piece.joints,piece.unbind
			for j,bone in piece.bones do
				bone.Transform=unbind[j]*(inverse*pose[joints[j]])
			end
		end
	else
		local offsets=self.offsets
		for i,joint in self.joints do frames[i]=pose[joint]*offsets[i] end
	end
	-- In the glass the reflected suits and the foreman move together.
	if batch then
		local at=#batch.parts+1
		table.move(self.parts,1,#self.parts,at,batch.parts)
		table.move(frames,1,#self.parts,at,batch.frames)
	else
		workspace:BulkMoveTo(self.parts,frames,Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function Body:show(on)
	self.model.Parent=if on and not self.closed then workspace else nil
end

function Body:destroy()
	if self.closed then return end
	self.closed=true
	if self.maps then require(script.Parent.HuskHide).release(self) end
	self.model:Destroy()
end

return Body
