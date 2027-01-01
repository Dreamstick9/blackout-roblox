-- The spine of the run. Six acts, one list of facts, and everything that has to
-- outlive a wipe. An act is a module of its own. This only knows what is done,
-- what is next, what the building is doing and how loud the crew has been.
--
-- For the act modules and the creature, all on ctx.night:
--   act 1..6, beat (facts done in this act, plus one), facts {name=true}
--   spent     seconds used up by attempts that ended badly
--   size      people connected when the act began. Scale by this and nothing else
--   mercy     restarts of this act so far
--   code      the four digits, a string, the same all night
--   fact(name, slot)         record it once. False if known already or too early
--   next()                   the first fact still missing, and its room or nil
--   wanted()                 the same, for advice. The cage again, once it is empty
--   progress()               somebody got somewhere. Facts and keep() say so already
--   lit()                    the room it will not walk into, with its lamps on, or nil
--   refuse(room, position)   says so, and stands it in that doorway to be seen
--   handled(name)            true when a loaded act module owns that fact
--   heat(amount)             add to 0-100 and return it. heat() only reads
--   drone(position, range)   something big is turning here. nil when it stops
--   admits()                 true once anything may walk, and since when
--   ringing()                where the wound clock is ringing now, or nil
--   dice(salt)               roll(first, last) for this seed, owing nobody a draw
--   absent(p)                true for somebody standing there with nobody at the keys
--   take()                   the lift has had its twenty seconds. True if The Climb has
--                            them now. ctx.climbing is true for as long as it does, and
--                            nothing else in here runs until it is not
-- ctx.cover(here) is the threshold a sound has to reach at the ear standing at
-- `here`: 8, or 20 under the pumps, more beside a turning wheel.
--
-- An act module has new(ctx), stage(act, facts), tick(dt) and snapshot(), and may
-- have save(), a short string handed back in night.kept[name] after a restart.
-- stage runs when an act begins and again on every way back into one, with every
-- load, drawer and body already home. snapshot() is a fresh table of what has
-- changed and when: all of the night goes out again whenever any of it differs.
--
-- For the clients, beside the acts' own: task is wanted(). lit is lit(). where is where(). plain is
-- {fact, room, code, asked} for a crew that is getting nowhere, and asked means only
-- if they ask again. A plain fact of "set" is where the number is being read out,
-- for somebody who has not earned the number.
local Rate=require(game:GetService("ReplicatedStorage").Blackout.Rate)
local Story=require(game:GetService("ReplicatedStorage").Blackout.StoryLine)
local Night={}
Night.__index=Night

local ACTS={
	{"fuse1","fuse2","seat1","seat2"},
	{"third1","third2","third3"},
	{"digits","code","glass","rack"},
	{"caged","vane","fan"},
	{"band"},
	{"lift"},
}
local ROOM={seat1="L03",seat2="L03",third1="L03",third2="L03",third3="L03",digits="L08",code="L07",glass="L02",rack="L02",
	caged="L05",vane="L04",fan="L06",band="L07",lift="L09"}
-- A later step cannot have happened without the earlier one.
local BEFORE={fuse2="fuse1",seat1="fuse1",seat2="seat1",third2="third1",third3="third2",code="digits",glass="code",rack="glass"}
-- Which module owns which facts, and the name its snapshot travels under.
local PARTS={
	{id="Search",key="search",facts=ACTS[1]},
	{id="Flywheel",key="wheel",facts=ACTS[2]},
	{id="Broadcast",key="dial",facts={"digits"}},
	{id="Reagents",key="rack",facts={"code","glass","rack"}},
	{id="Cage",key="cage",facts=ACTS[4]},
	{id="Nest",key="stir",facts=ACTS[5]},
	{id="Moment_L09",key="bay",facts={}},
	{id="Cameras",key="eyes",facts={}},
	-- The wash room off GammaB. It keeps the key of the rack and has no fact of its own.
	{id="Wash",key="wash",facts={}},
	{id="Signed",key="signed",facts={}},
	{id="Rider",key="rider",facts={}},
	{id="Before",key="before",facts={}},
	{id="HallGates",key="hallgates",facts={}},
	{id="Hats",key="hats",facts={}},
	{id="Cylinders",key="cylinders",facts={}},
	{id="Knife",key="knife",facts={}},
	{id="Handset",key="handset",facts={}},
	{id="Papers",key="papers",facts={}},
	{id="Strings",key="strings",facts={}},
	{id="DeadSet",key="deadset",facts={}},
	{id="LastTorch",key="lasttorch",facts={}},
	-- What the lift does with them once it has them. It has no fact of its own.
	{id="Climb",key="climb",facts={}},
}
Night.Acts=ACTS
local ACT_OF={}
for act,list in ACTS do for _,name in list do ACT_OF[name]=act end end

