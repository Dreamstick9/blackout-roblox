-- A row of bottles across the entrance, three assay cups on the coil
-- bench, then the glass close enough to feel through the pump handle.
-- They begin all at once as the needle comes into the black, and stop one after
-- another, the row by the door first, before the lamps go. The server says when both of
-- those are. What little light there is behind each of them goes out with it.
local Room={}
Room.__index=Room
-- The pressure and the liquid are in the player's hands. They have to
-- carry through the proximity fade or all three shelves stop at once.
Room.direct={glass1=true,glass2=true,glass3=true,b_glass_carry=true}
local V,C,RGB=Vector3.new,CFrame.new,Color3.fromRGB
local M=Enum.Material
local rusted=M.CorrodedMetal

-- One cold lamp out in the rain, over and behind the window. No wire of this building goes to it:
-- it burns in every act, a little less while the white tubes say that the room is safe, and it does
-- not go down with them when the lamps sag. Its bars lie over the wet tiles as far as the south
-- door, with the coil in the middle of them, and whoever crosses the floor crosses its light.
local iron,black,zinc,old=RGB(34,36,31),RGB(20,21,18),RGB(48,47,41),RGB(40,46,38)
local brown,copper,card=RGB(46,37,27),RGB(62,36,22),RGB(104,96,74)
Room.look={
	lead={at=V(3,29,-114.5),target=V(3,12.5,-77),color=RGB(138,182,178),range=60,angle=116,power=46,
		back=1.6,round=44,returnAt=V(3,16.5,-77),returnColor=RGB(70,98,102)},
	wide={{at=V(8,24,-90),color=RGB(120,160,160),range=44,power=.6}},
	weather=true,fedOnly=false,
	scale=function(ctx,s) return if s.grid and s.grid.wards.L02 then .6 else 1 end,
	haze=V(3,18,-95),
	dress={
		-- The pump and the wheel. What one works on stays as it is, all round it goes dark.
		{"Scenery/MotorRack/Plate",hide=true},
		{"Scenery/MotorRack/Collar",tint=RGB(29,28,25),material=rusted},
		{"Scenery/MotorRack/Pedestal",tint=black,material=M.Metal},
		{"Scenery/RackPump/Notice",dim=.62},
		-- The rack: no kitchen unit. An iron frame with the wall behind it and copper lines in the wall.
		{"Test frame/Back",hide=true},{"Test frame/Clamp",hide=true},
		{"Test frame/Mat",hide=true},{"Test frame/Rib",hide=true},
		{"Test frame/Plate",hide=true},{"Test frame/Rubber lip",hide=true},
		{"Test frame/Service",at=V(11.2,14.09,-102),hide=true},
		{"Test frame/Service",tint=old,material=rusted},
		{"Test frame/Fascia",tint=RGB(31,35,29),material=rusted},{"Test frame/Chase",tint=RGB(33,33,28),material=rusted},
		{"Test frame/Seat",tint=black},{"Test frame/Slot",tint=black},{"Test frame/Heel",tint=black},
		{"Test frame/Upright",tint=iron,material=rusted},{"Test frame/Lower rail",tint=iron,material=rusted},
		{"Test frame/Stay",tint=iron,material=rusted},{"Test frame/Cross-slide",tint=RGB(43,42,36),material=M.Metal},
		{"Test frame/Guide",tint=RGB(72,69,59),material=M.Metal},
		{"Test frame/Throat",tint=RGB(58,55,46),material=M.Metal},{"Test frame/Lip",tint=RGB(74,58,32),material=M.Metal},
		{"Test frame/Face",tint=RGB(36,40,34),material=M.Metal},{"Test frame/Release",tint=RGB(52,49,41),material=M.Metal},
		{"Test frame/Line",tint=copper,material=M.Metal},{"Test frame/Rim",tint=iron},
		-- Which can goes where. These marks are what somebody comes for: old enamel, and still pale.
		{"Test frame/Socket legend",tint=card},{"Test frame/Stud",tint=RGB(60,46,26)},
		{"Test frame/Bench light",tint=RGB(36,37,32)},
		{"Scenery/Cradles/Plate",hide=true},{"Scenery/Cradles/Contact",hide=true},{"Scenery/Cradles/Pad",tint=black},
		-- The coil. A tank and a column in cast iron, black against either door.
		{"Desk coil/Shield",tint=RGB(34,38,32),material=rusted},{"Desk coil/Plinth",tint=black},
		{"Desk coil/Copper rule",tint=RGB(44,31,21)},{"Desk coil/Hub",tint=RGB(40,38,32),material=rusted},
		{"Desk coil/Line",tint=black},{"Desk coil/Bushing/Ceramic",tint=RGB(66,38,24)},{"Desk coil/Bushing/Bond",tint=RGB(54,32,21)},
		{"Desk coil/Bushing/Bolt",tint=copper,material=M.Metal},{"Desk coil/Feed",hide=true},{"Desk coil/Sleeve",hide=true},
		{"Desk coil/Coil intake",tint=RGB(42,42,36),keep={"Screen","Slot","Vitreous enamel"},material=M.Metal},
		{"Desk coil/Coil intake/Vitreous enamel",dim=.7},
		-- The rail and its collector.
		{"Transfer rail/Plate",says="RETURN",hide=true},
		{"Transfer rail/Collector",tint=RGB(35,40,34),material=rusted},{"Transfer rail/Rail cover",tint=RGB(33,38,32),material=rusted},
		{"Transfer rail/Window",tint=black},{"Transfer rail/Collar",tint=black},{"Transfer rail/Gasket",tint=black},
		{"Transfer rail/Vacuum tube",tint=RGB(44,43,38),material=rusted},{"Transfer rail/Plate",tint=iron},
		{"Transfer rail/Roller",tint=RGB(66,63,54),material=M.Metal},{"Transfer rail/Return",tint=zinc,material=M.Metal},
		{"Transfer rail/Edge",tint=brown},{"Transfer rail/Lip",tint=iron},{"Transfer rail/Shoe",tint=black},{"Transfer rail/Lamp",tint=black},
		-- The drum in the corner.
		{"Induction drum/Inspection line",at=V(19.53,12.52,-83.33),tint=RGB(58,46,24)},
		{"Induction drum/Inspection line",at=V(20.44,12.52,-80.53),tint=RGB(52,42,23)},
		{"Induction drum/Inspection line",hide=true},
		{"Induction drum/Plinth",tint=RGB(30,31,27)},{"Induction drum/Band",tint=RGB(44,28,18)},{"Induction drum/Bearing",tint=black},
		{"Induction drum/Wind",tint=RGB(30,27,22),material=M.Rubber},{"Induction drum/Ring",tint=RGB(42,41,36)},
		{"Induction drum/Drum",tint=RGB(38,42,36),keep={"Glass"},material=rusted},
		{"Induction drum/Tube",tint=zinc,material=rusted},{"Induction drum/Driver",tint=iron,material=rusted},
		{"Induction drum/Shoe",tint=black},{"Induction drum/Line",tint=black},{"Induction drum/Plate",dim=.6},
		-- Benches.
		{"Optics/Support",tint=RGB(38,41,34),material=rusted},{"Optics/Stanchion",tint=RGB(38,41,34),material=rusted},
		{"Optics/Bead",tint=iron},{"Optics/Notice",tint=RGB(36,40,34),material=rusted},{"Optics/Clip",tint=RGB(58,54,45)},
		{"Optics/Mat",tint=black},{"Optics/Slide",hide=true},{"Optics/Block",dim=.55},{"Optics/Pencil",dim=.5},{"Optics/Ferrule",dim=.45},
		{"Optics/Gear tray",tint=black},{"Optics/Rolled edge",tint=zinc},{"Optics/Porcelain",tint=RGB(96,91,74)},{"Optics/Separator",tint=zinc},
		{"Optics/Tray",tint=RGB(52,51,45),material=M.Metal},{"Optics/End",tint=iron},{"Optics/Frame",tint=iron},{"Optics/Foot",tint=iron},
		{"Optics/Scope",tint=RGB(36,40,34),material=rusted},{"Optics/Contact",hide=true},{"Transfer rail/Contact",hide=true},
		-- The kit drawer. Its handle stays brass, that is what somebody looks for.
		{"Scenery/DrawerLab/StaticPressings",tint=RGB(42,47,40),keep={"Inset","Pull"},material=M.Metal},
		{"Scenery/DrawerLab/Hood",tint=RGB(42,47,40),material=M.Metal},{"Scenery/DrawerLab/Tray/Face",tint=RGB(46,51,43),material=M.Metal},
		{"Scenery/DrawerLab/Tray/Pull",tint=RGB(116,88,46),material=M.Metal},{"Scenery/DrawerLab/Plate",dim=.62},
		-- The return of the instrument air was the palest thing on the east wall.
		{"Instrument air return",tint=RGB(56,54,46),keep={"Throat","Slot","Seal"},material=M.Metal},
		{"Instrument air return/Seal",tint=black},
		-- The window: black iron in front of the last of the light.
		{"Interior/Mullion",tint=RGB(24,26,23),material=rusted},{"Interior/Transom",tint=RGB(24,26,23),material=rusted},
		{"Interior/Louvre",tint=RGB(28,30,27),material=M.Metal},{"Interior/Side",tint=black},{"Interior/Flashing",tint=RGB(30,31,28)},
		{"Interior/Coping",tint=RGB(44,44,38),material=rusted},{"Interior/Cable drop",tint=black},
		-- The frame of the building is dark. No line on a wall is paler than the wall.
		{"Interior/Web",tint=RGB(34,33,28),material=rusted},{"Interior/Flange",tint=RGB(34,33,28),material=rusted},
		{"Interior/Socket",tint=RGB(34,32,27),material=rusted},{"Interior/Top course",tint=RGB(34,33,28)},
		{"Interior/Border",tint=RGB(44,42,34)},{"Interior/Crash strip",tint=RGB(36,35,30)},{"Interior/Skirt",tint=black},
		{"Interior/Lap",tint=RGB(28,28,24)},{"Interior/Wireway",tint=RGB(34,34,29)},{"Interior/Nipple",tint=black},
		{"Interior/Expansion",hide=true},{"Interior/Reveal",tint=RGB(44,43,37),material=M.Metal},
		{"Interior/Weather seal",tint=RGB(30,30,26)},{"Interior/Marker",tint=RGB(50,47,38),material=M.Metal},
		{"Interior/Bulkhead shoe",tint=iron},{"Interior/Gear tray",tint=black},{"Interior/Rolled edge",tint=RGB(52,51,45)},
		{"Interior/Hanger",tint=black},{"Interior/Porcelain",thin=.03,hide=true},{"Interior/Porcelain",tint=RGB(92,88,72)},{"Upright",tint=RGB(24,27,25)},{"Soffit",tint=RGB(24,27,25)},
		{"Contactors/Cassette",tint=RGB(24,26,24)},{"Contactors/Exit cassette",tint=RGB(24,26,24),keep={"Plate","Door lamp"}},
	},
}
local clamp,sin=math.clamp,math.sin
-- Seconds after the server's word at which each of them is silent, and how long they are in
-- coming up. The last one is over just before the brown.
local STOPS,RISES={1,2.3,3.6},1.8
Room.Stops,Room.Rises=STOPS,RISES
local shelves={
	{at=V(14.31,17.16,-67.73),pitch=.93,amount=.32,glow=V(14.31,17.5,-66.7),range=9,power=.8},
	{at=V(2.09,15.14,-93.84),pitch=1.06,amount=.26,glow=V(2.09,15.4,-93.1),range=7,power=.6},
	{at=V(-3.2,15.22,-101.9),pitch=.99,amount=.21,glow=V(-2.9,15.1,-102.45),range=6,power=.5},
}
Room.Shelves=shelves
-- As far as a cup gets from where it stands, and how near one has to be to see that.
local SHIVER,SEEN=.01,26
local PALE=Color3.fromRGB(168,206,190)

