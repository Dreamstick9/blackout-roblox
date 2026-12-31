-- Build immutable templates a few milliseconds at a time. A saved library
-- already occupies its destination. A published server builds them if it may (Makes).
local run=game:GetService("RunService")
local shared=game:GetService("ReplicatedStorage"):WaitForChild("Blackout")
local manifest=shared:FindFirstChild("ModelPlaces")
local places=manifest and require(manifest)
local Makes=shared:FindFirstChild("Makes")
Makes=Makes and require(Makes)
local studio=if Makes then Makes.server(shared) else run:IsStudio()
-- Even a partial library has had the packed data taken out.
if Makes and Makes.saved(shared) then return end
local wanted={}
if places then
	for _,id in places.queue(script:GetAttribute("FirstPlace"),script:GetAttribute("OnlyPlace")) do
		if places.enabled(shared,id) and places.source(shared,id,studio)=="Build" then
			table.insert(wanted,places.lists[id])
		end
	end
elseif studio and not shared:FindFirstChild("ClimbModels") then
	-- Standalone lift installations predate the place list.
	table.insert(wanted,{id="Lift",folder="ClimbModels",prefix="ClimbMesh"})
end
if #wanted==0 then return end
local modules=game.StarterPlayer.StarterPlayerScripts:WaitForChild("Blackout")
-- What they are made of is here with the server alone. An older place has it among the client's.
local packs=game:GetService("ServerStorage"):FindFirstChild("BlackoutModels") or modules
local assets=game:GetService("AssetService")
local Sculpt=require(packs:WaitForChild("ClimbSculpt"))
local Surface=require(modules:WaitForChild("ClimbSurface"))
local Skins=require(shared:WaitForChild("ClimbSkins"))
-- Seconds of a frame, while others are still being built and when it is on its own.
local SHARED,ALONE=.0015,.002
-- While they are still at the title and in the black of the first ride nobody sees a frame go
-- by, and the bay should be whole when it opens. On a slow machine a frame is long, and until the
-- bay is there it may have a third of one, however long they stood at the title. Not for ever.
local EARLY,RIDE,THIRD,MOST,LATEST=.005,42,.3,.018,120
-- A live server draws no picture that could stutter, and may be much slower than the machine this
-- was made on. It takes half of every frame until the bay is there, then a good part of one, and
-- less while the night itself needs all of it.
local live=Makes~=nil and not Makes.studio(shared)
local HALF,LIVE,TIGHT,LONG=.5,.007,.003,.019
local born=os.clock()
local urgentBay
local function slice(now,frame,alone)
	if urgentBay and now-born<LATEST then
		return if live then math.clamp(frame*HALF,LIVE,MOST) else math.clamp(frame*THIRD,EARLY,MOST)
	end
	if live then return if frame>LONG and now-born>=RIDE then TIGHT else LIVE end
	return if now-born<RIDE then EARLY elseif alone then ALONE else SHARED
end
-- Meshes that may be with the engine at the same time.
local crew={open=0,most=if live then 10 else 3,still=Makes and Makes.still}

local gone=false
script.Destroying:Connect(function() gone=true end)
-- Whether to stop. The store of a server can be full: what is looked at first has gone in first,
-- and the rest stays plain. So many failures in a row may only be a bad line: wait, a few
-- times, and then let it be.
local LOST,REST,HALTS=24,12,4
local lost,halts,told=0,0,false
local function spent(rest)
	if Makes and Makes.full then
		if not told then
			told=true
			warn("[BLACKOUT] No more room for models on this server / the rest stay plain")
		end
		return true
	end
	if lost<LOST then return false end
	if halts>=HALTS then return true end
	halts+=1
	local over=os.clock()+REST
	while os.clock()<over do rest() end
	lost=0
	return false
