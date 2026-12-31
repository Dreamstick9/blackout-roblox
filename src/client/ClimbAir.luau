--!nonstrict
-- What the light of The Climb is seen in. There is no fog in there: the air is as
-- clear as glass, but where a lamp comes through something there is dust in it, and
-- water, and breath. ClimbLight has the lamps and runs this. It asks for nothing and
-- nobody else needs to know that it is here.
--
--   the bars of the gate, and the slots, with a tube going by behind them
--   the holes in the roof. When he is on the plate he is in the way of them
--   dust that is only there where it is lit, and drips, and the rings they leave
--   steam off one pipe, breath in the cold, and lamps lying in the water
--
-- A ray is a Beam, which costs next to nothing. None of them is wider than a hand is
-- long: a cone of milk is what this is here instead of.
local package=script.Parent
local Air={}
Air.__index=Air
local V,C,A,XY,RGB=Vector3.new,CFrame.new,CFrame.Angles,Vector2.new,Color3.fromRGB
local FLAT=V(1,0,1)
local M=Enum.Material
local noise,sin,cos,abs,clamp,max,min,floor=math.noise,math.sin,math.cos,math.abs,math.clamp,math.max,math.min,math.floor
local SMOKE="rbxasset://textures/particles/smoke_main.dds"
local FROST,SICK,AMBER,RED,WATER=RGB(206,218,230),RGB(190,240,200),RGB(255,190,122),RGB(255,42,20),RGB(170,186,192)

-- Between the bars, for a leaf that is shut: how far out from the middle, and how high.
local GAPS={{side=-1,out=2.2,y=7.7},{side=1,out=1.4,y=6.9},{side=-1,out=4.6,y=5.2},{side=1,out=4,y=8.4},{side=1,out=6.1,y=4.9}}
-- Slots high in the right hand side that the lamp down there gets in by.
local SLOTS={4.65,7.55,10.45}
-- Through the roof from the start: the corner that has been bitten off the lid, and two
-- places where the seams have gone. Where the claws come through is ClimbOmens' to say.
local HOLES={{at=V(1.5,11.8,10.8),lean=V(-.10,0,-.16),wide=.3},{at=V(-3.7,11.8,3.3),lean=V(.12,0,.10),wide=.16},{at=V(7.9,11.8,11.4),lean=V(-.2,0,-.05),wide=.18}}
local MOST=8
-- He is as wide as this, up there.
local GIRTH=3.4
-- Where it drips, and where the pipe is that has gone. In the car, and on the stuck floor.
local DRIPS={Yard={V(-2,12.81,-7.85),V(1,12.81,-7.85),V(-4,12.81,-7.85)},
	Shaft={V(-1.9,11.6,7),V(5.2,11.7,13.6),V(-8.2,11.7,2.7),V(2.5,11.6,11.4),V(-5.3,11.7,15.8)},
	Halt={V(-16.8,9.1,-17),V(-13.2,9.1,-25),V(-17.4,9.1,-32),V(-14.4,9.1,-38),V(-20,9.1,-56),V(-22.6,9.1,-69),V(-19.4,9.1,-76),V(-6,9.1,-87),
		V(5,9.1,-86),V(19.6,9.1,-77),V(22,9.1,-70),V(20,9.1,-59),V(13.4,9.1,-40),V(16.4,9.1,-31),V(14,9.1,-22),V(3,12,-9)}}
local PIPES={Shaft={{V(-9.5,10.7,15.6),V(.75,-.62,-.3)}},
	Halt={{V(-18.3,8.4,-28),V(.8,-.6,.1)},{V(-23.9,8.4,-65),V(.8,-.6,0)},{V(23.9,8.4,-68),V(-.8,-.6,0)},{V(18.3,8.4,-35),V(-.8,-.6,.1)}}}
local DROP=60
-- Breath. Seconds from one to the next.
local BREATH=2.7
local STREAKS=3

local function smooth(t) t=clamp(t,0,1) return t*t*(3-2*t) end
local function between(t,a,b) return smooth((t-a)/(b-a)) end
local function keys(list)
	local out={}
	for i=1,#list,2 do table.insert(out,NumberSequenceKeypoint.new(list[i],list[i+1])) end
	return NumberSequence.new(out)
end

function Air.new(ctx,light)
	local module=if typeof(package)=="Instance" then nil else package.ClimbOmens
	if ctx.shared then module=ctx.shared:FindFirstChild("ClimbOmens") or module end
	local fine,omens=pcall(function() return module and require(module) end)
	return setmetatable({ctx=ctx,light=light,rules=light.rules,holes={},drops={},clock=0,nextHead=0,
		places=fine and type(omens)=="table" and omens.Holes or {}},Air)
