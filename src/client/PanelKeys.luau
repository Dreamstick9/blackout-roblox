-- Screen side of the porcelain 01–09 keypad. Nine glazed caps sunk in painted
-- steel, seen by whatever light there is: the cap under the hand is bright,
-- the rest are in shade. Book keeps the original buttons, focus, scroll,
-- bindings and callbacks for every action.
local U=require(script.Parent.Stock)
local Text=game:GetService("TextService")
local Keys={}
local xy=UDim2.fromOffset
local GAP=8
local RGB=Color3.fromRGB
local GLAZE,SHADE,CHARGED=RGB(233,227,207),RGB(143,138,123),RGB(158,166,141)
local STAMP,FAINT=RGB(17,19,17),RGB(66,63,55)
local FEED,CALL=RGB(18,58,33),RGB(112,26,18)
local GLOW,EMBER,DEAD=RGB(120,205,146),RGB(196,62,44),RGB(52,54,49)
local STEEL,PIT,ZINC=RGB(43,51,48),RGB(11,13,12),RGB(112,117,108)
local LIP=3
local short={"Store","Lab","Gen.","Cafe","Hall","Maint.","Med.","Sec.","Bay"}

-- Cuts in a 16-unit stencil. In floor order, drawer, flask, paired fuses,
-- air vane, junction, spanner, wash station, case, freight lift.
local sockets={
	{{1,1,14,2},{1,3,2,10},{13,3,2,10},{1,13,14,2},{3,7,10,2},{6,4,4,2},{6,10,4,2}},
	{{4,1,8,2},{5,3,2,4},{9,3,2,4},{3,5,2,10,30},{11,5,2,10,-30},{1,13,14,2},{4,10,8,2}},
	{{1,1,6,3},{9,1,6,3},{3,4,2,8},{11,4,2,8},{1,12,6,3},{9,12,6,3}},
	{{1,1,2,14},{13,1,2,14},{3,7,10,2,-33},{3,12,10,2},{6,2,4,2}},
	{{6,1,4,4},{7,5,2,7},{2,7,12,2},{1,9,3,4},{12,9,3,4},{6,11,4,4}},
	{{8,1,4,2},{8,2,3,5},{10,5,5,3},{13,4,2,3},{5,4,3,11,45},{1,11,4,4}},
	{{1,8,14,2},{3,10,10,3},{7,13,2,3},{3,2,2,5},{3,1,7,2},{8,2,2,3}},
	{{5,1,6,2},{5,3,2,2},{9,3,2,2},{1,5,14,2},{1,7,2,6},{13,7,2,6},{1,13,14,2},{3,9,10,2}},
	{{1,5,2,10},{13,5,2,10},{3,13,10,2},{7,2,2,9},{3,3,6,2,-45},{7,3,6,2,45}},
}
local person={{5,1,6,6},{2,9,12,4},{4,13,8,3}}

local function stencil(root,name,cuts)
	local f=U.box(root,name,nil,0,0,16,16)
	for _,c in cuts do
		local cut=U.box(f,"Cut",U.ash,0,0,0,0)
		cut.Position=UDim2.fromScale(c[1]/16,c[2]/16)
		cut.Size=UDim2.fromScale(c[3]/16,c[4]/16)
		if c[5] then cut.Rotation=c[5] end
	end
	return f
end

