-- The Climb. The lift has stopped between two floors with the crew in it, and it is
-- on the outside. Three minutes, fast and loud, and from the top again if it goes
-- wrong. BLACKOUT-Development/TheClimb.md says what it is for. ClimbRules has every
-- number and every name. This keeps the time and decides.
--
-- For the rest of the server:
--   take()          the twenty seconds in the quiet are up. True if it has them now
--   begin(first)    all of them into the car. first is out of the quiet part
--   on              true from then until it is over. ctx.climbing says the same, for
--                   everything in the building that has to stand still meanwhile
--   stop(stand)     everything back as it was. stand leaves the set as it is until the
--                   next stop, for people who are on it. Safe at any moment, and as
--                   often as anybody likes
--   spawn(slot)     where somebody who has just come goes, or nil when it is not on
--   half            true once they have been as far as the stuck floor. Nobody who is dead
--                   comes back before that (Returns), and the next try begins there
--   owns(id) canStart(p, handle) open(p, handle)   a press, by way of the jobs
--   actor, tries, cables, phase (the name of the stage it is in)
--
-- What it must not do is leave them in there. If it breaks, Night puts it away, all of
-- this goes back, and they are up.
local Rules=require(game:GetService("ReplicatedStorage").Blackout.ClimbRules)
local Climb={}
Climb.__index=Climb
Climb.Again,Climb.Hitch,Climb.Slice=Rules.Again,Rules.Hitch,Rules.Slice
local V,C=Vector3.new,CFrame.new
local FLAT=V(1,0,1)
local BAND="Band"
-- Whole and in a hand, so that it goes with an ordinary throw. The one on its wrist
-- was a thing for a pocket. This one is ticking.
local DEF=table.freeze({label="Foreman's wristband",size=V(.46,.24,.46),grip=V(0,.16,0),family="Prop",hold=.1,quiet=true})
local LEAVES={"ClimbLeafL","ClimbLeafR"}
local HOISTS={ClimbHoistL=true,ClimbHoistR=true}
local BREAKS={"ClimbBrakeL","ClimbBrakeR","ClimbBreaker","ClimbHatch"}
-- What a torch has written on it for as long as this lasts. It is an edge that has
-- not come yet, so nothing runs down at either end of the wire.
local HOUR=3600
-- Long enough on its way over the roof that it might as well be there, and long enough
-- with nobody in here who can move. Falling, the page and the short Jolt come after that,
-- and a friend who is waiting for the next try is up again inside five seconds.
local OVERDUE,EMPTY=2.2,1
-- As near together as the two leaves come while its head and arms are between them, and
-- while all of it is on its way in or out.
local NECK,GIRTH=1.05,2.5
-- On the stuck floor nobody shuts the gate. Whoever has hold of a leaf there is what
-- keeps it open for somebody who is still out.
local HOLD="Hold the gate"

local function optional(name)
	local folder=script.Parent
	local module=if typeof(folder)=="Instance" then folder:FindFirstChild(name) else folder[name]
	if not module then return nil end
	local ok,result=pcall(require,module)
	if ok then return result end
	warn("[BLACKOUT] "..name.." / "..tostring(result))
	return nil
end

function Climb.new(ctx)
	if ctx.world:GetAttribute("Climb")==false then return nil end
	local set,creature=optional("ClimbShell"),optional("HunterClimb")
	-- Nowhere to do it, or nothing to do it with. The old way up still works.
	if not set or not creature then return nil end
	return setmetatable({ctx=ctx,set=set,creature=creature,on=false,reached=false,half=false,tries=0,cables=Rules.Cables,ease=1,
		grips={},shown={},said={},learnt={},height=0,speed=0},Climb)
end

-- The set and the creature are other people's, and this is the only way to either of
-- them. One that throws is written down once and the rules go on without it.
local function ask(self,who,name,...)
	local it=self[who]
	local work=it and it[name]
	if not work then return nil end
	local ok,result
	if who=="shell" then ok,result=pcall(work,...) else ok,result=pcall(work,it,...) end
	if ok then return result end
	if who=="actor" and name=="tick" then
		-- Whoever it has hold of is let finish. Anything else that is broken in here goes on
		-- to Night, which puts it away when it has had enough of it.
		local combat=self.ctx.hunter.combat
		if not (combat.strike and combat.strike.gripUntil) then error(result,0) end
		combat:update()
	end
	local key=who.."."..name
	if not self.said[key] then
		self.said[key]=true
		warn("[BLACKOUT] Climb / "..key.." / "..tostring(result))
		self.ctx.trace("NightFault","Climb / "..key.." / "..tostring(result))
	end
	return nil
end

-- People ------------------------------------------------------------------------------
local function up(p)
	return p and p.connected and p.life=="Up" and p.root and p.root.Parent
end
-- Somebody it may have. Not while they are between two bodies.
local function fair(self,p)
	return up(p) and not p.rejoining and (p.immuneUntil or 0)<=self.ctx.now
end
local function here(p) return Rules.Base:PointToObjectSpace(p.root.Position) end
local function living(self)
	local n=0
	for _,p in self.ctx.crew do if up(p) then n+=1 end end
	return n
end
local function flat(v) return (v*FLAT).Magnitude end
local function nearest(self,point,test)
	local best,range
	for slot=1,4 do
		local p=self.ctx.crew[slot]
		if not fair(self,p) or test and not test(p) then continue end
		local d=flat(here(p)-point)
		if not range or d<range then best,range=p,d end
	end
	return best,range
end
local function inside(p,pad) return Rules.inside(p.root.Position,pad or .2) end
local function busy(self) return ask(self,"actor","busy")==true end

-- It has them now. The warning came before this, whatever it was.
local function claim(self,p,cause)
	if not fair(self,p) then return false end
	if ask(self,"actor","seize",p,cause)==true then return true end
	if busy(self) then return false end
	-- There is nothing to be drawn doing it. It is done all the same.
	self.ctx:die(p,cause)
	return true
end

-- What the clients read off the model -----------------------------------------------------
local function show(self,name,value)
	if self.shown[name]==value then return end
	self.shown[name]=value
	local model=self.shell and self.shell.model
	if model then model:SetAttribute(name,value) end
end
local function gauge(self,force)
	local now=self.ctx.now
	if not force and now<(self.gaugeAt or 0) then return end
	self.gaugeAt=now+.1
	show(self,"Height",math.floor(math.clamp(self.height,0,1)*1000+.5)/1000)
	show(self,"Speed",math.floor(self.speed*2+.5)/2)
end
local function lamps(self,kind)
	if self.shown.Lamps==kind then return end
	show(self,"Lamps",kind)
	ask(self,"shell","lamps",kind)
end
local function front(self,name)
	if self.shown.Front==name then return end
	-- There is a floor and a wall in it. Nobody is told that it is there until it is.
	local ok=pcall(self.shell.front,name)
	self.pendingFront=if ok then nil else name
	if ok then show(self,"Front",name) end
end
local function say(self,kind,at,detail)
	self.ctx.emit(kind,Rules.world(at),if detail~=nil then tostring(detail) else nil)
end
local function where(id) return (Rules.Grips :: any)[id].at end
local function listed(self)
	local names={}
	for _,id in BREAKS do if self.broken[id] then table.insert(names,id) end end
	return names
end
local function tell(self)
	show(self,"Broken",table.concat(listed(self)," "))
	show(self,"Cables",self.cables)
	self.ctx.dirty=true
end

-- Things to get hold of ---------------------------------------------------------------------
-- Whether anybody is wanted at it now.
local function wanted(self,id)
	local stage=self.phase
	local leaf=self.leaves[id]
	-- Nor is anybody asked to shut one on what is in it, or on whoever it has there.
	if leaf then return (stage=="Doors" and not self.full or stage=="Halt" and self.pulled~=nil) and not leaf.stuck and leaf.latch<=0 end
	if id=="ClimbStarter" then return stage=="Doors" end
	if id=="ClimbRelease" then return stage=="Halt" and not self.pulled end
	if id=="ClimbReader" then return stage=="Pull" and self.band=="Box" and self.clambered==3 and self.risen>=2.55 end
	-- Not before it is empty. Nobody gets this up by hand with that hanging on the front of it.
	if HOISTS[id] then return stage=="Pull" and self.band=="Out" end
	if (Rules.Grips :: any)[id].press then return stage=="Roof" end
	return stage=="Roof" and self.broken[id]~=nil
