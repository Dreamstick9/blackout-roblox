-- Act three, the second half. A locked cabinet beside something's bed, a glass with no
-- lid carried the length of the building, and a rack in the Laboratory that has to be
-- pumped up and held there with somebody at the door.
--
-- The cabinet has four wheels and a latch. A wheel clicks under a hand that is on it and
-- rattles under one in a hurry. The latch opens on the right number and buzzes on any
-- other. With somebody else at the wheels it only leans on its tongue, and they are
-- quieter for it. Once they have the number and it is on there, the doors open for whoever
-- has the latch, and soon after that for nobody. There is always a usable glass to be had
-- from it, however many were dropped.
--
-- A glass is let down into a cradle by the rack, and none of it is lost on the way.
-- Whatever is in it when it gets there decides how well the rack holds its pressure.
--
-- A hand on the pump takes the needle up to the middle of the black and keeps it there.
-- One in a hurry gets there sooner and goes on past it. Nobody's lets it sink. Only time
-- in the black counts and it takes fifteen seconds of that. Into the hatched part and the
-- breaker goes, and the room with it. Somewhere past half way the lamps sag by
-- themselves. What was at the door is inside when they come back.
--
-- As the needle comes into the black all the glass in the room begins to ring, and it goes on
-- until four seconds before the lamps do. Then it stops, the rail by the door, the bench,
-- the cradle next to the hand. Room_L02 has the sound of it. The first time that he comes to
-- that door he says something, in his own voice, and the lamps wait until he has said it.
-- If there is no room for it there he says it at the first gate of the Hall that they have
-- shut before him, see Cage.
local Broadcast=require(script.Parent.Broadcast)
local Reagents={}
Reagents.__index=Reagents
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local UP=Vector3.yAxis
local LAB,WARD="L02","L07"
local CABINET=CFrame.lookAt(V(80.6,12.5,90.7),V(80.6,12.5,80))
-- Between the rack and a locker, with room for whoever is getting out of the locker.
local STAND=CFrame.lookAt(V(-3.28,12.5,-102),V(-3.28,12.5,-90))
local NEST=CFrame.lookAt(V(82.5,12.5,75),V(70,12.5,75))
-- Where each cradle stands on the stand, and the pump.
local ONE,TWO=-.08,.87
local BAYS={C(ONE,1.72,-.1),C(TWO,1.72,-.1)}
local BAR=-1.08
local PUMP,STROKE=C(BAR,3.75,-.36),1.15
-- More of a hurry than this is one. How far off a click is heard, a tongue that catches
-- and the buzzer. A wheel in a hurry is as loud as anything else in one.
local RUSHED=.75
local CLICK,CATCH,BUZZ=7,22,58
local STUCK=1.2
-- How near somebody else has to be to be at the wheels, and how far off again before they
-- are not. The latch goes half way for them. Seconds for the last wheel to come to rest
-- before the latch gives, and before it goes with nobody on it.
local BESIDE,GONE,HALF=9,14,.5
local HOME,ALONE=.35,3
local REFILL=5
-- Percent of the dial. Seconds from nought to the black for a quiet hand and for one in a
-- hurry, and what the needle loses in a second with nobody there.
local LOW,HIGH,TRIP=40,70,85
local MIDDLE=(LOW+HIGH)*.5
local QUIET,QUICK=8,4
local NEED,LEAK,WORN,THIN=15,4.2,2.4,1.6
-- Two knocks, this long to let go of the bar, and what the last of it is worth to a hand
-- that has not, by the travel. Less with a friend's light on it.
local WARNED,LAST,KICK,LIT,MOST=1.7,.5,120,24,36
local DARK=8
local SAG,LOOK=3.5,.8
local SAG_FROM,SAG_TO,LATEST=.55,.65,.92
local INSIDE=7
local STANDS,APPROACH=2.1,12
-- The glass. How long after the needle is in the black it begins if nobody else has begun it,
-- and how long before the lamps the first of it stops. When each of the three does.
local RINGS,CUT=5,4
Reagents.Cut=CUT
-- What he says at the door. How quiet it is before that, how long he takes over it, how long
-- they have it to themselves after, and how long he can be made to wait for a word in.
local STILL,WORDS,AFTER,WAITS=2,5.1,3,14
Reagents.Need,Reagents.Low,Reagents.High,Reagents.Trip=NEED,LOW,HIGH,TRIP
Reagents.Middle,Reagents.Quiet,Reagents.Quick,Reagents.Alone=MIDDLE,QUIET,QUICK,ALONE
Reagents.Dark,Reagents.Sag,Reagents.Look=DARK,SAG,LOOK
local PUDDLES=10
-- Somebody with a glass has arrived when they are this near a cradle.
local HERE=8