local HEARING,COVERED=8,20
local PUMP,PUMP_FROM,PUMP_TO=8,40,55
local AGAIN,FAULTS=3.2,3
-- Nobody is timed any more. The engine still wants a last instant.
local LAST=86400
-- Give a quiet survivor the full return interval before declaring a wipe.
local AWAY,ALONE=75,240
-- How long a phone goes on ringing with it up and standing over it.
local PESTERED=45
local LIFTED,YANKS,PATIENCE="fuse1",2,200
-- How much one sound says about a crew. Anything pulled that hard counts.
local LOUD={Gasp=8,Impact=6,Ask=3}
local AUDIBLE,YANK,YANK_HEAT=24,40,9
-- One hard pull is several beats of noise. A machine never stops making them.
local ONE_TURN=6
-- Longer than this and it is not a trail, it is somewhere else in the building.
local TRAIL=70
local EAR=Vector3.yAxis*1.6
local RUNNING,COOLING,HUSH=3.2,1.1,3
-- Seconds of getting nowhere before somebody says it plainly, and before they give
-- up the number as well. Hands on something count for a third of that.
local LOST,STUCK,BUSY=150,300,1/3
-- Two acts wait for it to walk into a room by itself. How long the crew stands about
-- in there with the lamps on before it shows them why it has not.
local DARK={caged="L05",band="L07"}
local GLARE,REFUSE,EMPTY={L05=45,L07=6},40,.2

local function present(name)
	local folder=script.Parent
	local module=if typeof(folder)=="Instance" then folder:FindFirstChild(name) else folder[name]
	return if module then require(module) else nil
end

local function connected(ctx)
	local n=0
	for _,p in ctx.crew do if p.connected then n+=1 end end
	return n
end

function Night.new(ctx)
	if ctx.night then return ctx.night end
	local world=ctx.world
	-- The three-room rig and a bare test floor keep the short shift.
	if ctx.rig or not world:GetAttribute("Detailed") or world:GetAttribute("Night")==false then return nil end
	local self=setmetatable({ctx=ctx,run=0,act=1,beat=1,facts={},size=1,mercy=0,code="0000",kept={},parts={},level=0,
		pumps={on=false,at=0},pumpAt=math.huge},Night)
	ctx.night=self
	-- Two numbers change from night to night. The rest is shared and frozen.
	ctx.rules=table.clone(ctx.rules)
	ctx.rules.Deadline=LAST
	ctx.cover=function(here) return self:cover(here) end
	local carry=ctx.noise
	ctx.noise=function(pos,range,kind,slot,source)
		self:hear(pos,range,kind,slot,source)
		if carry then carry(pos,range,kind,slot,source) end
	end
	self:fresh(ctx.seed or 0)
	return self
end

function Night:dice(salt)
	local state=((self.seed or 0)*7919+(salt or 0)*104729+17)%2147483646+1
	local function roll(first,last)
		state=state*48271%2147483647
		return first+state%(last-first+1)
	end
	for _=1,3 do roll(0,1) end
	return roll
end

-- What is written down ---------------------------------------------------------
local function list(facts)
	local out={}
	for _,names in ACTS do for _,name in names do if facts[name] then table.insert(out,name) end end end
	return table.concat(out," ")
end

-- A night nobody has walked yet.
function Night:fresh(seed)
	self.seed,self.run=seed,self.run+1
	-- Give the private scares a draw of their own, without sending the building seed.
	self.omens=self:dice(83)(1,65535)
	self.rate=Rate.new(self:dice(827))
	self.act,self.beat,self.mercy,self.spent=1,1,0,0
	self.facts,self.kept={},{}
	self.prints=nil
	self.idle,self.asks,self.told,self.about,self.been=0,0,nil,nil,{}
	self.spared,self.yanks,self.pulls,self.since=nil,0,{},nil
	local roll=self:dice(3)
	local digits={}
	for i=1,4 do
		local n=roll(1,9)
		-- Two of the same in a row sound like one, repeated.
		if n==digits[i-1] then n=n%9+1 end
		digits[i]=n
	end
	self.code=table.concat(digits)
	-- Every try has its eleven seconds and a half of dark at least, with him in it.
	self.ctx.rules.FinaleDark=6.5+self:dice(5)(0,4)*.5
	return self:row()
end

function Night:row()
	local kept={}
	for name,text in self.kept do kept[name]=text end
	-- Another server starts its clock at zero. A scene still playing ends here.
	for slot,at in self.rate.last do kept["Scene"..slot]=tostring(math.min(0,at-self.rate.elapsed)) end
	if self.rate.lastBig then kept.SceneAll=tostring(math.min(0,self.rate.lastBig-self.rate.elapsed)) end
	table.freeze(kept)
	return table.freeze({act=self.act,facts=list(self.facts),code=self.code,mercy=self.mercy,spent=self.spent,kept=kept})
end

function Night:load(row,seed)
	self:fresh(seed)
	if not row then return end
	self.act,self.code,self.mercy,self.spent=row.act,row.code,row.mercy,row.spent
	for name in string.gmatch(row.facts,"%S+") do self.facts[name]=true end
	for name,text in row.kept do self.kept[name]=text end
	for slot=1,4 do self.rate.last[slot]=tonumber(row.kept["Scene"..slot]) end
	self.rate.lastBig=tonumber(row.kept.SceneAll)
	for _,name in ACTS[self.act] do if self.facts[name] then self.beat+=1 end end
end

-- A copy off the wire or out of another server is checked before it is believed.
function Night.valid(row)
	if type(row)~="table" or type(row.act)~="number" or not ACTS[row.act] or type(row.facts)~="string"
		or type(row.code)~="string" or not string.match(row.code,"^[1-9][1-9][1-9][1-9]$")
		or type(row.mercy)~="number" or row.mercy<0 or row.mercy%1~=0 or type(row.spent)~="number" or not (row.spent>=0 and row.spent<math.huge)
		or type(row.kept)~="table" then return false end
	local facts={}
	for name in string.gmatch(row.facts,"%S+") do
		if not ACT_OF[name] or facts[name] or ACT_OF[name]>row.act then return false end
		facts[name]=true
	end
	for act,names in ACTS do
		local done=0
		for _,name in names do if facts[name] then done+=1 end end
		if act<row.act and done<#names or act==row.act and done==#names then return false end
	end
	for name,text in row.kept do
		if type(name)~="string" or type(text)~="string" or #text>600 then return false end
	end
	return true
