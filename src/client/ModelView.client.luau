-- Site modules are small and every client reads them. The packed vertex data
-- stays with the server (BlackoutModels), which sends what it makes of it.
local package=script.Parent
local shared=game:GetService("ReplicatedStorage"):WaitForChild("Blackout")
local world=workspace:WaitForChild("Blackout")
local Places=require(shared:WaitForChild("ModelPlaces"))
local Skins=require(package:WaitForChild("ModelSkins"))
local Surface=require(package:WaitForChild("ClimbSurface"))
local run=game:GetService("RunService")
-- Without it nothing that is sculpted would get a finish, all night long. It can come later than
-- the module above.
local Makes=shared:WaitForChild("Makes",30)
Makes=Makes and require(Makes)
local Reach=require(package:WaitForChild("ModelReach"))
local reach=Reach.new(world)
-- The fixtures the server has models for keep their plain parts until those have come. The
-- whole of the map has to be here first, to know what they look like.
local module=package:FindFirstChild("Standins")
local standins,over
if module and world:GetAttribute("Detailed") then
	task.spawn(function()
		if not game:IsLoaded() then game.Loaded:Wait() end
		if over then return end
		local fine,why=pcall(function()
			standins=require(module).new(world)
			standins:watch()
		end)
		if not fine then warn("[BLACKOUT] Standins / "..tostring(why)) end
	end)
end
local active={}
local order={}

local function start(id,place,index)
	local rows={}
	for i=1,require(index) do
		local chunk=require(package:WaitForChild(place.prefix.."Sites"..i))
		for _,row in chunk do table.insert(rows,row) end
	end
	local view=Skins.new(world,place,rows)
	local switch=shared:GetAttributeChangedSignal("Plain_"..id):Connect(function()
		if not Places.enabled(shared,id) then view:clear() end
	end)
	active[id]={view=view,switch=switch}
	table.insert(order,id)
end

for id,place in Places.lists do
	local index=package:FindFirstChild(place.prefix.."Sites")
	if index and id~="Lift" then
		local ok,err=pcall(start,id,place,index)
		if not ok then warn("[BLACKOUT] "..id.." sites / "..tostring(err)) end
	end
end
if not next(active) then return end

local camera,focus,cap,rejoin
local function canInstall(at,template,scale,id)
	return rejoin or Reach.swap(camera,at,template,scale,id)
end

-- A quick reversal should not rebuild the bay. Keep the prewarmed
-- return route for the first trip out of the car, including its turns.
local returnSet,returnTime=nil,0
local function draw(id,item,dt,wanted,kit,frame,closed)
	if not wanted[id] then
		if item.inUse and not item.view.retiring then
			item.view:park()
			item.away=0
		end
		item.inUse=false
		if item.away then
			item.away+=dt
			if item.away>=2 and not (returnSet and returnSet[id]) then
				item.away=nil
				item.view:retire()
			end
		end
		return
	end
	item.away=nil
	if not Places.enabled(shared,id) then
		if item.inUse then item.view:clear() end
		item.inUse=false
		return
	end
	item.inUse=true
	local _,library=Places.source(shared,id,false)
	-- Under the black of the ride nobody misses a frame, and the lift waits for the first three.
	if (library or kit) and (if Makes then Makes.client(shared,0) else run:IsStudio()) then Surface.begin(closed==true) end
	if closed then
		item.view:fill(library,kit)
	else
		item.view:step(dt,library,kit,canInstall,frame,focus,wanted[id]=="ahead",cap)
	end
end

local function stop(id,item)
	item.switch:Disconnect()
	item.view:destroy()
	active[id]=nil
end