function Room.new(ctx)
	local self=setmetatable({ctx=ctx,levels={0,0,0},lit={0,0,0},lamps={},shaken={},clock=0},Room)
	ctx.lab=self
	return self
end

-- How much there is in each of the three, 0 to 1, or nil when there is none. As the needle
-- sinks so do they. None that has stopped comes back while the lamps are on their way out.
function Room:ringing(night)
	local ctx=self.ctx
	local rack=night and night.rack
	local grid=ctx.state and ctx.state.grid
	if not rack or not rack.ring or rack.trip or rack.sag or ctx.stale or not grid or not grid.machines.L02 then return nil end
	local now=ctx.now()
	if now<rack.ring then return nil end
	local pump=ctx.world.Handles:FindFirstChild("RackPump")
	local steam=pump and pump:GetAttribute("Steam")
	if not steam or steam<.18 then return nil end
	local k=clamp((steam-.18)/.42,0,1)*clamp((now-rack.ring)/RISES,.12,1)
	local out=self.levels
	for i,stop in STOPS do out[i]=if rack.cut and now>=rack.cut+stop then 0 else k end
	return out
end

-- Called during AudioSpace's scene pass. The same three beds participate
-- in admission, occlusion and eviction as the rest of the building.
function Room:shelves(mix,night)
	local levels=self:ringing(night)
	if not levels then return end
	for i,shelf in shelves do
		local gain=shelf.amount*levels[i]
		if gain<=0 then
			-- Leave the mixer to retire the lane, but stop the glass on the
			-- pressure clock. A decay tail depends on which shelf was louder.
			local lane=mix.beds["glass"..i]
			if lane then lane.level=0 end
			continue
		end
		mix:loop("glass"..i,"Coil",shelf.at,84,gain,shelf.pitch,nil,3,
			"b_glass_ring",gain,shelf.pitch,(i-1)*1.52)
	end
