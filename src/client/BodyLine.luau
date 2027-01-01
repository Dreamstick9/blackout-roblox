-- One thin line for something a body is running short of, and a word beside it. It is given how
-- much is left from 0 to 1, a colour and the word, and it knows nothing about what it is for.
-- Row 0 is the lowest and has its word on the right. Row 1 is a little higher and has it on the
-- left, so two of them can be there at once and neither is ever written over the other.
-- It fades in and out like every other word on the scene, and never pops.
local U=require(script.Parent.Stock)
local Line={}
Line.__index=Line
local xy=UDim2.fromOffset
local THICK,PITCH,GAP=4,11,12
local RISE,FALL=.12,.35

function Line.new(parent,name,row)
	local self=setmetatable({row=row or 0,alpha=0,shown=0,want=0,drawn={}},Line)
	-- A dark line under it, so that it can be read against a lit wall and says how long it was.
	self.back=U.box(parent,name.."Back",U.black,0,0,0,THICK+2)
	self.fill=U.box(parent,name,U.paper,0,0,0,THICK)
	for _,f in {self.back,self.fill} do
		f.AnchorPoint=Vector2.new(.5,.5)
		f.BackgroundTransparency=1
		f.Visible=false
	end
	for _,part in {"shade","word"} do
		local t=U.type(parent,name..(if part=="word" then "Word" else "WordShade"),U.typed,15,if part=="word" then U.paper else Color3.new(),0,0,170,18)
		t.AnchorPoint=Vector2.new(if self.row==0 then 0 else 1,.5)
		t.TextXAlignment=if self.row==0 then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right
		t.TextTransparency=1
		t.Visible=false
		self[part]=t
	end
	self.shade.ZIndex,self.word.ZIndex=1,2
	self.back.ZIndex,self.fill.ZIndex=1,2
	return self
end
-- Nothing for left is nothing to show. The word and the colour it had go out with it.
function Line:say(left,colour,words)
	self.on=left~=nil
	if not left then return end
	self.want=math.clamp(left,0,1)
	if self.alpha<=0 then self.shown=self.want end
	self.colour=colour or U.paper
	self.words=words or ""
end
-- The middle of it, how wide it is, and how large the type. Under everything else that is
-- written, and clear of both thumbs: on glass it is over the pockets if there is room there.
function Line:spot(ctx)
	local size,scale=ctx.gui.AbsoluteSize,math.max(1,ctx.settings.scale or 1)
	local w,h=size.X,size.Y
	local touch=ctx.mode()=="Touch"
	if touch then scale=1 end
	local low=if touch and w>h and w>=568 and h>=320 then 70 elseif touch then 7 elseif h<480 then 6 else 11
	return math.floor(w*.5),math.floor(h-(low+self.row*PITCH)*scale),math.floor(math.clamp(w*.17,96,220)),
		math.round((if touch or h<480 then 13 else 15)*scale)
end
local function put(self,key,value)
	if self.drawn[key]==value then return false end
	self.drawn[key]=value
	return true
end
function Line:step(dt,ctx)
	local goal=if self.on then 1 else 0
	if self.alpha==0 and goal==0 then return end
	self.alpha+=math.clamp(goal-self.alpha,-dt/FALL,dt/RISE)
	-- It is where it is said to be, but for a jump, and that takes a tenth of a second.
	self.shown+=(self.want-self.shown)*(1-math.exp(-dt*25))
	local bold=ctx.settings.contrast==true
	local a=math.round(self.alpha*40)/40
	local x,y,wide,pixels=self:spot(ctx)
	local fill,back,word,shade=self.fill,self.back,self.word,self.shade
	local long=math.round(wide*self.shown)
	if put(self,"x",x) or put(self,"y",y) or put(self,"wide",wide) or put(self,"pixels",pixels) then
		self.drawn.x,self.drawn.y,self.drawn.wide,self.drawn.pixels=x,y,wide,pixels
		back.Position,fill.Position=xy(x,y),xy(x,y)
		back.Size=xy(wide+2,THICK+2)
		local side=(wide//2+GAP)*(if self.row==0 then 1 else -1)
		word.Position,shade.Position=xy(x+side,y),xy(x+side+1,y+1)
		word.TextSize,shade.TextSize=pixels,pixels
		word.Size,shade.Size=xy(pixels*11,pixels+4),xy(pixels*11,pixels+4)
	end
	if put(self,"long",long) then fill.Size=xy(long,THICK) end
	if put(self,"colour",self.colour) then fill.BackgroundColor3=self.colour end
	if put(self,"words",self.words) then word.Text,shade.Text=self.words,self.words end
	if put(self,"a",a) or put(self,"bold",bold) then
		self.drawn.a,self.drawn.bold=a,bold
		fill.BackgroundTransparency=1-a*(if bold then 1 else .85)
		back.BackgroundTransparency=1-a*(if bold then .8 else .45)
		word.TextTransparency,shade.TextTransparency=1-a*(if bold then 1 else .9),1-a*.7
		for _,f in {fill,back,word,shade} do f.Visible=a>0 end
	end
end
return Line
