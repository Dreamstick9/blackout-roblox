--!nonstrict
-- How much of it is done. One thin line just under the middle of the screen while the hands
-- are on something, with a gap in it for every part that the job has and "2 of 3" under it.
-- It moves with what is really done, it stands for STAYS seconds after the hand is off, so
-- that anybody can see that nothing is lost, and then it goes.
--
-- When nothing comes of what they do, the reason stands under it at once, and a small mark
-- lies on the thing that it is about. Both are on the handle: Why and About, from Haul. They
-- stay there with the hand off it and on the way to that thing, for as long as Haul has them
-- on the handle, which is for as long as they are true, and go when they are not. Whoever was
-- at it last has them, until they are at something that has a reason of its own.
-- Steps, Step and Done are there as well, for what is more than one pull, or is not as far
-- as its handle is. What the lift wants of them stands lower down: see LiftOrders.
--
--   step(dt)   last of all, every frame       words   what is under the line now, or nil
local U=require(script.Parent.Stock)
local Orders=require(script.Parent.LiftOrders)
local Gauge={}
Gauge.__index=Gauge
local xy=UDim2.fromOffset
local abs,clamp,floor,max,min=math.abs,math.clamp,math.floor,math.max,math.min
local STAYS=2
local WIDE,THICK,GAP,MOST=150,3,5,6
-- Anything quicker than this is a press. It shows what it did by itself.
local PRESS=.9
-- It goes out from under them before that is said, and this much of it.
local SLIPS=.012
local IN,OUT=.1,.3
local EDGE=44
-- How much of the screen below the lift's line is somebody else's, on a low one, on a high one and
-- on a phone held upright.
local FOOT,DEEP,TALL=60,130,236
-- These hold something to an ear or to the wall, and there is no end to get to.
local NEVER={Handset=true,CamSwitch=true,RiderChain=true}

function Gauge.new(ctx)
	local field=U.box(ctx.gui,"Work",nil,0,0,0,0)
	field.Size=UDim2.fromScale(1,1)
	field.ZIndex=5
	local self=setmetatable({ctx=ctx,field=field,parts={},alpha=0,shown=0,at=-math.huge},Gauge)
	for i=1,MOST do
		local track=U.box(field,"Track"..i,U.paper,0,0,0,THICK)
		local fill=U.box(field,"Fill"..i,U.paper,0,0,0,THICK)
		track.Visible,fill.Visible=false,false
		self.parts[i]={track=track,fill=fill}
	end
	self.count=U.line(field,"Count",17,U.paper)
	self.why=U.line(field,"Why",17,U.paper)
	self.order=U.line(field,"Order",17,U.paper)
	local mark=U.box(field,"Mark",U.paper,0,0,11,11)
	mark.AnchorPoint=Vector2.new(.5,.5)
	mark.Rotation=45
	mark.Visible=false
	self.mark=mark
	return self
end

-- How far it is, 0 to 1, or nil for what has no end.
local function far(row)
	local h,state=row.handle,row.state
	if state and state.done then return 1 end
	local done=h:GetAttribute("Done")
	if done then return done end
	if h:GetAttribute("Detents") or h:GetAttribute("Stroke") then return nil end
	if row.kind=="Dial" then
		local found=h:GetAttribute("Found")
		if not found then return nil end
		local off=(if state then state.pos else row.at)-found
		return if h:GetAttribute("Wrap") then 1-2*abs((off+.5)%1-.5) else 1-min(1,abs(off))
	end
	-- What is turned for something else is as far as that is, and only the server knows.
	if h:GetAttribute("Ends")==false then return if row.kind=="Wheel" then row.told else nil end
	local slow=h:GetAttribute("Slow") or 0
	if row.kind~="Wheel" and slow*PRESS>1 and not row.swift then return nil end
	return row.at
end
Gauge.far=far

-- Still a thing to have a hand on, and not one that is done with and gone.
local function here(h) return h.Parent~=nil and h:GetAttribute("Kind")=="Haul" end

local function ready(ctx)
	local s,me=ctx.state,ctx.me
	return s and me and s.phase=="Active" and not s.paused and not ctx.stale and not ctx.modal and not ctx.reading and not ctx.biteCamera
		and ctx.intro~=true and me.life=="Up" and not me.fatalAt and not me.hide
end

-- Nothing to be seen of it, because there is a page in front of it, or a door. What was in
-- the way still is when they come out: blocked is forgotten only when it is all over.
function Gauge:clear(over)
	self.row,self.alpha,self.words=nil,0,nil
	if over then self.blocked=nil end
	self.at=-math.huge
	for _,part in self.parts do part.track.Visible,part.fill.Visible=false,false end
	for _,line in {self.count,self.why,self.order} do line:clear() end
	self.mark.Visible=false
end

