-- Words under the thumbs. No plates: each is bare type over a full 48 px
-- target, and one that would do nothing right now is not there at all.
-- One thumb is enough for any piece of work. It holds the word, or taps it where
-- tapping is what they have chosen, and it can roll away from there and look round
-- without letting go. The other one has Run, which hurries for as long as there is a
-- hand on something and says so, and the breath.
local U=require(script.Parent.Stock)
local Touch={}
Touch.__index=Touch
local minimum=.05
local PRINT=46
-- Mashing with a shaking thumb wants the middle of the screen, not a word.
local BRAWL=Vector2.new(260,150)
-- What takes less than this begins with a tap and finishes by itself. And once the eye
-- has gone off a thing the word for it stays under the thumb a moment longer, because a
-- press there still counts. Controls has the same two numbers.
local SHORT,FLICKER=.5,.3
-- A thumb that has rolled this far is looking round. Somebody in a fright jabs at a word
-- and slides on it, and that is still a tap.
local ROLL,JAB,SLIDE=8,.2,24
local FUSE={Triangle=true,Square=true}
local rows={
	{"Card","Journal",70},{"Light","Light",52},{"Radio","Radio",62},
	{"Sprint","Run"},{"Crouch","Low"},{"Breath","Breath",70},{"Action","Shove",78},{"Use","Use",78},
	{"Drop","Drop",60},{"Cancel","Stop",60},{"Drag","Drag",60},{"Vault","Vault",60},
	{"Slot1","1",90},{"Slot2","2",90},{"Accept","Allow",85},
}
local pocket={Triangle="fuse ▲",Square="fuse ■",Wedge="wedge",Decoy="decoy",Battery="cell",Adrenaline="syringe"}
local function fighting(who)
	return who.life=="Grabbed" and (who.struggle or 0)>0
end
-- That is done, and the hand is only still on it.
local function over(ctx)
	local view=ctx.haulView
	return view~=nil and view.over~=nil and view:over()
end
-- If the run key would do anything to what is in the hand, and whether it is down.
local function hurries(ctx)
	local view=ctx.haulView
	if not view or not view.hurries then return false,false end
	return view:hurries()
end
-- The hand works by itself, and a tap is what stops it.
local function letting(ctx)
	local hand=ctx.input.held
	return hand~=nil and hand.haul==true and hand.latch==true and hand.key=="Use" and not over(ctx)
end
-- It is over before anybody has lifted their thumb. Nothing comes or goes on the glass for that.
local function quick(hold)
	return not hold.haul and (hold.finish or math.huge)-(hold.start or 0)<SHORT
end
-- What has to be held, and what is only tapped. A wheel with numbers on goes by one a tap.
local function long(f)
	if f.kind~="Haul" then return (f.hold or 0)>=SHORT end
	local part=f.part
	return not (part and part.Parent and part.GetAttribute and part:GetAttribute("Detents")~=nil)
end
-- Use the same hands as Controls:press. A second contact can start
-- before the next layout pass, so also guard the actual down edge.
local function available(ctx,id)
	local who,hand,aim=ctx.me,ctx.input.held,ctx.input.charge
	if fighting(who) then return id=="Use" end
	if id=="Card" or id=="Radio" then return true end
	-- The way out comes up where the way in was. Not until they have stopped hitting it.
	if id=="Breath" and ctx.climb and ctx.climb.on then return false end
	if who.hide then return id=="Breath" or id=="Use" and os.clock()-(ctx.input.shutAt or -math.huge)>=(ctx.input.Shut or 0) end
	if id=="Light" then return true end
	-- In the lift even Drop throws the band.
	if id=="Drop" and who.hand=="Band" and ctx.climb and ctx.climb.on then return false end
	if id=="Cancel" then return true end
	if id=="Breath" then return who.life=="Up" end
	if hand and not hand.auto and not (hand.haul and over(ctx)) then
		return hand.key==id or hand.haul==true and (id=="Crouch" or id=="Sprint" and (hurries(ctx))==true)
	end
	if who.drag then return id=="Drag" end
	local f=ctx.focus
	if id=="Use" and f then
		if who.hand and ctx.rules.needsFreeHands(f.kind,f.life,f.key,who.hand) then return false end
		if f.kind=="Haul" and (f.label:match("^Empty ") or f.label:match("^Wrong ")) then return false end
		if f.kind=="Panel" and f.cap then
			local g=ctx.state.grid
			if who.hand or g.primary==f.room or g.pending or g.vote or ctx.now()<g.coolUntil then return false end
		end
	end
	if id=="Action" and ctx.climb and ctx.climb.on and not who.hand and who.selected==0 then return false end
	-- An empty trigger takes the grip too, and so does one with a fuse in it. It cannot shove here.
	if id=="Action" and f and f.kind=="Haul" and (who.selected==0 or FUSE[who.belt[who.selected]]) and not who.hand and not aim then return false end
	if who.hold and not who.hold.haul and not quick(who.hold) then return false end
	if aim then return aim.key==id or id=="Sprint" or id=="Crouch" end
	return true
