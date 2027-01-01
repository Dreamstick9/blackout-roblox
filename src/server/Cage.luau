-- Act four. A cage in the Main Hall, a gate on a chain, and one pin holding it up.
--
-- Something is living in the duct. While it is loose no air goes the right way.
-- So it has to be shut in, and while it is shut in there is time to run.
--
--   The bait     anything it can hear in there: the wound clock, a tin, a person
--                with a way out at the back that it does not fit through
--   The hall     six ways in, and HallGates has them. With five of them shut it tries two
--                from outside, there is nothing for a while, and then it comes by the one
--                that is torn. With one left open it comes by that one, behind whoever is
--                at the winch, and stands there and listens before it does anything else
--   The lip      it comes, stops outside and listens. A breath too near, and it
--                knows. Then it goes in, puts its hand on the clock and leaves
--   The chain    whoever has a hand on it feels all of that: every step as it
--                comes, a shiver while it stands outside, a lurch as its back goes
--                under the gate, and a drop when it is right in. That is the time
--   The pin      out in under half a second, silently. A pin that has started comes
--                all the way, whatever the hand does then
--   The gate     drops in under half a second. On the floor in front of it, or on
--                its back, or behind it. Only the last of those is any use
--   The hold     seconds by crew. Every blow bends the gate for good. Somebody
--                may stay on the chain and win some back. The hand hauls for as long
--                as it is there, and stands still under a blow by itself. In a hurry
--                it is quicker, and heard, and the next blow is sooner. Go and look
--                at it, and it stops and listens to you, and works at the gate twice
--                as fast
--   The air      a vane set by ear in the Cafeteria. Whatever is loose in the duct
--                knocks it round again. Then the fan drum in Maintenance. At a quarter
--                it stops with a thud: what is in there has to come out first, by hand
--
-- A gate that has come down on nothing is hauled up again by the same chain, quietly or
-- in a hurry. It stays wherever it is left, and the pin goes in by itself at the top.
--
-- Nobody is chased out of it. Afterwards the gate is up and the cage is empty.
--
-- Cues, all at the gate unless it says so:
--   CageLip it has stopped outside. CageDrop or CageBounce as the pin comes out.
--   CageFell the rest of the way, off its back. CageMiss nothing in it but a clock.
--   CageShut(seconds). CageBlow(1..5). CageHush it has stopped hitting. CageNear(slot)
--   it has stopped because of somebody. CageOut the gate has gone, and with the detail
--   Over it is the next act and it has got tired of being looked at. CageEmpty the act
--   is over, and it was in there until nobody was looking: with the detail Far everybody
--   hears it go, and then DuctTick and Overhead, along the duct to Medical, and nobody in
--   it. night.passing is when that is over. CageThrow(slot) out by the gap.
--   CageLit a clock ringing behind lamps that it will not cross. The night says that one,
--   and has it come to the door of the hall and stand there.
--   At the winch: Winch(tooth), or WinchEase(tooth) from a quiet hand, CagePin seated,
--   CageBrace(slot) the chain takes a blow.
--   At the vane: VaneTrue, VaneKnock, VaneSet(slot). At the fan: FanThird("n slot"),
--   FanStuck, RagTick(1..9) his fingers on the wire, two rooms away, RagOut(slot), RagTorn.
-- Private Weight to every hand on the chain, Far through In.
local Cage={}
Cage.__index=Cage
local V,C=Vector3.new,CFrame.new
local UP=Vector3.yAxis
local flat=V(1,0,1)
local floor,abs,min,max,clamp=math.floor,math.abs,math.min,math.max,math.clamp

local ROOM="L05"
-- In the cage's own frame, floor in the middle of it, -Z out through the gate.
local GATE=-4.5
local LIP,LOOK=V(0,1.6,-7.8),V(0,1.6,16)
local HALF=V(4.7,0,4.75)
-- A body has to have all of itself behind the gate, heels and elbows included.
local DEEP,CLEAR=-2.3,-6.1
local AISLE=3.9
-- Of the full lift. Lower than this and it will not put its head under it.
local PASS=.72
local FALL=.42
local TOUCH=.12
local BACK=.62
local TEETH=12
local HOLD={110,100,85,75}
local FRENZY=9
-- What a blow takes off the most it can ever hold again, with a hand on the chain and
-- with nobody there.
local FIRMLY,BEND=.035,.045
-- An arm's length of chain in seconds, quiet and hurried, what one is worth of the whole
-- hold, and how much faster two people are.
local ARM,HASTE,HAUL,MATE=3.4,1.4,.06,1.5
-- The hand stands still from this long before a blow until this long after it.
local BRACE,AFTER=.5,.4
-- It hears a hand in a hurry. Seconds off the wait for the next blow, for each of them.
local RILE=.8
-- The gate up from the floor, quiet and hurried, and how much of the chain hangs slack
-- when it is up. A hand takes that in at once, and then it can feel.
local RAISE,RUSH,SLACK,TAKEN=11,4.5,.05,.45
local SLOW,FAST=8,3.6
local WIND=1.7
local NEAR=14
local GRACE=3
local LINGER=26
-- What standing still outside is worth to its ear. A breath carries twelve studs.
local STRAIN=7
local VANE,FAN="Return","Fan"
-- Dead on the note, and how long before it has settled there.
local TRUE,SETTLE=.002,1.2
local KNOCK=40
-- A drum nobody has greased for anybody's convenience. More hands, more iron.
local STIFF={.84,.8,.8,.8}
local CLANG=66
local RING,RINGS=6,8
-- Where somebody left the clock, if nobody has ever picked it up.
local LEFT=C(-25.7,0,.3)*CFrame.Angles(0,-1.9,0)
-- Or if they have, and put it down somewhere they have forgotten. Farther off than
-- this, with nobody by it and nobody looking, it finds its own way back.
local STRAY,BESIDE,FORGOTTEN=40,18,30
local OUTSIDE=2.4
-- Seconds of the next act that it waits in there for them all to look away.
local SULK=20
-- How long he works at a gate that is shut, and how long there is nothing after the second.
local SHAKE,STEPS,NOTHING=3,2,{6,10}
-- How quiet it is between that and what he has to say to them, and how long he takes over it.
local STILL,WORDS=.8,5.1
-- At somebody's back. How near the chain, how far from anybody he knows nothing of, and for
-- how long. After this many restarts he does not do it any more.
-- Motion arrives within 1.2 studs of its target. Leave that much inside the five-stud radius.
local BACKS,ROOMY,EARS,SPARED=3.7,4.2,{4,7},2
-- Further on foot than this and he goes by the ducts, if nobody sees him leave.
local LONG=80
-- Nobody calls him twice with one gate.
local ONCE=25
-- What is in the fan: how far round it stops, where the cloth hangs, and how long somebody
-- has to look at a wheel that will not go before it tears free by itself.
local RAG,CLOTH,TEARS=.25,V(99.0,5.0,-6.3),45
local PASSLIES=C(94.3,.2,-4)
-- Along the duct to his bed, with nobody in it.
local PASSING,DUCT=7,9

local function optional(name)
	local folder=script.Parent
	local module=if typeof(folder)=="Instance" then folder:FindFirstChild(name) else folder[name]
	if not module then return nil end
	local ok,result=pcall(require,module)
	if ok then return result end
	warn("[BLACKOUT] "..name.." / "..tostring(result))
	return nil
end

local function grip(name,cf)
	local h=Instance.new("Part")
	h.Name=name
	h.Size,h.Transparency=V(.48,.48,.48),1
	h.Anchored,h.CanCollide,h.CanTouch,h.CanQuery,h.CastShadow=true,false,false,false,false
	h.CFrame=cf
	return h
end

-- Marker pen and chalk. Somebody has tried this before, and wrote down how.
local function scrawl(parent,size,cf,face,text,height,color,clear)
	local p=Instance.new("Part")
	p.Name="Scrawl"
	p.Size,p.CFrame,p.Color,p.Material=size,cf,Color3.fromRGB(148,136,100),Enum.Material.Fabric
	p.Transparency=clear or 0
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	p.TopSurface,p.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
	local ui=Instance.new("SurfaceGui")
	ui.Name,ui.Face="Print",face
	ui.SizingMode,ui.PixelsPerStud=Enum.SurfaceGuiSizingMode.PixelsPerStud,120
	ui.LightInfluence,ui.MaxDistance=1,34
	ui.Parent=p
	local label=Instance.new("TextLabel")
	label.Name="Ink"
	label.Size,label.BackgroundTransparency=UDim2.fromScale(1,1),1
	label.Font,label.TextSize,label.Text,label.TextColor3=Enum.Font.PermanentMarker,height*120,text,color
	label.Parent=ui
	p.Parent=parent
	return p,ui
end

