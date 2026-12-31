-- Client-only part groups. Build once, batch changed poses and
-- detach invisible groups from the world completely.
local Parts={}
Parts.__index=Parts

function Parts.new(name:string)
	local model=Instance.new("Model")
	model.Name=name
	return setmetatable({model=model,parts={},offsets={},sizes={},scale=1},Parts)
end

function Parts:add(part:BasePart,name:string,at:CFrame,color:Color3,material:Enum.Material?)
	part.Name=name
	part.Anchored=true
	part.CanCollide=false
	part.CanQuery=false
	part.CanTouch=false
	part.CastShadow=false
	part.Massless=true
	part.Material=material or Enum.Material.Metal
	part.Color=color
	part.CFrame=at
	part.Parent=self.model
	table.insert(self.parts,part)
	table.insert(self.sizes,part.Size)
	table.insert(self.offsets,at)
	return part
end

function Parts:make(name:string,at:CFrame,size:Vector3,color:Color3,material:Enum.Material?,shape:Enum.PartType?)
	local p=Instance.new("Part")
	if shape then p.Shape=shape end
	p.Size=size
	return self:add(p,name,at,color,material)
end

-- Copy primitive shapes and the fitted shell panels from the cargo catalog.
-- No source grip, attributes, constraints, tags, scripts or gameplay identity.
function Parts.cargo(source:Model)
	local visual=Parts.new("In hand")
	local origin=assert(source.PrimaryPart).CFrame
	for _,p in source:GetChildren() do
		if p:IsA("MeshPart") and p:GetAttribute("TransitPanel") then
			local shell=p:Clone()
			for _,v in shell:GetChildren() do
				if not v:IsA("SurfaceAppearance") then v:Destroy() end
			end
			shell.LocalTransparencyModifier=0
			visual:add(shell,p.Name,origin:ToObjectSpace(p.CFrame),p.Color,p.Material)
		elseif p:IsA("Part") and p.Transparency<1 then
			local copy=visual:make(p.Name,origin:ToObjectSpace(p.CFrame),p.Size,p.Color,p.Material,p.Shape)
			copy.Transparency=p.Transparency
			local tag=p:FindFirstChild("Stamp")
			if tag and tag:IsA("SurfaceGui") then
				local text=tag:FindFirstChildOfClass("TextLabel")
				if text then
					local print=Instance.new("SurfaceGui")
					print.Name="Stamp"
					print.Face=tag.Face
					print.SizingMode=tag.SizingMode
					print.CanvasSize=tag.CanvasSize
					print.LightInfluence=tag.LightInfluence
					local label=Instance.new("TextLabel")
					label.Text=text.Text
					label.BackgroundTransparency=1
					label.Font=text.Font
					label.Size=text.Size
					label.TextColor3=text.TextColor3
					label.TextSize=text.TextSize
					label.Parent=print
					print.Parent=copy
				end
			end
		end
	end
	return visual
end

-- One size in every direction. Nothing in a hand, and no part of an arm, is ever
-- pulled longer than it was made.
function Parts:draw(batch,cf:CFrame,scale:number)
	local count=#batch.parts
	-- Mirror and meter deflection can both change a local offset without
	-- moving the camera. Force the first submit after a detach, too.
	if self.model.Parent~=batch.model then
		self.model.Parent=batch.model
	elseif self.last==cf and self.scale==scale and self.lastSide==self.side and self.lastStep==self.step then
		return
	end
	self.last,self.lastSide,self.lastStep=cf,self.side,self.step
	local resize=self.scale~=scale
	self.scale=scale
	for i,p in self.parts do
		if resize then p.Size=self.sizes[i]*scale end
		local off=self.offsets[i]
		if scale~=1 then off+=off.Position*(scale-1) end
		batch.parts[count+i]=p
		batch.frames[count+i]=cf*off
	end
end

function Parts:hide()
	if self.model.Parent then self.model.Parent=nil end
end

function Parts:destroy()
	self.model:Destroy()
	table.clear(self.parts)
	table.clear(self.sizes)
	table.clear(self.offsets)
end
return Parts
