-- ColdRun and traces follow the real body. What is only heard, somebody behind the last of
-- them and somebody before them in a passage, asks Rate for the floor like everything else
-- that is made certain, and what finds no room is asked for again and never given up.
--
-- In the first act, after the first fuse, two things are owed to every crew:
--   the dark   comes down a long passage towards whoever walks into it, lamp by lamp
--   the visit  he is sent for, to where somebody is at work, until he has had the glass of a
--              torch. HunterCombat.warn has what he does there. It cannot kill
local available,Entrance=pcall(function() return require(script.Parent.Entrance) end)
if not available then warn("[BLACKOUT] Entrance / "..tostring(Entrance)) end
local Presence={}
Presence.__index=Presence
local V=Vector3.new
local flat=V(1,0,1)
local axes={V(1,0,0),V(-1,0,0),V(0,0,1),V(0,0,-1)}
local UP=Vector3.yAxis
-- The passages with battery lamps in them (PassageLamps), each from its one end to the other
-- and with its bends. The floors are the ones in world/Plan.luau.
local WALKS={
	{V(-77,12.5,-24),V(-77,12.5,-43),V(-77,6,-66),V(-77,6,-84)},
	{V(79,6,-84),V(79,6,-67),V(79,0,-42),V(79,0,-20)},
	{V(-62,0,76),V(-42,0,22)},
	{V(-53,6,-83),V(-53,0,-65),V(-53,0,-47),V(-42,0,-22)},
	{V(-24,12.5,-71),V(-44.5,12.5,-42),V(-65,12.5,-13)},
	{V(59,6,-83),V(59,0,-65),V(59,0,-49),V(42,0,-23)},
	{V(49,12.5,84),V(20,12.5,84),V(7,12.5,98),V(0,12.5,98),V(-38,0,98),V(-53,0,98)},
	{V(56,12.5,56),V(37.8,12.5,26),V(37.8,12.5,-66)},
	{V(-45,6,-115),V(51,6,-115)},
	-- No battery lamps in these, but one of the building's own, and the next room behind it.
	{V(-81,0,76),V(-81,0,60),V(-81,12.5,26),V(-81,12.5,24)},
	{V(-34,0,69),V(-39,0,69),V(-48,0,84),V(-53,0,84),short=true},
	{V(-45,6,-93),V(-43.5,6,-93),V(-25.5,12.5,-93),V(-24,12.5,-93),short=true},
	{V(57,0,-3),V(29,0,-3),short=true},
	{V(29,12.5,-93.5),V(52,6,-93.5),short=true},
}
Presence.Walks=WALKS
-- How much of a passage has to be left before them, long or short, how far off the dark begins,
-- and how long after the fuse. Two waves are never nearer to each other than the last number.
local VIEW,SHORT,BEGINS,FUSED,WAVES=24,10,50,5,25
-- Between two things that anybody is meant to remember, from the end of the one to the
-- beginning of the next. Rate has four seconds of its own on top of the floor.
local REST=25

function Presence.new(ctx,signal)
	return setmetatable({ctx=ctx,signal=signal},Presence)
end

function Presence:reset(retry)
	self.probe,self.wave,self.touch,self.printAt=0,nil,nil,0
	self.retry=retry
	self.visit,self.cold,self.isolated,self.failed=nil,nil,{},nil
	self.paces,self.owed,self.waved,self.fuseAt,self.seekAt,self.bootAt,self.alongAt={},nil,nil,nil,nil,nil,nil
	self.told,self.both,self.sent,self.darkAt=nil,nil,nil,nil
end

local function walking(p)
	return p.connected and p.life=="Up" and not p.rejoining and p.root and p.root.Parent
end

-- How somebody is really going: which way, and for how long without a stop. What they are
-- allowed (p.speed) says nothing about it.
local function strides(self)
	local c=self.ctx
	for slot=1,4 do
		local p,row=c.crew[slot],self.paces[slot]
		if not p or not walking(p) or p.hide or p.hold then self.paces[slot]=nil continue end
		local at=p.root.Position
		if not row or row.root~=p.root then self.paces[slot]={root=p.root,at=at,when=c.now,walked=0} continue end
		local dt=c.now-row.when
		if dt<=0 then continue end
		local moved=((at-row.at)*flat).Magnitude
		-- Anything more than a sprint was not done on foot.
		if moved>dt*4.5 and moved<=dt*30+1 then
			row.walked+=dt
			row.way=((at-row.at)*flat).Unit
		else row.walked,row.way=0,nil end
		row.at,row.when=at,c.now
	end
