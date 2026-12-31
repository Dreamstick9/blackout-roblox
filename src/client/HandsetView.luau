--!nonstrict
-- The line between the set in Security and what Dee dropped. It has been open since twenty to
-- ten, and it carries both ways.
--
--   at the set       the room that the handset is hanging in: water, an engine, a chain, hangers.
--                    And whoever walks about near it, a friend or not, as near to it as they are
--   at the handset   Security. His lungs and his hands, but only while he really is in there
--
-- The room really sounds like that. What is on the line is on it at the same instant as it is
-- to be heard in there, so one can say "that", and the other can say "yes".
--
-- With it at the ear there is a quarter left of one's own room. His breath and the band on his
-- wrist have an ear of their own that nothing shuts, and that is so here as well.
--
-- The rest is small: it turns on its cord, a point of red, and a card that can be read by
-- somebody with their face in front of it.
local SoundService=game:GetService("SoundService")
local package=script.Parent
local Bank=require(package:WaitForChild("DreadBank",10))
local function maybe(name)
	local module=typeof(package)=="Instance" and package:FindFirstChild(name) or typeof(package)~="Instance" and package[name]
	if not module then return nil end
	local ok,result=pcall(require,module)
	return if ok then result else nil
end
local View={}
View.__index=View
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local FLAT=V(1,0,1)
local abs,clamp,exp,floor,max,min,sin=math.abs,math.clamp,math.exp,math.floor,math.max,math.min,math.sin
local GROUP="Blackout.S01"
local SITE=V(-92,3.2,105.5)
-- The set goes round once in so long. When the thing falls, and when there is only its room.
local LENGTH,CLATTER,OPEN=28,21.6,22
View.Length,View.Clatter,View.Open=LENGTH,CLATTER,OPEN
-- What is to be heard in each of them: how often, where it begins in the recording, for how
-- long, how loud, how high. Without a period it never stops. plain is for a building with no
-- recordings in it, and words for somebody who has asked for the sounds to be written down.
View.Sounds={
	b_pan_drip={every=4.1,gain=1.5,line=1.7,pitch=1,plain="Drip1",words="water, into a tin pan"},
	b_chain_loose={every=5.2,gain=1.1,line=1.9,pitch=.94,plain="Clang",words="a chain, on iron"},
	place_hangers={every=5.6,gain=1,line=1.6,pitch=1,plain="Hinge",words="hangers, on a rail"},
	b_generator_run={gain=.30,line=.85,pitch=.81,plain="WheelLow",words="an engine, ticking over"},
}
-- How near to the handset somebody has to be to be on the line, and to the set for him to be.
local WITH,THERE=20,34
-- What is left of one's own room, and how quickly it goes and comes back.
local QUARTER,TAKES,GIVES=.25,7,3.2
View.With,View.Quarter=WITH,QUARTER
-- A stride of somebody walking, and of somebody on their knees.
local STRIDE,LOW=5.1,3.4
local FACE,NEAR=9,60
local across={[0]=1,[8]=1,[16]=.64,[26]=.34,[36]=.12,[46]=0}
local small={[0]=1,[3]=1,[8]=.42,[15]=.12,[22]=0}
local desk={[0]=1,[5]=1,[14]=.62,[26]=.24,[40]=0}

local function node(kind,name,parent)
	local n=Instance.new(kind)
	n.Name=name
	n.Parent=parent
	return n
end
local function wire(from,to,parent)
	local w=Instance.new("Wire")
	w.Name="Feed"
	w.SourceInstance,w.TargetInstance=from,to
	w.Parent=parent
	return w
end
local function filter(name,parent,kind,frequency,q)
	local f=node("AudioFilter",name,parent)
	f.FilterType=kind
	f.Frequency,f.Q=frequency,q or .7
	return f
end
local function fader(name,parent,volume)
	local f=node("AudioFader",name,parent)
	f.Volume=volume
	return f