local function prepare(book,make,i,x,y,w,h)
	local r=book.refs[i] or make(book,i)
	if r.tab.Parent~=book.sheet then r.tab.Parent=book.sheet end
	r.tab.Position,r.tab.Size=xy(x,y),xy(w,h)
	r.tab.Visible=true
	r.indicator.Visible,r.rule.Visible=false,false
	local p=r.keys
	if not p then
		p={}
		if i<=9 then
			local function slab(name,color,corner)
				local f=U.box(r.tab,name,color,0,0,0,0)
				local round=Instance.new("UICorner")
				round.CornerRadius=UDim.new(0,corner)
				round.Parent=f
				return f
			end
			local function shade(f,turn,colors,alphas)
				local g=Instance.new("UIGradient")
				g.Rotation=turn
				if colors then g.Color=colors end
				if alphas then g.Transparency=alphas end
				g.Parent=f
			end
			-- The hole in the plate, the side of the cap, then its glazed top.
			p.pit=slab("Recess",PIT,6)
			p.skirt=slab("Skirt",STAMP,4)
			p.face=slab("Keycap",SHADE,4)
			p.pit.Position,p.pit.Size=xy(-2,-2),UDim2.new(1,4,1,5)
			p.skirt.Size,p.face.Size=UDim2.fromScale(1,1),UDim2.new(1,0,1,-LIP)
			p.pit.ZIndex,p.skirt.ZIndex,p.face.ZIndex=-1,0,0
			local key,fade=ColorSequenceKeypoint.new,NumberSequenceKeypoint.new
			shade(p.face,90,ColorSequence.new({key(0,RGB(255,255,255)),key(.7,RGB(236,233,224)),key(1,RGB(188,181,164))}))
			-- Years of the same thumbs. The middle of each cap is worn clean.
			local grease=U.box(p.face,"Grease",RGB(52,40,24),0,0,0,0)
			grease.Size=UDim2.fromScale(1,1)
			grease.ZIndex=0
			local round=Instance.new("UICorner")
			round.CornerRadius=UDim.new(0,4)
			round.Parent=grease
			shade(grease,(i*37)%50-25,nil,NumberSequence.new({fade(0,.56),fade(.17+.02*(i%3),.93),fade(.5,1),fade(.8,.95),fade(1,.66)}))
			-- The lens over each number. Lit is powered.
			p.lens=U.box(p.face,"Lens",DEAD,0,0,0,2)
			p.socket=stencil(p.face,"Socket",sockets[i])
			p.crew=stencil(p.face,"Crew",person)
			p.count=U.type(p.face,"Count",U.glyph,14,STAMP,0,0,0,0,true)
			p.sleeve=U.type(p.face,"Caller",U.body,14,GLAZE,0,0,0,0,true)
			p.sleeve.BackgroundTransparency=0
			p.name=U.type(p.face,"CallerName",U.body,14,STAMP,0,0,0,0)
			p.name.TextXAlignment=Enum.TextXAlignment.Right
			p.socketInk,p.crewInk=p.socket:GetChildren(),p.crew:GetChildren()
		end
		r.keys=p
	end
	p.active,p.ask,p.book=true,book.pingOnly,book
	if p.face then p.face.Visible,p.skirt.Visible,p.pit.Visible=true,true,true end
	return r,p
end

local function width(str,size,font)
	return math.ceil(Text:GetTextSize(str,size,font,Vector2.new(4096,512)).X)+4
end

local function write(t,str,font,size,x,y,w,h)
	t.Visible=true
	t.Font,t.TextSize,t.Text=font,size,str
	t.TextWrapped,t.TextTruncate=false,Enum.TextTruncate.None
	t.Position,t.Size=xy(x,y),xy(w,h)
end

local function stamp(f,x,y,size)
	f.Position,f.Size=xy(x,y),xy(size,size)
end

local function state(g,code,now)
	-- caller changes when a throw starts, before primary changes. Never
	-- put the new caller's name on the old feed during that warning.
	if g.primary==code then return "LIVE",FEED,if not g.pending then g.caller else nil,GLOW end
	local nextRoom=g.pending and g.pending.room==code
	local caller=if nextRoom then g.pending.slot else nil
	if g.machines[code] then return "SPLIT",FEED,caller,GLOW end
	if g.wards[code] then return "WARD",FEED,caller,GLOW end
	if nextRoom then return "NEXT",CALL,caller,EMBER end
	if g.vote and g.vote.room==code then return "VOTE",CALL,nil,EMBER end
	if g.pin and g.pin.room==code and g.pin.expires>now then return "PIN",CALL,nil,EMBER end
	return "OFF",FAINT,nil,DEAD
end

