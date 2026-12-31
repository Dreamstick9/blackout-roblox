--!nonstrict
-- The Main Hall for the night. One lamp burns in the cage and throws the net, and whatever
-- comes in, on the west wall. Half of the ring takes that light, half of it stands black in
-- front of a window. The clean plates are gone. Room_L05 hands all of it on: look to RoomLight, new, step and destroy to itself.
local Look={}
Look.__index=Look
local V,C,A,RGB=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local Metal=Enum.Material.Metal

-- The lamp hangs inside the back mesh, a hand off it: the bars close to it would only make
-- broad beams on the wall, those of the front and the west side make a net of two studs.
-- What comes back is wide and very low, an eightieth of it: floor and ring can be told from
-- the black, and every shadow stays.
local LAMP,AIM=V(-9,6.8,-24.3),V(-25.5,2.2,-1.6)
local iron,soot,worn=RGB(46,45,40),RGB(20,19,17),RGB(58,54,42)
Look.look={
	lead={at=LAMP,target=AIM,color=RGB(242,162,84),range=58,angle=122,power=24,
		back=.4,round=30,returnAt=V(-13,9,-4),returnColor=RGB(255,200,138)},
	wide={{at=V(4,14,2),color=RGB(240,170,110),range=52,power=1}},
	haze=V(-12,6,-14.6),
	dress={
		-- Sills, markers, ducts and the board are dressed for all rooms alike (Dress.Rooms). Here only
		-- what is the hall's own. The names over the doors stay.
		{"Return yoke/Plate",hide=true},
		{"Surge guard/Plate",hide=true},
		{"Dispatch/Plate",hide=true},
		{"Gallery/Plate",at=V(-16,8.19,-25.76),hide=true},
		{"Gallery/Plate",at=V(16,8.19,-25.76),hide=true},
		{"Gallery/Plate",dim=.7},
		{"Gallery/Back",hide=true},
		{"Gallery/Washer",hide=true},
		{"Gallery/Housing",hide=true},
		{"Scenery/Winch/Card",hide=true},
		{"Scenery/Cage/Notice",dim=.55},
		-- Straight under the lamp. The ring for the clock is the lightest thing on it.
		{"Scenery/Cage/Deck",tint=RGB(30,30,27),dim=.5,material=Metal},
		-- They still have to be read, so they only lose their clean colour.
		{"Scenery/CageNotes/Scrawl",at=V(-27.72,4.89,-2.48),tint=RGB(124,109,78),material=Enum.Material.Cardboard},
		{"Scenery/CageNotes/Scrawl",at=V(-27.11,2.10,-1.12),tint=RGB(120,105,75),material=Enum.Material.Cardboard},
		-- The yellow line on the walls, the joints and the numbered cover in the floor.
		{"Interior/Border",tint=RGB(70,56,36)},
		{"Interior/Cast index",hide=true},
		{"Interior/Route medallion",tint=iron,material=Metal},
		{"Interior/Expansion",tint=soot},
		-- The window frame and all that hangs behind it stand black before the glow.
		{"Interior/Mullion",tint=soot,material=Metal},
		{"Interior/Transom",tint=soot,material=Metal},
		{"Interior/Louvre",tint=soot,material=Metal},
		{"Interior/Coping",tint=iron},
		{"Interior/Coupling",tint=soot},
		{"Interior/Side",tint=soot},
		{"Interior/Flashing",tint=soot},
		{"Interior/Well",tint=RGB(16,14,11)},
		-- The blue of the beams and the bright lips of the lamp trays.
		{"Interior/Web",tint=RGB(38,37,33),material=Metal},
		{"Interior/Flange",tint=RGB(42,40,35),material=Metal},
		{"Interior/Socket",tint=RGB(38,37,33),material=Metal},
		{"Interior/Top course",tint=RGB(38,37,33)},
		{"Interior/Rolled edge",tint=iron,material=Metal},
		-- The ring is only an outline. Fifty years of heat on the copper.
		{"Return yoke/Copper",tint=RGB(46,31,22),material=Metal},
		{"Return yoke/Collar",tint=RGB(26,24,21),material=Metal},
		{"Return yoke/Bore",tint=RGB(18,17,15)},
		{"Return yoke/Liner",tint=RGB(16,15,14)},
		{"Return yoke/Witness",tint=RGB(46,31,22),material=Metal},
		{"Return yoke/Bus",tint=RGB(50,38,28),material=Metal},
		{"Return yoke/Bushing",tint=RGB(48,46,40),material=Metal},
		{"Return yoke/Retainer",tint=RGB(48,40,28),material=Metal},
		{"Return yoke/Frame",tint=RGB(36,37,33),material=Metal},
		{"Return yoke/Pole housing/Casting",tint=RGB(38,41,36),material=Metal},
		{"Return yoke/Pole housing/Link",tint=RGB(50,34,24),material=Metal},
		{"Return yoke/Upper neck",tint=RGB(34,36,32),material=Metal},
		{"Return yoke/Shoe",tint=RGB(26,27,24),material=Metal},
		{"Return yoke/Grout",tint=RGB(44,42,37),material=Enum.Material.Concrete},
		{"Return yoke/Bed stripe",tint=RGB(64,50,30),material=Metal},
		{"Return yoke/Reflector",tint=soot,material=Metal},
		-- Pipes and brackets above, the condensers and the gauge.
		{"Gallery/Trunk",tint=RGB(44,38,31),material=Metal},
		{"Gallery/Collar",tint=RGB(60,48,30),material=Metal},
		{"Gallery/Line",tint=RGB(62,42,28),material=Metal},
		{"Gallery/Wall stay",tint=iron,material=Metal},
		{"Gallery/Inspection door",tint=RGB(52,58,52),material=Metal},
		{"Gallery/Dial",dim=.5},
		{"Gallery/Needle",tint=RGB(86,36,24)},
		{"Gallery/Return air/Enamel",dim=.6},
		{"Gallery/Return air/Line",tint=RGB(62,42,28),material=Metal},
		{"Gallery/Return air/Housing",tint=RGB(44,45,40),material=Metal},
		{"Gallery/Return air/Brow",tint=worn,material=Metal},
		{"Gallery/Return air/Grip",tint=worn,material=Metal},
		{"Gallery/Return air/Seat",tint=worn,material=Metal},
		{"Gallery/Return air/Union",tint=RGB(74,54,32),material=Metal},
		{"Gallery/Condensers",tint=RGB(36,38,34),material=Metal},
		{"Gallery/Fin",tint=iron,material=Metal},
		{"Gallery/Baffle",tint=iron,material=Metal},
		{"Gallery/Cleat",tint=iron,material=Metal},
		{"Gallery/Porcelain",tint=RGB(52,50,43)},
		{"Gallery/Rolled edge",tint=iron,material=Metal},
		{"Gallery/Separator",tint=iron,material=Metal},
		{"North gallery/Lip",tint=RGB(84,64,36),material=Metal},
		{"North gallery/Rail",tint=iron,material=Metal},
		{"North gallery/Edge",tint=worn,material=Metal},
		{"North gallery/Tread",tint=RGB(38,38,34),material=Metal},
		{"North gallery/Stringer",tint=RGB(26,27,24),material=Metal},
		{"North gallery/Stair run",tint=RGB(40,39,34),material=Enum.Material.Concrete},
		{"North gallery/Platform",tint=RGB(40,39,34),material=Enum.Material.Concrete},
		{"North gallery/Platform tile",tint=RGB(50,49,43),material=Metal},
		{"North gallery/Blade",tint=RGB(38,39,35),material=Metal},
		-- Dispatch bench. The flags keep their colour, only older.
		{"Dispatch/Apron",tint=RGB(50,54,48),material=Metal},
		{"Dispatch/Face",tint=RGB(50,54,48),material=Metal},
		{"Dispatch/Switch rack",tint=RGB(38,41,36),material=Metal},
		{"Dispatch/Pair",tint=RGB(38,39,35),material=Metal},
		{"Dispatch/Slot",tint=soot},
		{"Dispatch/Tray",tint=RGB(52,51,45),material=Metal},
		{"Dispatch/Fold",tint=worn,material=Metal},
		{"Dispatch/Lip",tint=worn,material=Metal},
		{"Dispatch/Room",tint=RGB(62,56,44),material=Metal},
		{"Dispatch/Way",tint=RGB(74,56,32),material=Metal},
		{"Dispatch/Shutter",tint=RGB(82,40,28),material=Metal},
		{"Dispatch/Sill",dim=.8},
		{"Dispatch/Neck",at=V(3.86,3.78,10.20),hide=true},
		{"Dispatch/Hood",at=V(3.86,4.63,10.20),hide=true},
		{"Dispatch/Sensor",at=V(3.86,4.41,10.20),hide=true},
		{"Dispatch/Hood",tint=iron,material=Metal},
		-- The guard in the aisle, the plates in the floor, the rope to the gate.
		{"Surge guard/Vault",tint=RGB(44,46,41),material=Metal},
		{"Surge guard/Coping",tint=RGB(84,64,36),material=Metal},
		{"Surge guard/Foot",tint=iron,material=Metal},
		{"Surge guard/Vent",hide=true},
		{"Surge guard/Louvre",tint=RGB(26,26,24),material=Metal},
		{"Scenery/GateLine",tint=RGB(40,37,31),material=Metal},
	},
}