end

-- The last of them: whoever is near is before them. With nobody near they are the last.
local function last(crew,p,way)
	for _,q in crew do
		if q==p or not walking(q) then continue end
		local delta=(q.root.Position-p.root.Position)*flat
		if delta.Magnitude<=45 and delta:Dot(way)<3 then return false end
	end
	return true
end

-- What anybody of the crew was given last is this long over.
local function rested(c,seconds)
	local rate=c.night.rate
	if rate.event or rate.motor then return false end
	for _,p in c.crew do
		if p.connected and rate.elapsed<(rate.last[p.slot] or -math.huge)+seconds then return false end
	end
	return true
end
-- Nothing else begins until so long from now.
local function rest(c,seconds)
	local rate=c.night.rate
	rate.lastBig=rate.elapsed
	rate.floor=math.max(rate.floor or 0,rate.elapsed+seconds-4)
end
local function keep(c,name,text)
	c.night.kept[name]=text
	c.checkpoint:mark(c.night:row())
end

-- What is heard by one of them. The floor is asked for while they walk, and it is theirs for
-- some seconds more than it takes: whoever has just stopped walks on in a moment. Nobody is
-- asked twice at once. Returns the row and who it is for as soon as it may begin.
local function booked(self,name)
	local c,row=self.ctx,self.owed
	if not row or row.name~=name then return nil end
	local rate,p=c.night.rate,c.crew[row.slot]
	if not rate:holds(name) or not p or not walking(p) or p.hide or c.now>row.at+row.waits then
		self.owed=nil
		rate:over(name)
		-- Nothing was played, and so nobody has had anything.
		if rate.started==row.id then rate.last[row.slot]=row.had end
		return nil
	end
	if c.now<row.at then return nil end
	return row,p
end
-- One that nobody has come for in the meantime, because the act is over or he was near, is let go.
local function tidy(self)
	if self.owed then booked(self,self.owed.name) end
end
local function book(self,name,p,waits,quiet)
	if self.owed then return false end
	local rate=self.ctx.night.rate
	local had=rate.last[p.slot]
	local at=rate:may(self.ctx,p,name,{seconds=waits+1,quiet=quiet})
	if at then self.owed={name=name,slot=p.slot,at=at,waits=waits,had=had,id=rate.event and rate.event.id} end
	return at~=nil
end

-- Somebody stands between the uniforms on the way they are going (Moment_L01). He is seen and not
-- only heard, and he has the one passage. Steps can come anywhere, so they leave it to him.
local BERTH=110
local function promised(n,p)
	local rail=n.rate.rail
	return rail~=nil and rail.frame~=nil and not n.kept.Rail
		and (p.root.Position-rail.frame.Position).Magnitude<BERTH
end