end

-- What of it can be seen ----------------------------------------------------------------------
local function lamp(self,i)
	local l=self.lamps[i]
	if l then return l end
	local p=Instance.new("Part")
	p.Name="Behind the glass"
	p.Anchored,p.Transparency,p.Size=true,1,V(.1,.1,.1)
	p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=false,false,false,false
	p.CFrame=C(shelves[i].glow)
	l=Instance.new("PointLight")
	l.Name="Glow"
	l.Color,l.Range,l.Brightness,l.Shadows,l.Enabled=PALE,shelves[i].range,0,false,false
	l.Parent=p
	p.Parent=workspace
	self.lamps[i]=l
	return l
end
-- The three cups on the bench, and what stands in the cradles. The bottles on the rail are
-- forty studs from the pump: nobody could see it there.
local function loose(self)
	local scenery=self.ctx.world:FindFirstChild("Scenery")
	local list={}
	local lab=scenery and scenery:FindFirstChild("L02")
	local coil=lab and lab:FindFirstChild("Desk coil")
	local cups=coil and coil:FindFirstChild("Glass cups")
	for i=1,3 do
		local cup=cups and cups:FindFirstChild("Cup "..i)
		if cup and cup:IsA("Model") then table.insert(list,{model=cup,shelf=2}) end
	end
	local stock=scenery and scenery:FindFirstChild("Reagents")
	for _,m in stock and stock:GetChildren() or {} do
		if m.Name=="Seated glass" and m:IsA("Model") then table.insert(list,{model=m,shelf=3}) end
	end
	return list
