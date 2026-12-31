-- Local material library. Reuse a few immutable surface families across
-- mesh instances. A failed allocation rolls back to the native part finishes.
local run=game:GetService("RunService")
local Canvases=require(script.Parent.Canvases)
Canvases.arrived()
local shared=game:GetService("ReplicatedStorage"):WaitForChild("Blackout",30)
local makes=shared and shared:FindFirstChild("Makes")
if not (if makes then require(makes).client(shared,120) else run:IsStudio()) then return end
local scene=workspace:WaitForChild("Blackout")
if not scene:GetAttribute("Detailed") then return end
local fixtures=scene:WaitForChild("Scenery"):WaitForChild("Hardware",28)
if not fixtures then return end

local assets=game:GetService("AssetService")
local input=game:GetService("UserInputService")
local recipe=require(script.Parent.FinishMap)
local alive=true
local side=if input.TouchEnabled then 96 else 192
local time=os.clock()
local created,templates,applied={},{},{}
local installed=0
local listeners={}
local function release()
	alive=false
	for _,link in listeners do link:Disconnect() end
	table.clear(listeners)
	for _,instance in applied do instance:Destroy() end
	for _,instance in templates do instance:Destroy() end
	for _,image in created do Canvases.drop(image) end
	table.clear(applied)
	table.clear(templates)
	table.clear(created)
end
script.Destroying:Connect(release)
local checkpoint=0
local function budget()
	if os.clock()-checkpoint>.0012 then
		run.Heartbeat:Wait()
		checkpoint=os.clock()
	end
	assert(alive,"Client ended")
end

local function make(name)
	-- Saved with the place, out of uploaded pictures. Then there is nothing to paint.
	local ours=Canvases.kept("Finish_"..name)
	assert(alive,"Client ended")
	if ours then templates[name]=ours:Clone() return end
	if not Canvases.able() and shared:GetAttribute("Library") then return end
	local channels=recipe.render(name,side,budget)
	local content={}
	local before=#created
	local coarse=recipe.coarse[name] or {}
	for key,rgba in channels do
		budget()
		local image=Canvases.paint(rgba,side,side,coarse[key],budget)
		-- The other finishes may be saved even when this one is not.
		if not image and shared:GetAttribute("Library") then
			for i=#created,before+1,-1 do Canvases.drop(table.remove(created)) end
			return
		end
		assert(image,"No image capacity")
		table.insert(created,image)
		content[key]=Content.fromObject(image)
	end
	local source=assets:CreateSurfaceAppearanceAsync(content)
	if not alive then source:Destroy() return end
	source.Name="Finish_"..name
	templates[name]=source
end

local function apply(part)
	if not alive or not part:IsA("MeshPart") or applied[part] or not part.Parent then return end
	local material=part:GetAttribute("SourceMaterial")
	if not material or part.Transparency>.05 or part.Material==Enum.Material.Neon then return end
	if part:FindFirstChildOfClass("SurfaceAppearance") then return end
	local portable=part:GetAttribute("TransitPanel")
	local prop=portable or part.Parent.Name:match("^([%a%d]+)_")
	-- Bench-scale details benefit the most. Keep distant repeating luminaires
	-- and tiny parts on their simpler native materials.
	if not prop or prop=="Bulkhead" or prop=="FluxCoil" or prop=="BrassVent" or part.Size.Magnitude<.42 then return end
	local kind=recipe.kind(prop,part.Name,material,part:GetAttribute("Metalness"),part:GetAttribute("Roughness"))
	if not kind or not templates[kind] then return end
	local finish=templates[kind]:Clone()
	finish.Color=part.Color
	applied[part]=finish
	finish.Parent=part
	if not portable then installed+=1 end
end

local function install()
	-- Cast iron and cloth are only on the old machines. Where the rooms are rebuilt there is
	-- none of those left, and these are for what is picked up and carried.
	local wanted={"Enamel","Brush","Rubber","Brass"}
	if not Canvases.covered() then table.insert(wanted,"Cast") table.insert(wanted,"Linen") end
	for _,name in wanted do make(name) end
	budget()
	-- Replication can deliver the model before its pieces. Install once on
	-- every existing piece, catching subsequent arrivals on the same path.
	local function watch(root)
		table.insert(listeners,root.DescendantAdded:Connect(apply))
		table.insert(listeners,root.DescendantRemoving:Connect(function(item)
			if applied[item] then applied[item]:Destroy() applied[item]=nil end
		end))
		for _,panel in root:GetDescendants() do
			apply(panel)
			budget()
		end
	end
	watch(scene.Items)
	-- Profiles and PracticeTin can arrive independently. The practice and
	-- in-hand copies carry these finishes when they clone their source.
	watch(game.ReplicatedStorage.Blackout)
	local medical=scene.Scenery:FindFirstChild("DrawerMedical")
	local tray=medical and medical:FindFirstChild("Tray")
	if tray then watch(tray) end
	for _,g in scene.Scenery:GetChildren() do
		if g.Name:sub(1,5)=="Motor" then watch(g.Dial) end
	end
	watch(fixtures)
	fixtures:SetAttribute("FinishImages",#created)
	fixtures:SetAttribute("FinishSide",side)
	local deadline=os.clock()+30
	while alive and not fixtures:GetAttribute("Ready") and os.clock()<deadline do task.wait(.22) end
	if not alive then return end
	fixtures:SetAttribute("FinishSeconds",os.clock()-time)
	fixtures:SetAttribute("Finished",installed)
end
local ok,message=pcall(install)
if not ok and alive then
	warn("[BLACKOUT] Using native finishes / "..tostring(message))
	release()
	fixtures:SetAttribute("FinishFallback",true)
end
