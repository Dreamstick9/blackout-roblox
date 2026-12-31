-- L09. Everything is in the same frame as the car overhead, from the sill in.
local Room={}
Room.__index=Room
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local RGB,M=Color3.fromRGB,Enum.Material
-- What is wet on the floor shines. What is wet on paper is ink, and dark.
local iron,brass,water,wetInk=RGB(53,58,53),RGB(145,110,62),RGB(155,175,171),RGB(16,22,21)
local bone=RGB(146,136,108)
local rust,coal=RGB(64,47,33),RGB(38,37,32)
local rusted=M.CorrodedMetal
local COURT=V(-104,28,25.1)

-- The lift is the only lamp of the bay. It burns under the hood on the back wall of the car and
-- comes out through the door as one sheet that is gone before the far wall. The chain of the
-- roof hatch hangs in front of it, and its shadow is the longest thing on the floor. What comes
-- back is the wash on that wall and the plate of the lift. It never leaves the car.
Room.look={
	lead={at=V(-115.2,21.3,4.9),target=V(-82,12.5,8),color=RGB(255,176,104),range=58,angle=62,power=18,
		back=14,round=13,returnAt=V(-111.5,19,2),returnColor=RGB(224,142,74)},
	-- The white tubes only say that the room is safe. They are no light of this picture.
	tube=.1,
	wide={{at=V(-84,22,2),color=RGB(235,160,100),range=46,power=.8}},
	haze=V(-97.5,16.5,2),
	dress={
		-- In the car. The white cards go. What was on them is stencilled below, or gone.
		{"Freight fittings/Plate",at=V(-116.54,19.49,2),hide=true},
		{"Freight fittings/Plate",at=V(-116.54,17.93,2),hide=true},
		{"Freight fittings/Plate",at=V(-116.67,18.92,2),tint=RGB(43,37,30),material=rusted},
		{"Freight fittings/Plate",at=V(-98.32,19.05,-6.62),hide=true},
		{"Freight fittings/Plate",at=V(-98.32,19.05,10.62),hide=true},
		{"Freight fittings/Walk",dim=.28},
		{"Freight fittings/Stand",hide=true},
		{"Freight fittings/Rebate",hide=true},
		{"Freight fittings/Mark",hide=true},
		{"Freight fittings/Stud",hide=true},
		{"Freight fittings/Heel mark",hide=true},
		-- The pale edges of what hangs and runs along the walls.
		{"Freight fittings/Baffle",tint=RGB(50,46,39)},
		{"Freight fittings/Cleat",tint=RGB(50,46,39)},
		{"Freight fittings/Hood",tint=RGB(50,47,40)},
		{"Freight fittings/Flange",tint=RGB(54,50,42)},
		{"Freight fittings/Belt",at=V(-108,15.72,-7.91),near=.4,tint=RGB(47,47,41)},
		{"Freight fittings/Belt",at=V(-108,15.72,11.91),near=.4,tint=RGB(47,47,41)},
		{"Scenery/Car/Marker",tint=RGB(50,40,28),material=rusted},
		{"Scenery/Car/Plate",at=V(-103.62,14.43,-5.4),dim=.6},
		{"Scenery/Car/Plate",at=V(-98.63,23.76,2),dim=.6},
		{"Scenery/Car/Plate",at=V(-99.37,23.76,2),dim=.6},
		{"Scenery/Car/RunStation/Notice",tint=RGB(56,50,38),material=rusted},
		-- The lift head, until it has its own.
		{"Freight fittings/Belt",at=V(-98.69,26.11,2),near=.6,tint=RGB(86,62,33),material=rusted},
		{"Headgear/Plate",dim=.5},
		{"Headgear/Tab",tint=coal},
		{"Freight fittings/Joist",tint=RGB(42,42,37)},
		{"Headgear/Shaft wall",tint=RGB(34,35,32)},
		{"Headgear/Crossbeam",tint=RGB(42,42,37)},
		{"Headgear/Web",tint=RGB(52,47,40),material=rusted},
		{"Headgear/Flange",tint=RGB(52,47,40),material=rusted},
		{"Headgear/Guide",tint=RGB(47,54,49)},
		-- The hoist.
		{"Chain hoist/Plate",at=V(-96.53,26.58,-10.27),hide=true},
		{"Chain hoist/Web",tint=RGB(88,60,30),material=rusted},
		{"Chain hoist/Flange",tint=RGB(80,55,30),material=rusted},
		{"Chain hoist/Travelling block/Guard",tint=RGB(82,58,31),material=rusted},
		{"Chain hoist/Travelling block/Axle",tint=coal},
		{"Chain hoist/Stop",tint=RGB(66,36,27),material=rusted},
		-- Freight. Numbers on the boards, no labels.
		{"Quarantine freight/Plate",hide=true},
		{"Quarantine freight/Webbing",tint=RGB(29,27,23)},
		{"Quarantine freight/Clasp",tint=rust},
		{"Quarantine freight/Seal",tint=rust},
		{"Quarantine freight/Return",tint=rust},
		{"Quarantine freight/Rolled edge",tint=RGB(54,51,43)},
		{"Quarantine freight/Porcelain",tint=RGB(54,51,43)},
		{"Quarantine freight/Catenary",tint=RGB(48,45,38)},
		-- Receiving.
		{"Receiving/Plate",at=V(-108.24,19.7,21.73),hide=true},
		{"Receiving/Stay",hide=true},
		{"Receiving/Plate",at=V(-102.65,16.62,19.22),dim=.5},
		{"Receiving/Plate",at=V(-104.58,16.62,19.25),dim=.5},
		{"Receiving/Plate",at=V(-106.51,16.62,19.28),dim=.5},
		-- Wet brick in the court. The lamp out there is cold, and red brick under it goes purple.
		{"Interior/Switch house/Face brick",tint=RGB(56,62,62)},
		{"Interior/Side",tint=RGB(38,42,42)},
		{"Receiving/Tape",tint=RGB(112,98,70)},
		{"Receiving/Apron",tint=RGB(31,35,31)},
		{"Receiving/Compartment",tint=RGB(31,35,31)},
		{"Receiving/Fold",tint=RGB(44,41,35)},
		{"Receiving/Lip",tint=RGB(44,41,35)},
		{"Receiving/Grip",tint=RGB(70,66,56)},
		{"Receiving/Hasp",tint=RGB(70,66,56)},
		{"Receiving/Console",tint=RGB(40,42,37)},
		{"Receiving/Rolled edge",tint=RGB(54,51,43)},
		{"Receiving/Gear tray",tint=RGB(30,29,25)},
		{"Receiving/Porcelain",tint=RGB(54,51,43)},
		-- The board of the dispatcher: two names on a bracket.
		{"Dispatch/Stem",hide=true},
		{"Dispatch/Head",hide=true},
		{"Dispatch/Backplate",hide=true},
		{"Dispatch/Spine",hide=true},
		{"Dispatch/Cap",hide=true},
		{"Dispatch/Glazed plate",tint=RGB(31,37,34),dim=.75},
		{"Dispatch/Cleat",tint=RGB(46,44,38)},
		{"Dispatch/Shade",tint=RGB(40,39,34)},
		{"Dispatch/Ear",tint=RGB(40,39,34)},
		-- Floor and doors.
		{"Interior/Cast index",hide=true},
		{"Interior/Flush cover",tint=RGB(30,28,24),material=rusted},
		{"Interior/Route medallion",tint=RGB(34,31,26),material=rusted},
		{"Interior/Expansion",tint=RGB(17,16,14),material=M.Concrete},
		{"Interior/Border",tint=RGB(41,42,38)},
		{"Interior/Threshold",tint=RGB(34,33,29)},
		-- The rafters are bare steel again, and nobody has ever washed them.
		{"Interior/Web",tint=RGB(44,42,36)},
		{"Interior/Flange",tint=RGB(44,42,36)},
		{"Interior/Socket",tint=RGB(44,42,36)},
		{"Interior/Lap",tint=RGB(30,29,25)},
	},
}
local function part(group,name,cf,size,color)
	local p=Instance.new("Part")
	p.Name,p.CFrame,p.Size,p.Color=name,cf,size,color
	p.Material=Enum.Material.Metal
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	p.Parent=group
	return p
