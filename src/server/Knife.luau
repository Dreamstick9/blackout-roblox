--!nonstrict
-- The end of act two. The engine has caught and runs, and no lamp burns: the day shift
-- pulled the field. Behind whoever was at the wheel, on the other wall, is a switch as
-- tall as a man, with a small red lamp to either side of it. They swell and sink with the
-- engine. Bright: a bar falls across the blade. Dark: it lifts, and that is when it goes.
--
-- 4.4 seconds of dark with a quiet hand, which is two darks, and 1.8 in a hurry, which is
-- one. The hand may stay on through the bright. The blade strains at the bar and goes on
-- from where it was. A friend who leans on the wheel holds the engine down, and then every
-- dark is long enough.
--
-- He is there. In the bright the engine roars, he hears nothing and stands where he is, in
-- the red, where anybody can see him who looks round. In the dark he walks, eight studs at
-- the most, to the clack, or to the wheel if there is a friend on it. Before the fifth dark
-- he keeps off whoever has a hand on something. From then on he comes and stands with his
-- ear at their head for one dark, and there it is what it always was: breathe with him, or
-- do not breathe. Then he goes round for three, and comes again. Whoever runs is hunted.
-- For all of that he is held, like in the cage and in the bed, and moved from here.
-- Without him it is only a switch.
--
--   arm(slot)   from Flywheel, as the engine catches. True if there is a switch to throw
-- and night.wheel:thrown(p) when the blade is in. After a minute the bar falls louder and
-- the lamps are brighter, and after a hundred seconds the blade falls in by itself.
--
-- What the lamps do is on the model: Phase is Off, Bright, Dark or In, From and Till are
-- when it began and when it will be over, by the clock of the attempt, and Power is 1 or
-- 1.5. Cues: KnifeIn(pos,slot), KnifeFall(pos), KnifeEar(pos,slot), KnifeGone(pos).
local Kit=require(script.Parent.NightShellKit)
local Rules=require(script.Parent.HunterRules)
local Knife={}
Knife.__index=Knife
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local RGB,M=Color3.fromRGB,Enum.Material
local UP,max,min,pi=Vector3.yAxis,math.max,math.min,math.pi
local ID,HOLD,ROOM,WHEEL="FieldSwitch","WheelHold","L03","Crank"
local AT,FACE=V(68.5,8.9,-86.75),-86.39
-- Over the rim, at the right hand of whoever stands at the wheel.
local RIM=C(67.62,9.42,-118.12)*A(0,0,pi*.5)
-- Seconds of dark.
local QUIET,HURRIED=4.4,1.8
-- The first of them comes a breath after the engine. A swing is so long, that much of it is
-- bright, and every third or fourth is a short one.
local FIRST,SWING_FROM,SWING_TO,BRIGHT,SHORT=1.4,3.8,5.5,.45,.6
local LEANED=4.5
local LOUD,FALLS,POWER=60,100,1.5
local BANG=56
-- Him. Floor, and how high he is over it.
local HIGH=6+Rules.Height
local STRIDE,PACE,RISE,DROP=8,9.5,.95,.7
local FIFTH,AWAY=5,3
-- How near he comes to anybody before that, and to a hand that is heard in a hurry.
local KEEP,SURE=9.5,6.5
local NEAR,EAR=3.7,5
local DEAF,GRASP=.45,.35
-- What a run is at his ear, and something that falls.
local RAN,TOLD=70,16
local LURE={Impact=true,Decoy=true,Bang=true,Machine=true}
local CAUSE={Breath="Breathed",Gasp="Gasped",Wind="Wound",Ask="Asked",Haul="Worked",Step="Walked",Drop="Worked"}
-- In all the light there is, and then not there. The lamps are all of them down for a
-- moment at the end of it.
local LIT=.9
local GONE_FROM,GONE_TO=20,30
-- After a death, and after he has gone from the body.
local GRIEF=9
-- Outside each of the ways in, the furthest from the switch first.
local WAYS={V(45,HIGH,-115),V(45,9.2,-93),V(79,HIGH,-76),V(59,5.3,-76)}
Knife.At,Knife.Quiet,Knife.Hurried,Knife.Fifth,Knife.Stride,Knife.Lit=AT,QUIET,HURRIED,FIFTH,STRIDE,LIT

