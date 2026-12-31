-- Both exterior windows use one pool. They are farther apart than the
-- combined exposure distances, so only one can need the streaks at a time.
local Run=game:GetService("RunService")
local Canvases=require(script.Parent.Canvases)
Canvases.arrived()
local world=workspace:WaitForChild("Blackout",30)
if not world or not world:GetAttribute("Detailed") then return end
local scenery=world:WaitForChild("Scenery",15)
if not scenery then return end
local Flow=require(script.Parent.LightwellFlow)
local Glass=require(script.Parent.LightwellGlass)
local touch=game:GetService("UserInputService").TouchEnabled
local stopped=false
local group=Instance.new("Folder")
group.Name="LightwellRain"
local images,prints,connections={},{},{}
local function clearFilm()
	for _,decal in prints do decal:Destroy() end
	for _,image in images do Canvases.drop(image) end
	table.clear(prints)
	table.clear(images)
end
local function stop()
	if stopped then return end
	stopped=true
	for _,connection in connections do connection:Disconnect() end
	table.clear(connections)
	group:Destroy()
	clearFilm()
end
table.insert(connections,script.Destroying:Connect(stop))
table.insert(connections,world.Destroying:Connect(stop))

local function find(id,mode)
	local room=scenery:WaitForChild(id,12)
	local wall=room and room:WaitForChild("Interior",6)
	local pane=wall and wall:WaitForChild("Glazing",6)
	if pane and pane:GetAttribute("Runoff")==mode then return pane end
	return nil
end
local pane=find("L09","Rain")
if stopped or not pane then stop() return end
local lane=scenery:FindFirstChild("DeltaA")
local court=lane and lane:FindFirstChild("Transformer court")
local window=court and court:FindFirstChild("Glazing")

local drops=Flow.sequence(if touch then 17 else 36)
local parts,frames={},{}
for i,drop in drops do
	local p=Instance.new("Part")
	p.Name="Rain"
	p.Size=Vector3.new(drop.thickness,drop.length,drop.thickness)
	p.Material=Enum.Material.SmoothPlastic
	p.Color=Color3.fromRGB(126+i%4*13,148+i%4*12,160+i%4*12)
	p.Anchored,p.CastShadow,p.CanCollide,p.CanTouch,p.CanQuery=true,false,false,false,false
	p.Parent=group
	parts[i]=p
end
local glass=pane.CFrame
local place=Flow.sampler(glass,pane.Size,drops)
local outside=window and Flow.sampler(window.CFrame,window.Size,drops)
local elapsed,nextAt=0,0
local step=if touch then 1/25 else 1/40
local function move(dt)
	elapsed+=dt
	if elapsed<nextAt then return end
	local camera=workspace.CurrentCamera
	local sample
	if camera then
		if Flow.exposed(glass,camera.CFrame) then sample=place
		elseif outside and Flow.exposed(window.CFrame,camera.CFrame) then sample=outside end
	end
	if not sample then
		if group.Parent then group.Parent=nil end
		nextAt=elapsed+.105
		return
	end
	nextAt=elapsed+step
	sample(frames,elapsed)
	if not group.Parent then
		-- Fit all streaks before revealing the group, including after culling.
		for i,p in parts do p.CFrame=frames[i] end
		group.Parent=workspace
	else
		workspace:BulkMoveTo(parts,frames,Enum.BulkMoveMode.FireCFrameChanged)
	end
end
table.insert(connections,Run.Heartbeat:Connect(move))

-- Nobody else gets these pictures. Without them, because this game may make none or there is
-- no room left, let the original material and the physical rain keep working.
local shared=game:GetService("ReplicatedStorage"):FindFirstChild("Blackout")
local makes=shared and shared:FindFirstChild("Makes")
if not (if makes then require(makes).client(shared,120) else Run:IsStudio()) or stopped or not Canvases.able() then return end
local assets=game:GetService("AssetService")
local slice=os.clock()
local function yieldFilm()
	if os.clock()-slice>.00004 then Run.Heartbeat:Wait() slice=os.clock() end
	assert(not stopped,"Lightwell removed")
end
local function map(size,data)
	local image=assert(Canvases.paint(data,size.X,size.Y),"No editable image budget")
	table.insert(images,image)
	return Content.fromObject(image)
end
local function paint(target,exposed)
	local size=Vector2.new(384,if exposed then 128 else 96)*(if touch then .5 else 1)
	local a,b=Glass.draw(size.X,size.Y,exposed,yieldFilm)
	local decal=assets:CreateDecalAsync({TextureContent=map(size,a),RoughnessMapContent=map(size,b)})
	if stopped then decal:Destroy() return end
	table.insert(prints,decal)
	decal.Name="Moisture"
	decal.Face=Enum.NormalId.Back
	decal.Parent=target
	return decal
end
local ok,reason=pcall(function()
	local rain=paint(pane,true)
	if stopped then return end
	if window and rain then
		local copy=rain:Clone()
		copy.Transparency=.61
		table.insert(prints,copy)
		copy.Parent=window
	end
	local lab=find("L02","Condensation")
	local med=find("L07","Condensation")
	if stopped or not (lab or med) then return end
	local dew=paint(lab or med,false)
	if lab and med and dew then
		local copy=dew:Clone()
		table.insert(prints,copy)
		copy.Parent=med
	end
end)
if not ok then
	clearFilm()
	if not stopped then warn("[BLACKOUT] Glass / "..tostring(reason)) end
end
