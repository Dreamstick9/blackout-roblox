--!nonstrict
-- What the building does on the long night that no one act owns. The pumps get
-- into everything that is loose. The floor of the generator room keeps what stood
-- on it. The first loud thing anybody does is met with silence.
--
-- It also runs the views of the acts. Each is a module of its own, in the package
-- if it is there: FlywheelView, RadioView, CageView, NestView, ClimbView and
-- ClimbSound. They have new(ctx) and may have early(dt), step(dt),
-- cue(kind, pos, detail, epoch) and destroy(). One that keeps failing is put away
-- and the rest carry on.
--
-- For anybody drawing or sounding the night:
--   ctx.pumps    nil, or {at, level}. When they started, and 0 to 1 eased in and
--                out. The table is kept, so read it and do not hold it
--   ctx.steady   steady(kind) puts one kind of loose thing back on its seat, for
--                whoever is about to knock it off
local package=script.Parent
local View={}
View.__index=View
local V,C,A,RGB=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local UP,FLAT=Vector3.yAxis,V(1,0,1)
local noise,sin,clamp,rad,exp=math.noise,math.sin,math.clamp,math.rad,math.exp

View.Acts={"FlywheelView","RadioView","CageView","NestView","CameraRoom","ClimbView","ClimbModels","SignedView","RiderView","LastLight","CylindersView","KnifeView","PassageLamps","RampLips","HandsetView","HallGatesView","HatsView","BeforeView","ClimbTries","BandGuide","ThrowGuide","CrewPhoto","StringsView","DeadSetView","LastTorchView","RoomLight","RoomAir","WorksSound","ClimbLight","ClimbDread","ClimbHaunt","ClimbSound"}
local FAULTS=3
-- The pumps -----------------------------------------------------------------------
local RISE,FALL=1.1,1.6
local NEAR,MOST=46,20
-- How far a loose thing gets from its seat. Two or three pixels of a cup across
-- a room, so it is seen by somebody looking and by nobody else.
local SHIFT,TIP=.022,rad(1.1)
local rims={"Cups","Washers","Chain"}
local hung={Chain=true,Swing=true}
-- Things in the night's furniture that are only resting where they are.
local idle={Swing=true,Pan=true,Receiver=true,Hammer=true,Needle=true}
-- The trail ----------------------------------------------------------------------------
local STRIDE,WIDE=1.06,.62
local PRINTS=44
local WET,DRY=55,110
local BLACK,SHEEN=RGB(11,15,17),RGB(116,138,144)
-- How long the rooms say nothing after the first thing anybody forces. The knock
-- that answers it comes a second and a half in.
local HELD=2.8

local function present(name)
	return if typeof(package)=="Instance" then package:FindFirstChild(name) else package[name]
end
local function ease(t) t=clamp(t,0,1) return t*t*(3-2*t) end

-- The acts ------------------------------------------------------------------------------
local function call(item,method,...)
	local work=item.view and item.view[method]
	if not work then return end
	local fine,why=pcall(work,item.view,...)
	if fine then return end
	item.faults+=1
	if item.faults==1 then warn("[BLACKOUT] "..item.id.." / "..tostring(why)) end
	if item.faults<FAULTS then return end
	local view=item.view
	item.view=nil
	if view.destroy then pcall(view.destroy,view) end
end
local function each(self,method,...)
	for _,item in self.acts do call(item,method,...) end
end

function View.new(ctx)
	local rays=RaycastParams.new()
	rays.IncludeInstances={ctx.world.Scenery}
	rays.RespectCanCollide=true
	local self=setmetatable({ctx=ctx,rays=rays,acts={},clock=0,level=0,loose={},moved={},nextLoose=0,
		pumps={at=0,level=0},trail={},images={}},View)
	ctx.steady=function(kind) self:rest(kind) end
	local order=table.clone(View.Acts)
	table.insert(order,"Pictures")
	local index=table.find(order,"RoomLight") or #order+1
	for i=9,1,-1 do table.insert(order,index,"Room_L0"..i) end
	for _,id in order do
		local module=present(id)
		if not module then continue end
		local fine,view=pcall(function()
			local source=require(module)
			if source.new then return source.new(ctx) end
		end)
		if fine and not view then continue end
		if fine then table.insert(self.acts,{id=id,view=view,faults=0})
		else warn("[BLACKOUT] "..id.." / "..tostring(view)) end
	end
	return self
