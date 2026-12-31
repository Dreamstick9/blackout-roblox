-- One independent set of local overlays. Originals keep all of their gameplay
-- properties. Remember exactly what to restore when a template or driver goes.
local Trim=require(script.Parent.ModelTrim)
local Surface=require(script.Parent.ClimbSurface)
local Skins={}
Skins.__index=Skins
local V,C=Vector3.new,CFrame.new
local unit=V(1,1,1)

-- Only yield in preparation, never between revealing a clone and masking
-- its backing. The render controller supplies a fresh deadline on resume.
local function pause(self)
	if self and self.progress then
		self.progress.steps-=1
		if self.progress.steps>0 and self.progress.rows>0 then return end
	end
	if self and self.deadline and os.clock()>=self.deadline then
		coroutine.yield()
	end
end

local function find(root,path)
	for name in string.gmatch(path,"[^/]+") do
		root=root:FindFirstChild(name)
		if not root then return nil end
	end
	return root
end

-- Repeated groups (such as the Formica tables) can share every path
-- segment, so the final part is resolved by centre across all matching
-- parents. Many cuts share a parent and even a name: siblings are listed
-- once per cover pass, in order. The next pass must see replacements and
-- newly streamed parts, so an index is never kept.
local function siblings(world,prefix,index)
	local groups=index[prefix]
	if groups then return groups end
	groups={}
	index[prefix]=groups
	local parents={world}
	if prefix~="" then
		local over,name=prefix:match("^(.*)/([^/]+)$")
		parents=siblings(world,over or "",index)[name or prefix] or {}
	end
	for _,parent in parents do
		if parent~=world and not parent.Parent then continue end
		for i,part in parent:GetChildren() do
			if i%24==0 then pause(index.owner) end
			-- A turn can remove a neighbouring overlay during this yield.
			if not part.Parent then continue end
			local id=part.Name
			if not groups[id] then groups[id]={} end
			table.insert(groups[id],part)
		end
	end
	return groups
end
local function measured(world,spec,index,taken)
	local prefix,name=spec.path:match("^(.*)/([^/]+)$")
	local center=V(table.unpack(spec.at))
	for i,part in siblings(world,prefix or "",index or {})[name or spec.path] or {} do
		if i%24==0 and index then pause(index.owner) end
		-- The four radial fan stays share a name and centre. Each mask of a
		-- row takes a different sibling, even when only some have streamed.
		if taken and taken[part] then continue end
		if part.Parent and part:IsA("BasePart") and (part.CFrame.Position-center).Magnitude<.006 then
			if taken then taken[part]=true end
			return part
		end
	end
	return nil
end

-- Fixed mounts can share every segment of their path. Resolve the
-- hardware identifier and rest position before hiding any linked proxy.
local function anchor(self,row)
	local at=V(row.frame[1],row.frame[2],row.frame[3])
	local prefix,name=row.path:match("^(.*)/([^/]+)$")
	local candidates=siblings(self.world,prefix or "",self.index)
	for _,part in candidates[name or row.path] or {} do
		if part.Parent and part:GetAttribute("Hardware")==row.hardware and (part.CFrame.Position-at).Magnitude<.006 then
			return part
		end
	end
end

local function clock(world)
	local items=world:FindFirstChild("Items")
	if not items then return end
	for _,model in items:GetChildren() do
		if model.Name:match("^Clock%d*$") and model:FindFirstChild("Hammer") and model:FindFirstChild("Origin") then
			return model
		end
	end
end

-- Search and Nest both seed multiple identically named pieces.
local function shards(world,path)
	local folder=find(world,path)
	local parts={}
	if folder then
		for _,part in folder:GetChildren() do
			if part.Name=="Shard" and part:IsA("BasePart") then table.insert(parts,part) end
		end
	end
	return parts
end

-- Dress has taken this plain part away, or painted it, for the night.
local function gone(part) return part:GetAttribute("Dressed")=="hide" end

-- Which skins throw a shadow is a list of the room, ModelPlaces casts.
local function casting(self,row)
	return self.place.casts~=nil and table.find(self.place.casts,row.source or row.asset)~=nil
end
local function throws(self,row,part)
	if not self.place.casts then return false end
	local surface=part:GetAttribute("Surface")
	return casting(self,row) and surface~="Glass" and surface~="Prism"
		or table.find(self.place.casts,(row.source or row.asset).."/"..part.Name)~=nil
end

