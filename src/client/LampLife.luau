-- What the lamps do while nobody is switching them. Everything here is taken
-- off, or added to, the level the relay has already settled, and put back when
-- the reason has passed. None of it changes which room is safe.
local Relay=require(script.Parent.RelayView)
local Life={}
Life.__index=Life
local V,C,RGB,M=Vector3.new,CFrame.new,Color3.fromRGB,Enum.Material
local coal=RGB(30,33,33)
local beacon=RGB(198,40,27)
local flat=V(1,0,1)
local HOME="L09"
-- The room the set is in, and how long its lamps hold out against the noise.
local DESK,HOLDS="L08",4
-- The dials that carry a reading lamp stand in somebody's room.
local owner={IndexReturn="L04",IndexClutch="L06",Car=HOME}
-- What is left of a lamp where the room has a lead of its own: its share, and its reach if
-- that is new. The Cafeteria's lead comes from under the hood, where one has to see it burn.
-- The white of Security is a pool at the power board. Everything else is in the chain below.
local kept={
	L04={["Range light"]={.55}},
	L08={Works={.12,15}},
	L09={CeilingBar={.04},["Work bar"]={.04},["Wall lamp"]={.5}},
}
-- A white tube overhead is the sign of a safe room. It is seen by its glass, not by its light,
-- and it is a tired one. The bay has none: there the lift is the lamp.
local WHITE=.3
local noise=math.noise

local function ease(t) t=math.clamp(t,0,1) return t*t*(3-2*t) end

-- An old bulb. It breathes, and every so often it nearly gives up.
local function tired(t,seed)
	local sag=noise(t*.21,seed+9.3)
	local k=.93+.12*noise(t*.83,seed)
	return if sag>.27 then k*(1-math.min(.82,(sag-.27)*4.6)) else k
end
-- Something is standing in the feed. Two slow, unrelated waves: it never
-- settles into a rhythm and never gets quick enough to strobe.
local function falter(t,seed,f)
	local k=1-f*(.24+.5*noise(t*1.55,seed))
	local gone=noise(t*.71,seed+31.7)
	if gone>.12 then k*=1-f*math.min(1,(gone-.12)*6.5) end
	return math.clamp(k,0,1)
end
-- Too much is being asked of one feed. The whole ceiling goes together, down and part
-- of the way back and further down, in no hurry: never two full dips in a second.
local function failing(u,t)
	local floor=.78-.5*ease(u)
	return math.clamp(floor*(1-.62*math.max(0,noise(t*1.35,51.3)*2.2)),.08,1)
end
-- One room given everything it has for a breath, then let go.
local function flare(t)
	local rise=ease(t/.11)
	local dip=1-.42*ease((t-.26)/.08)*(1-ease((t-.42)/.12))
	return rise*dip*(1-ease((t-.72)/.46))
end

function Life.new(ctx,relay)
	local self=setmetatable({ctx=ctx,relay=relay,scene=ctx.world.Scenery,lamps={},active={},out={},flares={},
		trail={},trailAt=0,clock=0,nextAt=0,fitAt=0,random=Random.new(),stageDip=1},Life)
	local gear=self.scene:FindFirstChild(HOME)
	gear=gear and gear:FindFirstChild("Headgear")
	local plate=gear and gear:FindFirstChild("Plate light")
	local light=plate and plate:FindFirstChildWhichIsA("Light")
	if light then
		self.beacon={light=light,part=plate,colour=plate.Color,range=light.Range,angle=light.Angle,hue=light.Color}
	end
	return self
end

function Life:add(light,data)
	if self.beacon and light==self.beacon.light then return end
	if not data and light.Brightness<=0 then return end
	local p=light.Parent
	if not p or not p:IsA("BasePart") then return end
	local top=p
	while top and top.Parent~=self.scene do top=top.Parent end
	if not top or top.Name=="Practice" then return end
	local name=top.Name
	local group=owner[name] or (if name:sub(1,5)=="Board" then name:sub(6) else name)
	local at=p.CFrame.Position
	local seed=(at.X*17.3+at.Y*31.7+at.Z*47.1)%240
	local pane=if p.Transparency<1 and p.Name~="Reading lamp" then p else nil
	-- Read the authored colour once, before any temporary sodium tint.
	local color=light.Color
	self.lamps[light]={light=light,group=group,at=at,name=p.Name,data=data,car=name=="Car" or p.Name=="Wall lamp" and data~=nil,
		amber=not data and color.R>color.G and color.G>color.B and color.G>color.R*.5,
		seed=seed,lag=(seed%1)*.3,
		dying=light:GetAttribute("Dying")==true,cage=p.Name=="Emergency",
		-- Weather, not wiring. It carries on through anything short of the end.
		sky=p.Name=="Window" or name=="DeltaA",
		glass=pane,tint=pane and p.Color,fear=0,f=0,press=0,p=0,last=-1,q=-1}