-- The pump and the two cradles, against the side of the rack ------------------------------
local function furnish(kit,base)
	local P,M=kit.paint,Enum.Material
	local s=kit.open("RackPump",base,3)
	s:hull("Hull",V(2.72,1.66,1.2),C(0,.83,.1))
	for _,x in {-1.28,1.28} do
		for _,z in {-.42,.6} do s:box("Leg",V(.12,1.62,.12),C(x,.81,z),P.iron) end
	end
	s:box("Skid",V(2.72,.12,1.2),C(0,.06,.09),P.coal)
	s:box("Deck",V(2.72,.1,1.2),C(0,1.62,.09),P.zinc).CastShadow=true
	-- The vessel under the deck, and what feeds it.
	s:roll("Vessel",.5,1.92,C(.24,.86,.12),P.olive).CastShadow=true
	for _,x in {-.5,.24,.98} do s:roll("Strap",.52,.09,C(x,.86,.12),P.iron) end
	s:disc("Sight",.15,.06,C(.24,.92,-.4),P.brass)
	s:disc("Lens",.1,.07,C(.24,.92,-.41),kit.shade(P.ember,.7),M.Glass)
	s:rod("Feed",V(BAR,.5,.12),V(-.72,.86,.12),.07,P.brass)
	-- A board behind, with the pipe that goes across to the machine.
	s:box("Board",V(1.96,1.5,.07),C(.34,2.5,.62),kit.shade(P.sage,.8)).CastShadow=true
	s:rod("Riser",V(1.24,1.6,.45),V(1.24,3.5,.45),.07,P.brass)
	s:rod("Main",V(1.24,3.5,.45),V(-1.42,3.5,.45),.07,P.brass)
	s:rod("Main",V(-1.42,3.5,.45),V(-1.66,3.5,.2),.07,P.brass)
	for _,x in {ONE,TWO} do
		s:rod("Down",V(x,3.5,.45),V(x,2.96,.45),.05,P.brass)
		s:roll("Union",.09,.13,C(x,3.42,.45)*A(0,0,math.pi/2),P.iron)
	end
	s:plate("Notice",V(.74,.42,.03),C((ONE+TWO)/2,2.98,.57),"CHEMICAL\nKEEP UPRIGHT",.13,P.bone,P.ink,Enum.Font.Oswald)
	-- A cup for each, with the front of it open so the glass can be seen going in.
	for _,x in {ONE,TWO} do
		s:post("Cup",.45,.05,C(x,1.695,-.1),P.iron)
		for i=0,5 do
			local turn=math.rad(-100+i*40)
			s:box("Finger",V(.09,.42,.04),C(x,1.9,-.1)*A(0,turn,0)*C(0,0,.43),P.zinc)
		end
		s:box("Tongue",V(.3,.03,.26),C(x,1.69,-.62)*A(math.rad(14),0,0),P.brass)
	end
	-- The barrel is bolted to the deck and the bar comes down on it.
	s:post("Barrel",.17,2.1,C(BAR,1.25,-.36),kit.shade(P.oxide,.9)).CastShadow=true
	s:post("Gland",.22,.12,C(BAR,2.32,-.36),P.brass)
	s:post("Foot",.3,.1,C(BAR,.17,-.36),P.iron)
	for _,y in {.7,1.62} do s:box("Clamp",V(.46,.11,.5),C(BAR,y,-.24),P.iron) end
	local bar=s:child("Bar")
	local wood=s:roll("Grip",.066,.94,PUMP,P.walnut,M.Wood,bar)
	s:mover(bar,wood,"Slide",V(0,-1,0),STROKE)
	s:post("Rod",.045,1.5,PUMP*C(0,-.76,0),P.bare,nil,bar)
	s:box("Head",V(.2,.16,.17),PUMP,P.iron,nil,bar)
	for _,x in {-.38,.38} do s:roll("Tape",.075,.16,PUMP*C(x,0,0),P.tape,M.Fabric,bar) end
	s:grip(bar,PUMP*C(0,0,-.2),wood,PUMP)
	return s.model
end

-- For whoever wants to look at it without a building round it.
Reagents.furnish,Reagents.Stand,Reagents.Bays=furnish,STAND,BAYS

function Reagents.new(ctx)
	local self=setmetatable({ctx=ctx,act=0,bays={{},{}},slots={{},{}},puddles={},dark=0},Reagents)
	self.shell=Broadcast.optional("NightShell")
	self.kit=Broadcast.optional("NightShellKit")
	self.models=require(script.Parent.CargoModels)
	local scenery=ctx.world.Scenery
	local folder=Instance.new("Folder")
	folder.Name="Reagents"
	folder.Parent=scenery
	self.folder=folder
	local function stand(name,make,...)
		local ok,model=pcall(make,...)
		if not ok then warn("[BLACKOUT] "..tostring(model)) return nil end
		model.Name=name
		model.Parent=scenery
		return model
	end
	if self.shell then
		self.cabinet=stand("Reagent",self.shell.build,"ReagentCabinet",CABINET,7)
		local at=self.shell.mount("PressureRack",ctx.handles)
		self.lever=self.cabinet and self.cabinet:FindFirstChild("Latch",true)
		self.swing=self.lever and self.lever:GetAttribute("Travel")
		if at then self.gauge=stand("RackGauge",self.shell.build,"PressureRack",at,2) end
	end
	if self.kit then self.pump=stand("RackPump",furnish,self.kit,STAND) end
	for i=1,2 do
		local spot=self.slots[i]
		spot.pose=self.cabinet and self.cabinet:GetAttribute(if i==1 then "FlaskPose" else "FlaskPose2")
			or CABINET*C(if i==1 then .62 else -.62,3.035,0)
		-- What stands behind the glass is what they are going to carry.
		local bottle=self.cabinet and self.cabinet:FindFirstChild("Flask"..i)
		if bottle then bottle:Destroy() end
		self.bays[i].pose=STAND*BAYS[i]
	end
	self.at=if ctx.handles.Rack then ctx.handles.Rack.CFrame.Position else STAND.Position+UP*3
	-- One breaker between the Laboratory and the feed. Everybody who asks the grid
	-- about that room is asked through here.
	local grid=ctx.grid
	local machine,ward,snapshot=grid.machine,grid.ward,grid.snapshot
	local shown=false
	grid.machine=function(g,room)
		if room==LAB and self:out() then return false end
		return machine(g,room)
	end
	grid.ward=function(g,room)
		if room==LAB and (self:out() or not shown and self:sagging()) then return false end
		return ward(g,room)
	end
	-- A sag is not a cut. The lamps go brown and everybody's board still says LIVE.
	grid.snapshot=function(g)
		shown=true
		local ok,out=pcall(snapshot,g)
		shown=false
		return if ok then out else error(out,0)
	end
	self.raw=function(room) return machine(grid,room) end
	-- A smashed glass is the cabinet's business.
	local cargo=ctx.cargo
	local broke=cargo.broke
	cargo.broke=function(id,at,p)
		if broke then broke(id,at,p) end
		if self.act==3 then self:spill(at,3) end
	end
	return self
end

function Reagents:out()
	return self.ctx.now<self.dark
end
function Reagents:sagging()
	local sag=self.sag
	return sag~=nil and self.ctx.now<sag.at+SAG+LOOK-1e-6
end

local function changed(self) self.ctx.dirty=true end
local function digit(self,i) return tonumber(string.sub(self.ctx.night.code,i,i)) end
local function seated(self)
	local n=0
	for i=1,2 do if self.bays[i].level then n+=1 end end
	return n
end