end

-- Act modules ------------------------------------------------------------------
-- One that keeps failing is put away and the old work takes over its facts. A
-- broken act may be dull. It may not be the end of the run.
local function call(self,part,method,...)
	local module=part.it
	local work=module and module[method]
	if not work then return nil end
	local ok,result=pcall(work,module,...)
	if ok then return result end
	part.faults=(part.faults or 0)+1
	self.fault=part.id.." / "..method.." / "..tostring(result)
	if part.faults==1 or method~="tick" then warn("[BLACKOUT] "..self.fault) end
	self.ctx.trace("NightFault",self.fault)
	if method~="snapshot" and part.faults>=FAULTS or method=="stage" then
		-- A broken tick cannot take the last second of a catch away with it.
		if part.id=="Climb" and method=="tick" and module.on then
			local combat=self.ctx.hunter.combat
			if combat.strike and combat.strike.gripUntil then
				combat:update()
				-- Session owns a wipe. Leave the attempt in place for its restart.
				if combat.strike or self.ctx.standing()==0 then return nil end
			end
		end
		part.it=nil
		self[part.key]=nil
		if module.stop then
			-- Nobody is left up there with it broken. Whatever it had hold of goes back,
			-- the floor stays under them, and they are out.
			local owed=module.on or method=="stage" and self.act==6 and self.kept.Climb~=nil
			pcall(module.stop,module,true)
			self.ctx.climbing,self.climbed=nil,module
			if owed then self.out=true end
		end
		self.ctx.jobs:rearrange()
	end
	return nil
end

local function assemble(self)
	if self.assembled then return end
	self.assembled=true
	self.moments={}
	for i=1,9 do
		local id="L0"..i
		local ok,module=pcall(present,"Moment_"..id)
		if ok and module then self.moments[id]=module
		elseif not ok and typeof(script.Parent)=="Instance" then warn("[BLACKOUT] Moment_"..id.." / "..tostring(module)) end
	end
	-- Set Acts on the map to a list of names to rehearse with only those.
	local only=self.ctx.world:GetAttribute("Acts")
	for _,row in PARTS do
		local part={id=row.id,key=row.key}
		self.parts[row.id]=part
		if type(only)=="string" and not string.find(" "..only.." "," "..row.id.." ",1,true) then continue end
		local ok,why=pcall(function()
			local module=present(row.id)
			part.it=module and module.new(self.ctx)
		end)
		if not ok then
			self.fault=row.id.." / new / "..tostring(why)
			warn("[BLACKOUT] "..self.fault)
		end
		self[row.key]=part.it
	end
	-- One of them is somewhere to wake up.
	self.ctx.nest=self.ctx.nest or self.stir
end

local function each(self,method,...)
	for _,row in PARTS do call(self,self.parts[row.id],method,...) end
end

function Night:handled(name)
	for _,row in PARTS do
		if table.find(row.facts,name) then
			local part=self.parts[row.id]
			return part~=nil and part.it~=nil
		end
	end
	return false
end

-- Beginning and going back --------------------------------------------------------
-- Once per attempt, after the loads, drawers and jobs are back in their places.
-- Attempt time, shared even by somebody who missed the Act cue.
-- The second waits for Hollis to have said why, the third for the lamps to have gone out in
-- the middle of Dee, and the fifth for what goes by over their heads.
local OPEN_AFTER={6,14,26,12,15,12}
-- And all of it waits for the long ride, if there is a crew of them and one has it before him.
local RIDE=26
function Night:stage()
	assemble(self)
	self.rate:bind(self,table.clone(self.moments))
	local ctx=self.ctx
	if ctx.phase~="Active" then return end
	self.size=math.clamp(connected(ctx),1,4)
	self.level,self.quietAt,self.hum=0,0,nil
	self.spared,self.ticked,self.lostAt,self.aloneAt=nil,nil,nil,nil
	self.announced=false
	self.openAt=ctx.now+OPEN_AFTER[self.act]
	-- The act they ride down to. Back in The Climb nobody rides.
	self.rides=if self.size>1 and ctx.firstRide and not (self.act==6 and self.kept.Climb~=nil) then self.act else nil
	if self.rides then self.openAt+=RIDE end
	self.hint,self.plainAt=nil,nil
	self.idle,self.asks,self.told,self.about,self.been=0,0,nil,nil,{}
	self.glare,self.glareFor,self.refuseAt=nil,0,0
	self.emptied={}
	self.yanks,self.pulls=0,{}
	-- A crew coming back to a night with something in it finds it still there.
	self.since=if self.act>1 or self.facts[LIFTED] then 0 else nil
	self.pumpRoll=self:dice(70+(ctx.epoch or 0)*7)
	self.pumpAt=self.pumpRoll(PUMP_FROM,PUMP_TO)
	self.pumps={on=false,at=0}
	each(self,"stage",self.act,self.facts)
	ctx.jobs:replace()
	ctx.jobs:rearrange()
end

