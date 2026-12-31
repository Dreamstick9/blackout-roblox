-- The return. A torn check caught on the lip, and two mess tables.
local Room={}
local V,C,A,RGB=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local M=Enum.Material
local west=C(-16.684,2.8,69.710)
local east=C(-3.016,2.8,69.528)
local lip=C(-18.115,5.452,52.236)*A(0,0,.055)
local paper,iron,cream=RGB(162,145,106),RGB(71,76,69),RGB(168,163,137)
local rusted,metal=M.CorrodedMetal,M.Metal
local dull,black,grease=RGB(44,42,37),RGB(23,24,21),RGB(38,37,31)

-- What burns here is the tube under the hood. Its light leaves the kitchen between the counter and
-- the shelf over it, through the laths, and lies on the floor in strips with the vane and the board
-- as two black wedges in it. What it throws back stays under the hood. The other lamp is the small
-- one on the laid table, further down.
Room.look={
	lead={at=V(-13.5,6.95,42.7),target=V(-14.5,1.2,62),color=RGB(226,140,66),range=48,angle=80,power=14,
		back=1.6,round=7.5,returnAt=V(-13.5,6.2,41.9),returnColor=RGB(226,132,62)},
	wide={{at=V(-14,10,56),color=RGB(226,150,86),range=42,power=.6}},
	haze=V(-13.5,5.5,50.5),
	dress={
		-- The numbered disc and the lines of the old floor.
		{"Interior/Cast index",hide=true},{"Interior/Route medallion",hide=true},{"Interior/Seal",hide=true},{"Interior/Flush cover",hide=true},
		{"Interior/Stud",hide=true},{"Interior/Expansion",hide=true},{"Interior/Upstand",tint=RGB(30,28,23)},
		-- The dial of the vane was painted over once. No pale disc behind the wheel, and no yellow over it.
		{"Scenery/CageNotes/Painted out",at=V(-17,3.46,51.97),tint=RGB(24,23,20),material=metal},
		{"Scenery/CageNotes/Scrawl",at=V(-17,1.69,51.69),tint=RGB(92,92,84),material=metal},
		{"Scenery/IndexReturn/Plate",says="RETURN",tint=RGB(84,64,34),material=metal},
		{"Scenery/IndexReturn/Bezel/Face",tint=RGB(40,39,34),material=metal},
		-- Three tins of peas, three of the five orders and the white rod they hung on.
		{"Canteen/TrayReturn/Tin",hide=true},{"Canteen/TrayReturn/Grip",hide=true},
		{"Canteen/TrayReturn/Cover",at=V(-13.16,7.63,48.24),hide=true},{"Canteen/TrayReturn/Cover",at=V(-14.16,7.86,48.24),hide=true},
		{"Canteen/TrayReturn/Cover",at=V(-15.16,7.63,48.24),hide=true},
		{"Canteen/TrayReturn/Check",says="TOAST",hide=true},{"Canteen/TrayReturn/Check",says="ROLL",hide=true},{"Canteen/TrayReturn/Check",says="PIE",hide=true},
		{"Canteen/TrayReturn/Clip",at=V(-19.28,6.82,49.39),hide=true},{"Canteen/TrayReturn/Clip",at=V(-20.08,6.82,49.39),hide=true},
		{"Canteen/TrayReturn/Clip",at=V(-23.93,6.82,49.39),hide=true},
		{"Canteen/TrayReturn/Check",tint=RGB(92,72,46)},
		{"Canteen/TrayReturn/Clip rail",tint=black,material=metal},{"Canteen/TrayReturn/Docket rail",tint=dull,material=metal},
		{"Canteen/TrayReturn/Clip",tint=dull,material=metal},{"Canteen/TrayReturn/Tissue",tint=RGB(94,84,62)},{"Canteen/TrayReturn/Tail",tint=RGB(84,72,50)},
		{"Canteen/TrayReturn/Diffuser",tint=RGB(34,35,31)},
		-- The time clock. Five men had a card here. Theirs are the only ones, further down.
		{"Canteen/Attendance/Time card",hide=true},{"Canteen/Attendance/Punch",hide=true},{"Canteen/Attendance/Divider",hide=true},{"Canteen/Attendance/Card",hide=true},
		{"Canteen/Attendance/Back",tint=RGB(42,30,22),material=M.Wood},{"Canteen/Attendance/Top",tint=dull,material=metal},{"Canteen/Attendance/Shelf",tint=dull,material=metal},
		{"Canteen/Attendance/Pockets",tint=RGB(26,26,23),material=metal},{"Canteen/Attendance/Slot",tint=RGB(50,49,42),material=metal},
		{"Canteen/Attendance/Clock",tint=RGB(40,28,20),material=M.Wood},{"Canteen/Attendance/Bezel",tint=RGB(74,56,31),material=metal},
		{"Canteen/Attendance/Face",tint=RGB(88,80,58)},{"Canteen/Attendance/Tick",tint=RGB(20,19,16)},{"Canteen/Attendance/Hand",tint=RGB(20,19,16)},
		{"Canteen/Attendance/Guide",tint=dull,material=metal},{"Canteen/Attendance/Lever",tint=RGB(92,90,80),material=metal},{"Canteen/Attendance/Grip",tint=RGB(52,26,19)},
		-- What still stands plain on the tables, on the bench and by the radiator.
		{"Canteen/Formica/Pages",tint=RGB(104,95,72)},{"Canteen/Formica/Board",tint=RGB(44,36,25)},{"Canteen/Formica/Binding",tint=RGB(58,45,30)},
		{"Canteen/Formica/Rule",tint=RGB(74,40,28)},{"Canteen/Formica/Line",tint=RGB(62,60,50)},{"Canteen/Formica/Margin",tint=RGB(74,40,28)},
		{"Canteen/Formica/Tin",tint=RGB(62,61,53),material=metal},{"Canteen/Formica/Tissue",tint=RGB(108,100,78)},{"Canteen/Formica/Cap",tint=dull,material=metal},
		{"Canteen/Formica/Cruet",at=V(-3.05,2.95,69.78),tint=RGB(48,36,25)},{"Canteen/Formica/Cruet",tint=RGB(96,90,72)},
		{"Top",tint=RGB(56,56,49),material=metal},{"Kick",tint=black},
		{"Canteen/Heating/Riser",tint=dull,material=rusted},{"Canteen/Heating/Valve",tint=RGB(70,53,32),material=metal},{"Canteen/Heating/Tail",tint=RGB(70,53,32),material=metal},
		{"Canteen/Heating/Union",tint=dull,material=metal},{"Canteen/Heating/Saddle",tint=dull,material=metal},{"Canteen/Heating/Collar",tint=dull,material=metal},
		{"Scenery/DrawerCanteen/Plate",dim=.4},
		-- The long window. A dirty strip of sky with black bars in it.
		{"Interior/Mullion",tint=black,material=metal},{"Interior/Transom",tint=black,material=metal},{"Interior/Louvre",tint=RGB(28,29,26),material=metal},
		{"Interior/Side",tint=RGB(20,21,19)},{"Interior/Flashing",tint=RGB(26,26,23)},{"Interior/Coping",tint=RGB(40,38,32)},
		{"Interior/Cable drop",tint=black},{"Interior/Coupling",tint=black},{"Interior/Well",tint=RGB(12,14,13)},
		-- Overhead the fat of years. Nothing up there is paler than the walls.
		{"Interior/Web",tint=dull,material=rusted},{"Interior/Flange",tint=dull,material=rusted},{"Interior/Socket",tint=dull,material=rusted},
		{"Interior/Top course",tint=RGB(34,32,26)},{"Interior/Lap",tint=RGB(28,28,24)},{"Interior/Wireway",tint=RGB(38,38,33)},
		{"Interior/Border",tint=RGB(40,33,26)},{"Interior/Crash strip",tint=RGB(38,37,32)},{"Interior/Bulkhead shoe",tint=dull,material=metal},
		{"Interior/Reveal",tint=RGB(46,44,38),material=metal},{"Interior/Weather seal",tint=RGB(32,31,27)},
	},
}

