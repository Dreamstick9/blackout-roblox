--!nonstrict
-- The hub is a piece of steel. The reflection is a brushed band across
-- its face, with a thumb-wide patch of it interrupted by the real Root.
local Shine={}
Shine.__index=Shine
local V,C,A,RGB=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local clamp,abs=math.clamp,math.abs
local iron,ink=RGB(62,56,47),RGB(11,10,9)
-- The great ring, 4.5 across, on five arms bolted to the rim. The lamp on the engine bed
-- throws it almost eight studs wide on the wall. It turns between the flags and the pegs:
-- .19 behind the hub the flags begin, and they fall no further out than 1.83.
local OUTER,INNER,TURNS,ARMS=2.25,1.9,28,5

local function plate(parent,name,size,color,shape)
	local part=Instance.new("Part")
	part.Name,part.Size,part.Color,part.Material=name,size,color,Enum.Material.Metal
	part.Anchored,part.CanCollide,part.CanQuery,part.CanTouch,part.CastShadow=true,false,false,false,false
	if shape then part.Shape=shape end
	part.Parent=parent
	return part
end

local function polish(self)
	local p=plate(self.group,"Burnished",V(.025,.42,.42),RGB(143,132,111),Enum.PartType.Cylinder)
	self.polished=p
	p.CFrame=self.face*A(0,math.pi/2,0)
	p.Reflectance=.12
	local sheet=plate(self.group,"Shine",V(.414,.414,.01),iron)
	self.sheet=sheet
	sheet.CFrame,sheet.Transparency=self.face*C(0,0,-.01),1
	local ui=Instance.new("SurfaceGui")
	ui.Face,ui.CanvasSize,ui.LightInfluence=Enum.NormalId.Front,Vector2.new(96,96),.18
	ui.MaxDistance,ui.Enabled,ui.Parent=9,false,sheet
	local band=Instance.new("Frame")
	band.Size,band.BorderSizePixel,band.BackgroundColor3=UDim2.fromScale(1,1),0,RGB(255,209,143)
	band.Parent=ui
	local corner=Instance.new("UICorner")
	corner.CornerRadius,corner.Parent=UDim.new(.5,0),band
	local gradient=Instance.new("UIGradient")
	gradient.Transparency=NumberSequence.new({
		NumberSequenceKeypoint.new(0,.98),NumberSequenceKeypoint.new(.34,.67),
		NumberSequenceKeypoint.new(.49,.16),NumberSequenceKeypoint.new(.52,.32),
		NumberSequenceKeypoint.new(.69,.74),NumberSequenceKeypoint.new(1,1)})
	gradient.Rotation,gradient.Parent=72,band
	self.ui,self.band,self.gradient=ui,band,gradient
	self.glint=plate(self.group,"Returned beam",V(.057,.021,.012),RGB(255,217,164),Enum.PartType.Ball)
	self.glint.Material=Enum.Material.Neon
	-- What stands behind you: soft edge, shoulders, head. On the little plate, and on the whole
	-- worn disc once it is fitted.
	self.shape={}
	for i,row in {{.096,.18,-.02,.52},{.058,.16,-.021,.14},{.049,.066,.064,.18}} do
		local mark=plate(self.group,"Occlusion",V(row[1],row[2],.012),ink,Enum.PartType.Ball)
		local wide=({{.46,.74,-.17,.66},{.32,.6,-.2,.27},{.16,.2,.2,.3}})[i]
		table.insert(self.shape,{part=mark,offset=row[3],fade=row[4],size=mark.Size,
			wide={size=V(wide[1],wide[2],.012),offset=wide[3],fade=wide[4]}})
	end
end

local function ring(self)
	self.ring={}
	local function add(name,size,at,color)
		local part=plate(self.group,name,size,color)
		part.CastShadow=true
		table.insert(self.ring,{part=part,at=at})
	end
	local step=math.pi*2/TURNS
	for i=1,TURNS do
		-- Neighbours overlap. A hair of depth between them, so that no two faces fight.
		add("Great ring",V(OUTER*2*math.tan(step/2)+.012,OUTER-INNER,.26),
			A(0,0,i*step)*C(0,(OUTER+INNER)/2,.05+(i%2)*.004),if i%7==0 then RGB(45,35,26) else RGB(35,33,29))
	end
	for i=1,ARMS do
		local turn=A(0,0,i*math.pi*2/ARMS+.31)
		add("Great arm",V(.21,.98,.1),turn*C(0,1.45,.035),RGB(33,31,27))
		add("Great foot",V(.36,.2,.13),turn*C(0,1.06,.045),RGB(40,36,30))
	end
