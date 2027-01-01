--!nonstrict
-- One thing to do now, in large letters, and the place where it is done. For the few things
-- that cannot wait until somebody has worked them out: BandGuide and ThrowGuide.
--
--   say(key, words, why)   the line, and a smaller one under it. nil takes both away
--   ring(at, light)        a ring round a place, seen through whoever stands in front of it, and
--                          a small lamp there. nil takes it away
--   trail(points, color)   a dotted line, and nothing with no points
--   side(way)              an arrow at the edge: -1 left, 1 right, nil none
--   frame(cf, w, h, color) the outline of an opening, seen through people as well
--   spot(at, color)        a flat ring on the floor
--   step(dt)               fades, the pulse, and where it all goes on this screen
--
-- All of it is drawn by this client, out of nothing that has to be uploaded, and none of it
-- can be touched or stood on.
local U=require(script.Parent.Stock)
local Kit={}
Kit.__index=Kit
local V,C,A,RGB,xy=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB,UDim2.fromOffset
local DOTS=10
Kit.Go,Kit.Wait,Kit.Warm=RGB(122,222,138),RGB(234,231,213),RGB(255,216,164)
-- Seen from the eye, this far round to the side it is off the picture.
Kit.Off=math.rad(38)

local function peg(folder,name)
	local p=Instance.new("Part")
	p.Name,p.Size,p.Transparency=name,V(.2,.2,.2),1
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	p.Parent=folder
	return p
end
local function adorn(class,peg_,name)
	local a=Instance.new(class)
	a.Name,a.Adornee,a.AlwaysOnTop,a.ZIndex,a.Visible=name,peg_,true,3,false
	a.Parent=peg_
	return a
end
local function bar(parent,name,color,x,y,turn,back)
	local f=U.box(parent,name,color,0,0,32,6)
	f.AnchorPoint=Vector2.new(.5,.5)
	f.Position=UDim2.new(.5,x,.5,y)
	f.Rotation=turn
	f.BackgroundTransparency=if back then .45 else .05
	local round=Instance.new("UICorner")
	round.CornerRadius=UDim.new(1,0)
	round.Parent=f
	return f
end

function Kit.new(ctx,name)
	local folder=Instance.new("Folder")
	folder.Name=name
	folder.Parent=workspace
	local self=setmetatable({ctx=ctx,folder=folder,clock=0,dots={},rails={}},Kit)
	-- As high as the rest of what is written over the scene, and under the black.
	local field=U.box(ctx.gui,name,nil,0,0,0,0)
	field.Size=UDim2.fromScale(1,1)
	field.ZIndex=5
	self.field=field
	self.main=U.line(field,"Task",26,U.paper)
	self.why=U.line(field,"Why",17)
	-- Lit, and round whatever it is. The size is the same on the screen from anywhere.
	self.mark=peg(folder,"Mark")
	local board=Instance.new("BillboardGui")
	board.Name,board.Size,board.AlwaysOnTop,board.LightInfluence,board.Enabled="Ring",xy(70,70),true,0,false
	local hoop=U.box(board,"Hoop",nil,0,0,0,0)
	hoop.AnchorPoint,hoop.Position,hoop.Size=Vector2.new(.5,.5),UDim2.fromScale(.5,.5),xy(52,52)
	local round=Instance.new("UICorner")
	round.CornerRadius=UDim.new(1,0)
	round.Parent=hoop
	local stroke=Instance.new("UIStroke")
	stroke.Color,stroke.Thickness,stroke.Transparency=Kit.Wait,3,.1
	stroke.Parent=hoop
	board.Parent=self.mark
	self.board,self.hoop,self.stroke=board,hoop,stroke
	local lamp=Instance.new("PointLight")
	lamp.Name,lamp.Color,lamp.Range,lamp.Brightness,lamp.Shadows,lamp.Enabled="Lamp",Kit.Warm,9,2.4,false,false
	lamp.Parent=self.mark
	self.lamp=lamp
	self.hub=peg(folder,"Hub")
	for i=1,DOTS do
		local dot=adorn("SphereHandleAdornment",self.hub,"Dot")
		dot.Radius,dot.Transparency=.09,.1+.03*i
		self.dots[i]=dot
	end
	self.sill=peg(folder,"Opening")
	for i,id in {"Left","Right","Top","Bottom"} do
		local rail=adorn("BoxHandleAdornment",self.sill,id)
		rail.Transparency=.2
		self.rails[i]=rail
	end
	local flat=adorn("CylinderHandleAdornment",self.hub,"Landing")
	flat.Radius,flat.InnerRadius,flat.Height,flat.Transparency=.95,.78,.03,.2
	self.flat=flat
	local arrow=U.box(field,"Arrow",nil,0,0,56,56)
	arrow.AnchorPoint=Vector2.new(.5,.5)
	arrow.Visible=false
	for _,back in {true,false} do
		local color,off=if back then Color3.new() else Kit.Wait,if back then 2 else 0
		bar(arrow,"Upper",color,off,off-10,45,back)
		bar(arrow,"Lower",color,off,off+10,-45,back)
	end
	self.arrow=arrow
	return self
end

function Kit:say(key,words,why)
	self.main:say(words,key,1)
	self.why:say(why,why,.85)