function Reagents:save()
	if self.act~=3 or not self.wheels then return "" end
	local bays=""
	for i=1,2 do bays..=(if self.bays[i].level then ("%.2f,"):format(self.bays[i].level) else "-,") end
	return ("wheels=%s;bays=%s;held=%.2f;seen=%d;guest=%d;"):format(table.concat(self.wheels),bays,self.held,
		if self.looked then 1 else 0,if self.guested then 1 else 0)
end

-- Wet ---------------------------------------------------------------------------------------
-- Every eighth over the lip lies where it fell, and a boot in it is heard.
function Reagents:spill(at,amount)
	local ctx=self.ctx
	local floor=workspace:Raycast(at+UP*.5,-UP*7,ctx.rays)
	if not floor or floor.Normal.Y<.97 then return end
	at=floor.Position
	for _,p in self.puddles do
		if ((p.at-at)*V(1,0,1)).Magnitude<2.2 and math.abs(p.at.Y-at.Y)<1 then
			p.size=math.min(3.4,p.size+.35*amount)
			p.part.Size=V(p.size,.04,p.size*.82)
			return
		end
	end
	if #self.puddles>=PUDDLES then table.remove(self.puddles,1).part:Destroy() end
	local size=1.5+.35*amount
	local part=Instance.new("Part")
	part.Name="Wet patch"
	part.Size=V(size,.04,size*.82)
	part.CFrame=C(at+UP*.012)*A(0,self.roll(0,628)/100,0)
	part.Color,part.Material=Color3.fromRGB(74,70,34),Enum.Material.SmoothPlastic
	part.Transparency,part.Reflectance=.3,.22
	part.Anchored,part.CanTouch,part.CastShadow=true,false,false
	part:SetAttribute("Wet",true)
	part.Parent=self.folder
	table.insert(self.puddles,{part=part,at=at,size=size})
end
local function dry(self)
	for _,p in self.puddles do p.part:Destroy() end
	table.clear(self.puddles)
end

-- The cabinet ----------------------------------------------------------------------------------
local function lock(self,name,fallback)
	local child=self.cabinet and self.cabinet:FindFirstChild(name,true)
	return child and child:GetAttribute("Handle") or CABINET*fallback
end

local function print(self,i)
	if self.cabinet then self.shell.digit(self.cabinet,i,self.wheels[i]) end
end

-- Two places on a quiet turn catch the tongue. One is five teeth out.
-- A hand taking up the slack keeps the cabinet from ringing like a bell.
local function click(self,i,rushed)
	local ctx=self.ctx
	local latch=ctx.haul.rows.Reagent
	local held=latch~=nil and latch.hands[1]~=nil
	local blind=ctx.night.size>=2 and not self.facts.digits
	if rushed then
		if held then return CATCH end
		if blind and ctx.night.dial then ctx.night.dial:rattle() end
		return if blind then BUZZ else ctx.rules.Hands.Slide.Noise
	end
	if blind and (self.wheels[i]-digit(self,i))%5==0 then
		ctx.emit("DoubleClick",ctx.handles["Reagent"..i].CFrame.Position,tostring(i))
		if not held then return CATCH end
	end
	return CLICK
end

-- Left to right, and each of them says which it is. The number is drawn by whoever is
-- looking at it, from the handle: said here as well it would be an old one, on a bad line.
local WHEELS={"First wheel","Second wheel","Third wheel","Fourth wheel"}
local function wheel(self,i)
	local ctx=self.ctx
	local id="Reagent"..i
	local part=Broadcast.grip(ctx,id,lock(self,"Wheel"..i,C(-.74+(2.5-i)*.3,3.46,-1.34)),WARD)
	part:SetAttribute("Beside",true)
	ctx.haul:add(id,{solver="Spin",dial=true,detents=10,wrap=true,part=part,at=self.wheels[i]/10,label=WHEELS[i],
		room=WARD,hands=1,onEvent=function(row,name,p)
			if name~="notch" then return end
			self.wheels[i]=row.state.stage
			self.turned,self.rightAt=true,nil
			if p then self.turner=p.slot end
			ctx.noise(part.CFrame.Position,click(self,i,row.state.hurry>=RUSHED),"Haul",nil,id)
		end})
end

local function right(self)
	for i=1,4 do if self.wheels[i]~=digit(self,i) then return false end end
	return true
end
local function unlock(self,slot)
	local ctx=self.ctx
	local at=ctx.handles.Reagent.CFrame.Position
	ctx.trace("Cabinet","Open / "..(slot or 0))
	self:open()
	ctx.emit("CodeRight",at)
	ctx.night:fact("code",slot)
end
local latch
local function try(self,p)
	local ctx=self.ctx
	if right(self) then unlock(self,p and p.slot) return end
	local at=ctx.handles.Reagent.CFrame.Position
	-- Everything in the building knows somebody is guessing.
	self.stuck=ctx.now+STUCK
	latch(self,false)
	ctx.emit("CodeWrong",at)
	if ctx.night.size>=2 and ctx.night.dial then ctx.night.dial:rattle() end
	ctx.noise(at,BUZZ,"Machine",nil,"Reagent")
	ctx.trace("Cabinet","Wrong / "..table.concat(self.wheels))
end
-- leans is with somebody else at the wheels. Then half way is as far as it goes, and it
-- stays there for as long as there is a hand on it. How far that is is written on the
-- steel, so a latch that goes another way is another handle.
function latch(self,leans)
	local ctx=self.ctx
	local old,at=ctx.haul.rows.Reagent,0
	if old and leans~=self.leans then
		at=if leans then math.min(1,old.at/HALF) else old.at*HALF
		Broadcast.ungrip(ctx,"Reagent")
	end
	self.leans=leans
	if self.lever then self.lever:SetAttribute("Travel",self.swing*(if leans then HALF else 1)) end
	local part=ctx.handles.Reagent or Broadcast.grip(ctx,"Reagent",lock(self,"Latch",C(-1.52,3.5,-1.32)),WARD)
	part:SetAttribute("Beside",true)
	ctx.haul:add("Reagent",{solver="Slide",part=part,catch=false,at=at,ends=not leans,room=WARD,hands=1,
		label=if leans then "Hold the latch" else "Pull the latch",
		why=if leans then function(row) return if row.at>=1 then "hold it: somebody else turns the numbers" else nil,"Reagent1" end else nil,
		can=function() return ctx.now>=(self.stuck or 0),"It has sprung back" end,
		onDone=function(_,p) try(self,p) end})