end

-- The cage's glass is a mesh that arrives late, or its stand-in.
local function fit(self)
	local kit=self.scene:FindFirstChild("Hardware")
	local ready=kit and kit:GetAttribute("Ready")
	if ready or self.clock>45 then self.fitted=true end
	for _,e in self.lamps do
		if not e.cage then continue end
		local best,range=nil,1.1
		local function try(part)
			if not part or not part:IsA("BasePart") or part.Transparency>=1 then return end
			local d=(part.CFrame.Position-e.at).Magnitude
			if d<range then best,range=part,d end
		end
		if ready then
			for _,model in kit:GetChildren() do
				if model.Name:sub(1,8)=="Bulkhead" then try(model:FindFirstChild("Lens")) end
			end
		end
		if not best then
			for _,part in e.light.Parent.Parent:GetChildren() do if part.Name=="Lens" then try(part) end end
		end
		if best and best~=e.glass then e.glass,e.tint,e.q=best,best.Color,-1 end
	end
end

local function pane(e,level)
	local part=e.glass
	if not part then return end
	local q=math.clamp(math.floor(level*10+.5),0,10)
	if q==e.q then return end
	e.q=q
	local lit=e.sodium or e.data and (e.data.glass or e.data.color) or e.tint
	part.Color=coal:Lerp(lit,q/10)
	local stuff=if q>0 then M.Neon else M.SmoothPlastic
	if part.Material~=stuff then part.Material=stuff end
end
local function write(e,value,force)
	if not force and math.abs(value-e.last)<.007 and (value>0)==(e.last>0) then return end
	e.last=value
	e.light.Brightness=value
	local on=value>.004
	if e.light.Enabled~=on then e.light.Enabled=on end
end
local function release(self,e)
	self.active[e.light]=nil
	if e.normal then e.light.Color,e.normal,e.sodium=e.normal,nil,nil end
	if e.ward then e.light.Color,e.ward=e.ward,nil end
	if e.reach then e.light.Range,e.reach=e.reach,nil end
	if self.relay.ramp[e.light] then return end
	local base=self.relay:output(e.light,e.data)
	write(e,base,true)
	e.q=-1
	pane(e,if base>0 then 1 else 0)
end

-- A fitting can stream out mid-flicker, then come back as the same
-- instance. Give the relay its original level before it forgets the lamp.
function Life:remove(light)
	local active=self.active[light]
	if active and light.Parent then release(self,active) end
	self.lamps[light],self.active[light]=nil,nil
end

-- A lamp says where it was, not where it is. The feed takes its time to go
-- wrong, eight seconds at the soonest and fifteen at the latest, and by then
-- whatever leaned on it is somewhere else.
local SOON,LATE,BEAT=8,15,.5
local function lag(self) return math.clamp(11.5+4.4*noise(self.ctx.now()*.043,7.7),SOON,LATE) end
local function follow(self)
	if self.clock<self.trailAt then return end
	self.trailAt=self.clock+BEAT
	local threat=self.ctx.threat
	local trail=self.trail
	table.insert(trail,{at=self.clock,point=if threat and threat.mode~="Dormant" then threat.position else nil})
	if self.clock-trail[1].at>LATE+1 then table.remove(trail,1) end
end
function Life:was()
	local want=self.clock-lag(self)
	local trail=self.trail
	for i=#trail,1,-1 do
		local step=trail[i]
		if step.at<=want then return step.point end
	end
	return nil
end

