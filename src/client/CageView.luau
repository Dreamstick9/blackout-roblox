--!nonstrict
-- The cage in the hall, and the air that will not move until something is in it.
--
-- HaulView moves whatever a hand is on. This moves what the hand is moving: half a
-- ton of gate that comes down the way half a ton does, the chain over the pulleys,
-- the drum and its pawl. It bends the gate a little further with every blow.
--
-- Whoever has a hand on the chain, with the gate up, can tell where it is, and nobody
-- else can. Its steps come up the chain on the way. It shivers for as long as it is
-- standing outside. It lurches and grinds while its back is under the gate. Then it
-- drops by the width of a hand, with one knock, takes the glove along, and what lay on the
-- pulleys comes down over the sleeve. It hangs there heavy: all of it is inside, and that
-- is when the pin comes out. The hand goes with the chain, by ctx.chainWeight.
--
-- The air is the other half. It whistles through a vane that is set wrong, higher the
-- further out it is, and the strips on the vents hang down. Set right it stops
-- whistling and they lift. When the fan catches they stand straight out, and the
-- whole building breathes.
--
-- The gauge on the wall of the hall says it in three words for anybody who cannot hear.
--
-- Read by anybody: ctx.draught, 0 to 1, how much air is moving through the place.
-- ctx.chainWeight, studs up or down, for as long as there is something in the chain.
local package=script.Parent
local Bank=require(package:WaitForChild("DreadBank",10))
local View={}
View.__index=View
local V,C,A,RGB=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local UP=Vector3.yAxis
local noise,sin,cos,abs,clamp,exp,rad,max,min,floor=math.noise,math.sin,math.cos,math.abs,math.clamp,math.exp,math.rad,math.max,math.min,math.floor
local TAU=math.pi*2
local GROUP="Blackout.S01"

-- The gate. It has the whole of its lift behind it in .42 of a second, and the
-- server lets it have no longer. BACK is how high it lies across a back.
local FALL=.42
local BACK=.62
local WEIGHT=2/(FALL*FALL)
local REBOUND=.16
local GATE,TALL,LIFT=-4.5,11.1,4.8
local TEETH,LAPS=12,2.3
-- Out toward whoever is standing there, in studs, and what each stage adds for good.
local BULGE,BOWED,LEAN=.24,.10,rad(.5)
local FAR=130
-- The air. Turns off the note at which it is as shrill as it gets.
local LOW,OCTAVES=230,3.3
local TRUE=.028
-- What comes up the chain, in studs: its steps, the shiver, the grinding, and where the
-- chain hangs while its back is under the gate and once it is in.
local STEP,SHIVER,GRIND=.020,.017,.034
local HANGS={Lip=-.02,Under=.10,In=-.34}
-- As fast as the glove is taken along with it, and how high over the hand the dust begins.
local JERK,OVER=5,2.6
local HEAVE=1.7
-- A pin that has started is out in this long. A hand that hauls stands still from BRACE
-- before a blow until AFTER it. Cage has the same three.
local PULL,BRACE,AFTER=.45,.5,.4
local GUST=6.4
-- Strips of somebody's old sheet, tied on to see which way it blows. Where the top
-- of each hangs, which way is out, how long, and how many of them.
View.Strips={
	{at=V(-17,5.40,52.24),out=V(0,0,1),wide=2.72,long=1.15,count=2,room="L04"},
	{at=V(0,10.28,25.60),out=V(0,0,-1),wide=5.4,long=2.7,count=4,room="L05"},
	{at=V(101.02,9.6,-4),out=V(-1,0,0),wide=4.6,long=2.4,count=3,room="L06"},
}
local LINKS=5
View.Fall,View.Back,View.Bulge=FALL,BACK,BULGE

local function ease(t) t=clamp(t,0,1) return t*t*(3-2*t) end
local function turned(a,b) return abs((a-b+.5)%1-.5) end
-- Hertz for so much of a turn off the note.
function View.pitch(d) return LOW*2^(OCTAVES*min(1,d/.42)) end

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
local function bare(name,size,parent)
	local p=Instance.new("Part")
	p.Name,p.Size=name,size
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	p.TopSurface,p.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
	p.Parent=parent
	return p
end

-- One vent at a time has a voice: the nearest. A narrow slot of the same hiss is the
-- whistle, and the bottom of it is the draught.
local function throat(self)
	local pin=bare("Vent",V(.1,.1,.1),self.folder)
	pin.Transparency=1
	local function filter(name,kind,frequency,q)
		local f=node("AudioFilter",name,pin)
		f.FilterType,f.Frequency,f.Q=kind,frequency,q
		return f
	end
	local one=filter("Slot",Enum.AudioFilterType.Bandpass,1200,9)
	local two=filter("Reed",Enum.AudioFilterType.Bandpass,1200,9)
	local deep=filter("Duct",Enum.AudioFilterType.Lowpass24dB,420,.8)
	local mouth=node("AudioEmitter","Mouth",pin)
	mouth.AudioInteractionGroup=GROUP
	mouth.DistanceAttenuationMode=Enum.DistanceAttenuationMode.Custom
	mouth:SetDistanceAttenuation({[0]=1,[7]=1,[20]=.55,[44]=.2,[80]=0})
	wire(one,two,pin)
	wire(two,mouth,pin)
	wire(deep,mouth,pin)
	return {part=pin,one=one,two=two,deep=deep,whistle={input=one,gain=1},rush={input=deep,gain=1},hz=1200,cut=420}
end

local function dust(self,name,size)
	local p=bare(name,size,self.folder)
	p.Transparency=1
	local e=Instance.new("ParticleEmitter")
	e.Name="Dust"
	e.Enabled,e.Rate=false,0
	e.Texture="rbxasset://textures/particles/smoke_main.dds"
	e.Color=ColorSequence.new(RGB(128,122,108))
	e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.35),NumberSequenceKeypoint.new(.4,1.5),NumberSequenceKeypoint.new(1,2.6)})
	e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.06,.55),NumberSequenceKeypoint.new(.5,.8),NumberSequenceKeypoint.new(1,1)})
	e.Lifetime,e.Speed=NumberRange.new(.9,2.2),NumberRange.new(1.4,5)
	e.SpreadAngle,e.Drag,e.LightInfluence=Vector2.new(70,70),2.4,1
	e.Rotation,e.RotSpeed=NumberRange.new(0,360),NumberRange.new(-30,30)
	e.Acceleration=V(0,-.8,0)
	e.EmissionDirection=Enum.NormalId.Top
	e.Parent=p
	return {part=p,emitter=e}