end
local function shared(self)
	local n,near=0,if self.leans then GONE else BESIDE
	for _,p in self.ctx.crew do
		if p.connected and p.life=="Up" and p.root and ((p.root.Position-CABINET.Position)*V(1,0,1)).Magnitude<near then n+=1 end
	end
	return n>=2
end
-- Whether the number has been heard, all but one of it. Until then the lock does nothing by
-- itself, or two people with good ears would have it open without ever going near the set.
local function heard(self)
	if self.facts.digits then return true end
	local dial,n=self.ctx.night.dial,0
	for i=1,4 do if dial and dial.heard and dial.heard[i] then n+=1 end end
	return n>=3
end
-- What the lock does with nobody pulling at it.
local function tongue(self,now)
	local row=self.ctx.haul.rows.Reagent
	if not row then return end
	local hand=row.hands[1]
	if not hand and shared(self)~=self.leans then latch(self,not self.leans) end
	if not right(self) then self.rightAt=nil return end
	if not heard(self) then
		local hint=hand and self.leans and self.ctx.night:plain()
		if not hint or not hint.code then self.rightAt=nil return end
	end
	self.rightAt=self.rightAt or now
	if hand then
		-- Pulled all the way it opens by itself. From half way it only has to be let.
		if self.leans and row.at>=1-1e-3 and now>=self.rightAt+HOME then unlock(self,hand.p.slot) end
	elseif now>=self.rightAt+ALONE then unlock(self,self.turner) end
end

local function stock(self,i,sample)
	local slot,cargo=self.slots[i],self.ctx.cargo
	if slot.sample then slot.sample:Destroy() slot.sample=nil end
	slot.id=nil
	if sample then
		slot.sample=cargo:sample("Glass",slot.pose)
		slot.sample.Parent=self.folder
	else slot.id=cargo:reveal("Glass",slot.pose) end
end

function Reagents:open()
	local ctx=self.ctx
	for i=1,4 do Broadcast.ungrip(ctx,"Reagent"..i) end
	Broadcast.ungrip(ctx,"Reagent")
	self:unlatch()
	for i=1,2 do stock(self,i) end
	changed(self)
end

-- Restore the pose on a late checkpoint without spawning any new cargo.
function Reagents:unlatch()
	self.opened=true
	if self.cabinet then
		for i=1,4 do self.shell.digit(self.cabinet,i,digit(self,i)) end
		if self.lever then
			self.lever:SetAttribute("Travel",self.swing)
			self.shell.pose(self.lever,1)
		end
		for _,name in {"DoorL","DoorR"} do self.shell.pose(self.cabinet[name],1) end
		self.cabinet:SetAttribute("Opened",true)
	end
end
local function shut(self)
	self.opened=false
	if self.cabinet then
		for _,name in {"DoorL","DoorR"} do self.shell.pose(self.cabinet[name],0) end
		if self.lever then self.shell.pose(self.lever,0) end
		self.cabinet:SetAttribute("Opened",false)
		for i=1,4 do print(self,i) end
	end
end

-- Glass -----------------------------------------------------------------------------------------
local function each(self)
	local list={}
	for id,item in self.ctx.cargo.records do if item.fill then table.insert(list,item) end end
	table.sort(list,function(a,b) return a.id<b.id end)
	return list
end
local function usable(self,item)
	return item.fill>=self.ctx.rules.Glass.Useful-1e-6
end

-- A cradle belongs to one glass at a time, whichever is on its way. The fitting is
-- drawn from the load named on the handle, so another glass is another handle.
local function cradle(self,i,key)
	local ctx,bay=self.ctx,self.bays[i]
	if bay.name then
		Broadcast.ungrip(ctx,bay.name)
		bay.mark:Destroy()
		bay.name,bay.mark=nil,nil
	end
	bay.key=key
	if not key then return end
	self.cut=(self.cut or 0)+1
	local name=("GlassSeat%d_%d"):format(i,self.cut)
	local mark=Instance.new("Part")
	mark.Name=name
	mark.Size,mark.Transparency,mark.CFrame=V(.2,.2,.2),1,bay.pose
	mark.Anchored,mark.CanCollide,mark.CanTouch,mark.CanQuery,mark.CastShadow=true,false,false,false,false
	mark.Parent=ctx.world.Markers
	local part=Broadcast.grip(ctx,name,bay.pose*C(0,1.02,-.5),LAB)
	part:SetAttribute("Key",key)
	bay.name,bay.mark=name,mark
	-- The arms are level from the moment they are on it. Nothing goes over the side of one
	-- that is being let down, whoever is behind them.
	bay.row=ctx.haul:add(name,{solver="Trace",part=part,label="Set the glass in",room=LAB,
		can=function(p)
			if not p.hand or not ctx.rules.isGlass(p.hand) then return false,"It wants the chemical" end
			local item=ctx.cargo.records[p.hand]
			if not item or not usable(self,item) then
				-- They were told when it happened. Told once more here, and after that
				-- there is nowhere to put it.
				if item then item.refused=true end
				self.nextBay=0
				return false,ctx.cargo.Half
			end
			if p.hand==bay.key then return true end
			for _,other in self.bays do if other.key==p.hand then return false,"The other cradle" end end
			self.nextBay=0
			return false,"The cradle has moved"
		end,
		onEvent=function(row,event)
			-- In a hurry it knocks against the jaws on the way.
			if event=="notch" and row.state.hurry>=RUSHED then ctx.emit("GlassRing",part.CFrame.Position,key) end
		end,
		onDone=function(_,p) self:fit(i,p) end})
end

local function stands(self,i)
	local bay=self.bays[i]
	if bay.model then bay.model:Destroy() bay.model=nil end
	if not bay.level then return end
	local model=self.models.build("Seated glass",self.models.props.Glass,bay.pose)
	self.models.fill(model,math.ceil(bay.level*8-1e-6))
	model.Parent=self.folder
	bay.model=model
