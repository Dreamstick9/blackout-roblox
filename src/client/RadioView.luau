--!nonstrict
-- The set in Security, the cabinet in Medical, the glass between there and the
-- Laboratory, and the rack. What each of them looks like while it is being worked.
--
-- HaulView already moves whatever a hand is on, with the needle, the volume knob and
-- the numbers that go along with it. This is the rest: what is warm, what trembles,
-- what is written down, how far the reagent leans and where the pressure is.
--
-- The cloth over the speaker moves when the set is talking. When something else is
-- talking it does not, and nothing is written on the pad.
local package=script.Parent
local Bank=require(package:WaitForChild("DreadBank",10))
local View={}
View.__index=View
local V,C,A,RGB=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local UP,FLAT=Vector3.yAxis,V(1,0,1)
local noise,sin,abs,clamp,exp,rad=math.noise,math.sin,math.abs,math.clamp,math.exp,math.rad
local GROUP="Blackout.S01"
local LAB,DESK="L02","L08"
local ember,coal,lamp=RGB(214,122,46),RGB(41,31,24),RGB(255,168,92)
-- Seconds. Valves take their time to come up and nothing at all to go.
local WARM,COLD,DIE=2.4,1.7,.09
local PENCIL=.34
-- How loud the set is with a hand on it, and how fast it gets there and back again. The
-- same as the server's, so that it comes up under the hand and not a trip later.
local HELD,RISE,SINK=.6,1,1.6
View.Held=HELD
local SWING=1.15
-- The same sum the server spills by, out of the same table. At one it is over the lip.
local GRID,SPAN=.05,4
local LEAN=rad(22)
local SPILL=1
View.Lean,View.Spill=LEAN,SPILL

-- What this act sounds like where nobody has said anything better. {recording,
-- amount, pitch, delay}. Dread has its own table and its word is the last one.
View.Cues={
	SetCut={{"Static",.7,.8},{"Close",.9,.9,.03}},
	SetFalter={{"MotorDown",.7,.42},{"PowerOut",.4,.6,.1},{"Creak",.5,.5,.4}},
	SetSteady={{"PowerOut",.18,1.9},{"Clang",.12,2.2,.05}},
	SetDark={{"Slam",.6,.9},{"PowerOut",1,.8,.03},{"MotorDown",.9,.36,.1}},
	SetLight={{"Slam",.5,1.3},{"PowerOut",.35,1.6,.04}},
	DigitHeard={{"Grit",.16,2.3},{"Grit",.13,2.6,.12}},
	DoubleClick={{"Clang",.3,1.7},{"Clang",.24,2.1,.11}},
	SetCrackle={{"Static",.7,1.4},{"Static",.45,.8,.35}},
	CodeWrong={{"Whine",.8,.42},{"Clang",.9,1.3},{"Whine",.7,.42,.2},{"Clang",.6,1.2,.24}},
	CodeRight={{"Clang",.5,.9},{"Hinge",.8,1.1,.18},{"Hinge",.6,.92,.4}},
	Refill={{"Clang",.12,2.6},{"Drip2",.3,1.2,.08}},
	GlassSeat={{"Clang",.55,1.5},{"Drip1",.5,.8,.1}},
	GlassRing={{"Clang",.44,2.2},{"Clang",.18,2.15,.16}},
	RackBand={{"Clang",.3,2.1}},
	RackKnock={{"Clang",.8,.6},{"Clang",.8,.55,.24},{"Groan3",.45,1.3,.38}},
	RackDone={{"Slam",.5,1.4},{"MotorDown",.7,.8,.05},{"Clang",.7,.7,.3}},
	BreakerIn={{"Slam",.6,1.3},{"PowerOut",.4,1.5,.04}},
	LampSag={{"MotorDown",.9,.5},{"PowerOut",.5,.6,.1}},
}

local function node(kind,name,parent)
	local n=Instance.new(kind)
	n.Name=name
	n.Parent=parent
	return n
end
local function wire(from,to,parent)
	local w=Instance.new("Wire")
	w.Name="Feed"
	w.SourceInstance,w.TargetInstance=from,to
	w.Parent=parent
end
local function ease(t) t=clamp(t,0,1) return t*t*(3-2*t) end

-- One place for the rack to hiss from.
local function speaker(self)
	local pin=node("Part","Rack",self.folder)
	pin.Anchored,pin.Transparency,pin.Size=true,1,V(.1,.1,.1)
	pin.CanCollide,pin.CanTouch,pin.CanQuery,pin.CastShadow=false,false,false,false
	local tone=node("AudioFilter","Tone",pin)
	tone.FilterType=Enum.AudioFilterType.Lowpass24dB
	tone.Frequency,tone.Q=5200,.7
	local mouth=node("AudioEmitter","Mouth",pin)
	mouth.AudioInteractionGroup=GROUP
	mouth.DistanceAttenuationMode=Enum.DistanceAttenuationMode.Custom
	mouth:SetDistanceAttenuation({[0]=1,[5]=1,[16]=.6,[34]=.24,[56]=0})
	wire(tone,mouth,pin)
	return {part=pin,tone=tone,bus={input=tone,gain=1},cut=5200}