end
local function still(self)
	for _,row in self.shaken do
		if row.home and row.model.Parent then row.model:PivotTo(row.home) end
	end
	table.clear(self.shaken)
	self.shaking=nil
end
local function look(self,dt,night)
	local ctx=self.ctx
	local levels=self:ringing(night)
	for i=1,3 do
		-- It comes up with the sound and is out with it.
		local want=levels and levels[i] or 0
		local at=self.lit[i]
		if at==want and (want==0)==(self.lamps[i]==nil or not self.lamps[i].Enabled) then continue end
		at+=(want-at)*(1-math.exp(-dt*(if want>at then 2 else 14)))
		if math.abs(at-want)<.01 then at=want end
		self.lit[i]=at
		local l=lamp(self,i)
		l.Brightness=shelves[i].power*at
		l.Enabled=at>0
	end
	local camera=workspace.CurrentCamera
	if not levels or ctx.settings.reduced or not camera or (camera.CFrame.Position-shelves[3].at).Magnitude>SEEN then
		if self.shaking then still(self) end
		return
	end
	if not self.shaking then
		self.shaking=true
		self.shaken=loose(self)
	end
	local t=self.clock
	for i,row in self.shaken do
		local model=row.model
		local k=levels[row.shelf]
		if not model.Parent or k<=0 and not row.home then continue end
		row.home=row.home or model:GetPivot()
		-- Too quick to be a swing, and never the same two of them together.
		model:PivotTo(if k>0 then row.home*C(SHIVER*k*sin(t*61+i*2.1),0,SHIVER*k*sin(t*53+i*3.7)) else row.home)
		if k<=0 then row.home=nil end
	end