local function mount(self,row)
	-- Bedding is the temporary bed until the live Nest replicates.
	if row.path=="Scenery/Bedding" and find(self.world,"Scenery/Nest") then return end
	if row.shard then
		local part=self.shards[row.path][row.shard]
		if part and part.Parent and part:IsDescendantOf(self.world) then return part,part,false end
		return
	end
	-- The pencil can be on any one of several identically named tables.
	-- Resolve single-part mounts by the same datum as their visibility mask.
	if row.hide and #row.hide==1 and row.hide[1].path==row.path and not row.driver and not row.hardware then
		local old=self.items[row]
		if old and old.root.Parent and old.root:IsDescendantOf(self.world) then return old.root end
		return measured(self.world,row.hide[1],self.index)
	end
	local installed=self.items[row]
	local root=if row.source=="HallClock" then clock(self.world)
		elseif not self.hand and installed and installed.root.Parent and installed.root:IsDescendantOf(self.world) then installed.root
		elseif row.hardware and row.hardware~="HoseReel" then anchor(self,row)
		else find(if self.hand and row.source~="FuseTag" then workspace else self.world,row.path)
	if not root then return end
	if row.requires then
		for _,name in row.requires do
			if not root:FindFirstChild(name) then return end
		end
	end
	if row.source=="FuseA" or row.source=="FuseB" then
		local keys=0
		for _,part in root:GetChildren() do
			if part.Name=="Key" then keys+=1 end
		end
		if keys~=(if row.source=="FuseA" then 3 else 4) then return end
	end
	local driver
	if row.driver then
		driver=if row.driver=="." then root else root:FindFirstChild(row.driver)
		if not driver or not driver:IsA("BasePart") then return end
	end
	local mirror=self.hand and self.place.tools and self.place.tools[row.source] and root:GetAttribute("GripMirror")==true
	if row.mirror then
		local hub,drum=root:FindFirstChild("Hub"),root:FindFirstChild("Drum")
		if not hub or not drum then return end
		mirror=drum.CFrame:PointToObjectSpace(hub.CFrame.Position).X>0
	end
	return root,driver,mirror
end

-- Keep original live SurfaceGuis on their owners. Lift their drawing
-- planes just beyond the relief, following the part through its motion.
local inkDepth={
	WheelRim={Mark=.198}, FanRim={Mark=.198}, WheelFlag={Tab=.026}, BoardCap={key=.003},
	LockerDoorA={Number=.023}, LockerDoorB={Number=.023}, LockerDoorC={Number=.023},
	NotePaper={["Page in hand"]=.003}, FuseTag={Tag=.005},
}
local function ink(item,folder)
	local depths=inkDepth[item.row.source]
	if not depths then return end
	local parts=if item.row.driver=="." then {item.root} else item.root:GetChildren()
	for _,p in parts do
		local rise=depths[p.Name] or depths.key
		if not rise then continue end
		for _,ui in p:GetChildren() do
			if not ui:IsA("SurfaceGui") or ui.Adornee then continue end
			local carrier=Instance.new("Part")
			carrier.Name="Ink plane"
			carrier.Transparency=1
			carrier.Anchored,carrier.CanCollide,carrier.CanTouch,carrier.CanQuery,carrier.CastShadow=true,false,false,false,false
			carrier.Parent=folder
			table.insert(item.ink,{gui=ui,carrier=carrier,part=p,offset=V(0,0,if ui.Face==Enum.NormalId.Back then rise else -rise)})
			ui.Adornee=carrier
		end
	end
end

local function pose(item)
	local p=item.driver
	if not p then return end
	local scale=if item.row.width then p.Size.X/item.row.width else 1
	if item.scale~=scale then
		item.model:ScaleTo(scale)
		item.scale=scale
	end
	-- The server-owned key retains its colour state and its original print.
	if item.row.source=="BoardCap" and (item.color~=p.Color or item.material~=p.Material) then
		item.color,item.material=p.Color,p.Material
		for _,face in item.model:GetChildren() do
			face.Color,face.Material=p.Color,p.Material
		end
	end
	local frame=p.CFrame
	if item.frame==frame and item.lastScale==scale and #item.ink==0 then return end
	item.frame,item.lastScale=frame,scale
	for _,label in item.ink do
		local size,at=label.part.Size,label.part.CFrame
		if size~=label.size then label.size,label.carrier.Size=size,size end
		if at~=label.at or label.scale~=scale then
			label.at,label.scale=at,scale
			label.carrier.CFrame=at*C(label.offset*scale)
		end
	end
	local offset=item.offset
	local at=frame*(offset+offset.Position*(scale-1))
	if item.at~=at then
		item.model:PivotTo(at)
		item.at=at
	end
end