-- The line itself. n parts, and the whole of it is done parts of n.
local function draw(self,n,done,x,y,wide)
	local each=(wide-GAP*(n-1))/n
	for i,part in self.parts do
		local on=i<=n and self.alpha>0
		part.track.Visible=on
		if not on then part.fill.Visible=false continue end
		local left=floor(x-wide*.5+(i-1)*(each+GAP)+.5)
		local full=clamp(done*n-(i-1),0,1)
		part.track.Position,part.track.Size=xy(left,y),xy(floor(each+.5),THICK)
		part.fill.Position,part.fill.Size=xy(left,y),xy(floor(each*full+.5),THICK)
		part.track.BackgroundTransparency=1-.24*self.alpha
		part.fill.BackgroundTransparency=1-.9*self.alpha
		part.fill.Visible=full>0
	end
end

-- Where that is: a handle by its name, or a place.
local function whereabouts(ctx,name)
	if typeof(name)=="Vector3" then return name end
	local all=ctx.world:FindFirstChild("Handles")
	local part=name and all and all:FindFirstChild(name)
	return part and part.CFrame.Position or nil
end
-- Which way to turn for it: -1 left, 1 right, 0 while it is in view.
local LEFT,RIGHT="&lt;&lt;  ","  &gt;&gt;"
local function aside(ctx,name)
	local camera,place=workspace.CurrentCamera,whereabouts(ctx,name)
	if not place or not camera then return 0 end
	local at=camera.CFrame:PointToObjectSpace(place)
	if at.Z<-.1 and abs(at.X)<-at.Z*.9 then return 0 end
	return if at.X<0 then -1 else 1
end
-- On the thing, or at the edge of the screen on that side of it. Where that is on the screen is
-- counted from the corner of what the phone leaves free, beside the notch and under the bar,
-- as everything in here is.
local function point(self,name,w,h,clock,urgent)
	local ctx,mark=self.ctx,self.mark
	local camera=workspace.CurrentCamera
	local place=whereabouts(ctx,name)
	if not place or not camera or not camera.WorldToScreenPoint then mark.Visible=false return end
	local at=camera.CFrame:PointToObjectSpace(place)
	local x,y
	if at.Z<-.1 then
		local seen,corner=camera:WorldToScreenPoint(place),ctx.gui.AbsolutePosition
		x,y=seen.X-(if corner then corner.X else 0),seen.Y-(if corner then corner.Y else 0)
	else
		-- Behind them. It is to the side that they have to turn to.
		x,y=(if at.X<0 then 0 else w),h*.5
	end
	mark.Position=xy(floor(clamp(x,EDGE,w-EDGE)),floor(clamp(y,EDGE,h-EDGE)))
	local wide=if urgent then 17 else 11
	if mark.Size.X.Offset~=wide then mark.Size=xy(wide,wide) end
	mark.BackgroundTransparency=if ctx.settings.reduced then .2 elseif urgent then .15+.15*math.sin(clock*7) else .25+.25*math.sin(clock*5)
	mark.Visible=true
end