-- The steel -----------------------------------------------------------------------------
local function furnish(self)
	local ctx=self.ctx
	local shell=assert(optional("NightShell"),"No steel for the cage")
	self.shell=shell
	local scene=ctx.world.Scenery
	for _,site in shell.Sites do
		if site.kind=="Cage" or site.kind=="Winch" then
			local model=shell.build(site.kind,site.base,4)
			model.Parent=scene
			self[string.lower(site.kind)],self[string.lower(site.kind).."Base"]=model,site.base
		end
	end
	local cage,winch=assert(self.cage,"No site for the cage"),assert(self.winch,"No site for the winch")
	self.base,self.barrier,self.gate=self.cageBase,cage:FindFirstChild("Barrier"),cage:FindFirstChild("Gate")
	self.sill=self.base*V(0,.6,GATE)
	self.middle=self.base*V(0,1.6,0)
	local from=winch:GetAttribute("Lead")
	local line=shell.span(from,cage:GetAttribute("Lead"),from.Position+shell.Block,from.Position+shell.Wall)
	line.Name="GateLine"
	line.Parent=scene

	local pin,chain=winch:FindFirstChild("Pin"),winch:FindFirstChild("Chain")
	self.pin,self.chainAt=grip("Winch",pin:GetAttribute("Handle")),chain:GetAttribute("Handle")
	-- One haul is a whole number of links, so the last of it looks like the first.
	local pitch=chain:GetAttribute("Pitch") or 1
	self.length=max(1,math.round(4.8/pitch))*pitch
	self.winchAt=self.pin.CFrame.Position

	-- A ring where the clock stood, and what they learned the first time.
	local notes=Instance.new("Folder")
	notes.Name="CageNotes"
	notes.Parent=scene
	local bait=cage:GetAttribute("Bait")
	local chalk=Color3.fromRGB(196,200,190)
	local _,ui=scrawl(notes,V(1.9,.02,1.9),bait*C(0,.02,0)*CFrame.Angles(0,math.pi,0),Enum.NormalId.Top,"CLOCK",.4,chalk,1)
	local when=ui:FindFirstChild("Ink"):Clone()
	when.Name="When"
	when.Position,when.Size=UDim2.fromScale(0,.6),UDim2.fromScale(1,.2)
	when.Text,when.TextSize="6 s, then it rings",.17*120
	when.Parent=ui
	-- Whoever is in there with the clock in their hands is asked to put it down.
	self.spot=grip("CageClock",bait*C(0,.35,0))
	self.spot:SetAttribute("Kind","Work")
	self.spot:SetAttribute("Hold",0)
	self.spot:SetAttribute("Room",ROOM)
	self.spot:SetAttribute("Label","The clock goes here")
	self.spot:SetAttribute("Sets",true)
	local ring=Instance.new("Frame")
	ring.Name="Ring"
	ring.AnchorPoint,ring.Position,ring.Size=Vector2.new(.5,.5),UDim2.fromScale(.5,.5),UDim2.fromScale(.86,.86)
	ring.BackgroundTransparency=1
	local round=Instance.new("UICorner")
	round.CornerRadius=UDim.new(.5,0)
	round.Parent=ring
	local edge=Instance.new("UIStroke")
	edge.Thickness,edge.Color,edge.Transparency=9,chalk,.25
	edge.Parent=ring
	ring.Parent=ui
	-- What the pin is for has to be read before anybody tries it, so it stands over the
	-- winch where eyes are, on two slats. What the chain says is beside the chain, on the
	-- side that no arm comes from. What went wrong the last time is on the floor in front of
	-- it, and HallGates has drawn that.
	local pen,front=Color3.fromRGB(24,24,32),self.winchBase
	for _,x in {-.6,.6} do
		local slat=Instance.new("Part")
		slat.Name="Slat"
		slat.Size,slat.CFrame=V(.09,2.05,.03),front*C(x,4.24,.14)*CFrame.Angles(0,0,math.rad(x*2))
		slat.Color,slat.Material=Color3.fromRGB(94,74,50),Enum.Material.Wood
		slat.Anchored,slat.CanCollide,slat.CanTouch,slat.CanQuery,slat.CastShadow=true,false,false,false,false
		slat.Parent=notes
	end
	for _,row in {
		{V(2.0,.76,.02),C(.02,4.90,.11),1.4,"NOT TILL IT'S\nRIGHT IN",.28},
		{V(1.32,.90,.02),C(1.38,2.10,-.50),-2,"HOLD THE CHAIN\nshakes: outside\nlurches: under it\nDROPS: RIGHT IN",.165},
	} do
		local _,ui=scrawl(notes,row[1],front*row[2]*CFrame.Angles(0,0,math.rad(row[3])),Enum.NormalId.Front,row[4],row[5],pen)
		local ink=ui:FindFirstChild("Ink")
		ink.TextXAlignment=Enum.TextXAlignment.Left
		ink.Position,ink.Size=UDim2.fromScale(.09,0),UDim2.fromScale(.91,1)
	end

	-- A wheel for the vane, and iron on the fan, there to be seen from the start.
	local function mount(kind,name,handle,into)
		local at=handle and shell.mount(kind,{[name]=handle})
		if not at or into:FindFirstChild(kind) then return into:FindFirstChild(kind) end
		local model=shell.build(kind,at,2)
		model.Parent=into
		return model
	end
	self.vane=mount("VaneWheel","Return",ctx.handles[VANE],scene)
	-- There used to be three marks to choose from under that wheel. They have painted
	-- over them, and said what they used instead.
	local index=scene:FindFirstChild("IndexReturn")
	local face=index and index:FindFirstChild("Mount_Selector")
	if face then
		local blank=Instance.new("Part")
		blank.Name="Painted out"
		blank.Shape=Enum.PartType.Cylinder
		blank.Size,blank.CFrame=V(.04,2.12,2.12),face.CFrame*C(0,0,-.215)*CFrame.Angles(0,math.pi/2,0)
		blank.Color,blank.Material=Color3.fromRGB(120,122,106),Enum.Material.Metal
		blank.Anchored,blank.CanCollide,blank.CanTouch,blank.CanQuery,blank.CastShadow=true,false,false,false,false
		blank.Parent=notes
		scrawl(notes,V(2.3,.52,.02),face.CFrame*C(0,-1.77,.07)*CFrame.Angles(0,0,math.rad(-1.2)),Enum.NormalId.Front,"set it BY EAR",.26,pen)
	end
	mount("Flywheel","Crank",ctx.handles[FAN],scene:FindFirstChild("MotorFan") or scene)
	local fan=ctx.handles[FAN]
	-- Off the face of the fan. It stands on the sill of the oil chest, left of the wheel, and leans.
	if fan then scrawl(notes,V(1.95,.66,.02),fan.CFrame*C(3.05,-1.19,2.93)*CFrame.Angles(math.rad(-11),0,math.rad(-2.5)),Enum.NormalId.Front,"POWER TAKES\nTHE STRAIN",.235,pen) end
end

-- Two more places to stand, in front of the gate and behind it. From anywhere in the
-- hall the way in is by the first and then straight. Nothing wanders in by itself:
-- the second is only on the map while there is something in there to come for.
local function survey(ctx,mouth,back)
	local nav=ctx.world:FindFirstChild("Navigation")
	if not nav then return end
	for _,row in {{"CageMouth",mouth,"L05,L05toL01"},{"CageBack",back,"CageMouth"}} do
		if nav:FindFirstChild(row[1]) then continue end
		local mark=Instance.new("Part")
		mark.Name=row[1]
		mark.Size,mark.Transparency=V(1,1,1),1
		mark.Anchored,mark.CanCollide,mark.CanTouch,mark.CanQuery=true,false,false,false
		mark.CFrame,mark.Position=C(row[2]),row[2]
		mark:SetAttribute("Room",ROOM)
		mark:SetAttribute("Links",row[3])
		mark.Parent=nav
	end
end
local function admit(self,on)
	local h=self.ctx.hunter
	local nav=type(h)=="table" and h.nav
	local node=nav and nav.byId and nav.byId.CageBack
	if not node or (node.shut~=true)==on then return end
	node.shut=not on
	nav.revision+=1
end

function Cage.new(ctx)
	local self=setmetatable({ctx=ctx,phase="Idle",h=1,pinned=true,facts={},at=0,since=0},Cage)
	furnish(self)
	survey(ctx,self.base*LIP,self.base*V(0,1.6,0))
	return self
end

function Cage:inside(point,spare)
	local p=self.base:PointToObjectSpace(point)
	spare=spare or 0
	return abs(p.X)<=HALF.X+spare and p.Z<=HALF.Z+spare and p.Z>=GATE-spare and p.Y>-2 and p.Y<9
end

local function hunter(self)
	local h=self.ctx.hunter
	return if type(h)=="table" and h.position then h else nil
end

-- Where it is, as far as the gate is concerned.
local function zone(self,at)
	local h=hunter(self)
	if not h then return nil end
	local p=self.base:PointToObjectSpace(at or h.position)
	if abs(p.Y-1.6)>4 then return "Far" end
	if abs(p.X)<=AISLE and p.Z<=HALF.Z+1 then
		if p.Z>=DEEP then return "In" end
		if p.Z>CLEAR then return "Under" end
		if p.Z>-10.5 then return "Lip" end
	end
	return if (h.position-self.sill).Magnitude<22 then "Near" else "Far"
end

-- Everything it needs to be told goes out with its own name on it.
local function clang(self,range)
	self.ctx.noise(self.winchAt,range,"Haul",nil,"Winch")
end

-- The same displacement applies to a returning worker who missed the drop.
function Cage:reentry(cf)
	if not self.barrier or not self.barrier.CanCollide then return end
	local at=self.base:PointToObjectSpace(cf.Position)
	if abs(at.X)>3.4 or abs(at.Z-GATE)>=1.35 or at.Y>7 then return end
	local side=if at.Z<GATE then -1 else 1
	return cf+self.base:VectorToWorldSpace(V(0,0,GATE+side*1.6-at.Z))
end

local function hold(self,on)
	local b=self.barrier
	if not b then return end
	b:SetAttribute("GripDoor",if on and self.h==0 then "Cage" else nil)
	if b.CanCollide==on then return end
	b.CanCollide,b.CanQuery=on,on
	if not on then return end
	-- Nobody is left standing in the steel. They go whichever way was nearer.
	for _,p in self.ctx.crew do
		if not p.connected or not p.root or not p.root.Parent then continue end
		local clear=self:reentry(p.root.CFrame)
		if clear then self.ctx:position(p,clear) end
	end
end

-- The gate as everybody without a hand on it sees it.
local function pose(self)
	if self.shown==self.h or not self.gate then return end
	self.shown=self.h
	self.shell.pose(self.gate,self.h)
end

local function enter(self,phase)
	self.phase,self.at=phase,self.ctx.now
	self.from=self.h
	self.ctx.dirty=true
end

local function beats(self)
	local h=self.ctx.hunter
	return self.ctx.allowHunter~=false and type(h)=="table" and h.beats or nil
end

local function forget(self)
	local lure=self.lure
	self.lure=nil
	local b=beats(self)
	if lure and lure.row and not lure.row.ended and b and b.stop then b:stop() end
end

-- The winch -------------------------------------------------------------------------------
-- What the chain does depends on where the gate is, and so does everything a client has
-- worked out about it. So it is a new handle each time.
local function strip(self)
	for _,id in {"Winch","WinchChain"} do self.ctx.haul:remove(id) end
	self.pin.Parent=nil
	if self.chain then self.chain:Destroy() self.chain=nil end
end
local function hang(self,length)
	self.chain=grip("WinchChain",self.chainAt)
	self.chain:SetAttribute("Length",length)
	self.chain:SetAttribute("Beside",true)
	self.chain.Parent=self.ctx.world.Handles
	return self.chain
end

local function here(self,p)
	return p.life=="Up" and self.ctx.night.act==4
end

-- The pawl drops into every tooth. A quiet hand lets it down, and nobody hears that who
-- is not standing there.
local function tooth(self,row,n)
	self.ctx.emit(if row.state.hurry>.5 then "Winch" else "WinchEase",self.winchAt,tostring(n))
end

