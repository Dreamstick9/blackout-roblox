-- Once per server, before admitting crew. Read the exact tables used by play.
-- The Studio Survey still owns the full collision and sight sweeps.
local function need(ok,id)
	if not ok then error("Check "..id,0) end
	return ok
end

local function names(folder)
	local byName={}
	for _,obj in folder:GetChildren() do
		need(not byName[obj.Name],folder.Name.."."..obj.Name.." (duplicate)")
		byName[obj.Name]=obj
	end
	return byName
end

local function inside(part,room,reach)
	if not part or not room or not part:IsA("BasePart") then return false end
	local point=room.CFrame:PointToObjectSpace(part.CFrame.Position)
	-- The lab uses level room decks. Reject an interaction above reach
	-- even when its marker is technically inside the room volume.
	if reach and point.Y+room.Size.Y*.5>3+reach then return false end
	local v=point:Abs()-room.Size*.5
	return math.max(v.X,v.Y,v.Z)<.02
end

local function hasLamp(group,id)
	local function live(part)
		if not part or part:GetAttribute("Circuit")~=id then return false end
		local light=part:FindFirstChildWhichIsA("Light")
		return light and light:GetAttribute("Circuit")==id and (light:GetAttribute("Live") or 0)>0
	end
	if live(group:FindFirstChild("Works")) or live(group:FindFirstChild("WorkLight")) then return true end
	for _,part in group:GetChildren() do if live(part) then return true end end
	return false
end

local function routes(c,rooms)
	local nav=c.hunter.nav
	local start=need(nav.byId.L09,"Navigation.L09")
	local queue,seen={start},{[start]=true}
	-- Ignore every shutter. No legal switch setting may strand an operator.
	for _,node in queue do
		for _,nextNode in node.edges do
			if not seen[nextNode] and not nextNode.gate then
				seen[nextNode]=true
				table.insert(queue,nextNode)
			end
		end
	end
	for id in rooms do need(seen[nav.byId[id]],"White route to "..id) end
	local starts,escape=0,false
	for _,post in nav.posts do
		if post.start then
			need(seen[post] and rooms[post.room] and post.room~="L09","Navigation."..post.id)
			starts+=1
		end
		if post.retreat and rooms[post.room] and post.room~="L09" and seen[post] and not post.start then escape=true end
	end
	need(starts==1,"Navigation.Start")
	need(escape,"Navigation.Retreat")
	if c.rig then return end
	for _,route in {"91","12","23","36","67","74","48","85","59","52","56"} do
		local from,to="L0"..route:sub(1,1),"L0"..route:sub(2)
		local name=from.."_"..to
		local deck=need(c.world.Scenery:FindFirstChild(name),"Scenery."..name)
		local point=nav.byId[from.."to"..to]
		local i=1
		while point and point.shape do
			need(point.lane==name and not point.gate and point.knot==i,name.." knot "..i)
			local following
			for _,v in point.edges do
				if v.lane==name and v.knot==i+1 then following=v break end
			end
			need(following,name.." knot "..(i+1))
			-- One short support probe per segment. Bias to the middle
			-- of the rectangular deck, clear of either mitred joint.
			local shape=point.shape
			local axis=following.point-point.point
			local offset=(math.abs(shape.Y)-math.abs(shape.Z))*shape.X*.5
			local center=point.point+axis*.5+axis.Unit*offset
			local hit=workspace:Raycast(center,Vector3.new(0,-2,0),c.rays)
			need(hit and hit.Instance.Parent==deck and hit.Normal.Y>.9
				and math.abs(hit.Distance-1.6)<.12,name.." deck "..i)
			point,i=following,i+1
		end
		need(point and point.id==to.."to"..from and point.lane==name and not point.gate,name.." knot "..i)
	end
end

return function(c)
	local w=c.world
	local rooms,markers,spawns=c.rooms,names(w.Markers),names(w.Spawns)
	local function handle(id,kind,room,key,hold)
		local h=c.handles[id]
		need(h and h:GetAttribute("Kind")==kind and h:GetAttribute("Key")==key
			and h:GetAttribute("Room")==room and h:GetAttribute("Hold")==hold
			and (room=="" or inside(h,rooms[room],c.rules.Reach)),"Handles."..id)
		return h
	end
	need(c.grid.primary=="L09","Primary L09")
	local short={L01=true,L02=true,L09=true}
	local required=if c.rig then short else c.rules.Rooms
	for id in names(w.Rooms) do need(required[id],"Rooms."..id.." / Rig flag") end
	for id in required do
		local room=rooms[id]
		need(room and room:IsA("BasePart") and room:GetAttribute("Label")==c.rules.Rooms[id],"Rooms."..id)
		handle("Panel"..id,"Panel",id,id,0)
		local scene=w.Scenery:FindFirstChild(if c.rig then "Rig" else id)
		local group=scene and (scene:FindFirstChild("Interior") or scene)
		need(group and hasLamp(group,id),id.." mains light")
	end
	for _,id in {"Car","CarSill"} do need(inside(markers[id],rooms.L09),"Markers."..id) end
	for _,id in {"1","2","3","4","Entry"} do need(inside(spawns[id],markers.Car),"Spawns."..id) end
	need(spawns.Entry:IsA("SpawnLocation"),"Spawns.Entry")
	handle("Arm","Arm","L09",nil,0)
	handle("Rack","Work","L02",nil,6)
	local occupied={}
	local function load(id,home,dest,hold)
		local seat=if id=="Case" then "Shelf" else "Seat"..id
		need(inside(markers[id],rooms[home],c.rules.Reach),"Markers."..id)
		need(inside(markers[seat],rooms[dest],c.rules.Reach),"Markers."..seat)
		for _,mark in {markers[id],markers[seat]} do
			local center=mark.CFrame.Position
			for _,used in occupied do need((used-center).Magnitude>=.5,"Markers."..mark.Name.." (overlap)") end
			table.insert(occupied,center)
		end
		local grip=handle(seat,if id=="Case" then "Shelf" else "Socket",dest,id,hold)
		need((grip.CFrame.Position-markers[seat].CFrame.Position).Magnitude<c.rules.Reach,"Seat "..id)
		if id~="Triangle" then need(c.cargo.records[id],"Cargo."..id) end
	end
	for _,id in {"Stripes","Dots","Bars"} do load(id,"L01","L02",1) end
	if not c.rig then
		handle("Crank","Work","L03",nil,6)
		handle("Return","Work","L04",nil,.5)
		handle("Clutch","Work","L06",nil,.5)
		handle("Fan","Work","L06",nil,6)
		handle("DrawerFuse","Drawer","L01","Fuse",.45)
		load("Triangle","L01","L03",.6)
		load("Square","L06","L03",.6)
		load("Case","L08","L09",.6)
		need(markers.Triangle:GetAttribute("Drawer")=="DrawerFuse"
			and c.drawers.rows.DrawerFuse.key=="Triangle" and not c.cargo.records.Triangle,"DrawerFuse / Triangle")
	end
	local gates=if c.rig then {AlphaA="92",AlphaB="12"} else {
		AlphaA="15",AlphaB="29",BetaA="35",BetaB="64",GammaA="78",GammaB="72",DeltaA="13",DeltaB="89",
	}
	for id,ends in gates do
		local g=w.Gates:FindFirstChild(id)
		need(g and c.doors.index[id] and g:GetAttribute("From")=="L0"..ends:sub(1,1)
			and g:GetAttribute("To")=="L0"..ends:sub(2),"Gates."..id)
		for _,side in {"1","-1"} do handle("Pull"..id..side,"Lever","",id,.25) end
	end
	routes(c,required)
end