end

local function line(parent,text,y,h,font,lean)
	local label=Instance.new("TextLabel")
	label.BackgroundTransparency=1
	label.Size,label.Position=UDim2.fromScale(.92,h),UDim2.fromScale(.04,y)
	label.TextColor3,label.TextScaled,label.Font=RGB(48,43,35),true,font or Enum.Font.Code
	label.Text,label.Rotation,label.Parent=text,lean or 0,parent
	return label
end

local function block(parent,x,y,w,h,color)
	local patch=Instance.new("Frame")
	patch.Position,patch.Size=UDim2.fromScale(x,y),UDim2.fromScale(w,h)
	patch.BorderSizePixel,patch.BackgroundColor3,patch.Parent=0,color,parent
	return patch
end

local function sheet(p,w,h,density,reach,face)
	local gui=Instance.new("SurfaceGui")
	gui.Face,gui.LightInfluence,gui.MaxDistance=face or Enum.NormalId.Front,1,reach
	gui.CanvasSize,gui.Parent=Vector2.new(w*density,h*density),p
	return gui
end

-- How much of something is left, in steps along it.
local function fade(parent,turn,list)
	local gradient=Instance.new("UIGradient")
	local keys={}
	for i,clear in list do table.insert(keys,NumberSequenceKeypoint.new((i-1)/(#list-1),clear)) end
	gradient.Transparency,gradient.Rotation,gradient.Parent=NumberSequence.new(keys),turn,parent
	return gradient
end

-- Paint through a cut plate, straight on the steel. The two bridges of the plate leave a gap in
-- every letter, and what has been touched and rained on since is thin.
local function stencil(self,name,at,w,h,text,left,color,face,reach)
	local p=part(self.group,name,at,V(w,h,.012),coal)
	if face==Enum.NormalId.Top then p.Size=V(w,.01,h) end
	p.Transparency=1
	local gui=sheet(p,w,h,70,reach or 70,face)
	for _,cut in {{0,.44},{.49,1}} do
		local half=block(gui,0,cut[1],1,cut[2]-cut[1],coal)
		half.BackgroundTransparency,half.ClipsDescendants=1,true
		local label=Instance.new("TextLabel")
		label.BackgroundTransparency=1
		label.Size=UDim2.fromScale(1,1/(cut[2]-cut[1]))
		label.Position=UDim2.fromScale(0,-cut[1]/(cut[2]-cut[1]))
		label.TextColor3,label.TextScaled,label.Font=color or bone,true,Enum.Font.RobotoCondensed
		label.Text,label.Parent=text,half
		fade(label,if cut[1]==0 then 14 else -9,left)
	end
	return p
end

local names={Marsh="PermanentMarker",Dee="SpecialElite",Hollis="PatrickHand",Reyes="IndieFlower",Pike="Bangers"}
local function paper(self,name,at,w,h)
	local p=part(self.group,name,at,V(w,h,.018),RGB(88,77,58))
	p.Material=Enum.Material.Cardboard
	local gui=sheet(p,w,h,180,24)
	local ids=self.ctx.shared and self.ctx.shared:FindFirstChild("PictureIds")
	local id=ids and require(ids)["blackout_"..name]
	local number=tonumber(if type(id)=="string" then id:match("^rbxassetid://(%d+)$") or id else id)
	if number and number>0 and number%1==0 then
		-- The picture brings its own torn edge.
		p.Transparency=1
		local image="rbxassetid://"..string.format("%.0f",number)
		local imageLabel=Instance.new("ImageLabel")
		imageLabel.Size,imageLabel.Image=UDim2.fromScale(1,1),image
		imageLabel.BackgroundTransparency,imageLabel.Parent=1,gui
		return p,gui
	end
	if name=="paper_rota" then
		-- Everybody has written himself in, on a strip that was pushed under the tape by hand.
		line(gui,"MERIDIAN    DAY SHIFT",.075,.062,Enum.Font.SpecialElite)
		block(gui,.05,.158,.9,.006,RGB(74,64,48))
		line(gui,"count again",.262,.05,Enum.Font[names.Marsh],-2.4).TextXAlignment=Enum.TextXAlignment.Right
		for i,row in {{"Marsh","foreman",-1.1},{"Dee","security",.7},{"Hollis","fitter",-2.1},
			{"Reyes","technician",1.5},{"Pike","labourer",-.6}} do
			local y=.18+(if i==1 then 0 else .02)+(i-1)*.142
			local strip=block(gui,.035+.012*(i%3),y,.86-.03*(i%2),.082,RGB(143-5*i,125-5*i,94-4*i))
			strip.Rotation=row[3]
			line(strip,row[1].."   "..row[2],.06,.88,Enum.Font[names[row[1]]]).TextXAlignment=Enum.TextXAlignment.Left
			if i>1 then
				-- The ticks of the last morning.
				block(gui,.885,y+.05,.031,.005,iron).Rotation=40
				block(gui,.918,y+.035,.07,.005,iron).Rotation=-49
			end
		end
		-- Brown from the top, where the pipe over it drips, and one thumb.
		local stain=block(gui,0,0,1,1,RGB(58,38,20))
		stain.BackgroundTransparency=.1
		fade(stain,84,{.3,.52,.8,.95,1,1,.9})
		local thumb=block(gui,.7,.8,.13,.115,RGB(45,33,22))
		thumb.BackgroundTransparency,thumb.Rotation=.72,24
		local round=Instance.new("UICorner")
		round.CornerRadius,round.Parent=UDim.new(.5,0),thumb
	else
		-- Somebody has taken the photograph of the five. Where it hung the paint is still clean.
		p.Transparency=1
		local clean=block(gui,.02,.03,.96,.94,RGB(104,106,88))
		clean.BackgroundTransparency=.45
		fade(clean,63,{.0,.2,.05,.35,.1,.3})
		for _,edge in {{.0,.0,1,.03},{0,.97,1,.03},{0,0,.02,1},{.98,0,.02,1}} do
			block(gui,edge[1],edge[2],edge[3],edge[4],RGB(26,23,18)).BackgroundTransparency=.55
		end
		for i=1,4 do
			local x,y=if i%2==0 then 1 else -1,if i>2 then 1 else -1
			local pin=part(self.group,"Pin",at*C(x*(w*.5-.07),y*(h*.5-.06),-.02),V(.062,.062,.062),brass)
			pin.Shape=Enum.PartType.Ball
		end
		-- One corner was left under its pin.
		local torn=part(self.group,"Torn",at*C(-w*.5+.13,h*.5-.12,-.008)*A(0,math.pi/2,0)*A(math.pi,0,.05),V(.01,.27,.24),RGB(121,108,82))
		torn.Shape,torn.Material=Enum.PartType.Wedge,Enum.Material.Cardboard
	end
	return p,gui
end

-- Inside face of the left gate pillar, opposite the spawn points.
local slate=C(-8.55,5.1,.37)*A(0,math.pi,0)
local function plaque(self)
	local wall=self.base*C(-9.74,5.05,3.12)*A(0,-math.pi/2,0)
	stencil(self,"Limit",wall*C(0,.75,0),3.3,.46,"TWENTY SECONDS",{.2,.05,.42,.12,.75,.3,.16},nil,nil,25)
	-- Set behind the fitted tally so the plain set has a writing surface too.
	part(self.group,"Slate",self.base*slate,V(2.68,2.6,.04),iron)
end

-- A length of hoist chain in the mouth of the car. It is always there, and hangs still.
local LINKS=16
local function hang(self,angle)
	local top=self.base*C(-5,11.8,1)*A(0,0,angle)
	for i,link in self.links do link.CFrame=top*C(0,-.24*i,0)*A(0,i*math.pi/2,0) end
end

-- What used to be printed on white cards.
local function signs(self)
	local base=self.base
	stencil(self,"Sign",base*C(0,6.99,17.53),7.2,1.5,"M R C   /   09",{.25,.02,.12,.5,.08,.3,.02,.62})
	stencil(self,"Rating",base*C(-.1,5.62,17.53),6.9,.62,"FOUR PERSONS     1 200 kg",{.3,.1,.55,.92,.45,.97,.6,.15,.4})
	stencil(self,"Number",base*C(-8.62,6.6,-.69),1.5,.9,"L 09",{.1,.4,.05,.6})
	stencil(self,"Number",base*C(8.62,6.6,-.69),1.7,.9,"4 MAX",{.5,.1,.3,.02,.7})
	stencil(self,"Load",base*C(-12.27,14.08,-2.47)*A(0,-math.pi/2,0),3.6,.5,"S W L   0.5 T",{.2,.7,.1,.35,.8,.2},RGB(30,28,24))
	-- On the boards of the two crates one can walk up to, in black.
	stencil(self,"Crate",base*C(-15.9,2.84,-.5)*A(0,-math.pi/2-.082,0),2.3,.95,"172",{.15,.5,.1,.65,.25},RGB(20,18,15),nil,40)
	stencil(self,"Crate",base*C(-17.82,3.06,13.3)*A(0,-math.pi/2,0),2.3,.95,"121",{.4,.1,.6,.2,.3},RGB(20,18,15),nil,40)
	-- Nobody stood anywhere else for years. Four pairs of soles, rubbed through to the steel,
	-- and what is left of the numbers behind them.
	for i=1,4 do
		local spot=base*C(if i%2==1 then -2.5 else 2.5,.1,if i<=2 then 5 else 10)
		for _,side in {-1,1} do
			local foot=spot*C(side*(.34+.03*(i%3)),0,.04*side*(i-2.5))*A(0,-side*(.1+.035*i),0)
			for _,sole in {{0,.41,.3,.4},{side*.02,-.18,.42,.66}} do
				local worn=part(self.group,"Sole",foot*C(sole[1],0,sole[2]),V(sole[3],.012,sole[4]),RGB(120,111,92))
				worn.Shape,worn.Transparency=Enum.PartType.Ball,.52+.05*(i%2)
			end
		end
		stencil(self,"Place",spot*C(0,.002,1.15),.6,.7,tostring(i),{.35,.75,.45,.9},nil,Enum.NormalId.Top,18)
	end
end
local function dress(self)
	plaque(self)
	self.links={}
	for i=1,LINKS do self.links[i]=part(self.group,"Link",C(),V(.19,.29,.07),iron) end
	hang(self,0)
	signs(self)
	local wall=self.base*C(9.73,6.25,3.75)*A(0,math.pi/2,0)
	local places=require(self.ctx.shared:WaitForChild("PicturePlaces"))
	for _,site in places.L09 do
		if site.id=="blackout_paper_rota" then
			local at=self.base*C(8.55,7.65,.38)*A(0,math.pi,0)
			local page,gui=paper(self,"paper_rota",at,site.width,site.height)
			local lamp=Instance.new("PointLight")
			lamp.Range,lamp.Brightness,lamp.Color,lamp.Parent=3,.52,RGB(255,212,142),page
			local ink=block(gui,.903,.867,.07,.013,wetInk)
			ink.Rotation,ink.ZIndex=-49,2
			block(gui,.91,.89,.009,.046,wetInk).ZIndex=2
		elseif site.gate then paper(self,site.id:sub(10),wall*site.gate,site.width,site.height) end
	end
	-- The lamp in the court outside. It lights the wet brick and the rain, and the bars of the
	-- window and the desk stand black against it. Nothing of it comes in.
	local court=part(self.group,"Court lamp",CFrame.lookAt(COURT,COURT+V(.55,-.62,.56)),V(.1,.1,.1),coal)
	court.Transparency=1
	local lamp=Instance.new("SpotLight")
	lamp.Face,lamp.Color,lamp.Range,lamp.Angle=Enum.NormalId.Front,RGB(126,166,205),14,160
	lamp.Shadows,lamp.Brightness,lamp.Parent=false,1.6,court
	self.court=lamp
end

local function tally(self,count)
	if count==self.count then
		if self.stroke then
			local progress=math.clamp((self.ctx.now()-self.started)/.8,.02,1)
			self.stroke.Size=V(self.size.X,self.size.Y*progress,self.size.Z)
			self.stroke.CFrame=self.finish*C(0,self.size.Y*(1-progress)/2,0)
			if progress==1 then self.stroke=nil end
		end
		return
	end
	self.stroke=nil
	self.count=count
	if self.chalk then self.chalk:Destroy() end
	local board=Instance.new("Folder")
	board.Name,board.Parent="Count",self.group
	self.chalk=board
	local home=self.base*slate*C(0,0,-.03)
	local density=math.max(1,math.ceil(math.sqrt(count/30)))
	local across=3*density
	for i=1,count do
		local five,n=(i-1)//5,(i-1)%5
		local x=-1.13+((five%across)*.84+(if n<4 then n else 1.5)*.18)/density
		local y=1.2-((five//across)+.5)*1.2/density
		local lean=(if n==4 then .64 else 0)+.08*math.sin(i*7.7)
		local cf=home*C(-x,y,if n==4 then -.014 else 0)*A(0,0,lean)
		local mark=part(board,"Chalk",cf,V(.054/density,(if n==4 then 1.18 else 1)/density,.014),RGB(204,197,154))
		if i==count and self.drawn~=count then
			self.drawn=count
			local dread=self.ctx.dread
			if dread and dread.foley then dread:foley("Grit",cf.Position,.47,.62) end
			if not self.ctx.settings.reduced then
				self.stroke,self.started,self.finish,self.size=mark,self.ctx.now(),cf,mark.Size
				mark.Size=V(mark.Size.X,.02,mark.Size.Z)
				mark.CFrame=cf*C(0,(self.size.Y-.02)/2,0)
			end
		end
	end
end

-- The car has a raised tread plate and a brass rebate. Split the print
-- across the step instead of laying a floating rectangle over the join.
local function prints(self,track,age,reduced)
	local nextPrint=(self.prints or 0)+1
	for i=nextPrint,#track//2 do
		local delay=i*.39
		if age<delay then break end
		self.prints=i
		self.wet=true
		local x,z=track[2*i-1],track[2*i]
		local side=if x<0 then -1 else 1
		local mix=self.ctx.audio and self.ctx.audio.mix
		if mix and age-delay<.25 then
			mix:record("b_step_wet",(self.base*C(x,.16,z)).Position,42,.29,1+.05*side,1)
		end
		local tilt=if i>=11 then 0 else side*(.06+.075*math.sin(4*i))
		local function stain(name,u,v,w,h)
			local depth=z+v*math.cos(tilt)-side*u*math.sin(tilt)
			local level=if math.abs(depth)<.26 then .109 elseif depth>0 then .094 else .008
			local cf=self.base*C(x,level,z)*A(0,tilt,0)*C(side*u,0,v)
			local p=part(self.group,name,cf,V(w,.01,h),water)
			p.Shape,p.Material=Enum.PartType.Ball,Enum.Material.SmoothPlastic
			p.Reflectance=.32
			p.Transparency=.25+(if name=="Arch" then .15 else 0)
		end
		stain("Heel",0,-.42,.36,.42)
		stain("Arch",.129,-.096,.107,.39)
		stain("Ball",0,.23,.526,.356)
		for toe=0,4 do
			stain("Toe",-.205+toe*.11,.55-.009*toe*toe,.13-.014*toe,.18-.019*toe)
		end
	end
end

-- Each bank has three leaves and a grip. Skins_L09 can stream in a
-- surface at a time. Keep the unskinned bars until their own model exists.
local function plain(self,grip)
	local model=Instance.new("Model")
	model.Name=if grip then "Grab" else "Gate"
	model.WorldPivot=C()
	if grip then
		part(model,"Brass",C(),V(.18,1.9,.18),brass)
		for _,y in {- .86,.86} do part(model,"Lug",C(0,y,-.33),V(.1,.12,.68),iron) end
	else
		for _,x in {-1.124,-.78,-.4,0,.4,.78,1.124} do part(model,"Bar",C(x,4.99,0),V(.071,9.74,.09),iron) end
		for _,y in {.24,3.9,9.72} do part(model,"Rail",C(0,y,0),V(2.36,.19,.12),iron) end
	end
	model.Parent=self.group
	return model
end

local function restore(self)
	for _,leaf in self.leaves do
		if leaf.skin and leaf.skin.Parent then leaf.skin:PivotTo(leaf.home) end
		if leaf.bars then leaf.bars:Destroy() end
	end
	table.clear(self.leaves)
end

local function bind(self,folder)
	restore(self)
	self.skins=folder
	local skins=if folder then folder:GetChildren() else {}
	for _,side in {-1,1} do
		for j=0,3 do
			local grip=j==3
			local from=if grip then 7.15 else 8.23+j*.073
			local to=if grip then .134 else 1.185+j*2.33
			local home=self.base*C(side*from,if grip then 3.9 else 0,if grip then .6 else -.07-j*.153)
			local name=if grip then "BayGateHandle" else "BayGate"
			local skin
			for _,model in skins do
				if model.Name==name and model:IsA("Model") and (model:GetPivot().Position-home.Position).Magnitude<.04 then
					skin=model
					break
				end
			end
			table.insert(self.leaves,{home=if skin then skin:GetPivot() else home,travel=side*(to-from),
				skin=skin,bars=if skin then nil else plain(self,grip)})
		end
	end
	self.amount=nil
end

local function gate(self,now)
	local h=self.ctx.world.Handles:FindFirstChild("BayGate")
	local from=self.ctx.haulView
	local row=h and from and from.rows and from.rows[h]
	local amount=math.clamp(if row then row.amount else h and h:GetAttribute("At") or 0,0,1)
	if now>=self.inspect then
		self.inspect=now+.24
		local folder=workspace:FindFirstChild("Skins_L09")
		local count=if folder then #folder:GetChildren() else 0
		local changed=not self.leaves[1] or folder~=self.skins or count~=self.loaded
		for _,leaf in self.leaves do
			if leaf.skin and leaf.skin.Parent~=folder then changed=true break end
		end
		if changed then
			bind(self,folder)
			self.loaded=count
		end
	end
	if self.amount==amount then return end
	self.amount=amount
	for _,leaf in self.leaves do
		local model=leaf.skin or leaf.bars
		if model.Parent then model:PivotTo(leaf.home*C(leaf.travel*amount,0,0)) end
	end
end

-- For as long as the motor runs by itself the chain swings and the lamps in the car are down.
local MOTOR,DIP=5,.38
local function hoist(self,age)
	if age<0 or age>=MOTOR then
		if self.lamps then
			-- Whoever has set one of them since then knows better.
			for lamp,value in self.lamps do
				if lamp.Parent and math.abs(lamp.Brightness-value*DIP)<1e-3 then lamp.Brightness=value end
			end
			self.lamps=nil
			hang(self,0)
		end
		return
	end
	if not self.lamps then
		self.lamps={}
		local scenery=self.ctx.world:FindFirstChild("Scenery")
		local car=scenery and scenery:FindFirstChild("Car")
		for _,lamp in (car and car:GetDescendants() or {}) do
			if lamp:IsA("SurfaceLight") and lamp.Parent.Name=="CeilingBar" then
				self.lamps[lamp]=lamp.Brightness
				lamp.Brightness*=DIP
			end
		end
	end
	-- It comes up from nothing and dies away, so that nothing jumps at either end.
	hang(self,if self.ctx.settings.reduced then 0 else .24*math.sin(age*5)*math.min(1,age/.6,(MOTOR-age)/1.2))
end

function Room.new(ctx)
	return setmetatable({ctx=ctx,leaves={}},Room)
end

function Room:destroy()
	hoist(self,-1)
	restore(self)
	self.stroke,self.links=nil,{}
	if self.group then self.group:Destroy() end
	self.group,self.chalk,self.skins,self.count,self.wet,self.prints,self.court=nil,nil,nil,nil,nil,nil,nil
end

function Room:step()
	local ctx=self.ctx
	local s,me=ctx.state,ctx.me
	local night=s and s.night
	local camera=workspace.CurrentCamera
	local live=night and s.phase=="Active" and not night.climb and not (ctx.climb and ctx.climb.on)
		and me and me.life=="Up" and me.room=="L09" and not me.rejoining
	if live and camera and self.group and (camera.CFrame.Position-(self.base*C(0,5,0)).Position).Magnitude>68 then live=false end
	if not live or self.epoch~=s.epoch then
		if self.group then self:destroy() end
		if not live then return end
	end
	if not self.group then
		local sill=ctx.world.Markers:FindFirstChild("CarSill")
		if not sill or camera and (camera.CFrame.Position-sill.CFrame.Position).Magnitude>68 then return end
		self.base=sill.CFrame*C(0,-5,0)
		self.group=Instance.new("Folder")
		self.group.Name,self.group.Parent="Bay",workspace
		self.epoch,self.inspect=s.epoch,0
		dress(self)
	end
	local now=ctx.now()
	gate(self,now)
	-- Weather. Only the last dark takes most of it, and the player's own setting for lamps.
	self.court.Brightness=1.6*(if ctx.bayDark then .3 else 1)*(ctx.lights and ctx.lights.gain() or 1)
	local bay=night.bay
	if not bay then return end
	tally(self,bay.deaths)
	local room=night.rooms and night.rooms.L09
	local motor=room and room.motor
	hoist(self,if motor then now-motor.at else -1)
	if bay.track then prints(self,bay.track,if motor then now-motor.at else math.huge,ctx.settings.reduced) end
end

return Room