end

function View.new(ctx)
	local folder=Instance.new("Folder")
	folder.Name="BlackoutRadio"
	folder.Parent=workspace
	local self=setmetatable({ctx=ctx,folder=folder,clock=0,heat=0,look=0,swell=0,marks={},steam=0,rate=0,shown=0,
		slosh={x=0,z=0,vx=0,vz=0,tilt=0},track={},pools={},steamAt=0},View)
	self.out=speaker(self)
	self.rays=RaycastParams.new()
	self.rays.IncludeInstances={ctx.world:FindFirstChild("Scenery"),ctx.world:FindFirstChild("Gates")}
	self.rack=Bank.Rack.new(self.out.part,{Hiss=1,WheelLow=1})
	local works=typeof(package)=="Instance" and package:FindFirstChild("DreadWorks") or typeof(package)~="Instance" and package.DreadWorks
	local ok,known=pcall(function() return works and require(works).Cues end)
	self.known=if ok and type(known)=="table" then known else {}
	return self
end

-- The set ---------------------------------------------------------------------------
-- A page off the block on the desk, leaning on the cloth, with four boxes printed on
-- it. Whoever has the dial has a pencil in the other hand.
local function pad(self,base)
	local p=Instance.new("Part")
	p.Name="Pad"
	p.Size,p.Color,p.Material=V(.98,.56,.02),RGB(196,186,154),Enum.Material.Cardboard
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	self.padHome=base*C(.64,3.07,-.55)*A(rad(21),0,rad(-2))
	p.CFrame=self.padHome
	local ui=Instance.new("SurfaceGui")
	ui.Name,ui.Face="Page",Enum.NormalId.Front
	ui.SizingMode,ui.PixelsPerStud=Enum.SurfaceGuiSizingMode.PixelsPerStud,170
	ui.LightInfluence,ui.MaxDistance=.9,26
	ui.Parent=p
	local function text(name,words,size,font,x,y,ink)
		local t=Instance.new("TextLabel")
		t.Name=name
		t.BackgroundTransparency=1
		t.AnchorPoint,t.Position=Vector2.new(.5,.5),UDim2.fromScale(x,y)
		t.Size=UDim2.fromScale(.24,.5)
		t.Font,t.TextSize,t.Text,t.TextColor3=font,size,words,ink
		t.Parent=ui
		return t
	end
	local head=text("Head","MED. CABINET",13,Enum.Font.SpecialElite,.5,.14,RGB(74,66,52))
	head.Size=UDim2.fromScale(.9,.2)
	self.cells={}
	for i=1,4 do
		local x=.14+(i-1)*.24
		local box=Instance.new("Frame")
		box.Name="Box"
		box.AnchorPoint,box.Position,box.Size=Vector2.new(.5,.5),UDim2.fromScale(x,.6),UDim2.fromScale(.2,.6)
		box.BackgroundTransparency=1
		local edge=Instance.new("UIStroke")
		edge.Color,edge.Thickness,edge.Transparency=RGB(96,84,64),1.4,.25
		edge.Parent=box
		box.Parent=ui
		local ink=text("Digit"..i,"",46,Enum.Font.PermanentMarker,x,.6,RGB(34,34,44))
		ink.TextTransparency=1
		ink.Rotation=({-4,3,-2,5})[i]
		self.cells[i]={label=ink,shown="",at=-9}
	end
	p.Parent=self.folder
	self.pad=p
end