end

-- Pumps ---------------------------------------------------------------------------------
-- Everything on a counter, a hook or a stand near enough to be seen moving.
local function gather(self,eye)
	local found={}
	local world=self.ctx.world
	local function add(model,kind,swing)
		if not model or not model.Parent then return end
		local at=model:GetPivot()
		local d=(at.Position-eye).Magnitude
		if d>NEAR then return end
		-- What is already shaking keeps the seat it was found on. Anything else that
		-- is not on its own seat is being moved by somebody. A tray hung out for good
		-- is as far off its seat as it goes.
		local old=self.moved[model]
		local seat=if model.Name~="Tray" then model:GetAttribute("Home") else nil
		if seat and not old and ((seat.Position-at.Position).Magnitude>.02 or seat.LookVector:Dot(at.LookVector)<.9995
			or seat.UpVector:Dot(at.UpVector)<.9995) then return end
		table.insert(found,old or {model=model,kind=kind,swing=swing,home=seat or at,seed=#found*7.31+at.Position.X*.37,far=d})
		found[#found].far=d
	end
	for _,kind in rims do
		local ref=world.Markers:FindFirstChild("Rattle_"..kind)
		local marker=ref and ref.Value
		if not marker or not marker.Parent or self.ctx.rattles and self.ctx.rattles[kind] then continue end
		for _,piece in marker.Parent:GetChildren() do
			if not piece:GetAttribute("LoosePiece") then continue end
			local render=piece:FindFirstChild("Render")
			add(if render and render.Value then render.Value else piece,kind,hung[kind])
		end
	end
	for _,model in world.Scenery:GetChildren() do
		if not model:IsA("Model") then continue end
		local piece=model:GetAttribute("Piece")
		if not piece then continue end
		-- A drawer left hanging out is a tray on two bent runners.
		if model:GetAttribute("Open")==true then add(model:FindFirstChild("Tray"),piece) end
		for _,child in model:GetChildren() do
			-- Anything an act is moving belongs to the act.
			if idle[child.Name] and child:GetAttribute("Motion") and (child:GetAttribute("At") or 0)==0 then
				add(child,piece,hung[child.Name])
			end
		end
	end
	table.sort(found,function(a,b) return a.far<b.far end)
	for i=#found,MOST+1,-1 do found[i]=nil end
	local keep={}
	for _,row in found do keep[row.model]=true end
	for model,row in self.moved do if not keep[model] then self:seat(row) end end
	self.loose=found
end
function View:seat(row)
	self.moved[row.model]=nil
	if row.model.Parent then row.model:PivotTo(row.home) end
end
function View:rest(kind)
	for _,row in self.moved do if not kind or row.kind==kind then self:seat(row) end end
	if not kind then self.loose={} return end
	for i=#self.loose,1,-1 do if self.loose[i].kind==kind then table.remove(self.loose,i) end end
end

local function motes(self)
	if self.dust then return self.dust end
	local p=Instance.new("Part")
	p.Name="Pump dust"
	p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
	p.Transparency,p.Size=1,V(15,.05,15)
	local e=Instance.new("ParticleEmitter")
	e.Name="Dust"
	e.Enabled,e.Rate=false,15
	e.Texture="rbxasset://textures/particles/smoke_main.dds"
	e.Color=ColorSequence.new(RGB(148,142,128))
	e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.035),NumberSequenceKeypoint.new(1,.075)})
	e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.12,.48),
		NumberSequenceKeypoint.new(.7,.6),NumberSequenceKeypoint.new(1,1)})
	e.Lifetime,e.Speed=NumberRange.new(3.6,6),NumberRange.new(.25,.8)
	e.EmissionDirection,e.SpreadAngle=Enum.NormalId.Bottom,Vector2.new(24,24)
	e.Acceleration,e.Drag=V(0,-.35,0),.2
	-- It is only ever seen in somebody's light.
	e.LightInfluence=1
	e.Parent=p
	self.dust,self.shed=p,e
	return p
