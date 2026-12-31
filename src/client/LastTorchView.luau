local View={}
View.__index=View
local function prop(name,size)
	local p=Instance.new("Part")
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	p.Name,p.Size,p.Color=name,size,Color3.fromRGB(37,38,36)
	return p
end

function View.new(ctx)
	return setmetatable({ctx=ctx},View)
end

function View:cue(kind,pos)
	if kind~="BackLight" or not pos then return end
	if not self.door then
		self.door=prop("Door spill",Vector3.one)
		self.door.Transparency=1
		local light=Instance.new("PointLight")
		light.Color,light.Range,light.Brightness=Color3.fromRGB(243,190,123),14,.85
		light.Shadows,light.Parent=true,self.door
	end
	self.door.Position,self.door.Parent=pos,workspace
	self.untilAt=self.ctx.now()+6
end

function View:step()
	local c=self.ctx
	local night=c.state and c.state.night
	local set=night and night.lasttorch
	if self.door and (not night or night.act~=1 or c.now()>=self.untilAt) then self.door.Parent=nil end
	local wrist=set and set.wrist and c.torchWrist
	if not wrist then
		if self.case then self.case.Parent=nil end
		return
	end
	if not self.case then
		self.case=prop("Wrist torch",Vector3.new(.29,.29,.89))
		local light=Instance.new("SpotLight")
		light.Color,light.Range,light.Angle,light.Brightness=Color3.fromRGB(236,194,128),25,28,.75
		light.Shadows,light.Parent=true,self.case
	end
	local at=wrist.Position-Vector3.yAxis*.48
	self.case.CFrame=CFrame.lookAt(at,at+Vector3.new(.2,-1,.1))
	self.case.Parent=workspace
end

function View:destroy()
	if self.case then self.case:Destroy() end
	if self.door then self.door:Destroy() end
end
return View