end

local function arrive(self,slot)
	local ctx=self.ctx
	if self.facts.glass or seated(self)<self.need then return end
	ctx.night:fact("glass",slot)
end

function Reagents:fit(i,p)
	local ctx,bay=self.ctx,self.bays[i]
	local key=bay.key
	bay.level=ctx.cargo:level(key) or ctx.rules.Glass.Useful
	ctx.cargo:spend(key)
	cradle(self,i,nil)
	stands(self,i)
	ctx.emit("GlassSeat",bay.pose.Position,tostring(i))
	ctx.trace("GlassSeat",("%s / %.2f"):format(key,bay.level))
	if p then p.selected=0 end
	ctx.checkpoint:mark(ctx.night:keep())
	changed(self)
	arrive(self,p and p.slot)
end

-- With a second pair of eyes on the rim they can walk it over quietly.
-- Running right past it sets it ringing even in the beam.
local function ring(self,item,now)
	local p,ctx=item.owner,self.ctx
	if not p or not p.root or now<(self.rings[item.id] or 0) then return end
	local company,boots=false,false
	for _,q in ctx.crew do
		if q==p or not q.connected or q.life~="Up" or not q.root then continue end
		company=true
		if (q.going or 0)>16 and (q.root.Position-p.root.Position).Magnitude<10 then boots=true break end
	end
	if not company then return end
	if not boots then
		if (p.going or 0)<=ctx.rules.GlassCrouch+.5 then return end
		if ctx.haul:torchSteady(p.root)(p)<1 then return end
	end
	self.rings[item.id]=now+1.5
	ctx.emit("GlassRing",item.pose.Position,item.id)
	ctx.noise(item.pose.Position,if boots then BUZZ else 36,"Clink",p.slot,item.id)
	-- Two different glasses sounding together give away where they're headed.
	-- A tin can still pull it off the door. Never call it off a chase.
	if self.need==2 and not self.crossing and self.lastGlass and self.lastGlass~=item.id
		and now-self.lastRing<=3 and ctx.hunter and ctx.hunter.mode~="Chase" then
		local door=Broadcast.doorway(ctx,LAB,self.at,383)
		if door:pass({6,9},{5,8}) then self.crossing=door end
	end
	self.lastGlass,self.lastRing=item.id,now
end

local function carry(self,now)
	local ctx=self.ctx
	local list=each(self)
	-- What has gone over the side since last time.
	local fine=0
	for _,item in list do
		if ctx.night.size>1 then ring(self,item,now) end
		local seen=self.seen[item.id] or item.eighths
		if item.eighths<seen and item.owner then self:spill(item.pose.Position,seen-item.eighths) end
		self.seen[item.id]=item.eighths
		-- A glass in an absent friend's hands cannot fill a cradle.
		if usable(self,item) and not (item.owner and ctx.night:absent(item.owner)) then fine+=1 end
	end
	local free=self.need-seated(self)
	if free<=0 then arrive(self,nil) return end
	-- Never fewer of them in the building than there are places for.
	if fine<free then
		self.refillAt=self.refillAt or now+REFILL
		if now>=self.refillAt then
			self.refillAt=nil
			for i,slot in self.slots do
				local old=ctx.cargo.records[slot.id or ""]
				if old and not old.owner and (old.pose.Position-slot.pose.Position).Magnitude<1 then
					if usable(self,old) then continue end
					ctx.cargo:spend(old.id)
				end
				stock(self,i)
				ctx.emit("Refill",slot.pose.Position,slot.id)
				break
			end
		end
	else self.refillAt=nil end
	if now<self.nextBay then return end
	self.nextBay=now+.25
	local taken={}
	for i=1,self.need do
		local bay=self.bays[i]
		if bay.row and bay.row.hands[1] then taken[bay.key]=true end
	end
	for i=1,self.need do
		local bay=self.bays[i]
		if bay.level or bay.row and bay.row.hands[1] then continue end
		-- It is for whoever gets here first with one that is any good, and not for
		-- whoever picked theirs up first. Until somebody does, it stays as it is.
		local pick,range
		for _,item in list do
			local p=item.owner
			if taken[item.id] or not p or not p.root or not usable(self,item) then continue end
			local d=(p.root.Position-bay.pose.Position).Magnitude
			if item.id==bay.key then d=if d<HERE then d-2 else HERE elseif d>=HERE then d+=HERE end
			if not range or d<range then pick,range=item.id,d end
		end
		if not pick then
			-- One that was turned away is not asked for again.
			local old=bay.key and ctx.cargo.records[bay.key]
			pick=if old and (usable(self,old) or not old.refused) then bay.key else "Glass"
		end
		taken[pick]=true
		if pick~=bay.key then cradle(self,i,pick) end
	end
end

-- The rack ------------------------------------------------------------------------------------------
local function handle(self)
	return self.ctx.handles.RackPump
end
local function read(self,force)
	local now,part=self.ctx.now,handle(self)
	if not part or not force and now<self.nextRead then return end
	self.nextRead=now+.1
	local steam,done=math.round(self.steam*2)/200,math.round(self.held/NEED*50)/50
	if part:GetAttribute("Steam")~=steam then part:SetAttribute("Steam",steam) end
	if part:GetAttribute("Done")~=done then part:SetAttribute("Done",done) end
	-- Six lamps on the machine have always counted for it.
	local old=self.ctx.handles.Rack
	local teeth=math.floor(self.held/NEED*6+1e-6)
	if old and old:GetAttribute("Teeth")~=teeth then
		if teeth>(old:GetAttribute("Teeth") or 0) then self.ctx.emit("Tooth",old.CFrame.Position,"Rack") end
		old:SetAttribute("Teeth",teeth)
	end
end