-- Elapsed server time, so a late window sees the same tube go out.
-- Emergency fittings go first at the far end, which is where he is, and the one next to you
-- last. It is dark for four seconds, and long enough to be stood in. A powered room is inviolate.
local WAVE,RUNS,HOLD=60,13,4
-- After this many seconds there is nothing left of any of it.
Life.Wave=WAVE/RUNS+HOLD+2.6
function Life.shadow(wave,at,now)
	local d=(at-wave.from).Magnitude
	if d>WAVE then return 0 end
	local t=now-wave.at-d/RUNS
	return ease(t/.62)*(1-ease((t-.62-HOLD)/1.9))
end

local function gather(self,s)
	local ctx=self.ctx
	local camera=workspace.CurrentCamera
	local eye=camera and camera.CFrame.Position
	local from=self:was()
	local gap=from and eye and (from-eye).Magnitude or math.huge
	local near=if gap<40 then math.clamp((40-gap)/16,.3,1) else 0
	-- It leans on a lit room's lamps where people heard it at the door.
	local heard=if ctx.dread then ctx.known else ctx.threat
	local door=heard and heard.mode=="Siege" and heard.position or nil
	local lean=if door then heard.strength or 1 else 0
	local held=self.staged or self.dark~=nil
	for light,e in self.lamps do
		e.fear,e.press=0,0
		if near>0 and not e.data and not e.sky then
			e.fear=near*math.clamp(1.25-(e.at-from).Magnitude/30,0,1)
		elseif door and e.data and (e.data.value or 0)>0 then
			e.press=lean*math.clamp(1.3-(e.at-door).Magnitude/46,0,1)
		end
		e.wave=not e.sky and ctx.coldRun and ctx.now()-ctx.coldRun.at<Life.Wave and (e.at-ctx.coldRun.from).Magnitude<=60
		local set=self.sets and self.sets[e.group]
		e.set=set
		e.battery=e.amber and not e.sky and self.lastLight and not (set and set.fedOnly)
		local want=e.battery or e.group==self.cutRoom or e.set or e.wave or e.fear>0 or e.press>0 or e.f>.01 or e.p>.01 or self.out[e.group]~=nil or self.flares[e.group]~=nil or self.sag~=nil and e.group==DESK and e.data~=nil
			or held and e.group==HOME or e.dying and eye~=nil and (e.at-eye).Magnitude<104
		if want then
			if not self.active[light] then
				self.active[light]=e
				e.last,e.q=-1,-1
			end
		elseif self.active[light] then release(self,e) end
	end
end

-- Title card. The car keeps its own lamp and the bay does not. It dips. Once
-- in a while there is somebody by the door for exactly one of those.
local function stage(self,dt)
	local ctx=self.ctx
	local t=self.title
	if not t then
		t={at=self.clock,nextAt=self.clock+self.random:NextNumber(5,6.5),visitAt=self.clock+14}
		self.title=t
	end
	local soft=ctx.settings.reduced
	if not t.dip and self.clock>=t.nextAt then
		t.dip,t.acted=self.clock,false
		t.hold=self.random:NextNumber(.22,.46)
	end
	if not t.dip then self.stageDip=1 return end
	local u=self.clock-t.dip
	local fall,rise=if soft then 1.4 else .07,if soft then 1.6 else .34
	self.stageDip=1-(if soft then .7 else .95)*ease(u/fall)*(1-ease((u-fall-t.hold)/rise))
	if not t.acted and u>=fall then
		t.acted=true
		if t.figure then
			pcall(function() t.figure:remove() end)
			t.figure=nil
			t.visitAt=self.clock+self.random:NextNumber(36,74)
		elseif self.clock>=t.visitAt and ctx.apparition then
			local sill=ctx.world.Markers.CarSill.CFrame
			-- In the gap between the car and the crates, where the last
			-- sodium lamp in the bay throws a wall of light behind it.
			local at=sill.Position+V(3.2,-5,-11.4)
			local toward=(workspace.CurrentCamera.CFrame.Position-at)*flat
			local fine,figure=pcall(ctx.apparition,CFrame.lookAt(at,at+toward),"Lurk")
			if fine then t.figure=figure end
		end
	end
	if u>fall+t.hold+rise then
		t.dip=nil
		t.nextAt=self.clock+(if t.figure then self.random:NextNumber(2.4,3.6) else self.random:NextNumber(6,13))
	end
end
local function strikeSet(self)
	local t=self.title
	if t and t.figure then pcall(function() t.figure:remove() end) end
	self.title,self.stageDip=nil,1
end

