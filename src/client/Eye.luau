-- The head the camera sits in. It has a pair of lungs under it and a pair of
-- feet under those, and it is frightened. Everything here is a small offset
-- laid over the ordinary view for one frame and taken off again before the
-- stock camera reads where you were looking. Position, pitch and roll carry
-- nearly all of it: a view that yaws by itself is a view that aims by itself.
local Run=game:GetService("RunService")
local Lamp=require(script.Parent.ControlsLamp)
local Canvases=require(script.Parent.Canvases)
local Eye={}
Eye.__index=Eye
local V,C,R,RGB=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local sin,cos,exp,min,max,abs,clamp,rad,pi,noise=math.sin,math.cos,math.exp,math.min,math.max,math.abs,math.clamp,math.rad,math.pi,math.noise
local FLAT=V(1,0,1)
local BIND="BlackoutEye"
local WIDE,FAST,STILL=70,74,64
Eye.Wide,Eye.Fast,Eye.Still=WIDE,FAST,STILL
-- Seen this near, and not in the last while, it makes you start.
local CLOSE,FORGET=17,14
local GRAIN=128
-- A knock on the head comes back past the middle once and stops.
local TIGHT,LOOSE=15,.42
-- The most a floor may do to anybody: studs, and radians of nod and of roll. And how
-- long it goes on doing it after whoever had hold of it has gone quiet.
local HEAVE,NOD,ROLL=.24,.045,.075
local QUIET=.25

local function smooth(t) t=clamp(t,0,1) return t*t*(3-2*t) end

local function edges(gui)
	local list={}
	for _,v in {{"Top",UDim2.fromScale(1,.46),UDim2.new(),90},{"Bottom",UDim2.fromScale(1,.46),UDim2.fromScale(0,.54),270},
		{"Left",UDim2.fromScale(.42,1),UDim2.new(),0},{"Right",UDim2.fromScale(.42,1),UDim2.fromScale(.58,0),180}} do
		local f=Instance.new("Frame")
		f.Name=v[1]
		f.Size,f.Position=v[2],v[3]
		f.BackgroundColor3=Color3.new()
		f.BackgroundTransparency=1
		f.BorderSizePixel=0
		f.Visible=false
		local g=Instance.new("UIGradient")
		g.Rotation=v[4]
		g.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.45,.5),NumberSequenceKeypoint.new(1,1)})
		g.Parent=f
		f.Parent=gui
		table.insert(list,f)
	end
	return list
end
-- Silver, not static. Made here once and slid about, never redrawn.
local function film(self)
	local fine,label=pcall(function()
		local images=assert(Canvases.take("Eye",{Grain={GRAIN,GRAIN}}),"no image memory")
		self.images=images
		local image=images.Grain
		local pixels=buffer.create(GRAIN*GRAIN*4)
		for i=0,GRAIN*GRAIN-1 do
			-- Two throws, so most of it is nearly nothing.
			local n=math.random()+math.random()-1
			local v=if n>0 then 255 else 0
			buffer.writeu32(pixels,i*4,v*65793+16777216*math.floor(abs(n)^1.4*255))
		end
		Canvases.fill(image,pixels,GRAIN,GRAIN)
		local l=Instance.new("ImageLabel")
		l.Name="Grain"
		l.BackgroundTransparency=1
		l.ScaleType=Enum.ScaleType.Tile
		l.TileSize=UDim2.fromOffset(GRAIN*1.5,GRAIN*1.5)
		l.Size=UDim2.new(1,GRAIN*3,1,GRAIN*3)
		l.ImageTransparency=1
		l.ImageContent=Content.fromObject(image)
		l.Parent=self.gui
		return l
	end)
	if fine then self.grain=label end
end

local function undo(self)
	local camera=self.camera
	if not camera then return end
	-- A replaced camera, a cutaway or a new body owns whatever it wrote.
	if camera.CFrame==self.last then camera.CFrame=self.ordinary end
	self.camera,self.last,self.ordinary=nil,nil,nil
end

