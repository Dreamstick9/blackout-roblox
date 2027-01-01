-- What to do now, in the top left corner. One plain sentence, why or how under it, and the
-- room to walk to by the signs on the walls. It comes in large when there is something new to
-- do, settles to two small quiet lines and stays. After a death it says once more what gave
-- them away. Settings can put it out.
--
-- The words are Pages.goal, worked out from what the whole crew is sent, so they are the same
-- for everybody and right at once for somebody who has just come. With every new thing to do
-- GoalMark shows once where it is. Whoever gets nowhere for a minute after that is shown it
-- again, and every three quarters of one from then on.
local U=require(script.Parent.Stock)
local Pages=require(script.Parent.BookPages)
local Mark=require(script.Parent.GoalMark)
local Text=game:GetService("TextService")
local Goal={}
Goal.__index=Goal
local xy=UDim2.fromOffset
local clamp,min,max,floor=math.clamp,math.min,math.max,math.floor
-- Seconds large, and large after a death, when there is more to read.
Goal.Large,Goal.After=8,13
-- Seconds after a new thing to do that it is shown, then of getting nowhere before it is shown
-- again, between two marks after that, and how long one stays. In the last lift there is no
-- time for that.
Goal.First,Goal.Stuck,Goal.Again,Goal.Shown=3,60,45,5
-- Seconds of quiet from somebody else's order before this one speaks again.
Goal.Yield=1
-- And the next door, when they come into a room on the way.
Goal.Door=4
local RUSH,RUSHED=5,8
-- Somebody who has found the room has this long to find the thing by themselves. With busy
-- hands the wait goes back to BUSY, and stays there.
local LOOK,BUSY=15,30
local EVERY=.15
-- Nobody is stuck while he is after them.
local WAIT={Chase=true,Plant=true,Lock=true,Pounce=true,Grip=true}

function Goal.new(ctx)
	local root=U.box(ctx.gui,"Goal",nil,0,0,0,0)
	root.ZIndex=5
	root.Visible=false
	local rows={}
	for i,name in {"What","Why","Where","Last"} do
		local t=U.type(root,name,U.typed,16,if i==1 then U.paper else U.quiet,0,0,0,0)
		t.TextWrapped=true
		t.TextTruncate=Enum.TextTruncate.None
		t.TextYAlignment=Enum.TextYAlignment.Top
		t.TextStrokeColor3=Color3.new()
		rows[i]=t
	end
	return setmetatable({ctx=ctx,root=root,rows=rows,highs={0,0,0,0},full=0,mark=Mark.new(ctx),alpha=0,nextAt=0,still=0,due=Goal.Stuck,height=0,lines={"","","",""}},Goal)
end

local function rect(line)
	local t=line and line.t
	if not t or not t.Visible or t.Text=="" then return nil end
	local w,h=t.Size.X.Offset,t.Size.Y.Offset
	return {l=t.Position.X.Offset-w*t.AnchorPoint.X,t=t.Position.Y.Offset,r=t.Position.X.Offset+w*(1-t.AnchorPoint.X),b=t.Position.Y.Offset+h}
end

-- Everything that sizes and places depend on.
local function looks(self)
	local ctx=self.ctx
	local size=ctx.gui.AbsoluteSize
	return table.concat({size.X,size.Y,ctx.settings.scale or 1,tostring(self.large),tostring(ctx.settings.lefty),ctx.mode(),table.concat(self.lines,"|")}," ")
end
local function lay(self)
	local ctx=self.ctx
	local size=ctx.gui.AbsoluteSize
	local w,h=size.X,size.Y
	local scale=ctx.settings.scale or 1
	local touch=ctx.mode()=="Touch"
	local small=h<480 or w<520
	local large=self.large
	local sizes=if large then (if small then {19,15,15,14} else {25,18,18,16}) else (if small then {15,0,13,0} else {18,0,15,0})
	local x=if small then 12 else 20
	-- The buttons along the top are on this side for the other hand.
	if touch and ctx.settings.lefty then x+=92 end
	local lane=floor(min(w-x-(if touch and not ctx.settings.lefty then 104 else 16),(if large then 520 else 440)*scale,w*(if w<520 then .8 else .5)))
	local top=if small then 8 else 16
	if ctx.bar then
		local _,_,bottom=ctx.bar()
		top=max(top,(bottom or 0)+6)
	end
	local full=0
	for i,t in self.rows do
		local words=self.lines[i]
		local on=words~="" and sizes[i]>0
		self.highs[i]=0
		if not on then continue end
		local pixels=math.round(sizes[i]*scale)
		local extent=Text:GetTextSize(words,pixels,U.typed,Vector2.new(lane,512))
		t.Text,t.TextSize=words,pixels
		t.Size=xy(lane,math.ceil(extent.Y)+3)
		self.highs[i]=math.ceil(extent.Y)+(if large then 6 else 3)
		full+=self.highs[i]
	end
	self.x,self.top,self.lane,self.height,self.full,self.space=x,top,lane,full,full,nil
