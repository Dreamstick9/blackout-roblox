--!nonstrict
-- A sheet of dull steel, and whoever stands in front of it. It shows no room, only that
-- something dark is there and about how it stands. Every joint is where the same
-- reflection has it for this one eye. Between them lie soft bars, one on another.
--
--   SteelShade.new(face, size, look)   face is a frame in the middle of the steel, looking
--                                      out of it. size is x by y studs. look is {dark, soft}
--   step(eye, bodies)     eye is a point. bodies are what Twin.joints gives, with marsh=true
--                         for him. Gives how many can be seen
--   where(eye, point)     where on the steel that is, from its middle, x to the right as one
--                         stands before it, and how much smaller things are there. nil if it
--                         is behind the steel or the eye is
-- It knows no rooms and asks nobody. show(false) takes it away.
local Shade={}
Shade.__index=Shade
local V,V2=Vector3.new,Vector2.new
local sqrt,abs,max,min,round,deg,atan2=math.sqrt,math.abs,math.max,math.min,math.round,math.deg,math.atan2
local PIXELS=64
-- From, to, how broad, and for him alone the second number.
local BARS={
	{"Head","Neck",.80,.86},{"UpperArmR","UpperArmL",.72,.62},{"Chest","Seat",1.18,.98},
	{"ThighR","ShinR",.56,.44},{"ShinR","ToeR",.46,.34},{"ThighL","ShinL",.56,.44},{"ShinL","ToeL",.46,.34},
}
local ARMS={{"UpperArmR","HandR",.40,.30},{"UpperArmL","HandL",.40,.30}}
-- Broad and hardly there, and twice more inside of that. Two of them do for a friend.
local SKINS={{1.5,.80},{1.12,.66},{.72,.46}}
local SINGLE={1,.52}
local MOST=60

function Shade.new(face,size,look)
	look=look or {}
	local self=setmetatable({face=face,back=face:Inverse(),size=size,dark=look.dark or Color3.fromRGB(10,9,8),
		soft=look.soft or .45,bars={},used=0,point={}},Shade)
	local plane=Instance.new("Part")
	plane.Name="Steel shade"
	plane.Size=V(size.X,size.Y,.01)
	plane.CFrame=face*CFrame.new(0,0,-.012)
	plane.Transparency=1
	plane.Anchored,plane.CanCollide,plane.CanTouch,plane.CanQuery,plane.CastShadow=true,false,false,false,false
	local ui=Instance.new("SurfaceGui")
	ui.Name,ui.Face="Shapes",Enum.NormalId.Front
	ui.SizingMode,ui.PixelsPerStud=Enum.SurfaceGuiSizingMode.PixelsPerStud,PIXELS
	ui.LightInfluence,ui.MaxDistance,ui.ClipsDescendants=1,40,true
	ui.Parent=plane
	self.plane,self.ui=plane,ui
	return self
end

local function project(e,p)
	-- The frame looks out along -Z.
	local near,far=-e.Z,-p.Z
	if near<=.05 or far<=.05 then return nil end
	local k=near/(near+far)
	-- As one stands before it, its own right hand is on the left.
	return -(e.X+(p.X-e.X)*k),e.Y+(p.Y-e.Y)*k,k
end

function Shade:where(eye,point)
	return project(self.back*eye,self.back*point)
end

local function bar(self)
	if self.used>=MOST then return nil end
	self.used+=1
	local b=self.bars[self.used]
	if b then return b end
	local f=Instance.new("Frame")
	f.Name="Bar"
	f.AnchorPoint,f.BorderSizePixel,f.BackgroundColor3=V2(.5,.5),0,self.dark
	local round=Instance.new("UICorner")
	round.CornerRadius=UDim.new(.5,0)
	round.Parent=f
	f.Parent=self.ui
	b={frame=f,x=0,y=0,long=0,wide=0,turn=0,clear=-1,on=true}
	self.bars[self.used]=b
	return b