function Eye.new(ctx)
	local self=setmetatable({ctx=ctx,walk={phase=0,speed=0},clock=0,
		-- pitch, yaw, roll, and how fast each is going
		p=0,w=0,r=0,vp=0,vw=0,vr=0,dip=0,vd=0,fall=0,
		lungs=0,chest=1,run=0,pant=0,amount=0,time=0,length=1,
		drain=0,low=0,blur=0,seenAt=-99,seen=0,nextGrain=0,shown={},floor={0,0,0,0},floorAt=-99},Eye)
	local lighting=game:GetService("Lighting")
	local grade=Instance.new("ColorCorrectionEffect")
	grade.Name="BlackoutNerves"
	grade.Enabled=false
	grade.Parent=lighting
	local daze=Instance.new("BlurEffect")
	daze.Name="BlackoutDaze"
	daze.Size=0
	daze.Enabled=false
	daze.Parent=lighting
	self.grade,self.daze=grade,daze
	local gui=Instance.new("ScreenGui")
	gui.Name="Eye"
	gui.ResetOnSpawn=false
	gui.IgnoreGuiInset=true
	gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder=1
	gui.Parent=ctx.gui.Parent
	self.gui=gui
	self.edges=edges(gui)
	film(self)
	Run:BindToRenderStep(BIND,Enum.RenderPriority.Camera.Value-1,function() undo(self) end)
	return self
end

-- An impulse, in radians: how far it would throw a loose head.
function Eye:kick(pitch,yaw,roll)
	if self.ctx.settings.reduced then return end
	self.vp+=(pitch or 0)*TIGHT*1.7
	self.vw+=(yaw or 0)*TIGHT*1.7
	self.vr+=(roll or 0)*TIGHT*1.7
end
-- amount 1 is standing next to something very heavy.
function Eye:shake(amount,seconds)
	if self.ctx.settings.reduced then return end
	amount=clamp(amount or 0,0,1.5)
	if amount<self.amount*(self.time/self.length) then return end
	self.amount,self.length=amount,max(.05,seconds or .4)
	self.time=self.length
end

-- Standing on something that is moving. Studs across and up, radians of pitch and
-- roll, said again every frame for as long as it is true.
function Eye:ride(x,y,pitch,roll)
	local f=self.floor
	f[1],f[2]=clamp(x or 0,-HEAVE,HEAVE),clamp(y or 0,-HEAVE,HEAVE)
	f[3],f[4]=clamp(pitch or 0,-NOD,NOD),clamp(roll or 0,-ROLL,ROLL)
	self.floorAt=self.clock
end
-- It went out from under them. 1 is a stomach left behind, and less than nothing is
-- the same floor arriving.
function Eye:drop(amount)
	if self.ctx.settings.reduced then return end
	self.vd+=clamp(amount or 0,-1,1)*3.2
end
local function rattle(self)
	if self.time<=0 then return 0,0,0,0,0 end
	local clock=self.clock
	local k=self.amount*(self.time/self.length)^1.5
	return .09*k*noise(clock*16,55.5),.11*k*noise(clock*15,61.9),
		.024*k*noise(clock*15,21.3),.012*k*noise(clock*14,33.8),.030*k*noise(clock*13,41.2)
end
-- The same floor and the same knocks, for a head that is looking out of somebody
-- else's helmet. None of the breath in it is theirs.
function Eye:borne()
	if self.ctx.settings.reduced or self.clock-self.floorAt>QUIET then return CFrame.identity end
	local f=self.floor
	local x,y,pitch,yaw,roll=rattle(self)
	return C(f[1]+x,f[2]+y+self.dip,0)*R(f[3]+pitch+self.p,yaw+self.w,f[4]+roll+self.r)
end

local function free(self,camera)
	local ctx=self.ctx
	local s,me=ctx.state,ctx.me
	if not camera or not s or not me or camera.CameraType~=Enum.CameraType.Custom then return false end
	if s.phase~="Active" and not (s.phase=="Lobby" and me.practice) then return false end
	-- The lens and the locker each hold the camera to a pose of their own. An
	-- offset under either one would come back as a turn of the head.
	local hide=ctx.hideView
	return not (ctx.biteCamera or me.life=="Grabbed" or me.hide or s.paused or me.rejoining
		or hide and (hide.inside or hide.out))
end
Eye.free=free