local function find(self)
	local scenery=self.ctx.world:FindFirstChild("Scenery")
	if not scenery then return end
	local model=scenery:FindFirstChild("Radio")
	if model and model~=self.radio and model:FindFirstChild("Glow") then
		self.radio=model
		self.glow,self.cloth=model.Glow,model:FindFirstChild("Cloth")
		self.clothHome=self.cloth and self.cloth.CFrame
		self.fires={}
		for _,p in model:GetChildren() do if p.Name=="Filament" then table.insert(self.fires,p) end end
		self.lit,self.dark=self.glow:GetAttribute("Lit") or ember,self.glow:GetAttribute("Dark") or coal
		local at=self.glow:FindFirstChild("Lamp") or self.glow
		local light=Instance.new("PointLight")
		light.Name="Dial"
		light.Color,light.Range,light.Brightness,light.Shadows,light.Enabled=lamp,10,0,false,false
		light.Parent=at
		self.light=light
		self.drawn=nil
		if self.pad then self.pad:Destroy() end
		pad(self,model.WorldPivot)
	end
	local gauge=scenery:FindFirstChild("RackGauge")
	if gauge and gauge~=self.gauge and gauge:FindFirstChild("Needle") then
		self.gauge,self.needle=gauge,gauge.Needle
		local hub=self.needle:FindFirstChild("Hub")
		self.vent=hub and hub:FindFirstChild("Steam")
		if self.vent then
			local e=Instance.new("ParticleEmitter")
			e.Name="Vent"
			e.Enabled,e.Rate=false,0
			e.Texture="rbxasset://textures/particles/smoke_main.dds"
			e.Color=ColorSequence.new(RGB(176,180,178))
			e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.12),NumberSequenceKeypoint.new(1,1.5)})
			e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.55),NumberSequenceKeypoint.new(.4,.8),NumberSequenceKeypoint.new(1,1)})
			e.Lifetime,e.Speed=NumberRange.new(.7,1.5),NumberRange.new(2.4,4)
			e.SpreadAngle,e.Drag,e.LightInfluence=Vector2.new(16,16),1.2,1
			e.Acceleration=V(0,1.6,0)
			e.Parent=self.vent
			self.jet=e
		end
		self.out.part.Position=gauge.WorldPivot.Position
		self.turned=nil
	end
	local cabinet=scenery:FindFirstChild("Reagent")
	if cabinet and cabinet~=self.cabinet and cabinet:FindFirstChild("DoorL") then
		self.cabinet=cabinet
		self.leaves={cabinet.DoorL,cabinet:FindFirstChild("DoorR")}
		self.windows,self.glows={},nil
		for i=1,4 do
			local window=cabinet:FindFirstChild("Window"..i,true)
			local face=window and window:FindFirstChild("Print")
			if face then table.insert(self.windows,face) end
		end
		-- However it was found is how it has been for a while.
		self.open=cabinet:GetAttribute("Opened")==true
		self.swing=if self.open then 1 else 0
	end
	local motor=scenery:FindFirstChild("MotorRack")
	local dial=motor and motor:FindFirstChild("Dial")
	if dial and not self.wheel then
		local hub=motor:FindFirstChild("Mount_Handwheel")
		local parts,rests={},{}
		local home=hub and hub.CFrame
		if home then
			for _,p in dial:GetDescendants() do
				if p:IsA("BasePart") then
					table.insert(parts,p)
					table.insert(rests,home:ToObjectSpace(p.CFrame))
				end
			end
			self.wheel={home=home,parts=parts,rests=rests,frames={},angle=0,speed=0}
		end
	end
	local reagents=scenery:FindFirstChild("Reagents")
	if reagents then
		for _,p in reagents:GetChildren() do
			if p.Name=="Wet patch" and not self.pools[p] then self:pour(p) end
		end
	end
end

-- Whether anybody is speaking on it now. Voice knows, because it is what is playing.
local function talking(self,dial)
	local air=self.ctx.voice and self.ctx.voice.air
	if type(air)=="table" then return (air.word or air.row)~=nil and (air.tune or 0)>.35 end
	return dial.word~=nil
end

-- It stands with a lamp behind it. That lamp is in the walk outside, it is only ever
-- worth noticing while there is something in front of it, and it throws whatever that
-- is right across the room and up the wall behind the set. Whoever has the dial has
-- their back to the door and that wall in front of them.
local WARMTH,FAR=RGB(231,170,96),60
local BACK,LOW=9,4.4
local function backlight(self)
	local p=node("Part","Behind it",self.folder)
	p.Anchored,p.Transparency,p.Size=true,1,V(.2,.2,.2)
	p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=false,false,false,false
	local l=Instance.new("SpotLight")
	l.Name,l.Face,l.Angle,l.Range="Spill",Enum.NormalId.Front,54,FAR
	l:SetAttribute("RoomPriority",16)
	l.Color,l.Brightness,l.Shadows,l.Enabled=WARMTH,0,true,false
	l.Parent=p
	self.back={part=p,light=l,power=0}
	return self.back
end
local function shadow(self,dt,dial)
	local ctx,b=self.ctx,self.back
	local body=ctx.world:FindFirstChild("Crawler")
	local root=body and body:FindFirstChild("Root")
	local want=0
	if dial and self.radio and root then
		local mode=root:GetAttribute("Mode")
		local wall=self.radio.WorldPivot.Position+UP*6
		local at=root.Position
		local away=(at-wall)*FLAT
		if mode=="Siege" and away.Magnitude<54 and away.Magnitude>14 then
			b=b or backlight(self)
			-- Set once, when it comes to stand there. It is a lamp and does not follow.
			if not b.at or (b.from-at).Magnitude>3 then
				local eye=V(at.X,self.radio.WorldPivot.Position.Y+LOW,at.Z)
				local way=away.Unit*math.min(BACK,FAR-3-away.Magnitude)
				local hit=workspace:Raycast(eye,way,self.rays)
				local back=if hit then math.max(0,(hit.Position-eye).Magnitude-.7) else way.Magnitude
				b.from,b.at=at,if back>=2.5 then eye+way.Unit*back else false
				if b.at then b.part.CFrame=CFrame.lookAt(b.at,wall) end
			end
			want=if dial.sag then 1 else .45
		elseif dial.dark then want=1 end
	end
	if not b then return end
	if not b.at then want=0 end
	if want==b.power and (want==0)==not b.light.Enabled then return end
	-- Up with the lamps going down, and gone when the room has its own again.
	b.power+=(want-b.power)*(1-exp(-dt*(if want>b.power then 2.6 else 7)))
	if math.abs(want-b.power)<.01 then b.power=want end
	b.light.Brightness=3.4*b.power*(if ctx.lights and ctx.lights.gain then ctx.lights.gain() else 1)
	b.light.Enabled=b.power>0
	if b.power==0 and want==0 then b.at=nil end
