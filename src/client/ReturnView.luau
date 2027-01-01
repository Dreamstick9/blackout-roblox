-- Dead, and for how long. A large quiet count over the friend they are looking out of, and
-- under it what it was. When it is over, where they are now and where everybody else is.
-- For the others it is one small line, which HUD asks for and puts where a line goes.
local U=require(script.Parent.Stock)
local View={}
View.__index=View
-- The lens writes the reason over the black for this long. It is not said twice.
local TYPED=2.6
-- How long the way back to the others is shown for, and how long the others are told.
local FOUND,TOLD=8,4
-- The stuck floor can be minutes away. Nobody has to read about it for all of them.
local WAITS=6

local function reason(cause)
	local ok,words=pcall(function()
		return require(script.Parent.BookPages).verdict({won=false,count=1,aboard=0,reason="Crew down",cause=cause})
	end)
	return if ok and type(words)=="string" then words else "He heard you."
end
-- How long, for somebody who reads it about themselves.
function View.count(back,now)
	if back=="Halt" then return "Back at the half way stop" end
	return if type(back)=="number" then "Back in "..math.max(1,math.ceil(back-now)) else nil
end
-- With the winch going they go up with the others, and the server holds them until then.
-- It is the lift that is said, or the count would just be longer all of a sudden.
local function lifted(ctx,back,now)
	local lift=ctx.state.lift
	local goes=lift and lift.started and ctx.rules.Launch and lift.started+ctx.rules.Launch
	return if goes and now<goes and type(back)=="number" and back>=goes then "The lift takes you up in "..math.max(1,math.ceil(goes-now)) else nil
end
-- The lift counts as the bay. Nobody in it would call it that.
local function room(ctx,id) return if ctx.state.night and ctx.state.night.climb then "in the lift" else ctx.rules.Rooms[id] or "a passage" end

function View.new(ctx)
	return setmetatable({ctx=ctx,gone={},news={}},View)
end

local function page(self)
	if self.gui then return end
	local gui=Instance.new("ScreenGui")
	gui.Name="Back"
	gui.ResetOnSpawn=false
	gui.DisplayOrder=33
	gui.ScreenInsets=Enum.ScreenInsets.DeviceSafeInsets
	self.gui=gui
	for name,size in {Count=40,Why=18} do
		local t=U.type(gui,name,U.typed,size,if name=="Count" then U.paper else U.quiet,0,0,0,0,true)
		t.AnchorPoint=Vector2.new(.5,0)
		t.TextWrapped,t.TextTruncate=true,Enum.TextTruncate.None
		t.TextYAlignment=Enum.TextYAlignment.Top
		t.TextStrokeColor3,t.TextStrokeTransparency=Color3.new(),.5
		t.Active=false
		self[name]=t
	end
	gui.Parent=self.ctx.gui.Parent
