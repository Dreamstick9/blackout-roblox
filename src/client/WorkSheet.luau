-- The paper under the words: a board held out in front of you, or a page torn
-- off a pad. Only shapes. Book owns the type, the rows and the scrolling.
local U=require(script.Parent.Stock)
local Sheet={}
Sheet.__index=Sheet
local RGB=Color3.fromRGB
local xy=UDim2.fromOffset
local PEN=RGB(104,22,15)
local PENCIL=RGB(36,31,29)
Sheet.Pen=PEN
local DIM=.85

local function curve(keys)
	local list={}
	for i,k in keys do list[i]=NumberSequenceKeypoint.new(k[1],k[2]) end
	return NumberSequence.new(list)
end
local function tint(f,turn,first,middle,last)
	local g=Instance.new("UIGradient")
	g.Rotation=turn
	g.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,first),ColorSequenceKeypoint.new(.55,middle),ColorSequenceKeypoint.new(1,last)})
	g.Parent=f
end
local function fade(f,turn,keys)
	local g=Instance.new("UIGradient")
	g.Rotation=turn
	g.Transparency=curve(keys)
	g.Parent=f
end
local function round(f,scale)
	local c=Instance.new("UICorner")
	c.CornerRadius=UDim.new(scale,0)
	c.Parent=f
end
local function part(parent,name,color,z)
	local f=U.box(parent,name,color,0,0,0,0)
	f.ZIndex=z or 1
	return f
end
local function put(f,x,y,w,h,turn)
	f.Position,f.Size=xy(x,y),xy(w,h)
	if turn then f.Rotation=turn end
end

function Sheet.new(frame,scroll)
	local self=setmetatable({scroll=scroll,notes={},strokes={},rings={},teeth={},shown=0},Sheet)
	local root=part(frame,"Paper",nil,0)
	root.Visible=false
	self.root=root
	self.board=part(root,"Board",RGB(38,30,24),1)
	tint(self.board,80,RGB(255,250,240),RGB(170,160,150),RGB(80,72,66))
	self.under=part(root,"Under",RGB(150,138,106),2)
	tint(self.under,64,RGB(150,147,140),RGB(116,112,106),RGB(76,72,68))
	self.leaf=part(root,"Leaf",RGB(255,255,255),3)
	tint(self.leaf,63,RGB(205,192,154),RGB(192,177,138),RGB(174,159,122))
	for i=1,26 do
		self.teeth[i]=part(root,"Torn"..i,RGB(204,191,153):Lerp(RGB(190,175,136),i/26),3)
	end
	-- Two folds, a cup, and whatever somebody had on their hands. A fold is a
	-- change of light and never a line: a line across a job means it is done.
	self.fold=part(root,"Fold",RGB(52,40,24),4)
	fade(self.fold,90,{{0,1},{.46,.93},{.52,.74},{.6,.9},{1,1}})
	self.crease=part(root,"Crease",RGB(52,40,24),4)
	fade(self.crease,0,{{0,1},{.44,.95},{.5,.72},{.58,.92},{1,1}})
	self.cup=part(root,"Cup",nil,4)
	round(self.cup,.5)
	local edge=Instance.new("UIStroke")
	edge.Color,edge.Thickness,edge.Transparency=RGB(92,62,32),4,.78
	edge.Parent=self.cup
	self.smears={}
	for i=1,4 do
		local s=part(root,"Smear"..i,RGB(58,20,14),4)
		round(s,.5)
		fade(s,90,{{0,.76+i*.02},{.18,.7+i*.02},{.5,.84},{1,1}})
		self.smears[i]=s
	end
	self.clip=part(root,"Clip",RGB(255,255,255),6)
	tint(self.clip,90,RGB(120,121,116),RGB(74,75,72),RGB(38,38,37))
	self.jaw=part(root,"Jaw",RGB(26,26,25),5)
	-- The torch falls on the middle of the page. Without it a little less does, and that
	-- is all: nobody has to find a lamp to read what they are to do. The edges go dark
	-- outside the writing and not across it.
	self.sides=part(frame,"Dusk",RGB(3,3,4),8)
	fade(self.sides,0,{{0,.5},{.04,.93},{.14,.98},{.55,1},{.88,.98},{.96,.93},{1,.5}})
	self.ends=part(frame,"DuskEnds",RGB(3,3,4),8)
	fade(self.ends,90,{{0,.7},{.012,.94},{.1,.98},{.5,1},{.9,.985},{.96,.955},{1,.4}})
	self.dark=part(frame,"Dim",RGB(3,3,4),8)
	for _,f in {self.sides,self.ends,self.dark} do f.Visible=false end
	for i=1,7 do
		local t=U.type(if i<=2 then frame else scroll,"Scrawl"..i,U.scrawl,18,PEN,0,0,0,0)
		t.TextWrapped=true
		t.TextTruncate=Enum.TextTruncate.None
		t.TextYAlignment=Enum.TextYAlignment.Top
		t.ZIndex=4
		t.Visible=false
		self.notes[i]=t
	end
	for i=1,18 do
		local s=part(scroll,"Stroke"..i,PEN,4)
		s.AnchorPoint=Vector2.new(.5,.5)
		s.Visible=false
		self.strokes[i]=s
	end
	for i=1,2 do
		local ring=part(scroll,"Ring"..i,nil,4)
		round(ring,.5)
		local line=Instance.new("UIStroke")
		line.Color,line.Thickness,line.Transparency=PEN,if i==1 then 2 else 1.4,if i==1 then .12 else .4
		line.Parent=ring
		ring.Visible=false
		self.rings[i]=ring
	end
	return self