end
local function ease(t) t=clamp(t,0,1) return t*t*(3-2*t) end

-- Somewhere it comes out. A fader, a wall, a mouth.
local function mouth(self,name,curve)
	local pin=node("Part",name,self.places)
	pin.Anchored,pin.Transparency,pin.Size=true,1,V(.1,.1,.1)
	pin.CanCollide,pin.CanTouch,pin.CanQuery,pin.CastShadow=false,false,false,false
	local input=fader("In",pin,0)
	local wall=filter("Wall",pin,Enum.AudioFilterType.Lowpass24dB,9000)
	local out=node("AudioEmitter","Mouth",pin)
	out.AudioInteractionGroup=GROUP
	out.DistanceAttenuationMode=Enum.DistanceAttenuationMode.Custom
	out:SetDistanceAttenuation(curve)
	wire(input,wall,pin)
	wire(wall,out,pin)
	return {part=pin,input=input,wall=wall,out=out,cut=9000,level=0,look=0}
end
-- Two wires and a carbon button. What goes in at one end comes out of here.
local function line(self,name)
	local input=fader(name,self.group,1)
	local low=filter("Low",self.group,Enum.AudioFilterType.Highpass24dB,330)
	local high=filter("High",self.group,Enum.AudioFilterType.Lowpass24dB,3200)
	wire(input,low,self.group)
	wire(low,high,self.group)
	return {input=input,gain=1,out=high}
end

function View.new(ctx)
	return setmetatable({ctx=ctx,clock=0,shut=1,walked={},beat=0,look=0},View)
end

-- Not before there is any use for it, and one of each.
local function open(self)
	if self.group then return end
	local ctx=self.ctx
	self.group=node("Folder","BlackoutLine",SoundService)
	self.places=node("Folder","BlackoutLine",workspace)
	local rack=Bank.Rack.new(self.group,{Hiss=1,Static=2,Clang=2,Crack=1,Whine=1,Key=1,Close=1,Band=1,Slap=2,Out1=1,Drip1=1,Hinge=1,WheelLow=1})
	local reel=maybe("SoundReel")
	if reel then
		-- A few players for each of the long files. What is in there plays on whichever is free.
		rack:reel(reel,{b_pan_drip=4,b_chain_loose=4,b_generator_run=4,place_hangers=2,
			b_step_dust=4,b_step_run=4,marsh_palm=4,marsh_in=4,marsh_out=4})
	end
	self.rack=rack
	self.there,self.here=line(self,"There"),line(self,"Here")
	self.set,self.hang,self.room=mouth(self,"Set",desk),mouth(self,"Handset",small),mouth(self,"Room",across)
	self.source={input=self.room.input,gain=1}
	wire(self.there.out,self.set.input,self.group)
	wire(self.here.out,self.hang.input,self.group)
	self.ear=fader("Ear",self.group,0)
	wire(self.here.out,self.ear,self.group)
	local out=node("AudioDeviceOutput","Ear",self.group)
	out.Player=ctx.player
	wire(self.ear,out,self.group)
end

-- One more knob on everything that comes in through the ears.
local function hush(self,want,dt)
	local mix=self.ctx.audio and self.ctx.audio.mix
	self.shut+=(want-self.shut)*(1-exp(-dt*(if want<self.shut then TAKES else GIVES)))
	if abs(want-self.shut)<.004 then self.shut=want end
	if not self.knob then
		if self.shut==1 or not mix or not mix.master or not mix.group then return end
		self.knob=fader("Handset",mix.group,1)
		self.taken=mix.master.TargetInstance
		wire(self.knob,self.taken,self.knob)
		mix.master.TargetInstance=self.knob
		self.mix=mix
	end
	if self.shown~=self.shut then
		self.shown=self.shut
		self.knob.Volume=self.shut
	end