end

local function set(self,dt,night)
	if not self.radio or not self.radio.Parent then return end
	local dial=night.dial
	local on=dial~=nil and dial.on==true
	-- Valves hold their heat. When the lamps go they are the only light in the room.
	local sag,embers=dial~=nil and dial.sag~=nil,dial~=nil and dial.dark~=nil
	if on then self.heat=math.min(1,self.heat+dt/WARM)
	else self.heat=math.max(if embers then math.min(self.heat,.55) else 0,self.heat-dt/COLD) end
	-- The scale is a bulb and the valves are not. One of them goes at once.
	self.look+=((if on then ease(self.heat*1.5) else 0)-self.look)*(1-exp(-dt/(if on then .25 else DIE)))
	if not on and self.look<.004 then self.look=0 end
	local t=self.clock
	local h=self.ctx.world.Handles:FindFirstChild("Radio")
	local held=self.ctx.haulView and self.ctx.haulView.held
	local loud=if not on then 0 elseif held and held.id=="Radio" then HELD else h and h:GetAttribute("Level") or dial.volume or 0
	self.swell=if on then self.swell+clamp(loud-self.swell,-dt*SINK,dt*RISE) else 0
	loud=self.swell
	local speaking=on and not sag and loud>=.03 and talking(self,dial)
	local clear=on and (h and h:GetAttribute("Clear") or dial.tune) or 0
	local want=if speaking then (.45+.55*abs(noise(t*7.3,2.1)*2))*loud*(.3+.7*clear) elseif on then .1*loud else 0
	self.level=(self.level or 0)+(want-(self.level or 0))*(1-exp(-dt*18))
	local reduced=self.ctx.settings.reduced
	-- It is dimmer with nobody's hand on it, and comes up as one closes.
	local glow=self.look*(.6+.4*math.min(1,loud/HELD))*(if reduced then 1 else 1-.16*self.level)*(if not sag then 1 elseif reduced then .5 else .42+.3*noise(t*1.7,14.2))
	local fire=ease(self.heat)*(if reduced or not on then 1 else .88+.12*noise(t*2.7,8.8)+.2*self.level)
	local stamp=math.floor(glow*40+.5)*100+math.floor(clamp(fire,0,1.2)*40+.5)
	if stamp~=self.drawn then
		self.drawn=stamp
		self.glow.Color=self.dark:Lerp(self.lit,clamp(glow,0,1))
		local material=if glow>.04 then Enum.Material.Neon else Enum.Material.SmoothPlastic
		if self.glow.Material~=material then self.glow.Material=material end
		for i,p in self.fires do
			local k=clamp(fire*(1.06-.07*i),0,1)
			p.Color=coal:Lerp(ember,k)
			local stuff=if k>.05 then Enum.Material.Neon else Enum.Material.SmoothPlastic
			if p.Material~=stuff then p.Material=stuff end
		end
		self.light.Brightness=.75*glow+.25*fire
		self.light.Enabled=glow+fire>.02
	end
	-- Four inches of paper behind the cloth, and whatever is leaning on it.
	if self.cloth then
		local push=if reduced then 0 else self.level*.03*noise(t*26,4.4)
		if push~=0 or self.pushed then
			self.pushed=push~=0
			self.cloth.CFrame=self.clothHome*C(0,0,push)
			self.pad.CFrame=self.padHome*A(push*.7,0,0)
		end
	end
	if not self.ctx.haulView and self.radio:FindFirstChild("Needle") then
		local at=h and h:GetAttribute("At")
		if at and at~=self.set then
			self.set=at
			local n=self.radio.Needle
			n:PivotTo(n:GetAttribute("Home")*C(n:GetAttribute("Axis")*n:GetAttribute("Travel")*at))
		end
	end
	-- What they have so far. It goes down as it is heard and nobody has to remember.
	local code=if dial and dial.heard then dial.heard elseif night.facts and night.facts.digits then night.code or "" else ""
	for i,cell in self.cells do
		local n=string.sub(code,i,i)
		if n=="-" then n="" end
		if n~=cell.shown then
			cell.shown,cell.at=n,if self.settled then t else -9
			if n~="" then cell.label.Text=n end
		end
		local ink=if cell.shown=="" then 1 else 1-ease((t-cell.at)/PENCIL)
		if ink~=cell.ink then
			cell.ink=ink
			cell.label.TextTransparency=ink
		end
	end
	self.settled=true