end
-- Only what has gone further than a pixel is written.
local function put(b,x,y,long,wide,turn,clear)
	if not b.on then b.on=true b.frame.Visible=true end
	if abs(b.x-x)>=1 or abs(b.y-y)>=1 then b.x,b.y=x,y b.frame.Position=UDim2.fromOffset(x,y) end
	if abs(b.long-long)>=1 or abs(b.wide-wide)>=1 then b.long,b.wide=long,wide b.frame.Size=UDim2.fromOffset(long,wide) end
	if abs(b.turn-turn)>=1 then b.turn=turn b.frame.Rotation=turn end
	if abs(b.clear-clear)>=.03 then b.clear=clear b.frame.BackgroundTransparency=clear end
end

local function limb(self,eye,a,b,wide,skins,fade)
	local ax,ay,ak=project(eye,self.back*a)
	local bx,by,bk=project(eye,self.back*b)
	if not ax or not bx then return false end
	local w,h=self.size.X*.5,self.size.Y*.5
	local broad=wide*(ak+bk)*.5
	if max(ax,bx)+broad<-w or min(ax,bx)-broad>w or max(ay,by)+broad<-h or min(ay,by)-broad>h then return false end
	local dx,dy=(bx-ax)*PIXELS,(ay-by)*PIXELS
	local long=sqrt(dx*dx+dy*dy)
	local x,y=((ax+bx)*.5+w)*PIXELS,(h-(ay+by)*.5)*PIXELS
	local turn=if long>.5 then deg(atan2(dy,dx)) else 0
	for i=1,skins do
		local skin=if skins==1 then SINGLE else SKINS[i]
		local one=bar(self)
		if not one then return i>1 end
		local thick=max(2,broad*PIXELS*(1+(skin[1]-1)*self.soft*2))
		put(one,round(x),round(y),round(long+thick),round(thick),turn,min(1,skin[2]+fade))
	end
	return true
end

function Shade:step(eye,bodies)
	self.used=0
	eye=self.back*eye
	local seen=0
	-- With him and three or four crew, draw the legs in one stroke each.
	-- Even at the wheel together that leaves 17 bars for him and 10 per suit.
	local crowded=#bodies>4 or #bodies==4 and bodies[1].marsh
	for _,body in bodies do
		if self.used>=MOST then break end
		local size=body.size or 1
		local head=body.Head
		local p=self.point
		p.Head,p.UpperArmR,p.UpperArmL,p.HandR,p.HandL=head,body.UpperArmR,body.UpperArmL,body.HandR,body.HandL
		p.ThighR,p.ThighL,p.ShinR,p.ShinL,p.ToeR,p.ToeL=body.ThighR,body.ThighL,body.ShinR,body.ShinL,body.ToeR,body.ToeL
		p.Chest=(p.UpperArmR+p.UpperArmL)*.5
		p.Seat=(p.ThighR+p.ThighL)*.5
		p.Neck=if body.marsh then head+V(0,.62*size,0) else head+V(0,.12,0)
		-- The further off, the less of it.
		local gap=-(self.back*p.Seat).Z
		local fade=min(.34,max(0,(gap-9)*.022))
		local any=false
		local skins=if body.marsh then 3 else 2
		for i,row in BARS do
			local layers=if crowded and i>3 then 1 else skins
			if limb(self,eye,p[row[1]],p[row[2]],(if body.marsh then row[4]*size else row[3]),layers,fade) then any=true end
		end
		if body.marsh then
			for _,row in ARMS do if limb(self,eye,p[row[1]],p[row[2]],row[4]*size,2,fade) then any=true end end
		end
		if any then seen+=1 end
	end
	for i=self.used+1,#self.bars do
		local b=self.bars[i]
		if b.on then b.on=false b.frame.Visible=false end
	end
	return seen
end
function Shade:show(on)
	if on==self.shown then return end
	self.shown=on
	self.plane.Parent=if on then workspace else nil
end
function Shade:destroy() self.plane:Destroy() end
return Shade