local queue={}
local previousFrame
local function adopt()
	-- Reserve the rest of the two milliseconds for the last atomic swap.
	local frame=camera and camera.CFrame
	local warming=false
	for _,item in queue do
		if item.view.warming and item.view.priority and not item.view.retiring then
			warming=true
			break
		end
	end
	local allowance=if warming then .00155 elseif frame==previousFrame then .00065 else .00032
	previousFrame=frame
	local deadline=os.clock()+allowance
	local cleanup=deadline-allowance*(if warming then .9 else .6)
	-- A scheduling stall can spend the whole slice before a single swap.
	-- Share a floor across cold scans, bounded even during a large walk
	-- of the scenery hierarchy. Count attempted sites, including misses.
	local progress=if not warming then nil
		elseif rejoin then {rows=64,steps=2048} else {rows=6,steps=128}
	while true do
		local late=os.clock()>=deadline
		if late and (not progress or progress.rows<=0 or progress.steps<=0) then break end
		local first,leaving,best
		for _,item in queue do
			local rank=item.view.priority
			if late and (not item.view.warming or item.view.retiring) then continue end
			if item.view.retiring then
				leaving=leaving or item
			elseif rank then
				-- Let the first pass over an empty room beat routine
				-- rechecks. Hand, focused and deferred rows stay first.
				if warming and rank>=0 and not item.view.warming then rank+=24 end
				if not best or rank<best then first,best=item,rank end
			end
		end
		-- Releasing a withdrawn library shares the adoption budget.
		local stopAt=deadline
		if leaving and first and os.clock()<cleanup then
			first,stopAt=leaving,cleanup
		end
		first=first or leaving
		if not first then break end
		local view=first.view
		local ok,err=pcall(view.advance,view,stopAt,if view.warming and not view.retiring then progress else nil)
		if not ok then
			local id=first.view.place.id
			stop(id,first)
			warn("[BLACKOUT] "..id.." skins / "..tostring(err))
		end
	end
end

-- Somebody who comes into a night that is under way has the page in front of him, and behind it
-- the rooms around him are fitted. Title keeps it dark until that is done, or for as long as it
-- cares to wait: nothing more is on its way, and it has been like that for half a second.
local quiet=0
local function settled(ctx,wanted,kit,dt)
	local somewhere,idle=false,Skins.loading()==0
	for id,how in wanted do
		local item=active[id]
		if id=="Hand" or how=="ahead" or not item or not item.inUse then continue end
		somewhere=true
		local _,library=Places.source(shared,id,false)
		if (library or kit) and item.view.warming then idle=false end
	end
	quiet=if somewhere and idle then quiet+dt else 0
	ctx.fitted=quiet>=.5
end

-- Everything there is, before anybody walks up to it, from the title on. The first words of the
-- ride have the line to themselves (AudioLine), and a phone that is getting short of room stops
-- here and fetches the rest by the room, as it is wanted.
local ROOM=1000
local line=package:FindFirstChild("AudioLine")
local nextAhead,fetchedAll,figures=0,false,{}
local function ahead(ctx)
	if fetchedAll or not ctx or not ctx.me or os.clock()<nextAhead then return end
	nextAhead=os.clock()+.2
	if line and not require(line).free then return end
	if ctx.mode and ctx.mode()=="Touch" and game:GetService("Stats"):GetTotalMemoryUsageMb()>ROOM then return end
	-- Hands and sleeves, and whoever else is made on the server.
	local profiles=shared:FindFirstChild("Profiles")
	local new={}
	for _,part in if profiles then profiles:GetChildren() else {} do
		if not figures[part] then figures[part]=true table.insert(new,part) end
	end
	if new[1] then
		task.spawn(function() pcall(function() game:GetService("ContentProvider"):PreloadAsync(new) end) end)
	end
	local shelves,wanting={},not profiles or profiles:GetAttribute("Complete")==nil
	for _,id in Places.queue() do
		if not Places.enabled(shared,id) then continue end
		local _,shelf=Places.source(shared,id,false)
		if shelf then table.insert(shelves,shelf) else wanting=true end
	end
	fetchedAll=Skins.ahead(shelves) and not wanting
end