end
local function unplug(self)
	if not self.knob then return end
	if self.mix.master and self.mix.master.Parent then self.mix.master.TargetInstance=self.taken end
	self.knob:Destroy()
	self.knob,self.mix,self.taken,self.shown,self.shut=nil,nil,nil,nil,1
end

-- The thing ----------------------------------------------------------------------------------
local function find(self)
	local scenery=self.ctx.world:FindFirstChild("Scenery")
	local model=scenery and scenery:FindFirstChild("Handset")
	if not model or model==self.model or not model:FindFirstChild("Receiver") then return end
	self.model,self.receiver=model,model.Receiver
	self.rest=self.receiver:GetAttribute("Home")
	local grip=self.receiver.PrimaryPart
	self.tail=grip and grip:FindFirstChild("Cord")
	self.lamp=model:FindFirstChild("Lamp")
	self.cold=self.lamp and self.lamp.Color
	self.flex={}
	for i=1,5 do self.flex[i]=model:FindFirstChild("Flex"..i) end
	self.root=model:GetAttribute("Flex")
	self.card=model:FindFirstChild("Card")
	self.page=self.card and self.card:FindFirstChild("Print")
	self.last=self.page and self.page:FindFirstChild("Last")
	self.paint,self.drawn,self.turned,self.lit=nil,nil,nil,nil
	if self.spark then self.spark:Destroy() self.spark=nil end
end

-- The cord goes from the case to wherever the thing is now, with the weight of itself in it.
local function flex(self)
	local tail=self.tail
	if not tail or not self.root or not self.flex[5] then return end
	local from=self.root.Position
	local to=(self.receiver.PrimaryPart.CFrame*tail.CFrame).Position
	if self.drawn and (self.drawn-to).Magnitude<.012 then return end
	self.drawn=to
	local slack=max(0,1.5-(to-from).Magnitude)*.55+.12
	local last=from
	for i,p in self.flex do
		local t=i/#self.flex
		local at=from:Lerp(to,t)-V(0,slack*4*t*(1-t),0)
		local way=at-last
		if way.Magnitude>.01 then
			p.Size=V(way.Magnitude,p.Size.Y,p.Size.Z)
			p.CFrame=CFrame.lookAt((at+last)/2,at,if abs(way.Unit.Y)>.98 then V(0,0,1) else V(0,1,0))*A(0,math.pi/2,0)
		end
		last=at
	end
end

local function draw(self,dt,night,eye,held)
	if not self.model or not self.model.Parent then return end
	local line=night.handset
	local reduced=self.ctx.settings.reduced
	local d=(self.rest.Position-eye).Magnitude
	-- It has hung there for five hours and it has not quite stopped.
	local h=self.ctx.world.Handles:FindFirstChild("Handset")
	local rows=self.ctx.haulView and self.ctx.haulView.rows
	local row=h and rows and rows[h]
	local still=not held and (not h or (h:GetAttribute("Held") or 0)==0 and (h:GetAttribute("At") or 0)<.002)
		and not (row and (row.mine or row.at>.002))
	if still and d<NEAR and not self.ctx.stale then
		local t=self.ctx.now()
		local turn=if reduced then .4 else 1.25*sin(t*.47)+.4*sin(t*1.13+2)
		local lean=if reduced then 0 else .035*sin(t*1.9)
		if not self.turned or abs(turn-self.turned)>.004 then
			self.turned=turn
			-- Round the cord it hangs from, and not round its own middle. The grip is a
			-- cylinder on end: along itself is up.
			local top=self.rest*C(.5,0,0)
			self.receiver:PivotTo(top*A(turn,lean*.6,lean)*C(-.5,0,0))
		end
	elseif not still then self.turned=nil end
	if d<NEAR then flex(self) end
	-- Red, and no more light in it than it takes to see that there is something there.
	local on=line~=nil and line.live==true
	if on~=self.lit and self.lamp then
		self.lit=on
		self.lamp.Color=if on then self.lamp:GetAttribute("Lit") else self.cold
		self.lamp.Material=if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
		if on and not self.spark then
			local l=Instance.new("PointLight")
			l.Name,l.Color,l.Range,l.Brightness,l.Shadows="Spark",Color3.fromRGB(255,74,44),4,.42,false
			l.Parent=self.lamp
			self.spark=l
		end
		if self.spark then self.spark.Enabled=on end
	end
	-- The card is its own light, a little, for whoever is right in front of it.
	if self.last and line and self.last.Text~=(line.last or "") then self.last.Text=line.last or "" end
	if self.page then
		local want=if line and line.last and (held or d<FACE) then 1 else 0
		local at=self.paint or -1
		if at~=want then
			at=if at<0 then want elseif want>at then min(want,at+dt*2.6) else max(want,at-dt*2.6)
			self.paint=at
			if not self.glow or self.glow.Parent~=self.page then
				local f=node("Frame","Paint",self.page)
				f.Size,f.BorderSizePixel,f.ZIndex=UDim2.fromScale(1,1),0,0
				f.BackgroundColor3=Color3.fromRGB(205,198,172)
				self.glow=f
			end
			self.page.LightInfluence=1-(if held then .5 else .34)*at
			self.glow.BackgroundTransparency=1-at
		end
	end
