-- Every page the player can hold or face. The words come from BookPages, the
-- paper from WorkSheet, and the black from Veil. Pages never share a panel:
-- the title hangs over the shaft, the work order is a sheet on a board, the
-- rest is plain type on the dark.
local U=require(script.Parent.Stock)
local Pages=require(script.Parent.BookPages)
local Docket=require(script.Parent.Docket)
local Fit=require(script.Parent.TypeFit)
local Keys=require(script.Parent.PanelKeys)
-- Suites that only read the words do not load the paper.
local Sheet=script.Parent.WorkSheet and require(script.Parent.WorkSheet)
-- Red that is read on paper is the pen's. The other one is for the black.
local PEN=if Sheet then Sheet.Pen else U.wound
local Text=game:GetService("TextService")
local xy=UDim2.fromOffset
local RGB=Color3.fromRGB
local Book={}
Book.__index=Book
local HANG=16
local FACE={Lobby="Title",Card="Paper",Rejoin="Paper",Guide="Paper",Panel="Slab",Radio="Slab",Result="End"}
local INK={
	Title={rest=RGB(152,149,138),lit=RGB(242,237,222),small=RGB(124,122,113),head=RGB(214,208,190)},
	Dark={rest=RGB(150,148,138),lit=RGB(242,237,222),small=RGB(124,122,113),head=RGB(214,208,190)},
	Slab={rest=U.paper,lit=RGB(255,253,244),small=U.ash,head=RGB(214,208,190)},
	Paper={rest=RGB(30,24,20),lit=RGB(12,9,8),small=RGB(40,32,26),head=RGB(24,19,16)},
	End={rest=RGB(128,125,116),lit=RGB(242,237,222),small=RGB(118,115,107),head=RGB(226,220,204)},
}
local DARK,NIGHT=RGB(5,6,6),Color3.new()
-- After a loss: a second of nothing, the reason, the way back in.
local WORDS,PRESS={[true]=2,[false]=1.1},{[true]=2.8,[false]=1.7}
-- On the long night the lift goes up again after three seconds, so both sentences are there
-- nearly at once. GoalLine says them once more when they are back on their feet.
local SOON,WITH=.45,.3

local function extent(str,size,font)
	if str=="" then return 0 end
	return math.ceil(Text:GetTextSize(str,size,font,Vector2.new(10000,1024)).X)+4
end

function Book.new(ctx)
	local self=setmetatable({ctx=ctx,index=1,refs={},rows={},nextAt=0,face="Dark",openedAt=0,settled=true,won=false},Book)
	-- Overscan covers the bands that a safe inset leaves around the gui.
	local ground=U.box(ctx.gui,"Ground",DARK,-400,-300,0,0)
	ground.Size=UDim2.new(1,800,1,600)
	ground.ZIndex=3
	ground.Visible=false
	self.ground=ground
	local f=U.box(ctx.gui,"OrderBook",U.black,0,0,358,464)
	f.Visible=false
	f.ZIndex=4
	self.frame=f
	self.key=U.type(f,"Order",U.typed,13,U.ash,22,14,318,19)
	self.time=U.type(f,"Duration",U.typed,14,U.ash,0,0,72,23)
	self.time.TextXAlignment=Enum.TextXAlignment.Right
	self.title=U.type(f,"Heading",U.typed,28,U.paper,21,33,310,56)
	self.exit=U.type(f,"Back",U.body,17,U.ash,0,5,54,49,true,true)
	self.exit.Modal=true
	self.exit.Text="Back"
	self.exit.Activated:Connect(function()self:back()end)
	local sheet=Instance.new("ScrollingFrame")
	sheet.Name="Manifest"
	sheet.BackgroundTransparency=1
	sheet.BorderSizePixel=0
	sheet.CanvasSize=xy(0,0)
	sheet.ScrollBarThickness=2
	sheet.ScrollBarImageColor3=U.ash
	sheet.ScrollingDirection=Enum.ScrollingDirection.Y
	sheet.ElasticBehavior=Enum.ElasticBehavior.Never
	sheet.Parent=f
	self.sheet=sheet
	self.docket=Docket.new(sheet)
	self.paper=Sheet and Sheet.new(f,sheet)
	self.copy=U.type(sheet,"Brief",U.body,18,U.paper,0,0,300,60)
	self.notes=U.type(sheet,"Record",U.body,17,U.ash,0,0,300,60)
	for _,t in {self.copy,self.notes} do
		t.TextWrapped=true
		t.TextYAlignment=Enum.TextYAlignment.Top
		t.TextTruncate=Enum.TextTruncate.None
	end
	self.foot=U.type(f,"Footer",U.typed,12,U.ash,22,0,310,32)
	self.band=U.box(f,"Held",U.paper,0,0,0,2)
	self.band.ZIndex=9
	return self
end
-- Six local calls stay in reading order between urgent replies and rooms.
-- Reserve the ordinary row insets on both sides of every measured word.
local function signalColumns(page,w,size)
	if not page.signals then return end
	for _,n in {3,2} do
		local col=(w-(n-1)*8)//n
		local fits=col>=48
		for i=page.signals,page.signals+5 do
			if Fit.singleLine(page.rows[i].name,size,U.body,col-27)<size then fits=false break end
		end
		if fits then return n end
	end
	return 1