local function advance(self)
	local ctx=self.ctx
	while self.act<#ACTS do
		for _,name in ACTS[self.act] do if not self.facts[name] then return end end
		self.act+=1
		self.openAt=ctx.now+OPEN_AFTER[self.act]
		self.beat,self.mercy,self.spared=1,0,nil
		self.size=math.clamp(connected(ctx),1,4)
		self.since=self.since or ctx.now
		for _,p in ctx.crew do ctx.hands:mend(p) end
		ctx.trace("Act",tostring(self.act))
		ctx.emit("Act",nil,tostring(self.act))
		each(self,"stage",self.act,self.facts)
	end
end

local function tenth(n) return math.round(n*10)/10 end
-- The lamps come on and it is not there. What is there, one set for each of
-- them, goes from the generator's doorway to the closest it ever stood to that
-- person while they were busy. {slot, yaw, path={x,z,x,z,...}}, on the floor.
local function trails(self)
	local ctx,out=self.ctx,{}
	local actor=ctx.hunter
	local beats,nav=actor.beats,actor.nav
	if not beats or not beats.closest or not nav or not nav.entrance then return nil end
	for slot=1,4 do
		local p=ctx.crew[slot]
		local near=p and p.connected and beats:closest(p,2)
		if not near then continue end
		local at=near.position+EAR
		local door=nav:entrance(at,"L03",at)
		local points=door and nav:path(door,at,"All")
		if not points then continue end
		-- The map goes by way of its own corners. Nothing walked past the place
		-- and came back to it.
		local n=#points
		if n>=2 and nav.physics:corridor(points[n-2] or door,at,"All") then table.remove(points,n-1) end
		local path,length,last={tenth(door.X),tenth(door.Z)},0,door
		for _,point in points do
			length+=(point-last).Magnitude
			last=point
			table.insert(path,tenth(point.X))
			table.insert(path,tenth(point.Z))
		end
		if length<2 or length>TRAIL then continue end
		local face=near.facing
		table.insert(out,{slot=slot,yaw=math.round(math.atan2(-face.X,-face.Z)*100)/100,path=path})
	end
	return if out[1] then out else nil
end

function Night:fact(name,slot)
	local ctx=self.ctx
	local act=ACT_OF[name]
	if not act or act>self.act or self.facts[name] or ctx.phase~="Active" then return false end
	if BEFORE[name] then self:fact(BEFORE[name],slot) end
	self.facts[name]=true
	-- The rest of what was in it goes through it, every night, unless it has been swept up.
	if name=="fan" and self.kept.Moment_L06~="clear" then self.kept.Moment_L06,self.rate.fanAt="caught",ctx.now end
	self.beat+=1
	self:progress()
	local p=slot and ctx.crew[slot]
	ctx.emit("Fact",if p and p.root then p.root.Position else nil,name)
	ctx.trace("Fact",name.." / "..tostring(slot or "-"))
	-- Every lamp in the building, for as long as the first surge lasts.
	if name=="third3" then
		ctx.grid:respite(12)
		local ok,made=pcall(trails,self)
		if ok then self.prints=made else ctx.trace("NightFault","Prints / "..tostring(made)) end
	end
	advance(self)
	ctx.jobs:rearrange()
	ctx.checkpoint:mark(self:keep())
	ctx.dirty=true
	return true
end

-- Shift asks when the twenty seconds are up, and again at the start of the next try.
function Night:take()
	local part=self.parts.Climb
	return part~=nil and part.it~=nil and call(self,part,"take")==true
end
-- Out of the lift and on their feet again, for whatever comes next.
function Night:down(stand)
	if self.bay then call(self,self.parts.Moment_L09,"clear") end
	local part=self.parts.Climb
	self.out=nil
	if part and part.it then call(self,part,"stop",stand)
	elseif self.climbed then
		-- It broke, and its floor has been kept for them until now.
		pcall(self.climbed.stop,self.climbed)
		self.climbed=nil
	end
end

function Night:keep()
	self:progress()
	for _,row in PARTS do
		local text=call(self,self.parts[row.id] or row,"save")
		if type(text)=="string" and #text<=600 then self.kept[row.id]=text end
	end
	return self:row()
end

function Night:next()
	for _,name in ACTS[self.act] do
		if not self.facts[name] then return name,ROOM[name] or (self.search and self.search.where and self.search:where(name)) end
	end
	return nil
end

-- Getting nowhere --------------------------------------------------------------------
-- What to give advice about. The vane will not take while it is loose in the duct, so
-- once it has got out, shutting it in comes first again whatever is written down.
function Night:wanted()
	local name,room=self:next()
	if name=="fan" and self.cage and self.cage.draught=="loose" then return "vane",ROOM.vane end
	if name=="vane" and self.cage and self.cage.phase~="Held" then return "caged",ROOM.caged end
	if name=="rack" and self.wash and self.wash:locks() then return "key",nil end
	return name,room
end

function Night:progress()
	self.idle=0
end

function Night:lit()
	local name=self:wanted()
	local room=DARK[name]
	if not room or not (if name=="caged" then self.cage else self.stir) then return nil end
	return if self.ctx.grid:ward(room) then room else nil
end

-- It comes as far as the light does, and no further. They can see it not coming in.
function Night:refuse(room,at)
	local ctx=self.ctx
	if ctx.now<(self.refuseAt or 0) then return end
	self.refuseAt=ctx.now+REFUSE
	ctx.emit(if room=="L05" then "CageLit" else "NestLit",at,room)
	ctx.trace("TooLight",room)
	local h=ctx.hunter
	local beats=ctx.allowHunter~=false and type(h)=="table" and h.beats
	if beats and beats.visit and not h.held and not (h.senses and h.senses.memory) then beats:visit({to=at,stand="Door",listen={6,8},leave="Go"}) end