end
function Touch.new(ctx)
	local self=setmetatable({ctx=ctx,tabs={},prints={},tones={},presses={},revision=0},Touch)
	local group=U.box(ctx.gui,"FieldControls",nil,0,0,0,0)
	group.Size=UDim2.fromScale(1,1)
	group.Visible=false
	self.frame=group
	for _,entry in rows do
		local action,label,w=table.unpack(entry)
		-- The mark a thumb leaves on glass. Only there while it is pressing.
		local smudge=U.box(group,action.."Print",U.quiet,0,0,PRINT,PRINT)
		smudge.BackgroundTransparency=.84
		smudge.Visible,smudge.ZIndex=false,0
		local round=Instance.new("UICorner")
		round.CornerRadius=UDim.new(1,0)
		round.Parent=smudge
		self.prints[action]=smudge
		local tab=U.type(group,action,U.typed,16,U.quiet,0,0,w or 52,48,true,true)
		tab.Text=label
		tab.TextStrokeColor3=Color3.new()
		tab.Visible=false
		-- A tap may begin and end between layout passes. Acknowledge the
		-- local contact immediately, leaving labels and outcomes to state.
		local token
		U.edge(tab,function(contact)
			if not group.Visible or not tab.Visible or ctx.modal or ctx.input.down[action] or ctx.stale then return end
			if ctx.state.phase=="Active" and not available(ctx,action) then return end
			if action=="Use" and letting(ctx) then
				-- The word that lets go is right where the thumb already is. If it rolls
				-- from there it is looking round, and only a tap lets go.
				self.rolling={contact=contact,from=contact.Position,at=os.clock(),far=0}
				if ctx.haulView.look then ctx.haulView:look(contact) end
				smudge.Visible=true
				return
			end
			ctx.input:press(action,contact)
			token=ctx.input.down[action]
			if not token or ctx.modal or ctx.stale then return end
			if not token.key and not fighting(ctx.me) then return end
			self.presses[action]={edge=token,label=tab.Text,untilAt=os.clock()+minimum,
				phase=ctx.state.phase,epoch=ctx.state.epoch,session=ctx.me.session}
			smudge.Visible=true
		end,function(cancelled)
			local rolling=if action=="Use" then self.rolling else nil
			if rolling then
				self:roll()
				self.rolling=nil
				smudge.Visible=false
				local tap=rolling.far<ROLL or rolling.far<SLIDE and os.clock()-rolling.at<JAB
				if tap and not cancelled and letting(ctx) then
					ctx.input:press(action,rolling.contact)
					ctx.input:release(action)
				end
				return
			end
			-- Interrupting a contact must not release its replacement.
			if token and ctx.input.down[action]==token then
				ctx.input:release(action,cancelled)
				local mark=self.presses[action]
				if mark and mark.edge==token then mark.released=true end
			end
			token=nil
		end)
		self.tabs[action]=tab
	end
	return self
