-- Receiving. One caged lamp on the west rack looks across the aisle at the doors, and what comes
-- back is not a wash: it is a dull heater behind the four coveralls. The four seconds of quiet
-- belong to the dealer.
local Metal,Rgb,At=Enum.Material.Metal,Color3.fromRGB,Vector3.new
local Iron,Dark,Card=Rgb(44,41,35),Rgb(30,28,24),Rgb(112,98,70)
local Room={look={
	lead={at=At(-85.65,9.7,-113),target=At(-80,6,-108.1),color=Rgb(236,168,86),range=58,angle=100,power=26,
		back=5,round=14,returnAt=At(-88.4,9.4,-92.6),returnColor=Rgb(224,120,48)},
	wide={{at=At(-64,15,-106),color=Rgb(214,140,70),range=38,power=1}},
	haze=At(-84,9,-110.5),
	dress={
		-- The number in the floor, also if the cast cover has not come. The joints stay, dark.
		{"Interior/Cast index",hide=true},{"Interior/Seal",hide=true},{"Interior/Stud",hide=true},
		{"Interior/Route medallion",tint=Rgb(31,28,23),material=Metal},{"Interior/Flush cover",tint=Rgb(20,19,16),material=Metal},
		{"Interior/Expansion",tint=Rgb(36,34,29)},{"Interior/Upstand",hide=true},
		-- Beams, tray and hangers overhead.
		{"Interior/Web",tint=Rgb(40,38,32)},{"Interior/Flange",tint=Rgb(40,38,32)},{"Interior/Socket",tint=Rgb(40,38,32)},
		{"Interior/Wireway",tint=Dark},{"Interior/Lap",tint=Dark},{"Interior/Rolled edge",tint=Iron},{"Interior/Clip",tint=Dark},
		-- The conduit, the can beside the scale, the battens and the swan neck were clean tubes and boxes.
		{"Receiving/Feeder/Clasp",tint=Rgb(60,55,45),material=Metal},{"Receiving/Feeder/Junction",tint=Rgb(38,40,33),material=Metal},
		{"Receiving/Feeder",tint=Rgb(52,49,41),material=Metal},
		{"Scale light branch/Can",tint=Rgb(34,38,31)},{"Scale light branch/Cover",tint=Rgb(36,40,32)},
		{"Scale light branch/Web",tint=Rgb(33,36,29)},{"Scale light branch",tint=Rgb(43,41,34),material=Metal},
		{"Receiving/Beam balance/Light",tint=Rgb(36,36,30)},{"Receiving/Beam balance/Shield",tint=Rgb(66,60,46)},
		{"Receiving/Beam balance/Bracket",tint=Dark},{"Receiving/Beam balance/Cleat",tint=Iron,material=Metal},
		{"Receiving/Issue hatch/Light",tint=Rgb(36,36,30)},{"Receiving/Issue hatch/Shield",tint=Rgb(66,60,46)},
		{"Receiving/Issue hatch/Bracket",tint=Dark},{"Receiving/Issue hatch/Cleat",tint=Iron,material=Metal},
		{"Receiving/Shade",tint=Rgb(33,37,30)},{"Receiving/Rim",tint=Rgb(48,47,38),material=Metal},
		{"Receiving/Extension",tint=Rgb(38,35,30),material=Metal},{"Receiving/Tubing",tint=Rgb(38,35,30),material=Metal},
		{"Receiving/Junction",tint=Rgb(40,42,34),material=Metal},{"Receiving/Porcelain",tint=Rgb(94,86,64)},
		-- Print. The scale is still read, and so is a crate, from two steps away.
		{"Receiving/Beam balance/Plate",tint=Rgb(138,127,102)},
		{"Receiving/Issue hatch/Plate",dim=.55},{"Receiving/West bins/Plate",dim=.52},{"Receiving/Island/Plate",dim=.52},
		{"Receiving/Spares/Plate",dim=.52},{"Receiving/Plate",dim=.52},
		{"Receiving/West bins/Waybill",tint=Card},{"Receiving/Island/Waybill",tint=Card},
		{"Receiving/Spares/Waybill",tint=Card},{"Receiving/Waybill",tint=Card},
		{"Receiving/Issue hatch/Docket",tint=Rgb(36,41,34)},{"Receiving/Issue hatch/Card",tint=Card},
		{"Receiving/Tape",tint=Rgb(92,78,54)},{"Receiving/Docket",tint=Card},{"Receiving/Paper",tint=Rgb(96,86,62)},
		{"Receiving/Cover",tint=Rgb(48,55,44)},
		{"Scenery/WeighRack/Plate",dim=.5},
	},
}}
local V,C,A,RGB=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local rail=C(-87.85,6,-90)*A(0,-math.pi/2,0)
local function dress(p)
	p.Anchored=true
	p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=false,false,false,false
