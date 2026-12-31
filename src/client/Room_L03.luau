--!nonstrict
-- One lamp, low on the corner of the engine bed. The great wheel stands between it and the
-- bare north wall, and its shadow there is one and three quarter times as large. Nothing may
-- hang or stand on that wall from x 53 to 61, y 7 to 15. Red is what the wheel makes: the
-- pilots are dead until somebody turns it, and the first of them sits in the same place as
-- the lamp, so that the two of them throw one shadow.
local Room={}
Room.__index=Room
local V,C,RGB,M=Vector3.new,CFrame.new,Color3.fromRGB,Enum.Material
local lamp,hub=V(79.6,6.95,-111.2),V(66.7,9.2,-118.5)
-- The disc of a dial is lit from within once its third of the wheel is done.
local dials={V(66.72,13.17,-120.893),V(70.36,13.17,-120.893),V(74,13.17,-120.893)}
-- The old bulkhead over the repair bench, and the wall that the hook hangs in front of.
local bench,patch=V(88.45,15.11,-90.7),V(93,19.6,-101.6)
local iron,steel,brass,bone,green=RGB(44,43,38),RGB(66,64,57),RGB(84,62,36),RGB(98,91,74),RGB(46,53,45)

Room.look={
	dark="Emergency",unfed="Reading lamp",
	-- It hangs on the same line as the field of the machine. While somebody turns the wheel it
	-- goes down to a third, slowly, and the red comes up over it.
	scale=function(ctx,s,now)
		local handles=ctx.world:FindFirstChild("Handles")
		local wheel=handles and handles:FindFirstChild("Crank")
		local rate=wheel and s.night.act==2 and wheel:GetAttribute("Rate") or 0
		local want=1-.65*math.clamp((rate-.1)/.8,0,1)
		local passed=math.clamp(now-(Room.asked or now),0,.25)
		Room.asked=now
		Room.load=want+((Room.load or 1)-want)*math.exp(-passed*1.6)
		return Room.load
	end,
	lead={at=lamp,target=hub,color=RGB(232,128,58),range=60,angle=46,power=16,
		back=.8,round=14,returnAt=V(66,7.5,-116),returnColor=RGB(150,52,30)},
	wide={{at=V(70,14,-103),color=RGB(200,104,66),range=46,power=2}},
	-- FlywheelView: the big red pilot, then the small one inside the end of the engine.
	pilot=lamp,target=hub,angle=46,back=V(83.2,9.6,-101.7),fill=.27,
	red={{power=5,range=46},{power=2.4,range=9},{power=.5,range=8}},
	haze=V(70,9,-116),rake=V(75.6,6.56,-118.6),toward=V(69,6,-110),
	dress={
		-- The numbered disc, painted shadows, bright sills and door posts.
		{"Interior/Flush cover",hide=true},{"Interior/Seal",hide=true},{"Interior/Route medallion",hide=true},
		{"Interior/Cast index",hide=true},{"Interior/Stud",hide=true},
		{"Reserve set/Contact",hide=true},{"Lubricants/Contact",hide=true},{"Air receiver/Contact",hide=true},
		{"Oil separator/Contact",hide=true},{"Armature repair/Contact",hide=true},
		{"Band",hide=true},{"Return",hide=true},
		{"Interior/Porcelain",tint=steel},{"Interior/Gate trim",tint=steel},
		{"Interior/Marker",tint=RGB(58,54,42),material=M.Metal},
		{"Interior/Border",tint=RGB(43,34,27)},{"Interior/Crash strip",tint=iron},
		-- The beams are plain now. They go black with the ceiling they carry.
		{"Interior/Web",tint=RGB(29,28,25)},{"Interior/Flange",tint=RGB(29,28,25)},{"Interior/Socket",tint=RGB(29,28,25)},
		{"Interior/Top course",tint=RGB(29,28,25)},{"Plenum",tint=RGB(24,24,22)},
		{"Interior/Expansion",tint=RGB(15,15,13)},{"Interior/Upstand",tint=RGB(36,35,30)},
		-- The hood over the drums, and the light grey block on it. The wall behind is the screen.
		{"Lubricants/Duct",hide=true},{"Lubricants/Canopy",hide=true},{"Lubricants/Lip",hide=true},
		{"Lubricants/Rib",hide=true},{"Lubricants/Stay",hide=true},{"Lubricants/Anchor",hide=true},
		{"Lubricants/Stencil",hide=true},{"Lubricants/Plate",dim=.32},
		{"Lubricants/End",tint=RGB(43,46,37)},{"Lubricants/Drum",tint=RGB(43,46,37)},
		{"Lubricants/Catch tray",tint=RGB(26,23,18)},{"Lubricants/Bed",tint=RGB(34,39,33)},{"Lubricants/Chock",tint=RGB(34,39,33)},
		{"Lubricants/Swage",tint=iron},{"Lubricants/Rolled edge",tint=iron},
		{"Lubricants/Plug",tint=brass},{"Lubricants/Spout",tint=brass},
		-- The board one stands before for two acts. Its dials are dead, see step.
		{"Starting board/Vellum",tint=RGB(43,35,22)},{"Starting board/Division",tint=RGB(12,11,9)},
		{"Starting board/Nickel rim",tint=steel},{"Starting board/Panel",tint=green},{"Starting board/Cabinet",tint=RGB(35,41,36)},
		{"Starting board/Gear cover",tint=RGB(38,42,36)},{"Starting board/Capstan",tint=bone},{"Starting board/Porcelain fin",tint=bone},
		{"Starting board/Terminal",tint=brass},{"Starting board/Copper bus",tint=RGB(74,42,25)},{"Starting board/Pin",tint=brass},
		{"Starting board/Hinge",tint=steel},{"Starting board/Retainer",tint=steel},{"Starting board/Cap screw",tint=steel},
		{"Starting board/Rolled edge",tint=iron},{"Starting board/Oil curb",tint=iron},{"Starting board/Tie",tint=iron},
		{"Starting board/Gland",tint=steel},{"Starting board/Clip",tint=iron},{"Starting board/Union",tint=RGB(74,42,25)},
		{"Starting board/Plate",dim=.8},
		{"Starting board/Starter air",tint=RGB(38,44,38)},{"Starting board/Elbow",tint=RGB(38,44,38)},{"Starting board/Branch",tint=RGB(38,44,38)},
		{"Inspection lamp/Folded shade",tint=RGB(36,42,36)},{"Inspection lamp/Return",tint=iron},{"Inspection lamp/Ceramic socket",tint=bone},
		{"Scenery/Bus/Plate",at=V(72,10.96,-120.27),tint=RGB(74,52,28)},
		{"Scenery/Bus/Plate",at=V(73.61,8.2,-118.85),dim=.38},{"Scenery/Bus/Plate",at=V(70.39,8.2,-118.85),dim=.38},
		-- The wheel: the plate behind the flags, and what turns inside the rim like a toy.
		{"Scenery/MotorCrank/Plate",hide=true},{"Scenery/MotorCrank/Dial",hide=true},
		{"Scenery/MotorCrank/Flywheel/Pointer",hide=true},
		-- The power board. Its keys and its state stay as they are.
		{"Scenery/BoardL03/Plate",at=V(78.64,10.73,-106),hide=true},
		{"Scenery/BoardL03/Plate",at=V(77.27,11.02,-106),tint=RGB(118,88,40)},
		{"Scenery/BoardL03/Plate",at=V(77.29,8.08,-106),dim=.46},
		-- Engine, bench, regulator and hoist: no cream rods, no red discs, no bright edges.
		{"Reserve set/Hem",tint=iron},{"Reserve set/Cap",tint=RGB(56,48,34)},{"Reserve set/Pressed vent",tint=iron},
		{"Reserve set/Toe",tint=iron},{"Reserve set/Tread",tint=steel},{"Reserve set/Anchor",tint=steel},{"Reserve set/Gland",tint=RGB(74,42,25)},
		{"Reserve set/TurbineCasting/Guard",tint=RGB(58,53,41)},{"Reserve set/TurbineCasting/Rocker",tint=RGB(58,53,41)},
		{"Reserve set/TurbineCasting/Terminal",tint=bone},
		{"Reserve set/TurbineCasting/Boss",tint=iron},{"Reserve set/TurbineCasting/Pulley",tint=RGB(39,38,33)},
		{"Field regulator/Cladding",tint=RGB(41,46,41)},{"Field regulator/Drip",tint=iron},{"Field regulator/Blade",tint=RGB(52,51,45)},
		{"Field regulator/Seam",tint=iron},{"Field regulator/Cap screw",tint=steel},{"Field regulator/Elbow",tint=RGB(38,42,36)},
		{"Field regulator/Flange",tint=iron},{"Field regulator/Frame",tint=RGB(35,41,36)},
		{"Overhead hoist/Stop",tint=RGB(60,31,22)},{"Overhead hoist/Gear",tint=iron},{"Overhead hoist/Block",tint=RGB(60,31,22)},
		{"Overhead hoist/Drum",tint=RGB(38,42,36)},{"Overhead hoist/Boss",tint=steel},{"Overhead hoist/Roller",tint=steel},
		{"Overhead hoist/Seat",tint=iron},{"Overhead hoist/Hook",tint=steel},{"Overhead hoist/Pin",tint=steel},
		{"Armature repair/Felt",tint=RGB(47,51,41)},{"Armature repair/Paper",dim=.45},{"Armature repair/Blank",dim=.45},
		{"Armature repair/Cap",tint=iron},{"Armature repair/Can",tint=RGB(60,31,22)},
		{"Pressure fittings",dim=.48},
		{"Air receiver/Vellum",tint=RGB(88,78,56)},{"Oil separator/Vellum",tint=RGB(88,78,56)},
		{"Air receiver/Sight",tint=RGB(62,56,40)},{"Oil separator/Sight",tint=RGB(62,56,40)},
		{"Air receiver/Graduation",tint=steel},{"Oil separator/Graduation",tint=steel},
		-- Wet black glass, and nothing to be seen behind it.
		{"Interior/Glazing",tint=RGB(9,11,11),gloss=.1},{"Interior/Well",tint=RGB(6,7,8)},
		{"Interior/Side",tint=RGB(17,18,17)},{"Interior/Flashing",tint=RGB(17,18,17)},{"Interior/Coping",tint=steel},
		{"Interior/Louvre",tint=iron},{"Interior/Mullion",tint=iron},{"Interior/Transom",tint=iron},{"Interior/Coupling",tint=iron},
		{"Interior/Jet",tint=brass},{"Interior/Fin",tint=iron},{"Interior/Lip",tint=iron},{"Interior/Sprinkler",tint=RGB(60,31,22)},
	},
}
Room.walks={L03_L06={dark="Standby",sconce=V(84.4,6.1,-59.94),aim=V(79,6,-65),
	cold={center=V(79,7,-52),half=V(6,10,32)}},
}

