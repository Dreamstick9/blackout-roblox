--!nonstrict
-- Act two, the second third. The engine has three cylinders and thumps three times in
-- every turn. The day shift left one of them open, and the first third is what blows it:
-- from there on one thump of the three is a spit of air, dust stands over that lid, and a
-- lap of the wheel is worth a fiftieth of what it was.
--
-- There is a lever for each at the far end of the engine. Each of them has two ends and
-- hangs at one, and no two are worn to the same angle, so looking at them says nothing. A
-- lever that is pulled the other way opens one, and the same lever again shuts it. When all
-- three are shut that is that, for the whole night.
--
-- What spits brings him, and he stands with his ear to it, where the hand has to go. That
-- is Flywheel's. It asks two things in here:
--   leak()    what a lap is worth, 1 or .02
--   whole()   true once all three are shut
-- and is told when the last of them is: wheel:sound().
--
-- Nobody is kept here. After a hundred seconds it jams shut by itself, with a bang.
--
-- Cues: CylinderOpen(pos,"n") it has blown. CylinderTurn(pos,"n 1 slot") a lever is at its
-- other end, 1 for open and 0 for shut. CylinderJam(pos,"n") by itself.
local Kit=require(script.Parent.NightShellKit)
local Cylinders={}
Cylinders.__index=Cylinders
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local RGB,M=Color3.fromRGB,Enum.Material
local rad=math.rad
local ROOM,N="L03",3
-- Where a hand goes, and the end of the engine that they are bolted to.
local LEVERS={V(82.3,10,-110.6),V(83.3,10,-110.6),V(84.3,10,-110.6)}
local FACE=-110.33
local LIDS={V(82.33,12.25,-108.9),V(83.32,12.25,-108.9),V(84.3,12.25,-108.9)}
local WORTH,BANG=.02,56
-- Seconds with a quiet hand and with one in a hurry.
local PULL,YANK=2.5,1
-- How long it spits before it has had enough, with somebody in the room. The seconds with a
-- hand on a lever are not in it.
local JAMS=100
-- Somebody who is at it is not lost, and is told nothing.
local PATIENT=45
-- More than two of them hear more of it, and can be in two places.
local MANY=3
-- The two ends of each, in degrees off upright and out from the engine. Which of the two
-- is open is dealt.
local ENDS={{10,49},{21,62},{3,38}}
-- The hand is on it for as long as it takes to open. Then it is a lever again.
local AGAIN=.45
local REACH=.92
Cylinders.Levers,Cylinders.Lids,Cylinders.Worth,Cylinders.Jams=LEVERS,LIDS,WORTH,JAMS

-- The steel --------------------------------------------------------------------------------
local iron,oiled,worn,red=RGB(58,57,52),RGB(41,40,37),RGB(128,121,104),RGB(104,46,34)
local function frame(i,degrees)
	local at=LEVERS[i]
	return C(at.X,at.Y-REACH,at.Z)*A(rad(-degrees),0,0)
end
local function build(i)
	local at=LEVERS[i]
	local out=at.Z-FACE
	local s=Kit.open("Cylinder"..i,C(at.X,at.Y-REACH,FACE),40+i)
	-- A cock on the end of the casting, the plate that its lever goes round, and the pipe
	-- out of it that goes up to the lid.
	s:box("Foot",V(.44,.52,.06),C(0,0,-.03),iron)
	for _,y in {-.19,.19} do for _,x in {-.15,.15} do s:disc("Bolt",.035,.05,C(x,y,-.075),worn) end end
	s:box("Body",V(.20,.26,.20),C(0,0,-.15),iron)
	s:box("Quadrant",V(.035,.44,.60),C(-.13,.25,-.42),oiled)
	for _,y in {.12,.40} do s:roll("Stop",.03,.10,C(-.09,y,-.68),worn) end
	s:rod("Drain",V(.06,-.12,-.16),V(.12,-1.45,-.12),.045,oiled)
	s:rod("Feed",V(.06,.12,-.10),V(.06,2.5,-.06),.05,oiled)
	s:box("Stain",V(.34,1.1,.012),C(.12,-1,-.006),RGB(30,28,25),M.SmoothPlastic).Transparency=.25
	local lever=s:child("Lever")
	local core=s:roll("Pin",.075,.30,C(0,0,out),worn,nil,lever)
	s:roll("Hub",.13,.12,C(.02,0,out),iron,nil,lever)
	s:box("Arm",V(.07,REACH-.1,.13),C(.02,(REACH-.1)*.5,out),iron,nil,lever)
	-- Red once. Two shifts a day have had the paint off where a palm goes.
	s:box("Paint",V(.075,.28,.14),C(.02,.28,out),red,M.SmoothPlastic,lever)
	local knob=s:roll("Knob",.10,.36,C(.02,REACH,out),worn,nil,lever)
	s:mover(lever,core,"Spin",Vector3.xAxis,0)
	s:grip(lever,C(0,REACH,out),knob)
	return s.model,lever