local function part(parent,name,size,frame,color,material)
	local p=Instance.new("Part")
	p.Name,p.Size,p.CFrame=name,size,frame
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	p.Color,p.Material=color,material or M.SmoothPlastic
	p.Parent=parent
	return p
end

local function group(parent,name)
	local f=Instance.new("Folder")
	f.Name,f.Parent=name,parent
	return f
end

-- The hood is the same on the bare selector and under the fitted skin.
-- Stay outside the reading lamp, the legend and both of CageView's ties.
local function checkSlip(parent)
	local slip=group(parent,"Order")
	part(slip,"Clip",V(.227,.076,.042),lip,iron,M.Metal)
	local folds={}
	for i=1,3 do
		folds[i]=part(slip,"Paper",V(.16-.006*i,.206,.012),lip,RGB(159-6*i,146-5*i,113-5*i))
	end
	return folds
end

-- WorksSound uses this same clock, including the still part of the cycle.
-- No estimate from the wheel position or the time of a cue.
local function pressure(ctx,night)
	if not night.facts.vane or ctx.me.breath or ctx.localBreath then return 0 end
	local body=ctx.world:FindFirstChild("Crawler")
	local root=body and body:FindFirstChild("Root")
	if not root or root:GetAttribute("Mode")~="Caged" then return 0 end
	local start,out=root:GetAttribute("Breath"),root:GetAttribute("Out")
	local dread=ctx.dread
	if not start or not out or not dread or not dread.breath then return 0 end
	local now=if start>1e6 then workspace:GetServerTimeNow() else ctx.now()
	local side,age,length=dread.breath(now-start,root:GetAttribute("Cycle"),out)
	if side~="In" and side~="Out" then return 0 end
	return (if side=="In" then -.42 else 1)*math.sin(math.pi*age/length)
