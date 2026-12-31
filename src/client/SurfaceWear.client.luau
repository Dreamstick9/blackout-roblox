-- Small local PBR decals on authored patches. Keep the conventional materials
-- if the device cannot allocate images. No image is uploaded or sent to peers.
local Run=game:GetService("RunService")
local Canvases=require(script.Parent.Canvases)
-- Marks are put on what is here at that moment, and nobody comes back for the rest.
Canvases.arrived()
local shared=game:GetService("ReplicatedStorage"):WaitForChild("Blackout",30)
local makes=shared and shared:FindFirstChild("Makes")
if not (if makes then require(makes).client(shared,120) else Run:IsStudio()) then return end
local world=workspace:WaitForChild("Blackout")
if not world:GetAttribute("Detailed") then return end
local masks=world:WaitForChild("Scenery"):WaitForChild("Wear",18)
if not masks then return end
if not Canvases.able() then masks:SetAttribute("Fallback",true) return end
local Grain=require(script.Parent.SurfaceGrain)
local assets=game:GetService("AssetService")
local Input=game:GetService("UserInputService")
local size=if Input.TouchEnabled then 160 else 288
local images,decals,decks={},{},{}
local running=true
local function release()
	running=false
	for _,deck in decks do deck:destroy() end
	table.clear(decks)
	for _,decal in decals do decal:Destroy() end
	for _,image in images do Canvases.drop(image) end
	table.clear(images)
	table.clear(decals)
end
script.Destroying:Connect(release)
local function make(data,size,height,share)
	assert(running,"Client ended")
	local image=assert(Canvases.paint(data,size,height or size,share),"Surface memory budget")
	table.insert(images,image)
	return Content.fromObject(image)
end
local latest=0
local function pause()
	if os.clock()-latest>.0015 then Run.Heartbeat:Wait() latest=os.clock() end
	assert(running,"Client ended")
end
local function install(name)
	local resolution=if name=="Contact" then 64 else size
	local pigment,polish=Grain.render(name,resolution,pause)
	local model=assets:CreateDecalAsync({TextureContent=make(pigment,resolution),RoughnessMapContent=make(polish,resolution,nil,Grain.coarse[name])})
	if not running then model:Destroy() return end
	model.Name="WearPrint"
	model.Face=Enum.NormalId.Top
	for _,p in masks:GetChildren() do
		if p.Name~=name then continue end
		local d=model:Clone()
		d.Transparency=1-p:GetAttribute("Strength")
		d.Parent=p
		table.insert(decals,d)
	end
	model:Destroy()
end
local began=os.clock()
for _,name in {"Contact","Rubber","Damp","Scuff","Scale","Wipe"} do
	local ok,reason=pcall(install,name)
	if not ok then
		if running then warn("[BLACKOUT] Surface finish / "..tostring(reason)) end
		release()
		masks:SetAttribute("Fallback",true)
		return
	end
	if not running then return end
	masks:SetAttribute("Count",#decals)
end
masks:SetAttribute("Maps",#images)
masks:SetAttribute("Seconds",os.clock()-began)
task.spawn(function()
	local clear=require(script.Parent.Footings).install(world)
	if not clear then return end
	if not running then clear() return end
	script.Destroying:Connect(clear)
	require(script.Parent.Footprint)(world.Scenery)
end)

-- Allocate the small cabinet prints last. If they do not fit, preserve
-- all earlier floor maps and the original readable cabinet surfaces.
local priorMaps,priorDecals=#images,#decals
local function fronts()
	require(script.Parent.PanelWear)(world.Scenery,pause,function(targets,data,width,height)
		local model=assets:CreateDecalAsync({TextureContent=make(data,width,height)})
		if not running then model:Destroy() return end
		model.Name="PanelWear"
		model.Face=Enum.NormalId.Front
		for part,weight in targets do
			local d=model:Clone()
			d.Transparency=1-weight
			d.Parent=part
			table.insert(decals,d)
		end
		model:Destroy()
	end)
end
local ok,reason=pcall(fronts)
if running then
	if not ok then
		for i=#decals,priorDecals+1,-1 do table.remove(decals):Destroy() end
		for i=#images,priorMaps+1,-1 do Canvases.drop(table.remove(images)) end
		warn("[BLACKOUT] Panel finish / "..tostring(reason))
	end
	masks:SetAttribute("PanelMaps",#images-priorMaps)
	masks:SetAttribute("PanelPrints",#decals-priorDecals)
end

-- A low-memory client keeps every finished room and native slabs elsewhere. In the rebuilt
-- rooms a sculpted floor lies on every slab and all the way along every walk, and nobody would
-- see a square inch of these. They are the largest pictures of all of them.
if not running or not ok then return end
if Canvases.covered() then return end
local floor=require(script.Parent.FloorFinish)
local Deck=require(script.Parent.FloorDeck)
local initialMaps,started=#images,os.clock()
local function cover(id)
	local slab=world.Scenery:WaitForChild(id,8):WaitForChild("Slab",8)
	local width,depth,n=floor.bounds(id,slab.Size.X,slab.Size.Z,Input.TouchEnabled)
	local color,rough,normal=floor.render(id,n,pause)
	pause()
	local deck=Deck.new(slab)
	table.insert(decks,deck)
	deck:apply(assets,width,depth,{
		ColorMap=make(color,n), RoughnessMap=make(rough,n), NormalMap=make(normal,n),
	})
end
local function tryCover(fn,id,label)
	local mapsBefore,decksBefore=#images,#decks
	local ready,err=pcall(fn,id)
	if not running then return false end
	if not ready then
		if #decks>decksBefore then table.remove(decks):destroy() end
		for i=#images,mapsBefore+1,-1 do Canvases.drop(table.remove(images)) end
		warn("[BLACKOUT] Floor finish / "..label.." / "..tostring(err))
	end
	return ready
end
-- The ward keeps the native wet ceramic.
local rooms={"L02","L04"}
for _,id in rooms do
	if not tryCover(cover,id,id) then break end
end
if not running then return end
masks:SetAttribute("FloorMaps",#images-initialMaps)
masks:SetAttribute("FloorRuns",#decks)
masks:SetAttribute("FloorSeconds",os.clock()-started)

-- Install the return and the dry circuit after the rooms. Both use the
-- actual grade and bisector data already present at the walking posts.
if #decks~=#rooms then return end
local walk=require(script.Parent.WalkFinish)
local WalkDeck=require(script.Parent.WalkDeck)
local prior,roomCount,begin=#images,#decks,os.clock()
local function lane(wet)
	local n=if Input.TouchEnabled then 192 else 384
	local color,rough,normal=walk.render(wet,n,pause)
	pause()
	local deck=WalkDeck.new(world)
	table.insert(decks,deck)
	deck:apply(assets,wet,{
		ColorMap=make(color,n),RoughnessMap=make(rough,n),NormalMap=make(normal,n),
	})
end
if tryCover(lane,true,"Wet return") then tryCover(lane,false,"Dry walk") end
if not running then return end
masks:SetAttribute("WalkMaps",#images-prior)
masks:SetAttribute("WalkRuns",#decks-roomCount)
masks:SetAttribute("WalkSeconds",os.clock()-begin)