end
-- Which end it is at, and which way it goes from there. A lever at its other end is a new
-- thing to a hand, so what is written on the steel is written again.
local function set(self,i,open)
	local row=self.levers[i]
	local from,to=self.ends[i][if open then 2 else 1],self.ends[i][if open then 1 else 2]
	local home=frame(i,from)*row.core
	row.lever:SetAttribute("Home",home)
	row.lever:SetAttribute("Axis",home:VectorToObjectSpace(Vector3.xAxis))
	row.lever:SetAttribute("Travel",rad(from-to))
	row.at=frame(i,from)*C(0,REACH,0)
	row.lever:SetAttribute("Handle",C(row.at.Position))
	row.lever:PivotTo(home)
end

function Cylinders.new(ctx)
	local self=setmetatable({ctx=ctx,act=0,levers={},open={},ends={},again={}},Cylinders)
	for i=1,N do
		local model,lever=build(i)
		-- Everything is measured from upright.
		self.levers[i]={model=model,lever=lever,core=frame(i,0):ToObjectSpace(lever.PrimaryPart.CFrame).Rotation}
		self.ends[i]=ENDS[i]
		set(self,i,false)
		model.Parent=ctx.world.Scenery
	end
	return self
end

-- Hands -------------------------------------------------------------------------------------
local function ungrip(self,i)
	local ctx=self.ctx
	local id="Cylinder"..i
	local part=ctx.handles[id]
	if not part then return end
	ctx.haul:remove(id)
	ctx.handles[id]=nil
	part:Destroy()
end
local function grip(self,i)
	local ctx=self.ctx
	local id="Cylinder"..i
	ungrip(self,i)
	local part=Instance.new("Part")
	part.Name=id
	part.Size,part.Transparency=V(.36,.36,.36),1
	part.CFrame=C(self.levers[i].at.Position)
	part.Anchored,part.CanCollide,part.CanTouch,part.CanQuery,part.CastShadow=true,false,false,false,false
	part:SetAttribute("Room",ROOM)
	part.Parent=ctx.world.Handles
	ctx.handles[id]=part
	ctx.haul:add(id,{solver="Slide",part=part,catch=false,hands=1,at=0,seconds=PULL,hurried=YANK,label="Pull the lever",room=ROOM,
		can=function(p) return ctx.night.act==2 and p.life=="Up" end,
		onDone=function(_,p) self:turn(i,p) end})
end
local function clear(self)
	for i=1,N do ungrip(self,i) end
	table.clear(self.again)
end

local function count(self)
	local n=0
	for i=1,N do if self.open[i] then n+=1 end end
	return n
end
function Cylinders:leak()
	return if self.begun and not self.over and self.act==2 and count(self)>0 then WORTH else 1
end
function Cylinders:whole()
	return self.over==true
end

-- What is written down ----------------------------------------------------------------------
local function bit(v) return if v then "1" else "0" end
function Cylinders:save()
	if self.over then return "over" end
	if not self.begun then return "" end
	return ("open=%s%s%s;left=%d"):format(bit(self.open[1]),bit(self.open[2]),bit(self.open[3]),math.ceil(self.left))
end
local function recall(self)
	local text=self.ctx.night.kept.Cylinders or ""
	self.over,self.begun,self.left=text=="over",false,JAMS
	table.clear(self.open)
	local open,left=string.match(text,"^open=([01][01][01]);left=(%d+)$")
	if not open or not string.find(open,"1",1,true) then return end
	self.begun=true
	-- Whoever comes back to it has time to try all three.
	self.left=math.clamp(tonumber(left),40,JAMS)
	for i=1,N do self.open[i]=string.sub(open,i,i)=="1" end
end

local function mark(self)
	local ctx=self.ctx
	ctx.night:progress()
	ctx.checkpoint:mark(ctx.night:keep())
	ctx.dirty=true