local function spring(self,dt)
	local n=max(1,math.ceil(dt*120))
	local h=dt/n
	for _=1,n do
		self.vp+=(-TIGHT*TIGHT*self.p-2*LOOSE*TIGHT*self.vp)*h
		self.vw+=(-TIGHT*TIGHT*self.w-2*LOOSE*TIGHT*self.vw)*h
		self.vr+=(-TIGHT*TIGHT*self.r-2*LOOSE*TIGHT*self.vr)*h
		self.p+=self.vp*h
		self.w+=self.vw*h
		self.r+=self.vr*h
		self.vd+=(-150*self.dip-15*self.vd)*h
		self.dip+=self.vd*h
	end
	if abs(self.p)+abs(self.w)+abs(self.r)+abs(self.vp)+abs(self.vw)+abs(self.vr)<.0004 then
		self.p,self.w,self.r,self.vp,self.vw,self.vr=0,0,0,0,0,0
	end
	if abs(self.dip)+abs(self.vd)<.0006 then self.dip,self.vd=0,0 end
end

local function body(self,root,me,dt)
	local walk=Lamp.stride(self.walk,root,me,dt)
	-- Settle on the boots that are actually heard. The one that has just come
	-- down is the bottom of the dip, and the weight goes over it.
	local space=self.ctx.audio and self.ctx.audio.space
	local feet=space and space.walkers and space.walkers[tostring(me.slot)]
	if feet and feet.left~=self.foot then
		self.foot=feet.left
		local off=((if feet.left then 0 else pi)-walk.phase+pi)%(2*pi)-pi
		walk.phase=(walk.phase+off*.4)%(2*pi)
	end
	-- Down off something. Slopes at a run are half this.
	local y=root.Position.Y
	local drop=if self.y and abs(y-self.y)<6 and dt>0 then (y-self.y)/dt else 0
	self.y=y
	if drop<-13 then self.fall=max(self.fall,-drop)
	elseif self.fall>0 and drop>-4 then
		self.vd-=min(3.4,(self.fall-8)*.17)
		self.fall=0
	end
end

local function lungsOf(self,me,dt)
	local ctx=self.ctx
	local held=me.life=="Up" and (ctx.localBreath==true or ctx.localBreath==nil and me.breath==true)
	local rules=ctx.rules
	local left=rules and rules.airLeft and rules.airLeft(me,ctx.now()) or 8
	if held and not me.breath then left=max(0,left) end
	local low=if held then clamp((3-left)/3,0,1) elseif me.winded then .3 else 0
	self.low+=(low-self.low)*(1-exp(-dt*(if low>self.low then 6 else 1.6)))
	-- It does not taper off. It stops.
	self.chest+=((if held then 0 else 1)-self.chest)*(1-exp(-dt*(if held then 16 else 3)))
	if self.held and not held then self.vd-=.35+1.1*clamp(1-left/8,0,1) end
	self.held=held
	self.pant+=((if me.winded then 1 else 0)-self.pant)*(1-exp(-dt*4))
	local tense=max(self.pant,.45*(ctx.fear or 0))
	self.lungs=(self.lungs+dt*2*pi/(2.4-1.3*tense))%(2*pi)
	return held,(if held then low else 0),tense
end

-- A shape where there should not be one. The hands start as well.
local function fright(self,dt)
	local ctx,clock=self.ctx,self.clock
	local threat=ctx.threat
	local near=threat and threat.visible and threat.distance<CLOSE and threat.mode~="Dormant" and threat.mode~="Recess"
	self.seen=if near then self.seen+dt else 0
	if not near or self.seen<.05 then return end
	if clock-self.seenAt>FORGET then
		local k=.6+.4*(1-threat.distance/CLOSE)
		local side=if noise(clock*7.7,2.2)>0 then 1 else -1
		self:kick(.034*k,.012*k*side,-.026*k*side)
		if not ctx.settings.reduced then self.vd-=.7*k end
		ctx.flinchAt=os.clock()
	end
	self.seenAt=clock
end