-- All bays share one fetch. False means in flight, a number is the
-- next permitted attempt after a temporary content failure.
local ready=setmetatable({},{__mode="k"})
-- Whoever has asked for one is told when it has come. early is for one that nobody is
-- waiting for yet.
local asked=setmetatable({},{__mode="k"})
local fetched,flying=0,0
local function loaded(template,early)
	if not template or not template:IsA("Model") then return false end
	local count=template:GetAttribute("Count")
	if not count or count<1 or #template:GetChildren()~=count then return false end
	local state=ready[template]
	if not early and state~=true then asked[template]=true end
	if state==nil or type(state)=="number" and os.clock()>=state then
		ready[template]=false
		flying+=1
		task.spawn(function()
			local failed=false
			local ok=pcall(function()
				game:GetService("ContentProvider"):PreloadAsync(template:GetChildren(),function(_,status)
					if status~=Enum.AssetFetchStatus.Success then failed=true end
				end)
			end)
			flying-=1
			ready[template]=if ok and not failed then true else os.clock()+10
			if ready[template]==true and asked[template] then fetched+=1 end
		end)
	end
	return ready[template]==true
end

-- How many a room is waiting for at this moment. What is only fetched ahead does not count.
function Skins.loading()
	local n=0
	for template,state in ready do if state==false and asked[template] then n+=1 end end
	return n
end

-- Over a line a model takes its time to come, and a room should not be seen turning into
-- itself. So from the title on everything there is is fetched, in the order it will be wanted
-- in, a few at a time, and only as long as nobody is waiting for something he can see. Gives
-- true once it has all been asked for. A shelf is still being filled for some minutes.
local AT_ONCE,TRIES=6,3
local tried,cleared={},{}
function Skins.ahead(shelves)
	local all=true
	for _,shelf in shelves do
		if cleared[shelf] then continue end
		local whole=shelf:GetAttribute("Complete")==true
		for _,template in shelf:GetChildren() do
			local state=ready[template]
			if state==true or (tried[template] or 0)>=TRIES then continue end
			whole=false
			if flying>=AT_ONCE then return false end
			if state==false or type(state)=="number" and os.clock()<state then continue end
			loaded(template,true)
			if ready[template]==false then tried[template]=(tried[template] or 0)+1 end
		end
		if whole then cleared[shelf]=true else all=false end
	end
	return all
end

-- Share one completeness check per slice of a bay run. Retry incomplete
-- assets and recheck before a late swap.
local function available(self,template)
	if not template then return false end
	if self.checked[template] then return true end
	if not loaded(template) then return false end
	self.checked[template]=true
	return true
end

local lattice={["Back wall"]=true,["West wall"]=true,["East wall"]=true,
	["Front west"]=true,["Front east"]=true,["Over gate"]=true,Roof=true,Web=true}

local function discard(self)
	local model=self.staged
	if not model then return end
	self.staged=nil
	for _,part in model:GetChildren() do Surface.undress(part) end
	model:Destroy()
end

local function wall(row)
	return string.sub(row.source or row.asset,1,4)=="Wall"
end

-- What the building itself is painted with, and ModelTrim has a word in: plaster and tile
-- wherever they are on a wall, the lower coat of a sheet, and the ceiling. The Paint of a
-- bay is on its pipes and stays as it was made.
local function coating(row,surface)
	local sheet=string.find(row.source or row.asset,"Sheet",1,true)~=nil
	if surface=="Paint" or surface=="Slab" then return sheet and wall(row) end
	return (surface=="Wall" or surface=="OldTile")
		and (wall(row) or sheet and string.sub(row.source or row.asset,1,4)=="Ceil")
end

local function stage(self,row,template)
	if not template.Parent then return end
	local model=template:Clone()
	if not model then return end
	self.staged=model
	for _,part in model:GetChildren() do
		if not part:IsA("BasePart") then discard(self) return end
		pause(self)
		part.Anchored,part.CanCollide,part.CanTouch,part.CanQuery,part.CastShadow=true,false,false,false,false
		if row.hardware=="Turbine" or (row.hardware=="Exhaust" and part.Name=="Rotor") then
			part:SetAttribute("Drive",row.hardware)
		elseif row.hardware=="Dispatch" and table.find({"Grip","Sleeve","Yoke"},part.Name) then
			part:SetAttribute("Carriage",true)
		end
		if row.scale then
			local scale=V(table.unpack(row.scale))
			part.Size=part.Size*scale
			part.CFrame+=part.CFrame.Position*scale-part.CFrame.Position
		end
		local surface=part:GetAttribute("Surface")
		if coating(row,surface) then
			local tint,stretch,shift=Trim.wallFinish(self.place.id,row,part.Name)
			part.Color=tint
			if stretch~=1 then
				part.Size*=V(1,stretch,1)
				part.CFrame+=V(0,part.CFrame.Y*(stretch-1)+shift,0)
			end
		end
		Surface.dress(part)
		if throws(self,row,part) then part.CastShadow=true end
		if row.hardware=="Rotavap" and (part.Name=="GlassFlasks" or part.Name=="GlassJacket") then
			part.Material=Enum.Material.SmoothPlastic
			part.Transparency=if part.Name=="GlassFlasks" then .64 else .69
			part.Reflectance=.116
		end
		if string.find(part.Name," both",1,true) then pcall(function() part.DoubleSided=true end) end
	end
	if not row.driver and not row.shard then
		pause(self)
		model:PivotTo(C(table.unpack(row.frame)))
	end
	return model
