-- Static, local surface detail. No per-frame work remains once the pairs
-- of images have been painted. The masonry stays plain where none may be made.
local Run=game:GetService("RunService")
local Canvases=require(script.Parent.Canvases)
Canvases.arrived()
local shared=game:GetService("ReplicatedStorage"):WaitForChild("Blackout",30)
local makes=shared and shared:FindFirstChild("Makes")
if not (if makes then require(makes).client(shared,120) else Run:IsStudio()) then return end
local world=workspace:WaitForChild("Blackout",30)
if not world or not world:GetAttribute("Detailed") then return end
local scenery=world:WaitForChild("Scenery",15)
local masks=scenery and scenery:WaitForChild("ThresholdWear",18)
if not masks then return end
if not Canvases.able() then masks:SetAttribute("Fallback",true) return end

local Ink=require(script.Parent.ThresholdInk)
local assets=game:GetService("AssetService")
local divisor=if game:GetService("UserInputService").TouchEnabled then 2 else 1
local images,decals={},{}
local running=true
local function release()
	running=false
	for _,d in decals do d:Destroy() end
	for _,image in images do Canvases.drop(image) end
	table.clear(images)
	table.clear(decals)
end
script.Destroying:Connect(release)
masks.Destroying:Connect(release)

local function content(bytes,size,share)
	local image=assert(Canvases.paint(bytes,size.X,size.Y,share),"No surface memory available")
	table.insert(images,image)
	return Content.fromObject(image)
end
local latest=0
local function pause()
	if os.clock()-latest>.001 then
		Run.Heartbeat:Wait()
		latest=os.clock()
	end
	assert(running,"Client ended")
end

local function finish()
	-- Wait for the geometry on a freshly replicated set. If a model has
	-- only partly loaded, leave the original concrete unmodified.
	local limit=os.clock()+5
	while #masks:GetChildren()~=(masks:GetAttribute("Placed") or -1) do
		assert(os.clock()<limit,"Incomplete surface group")
		Run.Heartbeat:Wait()
		assert(running,"Client ended")
	end
	local parts=masks:GetChildren()
	local began=os.clock()
	for _,name in {"Rake","Spall","Wick","Leach","Foot","Table","Chair"} do
		-- The three walls with a leak behind the lamp have new plaster over them.
		if name=="Leach" and Canvases.covered("L03") and Canvases.covered("L04") and Canvases.covered("L06") then continue end
		pause()
		local res=Ink.sizes[name]
		local size=Vector2.new(res[1]/divisor,res[2]/divisor)
		local pigment,rough=Ink.render(name,size.X,size.Y,pause)
		local master=assets:CreateDecalAsync({
			TextureContent=content(pigment,size),
			RoughnessMapContent=content(rough,size,Ink.coarse[name]),
		})
		if not running then master:Destroy() return end
		master.Name="ThresholdPrint"
		master.Face=Enum.NormalId.Back
		for _,p in parts do
			if p.Name~=name then continue end
			local print=master:Clone()
			table.insert(decals,print)
			print.Transparency=1-p:GetAttribute("Strength")
			print.Parent=p
		end
		master:Destroy()
	end
	masks:SetAttribute("Count",#decals)
	masks:SetAttribute("Maps",#images)
	masks:SetAttribute("Seconds",os.clock()-began)
end
local ok,reason=pcall(finish)
if not ok and running then
	release()
	masks:SetAttribute("Fallback",true)
	warn("[BLACKOUT] Threshold finish / "..tostring(reason))
end