end

-- The sound of it ------------------------------------------------------------------------------
local function walled(self,m,at,eye)
	if m.part.Position~=at then m.part.Position=at end
	if self.clock<m.look then return end
	m.look=self.clock+.27
	local dread=self.ctx.dread
	local shut=if dread and dread.obstruction then dread:obstruction(eye,at) else 0
	local cut=9000*(260/9000)^(shut^.7)
	if abs(cut-m.cut)>m.cut*.03 then
		m.cut=cut
		m.wall.Frequency=cut
	end
end
local function level(m,want,dt,rate)
	m.level+=(want-m.level)*(1-exp(-dt*(rate or 9)))
	if abs(want-m.level)<.002 then m.level=want end
	if m.told~=m.level then
		m.told=m.level
		m.input.Volume=m.level
	end
end

-- The thing in the room and the same thing on the line, to the instant.
local function noises(self,line,ears)
	local row=View.Sounds[line.sound]
	if not row then return end
	local rack=self.rack
	local own=rack:has(line.sound)
	if not row.every then
		local name=if own then line.sound else nil
		rack:bed(if own then "room" else row.plain,self.source,if ears.room then row.gain else 0,row.pitch,4,nil,name)
		if own then rack:bed("line",self.there,if ears.set then row.line else 0,row.pitch,7,nil,name)
		elseif ears.set and not ears.room then rack:bed(row.plain,self.there,row.line,row.pitch,7) end
		return
	end
	local n=floor(self.ctx.now()/row.every)
	if n==self.beat then return end
	local first=self.beat==0
	self.beat=n
	local late=self.ctx.now()-n*row.every
	-- Somebody who has only just come within earshot of it hears the next one.
	if first or late>.4 then return end
	local pitch=row.pitch*(1+.02*sin(n*2.4))
	local key=if own then line.sound else row.plain
	if ears.room then rack:play(key,self.source,row.gain,pitch,0,nil,nil,if own then late else nil) end
	if ears.set then rack:play(key,self.there,row.line,pitch,0,nil,nil,if own then late else nil) end
end

local function bodies(self,fn)
	local players=game:GetService("Players")
	for slot,p in self.ctx.state.crew do
		if not p.connected or p.life~="Up" then continue end
		local player=p.userId and players.GetPlayerByUserId and players:GetPlayerByUserId(p.userId)
		local body=player and player.Character
		local root=body and body:FindFirstChild("HumanoidRootPart")
		if root then fn(slot,p,root.Position) end
	end