end
-- As far down as it may go from there: over the middle of the screen, where the hand has its words,
-- and over whatever the thumbs have on glass.
local function floorAt(self,y)
	local ctx=self.ctx
	local size=ctx.gui.AbsoluteSize
	local touch=ctx.mode()=="Touch"
	local low=size.Y*(if touch then .6 else .8)
	if self.x+self.lane>size.X*.5-120 then low=min(low,size.Y*.5-12) end
	local deck=touch and ctx.hud and ctx.hud.touch
	for _,tab in deck and deck.tabs or {} do
		if not tab.Visible then continue end
		local at,wide=tab.Position,tab.Size.X.Offset
		if at.X.Offset<self.x+self.lane and at.X.Offset+wide>self.x and at.Y.Offset>y then low=min(low,at.Y.Offset-2) end
	end
	return low
end
-- What to do is always there. The rest of it goes, the least of it first, where it has no room,
-- and comes back with the room.
local LEAST={2,4,3}
local function fit(self,room)
	room=floor(room)
	if room==self.space then return end
	self.space=room
	local highs,left,gone=self.highs,self.full,{}
	for _,i in LEAST do
		if left<=room then break end
		if highs[i]>0 then left-=highs[i] gone[i]=true end
	end
	local y=0
	for i,t in self.rows do
		t.Visible=highs[i]>0 and not gone[i]
		if t.Visible then t.Position=xy(0,y) y+=highs[i] end
	end
	self.height=y
	self.crowded=y>room
end

local function allowed(ctx)
	local s,p=ctx.state,ctx.me
	return s~=nil and p~=nil and ctx.settings.goal~=false and s.phase=="Active" and s.night~=nil and not ctx.modal and not ctx.stale
		and not s.paused and p.life=="Up" and not p.rejoining and not ctx.biteCamera and ctx.intro~=true and not ctx.reading
		-- Whoever gives an order in the middle of the screen stamps ctx.ordered. Two at once is
		-- none: this one waits until the other has been quiet for a moment.
		and os.clock()-(ctx.ordered or -math.huge)>=Goal.Yield
end

-- What gave them away, for the next time. The receipt goes with the page that it was on.
local function remember(self)
	local ctx=self.ctx
	local s,p=ctx.state,ctx.me
	if not s or not p then return end
	-- The last part of the climb that they were in, and Fall is none.
	local climb=s.night and s.night.climb
	if s.phase=="Active" and type(climb)=="table" and climb.stage and climb.stage~="Fall" then self.stage=climb.stage end
	local cause
	if p.death then cause=p.death.cause or p.cause
	elseif s.phase=="Lost" and s.receipt and not s.receipt.won then
		cause=if s.receipt.reason=="Lift fell" then "Fell" else s.receipt.cause
	end
	if cause and cause~="Time" then
		-- Which part it was in, and not where the others are by now.
		self.part=self.part or self.stage
		-- With others about, it is what was done to this one that counts.
		if p.death or not self.died then
			self.cause=cause
			self.count=if p.death then 1 else s.receipt and s.receipt.count or 1
		end
		self.died=self.died or p.death~=nil
	end
end
local function lastTime(self)
	if not self.cause then return "" end
	local words=Pages.verdict({won=false,count=self.count or 1,aboard=0,cause=self.cause})
	return "Last time: "..words.." "..Pages.advice(self.cause,self.ctx,self.part)
end

local function busy(ctx)
	if ctx.me.hold or ctx.localHold then return true end
	local he=if ctx.dread then ctx.known else ctx.threat
	return he~=nil and WAIT[he.mode]==true
end