local wanted,elapsed={},1
local lastEye,black,deathAt,approaching
local lastCount,lastTriangles,lastImages
local lastRetained,lastRetainedTriangles
run:BindToRenderStep("BlackoutModelSkins",Enum.RenderPriority.Last.Value,function(dt)
	camera=workspace.CurrentCamera
	local frame=camera and camera.CFrame
	local ctx=Reach.context
	local me=ctx and ctx.me
	local part=ctx and ctx.focus and ctx.focus.part
	focus=if part and part.Parent then part else nil
	cap=focus and ctx.focus.cap
	if me and me.death and me.death.pose then deathAt=me.death.pose.Position end
	-- The opaque rejoin page covers the short title fade. Spend those
	-- frames fitting the rooms at this junction, leaving the rest of the map cold.
	local climbing=ctx and ctx.climb and ctx.climb.on
	local covered=ctx and ctx.modal=="Rejoin" and not climbing
	local reveal=rejoin and not covered and not climbing
	rejoin=covered
	local closed=ctx and ctx.veil and ctx.veil.alpha>=1 and not climbing and not covered
	if returnSet and not closed then
		returnTime-=dt
		if returnTime<=0 then returnSet=nil end
	end
	elapsed+=dt
	ahead(ctx)
	local update=elapsed>=.1 or closed~=black or reveal or covered
	if update then
		elapsed=0
		local eye=frame and frame.Position
		if covered and eye then
			wanted=reach:at(eye,true)
			lastEye=nil
		elseif closed then
			if not black then
				returnSet=reach:returning(deathAt)
				returnTime=16
			end
			wanted=returnSet
		elseif black or eye~=lastEye or approaching then
			wanted=if eye then reach:at(eye,true) else {}
			approaching=eye and not black and reach:approach(wanted,eye,lastEye)
			lastEye=eye
			if black then deathAt=nil end
		end
	end
	black=closed
	local _,kit=Places.source(shared,"Kit",false)
	if not Places.enabled(shared,"Kit") then kit=nil end
	-- A very early acknowledgement can interrupt the first pass.
	local finish=reveal and frame and reach:at(frame.Position)
	table.clear(queue)
	-- Live drivers and held objects must never wait behind scenery.
	for _,id in order do
		local item=active[id]
		if not item or not (item.inUse or wanted[id] or item.away or item.view.retiring) then continue end
		local catchUp=finish and finish[id] and item.view.warming
		local ok,err=pcall(draw,id,item,dt,wanted,kit,frame or CFrame.new(),closed or catchUp)
		if not ok then
			stop(id,item)
			warn("[BLACKOUT] "..id.." skins / "..tostring(err))
		elseif item.inUse or item.view.retiring then
			table.insert(queue,item)
		end
	end
	adopt()
	if covered then settled(ctx,wanted,kit,dt) else quiet=0 end
	if update then
		local pieces,triangles,retained,retainedTriangles=0,0,0,0
		for _,item in active do
			retained+=item.view.pieces
			retainedTriangles+=item.view.triangles
			if item.inUse then
				pieces+=item.view.pieces
				triangles+=item.view.triangles
			end
		end
		local images=Surface.imageMB()
		if pieces==lastCount and triangles==lastTriangles and images==lastImages
			and retained==lastRetained and retainedTriangles==lastRetainedTriangles then return end
		lastCount,lastTriangles,lastImages=pieces,triangles,images
		lastRetained,lastRetainedTriangles=retained,retainedTriangles
		script:SetAttribute("Pieces",pieces)
		script:SetAttribute("Triangles",triangles)
		script:SetAttribute("RetainedPieces",retained)
		script:SetAttribute("RetainedTriangles",retainedTriangles)
		script:SetAttribute("ImageMB",images)
		if run:IsStudio() then
			print("[BLACKOUT] in view",pieces,"pieces",triangles,"triangles",
				"retained",retained,"pieces",retainedTriangles,"triangles",images,"MB images")
		end
	end
end)
script.Destroying:Connect(function()
	run:UnbindFromRenderStep("BlackoutModelSkins")
	over=true
	if standins then standins:destroy() end
	for id,item in active do stop(id,item) end
end)
