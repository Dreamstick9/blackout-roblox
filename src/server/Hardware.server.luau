-- Materialize each original local GLB once. Collision, guidance and objectives
-- stay playable on native supports even before these Studio details arrive.
local Run=game:GetService("RunService")
local world=workspace:WaitForChild("Blackout")
if not world:GetAttribute("Detailed") then return end
local common=game:GetService("ReplicatedStorage"):FindFirstChild("Blackout")
local makes=common and common:FindFirstChild("Makes")
if not (if makes then require(makes).server(common) else Run:IsStudio()) then return end
local library=game:GetService("ServerStorage"):FindFirstChild("Sculta")
if not library or not library:FindFirstChild("Preview") then return end
local make=require(library.Preview)
-- A partial site book can still need other hardware under the same root.
-- Leave native proxies up for the client while it is loading or set to plain.
local scripts=game.StarterPlayer and game.StarterPlayer.StarterPlayerScripts:FindFirstChild("Blackout")
local fitted={}
local assemblies={
	PowerBoard="Switchboard", WheelStand="CapstanBase", WheelRim="Handwheel", FanRim="Handwheel",
	DrawerFuse="CabinetKit", ToolCase="CabinetKit", DrawerCanteen="CabinetKit", DrawerMedical="CabinetKit",
	Tanks="ReceiverKit", VaneStand="Selector", MessUpright="MessChair", RadiatorSlim="Radiator",
	FanHousing="Exhaust", BenchVice="BenchVise", WreckedBed="Cot", WardLamp="ExamLamp",
	WardFilm="FilmReader", BayCarSill="Sill", BayLeverBox="Dispatch",
}
if scripts then
	for _,index in scripts:GetChildren() do
		if not index:IsA("ModuleScript") or not index.Name:match("^ModelMesh_.+Sites$") then continue end
		for i=1,require(index) do
			for _,row in require(scripts:WaitForChild(index.Name..i)) do
				local root=row.path:match("^Scenery/([^/]+)")
				local source=row.hardware or assemblies[row.source]
				if root and source then
					fitted[root]=fitted[root] or {}
					fitted[root][source]=true
				end
			end
		end
	end
end
local function replaced(part)
	local root=part
	while root.Parent and root.Parent~=world.Scenery do root=root.Parent end
	local sources=fitted[root.Name]
	return sources and sources[part:GetAttribute("Hardware")]
end
local targets={}
local assembly=Instance.new("Model")
assembly.Name="Hardware"
assembly.Parent=world.Scenery
local started=os.clock()
local made,bad,drawn,triangles=0,0,0,0
for _,part in world.Scenery:GetDescendants() do
	local source=part:GetAttribute("Hardware")
	if source and not replaced(part) then
		targets[source]=targets[source] or {}
		table.insert(targets[source],part)
	end
end
local drives={Turbine="Flywheel",Exhaust="Rotor"}
local function stage(name,list)
	local prefab=make(assert(library:FindFirstChild(name),"No local "..name))
	local total=0
	for _,p in prefab:GetChildren() do
		p.CanQuery=false
		total+=p:GetAttribute("Triangles") or 0
		if name=="Handwheel" then p:SetAttribute("WheelOffset",prefab:GetPivot():ToObjectSpace(p.CFrame)) end
		if name=="Dispatch" and (p.Name=="Grip" or p.Name=="Sleeve" or p.Name=="Yoke") then
			p:SetAttribute("Carriage",true)
		end
		if p.Name==drives[name] then p:SetAttribute("Drive",name) end
		if name=="Rotavap" and (p.Name=="GlassFlasks" or p.Name=="GlassJacket") then
			p.Material=Enum.Material.SmoothPlastic
			p.Transparency=if p.Name=="GlassFlasks" then .64 else .69
			p.CastShadow=false
			p.Reflectance=.116
		end
	end
	for i,anchor in list do
		if not anchor:IsDescendantOf(world.Scenery) then continue end
		local model=prefab:Clone()
		local s=anchor:GetAttribute("SizeFactor")
		if s and s~=1 then model:ScaleTo(s) end
		model:PivotTo(anchor.CFrame)
		model.Name=name.."_"..i
		local lens=model:FindFirstChild("Lens")
		if lens and name=="Bulkhead" then
			lens.Material=Enum.Material.Neon
			lens.Color=anchor:GetAttribute("Tint") or Color3.fromRGB(247,185,119)
		end
		local fallback=anchor:FindFirstChild("Proxy")
		-- Preserve the original Grip locator and its dial pivot. Both versions
		-- follow the same clock even when a wheel arrives while already turning.
		local dial=if name=="Handwheel" then assert(fallback and fallback.Value) else nil
		if fallback and fallback.Value then
			local proxy=fallback.Value
			if proxy:IsA("BasePart") then proxy.Transparency=1 proxy.CastShadow=false end
			for _,p in proxy:GetDescendants() do
				if p:IsA("BasePart") then p.Transparency=1 p.CastShadow=false end
			end
		end
		model.Parent=dial or assembly
		if fallback and fallback.Value and (fallback.Value:GetAttribute("LoosePiece") or name=="ColdRotor") then
			local render=Instance.new("ObjectValue")
			render.Name="Render"
			render.Value=model
			render.Parent=fallback.Value
		end
		drawn+=1
		triangles+=total
		if i%8==0 then task.wait() end
	end
	prefab:Destroy()
	made+=1
end
-- Prioritize everything in the first sightline. Mesh derivation and part
-- creation both yield. Two outstanding designs can overlap that wait
-- while limiting the active EditableMeshes and temporary memory.
local queue,where={},{}
local function add(name)
	if targets[name] and not where[name] then
		table.insert(queue,name)
		where[name]=#queue
	end
end
add("Sill")
add("Dispatch")
local first=#queue
for _,id in {"Bulkhead","Switchboard","HoistBlock","PalletJack","Terminal","BrassVent"} do add(id) end
local dock=#queue
for _,id in {"Handwheel","CapstanBase","FieldMeter","FluxCoil","YokeShoe","Turbine","Exhaust","Microscope","Cot","Rotavap"} do
	add(id)
end
local extra={}
for name in targets do if not where[name] then table.insert(extra,name) end end
table.sort(extra)
for _,id in extra do add(id) end

local workers=if script:GetAttribute("SerialBench") then 1 else 2
local carEnd,dockEnd=first,dock
local head,pending=1,workers
assembly:SetAttribute("Workers",workers)
local function worker()
	while head<=#queue do
		local i=head
		head+=1
		local name=queue[i]
		local ok,msg=pcall(stage,name,targets[name])
		if not ok then bad+=1 warn("[BLACKOUT] Hardware "..name.." / "..tostring(msg)) end
		if i<=carEnd then
			first-=1
			if first==0 then assembly:SetAttribute("CarSeconds",os.clock()-started) end
		end
		if i<=dockEnd then
			dock-=1
			if dock==0 then assembly:SetAttribute("DockSeconds",os.clock()-started) end
		end
		task.wait()
	end
	pending-=1
	if pending~=0 then return end
	assembly:SetAttribute("Missing",bad)
	assembly:SetAttribute("Count",drawn)
	assembly:SetAttribute("TriCount",triangles)
	assembly:SetAttribute("Time",os.clock()-started)
	assembly:SetAttribute("Ready",made)
end
for _=1,workers do task.spawn(worker) end