end
local function piece(group,size,cf,color,round)
	local p=Instance.new("Part")
	dress(p)
	p.Size,p.CFrame,p.Color=size,cf,color
	if round then p.Shape=Enum.PartType.Ball end
	p.Material=Enum.Material.Fabric
	p.Parent=group
	return p
end

-- One uniform out of plain parts, by the frame of its hook on the floor under it.
local function uniform(group,frame,cloth,iron)
	piece(group,V(.05,.55,.05),frame*C(0,7.1,0),iron)
	piece(group,V(1.04,2.56,.42),frame*C(0,5.46,0),cloth)
	piece(group,V(.05,2.38,.028),frame*C(0,5.41,-.218),iron)
	piece(group,V(.39,.41,.04),frame*C(.28,6,-.227),cloth)
	piece(group,V(1.01,.14,.445),frame*C(0,4.61,0),iron)
	for _,s in {-1,1} do
		piece(group,V(.48,.37,.34),frame*C(.39*s,6.62,0)*A(0,0,-.28*s),cloth,true)
		piece(group,V(.18,.47,.11),frame*C(.16*s,6.56,-.19)*A(0,0,-.54*s),iron)
		piece(group,V(.31,2.37,.36),frame*C(.61*s,5.53,-.04)*A(.07,0,.06*s),cloth)
		piece(group,V(.46,3.28,.38),frame*C(.28*s,2.62,0)*A(0,0,.025*s),cloth)
	end
end
local function bars(group,frame,iron)
	piece(group,V(8.64,.14,.14),frame*C(0,7.36,0),iron)
	for _,s in {-1,1} do
		piece(group,V(.14,7.4,.17),frame*C(s*4.27,3.7,0),iron)
		piece(group,V(.3,.12,1.5),frame*C(s*4.27,.06,0),iron)
	end
end
local function soak(p)
	p.Color=p.Color:Lerp(RGB(18,26,24),.42)
	p.Material,p.Reflectance=Enum.Material.SmoothPlastic,.12
end

-- The four names are on the rail, never on the cloth. The unmarked
-- fifth hook has exactly one pitch to spare.
local function suits(extra,source,bar)
	local wet={}
	local hook=rail*C(3.68,7.36,0)
	local function damp(p)
		soak(p)
		wet[p]=hook:ToObjectSpace(p.CFrame)
	end
	local group=Instance.new("Model")
	group.Name="Stores rail"
	if source then
		local suit=source:Clone()
		suit.Name="Unmarked"
		suit:PivotTo(rail*C(3.68,.98,0)*A(0,-.11,0))
		suit.Parent=group
		for _,p in suit:GetDescendants() do if p:IsA("BasePart") then damp(p) end end
	else
		local iron=RGB(48,57,49)
		if not bar then bars(group,rail,iron) end
		-- The rail can arrive before the named suits.
		for i=(if bar then 2 else -2),(if extra then 2 else 1) do
			local before=#group:GetChildren()
			local frame=rail*C(i*1.84,0,0)*A(0,.08*i,0)
			uniform(group,frame,RGB(57+i,65+i*2,58+i),iron)
			if i==2 then
				for index,p in group:GetChildren() do
					if index>before then damp(p) end
				end
			end
		end
	end
	group.Parent=workspace
	return group,wet,hook
end

-- The same rail again, further on, and somebody between the uniforms ----------------------------
-- The server says where it stands and when he is there, see Moment_L01. Four hang dry and in the
-- middle there is a place. Nobody sees him come. He is gone with the light of the torch, and the
-- one that hangs there then is wet, and the whole row swings.
local FAR,LEFT,WIDE,REACH=78,90,.35,40
local HOOK,HEM,SWINGS=7.36,.92,10
local function hiddenFrom(camera,at)
	local d=at-camera.CFrame.Position
	return d.Magnitude>REACH or d.Magnitude>.1 and d.Unit:Dot(camera.CFrame.LookVector)<WIDE