end
-- Overhead and a little in front, under whatever roof there is.
local function drift(self,camera)
	local p=motes(self)
	local eye=camera.CFrame.Position
	local ahead=camera.CFrame.LookVector*FLAT
	local at=eye+(if ahead.Magnitude>.1 then ahead.Unit*5 else Vector3.zero)
	local roof=workspace:Raycast(eye,UP*6,self.rays)
	p.CFrame=C(at.X,(if roof then roof.Position.Y-.3 else eye.Y+5.5),at.Z)
	if not p.Parent then p.Parent=workspace end
end
local function shed(self,count)
	local camera=workspace.CurrentCamera
	if not camera then return end
	drift(self,camera)
	self.shed:Emit(if self.ctx.settings.reduced then math.ceil(count/3) else count)
end

local function pump(self,dt,night)
	local ctx=self.ctx
	local on=night~=nil and night.pumps~=nil and night.pumps.on==true
	local before=self.level
	self.level=clamp(before+(if on then dt/RISE else -dt/FALL),0,1)
	if on and before==0 then
		self.pumps.at=night.pumps.at
		shed(self,14)
	end
	self.pumps.level=ease(self.level)
	ctx.pumps=if self.level>0 then self.pumps else nil
	if self.level==0 then
		if before>0 then
			self:rest()
			if self.shed then self.shed.Enabled=false end
		end
		return
	end
	local camera=workspace.CurrentCamera
	if not camera then return end
	drift(self,camera)
	if self.shed.Enabled~=on then self.shed.Enabled=on end
	-- The dust is there to be seen. The shaking is what somebody turned off.
	if ctx.settings.reduced then
		if next(self.moved) then self:rest() end
		return
	end
	if self.clock>=self.nextLoose then
		self.nextLoose=self.clock+.4
		gather(self,camera.CFrame.Position)
	end
	local t,k=self.clock,self.pumps.level
	-- A shaft a little out of true. Two speeds, so nothing ever looks counted.
	local beat=.62+.38*sin(t*7.9)*sin(t*1.13)
	for _,row in self.loose do
		local model=row.model
		if not model.Parent then continue end
		self.moved[model]=row
		local s=row.seed
		local by=k*beat
		if row.swing then
			model:PivotTo(row.home*A(sin(t*3.1+s)*rad(1.5)*k,0,sin(t*2.3+s*2)*rad(1.1)*k))
		else
			model:PivotTo(row.home*C(noise(t*13,s)*SHIFT*by,math.abs(noise(t*17,s+4))*SHIFT*by,noise(t*15,s+9)*SHIFT*by)
				*A(noise(t*14,s+2)*TIP*by,noise(t*9,s+6)*TIP*by,noise(t*16,s+7)*TIP*by))
		end
	end
end

-- Prints ------------------------------------------------------------------------------------
-- Water on concrete: nearly black, with a hard pale edge where it stands.
local function step(x) x=clamp(x,0,1) return x*x*(3-2*x) end
local function capsule(x,y,ax,ay,bx,by)
	local dx,dy=bx-ax,by-ay
	local t=clamp(((x-ax)*dx+(y-ay)*dy)/(dx*dx+dy*dy),0,1)
	return math.sqrt((x-ax-dx*t)^2+(y-ay-dy*t)^2)
end
-- Two wet things that touch run into each other.
local function meet(a,b,k)
	local h=clamp(.5+.5*(b-a)/k,0,1)
	return b+(a-b)*h-k*h*(1-h)
end
local shapes={}
-- Fingers half as long again as they should be. The pads and the joints press,
-- and what is between them only wets the floor.
function shapes.Hand(x,y)
	local d=capsule(x,y,-.13,.40,.12,.36)-.17
	d=meet(d,capsule(x,y,-.08,.66,.09,.62)-.15,.12)
	for f=1,5 do
		local lean=(f-3)*.15+(if f==5 then .52 else 0)
		local ax,ay=(f-3)*.12-.01,if f==5 then .46 else .26
		local long=if f==5 then .56 else .98-math.abs(f-2.6)*.11
		local bx,by=ax+sin(lean)*long,ay-math.cos(lean)*long
		local thin=capsule(x,y,ax,ay,bx,by)-.022
		for _,at in {.42,.70,.96} do
			thin=meet(thin,math.sqrt((x-ax-(bx-ax)*at)^2+(y-ay-(by-ay)*at)^2)-(if at>.9 then .062 else .044),.05)
		end
		d=meet(d,thin,.06)
	end
	return d
