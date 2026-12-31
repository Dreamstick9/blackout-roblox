--!nonstrict
-- Things that are not there. Only this client sees or hears them, none can be
-- touched, and none may happen while the real one is close enough to matter.
-- They would rather not happen at all than happen badly: every one has to find
-- a place in the building that suits it, and most of the time it does not.
--
-- What each may do in a shift is the table below. What sets them off reads the
-- crew row and nothing about the jobs, except for the names in Keys.
local package=script.Parent
local Bank=require(package:WaitForChild("DreadBank",10))
local Omens={}
Omens.__index=Omens
local V,C,R,RGB,M=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB,Enum.Material
local FLAT,UP=V(1,0,1),Vector3.yAxis
local min,max,abs,clamp,rad,cos,sin,pi=math.min,math.max,math.abs,math.clamp,math.rad,math.cos,math.sin,math.pi
local GROUP="Blackout.S01"
local EXTRA_STEP=true
local HEARD_ABOVE=true

-- The first thing worth having in your hand. Swap these with the objectives.
Omens.Keys={Triangle=true,Square=true}
-- Not the moment it is picked up. Everybody is waiting for it then.
Omens.Pause=10
-- Somebody who never finds one is shown it anyway, once the thing itself has
-- been let out for want of patience.
Omens.Patience=250
Omens.Near,Omens.Apart=45,35
-- The last act any of this may happen in. After that the building is quiet
-- and one real thing is quite enough. What you know about it is also true:
-- nobody sees it in a hallway while it is behind a gate or asleep, and once
-- its breath is worth listening for, no breath is a lie.
Omens.Last=4
Omens.Breathes=1
Omens.Figures={Sighting=true,Crossing=true,Fingers=true}
local held={Caged=true,Sleep=true,Rouse=true}
-- limit is per shift. loud ones wait until the first sighting has been had.
Omens.Kinds={
	{id="Sighting",limit=1,weight=0},
	{id="Crossing",limit=2,weight=3,loud=true},
	{id="Footsteps",limit=2,weight=3},
	{id="Locker",limit=2,weight=2},
	{id="Tin",limit=1,weight=2,loud=true},
	{id="Fingers",limit=2,weight=3,loud=true},
	{id="Duct",limit=2,weight=2},
	{id="Dip",limit=2,weight=4,loud=true},
	{id="Breath",limit=2,weight=0},
	-- Nobody draws this one. Presence on the server says when, for whom, and from where.
	{id="Ahead",limit=1,weight=0},
}
local kinds={}
for _,row in Omens.Kinds do kinds[row.id]=row end
local acts={}

local function ease(t) t=clamp(t,0,1) return t*t*(3-2*t) end
local function between(self,a,b) return self.random:NextNumber(a,b) end
local function flat(v) v*=FLAT return if v.Magnitude>.001 then v.Unit else V(0,0,-1) end

-- Looking about --------------------------------------------------------------------
local function cast(self,from,to) return workspace:Raycast(from,to-from,self.rays) end
local function open(self,from,to) return cast(self,from,to)==nil end
-- The floor under a point near walking height, if it is one to stand on.
local function ground(self,p)
	local hit=workspace:Raycast(p+UP*.6,-UP*4,self.rays)
	return if hit and hit.Normal.Y>.9 then hit.Position else nil
end
-- Walkable points every few studs along the authored graph, each with the way
-- it runs. Every one has floor under it and room for something tall.
local function survey(self)
	if self.points then return self.points end
	local folder=self.ctx.world:FindFirstChild("Navigation")
	local parts=folder and folder:GetChildren() or {}
	if #parts<2 then return {} end
	local posts,points={},{}
	for _,p in parts do posts[p.Name]=p end
	for _,p in parts do
		local a=p.CFrame.Position
		for id in (p:GetAttribute("Links") or ""):gmatch("[^,%s]+") do
			local q=posts[id]
			-- Half a graph is still arriving. Ask again another time.
			if not q then return {} end
			if id<=p.Name then continue end
			local b=q.CFrame.Position
			local way=b-a
			local n=max(1,math.floor(way.Magnitude/5+.5))
			local room=if p:GetAttribute("Room")==q:GetAttribute("Room") then p:GetAttribute("Room") else ""
			for i=0,n do
				local door=i==0 and p.Name:match("^L%d+toL%d+$") or i==n and id:match("^L%d+toL%d+$")
				table.insert(points,{door=door,at=a+way*(i/n),a=a,b=b,way=flat(way),run=way.Magnitude*i/n,length=way.Magnitude,room=room or ""})
			end
		end
	end
	self.points=points
	return points
end
-- Lamps nobody switches. The only thing to be seen against in the dark.
local function lamps(self)
	if self.lamps then return self.lamps end
	local list={}
	local scene=self.ctx.world:FindFirstChild("Scenery")
	for _,l in if scene then scene:GetDescendants() else {} do
		if l:IsA("Light") and l.Enabled and not l:GetAttribute("Circuit") and l.Brightness>.3 and l.Range>8
			and l.Parent:IsA("BasePart") then
			table.insert(list,{at=l.Parent.CFrame.Position,reach=l.Range*.72})
		end
	end
	-- An empty scene is one that has not arrived.
	if #list>0 then self.lamps=list end
	return list
end
local function powered(self,room)
	local grid=self.ctx.state.grid
	return grid~=nil and room~=nil and room~="" and (grid.machines and grid.machines[room] or grid.wards and grid.wards[room])==true
end
local function shows(self,p)
	if powered(self,p.room) then return true end
	for _,l in lamps(self) do if (l.at-p.at).Magnitude<l.reach then return true end end
	return false
end
-- Points between two ranges and inside a cone, best first.
local function pick(self,eye,look,near,far,cone,score)
	local list={}
	local way=flat(look)
	for _,p in survey(self) do
		local d=p.at-eye
		local range=d.Magnitude
		if range<near or range>far then continue end
		local dot=flat(d):Dot(way)
		if dot<cone then continue end
		table.insert(list,{p=p,s=score(range,dot)+between(self,0,.12)})
	end
	table.sort(list,function(a,b) return a.s>b.s end)
	return list
end
-- Both the middle and the head of something eight feet tall.
local function stands(self,eye,p) return open(self,eye,p.at+UP*1.6) and open(self,eye,p.at+UP*5.6) end

-- Making it heard ----------------------------------------------------------------------
local function spot(name,parent)
	local pin=Instance.new("Part")
	pin.Name=name
	pin.Anchored=true
	pin.Size=V(.1,.1,.1)
	pin.CanCollide,pin.CanTouch,pin.CanQuery=false,false,false
	pin.CastShadow,pin.Transparency=false,1
	pin.Parent=parent
	local function node(kind,id)
		local n=Instance.new(kind)
		n.Name,n.Parent=id,pin
		return n
	end
	local input,wall,mouth=node("AudioFader","In"),node("AudioFilter","Wall"),node("AudioEmitter","Mouth")
	wall.FilterType=Enum.AudioFilterType.Lowpass24dB
	wall.Frequency=14000
	mouth.AudioInteractionGroup=GROUP
	mouth.DistanceAttenuationMode=Enum.DistanceAttenuationMode.Custom
	mouth:SetDistanceAttenuation({[0]=1,[5]=1,[14]=.72,[28]=.44,[48]=.18,[70]=0})
	for _,pair in {{input,wall},{wall,mouth}} do
		local w=node("Wire","Feed")
		w.SourceInstance,w.TargetInstance=pair[1],pair[2]
	end
	return {part=pin,input=input,wall=wall,gain=1,cut=14000}