function Room.spin(night)
	local state=night.rooms and night.rooms.L03
	if state then return state.spin end
	return night.rate and night.rate.spin
end

-- How bright the wall behind the hook is. Nothing else stands in that beam.
Room.patch=5

local function plain(folder,name,size,at,shape)
	local p=Instance.new("Part")
	p.Name,p.Size,p.CFrame,p.Shape=name,size,at,shape
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	p.Parent=folder
	return p
end

function Room.new(ctx)
	local folder=Instance.new("Folder")
	folder.Name="Generator lamps"
	local self=setmetatable({ctx=ctx,folder=folder,dials={},shown=-1},Room)
	self.lens=plain(folder,"Bed lens",V(.36,.36,.36),C(lamp),Enum.PartType.Ball)
	self.window=plain(folder,"Bench lens",V(.05,.8,.46),C(88.42,15.11,-90.43),Enum.PartType.Block)
	for i,at in dials do
		self.dials[i]={level=0,part=plain(folder,"Dial glow",V(.006,1.6,1.6),C(at)*CFrame.Angles(0,math.pi/2,0),Enum.PartType.Cylinder)}
		self.dials[i].part.Transparency=1
		-- The little lamp sits at the foot of the dial. Its upper half stays in the dark.
		local ui=Instance.new("SurfaceGui")
		ui.Face,ui.CanvasSize,ui.LightInfluence=Enum.NormalId.Left,Vector2.new(64,64),0
		ui.MaxDistance,ui.Enabled,ui.Parent=60,false,self.dials[i].part
		local soot=Instance.new("Frame")
		soot.Size,soot.BorderSizePixel,soot.BackgroundColor3=UDim2.fromScale(1,1),0,RGB(9,7,5)
		soot.Parent=ui
		local corner=Instance.new("UICorner")
		corner.CornerRadius,corner.Parent=UDim.new(.5,0),soot
		local fade=Instance.new("UIGradient")
		fade.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.08),NumberSequenceKeypoint.new(.5,.38),
			NumberSequenceKeypoint.new(.86,.86),NumberSequenceKeypoint.new(1,.62)})
		fade.Rotation,fade.Parent=90,soot
		self.dials[i].ui=ui
	end
	local holder=plain(folder,"Bench glow",V(.1,.1,.1),CFrame.lookAt(bench,patch),Enum.PartType.Block)
	holder.Transparency=1
	local glow=Instance.new("SpotLight")
	glow.Face,glow.Angle,glow.Range,glow.Color=Enum.NormalId.Front,58,26,RGB(226,134,62)
	glow.Shadows,glow.Enabled,glow.Brightness,glow.Parent=false,false,0,holder
	self.glow=glow
	return self