end

local function dazzled(self,dt)
	local ctx,room=self.ctx,self:lit()
	if room~=self.glare then self.glare,self.glareFor=room,0 end
	if not room then return end
	local there=false
	for _,p in ctx.crew do if p.connected and p.life=="Up" and p.room==room then there=true end end
	self.glareFor+=if there then dt else dt*EMPTY
	if self.glareFor<GLARE[room] then return end
	self:refuse(room,if room=="L05" then self.cage.sill else self.stir.hollow.Position)
end

-- One of them is at its wrist and the others keep the building quiet. If there are no
-- others, whether they have gone or only gone from the keys, then nothing goes off that
-- one pair of hands would have to be in two rooms for. And a thing left ringing with it
-- awake fetches it there and holds it there for good, so in the end it stops it itself.
local function soothe(self)
	local ctx,nest=self.ctx,self.stir
	if self.act~=5 or not nest or not nest.quiet then return end
	local here=0
	for _,p in ctx.crew do
		if p.connected and p.life=="Up" and p.root and p.root.Parent and not self:absent(p) then here+=1 end
	end
	if here<4 and nest.thirdRing then nest:quiet(nest.thirdRing) end
	if here<3 and nest.secondRing then nest:quiet(nest.secondRing) end
	local thing=nest.ringing
	if here<2 then
		if thing then nest:quiet(thing) end
		if nest.nextRacket then nest.nextRacket=math.max(nest.nextRacket,ctx.now+6) end
	elseif thing and nest.phase=="Awake" and ctx.now-nest.awakeAt>=PESTERED then nest:quiet(thing)
	-- And the next one waits, as the first did, for somebody to have a hand on the strap.
	elseif not thing and nest.phase=="Awake" then nest.nextRacket=nil end
end

-- Whoever has gone from the keys sets down what they were carrying, at their own feet.
-- There is only one of most things down here, and somebody else is going to need it.
local function handOver(self)
	local ctx=self.ctx
	if connected(ctx)<2 then return end
	for slot,p in ctx.crew do
		if not self:absent(p) or p.hide or not p.root or not p.root.Parent then self.emptied[slot]=nil
		elseif not self.emptied[slot] then
			self.emptied[slot]=true
			ctx.cargo:drop(p,true)
		end
	end
end

-- Whether this moment is one more of getting nowhere. Not while it is after somebody,
-- and not while everybody is in a locker or on the floor.
local function wasted(self)
	local ctx=self.ctx
	local h=ctx.hunter
	if ctx.allowHunter~=false and type(h)=="table" and h.position and (h:busy() or h.senses and h.senses.memory) then return 0 end
	local worth=0
	for _,p in ctx.crew do
		if not p.connected or p.life~="Up" or p.waking or p.hide or p.rejoining then continue end
		if p.hold then return BUSY end
		worth=1
	end
	return worth
end

-- Nobody is proud for ever. Whoever keeps being sent back is told, and so is
-- whoever is only lost, which is the commoner thing and the duller one. One is how
-- it is done, and two is the number as well.
local function due(self)
	return if self.mercy>=3 or self.idle>=STUCK then 2 elseif self.mercy>=1 or self.idle>=LOST then 1 else 0
end
local function advise(self,dt)
	local ctx=self.ctx
	local name=self:wanted()
	if name~=self.about then
		self.about,self.asks,self.told=name,0,nil
		self.hint,self.plainAt=nil,nil
	end
	-- Looking somewhere new is not being lost, as long as there is a search on.
	if name=="fuse1" then
		for _,p in ctx.crew do
			if p.connected and p.room~="" and not self.been[p.room] then
				self.been[p.room]=true
				self:progress()
			end
		end
	end
	local free=wasted(self)
	self.idle+=dt*free
	local told=due(self)
	-- New rooms reset idle. On a numbered drawer deal Dispatch can still
	-- sign for one after three minutes. Wait out danger and busy hands.
	local searching=name=="fuse1" and self.signed and self.search and not self.told and free==1
	if searching and ctx.now>=180 and told==0 and self.search:sign() then
		told=1
	end
	local remind=self.idle>=(if name=="fuse1" then 130 else 75) or searching and ctx.now>=160
	if name and not self.hint and told==0 and remind then
		self.hint=name
		ctx.dirty=true
	end
	if not name or told<=(self.told or 0) then return end
	local news=not self.told or name=="digits"
	self.told=told
	if news then
		self.plainAt=ctx.now+5
		ctx.emit("Plain",nil,name)
	end
	ctx.trace("Plain",name.." / "..told)
	ctx.dirty=true
end

-- Pickup facts survive a wipe, but the belt does not.
local function recovery(self)
	local ctx=self.ctx
	if self.act~=1 or not ctx.cargo then return nil end
	for index,id in {"Triangle","Square"} do
		local item=ctx.cargo.records[id]
		local fact="fuse"..index
		if self.facts[fact] and item and item.state=="Loose" then
			local at=item.pose.Position+Vector3.yAxis*.4
			local room=ctx.roomAt(at)
			local passage=room==""
			if passage then
				local best=math.huge
				for name,part in ctx.rooms do
					local offset=part.CFrame:PointToObjectSpace(at)
					local half=part.Size*.5
					local distance=(offset-offset:Min(half):Max(-half)).Magnitude
					if distance<best then room,best=name,distance end
				end
			end
			return {fact=fact,room=room,recover=true,passage=passage}
		end
	end
	return nil