end
-- It is meant to be taken for him, so it has his hands and his breath once he has those:
-- recording, and what to make of the amount and the pitch that were right for the other
-- one. The lungs that go with the borrowed breath are in his own already.
local his={Slap={"marsh_palm",1.55,1.45},Wheeze3={"marsh_out",1.3,1.5},Growl={"marsh_growl",1.1,1.35}}
-- Dread keeps its own recordings. Boots and tins belong to the mixer.
local function sound(self,key,pos,amount,pitch,delay,attack,shut)
	local ctx=self.ctx
	if not Bank.clips[key] then
		local mix=ctx.audio and ctx.audio.mix
		if mix then pcall(mix.shot,mix,key,pos,46,amount,pitch or 1,2,"effects") end
		return
	end
	self.turn=self.turn%#self.spots+1
	local s=self.spots[self.turn]
	s.part.Position=pos
	local cut=if shut then 950 else 14000
	if s.cut~=cut then s.cut=cut s.wall.Frequency=cut end
	s.gain=ctx.settings.effects or 1
	local rack=ctx.dread and ctx.dread.rack
	if rack and rack.has then
		if key=="Out2" and rack:has("marsh_out") then return end
		local new=his[key]
		if new and rack:has(new[1]) then rack:play(new[1],s,amount*new[2],(pitch or 1)*new[3],delay,attack) return end
	end
	self.rack:play(key,s,amount,pitch or 1,delay,attack)
end
-- Bare and wet, and as loud as your own boots. Before that recording is there it is a boot.
local function foot(self,left,at,amount,pitch)
	local mix=self.ctx.audio and self.ctx.audio.mix
	if mix and mix.record then
		local fine,played=pcall(mix.record,mix,"b_step_wet",at,46,amount*.5,pitch*1.18,2,.004)
		if fine and played then return end
	end
	sound(self,if left then "StepL" else "StepR",at,amount,pitch)
end
local function hush(self,seconds)
	local dread=self.ctx.dread
	if dread and dread.hush then dread:hush(seconds) end
end
local function sting(self,kind)
	local dread=self.ctx.dread
	if dread and dread.sting then dread:sting(kind) end
end
local function fail(self,place,seconds)
	-- LampLife plays the server cut on every screen, even without a
	-- suitable place for a figure. Only the short rig uses a local cut.
	local night=self.ctx.state.night
	if night and night.rate then return night.rate.seconds~=nil end
	local lights=self.ctx.lights
	return lights~=nil and lights.fail~=nil and lights.fail(place,seconds)==true
end
local function apparition(self,cframe,mode)
	local ctx=self.ctx
	if not ctx.apparition then return nil end
	local fine,figure=pcall(ctx.apparition,cframe,mode)
	return if fine then figure else nil
end
local function vanish(o)
	if o.figure then pcall(function() o.figure:remove() end) end
	o.figure=nil
end
-- Did they see it? A dot product and one ray, five times a second.
local function noticed(self,o,at,eye,look,cone,dt)
	if self.clock>=(o.nextRay or 0) then
		o.nextRay=self.clock+.2
		o.plain=open(self,eye,at)
	end
	local yes=o.plain and (at-eye).Unit:Dot(look)>cone
	if yes then o.seen=(o.seen or 0)+dt end
	return yes
end

-- Is anybody else from the crew this close to a place?
local function company(self,at,range)
	local ctx=self.ctx
	-- A dealt sound is personal. A nearby crewmate cannot veto it.
	if ctx.state.night and ctx.state.night.rate then return false end
	for _,p in ctx.state.crew do
		if not p.connected or p.slot==ctx.me.slot then continue end
		local mate=self.people:GetPlayerByUserId(p.userId)
		local body=mate and mate.Character and mate.Character:FindFirstChild("HumanoidRootPart")
		if body and (body.Position-at).Magnitude<range then return true end
	end
	return false
end