end

local function air(self,ctx,night,eye)
	local active=night.act==4 and (eye-lip.Position).Magnitude<18
	local held=active and night.cage and night.cage.phase=="Held"
	if active and not night.facts.vane and ctx.dread and ctx.dread.hush then
		if held or ctx.me.hold and ctx.me.hold.id=="Return" then ctx.dread:hush(1.5) end
	end
	if not active or ctx.settings.reduced then
		if self.folds then self.folds[1].Parent:Destroy() end
		self.folds,self.bend=nil,nil
		return
	end
	if not self.folds then self.folds=checkSlip(self.folder) end
	local bend=pressure(ctx,night)
	if bend==self.bend then return end
	self.bend=bend
	local joint=lip*C(0,-.025,0)
	for i,fold in self.folds do
		local frame=joint*A(-(.105+.065*i+.218*i*bend),0,0)
		fold.CFrame=frame*C(0,-.102,0)
		joint=frame*C(0,-.204,0)
	end
end

local function tape(parent,at,name,width)
	-- A front face folded flat, read from the chair (+Z).
	local strip=part(parent,"Tape",V(width,.185,.014),at*A(-math.pi/2,0,0)*A(0,math.pi,0),paper)
	local gui=Instance.new("SurfaceGui")
	gui.Face,gui.Active=Enum.NormalId.Front,false
	gui.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize=Vector2.new(480,math.round(480*.185/width))
	gui.AlwaysOnTop,gui.LightInfluence,gui.MaxDistance=false,1,24
	local ink=Instance.new("TextLabel")
	ink.BackgroundTransparency,ink.Size=1,UDim2.fromScale(1,1)
	ink.Font,ink.TextColor3=Enum.Font.SpecialElite,RGB(36,32,26)
	ink.TextScaled,ink.RichText,ink.Text=true,false,name
	ink.Parent,gui.Parent=gui,strip
end

local function disc(parent,at,radius,depth,color)
	local p=part(parent,"China",V(depth,radius*2,radius*2),at*A(0,0,math.pi/2),color)
	p.Shape=Enum.PartType.Cylinder
	return p
end

local function plate(parent,at,r)
	disc(parent,at*C(0,.032,0),r*.78,.06,RGB(115,109,88))
	disc(parent,at*C(0,.078,0),r,.048,cream)
	disc(parent,at*C(0,.105,0),r*.91,.012,RGB(56,76,66))
	disc(parent,at*C(0,.114,0),r*.84,.014,RGB(147,141,118))
