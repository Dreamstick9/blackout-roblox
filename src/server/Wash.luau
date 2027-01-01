--!nonstrict
-- Act three, the errand in the middle. The rack pump is locked off and Hollis has the key.
-- It lies in the basin they washed at, and which one that was is on the glass, in soap,
-- under the steam. At the end of every shift they stood there with their backs to the
-- room, and the foreman stood behind them and counted them. He still comes.
--
--   Wipe1 to 4   the glass. Whose basin it was is dealt when a pane is begun: the first
--                is never Hollis's and the second always is, whoever has it
--   WashKey      in Hollis's basin, for as long as nobody has it, once the name can be read
--   PumpLock     on the handle of the rack pump. Only a chain that rattles without the key
--
-- He is really in the room. He comes in from the shut end of the passage, on his hands,
-- while a rag goes over Hollis's glass and nobody looks at the door, and gets up behind
-- them. Four phases:
--   Come     on his way. Whoever looks at the doorway from the passage keeps him in the dark
--            outside it. Whoever looks at it from inside sees him come in, after a moment
--   Count    he stands there, and stands still for as long as somebody watches him in the
--            glass. When he has watched them long enough himself he goes. With nobody
--            watching he comes nearer, three steps, and then he puts his ear to them
--   Ear      whoever has it must not be heard for as long as it takes. Held breath is safe
--            and so is breath let out inside his own. After it he goes
--   Leave    out as he came, and to be heard doing it
-- Running is what it always was. Turning round, winding, a gasp and a second thing in a
-- hurry are the ear. Nothing in here is ever worse than that, and none of it is needed for
-- the key: if he cannot come, there is simply nobody there.
--
-- It keeps no fact. The pump is not there yet for as long as locks() says so.
-- ctx.lane(point) is where a point in here is to an ear outside.
--
-- Cues: WashCome. WashSeen(n) somebody has seen him, and there are n of them. WashStep.
-- WashEar(slot). WashLeave. WashRattle. KeyFound(slot). PumpFree.
local Place=require(game:GetService("ReplicatedStorage").Blackout.WashPlace)
local Shell=require(script.Parent.WashShell)
local Rules=require(script.Parent.HunterRules)
local Wash={}
Wash.__index=Wash
local V,C=Vector3.new,CFrame.new
local UP=Vector3.yAxis
local max,min=math.max,math.min
local HIGH=Place.Floor+Place.Height

-- Seconds with a quiet hand and with one in a hurry.
local WIPE,HASTY=4.5,2
local FEEL,GRAB=4,1.6
local OFF,YANK=.9,.6
local RATTLE=18
-- Where he waits for the rag, and the way in from there. All of it is on his hands.
local START=V(39.5,HIGH,-21.8)
local WAY={V(40.4,HIGH,-30.2),V(45,HIGH,-30.7)}
-- And when he goes: back the way he came, as far as the shutter.
local OUT=V(38.4,HIGH,6)
local CRAWL,CREEP=11,7
-- At this X he is still outside, and nobody in the room has seen anything of him.
local SILL=41.2
local RISE,HALT,DROP=.95,.25,.7
-- The rule. Studs from the glass and degrees from square on to it. Between the two angles
-- nothing happens.
local FACING,TURNED,SLOW=60,100,.35
local COUNT,EACH=7,1.1
-- Even with four, a sidelong glance must not pin him here for the rest of the night.
local MAX_COUNT=25
local LAPSE,PACE,STRIDE=.8,.9,.8
local STEPS=3
-- Until somebody has seen him he waits for it, as long as this.
local BLIND=5
-- Nobody goes home without having had him behind them. The glass is wiped once, in a few
-- seconds, so he only leaves this much less than the usual wait after whatever came before.
local SPARE=19
-- And this much after somebody was taken, once it is quiet again.
local GRIEF=8
local NEAR,ASKEW=4.1,math.rad(28)
local DEAF,LISTEN,FAIR=.9,3.6,2.4
local EARS=2
local INHALE,KEEN=.6,2
local RUN,GRASP=.35,.35
-- Seconds of the way to the first word, and how long nobody hears him breathe.
local HUSH=3.3
local AWAY_FROM,AWAY_TO=14,20
-- How long he waits outside for somebody to stop looking at the door. If they only have it
-- in the glass he comes in all the same after a while, and they see him do it.
local PATIENCE,GLIMPSE=22,.55
-- A friend who stands in the room and looks after the door has it for this long. Then he
-- comes in past them. Nobody is to be without him because somebody was careful.
local STARE=1.2
-- The room has been empty this long before anything in it is different.
local EMPTY,QUIET=6,5
local CAUSE={Breath="Breathed",Gasp="Gasped",Wind="Wound",Ask="Asked",Impact="Threw",Haul="Worked",Step="Walked",Hide="Hid"}
local LURE={Impact=true,Decoy=true,Machine=true,Bang=true,Wheel=true}
local OTHERS={"Dee","Reyes","Pike"}
Wash.Start,Wash.Count,Wash.Each,Wash.Fair,Wash.Deaf,Wash.Listen,Wash.Near=START,COUNT,EACH,FAIR,DEAF,LISTEN,NEAR

local function up(p)
	return p and p.connected and p.life=="Up" and not p.rejoining and p.root and p.root.Parent
end
local function flat(v) return V(v.X,0,v.Z) end
local function eye(p) return p.root.Position+UP*(if p.crouch then .75 else 1.48) end

local function grip(self,id,cf,room,style)
	local ctx=self.ctx
	local p=Instance.new("Part")
	p.Name=id
	p.Size,p.Transparency=V(.36,.36,.36),1
	p.CFrame=cf
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	p:SetAttribute("Room",room)
	p:SetAttribute("Style",style)
	if style=="Cloth" then p:SetAttribute("MirrorEye",Place.frame(cf.Z,id=="WashKey")) end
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

function Wash.new(ctx)
	local self=setmetatable({ctx=ctx,act=0,names={},done={},wiped={0,0,0,0},visits=0},Wash)
	self.model=Shell.open(ctx.world,Shell.build(Place),Place)
	ctx.lane=Place.lane
	return self
