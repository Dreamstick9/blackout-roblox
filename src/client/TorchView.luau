-- The dynamo torch in your hand. ControlsLamp decides how much light there is
-- and where the wrist has got to. This draws the thing and says where the
-- light leaves it. Drawn close and small, so a wall never has to swallow it.
local Parts=require(script.Parent.GripParts)
local Leather=require(script.Parent.GripLeather)
local View={}
View.__index=View
local V,C,R,RGB,M=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB,Enum.Material
local clamp,exp,max,min,rad,pi=math.clamp,math.exp,math.max,math.min,math.rad,math.pi
local SIZE,LEAST=.6,.15
local DEPTH=1.9
-- The bulb sits in the drum. Every face you can see from behind looks away
-- from it, so the torch never lights its own back.
local SEAT=V(0,.46,-.02)
local TIP=V(0,.46,-.64)
local THROW=.17
-- A brighter middle and no ring round it: wide, and no more than two thirds of the beam.
local CORE,CORE_WIDE,CORE_REACH=1.5,30,75
local BROKEN_WIDE,BROKEN_REACH=22,50
-- Clipped to the chest while both hands are busy, held at the belt to wind.
local CHEST,BELT=V(.26,-.40,-.12),V(.08,-.55,-.30)
local BOTH={Stripes=true,Dots=true,Bars=true,Case=true}
local ember,dull=RGB(226,150,72),RGB(38,33,26)

local function ease(t) t=clamp(t,0,1) return t*t*(3-2*t) end
local function shrink(frame,k) return frame+frame.Position*(k-1) end
local function mirror(frame)
	local x,y,z,a,b,c,d,e,f,g,h,i=frame:GetComponents()
	return CFrame.new(-x,y,z,a,-b,-c,-d,e,f,-g,h,i)
end

-- The engine draws no part thinner than a twentieth of a stud, and all of this
-- is drawn at half its size. A mesh in a thicker block can be any width.
local BLOCK=.4
local function sliver(g,name,at,size,color,material)
	local p=g:make(name,at,V(BLOCK,BLOCK,BLOCK),color,material)
	local mesh=Instance.new("BlockMesh")
	mesh.Scale=size/BLOCK
	mesh.Parent=p
	return p
end