end
function Kit:ring(at,light)
	local on=at~=nil
	if self.board.Enabled~=on then self.board.Enabled=on end
	local lit=on and light~=false
	if self.lamp.Enabled~=lit then self.lamp.Enabled=lit end
	self.marked=at
	if on then self.mark.CFrame=C(at) end
end
function Kit:trail(points,color)
	local n=if points then #points else 0
	-- What they hang on goes along, or the engine thinks they are somewhere else.
	if n>0 then self.hub.CFrame=C(points[1]) end
	for i,dot in self.dots do
		local p=if n>0 then points[math.max(1,math.ceil(n*i/DOTS))] else nil
		if dot.Visible~=(p~=nil) then dot.Visible=p~=nil end
		if p then dot.CFrame,dot.Color3=self.hub.CFrame:ToObjectSpace(C(p)),color end
	end
end
function Kit:frame(cf,w,h,color)
	for i,rail in self.rails do
		if rail.Visible~=(cf~=nil) then rail.Visible=cf~=nil end
		if not cf then continue end
		rail.Color3=color
		rail.Size=if i<=2 then V(.12,h,.12) else V(w,.12,.12)
		rail.CFrame=C(if i==1 then -w*.5 elseif i==2 then w*.5 else 0,if i==3 then h*.5 elseif i==4 then -h*.5 else 0,0)
	end
	if cf then self.sill.CFrame=cf end
end
function Kit:spot(at,color)
	if self.flat.Visible~=(at~=nil) then self.flat.Visible=at~=nil end
	if at then self.flat.CFrame,self.flat.Color3=self.hub.CFrame:ToObjectSpace(C(at+V(0,.05,0))*A(-math.pi*.5,0,0)),color end
end
function Kit:side(way) self.way=way end
-- Which way to turn for a place: -1 or 1, or nil while it is on the screen. always is for
-- when it is not enough that it can be seen from here.
function Kit:bearing(at,always)
	local cam=workspace.CurrentCamera
	if not cam or not at then return nil end
	local to=cam.CFrame:PointToObjectSpace(at)
	local turn=math.atan2(to.X,-to.Z)
	if not always and math.abs(turn)<=Kit.Off then return nil end
	-- Straight behind them it does not change its mind with every breath.
	if math.abs(turn)>2.8 and self.way then return self.way end
	return if turn<0 then -1 else 1
end
-- Nothing of it, at once or by fading.
function Kit:rest()
	self:say(nil)
	self:ring(nil)
	self:trail(nil)
	self:frame(nil)
	self:spot(nil)
	self:side(nil)
end

function Kit:step(dt)
	local ctx=self.ctx
	self.clock+=dt
	if not self.main.want and self.main.alpha<=0 and self.why.alpha<=0 and not self.marked and not self.way and not self.arrow.Visible then return end
	local w,h=ctx.gui.AbsoluteSize.X,ctx.gui.AbsoluteSize.Y
	local touch,small=ctx.mode()=="Touch",h<480
	local scale=ctx.settings.scale
	self.main.size,self.why.size=if small then 21 else 27,if small then 15 else 18
	local mid,lane,y=w*.5,math.min(w-40,760),math.floor(h*.62)
	if touch then
		-- The thumbs have the bottom of the glass, and Dispatch has the two rows at the top.
		local tall=h>w and w<520
		local reserve=if tall then 0 else 90
		mid=(w+(if ctx.settings.lefty then reserve else -reserve))*.5
		lane=w-reserve-24
		y=if tall then 157 else math.max(U.top(ctx,50)+math.floor(44*scale)+4,math.min(98,math.floor(h*.26)))
		-- More than two rows of that, and what they can hear, for whoever asked for it. Under all of it.
		local hud,voice=ctx.hud,ctx.voice
		for _,line in {hud and hud.feed or false,voice and voice.line or false,hud and hud.alert or false} do
			if line and line.t.Visible and line.py then y=math.max(y,line.py+line.t.Size.Y.Offset+4) end
		end
	end
	self.main:at(math.floor(mid),y,lane)
	self.why:at(math.floor(mid),y,lane)
	self.main:step(dt,ctx.settings)
	self.why:step(dt,ctx.settings)
	self.main:put(self.main.x,y)
	self.why:put(self.why.x,y+(if self.main.t.Size then self.main.t.Size.Y.Offset else 30*scale)+2)
	local beat=if ctx.settings.reduced then .5 else .5+.5*math.sin(self.clock*6)
	if self.marked then
		local wide=46+math.round(10*beat)
		if self.wide~=wide then self.wide=wide self.hoop.Size=xy(wide,wide) end
	end
	local way=self.way
	if self.arrow.Visible~=(way~=nil) then self.arrow.Visible=way~=nil end
	if way then
		-- Inside the buttons on glass, and out at the edge of a screen.
		local out=if touch then w*.3 else w*.5-math.max(70,w*.07)
		self.arrow.Rotation=if way<0 then 180 else 0
		-- And never on the words.
		local low=if touch and self.why.t.Visible then self.why.py+self.why.t.Size.Y.Offset+32 else 0
		self.arrow.Position=xy(math.floor(w*.5+way*(out+8*beat)),math.max(low,math.floor(h*.42)))
	end
end

function Kit:destroy()
	self.folder:Destroy()
	self.field:Destroy()
end
return Kit