end
-- He and the gloves are made by MeshShelf. On a live server they and the bay come before the rest.
local settled=not live
local function settle(rest)
	settled=true
	local over=os.clock()+30
	while os.clock()<over do
		local profiles=shared:FindFirstChild("Profiles")
		if profiles and profiles:GetAttribute("Complete")~=nil then return end
		rest()
	end
end
local function dress(part)
	local plain=Surface.plain[part:GetAttribute("Surface")]
	if not plain then return end
	part.Material=plain[1]
	part.Transparency=plain[2] or 0
end
local function open(place)
	if place.id~="Lift" and not packs:FindFirstChild(place.prefix) then return end
	if places and places.source(shared,place.id,studio)~="Build" then return end
	local shelf=Instance.new("Folder")
	shelf.Name=place.folder
	shelf.Parent=shared
	return shelf
end
local world=places and workspace:FindFirstChild("Blackout")
local urgentLift
-- The bay is what they see first. It goes in as soon as everything it borrows from the kit is
-- there, and the rest of the kit, more than two hundred of them, after it.
local function borrowed(id)
	local need,count={},0
	local pages=modules:FindFirstChild("ModelMesh_"..id.."Sites")
	for i=1,if pages then require(pages) else 0 do
		local page=modules:FindFirstChild("ModelMesh_"..id.."Sites"..i)
		for _,row in if page then require(page) else {} do
			if row.library=="Kit" and not need[row.asset] then need[row.asset]=true count+=1 end
		end
	end
	return need,count
end
-- The kit in the order it is looked at: the bay, the passages one sees from there, the rest.
local function inOrder(list,need)
	local near={}
	local scenery=world and world:FindFirstChild("Scenery")
	for _,root in if scenery then scenery:GetChildren() else {} do
		if root:GetAttribute("From")=="L09" or root:GetAttribute("To")=="L09" then
			for asset in borrowed(root.Name) do near[asset]=true end
		end
	end
	local sorted={}
	for turn=1,3 do
		for _,row in list do
			if (if need[row.asset] then 1 elseif near[row.asset] then 2 else 3)==turn then table.insert(sorted,row) end
		end
	end
	return sorted