end

function View.new(ctx)
	local folder=Instance.new("Folder")
	folder.Name="BlackoutCage"
	folder.Parent=workspace
	local self=setmetatable({ctx=ctx,folder=folder,clock=0,look=0,h=1,v=0,shake=0,bow=0,bowed=0,line=0,
		knock=0,hang=0,sway=0,hum=0,jolt=0,joltAt=9,ringing=-9,wound=0,pawl=0,flow=0,off=.5,fan=0,rim=0,wasAt=nil,knockedAt=-9,strips={},frames={}},View)
	self.voice=throat(self)
	self.rack=Bank.Rack.new(self.voice.part,{Hiss=1,Carrier=1,PumpLow=1})
	self.sill,self.roof=dust(self,"Sill dust",V(5,.2,1)),dust(self,"Roof dust",V(8,.2,8))
	self.vent=dust(self,"Vent dust",V(2.2,.2,.3))
	self.shed=dust(self,"Chain dust",V(.5,.1,.5))
	self.shed.emitter.EmissionDirection=Enum.NormalId.Bottom
	self.roof.emitter.EmissionDirection,self.vent.emitter.EmissionDirection=Enum.NormalId.Bottom,Enum.NormalId.Bottom
	-- The drop from the pulley to the head of the gate.
	local line=bare("Gate chain",V(1,.1,.1),nil)
	line.Shape,line.Material,line.Color=Enum.PartType.Cylinder,Enum.Material.Metal,RGB(148,150,143)
	self.drop=line
	return self
end