end
local function write(self,count,why,up)
	if not count then
		if self.gui then self.gui:Destroy() self.gui,self.Count,self.Why=nil,nil,nil end
		return
	end
	page(self)
	-- Under the bar of the platform, over the eyes of the friend, and clear of both thumbs.
	local scale=self.ctx.settings.scale or 1
	local ctx=self.ctx
	local w,h=ctx.gui.AbsoluteSize.X,ctx.gui.AbsoluteSize.Y
	local big=math.round((if h<480 then 32 else 42)*scale)
	local top=math.max(62,math.round(h*.15))
	-- On their feet again the lines along the top edge of a phone are back as well, and the
	-- sounds under them. This goes between those and the sight, and is not as large.
	if up and h<480 then big,top=math.round(22*scale),math.round(h*.3) end
	-- In one row, however narrow it is.
	big=math.min(big,math.floor(w*.8/(#count*.62)))
	-- On glass Dispatch is written up there as well.
	local radio=ctx.mode()=="Touch" and ctx.voice and ctx.voice.line
	if radio and radio.t.Visible and radio.py then top=math.max(top,radio.py+radio.t.Size.Y.Offset+6) end
	self.Count.TextSize,self.Count.Position,self.Count.Size=big,UDim2.new(.5,0,0,top),UDim2.new(.8,0,0,big+6)
	self.Why.TextSize,self.Why.Position,self.Why.Size=math.round((if h<480 then 16 else 19)*scale),UDim2.new(.5,0,0,top+big+10),UDim2.new(.6,0,0,60*scale)
	if self.Count.Text~=count then self.Count.Text=count end
	why=why or ""
	if self.Why.Text~=why then self.Why.Text=why end
end

-- Where somebody who has just come back is, and the rest of them.
local function bearings(self)
	local ctx=self.ctx
	local s,me=ctx.state,ctx.me
	local words={}
	if s.night and s.night.climb then table.insert(words,"You are in the lift again.")
	else
		table.insert(words,"You are in "..room(ctx,me.room)..".")
		-- The names over them say it as well. That is enough where there is no room for more.
		local size=ctx.gui.AbsoluteSize
		for slot=1,if size.X<520 or size.Y<480 and (ctx.settings.scale or 1)>1.2 then 0 else 4 do
			local p=s.crew[tostring(slot)]
			if p and p.slot~=me.slot and p.connected and p.life=="Up" then
				table.insert(words,(p.name or "").." is in "..room(ctx,p.room)..".")
			end
		end
	end
	return table.concat(words,"  ")
end

function View:step(dt)
	local ctx=self.ctx
	local s,me,clock=ctx.state,ctx.me,os.clock()
	if not s or not me or s.phase~="Active" or s.paused or ctx.stale then
		if not s or s.phase~="Active" then table.clear(self.gone) table.clear(self.news) self.epoch=nil self.until_=nil end
		write(self,nil)
		return
	end
	if self.epoch~=s.epoch then
		-- Everybody is up again with a new try. That is not news.
		self.epoch=s.epoch
		table.clear(self.gone)
		table.clear(self.news)
		self.until_,ctx.foundUntil=nil,nil
	end
	for key,p in s.crew do
		if p.death then self.gone[key]=true
		elseif self.gone[key] and p.life=="Up" then
			self.gone[key]=nil
			if p.slot==me.slot then self.until_,ctx.foundUntil=clock+FOUND,clock+FOUND
			else self.news[key]=clock+TOLD end
		end
	end
	local death=not me.rejoining and me.death
	if death then
		self.until_=nil
		local count=lifted(ctx,death.back,ctx.now()) or View.count(death.back,ctx.now())
		if self.cause~=death.cause then self.cause,self.why=death.cause,reason(death.cause) end
		write(self,count,if ctx.now()-death.at>=TYPED then self.why else nil)
	elseif self.until_ and clock<self.until_ and not ctx.biteCamera and not ctx.modal then
		if ctx.hud and ctx.hud.topic=="breath" then
			-- He is right there. Where the others are is for afterwards.
			self.until_+=dt or 0
			write(self,nil)
			return
		end
		write(self,"You are back",bearings(self),true)
		-- What to do is said after this.
		ctx.ordered=clock
	else write(self,nil) end
end

-- The small line for whoever is still up: the words, and a name for them that stays the same
-- while it counts.
function View:line()
	local ctx=self.ctx
	local s,me=ctx.state,ctx.me
	if not s or not me or me.death then return nil end
	local parts,key,clock={},"back",os.clock()
	for slot=1,4 do
		local id=tostring(slot)
		local p=s.crew[id]
		if not p or p.slot==me.slot then continue end
		-- Somebody who has left the game does not come back into it in so many seconds.
		if not p.connected then self.news[id]=nil continue end
		local name=(ctx.rules.Marks[p.slot] or "").." "..U.safe(p.name or "")
		local back=p.death and p.death.back
		local count=if back=="Halt" and ctx.now()-p.death.at>WAITS then nil else View.count(back,ctx.now())
		if count then
			table.insert(parts,name.."   "..count:lower())
			key..=id
		elseif (self.news[id] or 0)>clock then
			table.insert(parts,name.."   is back   "..room(ctx,p.room))
			key..=id.."up"
		end
	end
	if not parts[1] then return nil end
	return table.concat(parts,"      "),key
end

function View:destroy()
	write(self,nil)
	self.ctx.foundUntil=nil
end
return View