-- The steel ---------------------------------------------------------------------------------
local slate,iron,oiled,worn,copper,black=RGB(47,50,51),RGB(58,57,52),RGB(41,40,37),RGB(128,121,104),RGB(132,80,49),RGB(26,24,23)
local function build()
	local s=Kit.open("Knife",C(AT.X,6,FACE),71)
	-- A slab of slate in an angle iron, on the front of the regulator. Their right hand is
	-- on the side of -X.
	s:box("Slab",V(3.44,3.9,.12),C(0,2.9,-.08),slate,M.Slate)
	for _,x in {-1.74,1.74} do s:box("Iron",V(.10,4.04,.20),C(x,2.9,-.10),iron) end
	for _,y in {.93,4.87} do s:box("Iron",V(3.58,.10,.20),C(0,y,-.10),iron) end
	local gunmetal,bright,bakelite=RGB(83,86,82),RGB(165,158,138),RGB(61,33,24)
	for _,x in {-1.52,1.52} do
		for _,y in {1.14,4.66} do
			s:disc("Washer",.112,.024,C(x,y,-.152),oiled)
			s:disc("Bolt",.074,.06,C(x,y,-.194),worn)
			s:box("Slot",V(.115,.018,.012),C(x,y,-.225)*A(0,0,x*y),iron)
		end
	end
	-- The hinge carries the pin through two cheeks. Opposite it the shoe drops
	-- between sprung lips, with the front finger clear of the grip's collar.
	for _,x in {1.2,-1.2} do
		s:box("Block",V(.52,.62,.10),C(x,1.75,-.19),iron)
		s:rod("Lug",V(x,1.46,-.22),V(x,.98,-.18),.10,copper)
		s:rod("Lead",V(x,1,-.18),V(x,.12,-.16),.09,black,M.Fabric)
	end
	for _,z in {-.265,-.445} do
		s:disc("Cheek",.213,.05,C(1.2,1.75,z),gunmetal)
	end
	s:disc("Bush",.146,.035,C(1.2,1.75,-.4875),copper)
	s:box("Anvil",V(.48,.105,.23),C(-1.2,1.525,-.355),gunmetal)
	s:box("Jaw",V(.46,.39,.05),C(-1.2,1.77,-.265),copper)
	s:box("Jaw",V(.118,.39,.05),C(-.999,1.77,-.451),copper)
	s:roll("Lip",.038,.46,C(-1.2,1.98,-.247),worn)
	s:roll("Lip",.038,.118,C(-.999,1.98,-.47),bright)
	-- Two shifts a day for thirty years: the arc of the grip is polished into the slate.
	for i=0,7 do
		local a=(i+.5)/8*pi*.5
		s:box("Track",V(.50,.10,.006),C(1.2-2.4*math.sin(a),1.75+2.4*math.cos(a),-.143)*A(0,0,a),RGB(74,76,74),M.Slate).Transparency=.35+.05*(i%3)
	end
	s:box("Scorch",V(.9,.8,.006),C(-1.2,2,-.143),RGB(20,18,17),M.Slate).Transparency=.35
	local blade=s:child("Blade")
	local core=s:disc("Pin",.10,.38,C(1.2,1.75,-.33),worn,nil,blade)
	s:box("Key",V(.132,.028,.015),C(1.2,1.75,-.522)*A(0,0,.35),iron,nil,blade)
	s:box("BladeSteel",V(.26,2.42,.06),C(1.2,2.86,-.33),gunmetal,nil,blade)
	s:box("Rib",V(.095,1.76,.032),C(1.2,2.915,-.376),copper,nil,blade)
	s:box("Burnish",V(.025,1.8,.012),C(1.311,2.91,-.362),bright,nil,blade)
	for _,y in {2.12,3.72} do s:disc("Rivet",.052,.026,C(1.2,y,-.399),worn,nil,blade) end
	s:box("Shoe",V(.34,.34,.12),C(1.2,4.02,-.36),worn,nil,blade)
	local grip=s:disc("Grip",.095,.52,C(1.2,4.15,-.66),bakelite,M.SmoothPlastic,blade)
	s:disc("Collar",.125,.05,C(1.2,4.15,-.42),worn,nil,blade)
	for _,z in {-.49,-.55,-.77,-.83} do
		s:disc("Bead",.105,.031,C(1.2,4.15,z),RGB(43,24,18),M.SmoothPlastic,blade)
	end
	s:disc("End",.115,.05,C(1.2,4.15,-.92),bakelite,M.SmoothPlastic,blade)
	s:disc("Plug",.052,.016,C(1.2,4.15,-.942),worn,nil,blade)
	s:mover(blade,core,"Spin",Vector3.zAxis,pi*.5)
	s:grip(blade,C(0,AT.Y-6,AT.Z-FACE),grip,C(1.2,4.15,-.66)*A(0,pi*.5,0))
	-- What falls across it. KnifeView moves it, between two guides, from here as far as Rise.
	for _,x in {-1.5,.72} do s:box("Guide",V(.10,1.96,.12),C(x,3.60,-.50),oiled) end
	local bar=s:child("Bar")
	local steel=s:box("Steel",V(2.5,.24,.10),C(-.39,2.80,-.50),worn,nil,bar)
	s:box("Wear",V(.81,.028,.012),C(-.65,2.746,-.551)*A(0,0,.023),bright,nil,bar)
	s:box("Edge",V(2.5,.05,.11),C(-.39,2.68,-.50),RGB(166,158,138),nil,bar)
	for _,x in {-1.5,.72} do s:box("Slide",V(.22,.38,.16),C(x,2.80,-.51),iron,nil,bar) end
	bar.PrimaryPart=steel
	bar:SetAttribute("Home",steel.CFrame)
	bar:SetAttribute("Rise",1.5)
	-- Somebody has to be told by something.
	for i,x in {-2.02,2.02} do
		local lamp=s:child("Lamp"..i)
		s:disc("Rim",.24,.14,C(x,3.7,-.10),oiled,nil,lamp)
		s:disc("Seat",.19,.06,C(x,3.7,-.19),iron,nil,lamp)
		lamp.PrimaryPart=s:disc("Glass",.155,.10,C(x,3.7,-.24),RGB(46,14,11),M.SmoothPlastic,lamp)
		s:rod("Wire",V(x,3.46,-.06),V(x*.89,2.9,-.06),.03,black,M.Fabric,lamp)
	end
	return s.model,blade
