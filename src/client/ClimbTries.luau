--!nonstrict
-- They fell, and they are down there again, and it is the same lift. Somebody has been in it.
-- One large thing is different on every try, and it is where they look when the lamps come
-- back up. Nobody says a word about it, it stops nobody, and it does nothing.
--
--   the second   UP, in bare metal, over the starter and all round it
--   the third    one of the empty suits hangs in here with them
--   the fourth   it stands
--   the fifth    it stands beside the starter, and its glove is on the crank already
--
-- What has changed stays changed. ClimbOmens has the small things, which are a little worse
-- every time. ClimbHaunt moves the
-- glove. NightView runs this: new(ctx), step and destroy.
local Tries={}
Tries.__index=Tries
local V,XY,C,A,RGB=Vector3.new,Vector2.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local M=Enum.Material
local sin,pi=math.sin,math.pi

local BARE,STEEL=RGB(182,186,178),RGB(126,130,126)
-- The middle of each, in the frame of the car: across, up, how tall the letters are, how far
-- out of straight, and how far back. The first goes right through the name of the lift.
local UPS={
	{0,7.2,1.5,.05,17.5},
	{1.8,5.05,.82,-.13,17.92},{-1.75,2.98,.6,.2,17.92},{1.95,3.35,.5,-.32,17.92},{3.85,4.6,.56,.11,17.92},
}
-- Two letters one high, as whoever stands in front of them reads them.
local LETTERS={
	{x=-.46,XY(-.30,.52),XY(-.33,-.20),XY(-.19,-.46),XY(.09,-.50),XY(.28,-.25),XY(.31,.50)},
	{x=.46,XY(-.28,-.52),XY(-.25,.50)},
	{x=.46,XY(-.31,.47),XY(.13,.42),XY(.31,.19),XY(.12,-.05),XY(-.27,-.07)},
}
-- From the crown to the soles, and the roof.
local TALL,ROOF=5.26,11.8
-- Where the suit is: the crown of it, and which way round it is. It looks out into the car,
-- and then at the starter.
local HANGS=C(-4.4,8.5,16.7)*A(0,-.35,0)
local STANDS=C(-3.9,TALL+.09,16.9)*A(0,-.6,0)
local BESIDE=C(-2.75,TALL+.09,16.6)*A(0,-1.05,0)

local function part(parent,name,size,cf,color)
	local p=Instance.new("Part")
	p.Name,p.Size,p.CFrame,p.Color,p.Material=name,size,cf,color,M.Metal
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	p.TopSurface,p.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
	p.Parent=parent
	return p
end
-- The end of something hard, gone over it until it was deep enough. The large one was gone
-- over three times.
local function stroke(parent,at,a,b,wide,times,seed)
	local d,mid=b-a,(a+b)*.5
	local turn=math.atan2(-d.X,d.Y)
	for n=1,times do
		local off=(n-(times+1)*.5)*wide
		local p=part(parent,"Cut",V(wide*(.72+.2*sin(seed*5+n*3)),d.Magnitude*(1.02+.07*sin(seed*3+n*2.1)),.012),
			at*C(mid.X,mid.Y,.002*n)*A(0,0,turn+.03*sin(seed*7+n*1.7))*C(off,.03*sin(seed+n*4),0),BARE)
		p.Reflectance=.14
	end
end
local function carve(self)
	for i,row in UPS do
		local tall=row[3]
		-- Right on the wall is left in the car, for somebody who looks at the back of it.
		local at=self.base*C(row[1],row[2],row[5])*A(0,pi,0)*A(0,0,row[4])
		for k,letter in LETTERS do
			for n=1,#letter-1 do
				local side=XY(letter.x,0)
				stroke(self.folder,at,(letter[n]+side)*tall,(letter[n+1]+side)*tall,.045*tall,if i==1 then 3 else 1,i*9+k*3+n)
			end
		end
	end
end