end
local function build(place,shelf)
	local lift=place.id=="Lift"
	local book=if lift then nil else {prefix=place.prefix}
	local list=Sculpt.index(book).assets
	local began,busy,made,failed=os.clock(),0,0,0
	local last=os.clock()
	local triangles,packed,raw=0,0,0
	local frame=0
	local need,left
	if place.id=="Kit" and urgentBay then
		need,left=borrowed("L09")
		list=inOrder(list,need)
	end
	local function rest()
		busy+=os.clock()-last
		frame=run.Heartbeat:Wait() or 0
		last=os.clock()
		if gone then error("Put away",0) end
	end
	local function pause()
		local now=os.clock()
		local profiles=shared:FindFirstChild("Profiles")
		local alone=profiles and profiles:GetAttribute("Complete")~=nil
		if now-last>=slice(now,frame,alone) then rest() end
	end
	-- Those that are with the engine, and those that are to be tried once more.
	local out,again=0,{}
	local function one(row,mirror,second)
		out+=1
		crew.wait=rest
		Sculpt.start(assets,row.asset,mirror,pause,dress,book,crew,function(model,why)
			out-=1
			if gone then
				if model then model:Destroy() end
			elseif model then
				lost=0
				model.Parent=shelf
				made+=1
				triangles+=row.triangles
				shelf:SetAttribute("Made",made)
			else
				lost+=1
				if live and not second and not Makes.full then
					table.insert(again,{row,mirror})
					return
				end
				-- One that will not go is one that stays plain.
				failed+=1
				if failed<=6 then warn("[BLACKOUT] "..place.id.." model "..row.asset.." / "..tostring(why)) end
			end
		end)
	end
	shelf:SetAttribute("Wanted",#list)
	for _,row in list do
		if left==0 and urgentBay then
			-- Still set while it is at it, so that it is given its third.
			busy+=os.clock()-last
			urgentBay()
			urgentBay=nil
			left=nil
			last=os.clock()
		end
		if not settled and not urgentBay then settle(rest) end
		if spent(rest) then break end
		-- A restored night may start far ahead of the normal build order.
		-- Preempt between templates. The bay is still what the doors open
		-- on, and is a quarter of the work.
		if urgentLift and not urgentBay and place.id~="L09" and world and (world:GetAttribute("ModelAct") or 0)>=4 then
			local promote=urgentLift
			urgentLift=nil
			busy+=os.clock()-last
			promote()
			last=os.clock()
		end
		packed+=row.packed
		raw+=row.bytes
		local twin=if lift then Skins.twinned(row.asset) else place.id=="Hand" and (row.asset:match("^Torch") or place.tools[row.asset])
		for _,mirror in if twin then {false,true} else {false} do
			one(row,mirror)
			if gone then return end
			pause()
		end
		if need and need[row.asset] then
			need[row.asset]=nil
			left-=1
		end
	end
	while out>0 do rest() end
	for _,job in again do
		if spent(rest) then failed+=1 continue end
		one(job[1],job[2],true)
	end
	while out>0 do rest() end
	if Makes and Makes.full then shelf:SetAttribute("Full",true) end
	shelf:SetAttribute("Busy",busy+os.clock()-last)
	shelf:SetAttribute("Duration",os.clock()-began)
	shelf:SetAttribute("Failed",failed)
	shelf:SetAttribute("Triangles",triangles)
	shelf:SetAttribute("PackedMB",packed/1e6)
	shelf:SetAttribute("DecodedMB",raw/1e6)
	shelf:SetAttribute("OpenMeshes",0)
	shelf:SetAttribute("Complete",true)
	if places then
		local memory=game:GetService("Stats"):GetTotalMemoryUsageMb()
		shelf:SetAttribute("ProcessMB",memory)
		print("[BLACKOUT]",place.id,made,"pieces",triangles,"triangles",os.clock()-began,
			"seconds",packed/1e6,"MB packed",raw/1e6,"MB decoded",memory,"MB process",failed,"plain")
	end
end
local first=open(wanted[1])
local function serve(place,shelf)
	if not shelf then return end
	local ok,err=pcall(build,place,shelf)
	if ok or gone then return end
	warn("[BLACKOUT] "..place.id.." shelf / "..tostring(err))
	-- Nobody is to wait for what is not coming.
	shelf:SetAttribute("Complete",true)
end

local function walkDistance(place)
	local root=world and world.Scenery:FindFirstChild(place.id)
	if not root then return math.huge end
	local nearest=math.huge
	for _,player in game:GetService("Players"):GetPlayers() do
		local body=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not body then continue end
		for _,part in root:GetChildren() do
			if part.Name=="Way" then nearest=math.min(nearest,(part.Position-body.Position).Magnitude) end
		end
	end
	return nearest
end

task.spawn(function()
	for _,place in wanted do
		if place.id=="Lift" and place~=wanted[1] then urgentLift=function() serve(place,open(place)) end end
	end
	for _,place in wanted do
		if place.id=="L09" and place~=wanted[1] and packs:FindFirstChild(place.prefix) then urgentBay=function() serve(place,open(place)) end end
	end
	for i,place in wanted do
		if gone then return end
		if place.id=="Lift" then
			urgentLift=nil
		elseif i>1 and place.kind=="Walk" and place.id~="L03_L06" then
			local nearest,distance=i,walkDistance(place)
			for j=i+1,#wanted do
				if wanted[j].kind~="Walk" then continue end
				local d=walkDistance(wanted[j])
				if d<distance then nearest,distance=j,d end
			end
			wanted[i],wanted[nearest]=wanted[nearest],wanted[i]
			place=wanted[i]
		end
		-- The bay is mostly there by now, and then open has nothing for it.
		serve(place,if i==1 then first else open(place))
		if place.id=="L09" then urgentBay=nil end
	end
end)
