-- One immutable, in-memory copy of each original contact profile per
-- Studio server. No external IDs. Clients use these as render-only skins.
local run=game:GetService("RunService")
local shared=game:GetService("ReplicatedStorage"):WaitForChild("Blackout")
local Makes=shared:FindFirstChild("Makes")
Makes=Makes and require(Makes)
if not (if Makes then Makes.server(shared) else run:IsStudio()) then return end
local modules=game.StarterPlayer.StarterPlayerScripts:WaitForChild("Blackout")
local asset=game:GetService("AssetService")
local husk=require(modules:WaitForChild("HuskBody"))
local glove=require(modules:WaitForChild("GripShape"))
-- Only what is stored can be seen by anybody else.
local still=if Makes then Makes.still else function(assets,edit)
	local status,content=assets:CreateDataModelContentAsync(Content.fromObject(edit))
	return if status==Enum.CreateContentResult.Success then content else nil,tostring(status)
end
local start=os.clock()
-- What was saved with the place stays, and only what it has not got is made.
local shelf=shared:FindFirstChild("Profiles") or Instance.new("Folder")
shelf.Name="Profiles"
shelf.Parent=shared
local function prepare(key,kind,side)
	if shelf:FindFirstChild(key) then return end
	local mesh=assert(asset:CreateEditableMesh(),"Server mesh capacity")
	local ok,message=xpcall(function()
		local origin=glove.loft(mesh,side,kind)
		local content=assert(still(asset,mesh))
		local part=asset:CreateMeshPartAsync(content,{CollisionFidelity=Enum.CollisionFidelity.Box})
		part.Size=mesh:GetSize()
		part.CanCollide=false
		part.CanTouch=false
		part.CanQuery=false
		part.Anchored=true
		part.Name=key
		if origin then part:SetAttribute("Center",origin) end
		part:SetAttribute("Faces",#mesh:GetFaces())
		part.Parent=shelf
	end,debug.traceback)
	mesh:Destroy()
	if not ok then error(message) end
end
local gloved,reason=pcall(function()
	for _,job in {{"Sleeve","Sleeve",1},{"GripR","Grip",1},{"GripL","Grip",-1},{"ReachR","Reach",1},{"ReachL","Reach",-1},
		{"Upper","Upper",1},{"PinchR","Pinch",1},{"PointR","Point",1}} do
		prepare(table.unpack(job))
	end
end)
if not gloved then warn("[BLACKOUT] Profiles / "..tostring(reason)) end
-- The gloves are in view first. The creature is a hundred times their size,
-- so it is built a few milliseconds at a time and nothing waits for it.
task.spawn(function()
	local last=os.clock()
	local made,message=pcall(function()
		for _,name in husk.names do
			if shelf:FindFirstChild(name) then continue end
			husk.assemble(asset,name,function()
				if os.clock()-last>.005 then
					run.Heartbeat:Wait()
					last=os.clock()
				end
			end,still).Parent=shelf
		end
	end)
	husk.release()
	if not made then warn("[BLACKOUT] Husk / "..tostring(message)) end
	shelf:SetAttribute("Complete",gloved and made)
	shelf:SetAttribute("Duration",os.clock()-start)
end)

-- The same source pattern is fitted to the four animated crew on each device.
-- A missing render asset must leave normal characters and controls intact.
task.spawn(function()
	local made,message=pcall(function()
		local library=game:GetService("ServerStorage"):FindFirstChild("Sculta")
		if not library or not library:FindFirstChild("WorkHood") then return end
		local pattern=require(library.Preview)(library.WorkHood)
		for _,piece in pattern:GetChildren() do
			piece.Anchored=true
			piece.CanQuery=false
			piece.CanTouch=false
			piece.CanCollide=false
		end
		pattern.Name="WorkHood"
		pattern:SetAttribute("Count",#pattern:GetChildren())
		pattern.Parent=shelf
	end)
	if not made then warn("[BLACKOUT] Workwear / "..tostring(message)) end
end)

-- Dress this shift and subsequent replacements from a single server pattern.
local world=workspace:WaitForChild("Blackout")
if not world:GetAttribute("Detailed") then return end
local items=world:WaitForChild("Items")
local Shell=require(script.Parent.CaseShell)
local library=game.ServerStorage:FindFirstChild("Sculta")
if not library then return end
local patterns={}
local function install(model)
	if model.Parent~=items or not model:IsA("Model") then return end
	local pattern=patterns[model.Name]
	if pattern then Shell.install(model,pattern) end
end
local connection=items.ChildAdded:Connect(install)
script.Destroying:Connect(function() connection:Disconnect() end)
-- Belt pickup retires the physical item. A pair of inert display copies
-- retains the actual symbol, contact locations and finishes after pickup.
local function profile(id,pattern)
	local Cargo=require(script.Parent.CargoModels)
	local copy=Cargo.build(id,Cargo.catalog[id],CFrame.identity)
	assert(Shell.install(copy,pattern),"Invalid knife link")
	for _,p in copy:GetChildren() do
		p.Anchored=true
		for _,v in p:GetChildren() do
			if v:IsA("WeldConstraint") then v:Destroy() end
		end
	end
	copy:SetAttribute("Count",#copy:GetChildren())
	copy.Parent=shelf
end
for family,ids in {KnifeLink={"Triangle","Square"},TransitCase={"Case"},CourierCan={"Stripes","Dots","Bars"}} do
	local success,message=pcall(function()
		local source=library:FindFirstChild(family)
		if not source then return end
		local pattern=require(library.Preview)(source)
		assert(Shell.valid(pattern,family),"Missing panels")
		script.Destroying:Connect(function() pattern:Destroy() end)
		for _,id in ids do
			patterns[id]=pattern
			local item=items:FindFirstChild(id)
			if item then install(item) end
			if family=="KnifeLink" then profile(id,pattern) end
		end
	end)
	if not success then warn("[BLACKOUT] Native "..family.." / "..tostring(message)) end
end

-- The drawer stock and the practice sample live outside Items. Refit
-- existing copies once. CargoModels handles every later build off-tree.
local source=library:FindFirstChild("StoresTin")
if source then
	local success,message=pcall(function()
		local Cargo=require(script.Parent.CargoModels)
		local pattern=require(library.Preview)(source)
		if not Cargo.setTinPattern(pattern) then
			pattern:Destroy()
			error("Invalid stores tin panels")
		end
		script.Destroying:Connect(function()
			Cargo.setTinPattern(nil)
			pattern:Destroy()
		end)
		local function refit(model)
			if model and model:IsA("Model") then Cargo.refitTin(model) end
		end
		for _,item in items:GetChildren() do refit(item) end
		local cabinet=world.Scenery:FindFirstChild("DrawerMedical")
		local tray=cabinet and cabinet:FindFirstChild("Tray")
		refit(tray and tray:FindFirstChild("Sample"))
		refit(shared:FindFirstChild("PracticeTin"))
	end)
	if not success then warn("[BLACKOUT] Native StoresTin / "..tostring(message)) end
end