local function wind(self,row)
	local ctx,h=self.ctx,row.at
	-- The barrier stays solid until a body can pass under the raised gate.
	if (self.h==0)~=(h==0) and self.barrier and self.barrier.CanCollide then
		self.barrier:SetAttribute("GripDoor",if h==0 then "Cage" else nil)
	end
	self.h=h
	local n=floor(h*TEETH+1e-6)
	if n>self.tooth then
		self.tooth=n
		tooth(self,row,n)
	end
	-- People can get by under it before it is up. It only comes in when the pin is in.
	if h>=PASS and not self.clear then
		self.clear=true
		hold(self,false)
	end
	if ctx.now>=(self.nextPose or 0) then
		self.nextPose=ctx.now+.4
		pose(self)
	end
end

local function setPin(self)
	self.puller=nil
	self.pin.Parent=self.ctx.world.Handles
	-- The chain hangs a hand's breadth from it, and that one does no harm. Until he is there
	-- nobody takes hold of the pin on their way to the winch.
	self.pin:SetAttribute("Grave",true)
	self.pin:SetAttribute("Beside",true)
	self.ctx.haul:add("Winch",{solver="Slide",part=self.pin,at=0,catch=false,hands=1,label="Pull pin",room=ROOM,
		can=function(p) return here(self,p),"Leave it" end,
		onMove=function(row,p)
			self.puller=p or self.puller
			-- It is greased. There is no pace at which it makes a noise.
			row.loud,row.sound=0,nil
		end,
		onDone=function(_,p) self:release(p or self.puller) end})
end
-- With half a ton leaning on it there is no such thing as half way. A tap will do.
local function slip(self,dt)
	local ctx=self.ctx
	local row=ctx.haul.rows.Winch
	if not row or row.hands[1] or row.state.at<=0 then return end
	local at=row.state.at+dt/ctx.rules.Hands.Things.Winch.seconds
	if at<1 then ctx.haul:set("Winch",at) else self:release(self.puller) end
end

local rig,overhead
local function setChain(self)
	local ctx=self.ctx
	local part=hang(self,4.8)
	self.tooth,self.clear,self.passable=floor(self.h*TEETH+1e-6),self.h>=PASS,self.pinned
	local function can(p) return here(self,p),"Leave it" end
	if self.pinned then
		-- There is nothing to haul. The slack comes in, and the rest is listening.
		part:SetAttribute("Slack",SLACK)
		ctx.haul:add("WinchChain",{solver="Slide",part=part,at=1-SLACK,catch=false,ends=false,share=SLACK,
			seconds=TAKEN,hurried=TAKEN,label="Feel the chain",room=ROOM,can=can,
			why=function() return "the gate is up: when he is inside, pull the pin","Winch",true end,
			onMove=function(row) row.loud,row.sound=0,nil end})
		return
	end
	ctx.haul:add("WinchChain",{solver="Slide",part=part,at=self.h,catch=false,seconds=RAISE,hurried=RUSH,
		label="Haul chain",room=ROOM,can=can,
		onMove=function(row) wind(self,row) end,
		onDone=function()
			self.h,self.pinned=1,true
			enter(self,"Open")
			pose(self)
			ctx.emit("CagePin",self.winchAt)
			rig(self)
		end})
end
-- With nobody on it the slack runs out again, for the next hand.
local function slacken(self)
	local row=self.ctx.haul.rows.WinchChain
	if self.pinned and row and not row.hands[1] and row.at>1-SLACK+1e-6 then self.ctx.haul:set("WinchChain",1-SLACK) end
end

function rig(self)
	strip(self)
	setChain(self)
	if self.pinned then setPin(self) end
end

local function quiet(self)
	local pulls=self.ctx.night.pulls
	-- What it takes to do the work is not somebody being careless.
	if pulls then pulls.WinchChain=math.huge end
end

-- The drop ----------------------------------------------------------------------------------
function Cage:release(p)
	local ctx=self.ctx
	if self.phase~="Open" then return end
	self.by=p and p.slot
	strip(self)
	self.pinned=false
	enter(self,"Fall")
	self.lands=ctx.now+FALL*math.sqrt(self.h)
	-- It meets whatever is standing there in about a tenth of a second. The sound of
	-- it starts now, so say which it is going to be.
	local at=zone(self)
	local h=hunter(self)
	self.met,self.fell=nil,nil
	self.struck=h~=nil and zone(self,h.position+(self.going or Vector3.zero)*TOUCH)=="Under"
	ctx.emit(if self.struck then "CageBounce" else "CageDrop",self.sill,tostring(self.by or 0))
	ctx.trace("Cage","Pin / "..tostring(self.by).." / "..tostring(at))
end

-- How far up the foot of it is, some way into the fall.
local function height(self,now)
	return max(0,self.from-((now-self.at)/FALL)^2)
end

local function bounce(self)
	local ctx=self.ctx
	self.h=BACK
	enter(self,"Rest")
	pose(self)
	if not self.struck then ctx.emit("CageBounce",self.sill,tostring(self.by or 0)) end
	self.struck=nil
	ctx.trace("Cage","Across its back")
	forget(self)
	-- It knows exactly what that was, and where the rest of it goes.
	clang(self,CLANG)
end

local function shutIn(self)
	local h,b=hunter(self),beats(self)
	if not b or not b.hold then return end
	local at=if h then self.base:PointToObjectSpace(h.position) else Vector3.zero
	local point=self.base*V(clamp(at.X,-1.2,1.2),1.6,clamp(at.Z,-.9,1))
	b:hold("Caged",point,self.base.LookVector,{touched=function(p) self.touched=p end})
end

local function standing(ctx)
	local count=0
	for _,p in ctx.crew do
		if p.connected and p.life=="Up" then count+=1 end
	end
	return clamp(count,1,4)
end

local tighten
local function capture(self)
	local ctx=self.ctx
	local night=ctx.night
	self.lure=nil
	self.h=0
	enter(self,"Held")
	self.pryAt,self.teeth=nil,0
	self.total=HOLD[standing(ctx)]
	self.left,self.most,self.grade=self.total,self.total,1
	self.blowAt,self.told=ctx.now+FRENZY,nil
	local roll=night:dice(431+(ctx.epoch or 0)*19+self.caught)
	self.caught+=1
	-- Once, somewhere past the middle, it stops. The time does not.
	self.hushAt,self.hushFor=self.total*roll(40,52)/100,roll(9,14)
	self.roll=roll
	self.spare,self.fight,self.nearby,self.touched=ctx.now+GRACE,nil,nil,nil
	shutIn(self)
	for _,p in ctx.crew do
		if p.connected and p.life=="Down" and p.root and p.root.Parent and self:inside(p.root.Position) then self:throw(p) end
	end
	ctx.emit("CageShut",self.sill,tostring(self.total))
	ctx.trace("Cage","Shut in / "..self.total)
	tighten(self)
	night:fact("caged",self.by)
end

local function miss(self)
	local ctx=self.ctx
	if self.by and ctx.night.size==1 then self.missedPin=true end
	self.h=0
	enter(self,"Open")
	forget(self)
	ctx.night:progress()
	ctx.emit("CageMiss",self.sill)
	ctx.trace("Cage","Missed")
	rig(self)
	clang(self,CLANG)
end

local function land(self)
	self.h=0
	pose(self)
	hold(self,true)
	if self.fell then
		self.fell=nil
		self.ctx.emit("CageFell",self.sill)
	end
	local at=zone(self)
	-- A rehearsal with nothing in the building still has to be able to end.
	if at=="In" or not at and self.ctx.allowHunter==false and self.lure then capture(self) else miss(self) end
end

local function falling(self,now)
	-- Its back is four studs and a half off the floor. It is under it there or it is
	-- not. One that walks into the gate on the way down gets it across the neck.
	local last=now>=self.lands-1e-6
	if not self.met and height(self,now)<=.92 or last then
		self.met=true
		if zone(self)=="Under" then bounce(self) return end
		-- It was quicker than it looked. Then all of this is still to be heard.
		if self.struck then self.struck,self.fell=nil,true end
	end
	if last then land(self) end
end

-- It is lying across it. Whichever way it gets out from under, the rest comes down.
local function resting(self,now)
	if now<self.at+.2 or zone(self)=="Under" then return end
	self.fell=true
	enter(self,"Fall")
	self.lands=now+FALL*math.sqrt(self.h)
end

-- Holding on ----------------------------------------------------------------------------------
-- Round and round, for as long as somebody is on it.
function tighten(self)
	local ctx=self.ctx
	strip(self)
	local part=hang(self,self.length)
	self.worked,self.tug,self.movedAt,self.easeAt=0,0,0,0
	local row=ctx.haul:add("WinchChain",{solver="Spin",dial=true,wrap=true,part=part,at=0,seconds=ARM,hurried=HASTE,
		label="Tighten chain",room=ROOM,can=function(p) return here(self,p),"Leave it" end,
		gauge=function() return self.left/self.total end,
		why=function() return if self.left>=self.most-.01 then "it is tight: it gets loose when he hits it" else nil end,
		onMove=function(row)
			local gone=(row.at-self.worked)%1
			self.worked=row.at
			if gone>.5 then return end
			self.movedAt=ctx.now
			local won=min(gone*HAUL*self.total*(if row.hands[2] then MATE else 1),self.most-self.left)
			if won<=0 then return end
			self.left+=won
			self.tug+=gone
			if self.tug>=.25 then
				self.tug-=.25
				tooth(self,row,0)
			end
		end})
	self.pull={row.state.slow,row.state.fast}
end
-- Under a blow the hand stands still by itself. CageView does the same at the other end.
local function steady(self,dt,now)
	local row=self.ctx.haul.rows.WinchChain
	if not row then return end
	local s=row.state
	local still=now<self.easeAt or self.told~=nil and now>=self.blowAt-BRACE
	s.slow,s.fast=if still then 0 else self.pull[1],if still then 0 else self.pull[2]
	if row.hands[1] and s.hurry>.5 and not still and not self.told then self.blowAt-=dt*RILE end
end

local function strikeAt(self,at)
	local h=hunter(self)
	if not h or not h.root then return end
	h.root:SetAttribute("Blow",if at then workspace:GetServerTimeNow()+(at-self.ctx.now) else nil)
end

local function gap(self)
	return (FAST+(SLOW-FAST)*self.left/self.total)*self.total/HOLD[1]
end