end
local function paint(self)
	local face=self.face
	local ink=INK[face]
	local loud=self.ctx.settings.contrast
	-- Only the title is read against a picture.
	local lift=if face=="Title" then .45 else 1
	self.copy.TextStrokeTransparency=lift
	for i,r in self.refs do
		local row=self.rows[i]
		local on=self.index==i and not self.lostCall
		local signal=self.first and i>=self.first and i<self.first+6
		r.label.TextXAlignment=if signal or face=="End" then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
		if Keys.paint(r,on) then r.strike.Visible=false continue end
		local done=row and row.done
		-- Brightness and one small stroke. Nothing is ever filled in.
		r.indicator.Visible=on
		r.indicator.BackgroundColor3=if face=="Paper" then U.wound else ink.lit
		r.rule.Visible=row~=nil and (face=="Slab" and (signal or not on) or face=="Paper" and row.rule==true)
		r.rule.BackgroundColor3=if face=="Paper" then ink.small elseif signal then U.fog else U.well
		r.rule.BackgroundTransparency=if face=="Paper" then .72 else 0
		r.strike.Visible=done==true
		r.label.TextStrokeTransparency,r.line.TextStrokeTransparency=lift,lift
		local tone=if on or loud then ink.lit elseif done or signal then ink.small else ink.rest
		r.label.TextColor3=tone
		r.value.TextColor3=if on or loud then ink.lit else ink.small
		r.line.TextColor3=if loud then ink.lit elseif on then ink.rest else ink.small
	end
end
local function set(self,index,scroll,reflow)
	if self.lostCall and not reflow then self.lostCall=nil self.nextAt=0 end
	if self.index~=index then self.turn=nil end
	self.index=index
	paint(self)
	local current=self.refs[index]
	if not scroll or not current then return end
	local view=self.sheet
	local y,h=current.tab.Position.Y.Offset,current.tab.Size.Y.Offset
	if index==1 and y+h<=view.AbsoluteSize.Y then view.CanvasPosition=Vector2.zero
	elseif y<view.CanvasPosition.Y then view.CanvasPosition=Vector2.new(0,y)
	elseif y+h>view.CanvasPosition.Y+view.AbsoluteSize.Y then
		view.CanvasPosition=Vector2.new(0,math.max(0,y+h-view.AbsoluteSize.Y))
	end
end
local function signStop(self)
	if self.signing then self.ctx.send("Release","Sign") self.signing=nil end
end
local function fresh(self)
	local me=self.ctx.me
	if self.ballot==me.ballot and self.generation==me.session then return true end
	self.nextAt=0
	return false
end
function Book:activate(i,held)
	local row=self.rows[i]
	if not row or not self.ctx.modal or self.ctx.stale or not fresh(self) then return end
	-- Hands are still hammering when the screen goes black. Wait for the words.
	if self.waiting and os.clock()<self.waiting then return end
	if row.held then
		if not held or self.signing then return end
		self.signing=true
	end
	row.run()
	self.nextAt=0
end
-- The handset refreshes while a thumb is down. A new reservation or
-- signal can reuse a button but must never inherit the preceding press.
local function pointer(input)
	if not input then return end
	if input.UserInputType==Enum.UserInputType.Touch then return input end
	if input.UserInputType==Enum.UserInputType.MouseButton1 then return "mouse" end
end
local function make(self,i)
	local tab=U.type(self.sheet,"Entry"..i,U.body,1,U.paper,0,0,100,50,false,true)
	tab.Modal=true
	local label=U.type(tab,"Label",U.body,18,U.paper,13,0,190,48)
	local value=U.type(tab,"Amount",U.mono,14,U.ash,190,0,90,48)
	value.TextXAlignment=Enum.TextXAlignment.Right
	local line=U.type(tab,"Detail",U.body,15,U.ash,13,26,250,23)
	tab.MouseEnter:Connect(function()
		if self.ctx.mode()=="Keyboard" and not self.signing then set(self,i,false) end
	end)
	local presses=setmetatable({},{__mode="k"})
	tab.InputBegan:Connect(function(input)
		local key=pointer(input)
		if not key then return end
		local row=self.rows[i]
		presses[key]=if row and not row.held and not self.ctx.stale
			then {page=self.pageNumber,name=row.name,rev=row.revision,ping=self.pingOnly,
				ballot=self.ballot,generation=self.generation} else nil
	end)
	tab.Activated:Connect(function(input)
		local key=pointer(input)
		if key then
			local press,row=presses[key],self.rows[i]
			presses[key]=nil
			if not press or not row or press.page~=self.pageNumber or press.name~=row.name
				or press.ballot~=self.ballot or press.generation~=self.generation
				or press.rev~=row.revision or press.ping~=self.pingOnly then return end
		end
		if self.rows[i] and not self.rows[i].held then
			set(self,i,false)
			self:activate(i)
		end
	end)
	U.edge(tab,function()
		if self.rows[i] and self.rows[i].held then
			set(self,i,false)
			self:activate(i,true)
		end
	end,function()
		if self.index==i then signStop(self) end
	end)
	local rule=U.box(tab,"Rule",U.well,0,0,100,1)
	local indicator=U.box(tab,"Index",U.paper,0,12,9,2)
	local strike=U.box(tab,"Strike",INK.Paper.head,0,0,0,2)
	strike.Visible=false
	local data={tab=tab,label=label,value=value,line=line,rule=rule,indicator=indicator,strike=strike}
	self.refs[i]=data
	return data