end
-- Night calls it when this keeps failing. There is no lock without the room.
function Wash:stop()
	self.broken=true
	for i=1,4 do ungrip(self,"Wipe"..i) end
	ungrip(self,"WashKey")
	ungrip(self,"PumpLock")
	self:release()
	self.ctx.lane=nil
end

function Wash:locks()
	local ctx=self.ctx
	local night=ctx.night
	if self.broken or not night or night.act~=3 then return false end
	if self.act==3 and self.epoch==ctx.epoch and self.run==night.run then return not self.off end
	-- Asked by an act that is begun before this one, on the way back into the night.
	return not string.find(night.kept.Wash or "","off=1",1,true)
end

-- What is written down --------------------------------------------------------------------
local function bit(v) return if v then "1" else "0" end
function Wash:save()
	if self.act<3 then return "" end
	local done=""
	for i=1,4 do done..=bit(self.done[i]) end
	return ("first=%d;hollis=%d;done=%s;met=%s;key=%s;off=%s;palm=%s;more=%s"):format(self.first or 0,self.hollis or 0,
		done,bit(self.met),bit(self.key),bit(self.off),bit(self.palm),bit(self.spent))
end
local function recall(self)
	local kept={}
	for key,value in string.gmatch(self.ctx.night.kept.Wash or "","(%w+)=([^;]*)") do kept[key]=value end
	local function pane(n) n=tonumber(n) return if n and n>=1 and n<=4 and n%1==0 then n else nil end
	self.first,self.hollis=pane(kept.first),pane(kept.hollis)
	if self.hollis==self.first then self.hollis=nil end
	self.names,self.done,self.wiped={},{},{0,0,0,0}
	for i=1,4 do
		if string.sub(kept.done or "",i,i)=="1" and (i==self.first or i==self.hollis or self.first and self.hollis) then self.done[i],self.wiped[i]=true,1 end
	end
	self.met,self.key,self.off=kept.met=="1",kept.key=="1",kept.off=="1"
	self.palm,self.spent,self.more=kept.palm=="1",kept.more=="1",nil
end

