-- The hand, flywheel flags, pressure gauge, shutter and motor sound all
-- have owners. This view takes its time from them, never the reverse.
local Room={}
Room.__index=Room
local V,C,A,RGB=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local pi,sin,clamp=math.pi,math.sin,math.clamp
local hub=V(99.42,7.54,-4)
local M=Enum.Material
local rusted=M.CorrodedMetal
local iron,orange,paper=RGB(44,47,41),RGB(145,61,23),RGB(155,143,110)

-- The fire of this room burns behind the blades. What they leave of it lies on the floor as far
-- as the west door, and whoever turns the wheel turns that. On its motor, and for whoever has asked
-- for less, no blade throws a shadow (ShadowScreens). The lamp goes down to a third then, or it
-- would be a flood. Without the skins it hangs in front of the hub, and is as weak as it was there.
-- The motor drives six blades across the lit dish, nine a second, and that is a strobe for whoever
-- looks into it. So the dish and the glass of the lamp go as good as dark before it is up to speed.
local GLOW=12
local function spinning(ctx,s)
	return (s.night.facts.fan and not ctx.settings.reduced
		and not (s.night.act==6 and s.jobs and s.jobs.ventilation==false)) and true or false
end
Room.look={
	scale=function(ctx,s,now)
		local screens=ctx.roomLight and ctx.roomLight.screens
		local want=if not screens or not screens.fitted then .09 elseif screens.steady then .38 else 1
		local passed=clamp(now-(Room.asked or now),0,.25)
		Room.asked=now
		Room.burns=want+((Room.burns or want)-want)*math.exp(-passed*1.1)
		local hot=if spinning(ctx,s) then .03 else 1
		Room.hot=hot+((Room.hot or hot)-hot)*math.exp(-passed*(if hot<1 then 3.2 else .8))
		Room.look.lead.back=GLOW*Room.hot
		return Room.burns
	end,
	lead={at=V(101.2,9.6,-2.8),target=V(80,-1.4,-4),color=RGB(255,118,58),range=60,angle=104,power=34,
		-- Only the dish behind the blades. It is hot round the lamp and black at the foot.
		back=GLOW,round=6.5,returnAt=V(100.5,8.2,-3.4),returnColor=RGB(255,116,52)},
	wide={{at=V(80,13,0),color=RGB(255,130,80),range=46,power=1.2}},
	haze=V(97,9,-3.5),drip=V(74.6,6,-1.3),
	dress={
		-- Nothing pale hangs before the fire. What the wheel is for, the cardboard beside it says.
		{"Scenery/MotorFan/Plate",hide=true},
		{"Extraction plenum/Gusset",at=V(101.01,2.95,-8.61),hide=true},{"Extraction plenum/Gusset",at=V(101.01,12.13,-8.61),hide=true},
		{"Extraction plenum/Gusset",at=V(101.01,2.95,.61),hide=true},{"Extraction plenum/Gusset",at=V(101.01,12.13,.61),hide=true},
		{"Scenery/MotorFan/Flywheel/Rim/Mark",tint=RGB(108,100,78)},
		{"Scenery/MotorFan/Flywheel/Pointer",tint=RGB(70,58,38),material=M.Metal},
		-- The old lamp on its arm, dead. A bracket against the light, no red box.
		{"Extraction plenum/Gusset",tint=RGB(28,28,24)},{"Extraction plenum/Arm",tint=RGB(28,27,23),material=rusted},{"Extraction plenum/Tie",tint=RGB(34,32,28),material=M.Metal},
		{"Extraction plenum/Drop",tint=RGB(28,27,23),material=rusted},{"Extraction plenum/Box",tint=RGB(38,25,19),material=rusted},
		{"Extraction plenum/Rain hood",tint=RGB(36,36,31),material=M.Metal},{"Extraction plenum/Lens",tint=RGB(44,21,16)},
		-- The clutch. Cast iron under old green, the yellow only where nobody has touched it.
		{"Scenery/IndexClutch/DialHead",tint=RGB(27,31,26),material=M.Metal},{"Scenery/IndexClutch/Column",tint=RGB(26,29,25),material=M.Metal},
		{"Scenery/IndexClutch/Foot",tint=RGB(24,24,21),material=rusted},{"Scenery/IndexClutch/Column shoe",tint=RGB(34,37,32),material=rusted},
		{"Scenery/IndexClutch/Hood return",tint=RGB(30,31,26),material=M.Metal},{"Scenery/IndexClutch/Drip lip",tint=RGB(34,34,29),material=M.Metal},
		{"Scenery/IndexClutch/Apron",tint=RGB(27,31,26),material=M.Metal},{"Scenery/IndexClutch/Knuckle",tint=RGB(50,47,40),material=M.Metal},
		{"Scenery/IndexClutch/Cover screw",tint=RGB(66,60,49),material=M.Metal},{"Scenery/IndexClutch/Anchor cap",tint=RGB(60,54,43),material=M.Metal},
		{"Scenery/IndexClutch/Vent fold",tint=RGB(34,38,33),material=M.Metal},{"Scenery/IndexClutch/Legend bed",tint=RGB(52,46,34),material=M.Metal},
		{"Scenery/IndexClutch/Bezel/Rim",tint=RGB(66,61,50),material=M.Metal},{"Scenery/IndexClutch/Bezel/Face",tint=RGB(92,84,62)},
		{"Scenery/IndexClutch/Pointer",tint=RGB(112,44,27),material=M.Metal},
		{"Scenery/IndexClutch/Plate",says="CLUTCH",tint=RGB(92,69,34),material=M.Metal},
		{"Scenery/IndexClutch/Plate",says="MATCH",dim=.7},
		{"Scenery/IndexClutch/Plate",tint=RGB(104,86,52),material=M.Metal},
		-- Cards on the benches and the drawer.
		{"Scenery/ToolBoard/Plate",says="SERVICE",dim=.7},{"Scenery/ToolBoard/Plate",says="SQUARE",dim=.5},
		{"Scenery/DrawerTools/Plate",dim=.5},{"Scenery/ToolBoard/Forging",dim=.4},{"Scenery/ToolBoard/Boss",dim=.4},
		{"Fitting bench/Loose washers",dim=.45},
		-- Two dead inspection lamps over bench and lathe.
		{"Inspection lamp/Folded shade",tint=RGB(38,43,37),material=M.Metal},{"Inspection lamp/Return",tint=RGB(56,53,45),material=M.Metal},
		{"Inspection lamp/Ceramic socket",tint=RGB(96,88,68)},{"Inspection lamp/Diffuser",tint=RGB(44,44,39)},
		-- The floor is one slab, and the frame of the building is dark.
		{"Interior/Expansion",tint=RGB(15,15,13)},{"Interior/Upstand",tint=RGB(31,30,26)},
		{"Interior/Top course",tint=RGB(40,39,34)},{"Interior/Socket",tint=RGB(44,40,34),material=rusted},
		{"Interior/Web",tint=RGB(44,42,37),material=rusted},{"Interior/Flange",tint=RGB(44,42,37),material=rusted},
		{"Interior/Border",tint=RGB(43,34,27)},{"Interior/Crash strip",tint=RGB(44,43,38)},{"Interior/Lap",tint=RGB(30,30,26)},
		{"Interior/Wireway",tint=RGB(42,42,37)},{"Interior/Reveal",tint=RGB(48,46,40),material=M.Metal},{"Interior/Weather seal",tint=RGB(34,33,29)},
		{"Interior/Marker",tint=RGB(58,54,42),material=M.Metal},
		{"Interior/Mullion",tint=RGB(34,35,31),material=M.Metal},{"Interior/Transom",tint=RGB(34,35,31),material=M.Metal},
		{"Interior/Side",tint=RGB(24,25,23)},{"Interior/Flashing",tint=RGB(30,30,27)},{"Interior/Coping",tint=RGB(44,43,37)},
		{"Interior/Coupling",tint=RGB(46,44,38)},{"Interior/Louvre",tint=RGB(40,41,37),material=M.Metal},
		{"Contactors/Cassette",tint=RGB(26,28,26)},
	},
}
local west=A(0,pi/2,0)
local pieces={
	Packing={at=V(100.46,4.96,-5.89)},
	OrangeStrip={at=V(99.90,5.21,-5.43),floor=V(89,.12,-4),delay=.03,time=1.56,yaw=-.83,flutter=.57,plain=.041},
	PassCord={at=V(99.92,5.13,-6.63),floor=V(91,.095,-6.3),delay=.24,time=1.04,yaw=.61,flutter=.11,plain=.041},
	RopeEnd={at=V(99.93,4.98,-4.84),floor=V(92,.21,-2),delay=.13,time=.96,yaw=-.41,flutter=.14,plain=.081},
	ChildDrawing={at=V(99.86,4.55,-5.89),floor=V(94.3,.03,-1.9),delay=.71,time=2.58,yaw=-1.31,flutter=.48,plain=.027,slide=true},
}