local function blackout(self,s)
	local b=self.beacon
	local on=self.dark~=nil
	if not b then return end
	if on then
		local u=self.clock-self.dark-1.25
		local k=ease(u/.5)*(if self.ctx.settings.reduced then .9 else .84+.16*math.sin(self.clock*1.9))
		if not b.on then
			b.on=true
			b.light.Color,b.light.Range,b.light.Angle=beacon,34,132
			b.part.Material=M.Neon
			b.light.Enabled=true
		end
		b.light.Brightness=3.5*self.relay.circuit*k
		b.part.Color=coal:Lerp(beacon,math.floor(k*12)/12)
	elseif b.on then
		b.on=false
		b.light.Enabled,b.light.Brightness=false,0
		b.light.Color,b.light.Range,b.light.Angle=b.hue,b.range,b.angle
		b.part.Color,b.part.Material=b.colour,M.SmoothPlastic
	end
end

-- One contactor at the leading lamp and one tube at the far end.
-- Read the actual relay delay, including the reverse wave at blackout.
local function circuit(self,e,change,up,age)
	if e.group~="L03" and e.group~="L03_L06" then return end
	if not e.set or not e.data or not e.at or age<0 or age>.24 then return end
	if e.sounded==change and e.striking==up then return end
	local mix=self.ctx.audio and self.ctx.audio.mix
	if not mix or not mix.record then return end
	local order=e.data.order or 0
	local name
	if e.group=="L03_L06" then
		-- These tubes are ranked with every passage in the building.
		-- Only the one over the player should answer.
		local camera=workspace.CurrentCamera
		if not camera or (camera.CFrame.Position-e.at).Magnitude>13 then return end
		if self.riserAt and self.clock-self.riserAt<.75 then return end
		name=if up then "b_tube_light" else "b_lights_out"
		self.riserAt=self.clock
	elseif order==0 then name=if up then "b_lights_on" else "b_lights_out"
	elseif up and order==1 then name="b_tube_light" end
	if not name then return end
	e.sounded,e.striking=change,up
	mix:record(name,e.at,48,if order==0 then .32 else .18,1,2)
end