end
-- Out and back again is looking round as well.
function Touch:roll()
	local rolling=self.rolling
	if not rolling then return end
	local at,from=rolling.contact.Position,rolling.from
	rolling.far=math.max(rolling.far,math.sqrt((at.X-from.X)^2+(at.Y-from.Y)^2))
end
local function layout(self)
	local ctx=self.ctx
	local practice=ctx.state.phase=="Lobby" and ctx.me.practice
	local active=ctx.mode()=="Touch" and not ctx.modal and not ctx.stale and not (ctx.reading and ctx.me.life=="Up") and (practice==true
		or ctx.state.phase=="Active" and not ctx.state.paused and ctx.me.connected and not ctx.me.rejoining)
	self.frame.Visible=active
	if not active then self.offered=nil self.tabs.Use.Text="Use" return end
	local size=ctx.gui.AbsoluteSize
	local w,h=size.X,size.Y
	local p,f=ctx.me,ctx.focus
	local selected=p.belt[p.selected]
	if selected=="" then selected=nil end
	local held=selected or p.hand
	local up=p.life=="Up"
	local left=ctx.settings.lefty
	local portrait=h>w and w<520
	local compact=w<510 and not portrait
	local margin=if w<520 then 6 else 12
	-- Six cells share the top strip, with five 8 px gaps and extra width for Breath.
	local across=not practice and not portrait and w>=360 and h<264+margin
	local inset=across and w>=520 and h<219
	local tightRow=across and w<470
	self.across=across
	local small=across and w<453
	self.small=small
	local cell=if small then math.min(60,(w-72)//6) else 60
	for _,id in {"Drop","Drag","Cancel","Vault"} do
		self.tabs[id].Size=UDim2.fromOffset(cell,48)
	end
	self.tabs.Card.Size=UDim2.fromOffset(if small then cell else 70,48)
	self.tabs.Breath.Size=UDim2.fromOffset(if small then cell+10 else 70,48)
	for _,id in {"Sprint","Crouch","Light"} do
		self.tabs[id].Size=UDim2.fromOffset(if small then 48 else 52,48)
	end
	-- `lit` is a thing that is on: the lamp, the crouch, the picked pocket.
	local function tab(id,x,y,enabled,label,fixed,lit)
		local b=self.tabs[id]
		local prior,at=b.Visible,b.Position
		b.Visible=enabled==true and (practice==true or available(ctx,id))
		if label then b.Text=label end
		if b.Visible~=prior then self.revision+=1 end
		if not b.Visible then return end
		local screenX=if left and not fixed then w-x-b.Size.X.Offset else x
		-- At 216 px the warning band and two rows need more height than
		-- the space above the movement disk. Start the lower row beside it.
		if inset and y==margin+56 and screenX<113 then screenX+=113-margin end
		b.Position=UDim2.fromOffset(screenX,y)
		if at~=b.Position then
			self.revision+=1
			self.prints[id].Position=b.Position+UDim2.fromOffset((b.Size.X.Offset-PRINT)//2,(b.Size.Y.Offset-PRINT)//2)
		end
		local pixels=math.min(if inset or small then 15 elseif compact and w<400 or tightRow then 17 else 19,math.round(15*ctx.settings.scale))
		-- The longest word there is, in the narrowest cell there is.
		if id=="Card" and small then pixels=math.min(pixels,12) end
		if b.TextSize~=pixels and not (id=="Use" and self.brawl) then b.TextSize=pixels end
		local tone=if ctx.settings.contrast then 0 elseif lit==false then .5 else .16
		if self.tones[id]~=tone then
			self.tones[id]=tone
			b.TextTransparency,b.TextStrokeTransparency=tone,if tone==0 then 0 else .62+tone*.5
		end
	end
	if practice then
		if not self.bay then
			for _,button in self.tabs do button.Visible=false end
			self.bay=true
			self.revision+=1
		end
		-- Leave a row for the tin even on a short screen. Return is wider than Drop.
		local tin=math.max(h-151,margin+56)
		local leave=math.min(54,tin-56)
		local beside=left and tin+48>h-103
		local grip=if beside then w-191 else w-94
		local stop=if beside then w-269 else w-172
		local stopY=if beside then leave else tin
		self.tabs.Accept.Size=UDim2.fromOffset(85,48)
		self.tabs.Drop.Size=UDim2.fromOffset(70,48)
		tab("Card",w-94,leave,true,"Leave")
		tab("Accept",if h<319 then w-187 else w-97,if h<319 then leave else 112,true,"Ready")
		tab("Radio",w-81,h-59,true,"Radio",true)
		tab("Use",grip,tin,not p.practiceTin and f and f.usable and not ctx.stale,"Use")
		tab("Action",grip,tin,p.practiceTin,"Throw")
		tab("Cancel",stop,stopY,ctx.preview~=nil,"Stop")
		tab("Drop",stop,stopY,p.practiceTin and not ctx.preview,"Return")
		return
	elseif self.bay then
		self.bay=nil
		self.tabs.Card.Text="Journal"
		self.tabs.Drop.Text="Drop"
	end
	-- Roblox owns the movement disk in the lower-left. Exchange the two
	-- hand positions without mirroring auxiliary keys over that disk.
	local narrow=portrait and w<308
	local short=portrait and h<560
	local brief=not portrait and (w<568 or h<320)
	local rack=compact and w<453
	local edge=if narrow then 8 else 12
	local beltY=if short then h-110 elseif portrait then h-117 else h-60
	local runY=if short then h-166 elseif portrait then h-174 elseif brief then h-151 else h-184
	local actionY=if portrait then runY elseif left or brief then h-151 elseif compact then h-126 else h-122
	local extraY=actionY-(if short then 56 else 57)
	-- Drop crosses the central sight only on the shortest row of screens.
	if compact and w<420 then extraY=math.min(extraY,h//2-51) end
	local top=if short then 46 else math.min(54,h-264,extraY-56)
	-- When four rows no longer fit, share the upper row with Drop and Drag.
	if across then
		edge=margin
		if inset then
			runY,actionY=margin+56,margin+56
		end
		top=math.min(margin,runY-56)
		extraY=top
	end
	-- Leave 368 pixels for Journal, Breath, three 60px targets and five gaps.
	local voteWidth=if small then cell elseif across then math.min(85,w-2*edge-368) else 85
	self.tabs.Accept.Size=UDim2.fromOffset(voteWidth,48)
	local bottom=if short then h-54 else h-60
	local struggle=fighting(p)
	local solo=true
	for _,mate in ctx.state.crew do if mate.connected and mate.slot~=p.slot then solo=false break end end
	local channel=ctx.input.held
	-- What is over by itself in a moment, and what is done, keep no thumb busy.
	if channel and (channel.auto or channel.haul and over(ctx)) then channel=nil end
	local working=channel~=nil and channel.haul==true
	local gripping=channel~=nil and channel.key=="Use"
	local usable=gripping or f~=nil and not f.actionOnly and not f.idle
	if not gripping and f and f.part and not f.part.Parent then usable=false end
	-- What it says under the thumb does not change because the hand has closed.
	local word=if gripping and channel.latch then "Release" elseif ctx.settings.latch then "Use"
		elseif gripping then (if not working or long(channel) then "Hold" else "Use")
		elseif f and long(f) then "Hold" else "Use"
	if ctx.input.held then self.offered=nil
	elseif f then
		self.offered=if usable and available(ctx,"Use") then {word=word,at=os.clock(),focus=f} else nil
	elseif self.offered then
		local last=self.offered
		if os.clock()-last.at<=FLICKER and ctx.input:canRemember(last.focus) then
			usable,word=true,last.word
		else self.offered=nil end
	end
	if self.brawl~=struggle then
		self.brawl,self.swell=struggle,nil
		local use=self.tabs.Use
		use.Size=if struggle then UDim2.fromOffset(math.min(BRAWL.X,w-24),math.min(BRAWL.Y,h//2-12)) else UDim2.fromOffset(78,48)
		if not struggle then use.TextSize,use.TextTransparency,self.tones.Use=15,.16,nil end
	end
	local gripWidth=if inset then 60 elseif small then 65 elseif tightRow then 69 elseif rack and w<400 then 72 else 78
	if not struggle then self.tabs.Use.Size=UDim2.fromOffset(gripWidth,48) end
	self.tabs.Action.Size=UDim2.fromOffset(gripWidth,48)
	if struggle then
		local use=self.tabs.Use
		tab("Use",(w-use.Size.X.Offset)//2,math.floor(h*.7-use.Size.Y.Offset*.5),true,"Fight",true)
	elseif p.life=="Down" then
		-- A fist is all that is left, and it is only any use to the others.
		tab("Use",w-164-edge,actionY,not solo,"Bang")
	else tab("Use",w-2*gripWidth-8-edge,actionY,p.hide~=nil or up and not p.drag and usable,if p.hide then "Out" else word) end
	tab("Card",if across then edge else w-82,top,true)
	-- With nobody on the channel the handset only reaches Dispatch.
	local tight=rack and w<392
	tab("Radio",if tight then w-68 elseif narrow then w-72 else w-82,bottom,not solo or up,if solo then "Ask" else "Radio",true)
	local besideBreath=rack and w<400
	-- A held grip frees the Drop cell and expands the sight into Light.
	local liftLight=small and w<370 and (p.hold or ctx.localHold)
	tab("Light",if liftLight then w-edge-3*cell-16 elseif small then edge+112 elseif narrow then w-67 elseif besideBreath then edge+78 elseif rack then 132 else w-144,
		if liftLight then top elseif small then runY elseif narrow then beltY elseif besideBreath then runY-56 elseif rack then runY else bottom,true,nil,not rack,
		p.lamp==true or p.winding==true or ctx.localWind==true)
	local hidden=p.hide~=nil
	-- The thumb that walks is free once the feet stop. Keep breath beside it.
	local stacked=portrait or rack
	local breathX=if small then edge+2*(cell+8) elseif across then edge+86+voteWidth elseif stacked then edge else edge+120
	local breathY=if across then top elseif stacked then runY-56 else runY
	tab("Breath",breathX,breathY,up,nil,nil,p.breath==true or ctx.localBreath==true)
	local band=p.hand=="Band" and ctx.climb~=nil and ctx.climb.on==true
	if working then
		-- With a hand on something it is that which hurries, and not the feet.
		local can,rush=hurries(ctx)
		tab("Sprint",edge,runY,up and can==true,if rush and ctx.settings.latch then "Quiet" else "Hurry",nil,rush==true)
	else tab("Sprint",edge,runY,up and not hidden and not p.drag and (not p.hand or band or (p.boostUntil or 0)>ctx.now()),if p.sprint then "Walk" else "Run",nil,
		-- Out of breath it stays where it is, only fainter. A thumb that stays on it is running
		-- again as soon as there is something to run with.
		p.sprint==true and not p.winded) end
	tab("Crouch",edge+(if small then 56 else 60),runY,up and (not p.hand or p.crouch==true or ctx.rules.isGlass(p.hand)) and not p.drag,if p.crouch then "Rise" else "Low",nil,p.crouch==true)
	local throwable=p.hand and ctx.state.cargo[p.hand] and ctx.state.cargo[p.hand].prop
		or band
	local actionX=w-gripWidth-edge
	-- An empty palm is only worth a button with something close enough to push,
	-- and only where it was last heard or seen. The button is not a detector.
	local near=not ctx.dread or ctx.known and ctx.known.distance<18
	tab("Action",actionX,actionY,up and not p.drag and (throwable==true or not p.hand and (selected~=nil or f~=nil and f.actionOnly==true or near==true and not ctx.state.night)),
		if throwable then "Throw" elseif selected then "Use it" else "Shove")
	local outer=if across then w-edge else w-12
	tab("Drag",outer-cell,extraY,up and (p.drag~=nil or (f and f.life=="Down" and not p.hand)),if p.drag then "Let go" else "Drag")
	tab("Vault",outer-cell,extraY,up and not (f and f.life=="Down") and not p.drag and not p.hand and ctx.atRail==true and ctx.input:travelling())
	-- What is worked by hand stops at the word that began it.
	tab("Cancel",outer-2*cell-8,extraY,p.hold~=nil and not p.hold.haul and not quick(p.hold) or channel~=nil and not working or p.pulledBy~=nil or ctx.preview~=nil
		or selected~=nil and not working or p.offerFrom~=nil,if p.offerFrom then "No" else "Stop")
	local tuck=p.hand and not throwable
	tab("Drop",if tuck then actionX else outer-3*cell-16,if tuck then actionY else extraY,held~=nil)
	local function slot(i,x,y)
		local item=p.belt[i]
		tab("Slot"..i,x,y,up and not p.hand and item~=nil and item~="",
			if item=="Detector" then "meter "..p.charges else pocket[item] or item or "",true,i==p.selected)
	end
	local slots=if narrow then w-174 elseif portrait then w-194 elseif compact then math.max(113,w-340) else w//2-94
	local width=if tight then (w-68-slots-16)//2 else 90
	self.tabs.Slot1.Size=UDim2.fromOffset(width,48)
	self.tabs.Slot2.Size=UDim2.fromOffset(width,48)
	slot(1,slots,beltY)
	slot(2,if narrow then slots else slots+width+8,if narrow then bottom else beltY)
	local vote=ctx.state.grid.vote
	tab("Accept",if small then edge+cell+8 elseif across then edge+78 else w-178,top,up and vote and (vote.slot==p.slot)==(vote.solo==true),if vote and vote.launch then "Reset" else "Allow")
end
-- The one word that is about dying is allowed to move.
function Touch:pulse(swell)
	local use=self.tabs.Use
	if not self.brawl or not use.Visible or swell==self.swell then return end
	self.swell=swell
	use.TextSize=math.round(26*swell)
	use.TextTransparency=math.clamp(.3-(swell-1)*1.6,0,.42)
end
function Touch:step()
	self:roll()
	layout(self)
	local ctx=self.ctx
	for id,mark in self.presses do
		local b=self.tabs[id]
		local down=ctx.input.down[id]
		local keep=down==mark.edge or (not down and mark.released and os.clock()<mark.untilAt)
		if not keep or not self.frame.Visible or not b.Visible or b.Text~=mark.label or ctx.stale
			or mark.phase~=ctx.state.phase or mark.epoch~=ctx.state.epoch or mark.session~=ctx.me.session then
			self.presses[id]=nil
			self.prints[id].Visible=false
		end
	end
end
-- Find room for each measured line once the thumb layout or its type has
-- changed. Reuse the result between changes, even as a second counts down.
local function add(bounds,x,y,w,h)
	table.insert(bounds,{l=x,t=y,r=x+w,b=y+h})
end
local function free(bounds,x,y,w,h)
	for _,r in bounds do
		if x<r.r+3 and y<r.b+3 and x+w>r.l-3 and y+h>r.t-3 then return false end
	end
	return true
end
local function place(bounds,x,y,w,h,width,height)
	local margin=if width<520 then 6 else 12
	if height<270 then margin+=1 end -- Allow for rounding a centered odd-width line.
	local limit=width-w-margin
	local floor=height-h-margin
	local top=math.min(math.max(margin,height-264),46,floor)
	x=math.clamp(math.round(x-w*.5),margin,math.max(margin,limit))
	y=math.clamp(y,top,floor)
	if free(bounds,x,y,w,h) then return x,y end
	local bx,by,best=nil,nil,math.huge
	local function row(at)
		if at<top or at>floor or math.abs(at-y)>=best then return end
		local function try(u)
			if u<margin or u>limit then return end
			local cost=1.16*math.abs(u-x)+math.abs(at-y)
			if cost<best and free(bounds,u,at,w,h) then bx,by,best=u,at,cost end
		end
		try(x)
		for _,r in bounds do
			if at>=r.b+3 or at+h<=r.t-3 then continue end
			try(r.r+4)
			try(r.l-w-4)
		end
	end
	row(y)
	for _,r in bounds do
		row(r.t-h-4)
		row(r.b+4)
	end
	return bx,by
end

-- Wrap beside the movement reserve, beside the sight, or into half the
-- remaining strip before reducing the font. Keep at least the base size.
local function fitLine(line,bounds,w,h)
	local size=line.natural
	local x,y=place(bounds,line.x,line.y,size.X.Offset,size.Y.Offset,w,h)
	if x then
		if line.fitted then line:resize(line.pixels,size) end
		return x,y
	end
	local widths={line.space,w-130,w//2-32,(w-113)//2}
	for pixels=line.pixels,line.size,-1 do
		for _,width in widths do
			if width>line.space or (pixels==line.pixels and width==line.space) then continue end
			size=line:measure(pixels,width)
			x,y=place(bounds,line.x,line.y,size.X.Offset,size.Y.Offset,w,h)
			if x then
				line:resize(pixels,size)
				return x,y
			end
		end
	end
end

function Touch:readouts(lines)
	if not self.frame.Visible then return end
	local size=self.ctx.gui.AbsoluteSize
	local w,h=size.X,size.Y
	local placed=self.placed
	if not placed then placed={} self.placed=placed end
	local radius=if self.ctx.me.hold or self.ctx.localHold then 16 else 9
	-- Dispatch is written there as well, under the crew and over the sounds.
	local radio=self.ctx.voice and self.ctx.voice.line
	local said=radio and radio.t and radio.t.Visible and radio.py
	local under=if said then said+radio.t.Size.Y.Offset else 0
	local alert=self.ctx.hud and self.ctx.hud.alert
	local dirty=self.lastSize~=size or self.radius~=radius or self.arranged~=self.revision
	for i,line in lines do
		local old=placed[i]
		if not old then
			old={}
			placed[i]=old
		end
		if old.visible~=line.t.Visible or line.t.Visible and (old.size~=line.t.Size or old.x~=line.x or old.y~=line.y) then dirty=true end
		old.visible,old.size,old.x,old.y=line.t.Visible,line.t.Size,line.x,line.y
		if line==alert and under~=old.under then old.under=under dirty=true end
		if line.reflow and (old.text~=line.text or old.pixels~=line.pixels) then
			old.text,old.pixels=line.text,line.pixels
			dirty=true
		end
	end
	if not dirty then return end
	self.lastSize,self.radius,self.arranged=size,radius,self.revision
	local bounds={}
	add(bounds,w//2-radius,h//2-radius,radius*2,radius*2)
	add(bounds,0,h-103,113,103)
	for _,entry in rows do
		local b=self.tabs[entry[1]]
		if b.Visible then add(bounds,b.Position.X.Offset,b.Position.Y.Offset,b.Size.X.Offset,b.Size.Y.Offset) end
	end
	for i,line in lines do
		if not line.t.Visible then continue end
		if said and line==alert then add(bounds,radio.px-radio.t.Size.X.Offset//2,said,radio.t.Size.X.Offset,under-said) end
		local wide,high=line.t.Size.X.Offset,line.t.Size.Y.Offset
		local x,y
		if line.reflow then
			x,y=fitLine(line,bounds,w,h)
			wide,high=line.t.Size.X.Offset,line.t.Size.Y.Offset
			placed[i].size=line.t.Size
		else
			x,y=place(bounds,line.x,line.y,wide,high,w,h)
		end
		if x then
			add(bounds,x,y,wide,high)
			-- Round inward if the left edge sits on the warning band.
			line:put(if x==6 then math.ceil(x+wide*.5) else math.floor(x+wide*.5),y)
		else line:put(-4096,0) end -- Better unsaid than written over a button.
	end
end

return Touch