local function room(book,make,i,x,y,w,h,meta,num,body,stack)
	local r,p=prepare(book,make,i,x,y,w,h)
	local ctx=book.ctx
	local code="L0"..i
	local crew=ctx.state.crew
	local status,tint,slot,lens=state(ctx.state.grid,code,ctx.now())
	p.lens.BackgroundColor3=lens
	p.lens.Position,p.lens.Size=xy(6,3),xy(w-12,2)
	local mark=slot and ctx.rules.Marks[slot]
	local caller=mark and crew[tostring(slot)]
	local n=0
	for _,mate in crew do
		if mate.connected and mate.room==code then n+=1 end
	end
	p.tint,p.live,p.here=tint,status=="LIVE",n>0
	local pad=if w<160 then 7 else 10
	h-=LIP
	local cap,line=num+4,body+5
	local gap=math.max(0,(h-cap-line-(if stack then cap else 0))//4)
	local top=(h-cap-line-gap-(if stack then cap else 0))//2
	local bottom=top+cap+gap
	local sz=meta+3
	stamp(p.socket,pad,top+(cap-sz)//2,sz)
	local codeX=pad+sz+5
	local codeW=width(code,num,U.glyph)
	write(r.line,code,U.glyph,num,codeX,top,codeW,cap)

	local right=w-pad
	local number=width("4",meta+1,U.glyph)
	local countY=if stack then top else bottom
	local countH=if stack then cap else line
	local personX=right-number-2-sz
	stamp(p.crew,personX,countY+(countH-sz)//2,sz)
	write(p.count,tostring(n),U.glyph,meta+1,right-number,countY,number,countH)
	local nameW=(if stack then right else personX-4)-pad
	local name=ctx.rules.Rooms[code]
	if width(name,body,U.typed)>nameW then name=short[i] end
	write(r.label,name,U.typed,body,pad,bottom,nameW,line)

	local first=if stack then pad else codeX+codeW+4
	local rowY=if stack then bottom+line else top
	local statusW=width(status,meta,U.glyph)
	p.sleeve.Visible,p.name.Visible=mark~=nil,false
	if mark then
		local side=math.min(meta+5,cap)
		write(p.sleeve,mark,U.body,meta,right-side,rowY+(cap-side)//2,side,side)
		right-=side+4
		if caller and caller.name~="" then
			local nameWidth=width(caller.name,meta,U.body)
			if first+statusW+6+nameWidth<=right then
				write(p.name,caller.name,U.body,meta,right-nameWidth,rowY,nameWidth,cap)
				right-=nameWidth+6
			end
		end
	end
	r.value.TextXAlignment=Enum.TextXAlignment.Right
	write(r.value,status,U.glyph,meta,right-statusW,rowY,statusW,cap)
end

local function toggle(book,make,y,w,h,meta,body)
	local r,p=prepare(book,make,10,0,y,w,h)
	local title="Request only"
	local explanation=if p.ask then "Keys call the crew" else "Keys move the power"
	local titleW=width(title,body,U.typed)
	local flag=width("OFF",meta,U.glyph)
	local left=14+titleW+14
	local rest=w-left-flag-30
	if width(explanation,body,U.typed)>rest then explanation=if p.ask then "Call crew" else "Move power" end
	write(r.label,title,U.typed,body,14,0,titleW,h)
	r.value.TextXAlignment=Enum.TextXAlignment.Left
	write(r.value,if p.ask then "ON" else "OFF",U.glyph,meta,left,0,flag,h)
	r.line.TextXAlignment=Enum.TextXAlignment.Right
	write(r.line,explanation,U.typed,body,w-rest-14,0,rest,h)
end

-- The five bars under the caps on the real board. They fill while the feed
-- is moving and burn down one a second while the panel refuses the next call.
local function screw(plate,i,at,size)
	local head=U.box(plate,"Screw"..i,ZINC,0,0,size,size)
	head.AnchorPoint=Vector2.new(.5,.5)
	head.Position=at
	head.Rotation=i*53
	local round=Instance.new("UICorner")
	round.CornerRadius=UDim.new(1,0)
	round.Parent=head
	local slot=U.box(head,"Slot",PIT,0,0,0,0)
	slot.Position,slot.Size=UDim2.new(0,0,.5,-1),UDim2.new(1,0,0,1)
end
local function bars(book,y,w,small,g,now)
	local list=book.wait
	if not list then
		list={plate=U.box(book.sheet,"Housing",STEEL,0,0,0,0)}
		list.plate.ZIndex=0
		local edge=UDim.new(0,3)
		local round=Instance.new("UICorner")
		round.CornerRadius=edge
		round.Parent=list.plate
		local paint=Instance.new("UIGradient")
		paint.Rotation=90
		paint.Color=ColorSequence.new(RGB(255,255,255),RGB(168,172,166))
		paint.Parent=list.plate
		for i,at in {UDim2.fromOffset(6,6),UDim2.new(1,-6,0,6),UDim2.new(0,6,1,-6),UDim2.new(1,-6,1,-6)} do screw(list.plate,i,at,7) end
		for i=1,5 do list[i]=U.box(book.sheet,"Wait"..i,DEAD,0,0,0,4) end
		book.wait=list
	end
	list.plate.Position,list.plate.Size=xy(0,0),xy(w,y+(if small then 9 else 15))
	list.plate.Visible=true
	local left=if g.pending then 0 else math.ceil(g.coolUntil-now)
	local filled=if g.pending then math.clamp(math.ceil((3-(g.pending.at-now))/3*5),1,5) else math.clamp(left,0,5)
	local each=math.min(44,(w-60)//5)
	local start=(w-5*each-4*6)//2
	for i=1,5 do
		local bar=list[i]
		bar.Visible=true
		bar.Position,bar.Size=xy(start+(i-1)*(each+6),y+(if small then 4 else 6)),xy(each,if small then 3 else 4)
		bar.BackgroundColor3=if i>filled then DEAD elseif g.pending then GLOW else EMBER
	end
	return left>0
end

-- A board on the wall does not shrink because the display is sharp.
local function grown(vp)
	return if vp.Y<475 then 1 else math.clamp(vp.Y/800,1,1.35)
end
function Keys.width(vp,scale)
	if vp.X<510 then return nil end
	local desired=math.round((if vp.Y<475 then 526 else 554)*grown(vp))+math.round(272*(scale-1))
	-- The alert plates move into a separate side lane at 850.
	return math.min(desired,if vp.X>=850 then math.floor(vp.X*.60) else vp.X-24)
end

function Keys.layout(book,make,y,w)
	local ctx=book.ctx
	local vp,scale=ctx.gui.AbsoluteSize,ctx.settings.scale
	local small=vp.Y<475
	local slim=w<500
	local k=grown(vp)
	-- Number, name, then what it is doing. The number is what is painted on
	-- the cap in the room, so it is the largest mark here too.
	local meta=math.round((if small then 13 else 14)*scale*k)
	local num=math.round((if small then 16 elseif slim then 14 else 21)*scale*k)
	local body=math.round((if small then 16 else 17)*scale*k)
	local rim=if small or slim then 4 else 12
	local inner=w-2*rim
	local col=(inner-2*GAP)//3
	local pad=if col<160 then 7 else 10
	local stack=col<2*pad+meta+3+5+width("L09",num,U.glyph)+4+width("SPLIT",meta,U.glyph)+meta+9
	local base=if small then math.clamp((vp.Y-226)//3,48,62) else math.clamp((vp.Y-331)//3,56,74*k)
	local high=math.max(math.round(base*scale),num+body+12+LIP+(if stack then num+4 else 0))
	-- Book sizes the paper from what this returns, so start flush with it.
	y=rim
	for i=1,9 do
		local x=(i-1)%3*(col+GAP)
		local top=y+(i-1)//3*(high+GAP)
		room(book,make,i,rim+x,top,if i%3==0 then inner-x else col,high,meta,num,body,stack)
	end
	y+=3*(high+GAP)-GAP
	local locked=bars(book,y,w,small,ctx.state.grid,ctx.now())
	for i=1,9 do book.refs[i].keys.locked=locked end
	y+=if small then 11 else 21
	local modeH=math.max(48,math.round(44*scale*math.min(k,1.15)))
	toggle(book,make,y,w,modeH,meta,body)
	return y+modeH
end

function Keys.paint(r,on)
	local p=r.keys
	if not p or not p.active then return false end
	if not p.face then
		r.tab.BackgroundColor3=if on then (if p.ask then U.verde else U.bronze) elseif p.ask then U.black:Lerp(U.verde,.2) else U.well
		local ink=if on then U.ink else U.quiet
		r.label.TextColor3,r.value.TextColor3=ink,ink
		r.line.TextColor3=if on then U.ink else U.ash
		return true
	end
	local cap=if on then GLAZE elseif p.live then CHARGED else SHADE
	-- A refused panel goes flat. Only what is already powered still shows.
	if p.locked and not on and not p.live then cap=SHADE:Lerp(STEEL,.35) end
	p.face.BackgroundColor3,r.tab.BackgroundColor3=cap,PIT
	p.skirt.BackgroundColor3=cap:Lerp(PIT,.62)
	r.label.TextColor3,r.line.TextColor3,r.value.TextColor3=STAMP,STAMP,p.tint
	local crew=if p.here then STAMP else FAINT
	p.count.TextColor3=crew
	for _,part in p.crewInk do part.BackgroundColor3=crew end
	for _,part in p.socketInk do part.BackgroundColor3=p.tint end
	p.sleeve.BackgroundColor3=p.tint
	return true
end

-- The housing belongs to the panel page alone.
local function stow(book)
	local list=book.wait
	if not list or not list.plate.Visible then return end
	list.plate.Visible=false
	for i=1,5 do list[i].Visible=false end
end

function Keys.clear(r)
	local p=r.keys
	if not p or not p.active then return end
	p.active=false
	if p.face then p.face.Visible,p.skirt.Visible,p.pit.Visible=false,false,false end
	stow(p.book)
	r.line.Font,r.line.TextXAlignment=U.body,Enum.TextXAlignment.Left
end
function Keys.move(index,action)
	if index==10 then return if action=="Down" or action=="Right" then 1 else 9 end
	if action=="Up" then return if index<=3 then 10 else index-3 end
	if action=="Down" then return if index>=7 then 10 else index+3 end
	if action=="Left" then return if index%3==1 then index+2 else index-1 end
	if action=="Right" then return if index%3==0 then index-2 else index+1 end
	return index
end

return Keys