end
local function calm(self) return self.ctx.settings.reduced==true end

-- Made once ----------------------------------------------------------------------------------
local function ghost(self,name,size,cf)
	local p=Instance.new("Part")
	p.Name,p.Size,p.Transparency=name,size,1
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	if cf then p.CFrame=cf end
	p.Parent=self.folder
	return p
end
local function emitter(parent,name,color,opts)
	local e=Instance.new("ParticleEmitter")
	e.Name=name
	e.Enabled,e.Rate=false,opts.rate or 0
	e.Texture=SMOKE
	e.Color,e.Size,e.Transparency=ColorSequence.new(color),opts.size,opts.clear
	e.Lifetime,e.Speed=opts.life,opts.speed
	e.SpreadAngle=opts.spread or XY(20,20)
	e.Acceleration,e.Drag=opts.pull or V(),opts.drag or 0
	e.EmissionDirection=opts.way or Enum.NormalId.Bottom
	-- It is only ever seen in somebody's light.
	e.LightInfluence,e.LightEmission=opts.lit or 1,opts.own or 0
	e.Parent=parent
	return e
end
-- Both ends of it are places in the frame of the car.
local function ray(self,name,wide,far)
	local a,b=Instance.new("Attachment"),Instance.new("Attachment")
	a.Name,b.Name=name.." from",name.." to"
	a.Parent,b.Parent=self.pin,self.pin
	local beam=Instance.new("Beam")
	beam.Name=name
	beam.Attachment0,beam.Attachment1=a,b
	beam.Width0,beam.Width1=wide,far
	beam.FaceCamera,beam.Segments=true,1
	-- Soft down both sides, and nothing at all by the time it gets there.
	beam.Texture,beam.TextureMode,beam.TextureSpeed,beam.TextureLength=SMOKE,Enum.TextureMode.Stretch,0,1
	beam.Transparency=keys({0,.35,.25,.55,1,1})
	beam.LightEmission,beam.LightInfluence,beam.Brightness,beam.Enabled=1,0,0,false
	beam.Parent=self.pin
	return {beam=beam,a=a,b=b,q=0}
end
local function shine(row,level,color)
	local q=floor(clamp(level,0,3)*30+.5)/30
	if color and row.color~=color then row.color=color row.beam.Color=ColorSequence.new(color) end
	if row.q==q then return end
	row.q=q
	row.beam.Brightness=q
	if row.beam.Enabled~=(q>0) then row.beam.Enabled=q>0 end
end