local function rig(self)
	local ctx=self.ctx
	if handle(self) then return end
	local at=self.pump and self.pump.Bar:GetAttribute("Handle") or STAND*PUMP*C(0,0,-.2)
	local part=Broadcast.grip(ctx,"RackPump",at,LAB)
	self.pumpAt=0
	-- Stroke after stroke for as long as it is held. Contracts has how long one takes.
	ctx.haul:add("RackPump",{solver="Slide",part=part,catch=false,ends=false,label="Work the pump",room=LAB,
		can=function() return self.raw(LAB) and not self:out(),if self:out() then "The breaker's out" else "No power in here" end,
		-- Done is on the handle already. It only goes up with the pressure where it should be.
		why=function()
			if self.sag or self.cutAt or self.held>=NEED-1e-6 then return "hold on" end
			if self.steam>HIGH then return "too much pressure: let go for a moment",nil,true end
			return if self.steam<LOW then "pressure is low: keep pumping" else nil
		end,
		onMove=function(row,p)
			self.stroke+=math.abs(row.at-self.pumpAt)
			self.pumpAt=row.at
			if p then self.who=p.slot end
		end})
	self.door=Broadcast.doorway(ctx,LAB,self.at,353)
	self.door:hush(true)
	read(self,true)
	changed(self)
end

local function thin(self)
	local sum,n=0,0
	for i=1,2 do
		local level=self.bays[i].level
		if level then sum+=level n+=1 end
	end
	return 1-(if n>0 then sum/n else 1)
end
-- What it loses in a second. A worn seal, a thin mixture and more people to share it.
function Reagents:leak()
	local leak=LEAK+WORN*math.min(1,self.held/NEED)+THIN*2*thin(self)
	return if self.need>1 and not self.alone then leak*1.25 else leak
end

local function trip(self,now)
	local ctx=self.ctx
	self.dark,self.steam,self.sag=now+DARK,0,nil
	self.tripped=true
	local row=ctx.haul.rows.RackPump
	if row then for i=#row.hands,1,-1 do ctx.haul:drop(row.hands[i].p) end end
	-- One bang, in the dark, and nothing between it and the door.
	self.door:hush(false)
	ctx.emit("Breaker",self.at,tostring(DARK))
	ctx.noise(self.at,BUZZ,"Machine",nil,"Rack")
	ctx.trace("Breaker",("%.1f s kept"):format(self.held))
	read(self,true)
	changed(self)
end

-- All of it at once. Moment_L02 says when, or it begins by itself.
function Reagents:ring()
	if self.ringAt or self.looked then return end
	self.ringAt=self.ctx.now
	self.ctx.trace("Glass","Ringing")
	changed(self)
end

-- *I'm all right. Open the door.* Once in a night, the first time that he stands there with
-- the lamps white, and it is he who says it: from his mouth, or not at all. True while there
-- is still something to come.
local function word(self,now)
	local ctx=self.ctx
	local night=ctx.night
	if self.wordsEnd then return now<self.wordsEnd+AFTER end
	local rate=night.rate
	if night.kept.Open or not rate.may then return false end
	local here=self.thereAt and self.door:there()
	if not here or self:out() then
		-- He has been called away. It will do for the next time that he comes.
		if self.wordAt then rate:over("Open") end
		self.wordAt,self.asked=nil,nil
		return false
	end
	-- The pump hand can leave during the quiet. Another listener in the
	-- lab can still hear it, but never spend the line on an empty room.
	local p
	for _,q in ctx.crew do
		if q.connected and q.life=="Up" and not q.hide and not q.rejoining and q.root and q.root.Parent
			and q.room==LAB and (not p or q.hold and q.hold.id=="RackPump") then p=q end
	end
	if self.wordAt then
		if not p then
			rate:over("Open")
			self.wordAt=nil
			return false
		end
		if not rate:holds("Open") then self.wordAt=nil return true end
		if now<self.wordAt then return true end
		self.wordAt,self.wordsEnd=nil,now+WORDS
		night.kept.Open="said"
		ctx.emit("Mimic",here+UP*4.6,"open")
		ctx.trace("Mimic","open")
		ctx.checkpoint:mark(night:keep())
		return true
	end
	self.asked=self.asked or now
	if now>=self.asked+WAITS then return false end
	if not p then return false end
	local at=rate:may(ctx,p,"Open",{near=false,quiet=STILL,seconds=WORDS+.35,every=0,shared=true})
	-- What is quiet beforehand has to be over by the time that he opens his mouth.
	if at then self.wordAt=at+.35 end
	return true
end

-- The lamps go brown for three and a half seconds. It takes two strides in the dark
-- and stops, and then for less than a second there is all the light there ever was.
local function sag(self,now)
	local ctx=self.ctx
	self.sag={at=now}
	self.looked=true
	self.door:hush(false)
	self.sag.inside=self.door:enter(INSIDE,self.at)
	ctx.emit("LampSag",self.at,tostring(SAG))
	ctx.trace("LampSag",if self.sag.inside then "It is coming in" else "Nobody there")
	changed(self)
end
local function sagged(self,now)
	local ctx,state=self.ctx,self.sag
	if not state.back and now>=state.at+SAG then
		state.back=true
		local body=ctx.hunter
		local at=if state.inside and body and body.position and ctx.roomAt(body.position)==LAB then body.position else nil
		ctx.emit("LampBack",at,if at then "Inside" else "")
		ctx.trace("LampBack",if at then "Inside" else "Nothing")
		changed(self)
	end
	if now>=state.at+SAG+LOOK then
		self.sag=nil
		-- The room is safe again from this instant. It has already turned to go.
		if self.door then self.door.nextAsk=now+8 self.door:hush(true) end
		changed(self)
	end
end

-- Two knocks in the pipe before the pressure comes back at them. Let go of the
-- bar, or put a friend's light on the hand that's still working.
local function knock(self,now)
	local row=self.ctx.haul.rows.RackPump
	local standing=0
	for _,p in self.ctx.crew do if p.connected and p.life=="Up" then standing+=1 end end
	if standing<2 or not row or self.sag or self:out() or not self.raw(LAB) then
		self.returnAt=nil
		return
	end
	if not self.returnAt then
		if self.steam<MIDDLE-5 or self.steam>HIGH or now<self.nextKnock or not row.hands[1] then return end
		-- The knocks have to reach them and the word that they let go has to come back.
		local post=0
		for _,hand in row.hands do
			local ok,ping=pcall(function() return hand.p.player:GetNetworkPing() end)
			if ok and type(ping)=="number" then post=math.max(post,math.min(.5,2*ping)) end
		end
		self.returnAt,self.nextKnock,self.kick=now+WARNED+post,now+9,0
		self.ctx.emit("RackKnock",self.at)
	elseif now>=self.returnAt then
		self.steam+=math.min(MOST,self.kick)
		self.returnAt=nil
	elseif now>=self.returnAt-LAST and self.stroke>0 and row.hands[1] then
		local steady=self.ctx.haul:torchSteady(row.part)(row.hands[1].p)<1
		self.kick+=self.stroke*(if steady then LIT else KICK)
	end