end

-- Where a fuse is to be looked for: {room, id}, with out once it lies there to be taken and
-- loose when somebody had it and has lost it. Everything else has its place for good, and the
-- page knows it.
function Night:where()
	local lost=recovery(self)
	if lost then
		return {room=lost.room,id=if lost.fact=="fuse1" then "Triangle" else "Square",loose=true,passage=lost.passage or nil}
	end
	local name=self:next()
	local search=self.search
	if name~="fuse1" and name~="fuse2" or not search or not search.target then return nil end
	local room,id=search:target(name)
	local key=if name=="fuse1" then "Triangle" else "Square"
	local item=self.ctx.cargo and self.ctx.cargo.records[key]
	if item and item.state=="Loose" then
		local at=self.ctx.roomAt(item.pose.Position+Vector3.yAxis*.4)
		return {room=if at~="" then at else room,id=key,out=true}
	end
	return if room then {room=room,id=id} else nil
end

function Night:plain()
	local lost=recovery(self)
	if lost then return lost end
	local name,room=self:wanted()
	-- What has been said is not taken back because they have found their feet since.
	local told=math.max(due(self),if name==self.about then self.told or 0 else 0)
	-- The first fuse is a search. Asking twice is not one.
	local asked=told==0 and name==self.about and self.asks>=1 and name~="fuse1"
	if name=="fuse1" and room and (self.hint==name or told>0) then
		local item=self.ctx.cargo.records.Triangle
		if item and item.state=="Loose" then return {fact=name,room=room,tray=true} end
	end
	if not name or told==0 and not asked then return nil end
	-- A drawer not yet opened has no cargo to name a room for.
	if name=="fuse1" and not room then
		local target=self.search and self.search.nextDrawer and self.search:nextDrawer()
		return if target then {fact=name,room=target,search=true} else nil
	end
	if name=="digits" and told<2 then return {fact="set",room=room,asked=asked or nil} end
	return {fact=name,room=room,code=if name=="digits" or name=="code" then self.code else nil,asked=asked or nil}
end

-- What the building gives away -----------------------------------------------------
function Night:running(now)
	return now>=self.pumpAt and now<self.pumpAt+PUMP
end

function Night:cover(here)
	local ctx=self.ctx
	local level=(if self:running(ctx.now) then COVERED else HEARING)+math.min(4,self.mercy)
	local hum=self.hum
	if hum and here then level=math.max(level,hum.range-(hum.position-here).Magnitude-10) end
	return level
end

function Night:drone(position,range)
	self.hum=if position and range and range>0 then {position=position,range=range} else nil
end

function Night:heat(amount)
	if amount and amount~=0 then
		self.level=math.clamp(self.level+amount,0,100)
		if amount>0 then self.quietAt=self.ctx.now+HUSH end
	end
	return self.level
end

-- Everything loud passes here on its way to the ear.
function Night:hear(pos,range,kind,slot,source)
	local ctx=self.ctx
	if ctx.phase~="Active" or ctx.preparing or ctx.climbing then return end
	if kind=="Ask" and self:wanted()==self.about then
		self.asks+=1
		ctx.dirty=true
	end
	local worth=if range>=AUDIBLE then LOUD[kind] else nil
	if kind=="Haul" and range>=YANK and source then
		local spot=self.search and self.search.owns and self.search:owns(source)
		local last=self.pulls[source]
		if not last or not spot and ctx.now-last>=ONE_TURN then
			worth,self.pulls[source]=YANK_HEAT,ctx.now
			if spot then
				self.yanks+=1
				if not self:admits() then self.search:answer(pos,self.yanks) end
			end
		end
	end
	if worth then self:heat(worth) end
end

-- Nothing walks until somebody has a fuse, or has asked for it.
function Night:admits()
	if not self.since then
		local now=self.ctx.now
		if self.act>1 or self.facts[LIFTED] then self.since=now
		elseif self.yanks>=YANKS then self.since=now
		elseif now>=PATIENCE then self.since=PATIENCE end
	end
	return self.since~=nil,self.since
end

function Night:ringing()
	local search=self.search
	return if search and search.ringing then search:ringing() else nil
end

local function pump(self,now)
	local ctx=self.ctx
	local shown=self.pumps
	if not shown.on and now>=self.pumpAt and ctx.shift and ctx.shift.started then
		-- The winch takes the whole feed. The pumps wait for it.
		self.pumpAt=now+5
		return
	end
	if not shown.on and now>=self.pumpAt then
		self.pumps={on=true,at=self.pumpAt}
		ctx.emit("Pumps",nil,"On")
	end
	if self.pumps.on and now>=self.pumpAt+PUMP then
		self.pumps={on=false,at=self.pumpAt+PUMP}
		self.pumpAt+=self.pumpRoll(PUMP_FROM,PUMP_TO)
		ctx.emit("Pumps",nil,"Off")
	end
end