-- In the native set the black duct is solid. Put the cloth just in
-- front of the stays, on the same side of the hub as the torn grille.
local function plain(name,home)
	local model=Instance.new("Model")
	model.Name=name
	local function piece(x,y,z,w,h,d,colour,angle)
		local p=Instance.new("Part")
		p.LocalTransparencyModifier=0
		p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
		p.Size=V(w,h,d)
		p.CFrame=home*C(x,y,z)*A(0,0,angle or 0)
		p.Color,p.Material=colour,Enum.Material.Fabric
		p.Parent=model
	end
	if name=="Packing" then
		piece(0,0,0,2.9,1.17,.17,RGB(82,60,39),-.14)
		piece(.16,.26,-.09,2.5,.48,.11,orange,.17)
		piece(-.25,-.21,-.1,2,.36,.11,iron,-.08)
	elseif name=="OrangeStrip" then
		piece(0,0,0,1.38,.32,.058,orange,.16)
		piece(.53,.05,-.03,.48,.24,.06,RGB(119,45,16),-.25)
	elseif name=="RopeEnd" then
		piece(0,0,0,.16,1.09,.14,RGB(103,77,49),.25)
	elseif name=="PassCord" then
		piece(0,-.27,0,.54,.63,.06,paper,-.09)
		piece(.09,-.2,-.036,.17,.21,.02,iron)
		piece(0,-.45,-.036,.37,.04,.02,iron)
		for _,side in {-1,1} do piece(.09*side,.31,0,.055,.61,.05,iron,.23*side) end
	else
		piece(0,0,0,1.02,.75,.032,paper)
		piece(-.21,-.09,-.02,.34,.28,.014,RGB(98,98,77))
		for _,side in {-1,1} do piece(-.21+.112*side,.14,-.027,.32,.04,.02,orange,-.65*side) end
		for i,x in {.12,.31} do
			local y=.22-.11*(i-1)
			piece(x,y,-.03,.075,.075,.02,iron)
			piece(x,y/2-.1,-.03,.027,y+.12,.02,orange)
			piece(x,y-.135,-.04,.15,.024,.02,iron,.14)
			for _,side in {-1,1} do piece(x+.04*side,-.18,-.03,.024,.15,.02,iron,.62*side) end
		end
	end
	model.WorldPivot=home
	return model