end

-- What the bar has done since last time. As long as it goes nothing is lost. A quiet hand
-- feels the weight come up under it and gives it no more than that. One in a hurry does not.
local function raise(self,leak,dt)
	local row=self.ctx.haul.rows.RackPump
	if self.stroke<=0 or not row then return end
	local s=row.state
	local worked=self.stroke/(s.slow+(s.fast-s.slow)*s.hurry)
	local net=LOW/(QUIET+(QUICK-QUIET)*s.hurry)/(1+thin(self))
	local to=self.steam+worked*net+leak*dt
	if s.hurry<RUSHED then to=math.max(self.steam,math.min(MIDDLE+leak*dt,to)) end
	self.steam=to
end

local function press(self,dt,now)
	local ctx=self.ctx
	local fed=self.raw(LAB)
	local out=self:out()
	if self.tripped and not out then
		self.tripped=nil
		self.door:hush(true)
		ctx.emit("BreakerIn",self.at)
		changed(self)
	end
	local leak=if fed then self:leak() else 14
	if fed and not out then raise(self,leak,dt) end
	if ctx.night.size>1 then knock(self,now) end
	self.stroke=0
	self.steam=math.clamp(self.steam-leak*dt,0,100)
	if self.sag then sagged(self,now) end
	if self.steam>TRIP then trip(self,now) return end
	local band=self.steam>=LOW and self.steam<=HIGH
	if band~=self.band then
		self.band=band
		if band then self.bandAt=self.bandAt or now end
		ctx.emit("RackBand",self.at,if band then "In" else "Out")
		changed(self)
	end
	if band and now>=self.bandAt+(if ctx.night.kept.Moment_L02 then 1 else RINGS) then self:ring() end
	if band and fed and not self.sag then self.held=math.min(NEED,self.held+dt) end
	-- A machine at pressure is as loud as any of them, except while it is starved.
	if now+1e-6>=self.beatAt and self.steam>=20 and not self.sag then
		self.beatAt=now+1
		ctx.noise(self.at,if self.steam>=LOW then ctx.rules.Noise.Machine else 44,"Machine",nil,"Rack")
	end
	read(self)
	if self.steam>=20 then self.lastSteam=now end
	if not self.looked then
		if self.steam>=20 then self.door:want({8,12})
		elseif now>self.lastSteam+14 then self.door:leave() end
		local part=self.held/NEED
		-- Give it time to be standing there. Caught halfway up it is still getting its
		-- feet under it when the lamps come back, and there is nobody inside.
		self.thereAt=if self.door:there() then self.thereAt or now else nil
		local speaking=fed and word(self,now)
		local lead=CUT/NEED
		-- A long walk can still be in progress when a second hand gets
		-- the pump to pressure. Wait only for a live visit, and bound it.
		local late=part>=LATEST-lead
		if late then self.deadline=self.deadline or now+APPROACH end
		local coming=late and not self.thereAt and not self.cutAt and now<self.deadline and self.door:coming()
		if coming then return end
		local ready=not speaking or self.wordsEnd and now+CUT>=self.wordsEnd+AFTER
		if self.cutAt then
			-- A late arrival can still claim the quiet before the lamps go.
			if not fed or not ready then
				self.cutAt=nil
				changed(self)
			elseif now>=self.cutAt+CUT then
				self.cutAt=nil
				if self.thereAt or late then sag(self,now) else changed(self) end
			end
		elseif part>=self.sagAt-lead and fed and ready
			and (self.thereAt and now+CUT>=self.thereAt+STANDS or late) then
			self.cutAt=now
			ctx.trace("Glass","Stopping")
			changed(self)
		end
		-- It does not hold before that has been seen to.
		if self.cutAt or speaking then return end
	end
	if self.held>=NEED-1e-6 and not self.sag then
		local door=self.door
		ctx.emit("RackDone",self.at)
		read(self,true)
		self.door=nil
		door:leave()
		door:hush(false)
		ctx.night:fact("rack",self.who)
	end
end

-- Beginning and going back --------------------------------------------------------------------------
local function clear(self)
	local ctx=self.ctx
	for i=1,4 do Broadcast.ungrip(ctx,"Reagent"..i) end
	Broadcast.ungrip(ctx,"Reagent")
	Broadcast.ungrip(ctx,"RackPump")
	for i,bay in self.bays do
		cradle(self,i,nil)
		bay.level,bay.row=nil,nil
		stands(self,i)
	end
	for _,slot in self.slots do
		if slot.sample then slot.sample:Destroy() end
		slot.sample,slot.id=nil,nil
	end
	for _,name in {"door","guest","crossing"} do
		local door=self[name]
		if door then door:leave() door:hush(false) end
		self[name]=nil
	end
	dry(self)
	self.dark,self.sag,self.tripped,self.stuck,self.refillAt,self.thereAt=0,nil,nil,nil,nil,nil
	self.leans,self.rightAt,self.turner=false,nil,nil
end

local function recall(self)
	local night=self.ctx.night
	local kept={}
	for key,value in string.gmatch(night.kept.Reagents or "","(%w+)=([^;]*);") do kept[key]=value end
	local roll=night:dice(371)
	self.wheels={}
	for i=1,4 do
		self.wheels[i]=tonumber(string.sub(kept.wheels or "",i,i)) or (digit(self,i)+roll(2,8))%10
	end
	local n=0
	for value in string.gmatch(kept.bays or "","([^,]*),") do
		n+=1
		if self.bays[n] then self.bays[n].level=tonumber(value) end
	end
	self.held=math.clamp(tonumber(kept.held) or 0,0,NEED-.5)
	self.looked,self.guested=kept.seen=="1",kept.guest=="1"
	self.sagAt=SAG_FROM+(SAG_TO-SAG_FROM)*roll(0,100)/100