end
-- Boots, near the other end. As loud as they are near.
local function boots(self,at)
	bodies(self,function(slot,p,pos)
		local w=self.walked[slot]
		if not w then w={at=pos,far=0} self.walked[slot]=w end
		local go=((pos-w.at)*FLAT).Magnitude
		w.at=pos
		if go>8 then return end
		local d=(pos-at).Magnitude
		if d>WITH then w.far=0 return end
		w.far+=go
		local stride=if p.crouch then LOW else STRIDE
		if w.far<stride then return end
		w.far-=stride
		w.left=not w.left
		local k=(1-.8*d/WITH)*(if p.crouch then .3 elseif p.sprint then 1.3 else 1)
		local pitch=if w.left then .96 else 1.04
		if not self.rack:play(if p.sprint then "b_step_run" else "b_step_dust",self.there,1.1*k,pitch) then
			self.rack:play("Close",self.there,.7*k,.5*pitch)
		end
	end)
end

-- A bare hand going down, or a foot, and the band on the one of them. It is his: it is only
-- ever here when it is there.
local function tread(self,bus,k,left,delay)
	local rack=self.rack
	local pitch=if left then .8 else .86
	if not rack:play("marsh_palm",bus,1.7*k,pitch,delay) then rack:play("Slap",bus,1.1*k,pitch*.7,delay) end
	if not left then rack:play("Band",bus,.8*k,1,(delay or 0)+.03) end
end
local function root(self)
	local body=self.ctx.world:FindFirstChild("Crawler")
	return body and body:FindFirstChild("Root")
end
-- His lungs, at the time that they really go at.
local function lungs(self,at)
	local r=root(self)
	local mode=r and r:GetAttribute("Mode")
	local from=r and r:GetAttribute("Breath")
	local cycle,out=r and r:GetAttribute("Cycle"),r and r:GetAttribute("Out")
	local d=r and (r.Position-at).Magnitude
	if not r or not from or not cycle or cycle<.8 or not out or out<.1 or mode=="Dormant" or mode=="Recess" or d>THERE or not self:inside(r.Position) then
		self.side=nil
		return
	end
	-- That is on the server's own clock and not on the one of this attempt.
	local t=((if from>1e6 then workspace:GetServerTimeNow() else self.ctx.now())-from)%cycle
	local side=if t>=cycle-out then "Out" else "In"
	if side==self.side then return end
	local late=if side=="Out" then t-(cycle-out) else t
	local first=self.side==nil
	self.side=side
	if first and late>.3 then return end
	local k=(1-.75*d/THERE)
	if side=="Out" then
		if not self.rack:play("marsh_out",self.here,1.5*k,1.02,0,.05) then self.rack:play("Out1",self.here,1.1*k,.55) end
	elseif not self.rack:play("marsh_in",self.here,1.1*k,1,0,.05) then self.rack:play("Out1",self.here,.6*k,.72) end
end
-- Whether that is in Security.
function View:inside(pos)
	local room=self.ctx.world:FindFirstChild("Rooms")
	local box=room and room:FindFirstChild("L08")
	if not box then return false end
	local d,h=pos-box.CFrame.Position,box.Size*.5
	return abs(d.X)<=h.X and abs(d.Z)<=h.Z and abs(d.Y)<=h.Y+2
end

local function caption(self,words,pos)
	local ctx=self.ctx
	local hud=ctx.hud
	if not ctx.settings.subtitles or not hud then return end
	hud.soundPos,hud.sound,hud.soundMinor,hud.soundUntil=pos,words,true,os.clock()+1.8
end

local function radio(self)
	local h=self.ctx.world.Handles:FindFirstChild("Radio")
	return h and h.Position or SITE
end

-- What Dispatch has to say about it ---------------------------------------------------------------
-- With three of them written down there is nothing left to be had from the radio, and nobody
-- is sent back to it if Dispatch is asked.
local function three(night)
	local dial=night.dial
	return night.act==3 and not night.facts.digits and dial~=nil and type(dial.heard)=="string" and dial.heard:match("^%d%d%d%-$")~=nil