end

-- The cabinet --------------------------------------------------------------------------
local function doors(self,dt)
	local cabinet=self.cabinet
	if not cabinet or not cabinet.Parent then return end
	local open=cabinet:GetAttribute("Opened")==true
	local jolt=self.jolt and self.clock-self.jolt<.34
	if open~=self.open then
		self.open=open
		if not open then self.swing=0 end
	end
	local goal=if open then 1 else 0
	if self.swing==goal and not jolt and not self.jolted then return end
	self.swing=if goal>self.swing then math.min(goal,self.swing+dt/SWING) else goal
	-- They come out on their own weight, go past and settle.
	local u=self.swing
	local at=if self.ctx.settings.reduced then ease(u) else ease(u/.72)*(1+.045*sin(clamp((u-.72)/.28,0,1)*math.pi))
	self.jolted=jolt
	for i,leaf in self.leaves do
		local shake=if jolt and not self.ctx.settings.reduced then rad(1.1)*noise(self.clock*31,i*3.3) else 0
		leaf:PivotTo(leaf:GetAttribute("Home")*CFrame.fromAxisAngle(leaf:GetAttribute("Axis"),leaf:GetAttribute("Travel")*at+shake))
	end
end

-- Radium paint, or somebody's idea of it. With your face in front of them the four
-- numbers can be read in the dark, by nothing but themselves, and they light nothing else.
local PAINT,FACE=.25,9
local function numbers(self,dt)
	local cabinet=self.cabinet
	if not cabinet or not cabinet.Parent or not self.windows then return end
	local body=self.ctx.player.Character
	local root=body and body.PrimaryPart
	local want=if root and not self.open and (root.Position-cabinet.WorldPivot.Position).Magnitude<FACE then 1 else 0
	local at=self.painted or 0
	if at==want and self.glows then return end
	at=if want>at then math.min(want,at+dt*3) else math.max(want,at-dt*3)
	self.painted=at
	if not self.glows then
		self.glows={}
		for i,face in self.windows do
			local f=node("Frame","Paint",face)
			f.Size,f.BorderSizePixel,f.ZIndex=UDim2.fromScale(1,1),0,0
			f.BackgroundColor3=RGB(205,198,172)
			self.glows[i]=f
		end
	end
	for i,face in self.windows do
		face.LightInfluence=1-PAINT*at
		self.glows[i].BackgroundTransparency=1-at
	end
end

-- The glass ------------------------------------------------------------------------------
-- How hard your arms are being asked to change their mind, a fifth of a second
-- against the fifth before it. The server is doing the same sum somewhere else.
local function upset(self,dt)
	local body=self.ctx.player.Character
	local root=body and body.PrimaryPart
	local s=self.track
	if not root then table.clear(s) return 0,nil end
	local at,look=root.Position*FLAT,root.CFrame.LookVector
	if s.root~=root or s.at and (at-s.at).Magnitude>8 then
		self.track={root=root,at=at,yaw=math.atan2(-look.X,-look.Z),turn=0,due=GRID,marks={}}
		return 0,nil
	end
	local yaw=math.atan2(-look.X,-look.Z)
	local before,turned=s.at,s.turn
	s.turn+=(yaw-s.yaw+math.pi)%(2*math.pi)-math.pi
	s.yaw,s.at=yaw,at
	-- Every twentieth of a second, whatever the frames are doing.
	s.due-=dt
	while s.due<=0 do
		local part=if dt>0 then clamp(1+s.due/dt,0,1) else 1
		table.insert(s.marks,{at=before:Lerp(at,part),turn=turned+(s.turn-turned)*part})
		if #s.marks>SPAN*2+1 then table.remove(s.marks,1) end
		s.due+=GRID
	end
	local marks,n=s.marks,#s.marks
	-- Hear the first tenth of a fast turn while the server's two
	-- fifth-second windows are still filling. Keep this out of the pose.
	local spinRate=if n>=3 then (marks[n].turn-marks[n-2].turn)/(2*GRID)
		else (s.turn-turned)/math.max(dt,1/120)
	local impending=abs(math.deg(spinRate))/self.ctx.rules.Glass.Turn
	if n<=SPAN*2 then return 0,nil,impending end
	local a,b,c=marks[n],marks[n-SPAN],marks[n-SPAN*2]
	local over=SPAN*GRID
	local rules=self.ctx.rules
	local rule=rules.Glass
	-- A thing going twice as fast is four times the trouble to stop.
	local going,was=(a.at-b.at)/over,(b.at-c.at)/over
	local push=(going*going.Magnitude-was*was.Magnitude)/rules.Carry/rule.Push
	local spin=math.deg((a.turn-b.turn)/over)/rule.Turn
	return push.Magnitude+abs(spin)+math.max(0,going.Magnitude-rule.Fast)/rule.Run,root.CFrame:VectorToObjectSpace(push+root.CFrame.RightVector*spin),impending