-- What is on the speakers. Eight of them come in every night, in the order that is in
-- StoryLine, with the power or without it, and one more for each room that somebody lights
-- without having to. Which have spoken is written down as the act, the room and the tape,
-- "1L03hollis1 3L08marsh1". The clients play it, and nothing hears it.
--
-- A night from before there were names in it goes on as it was. There the speaker on a board
-- says one thing: the first time that its room has the power and somebody is in there. The bay
-- has what is left over from the start, and that is not anybody sending it there. In the last
-- act it is where they have to come back to, whoever lit it, but it does not begin on somebody
-- who is only just being put down in it again, and not once they have hold of the lever.
local LANDED,SETTLED=14,6
-- One that they were in the middle of when they were taken goes on once they are on their
-- feet and have had a look round. Voice does that, and this is how long it is about it.
local RESUMES=5
local function unnamed(self)
	local ctx,grid=self.ctx,self.ctx.grid
	local room,list=grid.primary,self.kept.Fed or ""
	if self.act==1 then
		room="L01" -- One board still has its own battery.
	elseif not self.facts.third3 then return end
	if string.find(list,room,1,true) or ctx.shift and ctx.shift.started then return end
	if room=="L09" and (if self.act<6 then not grid.previous or grid.previous==room else ctx.now<LANDED) then return end
	for _,p in ctx.crew do
		if p.connected and p.life=="Up" and p.room==room then
			self.kept.Fed=(if list=="" then "" else list.." ")..self.act..room
			ctx.dirty=true
			return
		end
	end
end
-- Read the list again only when somebody has written on it.
local function tapes(self)
	local tale=self.tale
	if not tale.said or tale.read~=self.kept.Fed then
		local heard,said,named=Story.read(self.kept.Fed)
		local spent={}
		for _,row in heard do
			local of=Story.Of[row.id]
			if of and not of.spine then spent[row.room]=true end
		end
		tale.read,tale.said,tale.named,tale.spent=self.kept.Fed,said,named,spent
	end
	return tale.said,tale.named,tale.spent
end
local function speakers(self)
	local ctx,now=self.ctx,self.ctx.now
	local power=ctx.grid.primary
	local tale=self.tale
	if not tale or tale.run~=self.run or tale.epoch~=ctx.epoch then
		local cut=tale~=nil and tale.feed==self.kept.Fed and tale.till~=nil and tale.last<tale.till and tale.long or nil
		tale={run=self.run,feed=self.kept.Fed,epoch=ctx.epoch,since={},free=if (self.rides or 1)>1 then RIDE+SETTLED elseif (ctx.epoch or 1)>1 then SETTLED else 0,power=power,act=self.act}
		if cut then
			tale.long,tale.till=cut,now+RESUMES+Story.Warm+cut+1
			tale.free=tale.till-1+Story.Apart
		end
		-- What was done before they were put down is not news.
		for name in self.facts do tale.since[name]=-math.huge end
		self.tale,self.passing=tale,nil
	end
	tale.last=now
	-- He does not say whose the ticking is before it has gone by.
	local passing=self.passing
	if self.act==5 and passing and self.openAt and self.openAt<passing+1 then
		self.openAt=passing+1
		ctx.dirty=true
	end
	local said,named,spent=tapes(self)
	if not named then return unnamed(self) end
	if power~=tale.power then tale.power,tale.fresh=power,true end
	local rooms,hands,there={},{},false
	for _,p in ctx.crew do
		if not p.connected or p.life~="Up" then continue end
		there=true
		if p.room and p.room~="" then rooms[p.room]=true end
		if p.hold and p.hold.id then hands[p.hold.id]=true end
	end
	if not there then return end
	local h=ctx.hunter
	local shift=ctx.shift
	local lever=shift~=nil and shift.started~=nil and shift.started~=false
	if self.act==6 and rooms.L09 then tale.bay=tale.bay or now end
	local n={act=self.act,facts=self.facts,size=self.size,said=said,since=tale.since,rooms=rooms,hands=hands,power=power,order=self.openAt,
		rag=self.kept.Rag,shown=self.rider and self.rider.shown,bay=tale.bay and now-tale.bay,
		lever=lever,free=tale.free,fresh=tale.fresh,spent=spent,
		hot=ctx.finaleDark or ctx.allowHunter~=false and type(h)=="table" and (h.mode=="Chase" or h.combat and h.combat.strike) and true or false}
	Story.mark(n,now)
	local row,room=Story.due(n,now)
	if not row then row,room=Story.extra(n,now) end
	if not row then return end
	self.kept.Fed=Story.write(self.kept.Fed,if row.spine then row.act else self.act,room,row.id)
	tale.feed=self.kept.Fed
	tale.free=now+Story.Warm+row.seconds+Story.Apart
	if room==power then tale.fresh=nil end
	if row.spine then tale.long,tale.till=row.seconds,now+Story.Warm+row.seconds+1 end
	ctx.dirty=true
end
-- Whether somebody is being told something that every night has in it. Nothing else begins
-- then: from the first word of it until a second after the last.
function Night:talking()
	local ctx,now,tale=self.ctx,self.ctx.now,self.tale
	if ctx.phase~="Active" or ctx.climbing then return false end
	if tale and tale.run==self.run and tale.epoch==ctx.epoch then
		if tale.till and now<tale.till then return true end
		local lamps=tale.since.third3
		if lamps and now>=lamps+Story.Lamps[1] and now<lamps+Story.Lamps[2] then return true end
	end
	local open=self.openAt
	return open~=nil and now>=open and now<open+Story.Orders[self.act]+1
end

-- A late visitor needs room for both the quiet and the words. Speakers
-- run after the pump, so the next tape could be sent in this very tick.
function Night:labGap(seconds)
	local now,tale=self.ctx.now,self.tale
	if not tale or self:talking() or tale.till and now<tale.till then return false end
	local said,named=tapes(self)
	return named and (said.reyes3 or now+seconds<=tale.free+Story.Warm)