end

local function spoon(parent,at)
	part(parent,"Spoon",V(.05,.028,.53),at*C(0,.021,0),iron,M.Metal)
	part(parent,"Bowl",V(.119,.038,.175),at*C(0,.032,-.282),RGB(113,119,105),M.Metal)
end

-- FivePlaces already bears four names. Its fifth piece of tape was left bare.
local function shift(parent,skinned)
	local f=group(parent,"First sitting")
	local endPlace=west*C(2.58,0,0)*A(0,math.pi/2,0)
	tape(f,endPlace*C(0,if skinned then .041 else .011,if skinned then .493 else .59),"MARSH",1.03)
	if skinned then return f end
	plate(f,endPlace,.471)
	for i,name in {"DEE","HOLLIS","REYES","PIKE"} do
		local x=if i%2==1 then -1.76 else 1.76
		local z=if i<3 then -.77 else .71
		local place=west*C(x,0,z)*A(0,if i<3 then math.pi else 0,0)
		plate(f,place,.48)
		spoon(f,place*C(-.58,0,0))
		tape(f,place*C(0,.011,.61),name,1.03)
		if name=="REYES" then
			for j=1,9 do
				local size=.092+.022*(j%3)
				local here=place*A(0,j*2.4,0)*C(.067*math.sqrt(j),.133,0)
				local food=part(f,"Supper",V(size*1.7,size,size*1.4),here,RGB(34,30,19))
				food.Shape=Enum.PartType.Ball
			end
		end
	end
	return f
end

-- Leave the pencil and the ledger exactly where they are. The first
-- place uses the tray which has been there since the beginning.
local function second(parent,saved,crew)
	local f=group(parent,"Second sitting")
	for i=1,#saved do
		local seat=saved:sub(i,i)
		local q=crew and crew[seat]
		local name=if q and q.name and q.name~="" then q.name else "No. "..seat
		if i==1 then
			tape(f,east*C(-2.25,.013,1.47),name,1.26)
		elseif i==4 then
			plate(f,east*C(.54,0,.917),.408)
			spoon(f,east*C(-.11,0,1.019))
			tape(f,east*C(.31,.013,1.452),name,1.29)
		else
			local at=east*C(if i==2 then 2.05 else -2.26,0,-.836)*A(0,math.pi,0)
			plate(f,at,.467)
			spoon(f,at*C(-.59,0,0))
			tape(f,at*C(0,.013,.602),name,1.28)
		end
	end
	return f
end

local function tables(ctx)
	local scene=ctx.world:FindFirstChild("Scenery")
	local room=scene and scene:FindFirstChild("L04")
	local mess=room and room:FindFirstChild("Canteen")
	if not mess then return end
	local first,last
	for _,item in mess:GetChildren() do
		if item.Name~="Formica" then continue end
		local top=item:FindFirstChild("Laminate")
		if not top then continue end
		if (top.CFrame.Position-west.Position).Magnitude<.1 then first=item end
		if (top.CFrame.Position-east.Position).Magnitude<.1 then last=item end
	end
	return first,last
end

local function restore(self)
	for p,value in self.covered do
		if p.Parent then p.Transparency=value end
	end
	table.clear(self.covered)
end

local function supply(self,ctx,night,camera)
	local first,last=tables(ctx)
	local skins=workspace:FindFirstChild("Skins_L04")
	local fitted=skins and skins:FindFirstChild("FivePlaces")
	if self.first~=first or self.fitted~=fitted then
		restore(self)
		if self.old then self.old:Destroy() end
		self.first,self.fitted,self.old=first,fitted,nil
		if first then
			if not fitted then
				-- Replace just the loose lunch. ModelSkins owns LocalTransparencyModifier.
				for _,p in first:GetChildren() do
					if p:IsA("BasePart") and p.CFrame.Y>2.8 and math.abs(p.CFrame.X-west.X)>.65 then
						self.covered[p]=p.Transparency
						p.Transparency=1
					end
				end
			end
			self.old=shift(self.folder,fitted~=nil)
		end
	end
	local row=night.rooms and night.rooms.L04
	-- From the act of the cage on. It is laid while somebody has the red wheel in front of them.
	local saved=night.act>=4 and row and row.saved
	if not last or not saved then saved=nil end
	-- A returned player finds the table already laid. If they were here
	-- for it, wait until the whole tabletop is behind their eyes.
	local watching=self.last and last and not self.saved
	self.last=last
	if saved and watching then
		local look=camera.LookVector
		local extent=3.73*math.abs(look.X)+1.6*math.abs(look.Z)+.2*math.abs(look.Y)
		if look:Dot(east.Position-camera.Position)+extent>=0 then return end
	end
	if saved~=self.saved then
		if self.new then self.new:Destroy() end
		self.saved=saved
		self.new=if saved then second(self.folder,saved,ctx.state.crew) else nil
	end
