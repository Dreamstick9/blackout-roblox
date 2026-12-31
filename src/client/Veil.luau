-- The dark over everything. Captions draw above it and nothing else does.
-- Whoever closes it says for how long: in a live shift an unattended veil
-- opens by itself, because nobody can play a black screen.
local Veil={}
Veil.__index=Veil
Veil.Order=30
Veil.Patience=2
local BEHIND=6
local OPEN=.5

local function screen(ctx,name,order)
	local gui=Instance.new("ScreenGui")
	gui.Name=name
	gui.ResetOnSpawn=false
	gui.ScreenInsets=Enum.ScreenInsets.None
	gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder=order
	gui.Parent=ctx.gui.Parent
	return gui
end

-- The corners of the eye. Four soft edges, far under the words.
local function edges(gui)
	local list={}
	for _,v in {{"Top",UDim2.new(1,0,.34,0),UDim2.new(),90},{"Bottom",UDim2.new(1,0,.4,0),UDim2.fromScale(0,.6),270},
		{"Left",UDim2.new(.26,0,1,0),UDim2.new(),0},{"Right",UDim2.new(.26,0,1,0),UDim2.fromScale(.74,0),180}} do
		local f=Instance.new("Frame")
		f.Name=v[1]
		f.Size,f.Position=v[2],v[3]
		f.BackgroundColor3=Color3.new()
		f.BackgroundTransparency=1
		f.BorderSizePixel=0
		local g=Instance.new("UIGradient")
		g.Rotation=v[4]
		g.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.4,.55),NumberSequenceKeypoint.new(1,1)})
		g.Parent=f
		f.Parent=gui
		table.insert(list,f)
	end
	return list
end

function Veil.new(ctx)
	local self=setmetatable({ctx=ctx,alpha=0,from=0,goal=0,length=0,at=0,left=0,rim=0,drawn=0},Veil)
	self.gui=screen(ctx,"Veil",Veil.Order)
	local f=Instance.new("Frame")
	f.Name="Black"
	f.Size=UDim2.fromScale(1,1)
	f.BackgroundColor3=Color3.new()
	f.BackgroundTransparency=1
	f.BorderSizePixel=0
	f.Visible=false
	f.Parent=self.gui
	self.black=f
	self.edge=screen(ctx,"Rim",2)
	self.edges=edges(self.edge)
	return self
end
local function draw(self,alpha)
	self.alpha=alpha
	if math.abs(self.drawn-alpha)<.004 and alpha~=0 and alpha~=1 then return end
	if self.drawn==alpha then return end
	self.drawn=alpha
	self.black.Visible=alpha>0
	self.black.BackgroundTransparency=1-alpha
end
-- patience is how long the finished fade may stay closed during a shift.
-- Once a run is over the black is the page. A lens letting go of a body late
-- must not open it again.
function Veil:to(alpha,seconds,patience)
	if self.pinned and alpha<1 then return end
	alpha=math.clamp(alpha,0,1)
	if not seconds or seconds<=0 then self:cut(alpha,patience) return end
	self.from,self.goal,self.length,self.at=self.alpha,alpha,seconds,0
	self.left=seconds+math.min(patience or Veil.Patience,16)
end
function Veil:cut(alpha,patience)
	if self.pinned and alpha<1 then return end
	alpha=math.clamp(alpha,0,1)
	self.from,self.goal,self.length,self.at=alpha,alpha,0,0
	self.left=math.min(patience or Veil.Patience,16)
	draw(self,alpha)
end
-- The end of a run is written on the black. Drop under the pages for that.
function Veil:behind(on)
	self.pinned=on==true
	local order=if on then BEHIND else Veil.Order
	if self.gui.DisplayOrder~=order then self.gui.DisplayOrder=order end
end
function Veil:step(dt)
	local ctx=self.ctx
	local s=ctx.state
	local phase=s and s.phase
	if self.at<self.length then
		self.at=math.min(self.length,self.at+dt)
		local t=self.at/self.length
		t=t*t*(3-2*t)
		draw(self,self.from+(self.goal-self.from)*t)
	end
	-- Only a finished run may stay black. Its page is in front.
	local over=phase=="Lost" or phase=="Won"
	if self.pinned and not over then self:behind(false) end
	if self.goal>0 then
		self.left-=dt
		if self.left<=0 and not over then self:to(0,OPEN) end
	end
	local want=if phase=="Active" then .5+.4*math.clamp(ctx.fear or 0,0,1) elseif phase=="Lobby" then .72 else 0
	if ctx.settings.contrast then want*=.35 end
	want*=1-.8*(ctx.clear or 0)
	local rim=self.rim+(want-self.rim)*math.min(1,dt*3)
	if math.abs(rim-want)<.004 then rim=want end
	self.rim=rim
	if math.abs(rim-(self.shown or -1))>.01 or rim==want and self.shown~=want then
		self.shown=rim
		for _,f in self.edges do f.BackgroundTransparency=1-rim end
	end
end
function Veil:destroy()
	self.gui:Destroy()
	self.edge:Destroy()
	self.alpha,self.goal=0,0
end
return Veil