local function offset(self,me,held,low,tense)
	local walk,clock=self.walk,self.clock
	local ctx=self.ctx
	local fear=clamp(ctx.fear or 0,0,1)
	local pace=min(1.5,walk.speed/14)
	local quiet=if ctx.modal then .3 else 1
	-- A run is faster steps and hardly bigger ones. Five a second at two and a half times the
	-- height of a walk was not a run, it was a picture with something wrong with it.
	local big=pace*(1-.1*self.run)*(if me.life=="Down" then 1.5 else 1)*quiet
	local a,b=sin(walk.phase),cos(2*walk.phase)
	local x=.026*big*a
	local y=-.034*big*b+self.dip
	local pitch=-.0022*big*b+self.p+self.dip*.10
	local yaw=.0009*big*a+self.w
	local roll=-.0042*big*a+self.r
	-- Breath. The shoulders lift the head and the chin follows.
	local air=sin(self.lungs)*self.chest*quiet
	y+=(.011+.016*tense)*air
	pitch+=(.0021+.0038*tense)*sin(self.lungs-.5)*self.chest*quiet
	-- A held one shakes when it is nearly gone. So does anybody who knows
	-- what they are holding it for.
	local nerves=max(low*low*1.15,fear^2.2*(if held then .35 else .75))*quiet
	if nerves>.01 then
		pitch+=.0052*nerves*noise(clock*8.7,.7)
		yaw+=.0030*nerves*noise(clock*7.9,4.4)
		roll+=.0060*nerves*noise(clock*8.3,9.1)
		y+=.016*nerves*noise(clock*9.3,13.7)
	end
	local kx,ky,kp,kw,kr=rattle(self)
	x,y,pitch,yaw,roll=x+kx,y+ky,pitch+kp,yaw+kw,roll+kr
	if clock-self.floorAt<=QUIET then
		local f=self.floor
		x+=f[1] y+=f[2] pitch+=f[3] roll+=f[4]
	end
	return x,y,pitch,yaw,roll
end

-- The angle of view. Whoever else is using it has it for as long as they like,
-- and this carries on from wherever they leave it.
local function angle(self,camera,mine,held,dt)
	local ctx=self.ctx
	local hide=ctx.hideView
	if not mine or hide and hide.wide then
		self.fov=nil
		local s=ctx.state
		if camera and self.rest and s and s.phase~="Active" and not ctx.biteCamera then
			-- The shift is over. The title was framed with the old lens.
			camera.FieldOfView,self.rest=self.rest,nil
		end
		return
	end
	self.rest=self.rest or camera.FieldOfView
	if self.lens~=camera then self.lens,self.fov=camera,nil end
	if not self.fov or abs(camera.FieldOfView-self.wrote)>.05 then self.fov,self.wrote=camera.FieldOfView,camera.FieldOfView end
	local want=if ctx.settings.reduced then WIDE elseif held then STILL else WIDE+(FAST-WIDE)*self.run
	local fov=self.fov
	fov+=(want-fov)*(1-exp(-dt*(if held then 1.9 else 3.4)))
	if abs(want-fov)<.12 then fov=want end
	self.fov=fov
	local step=math.floor(fov*4+.5)*.25
	if step~=self.wrote then
		camera.FieldOfView=step
		self.wrote=step
	end
end

function Eye:early(dt)
	dt=min(dt,.1)
	self.clock+=dt
	local ctx=self.ctx
	local camera=workspace.CurrentCamera
	-- A dropped frame can skip the one that would have put it back.
	undo(self)
	local me=ctx.me
	local mine=free(self,camera)
	local character=ctx.player.Character
	local root=character and character:FindFirstChild("HumanoidRootPart")
	if me and root then body(self,root,me,dt) else self.y=nil end
	local held,low,tense=false,0,0
	if me then held,low,tense=lungsOf(self,me,dt) end
	self.time=max(0,self.time-dt)
	local sprint=me and me.sprint and me.life=="Up" and self.walk.speed>15
	self.run+=((if sprint then 1 else 0)-self.run)*(1-exp(-dt*4.5))
	if mine then fright(self,dt) end
	spring(self,dt)
	if ctx.settings.reduced then
		self.p,self.w,self.r,self.dip,self.vp,self.vw,self.vr,self.vd,self.time=0,0,0,0,0,0,0,0,0
	end
	angle(self,camera,mine,held,dt)
	if not mine or ctx.settings.reduced then return end
	local x,y,pitch,yaw,roll=offset(self,me,held,low,tense)
	local ordinary=camera.CFrame
	camera.CFrame=ordinary*(C(x,y,0)*R(pitch,yaw,roll))
	-- Read it back. It is compared, and storage rounds.
	self.camera,self.ordinary,self.last=camera,ordinary,camera.CFrame