end
View.upset=upset

local function glass(self,dt,me)
	local ctx,s=self.ctx,self.slosh
	local held=me.hand~=nil and ctx.rules.isGlass(me.hand)
	if not held then
		if s.level then s.level=nil table.clear(self.track) end
		return
	end
	-- Hands that are letting it down into something hold it level, wherever the head goes.
	if ctx.haulView and ctx.haulView.held then
		table.clear(self.track)
		s.tilt=0
		return
	end
	local tilt,way,impending=upset(self,dt)
	-- On its way down into a cradle it is held level, whatever the shoulders do.
	if ctx.haulView and ctx.haulView.held then tilt,way,impending=0,nil,0 end
	s.tilt=tilt
	local x,z=0,0
	if way then x,z=clamp(way.X,-1.3,1.3),clamp(way.Z,-1.3,1.3) end
	-- It arrives late, goes past and comes back, the way anything in a jar does.
	local n=math.max(1,math.ceil(dt*120))
	local h=dt/n
	for _=1,n do
		s.vx+=((x-s.x)*150-s.vx*9)*h
		s.vz+=((z-s.z)*150-s.vz*9)*h
		s.x+=s.vx*h
		s.z+=s.vz*h
	end
	-- A lap against the side comes just before it is over the side.
	if (me.level or 8)>0 and (tilt>SPILL*.72 or (impending or 0)>SPILL*.86) and self.clock>=(s.lapAt or 0) then
		s.lapAt=self.clock+.55
		local mix=ctx.audio and ctx.audio.mix
		local amount=.16+.3*clamp(tilt-SPILL*.72,0,1)
		if not (mix and mix.record and mix:record("b_glass_carry",nil,0,amount,1.15,3,self.clock%3,.48))
			and ctx.dread and ctx.dread.foley then ctx.dread:foley("Drip2",nil,amount,1.35) end
	end
	-- The copy in your hands is only drawn once. Its level is not.
	local skin=ctx.grip and ctx.grip.skin
	if not skin or not skin.parts then return end
	local pool,top
	for i,p in skin.parts do
		if p.Name=="Reagent" then pool=i elseif p.Name=="Surface" then top=i end
	end
	if not pool then return end
	local eighths=me.level or 8
	local tall=.8*eighths/8
	if not top then
		local p=skin:make("Surface",C(0,.5,0),V(.05,.545,.545),skin.parts[pool].Color,Enum.Material.SmoothPlastic,Enum.PartType.Cylinder)
		p.Transparency=.1
		top=#skin.parts
	end
	local k=if ctx.settings.reduced then .5 else 1
	local lx,lz=clamp(s.x,-1.2,1.2)*LEAN*k,clamp(s.z,-1.2,1.2)*LEAN*k
	local dip=.27*math.max(abs(math.tan(lx)),abs(math.tan(lz)))
	local body=math.max(.03,tall-math.min(dip,tall*.8))
	-- The load is carried with its face turned to whoever is holding it.
	skin.offsets[pool]=C(0,.09+body*.5,0)*A(0,0,math.pi/2)
	skin.offsets[top]=C(0,.09+math.max(.04,tall-dip*.4),0)*A(-lz,0,lx)*A(0,0,math.pi/2)
	local size=V(body,.55,.55)
	if (skin.sizes[pool]-size).Magnitude>.012 or s.level~=eighths or not skin.tilted then
		skin.sizes[pool]=size
		skin.parts[pool].Size=size*skin.scale
		skin.parts[top].Transparency=if eighths==0 then 1 else .1
		skin.parts[pool].Transparency=if eighths==0 then 1 else .18
		skin.tilted=true
	end
	s.level=eighths
	-- It is still moving after the hands have stopped.
	skin.step=self.clock
end

-- A few drops off the lip, where it went over.
local function drops(self,at,count)
	local p=self.drip
	if not p then
		p=Instance.new("Part")
		p.Name="Drops"
		p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
		p.Transparency,p.Size=1,V(.5,.1,.5)
		local e=Instance.new("ParticleEmitter")
		e.Name="Drops"
		e.Enabled,e.Rate=false,0
		e.Texture="rbxasset://textures/particles/sparkles_main.dds"
		e.Color=ColorSequence.new(RGB(168,172,92))
		e.Size=NumberSequence.new(.075)
		e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.15),NumberSequenceKeypoint.new(.8,.3),NumberSequenceKeypoint.new(1,1)})
		e.Lifetime,e.Speed=NumberRange.new(.4,.62),NumberRange.new(1.6,4.6)
		e.SpreadAngle,e.Acceleration,e.LightInfluence=Vector2.new(58,58),V(0,-34,0),1
		e.EmissionDirection=Enum.NormalId.Top
		e.Parent=p
		p.Parent=self.folder
		self.drip,self.dripper=p,e
	end
	p.CFrame=C(at+UP*.9)
	self.dripper:Emit(if self.ctx.settings.reduced then math.ceil(count/3) else count)