end
-- The sculpted ones, wherever the library of Storage has them.
local function borrowed(ctx,name)
	local shelf=ctx.shared and ctx.shared:FindFirstChild("Models_L01")
	local from=shelf and shelf:FindFirstChild(name)
	local count=from and from:GetAttribute("Count")
	if not count or #from:GetChildren()<count then return nil end
	local m=from:Clone()
	local package=script.Parent
	local look=if typeof(package)=="Instance" then package:FindFirstChild("ClimbSurface") else package.ClimbSurface
	local Surface=look and require(look)
	for _,p in m:GetChildren() do
		if not p:IsA("BasePart") then continue end
		dress(p)
		if Surface then Surface.dress(p) end
	end
	return m
end
local function line(ctx,frame)
	local set={group=Instance.new("Model"),hung={},frame=frame}
	set.group.Name="Passage rail"
	local iron=RGB(48,57,49)
	local bar=borrowed(ctx,"ShiftRail")
	if bar then
		bar:PivotTo(frame)
		bar.Parent=set.group
	else bars(set.group,frame,iron) end
	for i,name in {"ShiftDee","ShiftPike","ShiftHollis","ShiftReyes","ShiftHollis"} do
		local x=(i-3)*1.84
		local home=frame*C(x,0,0)*A(0,.07*((i*2)%5-2),0)
		local m=borrowed(ctx,name)
		if m then home*=C(0,HEM,0) else
			m=Instance.new("Model")
			uniform(m,home,RGB(55+i,63+i*2,56+i),iron)
			m.WorldPivot=home
		end
		m.Name="Uniform"
		m:PivotTo(home)
		m.Parent=set.group
		local hook=frame*C(x,HOOK,0)
		local row={model=m,hook=hook,home=hook:ToObjectSpace(home),wet=i==3}
		if row.wet then
			for _,p in m:GetDescendants() do if p:IsA("BasePart") then soak(p) p.LocalTransparencyModifier=1 end end
		end
		set.hung[i]=row
	end
	set.group.Parent=workspace
	return set
end
local function unline(self)
	if not self.line then return end
	local look=if typeof(script.Parent)=="Instance" then script.Parent:FindFirstChild("ClimbSurface") else script.Parent.ClimbSurface
	local Surface=look and require(look)
	if Surface then for _,p in self.line.group:GetDescendants() do if p:IsA("BasePart") then Surface.undress(p) end end end
	self.line.group:Destroy()
	self.line=nil
end
-- What hangs in his place, on whichever of the two rails.
local function fill(self,shown)
	if self.filledIn==shown then return end
	self.filledIn=shown
	local alpha=if shown then 0 else 1
	for _,row in self.line and self.line.hung or {} do
		if row.wet then for _,p in row.model:GetDescendants() do if p:IsA("BasePart") then p.LocalTransparencyModifier=alpha end end end
	end
	for p in self.fifth or {} do p.LocalTransparencyModifier=alpha end
end
local function swing(self,now,reduced)
	local since=self.swungAt
	if not since or not self.line then return end
	local age=now-since
	for i,row in self.line.hung do
		local tilt=if reduced or age>=SWINGS then 0 else .075*math.sin(age*3+i*.7)*math.exp(-age*.42)
		row.model:PivotTo(row.hook*A(tilt,0,tilt*.3*(-1)^i)*row.home)
	end
	if age>=SWINGS then self.swungAt=nil end
end
local function dismiss(self)
	if self.figure then pcall(function() self.figure:remove() end) end
	self.figure,self.cutAt=nil,nil