end

-- Session slices a frame at exact edges. Whoever calls, once per instant.
function Night:tick(dt)
	local ctx=self.ctx
	local now=ctx.now
	if ctx.phase~="Active" or self.ticked==now then return end
	self.ticked=now
	self.rate:step(ctx,self.act,dt)
	local fan=self.moments and self.moments.L06
	if fan and self.kept.Moment_L06=="caught" and self.facts.fan then
		local ok,why=pcall(fan.step,self)
		if not ok then
			self.moments.L06=nil
			ctx.trace("NightFault","Moment_L06 / "..tostring(why))
		end
	end
	if ctx.climbing then
		self.announced=true
		call(self,self.parts.Climb,"tick",dt)
		return
	end
	if not self.announced then
		self.announced=true
		ctx.emit("Act",nil,tostring(self.act))
	end
	pump(self,now)
	local running=0
	for _,p in ctx.crew do
		if p.connected and p.life=="Up" and p.sprint and (p.speed or 0)>16
			and (self.act==1 or (p.going or 0)>16) then running+=1 end
	end
	-- Four runner-seconds in the open are enough for an interception.
	-- Under the pumps only the old, slower build-up gets through.
	if running>0 then
		local rate=if self.act==1 or self:running(now) then RUNNING else 10+math.min(3,self.act-2)
		self:heat(rate*running*dt)
	elseif now>=self.quietAt then self.level=math.max(0,self.level-COOLING*dt) end
	self:admits()
	each(self,"tick",dt)
	soothe(self)
	handOver(self)
	advise(self,dt)
	dazzled(self,dt)
	speakers(self)
end

-- Falling and getting up -------------------------------------------------------------
function Night:absent(p)
	return p.connected and p.life=="Up" and self.ctx.real-(p.stirred or 0)>=AWAY
end
-- Somebody is on the floor, and nobody who is still standing is there to come.
function Night:deserted()
	local ctx,fallen=self.ctx,false
	for _,p in ctx.crew do
		if not p.connected then continue end
		if p.life=="Down" or p.life=="Dead" then
			fallen=true
		-- A body arriving after the wait is not a return until its player is ready.
		elseif not p.rejoining and (p.hide or not self:absent(p)) then
			self.aloneAt=nil
			return false
		end
	end
	if not fallen then self.aloneAt=nil return false end
	self.aloneAt=self.aloneAt or ctx.now
	return ctx.now>=self.aloneAt+ALONE
end
-- The ones who went between two bodies and were waited for.
function Night:giveUp()
	local ctx=self.ctx
	for _,p in ctx.crew do if p.connected and p.life=="Up" then p.stirred=-math.huge end end
	self.aloneAt=ctx.now-ALONE
end

-- Shift asks before settling an empty lift. A kill always counts.
function Night:spare() return false end

-- Everybody is down. What was done stays done.
function Night:lost()
	if self.lostAt then return end
	self.lostAt=self.ctx.real
	self.mercy+=1
	-- Seconds of the night already behind them, for whoever asks at the end.
	self.spent+=self.ctx.now
	-- NightKeep may need the open entry before the lift goes back up.
	self.ctx.checkpoint:mark(self:keep())
end

-- Session calls this after every frame, whatever the phase. The lift goes back
-- up for them by itself.
function Night:pulse()
	local ctx=self.ctx
	-- From the last of the way up it is at once. Nobody has sat still to lose anything.
	local wait=self.climb and self.kept.Climb and self.climb.Again or AGAIN
	if ctx.phase~="Lost" or not self.lostAt or ctx.real<self.lostAt+wait-1e-6 then return end
	local here=false
	for _,p in ctx.crew do
		if p.connected and p.root and p.root.Parent then here=true end
	end
	if not here then return end
	local previous=self.rate
	local ok,reason=ctx.checkpoint:again()
	if not ok then
		if self.refused~=reason then ctx.trace("Again",tostring(reason)) end
		self.refused,self.lostAt=reason,ctx.real
		return
	end
	self.refused=nil
	self.rate:resume(previous)
	ctx:reset("Active")
	ctx.emit("Start",ctx.car.Position,"L09")
end

function Night:snapshot()
	local facts={}
	for name in self.facts do facts[name]=true end
	local out={act=self.act,beat=self.beat,facts=facts,pumps=self.pumps,size=self.size,prints=self.prints}
	if self.ctx.phase~="Active" then return out end
	-- Whoever heard it wrote it down.
	if self.facts.digits then out.code=self.code end
	out.omens,out.fed=self.omens,self.kept.Fed or ""
	out.rate=self.rate:snapshot()
	out.rooms=self.rate:rooms(out.rate)
	if out.rooms.L06 then out.rooms.L06.release=self.rate.fanAt end
	out.openAt,out.hint,out.plainAt=self.openAt,self.hint,self.plainAt
	out.task,out.lit,out.plain=self:wanted(),self:lit(),self:plain()
	if not self.ctx.climbing then out.where=self:where() end
	-- There is nobody to be told anything in there.
	if self.ctx.climbing then out.hint,out.plainAt,out.lit,out.plain=nil,nil,nil,nil end
	for _,row in PARTS do
		out[row.key]=call(self,self.parts[row.id] or row,"snapshot")
	end
	return out
end

return Night