local function build()
	local rubber,shell,steel,worn,tape=RGB(30,33,33),RGB(47,54,51),RGB(104,109,104),RGB(150,146,132),RGB(112,99,74)
	local round=Enum.PartType.Cylinder
	local upright,along=R(0,0,pi*.5),R(0,pi*.5,0)
	local g=Parts.new("Dynamo torch")
	local function tube(name,at,length,wide,color,material) return g:make(name,at,V(length,wide,wide),color,material or M.Metal,round) end
	tube("Bar",upright,.48,.15,rubber,M.Rubber)
	tube("Heel",C(0,-.26,0)*upright,.05,.19,steel)
	sliver(g,"Guard",C(0,0,-.17),V(.05,.44,.025),worn)
	sliver(g,"Guard",C(0,-.21,-.08)*R(-.35,0,0),V(.05,.03,.2),worn)
	g:make("Yoke",C(0,.25,-.03),V(.17,.06,.3),steel)
	g.drum=tube("Drum",C(0,.46,.01),.30,.40,shell,M.SmoothPlastic)
	for _,x in {-.135,.135} do tube("Band",C(x,.46,.01),.035,.42,steel) end
	tube("Barrel",C(0,.46,-.28)*along,.30,.29,shell,M.SmoothPlastic)
	tube("Tape",C(0,.46,-.25)*along,.10,.302,tape,M.Fabric)
	tube("Neck",C(0,.46,-.41)*along,.05,.34,steel)
	tube("Bell",C(0,.46,-.51)*along,.17,.43,shell,M.SmoothPlastic)
	tube("Rim",C(0,.46,-.60)*along,.035,.455,worn)
	-- Where a thumb and a floor have been at the paint.
	sliver(g,"Chip",C(.075,.625,.115)*R(.79,.1,.2),V(.075,.012,.05),worn)
	sliver(g,"Chip",C(-.04,.60,-.50)*R(0,.5,0),V(.05,.15,.05),worn)
	local plate=g:make("Maker",C(0,.43,.211)*R(.08,0,0),V(.21,.075,.02),RGB(168,132,65))
	local face=Instance.new("SurfaceGui")
	face.Face,face.CanvasSize,face.LightInfluence=Enum.NormalId.Back,Vector2.new(280,100),1
	face.Parent=plate
	local stamp=Instance.new("TextLabel")
	stamp.Size,stamp.BackgroundTransparency=UDim2.fromScale(1,1),1
	stamp.Text,stamp.Font,stamp.TextScaled="WARD  74",Enum.Font.Code,true
	stamp.TextColor3=dull
	stamp.Parent=face
	-- The only place the charge is ever written down.
	g.lamps={}
	for i=1,4 do
		table.insert(g.lamps,sliver(g,"Charge",C(-.105+(i-1)*.07,.575,.180)*R(-.61,0,0),V(.036,.036,.02),dull,M.SmoothPlastic))
	end
	-- One pool of light for all four, just above the plate.
	local pin=Instance.new("Attachment")
	pin.Name="ChargeRow"
	pin.Position=V(0,.12,.27)*SIZE
	pin.Parent=g.drum
	local glow=Instance.new("PointLight")
	glow.Name,glow.Color="TellTales",ember
	glow.Range,glow.Shadows,glow.Brightness=1,false,0
	glow.Parent=pin
	g.charge=glow
	tube("Hub",C(-.19,.46,.01),.08,.13,worn)
	g.crank=#g.parts+1
	sliver(g,"Crank",C(),V(.03,THROW+.07,.055),worn)
	tube("Knob",C(),.15,.085,rubber,M.Rubber)
	g.core=#g.parts+1
	local seat=g:make("Core",C(SEAT),V(.05,.05,.05),shell)
	seat.Transparency=1
	local hot=Instance.new("SpotLight")
	hot.Name="Core"
	hot.Face=Enum.NormalId.Front
	hot.Angle,hot.Range,hot.Brightness,hot.Shadows=CORE_WIDE,CORE_REACH,0,false
	hot.Parent=seat
	g.hot=hot
	-- What comes back off the room onto the glove. Reaches nothing else.
	local mount=Instance.new("Attachment")
	mount.Name="Backwash"
	mount.Position=V(-.35,.42,.62)*SIZE
	local wash=Instance.new("PointLight")
	wash.Range,wash.Brightness,wash.Shadows=2,0,false
	wash.Parent=mount
	mount.Parent=g.drum
	-- Part of the torch, and no lamp of the building. See LightKit.
	for _,lamp in {glow,hot,wash} do lamp:SetAttribute("OwnTorch",true) end
	g.mount,g.wash=mount,wash
	g.grip=R(0,0,-pi*.5)
	g.side=1
	return g
end
-- One crack, in from the edge and most of the way across, and where it has forked.
-- Corners and the width at each. This close to the bulb a wire's width of it is a
-- black branch across a room. The bell hides it from the person behind.
-- It has to stand far enough in for the widest of the light to go over the edge of it.
local PANE=.35
local cracks={
	{{.176,.106,.026},{.147,.073,.022},{.099,.085,.018},{.037,.020,.015},{-.009,.030,.012},{-.074,-.034,.010}},
	{{.147,.073,.016},{.130,.003,.013},{.151,-.065,.011},{.127,-.127,.010}},
	{{.099,.085,.014},{.065,.138,.011},{.070,.188,.010}},
	{{.037,.020,.011},{.018,-.042,.010},{-.020,-.079,.008}},
}
local glass=RGB(4,4,4)
local function broken()
	local g=Parts.new("Broken glass")
	for _,line in cracks do
		for i=2,#line do
			local a,b=line[i-1],line[i]
			local x,y=b[1]-a[1],b[2]-a[2]
			-- A little long, so a corner is a corner and not a gap.
			sliver(g,"Crack",C((a[1]+b[1])*.5,(a[2]+b[2])*.5,-PANE)*R(0,0,math.atan2(y,x)-pi*.5),
				V((a[3]+b[3])*.5,math.sqrt(x*x+y*y)+.008,.01),glass,M.SmoothPlastic).CastShadow=true
		end
	end
	return g