end

local function restore(item)
	if item.ours then item.model:Destroy()
	elseif item.model.Parent then
		item.model:PivotTo(item.home)
		for p,alpha in item.alpha do if p.Parent then p.LocalTransparencyModifier=alpha end end
	end
end

local function attach(self,name,spec,skins)
	local mesh=skins and skins:FindFirstChild(name)
	local item=self.items[name]
	if item and item.model.Parent and item.mesh==mesh then return item end
	if item then restore(item) end
	local at=spec.at
	local home=if mesh then mesh:GetPivot() else C(if name=="Packing" then 99.08 else 98.81,at.Y,at.Z)*west
	local model=mesh or plain(name,home)
	if not mesh then model.Parent=self.group end
	item={model=model,mesh=mesh,ours=not mesh,home=home,alpha={}}
	if spec.floor then
		local at=spec.floor
		if not mesh then at=V(at.X,spec.plain,at.Z) end
		item.landed=C(at)*west*A(0,spec.yaw,0)*A(pi/2,0,0)
	end
	for _,p in model:GetChildren() do
		if p:IsA("BasePart") then item.alpha[p]=p.LocalTransparencyModifier end
	end
	self.items[name]=item
	return item
end

local function place(item,frame)
	local hidden=frame==nil
	if item.hidden~=hidden then
		for p,alpha in item.alpha do p.LocalTransparencyModifier=if hidden then 1 else alpha end
		item.hidden=hidden
	end
	if frame and item.frame~=frame then
		item.model:PivotTo(frame)
		item.frame=frame
	end