end

-- kind is Order (on a board), Note (torn off a pad) or nil for no paper.
-- Wipe the handwriting first, let the rows find their places, then size it.
function Sheet:clear(kind)
	self.kind=kind
	self.shown,self.used,self.drawn,self.ringed,self.level=0,2,0,false,nil
	self.root.Visible=kind~=nil
	for _,f in {self.sides,self.ends} do f.Visible=kind~=nil end
	for _,t in self.notes do t.Visible=false end
	for _,s in self.strokes do s.Visible=false end
	for _,r in self.rings do r.Visible=false end
	if not kind then self.dark.Visible=false end
end
function Sheet:layout(w,h,below,gutter)
	local order=self.kind=="Order"
	-- The page runs off the bottom of the screen the way a held one does.
	local H=if order then h+below else h+6
	put(self.root,0,0,w,h)
	put(self.board,-13,-16,w+26,H+50,-.5)
	put(self.under,if order then 5 else 7,if order then 3 else 5,w-4,H,if order then 1.1 else 2.3)
	put(self.leaf,-3,-4,w+6,H+4,if order then -.7 else -1.3)
	self.board.Visible,self.clip.Visible,self.jaw.Visible=order,order,order
	local cw=math.min(150,w*.3)
	put(self.clip,w/2-cw/2,-25,cw,17,-.5)
	put(self.jaw,w/2-cw*.62,-10,cw*1.24,6,-.5)
	-- Fibres along the edge that was pulled off the pad.
	local step=(w+2)/#self.teeth
	for i,t in self.teeth do
		t.Visible=not order
		if order then continue end
		local rise=6+((i*5)%7)*1.1+math.abs(math.sin(i*.9))*4
		local x=(i-1)*step-4
		put(t,x,-3-math.sin(math.rad(1.3))*(x-w/2)-rise,step+8,rise+8,((i*37)%19-9))
	end
	put(self.fold,0,math.floor(h*.52)-22,w,44,-.7)
	put(self.crease,math.floor(w*.47)-18,0,36,H,-.7)
	local cup=math.clamp(w*.2,64,104)
	self.cup.Visible=w>330
	put(self.cup,w-cup*(if order then 1.25 else 1.1),h-cup*(if order then 1.05 else 1.35),cup,cup)
	-- Four fingers, dragged.
	for i,s in self.smears do
		put(s,w*(if order then .56 else .63)+i*13,h*(if order then .66 else .46)+math.abs(i-2.4)*9,6+(i%2)*2,({70,104,96,58})[i],17+i*2)
	end
	for _,f in {self.sides,self.ends,self.dark} do put(f,-3,if order then -4 else -19,w+6,H+(if order then 4 else 19),if order then -.7 else -1.3) end
end

local function write(t,text,x,y,w,h,size,turn)
	t.Text,t.TextSize=text,size
	put(t,x,y,w,h,turn)
	t.Visible=true
end
-- The two loud ones, on the page itself rather than in the scroll.
function Sheet:shout(i,text,x,y,w,h,size,turn)
	write(self.notes[i],text,x,y,w,h,size,turn)
end
local function stroke(self,x1,y1,x2,y2,thick)
	self.drawn+=1
	local s=self.strokes[self.drawn]
	if not s then return end
	local dx,dy=x2-x1,y2-y1
	put(s,(x1+x2)/2,(y1+y2)/2,math.sqrt(dx*dx+dy*dy)+thick,thick,math.deg(math.atan2(dy,dx)))
	s.Visible=true
end
-- A few words in the margin, and the line that ties them to a row.
function Sheet:margin(text,x,y,w,h,size,tie)
	self.used+=1
	local t=self.notes[self.used]
	if not t then return end
	local lean=({-3,2.2,-1.6,-4,1.4})[self.used-2]
	t.TextColor3=if self.used%2==0 then PENCIL else PEN
	write(t,text,x+20,y,w-20,h,size,lean)
	if not tie then return end
	local at=y+size*.6
	stroke(self,x+15,at,x-12,tie,2)
	stroke(self,x-12,tie,x-4,tie-6,2)
	stroke(self,x-12,tie,x-2,tie+5,2)
end
function Sheet:ring(x,y,w,h)
	put(self.rings[1],x-7,y-5,w+15,h+4,-5)
	put(self.rings[2],x-5,y-6,w+13,h+5,3)
	self.rings[1].Visible,self.rings[2].Visible,self.ringed=true,true,true
end
-- Turned shapes are not cut by a scrolling window. Hide the ones outside it.
function Sheet:window(top,height)
	if not self.kind or self.top==top and self.height==height and self.shown==self.drawn+self.used then return end
	self.top,self.height,self.shown=top,height,self.drawn+self.used
	local function inside(f,middle)
		local y,h=f.Position.Y.Offset,f.Size.Y.Offset
		if middle then y-=h/2 end
		f.Visible=y>=top-2 and y+h<=top+height+4
	end
	for i=3,math.min(self.used,#self.notes) do inside(self.notes[i]) end
	for i=1,math.min(self.drawn,#self.strokes) do inside(self.strokes[i],true) end
	if self.ringed then
		inside(self.rings[1])
		self.rings[2].Visible=self.rings[1].Visible
	end
end
-- 1 is a fresh torch on the page. At 0 it is black all round, and it is still as bright
-- as paper under a weak one. ReadingLight measures it.
function Sheet:light(level)
	if self.level==level then return end
	self.level=level
	self.dark.Visible=self.kind~=nil and level<1
	self.dark.BackgroundTransparency=DIM+(1-DIM)*level
end
return Sheet