local function look(self,dt)
	local ctx=self.ctx
	local goal=Pages.goal(ctx)
	self.goal=goal
	if not goal then return end
	local climb=ctx.state.night.climb~=nil
	local clock=os.clock()
	local epoch=ctx.state.epoch
	-- A new try, or brought back by the others in the middle of this one.
	if self.epoch~=epoch or self.died then
		self.epoch,self.id=epoch,nil
		self.last,self.cause,self.died,self.part,self.stage=lastTime(self),nil,nil,nil,nil
	end
	if self.id~=goal.id then
		self.id,self.key,self.fresh=goal.id,nil,true
		self.largeTo=clock+(if self.last~="" then Goal.After else Goal.Large)
	end
	local key=goal.id.."/"..(goal.room or "").."/"..(goal.count or "")
	if self.key~=key then
		self.key=key
		self.still,self.due=0,if climb then RUSH elseif self.fresh then Goal.First else Goal.Stuck
		self.fresh=false
	end
	if goal.room and self.standing~=ctx.me.room then
		local moved=self.standing~=nil
		self.standing=ctx.me.room
		if ctx.me.room==goal.room and self.due>=Goal.Stuck then self.still=self.due-LOOK end
		-- On the way there, the next door in every room that they come into.
		if moved and ctx.me.room~="" and ctx.me.room~=goal.room and not busy(ctx) then self.mark:show(Goal.Door) end
	end
	if busy(ctx) then self.still=min(self.still,BUSY) else self.still+=dt end
	if goal.urgent then self.mark:show(.5) end
	if self.still>=self.due then
		self.due=if climb then self.still+RUSHED elseif self.due<Goal.Stuck then Goal.Stuck else self.still+Goal.Again
		if Mark.find(ctx,goal) then
			self.mark:show(Goal.Shown)
			if not climb then self.largeTo=max(self.largeTo,clock+Goal.Shown) end
		end
	end
	local large=clock<self.largeTo
	if not large then self.last="" end
	local lines=self.lines
	lines[1]=goal.text..(if goal.count then "  "..goal.count else "")
	lines[2],lines[3],lines[4]=goal.why or "",Pages.sign(ctx,goal) or "",self.last or ""
	-- Large goes out before small comes in, so that no letter is ever seen to jump.
	if self.large==nil or self.large~=large and self.alpha<=0 then self.large=large end
	self.turn=self.large~=large
end

function Goal:step(dt)
	local ctx=self.ctx
	remember(self)
	local on=allowed(ctx)
	-- It is large for as long as it takes to read it, and nobody reads it while it is not there.
	if self.largeTo and (not on or self.crowded) then self.largeTo+=dt end
	self.nextAt-=dt
	self.waited=if on then (self.waited or 0)+dt else 0
	if on and self.nextAt<=0 then
		self.nextAt=EVERY
		look(self,self.waited)
		self.waited=0
	end
	on=on and self.goal~=nil
	local peak=if ctx.settings.contrast then 1 elseif self.large then .95 else .74
	local want=if on and not self.turn and not self.crowded then peak else 0
	self.alpha+=clamp(want-self.alpha,-dt/.25,dt/.35)
	local root=self.root
	-- While there is something new to do, a lesson that can wait does.
	if on and self.large and self.alpha>0 then ctx.goalAt=os.clock() end
	if on then
		local laid=looks(self)
		if laid~=self.laid then self.laid=laid lay(self) end
		-- On glass the voices and the crew are written along the top. It goes under them.
		local y=self.top
		local hud,voice=ctx.hud,ctx.voice
		for _=1,3 do
			for _,line in {hud and hud.feed or false,hud and hud.alert or false,voice and voice.line or false} do
				local r=line and rect(line)
				if r and r.l<self.x+self.lane and r.r>self.x and r.t<y+self.full and r.b>y then y=r.b+6 end
			end
		end
		-- So are the journal, and the answer to a vote.
		local deck=ctx.mode()=="Touch" and hud and hud.touch
		for _,tab in deck and deck.tabs or {} do
			if not tab.Visible then continue end
			local l,t=tab.Position.X.Offset,tab.Position.Y.Offset
			local b=t+tab.Size.Y.Offset
			if t<=y+12 and b>y and l<self.x+self.lane and l+tab.Size.X.Offset>self.x then y=b+4 end
		end
		fit(self,floorAt(self,y)-y)
		if self.crowded then self.alpha=0 end
		if self.px~=self.x or self.py~=y then
			self.px,self.py=self.x,y
			root.Position=xy(self.x,floor(y))
		end
	end
	local a=math.round(self.alpha*40)/40
	if root.Visible~=(a>0) then root.Visible=a>0 end
	if a~=self.drawn then
		self.drawn=a
		for i,t in self.rows do
			t.TextTransparency=1-a*(if i==1 then 1 else .86)
			t.TextStrokeTransparency=1-a*.85
		end
	end
	if on then self.mark:step(dt,self.goal) else self.mark:hide() end
end
function Goal:destroy()
	self.mark:destroy()
	self.root:Destroy()
end
return Goal