end

local function coat(self,part)
	if self.wallCount==0 or self.coated[part] or not part:IsA("BasePart") then return end
	local parent=part.Parent
	local key=part.Name
	if parent~=self.scope then
		if not parent or parent.Parent~=self.scope or parent.Name~="Interior" then return end
		key="Interior/"..key
	end
	local colour=self.colours[key]
	if not colour or part:GetAttribute("Dressed") then return end
	self.coated[part]={part.Color,part.Material,part.Reflectance,part.MaterialVariant}
	part.MaterialVariant=""
	part.Color,part.Material,part.Reflectance=colour,Enum.Material.Plaster,0
end

local function restore(self)
	for part,old in self.coated do
		part.Color,part.Material,part.Reflectance,part.MaterialVariant=table.unpack(old)
	end
	table.clear(self.coated)
end

local function install(self,row,root,driver,template,mirror,model)
	local item={row=row,root=root,driver=driver,template=template,model=model,scale=1,ink={}}
	local cage=row.source=="CageFrame" or row.source=="CageGate"
	if driver then
		ink(item,self.folder)
		if row.source=="BoardCap" then
			-- BoardView may replace the original numeral after the mesh arrives.
			item.added=root.ChildAdded:Connect(function(child)
				if child:IsA("SurfaceGui") then ink(item,self.folder) end
			end)
		end
		item.offset=C(table.unpack(row.offset))
		if mirror and not row.mirror then
			local x,y,z,a,b,c,d,e,f,g,h,i=item.offset:GetComponents()
			item.offset=C(-x,y,z,a,-b,-c,-d,e,f,-g,h,i)
		end
		if row.shard then
			local piece=model:FindFirstChildOfClass("MeshPart")
			if not piece then discard(self) return end
			piece.Size=driver.Size
			piece.CFrame=C()
		end
		pose(item)
	end
	-- WorldView registers the flywheel with its original Drive clock on arrival.
	local hardware=row.hardware
	local link=hardware and root:FindFirstChild("Proxy")
	if link and hardware~="Bulkhead" and hardware~="Turbine" and hardware~="HoseReel" then
		item.proxy=link.Value
	end
	local parent=self.folder
	if hardware=="Turbine" or hardware=="Exhaust" or hardware=="Dispatch" then
		parent=self.world.Scenery
	elseif item.proxy and hardware=="Handwheel" then
		parent=item.proxy
		local home=C(table.unpack(row.frame))
		for _,part in model:GetChildren() do
			part:SetAttribute("WheelOffset",home:ToObjectSpace(part.CFrame))
		end
		model:PivotTo(parent:GetPivot())
	end
	model.Parent=parent
	self.staged=nil
	if cage then
		model:SetAttribute("OwnsLattice",true)
		item.lattice={}
		for _,part in root:GetChildren() do
			if not lattice[part.Name] then continue end
			for _,gui in part:GetChildren() do
				if gui:IsA("SurfaceGui") then
					item.lattice[gui]=gui.Enabled
					gui.Enabled=false
				end
			end
		end
	end
	if item.proxy and (hardware=="ColdRotor" or item.proxy:GetAttribute("LoosePiece")) then
		local ref=Instance.new("ObjectValue")
		ref.Name="Render"
		ref.Value=model
		ref.Parent=item.proxy
		item.render=ref
	end
	if wall(row) then
		self.wallCount+=1
		if self.wallCount==1 and self.scope then
			for _,part in self.scope:GetChildren() do
				if part.Name=="Interior" then
					for _,face in part:GetChildren() do coat(self,face) end
				else
					coat(self,part)
				end
			end
		end
	end
	self.items[row]=item
	self.pending[row]=item
	if driver then self.moving[row]=item end
	item.triangles=template:GetAttribute("Triangles") or 0
	self.pieces+=1
	self.triangles+=item.triangles
end

-- A covered part casts for its skin only if the room names it and the
-- skin does not throw a shadow of its own.
local function shade(self,p,old)
	p.CastShadow=old.casts==0 and not gone(p) and table.find(self.place.shadows,p.Name)~=nil