end
local function passing(self,ctx,s,me,camera)
	local night=s and s.phase=="Active" and s.night
	local rooms=night and night.rooms and night.rooms.L01
	local row=rooms and rooms.rail
	if not row or not me or not camera or me.life~="Up" or me.rejoining or ctx.intro or ctx.climb and ctx.climb.on then
		dismiss(self)
		unline(self)
		self.filledIn,self.swungAt=nil,nil
		return
	end
	if s.paused or ctx.stale then return end
	local now,eye=ctx.now(),camera.CFrame.Position
	local calm=ctx.settings and ctx.settings.reduced
	-- The other rail. Nobody sees it come, and nobody sees it go.
	local set=self.line
	if set and (row.frame~=set.frame and hiddenFrom(camera,set.frame.Position) or (set.frame.Position-eye).Magnitude>LEFT) then
		unline(self)
		set,self.filledIn,self.swungAt=nil,nil,nil
	end
	if row.frame and not set and (row.frame.Position-eye).Magnitude<FAR and hiddenFrom(camera,row.frame.Position) then
		self.line=line(ctx,row.frame)
		self.filledIn=nil
	end
	local spot=row.frame or rail*C(3.68,0,0)
	local here=if row.frame then self.line~=nil else me.room=="L01"
	-- In the quiet seconds he is there already. That is before anybody is near.
	local on=row.at~=nil and not row.gone
	if self.cutAt then
		-- Nobody sees him go either.
		if now<self.cutAt+.1 then return end
		dismiss(self)
	end
	if self.figure and not on then
		local d=spot.Position+V(0,5,0)-eye
		if d.Magnitude<60 and d.Unit:Dot(camera.CFrame.LookVector)>.2 and ctx.torch and ctx.torch.cut then
			ctx.torch:cut(if calm then .5 else .3)
		end
		self.cutAt=now
		return
	end
	if row.gone and self.went~=row.gone then
		self.went,self.swungAt,self.hung=row.gone,now,now
		self.wet=self.wet or self.still
	end
	if on and here and not self.figure and ctx.apparition and hiddenFrom(camera,spot.Position+V(0,5,0)) then
		local at=(spot*C(0,1.6,.2)).Position
		local ok,figure=pcall(ctx.apparition,CFrame.lookAt(at,at+spot.LookVector),"Lurk")
		if ok and figure then
			-- He hangs his head, like the rest of them.
			self.figure,self.raised=figure,nil
			figure:mode("Lurk",(spot*C(0,2,-5)).Position)
		end
	elseif self.figure and not self.raised and ctx.torch and ctx.torch.finds and ctx.torch:finds(spot.Position+V(0,6.4,0),12)
		and (spot.Position-eye).Magnitude<REACH then
		self.raised=true
		self.figure:mode("Lurk",eye)
	end
	fill(self,not self.figure and (row.worn==true or row.gone~=nil or row.frame==nil))
	swing(self,now,calm)
end

-- The shelf fills on a return after the glimpse or after Act One.
-- The pair in the lift has its pivot between soles.
local function shoeShelf(filled)
	local shelf=Instance.new("Model")
	shelf.Name="Shoe shelf"
	piece(shelf,V(8.42,.075,1.38),rail*C(0,.14,0),RGB(47,54,47))
	if filled then
		local sole=rail*C(2.55,.178,-.04)
		local library=if typeof(script.Parent)=="Instance" then script.Parent:FindFirstChild("ClimbModels") else script.Parent.ClimbModels
		local boots=library and require(library).get("Boots")
		if boots then
			for _,part in boots:GetChildren() do
				if part:IsA("BasePart") then dress(part) end
			end
			boots:ScaleTo(.84)
			boots:PivotTo(sole)
			boots.Parent=shelf
		end
		local leather,lace=RGB(50,42,31),RGB(91,82,62)
		for _,side in {-1,1} do
			local foot=sole*C(side*.24,0,0)
			if not boots then
				piece(shelf,V(.4,.09,.8),foot*C(0,.045,0),RGB(31,29,25))
				piece(shelf,V(.42,.32,.81),foot*C(0,.19,0),leather,true)
				piece(shelf,V(.33,.58,.36),foot*C(0,.4,.11),leather)
				piece(shelf,V(.24,.024,.25),foot*C(0,.69,.11),RGB(18,15,12))
				for i=-2,2 do
					piece(shelf,V(.21,.023,.03),foot*C(0,.44+i*.05,-.08)*A(0,0,.21*(-1)^i),lace)
				end
			end
			for _,loop in {-1,1} do
				piece(shelf,V(.14,.037,.045),foot*C(loop*.058,.61,-.115)*A(0,0,loop*.31),lace,true)
				piece(shelf,V(.022,.17,.025),foot*C(loop*.04,.52,-.135)*A(0,0,loop*.45),lace)
			end
		end
	end
	shelf.Parent=workspace
	return shelf