end

function Eye:cue(kind,_pos,detail,epoch)
	local ctx=self.ctx
	local s,me=ctx.state,ctx.me
	if not s or not me or epoch and s.epoch and epoch<s.epoch then return end
	if tostring(detail)~=tostring(me.slot) then return end
	if kind=="Gasp" then
		self.blur=max(self.blur,.8)
		self:kick(.030,0,.008)
	elseif kind=="Struggle" then self:shake(.5,.22)
	elseif kind=="TorchCrack" then self:shake(.7,.3) end
end

-- What it does to seeing. The colour goes first and then the sides.
function Eye:step(dt)
	dt=min(dt,.1)
	local ctx=self.ctx
	local s,me=ctx.state,ctx.me
	local live=s and me and s.phase=="Active" and not s.paused
	local fear=if live then clamp(ctx.fear or 0,0,1) else 0
	if live and self.life and self.life~=me.life and me.life=="Up" then self.blur=1 end
	self.life=me and me.life
	if not live then self.low,self.blur=0,0 end
	local want=if live then min(1,.62*fear^1.3+.7*self.low) else 0
	if ctx.settings.contrast then want*=.35 end
	-- In The Climb it is what is in front of them that takes the colour out of things.
	want*=1-.85*(ctx.clear or 0)
	self.drain+=(want-self.drain)*(1-exp(-dt*(if want>self.drain then 3 else .9)))
	if self.drain<.004 and want==0 then self.drain=0 end
	local d=math.floor(self.drain*60+.5)/60
	if d~=self.shown.d then
		self.shown.d=d
		local g=self.grade
		if g.Enabled~=(d>0) then g.Enabled=d>0 end
		g.Saturation,g.Contrast,g.Brightness=-.5*d,.11*d,-.022*d
		g.TintColor=Color3.new(1,1,1):Lerp(RGB(206,218,226),d)
	end
	self.blur=max(0,self.blur-dt/1.5)
	local size=math.floor(15*smooth(self.blur)*2+.5)*.5
	if size~=self.shown.size then
		self.shown.size=size
		self.daze.Size=size
		self.daze.Enabled=size>0
	end
	-- Veil draws the resting corners. These come in from further out.
	local rim=.9*self.low^1.4+(if live then .16*fear*fear+(if ctx.veil then 0 else .4) else 0)
	if ctx.settings.contrast then rim*=.35 end
	rim*=1-.6*(ctx.clear or 0)
	rim=math.floor(min(.94,rim)*50+.5)/50
	if rim~=self.shown.rim then
		self.shown.rim=rim
		for _,f in self.edges do
			f.Visible=rim>0
			f.BackgroundTransparency=1-rim
		end
	end
	local grain=self.grain
	if grain then
		local amount=if live then (.07+.06*self.drain)*(1-(ctx.clear or 0)) else 0
		if ctx.settings.contrast then amount=0 end
		local shade=math.floor((1-amount)*200+.5)/200
		if shade~=self.shown.grain then
			self.shown.grain=shade
			grain.ImageTransparency=shade
			grain.Visible=shade<1
		end
		if amount>0 and not ctx.settings.reduced and self.clock>=self.nextGrain then
			self.nextGrain=self.clock+1/14
			grain.Position=UDim2.fromOffset(-math.random(0,GRAIN*3//2),-math.random(0,GRAIN*3//2))
		end
	end
end

function Eye:destroy()
	Run:UnbindFromRenderStep(BIND)
	undo(self)
	local camera=self.lens
	if camera and self.fov and self.rest and abs(camera.FieldOfView-self.wrote)<=.05 then camera.FieldOfView=self.rest end
	self.grade:Destroy()
	self.daze:Destroy()
	self.gui:Destroy()
	if self.images then Canvases.give("Eye",self.images) end
end
return Eye