function Air:make(parent)
	if self.folder then return end
	local folder=Instance.new("Folder")
	folder.Name="Air"
	folder.Parent=parent
	self.folder=folder
	self.handheld=self.ctx.mode~=nil and self.ctx.mode()=="Touch"
	local base=self.rules.Base
	self.pin=ghost(self,"Pin",V(.2,.2,.2),base)
	self.bars={}
	for i=1,if self.handheld then 3 else #GAPS do self.bars[i]=ray(self,"Bar",.2,.75) end
	for i=1,MOST do
		self.holes[i]={ray=ray(self,"Hole",.3,.8)}
	end
	-- Three of them are worth a lamp, for the bright place on the floor under each.
	for i,spec in HOLES do
		local p=ghost(self,"Hole",V(.2,.2,.2))
		local l=Instance.new("SpotLight")
		l.Name="Lamp"
		l.Color,l.Range,l.Angle,l.Brightness,l.Enabled,l.Shadows,l.Face=FROST,15,if i==1 then 13 else 9,0,false,false,Enum.NormalId.Front
		l.Parent=p
		self.holes[i].part,self.holes[i].spot=p,l
	end
	self:whole()
	self.water={}
	for i=1,if self.handheld then 1 else STREAKS do
		self.water[i]=ray(self,"Lying in the water",.7,1.2)
		self.water[i].beam.Transparency=keys({0,1,.22,.5,.45,.3,.75,.6,1,1})
	end

	self.motes=ghost(self,"Motes",V(17,.1,15),base*C(0,10.4,9))
	self.dust=emitter(self.motes,"Dust",RGB(206,200,184),{rate=if self.handheld then 7 else 18,life=NumberRange.new(5,8),speed=NumberRange.new(.1,.6),
		size=keys({0,.03,1,.055}),clear=keys({0,1,.15,.25,.8,.35,1,1}),pull=V(.05,-.14,.04),drag=.1,spread=XY(60,60)})
	self.leak=ghost(self,"Drip",V(.1,.1,.1))
	self.drop=emitter(self.leak,"Drop",WATER,{life=NumberRange.new(.62),speed=NumberRange.new(.1),size=NumberSequence.new(.075),clear=NumberSequence.new(.05),
		pull=V(0,-DROP,0),spread=XY(0,0),own=.25})
	self.drop.Squash=NumberSequence.new(1.6)
	self.splash=emitter(ghost(self,"Drop lands",V(.1,.1,.1)),"Splash",WATER,{life=NumberRange.new(.16,.3),speed=NumberRange.new(2,4.5),size=NumberSequence.new(.045,.02),
		clear=NumberSequence.new(.1,.8),pull=V(0,-34,0),spread=XY(55,55),way=Enum.NormalId.Top,own=.2})
	self.rings={}
	for i=1,6 do
		local p=ghost(self,"Drop ring",V(.02,.2,.2))
		p.Shape,p.Material,p.Color=Enum.PartType.Cylinder,M.Glass,WATER
		self.rings[i]={part=p,at=-9}
	end
	self.pipe=ghost(self,"Steam",V(.25,.25,.25))
	self.steam=emitter(self.pipe,"Steam",RGB(188,192,190),{rate=if self.handheld then 6 else 13,life=NumberRange.new(.9,1.7),speed=NumberRange.new(5,9),
		size=keys({0,.18,.3,1,1,2.6}),clear=keys({0,.55,.25,.8,1,1}),pull=V(0,2.4,0),drag=2.2,spread=XY(9,9),way=Enum.NormalId.Front})
	self.steam.Rotation,self.steam.RotSpeed=NumberRange.new(0,360),NumberRange.new(-30,30)
	self.bits=emitter(ghost(self,"Glass",V(.6,.1,.6)),"Glass",RGB(255,214,150),{life=NumberRange.new(.35,.9),speed=NumberRange.new(3,12),
		size=NumberSequence.new(.07,.02),clear=NumberSequence.new(0,.5),pull=V(0,-38,0),drag=.8,spread=XY(75,75),lit=0,own=1})
	self.mouths={}
	for i=1,4 do
		self.mouths[i]={part=ghost(self,"Breath",V(.1,.1,.1)),at=i*.61}
		self.mouths[i].puff=emitter(self.mouths[i].part,"Breath",RGB(206,214,220),{life=NumberRange.new(.8,1.5),speed=NumberRange.new(1.1,2.1),
			size=keys({0,.12,1,1.05}),clear=keys({0,.84,.4,.9,1,1}),pull=V(0,.7,0),drag=1.6,spread=XY(9,9),way=Enum.NormalId.Front})
	end
end

-- Another hole in the roof, for as long as this try lasts. at is in the frame of the car.
function Air:hole(at,wide,lean)
	for i,row in self.holes do
		if row.at and ((row.at-at)*FLAT).Magnitude<.8 then return end
		if row.at then continue end
		row.at,row.lean,row.wide=at,lean or V(.06*sin(i*2.3),0,.08*cos(i*1.7)),wide or .26
		row.level,row.put=0,nil
		return
	end
end
function Air:whole()
	for i,row in self.holes do
		row.at,row.put=nil,nil
		shine(row.ray,0)
		if row.spot then row.spot.Enabled=false row.spot.Brightness=0 end
		if HOLES[i] then self:hole(HOLES[i].at,HOLES[i].wide,HOLES[i].lean) end
	end
end
-- A lamp, over all of them.
function Air:spray(at,count)
	if not self.bits then return end
	self.bits.Parent.CFrame=C(at)
	self.bits:Emit(count)
end

-- Light ---------------------------------------------------------------------------------------------
-- From there, that way, as far as the first of the floor, the ceiling and the walls.
local function reach(from,way)
	local far=30
	if way.X>1e-3 then far=min(far,(9.8-from.X)/way.X) elseif way.X<-1e-3 then far=min(far,(-9.8-from.X)/way.X) end
	if way.Y>1e-3 then far=min(far,(11.7-from.Y)/way.Y) elseif way.Y<-1e-3 then far=min(far,(.1-from.Y)/way.Y) end
	if way.Z>1e-3 then far=min(far,(17.7-from.Z)/way.Z) elseif way.Z<-1e-3 then far=min(far,(.4-from.Z)/way.Z) end
	return max(0,far)