end

-- Cut the bind pose below the deck. Referencing only faces that meet
-- the opening avoids loading or posing a second complete rig.
local function sculpture(edit)
	local body=require(script.Parent.HuskBody)
	local data=body.decode("HuskBody",task.wait)
	body.release()
	local vertices,colors={},{}
	local low,high=V(10,10,10),V(-10,-10,-10)
	local function vertex(i)
		if not vertices[i] then
			local p=data.position[i]
			vertices[i]=edit:AddVertex(p)
			-- Pale, dry skin on the pressure points. Still lit only by the room.
			colors[i]=edit:AddColor(data.color[i]:Lerp(RGB(156,143,119),.64),1)
			low,high=low:Min(p),high:Max(p)
		end
		return vertices[i]
	end
	local f=data.faces
	for i=1,#f,3 do
		local a,b,c=f[i],f[i+1],f[i+2]
		if math.min(data.position[a].Y,data.position[b].Y,data.position[c].Y)>.68 then continue end
		local face=edit:AddTriangle(vertex(a),vertex(b),vertex(c))
		edit:SetFaceColors(face,{colors[a],colors[b],colors[c]})
	end
	-- The second toe of the right foot. It is the only thing about them that moves.
	local toe={}
	for i,id in vertices do
		local p=data.position[i]
		if p.X>.525 and p.X<.62 and p.Y<.2 and p.Z< -.47 then toe[id]=p end
	end
	local part=game:GetService("AssetService"):CreateMeshPartAsync(Content.fromObject(edit))
	dress(part)
	part.Name="Shelf"
	part.Color,part.Material,part.Reflectance=RGB(255,255,255),Enum.Material.SmoothPlastic,.03
	return part,(low+high)/2,high-low,toe
end
-- Saved with the place: the same feet in one piece, with a bone in that toe.
local function saved()
	local fine,feet=pcall(function() return game:GetService("ReplicatedStorage").Blackout.Profiles:FindFirstChild("ShelfFeet") end)
	if not fine or not feet then return nil end
	local centre,size=feet:GetAttribute("Center"),feet:GetAttribute("Whole")
	if typeof(centre)~="Vector3" or typeof(size)~="Vector3" or not feet:FindFirstChild("Toe") or not feet:FindFirstChild("Feet") then return nil end
	local part=feet:Clone()
	dress(part)
	part.Name="Shelf"
	return part,centre,size
end
-- Up off the floor and down again, twice, the second time not so far.
local function lift(t)
	for _,row in {{.5,.42,.46},{1.25,.3,.26}} do
		local x=(t-row[1])/row[2]
		if x>0 and x<1 then return row[3]*math.sin(x*math.pi) end
	end
	return 0
end
local JOINT=V(.575,.07,-.47)
local function curl(view,row,t)
	local a=lift(t)
	if a==(view.curled or 0) then return end
	view.curled=a
	local bone=view.feet==view.mesh and view.mesh:FindFirstChild("Toe")
	if bone then bone.Transform=A(a,0,0) return end
	if view.feet==view.mesh then
		pcall(function()
			for id,p in view.toe do view.edit:SetPosition(id,(C(JOINT)*A(a,0,0)*C(-JOINT))*p) end
		end)
	elseif view.feet:FindFirstChild("Toe") then
		local k=row.scale
		view.feet.Toe.CFrame=row.pose*C(JOINT*k)*A(a,0,0)*C(-JOINT*k)*C(view.feet.Toe:GetAttribute("At"))
	end
end