end
local function dispatch(self,night)
	local ctx=self.ctx
	local voice,line=ctx.voice,night.handset
	if voice and voice.answer and not self.asked then
		self.asked=voice
		self.answer=rawget(voice,"answer")
		local answer=voice.answer
		voice.answer=function(v)
			local s=self.ctx.state
			local n=s and s.night
			if n and n.handset and three(n) then return "",{"room_"..n.handset.room:lower()} end
			return answer(v)
		end
	end
	-- Sent back to the lift they are told again.
	if not line.told then self.told=nil return end
	if not voice or not voice.say or self.told==line.told then return end
	self.told=line.told
	-- Somebody who has come in since then has the others to ask.
	if line.at and ctx.now()-line.at>40 then return end
	local takes={"room_"..line.room:lower()}
	if line.told=="number" then
		takes={"plain_code"}
		for digit in (line.code or ""):gmatch("%d") do table.insert(takes,"d"..digit) end
		if not takes[2] then return end
	end
	voice:say("handset_"..line.told,{takes=takes,keep=60,force=true})
end

-- Everything ---------------------------------------------------------------------------------------
local function quiet(self,dt)
	if not self.group then return end
	hush(self,1,dt)
	for _,m in {self.set,self.hang,self.room} do level(m,0,dt) end
	if self.ear.Volume~=0 then self.ear.Volume=0 end
	self.rack:drain(9)
	self.rack:step(dt)
	self.beat,self.side=0,nil
	table.clear(self.walked)
end

function View:step(dt)
	dt=clamp(dt,0,.25)
	self.clock+=dt
	local ctx=self.ctx
	local s,me=ctx.state,ctx.me
	local night=s and s.night
	local line=night and night.handset
	if s and self.epoch~=s.epoch then
		self.epoch,self.wrote,self.heard=s.epoch,nil,0
	end
	local camera=workspace.CurrentCamera
	if not line or not me or not camera or s.phase~="Active" or s.paused then quiet(self,dt) return end
	if self.clock>=self.look then
		self.look=self.clock+.5
		find(self)
	end
	local eye=camera.CFrame.Position
	local view=ctx.haulView
	local hold=view and view.held
	local held=not ctx.watching and me.life=="Up" and (hold and hold.id=="Handset" or not view and me.hold and me.hold.id=="Handset") or false
	draw(self,dt,night,eye,held)
	if not line.live then
		self.told=nil
		quiet(self,dt)
		return
	end
	dispatch(self,night)
	open(self)
	local at=if self.rest then self.rest.Position else nil
	if not at then quiet(self,dt) return end
	local from=self.model:GetAttribute("From") or at
	-- Whoever is at the set.
	local dial=night.dial
	local home=radio(self)
	local seat=(eye-home).Magnitude
	local t=if dial and dial.at then (ctx.now()-dial.at)%LENGTH else 0
	local on=dial~=nil and dial.on==true and not dial.sag and not ctx.stale
	local plain=if on then clamp(((dial.tune or 0)-.3)/.55,0,1)^2 else 0
	local loud=if on then dial.volume or 0 else 0
	local clear=on and t>=OPEN and t<27.6 and plain>0 and seat<40
	-- Dispatch and the rest of them have the floor.
	local duck=1-.6*clamp(ctx.voice and ctx.voice.duck or 0,0,1)
	level(self.set,if clear or self.clock<(self.howl or 0) then (.2+1.15*loud)*max(plain,if clear then 0 else 1)*duck else 0,dt)
	walled(self,self.set,home,eye)
	-- Whoever has the other end.
	local near=(eye-at).Magnitude
	local ear=if held then ease((view and hold and hold.at or 1)*1.4) else 0
	hush(self,1-(1-QUARTER)*ear,dt)
	local fx=ctx.settings.effects or 1
	local want=ear*fx*(1-.35*clamp(ctx.voice and ctx.voice.duck or 0,0,1))
	if abs(self.ear.Volume-want)>.003 then self.ear.Volume=want end
	level(self.hang,if held then 0 else .85*duck*fx,dt)
	walled(self,self.hang,at,eye)
	-- And the room it is in, for anybody who walks past.
	-- The engine may be running in there already.
	level(self.room,if ctx.recordedEngine==line.sound then 0 else fx*(.4+.6*(ctx.houseAir or 1)),dt,4)
	walled(self,self.room,from,eye)
	local ears={room=(eye-from).Magnitude<48,set=clear and loud>.03}
	noises(self,line,ears)
	if ears.set then
		boots(self,at)
		if line.sound~=self.wrote then
			self.heard=(self.heard or 0)+dt
			if self.heard>3 then
				self.wrote=line.sound
				caption(self,View.Sounds[line.sound].words,home)
			end
		end
	else self.heard=0 end
	-- It fell, and then it swung.
	local fell=on and plain>.4 and seat<40 and t>=CLATTER and t<CLATTER+.4
	if fell and not self.fallen then
		local rack=self.rack
		self.howl=self.clock+1.2
		rack:play("Crack",self.there,1.5,.8)
		rack:play("Clang",self.there,.9,1.9,.05)
		rack:play("Static",self.there,1,.7,.02)
		rack:play("Clang",self.there,.5,2.2,.31)
		rack:play("Close",self.there,.8,.7,.47)
	end
	self.fallen=fell
	local close=held or near<22
	self.rack:bed("Hiss",self.here,if close then .34 else 0,.86,5)
	if close then lungs(self,home) else self.side=nil end
	self.rack:step(dt)