end
-- The ball and the heel, the outside of the foot between them, and no arch.
function shapes.Foot(x,y)
	local d=capsule(x,y,-.12,-.36,.13,-.28)-.17
	d=meet(d,capsule(x,y,-.01,.62,.03,.72)-.155,.1)
	d=meet(d,capsule(x,y,.15,-.2,.10,.6)-.085,.16)
	for f=1,5 do
		local ax=-.25+(f-1)*.125
		local ay=-.66+(f-1)^2*.013
		d=meet(d,capsule(x,y,ax,ay,ax*1.18,ay-.13)-(.062-(f-1)*.005),.03)
	end
	return d
end
View.Shapes=shapes
-- Thrown a little way by whatever put it down.
local drops={{-.55,-.70,.030},{.52,-.58,.022},{.62,.12,.034},{-.60,.18,.026},{.44,.74,.030},{-.50,.80,.020},{.66,-.20,.016},{-.68,-.28,.018}}
local SIZE=Vector2.new(96,128)
local function pigment(kind,rest)
	local wide,tall=SIZE.X,SIZE.Y
	local data=buffer.create(wide*tall*4)
	local shape=shapes[kind]
	for j=0,tall-1 do
		for i=0,wide-1 do
			local x,y=((i+.5)/wide-.5)*1.5,((j+.5)/tall-.5)*2
			local d=shape(x,y)+.030*noise(x*4.3,y*4.3,3.3)+.012*noise(x*11,y*11,6.1)
			for _,q in drops do d=math.min(d,math.sqrt((x-q[1])^2+(y-q[2])^2)-q[3]) end
			local a=step(.5-d/.030)*(.74+.22*noise(x*5,y*5,1.7))
			-- It stands up at the edge and catches whatever light there is.
			local edge=exp(-((d+.022)/.016)^2)*(.45+.55*noise(x*3.2,y*3.2,5.5)+.25)
			local pool=.16*step((-d-.05)/.08)*(.5+noise(x*4,y*4,2.2))
			local c=BLACK:Lerp(SHEEN,clamp(edge+pool,0,1))
			buffer.writeu32(data,(j*wide+i)*4,math.round(c.R*255)+256*math.round(c.G*255)+65536*math.round(c.B*255)
				+16777216*math.round(255*clamp(a,0,1)))
		end
		-- Two rows are a couple of milliseconds. It has until the end of the act.
		if rest and j%2==1 then rest() end
	end
	return data
end
View.pigment=pigment
-- A row or two at a time, long before anybody needs one.
local function paint(self)
	if self.painting then return end
	self.painting=true
	task.spawn(function()
		-- With no room for both of them the trail stays a smear.
		local fine,images=pcall(function()
			return require(package.Canvases).take("Blood",{Hand={SIZE.X,SIZE.Y},Foot={SIZE.X,SIZE.Y}})
		end)
		self.held=if fine then images else nil
		self.size=if self.held then images.Hand.Size else nil
		for _,kind in if self.held then {"Hand","Foot"} else {} do
			pcall(function()
				local data=pigment(kind,task.wait)
				if self.dead then return end
				require(package.Canvases).fill(images[kind],data,SIZE.X,SIZE.Y)
				self.images[kind]=Content.fromObject(images[kind])
			end)
		end
		for _,row in self.trail do row.dress() end
	end)
end