-- Same toe tips as tools/husk/anatomy.py, for devices without editable meshes.
local function plainFeet(frame,k)
	local group=Instance.new("Model")
	group.Name="Shelf"
	local function limb(x,y,z,w,h,d)
		return piece(group,V(w,h,d)*k,frame*C(x*k,y*k,z*k),RGB(22,18,15),true)
	end
	for _,s in {-1,1} do
		limb(.62*s,.49,.21,.32,.88,.37)
		limb(.62*s,.19,.07,.39,.37,.79)
		limb(.64*s,.13,-.32,.52,.25,.61)
		for i,tip in {{.475,.70},{.575,.80},{.665,.78},{.755,.70},{.835,.60}} do
			local toe=limb(s*tip[1],.07,-tip[2]+.103,.104,.135,.395)
			if s==1 and i==2 then
				toe.Name="Toe"
				toe:SetAttribute("At",V(tip[1],.07,-tip[2]+.103)*k)
			end
		end
	end
	group.Parent=workspace
	return group
end

local function clear(view)
	if view.feet then
		if view.feet==view.mesh then view.feet.Parent=nil else view.feet:Destroy() end
		view.feet=nil
	end
end
local function release(view)
	clear(view)
	if view.mesh then
		view.mesh:Destroy()
		if view.edit then view.edit:Destroy() end
	end
	view.mesh,view.edit,view.request,view.toe=nil,nil,nil,nil
end
local function reset(view)
	release(view)
	if view.seen then view.finished=view.id end
	if view.rail then view.rail:Destroy() end
	if view.shelf then view.shelf:Destroy() end
	view.shelf,view.filled,view.bar=nil,nil,nil
	view.rail,view.source,view.extra,view.wet=nil,nil,nil,nil
	view.fifth,view.still,view.filledIn=nil,nil,nil
	view.id,view.seen,view.over,view.up=nil,nil,nil,nil
end

local function prepare(view)
	if view.request then return end
	local request={}
	view.request=request
	view.mesh,view.centre,view.size=saved()
	if view.mesh then return end
	-- Without the pack keep the plain feet, where the toe can still move.
	local data=if typeof(script.Parent)=="Instance" then script.Parent:FindFirstChild("HuskData1") else script.Parent.HuskData1
	if not data then return end
	task.spawn(function()
		local ok,edit=pcall(function() return game:GetService("AssetService"):CreateEditableMesh() end)
		if not ok or not edit then return end
		local made,part,centre,size,toe=pcall(sculpture,edit)
		if not made or view.request~=request then
			if made then part:Destroy() end
			edit:Destroy()
			return
		end
		view.mesh,view.centre,view.size,view.edit,view.toe=part,centre,size,edit,toe
	end)
end

local LINGERS=1.5
local function glimpse(view,ctx,s,me,row,camera)
	if not row or row.kind~="Shelf" or not row.pose or not row.scale or not row.drawer
		or ctx.threat and ctx.threat.mode=="Chase" then return false end
	local age=ctx.now()-row.at
	if age<0 or age>=row.seconds then return false end
	local lead=s.crew[tostring(row.slot)]
	if not lead or lead.room~="L01" or not lead.connected or lead.rejoining or lead.life~="Up" then return false end
	-- Let go of half way, there was nothing. Out, it is there for as long as the server
	-- says so, which is as long as they stand at it.
	local drawer=ctx.world.Handles:FindFirstChild(row.drawer)
	local pulling=lead.hold and lead.hold.haul and lead.hold.id==row.drawer
	local pocket=string.match(row.drawer,"^Pocket(%d)$")
	local felt=pocket and s.night.signed and string.find(s.night.signed.felt or "",pocket,1,true)
	if not pulling and not felt and not (drawer and drawer:GetAttribute("Searched")) then return false end
	if row.id==view.finished then return false end
	if row.id~=view.id then view.id,view.seen,view.over,view.up=row.id,nil,false,nil end
	if view.over then return false end
	local eye=camera.CFrame
	local localPoint=eye:PointToObjectSpace(row.pose.Position)
	local screen=camera.ViewportSize
	local height=-localPoint.Z*math.tan(math.rad(camera.FieldOfView/2))
	local far=localPoint.Magnitude
	-- Along the rail they are only an arm further off than the pocket.
	local close=if pocket then 3.4 else 5
	local towards=far>close and math.abs(localPoint.Y)<height
		and math.abs(localPoint.X)<height*screen.X/math.max(1,screen.Y)
	local now=ctx.now()
	if towards then view.seen=view.seen or now end
	-- They are there while a head is down in a drawer. Whoever comes up from it and sees them
	-- has a second and a half, and somebody who looks away does not find them again.
	if not pulling and view.seen then view.up=view.up or now end
	local gone=view.up and now-view.up>=LINGERS or age>=row.seconds-.2
	if gone or far<=close or view.seen and not towards and now-view.seen>.3 then
		view.over=true
		-- Nobody sees them go. It is the light that goes.
		if towards and ctx.torch and ctx.torch.cut then ctx.torch:cut(if ctx.settings and ctx.settings.reduced then .5 else .25) end
		return false
	end
	if not view.feet then
		if view.mesh then
			view.mesh.Color=RGB(32,27,23)
			view.mesh.Size=view.size*row.scale
			view.mesh.CFrame=row.pose*C(view.centre*row.scale)
			local bone=view.mesh:FindFirstChild("Toe")
			if bone then bone.CFrame=C((JOINT-view.centre)*row.scale) end
			view.mesh.Parent=workspace
			view.feet=view.mesh
		else
			view.feet=plainFeet(row.pose,row.scale)
		end
	end
	if view.seen and not (ctx.settings and ctx.settings.reduced) then curl(view,row,now-view.seen) end
	-- One wet toe on iron, a second in. Whoever hears it looks where it was.
	if age>=1 and view.tapped~=row.id then
		view.tapped=row.id
		local mix=ctx.audio and ctx.audio.mix
		if not (mix and mix.record and mix:record("b_step_wet",row.pose.Position,17,.2,.86,1,nil,.3)) and ctx.dread and ctx.dread.foley then
			ctx.dread:foley("SlapWet",row.pose.Position,.2,.7)
		end
	end
	return true