-- Canvas folded flat round a hanger. The dark opening between the lapels
-- is visible from the starter. There is nothing in the sleeves or the trousers.
local function empty(hung,reach)
	local m=Instance.new("Model")
	m.Name="Empty suit"
	local cloth,edge,lining=RGB(68,76,69),RGB(95,99,82),RGB(18,21,19)
	local function sew(name,size,at,color)
		local p=part(m,name,size,at,color or cloth)
		p.Material=M.Fabric
	end
	local waist=C(0,-2.7,-.5)
	sew("Back",V(1.42,2.12,.16),waist*C(0,.84,.15),cloth)
	sew("Lining",V(.78,1.5,.05),waist*C(0,1.15,.03),lining)
	sew("Zip",V(.044,1.05,.05),waist*C(0,.3,-.21),STEEL)
	for _,side in {-1,1} do
		local flap=waist*C(side*.39,.75,-.07)*A(0,0,-side*.09)
		sew("Front",V(.67,1.99,.21),flap)
		sew("Lapel",V(.16,.85,.08),flap*C(-side*.22,.72,-.15)*A(0,0,-side*.34),edge)
		local shoulder=waist*C(side*.76,1.64,0)
		local sleeve=shoulder*A(if reach and side==1 then 1.23 else .08,0,side*(if hung then .025 else .14))
		sew("Sleeve",V(.39,1.94,.22),sleeve*C(0,-.93,0))
		sew("Cuff",V(.41,.18,.24),sleeve*C(0,-1.87,0),edge)
		local leg=waist*C(side*.34,-1.23,0)*A(if hung then -.09 else 0,0,side*.03)
		sew("Trouser",V(.57,2.34,.33),leg)
		sew("Hem",V(.59,.11,.36),leg*C(0,-1.14,0),edge)
	end
	sew("Pocket",V(.47,.42,.04),waist*C(-.46,1,-.2),edge)
	if hung then
		part(m,"Hanger",V(1.95,.06,.07),C(0,-.8,-.5),STEEL)
		part(m,"Hook",V(.05,.92,.05),C(0,-.35,-.5),STEEL)
	end
	m.WorldPivot=C()
	return m
end

local function clear(self)
	if self.folder then self.folder:Destroy() end
	self.folder,self.suit,self.try,self.hung=nil,nil,nil,nil
end
local function dress(self,try,base)
	clear(self)
	self.try,self.base=try,base
	if try<1 then return end
	self.folder=Instance.new("Folder")
	self.folder.Name="ClimbTries"
	carve(self)
	if try>=2 then
		self.hung=try==2
		self.suit=empty(self.hung,try>=4)
		self.suit:PivotTo(base*(if self.hung then HANGS elseif try==3 then STANDS else BESIDE))
		self.suit.Parent=self.folder
		if self.hung then
			local top=HANGS.Position+V(0,.1,-.5)
			part(self.folder,"Cord",V(.06,ROOF-top.Y,.06),base*C(top.X,(top.Y+ROOF)*.5,top.Z),STEEL)
		end
	end
	self.folder.Parent=workspace
end

function Tries.new(ctx)
	return setmetatable({ctx=ctx,clock=0,nextSway=0},Tries)
end

function Tries:step(dt)
	local ctx=self.ctx
	local share,haunt=ctx.climb,ctx.climbHaunt
	local plan,rules=haunt and haunt.plan,haunt and haunt.rules
	if not share or not share.on or not plan or not rules then
		if self.try then clear(self) end
		return
	end
	if ctx.state and ctx.state.paused then return end
	self.clock+=math.clamp(dt,0,.25)
	-- It is dealt again while it is black in there, and never at any other time.
	if plan.try~=self.try then dress(self,plan.try,rules.Base) end
	if not self.hung or not self.suit or ctx.settings.reduced or self.clock<self.nextSway then return end
	self.nextSway=self.clock+1/20
	local t=self.clock
	self.suit:PivotTo(self.base*HANGS*C(0,.1,-.5)*A(.028*sin(t*1.13),.09*sin(t*.37),.034*sin(t*.91+1))*C(0,-.1,.5))
end

function Tries:destroy() clear(self) end
Tries.Ups,Tries.Places=UPS,{HANGS,STANDS,BESIDE}
return Tries