-- The names -----------------------------------------------------------------------------
local function deal(self)
	local roll=self.ctx.night:dice(907)
	local pool=table.clone(OTHERS)
	self.names={}
	if self.first then self.names[self.first]=table.remove(pool,roll(1,3)) end
	if self.hollis then self.names[self.hollis]="Hollis" end
	for i=1,4 do
		if not self.names[i] and self.first and self.hollis then self.names[i]=table.remove(pool,roll(1,#pool)) end
	end
end
-- Somebody has begun a pane. That is when it is found out whose it was.
local function begun(self,i)
	if self.names[i] then return end
	if not self.first then self.first=i elseif not self.hollis then self.hollis=i self:bring() end
	deal(self)
	self.ctx.dirty=true
end

-- The hands ------------------------------------------------------------------------------
local function piece(self,name) return self.model:FindFirstChild(name) end
local function rest(self,i)
	-- Wrung out and left on the rim, where it is in nobody's face.
	local pane=Place.Panes[i]
	local rag=piece(self,"Wipe"..i)
	if rag then rag:PivotTo(C(Place.Glass-1.55,Place.Floor+3.13,pane.at.Z+.86)*CFrame.Angles(-math.pi*.5,.4,0)) end
end
local function wipe(self,i)
	local ctx=self.ctx
	local id="Wipe"..i
	local model=piece(self,id)
	local part=grip(self,id,model:GetAttribute("Handle"),"","Cloth")
	ctx.haul:add(id,{solver="Slide",part=part,catch=false,hands=1,at=0,seconds=WIPE,hurried=HASTY,label="Wipe the glass",room="",
		onMove=function(row)
			begun(self,i)
			self.wiped[i]=row.at
			-- That is what a hurry buys: they see him come in.
			if i==self.hollis and row.state.hurry>.5 then self.rushed=true end
		end,
		onDone=function(_,p)
			begun(self,i)
			self.done[i],self.wiped[i]=true,1
			ungrip(self,id)
			rest(self,i)
			ctx.night:progress()
			ctx.checkpoint:mark(ctx.night:keep())
			self:drown()
			ctx.dirty=true
		end})
end

-- Under the water, in front of Hollis's name.
function Wash:drown()
	local ctx=self.ctx
	local model=piece(self,"WashKey")
	if not model then return end
	if self.hollis then
		-- It has been in the one basin all along, and nobody could see which.
		local was=self.basin or 2
		if was~=self.hollis then
			local by=V(0,0,Place.Panes[self.hollis].at.Z-Place.Panes[was].at.Z)
			model:SetAttribute("Home",model:GetAttribute("Home")+by)
			model:SetAttribute("Handle",model:GetAttribute("Handle")+by)
			self.basin=self.hollis
		end
		model:PivotTo(model:GetAttribute("Home"))
	end
	local there=self.act==3 and self.hollis and self.done[self.hollis] and not self.key
	if not there then ungrip(self,"WashKey") return end
	if ctx.handles.WashKey then return end
	local part=grip(self,"WashKey",model:GetAttribute("Handle"),"","Cloth")
	local at=part.CFrame.Position
	ctx.haul:add("WashKey",{solver="Slide",part=part,catch=false,hands=1,at=0,seconds=FEEL,hurried=GRAB,label="Feel in the water",room="",
		onDone=function(_,p)
			self.key=true
			ungrip(self,"WashKey")
			model:PivotTo(C(0,-400,0))
			ctx.night:progress()
			ctx.checkpoint:mark(ctx.night:keep())
			ctx.emit("KeyFound",at,tostring(p and p.slot or 0))
			ctx.trace("Wash","Key / "..tostring(p and p.slot))
			self:chain()
			ctx.dirty=true
		end})
end

-- How far it goes is written on the steel, so a lock with a key in it is another handle.
function Wash:chain()
	local ctx=self.ctx
	local model=piece(self,"PumpLock")
	if not model then return end
	ungrip(self,"PumpLock")
	if self.off then model:PivotTo(model:GetAttribute("Down")) return end
	model:PivotTo(model:GetAttribute("Home"))
	if self.act~=3 then return end
	self.travel=self.travel or model:GetAttribute("Travel")
	model:SetAttribute("Travel",if self.key then self.travel else .06)
	local part=grip(self,"PumpLock",model:GetAttribute("Handle"),"L02","Chain")
	local at=part.CFrame.Position
	if not self.key then
		ctx.haul:add("PumpLock",{solver="Slide",part=part,catch=false,hands=1,stroke=true,ends=false,seconds=.5,hurried=.3,
			label="Hollis has the key",room="L02",
			why=function() return "it is locked: find the key of Hollis",if ctx.handles.WashKey then "WashKey" else nil,true end,
			onMove=function(row) row.loud,row.sound=0,nil end,
			onEvent=function(_,name)
				if name~="stroke" then return end
				ctx.noise(at,RATTLE,"Haul",nil,"PumpLock")
				ctx.emit("WashRattle",at)
			end})
		return
	end
	ctx.haul:add("PumpLock",{solver="Slide",part=part,catch=false,hands=1,at=0,seconds=OFF,hurried=YANK,label="Take the lock off",room="L02",
		onDone=function(_,p)
			self.off=true
			self:chain()
			ctx.night:progress()
			ctx.checkpoint:mark(ctx.night:keep())
			ctx.emit("PumpFree",at)
			ctx.trace("Wash","Pump free / "..tostring(p and p.slot))
			ctx.jobs:rearrange()
			ctx.dirty=true
		end})
end

-- Beginning and going back --------------------------------------------------------------------
function Wash:stage(act)
	local ctx=self.ctx
	if self.epoch==ctx.epoch and self.act==act and self.run==ctx.night.run then return end
	if self.phase then self:release() end
	if self.epoch~=ctx.epoch then self.visits,self.emptyAt,self.after=0,nil,nil end
	self.epoch,self.act,self.run=ctx.epoch,act,ctx.night.run
	for i=1,4 do ungrip(self,"Wipe"..i) end
	ungrip(self,"WashKey")
	recall(self)
	deal(self)
	self.nextLook,self.nextAsk,self.nextSmall=0,0,0
	self.slipped,self.darkSince=nil,nil
	self.asked,self.rushed,self.called=self.hollis~=nil and not self.met,nil,nil
	self.roll=ctx.night:dice(911+(ctx.epoch or 0)*17)
	self.open=act>=3
	Shell.leaf(self.model,self.open)
	Shell.gate(ctx,self.open)
	for i=1,4 do
		local model=piece(self,"Wipe"..i)
		if self.done[i] then rest(self,i) else model:PivotTo(model:GetAttribute("Home")) end
		if act==3 and not self.done[i] then wipe(self,i) end
	end
	self:drown()
	if self.key or act>3 then piece(self,"WashKey"):PivotTo(C(0,-400,0)) end
	if act>3 then self.off=true end
	self:chain()
	ctx.dirty=true
end

-- Him ------------------------------------------------------------------------------------
local function hunter(self)
	local h=self.ctx.hunter
	return if self.ctx.allowHunter~=false and type(h)=="table" and h.nav and h.beats and h.director and h.physics then h else nil
end
local function mine(self)
	local h=hunter(self)
	return if h and h.held and h.held.spec==self.spec and h.position then h else nil
end
local function people(self)
	local list={}
	for slot=1,4 do
		local p=self.ctx.crew[slot]
		if up(p) and Place.inside(p.root.Position) then table.insert(list,p) end
	end
	return list
end
local function leaning(p)
	local hold=p.hold
	return hold and hold.kind=="Haul" and hold.part:GetAttribute("MirrorEye")
end
local function atGlass(p)
	return leaning(p) or Place.Glass-p.root.Position.X<=Place.Near and Place.facing(p.root.CFrame.LookVector)<=TURNED
end

-- Whoever has the doorway in front of them, straight or in a clear pane.
local DOORWAY={V(43.4,HIGH+2,Place.Middle),V(43.4,HIGH+2,Place.Middle-1.3),V(43.4,HIGH+2,Place.Middle+1.3)}
function Wash:watched(h)
	local glass,within
	for slot=1,4 do
		local p=self.ctx.crew[slot]
		if not up(p) then continue end
		local from,look=eye(p),p.root.CFrame.LookVector
		local d=DOORWAY[1]-from
		if math.abs(d.Y)<9 and d.Magnitude<(if p.lamp then self.ctx.rules.Beam.Range else 30) and flat(d).Magnitude>.1
			and Rules.direction(look,flat(d).Unit):Dot(flat(d).Unit)>.45 and h.physics:sight(from,DOORWAY[1]) then
			if not Place.inside(p.root.Position) then return "Straight" end
			within="Inside"
		end
		if Place.inside(p.root.Position) then
			for _,at in DOORWAY do if Place.sees(from,look,at,self.wiped) then glass="Glass" break end end
		end
	end
	return within or glass
end

local function beside(at)
	return math.abs(at.X-Place.Door.lane.X)<4 and at.Z>-62 and at.Z<9 and math.abs(at.Y-HIGH)<1.2
end
-- Whether anybody has that before them, or could have it with half a turn of the head. In the
-- passage one can see from end to end, and somebody with their back to it sees none of it.
local function before(self,h,point)
	for _,p in self.ctx.crew do
		if not (p.connected and p.life~="Dead" and p.root and p.root.Parent) then continue end
		local eyes=p.root.Position+UP*1.5
		local d=point-eyes
		if p.life=="Up" and d.Magnitude>16 and Rules.direction(p.root.CFrame.LookVector,d.Unit):Dot(d.Unit)<-.1 then continue end
		if h.physics:sight(eyes,point) or h.physics:sight(eyes,point+UP*1.3) then return true end
	end
	return false
end
-- What keeps him from being fetched just now, if anything. Nobody has to see him go or come.
local function kept(self,h)
	local ctx=self.ctx
	if h.script or h.held or ctx.finaleDark then return "Held" end
	if h:busy() or h.vigil and not h.vigil.done then return "Busy" end
	if h.physics.global then return "Lamps" end
	-- He has just had somebody. A little of the quiet after that is theirs.
	local trip=ctx.afterKill
	if trip and trip.act==ctx.night.act and ctx.real<trip.quietUntil+GRIEF then return "After a kill" end
	local memory=h.senses and h.senses.memory
	-- What he heard from in here is what brings him.
	local heard=memory and memory.slot and h.position and ctx.crew[memory.slot]
	if heard and not (up(heard) and Place.inside(heard.root.Position)) then return "Heard "..memory.slot end
	-- One that is about in the passage already comes from where he is, whoever sees him.
	if h.position and beside(h.position) then return nil end
	if h.position and before(self,h,h.position) then return "Seen" end
	return if before(self,h,START) then "The passage" else nil
end

local function stand(self,h,tall)
	local now=self.ctx.now
	local at=now+(if tall then HALT else 0)
	h.stance={tall=tall,at=at,done=at+(if tall then RISE else DROP),still=at+(if tall then RISE else DROP)}
	h.held.spec.upright=tall or nil
	h.nextPose=0
end
local function enter(self,phase)
	if self.phase=="Ear" and phase~="Ear" then
		local h=self.ctx.hunter
		if h and h.senses then h.senses.keen=0 end
	end
	self.phase,self.at=phase,self.ctx.now
	self.ctx.dirty=true
end
local function mode(self,h,name)
	if h.mode==name then return end
	h.mode,h.since,h.nextPose=name,self.ctx.now,0
end

-- The stroke on Hollis's glass has begun. From here on he may come, once a night. For a few
-- seconds from called on the dealer begins nothing as big in another room.
function Wash:bring() self.asked,self.called=true,self.ctx.now end

-- Up and about like any other night. Whoever is standing beside him has time to be quiet.
local function loosen(self,h)
	h:loose()
	-- The quiet after a death is not over because he has been in here.
	local trip=self.ctx.afterKill
	if self.rest and trip then trip.untilAt=max(trip.untilAt,self.rest) end
	h.director.warnAfter=max(h.director.warnAfter,h.ctx.now+FAIR+.2)
end

local function take(self,h)
	local ctx=self.ctx
	h.beats:finish("Held")
	h.beats.over,h.beats.call=nil,nil
	h.director.summoned=nil
	self.spec={heard=function(...) self:heard(...) end,touched=function(p) self:touched(p) end}
	local from=if h.position and beside(h.position) then h.position else START
	local trip=ctx.afterKill
	self.rest=if trip and trip.act==3 and ctx.real<trip.quietUntil+30 then trip.untilAt else nil
	if not h:keep("Prowl",from,Rules.direction(WAY[1]-from,Vector3.zAxis),self.spec) then self.spec=nil return end
	-- He comes without a sound, and does not breathe.
	h.muffled=true
	h:hush(60)
	-- What he says in doorways he does not say in here.
	h.beats.restUntil=max(h.beats.restUntil or 0,ctx.now+45)
	-- They may reach across from the previous basin, or another hand may finish it.
	self.path={WAY[1],WAY[2],Place.Marks[self.hollis]}
	self.leg,self.went,self.waited=1,0,0
	self.seenAt,self.counted,self.steps,self.ears=nil,0,0,0
	self.lapse,self.turn,self.dash,self.strode,self.calm,self.gone=nil,{},{},{},0,0
	self.faced={}
	self.where,self.who,self.stride,self.turnTo=nil,nil,nil,nil
	self.hasty,self.spared="Wipe"..self.hollis,0
	enter(self,"Come")
	ctx.emit("WashCome",Place.Door.at)
	ctx.trace("Wash","Coming")
end

-- Off his held leash. gone is seconds that he is not in the building for.
function Wash:release(gone)
	local h=mine(self)
	self.spec=nil
	if self.phase then enter(self,nil) end
	self.ear,self.prey,self.follow=nil,nil,nil
	if not h then return end
	h.muffled,h.hushUntil=false,self.ctx.now
	h.held=nil
	if gone and not before(self,h,h.position) then h.beats:gone(gone) return end
	loosen(self,h)
	h:withdraw("Counted")
end

-- One stretch of floor. True at the end of it.
local function walk(self,h,to,speed,dt)
	local d=flat(to-h.position)
	local far=speed*dt
	if d.Magnitude<=far+.01 then h.position=V(to.X,h.position.Y,to.Z) return true end
	h.position+=d.Unit*far
	h.facing=Rules.turn(h.facing,d.Unit,math.rad(420)*dt)
	return false
end
-- Somebody standing where he wants to put his next hand.
local function blocked(self,h,to)
	local way=flat(to-h.position)
	if way.Magnitude<.1 then return nil end
	for slot=1,4 do
		local p=self.ctx.crew[slot]
		if not up(p) then continue end
		local d=flat(p.root.Position-h.position)
		if d.Magnitude<3.1 and way.Unit:Dot(d.Unit)>.4 and math.abs(p.root.Position.Y-h.position.Y)<5 then return p end
	end
	return nil
end

-- Behind whoever has Hollis's glass, a little to their right. But from there a friend at the next
-- pane has only the steam between the two in front of him. So it is the nearest place to that in
-- which the most of them have his face, and whoever called him always has all of it.
local FACE,HIGHER=1.46,6.6
local function spot(self,h)
	local clear=table.clone(self.wiped)
	clear[self.hollis]=1
	local eyes={}
	for _,p in people(self) do
		if not atGlass(p) then continue end
		local frame=leaning(p)
		local at=eye(p)
		-- As they have it when the hand comes off the glass. From further back it is less.
		if frame then at=V(min(at.X,frame.Position.X),at.Y,frame.Position.Z) clear[Place.pane(at.Z)]=1 end
		table.insert(eyes,{at=at,way=if frame then frame.LookVector else p.root.CFrame.LookVector})
	end
	local own,basin=Place.Marks[self.hollis],Place.Panes[self.hollis].at.Z
	-- And bent over that basin, for as long as somebody feels for the key in it.
	local over=Place.frame(basin,true).Position
	local function has(to)
		-- He leans towards whoever is nearest to him.
		local near
		for _,e in eyes do if not near or flat(e.at-to).Magnitude<flat(near-to).Magnitude then near=e.at end end
		local face=to+Rules.direction(near-to,Vector3.xAxis)*FACE+UP*HIGHER
		local all=if math.abs(to.Z-basin)<.99 then -.5 else 0
		for _,e in eyes do
			local n=0
			for _,side in {-.35,0,.35} do if Place.sees(e.at,e.way,face+V(0,0,side),clear) then n+=1 end end
			if n<3 and Place.pane(e.at.Z)==self.hollis and Place.facing(e.way)<=30 then n-=20 end
			all+=n
		end
		-- Between two of them he may lean either way.
		for _,e in eyes do
			if flat(e.at-to).Magnitude>flat(near-to).Magnitude+.3 then continue end
			local lean=to+Rules.direction(e.at-to,Vector3.xAxis)*FACE+UP*HIGHER
			for _,side in {-.35,0,.35} do if not Place.sees(over,Vector3.xAxis,lean+V(0,0,side),clear) then all-=20 break end end
		end
		return all
	end
	if #eyes<2 then return own end
	local best,most=own,has(own)
	for _,back in {0,1,2.1} do
		for k=0,28 do
			local z=own.Z+math.ceil(k/2)*(if k%2==1 then .5 else -.5)
			-- Never behind somebody else instead.
			if z<-36.1 or z>-25.4 or math.abs(z-basin)>3.1 then continue end
			local to=V(own.X-back,own.Y,z)
			local n=has(to)
			if n>most and h.physics:fitted(to) then best,most=to,n end
		end
	end
	return best
end

local phases={}
function phases.Come(self,h,dt,now)
	local to=self.path[self.leg]
	if not to then
		if now<h.stance.done then
			h.facing=Rules.turn(h.facing,Vector3.xAxis,math.rad(240)*dt)
			return
		end
		h.facing=Vector3.xAxis
		-- He is there. That is what is written down, whatever comes of it.
		self.met,self.asked=true,nil
		self.ctx.night.rate:great(self.ctx,3,"Wash")
		self.ctx.checkpoint:mark(self.ctx.night:keep())
		self.ctx.trace("Wash","Standing there")
		enter(self,"Count")
		return
	end
	local list=people(self)
	local there=false
	for _,p in list do if atGlass(p) then there=true end end
	self.calm=if there then 0 else self.calm+dt
	if h.position.X<SILL then
		-- Still in the dark. There is all the time in the world.
		if self.calm>2.5 or self.waited>PATIENCE then self:release(self.roll(6,10)) self.asked=true self.nextAsk=now+6 return end
		if self.went>5 then
			local how=self:watched(h)
			if how=="Straight" or how=="Inside" and self.waited<STARE or how=="Glass" and not self.rushed and self.waited<GLIMPSE then self.waited+=dt return end
		end
	end
	local blocker=blocked(self,h,to)
	if blocker then
		self.waited+=dt
		-- A reach from the back of the basin can occupy his mark. Once
		-- through the door he can stand just short of it in the same pane.
		if self.waited>4 or self.leg==#self.path and Place.inside(blocker.root.Position) then
			if h.position.X<SILL then self:release(self.roll(6,10)) self.asked=true self.nextAsk=now+8 return end
			self.path={h.position}
			self.leg=1
		end
		return
	end
	local was=h.position
	if walk(self,h,to,CRAWL,dt) then
		self.leg+=1
		if self.leg==3 then self.path[3]=spot(self,h) end
		if not self.path[self.leg] then
			mode(self,h,"Lurk")
			stand(self,h,true)
		end
	end
	self.went+=(h.position-was).Magnitude
end

-- Who can see him in the glass, who has turned round, and who is going.
local function look(self,h,p)
	local frame=leaning(p)
	-- Reaching across from the next basin can put the feet outside the
	-- viewing angle. While held, both eye and heading come from the glass.
	local from=if frame then frame.Position else eye(p)
	local way=if frame then frame.LookVector else p.root.CFrame.LookVector
	local angle=Place.facing(way)
	local near=Place.Glass-from.X<=Place.Near
	if near and angle<=FACING then
		for _,y in {7.2,5} do if Place.sees(from,way,h.position+UP*y,self.wiped) then return "Watch",angle end end
	end
	-- A hand on a pane or in a basin holds them to the work. That is not looking away.
	if frame or near and angle<=TURNED and (angle>FACING or p.hold~=nil) then return "Neutral",angle end
	return if angle>TURNED then "Turned" else "Away",angle
end

local function seat(self,h,p)
	-- Down beside their head, not behind it, on whichever side there is room.
	local at=p.root.Position
	local base=Rules.direction(h.position-at,-Vector3.xAxis)
	for _,side in {1,-1} do
		for _,turn in {ASKEW,ASKEW*.5} do
			local way=CFrame.Angles(0,(if base.X<0 then side else -side)*turn,0):VectorToWorldSpace(base)
			local to=V(at.X,h.position.Y,at.Z)+way*NEAR
			if Place.inside(to) and to.X>=45.9 and to.Z<=-25.2 and to.Z>=-36.4 and h.physics:fitted(to) then return to end
		end
	end
	return if flat(h.position-at).Magnitude>NEAR+1.5 then nil else h.position
end

function Wash:listen(h,p,why)
	local ctx,now=self.ctx,self.ctx.now
	if self.phase=="Ear" and self.ear.p==p then return end
	if self.ears>=EARS or (p.immuneUntil or 0)>now then return end
	self.ears+=1
	local first=self.seenAt or now
	self.seenAt=first
	self.ear={p=p,slot=p.slot,to=seat(self,h,p),from=max(now+DEAF,first+FAIR)}
	self.ear.till=self.ear.from+LISTEN
	-- His own breath begins with it, and there is a way through in there: he lets one out as he
	-- bends down, and the next a second and a half after he has begun to listen. This near he
	-- hears them breathe in as well.
	h.hushUntil,h.breathAt=nil,self.ear.from-INHALE
	h.senses.keen=KEEN
	mode(self,h,"Listen")
	enter(self,"Ear")
	ctx.emit("WashEar",h.position,tostring(p.slot))
	ctx.trace("Wash","Ear / "..p.slot.." / "..why)
end
function Wash:catch(h,p,cause)
	self.prey={p=p,cause=cause,at=self.ctx.now}
	self.ear=nil
	enter(self,"Take")
end
function phases.Take(self,h,dt,now)
	local prey=self.prey
	local p=prey.p
	if not up(p) or not h.senses:eligible(p) then self:go(h) return end
	local d=flat(p.root.Position-h.position)
	h.facing=Rules.direction(d,h.facing)
	if d.Magnitude>2.5 and now<prey.at+GRASP then
		h.position+=d.Unit*min(d.Magnitude-2.4,Rules.Rush*dt)
		h.nextPose=0
		return
	end
	self.spec=nil
	enter(self,nil)
	self.ctx.emit("WashLeave",h.position,"Taken")
	h.muffled,h.hushUntil=false,nil
	if h.position.Y and h.beats:seize(p,prey.cause) then self.ctx.trace("Wash","Took "..p.slot.." / "..prey.cause) return end
	h.held=nil
	loosen(self,h)
end

function Wash:go(h)
	self.ear,self.prey=nil,nil
	self.path={WAY[2],WAY[1],START,OUT}
	self.leg,self.went,self.waited=1,0,0
	h.hushUntil=nil
	mode(self,h,"Lurk")
	enter(self,"Leave")
	self.ctx.emit("WashLeave",h.position)
	self.ctx.trace("Wash","Leaving")
end

function phases.Count(self,h,dt,now)
	if now-self.at>=MAX_COUNT then self:go(h) return end
	local list=people(self)
	local watch,neutral=false,false
	for _,p in list do
		local how=look(self,h,p)
		if how=="Watch" then watch=true elseif how=="Neutral" then neutral=true end
		-- Boots on tiles. Somebody on their haunches turns without any, and whoever had their back
		-- to the glass before he stood there has not turned at all.
		if how~="Turned" then self.faced[p.slot]=true end
		self.turn[p.slot]=if how=="Turned" and self.faced[p.slot] and not p.crouch then (self.turn[p.slot] or 0)+dt else 0
		if self.turn[p.slot]>=SLOW and h.senses:eligible(p) then
			if not self.seenAt then self.seenAt=now self.ctx.emit("WashSeen",h.position,tostring(#list)) end
			self:listen(h,p,"Turned round")
			if self.phase~="Count" then return end
		end
	end
	if watch and not self.seenAt then
		self.seenAt=now
		h:hush(HUSH)
		self.ctx.emit("WashSeen",h.position,tostring(#list))
		self.ctx.trace("Wash","Seen")
	end
	if #list==0 then
		self.gone+=dt
		self:lost(h,now)
		return
	end
	self.gone=0
	-- Whoever he is with, and where they were when he last knew.
	local who,range
	for _,p in list do
		local d=(p.root.Position-h.position).Magnitude
		if not range or d<range then who,range=p,d end
	end
	local quiet=who.crouch and not atGlass(who)
	if not quiet or not self.where then self.where,self.who=who.root.Position,who end
	if watch then self.counted+=dt end
	if watch or neutral then self.lapse=nil
	elseif not self.seenAt and now<self.at+BLIND then self.lapse=nil
	else self.lapse=(self.lapse or 0)+dt end
	if self.counted>=COUNT+EACH*(#list-1) then self:go(h) return end
	-- On their way out, on their feet. With somebody still at the glass he only turns his head.
	for _,p in list do
		local how=look(self,h,p)
		local going=(p.going or 0)>2.5 and not p.crouch and (how=="Away" or how=="Turned")
		self.strode[p.slot]=if going then (self.strode[p.slot] or 0)+p.going*dt else max(0,(self.strode[p.slot] or 0)-dt)
		if self.strode[p.slot]>=5 then
			self.strode[p.slot]=0
			if #list==1 then self:listen(h,p,"Walked") return end
			self.turnTo={at=now,point=p.root.Position+UP}
		end
	end
	if self.lapse and self.lapse>=LAPSE+PACE*self.steps then
		if self.steps>=STEPS-1 then
			local p=self.who
			if up(p) and (p.root.Position-self.where).Magnitude<5 and h.senses:eligible(p) then self:listen(h,p,"Nobody watched") return end
			if self.lapse>=LAPSE+PACE*(self.steps+3) then self:go(h) return end
		else
			self.steps+=1
			-- Without a sound. As near to where they were as the step says.
			local d=flat(self.where-h.position)
			local to=h.position+(if d.Magnitude>3 then d.Unit*min(STRIDE,d.Magnitude-3) else Vector3.zero)
			if h.physics:fitted(to) then self.stride=to end
			self.ctx.emit("WashStep",h.position,tostring(self.steps))
		end
	end
	if self.stride then
		local d=flat(self.stride-h.position)
		if d.Magnitude<.05 then self.stride=nil else h.position+=d.Unit*min(d.Magnitude,2.4*dt) end
	end
	local at=self.turnTo
	h.held.ear,h.held.earUntil=if at and now-at.at<1.6 then at.point else nil,now+1
	h.facing=Rules.turn(h.facing,Rules.direction(self.where-h.position,h.facing),math.rad(50)*dt)
end

-- Nobody is in the room any more, and he did not hear them go. He knows by and by.
function Wash:lost(h,now)
	local nearest,range
	for slot=1,4 do
		local p=self.ctx.crew[slot]
		if not up(p) then continue end
		local d=(p.root.Position-h.position).Magnitude
		if not range or d<range then nearest,range=p,d end
	end
	if self.gone<1.5 then return end
	if nearest and range<30 and self.gone<14 then return end
	if nearest and range<75 and not h.director:observed(h.position) then
		-- As he does in the last act: far back, and only for a little.
		self.spec=nil
		enter(self,nil)
		self.ctx.emit("WashLeave",h.position,"After")
		h.muffled,h.hushUntil=false,nil
		loosen(self,h)
		local row=h.beats:shadow(nearest)
		if row then self.follow={row=row,till=now+12} return end
		h.beats:gone(self.roll(AWAY_FROM,AWAY_TO))
		return
	end
	self:go(h)
end

function phases.Ear(self,h,dt,now)
	local ear=self.ear
	local p=ear.p
	if not up(p) then self:go(h) return end
	local head=eye(p)
	h.held.ear,h.held.earUntil=head,now+1
	if ear.to then
		local d=flat(ear.to-h.position)
		if d.Magnitude<.06 then ear.to=nil else h.position+=d.Unit*min(d.Magnitude,5.5*dt) end
	end
	h.facing=Rules.turn(h.facing,Rules.direction(p.root.Position-h.position,h.facing),math.rad(170)*dt)
	if now>=ear.till then self:go(h) end
end

function phases.Leave(self,h,dt,now)
	local age=now-self.at
	if age<1.3 then
		h.facing=Rules.turn(h.facing,Rules.direction(self.path[1]-h.position,h.facing),math.rad(155)*dt)
		return
	end
	if h.stance.tall then
		-- Down, and under the door.
		stand(self,h,false)
		mode(self,h,"Prowl")
		h.muffled=false
	end
	if now<h.stance.done then return end
	local to=self.path[self.leg]
	if to and blocked(self,h,to) then
		-- Somebody is in the way and has had the time to hear him. He goes by some other.
		self.waited+=dt
		if self.waited>3 then self:release() end
		return
	end
	if to then
		local was=h.position
		if walk(self,h,to,CREEP,dt) then self.leg+=1 end
		self.went+=(h.position-was).Magnitude
		h:tap(CREEP)
	end
	local out=h.position.X<SILL and h.position.Z>-14
	if out and not h.director:observed(h.position) or not to and age>20 then self:release(self.roll(AWAY_FROM,AWAY_TO)) end
end

-- What he hears while he stands there. dwell calls these, twenty times a second at most.
-- What was not thrown and not said by anybody has a reason of its own.
local OWN={Kicked=true,SetOpened=true}
function Wash:heard(kind,_strength,point,p,why)
	why=OWN[why] and why or nil
	local h=mine(self)
	if not h then return end
	if not p then
		if self.phase=="Leave" or self.phase=="Take" then return end
		-- Whose hand that is on a thing in here is plain enough to him.
		if kind=="Haul" then
			for slot=1,4 do
				local q=self.ctx.crew[slot]
				local id=up(q) and q.hold and q.hold.kind=="Haul" and q.hold.id
				if id and id~=self.hasty and self.ctx.now>=self.spared and Place.inside(q.root.Position) and (q.hold.part.CFrame.Position-point).Magnitude<1 then self:loud(h,q,"Haul") return end
			end
			return
		end
		if not LURE[kind] or Place.inside(point,1) then return end
		-- Something fell over out there. That is always the better idea.
		self.spec=nil
		if self.phase=="Come" then self.asked=true self.nextAsk=self.ctx.now+10 end
		enter(self,nil)
		self.ear=nil
		self.ctx.emit("WashLeave",h.position,"Lured")
		self.ctx.trace("Wash","Lured / "..kind)
		h.muffled,h.hushUntil=false,nil
		loosen(self,h)
		h.senses:offer({kind="Noise",point=point,strength=40,distance=(h.position-point).Magnitude,at=self.ctx.now,
			id="Decoy/0",emitter="Decoy/Wash",ear=h.position,loud=66,pulse=true})
		return
	end
	if self.phase=="Come" or self.phase=="Leave" or self.phase=="Take" then return end
	if kind=="Haul" and self.ctx.now<self.spared then return end
	if kind=="Gasp" or kind=="Wind" or kind=="Ask" or kind=="Haul" or kind=="Impact" then
		if Place.inside(p.root.Position) then self:loud(h,p,kind,why) return end
	end
	if self.phase~="Ear" then return end
	local ear=self.ear
	if p~=ear.p or self.ctx.now<ear.from or not CAUSE[kind] or not h.senses:eligible(p) then return end
	if (p.root.Position-h.position).Magnitude>11 then return end
	self:catch(h,p,why or CAUSE[kind])
end
function Wash:loud(h,p,kind,why)
	local ear=self.ear
	if self.phase=="Ear" and ear.p==p then
		if self.ctx.now>=ear.from and h.senses:eligible(p) then self:catch(h,p,why or CAUSE[kind]) end
		return
	end
	if self.phase=="Count" or self.phase=="Ear" then self:listen(h,p,kind) end
end
function Wash:touched(p)
	local h=mine(self)
	if h and self.phase=="Count" then self:listen(h,p,"Touched") end
end

-- A sprint beside him is what it has been since the first act.
local function sprint(self,h,dt)
	if self.phase~="Count" and self.phase~="Ear" then return end
	for slot=1,4 do
		local p=self.ctx.crew[slot]
		local fast=up(p) and p.sprint and not p.crouch and (p.speed or 0)>16 and (p.going or 0)>9 and (p.root.Position-h.position).Magnitude<12
			and h.senses:eligible(p) and h.physics:solidClear(h.position+UP*2,p.root.Position)
		self.dash[slot]=if fast then (self.dash[slot] or 0)+dt else 0
		if self.dash[slot]>=RUN then self:catch(h,p,"Ran") return end
	end
end

-- With the party split, somebody elsewhere may have him in sight for the
-- whole of the second stroke. Let him slip away once on the walk from the
-- pump, while both ends are dark. The rag still has to call him and the
-- doorway still has to be clear before he can come in.
local function approach(self,now)
	local ctx=self.ctx
	if self.act~=3 or self.slipped or self.first or not ctx.night.facts.glass then return end
	local h=hunter(self)
	local row=h and h.beats.row
	-- Only the walk to meet a separated player can give way to the glass.
	if not row or not row.apart or row.stage~="Come" or row.done then
		self.darkSince=nil
		return
	end
	local coming,far=false,false
	for _,p in ctx.crew do
		if not up(p) then continue end
		local d=Place.Door.lane-p.root.Position
		if d.Magnitude>60 then far=true
		elseif math.abs(d.Y)<4 and p.root.CFrame.LookVector:Dot(d)>d.Magnitude*.5 then coming=true end
	end
	if not coming or not far or not h.position or beside(h.position)
		or kept(self,h) or self:watched(h) then
		self.darkSince=nil
		return
	end
	self.darkSince=self.darkSince or now
	if now-self.darkSince<GLIMPSE then return end
	self.slipped=true
	h.beats:gone(AWAY_TO)
	ctx.trace("Wash","Slipped away")
end

-- When they come back --------------------------------------------------------------------
-- One thing, and later another, and each of them once in a night. The dealer is asked.
local function visits(self,now)
	local ctx=self.ctx
	local inside,near=0,false
	for slot=1,4 do
		local p=ctx.crew[slot]
		if not up(p) then continue end
		local at=p.root.Position
		if Place.inside(at) then inside+=1
		elseif (at-Place.Door.at).Magnitude<13 then near=true end
	end
	if inside>0 then
		self.darkSince=nil
		if self.emptyAt~=false then self.visits+=1 end
		self.emptyAt=false
		local i=self.more
		if i then
			-- It was only in the glass that anybody was there. Not for whoever walks up to them.
			for slot=1,4 do
				local p=ctx.crew[slot]
				if up(p) and Place.inside(p.root.Position) and math.abs(p.root.Position.Z-Place.Panes[i].at.Z)<2 and p.root.Position.X>49 then self.more=nil end
			end
			self.shown=(self.shown or now)
			if now>self.shown+24 then self.more=nil end
			if not self.more then ctx.dirty=true end
		end
		return
	end
	approach(self,now)
	if self.emptyAt==false or not self.emptyAt then self.emptyAt=now end
	if self.shown and self.more then self.more=nil ctx.dirty=true end
	if not self.met or self.phase or near or now<self.emptyAt+EMPTY or now<self.nextSmall then return end
	self.nextSmall=now+QUIET
	if not self.palm then
		if ctx.night.rate:small(ctx) then
			self.palm,self.after=true,self.visits
			ctx.trace("Wash","Palm")
			ctx.checkpoint:mark(ctx.night:keep())
			ctx.dirty=true
		end
	-- Never both of them on one visit.
	elseif not self.spent and self.visits>(self.after or 0) and (self.act>=4 or self.visits>=3) and ctx.night.rate:small(ctx) then
		local list={}
		for i=1,4 do if self.done[i] and i~=self.hollis then table.insert(list,i) end end
		self.spent=true
		self.more,self.shown=list[self.roll(1,max(1,#list))] or self.first,nil
		ctx.trace("Wash","One more / "..tostring(self.more))
		ctx.checkpoint:mark(ctx.night:keep())
		ctx.dirty=true
	end
end

function Wash:tick(dt)
	if self.act<3 or self.broken then return end
	local ctx=self.ctx
	local now=ctx.now
	Shell.gate(ctx,true)
	if now>=self.nextLook then self.nextLook=now+.25 visits(self,now) end
	local follow=self.follow
	if follow then
		local h=hunter(self)
		if not h or h.beats.row~=follow.row then self.follow=nil
		elseif now>=follow.till then
			self.follow=nil
			if h.position and not h.director:observed(h.position) then h.beats:gone(self.roll(AWAY_FROM,AWAY_TO)) else h.beats:finish("Lost") end
		end
	end
	if not self.phase then
		if self.act~=3 or self.met or not self.asked or now<self.nextAsk then return end
		self.nextAsk=now+.25
		local h=hunter(self)
		if not h then return end
		local rate=ctx.night.rate
		if rate.event and rate.event.big or not rate:sceneReady(SPARE) then
			if self.why~="Too soon" then self.why="Too soon" ctx.trace("Wash","Kept / Too soon") end
			return
		end
		local there=false
		for _,p in people(self) do if atGlass(p) then there=true end end
		if not there then return end
		local why=if self:watched(h)=="Straight" then "The door" else kept(self,h)
		if not why then take(self,h) return end
		if why~=self.why then self.why=why ctx.trace("Wash","Kept / "..why) end
		return
	end
	local h=mine(self)
	if not h then
		-- Something else has him, or he is not in the building any more.
		self.spec,self.ear,self.prey=nil,nil,nil
		enter(self,nil)
		return
	end
	-- The stroke that brought him is not a second thing.
	if self.hasty then
		self.spared=now+.6
		if not ctx.handles[self.hasty] then self.hasty=nil end
	end
	phases[self.phase](self,h,dt,now)
	if self.spec and h.held then
		sprint(self,h,dt)
		h.nextPose=min(h.nextPose,now+.05)
	end
end

function Wash:snapshot()
	if self.act<3 then return nil end
	local names,done={},""
	for i=1,4 do
		-- Nobody is told a name that is still under the steam.
		names[i]=if self.names[i] and (self.done[i] or self.wiped[i]>0) then self.names[i] else ""
		done..=bit(self.done[i])
	end
	return {door=self.open==true,names=table.concat(names,","),done=done,hollis=self.done[self.hollis or 0] and self.hollis or nil,
		first=self.first,key=self.key==true or nil,off=self.off==true or nil,phase=self.phase,at=if self.phase then self.at else nil,
		people=if self.phase then #people(self) else nil,palm=self.palm==true or nil,more=self.more}
end
return Wash