end

-- What it leaves. It runs out from the middle, and never as a square.
function View:pour(part)
	local row={part=part,at=self.clock,rims={}}
	self.pools[part]=row
	local seed=part.CFrame.X*1.7+part.CFrame.Z*.9
	for i=1,5 do
		-- One in the middle and four that have got away from it.
		local turn=i*1.571+noise(seed,i*1.3)*1.4
		local far=if i==1 then 0 else .34+.18*noise(seed+3,i*2.1)
		local p=Instance.new("Part")
		p.Name="Edge"
		p.Shape=Enum.PartType.Cylinder
		p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
		p.Material,p.Color,p.Reflectance=part.Material,part.Color,part.Reflectance
		p.Parent=part
		table.insert(row.rims,{part=p,turn=turn,far=far,wide=(if i==1 then .62 else .42)+.26*noise(seed+7,i*1.9)})
	end
	part.LocalTransparencyModifier=1
	row.size=0
end
local function pools(self)
	for part,row in self.pools do
		if not part.Parent then self.pools[part]=nil continue end
		local k=ease((self.clock-row.at)/.7)
		local size=part.Size.X*k
		if size==row.size then continue end
		row.size=size
		for i,rim in row.rims do
			local wide=math.max(.1,size*rim.wide*1.3)
			rim.part.Size=V(.03,wide,wide)
			rim.part.CFrame=part.CFrame*A(0,rim.turn,0)*C(0,.004*i-.008,-size*rim.far)*A(0,0,math.pi/2)
		end
	end
end

-- The rack ---------------------------------------------------------------------------------
local function pressure(self,dt,night,eye)
	if not self.needle or not self.needle.Parent then
		self.rack:silence()
		self.steam,self.rate=0,0
		return
	end
	local h=self.ctx.world.Handles:FindFirstChild("RackPump")
	local want=h and h:GetAttribute("Steam") or 0
	local reduced=self.ctx.settings.reduced
	-- A spring in the case, and a little less of it than there should be.
	local n=math.max(1,math.ceil(dt*120))
	local s=dt/n
	for _=1,n do
		self.rate+=((want-self.steam)*90-self.rate*13)*s
		self.steam+=self.rate*s
	end
	local shake=if reduced then 0 else self.steam*(.004+.012*clamp((self.steam-.7)/.15,0,1))*noise(self.clock*17,6.1)
	local at=clamp(self.steam+shake,0,1)
	if abs(at-(self.turned or -1))>.0008 then
		self.turned=at
		local needle=self.needle
		needle:PivotTo(needle:GetAttribute("Home")*CFrame.fromAxisAngle(needle:GetAttribute("Axis"),needle:GetAttribute("Travel")*at))
		-- The pumps leave alone what an act is moving.
		needle:SetAttribute("At",math.max(.001,at))
	end
	local rack=night.rack
	local sag=rack and rack.sag~=nil and self.ctx.now()<rack.sag+3.5
	if self.jet then
		local rate=if want>.7 then 12+90*(want-.7) else 0
		if reduced then rate*=.4 end
		if rate~=self.venting then
			self.venting=rate
			self.jet.Rate,self.jet.Enabled=rate,rate>0
		end
	end
	-- Its handwheel goes round by itself once there is something behind it.
	local wheel=self.wheel
	if wheel then
		local run=if want>=.4 and not sag then .5+want else 0
		wheel.speed+=(run-wheel.speed)*(1-exp(-dt*(if run>0 then 1.3 else 2.6)))
		if wheel.speed>.01 and eye and (eye-wheel.home.Position).Magnitude<70 then
			wheel.angle=(wheel.angle+wheel.speed*3.4*dt)%(2*math.pi)
			local pose=wheel.home*A(0,0,-wheel.angle)
			for i,rest in wheel.rests do wheel.frames[i]=pose*rest end
			workspace:BulkMoveTo(wheel.parts,wheel.frames,Enum.BulkMoveMode.FireCFrameChanged)
		end
	end
	-- The pitch is the gauge, for anybody with their eyes on their hands. It is low
	-- and wet under the band, clean inside it, and thin and rising over it.
	local gain=(self.ctx.settings.effects or 1)*(if sag then .25 else 1)*(self.ctx.buildingGain or 1)
	self.out.bus.gain=gain*(self.ctx.workGain or 1)
	local p=self.steam
	self.rack:bed("Hiss",self.out.bus,if p>.03 then .10+.75*p^1.4 else 0,.55+1.35*p,4)
	self.rack:bed("WheelLow",self.out.bus,if want>=.2 then .16+.5*clamp((p-.2)/.4,0,1) else 0,.5+.55*p,2.4)
	local cut=900+6200*p*p
	if abs(cut-self.out.cut)>self.out.cut*.04 then
		self.out.cut=cut
		self.out.tone.Frequency=cut
	end