-- Where each palm and sole went. Hands ahead of feet, crossing, all the way from
-- the doorway, and at the end of it both hands flat and side by side.
-- list is x,z,x,z along the floor. Gives {kind, x, z, yaw, side}.
function View.walk(list,yaw)
	local points,length={},{0}
	for i=1,#list-1,2 do
		local at=Vector2.new(list[i],list[i+1])
		local last=points[#points]
		if last and (at-last).Magnitude<.05 then continue end
		table.insert(points,at)
		if last then length[#points]=length[#points-1]+(at-last).Magnitude end
	end
	local out={}
	local total=length[#points] or 0
	local function along(d)
		for i=2,#points do
			if d<=length[i] or i==#points then
				local way=(points[i]-points[i-1]).Unit
				return points[i-1]+way*(d-length[i-1]),way
			end
		end
		return points[1],nil
	end
	-- It stops short of the end, and puts itself square to what it came for.
	local stop=math.max(0,total-2.2)
	-- A long way was covered in longer reaches.
	local stride=math.max(STRIDE,stop/(PRINTS-4))
	local steps=math.floor(stop/stride+1e-6)
	local start=stop-steps*stride
	for n=0,steps do
		local at,way=along(start+n*stride)
		if not way then continue end
		local kind=if n%2==0 then "Hand" else "Foot"
		-- Right hand, left foot, left hand, right foot.
		local side=if n%4==0 or n%4==3 then 1 else -1
		local right=Vector2.new(-way.Y,way.X)
		local p=at+right*side*WIDE*(if kind=="Hand" then 1 else .8)
		table.insert(out,{kind=kind,x=p.X,z=p.Y,yaw=math.atan2(-way.X,-way.Y)+side*-.12,side=side})
	end
	local last=points[#points]
	if last then
		local face=Vector2.new(-sin(yaw),-math.cos(yaw))
		local right=Vector2.new(-face.Y,face.X)
		for _,side in {-1,1} do
			local foot=last-face*.9+right*side*.7
			table.insert(out,{kind="Foot",x=foot.X,z=foot.Y,yaw=yaw-side*.3,side=side})
		end
		for _,side in {-1,1} do
			local hand=last+face*1.5+right*side*.52
			table.insert(out,{kind="Hand",x=hand.X,z=hand.Y,yaw=yaw-side*.06,side=side,last=true})
		end
	end
	return out
end

local function wipe(self)
	for _,row in self.trail do row.part:Destroy() end
	table.clear(self.trail)
	self.laidAt=nil
end
local function lay(self,rows)
	wipe(self)
	local world=self.ctx.world
	local room=world.Rooms:FindFirstChild("L03")
	local y=if room then room.CFrame.Position.Y-room.Size.Y*.5 else 0
	for i,row in rows do
		-- Down each ramp with it, one print at a time.
		local floor=workspace:Raycast(V(row.x,y+2.6,row.z),-UP*7,self.rays)
		if not floor or floor.Normal.Y<.7 then continue end
		y=floor.Position.Y
		local p=Instance.new("Part")
		p.Name="Wet "..row.kind
		p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
		p.Transparency=1
		local hand=row.kind=="Hand"
		p.Size=if hand then V(1.95,.02,1.46) else V(1.7,.02,1.28)
		-- The top of a sheet on a top face is at its own -X. Turn that to point the
		-- way it was going, and tip it to lie on whatever slope it is on.
		local look=A(0,row.yaw,0).LookVector
		look=(look-floor.Normal*look:Dot(floor.Normal)).Unit
		local at=floor.Position+floor.Normal*(.016+i%3*.002)
		p.CFrame=CFrame.lookAt(at,at+look,floor.Normal)*A(0,-math.pi/2,0)
		local ui=Instance.new("SurfaceGui")
		ui.Name,ui.Face="Water",Enum.NormalId.Top
		ui.SizingMode,ui.PixelsPerStud=Enum.SurfaceGuiSizingMode.PixelsPerStud,40
		ui.LightInfluence,ui.MaxDistance,ui.ZOffset=1,80,1
		ui.Parent=p
		local ink=Instance.new("ImageLabel")
		ink.Name="Print"
		ink.BackgroundTransparency=1
		ink.AnchorPoint,ink.Position=Vector2.new(.5,.5),UDim2.fromScale(.5,.5)
		ink.Size=UDim2.fromScale(.5,.62)
		ink.BackgroundColor3,ink.BackgroundTransparency=BLACK,.35
		local round=Instance.new("UICorner")
		round.CornerRadius=UDim.new(1,0)
		round.Parent=ink
		ink.Parent=ui
		p.Parent=workspace
		local mark={part=p,ink=ink,flat=true,shown=0}
		-- No room for a picture is not an error. It stays a smear of water.
		function mark.dress()
			local content=self.images[row.kind]
			if not content or not mark.flat then return end
			mark.flat=false
			round:Destroy()
			ink.Size,ink.BackgroundTransparency,ink.ImageTransparency=UDim2.fromScale(1,1),1,mark.shown
			ink.ImageContent=content
			-- What is painted is a left hand and a right foot. The others are
			-- the same picture read from its far edge.
			if (row.side>0)==hand then ink.ImageRectOffset,ink.ImageRectSize=Vector2.new(self.size.X,0),Vector2.new(-self.size.X,self.size.Y) end
		end
		mark.dress()
		table.insert(self.trail,mark)
	end
	self.laidAt=self.clock
end
View.lay=lay

-- The oldest go first. What is left at the end is the pair of hands.
local function dry(self)
	if not self.laidAt or self.clock<(self.nextDry or 0) then return end
	self.nextDry=self.clock+.5
	local since,n=self.clock-self.laidAt,#self.trail
	if since>WET+DRY+4 then wipe(self) return end
	for i,row in self.trail do
		local begins=WET+(DRY-26)*(i-1)/math.max(1,n-1)
		local gone=math.floor(clamp((since-begins)/26,0,1)*20)/20
		if gone==row.shown then continue end
		row.shown=gone
		if row.flat then row.ink.BackgroundTransparency=.35+.65*gone else row.ink.ImageTransparency=gone end
	end
end

-- Whose they are, if the server has any. An act may keep its own list of them.
local function mine(self,night)
	local slot=self.ctx.me.slot
	local rows=night.prints or night.wheel and night.wheel.prints
	if type(rows)~="table" then return nil end
	local loose={}
	for _,row in rows do
		if type(row)~="table" then continue end
		if row.path then
			if row.slot==slot then return View.walk(row.path,row.yaw or 0) end
		elseif row.x or row[1] then
			-- Bare places, already put down one by one.
			local i=#loose
			table.insert(loose,{kind=if i%2==0 then "Hand" else "Foot",x=row.x or row[1],z=row.z or row[2],yaw=row.yaw or row[3] or 0,
				side=if i%4==0 or i%4==3 then 1 else -1})
		end
	end
	return if loose[1] then loose else nil
end

-- Everything -----------------------------------------------------------------------------------
function View:early(dt) each(self,"early",dt) end

local function begin(self,s)
	self.epoch=s.epoch
	self.act=s.night and s.night.act
	self.lit=s.night and s.night.facts and s.night.facts.third3==true
	self:rest()
	self.level=0
	-- Water from an earlier attempt has had time to dry.
	wipe(self)
end

function View:step(dt)
	dt=clamp(dt,0,.25)
	self.clock+=dt
	local ctx=self.ctx
	local s,me=ctx.state,ctx.me
	local night=s and s.night
	local live=night~=nil and me~=nil and s.phase=="Active"
	if s and self.epoch~=s.epoch then begin(self,s) end
	pump(self,if s and s.paused then 0 else dt,if live and not ctx.intro then night else nil)
	if live then
		local lit=night.facts~=nil and night.facts.third3==true
		if lit and not self.lit then
			-- The first tubes are striking. It was standing right there.
			local rows=mine(self,night)
			if rows then lay(self,rows) end
		end
		if night.act==2 then paint(self) end
		self.lit=lit
		if night.act~=self.act then
			self.act=night.act
			-- Something a long way off has taken up the load.
			shed(self,20)
		end
	elseif self.trail[1] then wipe(self) end
	dry(self)
	-- Whatever the phase. Each of them knows when it is over and puts itself away.
	each(self,"step",dt)
end

function View:cue(kind,pos,detail,epoch)
	local ctx=self.ctx
	local s,me=ctx.state,ctx.me
	if not s or not me then return end
	if s.night and s.phase=="Active" then
		if kind=="Haul" and s.night.act==1 and not self.answered then
			-- The first time a hand forces anything, the building stops to listen
			-- and then answers. Nobody has to be told what that was about.
			local name,_,slot=string.match(tostring(detail),"^(%a+)/(.+)/(%d+)$")
			if (name=="yank" or name=="scrape") and tonumber(slot)==me.slot then
				self.answered=true
				if ctx.dread and ctx.dread.hush then ctx.dread:hush(HELD) end
			end
		elseif kind=="Act" and self.told~=nil and self.told~=detail then
			if ctx.dread and ctx.dread.hush then ctx.dread:hush(1.4) end
		end
		if kind=="Act" then self.told=detail end
	end
	each(self,"cue",kind,pos,detail,epoch)
end

function View:destroy()
	self.dead=true
	each(self,"destroy")
	table.clear(self.acts)
	self:rest()
	wipe(self)
	if self.dust then self.dust:Destroy() self.dust=nil end
	if self.held then require(package.Canvases).give("Blood",self.held) end
	self.held=nil
	self.ctx.pumps,self.ctx.steady=nil,nil
end
return View