end
-- Name on the left, amount on the right, a quieter line beneath. A name that
-- needs the width sends the amount to a line of its own.
local function place(r,row,y,w,s)
	local name,value,detail=row.name,tostring(row.value),row.line or ""
	local size=if row.small then s.detail+1 else s.size
	if s.center and value~="" then name,value=name.."   "..value,"" end
	local inner=w-s.left-s.right
	local tagged=value~=""
	local desired=extent(value,s.value,s.valueFont)
	local free=inner-(if tagged then desired+10 else 0)
	local fold=tagged and extent(name,size,s.font)>free
	local labelW=if fold then inner else free
	local nameH=Fit.height(name,size,s.font,labelW)
	local valueH=Fit.height(value,s.value,s.valueFont,inner)
	local rowH=if fold then nameH+valueH+1 else math.max(nameH,valueH)
	local lineH=Fit.height(detail,s.detail,s.font,inner)
	local height=math.max(s.least,rowH+lineH+s.air)
	local first=(height-rowH-lineH)//2
	local mainH=if fold then nameH else rowH
	local function write(t,str,font,px,x,top,width,h)
		t.Text,t.Font,t.TextSize=str,font,px
		t.TextWrapped,t.TextTruncate=true,Enum.TextTruncate.None
		t.Position,t.Size=xy(x,top),xy(width,h)
	end
	r.tab.Visible=true
	r.tab.Position,r.tab.Size=xy(0,y),xy(w,height)
	write(r.label,name,s.font,size,s.left,first,labelW,mainH)
	local side=not fold and not s.inline
	write(r.value,value,s.valueFont,s.value,
		if fold then s.left elseif s.inline then s.left+extent(name,size,s.font)+12 else w-s.right-desired,
		if fold then first+nameH+1 else first,if fold then inner else desired,if fold then valueH else rowH)
	r.value.TextXAlignment=if side then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left
	r.value.Visible=tagged
	write(r.line,detail,s.font,s.detail,s.left,first+rowH,inner,lineH)
	r.line.Visible=lineH>0
	local across=extent(name,size,s.font)
	local mark=if s.center then math.max(0,s.left+(inner-across)//2-20) else math.max(0,s.left-HANG)
	r.indicator.Position=xy(mark,first+mainH//2-(if s.font==U.typed then 2 else 0))
	r.indicator.Size=xy(if s.left<HANG then 6 else 9,2)
	r.indicator.Rotation=if s.pen then -14 else 0
	r.rule.Position=xy(s.left,if s.pen then height-1 else 0)
	r.rule.Size=xy(w-s.left,1)
	r.strike.Position=xy(s.left-3,first+mainH//2-1)
	r.strike.Size=xy(math.min(across,inner)+6,2)
	return height,first,mainH
end
-- What each face is set in. Typed faces run wide, so they are set smaller.
local function style(face,scale,small,mobile,narrow)
	local function px(n) return math.round(n*scale) end
	local typed,body=U.typed,U.body
	local s=if face=="Title" then {font=body,valueFont=body,size=px(if small then 17 else 22),value=px(if small then 14 else 16),
			detail=px(14),left=HANG,right=4,least=if small then 30 else 38,air=8,gap=if small then 0 else 4,inline=true,
			copy=px(if small then 14 else 16),copyFont=typed}
		elseif face=="Slab" then {font=body,valueFont=U.mono,size=px(if small then 16 else 18),value=px(14),
			detail=px(if small then 14 else 15),left=15,right=12,least=42,air=14,gap=2,
			copy=px(if small then 16 else 18),copyFont=body}
		elseif face=="Paper" then {font=typed,valueFont=typed,size=px(if small then 15 else 17),value=px(if small then 13 else 14),
			detail=px(if small then 13 else 14),left=HANG,right=2,least=if small then 26 else 30,air=if small then 6 else 10,gap=if small then 1 else 3,pen=true,
			copy=px(if small then 13 else 15),copyFont=typed}
		elseif face=="End" then {font=typed,valueFont=typed,size=px(if small then 16 else 19),value=px(14),
			detail=px(14),left=12,right=12,least=36,air=12,gap=2,center=true,
			copy=px(if small then 14 else 16),copyFont=typed}
		else {font=body,valueFont=body,size=px(if small then 16 else 18),value=px(if small then 14 else 16),
			detail=px(if small then 13 else 14),left=HANG,right=6,least=34,air=12,gap=2,
			copy=px(if small then 15 else 17),copyFont=body}
	if mobile then s.least,s.gap=48,8 end
	if (narrow or small) and face=="Paper" then
		-- The typewriter already reads a size up. Keep the first job in view.
		s.size,s.copy=math.min(s.size,px(15)),math.round((if scale>1.25 then 12 else 13)*math.min(scale,1.25))
	end
	return s
end
local function layout(self)
	local ctx,frame=self.ctx,self.frame
	local vp=ctx.gui.AbsoluteSize
	local scale=ctx.settings.scale
	local mobile=ctx.mode()=="Touch"
	local small=vp.Y<475
	local tall=vp.X<550 and vp.Y>vp.X
	local face=FACE[ctx.modal] or "Dark"
	local slab,paper=face=="Slab",face=="Paper"
	local note=ctx.modal=="Guide"
	local ink=INK[face]
	self.face=face
	self.grid=ctx.modal=="Panel" and not ctx.state.rig and Keys.width(vp,scale) or nil
	if self.grid and #ctx.world.Rooms:GetChildren()<9 then self.grid=nil end
	-- A new Help or reservation can insert rows above a player about
	-- to press Use. Keep the same action under keyboard/controller focus.
	local focus=ctx.modal=="Radio" and self.first and not mobile and self.rows[self.index]
	local button=(ctx.modal=="Stores" or focus) and self.refs[self.index]
	local topY=button and button.tab.Position.Y.Offset
	local window=focus and self.sheet.Size
	local page=Pages.get(self)
	self.rows=page.rows
	-- A page is a thing in the room, not a panel. It grows with a tall screen.
	local K=if slab then 1 else math.clamp(vp.Y/900,1,1.6)
	local zoom=scale*K
	local s=style(face,zoom,small,mobile,tall)

	-- Where this face sits. Slabs stay beside the view, a sheet is held up in
	-- the middle of it, and the last words stand alone on the black.
	local top=if small then 50 else 62
	local below=if small then 6 else 22
	local compact=(self.grid or ctx.modal=="Radio") and small
	local keySize=math.round((if small then 12 else 13)*zoom)
	local width,inset,head,foot,titleSize,titleTop,keyTop
	local gutter=0
	if slab then
		width=self.grid or math.min(math.floor(362+90*(scale-1)),vp.X-24)
		inset=21
		head=if compact then 53 elseif small then 66 else 84
		foot=if compact then 24 elseif small then 27 else 36
		titleSize=if compact then 21 elseif small then 24 else 28
		titleTop=if compact then 20 elseif small then 22 else 30
		keyTop=if compact then 0 elseif small then 3 else 11
	elseif face=="Title" then
		width=math.min(vp.X-24,if tall then 420 else math.clamp(math.floor(vp.X*.4),350,480)*K//1+math.floor(90*(scale-1)))
		inset=20
		titleSize=if small then 20 else 30*K//1
		keyTop,titleTop=0,if page.warning then keySize+8 else 0
		head=titleTop+titleSize+(if small then 9 else 18)
		foot=if page.foot~="" then 22 else 0
	elseif face=="End" then
		width=math.min(vp.X-24,math.floor((if page.docket then 430 else 620)*K*(1+.4*(scale-1))))
		inset=if width<330 then 14 else 21
		titleSize=math.round((if small then 20 else 24)*K*math.min(scale,1.25))
		keyTop,titleTop=0,0
		head=Fit.height(page.title,titleSize,U.typed,width-2*inset)+(if small then 6 else 12)
		foot=0
	else
		local wide=paper and not note and self.paper~=nil and vp.X>=900 and not small and scale<1.5
		gutter=if wide then 172*K//1 else 0
		width=math.min(vp.X-24-gutter,if small and not tall then 616 else math.floor(K*((if page.answers then 620 elseif paper then 500 else 480)+130*(scale-1))))
		inset=if width<330 then 13 elseif small then 26 elseif paper then 34*K//1 else 22
		titleSize=if small then 22 else 27*K//1
		keyTop,titleTop=if small then 2 else 8,if small then 19 else 27
		head=if small then 58 else 47+titleSize
		foot=if small then 22 elseif note then 64*K//1 else 34
	end
	-- The radio has one more thing to say under the last page of a good run.
	local floorY=if page.won then math.floor(vp.Y*.82) else vp.Y-below
	local maxHeight=math.max(160,floorY-(if face=="End" then 12 else top))
	local w=width-2*inset
	-- The mark hangs in the margin, so names stay flush with the heading.
	local hang=if slab or face=="End" then 0 else HANG
	local W=w+hang

	local columns=signalColumns(page,w,s.size)
	if self.first~=page.signals or self.columns~=columns then self.turn=nil end
	self.columns,self.first=columns,page.signals
	if focus then
		local found
		for i,row in self.rows do
			if row.name==focus.name and row.revision==focus.revision then found=i break end
		end
		-- A withdrawn request has no safe replacement. Show the new
		-- list with no selection until a fresh gesture chooses a row.
		if found then self.index=found else
			self.lostCall=true
			self.turn=nil
		end
	elseif mobile then self.lostCall=nil end
	self.ballot,self.generation=ctx.me.ballot,ctx.me.session
	local y=if self.grid or compact then 4 elseif small then 5 else 10
	local function copy(t,str,size,color,gap,join,rich)
		local lead=if s.copyFont==U.typed then 1.16 else 1
		-- Marked text is as tall as the same words in the larger of its two sizes.
		t.RichText=rich==true
		local h=math.ceil(Fit.height(if rich then U.plain(str) else str,size,s.copyFont,w-4)*lead)
		-- Allow 13 em for the longest room and the empty belt. Keep a
		-- deliberate break if joining would strand a word on its own.
		if join and w-4>=13*size then
			local paired=str:gsub("\n"," ",1)
			local height=math.ceil(Fit.height(paired,size,s.copyFont,w-4)*lead)
			if height<h then str,h=paired,height end
		end
		t.Text=str or ""
		t.Font=s.copyFont
		t.TextSize=size
		t.LineHeight=lead
		t.TextColor3=color
		t.TextXAlignment=if face=="End" then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
		t.Size=xy(w-4,h)
		t.Position=xy(hang+(if face=="End" then 2 else 0),y)
		t.Visible=h>0
		if h>0 then y+=h+gap end
	end
	local space=if small then 7 else 13
	local textual=if paper then ink.rest else ink.small
	if ctx.settings.contrast then textual=ink.lit end
	if self.paper then self.paper:clear(if note then "Note" elseif paper then "Order" else nil) end
	if note then
		-- The page first, then the keys somebody added at the foot of it.
		copy(self.notes,page.notes,s.copy,ink.rest,space+4)
		copy(self.copy,page.copy,s.detail,ink.small,space)
	elseif page.answers then
		-- The journal. The question small, and the answer as large as anything on the page.
		local size=math.max(s.copy,s.size)+(if small then 1 else 2)
		local lines={}
		for _,pair in page.answers do
			table.insert(lines,('<font size="%d">%s</font>\n%s'):format(math.max(11,math.round(size*.78)),U.safe(pair[1]),U.safe(pair[2])))
		end
		copy(self.copy,table.concat(lines,"\n\n"),size,ink.lit,space+6,nil,true)
	else
		copy(self.copy,if self.grid then "" else page.copy,s.copy,textual,if face=="Title" then (if small then 6 else 20) else space,page.emptyBelt)
	end
	local lead=note or ctx.modal=="Result"
	if ctx.modal=="Result" then copy(self.notes,page.notes,s.copy,textual,space) end
	y=self.docket:layout(ctx,page.docket,y,w-4,s.size)
	local inked=y
	if self.grid then
		self.notes.Visible=false
		y=Keys.layout(self,make,y,w)
		for i=1,10 do self.refs[i].tab.BackgroundTransparency=0 end
	else
		local shelf
		for i,row in page.rows do
			if i==#page.rows and not lead then
				if page.notes and page.notes~="" then y+=7 end
				copy(self.notes,page.notes,s.copy,textual,space)
			end
			local r=self.refs[i] or make(self,i)
			Keys.clear(r)
			local parent=if #page.rows==1 then frame else self.sheet
			if parent~=r.tab.Parent then r.tab.Parent=parent end
			local signal=self.first and i>=self.first and i<self.first+6
			local col=if signal then (w-(self.columns-1)*8)//self.columns else W
			if row.small and not shelf then
				-- The previous shift stopped writing here.
				shelf=true
				y+=if small then 4 else 12
				if self.paper and paper and gutter==0 and page.scrawl then
					local px=math.round(19*zoom)
					self.paper:margin(page.scrawl,hang-16,y,w,px+6,px)
					y+=px+10
					if page.calm~=nil and page.second then
						-- A phone has no foot of the page to spare. It goes on the next line.
						local small=math.round(15*zoom)
						local tall=Fit.height(page.second,small,U.scrawl,w-20)+2
						self.paper:margin(page.second,hang-16,y,w,tall,small)
						y+=tall+4
					end
				end
			end
			local height,first,mainH=place(r,row,y,col,s)
			r.tab.BackgroundTransparency=1
			if signal then
				-- Six words on a line each. The stroke lands on the line.
				r.rule.Position,r.rule.Size=xy(0,height-1),xy(col,1)
				r.indicator.Position,r.indicator.Size=xy(0,height-2),xy(col,2)
			end
			if self.paper and paper and gutter>0 and row.hand then
				local px=math.round(16*zoom)
				local at=math.max(y+first-2,inked)
				local room=gutter-34
				local tallness=Fit.height(row.hand,px,U.scrawl,room-20)
				self.paper:margin(row.hand,W+16,at,room,tallness,px,y+first+mainH//2)
				inked=at+tallness+8
			end
			if self.paper and paper and row.ring then
				self.paper:ring(s.left,y+first,extent(row.name:sub(1,row.ring),s.size,s.font)-4,mainH)
			end
			if signal then
				local x=(i-self.first)%self.columns
				r.tab.Position=xy(x*(col+8),y)
				if x==self.columns-1 then y+=height+8 end
			else y+=height+s.gap end
		end
		if #page.rows>0 then y-=s.gap end
	end
	for i=#page.rows+1,#self.refs do self.refs[i].tab.Visible=false end
	local height=math.min(maxHeight,head+foot+y+(if self.grid then 4 else 8))
	local pinned=0
	if #page.rows==1 then
		local tab=self.refs[1].tab
		pinned=tab.Size.Y.Offset+4
		y=tab.Position.Y.Offset
		height=math.min(maxHeight,head+foot+y+pinned+8)
		-- Keep the only action visible while a long page scrolls behind it.
		tab.Position=xy(inset-hang,height-foot-tab.Size.Y.Offset)
	end
	local side=vp.X>730 or not tall and vp.X>=550
	local x,Y
	if face=="Title" or face=="Dark" then
		x=if side then math.floor(vp.X*(if small then .035 else .07)) else (vp.X-width)//2
		if face=="Title" then Y=vp.Y-height-(if small then 10 else math.floor(vp.Y*.1))
		else
			Y=math.floor(vp.Y*.13)
			if ctx.settings.lefty and mobile then x=vp.X-x-width end
		end
		Y=math.max(top,math.min(Y,vp.Y-below-height))
	elseif slab then
		x=if vp.X>730 then math.floor(vp.X*(if small then .028 else .05)) else math.max(12,(vp.X-width)//2)
		if ctx.settings.lefty and mobile then x=vp.X-x-width end
		Y=math.max(top,(vp.Y-height)//2)
	else
		x=(vp.X-width-gutter)//2
		Y=if face=="End" then math.max(12,math.min(floorY-height,math.floor((vp.Y-height)*.45))) else math.max(top,math.floor((vp.Y-height)*.4))
	end
	self.home=Vector2.new(x,Y)
	self.lowered=0
	frame.Position=xy(x,Y)
	frame.Size=xy(width+gutter,height)
	frame.BackgroundTransparency=if slab then (if ctx.settings.contrast then 0 else .06) else 1
	if self.paper and paper then
		self.paper:layout(width+gutter,height,math.max(0,vp.Y-Y-height)+40,gutter)
	end
	local lobby=ctx.state.phase=="Lobby"
	local veiled=ctx.veil~=nil
	self.ground.Visible=face=="Dark" or paper or (face=="End" or face=="Title" and not lobby) and (page.won~=true or not veiled)
	self.ground.BackgroundColor3=if lobby or ctx.state.phase=="Active" then DARK else NIGHT
	self.ground.BackgroundTransparency=if ctx.modal=="Rejoin" or ctx.settings.contrast or face=="End" or face=="Title" then 0
		elseif paper then (if lobby then .3 else .55) elseif lobby then .08 else .2
	self.won=page.won==true

	-- A contested reservation follows the crew member through the book,
	-- outside the scroll frame. Keep Back and the selected row in place.
	-- The field buttons, including the shift clock, fold away inside
	-- selectors. Reserve room for the clock and keep Back independent
	-- of any request to approve a transfer or reset the lift.
	local selector=ctx.state.phase=="Active" and slab
	local clock=if selector then U.time(ctx.state.deadline-ctx.now()) else page.time
	local keyHeight=if titleTop>0 then math.min(titleTop,keySize+5) else 0
	self.exit.Visible=face~="Title" and face~="End" and ctx.modal~="Rejoin" and ctx.modal~="Recovery" and ctx.modal~="Pause"
	local reach=if self.exit.Visible then 54 else 0
	local full=width+gutter
	local keyWidth=if slab then w-(if clock then 68+50 else 50) else full-2*inset-reach
	local key=page.warning or page.key
	if selector then
		local vote=ctx.state.grid.vote
		if vote and vp.X<850 then
			local ask=if ctx.me.life~="Up" or (not vote.solo and vote.slot==ctx.me.slot) then "Waiting"
				elseif vote.launch then "Reset lift" else "Approve"
			key=vote.room.."  "..ask.." "..math.max(0,math.ceil(vote.expires-ctx.now())).." s"
		elseif self.grid then
			key=key:gsub("  +","  ")
		end
	end
	if keyWidth<235 and not page.warning then key=key:gsub("  +"," ") end
	self.key.Position=xy(inset,math.min(titleTop-keyHeight,keyTop))
	self.key.Size=xy(keyWidth,keyHeight)
	self.key.TextSize=Fit.singleLine(key,keySize,U.typed,keyWidth)
	self.key.Text=key
	self.key.Visible=key~=""
	self.key.TextColor3=if page.warning or paper and not page.calm then (if paper then PEN else U.flame) else ink.small
	self.time.Visible=clock~=nil and not page.warning
	self.time.Text=clock or ""
	local timeWidth=if slab then 68 else extent(clock or "",keySize+2,U.typed)
	self.time.TextSize=if slab then keySize else keySize+2
	self.time.TextColor3=ink.small
	if slab then
		self.time.Position=xy(width-inset-68-(if selector then 50 else 0),self.key.Position.Y.Offset)
		self.time.Size=xy(68,keyHeight)
	else
		self.time.Position=xy(full-inset-reach-timeWidth-4,titleTop+5)
		self.time.Size=xy(timeWidth+2,titleSize)
	end
	local taken=if slab then 41 else reach+(if self.time.Visible then timeWidth+14 else 0)
	local headW=if face=="End" then w elseif slab then w-taken else full-2*inset-taken
	self.title.Position=xy(inset,titleTop)
	self.title.Size=xy(headW,if face=="End" then head else titleSize+8)
	self.title.TextWrapped=face=="End"
	self.title.TextTruncate=if face=="End" then Enum.TextTruncate.None else Enum.TextTruncate.AtEnd
	self.title.TextXAlignment=if face=="End" then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
	self.title.TextYAlignment=if face=="End" then Enum.TextYAlignment.Top else Enum.TextYAlignment.Center
	self.heading,self.typeSize,self.due=page.title,titleSize,nil
	self.title.TextColor3=ink.head
	self.title.TextSize=if face=="End" then titleSize else Fit.singleLine(page.title,titleSize,U.typed,headW)
	self.title.Text=page.title
	-- Title lights the word one letter at a time. Leave a plain one without it.
	self.title.TextTransparency=if face=="Title" and ctx.title then 1 else 0
	local at=self.sign
	if face~="Title" then self.sign=nil
	elseif not at or at.x~=x+inset or at.y~=Y+titleTop or at.w~=w or at.size~=titleSize then
		self.sign={x=x+inset,y=Y+titleTop,w=w,size=titleSize}
	end
	self.exit.Position=xy(full-inset-43,0)
	self.exit.TextColor3=if paper then ink.rest else ink.rest
	self.exit.Font=if paper then U.typed else U.body
	self.sheet.Position=xy(inset-hang,head)
	self.sheet.Size=xy(W+(if gutter>0 then gutter-4 else 9),height-head-foot-pinned)
	self.sheet.CanvasSize=xy(0,y+2)
	self.sheet.ScrollBarImageColor3=ink.small
	self.foot.Visible=foot>0
	self.foot.Position=xy(inset,height-foot)
	self.foot.Size=xy(w,math.max(0,foot-2))
	self.extra=nil
	self.footer=if self.lostCall then "That call changed. Pick again."
		elseif page.bare or note and y+2<=self.sheet.Size.Y.Offset then ""
		else page.foot~="" and page.foot or U.key(ctx,"E   Select     Q   Back","A   Select     B   Back","")
	self.footerSize=Fit.singleLine(self.footer,math.min(17,keySize),U.typed,w)
	self.foot.TextSize=self.footerSize
	self.foot.Text=self.footer
	self.foot.TextColor3=ink.small
	if self.paper and paper then
		if note then
			local px=math.round((if small then 24 else 32)*zoom)
			local across=extent(page.scrawl,px,U.scrawl)+8
			self.paper:shout(1,page.scrawl,full-inset-across+(if small then 8 else -18),height-(if small then foot+px+6 else px+math.floor(foot*.4)),across,px+8,px,-6)
			-- On a narrow page there is no room for the second hand beside the type.
			local size=math.round((if small then 13 else 17)*zoom)
			local room=full*.44-inset
			if extent(page.second,size,U.scrawl)<=room then
				self.paper:shout(2,page.second,full*.56,titleTop+titleSize+(if small then 0 else 4),room,size+8,size,3)
			end
		elseif gutter>0 then
			local pen=math.round(23*zoom)
			self.paper:shout(1,page.scrawl,inset+W+10,head-6,gutter-8,Fit.height(page.scrawl,pen,U.scrawl,gutter-8)+4,pen,-7)
			-- The page is longer than the form. Somebody used the rest of it. Once it is
			-- full they went on under the first one.
			if vp.Y-Y-height<=95*K and page.calm~=nil then
				local px=math.round(17*zoom)
				local at=head-6+self.paper.notes[1].Size.Y.Offset+math.round(16*K)
				self.paper:shout(2,page.second,inset+W+14,at,gutter-18,Fit.height(page.second,px,U.scrawl,gutter-18)+4,px,-4)
			elseif vp.Y-Y-height>95*K then
				local px=Fit.singleLine(page.second,math.round(30*zoom),U.scrawl,full-2*inset)
				self.paper:shout(2,page.second,inset+6,height+14*K//1,full-2*inset,px+8,px,-3)
			end
		end
	end
	if self.index>math.max(1,#page.rows) then
		self.index=1
		self.sheet.CanvasPosition=Vector2.zero
	end
	-- A released ticket can move or remove the focused row. Do not
	-- fight the user's scroll when the same row stayed in place.
	local moved=topY and self.refs[self.index].tab.Position.Y.Offset~=topY
	set(self,self.index,if focus then moved or window~=self.sheet.Size else moved and self.index>1,true)
end
-- A crew member can call a load back while its carrier is reading
-- the radio. If a threat owns the footer, share the fixed title line.
function Book:signal(line,due)
	if line~=self.extra then
		self.extra=line
		self.foot.Text=line or self.footer
		self.foot.TextColor3=if line then (if self.face=="Paper" then PEN else U.flame) else INK[self.face].small
		self.foot.TextSize=if line then Fit.singleLine(line,self.footerSize,U.typed,self.foot.Size.X.Offset) else self.footerSize
	end
	if due==self.due then return end
	self.due=due
	local title=if due then self.heading.."   "..due else self.heading
	self.title.Text=title
	self.title.TextSize=if due then Fit.singleLine(title,self.typeSize,U.typed,self.title.Size.X.Offset) else self.typeSize
	self.title.TextColor3=if due then (if self.face=="Paper" then PEN else U.flame) else INK[self.face].head
end
function Book:open(name,id)
	local ctx=self.ctx
	local old=ctx.modal
	if old==name and name~=nil then return end
	signStop(self)
	self.index=1
	if (name=="Settings" or name=="Guide") and old~="Keyboard" and old~="Gamepad" then self.prior=old end
	self.pick=nil
	self.id=id
	self.pageNumber=(self.pageNumber or 0)+1
	self.pingOnly=false
	self.grid,self.first,self.turn,self.lostCall=nil,nil,nil,nil
	ctx.modal=name
	self.frame.Visible=name~=nil
	self.ground.Visible=false
	self.openedAt=os.clock()
	self.settled=name~="Result"
	self.waiting=nil
	self.title.MaxVisibleGraphemes=-1
	self.sheet.CanvasPosition=Vector2.zero
	self.nextAt=0
	if name then
		layout(self)
		if name=="Result" then self.waiting=self.openedAt+PRESS[self.won] end
		-- A job with a line through it is not where anybody starts reading.
		if ctx.state.night and self.rows[1] and self.rows[1].done then
			for i,row in self.rows do if not row.done then set(self,i) break end end
		end
		if name=="Panel" and ctx.routePower and not ctx.state.grid.pending then
			for i,row in self.rows do
				if row.room==ctx.routePower then set(self,i,true) break end
			end
		end
	end
end
function Book:back()
	local ctx=self.ctx
	local id,phase=ctx.modal,ctx.state.phase
	if id=="Keyboard" or id=="Gamepad" then self:open("Settings")
	elseif id=="Purchase" then self:open("Stores")
	elseif id=="Settings" or id=="Guide" then self:open(self.prior)
	elseif id=="Board" or id=="Route" then self:open("Card")
	elseif phase=="Lobby" then self:open("Lobby")
	elseif phase=="Active" and id~="Rejoin" and id~="Pause" then self:open(nil) end
end
-- Walk away from a lost shift. The title opens at once; the server may still
-- be holding the entry, and going down from here starts the next one.
function Book:leave()
	self.ctx.send("Return")
	self:open("Lobby")
end
-- The reason, then what it cost, then the way back in.
local function reveal(self)
	if self.settled then return end
	local since,won=os.clock()-self.openedAt,self.won
	local night=not won and self.ctx.state.night~=nil
	local t=since-(if night then SOON else WORDS[won])
	local length=utf8.len(self.heading) or #self.heading
	if self.ground.Visible and won then self.ground.BackgroundTransparency=1-math.clamp(since/1.4,0,1) end
	self.title.MaxVisibleGraphemes=if t<0 then 0 elseif t*32>length then -1 else math.floor(t*32)
	if t<(if night then WITH else .95) then self.copy.Visible,self.notes.Visible=false,false end
	if t<1.5 then self.docket.root.Visible=false end
	local open=since>=PRESS[won]
	if not open then for _,r in self.refs do r.tab.Visible=false end end
	if open and t>=1.5 then
		self.settled=true
		layout(self)
	end
end
-- The page comes up from below and is only as bright as whatever lights it.
local function hold(self)
	local ctx,paper=self.ctx,self.paper
	local now=os.clock()
	local age=math.clamp((now-self.openedAt)/.24,0,1)
	local low=if ctx.settings.reduced then 0 else math.floor((1-age)^3*ctx.gui.AbsoluteSize.Y*.45)
	if low~=self.lowered then
		self.lowered=low
		self.frame.Position=xy(self.home.X,self.home.Y+low)
	end
	local s,p=ctx.state,ctx.me
	local goal=1
	if s.phase=="Active" and not ctx.settings.contrast then
		if p.lamp then
			-- As bright as the torch is, and that is all of it until there is a fifth left.
			local charge=if ctx.rules.cellLeft then ctx.rules.cellLeft(p,ctx.now()) else 1
			goal=math.clamp(.4+charge*3,.4,1)
		else
			goal=if s.grid.wards[p.room] then .8 else 0
			-- An empty one is an ember, and one can still read by it.
			if not p.hide and ctx.rules.cellLeft and ctx.rules.cellLeft(p,ctx.now())<=0 then goal=math.max(goal,.4) end
		end
	end
	local glow=self.glow or goal
	glow+=(goal-glow)*math.min(1,(now-(self.glowAt or now))*9)
	self.glow,self.glowAt=glow,now
	paper:light(math.round(glow*24)/24)
	paper:window(self.sheet.CanvasPosition.Y,self.sheet.Size.Y.Offset)
end
-- Horizontal travel wraps within one visual row. When leaving the
-- block vertically, remember the column for an immediate reversal.
local function move(self,action,step)
	local i,first,n=self.index,self.first,self.columns
	local count=math.max(1,#self.rows)
	local adjacent=(i-1+step)%count+1
	if not first then return adjacent end
	local vertical=action=="Up" or action=="Down"
	if i<first or i>=first+6 then
		if vertical and self.turn and adjacent>=first and adjacent<first+6 then return self.turn end
		return adjacent
	end
	if not vertical then
		local x=(i-first)%n
		return i-x+(x+step)%n
	end
	local nextRow=i+step*n
	if nextRow<first then return (first-2)%count+1,i end
	if nextRow>=first+6 then return first+6,i end
	return nextRow
end
function Book:nav(action,down)
	if not down then if action=="Use" then signStop(self) end return end
	if action=="Cancel" or (action==self.ctx.modal and action~="Lobby") then self:back() return end
	if self.signing then return end
	if action=="Ready" and self.ctx.modal=="Lobby" then
		self:activate(self.index,true)
		return
	end
	if action=="Settings" then self:open("Settings") return end
	if action=="Radio" and not self.ctx.stale and self.ctx.modal=="Panel" and self.rows[self.index] and self.rows[self.index].room then
		self.ctx.send("Ping","Power",self.rows[self.index].room)
		self:open(nil)
		return
	end
	local prev=action=="Up" or action=="Left"
	if prev or action=="Down" or action=="Right" then
		if self.grid then set(self,Keys.move(self.index,action),true) return end
		local target,turn=move(self,action,if prev then -1 else 1)
		local sheet=self.sheet
		local at,h=sheet.CanvasPosition.Y,sheet.AbsoluteSize.Y
		local page=math.max(30,h-28)
		-- A whole page of notes can lie between two buttons.
		local read=#self.rows<=1
		if not read and (action=="Up" or action=="Down") then
			local tab=self.refs[target].tab
			local top=tab.Position.Y.Offset
			read=if prev then at>0 and (self.index==1 or top<at-page)
				else top+tab.Size.Y.Offset>at+h+page
		end
		if read then
			local extent=math.max(0,sheet.AbsoluteCanvasSize.Y-h)
			local nextY=if prev and at<=0 then extent elseif not prev and at>=extent then 0
				else math.clamp(at+(if prev then -page else page),0,extent)
			sheet.CanvasPosition=Vector2.new(0,nextY)
			return
		end
		set(self,target,true)
		self.turn=turn
	elseif action=="Use" then
		if self.lostCall then set(self,self.index,true) return end
		self:activate(self.index,true)
	end
end
function Book:step()
	local ctx=self.ctx
	local phase,p=ctx.state.phase,ctx.me
	local paused=not not ctx.state.paused
	if self.phase~=phase or self.rejoin~=p.rejoining or self.paused~=paused or self.practice~=p.practice then
		self.practice=p.practice
		self.phase,self.rejoin,self.paused=phase,p.rejoining,paused
		self:open(if p.practice and phase=="Lobby" then nil elseif phase=="Lobby" or phase=="Recovery" then phase elseif phase~="Active" then "Result"
			elseif p.rejoining then "Rejoin" elseif paused then "Pause" else nil)
	end
	if ctx.modal then
		local vote=phase=="Active" and ctx.state.grid and ctx.state.grid.vote
		local ends=vote and vote.expires
		local viewport=ctx.gui.AbsoluteSize
		if os.clock()>=self.nextAt or self.lastVote~=ends or viewport~=self.viewport then
			self.lastVote,self.viewport=ends,viewport
			layout(self)
			self.nextAt=os.clock()+.18
		end
		reveal(self)
		if self.paper and self.face=="Paper" then hold(self) end
		local h=p.hold
		local show=h and h.id=="Sign"
		self.band.Visible=show==true
		if show then
			self.band.BackgroundColor3=if self.face=="Paper" then U.wound else U.paper
			self.band.Position=xy(0,self.frame.Size.Y.Offset-2)
			self.band.Size=UDim2.new(math.clamp((ctx.now()-h.start)/2,0,1),0,0,2)
		end
	end
end
return Book