end

-- Only the metal moves, never a handle or a hull. Ride the real hub,
-- including its prediction, and keep three simple casters with either skin.
function Shine.new(rim)
	local self=setmetatable({rim=rim,spokes={},group=Instance.new("Folder"),casters={}},Shine)
	self.group.Name="Wheel finish"
	self.axle=rim:GetAttribute("Home")*A(0,-math.pi/2,0)
	self.face=self.axle*C(0,0,-.092)
	-- The older capstan sits directly behind this wheel. Its solid collar
	-- and second set of spokes would fill the holes in the moving shadow.
	local motor=rim.Parent.Parent
	for _,part in motor:GetDescendants() do
		if not part:IsA("BasePart") then continue end
		if part.Parent.Name=="Dial" or part.Parent==motor and (part.Name=="Collar" or part.Name=="Pedestal") then
			self.casters[part]=part.CastShadow
		end
	end
	for i=1,3 do
		local spoke=plate(self.group,"Cast web",V(.135,.82,.092),iron)
		spoke.CastShadow=true
		self.spokes[i]=spoke
	end
	-- One lamp and one clean shadow of the wheel, whether it turns or stands.
	for part in self.casters do part.CastShadow=false end
	ring(self)
	polish(self)
	return self
end

-- Local -Z faces the operator. Compress the horizontal field like a
-- convex boss. Reject the front half-space, other floors and other rooms.
function Shine.behind(ctx,eye,face)
	local crawler=ctx.world:FindFirstChild("Crawler")
	local root=crawler and crawler:FindFirstChild("Root")
	local room=ctx.world.Rooms:FindFirstChild("L03")
	if not room or not root or root:GetAttribute("Mode")=="Dormant" then return end
	local way=root:GetAttribute("Way")
	if way and way~="" then return end
	local point=root.CFrame.Position
	local q,h=room.CFrame:PointToObjectSpace(point),room.Size*.5
	if abs(q.X)>h.X or abs(q.Y)>h.Y or abs(q.Z)>h.Z then return end
	local delta=point-eye.Position
	local away=V(delta.X,0,delta.Z)
	if away:Dot(eye.LookVector)>=0 then return end
	local inGlass=face:PointToObjectSpace(point)
	if inGlass.Z>=0 then return end
	local viewer=face:PointToObjectSpace(eye.Position)
	local x=inGlass.X/-inGlass.Z+viewer.X/math.max(.5,-viewer.Z)
	return math.tanh(x*1.6),clamp(1.25-away.Magnitude/38,.56,1)
end

local function mirror(self,ctx,eye)
	local torch,me=ctx.torch,ctx.me
	local hold=me.hold
	local localHands=ctx.haulView
	local held=hold and hold.id=="Crank" and (not localHands or localHands.held and localHands.held.id=="Crank")
	local live=held and me.life=="Up" and me.room=="L03" and not ctx.stale and ctx.state.night.act==2
		and torch and torch.cframe and torch:finds(self.face.Position,23)
	self.ui.Enabled=live==true
	self.glint.Transparency=if live and not self.fitted then .17 else 1
	local x,size
	if live then
		local incident=self.face:PointToObjectSpace(torch.cframe.Position)
		local lens=self.face:PointToObjectSpace(eye.Position)
		local depth=math.max(1,-incident.Z-lens.Z)
		local u=clamp((incident.X+lens.X)/depth,-.6,.6)
		local v=clamp((incident.Y+lens.Y)/depth,-.5,.5)
		self.gradient.Offset=Vector2.new(-u*.4,-v*.29)
		self.band.BackgroundTransparency=1-(if self.fitted then .4 else .85)*clamp(torch.glow,0,1)
		self.glint.CFrame=self.face*C(u*.21,v*.18,-.025)*A(0,0,-.32)
		-- The splash plate behind the wheel shows all of him. Two of him would be one too many.
		if not ctx.steelShade then x,size=Shine.behind(ctx,eye,self.face) end
	end
	for i,row in self.shape do
		local as=if self.fitted then row.wide else row
		row.part.Transparency=if x then as.fade else 1
		if x then
			row.part.Size=as.size*size
			row.part.CFrame=self.face*C(x*(if self.fitted then .3 else .128)+as.offset*.07,as.offset*size,-.03-i*.004)*A(0,0,-.09)
		end
	end