end

-- Match the actual wire carrier, down to which side the handle is on.
-- No liquid, welds, prompts or cargo identity come over with it.
local parts={Foot=true,Wall=true,Rim=true,Band=true,Wire=true,Handle=true}
local function rinsed(world)
	local scenery=world:FindFirstChild("Scenery")
	if not scenery then return end
	local stock=scenery:FindFirstChild("Reagents")
	local glass=stock and stock:FindFirstChild("Seated glass")
	local lab=scenery:FindFirstChild("L02")
	local rail=lab and lab:FindFirstChild("Transfer rail")
	if not rail or not glass or not glass.PrimaryPart then return end
	local base=C(18.53,16.564,-67.73)
	local model=Instance.new("Model")
	model.Name="Rinsed carrier"
	for _,part in glass:GetChildren() do
		if not parts[part.Name] or not part:IsA("BasePart") then continue end
		local copy=part:Clone()
		copy:ClearAllChildren()
		copy.LocalTransparencyModifier=0
		copy.Anchored,copy.CanCollide,copy.CanQuery,copy.CanTouch=true,false,false,false
		copy.CFrame=base*glass.PrimaryPart.CFrame:ToObjectSpace(part.CFrame)
		copy.Parent=model
	end
	-- A streamed carrier may still be waiting on one of its two wires.
	if #model:GetChildren()<7 then
		model:Destroy()
		return
	end
	model.Parent=rail
	return model
end

local function clear(self)
	if self.carrier then self.carrier:Destroy() self.carrier=nil end
	self.tryAt=nil
end