-- The first sighting ----------------------------------------------------------------------
acts.Sighting={}
function acts.Sighting.plan(self,eye,look,forced)
	local ctx,me=self.ctx,self.ctx.me
	if not ctx.apparition or abs(look.Y)>.42 then return nil end
	if not forced and (not me.lamp or ctx.rules and me.cell and ctx.rules.cellLeft(me,ctx.now())<.12) then return nil end
	if powered(self,me.room) and not forced then return nil end
	-- Prefer a threshold in the beam. The passage must be clear on both sides.
	for _,p in survey(self) do
		if not p.door then continue end
		local delta=p.at-eye
		if delta.Magnitude<27 or delta.Magnitude>33 or flat(delta):Dot(flat(look))<.975 then continue end
		if not stands(self,eye,p) then continue end
		local step=flat(delta)*1.6
		local from,to=ground(self,p.at+step),ground(self,p.at-step)
		if not from or not to or abs(from.Y-to.Y)>.4 or not open(self,eye,from+UP*4) then continue end
		local roof=cast(self,to+UP,to+UP*12)
		return {at=from,exit=to,space=if roof then roof.Position.Y-to.Y else 12,room=p.room}
	end
	local list=pick(self,eye,look,26,55,.955,function(range,dot) return 3*dot-abs(range-32)/26 end)
	for i=1,min(#list,5) do
		local p=list[i].p
		if powered(self,p.room) or not stands(self,eye,p) then continue end
		local at=ground(self,p.at)
		if at then return {at=at,room=p.room} end
	end
	return nil
end
function acts.Sighting.start(self,o,eye)
	-- Every lamp that might have explained it.
	fail(self,o.at+UP*3,7.5)
	fail(self,eye,6)
	hush(self,5.5)
	-- One that the server has put there is there for everybody, and turned the same way.
	o.side=o.side or (if self.random:NextNumber()<.5 then 1 else -1)
end
function acts.Sighting.run(self,o,dt,eye,look)
	local ctx,calm=self.ctx,self.ctx.settings.reduced
	local t=o.age
	-- The four quiet seconds of one that was given have gone already.
	if t<(if o.given then .25 else 1.2) then return end
	if not o.figure and not o.cut then
		local d=flat(o.at-eye)
		local along=V(-d.Z,0,d.X)*o.side
		if o.exit then along=flat(o.exit-o.at) end
		local figure=apparition(self,CFrame.lookAt(o.at,o.at+along),if o.exit then "Prowl" else "Lurk")
		if not figure then return true end
		o.figure,o.along,o.shownAt=figure,along,t
		-- Side-on, with one ear already pointed at whoever is holding the light.
		if o.exit then
			figure.state.folded,figure.state.space=true,7
		else figure:mode("Lurk",eye) end
		return
	end
	if o.cut then
		if o.figure and t>=o.cut+(if calm then .3 else .1) then vanish(o) end
		return t>o.cut+1
	end
	local up=t-o.shownAt
	if o.exit and not o.turned then
		local at=o.at:Lerp(o.exit,min(1,up/.65))
		o.figure:to(CFrame.lookAt(at,at+o.along))
		if up>=.65 then
			o.turned=true
			o.at=o.exit
			o.figure.state.folded,o.figure.state.space=false,o.space
			o.figure:mode("Lurk",eye)
		end
	end
	local face=o.at+UP*6.6
	local looking=noticed(self,o,face,eye,look,.84,dt)
	if looking and not o.told and o.seen>.22 then
		o.told=true
		sting(self,"omen")
	end
	-- Then it turns the front of its head round, once, and there is nothing on it.
	if not o.exit and up>.55 and not o.turned then
		o.turned=true
		o.figure:mode("Lurk",o.at-o.along*20+UP*4)
	end
	local torch=ctx.torch
	local on=looking and (not torch or not torch.finds or torch:finds(face,10) or torch:finds(o.at+UP*3,10))
	o.held=if on then (o.held or 0)+dt else 0
	local range=(o.at-eye).Magnitude
	local dark=torch~=nil and torch.glow~=nil and torch.glow<.05
	if not o.told then
		-- They never turned that way. It was not here, and there is another chance.
		if up>5 or range<17 then vanish(o) o.wasted=true return true end
		return
	end
	if o.held>=.8 and up>=1.9 or up>=4.4 or range<21 or dark then
		o.cut=t
		if torch and torch.cut then torch:cut(if calm then .7 else .35) end
		sound(self,"Tick1",eye+look,.18,1.5)
		if ctx.voice and ctx.voice.say then ctx.voice:say("sighting",{delay=3}) end
	end
end
acts.Sighting.stop=vanish

-- Something going from one side of a lit doorway to the other -------------------------------
acts.Crossing={}
function acts.Crossing.plan(self,eye,look)
	if not self.ctx.apparition then return nil end
	local list=pick(self,eye,look,30,78,.86,function(range,dot) return 2*dot-abs(range-46)/50 end)
	local tried=0
	for _,row in list do
		local p=row.p
		local view=flat(p.at-eye)
		if abs(p.way:Dot(view))>.62 then continue end
		if tried>=4 then break end
		if not shows(self,p) then continue end
		tried+=1
		if not open(self,eye,p.at+UP*2.4) then continue end
		-- Hidden to either side of the gap, on the same walk.
		local ends={}
		for _,s in {-1,1} do
			for step=4,16,4 do
				local run=p.run+s*step
				if run<0 or run>p.length then break end
				local at=p.a+(p.b-p.a)*(run/p.length)
				if not open(self,eye,at+UP*2.4) and not open(self,eye,at+UP*4.4) then ends[s]=at break end
			end
		end
		if ends[-1] and ends[1] then
			local s=if self.random:NextNumber()<.5 then 1 else -1
			return {from=ends[-s],to=ends[s],middle=p.at}
		end
	end
	return nil
end
function acts.Crossing.start(self,o)
	o.length=(o.to-o.from).Magnitude
	hush(self,3)
end
local PACE=15
function acts.Crossing.run(self,o,dt,eye,look)
	local gone=(o.age-.9)*PACE
	if gone<0 then return end
	if gone>=o.length then
		vanish(o)
		o.wasted=(o.seen or 0)<.12
		return true
	end
	local at=o.from:Lerp(o.to,gone/o.length)
	local cf=CFrame.lookAt(at,at+flat(o.to-o.from))
	if not o.figure then
		o.figure=apparition(self,cf,"Prowl")
		if not o.figure then return true end
		if o.figure.state then o.figure.state.pace=PACE end
	else o.figure:to(cf) end
	noticed(self,o,at+UP*2,eye,look,.8,dt)
	-- A bare hand on a hard floor, a long way off.
	if gone>(o.step or 0) then
		o.step=(o.step or 0)+4.6
		sound(self,"Slap",at,.5,between(self,.55,.64))
	end
end
acts.Crossing.stop=vanish

-- Somebody walking when you walk --------------------------------------------------------------
acts.Footsteps={}
function acts.Footsteps.plan(self,eye,_,forced)
	if not forced and (powered(self,self.ctx.me.room) or company(self,eye,24)) then return nil end
	if #self.trail<5 or not forced and self.walked<3.5 then return nil end
	return {steps=0}
end
local function behind(self,back)
	local trail=self.trail
	return trail[max(1,#trail-back)]
end
function acts.Footsteps.run(self,o,dt,eye,look)
	local clock=self.clock
	if o.last then
		if clock<o.last then return end
		if not o.landed then
			-- One more than there should have been.
			o.landed=true
			local at=behind(self,2)
			foot(self,false,at,1.15,.80)
			sound(self,"Drag1",at,.22,.7,.12,.1)
			o.last=clock+1.6
			return
		end
		return true
	end
	local at=behind(self,3)
	-- Turn round and there is nobody. They are very good at this.
	if (at-eye).Unit:Dot(look)>.35 then
		o.wasted=o.steps<3
		return true
	end
	if self.speed<1.6 and o.steps>=3 then
		o.last=clock+.44
		return
	end
	-- A shade after yours, and always before your next one. At a full walk that is a quarter of a second.
	if o.due and clock>=o.due then
		o.due=nil
		o.steps+=1
		o.left=not o.left
		foot(self,o.left,at,.42+.09*min(o.steps,6),between(self,.80,.86))
	end
	-- On a slow machine the last one can fall due on this very stride.
	if self.stepped and not o.due then o.due=clock+between(self,.20,.27)*min(1,10/max(1,self.speed)) end
	-- Sent by the server it stays until they stop, and that is the point of it.
	if o.steps>=(if o.sent then 48 else 16) then return true end
	if o.age>14 then o.wasted=o.steps<3 return true end
end

-- Somebody walking before you -------------------------------------------------------------------
-- Boots, down the passage you are in. They go when you go, a little nearer with every step, and
-- when you stop there is one more. Whoever it could be is behind you.
acts.Ahead={}
function acts.Ahead.plan(_,eye,_,from)
	if typeof(from)~="Vector3" then return nil end
	local free=((from-eye)*FLAT).Magnitude
	if free<12 then return nil end
	return {eye=eye,way=flat(from-eye),free=free,floor=from.Y,steps=0}
end
function acts.Ahead.run(self,o,_,eye)
	local went=((eye-o.eye)*FLAT):Dot(o.way)
	local function boot(gap,amount)
		-- Never past the end of what is free. Behind a wall it would be somebody else.
		local at=o.eye+o.way*min(went+gap,o.free)
		o.left=not o.left
		local mix=self.ctx.audio and self.ctx.audio.mix
		-- Everything else is quiet while the server holds the floor for it.
		if mix then pcall(mix.shot,mix,if o.left then "StepL" else "StepR",V(at.X,o.floor,at.Z),60,amount,.84,1,"effects",nil,"Ahead") end
	end
	local gap=max(9,o.free*(1-.05*o.steps))
	if o.last then
		if self.clock<o.last then return end
		boot(gap,1)
		return true
	end
	if o.free-went<7 then return true end
	if self.speed<1.6 and o.steps>=2 then
		o.last=self.clock+.42
		return
	end
	if self.stepped then
		o.steps+=1
		boot(gap,.85)
	end
	if o.steps>=14 or o.age>5 then
		o.wasted=o.steps<3
		return true
	end
end

-- A locker in an empty room ----------------------------------------------------------------------
acts.Locker={}
function acts.Locker.plan(self,eye,look)
	local ctx=self.ctx
	local folder=ctx.world:FindFirstChild("Handles")
	local best,rank
	for _,h in folder and folder:GetChildren() or {} do
		if h:GetAttribute("Kind")~="Hide" or h:GetAttribute("Occupied")==true then continue end
		local at=h.CFrame.Position
		local d=(at-eye).Magnitude
		if d<13 or d>44 then continue end
		if company(self,at,24) then continue end
		-- Not while they are looking at it.
		if (at-eye).Unit:Dot(look)>.55 and open(self,eye,at) then continue end
		local s=-abs(d-22)+between(self,0,6)
		if not rank or s>rank then best,rank=h,s end
	end
	return if best then {door=best.Name,at=best.CFrame.Position} else nil
end
function acts.Locker.start(self,o,eye)
	local view=self.ctx.hideView
	if view and view.cue then pcall(view.cue,view,"HideIn",o.at,o.door) end
	local shut=not open(self,eye,o.at)
	sound(self,"Hinge",o.at,.55,.92,0,.05,shut)
	sound(self,"Shut",o.at,1.1,.86,.72,0,shut)
	sound(self,"Clang",o.at,.4,.7,.74,0,shut)
end
function acts.Locker.run(_,o) return o.age>2.5 end

-- A tin ----------------------------------------------------------------------------------------------
acts.Tin={}
local TIN=.31
local function tin()
	local model=Instance.new("Model")
	model.Name="Tin"
	local function make(name,length,wide,colour,x)
		local p=Instance.new("Part")
		p.Name=name
		p.Shape=Enum.PartType.Cylinder
		p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch=true,false,false,false
		p.Size=V(length,wide,wide)
		p.Color,p.Material=colour,M.Metal
		p:SetAttribute("Along",x)
		p.Parent=model
	end
	make("Can",.84,TIN*2-.02,RGB(112,115,108),0)
	make("Label",.52,TIN*2-.012,RGB(86,50,40),-.03)
	make("Seam",.035,TIN*2,RGB(146,147,138),.40)
	make("Seam",.035,TIN*2,RGB(146,147,138),-.40)
	return model
end
local function lay(parts,cf)
	for _,p in parts do p.CFrame=cf*C(p:GetAttribute("Along"),0,0) end
end
function acts.Tin.plan(self,eye,look)
	if self.tin or abs(look.Y)>.5 then return nil end
	local s=if self.random:NextNumber()<.5 then 1 else -1
	local way=flat(look)
	-- Out of the dark at one side, into the light, and nearly to your feet.
	local from=ground(self,eye+R(0,s*rad(between(self,25,41)),0)*way*between(self,12,21)-UP*2.6)
	local to=ground(self,eye+R(0,-s*rad(between(self,3,8)),0)*way*between(self,7,8.6)-UP*2.6)
	if not from or not to or abs(from.Y-to.Y)>.05 then return nil end
	for i=1,3 do
		local p=ground(self,from:Lerp(to,i/4)+UP*1.6)
		if not p or abs(p.Y-to.Y)>.05 then return nil end
	end
	local lift=UP*.4
	if not open(self,from+lift,to+lift) or not open(self,eye,to+lift) or not open(self,eye,from+lift) then return nil end
	return {from=from+UP*TIN,to=to+UP*TIN}
end
function acts.Tin.start(self,o)
	o.length=(o.to-o.from).Magnitude
	o.time=2*o.length/5.2
	o.model=tin()
	self.tin=o.model
	o.parts=o.model:GetChildren()
	local way=flat(o.to-o.from)
	-- Its own length lies across the way it is going.
	o.base=CFrame.lookAt(V(),way)
	lay(o.parts,o.base+o.from)
	o.model.Parent=workspace
	sound(self,"Tin",o.from,.30,1.18)
end
function acts.Tin.run(self,o,dt,eye,look)
	local t=min(o.age,o.time)
	local gone=o.length*(1-(1-t/o.time)^2)
	local at=o.from:Lerp(o.to,gone/o.length)
	local turn=-gone/TIN
	-- One end is dented. It never quite runs true.
	local yaw=if self.ctx.settings.reduced then 0 else .05*sin(turn*.5)*(1-t/o.time)
	lay(o.parts,(o.base*R(0,yaw,0)*R(turn,0,0))+at)
	if gone>(o.tick or 0) and t<o.time then
		o.tick=(o.tick or 0)+TIN*pi
		sound(self,"Can",at,.10+.16*(1-t/o.time),between(self,1.35,1.6))
	end
	noticed(self,o,at,eye,look,.6,dt)
	if t<o.time then return end
	self.tinAt,self.tinPos=self.clock,o.parts[1].CFrame.Position
	o.wasted=(o.seen or 0)<.4
	o.kept=true
	return true
end
function acts.Tin.stop(o,self)
	if o.kept or not self.tin then return end
	self.tin:Destroy()
	self.tin=nil
end

-- Four fingers round the edge of a door ------------------------------------------------------------------
acts.Fingers={}
local function hand()
	local model=Instance.new("Model")
	model.Name="Fingers"
	local skin,bone,nail=RGB(92,85,76),RGB(118,109,96),RGB(46,40,34)
	local list={}
	local function make(at,size,colour,finger,shape)
		local p=Instance.new("Part")
		p.Name="Finger"
		p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,true
		p.Shape=shape
		p.Size,p.Color,p.Material,p.Reflectance=size,colour,M.SmoothPlastic,.03
		p.Parent=model
		table.insert(list,{part=p,at=at,finger=finger})
	end
	local function shaft(p,q,wide,colour,finger)
		local d=q-p
		make(CFrame.lookAt(p+d*.5,q)*R(0,pi*.5,0),V(d.Magnitude+wide*.3,wide,wide),colour,finger,Enum.PartType.Cylinder)
	end
	local function knot(p,wide,finger) make(C(p),V(wide,wide,wide),bone,finger,Enum.PartType.Ball) end
	-- The edge is the origin. +X is the wall you can see, +Z comes out of it,
	-- and the gap is at -X. As long as the thing itself has them, arched, with
	-- only the points of them on the paint. No two at the same slant.
	for i,f in {{1.30,.27,.36,.24},{1.56,.10,.15,.30},{1.48,-.06,-.09,.25},{1.14,-.27,-.33,.17}} do
		local long,slant=f[1],f[2]
		local base=V(-.10,f[3],.13)
		local function along(k,rise) return V(base.X+long*k*cos(slant),base.Y+long*k*sin(slant),rise) end
		local mid,last=along(.42,f[4]),along(.76,f[4]*.62)
		shaft(V(-.16,f[3]*.8,-.62),base,.18,skin,i)
		knot(base,.21,i)
		shaft(base,mid,.145,skin,i)
		knot(mid,.172,i)
		shaft(mid,last,.122,skin,i)
		knot(last,.14,i)
		shaft(last,along(.97,.06),.10,skin,i)
		shaft(along(.94,.07),along(1.13,.02),.055,nail,i)
	end
	return model,list
end
function acts.Fingers.plan(self,eye,look)
	if abs(look.Y)>.45 then return nil end
	local feet=ground(self,eye-UP*2.6)
	if not feet then return nil end
	local from=V(eye.X,feet.Y+6.7,eye.Z)
	if not open(self,eye,from) then return nil end
	local s=if self.random:NextNumber()<.5 then 1 else -1
	local way=flat(look)
	local function ray(angle)
		local d=R(0,angle,0)*way
		return workspace:Raycast(from,d*40,self.rays),d
	end
	local last,lastAngle
	for i=0,7 do
		-- In the picture, but out past the edge of the beam.
		local angle=s*rad(26+3.4*i)
		local hit=ray(angle)
		local far=if hit then hit.Distance else 40
		local was=if last then last.Distance else 40
		if i>0 and abs(far-was)>7 and min(far,was)>8 and min(far,was)<22 then
			local near,gap=if far<was then angle else lastAngle,if far<was then lastAngle else angle
			local edge=if far<was then hit else last
			local deep=min(far,was)
			for _=1,6 do
				local mid=(near+gap)*.5
				local h=ray(mid)
				if h and abs(h.Distance-deep)<1.6 then near,edge=mid,h else gap=mid end
			end
			local n=edge.Normal
			if abs(n.Y)>.1 then return nil end
			n=flat(n)
			local d=R(0,near,0)*way
			if n:Dot(d)>-.35 then return nil end
			-- Along the wall, away from the gap. The other side of a door takes
			-- the other hand, which is this one upside down.
			local along,up=V(n.Z,0,-n.X),UP
			if along:Dot(R(0,gap,0)*way-d)>0 then along,up=-along,-UP end
			-- A door frame is as straight above and below as it is here.
			for _,y in {.8,-1.4,-3.4} do
				local h=workspace:Raycast(from+UP*y,d*(edge.Distance+2),self.rays)
				if not h or abs(h.Distance-edge.Distance)>.12 then return nil end
			end
			local at=edge.Position
			return {at=at,frame=CFrame.fromMatrix(at,along,up,n),normal=n}
		end
		last,lastAngle=hit,angle
	end
	return nil
end
local function pose(o,t)
	for _,f in o.list do
		local u=t-(f.finger-1)*.075
		-- Off the face of it, back through the gap, and round behind.
		local lift,back,tuck=ease(u/.16),ease((u-.07)/.30),ease((u-.24)/.30)
		f.part.CFrame=o.frame*C(-.42*lift+1.7*tuck,0,.06*lift-2.2*back)*f.at
	end
end
function acts.Fingers.start(self,o)
	o.model,o.list=hand()
	pose(o,-1)
	o.model.Parent=workspace
end
function acts.Fingers.run(self,o,dt,eye,look)
	local d=o.at-eye
	if o.leaving then
		o.leaving+=dt
		pose(o,o.leaving)
		if o.leaving<.95 then return end
		if o.model then o.model:Destroy() o.model=nil end
		return o.leaving>1.6
	end
	local dot=d.Unit:Dot(look)
	if dot>cos(rad(19)) and open(self,eye,o.at+o.normal*.3) then
		o.leaving=0
		o.seen=1
		sound(self,"Nails",o.at,.34,.52,.02,.03)
		sound(self,"Grit",o.at,.3,.6,.3,.06)
		sting(self,"glimpse")
		return
	end
	-- Walked past it, or never looked. Then it was never there.
	if o.age>13 or d.Magnitude<5 or dot<.05 then
		o.wasted=true
		return true
	end
end
function acts.Fingers.stop(o)
	if o.model then o.model:Destroy() end
	o.model=nil
end

-- Overhead ------------------------------------------------------------------------------------------------
-- From in front of you to behind you, as fast as somebody goes on their hands and knees. In a
-- passage the ceiling goes down with the floor, so it is looked for again under every hand.
-- option is {from=,way=} when it is not only for this one: then everybody hears the same.
local CRAWL,CRAWLS=7,42
acts.Duct={}
function acts.Duct.plan(self,eye,look,option)
	local known=if type(option)=="table" then option else nil
	local from=if known then known.from else eye
	local hit=workspace:Raycast(from,UP*11,self.rays)
	if not hit or hit.Distance<3 then return nil end
	return {top=hit.Position.Y,way=if known then flat(known.way) else -flat(look),from=from,certain=known~=nil}
end
-- The tin over a place, and never lower than a head.
local function above(self,o,along)
	local at=o.from+o.way*(along-CRAWLS*.5)
	local hit=workspace:Raycast(V(at.X,o.from.Y+1,at.Z),UP*13,self.rays)
	if hit and hit.Distance>1.5 then o.top=hit.Position.Y end
	return V(at.X,o.top+.4,at.Z)
end
function acts.Duct.start(self,o)
	o.at=above(self,o,0)
	if not o.certain then hush(self,4) end
	local p=Instance.new("Part")
	p.Name="Dust"
	p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
	p.Transparency=1
	p.Size=V(1.6,.05,1.6)
	local e=Instance.new("ParticleEmitter")
	e.Enabled=false
	e.Texture="rbxasset://textures/particles/smoke_main.dds"
	e.Color=ColorSequence.new(RGB(150,143,128))
	e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.12),NumberSequenceKeypoint.new(1,.6)})
	e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.55),NumberSequenceKeypoint.new(1,1)})
	e.Lifetime=NumberRange.new(1.4,2.6)
	e.Speed=NumberRange.new(.3,1.1)
	e.EmissionDirection=Enum.NormalId.Bottom
	e.SpreadAngle=Vector2.new(35,35)
	e.Acceleration=V(0,-2.4,0)
	e.LightInfluence=1
	e.Parent=p
	p.CFrame=C(o.at)
	p.Parent=workspace
	o.part,o.dust=p,e
	sound(self,"DuctPop",o.at,.8,.72,0,0,true)
	-- What a duct sounds like with something in it that fills it.
	local dread=self.ctx.dread
	if dread and dread.place and dread.rack and dread.rack.has and dread.rack:has("air_duct") then
		dread.rack:play("air_duct",dread:place(above(self,o,CRAWLS*.5),true),.62,.86,.2,.9,nil,"any",nil,CRAWLS/CRAWL)
	end
