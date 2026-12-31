-- Use the skin loader's apertures, including the far end of an open walk.
local Pictures={}
Pictures.__index=Pictures

local function texture(id)
	if type(id)=="string" then id=tonumber(id:match("^rbxassetid://(%d+)$") or id) end
	if type(id)=="number" and id>0 and id%1==0 then
		return "rbxassetid://"..string.format("%.0f",id)
	end
end

function Pictures.new(ctx)
	if not ctx.shared then return end
	local ids=require(ctx.shared:WaitForChild("PictureIds"))
	local signs=require(script.Parent:WaitForChild("LiftSigns"))
	local rows={}
	for place,list in require(ctx.shared:WaitForChild("PicturePlaces")) do
		for _,site in list do
			if site.gate then continue end
			local draw=signs[site.id]
			local image=if draw then nil else texture(ids[site.id])
			if draw or image then
				table.insert(rows,{place=place,site=site,image=image,draw=draw})
			end
		end
	end
	if #rows==0 then return end
	local Reach=require(script.Parent:WaitForChild("ModelReach"))
	return setmetatable({ctx=ctx,rows=rows,reach=Reach.new(ctx.world)},Pictures)
end

local function mount(row,parent)
	local site=row.site
	local backing=Instance.new("Part")
	backing.Name=site.id
	backing.Anchored=true
	backing.CanCollide=false
	backing.CanTouch=false
	backing.CanQuery=false
	backing.CastShadow=false
	backing.Transparency=1
	backing.Size=Vector3.new(site.width,site.height,.01)
	backing.CFrame=CFrame.lookAt(site.at,site.at+site.face,site.top)*CFrame.new(0,0,.005)
	if row.draw then
		row.draw(backing)
	else
		local ink=Instance.new("Decal")
		ink.Face=Enum.NormalId.Front
		ink.Texture=row.image
		ink.Color3=site.tint
		ink.Transparency=site.transparency
		ink.Parent=backing
	end
	backing.Parent=parent
	return backing
end

local function remove(row)
	if row.part then row.part:Destroy() row.part=nil end
end

function Pictures:clear()
	for _,row in self.rows do remove(row) end
	self.eye=nil
end

function Pictures:step()
	local ctx=self.ctx
	if not ctx then return end
	local state,camera=ctx.state,workspace.CurrentCamera
	local climbing=ctx.climb and ctx.climb.on or ctx.climbLight and ctx.climbLight.on
	if climbing or not (camera and state and state.phase=="Active" and state.night and ctx.me) then
		if self.eye then self:clear() end
		return
	end
	if self.epoch~=state.epoch then
		self:clear()
		self.epoch=state.epoch
	end
	local eye=camera.CFrame.Position
	local rooms=state.night.rooms
	local inward=rooms and rooms.L09 and rooms.L09.inward
	if self.eye and (eye-self.eye).Magnitude<.75 and inward==self.inward then return end
	self.eye,self.inward=eye,inward
	local near=self.reach:at(eye)
	for _,row in self.rows do
		local when=row.site.when
		if near[row.place] and (not when or rooms and rooms[row.place] and rooms[row.place][when]) then
			if not row.part then row.part=mount(row,ctx.world) end
		else
			remove(row)
		end
	end
end

function Pictures:destroy()
	self:clear()
	self.ctx,self.reach=nil,nil
end

return Pictures