end
local function through(self)
	local light=self.light
	local pass=light.pass
	local k=if pass.level>.02 then pass.level else 0
	local left,right=0,0
	if k>0 and pass.side==0 then left,right=light:gap() end
	for i,row in self.bars do
		if k==0 then shine(row,0) continue end
		local from,lamp
		if pass.side==0 then
			local gap=GAPS[i]
			-- They go with the leaves, and out past the last of the opening there is a pillar.
			local x=if gap.side<0 then left-gap.out else right+gap.out
			if abs(x)>6.9 then shine(row,0) continue end
			from,lamp=V(x,gap.y,.35),pass.at or V(-7.1,pass.y,-2.75)
		else
			local z=SLOTS[i]
			if not z then shine(row,0) continue end
			from,lamp=V(9.85,11.04,z),V(11.35,pass.y,7.6)
		end
		local way=(from-lamp).Unit
		local far=reach(from,way)
		if far<1.5 then shine(row,0) continue end
		row.a.CFrame,row.b.CFrame=C(from),C(from+way*far)
		shine(row,k*(if i%2==0 then .2 else .32),if pass.side==0 then SICK else AMBER)
	end
end
-- He is standing in the light. Not all of it, and he does not keep still.
local function shade(self,him,at)
	if not him then return 1 end
	local d=((him-at)*FLAT).Magnitude
	if d>GIRTH+1.4 then return 1 end
	local k=1-between(d,1.2,GIRTH+1.4)
	return 1-k*clamp(.78+.5*noise(self.clock*1.6,at.X,at.Z),.3,1)
end
local function above(self,now,black)
	local on=now.front=="Shaft" or now.stage=="Rise"
	local him
	if on and now.stage~="Pull" then
		local threat=self.ctx.threat
		local at=threat and threat.mode~="Dormant" and threat.position and self.rules.Base:PointToObjectSpace(threat.position)
		if at and at.Y>11.6 and at.Y<22 then him=at
		elseif now.stage=="Roof" then
			local mark=(self.rules.Marks :: any)[now.at]
			him=mark
		end
	end
	self.shaded=0
	for _,row in self.holes do
		if not row.at then continue end
		local want=if on and not black then shade(self,him,row.at) else 0
		row.level+=(want-row.level)*(if black then 1 else min(1,self.dt*9))
		self.shaded=max(self.shaded,1-want)
		local r=row.ray
		if not row.put then
			row.put=true
			local way=(V(0,-1,0)+row.lean).Unit
			local foot=row.at+way*reach(row.at,way)
			r.a.CFrame,r.b.CFrame=C(row.at),C(foot)
			r.beam.Width0,r.beam.Width1=row.wide,row.wide*2.2
			if row.part then row.part.CFrame=self.rules.Base*CFrame.lookAt(row.at,foot) end
		end
		shine(r,.27*row.level,FROST)
		if row.spot then
			local b=floor(row.level*3.2*self.gain*40+.5)/40
			if row.spot.Brightness~=b then row.spot.Brightness=b row.spot.Enabled=b>0 end
		end
	end