-- Somebody behind whoever is last, for as long as they walk, and one step more when they
-- stop. Once in the first half of the night and once in the second, and only for them. What
-- it does is acts.Footsteps in Omens. This is when.
local BOOTS,LATER=9,240
function Presence:private()
	local c=self.ctx
	local n=c.night
	local rate,kept=n.rate,n.kept
	local key=if kept.LastBoot then "ThirdBoot" else "LastBoot"
	if c.finaleDark or kept[key] or n.act>4 then return end
	-- The first one out can hear the steps again. Let the last one
	-- hear the wheel first.
	if key=="ThirdBoot" and n.act==3 and n.wheel and n.wheel.dark and not kept.Turns then
		for _,q in c.crew do if walking(q) and q.room=="L03" then return end end
	end
	local row,p=booked(self,"LastBoot")
	if row then
		local pace=self.paces[p.slot]
		if not pace or pace.walked<.5 or not last(c.crew,p,pace.way) then return end
		self.owed=nil
		self.bootAt=c.now
		keep(c,key,"heard")
		rate:over("LastBoot")
		rest(c,REST+8)
		self.signal(p.player,"LastBoot",p.root.CFrame*V(0,-2,6),"Run",c.epoch)
		return
	end
	if self.owed then return end
	-- The second of them belongs to the second half, and not on top of the first.
	if key=="ThirdBoot" and (n.act<3 or c.now<(self.bootAt or 0)+LATER) then return end
	-- The first small sound of the night is somebody else's, and so are the minutes after the
	-- first fuse, until the dark and the visit have been.
	if n.act==1 then
		local small=n.openings
		if not n.facts.fuse1 and small and not small.heard then return end
		if n.facts.fuse1 and not (kept.LampRun and kept.Warned) then return end
	end
	if not rested(c,REST-4) then return end
	for slot,pace in self.paces do
		p=c.crew[slot]
		if pace.walked>=1 and not promised(n,p) and last(c.crew,p,pace.way) and book(self,"LastBoot",p,BOOTS) then return end
	end
end

-- Down a passage somebody is walking, before them. They go when the listener goes and stop when
-- the listener stops, and whoever it might be is behind. Whoever is alone hears them too. The
-- steps themselves are acts.Ahead in Omens.
local FREE,HEARD,PASSAGE=34,42,120
local function ahead(self)
	local c=self.ctx
	local n=c.night
	if n.kept.Ahead or n.act>5 or c.finaleDark then return end
	local function line(p,pace,least)
		if p.room~="" or pace.walked<.5 then return nil end
		local eye=p.root.Position+UP*1.4
		local hit=workspace:Raycast(eye,pace.way*HEARD,c.rays)
		local free=if hit then hit.Distance-2 else HEARD
		return if free>=least then eye+pace.way*free-UP*4 else nil
	end
	local row,p=booked(self,"Ahead")
	if row then
		local pace=self.paces[p.slot]
		local from=pace and line(p,pace,16)
		if not from then return end
		-- The floor stays theirs until the last of them has fallen. Everything else is quiet.
		self.owed=nil
		keep(c,"Ahead","heard")
		n.rate.event.seconds=c.now-row.at+5
		rest(c,REST+5)
		self.signal(p.player,"LastBoot",from,"Ahead",c.epoch)
		return
	end
	if self.owed or not (n.act>=3 or n.kept.LampRun and n.kept.Warned) then return end
	self.alongAt=self.alongAt or c.now
	if not rested(c,REST-2) then return end
	for slot,pace in self.paces do
		p=c.crew[slot]
		if pace.walked<.5 or promised(n,p) or not line(p,pace,FREE) then continue end
		-- Nobody who could be the one that is heard. For a crew one of them is behind, and
		-- after two minutes of never walking like that it is only that nobody is before them.
		local before,after,others=false,false,false
		for _,q in c.crew do
			if q==p or not walking(q) then continue end
			local delta=(q.root.Position-p.root.Position)*flat
			others=true
			if delta:Dot(pace.way)>0 then before=before or delta.Magnitude<75 else after=true end
		end
		if before or others and not after and c.now<self.alongAt+PASSAGE then continue end
		if book(self,"Ahead",p,6,2) then return end
	end
end

-- Where somebody is in one of the passages: how much of it is left the way they go, a function
-- for the point so many studs before them, and how much has to be left for it to be worth it.
function Presence.passage(at,way)
	for _,line in WALKS do
		local total,best,where=0,7,nil
		for i=2,#line do
			local a,d=line[i-1],line[i]-line[i-1]
			local wide=d*flat
			local along=math.clamp(((at-a)*flat):Dot(wide)/wide:Dot(wide),0,1)
			local on=a+d*along
			local off=((at-on)*flat).Magnitude
			if off<best and math.abs(at.Y-on.Y)<7 then
				best,where=off,{s=total+wide.Magnitude*along,forth=way:Dot(wide)>=0}
			end
			total+=wide.Magnitude
		end
		if not where then continue end
		-- The point on the floor so many studs before them, and past the end of it straight on.
		local function point(far)
			local s=where.s+(if where.forth then far else -far)
			for i=2,#line do
				local d=line[i]-line[i-1]
				local long=(d*flat).Magnitude
				if s<=long or i==#line then
					return line[i-1]+d*math.clamp(s/long,0,1)+(d*flat).Unit*(if s<0 then s elseif s>long then s-long else 0)
				end
				s-=long
			end
		end
		return if where.forth then total-where.s else where.s,point,if line.short then SHORT else VIEW
	end
	return nil