end

local function redraw(self,p,span)
	span.dressed=p:GetAttribute("Dressed")
	for _,copy in span.copies or {} do copy:Destroy() end
	if #span.cuts==0 then
		self.spans[p]=nil
	elseif p.Parent then
		span.copies=Trim.draw(p,span.axis,span.skew,span.cuts,self.trim)
	end
end

-- Two bays can own the same strip. Let go of just this bay's cut and
-- backing together so a reversal during retirement never reveals a hole.
local function uncover(self,item)
	for part,rects in item.cuts or {} do
		local span=self.spans[part]
		for _,rect in rects do table.remove(span.cuts,table.find(span.cuts,rect)) end
		redraw(self,part,span)
	end
	for p in item.masked or {} do
		local old=self.hidden[p]
		old.users-=1
		if casting(self,item.row) then old.casts-=1 end
		if old.users>0 then
			if p.Parent then shade(self,p,old) end
			continue
		end
		self.hidden[p]=nil
		if p.Parent then
			p.LocalTransparencyModifier=old.alpha
			p.CastShadow=old.shadow and not gone(p)
		end
		for gui,enabled in old.print or {} do
			if gui.Parent then gui.Enabled=enabled end
		end
	end
	item.masked,item.cuts=nil,nil
end

local function remove(self,row)
	uncover(self,self.items[row])
	if wall(row) then
		self.wallCount-=1
		if self.wallCount==0 then restore(self) end
	end
	self.pieces-=1
	self.triangles-=self.items[row].triangles
	self.moving[row]=nil
	for gui,enabled in self.items[row].lattice or {} do
		if gui.Parent then gui.Enabled=enabled end
	end
	if self.items[row].added then self.items[row].added:Disconnect() end
	for _,label in self.items[row].ink do
		if label.gui.Parent and label.gui.Adornee==label.carrier then label.gui.Adornee=nil end
		label.carrier:Destroy()
	end
	local render=self.items[row].render
	if render then render:Destroy() end
	local model=self.items[row].model
	for _,p in model:GetChildren() do Surface.undress(p) end
	model:Destroy()
	self.items[row]=nil
	self.pending[row]=nil
end

-- Only the scenery owned by this place uses its blocker list. Gates, live
-- objects elsewhere in the world and the backing in the next room are separate.
local function shadows(self,entering)
	local scenery=self.world:FindFirstChild("Scenery")
	local root=scenery and scenery:FindFirstChild(self.place.id)
	if not entering and not next(self.items) then root=nil end
	if self.scope==root and not self.filling then return end
	if self.added then self.added:Disconnect() self.added=nil end
	-- A black-frame fill may interrupt the final caster restore after
	-- the last model is gone. Rebuild the listener and shadow set then.
	self.filling=true
	for part,cast in self.casters do
		if part.Parent then part.CastShadow=cast and not gone(part) end
		if self.retiring then pause(self) end
	end
	table.clear(self.casters)
	restore(self)
	self.scope,self.filling=root,nil
	if not root then return end
	local function apply(part)
		if not part:IsA("BasePart") or self.casters[part]~=nil then return end
		coat(self,part)
		local cast=not gone(part) and table.find(self.place.shadows,part.Name)~=nil
		if part.CastShadow~=cast then
			self.casters[part]=part.CastShadow
			part.CastShadow=cast
		end
	end
	self.added=root.DescendantAdded:Connect(function(part)
		if part:IsA("BasePart") then
			apply(part)
			self.revision+=1
			self.index={owner=self.index.owner}
		end
	end)
	-- GetDescendants materializes a whole room before the first clock
	-- check. Walk one parent at a time, including parts with nested trim.
	local function visit(parent)
		if entering then pause(self) end
		if not parent.Parent then return end
		for _,part in parent:GetChildren() do
			if not part.Parent then continue end
			apply(part)
			visit(part)
		end
	end
	visit(root)
	self.filling=nil
end

local function hide(self,item,p)
	if not p or not p.Parent or not p:IsA("BasePart") then return end
	item.masked=item.masked or {}
	if item.masked[p] then return end
	item.masked[p]=true
	local old=self.hidden[p]
	if old then old.users+=1
	else
		old={alpha=p.LocalTransparencyModifier,shadow=p.CastShadow,users=1,casts=0}
		self.hidden[p]=old
		p.LocalTransparencyModifier=1
	end
	if casting(self,item.row) then old.casts+=1 end
	shade(self,p,old)
end