end
-- A lamp over water is two lamps, and the one that is lying in it is as long as it is far
-- off. It is where the light would come up to this eye and to nobody else's.
local function lying(self,now,black)
	local camera=workspace.CurrentCamera
	local list={}
	local light=self.light
	local eye=camera and self.rules.Base:PointToObjectSpace(camera.CFrame.Position)
	if eye and not black then
		if now.front=="Halt" and now.stage~="Rise" and eye.Z<-1 then
			for _,row in light.floor or {} do
				local k=row.k or 0
				if k<.05 then continue end
				local red=row.beam~=nil
				if red then
					local way=row.beam.Parent
					local cf=if way:IsA("Attachment") then way.Parent.CFrame else way.CFrame
					-- It is brightest with the reflector coming round.
					local look=self.rules.Base:VectorToObjectSpace(cf.LookVector)*FLAT
					local to=(eye-row.at)*FLAT
					k*=.45+.9*max(0,if look.Magnitude>.01 and to.Magnitude>.01 then look.Unit:Dot(to.Unit) else 0)^2
				end
				table.insert(list,{at=V(row.at.X,8.6,row.at.Z),k=k,color=if red then RED else SICK,far=((row.at-eye)*FLAT).Magnitude})
			end
			table.sort(list,function(a,b) return a.far<b.far end)
		elseif now.front=="Yard" and now.stage=="Dawn" then
			table.insert(list,{at=V(-8,21.54,-33),k=.77,color=AMBER,yard=true})
		elseif eye.Z>-1 and now.front~="Yard" then
			local lamp=self.rules.Base:PointToObjectSpace(light.lamp.Position)
			local row=light.car[light.count]
			table.insert(list,{at=lamp,k=.4*min(1.2,row.level or 0),color=AMBER,far=0,inside=true})
			if (light.levels and light.levels.alarm or 0)>.1 then table.insert(list,{at=light.alert,k=.4*light.levels.alarm,color=RED,far=0,inside=true}) end
		end
	end
	for i,row in self.water do
		local spec=list[i]
		local away=spec and (spec.at-eye)*FLAT
		if not spec or away.Magnitude<1.5 or away.Magnitude>70 or eye.Y<.6 then shine(row,0) continue end
		local far=away.Magnitude
		local way=away.Unit
		local mid=eye*FLAT+way*(far*eye.Y/(eye.Y+max(1,spec.at.Y)))+V(0,.12,0)
		local long=1.2+.13*far
		if spec.yard then
			-- Intersect the eye to virtual bulb ray with the first hollow in Runoff.
			-- Shorten the streak before it can slide up onto the dry bank.
			mid=eye*FLAT+away*((eye.Y-.03)/(eye.Y+spec.at.Y-.06))+V(0,.03,0)
			local radius=((mid.X+1.75)/4.75)^2+((mid.Z+7.25)/2.68)^2
			local wet=max(0,1-radius/.72)
			long=1.07*math.sqrt(wet)
			spec.k*=wet
		end
		local from,to=mid-way*long,mid+way*long*1.3
		if spec.inside and (abs(to.X)>9.6 or to.Z>17.6 or to.Z<.3 or abs(from.X)>9.6 or from.Z>17.6 or from.Z<.3) then
			from=V(clamp(from.X,-9.6,9.6),from.Y,clamp(from.Z,.3,17.6))
			to=V(clamp(to.X,-9.6,9.6),to.Y,clamp(to.Z,.3,17.6))
		end
		if (to-from).Magnitude<.6 then shine(row,0) continue end
		row.a.CFrame,row.b.CFrame=C(from),C(to)
		local wide=if spec.yard then .37 else .35+.016*far
		if not row.wide or abs(row.wide-wide)>.04 then row.wide=wide row.beam.Width0,row.beam.Width1=wide,wide*1.5 end
		shine(row,spec.k*1.1,spec.color)
	end
end

-- Wet -------------------------------------------------------------------------------------------------------
local function clearRain(self)
	-- Emit-only clients let the last particles expire in less than a second.
	pcall(function()
		self.drop:Clear()
		self.splash:Clear()
	end)
end
local function drips(self,now,black)
	local spots=if now.front=="Halt" and now.stage~="Rise" then DRIPS.Halt elseif now.front=="Yard" then DRIPS.Yard else DRIPS.Shaft
	local yard=spots==DRIPS.Yard
	local clock=self.clock
	if self.spots~=spots then
		if yard or self.spots==DRIPS.Yard then
			clearRain(self)
			self.drop.Lifetime=NumberRange.new(if yard then .65 else .62)
			for _,ring in self.rings do
				ring.at=-9
				ring.part.Material=if yard then M.SmoothPlastic else M.Glass
				ring.part.Color=if yard then RGB(101,106,108) else WATER
			end
		end
		self.spots=spots
		table.clear(self.drops)
		for i,at in spots or {} do self.drops[i]={at=at,due=clock+.3+i*.47%2.1} end
	end
	local camera=workspace.CurrentCamera
	local eye=camera and self.rules.Base:PointToObjectSpace(camera.CFrame.Position)
	local let=false
	for i,row in self.drops do
		if row.land and clock>=row.land then
			row.land=nil
			local ring=self.rings[1]
			for _,other in self.rings do if other.at<ring.at then ring=other end end
			ring.at,ring.place=clock,self.rules.Base*V(row.at.X,if yard then .033 else .11,row.at.Z)
			self.splash.Parent.CFrame=C(ring.place)
			self.splash:Emit(if calm(self) then 2 else 4)
		end
		if clock<row.due or let then continue end
		-- One in a frame, and each of them in its own time.
		row.due=clock+1.1+1.5*(.5+noise(clock*.7,i*3.7))
		if yard then row.due+=2.1+i*.38 end
		if black or not eye or ((row.at-eye)*FLAT).Magnitude>26 then continue end
		let=true
		row.land=clock+math.sqrt(2*(row.at.Y-.1)/DROP)
		self.leak.CFrame=self.rules.Base*C(row.at)
		self.drop:Emit(1)
	end
	for _,row in self.rings do
		local t=(clock-row.at)/.8
		if t>=1 or not row.place then
			if row.shown then row.shown=nil row.part.Transparency=1 end
			continue
		end
		row.shown=true
		local wide=.15+(if yard then .68 else 1.5)*math.sqrt(t)
		row.part.Size=V(.02,wide,wide)
		row.part.CFrame=C(row.place)*A(0,0,math.pi*.5)
		row.part.Transparency=if yard then .78+.22*t else .5+.5*t
	end
	local pipes=if spots==DRIPS.Halt then PIPES.Halt elseif spots==DRIPS.Shaft then PIPES.Shaft else nil
	local best,range
	for _,row in pipes or {} do
		local far=if eye then ((row[1]-eye)*FLAT).Magnitude-(if row==self.piped then 6 else 0) else 0
		if not best or far<range then best,range=row,far end
	end
	if best~=self.piped then
		self.piped=best
		if best then self.pipe.CFrame=self.rules.Base*CFrame.lookAt(best[1],best[1]+best[2]) end
	end
	local on=best~=nil and not black and range<34
	if self.steam.Enabled~=on then self.steam.Enabled=on end
	-- Dust hangs in a car. On the floor below it is wherever they are.
	local motes=not yard and not black
	if self.dust.Enabled~=motes then self.dust.Enabled=motes end
	if spots==DRIPS.Halt and eye and clock>=(self.moved or 0) then
		self.moved=clock+.5
		self.motes.CFrame=self.rules.Base*C(eye.X,8.7,min(-8,eye.Z))
	elseif spots==DRIPS.Shaft and self.moved then
		self.moved=nil
		self.motes.CFrame=self.rules.Base*C(0,10.4,9)
	end