end

-- The lamps go out one after the other, from the far end of the passage to whoever has just
-- walked into it. By then nobody has met him. He is on his way (seek), and what they have
-- seen here is what it looks like every time that he comes.
local function dark(self)
	local c=self.ctx
	local n,h=c.night,c.hunter
	if n.act~=1 or not n.facts.fuse1 or n.kept.LampRun or c.finaleDark then return end
	self.fuseAt=self.fuseAt or c.now
	if c.now<self.fuseAt+FUSED or self.waved and c.now<self.waved+WAVES then return end
	if h:busy() or h.mode=="Chase" then return end
	-- He may be about to give the first warning at somebody else's locker.
	if h.task and h.task.kind=="Check" and h.task.row.slot then return end
	for slot,pace in self.paces do
		local p=c.crew[slot]
		-- Rate:real keeps the pause after a scene. A small noise can cost
		-- them the whole passage if it is counted as one too.
		if p.room~="" or pace.walked<.5 then continue end
		local left,point,least=Presence.passage(pace.at,pace.way)
		if not left or left<least then continue end
		local from,whose=point(BEGINS)+UP*1.6,"out"
		if h.position then
			-- He has been about for a while, and here he is before them. Then it begins where he is.
			local d=h.position-pace.at
			if d.Magnitude<=56 and d.Magnitude>=22 and (d*flat):Dot(pace.way)>0 then from,whose=h.position,"his"
			elseif d.Magnitude<80 then continue end
		end
		if not n.rate:real(c,REST) then return end
		rest(c,REST+6)
		self.waved,self.darkAt=c.now,c.now
		c.emit("ColdRun",from,tostring(c.now))
		c.trace("LampRun",p.slot.." / "..whose.." / "..math.floor(left))
		keep(c,"LampRun",whose)
		return
	end
end

-- He is sent for, until he has had the glass of a torch. It is the first act and nobody dies of
-- it, so it wants nothing of anybody: he comes to where one who is by himself is at work or has
-- just gone, and stands there listening. Whoever has run is hunted and it ends the same way.
-- Whoever is still has done well, and loses only the glass.
local SENT,DARK,AFTER,BOTH,ONCE_MORE,OFF,FAR=60,16,18,14,45,45,85
local LISTENS,ARM,PAST,NEXT,LEGS=1.1,7,5,30,3
local function robbed(self,row)
	local c,h=self.ctx,self.ctx.hunter
	local stands=row.stage=="Stand" and c.now>=row.at+LISTENS
	local best,near=nil,NEXT
	for _,p in c.crew do
		if not walking(p) or p.hide or p.waking or p.room~="" and c.grid:ward(p.room) then continue end
		local d=p.root.Position-UP*1.4-h.position
		if d.Magnitude<near and math.abs(d.Y)<4 then best,near=p,d.Magnitude end
	end
	if not best then return end
	-- Somebody he comes past on the way there is as good as the one he came for.
	local reaches=near<=(if stands then ARM else PAST) and h.physics:solidClear(h.position,best.root.Position)
	-- Still in reach, but too soon. Let him listen until the next look.
	local rate=c.night.rate
	if rate.lastBig and rate.elapsed<rate.lastBig+REST then
		if stands and reaches then row.untilAt=math.max(row.untilAt,c.now+.5) end
		return
	end
	if reaches then h.combat:warn(best) return end
	-- They have gone on a few steps meanwhile, and so does he.
	if not stands or self.legs>=LEGS or c.now<row.at+LISTENS+.7 then return end
	self.legs+=1
	self.sent=h.beats:visit({to=best.root.Position,near=3,listen={3.5,4.5},within=math.max(1.5,near/11)})