end

local function flight(item,spec,age,reduced,load)
	if age>=3.3 then return item.landed end
	-- A short inward tug with the last ratchet. A stalled hand holds
	-- exactly that fold. The cloth goes into the duct, the contents blow out.
	local caught=item.home
	if not reduced and load>0 then
		local fold=pieces.Packing.at
		caught=C(fold+V(.16,.18,0)*load)*A(-.18*load,0,0)*C(-fold)*caught
	end
	if not spec.floor then
		-- The last fold holds the page until the blade lets it go.
		local pull=math.max(0,age-pieces.ChildDrawing.delay)
		if pull>=.24 then return nil end
		return if reduced then caught else caught*C(0,pull*2,pull*4)
	end
	local t=clamp((age-spec.delay)/spec.time,0,1)
	if t==0 then return caught end
	local landed=item.landed
	if t==1 or reduced then return landed end
	-- The page skims over the flags, catches once on the wet concrete
	-- and slides the last stud. Keep the printed side up.
	if spec.slide then
		local contact=landed+V(-.48,0,-1.24)
		if t>.8 then return contact:Lerp(landed,1-((1-t)*5)^2) end
		landed=contact
		t/=.8
	end
	local lift=sin(t*pi)
	local sway=spec.flutter*lift
	local bank=sway*sin(5*pi*t)
	local arc=if spec.slide then 3.22 else 2.92
	local drift=if spec.slide then -1.15*lift else 0
	return caught:Lerp(landed,t)*A(bank,0,sway)+V(drift,arc*lift+.5*bank,sway)
end

-- Take the load on the next blade. During the first quarter second
-- the cloth and rope tear. The pass and page follow through the gap.
-- Give the motor half a second to run up once the paper is through.
local function runUp(hand,t)
	local pitch=pi/3
	local bite=hand+(.5-hand)%pitch*math.min(1,t/.25)
	local free=math.max(0,t-.9)
	local ramp=math.min(free,.5)
	return bite+.635*t+(9.6-.635)*(ramp*ramp+free-ramp)
end

local function stop(self)
	for part,home in self.rotor do
		if part.Parent then part.CFrame=home.frame part.CastShadow=home.cast end
	end
	table.clear(self.rotor)
	self.casting,self.angle=nil,nil
	for _,item in self.items do restore(item) end
	table.clear(self.items)
	if self.group then self.group:Destroy() self.group=nil end
	if self.hook and self.hook.Parent then self.hook:PivotTo(self.hang) end
	if self.lens and self.lens.part.Parent then self.lens.part.Color=self.lens.color end
	self.hook,self.lamp,self.lens=nil,nil,nil
end

local function rotate(self,casting,angle)
	if self.casting==casting and self.angle==angle then return end
	self.angle=angle
	if self.casting~=casting then
		self.casting=casting
		for _,p in casting:GetChildren() do
			if p.Name=="Blade" or p.Name=="Spinner" then
				self.rotor[p]={frame=p.CFrame,cast=p.CastShadow}
			end
		end
	end
	local turn=C(hub)*A(-angle,0,0)*C(-hub)
	for p,home in self.rotor do
		if p.Parent then
			p.CastShadow=false
			p.CFrame=turn*home.frame
		end
	end
end

-- The hook before the fan never hangs quite still, and its shadow is on the canvas at the door.
-- When everything holds its breath it does too. It is a skin and nothing else, over every head.
local function sway(self,skins,now,most)
	local hook=skins and skins:FindFirstChild("FanHook")
	if hook~=self.hook then
		self.hook,self.hang=hook,hook and hook:GetPivot()
		self.lean,self.reach,self.swung=0,0,now
	end
	if not hook then return end
	local passed=clamp(now-self.swung,0,.25)
	self.swung=now
	self.reach+=(most-self.reach)*(1-math.exp(-passed*(if most<self.reach then 1.4 else .25)))
	if most==0 and self.reach<.002 then self.reach=0 end
	local lean=self.reach*sin(now*1.31)
	-- A tenth of a degree is an eighth of an inch at the hook. Less is not worth a new shadow.
	if math.abs(lean-self.lean)<.0018 and (lean~=0 or self.lean==0) then return end
	self.lean=lean
	hook:PivotTo(self.hang*A(lean*.35,0,lean))