end

-- Marsh's table. A foreman's hand lamp stands on it, cold, and his own chair lies in the way to it.
-- From the act of the cage on the lamp burns and the chair is at the head. When the other table is
-- laid and the vane is home the lamp has gone there. None of it changes while somebody looks, and one sees it from the
-- ramp of Medical, so it does not wait until a player is in the room.
-- The flame stays below the backs of the chairs. Only so do they throw their shadows on the tiles, and
-- whoever is at the wheel throws his own on the hood in front of him.
local SEEN,FLAME,LAMP=80,V(0,.45,0),2.4
local stands={West=C(-15.65,2.8,69.71)*A(0,.5,0),East=C(-2.12,2.8,69.02)*A(0,-.8,0)}
local head,lying=C(-11.75,0,69.71)*A(0,-math.pi/2,0),V(-12,0,64)
local tin,soot,wick=RGB(66,61,49),RGB(24,22,18),RGB(255,184,96)

local function round(parent,name,at,wide,high,color,material)
	local p=part(parent,name,V(high,wide,wide),at*A(0,0,math.pi/2),color,material)
	p.Shape=Enum.PartType.Cylinder
	return p
end

local function lampAt(self,where,burns)
	if self.lamp then self.lamp.group:Destroy() end
	self.lamp=nil
	if not where then return end
	local at=stands[where]
	local f=group(self.supper,"Hand lamp")
	round(f,"Base",at*C(0,.03,0),.46,.06,soot,metal).CastShadow=true
	round(f,"Tank",at*C(0,.15,0),.40,.20,tin,metal).CastShadow=true
	round(f,"Shoulder",at*C(0,.27,0),.27,.05,tin,metal)
	round(f,"Collar",at*C(0,.325,0),.17,.08,RGB(104,78,42),metal)
	round(f,"Filler",at*C(.12,.27,.08),.07,.08,RGB(104,78,42),metal)
	part(f,"Key",V(.13,.05,.02),at*C(.14,.33,0),RGB(104,78,42),metal)
	-- The wire one carries it by, bent and black on the side of the smoke.
	for _,row in {{-.29,.93,-.35,.20},{0,1.02,math.pi/2,.52},{.29,.93,.35,.20}} do
		round(f,"Wire",at*C(row[1],row[2],0)*A(0,0,row[3]),.03,row[4],soot,metal)
	end
	local glass=round(f,"Chimney",at*C(0,.56,0),.19,.40,RGB(196,178,134),M.Glass)
	glass.Transparency=.72
	local smoke=round(f,"Smoke",at*C(0,.725,0),.194,.075,soot)
	smoke.Transparency=.3
	-- A bell of tin over the smoke. What is right over the table stays black.
	round(f,"Bell",at*C(0,.86,0),.60,.035,soot,metal).CastShadow=true
	round(f,"Bell rise",at*C(0,.90,0),.22,.06,soot,metal)
	for _,side in {-1,1} do part(f,"Stay",V(.025,.60,.025),at*C(.205*side,.57,0)*A(0,0,-.05*side),soot,metal) end
	local lamp={group=f,at=at,where=where}
	if burns then
		-- From the far door the flame is as small as a pin. What one sees there is the glass.
		lamp.halo=round(f,"Halo",at*C(0,.52,0),.13,.26,RGB(255,142,58),M.Neon)
		lamp.halo.Transparency=.5
		local flame=part(f,"Flame",V(.09,.19,.09),at*C(FLAME),wick,M.Neon)
		flame.Shape=Enum.PartType.Ball
		local light=Instance.new("PointLight")
		light.Color,light.Range,light.Brightness,light.Shadows=RGB(255,158,74),30,0,true
		-- One of the four lamps that may throw shadows. LightKit asks when it arrives.
		light:SetAttribute("RoomPriority",30)
		light.Parent=flame
		lamp.flame,lamp.light=flame,light
	end
	self.lamp=lamp