end

-- All three. Nobody can open one again: they are home, and that is over.
local function shut(self)
	self.over=true
	local wheel=self.ctx.night.wheel
	if wheel and wheel.sound then wheel:sound() end
end

function Cylinders:turn(i,p)
	local ctx=self.ctx
	if self.over then return end
	self.open[i]=not self.open[i]
	-- It shows its other end as soon as there is no hand on it.
	self.again[i]=ctx.now+AGAIN
	ctx.emit("CylinderTurn",LIDS[i],i.." "..bit(self.open[i]).." "..(if p then p.slot else 0))
	ctx.trace("Cylinder",i..(if self.open[i] then " open / " else " shut / ")..(if p then p.slot else 0))
	if count(self)==0 then shut(self) end
	mark(self)
end

-- The first third is in, and something at the far end lets go.
local function blow(self)
	local ctx=self.ctx
	self.begun,self.left=true,JAMS
	local roll=ctx.night:dice(613)
	local list={1,2,3}
	for _=1,if ctx.standing()>=MANY then 2 else 1 do
		local i=table.remove(list,roll(1,#list))
		self.open[i]=true
		ctx.emit("CylinderOpen",LIDS[i],tostring(i))
		ctx.trace("Cylinder",i.." has blown")
	end
	for i=1,N do
		set(self,i,self.open[i]==true)
		grip(self,i)
	end
	mark(self)
end

local function jam(self)
	local ctx=self.ctx
	local at
	for i=1,N do
		if not self.open[i] then continue end
		self.open[i]=false
		at=LIDS[i]
		ctx.emit("CylinderJam",at,tostring(i))
	end
	clear(self)
	for i=1,N do set(self,i,false) end
	ctx.trace("Cylinder","Jammed")
	shut(self)
	if at then ctx.noise(LEVERS[2]-V(0,3,1.8),BANG,"Haul",nil,"Cylinder") end
	mark(self)
end

-- Beginning and going back -------------------------------------------------------------------
function Cylinders:stage(act,facts)
	local ctx=self.ctx
	if self.epoch==ctx.epoch and self.act==act and self.run==ctx.night.run then return end
	self.epoch,self.act,self.run,self.facts=ctx.epoch,act,ctx.night.run,facts
	clear(self)
	recall(self)
	-- A different end is the open one, from lever to lever and from night to night.
	local roll=ctx.night:dice(617)
	for i=1,N do self.ends[i]=if roll(0,1)==1 then ENDS[i] else {ENDS[i][2],ENDS[i][1]} end
	-- A crew that has got past this has no use for it.
	if act>2 or facts.third2 then self.over=true table.clear(self.open) end
	for i=1,N do
		set(self,i,self.open[i]==true)
		if act==2 and self.begun and not self.over then grip(self,i) end
	end
	self.askAt=0
end

function Cylinders:tick(dt)
	if self.act~=2 or not self.facts then return end
	local ctx=self.ctx
	local now=ctx.now
	for i,at in self.again do
		if now<at then continue end
		self.again[i]=nil
		set(self,i,self.open[i]==true)
		if self.over then ungrip(self,i) else grip(self,i) end
	end
	if self.over then
		-- The other two are only iron now.
		for i=1,N do if not self.again[i] then ungrip(self,i) end end
		return
	end
	if self.facts.third2 then
		self.over=true
		table.clear(self.open)
		return
	end
	if not self.facts.third1 then return end
	if not self.begun then blow(self) return end
	-- Only while somebody is in there to hear it. The walk back from the lift is not in it.
	local working=true
	for slot=1,4 do
		local p=ctx.crew[slot]
		if p and p.connected and p.life=="Up" and p.room==ROOM then working=false break end
	end
	for i=1,N do
		local row=ctx.haul.rows["Cylinder"..i]
		if row and #row.hands>0 then working=true end
	end
	if not working then self.left-=dt end
	if self.left<=0 then jam(self) return end
	if now>=(self.askAt or 0) then
		self.askAt=now+PATIENT
		ctx.night:progress()
	end
end

-- Which of them can be heard. The levers say nothing.
function Cylinders:snapshot()
	if not self.begun or self.over or self.act~=2 then return {} end
	return {open=bit(self.open[1])..bit(self.open[2])..bit(self.open[3])}
end

return Cylinders