local function part(self,name,size,at,color,material)
	local p=Instance.new("Part")
	p.Name,p.Size,p.CFrame=name,size,at
	p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
	p.TopSurface,p.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
	p.Color,p.Material=color,material or Metal
	p.Parent=self.folder
	return p
end

-- A dirty window with a town's glow behind it, one shade for every pane. No lamp.
-- The mullions, louvres and cable drops in front of it are the building's own.
local panes={.5,.72,.9,.62,1,.94,.8,1,.55,.86,.18,.66,.42}
local function window(self)
	self.panes={}
	for i,k in panes do
		local p=part(self,"Window glow",V(3.06,7.9,.05),C((i-7)*3.077,20,30.25),RGB(57*k,38*k,16*k),Enum.Material.Neon)
		table.insert(self.panes,p)
	end
end

-- What burns. The lamp of the lift hangs here as a skin (places/L05.py). Until it is there,
-- or without the models, a bulb behind three bars stands in for it.
local function lamp(self)
	local at=C(LAMP)
	local plate=part(self,"Lamp plate",V(.07,.62,.62),at*C(0,0,-.2)*A(0,math.pi/2,0),iron)
	plate.Shape=Enum.PartType.Cylinder
	local bulb=part(self,"Lamp glass",V(.36,.36,.36),at*C(0,0,-.02),RGB(255,196,118),Enum.Material.Neon)
	bulb.Shape=Enum.PartType.Ball
	self.bulb,self.stand=bulb,{plate,bulb}
	for i=-1,1 do table.insert(self.stand,part(self,"Lamp guard",V(.03,.6,.03),at*C(i*.16,0,.2),soot)) end
	-- Its feed comes down the mesh from the roof of the cage, and stays.
	local pipe=part(self,"Lamp pipe",V(3.7,.1,.1),at*C(0,2.5,-.2)*A(0,0,math.pi/2),soot)
	pipe.Shape=Enum.PartType.Cylinder