end
local function seek(self)
	local c=self.ctx
	local n,h=c.night,c.hunter
	if n.act~=1 or not n.facts.fuse1 or n.kept.Warned or c.finaleDark or c.shift and c.shift.armed then return end
	self.fuseAt=self.fuseAt or c.now
	local sent=self.sent
	if sent then
		if h.position and h.beats.row==sent and not h:busy() then robbed(self,sent) return end
		self.sent=nil
	end
	-- Soon after the dark. Without it some time after the fuse, and sooner when they have both of
	-- them: there is not much left of the act then.
	self.seekAt=self.seekAt or self.fuseAt+SENT
	if self.darkAt and not self.told then self.told,self.seekAt=true,math.min(self.seekAt,self.darkAt+DARK) end
	if n.facts.fuse2 and not self.both then self.both,self.seekAt=true,math.min(self.seekAt,c.now+BOTH) end
	if c.now<self.seekAt or h.held or h:busy() or h.beats.row or h.beats.over or h.senses.memory
		or h.mode=="Retreat" or not rested(c,AFTER) then return end
	local best,score
	for _,p in c.crew do
		if not walking(p) or p.hide or p.waking or p.room=="L09" or p.room~="" and c.grid:ward(p.room) then continue end
		local near=OFF
		for _,q in c.crew do
			if q~=p and walking(q) then near=math.min(near,(q.root.Position-p.root.Position).Magnitude) end
		end
		-- A hand on something is where it is, and will be there for a while. And he does not go
		-- past two of them to get to a third.
		local s=near+(if p.hold then 20 else 0)-(if h.position then (h.position-p.root.Position).Magnitude*.6 else 0)
		if not score or s>score then best,score=p,s end
	end
	if not best then return end
	local to=best.root.Position
	if not h.position then
		self.seekAt=c.now+4
		h.beats:summon(to,20,OFF)
		return
	end
	local gap=(h.position-to).Magnitude
	-- From the other end of the building he comes overhead. On foot they would be long gone.
	if gap>FAR and h.beats:above(to) then self.seekAt=c.now+1 return end
	self.seekAt=c.now+ONCE_MORE
	self.legs=1
	self.sent=h.beats:visit({to=to,near=3,listen={3.5,4.5},within=math.max(2,gap/11)})
	c.trace("Seek",best.slot.." / "..math.floor(gap))
end

local function alone(self,h)
	local c=self.ctx
	local n=c.night
	if not n.strings or (n.size or 1)<2 or n.act>=6 or c.finaleDark then return end
	for _,p in c.crew do
		local distance,other=math.huge,nil
		if walking(p) then
			for _,q in c.crew do
				if q==p or not walking(q) then continue end
				local d=(p.root.Position-q.root.Position).Magnitude
				if d<distance then distance,other=d,q end
			end
		end
		if not other then continue end
		if distance<=60 then self.isolated[p]=nil continue end
		self.isolated[p]=self.isolated[p] or c.now
		if c.now-self.isolated[p]<20 or c.real<(self.rejoinAt or 0) or h:busy()
			or h.held or h.beats.row or h.senses.memory or h.director:resting() then continue end
		local door,best=nil,math.huge
		for _,way in n.strings.ways do
			local a=(way.at-p.root.Position).Magnitude
			local b=(way.at-other.root.Position).Magnitude
			if a>10 and a<distance and b<distance and a+b<best then door,best=way,a+b end
		end
		-- Not on top of what somebody else of them has just had.
		if not door or not n.rate:holds("Apart") and not rested(c,REST-4) then continue end
		local at=n.rate:may(c,p,"Apart",{seconds=19,near=false})
		if not at or c.now<at then continue end
		local row=h.beats:visit({to=p.root.Position,stand=door.at+V(0,1.6,0),listen=14,within=4})
		if row then
			row.apart=true
			self.signal(p.player,"LastBoot",door.mid,"Apart",c.epoch)
			-- One visit for this separation. Let the crew get together
			-- before summoning him to the same work again.
			self.isolated[p]=math.huge
			self.rejoinAt=c.real+150
			return
		end
	end
end