end
-- What you can see of it from behind. The blow split the bell as well, on the side
-- that faces you, and the light comes out through the split.
local seam={{-.606,2.20,.020},{-.572,2.31,.017},{-.548,2.21,.015},{-.505,2.37,.013},{-.470,2.31,.010},{-.436,2.44,.007}}
local spur={{-.505,2.37,.009},{-.488,2.55,.008},{-.462,2.62,.006}}
local function split()
	local g=Parts.new("Split bell")
	local function at(p)
		local r=if p[1]<-.585 then .232 else .219
		return V(math.cos(p[2])*r,.46+math.sin(p[2])*r,p[1]),V(math.cos(p[2]),math.sin(p[2]),0)
	end
	for _,line in {seam,spur} do
		for i=2,#line do
			local a,out=at(line[i-1])
			local b=at(line[i])
			sliver(g,"Split",CFrame.lookAt(a:Lerp(b,.5),b,out),V(line[i][3],.012,(b-a).Magnitude+.012),dull,M.SmoothPlastic)
		end
	end
	return g
end

-- What falls out of it. Where each piece was on the pane, how it leaves, how it
-- tumbles and how big it is.
local pieces={{.09,.12,.5,.9,3,.050},{-.05,.15,-.7,1.1,-7,.030},{.15,.02,1.0,.4,5,.040},{.02,-.04,.1,.2,-4,.036},
	{.12,-.08,.8,-.1,9,.024},{-.10,.03,-1.1,.5,-6,.028},{.05,.18,.2,1.5,8,.022}}
local DROP=.85
local function shards()
	local g=Parts.new("Glass")
	for _,p in pieces do
		local s=sliver(g,"Glass",C(),V(p[6],p[6]*.62,.008),RGB(206,220,216),M.Glass)
		s.Transparency=.25
	end
	return g
end
local function shed(self,world,k)
	self.bits=self.bits or shards()
	self.fall={at=0,from=world*C(V(TIP.X,TIP.Y,TIP.Z)*k),k=k}
	local mix=self.ctx.audio and self.ctx.audio.mix
	if not mix or not mix.shot then return end
	local at=self.fall.from.Position
	mix:shot("Glass",at,16,.34,1.75,4)
	mix:shot("Glass",at,12,.20,2.2,3)
end
local function falling(self,dt)
	local fall=self.fall
	if not fall then return end
	fall.at+=dt
	local t=fall.at
	if t>DROP then
		self.fall=nil
		self.bits:hide()
		return
	end
	local g,k=self.bits,fall.k
	for i,p in pieces do
		-- Out of the bell and then straight down, whichever way it is pointing.
		local out=fall.from*V(p[1]*k,p[2]*k,-.02*k)
		local away=fall.from:VectorToWorldSpace(V(p[3],p[4],-.9))*(t*k)
		g.offsets[i]=C((out+away-V(0,8.5*t*t*k,0))/k)*R(p[5]*t,p[5]*1.7*t,p[5]*.6*t)
	end
	g.step=t
	g:draw(self.batch,C(),k)
end

function View.new(ctx,rays)
	local model=Instance.new("Model")
	model.Name="Torch"
	return setmetatable({ctx=ctx,rays=rays,batch={model=model,parts={},frames={}},body=build(),glove=Leather.new({Grip=true}),
		side=1,out=0,k=SIZE,far=14,count=0,stow=CHEST,b=-1,w=-1},View)
end

-- Which hand it is in, and whether there is a hand for it at all. Follows the
-- same order of claims as the gloves do.
function View.claim(ctx,me,gloved:boolean?):(number,boolean)
	local tool=if ctx.mode and ctx.mode()=="Touch" and not ctx.settings.lefty then -1 else 1
	local hold=me.hold or ctx.localHold
	if hold and hold.revive then return 1,false end
	if me.hand then return -tool,not BOTH[me.hand] end
	local holding=me.breath==true or ctx.localBreath==true
	local belt=me.belt and me.belt[me.selected]
	local side=if belt and belt~="" then -tool else 1
	if (me.winding or ctx.localWind) and not holding and not hold then return side,not gloved end
	-- Kit goes back to the belt for none of these. A bare right hand does.
	if side==1 then
		if hold and hold.id~="Sign" and hold.id~="Confirm" then return 1,false end
		local age=ctx.now()-((me.shoveUntil or 0)-3)
		if ctx.shoveWindup or age>=0 and age<=.32 then return 1,false end
	elseif holding then return -1,false end
	return side,true