end

function View:cue(kind,pos,detail,epoch)
	local ctx=self.ctx
	local s=ctx.state
	local line=s and s.night and s.night.handset
	if not line or not line.live or not self.group or epoch and s.epoch and epoch<s.epoch then return end
	local rack=self.rack
	local home=radio(self)
	local at=self.rest and self.rest.Position
	if kind=="CrawlerStep" and pos then
		if self.model and at and self.set.level>.02 and (pos-at).Magnitude<=WITH then
			tread(self,self.there,1-.8*(pos-at).Magnitude/WITH,detail=="L")
		end
		local d=(pos-home).Magnitude
		if self:inside(pos) and d<THERE+14 then tread(self,self.here,max(.2,1-d/(THERE+14)),detail=="L") end
	elseif kind=="SetHowl" then
		-- One end of the line has been picked up beside the other.
		self.howl=self.clock+1.4
		for _,bus in {self.here,self.there} do
			rack:play("Whine",bus,.8,1.7,0,.12,1.25,nil,nil,1.1)
			rack:play("Static",bus,1,.8,.55)
		end
	elseif kind=="Line" then
		if detail=="Up" then
			rack:play("Key",self.here,.8,1)
			rack:play("Static",self.here,.7,1.1,.04)
		elseif detail=="Down" then
			rack:play("Close",self.here,.7,.8)
		elseif detail=="Palms" then
			-- Both of them, flat on the shelf the set stands on. Then something is moved.
			tread(self,self.here,1.1,true,0)
			tread(self,self.here,1.1,true,.52)
			rack:play("Static",self.here,.6,.6,.8)
		elseif detail=="Breath" then
			self.side="Out"
			if not rack:play("marsh_out",self.here,2.3,.9,.05,.08) then rack:play("Out1",self.here,1.7,.5,.05) end
			rack:play("Static",self.here,.4,1.4,.9)
		end
	end
end

function View:destroy()
	unplug(self)
	if self.asked then self.asked.answer=self.answer end
	if self.rack then self.rack:destroy() end
	if self.glow and self.glow.Parent then self.glow:Destroy() end
	if self.spark and self.spark.Parent then self.spark:Destroy() end
	if self.group then self.group:Destroy() end
	if self.places then self.places:Destroy() end
end

return View