end

function Knife.new(ctx)
	local self=setmetatable({ctx=ctx,act=0,phase="Off",turn=0},Knife)
	self.model,self.blade=build()
	self.home=self.blade:GetAttribute("Home")
	self.model:SetAttribute("Phase","Off")
	self.model.Parent=ctx.world.Scenery
	return self
end

-- Nobody has a hand on it, so this is where it is on every screen.
local function rest(self,at)
	if self.shown==at then return end
	self.shown=at
	self.blade:PivotTo(self.home*CFrame.fromAxisAngle(self.blade:GetAttribute("Axis"),pi*.5*at))
end
local function say(self,phase,from,till)
	local m=self.model
	m:SetAttribute("From",from)
	m:SetAttribute("Till",till)
	m:SetAttribute("Phase",phase)
end

-- Hands ---------------------------------------------------------------------------------------
local function grip(self,id,cf)
	local ctx=self.ctx
	local p=Instance.new("Part")
	p.Name=id
	p.Size,p.Transparency=V(.36,.36,.36),1
	p.CFrame=cf
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	p:SetAttribute("Room",ROOM)
	-- The room is behind whoever stands at either of them.
	p:SetAttribute("Aside",120)
	p.Parent=ctx.world.Handles
	ctx.handles[id]=p
	return p
end
local function ungrip(self,id)
	local ctx=self.ctx
	local p=ctx.handles[id]
	if not p then return end
	ctx.haul:remove(id)
	ctx.handles[id]=nil
	p:Destroy()
end
local function hand(self,id)
	local row=self.ctx.haul.rows[id]
	return row and row.hands[1] and row.hands[1].p
end

-- Beginning and going back ----------------------------------------------------------------------
local function away(self)
	ungrip(self,ID)
	ungrip(self,HOLD)
	self:release()
	self.row,self.phase=nil,"Off"
end

function Knife:stage(act)
	local ctx=self.ctx
	if self.epoch==ctx.epoch and self.act==act and self.run==ctx.night.run then return end
	local same=self.epoch==ctx.epoch and self.run==ctx.night.run
	self.act=act
	-- The light it has just made is not for him to go out in at once.
	if same and act==3 and self.phase=="In" then return end
	self.epoch,self.run=ctx.epoch,ctx.night.run
	away(self)
	rest(self,if act>2 then 1 else self:kept())
	say(self,if act>2 then "In" else "Off",0,0)
end

-- As far as it had got. Whoever comes back to it has that.
function Knife:kept()
	local at=tonumber(string.match(self.ctx.night.kept.Knife or "","^at=([%d%.]+)$"))
	return if at and at<1 then at else 0
end
function Knife:save()
	return if self.phase=="Armed" and self.row then ("at=%.3f"):format(self.row.at) else ""
end