end

local function near(folder,name,at)
	for _,model in folder:GetChildren() do
		if model.Name==name and model:IsA("Model") and (model:GetPivot().Position-at).Magnitude<.2 then return model end
	end
end

-- A copy of a skin that was made before its finish was ready gets it like the others.
local folder=script.Parent
local module=typeof(folder)=="Instance" and folder:FindFirstChild("ClimbSurface")
local Surface=module and require(module)

-- The chair at the head is one of the eight, the one on the floor is a skin of its own.
local function chairAt(self,up)
	local skins=workspace:FindFirstChild("Skins_L04")
	local floor=skins and near(skins,"MessFallen",lying)
	for p,alpha in self.laid do
		if not up or not p.Parent then
			if p.Parent then p.LocalTransparencyModifier=alpha end
			self.laid[p]=nil
		end
	end
	if not up then
		if self.chair then
			for _,p in if Surface then self.chair:GetChildren() else {} do Surface.undress(p) end
			self.chair:Destroy()
		end
		self.chair=nil
		return
	end
	for _,p in if floor then floor:GetChildren() else {} do
		if p:IsA("BasePart") and not self.laid[p] then
			self.laid[p]=p.LocalTransparencyModifier
			p.LocalTransparencyModifier=1
		end
	end
	if self.chair then return end
	local other=skins and skins:FindFirstChild("MessUpright")
	if not other then return end
	local chair=other:Clone()
	chair.Name="His chair"
	for _,p in chair:GetDescendants() do
		if p:IsA("BasePart") then
			p.CastShadow,p.LocalTransparencyModifier=true,0
			if Surface then Surface.dress(p) end
		end
	end
	chair:PivotTo(head)
	chair.Parent=self.supper
	self.chair=chair
end

-- Two men went home. One card has been stamped once.
local function cards(parent)
	for i,name in {"DEE","HOLLIS","REYES","PIKE","MARSH"} do
		local card=part(parent,"Card of "..name,V(.74,.60,.03),C(-33.46,5.60,49.74+(i-1)*.87)*A(0,-math.pi/2,0),RGB(118,106,76))
		local gui=Instance.new("SurfaceGui")
		gui.Face,gui.Active=Enum.NormalId.Front,false
		gui.SizingMode,gui.CanvasSize=Enum.SurfaceGuiSizingMode.FixedSize,Vector2.new(222,180)
		gui.AlwaysOnTop,gui.LightInfluence,gui.MaxDistance=false,1,22
		for row,words in {name,"IN    6 02",if name=="MARSH" then "" else "OUT  "..({"5 58","6 01","5 57","6 04"})[i]} do
			local ink=Instance.new("TextLabel")
			ink.BackgroundTransparency,ink.Size,ink.Position=1,UDim2.fromScale(.86,if row==1 then .27 else .15),UDim2.fromScale(.07,if row==1 then .05 else .19+.15*row)
			ink.Font,ink.TextColor3=Enum.Font.SpecialElite,if row==1 then RGB(32,28,22) else RGB(74,34,30)
			ink.TextScaled,ink.TextXAlignment,ink.Text=true,Enum.TextXAlignment.Left,words
			ink.Parent=gui
		end
		gui.Parent=card
	end
end

local function hidden(camera,at,half)
	local look=camera.LookVector
	return look:Dot(at-camera.Position)+half.X*math.abs(look.X)+half.Y*math.abs(look.Y)+half.Z*math.abs(look.Z)<0
end

local function supperEnd(self)
	chairAt(self,false)
	if self.supper then self.supper:Destroy() end
	self.supper,self.lamp,self.laidFor,self.supperEpoch,self.supperAt=nil,nil,nil,nil,nil