function Life:step(s,dt)
	self.clock+=dt
	local now=self.clock
	local ctx=self.ctx
	local shared=if s.phase=="Active" then ctx.now() else now
	local reduced=ctx.settings.reduced
	if self.epoch~=s.epoch then
		self.epoch=s.epoch
		self.riserAt=nil
		self.dark=nil
		table.clear(self.out)
		table.clear(self.flares)
		table.clear(self.trail)
	end
	if s.phase=="Active" then follow(self) end
	local staged=s.phase=="Lobby" and not (ctx.me and ctx.me.practice)
	if staged~=self.staged then
		-- Out of the title and into a lift that has just lost its lamp.
		if self.staged and s.phase=="Active" and s.grid.machines[HOME] then
			self.out[HOME]={at=now-1,finish=now+2.6,opening=true}
		end
		self.staged=staged
		self.nextAt=0
	end
	if staged then stage(self,dt) elseif self.title then strikeSet(self) end
	local opening=self.out[HOME]
	if opening and opening.opening and ctx.intro then opening.finish=now+4.5 end
	-- A spare cell can win the bay back. So can a charge that has to restart.
	if self.dark and (s.phase~="Active" and s.phase~="Won" or s.grid.wards[HOME] and now>self.dark+1) then self.dark=nil end
	blackout(self,s)
	ctx.bayDark=self.dark
	if not self.fitted and now>=self.fitAt then
		self.fitAt=now+3
		fit(self)
	end
	-- The act says when, in its own time. Nobody has to be told twice.
	local dial=s.phase=="Active" and s.night and s.night.dial
	local sag=if type(dial)=="table" then dial.sag else nil
	if sag~=self.sag then self.sag,self.nextAt=sag,0 end
	-- Shared cosmetic cut. Sample server time directly so a late packet
	-- joins a strike in progress, without changing the ward or its timer.
	local deal=s.phase=="Active" and s.night and s.night.rate
	local rooms=ctx.roomLight
	local sets=s.phase=="Active" and s.night and rooms and rooms.on and rooms.sets
	if sets~=self.sets then self.sets,self.nextAt=sets,0 end
	local lastLight=s.phase=="Active" and s.night and s.night.act==6 and ctx.lastLight
	if lastLight~=self.lastLight then self.lastLight,self.nextAt=lastLight,0 end
	local caught=sets and s.night.facts and s.night.facts.third3
	local cut=if deal and (deal.kind=="Dip" or deal.kind=="Sighting") and deal.seconds
		and shared<deal.at+deal.seconds+1.3 then deal.room else nil
	if cut~=self.cutRoom then self.cutRoom,self.nextAt=cut,0 end
	if now>=self.nextAt then
		self.nextAt=now+.2
		for name,o in self.out do if now>o.finish+(if o.opening then 2.6 else 1.2) then self.out[name]=nil end end
		for name,at in self.flares do if now>at+3 then self.flares[name]=nil end end
		gather(self,s)
	end
	local pull=1-math.exp(-dt*3.2)
	for light,e in self.active do
		local base=self.relay:output(light,e.data)
		local change=self.relay.ramp[light]
		if change and change.style then circuit(self,e,change,change.style=="Strike",change.elapsed-change.delay) end
		local k,extra=1,0
		e.f+=(e.fear-e.f)*pull
		e.p+=(e.press-e.p)*pull
		if reduced then
			k=1-.35*e.f
		else
			if e.dying then k=tired(shared,e.seed) end
			if e.f>.01 then k*=falter(shared,e.seed,e.f) end
			if e.p>.01 then k*=1-e.p*(.13+.2*noise(shared*.9,e.seed*.1)) end
		end
		if self.staged and e.group==HOME and e.data then k*=if e.car then self.stageDip else 0 end
		if self.sag and e.data and e.group==DESK then
			local u=(ctx.now()-self.sag)/HOLDS
			if e.set and e.set.radio then
				local order=1-math.clamp((e.at-e.set.radio).Magnitude/35,0,1)
				k*=1-ease((u-.68*order)/(if reduced then .30 else .20))
			else
				k*=if reduced then 1-.6*ease(u) else failing(math.clamp(u,0,1),shared)
			end
		end
		local o=self.out[e.group]
		if o and not e.sky and (o.opening or not s.night or not s.grid.wards[e.group]) then
			local down,back=now-o.at-e.lag,now-o.finish-e.lag-(if o.opening and e.data then (e.data.order or 0)*1.3 else 0)
			if base>0 then circuit(self,e,o,back>0,if back>0 then back else down) end
			k*=if reduced then 1-ease(down/.9)*(1-ease(back/.9))
				elseif back>0 then Relay.strike(back) else Relay.die(down)
		end
		if cut and e.group==cut and not e.sky then
			local age=shared-deal.at-e.lag
			if age>0 then
				local back=age-deal.seconds
				circuit(self,e,deal.at,back>0,if back>0 then back else age)
				k*=if reduced then 1-.65*ease(age/.6)*(1-ease(back/.8))
					elseif back>0 then Relay.strike(back) else Relay.die(age)
			end
		end
		local lift=self.flares[e.group]
		if lift then
			local u=if reduced then ease((now-lift)/.7)*(1-ease((now-lift-1)/1.1))*.7 else flare(now-lift)
			if e.data then extra=e.data.live*self.relay.circuit*.62*u else k*=1+.7*u end
		end
		if self.dark and e.group==HOME then
			local u=now-self.dark-(e.data and e.data.order or .55)*.62-e.lag*.3
			k*=if e.sky then 1-.78*ease(u/1.3) elseif reduced then 1-ease(u/.7) else Relay.die(u)
		end
		local ramp=self.relay.ramp[light]~=nil
		local tube
		if e.set then
			local name=e.name
			local own=kept[e.group] and kept[e.group][name]
			if e.set.walk then
				k,extra=0,0
			elseif e.set.lead and not e.set.ember then
				-- Keep the white overhead as the sign of a safe room. Reduce
				-- both the source and its glowing cover to the same fraction.
				local trim=0
				if e.set.sodium and (e.car or name=="CeilingBar" or name=="Work bar") then
					e.normal=e.normal or light.Color
					e.sodium=e.set.sodium
					light.Color=e.sodium
					trim=if own then own[1] else .28
				elseif own then
					trim=own[1]
					if own[2] and not e.reach then e.reach,light.Range=light.Range,own[2] end
				elseif e.data then trim=if name=="Works" then .045 else .12
				elseif name=="Reading lamp" then trim=.16
				elseif e.sky then trim=if e.group=="L07" then 0 else .045
				elseif e.group=="L07" and s.night.act~=5 then trim=.08 end
				k,extra=k*trim,extra*trim
				if e.data and name=="Works" and not e.set.sodium then
					if (e.data.value or 0)>0 then e.steady=e.data.live*e.data.value end
					tube=e.steady and (e.set.tube or WHITE)/(e.steady*trim)
				end
			elseif not e.data and (name==e.set.dark or name==e.set.unfed and not caught) then k,extra=0,0
			elseif e.data and e.set.rake then
				k*=ctx.roomLight.ceiling or 1
				local left=(s.grid.respiteUntil or 0)-shared
				if left>10.5 and s.grid.wards[e.group] and caught then
					if not e.ward then
						local change=self.relay.ramp[light]
						e.ward=change and change.colour or light.Color
					end
					light.Color=Color3.fromRGB(223,223,218):Lerp(e.ward,ease((11.15-left)/.65))
				end
			end
		end
		if e.ward and (not e.set or (s.grid.respiteUntil or 0)-shared<=10.5) then
			light.Color,e.ward=e.ward,nil
		end
		-- Independent building bulbs use the fresh relay output. RoomLight
		-- owns the BuildingLight leads and their reflected light separately.
		if e.battery then k*=self.lastLight:scale(e.group) end
		local value=base*k+extra
		if e.wave and ctx.coldRun and not s.grid.wards[e.group] then
			local gone=Life.shadow(ctx.coldRun,e.at,shared)
			-- One clack for each that was burning.
			if gone>.5 and e.ran~=ctx.coldRun.at then
				e.ran=ctx.coldRun.at
				local camera=workspace.CurrentCamera
				if value>.03 and camera and ctx.dread and ctx.dread.foley and (camera.CFrame.Position-e.at).Magnitude<WAVE then
					ctx.dread:foley("Tock",e.at,.9,.5)
				end
			end
			value*=1-gone
		end
		if ramp and not e.wave and k==1 and extra==0 then
			e.ramping,e.q,e.last=true,-1,value
			continue
		end
		write(e,value,ramp or e.ramping)
		-- The relay paints the glass as well while it switches.
		if ramp or e.ramping then e.q=-1 end
		e.ramping=ramp
		local full=if e.data then e.data.live*self.relay.circuit else (self.relay.fixed[light] or 0)*self.relay.base
		pane(e,if tube then value*tube elseif full>0 then value/full else 0)
	end