end

function Reagents:stage(act,facts)
	local ctx=self.ctx
	if self.epoch==ctx.epoch and self.act==act then return end
	if self.epoch~=ctx.epoch then self.emptySince,self.checkAt=nil,nil end
	self.epoch,self.act,self.facts=ctx.epoch,act,facts
	clear(self)
	self.roll=ctx.night:dice(379+(ctx.epoch or 0)*13)
	self.need=if ctx.night.size>=3 then 2 else 1
	self.seen,self.nextBay,self.nextLook,self.turned,self.workedAt={},0,0,false,nil
	self.rings={}
	self.lastGlass,self.lastRing=nil,nil
	self.steam,self.stroke,self.band,self.beatAt,self.nextRead,self.lastSteam=0,0,false,0,0,0
	self.returnAt,self.nextKnock,self.deadline=nil,0,nil
	self.ringAt,self.bandAt,self.cutAt,self.wordAt,self.wordsEnd,self.asked=nil,nil,nil,nil,nil,nil
	if self.wheels==nil or act<=3 then recall(self) end
	if act~=3 then
		-- Behind glass until its turn comes, and standing open afterwards.
		if act<3 then
			shut(self)
			for i=1,2 do stock(self,i,true) end
		else
			if ctx.night.kept.Moment_L07 or ctx.night.kept.CabinetShut then shut(self)
			elseif facts.code and not self.opened then self:unlatch() end
			for i=1,self.need do
				self.bays[i].level=self.bays[i].level or 1
				stands(self,i)
			end
		end
		return
	end
	if facts.glass then
		for i=1,self.need do self.bays[i].level=self.bays[i].level or ctx.rules.Glass.Useful end
	end
	for i=1,2 do stands(self,i) end
	if facts.glass and ctx.night.kept.CabinetShut then shut(self)
	elseif facts.code then self:open()
	else
		shut(self)
		for i=1,2 do stock(self,i,true) end
		for i=1,4 do wheel(self,i) end
		latch(self,false)
	end
	if facts.glass and not (ctx.night.wash and ctx.night.wash:locks()) then rig(self) end
end

-- Something has been sleeping in here -----------------------------------------------------------------
-- Its bed belongs to a later act. It has to have been there all along.
local function bed(self)
	local found
	for _,m in self.ctx.world.Scenery:GetChildren() do
		if m~=self.nest and m:GetAttribute("Piece")=="Nest" then found=true break end
	end
	if found and self.nest then self.nest:Destroy() self.nest=nil
	elseif not found and not self.nest and self.shell and not (self.ctx.nest and self.ctx.nest.wake) then
		local ok,model=pcall(self.shell.build,"Nest",NEST,5)
		if ok then
			model.Name="Bedding"
			model.Parent=self.ctx.world.Scenery
			self.nest=model
		end
	end
end
local function visitors(self,now)
	local ctx=self.ctx
	for slot=1,4 do
		local p=ctx.crew[slot]
		if not p or not p.connected or p.life~="Up" or not p.root or p.room~=WARD then continue end
		if not self.smelt and (p.root.Position-NEST.Position).Magnitude<13 then
			self.smelt=true
			ctx.emit("NestSeen",NEST.Position,tostring(slot))
		end
	end
	-- Whoever is bent over the wheels hears it come home. It listens at the door and
	-- goes, if nobody gives it a reason not to.
	if self.facts.code or self.guested or not self.turned then return end
	self.workedAt=self.workedAt or now
	if now<self.workedAt+4 then return end
	self.guest=self.guest or Broadcast.doorway(ctx,WARD,CABINET.Position+UP*3.5,367)
	if self.guest:pass({9,13},{4,6}) then self.guested=true end
end

function Reagents:tick(dt)
	local ctx=self.ctx
	if self.act>3 and ctx.night.kept.Moment_L02=="Wash" then
		local room=ctx.night.moments.L02
		if room and room.tidy then room.tidy(ctx.night) end
	end
	local medical=ctx.night.moments and ctx.night.moments.L07
	if self.act>=3 and self.act<=5 and self.facts.code and medical and medical.empty then
		medical.empty(self)
		-- Leave replacement glasses available until the last cradle is full.
		if self.opened and self.facts.glass and self.emptySince then
			shut(self)
			ctx.night.kept.CabinetShut="1"
			ctx.dirty=true
		end
	end
	if self.act~=3 then return end
	local now=ctx.now
	if now>=self.nextLook then
		self.nextLook=now+1
		-- Dead crew still have a connection. If nobody is standing the
		-- lift will restore the job, including whichever bay was filled.
		local here=0
		for _,p in ctx.crew do if p.connected and p.life=="Up" then here+=1 end end
		self.alone=here==1
		if here>0 and here<3 and self.need>1 and not self.facts.glass then
			self.need=1
			cradle(self,2,nil)
			if self.bays[2].level then cradle(self,1,nil) end
			changed(self)
		end
		bed(self)
		visitors(self,now)
	end
	if self.guest then self.guest:tick() end
	if not self.facts.code then tongue(self,now) end
	if not self.facts.code then return end
	if not self.opened and not self.facts.glass then self:open() end
	if not self.facts.glass then carry(self,now) end
	if self.crossing then
		if self.facts.glass then
			self.crossing:leave()
			self.crossing=nil
		else self.crossing:tick() end
	end
	if self.facts.glass and not self.facts.rack and not (ctx.night.wash and ctx.night.wash:locks()) then
		rig(self)
		self.door:tick()
		press(self,dt,now)
	end
end

function Reagents:snapshot()
	if self.act~=3 then return nil end
	return {open=self.opened==true,need=self.need,seated=seated(self),band=self.band==true,
		ring=if not self.looked then self.ringAt else nil,cut=self.cutAt,
		trip=if self:out() then self.dark else nil,sag=if self.sag then self.sag.at else nil}
end

return Reagents