function Knife:arm(slot)
	local ctx=self.ctx
	if self.act~=2 or self.phase~="Off" then return false end
	local now=ctx.now
	self.phase,self.slot,self.left="Armed",slot,FALLS
	-- Black, to begin with.
	self.darks,self.dark,self.from,self.till,self.normal=0,true,now,now+FIRST,now+FIRST
	self.short,self.brief,self.held=0,false,nil
	self.roll=ctx.night:dice(733+(ctx.epoch or 0)*19)
	self.swing=SWING_FROM+(SWING_TO-SWING_FROM)*ctx.night:dice(739)(0,1000)/1000
	self.nextShort=self.roll(3,4)
	self.him,self.nextTake,self.loud,self.askAt,self.call,self.sure=nil,0,false,now+45,nil,nil
	self.model:SetAttribute("Power",1)
	say(self,"Dark",now,self.till)
	local at=self:kept()
	rest(self,at)
	self.row=ctx.haul:add(ID,{solver="Slide",part=grip(self,ID,C(AT)),catch=false,hands=1,at=at,seconds=QUIET,hurried=HURRIED,
		label="Pull it down",room=ROOM,
		why=function() return if self.dark then nil else "it only moves in the dark: wait",nil,true end,
		can=function(p) return self.phase=="Armed" and p.life=="Up" end,
		onDone=function(_,p) self:throw(p) end})
	self.slow,self.fast=self.row.state.slow,self.row.state.fast
	ctx.night:progress()
	ctx.trace("Knife",("Armed / %.2f"):format(self.swing))
	ctx.dirty=true
	return true
end

-- The bar is across it or it is not. What is under a hand strains, and that is all.
function Knife:bar()
	local row=self.row
	if not row or row.done then return end
	local s,h=row.state,row.part
	if self.dark then
		s.slow,s.fast=self.slow,self.fast
		h:SetAttribute("Lean",nil)
	else
		-- The other end knows how quickly it would go, and is held back by as much.
		local lean=if row.hands[1] then -(self.slow+(self.fast-self.slow)*s.hurry) else nil
		s.slow,s.fast=0,0
		if lean then lean=math.round(lean*1000)/1000 end
		if h:GetAttribute("Lean")~=lean then h:SetAttribute("Lean",lean) end
	end
end

-- Down it goes. Whoever it was, there is light.
function Knife:throw(p)
	local ctx=self.ctx
	if self.phase~="Armed" then return end
	self.phase,self.thrownAt="In",ctx.now
	ungrip(self,ID)
	ungrip(self,HOLD)
	self.row=nil
	rest(self,1)
	say(self,"In",ctx.now,ctx.now)
	ctx.emit(if p then "KnifeIn" else "KnifeFall",AT,tostring(p and p.slot or 0))
	ctx.trace("Knife","In / "..tostring(p and p.slot or "by itself").." / "..self.darks)
	local h=self:mine()
	if h then
		-- He stands there in all of it.
		self.route,self.him=nil,"Lit"
		h.muffled=true
		self:stand(h,true,true)
		self:mode(h,"Lurk")
		ctx.trace("Knife","Stood in the light")
	end
	ctx.night.wheel:thrown(p)
end

-- The engine --------------------------------------------------------------------------------------
local function friend(self)
	local p=hand(self,HOLD)
	return if p and p~=hand(self,ID) then p else nil
end
local function flip(self,now)
	self.dark=not self.dark
	self.from=self.till
	if now-self.from>1 then self.from=now end
	local long=self.swing
	if self.dark then
		self.darks+=1
		if self.brief then long*=SHORT end
		self.normal=self.from+long*(1-BRIGHT)
		self.till=if friend(self) then self.from+LEANED else self.normal
	else
		self.short+=1
		self.brief=self.short>=self.nextShort
		if self.brief then self.short,self.nextShort=0,self.roll(3,4) end
		if self.brief then long*=SHORT end
		self.till=self.from+long*BRIGHT
	end
	say(self,if self.dark then "Dark" else "Bright",self.from,self.till)
	self:bar()
	local h=self:mine()
	if h then self:beat(h) end
end

-- Him -------------------------------------------------------------------------------------------------
local function up(p)
	return p and p.connected and p.life=="Up" and not p.rejoining and p.root and p.root.Parent
end
local function flat(v) return V(v.X,0,v.Z) end
local function apart(a,b) return flat(a-b).Magnitude end
local function hunter(self)
	local h=self.ctx.hunter
	return if self.ctx.allowHunter~=false and type(h)=="table" and h.nav and h.beats and h.director and h.physics and h.senses and h.keep then h else nil
end
function Knife:mine()
	local h=hunter(self)
	return if h and h.held and self.spec and h.held.spec==self.spec and h.position then h else nil