end

-- The glass of the lamp behind the blades is Neon and knows nothing of the light beside it.
local function glass(self,skins)
	local lamp=skins and skins:FindFirstChild("BulkheadLamp")
	if lamp~=self.lamp then
		self.lamp,self.lens,self.shown=lamp,nil,1
		for _,p in if lamp then lamp:GetChildren() else {} do
			if p:IsA("BasePart") and p:GetAttribute("Surface")=="Lamp" then self.lens={part=p,color=p.Color} end
		end
	end
	local hot=Room.hot or 1
	if not self.lens or math.abs(hot-self.shown)<.02 and hot~=1 or self.shown==hot then return end
	self.shown=hot
	local c=self.lens.color
	self.lens.part.Color=Color3.new(c.R*hot,c.G*hot*hot,c.B*hot*hot)
end

function Room.new(ctx)
	return setmetatable({ctx=ctx,items={},rotor={}},Room)
end

function Room:step()
	local ctx=self.ctx
	local s,me=ctx.state,ctx.me
	local n=s and s.night
	if not n or s.phase~="Active" or not me or me.life~="Up" or me.rejoining or ctx.climb and ctx.climb.on then
		stop(self)
		return
	end
	if self.epoch~=s.epoch then
		stop(self)
		self.epoch=s.epoch
		self.paper=nil
	end
	local camera=workspace.CurrentCamera
	local nearby=me.room=="L06" or camera and (camera.CFrame.Position-hub).Magnitude<70
	local room=nearby and ctx.world.Scenery:FindFirstChild("L06")
	local shell=room and room:FindFirstChild("Extraction plenum")
	local casting=shell and shell:FindFirstChild("ExhaustCasting")
	if not casting then stop(self) return end
	if self.casting~=casting then stop(self) end
	if not self.group then
		self.group=Instance.new("Folder")
		self.group.Name="Fan contents"
		self.group.Parent=workspace
	end
	local row=n.rooms and n.rooms.L06
	local now=ctx.now()
	local reduced=ctx.settings.reduced
	local screens=ctx.roomLight and ctx.roomLight.screens
	local angle=if screens then screens.angle else 0
	local stopped=n.act==6 and s.jobs and s.jobs.ventilation==false
	if n.facts.fan and not stopped then
		if row and row.release then angle=runUp(angle,math.max(0,now-row.release))
		else angle+=9.6*now end
	end
	rotate(self,casting,if reduced or stopped then 0 else angle%(2*pi))
	local age=-1
	if row and row.saved=="caught" and n.facts.fan then
		age=if row.release then now-row.release else math.huge
	end
	local fan=ctx.world.Handles:FindFirstChild("Fan")
	local progress=if n.facts.fan then 1 else fan and fan:GetAttribute("At") or 0
	local load=clamp(progress*3-2,0,1)^2
	local skins=workspace:FindFirstChild("Skins_L06")
	for name,spec in pieces do
		local item=attach(self,name,spec,skins)
		place(item,if row and row.saved=="clear" then nil else flight(item,spec,age,reduced,load))
	end
	local dread=ctx.dread
	local held=reduced or s.paused or dread and dread.hushed and (dread.clock or 0)<dread.hushed
	glass(self,skins)
	sway(self,skins,now,if held then 0 elseif n.facts.fan and not stopped then .055 else .03)
	if me.room~="L06" or s.paused then return end
	-- The drum drives the cut every night. There is no room draw before release.
	if ctx.dread and ctx.dread.hush and not n.facts.fan and fan then
		local rate=math.abs(fan:GetAttribute("Rate") or 0)
		local pace=rate*(fan:GetAttribute("Lap") or 1/24)*(fan:GetAttribute("Gain") or 1)
		if rate>.01 and (load>.30 or 1-progress<pace*3.4) then ctx.dread:hush(.3) end
	end
	if age>=2.77 and age<3.02 and not self.paper then
		self.paper=true
		local mix=ctx.audio and ctx.audio.mix
		local at=pieces.ChildDrawing.floor
		if mix and mix.record and mix:record("b_paper_hand",at,12,.13,.87,1) then return end
		if ctx.dread and ctx.dread.foley then ctx.dread:foley("Slap",at,.07,.76) end
	end
end

Room.destroy=stop
return Room