end

-- One palm and the five streaks where the water came off the fingers, and as much of the arm
-- as has lain along the spoke under it.
local ARM={{.004,.72,.125,.34},{-.006,.47,.112,.36},{.003,.24,.092,.24}}
local function printOn(self,frame,spoke)
	if not self.wet then
		self.wet={}
		for _,row in {{0,0,.18,.16,0},{-.09,.055,.045,.105,.58},{-.056,.118,.035,.12,.18},
			{-.012,.132,.035,.14,.08},{.032,.121,.033,.117,-.06},{.071,.096,.03,.085,-.16}} do
			local part=plate(self.group,"Wet palm",V(row[3],row[4],.014),RGB(16,21,20),Enum.PartType.Ball)
			part.Reflectance=.13
			table.insert(self.wet,{part=part,at=C(row[1],row[2],0)*A(0,0,row[5])})
		end
	end
	if not self.sleeve then
		self.sleeve={}
		for _,row in ARM do
			local part=plate(self.group,"Wet arm",V(row[3],row[4],.014),RGB(16,21,20),Enum.PartType.Ball)
			part.Reflectance=.13
			table.insert(self.sleeve,{part=part,at=C(row[1],row[2],-.1)})
		end
	end
	for _,row in self.wet do row.part.CFrame=frame*row.at end
	for _,row in self.sleeve do row.part.CFrame=spoke*row.at end
end

function Shine:step(ctx,returning)
	local camera=workspace.CurrentCamera
	local hub=self.rim.PrimaryPart
	local near=camera and hub and (self.face.Position-camera.CFrame.Position).Magnitude<54
	self.group.Parent=if near then workspace else nil
	if not near then return end
	-- The fitted steel disc reaches .112 in front of the hub. Restore
	-- the native seat when the template goes away or the room is plain.
	local skins=workspace:FindFirstChild("Skins_L03")
	local fitted=skins~=nil and skins:FindFirstChild("WheelDisc")~=nil
	if self.fitted~=fitted then
		self.fitted=fitted
		self.face=self.axle*C(0,0,if fitted then -.117 else -.092)
		self.polished.CFrame=self.face*A(0,math.pi/2,0)
		-- The whole worn disc is the mirror. The bright little plate is only for the bare hub.
		self.polished.Transparency=if fitted then 1 else 0
		self.sheet.Size=if fitted then V(1.26,1.26,.01) else V(.414,.414,.01)
		self.sheet.CFrame=self.face*C(0,0,if fitted then -.016 else -.01)
	end
	-- Once the cast ring is fitted these are only its shadow.
	local cast=skins~=nil and skins:FindFirstChild("GreatRing")~=nil
	if self.cast~=cast then
		self.cast=cast
		for _,row in self.ring do row.part.LocalTransparencyModifier=if cast then 1 else 0 end
	end
	local frame=hub.CFrame*A(0,-math.pi/2,0)
	if self.frame~=frame then
		self.frame=frame
		for i,p in self.spokes do
			p.CFrame=frame*A(0,0,(i-1)*math.pi*2/3)*C(0,.54,-.047)
		end
		for _,row in self.ring do row.part.CFrame=frame*row.at end
	end
	mirror(self,ctx,camera.CFrame)
	if returning then
		-- Follow the fitted tally plate independently of the hub insert.
		local rimDepth=if skins and skins:FindFirstChild("WheelRim") then -.148 else .046
		printOn(self,frame*C(0,.949,rimDepth)*A(0,0,math.pi/2),frame)
	elseif self.wet then
		for _,list in {self.wet,self.sleeve} do for _,row in list do row.part:Destroy() end end
		self.wet,self.sleeve=nil,nil
	end
end

function Shine:destroy()
	for part,casts in self.casters do
		if part.Parent then part.CastShadow=casts end
	end
	self.group:Destroy()
end
return Shine