local function blow(self,now)
	local ctx=self.ctx
	local row=ctx.haul.rows.WinchChain
	local hand=row and row.hands[1]
	if hand then ctx.emit("CageBrace",self.winchAt,tostring(hand.p.slot)) end
	self.easeAt=now+AFTER
	self.most-=(if hand then FIRMLY else BEND)*self.total
	self.left=min(self.left,self.most)
	if self.left<=0 then return end
	self.grade=clamp(floor((1-self.left/self.total)*5)+1,1,5)
	ctx.emit("CageBlow",self.sill,tostring(self.grade))
	self.blowAt,self.told=now+gap(self),nil
end

-- Out through the gap, as far as an arm goes.
function Cage:throw(p)
	local ctx=self.ctx
	local gapAt=self.cage:GetAttribute("Gap")
	local at=gapAt.Position+gapAt.LookVector*OUTSIDE
	local below=workspace:Raycast(at+UP*2,-UP*6,ctx.rays)
	local y=if below then below.Position.Y else self.base.Position.Y
	ctx:position(p,CFrame.lookAt(V(at.X,y+3,at.Z),V(at.X,y+3,at.Z)+gapAt.LookVector))
	ctx.emit("CageThrow",at,tostring(p.slot))
end

-- Somebody has gone in there with it, or is still in there.
local function company(self,now)
	local h=hunter(self)
	local b=beats(self)
	if not h or not b or not b.seize then return false end
	local fight=self.fight
	if fight then
		if h.combat and h.combat.strike then return true end
		self.fight=nil
		if fight.connected and fight.life=="Down" and fight.root and fight.root.Parent and self:inside(fight.root.Position,1) then self:throw(fight) end
		self.spare=now+GRACE
		shutIn(self)
		return false
	end
	-- Whatever else let go of it, the gate has not.
	if b.hold and not h.held then shutIn(self) return false end
	if now<self.spare then self.touched=nil return false end
	local who=self.touched
	self.touched=nil
	for slot=1,4 do
		local p=self.ctx.crew[slot]
		if p and p.connected and p.life=="Up" and p.root and p.root.Parent and self:inside(p.root.Position,-.2) then who=p end
	end
	if who and who.life=="Up" and (who.immuneUntil or 0)<=now and self:inside(who.root.Position) and b:seize(who,"Touched") then
		self.fight=who
		strikeAt(self,nil)
		return true
	end
	return false
end

-- Who has come to look, nearest first.
local function visitor(self)
	local best,near=nil,NEAR
	for slot=1,4 do
		local p=self.ctx.crew[slot]
		if not p or not p.connected or not p.root or not p.root.Parent or p.life~="Up" or p.hide then continue end
		local d=((p.root.Position-self.middle)*flat).Magnitude
		if d<=near and abs(p.root.Position.Y-self.middle.Y)<8 then best,near=p,d end
	end
	return best
end

-- There is no gate any more, and there was never anything in here.
local function out(self,fan)
	local ctx=self.ctx
	local b=beats(self)
	strikeAt(self,nil)
	if fan then
		b:free()
		b:summon(fan,35)
		ctx.emit("FanBreak",fan)
	elseif b and b.gone then b:gone(self.roll(30,45)) end
	self.fight,self.nearby,self.lure=nil,nil,nil
	self.h,self.pinned,self.bent=1,true,true
	-- The blow backs up behind the blocked grille. A hand keeping him
	-- in the cage until the cloth is clear prevents the second trip.
	-- The same relief as the chain approach after two restarts.
	if self.facts.vane and ctx.night.kept.Rag~="out" and self.turned==0 and ctx.night.mercy<SPARED then
		self.draught="trapped"
		-- A timed escape can fall between duct clicks. Carry the crash to
		-- Maintenance just as the ninth tooth does, without calling him.
		local handle=ctx.handles[FAN]
		if not fan and handle then ctx.emit("FanBreak",handle.CFrame.Position) end
	end
	enter(self,"Open")
	pose(self)
	hold(self,false)
	rig(self)
	ctx.emit("CageOut",self.sill,if self.facts.vane then "Fan" else nil)
	ctx.trace("Cage","Out")
	self.knockAt=ctx.now+KNOCK
	ctx.checkpoint:mark(ctx.night:keep())
end

-- Each lift of the gate travels through the duct to the hand on the fan.
-- A moving chain or a body at the mesh makes it let go.
local function pry(self,now,guarded)
	local ctx=self.ctx
	local b=beats(self)
	if not self.facts.vane or not b or not b.free then return false end
	if guarded or now-self.movedAt<.6 or ctx.grid:ward("L06") then
		self.pryAt=now+4
		if self.teeth>0 then
			self.teeth=0
			ctx.dirty=true
			ctx.emit("CageBrace",self.winchAt)
		end
		return false
	end
	if not self.pryAt then
		self.pryAt=now+4
		ctx.emit("CageHush",self.sill)
	end
	if now<self.pryAt then return false end
	self.teeth+=1
	ctx.dirty=true
	self.pryAt=now+(if standing(ctx)==1 then 3.9 else 2.2)
	local fan=ctx.handles[FAN]
	ctx.emit("CageTooth",self.sill,tostring(self.teeth))
	if fan then ctx.emit("DuctTooth",fan.CFrame.Position,tostring(self.teeth)) end
	if self.teeth<9 then return false end
	out(self,fan and fan.CFrame.Position)
	return true
end

local function holding(self,dt,now)
	local ctx=self.ctx
	-- They may run. They may shout. It is shut in, and nobody else is listening.
	ctx.night:heat(-6*dt)
	if hunter(self)==nil and ctx.allowHunter~=false then self.left=0 end
	steady(self,dt,now)
	local busy=company(self,now)
	local p=if busy then nil else visitor(self)
	if pry(self,now,busy or p~=nil) then return end
	self.left-=dt*(if p then 2 else 1)
	if self.left<=0 and not self.fight then out(self) return end
	if p then
		if self.nearby~=p.slot then
			self.nearby=p.slot
			ctx.emit("CageNear",self.sill,tostring(p.slot))
			strikeAt(self,nil)
		end
		-- An ear on the wire, on whichever side they are.
		local h=hunter(self)
		local held=h and h.held
		if held then held.ear,held.earUntil=p.root.Position,now+.5 end
	else self.nearby=nil end
	local spent=now-self.at
	local hushed=spent>=self.hushAt and spent<self.hushAt+self.hushFor
	if hushed and not self.hushed then
		self.hushed=true
		ctx.emit("CageHush",self.sill)
		strikeAt(self,nil)
	elseif not hushed then self.hushed=nil end
	if p or busy or hushed or self.pryAt then
		-- It gets itself back to the gate before it hits it.
		self.blowAt,self.told=max(self.blowAt,now+2.4),nil
		return
	end
	if not self.told and now>=self.blowAt-WIND then
		self.told=true
		strikeAt(self,self.blowAt)
	end
	if now>=self.blowAt-1e-6 then blow(self,now) end
end

-- The bait ----------------------------------------------------------------------------------------
local baited
local function clock(self)
	local records=self.ctx.cargo.records
	return records and (records.Clock or self.clockId and records[self.clockId])
end

-- Only where nobody else is keeping one: rings six seconds after it is put down.
local function bell(self,now)
	local ctx=self.ctx
	if ctx.night.search then return ctx.night:ringing() end
	local item=clock(self)
	if not item then return nil end
	if item.owner then self.wound,self.bell=true,nil return nil end
	if self.wound then self.wound,self.bell=nil,{at=now+RING,rung=0} end
	local row=self.bell
	if not row then return nil end
	while row.rung<RINGS and now>=row.at+row.rung-1e-6 do
		row.rung+=1
		ctx.emit("ClockRing",item.pose.Position,tostring(row.rung))
		ctx.noise(item.pose.Position,ctx.rules.Noise.Decoy,"Decoy",nil,"Clock")
	end
	if row.rung>=RINGS then self.bell=nil end
	return if row.rung>0 then item.pose.Position else nil
end

-- Somebody it is after, or has just been caught out by. That comes first.
local function hunting(self,h)
	if h:busy() or h.held then return true end
	local kind=h.task and h.task.kind
	if kind=="Check" or kind=="Drag" or kind=="Enter" then return true end
	local memory=h.senses and h.senses.memory
	if memory and memory.point and self:inside(memory.point,1) then return false end
	return memory~=nil or kind=="Loom"
end

-- The hall -------------------------------------------------------------------------------------
local function hall(self)
	local gates=self.ctx.night.hallgates
	return if gates and gates.live then gates else nil
end
local function indoors(self,h)
	return h~=nil and self.ctx.roomAt(h.position)==ROOM
end