local function traceChair(row)
	local folder=workspace:FindFirstChild("BlackoutTraces")
	if not folder then return end
	local center=C(table.unpack(row.frame)).Position+V(0,.79,0)
	for _,group in folder:GetChildren() do
		local seat=group.Name=="Chair" and group:FindFirstChild("Seat")
		if seat and (seat.CFrame.Position-center).Magnitude<.2 then return group end
	end
end

local newLettering={SecurityNotice=true,SecurityClip=true,SignalBench=true}

local function cover(self)
	shadows(self)
	local changed,index=self.changed,self.index
	for row,item in self.pending do
		uncover(self,item)
		item.revision=self.revision
		if item.trace then
			for _,part in item.trace:GetChildren() do hide(self,item,part) end
		end
		if item.proxy then
			hide(self,item,item.proxy)
			for _,part in item.proxy:GetDescendants() do
				if not part:IsDescendantOf(item.model) then hide(self,item,part) end
			end
		end
		if row.hideNames then
			if row.driver=="." then
				hide(self,item,item.root)
			else
				for _,p in item.root:GetChildren() do
					if table.find(row.hideNames,p.Name) then hide(self,item,p) end
				end
			end
		else
			local taken={}
			for _,spec in row.hide do
				local part=if item.mask then item.mask[spec] else measured(self.world,spec,index,taken)
				hide(self,item,part)
				if part and part.Parent and newLettering[row.source] then
					local old=self.hidden[part]
					old.print=old.print or {}
					for _,gui in part:GetChildren() do
						if gui:IsA("SurfaceGui") and old.print[gui]==nil then
							old.print[gui]=gui.Enabled
							gui.Enabled=false
						end
					end
				end
			end
		end
		for _,spec in row.trim or {} do
			local part=if item.mask then item.mask[spec] else measured(self.world,spec,index)
			if not part or not part.Parent or part.CanCollide then continue end
			local span=self.spans[part]
			if not span then
				span={axis=spec.axis,skew=spec.skew or 0,cuts={}}
				self.spans[part]=span
			end
			changed[part]=span
			hide(self,item,part)
			item.cuts=item.cuts or {}
			item.cuts[part]=item.cuts[part] or {}
			table.insert(item.cuts[part],spec.rect)
			table.insert(span.cuts,spec.rect)
		end
		item.mask=nil
	end
	table.clear(self.pending)
	for p,span in changed do redraw(self,p,span) end
	table.clear(changed)
end

-- The strips that ModelTrim cuts are copies. Cut them again when Dress has
-- taken the original away, painted it or given it back.
local function restyle(self)
	for p,span in self.spans do
		if p.Parent and span.dressed~=p:GetAttribute("Dressed") then redraw(self,p,span) end
	end
end

function Skins.new(world,place,rows)
	local folder=Instance.new("Folder")
	folder.Name="Skins_"..place.id
	folder.Parent=workspace
	local trim=Instance.new("Folder")
	trim.Name="Trim"
	trim.Parent=folder
	local sites={}
	for i,row in rows do
		local frame=row.frame
		local cap=if row.source=="BoardCap" then tonumber(row.path:match("K(%d)$")) else nil
		sites[i]={row=row,center=if frame then V(frame[1],frame[2],frame[3]) else V(),order=i,cap=cap}
	end
	return setmetatable({world=world,place=place,rows=rows,folder=folder,trim=trim,
		sites=sites,index={},checked={},moving={},waiting={},time=0,pieces=0,triangles=0,revision=0,
		colours=Trim.wallColours(place),coated={},wallCount=0,
		hand=place.id=="Hand",warming=place.id~="Hand",
		items={},pending={},spans={},hidden={},changed={},casters={},elapsed=1},Skins)
end

local function release(self)
	discard(self)
	self.filled,self.retryAt=nil,nil
	self.waiting,self.checked,self.index={},{},{}
	for row in self.items do
		remove(self,row)
		if self.retiring then pause(self) end
	end
	shadows(self)
	-- Emptying a Luau table keeps its backing allocation. A distant room
	-- no longer needs the high-water capacity of its model and part maps.
	self.items,self.moving,self.pending={},{},{}
	self.hidden,self.casters,self.coated={},{},{}
	self.spans,self.changed={},{}
	self.library,self.kit,self.ranked=nil,nil,nil
	self.focus,self.lastFocus,self.focusAt=nil,nil,nil
	self.elapsed=1
	self.retiring=false
end

function Skins:clear()
	self.work,self.deadline,self.priority=nil,nil,nil
	self.retiring=false
	release(self)
end

-- Release withdrawn libraries in complete bays.
function Skins:retire()
	if self.retiring then return end
	self.warming=true
	self.retiring=true
	self.work=coroutine.create(function() release(self) end)