end
-- Everybody's, in their own time. The one in front of their own face is hardly there.
local function breath(self,black)
	local ctx,clock=self.ctx,self.clock
	if clock<self.nextHead then return end
	self.nextHead=clock+.1
	local players=game:GetService("Players")
	local n=0
	for _,player in if players.GetPlayers then players:GetPlayers() else {ctx.player} do
		n+=1
		local row=self.mouths[n]
		if not row then break end
		-- Nothing of their own between them and his teeth.
		if player==ctx.player and ctx.biteCamera then row.puff:Clear() continue end
		if clock<row.at then continue end
		row.at=clock+BREATH*(.85+.3*noise(clock*.3,n*5.1))
		if black then continue end
		local mine=player==ctx.player
		if mine then
			local camera=workspace.CurrentCamera
			local me=ctx.me
			if not camera or not me or me.life~="Up" or me.breath or ctx.localBreath or ctx.biteCamera then continue end
			row.part.CFrame=camera.CFrame*C(0,-.42,-.95)*A(-.35,0,0)
			row.puff:Emit(2)
		else
			local body=player.Character
			local head=body and (body:FindFirstChild("Head") or body:FindFirstChild("HumanoidRootPart"))
			if not head then continue end
			local up=if head.Name=="Head" then -.15 else 1.45
			row.part.CFrame=head.CFrame*C(0,up,-.85)
			row.puff:Emit(4)
		end
	end
end

function Air:step(dt,now,black)
	if not self.folder then return end
	self.clock+=dt
	self.dt=dt
	local lights=self.ctx.lights
	self.gain=lights and lights.gain and lights.gain() or 1
	if now.stage=="Jolt" and self.stage~="Jolt" then self:whole() end
	self.stage=now.stage
	through(self)
	above(self,now,black)
	lying(self,now,black)
	drips(self,now,black)
	breath(self,black)
end
function Air:away()
	if not self.folder then return end
	for _,row in self.bars do shine(row,0) end
	for _,row in self.water do shine(row,0) end
	self:whole()
	clearRain(self)
	self.drop.Lifetime=NumberRange.new(.62)
	pcall(function() for _,mouth in self.mouths do mouth.puff:Clear() end end)
	for _,row in self.rings do row.part.Material,row.part.Color=M.Glass,WATER end
	for _,row in self.rings do row.at,row.shown=-9,nil row.part.Transparency=1 end
	for _,e in {self.dust,self.steam} do e.Enabled=false end
	self.spots,self.piped,self.moved,self.stage=nil,nil,nil,nil
	table.clear(self.drops)
end
function Air:destroy()
	if self.folder then self.folder:Destroy() end
	self.folder=nil
end

return Air