end

local function gloves()
	local model=workspace:FindFirstChild("Work gloves")
	return model~=nil and model:FindFirstChild("Hand dynamo")~=nil
end

local function face(self,side)
	if self.body.side==side then return end
	local g=self.body
	for i,at in g.offsets do g.offsets[i]=mirror(at) end
	g.mount.Position*=V(-1,1,1)
	g.grip=mirror(g.grip)
	g.side=side
	self.turned=nil
	self.glove:show(self.batch,-side,C(),nil,nil,1)
end
local function light(self,h,shown)
	local g=self.body
	local b=if shown then CORE*h.glow*(if h.cracked then .55 else 1) else 0
	if math.abs(b-self.b)>=.015 or b==0 and self.b~=0 then
		self.b=b
		g.hot.Brightness=b
		g.wash.Brightness=.13*b
	end
	if self.tone~=h.tone then
		self.tone=h.tone
		g.hot.Color,g.wash.Color=h.tone,h.tone
	end
	if self.cracked~=h.cracked then
		-- Whoever comes back into the building with it broken has seen it happen.
		if h.cracked and self.cracked==false then self.due=true end
		self.cracked=h.cracked
		-- What is left of the lens throws its hot spot off to one side.
		g.offsets[g.core]=C(SEAT)*(if h.cracked then R(.10,-.17*g.side,0) else C())
		g.hot.Angle,g.hot.Range=if h.cracked then BROKEN_WIDE else CORE_WIDE,if h.cracked then BROKEN_REACH else CORE_REACH
		g.step=nil
	end
	local lit=clamp(math.ceil(h.cell*4-.15),0,4)
	if lit~=self.lit then
		self.lit=lit
		g.charge.Brightness=.08*lit
		for i,lamp in g.lamps do
			lamp.Material=if i<=lit then M.Neon else M.SmoothPlastic
			lamp.Color=if i<=lit then ember else dull
		end
	end
end
local function crank(self,turn)
	if self.turned==turn then return end
	self.turned=turn
	local g=self.body
	local x=-g.side
	g.offsets[g.crank]=C(x*.235,.46,.01)*R(turn,0,0)*C(0,THROW*.5,0)
	g.offsets[g.crank+1]=C(x*.32,.46+math.cos(turn)*THROW,.01+math.sin(turn)*THROW)
	g.step=turn
end

-- Out of sight at once, light and all.
function View:away()
	if self.out==0 and not self.batch.model.Parent then return end
	self.out=0
	self.batch.model.Parent=nil
	self.k=SIZE
	self.fall=nil
	if self.bits then self.bits:hide() end
end

local function draw(self,h,frame,k)
	local batch,eye=self.batch,h.eye
	table.clear(batch.parts)
	table.clear(batch.frames)
	local world=eye*shrink(frame,k)
	self.body:draw(batch,world,k)
	self.glove:show(batch,self.side,eye,world*shrink(self.body.grip,k),"Grip",k)
	if h.cracked then
		self.crack,self.split=self.crack or broken(),self.split or split()
		self.crack:draw(batch,world*C(SEAT*k),k)
		-- The split is on the side of whoever is looking, in either hand.
		if self.split.side~=self.side then
			if (self.split.side or 1)~=self.side then for i,at in self.split.offsets do self.split.offsets[i]=mirror(at) end end
			self.split.side=self.side
		end
		self.split:draw(batch,world,k)
		local glow=math.floor(clamp(if h.on then h.glow else 0,0,1)*12+.5)/12
		if glow~=self.leak or h.tone~=self.leakTone then
			self.leak,self.leakTone=glow,h.tone
			for _,p in self.split.parts do
				p.Color=dull:Lerp(h.tone,glow)
				p.Material=if glow>.1 then M.Neon else M.SmoothPlastic
			end
		end
		-- The first time it is up again after the blow, what is loose falls out.
		if self.due and self.out>=1 then
			self.due=nil
			self.knocked=1
			if not h.calm then shed(self,world,k) end
		end
	elseif self.crack then
		self.crack:hide()
		self.split:hide()
		self.due=nil
	end
	falling(self,h.dt)
	if not batch.model.Parent then batch.model.Parent=workspace end
	if #batch.parts>0 then workspace:BulkMoveTo(batch.parts,batch.frames,Enum.BulkMoveMode.FireCFrameChanged) end