end

-- Letters straight on the wall behind the cage, where a board hung that nobody misses. The
-- gradient eats them in bands, the way a wall lets go of paint.
local function sign(self)
	local back=part(self,"Painted name",V(10.4,1.7,.02),C(-16,8.19,-25.955)*A(0,math.pi,0),soot)
	back.Transparency=1
	local face=Instance.new("SurfaceGui")
	face.Name,face.Face="Print",Enum.NormalId.Front
	face.SizingMode,face.PixelsPerStud=Enum.SurfaceGuiSizingMode.PixelsPerStud,40
	face.LightInfluence,face.MaxDistance=1,70
	local ink=Instance.new("TextLabel")
	ink.Size,ink.BackgroundTransparency=UDim2.fromScale(1,1),1
	ink.Font,ink.TextSize,ink.Text=Enum.Font.Oswald,58,"M E R I D I A N"
	ink.TextColor3=RGB(112,103,82)
	local worn=Instance.new("UIGradient")
	worn.Rotation=17
	local keys,wear={},{.35,.2,.72,.3,.55,.9,.4,.25,.6,.95,.5,.3,.8,.45}
	for i,k in wear do keys[i]=NumberSequenceKeypoint.new((i-1)/(#wear-1),k) end
	worn.Transparency=NumberSequence.new(keys)
	worn.Parent=ink
	ink.Parent=face
	face.Parent=back
end

function Look.new(ctx)
	local folder=Instance.new("Folder")
	folder.Name="Hall look"
	local self=setmetatable({ctx=ctx,folder=folder},Look)
	window(self)
	lamp(self)
	sign(self)
	return self
end

-- The town is on the other side of the window, and blue belongs to Medical alone.
local function moon(self,on)
	if on and not self.moon and os.clock()>=(self.seek or 0) then
		self.seek=os.clock()+2
		local hall=self.ctx.world.Scenery:FindFirstChild("L05")
		for _,light in if hall then hall:GetDescendants() else {} do
			if light:IsA("Light") and light.Parent.Name=="Window" then
				self.moon,self.blue=light,light.Color
				light.Color=RGB(236,152,74)
			end
		end
	elseif not on and self.moon then
		if self.moon.Parent then self.moon.Color=self.blue end
		self.moon=nil
	end
end

-- With power in the room the white lamps are the sign of it. The window goes out.
function Look:step(on)
	moon(self,on)
	local s=self.ctx.state
	local wards=s and s.grid and s.grid.wards
	local dark=not (wards and wards.L05)
	if self.dark~=dark then
		self.dark=dark
		for _,p in self.panes do p.Transparency=if dark then 0 else 1 end
	end
	local skins=on and workspace:FindFirstChild("Skins_L05")
	local bare=not (skins and skins:FindFirstChild("BulkheadLamp"))
	if self.bare~=bare then
		self.bare=bare
		for _,p in self.stand do p.Transparency=if bare then 0 else 1 end
	end
	local home=if on then workspace else nil
	if self.folder.Parent~=home then self.folder.Parent=home end
end

function Look:destroy()
	moon(self,false)
	self.folder:Destroy()
end
return Look