-- Steel --------------------------------------------------------------------------------------
local loose={Patch=true,Notice=true,Bar=true,Padlock=true,Shackle=true,Chain=true,Torn=true,Lead=true,Sheave=true,Girt=true}
local function gather(self,cage,line)
	local rows={}
	for _,p in cage:GetChildren() do
		if p:IsA("BasePart") and loose[p.Name] then
			local at=p.CFrame
			-- What is bolted near the gate feels most of it.
			local rel=self.base:PointToObjectSpace(at.Position)
			local near=clamp(1.15-abs(rel.Z-GATE)/11,.2,1)
			table.insert(rows,{part=p,home=at,weight=near*(if p.Name=="Girt" then .25 elseif p.Name=="Bar" then .6 else 1),seed=#rows*3.7})
		end
	end
	if line then
		local n=0
		for _,p in line:GetChildren() do
			if not p:IsA("BasePart") then continue end
			n+=1
			table.insert(rows,{part=p,home=p.CFrame,weight=if n==1 or n>=5 then 1.6 else 3.2,seed=n*1.3,line=true})
		end
	end
	return rows
end

local function child(root,name)
	local m=root and root:FindFirstChild(name)
	return if m and m:GetAttribute("Home") then m else nil
end

-- The gate is one piece until it has been hit. After that the middle of it has gone
-- out further than the ends, which are in the guides, and two of the bars have sprung.
local give={Foot=.35,Head=.12,Belt=1,Web=.8,Tine=.72}
local function sort(m)
	local home=m:GetAttribute("Home")
	local at=m.PrimaryPart.CFrame
	local rows={}
	for _,p in m:GetDescendants() do
		if not p:IsA("BasePart") then continue end
		local rel=at:ToObjectSpace(p.CFrame)
		-- One in the middle goes furthest.
		local mid=1-.55*(rel.Position.X/2.5)^2
		table.insert(rows,{part=p,rel=rel,give=(give[p.Name] or .8)*mid,
			sprung=if p.Name=="Tine" then noise(rel.Position.X*3.1,4.4)*2 else 0})
	end
	return rows,home
end

local function find(self)
	local scenery=self.ctx.world:FindFirstChild("Scenery")
	if not scenery then return end
	local cage=scenery:FindFirstChild("Cage")
	if cage~=self.cage and cage and child(cage,"Gate") then
		self.cage,self.gate=cage,cage.Gate
		self.pieces=sort(cage.Gate)
		self.base=cage.WorldPivot
		self.loose=gather(self,cage,scenery:FindFirstChild("GateLine"))
		self.sillAt=self.base*V(0,.4,GATE-.2)
		self.sill.part.CFrame=self.base*C(0,.25,GATE-.3)
		self.roof.part.CFrame=self.base*C(0,TALL-.4,0)
		self.drop.Parent=self.folder
		self.posed=nil
	end
	local winch=scenery:FindFirstChild("Winch")
	if winch~=self.winch and winch and child(winch,"Pin") then
		self.winch=winch
		self.reel,self.dog,self.pin,self.chain=child(winch,"Drum"),child(winch,"Pawl"),winch.Pin,child(winch,"Chain")
		self.winchAt=winch.Pin:GetAttribute("Home").Position
		if self.chain then self.shed.part.CFrame=C(self.chain:GetAttribute("Home").Position+UP*OVER) end
		self.reeled=nil
	end
	-- The hall has a gauge for this fan, and the fan has blades the height of a room.
	if not self.needle then
		local hall=scenery:FindFirstChild("L05")
		local face=hall and hall:FindFirstChild("Return air",true)
		local axis=face and face:FindFirstChild("Spindle")
		local needle=axis and axis:FindFirstChild("Needle")
		if needle and axis:GetAttribute("Sweep") then
			self.needle={part=needle,axis=axis.CFrame,home=needle.CFrame,sweep=axis:GetAttribute("Sweep"),centre=axis:GetAttribute("Centre") or 0}
		end
	end
	local shop=scenery:FindFirstChild("L06")
	-- The mesh comes late, or on some machines not at all.
	if shop and (not self.blades or not self.blades.part.Parent) and self.clock>=(self.nextBlades or 0) and (self.asked or 0)<12 then
		self.nextBlades,self.blades,self.asked=self.clock+4,nil,(self.asked or 0)+1
		for _,p in shop:GetDescendants() do
			local drive=p:IsA("MeshPart") and p:GetAttribute("Drive")
			if drive and drive~="Turbine" then self.blades={part=p,home=p.CFrame,turn=0} break end
		end
	end
	local motor=scenery:FindFirstChild("MotorFan")
	local wheel=motor and motor:FindFirstChild("Flywheel")
	if wheel~=self.wheel and wheel and child(wheel,"Rim") then
		self.wheel,self.rimAt=wheel,wheel.Rim
		self.flags,self.raised={child(wheel,"Flag1"),child(wheel,"Flag2"),child(wheel,"Flag3")},{}
	end
end

local function handle(self,id)
	local folder=self.ctx.world:FindFirstChild("Handles")
	return folder and folder:FindFirstChild(id)
end
-- Under my own hand it is where my hand is. Under anybody else's it is where the
-- server last said. With the gate up there is only some slack in the chain, and that is
-- not the gate.
local function reading(self,id)
	local hands=self.ctx.haulView
	local row=hands and hands.held
	if row and row.id==id and row.at then return row.at,true end
	local h=handle(self,id)
	if not h or h:GetAttribute("Kind")~="Haul" then return nil,false end
	return h:GetAttribute("At"),false
end
local function lifted(self)
	local h=handle(self,"WinchChain")
	if h and h:GetAttribute("Slack") then return 1,false end
	return reading(self,"WinchChain")
end

local function frame(m,amount)
	local home,axis,far=m:GetAttribute("Home"),m:GetAttribute("Axis"),m:GetAttribute("Travel")*amount
	return home*(if m:GetAttribute("Motion")=="Slide" then C(axis*far) else CFrame.fromAxisAngle(axis,far))
end

-- How hard something at this place is felt by somebody at that one.
local function felt(self,at,reach)
	local eye=self.eye
	return if eye and at then clamp(1-(eye-at).Magnitude/reach,0,1) else 0
end
local function shove(self,at,amount,seconds,reach)
	local k=felt(self,at,reach)*amount
	local eye=self.ctx.eye
	if k<=.02 or self.ctx.settings.reduced or not eye then return end
	eye:kick(-.012*k,.004*k*(if self.clock%2<1 then 1 else -1),.007*k)
	eye:shake(min(1.2,k),seconds)
end
local function puff(self,where,count)
	if not self.near or count<1 then return end
	where.emitter:Emit(if self.ctx.settings.reduced then math.ceil(count/3) else floor(count))
end

-- All of it arriving at once.
local function slam(self,strength)
	local k=clamp(strength/4.6,0,1)
	self.shake=max(self.shake,k)
	self.line=max(self.line,k)
	puff(self,self.sill,10+34*k)
	puff(self,self.roof,14*k)
	shove(self,self.sillAt,1.1*k,.45,58)
end

local function gate(self,dt,row)
	local phase=if row then row.phase else "Idle"
	local told,mine=nil,false
	if phase=="Open" then told,mine=lifted(self) end
	-- Where it should come to rest, and whether anything is holding it up.
	local want,falling=1,false
	if phase=="Fall" then want,falling=0,true
	elseif phase=="Rest" then want,falling=BACK,self.h>BACK+.01
	elseif phase=="Held" then
		want=(row.teeth or 0)*.04
		falling=want==0 and self.h>.01
	elseif phase=="Open" then
		want=told or row.from or 1
		-- News of the landing can be here before the gate is.
		falling=want<self.h-.2
	elseif phase=="Done" then want=row.from or 1 end
	local before=self.h
	if self.clock<self.settled then self.h,self.v=want,0 return end
	-- Whatever the state has to say about it by then, it finishes falling.
	if falling and not self.down then self.down,self.hit=true,false end
	if self.down and (self.v~=0 or self.h>want+1e-4) and want<=BACK+.01 then
		local n=max(1,math.ceil(dt*240))
		local t=dt/n
		for _=1,n do
			self.v-=WEIGHT*t
			self.h+=self.v*t
			if self.h>want then continue end
			local hard=-self.v
			self.h,self.v=want,0
			if not self.hit then
				self.hit=true
				slam(self,hard)
				-- One small bounce, and that is the end of it.
				if hard>1.2 and not self.ctx.settings.reduced then self.v=hard*REBOUND end
			else break end
		end
	else
		self.down,self.v=nil,0
		if mine then self.h=want
		else
			-- Going up by itself it is thrown. On the chain it follows the hand.
			local rate=if self.thrown and self.clock<self.thrown then 16 else 11
			self.h+=(want-self.h)*(1-exp(-dt*rate))
			if abs(want-self.h)<.0006 then self.h=want end
		end
	end
	-- A pawl on a ratchet, lifted by every tooth and dropped off the end of it.
	local moved=self.h-before
	if moved>1e-5 and not self.down then self.pawl=(self.h*TEETH)%1
	elseif moved<-1e-5 then self.pawl=1
	else self.pawl=max(0,self.pawl-dt*9) end
end

local function draw(self,row,dt)
	local m=self.gate
	if not m or not m.Parent then return end
	local reduced=self.ctx.settings.reduced
	-- With the act over it is still shut, and as bent as it was, until nobody is there.
	local held=row and (row.phase=="Held" or row.phase=="Done" and row.from==0)
	if row and row.stage then self.stage=row.stage end
	local stage=held and self.stage or 0
	if m:GetAttribute("SkinStage")~=stage then m:SetAttribute("SkinStage",stage) end
	-- What the blows have done to it does not come out again.
	local lasting=(if held then BOWED*stage else 0)+(if row and row.bent then .05 else 0)
	self.bowed+=(lasting-self.bowed)*(1-exp(-dt*9))
	local ring=if self.bow>.002 then self.bow*cos(self.bowAt*31)*exp(-self.bowAt*6.5) else 0
	self.bowAt=(self.bowAt or 0)+dt
	if self.bowAt>1.2 then self.bow=0 end
	if reduced then ring=max(0,ring)*.5 end
	local out=self.bowed+ring
	local tip=self.bowed/BOWED*LEAN
	local rock=if row and row.phase=="Rest" and not reduced then rad(1.6)*noise(self.clock*4.5,2.2) else 0
	local key=self.h*97+out*31+rock*53+tip*11
	if key~=self.posed then
		self.posed=key
		local at=frame(m,self.h)*A(0,0,tip*.5+rock)
		local parts,frames={},{}
		for i,row in self.pieces do
			local rel=row.rel
			-- Pushed out, and leaning over on whatever is still holding the end of it.
			frames[i]=at*C(0,0,-out*row.give)*rel*A(-ring*.12*row.give,0,row.sprung*self.bowed*.42)
			parts[i]=row.part
		end
		workspace:BulkMoveTo(parts,frames,Enum.BulkMoveMode.FireCFrameChanged)
		local top=self.base:PointToWorldSpace(V(0,LIFT-.04+LIFT*self.h,GATE-.12))
		local pulley=self.base:PointToWorldSpace(V(0,TALL+.02,GATE-.12))
		local long=max(.05,pulley.Y-top.Y)
		self.drop.Size=V(long,.1,.1)
		self.drop.CFrame=C(top+UP*long*.5)*A(0,0,math.pi/2)
	end
end

local function rattle(self,dt)
	local rows=self.loose
	if not rows then return end
	self.shake*=exp(-dt*5.2)
	self.line*=exp(-dt*2.1)
	local still=self.ctx.settings.reduced or self.shake<.012 and self.line<.012 or not self.near
	if still then
		if self.shook then
			self.shook=nil
			for _,row in rows do if row.part.Parent then row.part.CFrame=row.home end end
		end
		return
	end
	self.shook=true
	local t=self.clock
	local parts,frames={},{}
	for _,row in rows do
		if not row.part.Parent then continue end
		local k=(if row.line then self.line else self.shake)*row.weight
		local s=row.seed
		local slow=if row.line then 9 else 23
		table.insert(parts,row.part)
		table.insert(frames,row.home*C(noise(t*slow,s)*.10*k,noise(t*slow*1.1,s+5)*.10*k,noise(t*slow*.9,s+9)*.07*k)
			*A(noise(t*slow,s+2)*.035*k,0,noise(t*slow,s+7)*.035*k))
	end
	workspace:BulkMoveTo(parts,frames,Enum.BulkMoveMode.FireCFrameChanged)
end

-- The chain -------------------------------------------------------------------------------------
-- Everything of this is in the one hand. Nobody else hears it, and nothing does.
local function links(self,gain)
	if self.clock<(self.nextLink or 0) then return end
	local ctx=self.ctx
	local mix=ctx.audio and ctx.audio.mix
	local played,lane
	if mix and mix.record then played,lane=mix:record("b_chain_tremble",nil,14,gain,1,2,0,3.7) end
	if not played and ctx.dread and ctx.dread.foley then ctx.dread:foley("Links",nil,gain,1) end
	self.lane,self.born=lane,lane and lane.born
	self.nextLink=self.clock+(if played then 3.7 else .68)
end
local function still(self)
	local lane=self.lane
	local mix=self.ctx.audio and self.ctx.audio.mix
	-- It may have been lent to somebody else since.
	if lane and mix and lane.born==self.born and lane.key=="b_chain_tremble" and lane.player then
		lane.ends=min(lane.ends,mix.clock+.035)
	end
	self.lane,self.born,self.nextLink=nil,nil,nil
end
local function leave(self)
	still(self)
	if self.swung and self.chain and self.chain.Parent then self.chain:PivotTo(self.swung) end
	self.swung,self.sense,self.ctx.chainWeight=nil,nil,nil
	self.hang,self.sway,self.hum=0,0,0
end

local function feel(self,dt,row)
	local ctx,chain=self.ctx,self.chain
	local hands=ctx.haulView
	local held=hands and hands.held
	self.joltAt+=dt
	if not held or held.id~="WinchChain" or not chain or not chain.Parent or not row
		or row.phase~="Open" and row.phase~="Held" then
		if self.sense or self.swung then leave(self) end
		return
	end
	local calm,dread,t=ctx.settings.reduced,ctx.dread,self.clock
	local sense=if row.phase=="Open" then hands.sense else nil
	local foley=dread and dread.foley
	if sense~=self.sense then
		self.sense=sense
		-- Each of them ends what the last one was saying.
		if sense~="Near" then still(self) end
		if sense=="Lip" then
			if dread and dread.hush then dread:hush(1.4) end
		elseif sense=="Under" then
			local mix=ctx.audio and ctx.audio.mix
			if not (mix and mix.record and mix:record("b_chain_loose",nil,12,.30,.87,2,0,.7)) and foley then
				dread:foley("Links",nil,.3,.67)
			end
			if not calm and ctx.eye then ctx.eye:kick(-.004,.002,.003) end
		elseif sense=="In" then
			-- Nothing else in the act sounds like this, and nothing is said for a while after.
			self.nextTick=self.clock+HEAVE
			self.sway-=JERK
			puff(self,self.shed,45)
			if foley then
				dread:foley("Tock",nil,.9,.5)
				dread:foley("Clang",nil,.34,.52,.02)
				dread:foley("Links",nil,.34,.6,.04)
			end
			if not calm and ctx.eye then
				ctx.eye:kick(-.026,.004,.009)
				ctx.eye:shake(.42,.24)
			end
		end
	end
	local body=ctx.world:FindFirstChild("Crawler")
	local root=body and body:FindFirstChild("Root")
	local pace=root and root:GetAttribute("Pace") or 0
	local stride=min(1,pace/4)
	local want=if sense=="Near" then STEP*stride elseif sense=="Lip" then SHIVER+(STEP-SHIVER)*stride
		elseif sense=="Under" then GRIND else 0
	self.hum+=(want-self.hum)*(1-exp(-dt*(if want>self.hum then 9 else 16)))
	-- The weight of it is on a spring, and rings a little.
	local to=HANGS[sense] or 0
	local n=max(1,math.ceil(dt*120))
	for _=1,n do
		self.sway+=((to-self.hang)*620-self.sway*17)*dt/n
		self.hang+=self.sway*dt/n
	end
	local shake=if sense=="Under" then 1.8*noise(t*21,3.3) else .67*sin(t*37)+.33*sin(t*53)
	shake*=self.hum*(if sense=="Lip" then .8+.2*sin(t*2.1) else 1)*(if calm then .4 else 1)
	local y=self.hang+shake
	if sense=="In" then y+=.024*sin(t*TAU/HEAVE)
	elseif row.phase=="Held" then y=self.jolt*exp(-self.joltAt*8)*cos(self.joltAt*40)*(if calm then .3 else 1) end
	-- What it is saying, for whoever is not looking at it.
	if sense=="Near" and stride>.05 then links(self,.18*stride+.05)
	elseif sense=="Near" then still(self)
	elseif sense=="Lip" then
		links(self,.2)
		if foley and t>=(self.nextTick or 0) then
			self.nextTick=t+.34+.2*noise(t*3,1.1)
			dread:foley("Pawl",nil,.18,1.9)
		end
	elseif sense=="In" and foley and t>=(self.nextTick or 0) then
		self.nextTick=t+HEAVE
		dread:foley("Creak",nil,.13,.5,.1)
	end
	-- HaulView has put it where it belongs, this frame, unless it still had a hand on a
	-- chain that is no more. The hand that is on this one goes along with the rest.
	self.swung=held.frame or chain:GetAttribute("Home")
	chain:PivotTo(self.swung*C(shake*.6,y,0))
	ctx.chainWeight=if sense or abs(y)>1e-4 then y else nil
end

-- A hand that hauls does not haul under a blow. It is told when one is coming, the same
-- as the arm that swings it, so the chain stops here when it stops there.
local function steady(self,row)
	local hands=self.ctx.haulView
	local held=hands and hands.held
	local state=held and held.id=="WinchChain" and held.state or nil
	local stood=self.stood
	if stood and stood.state~=state then self.stood,stood=nil,nil end
	if not state then return end
	local body=self.ctx.world:FindFirstChild("Crawler")
	local root=body and body:FindFirstChild("Root")
	local at=if row and row.phase=="Held" and root and workspace.GetServerTimeNow then root:GetAttribute("Blow") else nil
	local left=if at then at-workspace:GetServerTimeNow() else math.huge
	local stands=left<=BRACE and left>=-AFTER
	if stands and not stood then
		self.stood={state=state,slow=state.slow,fast=state.fast}
		state.slow,state.fast=0,0
	elseif stood and not stands then
		state.slow,state.fast=stood.slow,stood.fast
		self.stood=nil
	end
end

-- The winch -------------------------------------------------------------------------------------
-- In its hole, on the way out of it, or on the end of its bit of wire until the gate is
-- wound up. One that has started comes the rest of the way whatever the hand does, and
-- here it does not wait for word of that.
local function pinned(self,dt,row)
	local winch,pin=self.winch,self.pin
	if not winch or not winch.Parent then return end
	self.knockAt=(self.knockAt or 9)+dt
	if self.knockAt>.7 then self.knock=0 end
	local hands=self.ctx.haulView
	local known=hands and hands.ids and hands.ids.Winch
	local at,mine=reading(self,"Winch")
	local seen=if known and at then known.at else 0
	if at and not mine and (at>0 or seen>0) then
		self.slipping=(self.slipping or 0)+dt
		if at>0 or self.slipping<.8 then
			self.slid=min(1,max(self.slid or 0,at,seen)+dt/PULL)
			at=self.slid
		end
	else self.slipping,self.slid=nil,nil end
	if felt(self,self.winchAt,16)<=0 then return end
	local calm=if self.ctx.settings.reduced then .4 else 1
	local jolt=self.knock*exp(-self.knockAt*9)*cos(self.knockAt*44)*.05*calm
	local gone=row~=nil and not at and row.phase~="Idle" and row.phase~="Done"
	local key=if abs(jolt)>.0004 then nil elseif gone then 2 else at or 0
	-- For as long as HaulView has it as well, the last word on it is had here.
	if key~=nil and key==self.pinnedAt and not known then return end
	self.pinnedAt=key
	local home=frame(pin,if gone then 1 else at or 0)
	if gone then home*=C(0,-.62,.18)*A(rad(68),0,rad(12)) end
	pin:PivotTo(home*C(0,jolt,0)*A(jolt*.6,0,0))
end

local function winding(self,row)
	local reel,chain=self.reel,self.chain
	if not reel or not reel.Parent then return end
	-- Taking up links: the gate does not move, and the drum does.
	local at=if row and row.phase=="Held" then reading(self,"WinchChain") else nil
	if at then
		local gone=(at-(self.linked or at)+.5)%1-.5
		self.linked=at
		if gone>0 then
			self.wound=(self.wound+gone*.42)%1
			self.pawl=(self.wound*TEETH)%1
		end
	else self.linked=nil end
	local turn=self.h*LAPS+self.wound
	if self.reeled~=turn then
		-- The hand chain runs while the gate does. HaulView has it otherwise.
		if chain and self.down and not handle(self,"WinchChain") then
			local pitch=chain:GetAttribute("Pitch") or .5
			chain:PivotTo(chain:GetAttribute("Home")*C(chain:GetAttribute("Axis")*((self.h*LIFT)%pitch)))
		end
		self.reeled=turn
		reel:PivotTo(frame(reel,turn))
	end
	if self.dog and self.pawl~=self.dogged then
		self.dogged=self.pawl
		self.dog:PivotTo(frame(self.dog,.55*ease(self.pawl)))
	end
end

-- The clock ----------------------------------------------------------------------------------------
-- A hammer between two bells, too quick to see and too quick to miss.
local function hammer(self)
	local ringing=self.clock<self.ringing
	if not ringing and not self.struck then return end
	local items=self.ctx.world:FindFirstChild("Items")
	local clock=self.ringer
	if not clock or not clock.Parent then
		clock=nil
		for _,m in items and items:GetChildren() or {} do
			if string.match(m.Name,"^Clock%d*$") and m.PrimaryPart and m:FindFirstChild("Hammer") then clock=m end
		end
		self.ringer,self.struck=clock,nil
	end
	if not clock then return end
	local head,root=clock.Hammer,clock.PrimaryPart
	-- Welded, so it is moved by its place and never by its frame.
	if not self.struck then self.struck=root.CFrame:PointToObjectSpace(head.CFrame.Position) end
	local side=if ringing then (if self.ctx.settings.reduced then .045 else .075)*sin(self.clock*TAU*11) else 0
	head.Position=root.CFrame:PointToWorldSpace(self.struck+V(side,-abs(side)*.3,0))
	if not ringing then self.struck=nil end
end

-- The air --------------------------------------------------------------------------------------------
local cloth={RGB(176,168,142),RGB(158,150,128),RGB(112,57,41),RGB(168,160,136)}
local function hang(self)
	for n,site in View.Strips do
		local across=site.out:Cross(UP)
		for i=1,site.count do
			local off=if site.count==1 then 0 else (i-1)/(site.count-1)-.5
			local s=n*7.3+i*2.9
			local wide=.13+.05*(.5+noise(s,1.7))
			local long=site.long*(.82+.3*(.5+noise(s,4.1)))
			local strip={at=site.at+across*off*site.wide,out=site.out,across=across,seed=s,long=long/LINKS,parts={},site=site,bend=.05,rate=0}
			for k=1,LINKS do
				local p=bare("Strip",V(wide*(1-.05*k),long/LINKS*1.04,.02),self.folder)
				p.Material,p.Color=Enum.Material.Fabric,cloth[(n+i)%#cloth+1]
				strip.parts[k]=p
			end
			table.insert(self.strips,strip)
		end
	end
end

local function stream(self,dt)
	if not self.strips[1] then hang(self) end
	local eye=self.eye
	if not eye then return end
	local t,reduced=self.clock,self.ctx.settings.reduced
	local parts,frames=self.cloths or {},self.frames
	self.cloths=parts
	local n=0
	for _,strip in self.strips do
		if (strip.at-eye).Magnitude>62 and strip.set then continue end
		strip.set=true
		-- Only as much as reaches this one, and it gets there a moment late.
		local flow=self.flow
		local want=.03+1.32*flow^1.25
		local flap=if reduced then 0 else (.02+.10*flow)*noise(t*(1.1+3.4*flow),strip.seed)+.05*flow*sin(t*(5+4*flow)+strip.seed)
		strip.rate+=((want-strip.bend)*26-strip.rate*5.5)*min(dt,1/20)
		strip.bend+=strip.rate*min(dt,1/20)
		local at=strip.at
		local angle=strip.bend*.62
		for k,p in strip.parts do
			-- The free end goes furthest, and whips.
			angle+=strip.bend*.095*k*.5+flap*k*.42*cos(t*2.2-k*.8+strip.seed)
			local a=min(angle,1.75)
			local way=-UP*cos(a)+strip.out*sin(a)
			local face=strip.across:Cross(way)
			local mid=at+way*strip.long*.5
			n+=1
			parts[n],frames[n]=p,CFrame.fromMatrix(mid,strip.across,-way,-face)
			at+=way*strip.long
		end
	end
	for i=#parts,n+1,-1 do parts[i],frames[i]=nil,nil end
	if n>0 then workspace:BulkMoveTo(parts,frames,Enum.BulkMoveMode.FireCFrameChanged) end
end

local function air(self,dt,night)
	local facts=night.facts or {}
	local act=night.act or 1
	local vane=handle(self,"Return")
	local sweet=vane and vane:GetAttribute("Sweet")
	local aligned=facts.vane and not (night.cage and night.cage.backdraught)
	local whistle,flow=0,.03
	if act<4 then
		self.rack:silence()
		self.fan,self.flow,self.ctx.draught=0,0,0
		return
	end
	do
		local at=reading(self,"Return")
		local hands=self.ctx.haulView
		local held=hands and hands.held
		local state=held and held.id=="Return" and held.state
		if state then
			-- On the note it stays there for as long as a quiet hand does.
			if state.rest then state.rest=math.huge end
			-- Knocked round in the hand. The server has it, and this hand has to follow.
			local gap=if held.told and self.clock-self.knockedAt<1.4 then (held.told-state.at+.5)%1-.5 else 0
			if abs(gap)>.08 then
				hands.path.ease(state,gap)
				state.rest,state.rested=nil,nil
			end
		end
		if aligned then self.off+=(0-self.off)*(1-exp(-dt*3))
		elseif at and sweet then
			local d=turned(at,sweet)
			self.off+=(d-self.off)*(1-exp(-dt*22))
		end
		local d=self.off
		local set=1-ease((d-TRUE*.6)/.10)
		flow=if aligned then .42 else .07+.30*set*set
		-- There is nothing to whistle past once it lies along the wind.
		whistle=if aligned then 0 else (1-set)*(.5+.4*min(1,d/.3))
	end
	-- The drum drags some through as it goes round, and then does nothing else.
	local fan=handle(self,"Fan")
	local stopped=act==6 and self.ctx.state.jobs and self.ctx.state.jobs.ventilation==false
	if stopped then flow,whistle=0,0 end
	local rate=if stopped then 0 elseif facts.fan then 1.1 elseif act==4 and fan then abs(fan:GetAttribute("Rate") or 0) else 0
	self.fan+=(rate-self.fan)*(1-exp(-dt*(if rate>self.fan then .9 else .7)))
	flow+=.42*min(1,self.fan)
	local breath=.5-.5*cos(self.clock*TAU/GUST)
	if facts.fan then
		flow=min(1,flow)*(.74+.26*(if self.ctx.settings.reduced then .5 else breath))
	end
	self.flow+=(flow-self.flow)*(1-exp(-dt*2.6))
	self.ctx.draught=self.flow
	-- NO FLOW, TEST, FLOW. The only thing in the hall that says how it is going.
	local gauge=self.needle
	if gauge and act>=4 and gauge.part.Parent then
		local want=if stopped then 0 elseif facts.fan then .93+.05*self.flow elseif aligned then .46+.3*min(1,self.fan) else .02+.5*max(0,self.flow-.07)
		local shiver=if self.ctx.settings.reduced then 0 else .006*noise(self.clock*(3+5*self.flow),7.7)
		self.gauged=(self.gauged or 0)+(want+shiver-(self.gauged or 0))*(1-exp(-dt*3))
		if abs(self.gauged-(self.pointed or -1))>.0006 then
			self.pointed=self.gauged
			gauge.part.CFrame=gauge.axis*A(0,0,(.5-self.gauged)*gauge.sweep)*C(0,gauge.centre,0)
		end
	end

	-- The voice of it, from the nearest place it comes out.
	local voice,eye=self.voice,self.eye
	if eye and self.clock>=(self.nextVent or 0) then
		self.nextVent=self.clock+.4
		local best,near
		for _,site in View.Strips do
			local d=(site.at-eye).Magnitude
			if not near or d<near then best,near=site,d end
		end
		if voice.site~=best then
			voice.site=best
			voice.part.Position=best.at
		end
	end
	local first=voice.site==View.Strips[1]
	local gain=(self.ctx.settings.effects or 1)*(self.ctx.buildingGain or 1)
	local listener=self.ctx.watching or self.ctx.me
	if listener and listener.room=="L07" then gain=0 end
	local duct=first and facts.vane and night.cage and night.cage.phase=="Held"
	gain*=self.ctx.workGain or 1
	-- Once the fan has caught, let the return fall between gusts.
	-- Keep the tuning whistle independent of the running fan.
	local wind=if duct then .025 elseif facts.fan then .035+.45*breath*breath else 1
	voice.whistle.gain,voice.rush.gain=gain,gain*wind
	-- It hunts about a little, as anything blown across does.
	local hz=View.pitch(self.off)*(1+.012*sin(self.clock*5.3)+.02*noise(self.clock*1.7,8.8))
	if abs(hz-voice.hz)>voice.hz*.004 then
		voice.hz=hz
		voice.one.Frequency,voice.two.Frequency=hz,hz*1.004
	end
	local cut=260+900*self.flow
	if abs(cut-voice.cut)>voice.cut*.03 then
		voice.cut=cut
		voice.deep.Frequency=cut
	end
	local rack=self.rack
	rack:bed("Hiss",voice.whistle,if first or facts.vane then whistle*1.04 else whistle*.32,.9+.25*min(1,self.off*2),9)
	rack:bed("Carrier",voice.rush,if stopped then 0 else .035+.42*self.flow^1.3,.5+.28*self.flow,2.2)
	rack:bed("PumpLow",voice.rush,if stopped then 0 elseif facts.fan then .5+.3*self.flow else .5*min(1,self.fan),.42+.3*self.flow,1.4)
end

-- The iron on the fan: a flag down for every third, and round by itself after.
local function turbine(self,dt,night)
	local wheel=self.wheel
	if not wheel or not wheel.Parent or (night.act or 1)<4 then return end
	local facts=night.facts or {}
	local fan=handle(self,"Fan")
	local done=if facts.fan then 3 else fan and fan:GetAttribute("Kind")=="Haul" and fan:GetAttribute("Stage") or 0
	for i,flag in self.flags do
		local to=if i<=done then 1 else 0
		local at=self.raised[i] or 0
		if at~=to then
			at+=clamp(to-at,-dt*5,dt*5)
			self.raised[i]=at
			flag:PivotTo(frame(flag,ease(at)))
		end
	end
	-- A hand on the drum is a hand on all of it. Once it has caught, WorldView has it.
	local blades=self.blades
	if blades and blades.part.Parent and not facts.fan and self.fan>.01 and felt(self,blades.home.Position,90)>0 then
		blades.turn=(blades.turn+min(self.fan*1.1,1.2)*dt)%TAU
		blades.part.CFrame=blades.home*A(0,0,blades.turn)
	end
	if not facts.fan then return end
	self.rim=(self.rim+self.fan*dt)%1
	if felt(self,self.rimAt:GetAttribute("Home").Position,90)>0 then self.rimAt:PivotTo(frame(self.rimAt,self.rim)) end
end

-- Everything ------------------------------------------------------------------------------------------------
function View:step(dt)
	dt=clamp(dt,0,.25)
	self.clock+=dt
	local ctx=self.ctx
	local s=ctx.state
	local night=s and s.night
	local camera=workspace.CurrentCamera
	self.eye=camera and camera.CFrame.Position
	if self.clock>=self.look then
		self.look=self.clock+.6
		find(self)
	end
	local live=night~=nil and s.phase=="Active"
	if live then
		local row=night.cage
		if s.epoch~=self.epoch then
			-- However it was found is how it has been for a while.
			self.epoch,self.settled=s.epoch,self.clock+.35
			self.down,self.slid,self.slipping,self.knockedAt=nil,nil,nil,-9
			self.knock,self.jolt,self.shake,self.line,self.bow,self.ringing=0,0,0,0,0,-9
			leave(self)
		end
		self.near=felt(self,self.sillAt,FAR)>0
		if self.gate then
			gate(self,dt,row)
			draw(self,row,dt)
			rattle(self,dt)
		end
		steady(self,row)
		feel(self,dt,row)
		pinned(self,dt,row)
		winding(self,row)
		hammer(self)
		air(self,dt,night)
		stream(self,dt)
		turbine(self,dt,night)
	elseif self.swung or self.sense then leave(self) end
	self.rack:step(dt)
end

-- News from the server ------------------------------------------------------------------------------------------
-- What the act sounds like where Dread has nothing to say about it already. All of
-- it is near: from the far end of the building the last blow is only the last one.
-- cue = {{recording, amount, pitch, delay}, ...}
View.Cues={
	CageTooth={{"Bones",.9,1.3},{"Slap",.5,.7,.18}},
	DuctTooth={{"Slap",.8,.65}},
	CageFell={{"Slam",1.2,.84},{"Plate2",1.2,.6},{"Mesh",.8,.85,.02}},
	CageBrace={{"Links",.8,.7},{"Creak",.6,.6,.02}},
	CageOut={{"Wreck",1.3,.72},{"Zip",1,.5,.12},{"Slam",1.2,.62,.36}},
	CageThrow={{"SlapWet",1.1,.62},{"Fall",1,.8,.12}},
	CagePin={{"Clang",.3,1.6}},WinchEase={{"Pawl",.34,.86},{"Links",.10,.8,.03}},
	VaneKnock={{"Plate1",1.1,.5},{"DuctPop",.7,.62,.05},{"Drag1",.6,.6,.3}},
	FanBreak={{"Wreck",1,.65},{"Blow3",.85,.55,.35}},
	FanThird={{"Plate2",.8,.74},{"Boom1",.4,1.1}},
}
local act={}
-- The state says the same thing a little later. The chain has already gone.
function act.CageDrop(self) self.line=max(self.line,.7) end
function act.CageBounce(self)
	self.line=max(self.line,1)
	shove(self,self.sillAt,.5,.4,40)
end
function act.CageShut(self)
	puff(self,self.roof,16)
end
function act.CageBlow(self,_,detail)
	local n=clamp(tonumber(detail) or 1,1,5)
	self.bow,self.bowAt=BULGE*(.55+.17*n),0
	self.shake=max(self.shake,.42+.13*n)
	self.line=max(self.line,.35+.12*n)
	puff(self,self.sill,4+3*n)
	puff(self,self.roof,5+4*n)
	shove(self,self.sillAt,.25+.14*n,.25+.05*n,52)
	-- It is all one duct. Wherever they have run to, the vent there coughs.
	for _,strip in self.strips do strip.rate+=1.1+.35*n end
	local site=self.voice.site
	if site and self.eye and (site.at-self.eye).Magnitude<34 then
		self.vent.part.CFrame=C(site.at+site.out*.3)
		self.vent.emitter:Emit(if self.ctx.settings.reduced then n else 3*n)
	end
end
function act.CageHush(self)
	if self.near and self.ctx.dread and self.ctx.dread.hush then self.ctx.dread:hush(4) end
end
act.CageNear=function(self,_,detail)
	local me,dread=self.ctx.me,self.ctx.dread
	if me and tonumber(detail)==me.slot and dread and dread.hush then dread:hush(2) end
end
-- It comes back through the chain, into the hand that is standing still on it.
function act.CageBrace(self,_,detail)
	self.line=max(self.line,.9)
	shove(self,self.winchAt,.4,.2,12)
	local me,eye=self.ctx.me,self.ctx.eye
	if not me or tonumber(detail)~=me.slot then return end
	self.jolt,self.joltAt=.09,0
	if eye and not self.ctx.settings.reduced then eye:kick(.016,-.006,.012) end
end
-- Whoever was watching gets a lungful of the roof, and no lamps to see through it.
function act.CageOut(self)
	self.thrown,self.down,self.v=self.clock+.6,nil,0
	self.shake,self.line=1,1
	puff(self,self.sill,60)
	puff(self,self.roof,70)
	shove(self,self.sillAt,1.2,.6,60)
	local lights=self.ctx.lights
	if lights and lights.fail then lights.fail("L05",1.4) end
end
-- He was still in there, and nobody was. Wherever they are they hear it go.
function act.CageEmpty(self,pos,detail)
	self.h,self.v,self.down,self.bow=1,0,nil,0
	local dread=self.ctx.dread
	if detail~="Far" or not pos or not dread or not dread.place or not dread.rack then return end
	local far=dread:place(pos,true)
	dread.rack:play("Wreck",far,.7,.56)
	dread.rack:play("Slam",far,.95,.5,.18)
	dread.rack:play("Links",far,.4,.6,.5)
end
-- The band on his wrist, going by over the ceiling, and nobody in it that can hurt.
function act.DuctTick(self,pos)
	local dread=self.ctx.dread
	if pos and dread and dread.tick then dread:tick(pos,.9) end
end
function act.CagePin(self)
	self.knock,self.knockAt=.6,0
end
function act.ClockRing(self)
	self.ringing=self.clock+.96
end
-- Something in the duct has put its shoulder through where the air was going.
function act.VaneKnock(self,pos)
	shove(self,pos,.5,.3,16)
	self.flow*=.3
	self.knockedAt=self.clock
end

function View:cue(kind,pos,detail)
	if not self.cage or not self.winchAt then return end
	local fn=act[kind]
	if fn then fn(self,pos,detail) end
	local dread=self.ctx.dread
	if not pos or not View.Cues[kind] or not dread or not dread.foley or felt(self,pos,90)<=0 then return end
	local mix=self.ctx.audio and self.ctx.audio.mix
	if kind=="CageBrace" and mix and mix.record then
		local mine=tonumber(detail)==self.ctx.me.slot
		if mix:record("b_chain_tremble",if mine then nil else pos,25,if mine then .45 else .2,1,2) then return end
	end
	for _,row in View.Cues[kind] do dread:foley(row[1],pos,row[2],row[3],row[4]) end
end

function View:destroy()
	leave(self)
	if self.gate and self.gate.Parent then
		local at=frame(self.gate,self.h)
		for _,row in self.pieces do row.part.CFrame=at*row.rel end
	end
	if self.needle and self.needle.part.Parent then self.needle.part.CFrame=self.needle.home end
	for _,row in self.loose or {} do if row.part.Parent then row.part.CFrame=row.home end end
	if self.ringer and self.struck and self.ringer.Parent then
		self.ringer.Hammer.Position=self.ringer.PrimaryPart.CFrame:PointToWorldSpace(self.struck)
	end
	table.clear(self.strips)
	self.drop:Destroy()
	self.folder:Destroy()
	self.ctx.draught=nil
end

return View