end

-- h: eye, camera, me, dt, calm, clock, yaw, pitch, x, y, on, glow, cell,
-- cracked, turn, turning, tone. Returns where the light is and where it points.
function View:step(h):CFrame
	local ctx,me,dt,eye=self.ctx,h.me,h.dt,h.eye
	if ctx.modal or me.hide or ctx.biteCamera then self:away() end
	local gloved=h.turning and gloves()
	local side,held=View.claim(ctx,me,gloved)
	held=held and not (ctx.modal or me.hide or ctx.biteCamera)
	-- It goes down in one hand and comes up in the other.
	if side~=self.side then
		if self.out<=0 then self.side=side else held=false end
	end
	self.out=clamp(self.out+(if held then dt/.27 else -dt/.17),0,1)
	if h.calm then self.out=if held then 1 else 0 end
	face(self,self.side)
	local out=ease(self.out)
	local steady=1-exp(-9*dt)
	self.stow=self.stow:Lerp(if h.turning then BELT else CHEST,steady)

	-- Point it at what is being looked at, not at a line beside it.
	self.count+=1
	if h.calm then self.far=14 elseif self.count%3==1 or not self.wanted then
		local hit=workspace:Raycast(eye.Position,eye.LookVector*40,self.rays)
		self.wanted=if hit then clamp(hit.Distance,2.4,40) else 40
	end
	if not h.calm then self.far+=(self.wanted-self.far)*steady end
	local size=h.camera.ViewportSize
	local tall=DEPTH*math.tan(rad(h.camera.FieldOfView*.5))
	local at=V(self.side*.54*clamp(size.X/max(1,size.Y),.62,1.9)*tall,-tall*(.97+.95*(1-out)),-DEPTH)
	local k=self.k
	local near=(at+SEAT)*k
	local d=V(-near.X,-near.Y,-self.far-near.Z)
	local toe=clamp(math.atan2(-d.X,-d.Z),-.42,.42)
	local rise=clamp(math.atan2(d.Y,math.sqrt(d.X*d.X+d.Z*d.Z)),-.3,.3)
	local aim=R(0,h.yaw+toe,0)*R(h.pitch+rise,0,0)
	-- Turned over in the hand to see what is left of it. The light stays where it is.
	self.knocked=if h.calm then 0 else max(0,(self.knocked or 0)-dt/1.3)
	local look=ease(min(1,3*self.knocked))*.42
	local frame=C(at+V(h.x,h.y,0)*1.6)*aim*R(0,0,(look-.09)*self.side)

	-- Pull it in before a wall reaches the bell. Moving the scale with the
	-- depth keeps it the same size in the eye.
	local tip=frame*TIP
	local far=tip.Magnitude
	local hit=workspace:Raycast(eye.Position,eye:VectorToWorldSpace(tip.Unit*(far*SIZE+.2)),self.rays)
	local room=if hit then clamp((hit.Distance-.1)/far,LEAST,SIZE) else SIZE
	self.k=if room<k then room else min(room,k+(room-k)*(1-exp(-7*dt))+.0005)
	k=self.k

	local visible=self.out>0
	light(self,h,visible)
	if visible then
		crank(self,h.turn)
		draw(self,h,frame,k)
	elseif self.batch.model.Parent then self:away() end
	local clip=C(self.stow+V(h.x,h.y,0))*R(0,h.yaw,0)*R(h.pitch,0,0)
	if not visible then return eye*clip end
	local lens=shrink(frame,k)*C(SEAT*k)
	return eye*(if out>=1 then lens else clip:Lerp(lens,out))
end

function View:destroy()
	self:away()
	self.glove:destroy()
	self.body:destroy()
	for _,g in {self.crack or false,self.split or false,self.bits or false} do if g then g:destroy() end end
	self.batch.model:Destroy()
end
return View