end
function Knife:stand(h,tall,done)
	local now=self.ctx.now
	local takes=if tall then RISE else DROP
	-- In the dark nobody has seen him do it.
	if done then h.stance={tall=tall,at=now-takes-1,done=now-1,still=now-1}
	else h.stance={tall=tall,at=now,done=now+takes,still=now+takes} end
	h.nextPose=0
end
function Knife:mode(h,name)
	if h.mode==name then return end
	h.mode,h.since,h.nextPose=name,self.ctx.now,0
end

-- Who has a hand on something that he can hear. The wheel is the louder of the two.
local function whose(self)
	local p=friend(self) or hand(self,ID)
	return if up(p) then p else nil
end
-- How near anybody is to a place.
local function company(self,at)
	local best,range=nil,math.huge
	for slot=1,4 do
		local p=self.ctx.crew[slot]
		if not up(p) or math.abs(p.root.Position.Y-at.Y)>7 then continue end
		local d=apart(p.root.Position,at)
		if d<range then best,range=p,d end
	end
	return best,range
end
local function lit(self,at)
	for slot=1,4 do
		local p=self.ctx.crew[slot]
		if not up(p) then continue end
		local d=at+UP*2-p.root.Position-UP*1.5
		if p.lamp and d.Magnitude<60 and (p.aim or p.root.CFrame.LookVector):Dot(d.Unit)>.80 then return true end
	end
	return false
end

-- He is always called as it catches. If he is in the room already he stays where he is. If
-- not he is outside one of the ways in before the first light, and nobody sees him come.
local function atEntrance(position)
	-- The west sill lies just outside the room. Keep his actual footing if
	-- somebody can see him there, then take the same dark steps in.
	for _,at in WAYS do
		if (position-at).Magnitude<3 then return true end
	end
	return false
end

local function fetch(self,h)
	local ctx,now=self.ctx,self.ctx.now
	if now<self.nextTake then return end
	self.nextTake=now+.2
	-- Somebody has died a moment ago. Here he only stands about, and that is what this is for.
	local trip=ctx.afterKill
	if trip and trip.act==2 and ctx.real>=trip.quietUntil+GRIEF then trip.untilAt=min(trip.untilAt,ctx.real) end
	if h.script or h.held or ctx.finaleDark or h:busy() or h.vigil and not h.vigil.done or h.director:away() or h.physics.global then return end
	local memory=h.senses.memory
	if memory and memory.slot and now-memory.at<3 then return end
	local from
	if h.position and (atEntrance(h.position) or ctx.roomAt(h.position)==ROOM and math.abs(h.position.Y-HIGH)<1) then
		from=h.position
	else
		if h.position and h.director:observed(h.position) and apart(h.position,AT)<70 then return end
		for pass=1,2 do
			for _,at in WAYS do
				local _,range=company(self,at)
				if range<14 or lit(self,at) or pass==1 and h.director:observed(at) then continue end
				from=h.physics:support(at)
				if from then break end
			end
			if from then break end
		end
		if not from then return end
	end
	h.beats:finish("Held")
	h.beats.over,h.beats.call,h.beats.quiet=nil,nil,nil
	h.director.summoned,h.director.duct=nil,nil
	self.spec={heard=function(...) self:heard(...) end,touched=function(p) self:touched(p) end}
	if not h:keep("Prowl",from,Rules.direction(AT-from,-Vector3.zAxis),self.spec) then self.spec=nil return end
	h.muffled,h.hushUntil=false,nil
	h.beats.restUntil=max(h.beats.restUntil or 0,now+60)
	h.senses.keen=0
	self.him,self.route,self.rounds,self.ear,self.prey="Come",nil,0,nil,nil
	self:stand(h,false,true)
	ctx.trace("Knife",("He is here / %.0f studs"):format(apart(from,AT)))
	if self.dark then self:beat(h) else self:halt(h) end
end

-- Back to whatever he is by himself. gone is seconds that he is not in the building.
function Knife:release(gone)
	local h=self:mine()
	self.spec,self.him,self.route,self.ear,self.prey=nil,nil,nil,nil,nil
	if not h then return end
	h.muffled,h.hushUntil=false,nil
	h.held=nil
	if gone then
		h.beats:gone(gone)
		h.director:rest(Rules.Finished)
		return
	end
	h:loose()
	h.director.warnAfter=max(h.director.warnAfter,self.ctx.now+1.2)
end

-- Where he stands beside somebody: down at their head, behind them and to one side.
local function seat(self,h,p)
	local at=p.root.Position
	local back=-Rules.direction(p.root.CFrame.LookVector,Vector3.zAxis)
	local best,score
	for _,turn in {35,-35,65,-65,95,-95,125,-125} do
		local way=A(0,math.rad(turn),0):VectorToWorldSpace(back)
		local to=h.physics:support(V(at.X,h.position.Y,at.Z)+way*NEAR)
		if not to or math.abs(to.Y-h.position.Y)>1 or not h.physics:fitted(to) then continue end
		local worth=apart(to,h.position)+math.abs(turn)*.03
		if not score or worth<score then best,score=to,worth end
	end
	return best