-- The light box behind the two cups. It has hardly a light of its own: what there is comes out of
-- whoever works the pump. A little swell with every stroke, steady while the needle is in the black,
-- and in the sag it goes down with the lamps of the room.
local OPAL=C(-3.68,14.73,-102.462)
local GLOW,DEAD=RGB(196,206,120),RGB(32,34,25)
function Room:box(dt)
	local ctx=self.ctx
	local s=ctx.state
	local night=s and s.phase=="Active" and s.night
	local scenery,handles=ctx.world:FindFirstChild("Scenery"),ctx.world:FindFirstChild("Handles")
	local pump=handles and handles:FindFirstChild("RackPump")
	local fed=night and s.grid and s.grid.wards and s.grid.wards.L02
	if not night or not scenery or not scenery:FindFirstChild("RackPump") then
		if self.opal then self.opal:Destroy() self.opal=nil end
		return
	end
	if not self.opal then
		local part=Instance.new("Part")
		part.Name="Opal"
		part.Anchored,part.CanCollide,part.CanTouch,part.CanQuery,part.CastShadow=true,false,false,false,false
		part.Size,part.CFrame,part.Material=V(1.76,.86,.02),OPAL,M.SmoothPlastic
		part.Color=DEAD
		local lamp=Instance.new("SurfaceLight")
		lamp.Face,lamp.Color,lamp.Range,lamp.Angle=Enum.NormalId.Back,GLOW,7,130
		lamp.Shadows,lamp.Enabled,lamp.Brightness=false,false,0
		lamp.Parent=part
		-- One tube lies behind the glass, so it is bright in the middle and falls off to both edges.
		self.panes={}
		for i=1,7 do
			local pane=part:Clone()
			pane:ClearAllChildren()
			pane.Name,pane.Size="Pane",V(1.76,.86/7,.004)
			pane.CFrame=OPAL*C(0,(i-4)*.86/7,.0105)
			pane.Parent=part
			self.panes[i]={part=pane,k=1-.62*(math.abs(i-4.4)/3.4)^1.6}
		end
		part.Parent=ctx.world
		self.opal,self.glow,self.steam,self.swell=part,0,0,0
	end
	local steam=math.clamp(pump and pump:GetAttribute("Steam") or 0,0,1)
	-- The pressure only goes up under a hand.
	if steam>self.steam+.004 then self.swell=1 end
	self.steam=steam
	self.swell*=math.exp(-dt*2.2)
	local want=if fed then .15+.75*steam+(if ctx.settings.reduced then 0 else .10*self.swell) else 0
	local rack=night.rack
	if rack and rack.sag then
		local age=ctx.now()-rack.sag
		want*=1-(if ctx.settings.reduced then .48 else .90)*math.clamp(math.min(age/.32,(3.5-age)/.12),0,1)
	end
	-- Slow enough that no hand can make it flicker.
	self.glow+=(want-self.glow)*(1-math.exp(-dt*4.5))
	local lit=self.glow*(ctx.lights and ctx.lights.gain() or 1)
	local lamp=self.opal.SurfaceLight
	if math.abs(lamp.Brightness-lit)>.008 or lit<.012 and lamp.Enabled then
		lamp.Enabled=lit>=.012
		lamp.Brightness=if lamp.Enabled then lit else 0
		local k=math.clamp(.14+.72*lit,0,.86)
		for _,pane in self.panes do
			local v=k*pane.k
			pane.part.Material=if lamp.Enabled then M.Neon else M.SmoothPlastic
			pane.part.Color=if lamp.Enabled then Color3.new(GLOW.R*v,GLOW.G*v,GLOW.B*v) else DEAD
		end
	end
end

function Room:step(dt)
	local ctx=self.ctx
	self:box(dt or 0)
	local s=ctx.state
	local night=s and s.phase=="Active" and s.night
	local row=night and night.rooms and night.rooms.L02
	local me=ctx.watching or ctx.me
	self.clock+=dt or 0
	look(self,dt or 0,if me and me.room=="L02" then night else nil)
	if not row or row.saved~="Returned" or not me or me.room~="L02" or ctx.stale then clear(self) return end
	if self.epoch~=s.epoch then clear(self) self.epoch=s.epoch end
	if self.carrier then
		if self.carrier:IsDescendantOf(ctx.world) then return end
		clear(self)
	end
	local now=ctx.now()
	if now<(self.tryAt or 0) then return end
	self.tryAt=now+.5
	self.carrier=rinsed(ctx.world)
end

function Room:destroy()
	clear(self)
	if self.opal then self.opal:Destroy() self.opal=nil end
	still(self)
	for _,l in self.lamps do if l.Parent then l.Parent:Destroy() end end
	table.clear(self.lamps)
	if self.ctx.lab==self then self.ctx.lab=nil end
end

return Room