end

-- For whoever makes the piece that is saved.
Room.sculpture=sculpture
function Room.new(ctx)
	local view={}
	function view:step()
		local s,me,camera=ctx.state,ctx.me,workspace.CurrentCamera
		if self.dead then return end
		passing(self,ctx,s,me,camera)
		if not s or s.phase~="Active" or not s.night or not me or not me.connected or me.life~="Up"
			or me.room~="L01" or me.rejoining or me.hide or s.paused or ctx.intro or ctx.stale or ctx.watching
			or ctx.modal or ctx.biteCamera or ctx.veil and (ctx.veil.alpha or 0)>.1
			or not camera or ctx.roomLight and not ctx.roomLight.on then
			reset(self)
			return
		end
		if self.epoch~=s.epoch or self.session~=me.session then
			reset(self)
			if self.epoch~=s.epoch then self.finished=nil end
			self.epoch,self.session=s.epoch,me.session
		end
		local night=s.night
		local row=night.rooms and night.rooms.L01
		local extra=row and row.extra==true or false
		local filled=extra and (row.saved=="feet" or night.act>1)
		if self.filled~=filled then
			if self.shelf then self.shelf:Destroy() end
			self.shelf=shoeShelf(filled)
			self.filled=filled
		end
		local skins=workspace:FindFirstChild("Skins_L01")
		local bar=skins and skins:FindFirstChild("ShiftRail")
		local source=bar and skins:FindFirstChild("ShiftHollis")
		if self.source~=source or self.extra~=extra or self.bar~=bar then
			if self.rail then self.rail:Destroy() self.rail=nil end
			self.source,self.extra,self.bar=source,extra,bar
			self.wet=nil
			if not bar or extra then
				self.rail,self.wet,self.hook=suits(extra,source,bar)
				self.fifth=if extra then table.clone(self.wet) else nil
				self.hung=ctx.now()
				self.filledIn=nil
			end
		end
		if extra and self.wet then
			local age=ctx.now()-self.hung
			local tilt=if ctx.settings.reduced or age>=10 then 0 else .085*math.sin(age*3)*math.exp(-age*.42)
			local pose=self.hook*A(tilt,0,0)
			for p,offset in self.wet do p.CFrame=pose*offset end
			if age>=10 then self.wet,self.still=nil,self.wet end
		end
		if row and row.kind=="Shelf" and ctx.now()<row.at+row.seconds then
			prepare(self)
		elseif self.request then
			release(self)
		end
		if not glimpse(self,ctx,s,me,row,camera) then clear(self) end
	end
	function view:destroy()
		self.dead=true
		dismiss(self)
		unline(self)
		reset(self)
	end
	return view
end
return Room