-- Which way he comes and what he does before the lip, made up once for every time he is
-- called, and again if they shut or open one while he is on his way.
local function course(self,lure)
	local gates=hall(self)
	lure.todo={}
	if not gates then return end
	local h=hunter(self)
	local todo=lure.todo
	lure.sealed=gates:sealed()
	lure.inspected=gates.inspected
	if lure.sealed then
		gates:by(nil)
		if indoors(self,h) then return end
		local list=gates:try(h and h.position)
		for i,id in list do table.insert(todo,{kind="Shake",id=id,last=i==#list}) end
		return
	end
	lure.way=gates:behind()
	local chain=self.ctx.night.mercy<SPARED
	if not indoors(self,h) then
		gates:by(lure.way)
		if chain then table.insert(todo,{kind="Door",id=lure.way}) end
	end
	if chain then table.insert(todo,{kind="Chain",id=lure.way}) end
end

-- Somewhere to stand at the chain that nobody is standing on, and not one step nearer to
-- anybody than he would have to be to touch them.
local function atBacks(self,h)
	local best,score
	local from=self.chainAt.Position
	for _,away in {BACKS,BACKS-.35,BACKS-.7} do
		for i=0,15 do
			local at=h.physics:support(from*flat+CFrame.Angles(0,i*math.pi/8,0):VectorToWorldSpace(V(0,0,away))+UP*1.6)
			if not at or abs(at.Y-1.4)>1.2 or not h.physics:fitted(at) or self.ctx.roomAt(at)~=ROOM then continue end
			local room=math.huge
			for _,p in self.ctx.crew do
				if p.connected and p.life=="Up" and p.root and p.root.Parent and not p.hide then
					room=min(room,((p.root.Position-at)*flat).Magnitude)
				end
			end
			if room<ROOMY then continue end
			-- Leave a clear walk to the bait. The shortest approach
			-- otherwise takes him straight back over the operator.
			local to=self.base*LIP
			local path=(to-at)*flat
			local close=false
			for _,p in self.ctx.crew do
				if not (p.connected and p.life=="Up" and p.root and not p.hide) then continue end
				local rel=(p.root.Position-at)*flat
				local along=math.clamp(rel:Dot(path)/path:Dot(path),0,1)
				if (rel-along*path).Magnitude<ROOMY then close=true break end
			end
			local v=(at-h.position).Magnitude+(if close then 30 else 0)
			if not score or v<score then best,score=at,v end
		end
		if best then return best end
	end
	return nil
end

-- A long way round on foot goes over their heads instead, if nobody sees him go.
local function over(self,b,h,job,id,at)
	if job.over or not b.above then return false end
	if not h then
		if job.kind~="Shake" then return false end
		job.over=b:above(at)
		return job.over
	end
	local gates=hall(self)
	local far=gates and gates:walk(h.position,id)
	if far and far<=LONG then return false end
	if h.director:observed(h.position) then return false end
	job.over=true
	return b:above(at)
end

-- One thing on the way there. True once there is nothing left to do but come for it.
local function before(self,lure,now,only)
	local job=lure.todo[1]
	if not job then return true end
	local ctx=self.ctx
	local gates,b,h=hall(self),beats(self),hunter(self)
	if not gates then table.clear(lure.todo) return true end
	if b.over then return false end
	local row=lure.row
	if not row then
		if now<(lure.nextTry or 0) then return false end
		lure.nextTry=now+.4
		lure.stage=job.kind
		if job.kind=="Shake" then
			local at,to=gates:outside(job.id)
			if over(self,b,h,job,job.id,at) then return false end
			row=b:visit({to=to,stand=at,within=if self.shook then {5,10} else {9,14},listen=SHAKE+.4,leave="Stay"})
		elseif job.kind=="Door" then
			local at=gates:outside(job.id)
			if over(self,b,h,job,job.id,at) then return false end
			row=b:visit({to=self.winchAt,stand=at,within={9,14},listen={.6,1.2},leave="Stay"})
		elseif h then
			local at=atBacks(self,h)
			if not at then table.remove(lure.todo,1) return false end
			row=b:visit({to=self.winchAt,stand=at,within={3.5,6},listen=EARS,leave="Stay"})
		else
			-- Gone again before he got there.
			table.clear(lure.todo)
			return false
		end
		lure.row=row
		if row then only() end
		return false
	end
	if row.stage=="Stand" and not job.there then
		job.there=true
		ctx.night:progress()
		if job.kind=="Shake" then
			self.shook=true
			gates:shake(job.id,SHAKE)
			-- The first that they have shut before him, if he has not said it yet: he lets go of
			-- it, and asks. He goes on listening for as long as that takes. It wants the floor
			-- like any scene, and if somebody has only just had one it is the next gate.
			local night=ctx.night
			local rate=h and night.kept.Open~="said" and night.rate
			for slot=1,if rate then 4 else 0 do
				local p=ctx.crew[slot]
				if not p or p.room~=ROOM then continue end
				job.word=rate:may(ctx,p,"Open",{near=false,quiet=SHAKE+STILL,seconds=WORDS,every=25,shared=true})
				if job.word then row.untilAt=max(row.untilAt,job.word+WORDS+1) end
				break
			end
		elseif job.kind=="Chain" then ctx.trace("Cage","At the chain") end
	end
	if job.word and row.stage=="Stand" and now>=job.word then
		job.word=nil
		if h and h.position and ctx.night.rate:holds("Open") then
			ctx.night.kept.Open="said"
			ctx.emit("Mimic",h.position+UP*4.6,"open")
			ctx.trace("Mimic","open / "..tostring(job.id))
			ctx.checkpoint:mark(ctx.night:row())
			ctx.dirty=true
		end
	end
	if row.stage~="Wait" then return false end
	-- Only a full visit to the bars counts. A chase can interrupt the
	-- approach, but it cannot change which gates he has already tried.
	if job.kind=="Shake" and job.there then lure.inspected[job.id]=true end
	if job.kind=="Chain" and h and h.position.X < -22 then
		-- Step out along the aisle before turning towards the bell.
		local aisle=h.physics:support(V(-17,1.6,3.1))
		if aisle and h.physics:fitted(aisle) and h.nav:path(h.position,aisle) then
			lure.row=b:visit({to=aisle,stand=aisle,within=1.4,listen=.1,leave="Stay"})
			if lure.row then
				job.kind,lure.stage="Aisle","Aisle"
				only()
				return false
			end
		end
	end
	table.remove(lure.todo,1)
	lure.row=nil
	-- Two steps away from the last of them, and then there is nobody anywhere.
	if job.kind=="Shake" and job.last and h then
		lure.stage="Nothing"
		lure.row=b:fakeLeave(STEPS,NOTHING,{to=(gates:outside(job.id))})
		if lure.row then only() end
	end
	return false
end

-- What there is in the cage to go in for: what rang or rattled in there, or the clock,
-- though it has long stopped.
local function wanted(self,lure)
	local item=clock(self)
	if item and not item.owner and item.pose and self:inside(item.pose.Position,.2) then return item.pose.Position end
	return if lure.point and self:inside(lure.point,.4) then lure.point else nil
end

-- The last of the five has gone shut. He has heard all of them, and he has understood that
-- one. Also when he has only just killed somebody and is a long way off.
function Cage:called(chain)
	local ctx=self.ctx
	local now=ctx.now
	if self.phase~="Open" or not self.passable or self.facts.vane or chain and now<(self.calledAt or -ONCE)+ONCE then return end
	self.calledAt=now
	local trip=ctx.afterKill
	if trip and trip.act==4 then trip.untilAt=min(trip.untilAt,max(trip.quietUntil or 0,ctx.real)) end
	-- Whatever he was resting from. If a gate that somebody threw shut has sent for him
	-- already, he comes for that one first, and he does not wait either.
	local h=ctx.hunter
	local director=type(h)=="table" and h.director
	if director then
		director:rouse()
		director.goneUntil=0
		-- The final slam replaces the ordinary duct investigation of these gates.
		if not h.position then director.duct=nil end
	end
	self.lure=self.lure or {stage="Call",tries=0}
	self.lure.untilAt,self.lure.asked=now+90,true
	ctx.trace("Cage",if chain then "A tooth slips" else "The last of them is shut")
end

local function entice(self,now)
	local ctx=self.ctx
	local h,b=ctx.hunter,beats(self)
	local gates=hall(self)
	local lure=self.lure
	if not lure or not b or not b.visit then return end
	if ctx.grid:ward(ROOM) and lure.asked then
		ctx.night:refuse(ROOM,self.sill)
		forget(self)
		return
	end
	if lure.waitForDark then
		lure.untilAt=now+LINGER
		if gates:sealed() and ctx.grid:ward(gates.rows[gates.torn].way.room)
			and now<lure.retryAt then return end
		lure.waitForDark=nil
	end
	if now>=lure.untilAt and lure.stage=="Call" and not lure.row then forget(self) return end
	-- Shut or opened while he was on his way. Inside it makes no difference to him.
	if gates and lure.todo and (lure.sealed~=gates:sealed()
		or lure.sealed and lure.inspected~=gates.inspected
		or not lure.sealed and not gates:open(lure.way))
		and lure.stage~="Lip" and lure.stage~="In" and not indoors(self,hunter(self)) then
		local row=lure.row
		lure.row,lure.todo=nil,nil
		if row and not row.ended then b:stop() end
	end
	local row=lure.row
	if row and row.ended then
		lure.row=nil
		local pre=lure.stage=="Shake" or lure.stage=="Door" or lure.stage=="Chain" or lure.stage=="Aisle"
		if lure.stage=="Nothing" and (row.ended=="Left" or row.ended=="Blocked") then
			lure.stage,lure.untilAt=("Call"),max(lure.untilAt,now+LINGER)
		elseif row.ended=="Left" then self.lure=nil return end
		-- Whoever is in there has let it know that they are still in there. It does
		-- not need to stand about any longer.
		if row.ended=="Heard" and lure.stage~="Call" and not pre and lure.stage~="Nothing" then self.lure,self.sure=nil,now+8 return end
		if row.ended=="Blocked" then
			local job=pre and lure.todo[1]
			if job and job.kind=="Shake" and not job.retried then
				-- A disconnected approach can fail before he reaches the bars.
				job.retried=true
				if not h.position or not h.director:observed(h.position) then
					job.over=b:above((gates:outside(job.id)))
				end
			elseif pre then
				table.remove(lure.todo,1)
			else
				lure.tries=(lure.tries or 0)+1
			end
		end
		if (lure.tries or 0)>=3 then
			-- A landing can be watched now but clear a few footsteps
			-- later. Recheck the route even if the lamps stay on.
			if lure.sealed and ctx.grid:ward(gates.rows[gates.torn].way.room) then
				lure.waitForDark=true
				lure.retryAt=now+6
				lure.rounded=nil
				lure.tries,lure.over,lure.retreated=0,nil,nil
				ctx.trace("Cage","Waiting outside "..gates.torn)
				return
			else self.lure=nil return end
		end
		lure.stage,row="Call",nil
	end
	if hunter(self) and hunting(self,h) then
		-- It has heard one of them. If it loses them again, this is still ringing. It does
		-- not go and stand at the chain any more by then. A shut gate is still shut.
		lure.stage,lure.row="Call",nil
		if lure.sealed then lure.todo=nil elseif lure.todo then table.clear(lure.todo) end
		lure.untilAt=if lure.asked then max(lure.untilAt,now+8) else lure.untilAt
		return
	end
	-- It has made up its mind about the bell. Counting them would not help it. At the
	-- lip it strains to hear anything else at all, and inside it has only one thought.
	local function only()
		if not h.senses then return end
		h.senses.only=function(what)
			if what=="Decoy" then return false end
			if lure.stage=="In" then return what~="Haul" end
			if lure.stage~="Lip" then return true end
			return if what=="Breath" then STRAIN elseif what=="Haul" then STRAIN*1.5 else true
		end
	end
	if not lure.todo then
		course(self,lure)
		lure.untilAt=max(lure.untilAt,now+LINGER)
	end
	if lure.todo[1] and not before(self,lure,now,only) or lure.stage=="Nothing" then
		lure.untilAt=max(lure.untilAt,now+LINGER)
		return
	end
	row=lure.row
	if not row then
		if now<(lure.nextTry or 0) or b.over then return end
		lure.nextTry=now+.4
		-- Round to the one that will let him in, over their heads if it is far.
		if gates and not indoors(self,hunter(self)) then
			local id=if lure.sealed then gates.torn else lure.way
			-- A shut lattice can split the floor in two while the crew can
			-- still see straight through it. Walk out of sight before climbing.
			if lure.sealed and h.position and not gates:walk(h.position,id)
				and h.director:observed(h.position) and not lure.retreated then
				lure.retreated=true
				for _,post in h.nav:hidden(h.position,100) do
					if not h.director:observed(post.point) and h.nav:path(h.position,post.point) then
						lure.row=b:visit({to=post.point,stand=post.point,within=5,listen=.1,leave="Stay"})
						if lure.row then lure.stage="Retreat" only() return end
					end
				end
			end
			if id and over(self,b,hunter(self),lure,id,(gates:outside(id))) then return end
			if id=="Bay" and h.position and h.position.X < -50 and h.position.Z > 3.5 and not lure.rounded then
				local corner=h.physics:support(V(-55,11,1))
				if corner then
					lure.row=b:visit({to=corner,stand=corner,within=1,listen=.1,leave="Stay"})
					if lure.row then
						lure.rounded,lure.stage=true,"Retreat"
						only()
						return
					end
				end
			end
		end
		-- A bell heard through the ducts has already cost the crew the
		-- approach. Carry that momentum to the lip before the bait expires.
		local memory=h.senses and h.senses.memory
		local walk=if memory and memory.emitter=="Duct" or indoors(self,hunter(self)) then {5,7} else {11,16}
		row=b:visit({to=self.base*LOOK,stand=self.base*LIP,within=walk,listen=90,leave="Stay"})
		lure.row,lure.stage=row,"Call"
		if row then only() end
		return
	end
	if not hunter(self) then return end
	if lure.stage=="Retreat" then
		if row.stage=="Wait" then lure.stage,lure.row="Call",nil end
	elseif lure.stage=="Call" then
		if row.stage~="Stand" then return end
		lure.stage,lure.at="Lip",now
		lure.span=4+self.roll(0,8)/10
		-- After two wipes leave room for the crossing and a reaction
		-- in the same eight-second breath as the wait at the lip.
		if ctx.night.mercy>=2 then
			lure.span-=if ctx.night.mercy>=3 then 1.8 else 1.2
		end
		lure.ear=lure.span*self.roll(30,45)/100
		ctx.night:progress()
		ctx.emit("CageLip",h.position)
		ctx.trace("Cage",("At the lip / %.1f"):format(lure.span))
	elseif lure.stage=="Lip" then
		local spent=now-lure.at
		-- For a second and a half it is not the bell it is listening to.
		row.to=if spent>=lure.ear and spent<lure.ear+1.6 then self.winchAt else self.base*LOOK
		if spent<lure.span then return end
		local point=wanted(self,lure)
		if not point then
			-- There is nothing in there for him.
			lure.row,lure.stage=b:visit({to=self.base*LOOK,stand=self.base*LIP,within=1,listen=.6,leave="Go"}),"In"
			if lure.row then only() else self.lure=nil end
			ctx.trace("Cage","Nothing in it")
			return
		end
		local bait=self.base:PointToObjectSpace(point)
		local stand=self.base*V(clamp(bait.X,-1.4,1.4),1.6,clamp(bait.Z-2.2,-.4,1.4))
		-- Long enough to feel that it is in, look from the chain to the pin and pull it.
		row=b:visit({to=self.base*LOOK,stand=stand,within=2.5,listen=4+self.roll(0,6)/10,leave="Go"})
		lure.row,lure.stage=row,if row then "In" else "Call"
		if row then only() end
	end
end

-- A pending duct call blocks the visit. As soon as it clears in the Hall,
-- give the planned lip stop priority over rushing straight through the gate.
function Cage:heardClock(point)
	local lure=self.lure
	if self.phase~="Open" or not lure or lure.stage~="Call" or lure.row then return end
	if not lure.todo or lure.todo[1] or not indoors(self,hunter(self)) or not self:inside(point,.4) then return end
	lure.nextTry=nil
	entice(self,self.ctx.now)
end

-- What there is in there to bring him, for whoever is to be told what comes next: Set while he
-- is on his way, or in it, or the clock in there is going to ring, and Spent once all of that
-- has been over for two seconds and the clock still stands there.
function baited(self)
	if self.phase~="Open" then return nil end
	if self.lure or self.sense=="In" or self.sense=="Under" then self.spentAt=nil return "Set" end
	local item=clock(self)
	if not item or item.owner or not self:inside(item.pose.Position,.4) then self.spentAt=nil return nil end
	local search=self.ctx.night.search
	if self.bell or search and search.bell then self.spentAt=nil return "Set" end
	self.spentAt=self.spentAt or self.ctx.now
	return if self.ctx.now-self.spentAt<2 then "Set" else "Spent"
end
local function bait(self,now)
	local ctx=self.ctx
	local ringing=bell(self,now)
	if self.phase~="Open" or not self.passable then admit(self,false) return end
	local lure=self.lure
	local at=self.sense
	local within=at=="In" or at=="Under"
	if ringing and self:inside(ringing,.4) then
		if ctx.grid:ward(ROOM) then ctx.night:refuse(ROOM,self.sill)
		else
			if not lure and not within then lure={stage="Call",tries=0} self.lure=lure end
			if lure then lure.point,lure.untilAt=ringing,now+LINGER end
		end
	end
	-- A tin, or whoever is stamping their feet in there.
	local h=hunter(self)
	local memory=h and h.senses and h.senses.memory
	local heard=memory and memory.point and not memory.arrived and self:inside(memory.point,.4)
	if heard and not within and not ringing and not h:busy() and now>=(self.sure or 0) then
		if not lure then lure={stage="Call",tries=0} self.lure=lure end
		lure.point,lure.untilAt=memory.point,max(lure.untilAt or 0,now+12)
	end
	admit(self,lure~=nil or heard==true or within)
end

-- The air --------------------------------------------------------------------------------------------
-- The short way round a dial.
local function off(a,b)
	return abs((a-b+.5)%1-.5)
end

local function setVane(self,at)
	local ctx=self.ctx
	local handle=ctx.handles[VANE]
	if not handle then return end
	handle:SetAttribute("Sweet",self.sweet)
	self.trueAt=nil
	ctx.haul:add(VANE,{solver="Spin",dial=true,part=handle,at=at,wrap=true,found=self.sweet,label="Turn red wheel",room="L04",
		-- A hand that stays on it gets there, in a hurry as well. It goes past once at the most.
		stay=true,
		why=function(row)
			if self.phase=="Held" or self.draught=="loose" or off(row.at,self.sweet)>TRUE then return nil end
			return "he turns it back: shut him in the cage first",if ctx.handles.WinchChain then "WinchChain" else nil,true
		end,
		can=function(p) return here(self,p),"It stays there" end})
end

local function putVane(self,at)
	local wheel=self.vane and self.vane:FindFirstChild("Wheel")
	if wheel then self.shell.pose(wheel,at) end
end

local function backdraught(self,restoring)
	local ctx=self.ctx
	local fan=ctx.handles[FAN]
	if not fan or not ctx.handles[VANE] then self.draught=nil return end
	self.draught="loose"
	self.trued=nil
	setVane(self,(self.sweet+.5)%1)
	fan:SetAttribute("Label","Reset red wheel in Cafeteria")
	-- Words, and no key: there is nothing to be done here until then.
	fan:SetAttribute("Blocked",true)
	if not restoring then
		ctx.emit("VaneKnock",fan.CFrame.Position)
		ctx.trace("Cage","Backdraught")
	end
end

local function air(self,now)
	local ctx=self.ctx
	local row=ctx.haul.rows[VANE]
	if not row or self.facts.vane and self.draught~="loose" then return end
	-- Once it is on the note it stays there for as long as a quiet hand does. CageView has
	-- the same. Let go of near it, it falls onto it.
	if row.state.rest then row.state.rest=math.huge end
	local hand=row.hands[1]
	if hand then self.lastVane=hand.p.slot end
	if off(row.at,self.sweet)>TRUE then self.trueAt=nil
	else
		self.trueAt=self.trueAt or now
		if now>=self.trueAt+SETTLE and not self.trued then
			self.trued=true
			ctx.emit("VaneTrue",row.part.CFrame.Position)
			-- It is a loud note, and something is lying in the duct with it.
			self.knockAt=min(self.knockAt,now+self.roll(5,9))
		end
	end
	if not self.trueAt then self.trued=nil end
	if self.phase=="Held" or self.draught=="loose" then
		if self.trueAt and (not hand or now>=self.trueAt+SETTLE) then
			local slot=self.lastVane
			ctx.emit("VaneSet",row.part.CFrame.Position,tostring(slot or 0))
			putVane(self,row.at)
			ctx.haul:remove(VANE)
			if self.draught=="loose" then
				self.draught=nil
				-- A restart had marked the old work on it as open again. It is finished.
				row.part:SetAttribute("Proof",true)
				ctx.handles[FAN]:SetAttribute("Label","Turn fan")
				ctx.handles[FAN]:SetAttribute("Blocked",nil)
				ctx.trace("Cage","Draught restored")
				ctx.night:progress()
				ctx.checkpoint:mark(ctx.night:keep())
				ctx.dirty=true
			else ctx.night:fact("vane",slot) end
		end
		self.knockAt=max(self.knockAt,now+8)
		return
	end
	if hand and self.trueAt and ctx.night.size>=3 then return end
	if now<self.knockAt then return end
	-- It cannot be in two places while anybody is watching it be in one of them.
	local at=zone(self)
	if at=="Lip" or at=="Under" or at=="In" or self.phase~="Open" then self.knockAt=now+4 return end
	self.knockAt=now+KNOCK
	ctx.emit("VaneKnock",row.part.CFrame.Position)
	-- Never back onto the note by accident.
	local way=(if self.roll(0,1)==0 then -1 else 1)*self.roll(14,30)/100
	if off(row.at+way,self.sweet)<.12 then way=-way end
	ctx.haul:set(VANE,(row.at+way)%1)
	self.trueAt,self.trued=nil,nil
end

local function brake(ctx,row)
	for _,hand in table.clone(row.hands) do ctx.haul:drop(hand.p,true) end
	row.state.rate,row.state.speed,row.speed=0,0,0
end

local function setFan(self)
	local ctx=self.ctx
	local handle=ctx.handles[FAN]
	if not handle then return end
	local function can(p)
		if not self.facts.vane then return false,"Something is jammed in it" end
		if ctx.night.kept.Rag=="stuck" then return false,"Something's stuck in it" end
		if self.draught=="loose" then return false,"Reset red wheel in Cafeteria" end
		return here(self,p),"It is turning"
	end
	local function third(n,p)
		if n>=3 then return end
		self.turned=n
		-- The first catch pulls on the gate through the duct. A powered
		-- motor or a hand on the chain takes the load instead.
		if n==1 and not self.bent and self.phase=="Held" and not self.fight and beats(self) and not ctx.grid:ward("L06") then
			local chain=ctx.haul.rows.WinchChain
			local hand=chain and chain.hands[1]
			if hand then
				ctx.emit("CageBrace",self.winchAt,tostring(hand.p.slot))
			else
				-- The catch holds, but the gate tearing free sends
				-- the same blow up the return as a blocked grille.
				if ctx.night.mercy<SPARED then
					brake(ctx,ctx.haul.rows[FAN])
					backdraught(self)
				end
				out(self,handle.CFrame.Position)
			end
		end
		ctx.emit("FanThird",handle.CFrame.Position,n.." "..(if p then p.slot else 0))
		ctx.checkpoint:mark(ctx.night:keep())
	end
	local function done(p)
		-- Starting ventilation trips the ward over to Medical. Respect a crew
		-- transfer already in flight. The ordinary grid owns the warning and switch.
		local grid=ctx.grid
		if ctx.night.stir and grid.primary~="L07" and not grid.pending and not grid.vote and not grid.pinned then
			grid.previous,grid.caller=grid.primary,0
			grid.pending={room="L07",at=ctx.now+3,slot=0}
			grid.revision+=1
			ctx.emit("GridWarning",ctx.rooms[grid.primary].Position,grid.primary..">L07")
		end
		ctx.night:fact("fan",p and p.slot)
	end
	local gain=STIFF[standing(ctx)]
	-- From the moment that it stops until somebody has pulled it out.
	local function why()
		if ctx.night.kept.Rag=="stuck" then return "something is stuck in it: pull it out","Rag",true end
		return nil
	end
	local wheel=optional("Flywheel")
	if wheel and wheel.drum then
		local ok,drum=pcall(wheel.drum,ctx,FAN,{at=self.turned/3,gain=gain,label="Turn fan",room="L06",can=can,why=why,
			onThird=function(_,n,p) third(n,p) end,onDone=function(d,p) done(p or d.last) end})
		if ok then self.drum=drum return end
		warn("[BLACKOUT] Fan / "..tostring(drum))
	end
	ctx.haul:add(FAN,{solver="Spin",part=handle,at=self.turned/3,gain=gain,hum=50,label="Turn fan",room="L06",can=can,why=why,
		onEvent=function(row,name,p) if name=="ratchet" then third(row.state.stage,p) end end,
		onDone=function(_,p) done(p) end})
end

local function putFan(self)
	local drum=self.drum
	self.drum=nil
	if drum then drum:remove() else self.ctx.haul:remove(FAN) end
	local fan=self.ctx.handles[FAN]
	if fan then fan:SetAttribute("Blocked",nil) end
end

-- What is in it --------------------------------------------------------------------------------------------
-- Orange, and it hangs out of the grille beside the hub. Whoever pulls has an arm in there
-- up to the shoulder, and hears him at his gate through the same duct. The glove comes out
-- whole, and there is something in it.
local function unrag(self)
	self.ctx.haul:remove("Rag")
	if self.ragPart then self.ragPart:Destroy() self.ragPart=nil end
end
local function free(self,p,torn)
	local ctx=self.ctx
	unrag(self)
	self.stuckAt=nil
	ctx.night.kept.Rag="out"
	if self.draught=="trapped" then backdraught(self) end
	ctx.emit(if torn then "RagTorn" else "RagOut",CLOTH,tostring(p and p.slot or 0))
	ctx.trace("Cage",if torn then "It tore free" else "Pulled out / "..tostring(p and p.slot))
	local hats=ctx.night.hats
	if hats and hats.found then hats:found(if torn then nil else p,PASSLIES,"L06") end
	ctx.night:progress()
	ctx.checkpoint:mark(ctx.night:keep())
	ctx.dirty=true
end
local function rag(self)
	unrag(self)
	local ctx=self.ctx
	local at=CLOTH
	local h=grip("Rag",CFrame.lookAt(at,at-Vector3.xAxis))
	h:SetAttribute("Travel",1.7)
	h.Parent=ctx.world.Handles
	self.ragPart,self.clicks=h,0
	ctx.haul:add("Rag",{solver="Slide",part=h,at=0,catch=false,hands=1,seconds=2.5,hurried=1.2,label="Pull it out",room="L06",
		can=function(p) return here(self,p),"Leave it" end,
		onMove=function(row,p)
			-- Two rooms away, and in your sleeve.
			local n=floor(row.at*9.99)
			if n<=self.clicks or not p then return end
			local chain=ctx.haul.rows.WinchChain
			if self.phase=="Held" and not (chain and chain.hands[1]) then
				for i=self.clicks+1,n do ctx.emit("RagTick",at,tostring(i)) end
			end
			self.clicks=n
		end,
		onDone=function(_,p) free(self,p) end})
end
local function cloth(self,now)
	local ctx,facts=self.ctx,self.facts
	local kept=ctx.night.kept
	if facts.fan or not facts.vane then return end
	local row=ctx.haul.rows[FAN]
	if kept.Rag==nil then
		if not row or row.at<RAG then return end
		if self.turned>0 then
			-- An old night, from before there was anything in it.
			free(self,nil,true)
			return
		end
		kept.Rag="stuck"
		-- can() only guards a new grip. Release both hands and brake the drum.
		brake(ctx,row)
		ctx.haul:set(FAN,RAG)
		ctx.haul:tell(FAN,"something is stuck in it: pull it out","Rag")
		ctx.emit("FanStuck",if row.part then row.part.CFrame.Position else CLOTH)
		ctx.trace("Cage","Something is stuck in the fan")
		ctx.night:progress()
		ctx.checkpoint:mark(ctx.night:keep())
	end
	if kept.Rag~="stuck" then return end
	if not self.ragPart then
		rag(self)
		if row then ctx.haul:set(FAN,RAG) end
	end
	for _,p in ctx.crew do
		if p.connected and p.life=="Up" and p.room=="L06" then
			self.trying=(self.trying or 0)+math.max(0,now-(self.stuckAt or now))
			break
		end
	end
	self.stuckAt=now
	local pulling=ctx.haul.rows.Rag
	if (self.trying or 0)>=TEARS and not (pulling and pulling.hands[1]) then free(self,nil,true) end
end

-- Beginning and ending ------------------------------------------------------------------------------------
-- Nobody has it, nobody is near it and nobody can see it, and it is no use where it is.
local function strayed(self,item)
	local ctx=self.ctx
	if item.owner or item.state~="Loose" and item.state~="Settling" then return false end
	local at=item.pose.Position
	if (at-LEFT.Position).Magnitude<=STRAY or ctx.night:ringing() then return false end
	for _,p in ctx.crew do
		if p.connected and p.root and p.root.Parent and (p.root.Position-at).Magnitude<BESIDE then return false end
	end
	local h=hunter(self)
	return not (h and h.director and h.director:observed(at+UP*.4))
end

-- The clock turns up beside the winch if nobody has ever had it in their hands, and
-- again if somebody has left it lying at the other end of the building.
local function setClock(self)
	local ctx=self.ctx
	local records=ctx.cargo.records
	if not records then return end
	local item=clock(self)
	if not item then
		self.clockId=ctx.cargo:reveal("Clock",LEFT)
		return
	end
	if item.owner or item.state~="Loose" and item.state~="Settling" then return end
	if item.generation>1 and not strayed(self,item) then return end
	if item.grip then
		if ctx.handles[item.id]==item.grip then ctx.handles[item.id]=nil end
		item.grip:Destroy()
		item.grip=nil
	end
	item.home,item.pose,item.safe=LEFT,LEFT,LEFT
	item.state,item.available="Settling",ctx.now
end

-- As they approach, the loose chain gives them away. One look at the
-- winch per trap, only while the clock is still sitting there. A tin or a
-- bell can turn it away, and a crew coming in fast can beat it to the clock.
local function atWinch(self,item)
	-- With gates to shut they have enough to do in there, and he comes when he is called.
	if self.ctx.night.hallgates then self.checked=true return end
	local pin=self.ctx.haul.rows.Winch
	if not pin or pin.at>0 or pin.hands[1] then self.checked=true return end
	local ctx=self.ctx
	if self.checked or self.lure or self.facts.caged or self.sense and self.sense~="Far"
		or not item or item.state~="Loose"
		or (item.pose.Position-self.winchAt).Magnitude>8 then return end
	for _,p in ctx.crew do
		-- Somebody stamping inside the cage is already the bait.
		if p.life=="Up" and p.root and self:inside(p.root.Position) then
			self.checked=true
			return
		end
	end
	for _,p in ctx.crew do
		if p.life~="Up" or not p.root or p.room~="L05" then continue end
		self.checked=true
		local h,b=ctx.hunter,beats(self)
		if not b or not b.visit or b:active() or b.over or b.call or hunting(self,h) or ctx.grid:ward("L05") then return end
		local post=h.nav.byId.WestLanding
		if post then
			ctx.emit("CageTooth",self.sill,"1")
			b:visit({to=post.point,stand=self.winchAt,within=4,listen={10,16}})
		end
		return
	end
end

-- Every so often, for as long as there is something to be caught with it.
local function mind(self,now)
	if now<(self.mindAt or 0) then return end
	self.mindAt=now+1
	local item=clock(self)
	atWinch(self,item)
	if self.facts.vane or item and (item.generation<=1 or not strayed(self,item)) then self.strayAt=nil return end
	self.strayAt=self.strayAt or now
	if now<self.strayAt+FORGOTTEN then return end
	self.strayAt=nil
	setClock(self)
	self.ctx.trace("Cage","The clock is by the winch")
end

local function begin(self)
	local ctx,facts,night=self.ctx,self.facts,self.ctx.night
	self.roll=night:dice(409+(ctx.epoch or 0)*17)
	self.caught,self.turned=0,tonumber(string.match(night.kept.Cage or "","fan=(%d)")) or 0
	self.missedPin=string.find(night.kept.Cage or "",";missedPin;",1,true)~=nil
	self.bent=string.find(night.kept.Cage or "","bent",1,true)~=nil
	self.draught=string.match(night.kept.Cage or "","draught=(%a+);")
	self.h,self.pinned,self.lure,self.fight,self.bell,self.wound=1,true,nil,nil,nil,nil
	self.sense,self.nearby,self.trued,self.sure=nil,nil,nil,nil
	self.mindAt,self.strayAt,self.checked=nil,nil,nil
	self.shook,self.calledAt,self.stuckAt,self.trying,self.waitingAt=nil,nil,nil,nil,nil
	unrag(self)
	local gates=night.hallgates
	if gates then
		gates.onSeal=function() self:called() end
		-- The rack has driven him off. Give the crew time to reach the
		-- winch and divide the gates. A real summons ends the rest early.
		local h=ctx.hunter
		if (ctx.night.size or 1)>1 and not facts.caged and type(h)=="table" and h.director and not h.position then
			h.director:rest(120)
		end
	end
	-- A wipe after the pin fell keeps that catch until the vane is set.
	self.restore=facts.caged and not facts.vane
	-- Everything that was a time belongs to a clock that has gone back to nought.
	self.walked,self.walkedAt,self.going,self.nextPose,self.lastVane,self.touched=nil,nil,nil,nil,nil,nil
	enter(self,"Open")
	pose(self)
	hold(self,false)
	quiet(self)
	rig(self)
	-- The same all night, and never nearly right to begin with.
	local dial=night:dice(421)
	self.sweet=dial(0,99)/100
	-- Some nights it leaves the duct alone until the vane sings.
	self.knockAt=if dial(0,1)==0 then ctx.now+KNOCK else math.huge
	if facts.vane then putVane(self,self.sweet)
	else setVane(self,(self.sweet+.5+dial(-18,18)/100)%1) end
	if not facts.fan then setFan(self) end
	if self.draught=="loose" and facts.vane and not facts.fan then backdraught(self,true) end
	setClock(self)
end

-- His ticking, along the duct from the hall to his bed, and nobody in it. He is nowhere else
-- just then, so it is no lie. It goes by whoever has just put the fan right.
function overhead(self)
	local ctx=self.ctx
	local nav=type(ctx.hunter)=="table" and ctx.hunter.nav
	local from,to=self.middle,nav and nav.byId and nav.byId.L07
	local points=to and nav:path(nav.byId.L05.point,to.point,"All")
	if not points then return false end
	local path,length,last={{point=from,length=0}},0,from
	for _,point in points do
		length+=(point-last).Magnitude
		table.insert(path,{point=point,length=length})
		last=point
	end
	local now=ctx.now
	self.passing={path=path,length=length,at=now+1.3,tick=now+1.3,thump=now+1.5,n=0}
	ctx.night.passing=now+1.3+PASSING
	ctx.trace("Cage","Along the duct")
	return true
end
local function pass(self,now)
	local row=self.passing
	local along=(now-row.at)/PASSING
	if along>=1 then self.passing=nil return end
	if along<0 or now<row.tick and now<row.thump then return end
	local far,at=along*row.length,row.path[#row.path].point
	for i=2,#row.path do
		local one,two=row.path[i-1],row.path[i]
		if far<=two.length then
			at=one.point:Lerp(two.point,(far-one.length)/max(.01,two.length-one.length))
			break
		end
	end
	if now>=row.tick then
		row.tick+=.47
		row.n+=1
		self.ctx.emit("DuctTick",at+UP*DUCT,tostring(row.n))
	end
	if now>=row.thump then
		row.thump+=.55
		self.ctx.emit("Overhead",at+UP*DUCT,tostring(row.n))
	end
end

-- It is still in there when the act is over, and has stopped. Nobody sees it go. The
-- next act takes it when nobody is looking, and if there is none to do that this does.
local function vacate(self)
	local ctx=self.ctx
	local h,b=hunter(self),beats(self)
	if h and h.held and h.held.mode=="Caged" then
		if ctx.now>=(self.lookAt or 0) then
			self.lookAt=ctx.now+.5
			self.seen=h.director~=nil and h.director:observed(h.position)
		end
		-- It has stopped. It has not stopped being what it is.
		local who=self.touched
		self.touched=nil
		if who and b and b.seize and who.life=="Up" and who.root and self:inside(who.root.Position) and b:seize(who,"Touched") then return end
		if ctx.night.stir then
			-- Somebody may never look away, or be standing where it sleeps. It has no
			-- more patience than that, and there is only a gate in the way.
			if not b or not b.free or ctx.now<self.at+SULK then return end
			ctx.trace("Cage","Let itself out")
			b:free()
		else
			if not b or not b.gone or ctx.now<self.at+3 or h.director and h.director:observed(h.position) then return end
			b:gone(self.roll(30,45))
		end
	end
	-- Up and walking, by its own doing or the next act's, and in front of somebody.
	local seen=self.seen and h~=nil and not h.held
	self.leaving,self.seen,self.lookAt=nil,nil,nil
	self.h=1
	enter(self,"Done")
	pose(self)
	hold(self,false)
	if seen then ctx.emit("CageOut",self.sill,"Over") return end
	-- Nobody was there. Everybody hears it go, and then where it goes.
	local far=ctx.allowHunter~=false and h==nil and overhead(self)
	ctx.emit("CageEmpty",self.sill,if far then "Far" else nil)
end

local function finish(self,over)
	local ctx=self.ctx
	local was=self.phase
	forget(self)
	strip(self)
	unrag(self)
	if ctx.haul.rows[VANE] then ctx.haul:remove(VANE) end
	putFan(self)
	strikeAt(self,nil)
	self.fight,self.sense,self.missedPin=nil,nil,nil
	self.winch:SetAttribute("Sense",nil)
	self.spot.Parent=nil
	if self.sweet then putVane(self,if over then self.sweet else 0) end
	self.leaving=over and was=="Held" or nil
	if not self.leaving then self.h=1 end
	enter(self,if over then "Done" else "Idle")
	pose(self)
	hold(self,self.leaving==true)
end

function Cage:stage(act,facts)
	local ctx=self.ctx
	local fresh=self.epoch~=ctx.epoch
	self.facts,self.epoch=facts,ctx.epoch
	if fresh then
		self.phase,self.drum,self.leaving,self.passing="Idle",nil,nil,nil
		ctx.night.passing=nil
		admit(self,false)
	end
	if act==4 then
		if fresh or self.phase=="Idle" then begin(self) end
	elseif fresh or self.phase~="Idle" and self.phase~="Done" then
		if act>4 then self.sweet=self.ctx.night:dice(421)(0,99)/100 end
		self.roll=self.roll or ctx.night:dice(409)
		finish(self,act>4)
	end
end

function Cage:save()
	return "fan="..(self.turned or 0)..";"..(if self.bent then "bent;" else "")
		..(if self.missedPin then "missedPin;" else "")
		..(if self.draught then "draught="..self.draught..";" else "")
end

function Cage:tick(dt)
	local ctx=self.ctx
	if self.leaving then vacate(self) end
	if self.passing then pass(self,self.ctx.now) end
	if self.phase=="Idle" or self.phase=="Done" then return end
	local now=self.ctx.now
	if self.restore then
		self.restore=nil
		capture(self)
		pose(self)
		hold(self,true)
	end
	-- Which way it is going, for when somebody lets go of a gate over it.
	local h=hunter(self)
	if h and now-(self.walkedAt or -1)>=.1 then
		local before=self.walked
		self.going=if before and (h.position-before).Magnitude<4 then (h.position-before)/(now-self.walkedAt) else Vector3.zero
		self.walked,self.walkedAt=h.position,now
	elseif not h then self.walked,self.going=nil,nil end
	local at=zone(self) or "Far"
	self.sense=at
	-- With him at the gate it is the thing they are there for.
	local grave=at=="Far" or at=="Near"
	if self.pin:GetAttribute("Grave")~=grave then self.pin:SetAttribute("Grave",grave) end
	-- Every hand on the chain feels it, and nobody else does.
	local chain=self.ctx.haul.rows.WinchChain
	for _,hand in if chain then chain.hands else {} do
		local reading=if self.phase=="Open" then at else nil
		if hand.sense~=reading then
			hand.sense=reading
			self.ctx.private(hand.p,"Weight",nil,"WinchChain/"..(reading or "Far"))
		end
	end
	local item=clock(self)
	local bearer=item and item.owner
	if bearer and self.spot:GetAttribute("ClockId")~=item.id then self.spot:SetAttribute("ClockId",item.id) end
	self.spot.Parent=if self.phase=="Open" and bearer and bearer.root and self:inside(bearer.root.Position,1.5)
		then self.ctx.world.Handles else nil
	if self.phase=="Fall" then falling(self,now)
	elseif self.phase=="Rest" then resting(self,now)
	elseif self.phase=="Held" then holding(self,dt,now) end
	bait(self,now)
	-- He keeps to the way he has chosen until he is in, and no longer.
	local gates=self.ctx.night.hallgates
	if gates and gates.held and (not self.lure or self.phase~="Open" or indoors(self,h)) then gates:by(nil) end
	if self.phase=="Open" then
		-- A hand waiting over bait after a kill can be holding a chain
		-- that nobody hears. A tooth slips under the load and calls him.
		if gates and chain and chain.hands[1] and self.pinned and at=="Far" and not ctx.grid:ward(ROOM) then
			self.waitingAt=self.waitingAt or now
			if now-self.waitingAt>=20 and not self.facts.vane then
				self.waitingAt=now
				if not self.lure or not h then
					ctx.emit("CageTooth",self.sill,"1")
					self:called(true)
				end
			end
		else self.waitingAt=nil end
		entice(self,now)
		mind(self,now)
		slacken(self)
		slip(self,dt)
	end
	if self.phase=="Idle" or self.phase=="Done" then return end
	air(self,now)
	if self.drum then self.drum:tick(dt) end
	cloth(self,now)
	local state=baited(self)
	if state~=self.baitWas then self.baitWas,ctx.dirty=state,true end
end

local function ms(n) return math.round(n*1000)/1000 end
-- Edges only. Where the gate is while a hand is on the chain is on the handle.
function Cage:snapshot()
	if self.phase=="Idle" and self.h==1 then return nil end
	local held=self.phase=="Held"
	return {phase=self.phase,at=ms(self.at),from=ms(self.from or self.h),bent=self.bent or nil,clock=baited(self),
		backdraught=self.draught=="loose" or nil,
		teeth=if held and self.teeth>0 then self.teeth else nil,
		stage=if held then self.grade else nil,total=if held then self.total else nil}
end

return Cage