end
function acts.Duct.run(self,o)
	local t=o.age-.45
	if t<0 then return end
	local gone=t*CRAWL
	if gone<CRAWLS then
		if gone>=(o.next or 0) then
			o.next=(o.next or 0)+between(self,2.1,2.9)
			local at=above(self,o,gone)
			-- Hands and feet, all of them, on the wrong side of the ceiling.
			o.beat=(o.beat or 0)+1
			sound(self,"Blow3",at,1+.25*(o.beat%2),between(self,.46,.58),0,0,true)
			if o.beat%2==0 then sound(self,"DuctPop",at,.42,between(self,.85,1),.02,0,true) end
			o.part.CFrame=C(at-UP*.45)
			o.dust:Emit(if self.ctx.settings.reduced then 3 else 7)
		end
		return
	end
	local last=CRAWLS/CRAWL
	if not o.stopped then
		o.stopped=true
		sound(self,"DuctPull",above(self,o,CRAWLS+1),.5,.62,.1,.04,true)
	end
	-- It has not gone. It has stopped to see what you do.
	if not o.knock and t>last+.8 then
		o.knock=true
		sound(self,"Blow3",above(self,o,CRAWLS+1),.8,.4,0,0,true)
	end
	return t>last+1.4
end
function acts.Duct.stop(o)
	if o.part then o.part:Destroy() end
	o.part,o.dust=nil,nil