end
-- Somewhere else on a ring round a place, that he can walk to in one go.
local function ring(self,h,middle,near,far)
	local best,score
	-- With somebody right beside him it is enough that he goes away from them.
	local _,beside=company(self,h.position)
	local least=min(near-.5,beside+3)
	for i=0,15 do
		for _,r in {near,(near+far)*.5,far} do
			local a=i*pi/8
			local to=h.physics:support(V(middle.X+math.sin(a)*r,h.position.Y,middle.Z+math.cos(a)*r))
			if not to or self.ctx.roomAt(to)~=ROOM or not h.physics:fitted(to) then continue end
			local walk=apart(to,h.position)
			if walk<3 or walk>STRIDE then continue end
			local _,range=company(self,to)
			if range<least or not h.physics:corridor(h.position,to,"All") then continue end
			local worth=walk+self.roll(0,40)*.1
			if not score or worth>score then best,score=to,worth end
		end
	end
	return best
end
-- As much of the way as he does in one dark, and no nearer to anybody than that.
local function part(self,h,to,keep,whom)
	local points=h.nav:path(h.position,to,"All")
	if not points then return nil,0 end
	local route,left,at={},STRIDE,h.position
	for _,point in points do
		local d=flat(point-at)
		local long=(point-at).Magnitude
		if long<.05 then continue end
		local n=max(1,math.ceil(long/.5))
		for i=1,n do
			local on=at:Lerp(point,i/n)
			for slot=1,4 do
				local p=self.ctx.crew[slot]
				if not up(p) or math.abs(p.root.Position.Y-on.Y)>7 then continue end
				local least=if p==whom then NEAR-.4 else keep
				local gap=apart(p.root.Position,on)
				-- He may go away from somebody who has come too near.
				if gap<least and gap<apart(p.root.Position,at)-.01 then return route,STRIDE-left end
			end
			if left<long/n then return route,STRIDE-left end
			left-=long/n
			if d.Magnitude>0 then
				if i==n or i%2==0 then table.insert(route,on) end
			end
		end
		at=point
	end
	return route,STRIDE-left
end

-- It is dark again, or it is light. This is where he makes up his mind.
function Knife:beat(h)
	local ctx=self.ctx
	if self.him=="Take" or self.him=="Lit" then return end
	if not self.dark then self:halt(h) return end
	local long=self.till-self.from
	if self.him=="Ear" then
		if not self.ear.heard then
			-- This is the one that he listens in.
			self.ear.heard=ctx.now+DEAF
			ctx.emit("KnifeEar",h.position,tostring(self.ear.p.slot))
			return
		end
		self.him,self.rounds,self.ear="Round",AWAY,nil
		ctx.trace("Knife","Goes round")
	end
	-- Too short to get anywhere, and up again.
	local span=long-RISE-.12
	if span<.35 then return end
	local route,length
	local call=self.call
	if call and self.darks>call.till then self.call,call=nil,nil end
	if self.him=="Round" then
		self.rounds-=1
		if self.rounds<=0 then self.him="Come" end
		local to=ring(self,h,AT,13,22) or ring(self,h,AT,KEEP,16)
		if to then route,length={to},apart(to,h.position) end
	else
		local p=whose(self)
		local keep=if self.sure then SURE else KEEP
		local near=self.darks>=FIFTH and p~=nil and not call
		if near then
			local to=seat(self,h,p)
			if to then
				route,length=part(self,h,to,KEEP*.5,p)
				if route and #route>0 and apart(route[#route],p.root.Position)<=EAR or apart(h.position,p.root.Position)<=EAR then
					self.him,self.ear="Ear",{p=p}
					if apart(h.position,p.root.Position)<=EAR then route=nil end
				end
			end
		else
			local point=if call then call.point elseif p then p.root.Position else AT-V(0,0,4)
			local floor=h.physics:support(V(point.X,HIGH,point.Z))
			if floor and h.physics:fitted(floor) then route,length=part(self,h,floor,keep)
			else
				floor=h.physics:support(V(point.X,HIGH,point.Z)+Rules.direction(h.position-point,-Vector3.zAxis)*3)
				if floor then route,length=part(self,h,floor,keep) end
			end
		end
		if self.him=="Come" and (length or 0)<2 then
			-- As near as he will come for now. He is somewhere else all the same.
			local to=ring(self,h,if p then p.root.Position else AT,keep+.5,keep+6)
			if to then route,length={to},apart(to,h.position) end
		end
	end
	if not route or #route==0 then return end
	self.route,self.leg,self.pace=route,1,math.clamp((length or STRIDE)/span,5,PACE)
	self:stand(h,false,true)
	self:mode(h,"Prowl")