end

-- Everything ---------------------------------------------------------------------------------
local function rest(self)
	self.jolt=nil
	table.clear(self.track)
	self.slosh={x=0,z=0,vx=0,vz=0,tilt=0}
	self.settled=false
end

function View:step(dt)
	dt=clamp(dt,0,.25)
	self.clock+=dt
	local ctx=self.ctx
	local s,me=ctx.state,ctx.me
	local night=s and s.night
	if not night or not me or s.phase~="Active" then
		self.rack:drain(6)
		self.rack:step(dt)
		return
	end
	if self.epoch~=s.epoch then
		self.epoch=s.epoch
		rest(self)
	end
	if self.clock>=(self.nextFind or 0) then
		self.nextFind=self.clock+(if night.act==3 then .25 else 2)
		find(self)
	end
	local camera=workspace.CurrentCamera
	set(self,dt,night)
	shadow(self,dt,night.dial)
	doors(self,dt)
	numbers(self,dt)
	pools(self)
	glass(self,dt,me)
	pressure(self,dt,night,camera and camera.CFrame.Position)
	self.rack:step(dt)
end

local function sound(self,kind,pos)
	local mix=self.ctx.audio and self.ctx.audio.mix
	if mix and mix.record and self.ctx.state.night then
		if kind=="GlassSeat" and mix:record("b_glass_seat",pos,26,.35,1,2) then return end
		if kind=="SetCrackle" and mix:record("b_speaker_crackle",pos,46,.28,1,2,nil,1.65) then return end
	end
	if kind=="CodeRight" and mix and mix.record and mix:record("b_cabinet_code",pos,32,.49,1,2) then return end
	local rows=View.Cues[kind]
	local dread=self.ctx.dread
	if not rows or self.known[kind] or not dread or not dread.foley then return end
	for _,row in rows do dread:foley(row[1],pos,row[2],row[3],row[4]) end
end

function View:cue(kind,pos,detail,epoch)
	local ctx=self.ctx
	local s,me=ctx.state,ctx.me
	if not s or not me or s.phase~="Active" or epoch and s.epoch and epoch<s.epoch then return end
	-- Leaving the band is worth hearing. Coming back into it is not.
	if kind~="RackBand" or detail=="Out" then sound(self,kind,pos) end
	local here=me.room==LAB
	if kind=="SetCut" then
		-- After it, for as long as the server keeps quiet, there is nothing.
		if me.room=="L08" and ctx.dread and ctx.dread.hush then ctx.dread:hush(2.5) end
	elseif kind=="SetDark" then
		if me.room==DESK and ctx.eye and ctx.eye.shake then ctx.eye:shake(.25,.3) end
	elseif kind=="SetLight" then
		-- All of it at once, for less than a second. Then it has gone, or it is right there.
		if ctx.lights and ctx.lights.surge then ctx.lights.surge(DESK) end
	elseif kind=="CodeWrong" then
		self.jolt=self.clock
	elseif kind=="Clink" and pos and ctx.rules.isGlass(detail) then drops(self,pos,7)
	elseif kind=="Smash" and pos then drops(self,pos,22)
	elseif kind=="Breaker" then
		if self.jet then self.jet:Emit(if ctx.settings.reduced then 6 else 18) end
		if here and ctx.eye and ctx.eye.shake then ctx.eye:shake(.35,.4) end
	elseif kind=="LampSag" then
		-- Not a cut. It comes back all at once, and everybody finds out together.
		if ctx.lights and ctx.lights.fail then ctx.lights.fail(LAB,tonumber(detail) or 3.5) end
		if here and ctx.dread and ctx.dread.hush then ctx.dread:hush(tonumber(detail) or 3.5) end
	elseif kind=="LampBack" then
		if ctx.lights and ctx.lights.surge then ctx.lights.surge(LAB) end
	end
end

function View:destroy()
	self.rack:destroy()
	for _,glow in self.glows or {} do glow:Destroy() end
	if self.light then self.light:Destroy() end
	if self.jet then self.jet:Destroy() end
	if self.cloth and self.cloth.Parent then self.cloth.CFrame=self.clothHome end
	for part,row in self.pools do
		for _,rim in row.rims do rim.part:Destroy() end
		if part.Parent then part.LocalTransparencyModifier=0 end
	end
	self.folder:Destroy()
end
return View