end

-- Dead glass is not black. It has the brown of the last forty years on it.
local function shine(part,color,level)
	part.Material=if level>.02 then M.Neon else M.SmoothPlastic
	part.Color=RGB(26,22,17):Lerp(color,math.clamp(level,0,1))
end

function Room:step(dt)
	local ctx=self.ctx
	local rooms=ctx.roomLight
	local s=ctx.state
	local live=rooms and rooms.on and s and s.night
	if self.live~=live then
		self.live=live
		self.folder.Parent=if live then workspace else nil
		if live and self.kit~=rooms.kit then
			self.kit=rooms.kit
			self.kit:track(self.glow)
		end
	end
	if not live then return end
	local lead=rooms.leads and rooms.leads.L03
	local power=rooms.sets.L03.lead.power
	local level=if lead and lead.Enabled then math.clamp(lead.Brightness/power,0,1) else 0
	if math.abs(level-self.shown)>.01 or level==0 and self.shown~=0 then
		self.shown=level
		shine(self.lens,RGB(255,176,96),level)
		shine(self.window,RGB(150,82,34),level)
		self.glow.Enabled,self.glow.Brightness=level>0,Room.patch*level
	end
	local facts=s.night.facts or {}
	for i,row in self.dials do
		local want=if facts["third"..i] then 1 else 0
		if row.level==want then continue end
		local step=math.clamp(dt,0,.25)/(if want==1 then 1.4 else .3)
		row.level=if want>row.level then math.min(1,row.level+step) else math.max(0,row.level-step)
		local k=row.level*row.level*(3-2*row.level)
		row.part.Transparency=if k==0 then 1 else 1-.8*k
		shine(row.part,RGB(98,53,17),k)
		row.ui.Enabled=k>0
	end
end

function Room:destroy()
	if self.kit then self.kit:forget(self.glow) end
	self.folder:Destroy()
end
return Room