end
-- And whether there is something the matter with it. A lamp beside it says so.
local function wrong(self,id)
	local leaf=self.leaves[id]
	if leaf then return self.phase=="Doors" and not leaf.stuck and 1-leaf.at>=Rules.ArmGap end
	return (not (Rules.Grips :: any)[id].press or id=="ClimbReader") and wanted(self,id)
end
local function offer(self)
	for id,part in self.grips do
		local open,bad=wanted(self,id)==true,wrong(self,id)==true
		if self.offered[id]~=open then
			self.offered[id]=open
			-- Nothing on a screen offers what is not wanted.
			part:SetAttribute("Proof",not open)
			part:SetAttribute("Occupied",not open)
		end
		if (self.alarms[id]==true)~=bad then
			self.alarms[id]=bad
			-- The set says it on the handle too, with the lamp that belongs to it.
			ask(self,"shell","alarm",id,bad)
			if (part:GetAttribute("Alarm")==true)~=bad then part:SetAttribute("Alarm",bad or nil) end
		end
	end
end

local function letGo(self,id)
	for _,p in self.ctx.crew do
		if p.hold and p.hold.id==id then self.ctx.haul:drop(p,true) end
	end
end

-- A crank says how far it has been turned. Every lap is worth the same up here, as long
-- as somebody has hold of it. Two people have it round a good deal faster than one, and
-- what the two of them are worth is Mate.
local function turned(self,row)
	local turn=row.state.turn
	local by=turn-(self.turns[row.id] or turn)
	self.turns[row.id]=turn
	if #row.hands==0 then return end
	self.worked+=by*Rules.Lap*(if #row.hands>1 then Rules.Mate/self.ctx.rules.Hands.Wheel.Mate else 1)
end

local function hung(self,id)
	local row=self.ctx.haul.rows[id]
	return row~=nil and #row.hands>0,row
end
-- Why what a hand does in here comes to nothing just now, and where to look.
local function vain(self,id,still)
	if still then return "this keeps it open for them" end
	if self.phase=="Doors" and self.full then return "he is in the doorway: keep holding" end
	if HOISTS[id] and self.band=="Out" and self.size>1 then
		local other=if id=="ClimbHoistL" then "ClimbHoistR" else "ClimbHoistL"
		if not (hung(self,other)) then return "one crank only holds it: somebody has to turn the other",other end
	end
	return nil
end

local finish={}
-- A hand on any of it is as quick as somebody quick, from the moment it closes. The seconds
-- are in Contracts.Hands. still is for a leaf that is only held on to: it goes where the
-- gate goes, and slower for the hand on it.
local function lay(self,id,at,still)
	local spec=(Rules.Grips :: any)[id]
	local ctx,wheel=self.ctx,spec.solver=="Spin"
	self.turns[id],self.offered[id]=0,nil
	ctx.haul:add(id,{solver=spec.solver,part=self.grips[id],at=at,catch=false,label=if still then HOLD else spec.label,room="L09",
		slow=if still then 0 else nil,fast=if still then 0 else nil,
		-- A crank is done when the thing it is turning is, and a gate that is only held never is.
		ends=if wheel or still then false else nil,
		can=function() return wanted(self,id)==true end,
		why=function() return vain(self,id,still) end,
		-- What a crank is turning is as far as that is, and not as far as the crank.
		gauge=if wheel then function() return if id=="ClimbStarter" then self.started elseif self.band=="Out" then self.pull else nil end else nil,
		onMove=if wheel then function(row) turned(self,row) end else nil,
		onDone=function(_,p) if finish[id] then finish[id](self,id,p) end end})
	self.posed[id]=nil
end
-- Whatever has moved, by a hand or by the other side of it, is where it is for a body
-- as well.
local function pose(self)
	for id in self.posed do
		if self.ctx.haul.rows[id]==nil then self.posed[id]=nil end
	end
	for id in self.grips do
		local row=self.ctx.haul.rows[id]
		if not row or row.state.kind~="Slide" then continue end
		local at,was=row.state.at,self.posed[id]
		if was and math.abs(at-was)<.004 and (at==was or at>0 and at<1) then continue end
		self.posed[id]=at
		ask(self,"shell","pose",id,at)
	end
end
local function push(self,leaf,at)
	leaf.at=math.clamp(at,0,1)
	self.ctx.haul:set(leaf.id,leaf.at)
end
-- What the other side of a leaf is doing to a hand that is on it, in travels a second.
-- The hand is on somebody's screen, and it is pushed there as well.
local function lean(self,leaf,rate)
	rate=math.round(rate*1000)/1000
	if leaf.lean==rate then return end
	leaf.lean=rate
	local part=self.grips[leaf.id]
	if part then part:SetAttribute("Lean",if rate~=0 then rate else nil) end
end
-- Nobody shuts it while there is something in it. at is as far home as a leaf may be with
-- the other one where it is.
local function jaws(self,leaf,at)
	local other=self.leaves[if leaf.id==LEAVES[1] then LEAVES[2] else LEAVES[1]]
	return math.min(at,math.max(0,1-((if self.broad then GIRTH else NECK)-3*(1-other.at))/3))
end

-- Going from one thing to the next -----------------------------------------------------------
local enter,step={},{}
local function to(self,stage,after)
	local ctx=self.ctx
	self.phase,self.next,self.began=stage,after,ctx.now
	self.size=math.clamp(living(self),1,4)
	self.left=(Rules :: any)[stage]
	self.from=self.height
	if enter[stage] then enter[stage](self) end
	show(self,"Stage",stage)
	show(self,"Next",after or "")
	if self.shell and self.shell.model then self.shell.model:SetAttribute("Began",workspace:GetServerTimeNow()) end
	gauge(self,true)
	offer(self)
	-- Nobody hears anything while the lift is being got ready. It is said on the way in.
	if ctx.preparing then self.unsaid=stage else say(self,"ClimbStage",Rules.Zone,stage) end
	ctx.trace("Climb",stage..(if after then " / "..after else ""))
	tell(self)
end

local function fall(self,why)
	self.ctx.trace("Climb","Fell / "..why)
	to(self,"Fall")
end

function enter.Jolt(self)
	-- It is stuck, and it has been since before they fell.
	self.height,self.speed=if self.half then Rules.Height.Jam else Rules.Height.Jolt,0
	lamps(self,"Out")
	front(self,"Shaft")
	for _,leaf in self.leaves do push(self,leaf,Rules.Ajar) end
end
function step.Jolt(self,dt)
	self.left-=dt
	-- Whoever has been as far as the stuck floor begins with it. Every screen is made ready
	-- in the black of this, so that is not left out.
	if self.left<=0 then to(self,if self.half then "Jam" else "Doors") end
end

-- Its arms are in the gate -------------------------------------------------------------------
function enter.Doors(self)
	lamps(self,"Red")
	self.started,self.worked,self.through,self.broad,self.flinch,self.full=0,0,0,nil,Rules.Ready*self.ease,false
	-- Somebody by themselves has only the one of them to mind. Not the same one every time.
	local alone=Rules.by(Rules.Leaves,self.size)<2 and self.roll(1,2) or nil
	for i,id in LEAVES do
		local leaf=self.leaves[id]
		leaf.stuck,leaf.latch=alone~=nil and i~=alone,0
		push(self,leaf,if leaf.stuck then 1 else Rules.Ajar)
	end
	self.rest=self.flinch+Rules.ArmRest*.5
end
-- How far somebody is from the nearest bit of it that is wide enough to come through.
local function gape(self,p)
	local q,best=here(p),math.huge
	if q.Z<-.5 then return best end
	for i,id in LEAVES do
		local open=1-self.leaves[id].at
		if open<Rules.ArmGap then continue end
		local x=if i==1 then math.clamp(q.X,-3*open,0) else math.clamp(q.X,0,3*open)
		best=math.min(best,math.sqrt((q.X-x)^2+q.Z^2))
	end
	return best
end
function step.Doors(self,dt,held)
	self.flinch=math.max(0,self.flinch-dt)
	-- With its hands off them, neither of them goes anywhere by itself.
	local sore=self.flinch>0
	local rate=if sore then 0 else Rules.by(Rules.Push,self.size)/self.ease
	local wide,full=false,busy(self)
	self.full=full
	if self.broad and not full then
		-- It has been through, and gone out again the way it came.
		self.broad=nil
		for _,leaf in self.leaves do if leaf.at<Rules.Spared then push(self,leaf,Rules.Spared) end end
	end
	local l,r=self.leaves.ClimbLeafL,self.leaves.ClimbLeafR
	if not full and Rules.by(Rules.Leaves,self.size)<2 and not l.stuck and not r.stuck then
		-- Two of them are no work for the last of them. The one that is further home comes
		-- off its run there, with a noise, and stays.
		local leaf=if l.at>=r.at then l else r
		leaf.stuck,leaf.latch=true,0
		push(self,leaf,1)
		letGo(self,leaf.id)
		say(self,"ClimbLatch",where(leaf.id),leaf.id)
	end
	for _,id in LEAVES do
		local leaf=self.leaves[id]
		if leaf.stuck then continue end
		local hands,row=hung(self,id)
		lean(self,leaf,if held or leaf.latch>0 then 0 else -rate*Rules.Brace)
		if leaf.latch>0 then
			if not sore then leaf.latch-=dt end
			-- Off its catch, and it is being pushed again from there. It wants shutting all over.
			if leaf.latch<=0 then
				leaf.at=Rules.Home-.01
				lay(self,id,leaf.at)
			end
			continue
		end
		leaf.at=row and row.state.at or leaf.at
		if full then
			local most=jaws(self,leaf,leaf.at)
			if most<leaf.at then push(self,leaf,most) end
			-- A late release can have finished the stroke just as the arm pushed it back.
			if row and row.done and leaf.at<Rules.Home then lay(self,id,leaf.at) end
			continue
		end
		if leaf.at>=Rules.Home then
			push(self,leaf,1)
			leaf.latch=Rules.Latch*self.ease
			letGo(self,id)
			say(self,"ClimbLatch",where(id),id)
			local a,b=Rules.gap(l.at,r.at)
			if ask(self,"actor","pinch",b-a) then
				self.flinch=Rules.Flinch*self.ease
				self.rest=self.flinch+Rules.ArmRest*.5
				sore,rate=true,0
			end
			self.ctx.dirty=true
			continue
		end
		if held then continue end
		-- It never stops pushing, and whoever has hold of it is a good deal quicker than it is.
		push(self,leaf,leaf.at-rate*(if hands then Rules.Brace else 1)*dt)
		-- Once it is wide enough, it is.
		if 1-leaf.at>=Rules.Through then wide=true end
	end
	local gapL,gapR=Rules.gap(self.leaves.ClimbLeafL.at,self.leaves.ClimbLeafR.at)
	ask(self,"actor","door",gapL,gapR)
	if self.worked>0 then
		self.started=math.min(1,self.started+self.worked*Rules.by(Rules.StarterGain,self.size))
		self.worked=0
		self.ctx.haul:set("ClimbStarter",self.started)
	end
	-- It lets go of whoever it has before it is torn off them.
	if self.started>=1 and not full then
		letGo(self,"ClimbStarter")
		say(self,"ClimbStart",where("ClimbStarter"))
		-- Away, and the gate comes to on whatever is still in it.
		for _,leaf in self.leaves do push(self,leaf,1) letGo(self,leaf.id) end
		to(self,"Rise","Roof")
		return
	end
	if held then self.through=0 return end
	self.through=if wide then self.through+dt else 0
	if self.through>=Rules.ThroughFor*self.ease then
		local p=nearest(self,V())
		if p and claim(self,p,"ClimbThrough") then self.through,self.broad=0,true end
		return
	end
	self.rest-=dt
	if self.rest>0 then return end
	local p,range=nil,nil
	for slot=1,4 do
		local q=self.ctx.crew[slot]
		if not fair(self,q) then continue end
		local d=gape(self,q)
		if d<=Rules.ArmNear and (not range or d<range) then p,range=q,d end
	end
	-- The creature draws it back, says so, and has them if they are still there.
	if p and ask(self,"actor","reach",p,Rules.ArmWind*self.ease)~=false then self.rest=Rules.ArmWind*self.ease+Rules.ArmRest end
end

-- The first time in a night that they have torn loose from him, the lift goes up for long
-- enough to be told what it weighs. Every time after that they know.
local WEIGHED=5.3
function enter.Rise(self)
	lamps(self,"On")
	self.speed=Rules.Speed.Rise
	local kept=self.ctx.night and self.ctx.night.kept
	self.whole=Rules.Rise
	if self.next=="Roof" and kept and not kept.Weighed then
		kept.Weighed="1"
		self.whole,self.left=WEIGHED,WEIGHED
	end
	show(self,"Whole",self.whole)
end
function step.Rise(self,dt)
	self.left-=dt
	local whole=self.whole or Rules.Rise
	self.height=self.from+(Rules.Height[self.next]-self.from)*math.clamp(1-self.left/whole,0,1)
	-- The floor stays for as long as there is somebody on it who has been left there.
	if self.next=="Pull" and not busy(self) then front(self,"Shaft") end
	if self.left<=0 then to(self,self.next) end
end

-- It is on the roof ---------------------------------------------------------------------------
-- Every one of them before any of them twice, and never the same one next.
local function draw(self)
	if #self.deck==0 then
		self.deck=table.clone(BREAKS)
		for i=#self.deck,2,-1 do
			local j=self.roll(1,i)
			self.deck[i],self.deck[j]=self.deck[j],self.deck[i]
		end
		if self.firstStrike then
			for i,id in self.deck do
				if id=="ClimbBrakeL" or id=="ClimbBrakeR" then
					table.insert(self.deck,1,table.remove(self.deck,i))
					break
				end
			end
		elseif self.deck[1]==self.last then table.insert(self.deck,table.remove(self.deck,1)) end
	end
	for i,id in self.deck do if not self.broken[id] then return table.remove(self.deck,i) end end
	self.deck={}
	return nil
end
local function climbed(self) return math.clamp(self.motor/Rules.by(Rules.Motor,self.size),0,1) end
local function send(self,id,doing)
	self.about={id=id,doing=doing,left=OVERDUE}
	self.last=id
	show(self,"At",id)
	self.ctx.dirty=true
end
local function idle(self,gap)
	self.about={doing="Rest",left=gap}
end
local function gap(self) return Rules.by(Rules.Gap,self.size)*(1-Rules.Hurry*climbed(self))*self.ease end

function enter.Roof(self)
	lamps(self,"On")
	self.speed=Rules.Speed.Roof
	self.firstStrike=true
	self.portrait=nil
	show(self,"PortraitAt",false)
	show(self,"Portrait",false)
	self.motor,self.deck,self.deaf,self.bangs,self.round=0,{},0,{},0
	self.quiet,self.paired,self.double=0,nil,nil
	idle(self,gap(self))
	-- All of its weight comes down up there before it does anything.
	ask(self,"actor","roof","ClimbHatch")
	show(self,"At","ClimbHatch")
end
local function grace(self,id) return Rules.window(id,self.size,self.tries,climbed(self),not self.learnt[id]) end
-- Which of them nobody has mended yet, for whoever has to sound as long as there is.
local function fresh(self)
	local out={}
	for _,id in BREAKS do if not self.learnt[id] then table.insert(out,id) end end
	show(self,"Fresh",table.concat(out," "))
end
local function ruin(self,id)
	-- An interrupted pass stays over even after the hand is mended.
	if self.portrait and self.portrait>0 then
		self.portrait=0
		show(self,"Portrait",false)
	end
	fresh(self)
	self.broken[id]={left=grace(self,id)}
	lay(self,id,0)
	ask(self,"actor","strike",id)
	if id=="ClimbHatch" then
		ask(self,"actor","hatch",true)
		ask(self,"shell","pose","HatchLid",1)
	elseif id=="ClimbBreaker" then lamps(self,"Out") end
	say(self,"ClimbBreak",where(id),id)
	tell(self)
end
local function mend(self,id,p)
	if not self.broken[id] then return end
	self.broken[id]=nil
	self.learnt[id]=true
	-- Two brakes, and one of them is like the other.
	if id=="ClimbBrakeL" or id=="ClimbBrakeR" then self.learnt.ClimbBrakeL,self.learnt.ClimbBrakeR=true,true end
	if id=="ClimbHatch" then
		ask(self,"actor","hatch",false)
		ask(self,"shell","pose","HatchLid",0)
	elseif id=="ClimbBreaker" then lamps(self,"On") end
	say(self,"ClimbMend",where(id),id.." "..(if p then p.slot else 0))
	tell(self)
end
for _,id in BREAKS do finish[id]=mend end
-- Nobody came. It is still broken.
local function missed(self,id,row)
	row.left=grace(self,id)
	if id=="ClimbHatch" then
		local p=nearest(self,Rules.Hatch)
		if p then claim(self,p,"ClimbHatch") end
		return
	end
	ask(self,"shell","pose","Cable"..self.cables,1)
	self.cables-=1
	self.motor=math.max(0,self.motor-Rules.Slip/(Rules.Height.Jam-Rules.Height.Roof)*Rules.by(Rules.Motor,self.size))
	self.snapped=.7
	say(self,"ClimbSnap",Rules.Marks.ClimbHatch,self.cables)
	tell(self)
end
-- It is at a thing, or as good as, and they hear which. From here it is Warn seconds.
local function announce(self)
	local about=self.about
	self.quiet=0
	about.doing,about.left="Standing",if self.firstStrike then 3 else Rules.by(Rules.Warn,self.size)*self.ease
	about.left=math.max(about.left,self.portrait or 0)
	self.firstStrike=false
	say(self,"ClimbWarn",(Rules.Marks :: any)[about.id],about.id)
end
-- What it does up there: over to a thing, stand at it, break it, and a moment. It is never
-- quiet up there for longer than Quiet. Something is broken or is about to be, and when it
-- has been too long it says what is next on its way over to it.
local function prowl(self,dt)
	local about=self.about
	local bad=next(self.broken)~=nil
	self.quiet=if bad or about.doing=="Standing" then 0 else self.quiet+dt
	local due=self.quiet>=Rules.Quiet
	local roundOver=self.round>=Rules.by(Rules.AtOnce,self.size)+(if self.double then 1 else 0)
	-- A successful knock also clears the roof. Waiting for another complete
	-- round after it can leave less than one pass before Jam. The motor keeps
	-- counting and the next warning can sound while the lamp is level.
	local clear=about.doing=="Rest" and roundOver or about.doing=="Lured" or about.doing=="Fooled"
	if self.tries==0 and not self.portrait and not bad and clear and self.height>=Rules.Portrait.Height then
		self.portrait=Rules.Portrait.Approach+Rules.Portrait.Hold+Rules.Portrait.Release
		show(self,"PortraitAt",workspace:GetServerTimeNow())
		show(self,"Portrait",true)
	end
	if self.portrait and self.portrait>0 then
		self.portrait=math.max(0,self.portrait-dt)
		if self.portrait==0 then show(self,"Portrait",false) end
		if about.doing=="Rest" and not due then return end
	end
	if about.doing=="Rest" then
		if roundOver then
			-- That is as much as it does in one go. It stands and hears them run about.
			if bad then return end
			self.round,self.double,about.left=0,nil,gap(self)
		end
		about.left-=dt
		if about.left>0 and not due then return end
		local id=draw(self)
		if not id then return end
		send(self,id,"Going")
		ask(self,"actor","roof",id)
		-- For the second of two there is no walk to wait for.
		if self.round>0 or due then announce(self) end
		return
	end
	about.left-=dt
	if about.doing=="Going" then
		if ask(self,"actor","roof",about.id)==true or about.left<=0 or due then announce(self) end
	elseif about.doing=="Lured" or about.doing=="Fooled" then
		if about.left>0 and not due then
			if about.doing=="Fooled" or ask(self,"actor","roof",about.id)~=true then return end
			about.doing,about.left="Fooled",Rules.Lure
			return
		end
		-- That was the moment it would have taken. It is off to the next thing.
		idle(self,0)
	elseif about.left<=0 then
		self.round+=1
		if self.size==1 and climbed(self)>=Rules.PairFrom and self.round==1 then
			-- Near the top it does not always stop at one, and it never does it twice running.
			self.paired=not self.paired
			self.double=self.paired or nil
		end
		idle(self,Rules.Double)
		ruin(self,about.id)
	end
end
-- Allow a one-way trip and one retry, bounded even on a stalled line.
local function post(p)
	local ok,ping=pcall(function() return p.player:GetNetworkPing() end)
	return if ok and type(ping)=="number" then math.clamp(ping*1.5,0,.4) else 0
end
-- A hand can still be on its way when the time is up. The time the news took to get
-- here does not come out of the pull itself. Neither is given twice.
local POSTED,ALONG=.2,1.1
local function inTime(self,id,left)
	if left>0 then return true end
	local held,row=hung(self,id)
	if held then
		if left>-ALONG then return true end
		for _,hand in row.hands do
			if left>-(ALONG+math.max(POSTED,post(hand.p))) then return true end
		end
		return false
	end
	for _,p in self.ctx.crew do
		if not up(p) or p.rejoining or p.hold then continue end
		-- A press that is already here is only waiting for the feet. Hands keeps
		-- it for a moment and forgets it if they never come.
		local ahead=p.ahead and p.ahead.id==id
		local when=if ahead then left+(self.ctx.now-p.ahead.at) else left
		if when<=-POSTED and when<=-post(p) then continue end
		if ahead then return true end
		-- Beyond reach, wait for somebody running or looking at the grip.
		-- A bystander across the car need not hold up a fall.
		local grip=self.grips[id]
		local to=grip.Position-p.root.Position
		if to.Magnitude>self.ctx.rules.Reach and not p.sprint and p.root.CFrame.LookVector:Dot(to.Unit)<math.cos(math.rad(42)) then continue end
		-- The same stride as the grip itself. The body has turned, but where they
		-- are looking comes with the press. The last aim was for the last grip.
		local body={root=p.root,connected=p.connected,crouch=p.crouch}
		if self.ctx.reach(body,grip) then return true end
	end
	return false
end
function step.Roof(self,dt,held)
	self.deaf=math.max(0,self.deaf-dt)
	self.snapped=math.max(0,self.snapped-dt)
	if not held then
		prowl(self,dt)
		-- It has nobody out of a hole that it is not standing at. It goes back to it first,
		-- when it is done with what it was doing, and they see its head come down.
		local hole=self.broken.ClimbHatch
		if hole and hole.left<=.9+Rules.ArmWind and ask(self,"actor","there","ClimbHatch")==false then
			if self.about.doing=="Rest" then
				ask(self,"actor","roof","ClimbHatch")
				if self.shown.At~="ClimbHatch" then
					show(self,"At","ClimbHatch")
					self.ctx.dirty=true
				end
			end
			hole.left=math.max(hole.left,Rules.ArmWind+2*Rules.Slice)
		end
		for _,id in BREAKS do
			local row=self.broken[id]
			if not row then continue end
			row.left-=dt
			if not inTime(self,id,row.left) then missed(self,id,row) end
			if self.cables<=0 then fall(self,"Cables") return end
		end
	end
	local brake=self.broken.ClimbBrakeL or self.broken.ClimbBrakeR
	if next(self.broken)==nil then self.motor+=dt
	elseif brake then self.motor=math.max(0,self.motor-Rules.Slipping*dt) end
	self.speed=if self.snapped>0 then Rules.Speed.Snap elseif brake then Rules.Speed.Slip
		elseif next(self.broken) then 0 else Rules.Speed.Roof
	self.height=Rules.Height.Roof+(Rules.Height.Jam-Rules.Height.Roof)*climbed(self)
	if climbed(self)>=1 then to(self,"Jam") end
end

-- Somebody beating on the wall. It goes for that, once.
local function bang(self,id,p)
	local now=self.ctx.now
	if now<(self.bangs[p.slot] or 0) then return true end
	self.bangs[p.slot]=now+.4
	say(self,"ClimbBang",where(id),p.slot)
	local about=self.about
	if self.deaf>0 or busy(self) or about.doing=="Fooled" or about.doing=="Lured" then
		say(self,"ClimbDeaf",where(id))
		return true
	end
	self.deaf=Rules.Deaf
	-- What it was going to break is still there for later.
	if about.id then table.insert(self.deck,about.id) end
	send(self,id,"Lured")
	say(self,"ClimbLure",(Rules.Marks :: any)[id],id)
	return true
end

-- A floor nobody has seen ----------------------------------------------------------------------
function enter.Jam(self)
	self.speed=0
	self.height=Rules.Height.Jam
	lamps(self,"Out")
	front(self,"Halt")
	show(self,"At","")
	for id,leaf in self.leaves do
		leaf.stuck,leaf.latch=false,0
		lay(self,id,leaf.at,true)
	end
end
local function grind(self,dt,seconds)
	for _,leaf in self.leaves do push(self,leaf,leaf.at-dt/seconds) end
end
function step.Jam(self,dt)
	self.left-=dt
	grind(self,dt,Rules.Jam*.8)
	if self.left<=0 then
		for _,leaf in self.leaves do push(self,leaf,0) end
		-- Half way. Whoever it has had until now is back in here, and counts from now on.
		self.half=true
		self.ctx:returnCrew("Halt")
		to(self,"Halt")
	end
end

function enter.Halt(self)
	lamps(self,"Red")
	self.pulled,self.waited=nil,nil
	self.left=Rules.Dawdle*self.ease
	lay(self,"ClimbRelease",0)
	say(self,"ClimbOpen",V(0,5,0))
end
finish.ClimbRelease=function(self,_,p)
	if self.phase~="Halt" or self.pulled then return end
	self.pulled=if p then p.slot else 0
	-- Nobody is under it when it comes down. They are on the side of it that the lift is.
	for _,q in self.ctx.crew do
		if not up(q) then continue end
		local at=here(q)
		if math.abs(at.X-Rules.Shutter.X)<Rules.Lane*.5+1 and math.abs(at.Z-Rules.Shutter.Z)<1.5 then
			self.ctx:position(q,C(Rules.world(V(at.X,at.Y,Rules.Shutter.Z+1.7)))*q.root.CFrame.Rotation)
		end
	end
	ask(self,"shell","shutter",true)
	say(self,"ClimbRelease",where("ClimbRelease"),self.pulled)
	if not self.waited then
		ask(self,"actor","burst")
		ask(self,"shell","pose","Wall",1)
		say(self,"ClimbBurst",Rules.Burst)
	end
	self.ctx.dirty=true
end
-- Nobody is in the jaws of it. Whoever a leaf comes up against is put clear of it before
-- it touches them, on the side of the sill that leave() will find them on. A body that is
-- turned sideways needs up to 1.17 studs.
local function clear(self)
	local left,right=Rules.gap(self.leaves.ClimbLeafL.at,self.leaves.ClimbLeafR.at)
	for _,p in self.ctx.crew do
		if not up(p) then continue end
		local at=here(p)
		if math.abs(at.Z)>=1.3 then continue end
		local cf=p.root.CFrame
		local side=math.abs(cf.RightVector:Dot(Rules.Base.ZVector))
		local front=math.abs(cf.LookVector:Dot(Rules.Base.ZVector))
		local depth,width=side+.605*front,front+.605*side
		-- Something round can graze the corner before a box gets to the gate.
		local dz=math.max(0,math.abs(at.Z)-.1)
		local dx=math.max(0,math.min(at.X-left,right-at.X))
		if dz<depth and dx<width or dz*dz+dx*dx<1 then
			self.ctx:position(p,cf+Rules.Base.ZVector*((if inside(p,.9) then 1.5 else -1.3)-at.Z))
		end
	end
end
-- Whoever is not in it when it goes.
local function leave(self)
	local first=true
	for slot=1,4 do
		local p=self.ctx.crew[slot]
		if not up(p) then continue end
		if inside(p,.9) then
			-- Not in the jaws of it.
			if here(p).Z<1 then self.ctx:position(p,C(Rules.world(V(math.clamp(here(p).X,-7,7),here(p).Y,2)))*p.root.CFrame.Rotation) end
			continue
		end
		say(self,"ClimbLeft",here(p),slot)
		p.immuneUntil=0
		-- One pair of hands. The others are only in the dark, with the lift gone.
		if first and not busy(self) then first=false claim(self,p,"ClimbLeft") else self.ctx:die(p,"ClimbLeft") end
	end
end
function step.Halt(self,dt,held)
	if not self.pulled then
		if held then return end
		self.left-=dt
		if self.left>0 then return end
		if not self.waited then
			-- It has done with waiting. Down on to the landing, and in.
			self.waited,self.feed=true,.9
			ask(self,"actor","burst",V(0,0,-4.5))
			say(self,"ClimbBurst",V(0,0,-4.5))
			return
		end
		if not nearest(self,V(),inside) then
			ask(self,"actor","hunt",Rules.Out,Rules.Chase)
		end
	else
		ask(self,"actor","hunt",Rules.Back,if self.ran then Rules.Heels else Rules.Behind)
		local all=true
		for _,p in self.ctx.crew do if up(p) and not inside(p) then all=false end end
		-- Since when they are all in. He does not reach through a gate that is as good as shut.
		self.allAt=if all then self.allAt or self.ctx.now else nil
		local rate=dt/(Rules.by(Rules.Close,self.size)*self.ease*(if self.ran or all then 1 else Rules.Slower))
		local shut=true
		for _,id in LEAVES do
			local leaf=self.leaves[id]
			local hands,row=hung(self,id)
			leaf.at=row and row.state.at or leaf.at
			push(self,leaf,leaf.at+rate*(if all then Rules.Aboard elseif hands then Rules.HoldOpen else 1))
			lean(self,leaf,rate/math.max(dt,1e-6)*(if all then Rules.Aboard else Rules.HoldOpen))
			if leaf.at<Rules.Home then shut=false end
		end
		clear(self)
		if shut then
			for _,leaf in self.leaves do push(self,leaf,1) letGo(self,leaf.id) end
			self.ran=true
			say(self,"ClimbShut",V(0,5,0))
			ask(self,"actor","door",0,0)
			leave(self)
			to(self,"Rise","Pull")
			return
		end
	end
	-- In here with them, and the lanes behind it. They are not hard to find.
	local at=self.ctx.hunter and self.ctx.hunter.position
	if held or not (self.waited or at and Rules.inside(at,-1)) then return end
	if self.allAt and self.ctx.now-self.allAt<(if self.ran then Rules.Spare else Rules.Spares) then return end
	self.feed=(self.feed or .5)-dt
	if self.feed<=0 then
		self.feed=Rules.Feed
		local p=nearest(self,V(),inside)
		if p then claim(self,p,"ClimbThrough") end
	end
end

-- The band ---------------------------------------------------------------------------------------
local function record(self) return self.ctx.cargo.records and self.ctx.cargo.records[BAND] end
-- Out of the way of everybody, with nothing left of it in a hand or a pocket.
local function unmake(self,keep)
	local ctx,item=self.ctx,record(self)
	if not item then return nil end
	local shots=ctx.cargo.throws and ctx.cargo.throws.shots or {}
	for i=#shots,1,-1 do if shots[i].item==item then table.remove(shots,i) end end
	for _,p in ctx.crew do
		if p.hand==BAND then p.hand=nil end
		for n=1,2 do if p.belt[n]==BAND then p.belt[n]=nil if p.selected==n then p.selected=0 end end end
	end
	if item.grip then
		if ctx.handles[BAND]==item.grip then ctx.handles[BAND]=nil end
		item.grip:Destroy()
	end
	local model=item.model
	if model and not keep then model:Destroy() model=nil end
	ctx.cargo.records[BAND]=nil
	return model
end
-- Whoever throws it at the front of the car has thrown it out of the car. Nobody has the time
-- to line it up, and the leaves have not come apart yet for somebody who was quick. Rules.outward
-- says what the front is. Anywhere else it stays in the hand: on the floor in here it is no use
-- to anybody, and their own screen says which way to turn.
function Climb:throw(p,aim)
	local throws=self.ctx.cargo.throws
	if self.phase~="Pull" then return self.ctx.cargo:throw(p,aim) end
	if not Rules.outward(p.root.Position,aim,p.root.CFrame.LookVector) then return false end
	local ok,why=self.ctx.cargo:throw(p,Rules.toss(p.root.Position))
	if not ok then return ok,why end
	-- It meets nothing on the way. Its hands are coming the other way and have the leaves far
	-- enough apart for something that size.
	local shot=throws.shots[#throws.shots]
	shot.sweep=function() return nil end
	for _,leaf in self.leaves do push(self,leaf,math.min(leaf.at,Rules.Parted)) end
	return true
end

local function rip(self,p)
	local ctx=self.ctx
	unmake(self)
	local home=C(Rules.world(V(6,0,4)))
	local item={id=BAND,def=DEF,generation=1,home=home,safe=home,pose=home,state="Hand",owner=p,progressAt=ctx.now,
		closest=math.huge,start=p.root.Position,last=p.root.Position,met={},votes={}}
	ctx.cargo.records[BAND]=item
	p.hand,p.selected=BAND,0
	item.pose=ctx.cargo.sites:carry(p,item)
	self.band,self.lunge="Loose",nil
	self.speed=0
	ask(self,"shell","pose","Band",0)
	say(self,"ClimbBand",where("ClimbReader"),p.slot)
	ctx.dirty=true
	return true
end
-- Out past the sill, and down.
local function gone(self,item,pose,speed,slot)
	item.pose=pose
	local model=unmake(self,true)
	self.band,self.lunge="Out",nil
	self.dive,self.pull,self.worked,self.outAt=Rules.Dive,Rules.PullFrom,0,self.ctx.now
	-- From here it is by how many are left to do it.
	self.size=math.clamp(living(self),1,4)
	if model then self.dropping={model=model,at=pose.Position,speed=speed,left=2.5} end
	say(self,"ClimbThrown",Rules.Base:PointToObjectSpace(pose.Position),slot)
	ask(self,"actor","dive")
	say(self,"ClimbDive",Rules.Marks.Sill)
	self.ctx.dirty=true
end
local function plummet(self,dt)
	local d=self.dropping
	if not d then return end
	d.left-=dt
	d.speed-=Vector3.yAxis*64*dt
	d.at+=d.speed*dt
	if d.left<=0 or not d.model.PrimaryPart then
		d.model:Destroy()
		self.dropping=nil
		return
	end
	d.model.PrimaryPart.CFrame=C(d.at)*CFrame.Angles(d.left*11,0,0)
end
local function track(self)
	local ctx,item=self.ctx,record(self)
	if not item then
		-- Whatever became of it, there is only the one place it can be.
		self.band,self.lunge="Box",nil
		ask(self,"shell","pose","Band",1)
		return
	end
	-- The night dresses this one like the one that came off its wrist.
	local dress=ctx.night.stir and ctx.night.stir.dress
	if dress and item.model and item.model~=self.dressed and item.model.PrimaryPart then
		self.dressed=item.model
		pcall(dress,item.model)
	end
	for _,shot in ctx.cargo.throws.shots do if shot.item==item then self.shot=shot end end
	local shot=self.shot
	if shot and shot.item==item then
		-- Where the flight got to, whatever it hit on the other side.
		if Rules.Base:PointToObjectSpace(shot.flight.pos).Z<Rules.OutZ then
			self.shot=nil
			gone(self,item,C(shot.flight.pos),shot.flight.velocity*V(.35,1,.35),shot.slot)
			return
		end
		if item.state~="Flight" then
			self.shot=nil
			-- It is bouncing about their feet. Nobody waits for it to settle.
			item.available=math.min(item.available or 0,ctx.now+.15)
			ctx.cargo.nextCheck=0
		end
	end
	local p=item.owner
	if p and up(p) and here(p).Z<Rules.OutZ then
		gone(self,item,item.pose,V(),p.slot)
		return
	end
	ask(self,"actor","mind",if p then nil else item.pose.Position)
end

function enter.Pull(self)
	lamps(self,"Red")
	front(self,"Shaft")
	self.speed=Rules.Speed.Pull
	self.band,self.over,self.risen,self.feed,self.worked="Box",0,0,nil,0
	-- Once for a crew, and not again after that however often they fall.
	self.novice,self.met,self.outAt,self.carried=not self.met,true,nil,nil
	unmake(self)
	lay(self,"ClimbHoistL",0)
	lay(self,"ClimbHoistR",0)
end
-- What there is to do about the band, in one word, for the line on every screen: "Wait" for the
-- box, "Box" to take it, "Hand" and whose, "Floor", "Air" on its way, "Out" and up by the cranks.
local function task(self)
	if self.phase~="Pull" then return nil,nil end
	if self.band=="Out" then return "Out",nil end
	if self.band=="Box" then return if wanted(self,"ClimbReader") then "Box" else "Wait",nil end
	local item=record(self)
	if item and item.owner then return "Hand",item.owner.slot end
	return if item and item.state=="Flight" then "Air" else "Floor",nil
end
function step.Pull(self,dt,held)
	local what,whose=task(self)
	if what~=self.task or whose~=self.whose then self.task,self.whose,self.ctx.dirty=what,whose,true end
	if self.over<2.5 then
		-- Its hands have the leaves, and they do not get them back.
		self.over+=dt
		grind(self,dt,1.6)
	end
	if self.band=="Out" then
		self.dive=math.max(0,self.dive-dt)
		local won=self.worked*Rules.by(Rules.HoistGain,self.size)
		self.pull=math.min(1,self.pull+won)
		local by=self.worked/math.max(dt,1e-6)
		self.worked=0
		self.height+=(self.pull-self.height)*math.min(1,dt*5)
		self.speed=if by>.001 then math.min(18,by*Rules.Speed.Hoist*5) else Rules.Speed.Drop
		if self.pull>=1 then
			letGo(self,"ClimbHoistL")
			letGo(self,"ClimbHoistR")
			to(self,"Dawn")
			return
		end
		-- What hangs on it pulls it down again, but not out of a hand that is turning: for as
		-- long as there is one on either crank it goes up, if only by a little.
		if self.dive<=0 then
			local lost=Rules.by(Rules.Drain,self.size)/self.ease*dt
			if hung(self,"ClimbHoistL") or hung(self,"ClimbHoistR") then lost=math.min(lost,won*(1-Rules.Least)) end
			self.pull-=lost
		end
		if self.novice and self.ctx.now-(self.outAt or -math.huge)<Rules.First.Hold then self.pull=math.max(self.pull,Rules.PullFrom) end
		if self.pull<=0 then fall(self,"Arms") end
		return
	end
	self.worked=0
	local whole=if self.novice then Rules.First.Climbing else Rules.Climbing*self.ease
	if not held then self.risen+=dt end
	-- He gets over the sill as the gates part. His last step and voice
	-- take the rest of the opening stroke. Keep the original grab deadline.
	local k=if self.risen>=1.6 then 3 elseif self.risen>=1 then 2 else 1
	local l,r=Rules.gap(self.leaves.ClimbLeafL.at,self.leaves.ClimbLeafR.at)
	if not self.clambered and r-l<GIRTH then
		-- It has to have it open before it can have an arm over anything.
		if not held then ask(self,"actor","door",l,r) end
	else
		if k~=self.clambered then
			self.clambered=k
			say(self,"ClimbClamber",Rules.Marks.Sill,k)
			self.ctx.dirty=true
		end
		if not held then ask(self,"actor","clamber",k) end
	end
	if self.band~="Box" then
		track(self)
		if self.band=="Out" then return end
	end
	if held then return end
	local item=record(self)
	local p=item and item.owner
	if self.band~="Box" and p and up(p) then
		-- It wants the one who has it, and it is quick.
		if not self.lunge or self.lunge.p~=p then
			local long=if self.novice then math.max(Rules.First.Lunge,Rules.First.Climbing-self.risen) else Rules.Lunge*self.ease
			self.lunge={p=p,left=long+dt,post=post(p)}
			self.carried=true
		end
		self.lunge.left-=dt
		if self.lunge.left<=-self.lunge.post and fair(self,p) then
			self.lunge=nil
			claim(self,p,"ClimbBand")
			self.feed=Rules.Feed*self.ease
		end
		return
	end
	self.lunge=nil
	if self.carried then
		-- It is out of their hand and in here. Whoever goes for it is let.
		self.carried=nil
		self.feed=math.max(self.feed or 0,Rules.Dropped)
	end
	if self.risen<whole or item and item.state=="Flight" then return end
	self.feed=(self.feed or .6)-dt
	if self.feed<=0 then
		self.feed=Rules.Feed*self.ease
		local q=nearest(self,if self.band=="Box" then where("ClimbReader") else Rules.Base:PointToObjectSpace(item.pose.Position))
		if q then claim(self,q,"ClimbSill") end
	end
end

-- Down, or up ------------------------------------------------------------------------------------
function enter.Fall(self)
	lamps(self,"Out")
	self.speed=Rules.Speed.Drop
	table.clear(self.broken)
	say(self,"ClimbFall",Rules.Zone)
end
function step.Fall(self,dt)
	self.left-=dt
	self.speed=Rules.Speed.Fall*math.clamp(1-self.left/Rules.Fall,.1,1)
	self.height=self.from*math.clamp(self.left/Rules.Fall,0,1)
	if self.left>0 then return end
	local n=living(self)
	self.ctx.shift:settle(false,"Lift fell",{aboard=n,count=n,cause="Fell"})
end

function enter.Dawn(self)
	self.height,self.speed=1,0
	lamps(self,"On")
	front(self,"Yard")
	say(self,"ClimbTop",Rules.Zone)
end
function step.Dawn(self,dt)
	self.left-=dt
	grind(self,dt,1.4)
	-- When they have all walked out into it, or when they have stood and looked at it
	-- for long enough.
	local out=true
	for _,p in self.ctx.crew do if up(p) and flat(here(p)-Rules.Yard)>12 then out=false end end
	if self.left>0 and not (out and self.left<Rules.Dawn-Rules.Walked) then return end
	-- Not over the head of somebody it still has, and not for nobody at all.
	if self.ctx.hunter.combat.strike then return end
	-- The last one can still be between bodies after their friends have waited.
	if living(self)==0 then
		self.ctx.shift:settle(false,"Crew down",self.ctx.shift:manifest())
		return
	end
	self.ctx.shift:risen()
	self:stop(true)
end

-- Beginning --------------------------------------------------------------------------------------------
function Climb:spawn(slot)
	return if self.on then Rules.Base*C(Rules.Spawns[slot]) else nil
end

-- A torch is a torch up here. CrewMotion sees to their breath.
local function fresh(self)
	local ctx=self.ctx
	for _,p in ctx.crew do
		if not p.connected then continue end
		if p.life=="Up" and p.torch=="Cracked" then ctx.hands:mend(p) end
		if (p.cellAt or 0)<ctx.now+HOUR*.5 then
			p.cell,p.cellAt=math.max(p.cell or 0,ctx.rules.cellLeft(p,ctx.now),.85),ctx.now+HOUR
			ctx.dirty=true
		end
	end
end

-- It hangs up there from the start of the night, a long way over everything, so that it
-- is no news to anybody's machine when they are put in it.
function Climb:raise()
	local model=self.shell and self.shell.model
	if model and model.Parent then return end
	for _,part in self.grips do part:Destroy() end
	table.clear(self.grips)
	table.clear(self.shown)
	self.shell=nil
	self.shell=self.set.build(self.ctx.world.Scenery,Rules.Base,self.ctx.night.seed or 0)
	self.shell.model.Name="Climb"
end
-- As it was found. Nothing in it says that anybody was ever there.
local function park(self)
	local model=self.shell and self.shell.model
	for id,part in self.grips do
		if self.ctx.handles[id]==part then self.ctx.handles[id]=nil end
		part.Parent=nil
	end
	if model and model.Parent then
		ask(self,"shell","reset")
		for name in self.shown do if name~="Front" and name~="Lamps" then model:SetAttribute(name,nil) end end
		model:SetAttribute("Began",nil)
		model:SetAttribute("Stage","")
	end
	table.clear(self.shown)
	self.standing=nil
end
local function erect(self)
	local ctx=self.ctx
	self:raise()
	table.clear(self.shown)
	ask(self,"shell","reset")
	self.standing=true
	for id,spec in Rules.Grips :: any do
		local part=self.grips[id] or self.shell.grips and self.shell.grips[id]
		if not part then
			-- Nothing to look at, and still something to take hold of.
			part=Instance.new("Part")
			part.Size,part.Transparency=V(.5,.5,.5),1
			part.Anchored,part.CanCollide,part.CanTouch,part.CanQuery,part.CastShadow=true,false,false,false,false
			part.CFrame=Rules.grip(id)
		end
		part.Name=id
		part:SetAttribute("Kind",if spec.press then "Work" else "Haul")
		part:SetAttribute("Hold",0)
		part:SetAttribute("Label",spec.label)
		part:SetAttribute("Room","L09")
		part.Parent=ctx.world.Handles
		self.grips[id],ctx.handles[id]=part,part
	end
end

function Climb:begin(first)
	if self.on then return end
	local ctx=self.ctx
	local rel={}
	for slot,p in ctx.crew do
		if first and p.life~="Dead" and p.root and p.root.Parent and ctx.inCar(p) then rel[slot]=ctx.car.CFrame:ToObjectSpace(p.root.CFrame) end
	end
	self.saved={car=ctx.car,roomAt=ctx.roomAt,dark=ctx.finaleDark}
	self.on,self.reached,ctx.climbing=true,true,true
	-- Everybody, whatever had become of them, on their feet and with nothing in hand.
	ctx:muster()
	unmake(self)
	ctx.shift:reset()
	local pumps=ctx.night.pumps
	if pumps and pumps.on then
		ctx.night.pumps,ctx.night.pumpAt={on=false,at=ctx.now},math.huge
		ctx.emit("Pumps",nil,"Off")
	end
	erect(self)
	local zone=Instance.new("Part")
	zone.Name="Car"
	zone.Anchored,zone.CanCollide,zone.CanTouch,zone.CanQuery,zone.Transparency=true,false,false,false,1
	zone.Size,zone.Position=Rules.ZoneSize,Rules.world(Rules.Zone)
	zone.CFrame=Rules.Base*C(Rules.Zone)
	ctx.car,ctx.finaleDark=zone,true
	local roomAt=ctx.roomAt
	ctx.roomAt=function(at,pad)
		return if Rules.within(at) then "L09" else roomAt(at,pad)
	end
	self.zone=zone
	-- A new order of things every time, and the same one for the same night's same try.
	self.roll=ctx.night:dice(911+self.tries*31)
	self.ease=Rules.ease(self.tries)
	self.cables,self.broken,self.about=Rules.Cables,{},nil
	self.turns,self.offered,self.alarms,self.posed={},{},{},{}
	-- The clock starts again with every try. Nothing written in the last one counts.
	self.gaugeAt,self.worked,self.snapped,self.lull,self.empty=0,0,0,0,0
	self.pulled,self.waited,self.shot,self.dropping,self.clambered,self.unsaid=nil,nil,nil,nil,nil,nil
	self.band,self.phase="Box",nil
	self.leaves={}
	for _,id in LEAVES do self.leaves[id]={id=id,at=Rules.Ajar,latch=0,stuck=false} end
	for id,spec in Rules.Grips :: any do
		-- Everything in the car is where it should be until somebody has been at it.
		if spec.solver then lay(self,id,if self.leaves[id] then Rules.Ajar elseif table.find(BREAKS,id) then 1 else 0) end
	end
	for slot,p in ctx.crew do
		if not p.connected or not p.root or not p.root.Parent then continue end
		local cf=self:spawn(slot)
		if rel[slot] then
			-- Where they were standing, as near as makes no difference in the dark.
			local at=rel[slot].Position
			cf=C(zone.CFrame*V(math.clamp(at.X,-6.5,6.5),Rules.Spawns[1].Y-Rules.Zone.Y,math.clamp(at.Z,-4,5.5)))*(zone.CFrame*rel[slot]).Rotation
		end
		ctx:position(p,cf)
	end
	fresh(self)
	self.actor=self.creature.new(ctx,self)
	ask(self,"actor","start")
	show(self,"Tries",self.tries)
	-- Nowhere yet. What the last try ended over is still written there.
	show(self,"At","")
	-- It has gone into the box by itself.
	ask(self,"shell","pose","Band",1)
	to(self,"Jolt")
	if not first then self.left=Rules.JoltAgain end
end

function Climb:take()
	local ctx=self.ctx
	if self.on or ctx.phase~="Active" or ctx.world:GetAttribute("Climb")==false then return false end
	local ok,why=pcall(self.begin,self,true)
	if not ok then
		-- They may be up there already. Then the floor stays under them, as it does for a
		-- fault in a tick.
		self:stop(self.zone~=nil)
		self.reached=false
		error(why,0)
	end
	-- Nobody does the quiet part again.
	ctx.checkpoint:mark(ctx.night:keep())
	return true
end

-- As it was. Every bit of it by itself, so that one broken thing keeps nothing else.
function Climb:stop(stand)
	local ctx,saved=self.ctx,self.saved
	if saved then
		self.saved,self.on,ctx.climbing=nil,false,nil
		if ctx.car==self.zone then ctx.car=saved.car end
		ctx.roomAt,ctx.finaleDark=saved.roomAt,saved.dark
		ask(self,"actor","stop")
		-- It is not left with a script that did not let go of it.
		if ctx.hunter.script then ctx.hunter:reset() end
		self.actor=nil
		for id in Rules.Grips :: any do
			pcall(letGo,self,id)
			if ctx.haul.rows[id] then pcall(ctx.haul.remove,ctx.haul,id) end
			local part=self.grips[id]
			if part then
				part:SetAttribute("Proof",true)
				part:SetAttribute("Occupied",true)
				-- The set puts its lamp out with it, or that one is lit until it is broken again.
				ask(self,"shell","alarm",id,false)
				part:SetAttribute("Alarm",nil)
				part:SetAttribute("Lean",nil)
				if ctx.handles[id]==part then ctx.handles[id]=nil end
			end
		end
		pcall(unmake,self)
		if self.dropping then self.dropping.model:Destroy() self.dropping=nil end
		for _,p in ctx.crew do if (p.cellAt or 0)>ctx.now+HOUR*.25 then p.cellAt=ctx.now end end
		if self.zone then self.zone:Destroy() self.zone=nil end
		self.phase,self.next=nil,nil
		ctx.dirty=true
	end
	if not stand and self.standing then park(self) end
end

function Climb:save()
	if not self.reached then return nil end
	-- One that has just been lost is one more behind them.
	return "tries="..(self.tries+(if self.on and self.ctx.phase=="Lost" then 1 else 0))..(if self.half then " half=1" else "")..(if self.met then " pull" else "")
end

-- The start of an attempt, and the start of every act before it. Whoever has been
-- up here once begins here.
function Climb:stage(act)
	local ctx=self.ctx
	local text=ctx.night.kept.Climb
	self.reached=text~=nil
	self.met=text~=nil and string.find(text,"pull",1,true)~=nil
	self.tries=math.clamp(tonumber(string.match(text or "","tries=(%d+)")) or 0,0,999)
	self.half=string.find(text or "","half=1",1,true)~=nil
	self:raise()
	if act==6 and self.reached and not self.on and ctx.world:GetAttribute("Climb")~=false then self:begin(false)
	elseif not self.on and self.standing then park(self) end
end

-- Whoever is left goes on with what one fewer can do. Nothing that was made for four is
-- ever put to the last of them, and what has been done so far still counts.
local function thin(self)
	local n=math.clamp(living(self),1,4)
	if n>=self.size then return end
	local was=self.size
	self.size=n
	self.ctx.trace("Climb",self.phase.." / "..n.." left")
	if self.phase=="Roof" then self.motor*=Rules.by(Rules.Motor,n)/Rules.by(Rules.Motor,was) end
end

-- One instant. Session never lets one be longer than Slice.
function Climb:tick(dt)
	if not self.on then return end
	local ctx=self.ctx
	if self.pendingFront then
		front(self,self.pendingFront)
		if self.pendingFront then error("Blocked floor / "..self.pendingFront) end
	end
	if self.unsaid then
		say(self,"ClimbStage",Rules.Zone,self.unsaid)
		self.unsaid=nil
	end
	fresh(self)
	local somebody=busy(self)
	for slot,p in ctx.crew do
		somebody=somebody or up(p) and not p.rejoining
		-- Through the floor of it, or off the end. That is ours to put right.
		if up(p) and (not Rules.within(p.root.Position) or here(p).Y<-6) then ctx:position(p,self:spawn(slot)) end
	end
	-- Somebody who is connected and never comes to. The lift does not hang there for them.
	self.empty=if somebody then 0 else self.empty+dt
	if self.empty>=EMPTY and self.phase~="Fall" and self.phase~="Dawn" then fall(self,"Nobody") end
	-- One person's killer at a time, and the rest have a moment.
	if busy(self) then self.lull=Rules.Lull else self.lull=math.max(0,self.lull-dt) end
	thin(self)
	step[self.phase](self,dt,self.lull>0)
	if not self.on or ctx.phase~="Active" then return end
	ask(self,"actor","tick",dt)
	if not self.on or ctx.phase~="Active" then return end
	plummet(self,dt)
	pose(self)
	offer(self)
	gauge(self)
end

-- Presses --------------------------------------------------------------------------------------------------
function Climb:owns(id) return self.on and self.grips[id]~=nil and (Rules.Grips :: any)[id].press==true end
function Climb:canStart(p,handle)
	if p.hand then return false,"Free your hands" end
	return wanted(self,handle.Name)==true
end
function Climb:open(p,handle)
	local id=handle.Name
	if not wanted(self,id) then return false end
	if id=="ClimbReader" then return rip(self,p) end
	return bang(self,id,p)
end

function Climb:snapshot()
	if not self.on then return nil end
	-- at is where it is, or where it is going, by name. since is when this stage began, and
	-- height is what the needle said then. Nothing here moves by itself.
	local what,whose=task(self)
	return {task=what,by=whose,stage=self.phase,next=self.next,tries=self.tries,cables=self.cables,broken=listed(self),
		at=self.shown.At or "",since=self.began,height=math.floor(self.from*1000+.5)/1000,whole=if self.phase=="Rise" then self.whole else nil}
end

return Climb