end

local function allowed(self,canInstall,row,driver,template)
	local since=self.waiting[row]
	if since and self.time-since>=.45 then return true end
	local at=if driver then driver.CFrame*C(table.unpack(row.offset)) else C(table.unpack(row.frame))
	if canInstall(at,template,if row.scale then V(table.unpack(row.scale)) else unit,self.place.id) then return true end
	if not since then
		self.waiting[row]=self.time
		self.retryAt=self.retryAt or self.time+.45
	end
	return false
end

local function prepare(self,row)
	if not self.scope or self.filling then shadows(self,true) end
	local mask={}
	if row.hide then
		local taken={}
		for _,spec in row.hide do
			mask[spec]=measured(self.world,spec,self.index,taken)
			pause(self)
		end
	end
	if row.trim then
		for _,spec in row.trim do
			mask[spec]=measured(self.world,spec,self.index)
			pause(self)
		end
	end
	pause(self)
	return mask
end

local function update(self,row,library,kit,canInstall)
	local source=if row.library=="Kit" then kit else library
	local item=self.items[row]
	local root,driver,mirror=mount(self,row)
	local template
	if source and root then
		local name=if mirror then row.asset.."Mirror" else row.asset
		template=if item and item.template.Parent==source and item.template.Name==name then item.template else source:FindFirstChild(name)
	end
	local changing=false
	if template and row.source=="CageGate" then
		local stage=root:GetAttribute("SkinStage") or 0
		if stage>=3 then
			local damage=source:FindFirstChild(if stage>=5 then "CageGateTorn" else "CageGateBent")
			if loaded(damage) then template=damage end
		end
		-- Damage is visible action on an already installed leaf.
		changing=item and item.root==root and item.template~=template
	end
	if item and (root~=item.root or driver~=item.driver or template~=item.template or not item.model.Parent
		or #item.model:GetChildren()~=template:GetAttribute("Count") or not available(self,template)) then
		remove(self,row)
	end
	if not self.items[row] and available(self,template) then
		local check=canInstall and not self.hand and not changing
		if check and not allowed(self,canInstall,row,driver,template) then return end
		local mask
		local revision=self.revision
		local deadline=self.deadline
		if changing then self.deadline=nil end
		if self.deadline then
			mask=prepare(self,row)
			if not template.Parent or not root.Parent then return end
		end
		local model=stage(self,row,template)
		pause(self)
		if changing then self.deadline=deadline end
		if not model then return end
		if mask then
			-- A turn or a streaming change during preparation cancels the swap.
			if revision~=self.revision or not root.Parent or not root:IsDescendantOf(self.world) or template.Parent~=source or not loaded(template)
				or driver and (not driver.Parent or not driver:IsDescendantOf(self.world))
				or check and not allowed(self,canInstall,row,driver,template) then
				discard(self)
				return
			end
		end
		install(self,row,root,driver,template,mirror,model)
		self.waiting[row]=nil
		if self.items[row] then self.items[row].mask=mask end
	end
	local live=self.items[row]
	-- Made on a saved shelf can arrive before its meshes. Keep looking under the ride.
	if root and source and not live then self.stock=nil end
	if live and row.source=="MessFallen" then
		local trace=traceChair(row)
		if live.trace~=trace then
			live.trace=trace
			self.pending[row]=live
		end
	end
	if live and live.revision~=self.revision and not self.pending[row] then
		if self.deadline then live.mask=prepare(self,row) end
		self.pending[row]=live
	end
end

local function nearer(a,b)
	if a.rank==b.rank then return a.order<b.order end
	return a.rank<b.rank
end

-- Merge the places in four-stud bands. Give the operator's current
-- interaction and any deferred central swaps first refusal.
local function scan(self,frame,canInstall)
	-- A fitted room still checks for damaged, withdrawn and replaced parts.
	-- Reuse its ordering until there is actually a site to fit.
	local fitting=self.pieces<#self.sites
	if not self.ranked or fitting and (self.ranked~=frame or self.lastFocus~=self.focus
		or self.lastCap~=self.cap or next(self.waiting)) then
		self.ranked=nil
		local eye,look=frame.Position,frame.LookVector
		for _,site in self.sites do
			pause(self)
			local d=site.center-eye
			site.rank=math.floor((d.Magnitude-.5*d:Dot(look))/4)
			local hand=self.focusAt and (site.center-self.focusAt).Magnitude
			if hand and hand<5 then
				-- All nine caps share a single panel handle.
				site.rank=if site.cap and site.cap==self.cap then -5 else -4+hand/5
			elseif self.waiting[site.row] then
				site.rank=-2
			end
		end
		table.sort(self.sites,nearer)
		self.ranked,self.lastFocus,self.lastCap=frame,self.focus,self.cap
	end
	self.index.owner=self
	local band
	for _,site in self.sites do
		local rank=if fitting then site.rank else math.max(0,site.rank)
		if band~=rank then
			band=rank
			coroutine.yield(band)
		end
		pause(self)
		update(self,site.row,self.library,self.kit,canInstall)
		if self.progress then self.progress.rows-=1 end
		if next(self.pending) then
			self.index.owner=nil
			cover(self)
			self.index.owner=self
		end
	end
	if not next(self.items) and self.scope then shadows(self) end
	table.clear(self.index)
end

function Skins:advance(deadline,progress)
	local retiring=self.retiring
	self.deadline=deadline
	self.progress=progress
	table.clear(self.checked)
	local ok,rank=coroutine.resume(self.work)
	self.progress=nil
	if not ok then error(rank) end
	if coroutine.status(self.work)=="dead" then
		self.work,self.priority,self.deadline=nil,nil,nil
		if not retiring then
			self.warming=nil
			self.elapsed=0
			restyle(self)
		end
	elseif rank then
		self.priority=rank
	end
end

-- A dormant room keeps its fitted trim, masks, drivers and clones together.
-- Only uncommitted work depends on the old camera and sibling snapshot.
function Skins:park()
	discard(self)
	table.clear(self.index)
	self.work,self.priority,self.deadline=nil,nil,nil
	self.elapsed=1
	self.filled=nil
end

function Skins:fill(library,kit)
	-- A long title or death cut can last hundreds of frames. Revisit once
	-- preload callbacks complete, or if the scene or library changed.
	-- A shelf in Studio is still being filled under the ride. What has come onto it since is
	-- fetched by nobody until somebody looks, so look, four times a second.
	local stock=(library and library:GetAttribute("Made") or 0)+(kit and kit:GetAttribute("Made") or 0)
	if self.filled and self.fillRevision==self.revision and self.library==library and self.kit==kit
		and (os.clock()-self.filledAt<.25
			or self.filled==fetched and (self.stock==stock or self.pieces>=#self.sites)) then return end
	self.stock,self.filledAt=stock,os.clock()
	self:park()
	self.retiring=false
	self.library,self.kit=library,kit
	self:step(0,library,kit)
	self.warming=nil
	self.filled,self.fillRevision=fetched,self.revision
end

function Skins:step(dt,library,kit,canInstall,frame,focus,ahead,cap)
	self.time+=dt
	if self.retiring then
		if not next(self.items) or not library and not kit then return end
		discard(self)
		table.clear(self.index)
		self.work,self.priority,self.deadline=nil,nil,nil
		self.retiring=false
		self.elapsed=1
	end
	if not library and not kit then
		if self.work or next(self.items) or self.scope then
			if frame and not self.hand then self:retire() else self:clear() end
		end
		return
	end
	self.elapsed+=dt
	if self.hand and (self.elapsed>=.2 or not self.shards) then
		self.shards={
			["Scenery/Search/Glass/Shard"]=shards(self.world,"Scenery/Search/Glass"),
			["Scenery/Litter/Shard"]=shards(self.world,"Scenery/Litter"),
		}
	end
	if frame and not self.hand then
		-- A pending central swap can interrupt a long scan of distant
		-- scenery. Requeue once, with time left for staging and masking.
		local due=self.retryAt and self.time>=self.retryAt
		if due then self.retryAt=nil end
		local refocus=self.pieces<#self.sites and (focus~=self.focus or cap~=self.cap)
		if library~=self.library or kit~=self.kit or refocus or (due and next(self.waiting)) then
			self:park()
		end
		self.focus,self.cap=focus,cap
		self.focusAt=focus and focus.CFrame.Position
		self.library,self.kit=library,kit
		if not self.work and self.elapsed>=.2 then
			self.priority=if due then -2 else -1
			self.work=coroutine.create(function() scan(self,frame,canInstall) end)
		end
	elseif self.elapsed>=.2 or self.hand then
		if self.elapsed>=.2 then self.elapsed=0 end
		table.clear(self.checked)
		for _,row in self.rows do update(self,row,library,kit,canInstall) end
		if next(self.pending) then cover(self)
		elseif self.scope and not next(self.items) then shadows(self) end
		restyle(self)
		table.clear(self.index)
	end
	if ahead then return end
	for row,item in self.moving do
		if item.driver.Parent and item.root.Parent and item.model.Parent then pose(item)
		else remove(self,row) end
	end
end

function Skins:destroy()
	self:clear()
	self.folder:Destroy()
end

return Skins