end
-- The light finds him where he is.
function Knife:halt(h)
	self.route=nil
	if h.stance.tall~=true then self:stand(h,true,true)
	elseif self.ctx.now<h.stance.done then self:stand(h,true,true) end
	self:mode(h,if self.him=="Ear" then "Listen" else "Lurk")
end

local function walk(self,h,dt)
	local route=self.route
	local to=route and route[self.leg]
	if not to then return end
	local d=to-h.position
	local far=self.pace*dt
	-- Somebody has got into his way. He does not walk into them.
	local p,range=company(self,h.position+(if d.Magnitude>.01 then d.Unit*min(1.2,d.Magnitude) else Vector3.zero))
	if p and range<(if self.ear and self.ear.p==p then NEAR-.5 else 3.2) and apart(p.root.Position,to)<apart(p.root.Position,h.position) then
		self.route=nil
		self:stand(h,true)
		self:mode(h,if self.him=="Ear" then "Listen" else "Lurk")
		return
	end
	if d.Magnitude<=far then
		h.position=to
		self.leg+=1
		if not route[self.leg] then
			self.route=nil
			self:stand(h,true)
			self:mode(h,if self.him=="Ear" then "Listen" else "Lurk")
		end
	else h.position+=d.Unit*far end
	h.facing=Rules.turn(h.facing,Rules.direction(d,h.facing),math.rad(620)*dt)
	h:tap(self.pace)
end

function Knife:catch(h,p,cause)
	if self.him=="Take" or not h.senses:eligible(p) then return end
	self.him,self.prey,self.route="Take",{p=p,cause=cause,at=self.ctx.now},nil
end
-- He has heard somebody run. That is not a thing that he does by eights.
local function hunt(self,h,p)
	self.ctx.trace("Knife","After "..p.slot)
	local point=p.root.Position
	self:release()
	if h.held then h.held=nil end
	self.nextTake=self.ctx.now+9
	if h.position then h:listen(.6,point) end
end

-- What he hears. In the bright there is only the engine.
function Knife:heard(kind,strength,point,p,why)
	local h=self:mine()
	if not h or not self.dark or self.him=="Take" or self.him=="Lit" then return end
	if p and not up(p) then return end
	if p and (kind=="Step" and (strength>=RAN or p.sprint and strength>30)) then hunt(self,h,p) return end
	local ear=self.ear
	if p and self.him=="Ear" and ear.heard and self.ctx.now>=ear.heard and not self.route
		and apart(p.root.Position,h.position)<=EAR+1 then
		-- The lost set and a can were not thrown and not breathed.
		self:catch(h,p,if why=="SetOpened" or why=="Kicked" then why else CAUSE[kind] or "Breathed")
		return
	end
	if kind=="Breath" or self.him=="Ear" or self.him=="Round" then return end
	if not p then
		if kind=="Haul" then
			-- Whose hand that is, is plain enough. It does not bring him sooner. It brings him nearer.
			local q=hand(self,ID)
			if up(q) and (point-AT).Magnitude<3 then self.sure=true end
			return
		end
		if not LURE[kind] then return end
		if self.ctx.roomAt(point)~=ROOM then
			-- Something fell a long way off. That is the better idea.
			self.ctx.trace("Knife","Lured / "..kind)
			local offer={kind="Noise",point=point,strength=40,distance=(h.position-point).Magnitude,at=self.ctx.now,
				id="Decoy/0",emitter="Decoy/Knife",ear=h.position,loud=66,pulse=true}
			self:release()
			self.nextTake=self.ctx.now+16
			if h.senses then h.senses:offer(offer) end
			return
		end
	elseif strength<TOLD then return end
	self.call={point=point,till=self.darks+1}
end
-- They have walked into him.
function Knife:touched(p)
	local h=self:mine()
	local now=self.ctx.now
	if not h or not up(p) or now<(self.feltAt or 0) or self.him=="Take" or self.him=="Lit" then return end
	if not self.dark and self.him~="Ear" then return end
	-- Once is enough to know who it is that one stands next to.
	self.feltAt=now+7
	if self.darks>=FIFTH and (p.speed or 0)>0 and (p.going or 0)>2 then self:catch(h,p,"Touched") return end
	self.ctx.emit("CrawlerHiss",h.position)
	self.ctx.trace("Knife","Walked into / "..p.slot)
	if self.him~="Ear" then self.him,self.rounds="Round",2 end
