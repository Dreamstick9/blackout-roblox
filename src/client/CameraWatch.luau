--!nonstrict
-- The small set beside the dial in Security. Whoever has a hand on the radio is leant in so far that not one of the
-- four big tubes is in their picture (tools/cams/seen.luau). The watchman had the same trouble: a little set on a
-- bracket at the right of the dial, with the big one's picture on it. Their own back, and the doorway behind them.
--
-- It is true like the others and goes the way the big one does: it wakes with it, and it burns on when the lamps have
-- gone. It is no lamp, it has no sound, and nobody can put it out.
--
--   Watch.new(ctx,folder)        folder is where CameraRoom keeps its plain things
--   :step(dt,room,live,free)     room is the CameraRoom. free is that nothing else is drawn in this frame
--   :destroy()
--
-- CameraRoom calls it in a pcall. Whatever goes wrong in here, the bank goes on without it.
local package=script.Parent
local Eyes=require(game:GetService("ReplicatedStorage").Blackout.CameraEyes)
local Picture=require(package.CameraPicture)
local Watch={}
Watch.__index=Watch
local V,C,A,RGB=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
-- The radio looks along X from here (Broadcast has the same), and this is the foot of the set in its frame.
local RADIO=CFrame.lookAt(V(-92,0,105.5),V(-91,0,105.5))
local HOME=RADIO*C(-2.3,3.28,.1)*A(0,-.715,0)*A(.13,0,0)
Watch.Frame,Watch.Wide,Watch.High=HOME*C(-.08,.68,-.545),.9,.68
-- Nobody could tell anything on it from further off. Pictures a second as on the others.
Watch.Near=14
local RATE,CALM,PHONE=6,4,3
local MAKING=.0005

local function piece(parent,name,size,cf,color)
	local p=Instance.new("Part")
	p.Name,p.Size,p.CFrame=name,size,cf
	p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
	p.Color,p.Material=color,Enum.Material.Metal
	p.Parent=parent
	return p
end

function Watch.new(ctx,folder)
	local self=setmetatable({ctx=ctx,folder=folder,clock=0,due=0,dressAt=0,drawn=false},Watch)
	local body=Instance.new("Folder")
	body.Name="Watch set"
	for _,row in {
		{"Case",C(0,.62,0),V(1.26,1.2,.98),RGB(21,23,20)},{"Hood",C(0,1.24,-.06),V(1.3,.05,1.16),RGB(19,20,18)},
		{"Bezel",C(-.08,.68,-.5),V(1.02,.84,.07),RGB(9,9,9)},{"Knob",C(.54,.36,-.52),V(.09,.09,.09),RGB(24,22,20)},
		{"Shaft",C(.54,.62,-.52),V(.03,.03,.08),RGB(44,43,38)},{"Plate",C(0,-.02,.05),V(.9,.05,.8),RGB(26,27,25)},
		{"Arm",C(-.34,-.12,.62),V(.08,.1,1.5),RGB(60,41,28)},
	} do piece(body,row[1],row[3],HOME*row[2],row[4]) end
	self.body=body
	return self
end

-- Only where the bank is, and only for as long as there is no sculpture of it.
local function dress(self,room)
	local skins=workspace:FindFirstChild("Skins_L08")
	local to=if self.ctx.cameras==room and not (skins and skins:FindFirstChild("WatchSet")) then self.folder else nil
	if self.body.Parent~=to then self.body.Parent=to end
end

-- The bank stands in this picture as well, and what is on it is as bright there as here.
local function furnish(self,pic)
	self.mirror={}
	for _,name in Eyes.Order do
		local t,k=Eyes.Tubes[name],Eyes.Case
		pic:add(Eyes.Own,0,V(t.wide+k.wide,t.high+k.high,k.deep),26,t.frame*C(0,-k.low,k.deep/2+.04),"Case")
		self.mirror[name]={part=pic:add(Eyes.Own,0,V(t.wide,t.high,.03),0,t.frame*C(0,0,-.02),"Glass"),grey=0}
	end
	pic:add(Eyes.Own,0,Eyes.DeskSize,52,Eyes.Desk*C(0,Eyes.DeskSize.Y/2,0),"Desk")
end

local function sees(camera)
	local at=camera.CFrame:PointToObjectSpace(Watch.Frame.Position)
	if at.Magnitude>Watch.Near or at.Z>1 then return false end
	-- From behind the glass there is nothing on it.
	if Watch.Frame:PointToObjectSpace(camera.CFrame.Position).Z>0 then return false end
	local size=camera.ViewportSize
	local y=math.tan(math.rad(camera.FieldOfView)/2)
	local x=y*(if size.Y>0 then size.X/size.Y else 16/9)
	local far=math.max(0,-at.Z)
	return math.abs(at.X)<=far*x+.8 and math.abs(at.Y)<=far*y+.8
end

local function off(self,level)
	local pic=self.pic
	self.drawn=false
	if not pic then return end
	pic.near=false
	pic:level(level)
end

function Watch:step(dt,room,live,free)
	if self.closed then return end
	self.clock+=dt
	local ctx=self.ctx
	if self.clock>=self.dressAt then
		self.dressAt=self.clock+.5
		dress(self,room)
	end
	if not live then off(self,0) return end
	local pic=self.pic
	if not pic then
		-- After the four big ones, and never in a frame in which one of them is drawn.
		if not room.ready or not free then return end
		local plane=piece(self.folder,"Tube D",V(Watch.Wide,Watch.High,.01),Watch.Frame,RGB(9,13,11))
		plane.Transparency=1
		self.pic=Picture.new(ctx.player,plane,Watch.Wide,{Eyes.Own})
		return
	end
	pic:show(Eyes.Own,self.clock)
	if not pic.ready then
		if free and pic:build(os.clock()+MAKING) then furnish(self,pic) end
		return
	end
	local level=room:levels().C or 0
	for name,row in self.mirror do
		local grey=math.floor((room:levels()[name] or 0)*12+.5)*17
		if grey~=row.grey then
			row.grey=grey
			row.part.Color=RGB(grey,grey,grey)
			pic.stale=true
		end
	end
	local calm=ctx.settings.reduced==true
	pic:roll(self.clock,calm,ctx.now(),not free)
	local camera=workspace.CurrentCamera
	if level<=0 or not camera or not sees(camera) then off(self,level) return end
	if free and (not self.drawn or self.clock>=self.due) then
		local rate=if ctx.mode~=nil and ctx.mode()=="Touch" then PHONE elseif calm then CALM else RATE
		self.due=math.max(self.due+1/rate,self.clock+.5/rate)
		pic:draw(room:bodies())
		self.drawn=true
	end
	-- It is drawn before it is shown, or it would show what was.
	pic.near=self.drawn
	pic:level(level)
end

function Watch:destroy()
	if self.closed then return end
	self.closed=true
	if self.pic then self.pic:destroy() end
	self.pic=nil
	self.body:Destroy()
end
return Watch