end

local function supper(self,ctx,s,now)
	local night,camera=s and s.night,workspace.CurrentCamera
	local eye=camera and camera.CFrame
	if not night or s.phase~="Active" or ctx.climb and ctx.climb.on or not eye or (eye.Position-head.Position).Magnitude>SEEN then
		if self.supper then supperEnd(self) end
		return
	end
	if self.supper and self.supperEpoch~=s.epoch then supperEnd(self) end
	if not self.supper then
		self.supper=group(workspace,"Laid table")
		self.supperEpoch=s.epoch
		cards(self.supper)
	end
	if not self.supperAt or now>=self.supperAt then
		self.supperAt=now+.2
		local row=night.rooms and night.rooms.L04
		local laid=row and row.saved and (night.act>4 or night.facts.vane)
		local want=if night.act<4 then "Cold" elseif laid then "East" else "West"
		local first=self.laidFor==nil
		if first or want~=self.laidFor and hidden(eye,V(-14.5,1.7,67.5),V(5,1.7,5)) and hidden(eye,V(-3,3,69.5),V(3.8,.6,2)) then
			self.laidFor=want
			lampAt(self,if want=="East" then "East" else "West",want~="Cold")
		end
		chairAt(self,self.laidFor~="Cold")
	end
	local lamp=self.lamp
	if not lamp or not lamp.light then return end
	-- It burns for itself, no wire goes to it. Once the vane is open it goes with his breath, and
	-- everything that stands on the table grows and shrinks on the walls.
	local breath=if ctx.me then pressure(ctx,night) else 0
	local calm=ctx.settings.reduced
	local k=1+.12*breath
	if not calm then k*=1+.05*math.noise(now*.8,4.1)+.03*math.noise(now*1.7,9.7) end
	local event=night.rate
	if event and event.room=="L04" and (event.kind=="Dip" or event.kind=="Sighting") then
		local age=now-event.at
		k*=1-(if calm then .65 else 1)*math.clamp(math.min(age/.44,1+(event.seconds-age)/.58),0,1)
	end
	local lean=if calm then 0 else .5*breath+.22*math.noise(now*.45,21.3)
	local high=math.max(.02,.19*(1+1.6*(k-1)))
	lamp.flame.Size=V(.09,high,.09)
	lamp.flame.CFrame=lamp.at*C(FLAME)*C(0,-.095,0)*A(0,0,lean)*C(0,high/2,0)
	lamp.flame.Transparency=if k<.06 then 1 else 0
	lamp.halo.Transparency=1-.5*math.clamp(k,0,1)
	lamp.light.Brightness=LAMP*k*(ctx.lights and ctx.lights.gain and ctx.lights.gain() or 1)
	lamp.light.Enabled=k>.02
end

local function clear(self)
	if self.folder then self.folder:Destroy() end
	restore(self)
	self.folder,self.old,self.new=nil,nil,nil
	self.saved,self.first,self.last,self.fitted=nil,nil,nil,nil
	self.folds,self.bend,self.nextCheck=nil,nil,nil
end

function Room.new(ctx)
	local view={covered={},laid={}}
	function view:destroy()
		clear(self)
		supperEnd(self)
	end
	function view:step()
		local s,me,camera=ctx.state,ctx.me,workspace.CurrentCamera
		supper(self,ctx,s,ctx.now())
		local night=s and s.night
		if not night or s.phase~="Active" or s.paused or not me or me.connected==false or me.life~="Up" or me.rejoining
			or me.room~="L04" or ctx.watching or ctx.intro or ctx.climb and ctx.climb.on or not camera then
			if self.folder then clear(self) end
			return
		end
		if self.epoch~=s.epoch then clear(self) self.epoch=s.epoch end
		if not self.folder then self.folder=group(workspace,"Cafeteria") end
		local now=ctx.now()
		if not self.nextCheck or now>=self.nextCheck then
			self.nextCheck=now+.2
			supply(self,ctx,night,camera.CFrame)
		end
		air(self,ctx,night,camera.CFrame.Position)
	end
	return view
end
return Room