function Gauge:step(dt)
	local ctx,clock=self.ctx,os.clock()
	if not ready(ctx) then
		local s,me=ctx.state,ctx.me
		local over=not s or not me or s.phase~="Active" or me.life~="Up"
		if over or self.alpha>0 or self.why.alpha>0 or self.order.alpha>0 or self.mark.Visible then self:clear(over) end
		return
	end
	local view=ctx.haulView
	local row=view and view.held
	if row and (row.handle.Name=="Camera" or NEVER[row.id]) then row=nil end
	if row then
		if row~=self.row then
			local from=far(row) or 0
			self.row,self.best,self.before,self.falling,self.shown=row,from,from,false,from
		end
		self.at=clock
	end
	row=self.row
	local parts,done,count,why,about=1,nil,nil,nil,nil
	if row then
		local h=row.handle
		local live=here(h)
		if live then why,about=h:GetAttribute("Why"),h:GetAttribute("About") end
		if why then self.blocked=h end
		if clock-self.at>=STAYS then self.row,row=nil,nil
		else
			done=if live or row.state and row.state.done then far(row) else self.last
			-- It is off the wall already: then it was done.
			if not live and done and done>=.9 then done=1 end
			self.last=done
			if live then self.steps,self.part=h:GetAttribute("Steps"),h:GetAttribute("Step") end
			if done then
				local n=self.steps or 1
				if n>1 then
					local nth=self.part or min(n,floor(done*n+1e-6)+1)
					count=if done>=1 and nth>=n then "done" else nth.." of "..n
					parts=min(MOST,n)
					if self.part then done=(self.part-1+done)/n end
				elseif done>=1 and not why then
					-- A chain that is tight is not done, and is not a place that was looked for.
					count=if row.kind~="Dial" then "done" elseif h:GetAttribute("Found") then "there: hold it" else nil
				end
				-- It is taken from them again, and that is no fault of their hand.
				local raw,was=self.last,self.before
				if raw>was+1e-5 then self.best,self.falling=raw,false
				elseif raw<was-1e-5 and not self.falling then self.best,self.falling=was,true end
				self.before=raw
				if self.falling and not why and row.kind~="Dial" and self.best-raw>SLIPS then count="slipping back" end
			end
		end
	end
	-- What was in the way of the last thing that did not go. It is not said to somebody whose
	-- hands are on just that.
	local blocked=self.blocked
	if blocked and not why then
		why=here(blocked) and blocked:GetAttribute("Why") or nil
		about=if why then blocked:GetAttribute("About") else nil
		if not why then self.blocked=nil
		elseif about and view and view.held and view.held.handle.Name==about then why,about=nil,nil end
	end
	local order,thing,charge=Orders.now(ctx,U)
	-- Said as the reason already. It is the lift all the same, and the goal waits for it.
	local lift=order~=nil and order==why
	if lift then order,thing=nil,nil end
	if order and thing then ctx.wantsAt=clock end
	-- He is right there, and that is another line. Both of these are still so when he has gone.
	if ctx.hud and ctx.hud.topic=="breath" then order,thing,why,about=nil,nil,nil,nil end
	-- One of them at a time as well. The lift does not wait, and a reason does.
	if order then why,about=nil,nil end
	-- At the end of the climb BandGuide says each step, with the place. Then there is only the
	-- line under the hand here, and not a word.
	if clock-(ctx.guided or -math.huge)<.3 then order,thing,why,about,count=nil,nil,nil,nil,nil end
	-- With their eyes on that very handle the word and the key are under the sight already. The
	-- same thing is not said twice, and the mark on it stays.
	local said=order and thing and ctx.focus and ctx.focus.id==thing and ctx.hud and ctx.hud.words and ctx.hud.words~=""
	-- With nothing in their hands it is the lift that is being waited for.
	if not row and charge then done=charge end
	local w,h=ctx.gui.AbsoluteSize.X,ctx.gui.AbsoluteSize.Y
	local scale=ctx.settings.scale
	local mid,small,touch=floor(w*.5),h<480,ctx.mode()=="Touch"
	-- Clear of both thumbs. Upright they are under it, and not beside it.
	local tall=touch and h>w and w<520
	local lane=min(if touch and not tall then max(200,w-420) else w-40,620)
	-- Under the word and the key, which come back as soon as the hand is off.
	local y=floor(h*.5)+(if small then 20 else 26)+floor(24*scale)
	if done then
		-- Their own hand is on it here already. The server's word comes ten times a second.
		self.shown=if abs(done-self.shown)>.5 then done else self.shown+(done-self.shown)*(1-math.exp(-dt*18))
		if done>=1 then self.shown=1 end
		self.drawn=parts
	end
	-- There is no room on a low screen for the number, two rows of a reason and the lift. The line
	-- has its gaps, and the reason is what they need.
	if small and (why or order) then count=nil end
	self.alpha=clamp(self.alpha+(if done then dt/IN else -dt/OUT),0,1)
	draw(self,self.drawn or 1,self.shown,mid,y,min(WIDE*scale,lane))
	self.words=why or count
	local set=ctx.settings
	local rowH,top=floor(21*scale),y+7
	-- A low screen has the lesson here. What is said there is about their neck: it stays.
	local lesson=ctx.hud and ctx.hud.lesson
	if lesson and lesson.t and lesson.t.Visible and lesson.y and lesson.y<top+rowH*2 and lesson.y+rowH>top then top=lesson.y+rowH+2 end
	self.count:say(if done then count else nil,"count",.8)
	self.count:at(mid,top,lane)
	self.why:say(why)
	self.why:at(mid,top+(if done and count then rowH+2 else 0),lane)
	self.count:step(dt,set)
	self.why:step(dt,set)
	-- That can be two rows, and the lift has its line under both of them, or not at all.
	local below=max(if small and not why then top else top+rowH*2+6,floor(h*(if small then .74 elseif tall then .62 else .68)))
	if self.why.t.Visible or why then below=max(below,self.why.y+self.why.t.Size.Y.Offset+4) end
	local foot=h-(if small then FOOT elseif tall then TALL else DEEP)
	if small then below=max(top,min(below,foot-rowH)) end
	if below+rowH>foot then order=nil end
	-- While the lift wants something, the goal in the corner is quiet. The torch and the lessons
	-- wait for a reason as well.
	if order or lift and why then ctx.ordered=clock end
	if order or why then ctx.toldAt=clock end
	-- What is not in front of them has an arrow on the side that they have to turn to.
	local shown=if said then nil else order
	if shown and thing then
		local side=aside(ctx,thing)
		shown=if side<0 then LEFT..shown elseif side>0 then shown..RIGHT else shown
	end
	self.order:say(shown,order)
	-- Two rows of it go up as far as there is room, and not down.
	if self.order.t.Visible then below=max(top+rowH+6,min(below,foot-self.order.t.Size.Y.Offset)) end
	self.order:at(mid,below,lane)
	self.order:step(dt,set)
	for _,line in {self.count,self.why,self.order} do line:put(line.x,line.y) end
	point(self,if why then about else thing,w,h,clock,not why and thing~=nil)
end

function Gauge:destroy()
	self.field:Destroy()
end
return Gauge