end

-- One beat of dark in the one safe room --------------------------------------------------------------------------
acts.Dip={}
function acts.Dip.plan(self,eye,look,forced)
	local ctx,room=self.ctx,self.ctx.me.room
	if not ctx.lights or not powered(self,room) then return nil end
	local kept=ctx.threat~=nil and held[ctx.threat.mode]==true
	if not (self.count.Dip>0 or forced=="Figure") or kept or not ctx.apparition then return {room=room} end
	local list=pick(self,eye,look,13,30,.9,function(range,dot) return 2*dot-abs(range-19)/18 end)
	for i=1,min(#list,4) do
		local p=list[i].p
		if p.room~=room or not stands(self,eye,p) then continue end
		local at=ground(self,p.at)
		if at then return {room=room,at=at} end
	end
	-- The shared cut still happens when there is no place for a figure.
	if ctx.state.night and ctx.state.night.rate then return {room=room} end
	return nil
end
function acts.Dip.start(self,o)
	if o.at then hush(self,3) end
	if not fail(self,o.room,if o.at then 1.25 else .6) then o.void=true end
end
function acts.Dip.run(self,o,_,eye,look)
	if o.void then o.wasted=true return true end
	if not o.at then return o.age>3 end
	if o.age>.5 and not o.figure and not o.gone then
		o.figure=apparition(self,CFrame.lookAt(o.at,V(eye.X,o.at.Y,eye.Z)),"Lurk")
		if not o.figure then return true end
		o.figure:mode("Lurk",eye)
	end
	-- Still there for the first of the tubes. Not for the second.
	if o.figure and o.age>1.72 then
		vanish(o)
		o.gone=true
		if (o.at-eye).Unit:Dot(look)>.7 then sting(self,"glimpse") end
	end
	return o.age>3.4
end
acts.Dip.stop=vanish

-- At your shoulder ------------------------------------------------------------------------------------------------------
acts.Breath={}
function acts.Breath.plan(self,_,_,forced)
	if not forced and not (self.eased and self.clock-self.eased<3 and self.clock-self.lastNear>35) then return nil end
	self.eased=nil
	return {wait=if forced then .2 else between(self,1.0,2.2)}
end
function acts.Breath.run(self,o,_,eye,look)
	if o.age<o.wait then return end
	if not o.at then
		local way=flat(look)
		o.at=eye-way*1.15+V(-way.Z,0,way.X)*(if self.random:NextNumber()<.5 then .55 else -.55)
		hush(self,4)
		sound(self,"Wheeze3",o.at,.95,.60,0,.10)
		sound(self,"Out2",o.at,.8,.58,.06,.12)
		local eyes=self.ctx.eye
		if eyes and eyes.kick then eyes:kick(-.010,0,.012) end
		return
	end
	return o.age>o.wait+4
end

-- When ------------------------------------------------------------------------------------------------------------------------
function Omens.new(ctx)
	local rays=RaycastParams.new()
	rays.IncludeInstances={ctx.world.Scenery,ctx.world.Gates}
	rays.RespectCanCollide=true
	rays.IgnoreWater=true
	local group=Instance.new("Folder")
	group.Name="BlackoutOmens"
	group.Parent=game:GetService("SoundService")
	local places=Instance.new("Folder")
	places.Name="BlackoutOmens"
	places.Parent=workspace
	local self=setmetatable({ctx=ctx,rays=rays,group=group,places=places,people=game:GetService("Players"),clock=0,turn=0,
		spots={spot("One",places),spot("Two",places),spot("Three",places),spot("Four",places)},
		rack=Bank.Rack.new(group,{Slap=2,Blow3=4,Hinge=1,Shut=1,Clang=1,Tick1=1,Drag1=1,Nails=1,Grit=1,
			DuctPop=2,DuctPull=1,Wheeze3=1,Out2=1,Growl=1})},Omens)
	self:reset(0,1)
	return self
end

function Omens:stop()
	local o=self.now
	self.now=nil
	if o and acts[o.id].stop then acts[o.id].stop(o,self) end
end
function Omens:reset(epoch,slot,again)
	self:stop()
	-- Going back in is the same night. What they have been shown, they have seen.
	local before=if again then self.count else nil
	if self.tin then self.tin:Destroy() self.tin=nil end
	self.epoch=epoch
	self.tail=nil
	if not again then
		self.extraAt,self.answered,self.answeredAt,self.extras=nil,nil,nil,0
		self.opening,self.figured={},nil
	end
	self.stride,self.stopped,self.coveredWind=nil,nil,nil
	self.dealt,self.hushed=nil,nil
	local night=self.ctx.state and self.ctx.state.night
	self.random=Random.new((epoch or 0)*7919+(slot or 1)*104729+17+(night and night.omens or 0))
	self.count,self.tries={},{}
	for _,row in Omens.Kinds do self.count[row.id],self.tries[row.id]=if before then before[row.id] or 0 else 0,0 end
	self.born,self.last=self.clock,-99
	self.nextAt=self.clock+between(self,48,85)
	self.nextLook,self.keyed,self.lastNear,self.lastSpoke=0,nil,self.clock,-9
	self.trail,self.walked,self.speed,self.along,self.stepped={},0,0,0,false
	self.eased,self.working,self.hidden,self.from=nil,nil,nil,nil
end

-- Nobody real within reach, and nothing more important going on.
function Omens:quiet():boolean
	local ctx=self.ctx
	local s,me=ctx.state,ctx.me
	if s.paused or me.life~="Up" or me.hide or me.rejoining or ctx.modal or ctx.intro or ctx.stale or ctx.biteCamera then return false end
	if ctx.veil and (ctx.veil.alpha or 0)>.1 then return false end
	if s.lift and (s.lift.started or s.lift.dark) then return false end
	local threat=ctx.threat
	if threat and threat.mode~="Dormant" and (threat.distance or 0)<Omens.Near then return false end
	return not (threat and threat.mode=="Chase" or (ctx.chaseUntil or 0)>ctx.now())
end
-- The radio has the floor for as long as it is talking or about to.
local function radio(self)
	local voice=self.ctx.voice
	if voice and (voice.speaking or type(voice.queue)=="table" and #voice.queue>0) then self.lastSpoke=self.clock end
end

-- What the body has been doing. Nothing here costs a ray.
local function follow(self,dt,me,root)
	local ctx=self.ctx
	local threat=ctx.threat
	if threat and threat.mode~="Dormant" and (threat.distance or 0)<60 then self.lastNear=self.clock end
	if not self.keyed then
		if Omens.Keys[me.hand or ""] then self.keyed=self.clock end
		for _,item in me.belt or {} do if Omens.Keys[item] then self.keyed=self.clock end end
	end
	-- Out of a locker, or done with a machine that took a while.
	if self.hidden and not me.hide and me.life=="Up" then self.eased=self.clock end
	self.hidden=me.hide~=nil and me.hide~=false
	local hold=me.hold
	if hold and hold.finish and hold.finish-(hold.start or hold.finish)>=2.4 then self.working=hold.finish
	elseif self.working then
		if ctx.now()>=self.working-.3 and me.life=="Up" then self.eased=self.clock end
		self.working=nil
	end
	self.stepped=false
	if not root then return end
	local at=root.Position
	local moved=if self.from then ((at-self.from)*FLAT).Magnitude else 0
	self.from=at
	if moved>dt*30+1 then
		table.clear(self.trail)
		moved=0
	end
	if dt>0 then self.speed+=(moved/dt-self.speed)*(1-math.exp(-9*dt)) end
	self.walked=if self.speed>5 then self.walked+dt else 0
	local long=if me.crouch then 2.7 elseif me.sprint then 4 else 3.5
	self.along+=moved
	if self.along>=long then
		self.along%=long
		self.stepped=true
	end
	local trail=self.trail
	local top=trail[#trail]
	if not top or (at-top).Magnitude>=3 then
		if #trail>=14 then table.remove(trail,1) end
		table.insert(trail,at)
	end
end

-- On an ordinary walk, the building takes one more step than you did. Later it catches the
-- same stop on the other side of the ceiling, and the time after that it is two steps. After
-- that there is somebody behind you all the way, and that comes from the server.
local MORE,WITHOUT=50,150
local function answer(self,rate,eye)
	local age=rate.answer
	local ctx=self.ctx
	local had=self.extras or 0
	local extra=EXTRA_STEP and age and (had==0 and not self.extraAt and age<240
		or had==1 and self.extraAt and age-self.extraAt>=(if self.answered then MORE else WITHOUT)
			and age-(self.answeredAt or -MORE)>=MORE)
	local above=HEARD_ABOVE and not self.answered and age and age>=155
		and (not self.extraAt or age-self.extraAt>=60)
	-- A waiting hand may only wind under the pumps. Let the last turn
	-- carry into the sudden quiet, if Rate gives it room right away.
	local me,pumps=ctx.me,ctx.state.night.pumps
	if EXTRA_STEP and not self.extraAt and pumps and pumps.on and me.winding then
		self.coveredWind=self.clock
	end
	if not (extra or above) or self.clock-self.last<Omens.Apart or self.clock-self.lastSpoke<2
		or not self:quiet() or ctx.reading then
		self.stride,self.stopped=nil,nil
		return
	end
	-- A wind-up is audible even on hands and knees. A grip can be silent.
	if extra and age>=135 and self.coveredWind and self.clock-self.coveredWind<4 and self.speed<1.6 then
		self.stride="hands"
		self.coveredWind=nil
	end
	if me.winding then
		self.stride,self.stopped="hands",nil
		return
	end
	if self.stepped and self.speed>4 and not me.crouch then
		self.stride,self.stopped="walk",nil
		return
	end
	if not self.stride or me.hold or self.speed>1.6 then return end
	self.stopped=self.stopped or self.clock
	if self.clock-self.stopped<.38 then return end
	local working=self.stride=="hands"
	local trail=behind(self,2)
	self.stride,self.stopped=nil,nil
	if not trail or (eye-trail).Magnitude>18 then return end
	if extra then
		if working then sound(self,"DuctPop",trail,.46,.78,0,0,true)
		else foot(self,false,trail,1.05,.81) end
		if had==0 or working then sound(self,"Drag1",trail,.32,.75,.09,.05)
		else self.tail={at=self.clock+.47,pos=trail:Lerp(V(eye.X,trail.Y,eye.Z),.35)} end
		self.extraAt,self.extras=age,had+1
	else
		local hit=cast(self,eye,trail+UP*32)
		if not hit or hit.Position.Y<eye.Y+1 then return end
		local at=hit.Position
		hush(self,1.6)
		sound(self,"DuctPop",at,.52,.72,0,0,true)
		sound(self,"Slap",at,.86,.68,.19)
		sound(self,"Growl",at,1.05,.72,.35,.04)
		self.answered,self.answeredAt=true,age
	end
	self.last=self.clock
end

local function begin(self,row,plan,eye)
	plan.id,plan.age=row.id,0
	self.now=plan
	local act=acts[row.id]
	if act.start then act.start(self,plan,eye) end
	return true
end
local function finish(self)
	local o=self.now
	local id=o.id
	self:stop()
	self.last=self.clock
	if o.wasted then
		-- Nobody saw. It may try that one again, but not for ever.
		self.tries[id]+=1
		if self.tries[id]>=(if id=="Sighting" then 6 else 3) then self.count[id]+=1 end
		self.nextAt=self.clock+between(self,Omens.Apart,Omens.Apart+20)
		return
	end
	-- A figure before the first fuse does not use up the one that is promised after it.
	if not (o.opening and id=="Sighting") then self.count[id]+=1 end
	self.nextAt=self.clock+between(self,70,155)
end

local function consider(self,eye,look,deal)
	if self.clock-self.last<Omens.Apart then return end
	local s=self.ctx.state
	local act=s.night and s.night.act or 1
	if act>Omens.Last then return end
	local threat=self.ctx.threat
	local kept=threat~=nil and held[threat.mode]==true
	local seen=self.count.Sighting>0 or act>1
	if not deal and not seen and (self.keyed and self.clock-self.keyed>Omens.Pause or self.clock-self.born>Omens.Patience) then
		local plan=acts.Sighting.plan(self,eye,look)
		if plan then begin(self,kinds.Sighting,plan,eye) return end
	end
	if self.eased and act<=Omens.Breathes and self.count.Breath<kinds.Breath.limit then
		local plan=acts.Breath.plan(self,eye,look)
		if plan then begin(self,kinds.Breath,plan,eye) return end
	end
	if self.clock<self.nextAt then return end
	local list,total={},0
	for _,row in Omens.Kinds do
		if deal and row.id=="Dip" then continue end
		if row.weight<=0 or self.count[row.id]>=row.limit or row.loud and not seen or kept and Omens.Figures[row.id] then continue end
		-- One it has not used yet, for preference.
		local w=row.weight/(1+2*self.count[row.id])
		table.insert(list,{row=row,w=w})
		total+=w
	end
	for _=1,min(2,#list) do
		local roll=between(self,0,total)
		for i,e in list do
			roll-=e.w
			if roll>0 and i<#list then continue end
			local plan=acts[e.row.id].plan(self,eye,look)
			if plan then begin(self,e.row,plan,eye) return end
			total-=e.w
			table.remove(list,i)
			break
		end
	end
end

-- The one small thing before the first fuse. The server says which of the four it is
-- tonight and who has it. A place that suits it is looked for here, for as long as the
-- floor is theirs, and in the second half of that anything of the four will do. True once
-- it has begun.
local function opening(self,what,age,seconds,eye,look)
	local ctx,me=self.ctx,self.ctx.me
	local spare=age>seconds*.5
	if what=="Step" or spare then
		if self.stepped and self.speed>4 and not me.crouch then self.tread,self.stood=true,nil
		elseif self.tread and self.speed<1.6 and not me.hold then
			self.stood=self.stood or self.clock
			local trail=if self.clock-self.stood>=.38 then behind(self,2) else nil
			if trail and (eye-trail).Magnitude<=18 then
				-- One more than there should have been, and it drags.
				sound(self,"StepR",trail,1.2,.80)
				sound(self,"Drag1",trail,.32,.72,.10,.08)
				self.extraAt,self.extras=self.extraAt or ctx.now(),max(1,self.extras or 0)
				self.tread,self.stood,self.last=nil,nil,self.clock
				return true
			end
		end
	end
	if self.clock<(self.nextSmall or 0) then return false end
	self.nextSmall=self.clock+.35
	for _,id in if spare then {what,"Locker","Tin","Fingers"} else {what} do
		local plan=if id~="Step" then acts[id].plan(self,eye,look) else nil
		if plan then return begin(self,kinds[id],plan,eye) end
	end
	return false
end

-- A short appointment, never a queue. A missed figure costs this draw too.
local function appointment(self,deal,eye,look)
	local ctx=self.ctx
	local night=ctx.state.night
	local given=night and night.signed and night.signed.openings
	-- He stands where the server put him, and not before he is there.
	local row=given and given.figure
	if row and row.id~=self.figured then
		local late=ctx.now()-row.at
		if late>=0 and (late>2 or self:quiet()) then
			self.figured=row.id
			if late<=2 then
				-- That was what the quiet was for.
				if deal.id and deal.kind=="Sighting" then self.dealt=deal.id end
				begin(self,kinds.Sighting,{at=V(row.x,row.y,row.z),room="",side=row.side,given=true},eye)
				return
			end
		end
	end
	if not deal.id or deal.id==self.dealt then return end
	local age=ctx.now()-deal.at
	if age<0 then
		if self.hushed~=deal.id and deal.room==ctx.me.room then
			hush(self,-age)
			self.hushed=deal.id
		end
		return
	end
	local small=given and given.small
	if small and small.id==deal.id then
		local seconds=deal.seconds or 9
		if deal.slot~=ctx.me.slot or age>seconds-1.2 then self.dealt=deal.id
		elseif self:quiet() and self.clock-self.lastSpoke>2 and opening(self,small.what,age,seconds,eye,look) then self.dealt=deal.id end
		return
	end
	self.dealt=deal.id
	if given and deal.kind=="Sighting" then return end
	if age>.8 or not deal.shared and deal.slot~=ctx.me.slot or deal.room~=ctx.me.room or not self:quiet()
		or self.clock-self.lastSpoke<=2 then return end
	local kind=deal.kind
	if kind=="Omen" then consider(self,eye,look,deal) return end
	if kind~="Sighting" and kind~="Dip" then return end
	if self.count[kind]>=kinds[kind].limit then return end
	local plan=acts[kind].plan(self,eye,look)
	if plan then begin(self,kinds[kind],plan,eye) end
end

-- Count the shared Storage glimpse when it happens on this walk.
-- Remember the unordered pair across lobby returns and retain it on retries.
local function remember(self,id)
	local pair=self.opening
	table.insert(pair,id)
	if #pair==2 then self.ctx.lastOpening={[pair[1]]=true,[pair[2]]=true} end
end

local function localOpening(self,night,eye,look)
	-- Signed schedules the sound and the figure on the server.
	if night.signed and night.signed.openings then return end
	local pair=self.opening
	if #pair>=2 or night.act~=1 or not night.facts or night.facts.fuse1 then return end
	local shelf=night.rooms and night.rooms.L01
	if shelf and shelf.kind=="Shelf" and self.ctx.me.room=="L01" then
		if pair[1]~="Shelf" then remember(self,"Shelf") end
		self.last=self.clock
		return
	end
	if self.clock<self.nextLook or self.clock-self.born<8 or self.clock-self.last<12
		or self.clock-self.lastSpoke<1 or not self:quiet() or night.rate and night.rate.id then return end
	self.nextLook=self.clock+.5
	local last=self.ctx.lastOpening or {}
	local choices={"Footsteps","Locker","Sighting","Fingers"}
	-- Prefer a new first act so even an unexpected Storage pull can finish the pair.
	for pass=1,2 do
		local start=math.floor(between(self,0,#choices))
		for offset=0,#choices-1 do
			local id=choices[1+(start+offset)%#choices]
			if id==pair[1] or self.count[id]>=kinds[id].limit then continue end
			if last[id] and (pass==1 or last[pair[1]] or not pair[1] and last.Shelf) then continue end
			local plan=acts[id].plan(self,eye,look)
			if plan then
				remember(self,id)
				plan.opening=true
				return begin(self,kinds[id],plan,eye)
			end
		end
	end
end

function Omens:step(dt)
	dt=min(dt,.25)
	self.clock+=dt
	local ctx=self.ctx
	local s,me=ctx.state,ctx.me
	local camera=workspace.CurrentCamera
	if not s or not me or s.phase~="Active" or not camera then
		if self.now then self:stop() end
		if self.tin then self.tin:Destroy() self.tin=nil end
		if s and s.phase~="Active" and s.phase~="Lost" then self.night=nil end
		self.epoch=nil
		-- Read the building once, while nobody can feel it.
		if s and s.phase=="Lobby" and self.clock>(self.studyAt or 4) and not self.studied then
			-- Scenery may arrive well before its lights.
			self.studyAt=self.clock+.5
			self.studied=#lamps(self)>0 and #survey(self)>0
		end
		self.rack:step(dt)
		return
	end
	if self.epoch~=s.epoch then
		self:reset(s.epoch,me.slot,self.night)
		self.night=s.night~=nil
	end
	local character=ctx.player.Character
	follow(self,dt,me,character and character:FindFirstChild("HumanoidRootPart"))
	radio(self)
	local eye,look=camera.CFrame.Position,camera.CFrame.LookVector
	local tail=self.tail
	if tail and self.clock>=tail.at then
		self.tail=nil
		if self.clock<tail.at+.5 then
			foot(self,true,tail.pos,1.1,.79)
			sound(self,"Drag1",tail.pos,.3,.72,.1,.08)
		end
	end
	local o=self.now
	if o then
		-- The real thing has come. This one was never here.
		if not o.forced and not self:quiet() and not (o.id=="Sighting" and o.cut) then
			-- A shape that has been seen goes with the light, not in front of it.
			if o.figure and o.seen and ctx.torch and ctx.torch.cut then ctx.torch:cut(.25) end
			self:stop()
			self.last,self.nextAt=self.clock,self.clock+between(self,40,70)
		else
			o.age+=dt
			local fine,done=pcall(acts[o.id].run,self,o,dt,eye,look)
			if not fine then
				self:stop()
				self.count[o.id]=99
				error(done,0)
			end
			if done and self.now==o then finish(self) end
		end
	elseif s.night and localOpening(self,s.night,eye,look) then
		-- The appointment clock resumes after the opening.
	elseif s.night and s.night.rate then
		appointment(self,s.night.rate,eye,look)
		if not self.now then answer(self,s.night.rate,eye) end
	elseif self.clock>=self.nextLook then
		self.nextLook=self.clock+.5
		if self.clock-self.born>14 and self.clock-self.lastSpoke>2 and self:quiet() then consider(self,eye,look) end
	end
	-- It stays where it stopped until nobody is looking.
	if self.tin and not self.now and self.clock-(self.tinAt or 0)>8 then
		local d=self.tinPos-eye
		if d.Magnitude>34 or d.Unit:Dot(look)<.1 then self.tin:Destroy() self.tin=nil end
	end
	self.rack:step(dt)
end

-- What the server has kept the floor for (src/server/Presence.luau): Footsteps, for whoever is
-- last, and Ahead, from the far end of a passage. True once it has begun. It waits for
-- nothing. The server has seen them walk.
function Omens:sent(name,from)
	local camera=workspace.CurrentCamera
	if name~="Footsteps" and name~="Ahead" or not camera or not self.ctx.state or not self.trail or not self:quiet() then return false end
	local eye=camera.CFrame.Position
	local plan=acts[name].plan(self,eye,camera.CFrame.LookVector,if name=="Ahead" then from else true)
	if not plan then return false end
	self:stop()
	plan.sent=true
	return begin(self,kinds[name],plan,eye)
end

-- For tests and photographs. Ignores the clock and the count, never the place.
function Omens:trigger(name,option):boolean
	local row=kinds[name]
	local ctx=self.ctx
	local camera=workspace.CurrentCamera
	if not row or not camera or not ctx.state or not ctx.me then return false end
	self:stop()
	local eye=camera.CFrame.Position
	-- A local photograph must never fake a network outage.
	if name=="Dip" or name=="Sighting" then
		for _,p in ctx.state.crew or {} do
			if p.connected and p.slot~=ctx.me.slot then return false end
		end
	end
	local plan=acts[name].plan(self,eye,camera.CFrame.LookVector,option or true)
	if not plan then return false end
	plan.forced=true
	return begin(self,row,plan,eye)
end

function Omens:destroy()
	self:stop()
	if self.tin then self.tin:Destroy() self.tin=nil end
	self.rack:destroy()
	self.group:Destroy()
	self.places:Destroy()
end
return Omens