end

local function him(self,dt)
	local h=hunter(self)
	if not h then return end
	local mine=self:mine()
	if not mine then
		if self.spec then
			-- Somebody else has him now, or he has somebody.
			self.spec,self.him,self.route,self.ear=nil,nil,nil,nil
			self.nextTake=self.ctx.now+6
		end
		if self.phase=="Armed" then fetch(self,h) end
		return
	end
	local now=self.ctx.now
	if self.him=="Lit" then
		if now>=self.thrownAt+LIT then
			self.ctx.emit("KnifeGone",h.position)
			self:release(self.roll(GONE_FROM*10,GONE_TO*10)/10)
		end
		return
	elseif self.him=="Take" then
		local prey=self.prey
		local p=prey.p
		if not up(p) or not h.senses:eligible(p) then self.him,self.rounds,self.ear,self.prey="Round",AWAY,nil,nil return end
		local d=flat(p.root.Position-h.position)
		h.facing=Rules.direction(d,h.facing)
		if d.Magnitude>2.5 and now<prey.at+GRASP then
			h.position+=d.Unit*min(d.Magnitude-2.4,Rules.Rush*dt)
			h.nextPose=0
			return
		end
		self.spec,self.him,self.ear,self.prey=nil,nil,nil,nil
		h.muffled,h.hushUntil=false,nil
		self.nextTake=now+6
		if h.beats:seize(p,prey.cause) then self.ctx.trace("Knife","Took "..p.slot.." / "..prey.cause) return end
		h.held=nil
		h:loose()
		return
	end
	if self.route and self.dark then walk(self,h,dt) end
	local ear=self.ear
	if ear and not up(ear.p) then self.him,self.rounds,self.ear="Round",1,nil ear=nil end
	if self.route then return end
	-- An ear for whatever it is that he stands there for.
	local whom=if ear then ear.p else whose(self)
	local at=if self.call then self.call.point elseif whom then whom.root.Position+UP*1.5 else AT
	h.held.ear,h.held.earUntil=at,now+1
	h.facing=Rules.turn(h.facing,Rules.direction(at-h.position,h.facing),math.rad(if ear then 170 else 90)*dt)
	if ear and self.dark and ear.heard and apart(ear.p.root.Position,h.position)>EAR+4 then self.him,self.rounds,self.ear="Round",1,nil end
end

function Knife:tick(dt)
	if self.phase=="Off" then return end
	local ctx=self.ctx
	local now=ctx.now
	if self.phase=="In" then
		if self.spec then him(self,dt) end
		return
	end
	if self.act~=2 then return end
	local standing=ctx.standing()
	if standing>0 then self.left-=dt end
	local spent=FALLS-self.left
	if not self.loud and spent>=LOUD then
		self.loud=true
		self.model:SetAttribute("Power",POWER)
	end
	-- One of two can lean on the wheel. Somebody alone has only the one pair of hands.
	if standing>=2 and not ctx.handles[HOLD] then
		local part_=grip(self,HOLD,RIM)
		ctx.haul:add(HOLD,{solver="Slide",part=part_,catch=false,hands=1,at=0,seconds=600,hurried=600,ends=false,label="Hold the wheel",room=ROOM,
			why=function() return "this keeps it dark: somebody else pulls the switch",ID end,
			can=function(p) return self.phase=="Armed" and p.life=="Up" end,
			onMove=function(row) row.loud,row.sound=0,nil end})
	elseif standing<2 and ctx.handles[HOLD] and not hand(self,HOLD) then ungrip(self,HOLD) end
	local held=friend(self)~=nil
	if held~=self.held then
		self.held=held
		ctx.night.wheel:drag(held)
	end
	if self.dark then
		-- It is as long as the hand on the wheel makes it, from either side.
		local till=if held then self.from+LEANED else max(self.normal or self.till,min(self.till,now+.25))
		if till~=self.till then self.till=till say(self,"Dark",self.from,till) end
	end
	if now>=self.till-1e-6 then
		if self.left<=0 and not self.dark then self:throw(nil) return end
		flip(self,now)
	end
	self:bar()
	local row=self.row
	if row and not row.hands[1] and not row.done then rest(self,row.at) end
	him(self,dt)
	if now>=self.askAt then
		self.askAt=now+45
		ctx.night:progress()
	end
end

function Knife:snapshot()
	return {on=self.phase=="Armed" or nil}
end

return Knife