end

local function named(self,place)
	if typeof(place)=="Vector3" then return self:where(place) end
	return if type(place)=="string" then owner[place] or place else nil
end
-- Take a room or a walk off for a while. It comes back tube by tube.
function Life:fail(place,seconds)
	local name=named(self,place)
	if not name then return false end
	local o=self.out[name]
	local finish=self.clock+math.max(.6,seconds or 6)
	if o and self.clock<o.finish then o.finish=math.max(o.finish,finish) else
		self.out[name]={at=self.clock,finish=finish}
	end
	self.nextAt=0
	return true
end
-- Every dead tube in one room, for about a second.
function Life:surge(place)
	local name=named(self,place)
	if not name then return false end
	local last=self.flares[name]
	if last and self.clock<last+2.4 then return false end
	self.flares[name]=self.clock
	self.nextAt=0
	return true
end
-- The room or the walk that holds a point.
function Life:where(at)
	for _,part in self.ctx.world.Rooms:GetChildren() do
		local p,h=part.CFrame:PointToObjectSpace(at),part.Size*.5
		if math.abs(p.X)<=h.X+.6 and math.abs(p.Y)<=h.Y+2 and math.abs(p.Z)<=h.Z+.6 then return part.Name end
	end
	local best,range=nil,1600
	for _,e in self.lamps do
		if e.group:match("^L%d%d$") then continue end
		local d=e.at-at
		local q=d:Dot(d)
		if q<range then best,range=e.group,q end
	end
	return best
end
function Life:finale()
	if not self.dark then self.dark,self.nextAt=self.clock,0 end
end
function Life:destroy()
	self.ctx.bayDark=nil
	strikeSet(self)
	self.dark=nil
	blackout(self,nil)
	table.clear(self.out)
	table.clear(self.flares)
	for _,e in self.active do release(self,e) end
end
return Life