-- Check the whole row first, so a gap or a corner never leaves a floating finger.
local function palms(c,high,along,reach)
	for i,axis in axes do
		if math.abs(axis:Dot(along))>.8 then continue end
		local points={}
		for j=0,3 do
			local start=high+along*(j*1.6)+V(0,.22*(j%2),0)
			local wall=workspace:Raycast(start,axis*reach,c.rays)
			if not wall or wall.Normal:Dot(axis)>-.98 then break end
			table.insert(points,wall.Position)
		end
		if #points<3 then continue end
		for _,pos in points do c.emit("WetPalm",pos,tostring(i)) end
		return true
	end
	return false
end

local function traces(self,at)
	local c=self.ctx
	if not self.touch then
		for _,pair in c.doors.list do
			if pair.mode~="Still" then continue end
			for _,door in {pair.a,pair.b} do
				if not door.passable and (door.sill.Position-at).Magnitude<6 and not c.grid:ward(c.roomAt(door.sill.Position)) then
					-- Breach can only open a route. Never close the other exit.
					if c.doors:breach(door.id) then self.touch=true end
					return
				end
			end
		end
	end
	if c.now<self.printAt then return end
	self.printAt=c.now+2
	if available and Entrance.palms(c,at,c.hunter.facing or axes[1]) then self.printAt=c.now+55 end
end

function Presence:step()
	local c=self.ctx
	if c.now<self.probe then return end
	self.probe=c.now+.25
	-- Give the Generator route first choice. Entrance can find a different
	-- wall if this row has a gap, and remembers the same row on a retry.
	local n=c.night
	if n and n.act==1 and n.facts.fuse1 and not n.kept.Palms then
		local entry=c.world.Navigation.L03toL05.Position
		if palms(c,entry+V(0,2.8,7),V(0,0,-1),10) then
			n.kept.Palms,self.printAt="wet",c.now+55
			c.checkpoint:mark(n:row())
		end
	end
	if available and not self.failed then
		local ok,why=pcall(Entrance.step,self)
		if not ok then
			self.failed=true
			warn("[BLACKOUT] Entrance / "..tostring(why))
		end
	end
	-- Whether he is in the building or not. A scene that breaks is left out, and the night goes on.
	for _,scene in Presence.Scenes do
		if self.broken and self.broken[scene.id] then continue end
		local ok,why=pcall(scene.run,self)
		if not ok then
			self.broken=self.broken or {}
			self.broken[scene.id]=true
			warn("[BLACKOUT] "..scene.id.." / "..tostring(why))
		end
	end
	if self.retry and c.now>=2.2 then
		self.retry=nil
		c.emit("LiftKnock",c.car.Position,tostring(c.epoch))
	end
	local h=c.hunter
	local at=h.position
	-- The next time that he comes from somewhere else, and it is news again.
	if not at or h.mode=="Dormant" or h.mode=="Recess" then self.wave=nil return end
	local nearest=math.huge
	for _,p in c.crew do
		if walking(p) then nearest=math.min(nearest,(p.root.Position-at).Magnitude) end
	end
	alone(self,h)
	if nearest>65 then self.wave=nil return end
	if not self.wave and nearest<=56 and not h.held then
		self.wave=true
		if c.now>=(self.waved or -math.huge)+WAVES then
			self.waved=c.now
			c.emit("ColdRun",at,tostring(c.now))
			-- That was the first of them, if somebody was where the lamps are.
			if n and n.act==1 and n.facts.fuse1 and not n.kept.LampRun then
				for _,p in c.crew do
					if walking(p) and p.room=="" and Presence.passage(p.root.Position,p.root.CFrame.LookVector) then
						self.darkAt=c.now
						rest(c,REST+6)
						keep(c,"LampRun","his")
						break
					end
				end
			end
		end
	end
	if not h.held and not c.finaleDark then traces(self,at) end
end
Presence.Scenes={
	{id="Strides",run=strides},{id="Owed",run=tidy},{id="Lamp run",run=dark},{id="Visit",run=seek},
	{id="Last boot",run=function(self) self:private() end},{id="Steps ahead",run=ahead},
}
return Presence
