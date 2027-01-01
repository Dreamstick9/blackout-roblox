-- The word over the shaft, the ride down, the end of a run. Presentation only:
-- the server is already live behind all of it, so no sequence can outlast its own clock.
local Input=game:GetService("UserInputService")
local Text=game:GetService("TextService")
local U=require(script.Parent.Stock)
local Title={}
Title.__index=Title
local RGB=Color3.fromRGB
local xy=UDim2.fromOffset
local WORD="BLACKOUT"
-- Eight tubes on one tired transformer. The C has been going for months.
local TUBES={.86,.7,.9,.34,.78,.62,.88,.74}
local TRACK=.62
-- Nothing in here may hold anybody for longer than this, but for the doors below. A veil gives up sooner
-- by itself, so it is asked again as the ride goes on.
local LIMIT,PATIENCE=32,16
-- Said here only when nobody is on the radio to say it, in the words he would use.
local LINES={
	intro1="Relief crew, this is Dispatch. Day shift stopped answering at nine forty.",
	intro2="Nobody's come back up. The power's out, and something got in.",
	intro3="It's blind, but it hears everything. So go slow, and stay quiet.",
	intro4="Get the generator, the lab and the fans running, and that lift can bring you home.",
	win="I've got you moving. It says there's one more of you in there than went down.",
}
-- He takes as long as he takes. A beat after a line waits for the end of it, and the
-- times are only the soonest it could be.
local LONG={
	{0,"ride"},{.8,"say","intro1"},{1.3,"say","intro2"},{1.8,"say","intro3"},{2.3,"say","intro4"},{2.8,"halt"},{3.35,"dark"},{4.5,"open"},
}
-- Leave a common gap for each recording, even on a slow speech device.
local CREW={
	{0,"ride"},{.8,"say","intro1"},{6.5,"say","intro2"},{12,"say","intro3"},{17.5,"say","intro4"},
	{24,"halt"},{24.55,"dark"},{25.7,"open"},
}
-- The longest any one line is waited for.
local HEARD=9
local SHORT={{0,"drop"},{.62,"dark"},{1.7,"open"}}
-- A key was pressed. Straight to the doors.
local DOORSTEP={{0,"open"}}
-- What one sees when they open is built and painted while the car comes down, and on a slow
-- machine that takes longer than he talks. Then it stands there in the black a little longer,
-- the motor running out, and nothing is said about it. Never more than DOORS on top of LIMIT.
-- The first five are waited for even if they are still on their way, the crown only where
-- there is one. Without the last of the five the paint on the floor is a bright new stripe.
local DOORS=22
-- On a slow line the car is away before the recording of what he says in it has come. Then it
-- goes on falling with nobody on the radio until it has, for no longer than this, and that is
-- taken off the time at the doors. A crew goes by one clock and does not wait.
local SILENT=12
local BAY={"FloorBay","BayHoist","HoistBlock","DoorJamb","BayLines","BayCrown"}
local COATS={"Paint","Wall","Slab"}
-- After a night went wrong. It has been black for three seconds already.
local AGAIN={{0,"drop"},{.3,"dark"},{.6,"open"}}
-- And up. The gate comes down with the lamp on, and there is nobody in there who
-- should not be. Then four seconds in which nothing at all is wrong. The scale is
-- read out, whenever that is done something knocks once on the roof, and the lamp
-- goes. Nothing is written until after that.
local AWAY={motor=1.1,fade=1.35,dark=2.2,quiet=3.6,read=7.7,least=2.6,most=7,knock=1.5,still=2.3}
-- Unless they walked out of it by themselves, into the morning. Nobody lifts anybody
-- after that. It goes dark, and it is said, and then somebody else begins to count.
-- LISTENS is as long as anybody is let go on talking.
local WALKED,SAID,LISTENS=.7,1.5,24
-- And back into the climb there is no ride either. It is black from the moment they
-- fell, and whoever has the lift opens it. If nobody does it is not black for ever.
local HANDED=2.5
-- Whoever walks in on a night that is under way: the rooms around him are being sent to him. He
-- is nobody's prey before he has read his page, so it can stay dark for that long.
local ARRIVES=9
-- The torch comes up as a filament does, and holds. It used to catch twice first, and the
-- first thing anybody learned about it was that it was broken.
local CATCH={{0,1},{.12,.72},{.5,.36},{1.25,0}}

local function loudness(self) return self.ctx.settings.effects or 1 end
local function sound(self,key,volume,rate,loop)
	local clip=self.bank and self.bank[key]
	if not clip then return nil end
	local s=Instance.new("Sound")
	s.Name="Lift"..key
	s.SoundId=clip.asset
	s.Volume=0
	s.PlaybackSpeed=rate
	s.Looped=loop==true
	s.Parent=self.gui
	return {it=s,start=clip.start or 0,gain=clip.gain*volume,rate=rate}
end
local function play(self,s,level)
	if not s then return end
	s.it.Volume=math.min(10,s.gain*(level or 1)*loudness(self))
	s.it.PlaybackSpeed=s.rate
	s.it.TimePosition=s.start
	s.it:Play()
end

function Title.new(ctx)
	local gui=Instance.new("ScreenGui")
	gui.Name="Descent"
	gui.ResetOnSpawn=false
	gui.ScreenInsets=Enum.ScreenInsets.None
	gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder=31
	local self=setmetatable({ctx=ctx,gui=gui,level=0,want=0,tick=0,nextDeath=4,letters={},shown={},random=Random.new()},Title)
	local module=script.Parent:FindFirstChild("AudioBank")
	self.bank=module and require(module)

	-- What is left of the cage lamp, and the floors going by outside it.
	local lamp=U.box(gui,"Cage lamp",RGB(196,150,92),0,0,0,0)
	lamp.Size=UDim2.fromScale(1,.72)
	lamp.BackgroundTransparency=1
	local fall=Instance.new("UIGradient")
	fall.Rotation=90
	fall.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.22,.62),NumberSequenceKeypoint.new(1,1)})
	fall.Parent=lamp
	self.lamp,self.glow=lamp,0
	local floor=U.box(gui,"Floor",nil,0,0,0,0)
	floor.AnchorPoint=Vector2.new(.5,.5)
	floor.Size=UDim2.new(.62,0,0,40)
	floor.Visible=false
	-- A landing seen through a cage door: one hard line and its spill, lost at
	-- both ends.
	self.sill={}
	for _,v in {{0,2,.85},{-4,5,.2},{4,6,.24},{-14,14,.05},{14,18,.07}} do
		local f=U.box(floor,"Sill",RGB(178,190,186),0,0,0,0)
		f.AnchorPoint=Vector2.new(0,.5)
		f.Position,f.Size=UDim2.new(0,0,.5,v[1]),UDim2.new(1,0,0,v[2])
		f.BackgroundTransparency=1
		local g=Instance.new("UIGradient")
		g.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.34,0),
			NumberSequenceKeypoint.new(.66,0),NumberSequenceKeypoint.new(1,1)})
		g.Parent=f
		table.insert(self.sill,{f=f,power=v[3]})
	end
	self.floor=floor
	local line=U.type(gui,"Line",U.typed,18,U.quiet,0,0,0,0,true)
	line.Size=UDim2.new(1,-48,0,60)
	line.Position=UDim2.new(0,24,.84,0)
	line.TextWrapped=true
	line.TextTruncate=Enum.TextTruncate.None
	line.Visible=false
	self.line=line

	local sign=U.box(ctx.gui,"Sign",nil,0,0,0,0)
	sign.ZIndex=4
	sign.Visible=false
	self.sign=sign
	for i=1,#WORD do
		local t=U.type(sign,"Tube"..i,U.head,30,RGB(236,226,198),0,0,0,0,true)
		t.Text=WORD:sub(i,i)
		t.TextTruncate=Enum.TextTruncate.None
		local halo=Instance.new("UIStroke")
		halo.Color,halo.Thickness,halo.Transparency=RGB(226,190,128),3,1
		halo.Parent=t
		self.letters[i]={t=t,halo=halo,base=TUBES[i],now=0}
	end
	gui.Parent=ctx.gui.Parent
	self.loops={}
	for _,x in {{"Drive",1.5,.52},{"Room",1.6,.6}} do
		table.insert(self.loops,sound(self,x[1],x[2],x[3],true))
	end
	self.stop=sound(self,"Clunk",2.4,.62)
	self.brake=sound(self,"Skid",.55,.55)
	self.pop=sound(self,"Switch",.55,.7)
	self.leaf=sound(self,"Cloth",.34,1.7)
	self.key=sound(self,"Click",.09,.62)
	-- A fist on plate, from the wrong side of it.
	local dread=script.Parent:FindFirstChild("DreadBank")
	local clips=dread and require(dread).clips
	local mine=self.bank
	if clips and clips.Plate1 and clips.Blow3 then
		self.bank=clips
		self.fist,self.plate=sound(self,"Blow3",2.4,.44),sound(self,"Plate1",1.9,.52)
		self.bank=mine
	else self.fist,self.plate=sound(self,"Impact",2,.45),sound(self,"Clunk",2.4,.5) end
	-- Whatever is read down here is drawn by a part of its own. Hold it until
	-- somebody else says they have it.
	local pages=script.Parent:FindFirstChild("NoteView")
	if pages and not ctx.noteView then self.pages=require(pages).new(ctx) end
	if ctx.veil then ctx.veil:cut(1,10) end
	return self
end

-- Words -----------------------------------------------------------------------
local function say(self,id)
	local voice=self.ctx.voice
	if voice and voice.say then
		local fine,taken=pcall(voice.say,voice,id)
		if fine and taken~=false then return end
	end
	self.line.Text=LINES[id] or ""
	self.line.TextSize=math.round(18*self.ctx.settings.scale)
	self.line.Visible=true
	self.lineLeft=1.1+#self.line.Text*.045
end
local function hush(self)
	local voice=self.ctx.voice
	if voice and voice.stop then pcall(voice.stop,voice) end
	self.line.Visible,self.lineLeft=false,nil
end
local function speaking(self)
	local voice=self.ctx.voice
	return voice~=nil and voice.speaking~=nil and voice.speaking~=false or (self.lineLeft or 0)>0
end

-- The motor ---------------------------------------------------------------------
local function motor(self,want,rate)
	self.want=want
	self.rate=rate or 1
	if want<=0 then return end
	for _,s in self.loops do
		if not s.it.IsPlaying then
			s.it.Volume=0
			s.it.TimePosition=s.start
			s.it:Play()
		end
	end
end
local function turn(self,dt)
	if self.level==0 and self.want==0 then return end
	local pace=if self.want>self.level then .9 else self.release or 1.4
	local step=dt*pace
	self.level=if math.abs(self.want-self.level)<=step then self.want else self.level+(if self.want>self.level then step else -step)
	self.pitch=(self.pitch or 1)+((self.rate or 1)-(self.pitch or 1))*math.min(1,dt*(self.release or 1.4)*2)
	local voice=self.ctx.voice
	local volume=loudness(self)*(1-.55*math.clamp(voice and voice.duck or 0,0,1))
	-- On the way down Dread has a recording of the lift itself, if it is there. One motor.
	local dread=self.ctx.dread
	if self.ctx.intro and dread and dread.rides then volume=0 end
	for _,s in self.loops do
		s.it.Volume=math.min(10,s.gain*self.level*volume)
		s.it.PlaybackSpeed=math.max(.05,s.rate*self.pitch)
		if self.level==0 then s.it:Stop() end
	end
end

-- The ride ----------------------------------------------------------------------
local function landing(self,level)
	if self.landed==level then return end
	self.landed=level
	self.floor.Visible=level>0
	for _,s in self.sill do s.f.BackgroundTransparency=1-s.power*level end
end
-- ClimbView says so for as long as that lift is all there is, and what part of it.
local function climbing(ctx)
	local climb=ctx.climb
	return climb~=nil and climb.on==true
end
local function black(self,alpha,seconds,patience)
	local veil=self.ctx.veil
	if not veil then return end
	if seconds then veil:to(alpha,seconds,patience) else veil:cut(alpha,patience) end
end
-- Any key ends the ride, so no key may also do its ordinary work behind the
-- black. F would put the torch out before it was ever seen.
local K=Enum.KeyCode
local swallowed={K.E,K.F,K.G,K.Q,K.R,K.T,K.C,K.V,K.X,K.H,K.M,K.One,K.Two,K.Tab,K.Space,K.Return,K.KeypadEnter,K.LeftShift,K.RightShift,K.MouseLeftButton,
	K.ButtonA,K.ButtonB,K.ButtonX,K.ButtonY,K.ButtonL1,K.ButtonL2,K.ButtonL3,K.ButtonR1,K.ButtonR2,K.ButtonR3,
	K.DPadUp,K.DPadDown,K.DPadLeft,K.DPadRight}
local function swallow(self,on)
	if on and self.sink==nil then
		local shared=self.ctx.shared
		local ok,sink=pcall(function()
			local c=Instance.new("InputContext")
			c.Name,c.Priority,c.Sink,c.Enabled="Ride",3000,true,false
			local any=Instance.new("InputAction")
			any.Name,any.Type="Any",Enum.InputActionType.Bool
			for _,code in swallowed do
				local b=Instance.new("InputBinding")
				b.Name,b.KeyCode,b.Parent=code.Name,code,any
			end
			any.Parent=c
			c.Parent=if typeof(shared)=="Instance" then shared else self.gui
			return c
		end)
		self.sink=ok and sink or false
	end
	if self.sink then self.sink.Enabled=on end
end
local function unlisten(self)
	if self.skip then self.skip:Disconnect() self.skip=nil end
	swallow(self,false)
end
-- Give the player back. Called on every way out, and harmless to call twice.
local function release(self,catch)
	unlisten(self)
	self.ride,self.dark=nil,nil
	self.glow=0
	self.lamp.BackgroundTransparency=1
	landing(self,0)
	if self.ctx.intro then self.ctx.intro=false end
	self.release=3
	motor(self,0,.2)
	if not catch then self.catch=nil return end
	if self.ctx.send then self.ctx.send("Landed") end
	if self.ctx.settings.reduced or not self.ctx.veil then
		self.catch=nil
		black(self,0,.7)
	else self.catch=0 end
end
local gestures={[Enum.UserInputType.Keyboard]=true,[Enum.UserInputType.MouseButton1]=true,[Enum.UserInputType.MouseButton2]=true,
	[Enum.UserInputType.Touch]=true,[Enum.UserInputType.Gamepad1]=true}
local function begin(self,ride)
	local long=ride==LONG
	if long then
		local count=0
		for _,mate in self.ctx.state.crew or {} do
			if mate.connected then count+=1 end
		end
		if count>1 then ride=CREW end
	end
	unlisten(self)
	hush(self)
	self.ctx.intro=true
	self.catch,self.dark=nil,nil
	self.ride,self.at,self.beat,self.real,self.wait,self.held,self.silent=ride,0,1,0,0,0,0
	self.long=long
	self.travel=0
	black(self,1,nil,PATIENCE)
	swallow(self,true)
	if ride==CREW then
		self.at=self.ctx.state.now or 0
		return
	end
	self.skip=Input.InputBegan:Connect(function(input)
		-- The press that sent the lift down has already happened. Leave the
		-- system menu and the chat box alone.
		if not self.ride or self.real<.35 or not gestures[input.UserInputType] or input.KeyCode==Enum.KeyCode.Escape
			or Input:GetFocusedTextBox() then return end
		self.cutShort=true
	end)
end
local function act(self,beat)
	local kind=beat[2]
	if kind=="ride" then
		self.release=nil
		motor(self,1,1)
		self.lit=true
	elseif kind=="say" then
		self.wait=0
		black(self,1,nil,PATIENCE)
		say(self,beat[3])
	elseif kind=="halt" or kind=="drop" then
		self.release=7
		if kind=="drop" then self.level=math.max(self.level,.5) end
		motor(self,0,.12)
		self.halted=true
		play(self,self.stop)
		play(self,self.brake,.7)
		local eye=self.ctx.eye
		if eye and eye.shake and not self.ctx.settings.reduced then pcall(eye.shake,eye,.5,.5) end
	elseif kind=="dark" then
		self.dark=0
		play(self,self.pop)
	elseif kind=="open" then
		release(self,true)
	end
end
local function furnished(self)
	local shared=self.ctx.shared
	if typeof(shared)~="Instance" then return true end
	-- A saved library comes down the line with the rest of the place, the script that hangs it up
	-- too. Before that is here, one that is not there yet is not one that is not coming.
	local saved=shared:GetAttribute("Library")~=nil
	if saved and not game:IsLoaded() then return false end
	local makes=shared:FindFirstChild("Makes")
	makes=makes and require(makes)
	-- As long as the server has not said whether it may build one, there may be one coming.
	local studio=if makes then makes.client(shared,0) or shared:GetAttribute(makes.Key)==nil else game:GetService("RunService"):IsStudio()
	local skins=workspace:FindFirstChild("Skins_L09")
	local library,kit=shared:FindFirstChild("Models_L09"),shared:FindFirstChild("Models_Kit")
	-- With no models there, or with them switched off, the plain bay is all there will be.
	if skins and (library or studio) and shared:GetAttribute("Plain_L09")~=true then
		-- A saved shelf comes with the place. Once it has loaded nothing more is built.
		local plain=shared:GetAttribute("Plain_Kit")==true
		local all=saved or library and library:GetAttribute("Complete") and (plain or kit and kit:GetAttribute("Complete"))
		for i,name in BAY do
			if plain and name=="DoorJamb" then continue end
			if not skins:FindFirstChild(name) and (i<=5 and not all or library and library:FindFirstChild(name) or kit and kit:FindFirstChild(name)) then
				return false
			end
		end
	end
	local module=script.Parent:FindFirstChild("ClimbSurface")
	local surface=module and require(module)
	if surface and surface.state()=="busy" then
		for _,kind in COATS do
			if table.find(surface.names,kind) and not surface.ready(kind) then return false end
		end
	end
	return true
end
local function waits(self,dt)
	if self.held>=DOORS or furnished(self) then return false end
	self.held+=dt
	black(self,1,nil,PATIENCE)
	local left=math.max(0,1-self.held/DOORS)
	self.release=nil
	motor(self,.04+.2*left,.28+.3*left)
	return true
end
-- He has not come down the line yet.
local function unheard(self,beat,dt)
	local voice=self.ctx.voice
	if self.ride~=LONG or self.silent>=SILENT or not voice or not voice.coming then return false end
	local fine,coming=pcall(voice.coming,voice,beat[3])
	if not fine or not coming then return false end
	self.silent+=dt
	self.held+=dt
	self.at=beat[1]
	black(self,1,nil,PATIENCE)
	return true
end
local function descend(self,dt)
	self.real+=dt
	if (self.cutShort or self.real>=LIMIT-1+self.silent) and self.ride~=DOORSTEP then
		self.cutShort=nil
		if not self.halted then play(self,self.stop,.8) end
		hush(self)
		self.ride,self.beat,self.at,self.halted,self.dark=DOORSTEP,1,0,true,self.dark or 0
	end
	local nextBeat=self.ride[self.beat]
	-- Never talk over the radio, but never wait on it for ever either.
	if self.ride==CREW then self.at=math.max(self.at+dt,self.ctx.state.now or 0)
	elseif nextBeat and self.at+dt>=nextBeat[1] and (nextBeat[2]=="say" or nextBeat[2]=="halt") and speaking(self) and self.wait<HEARD then
		self.wait+=dt
	else self.at+=dt end
	while nextBeat and self.at>=nextBeat[1] do
		if nextBeat[2]=="open" and waits(self,dt) or nextBeat[2]=="say" and unheard(self,nextBeat,dt) then break end
		self.beat+=1
		act(self,nextBeat)
		if not self.ride then return end
		nextBeat=self.ride[self.beat]
	end
	-- Light from the shaft climbs past while the cage drops.
	local calm=self.ctx.settings.reduced
	if self.long and not self.halted then
		self.travel+=dt
		local lane=(self.travel%1.7)/1.7
		self.floor.Position=UDim2.fromScale(.5,1.12-lane*1.24)
		landing(self,if calm then 0 else math.round((.9-.7*math.abs(lane-.5))*20)/20)
	end
	local glow=0
	if self.long and self.lit then
		glow=math.min(1,self.travel/1.4)
		if not calm then glow*=.86+.14*math.noise(self.real*2.3,4.1) end
		if self.dark then
			self.dark+=dt
			-- One brown sag, one last try, gone.
			local d=self.dark
			glow=if calm then math.max(0,1-d/.5) elseif d<.1 then .3 elseif d<.34 then .62 else math.max(0,.62-(d-.34)*2.4)
			if not calm then landing(self,math.max(0,math.round((.5-d)*20)/20)) end
		end
	end
	if math.abs(glow-self.glow)>.012 or glow==0 and self.glow~=0 then
		self.glow=glow
		self.lamp.BackgroundTransparency=1-.2*glow
	end
end

-- The way up ----------------------------------------------------------------------
local function glow(self,value)
	if math.abs(value-self.glow)<=.012 and not (value==0 and self.glow~=0) then return end
	self.glow=value
	self.lamp.BackgroundTransparency=1-.2*value
end
local function arrived(self)
	self.up=nil
	unlisten(self)
	self.level,self.want=0,0
	for _,s in self.loops do s.it:Stop() end
	glow(self,0)
	landing(self,0)
	black(self,1)
end
local function leave(self)
	self.up={at=0}
	self.release=nil
	self.skip=Input.InputBegan:Connect(function(input)
		if not self.up or self.up.at<1.6 or not gestures[input.UserInputType] or input.KeyCode==Enum.KeyCode.Escape
			or Input:GetFocusedTextBox() then return end
		self.cutShort=true
	end)
end
local function ascend(self,dt)
	local ctx,up=self.ctx,self.up
	local before=up.at
	up.at+=dt
	local t=up.at
	local function past(at) return before<at and t>=at end
	-- The page is there already. It waits to be written on.
	local book=ctx.hud and ctx.hud.book
	if book and book.openedAt and ctx.modal=="Result" then
		if book.waiting then book.waiting+=os.clock()-book.openedAt end
		book.openedAt=os.clock()
	end
	if up.walked then
		-- The last line of all is said into the black, and the page is not turned over it.
		local voice=ctx.voice
		if t>=SAID and not (t<LISTENS and voice and voice.closing and voice:closing()) then arrived(self) end
		return
	end
	if self.cutShort then
		self.cutShort=nil
		hush(self)
		arrived(self)
		return
	end
	if past(AWAY.motor) then motor(self,.8,1.18) end
	if past(AWAY.fade) then black(self,1,AWAY.dark) end
	if past(AWAY.quiet) then
		self.release=.9
		motor(self,.24,1.02)
	end
	if past(AWAY.read) then
		say(self,"win")
		up.said=t
	end
	local calm=ctx.settings.reduced
	if not up.struck then
		-- The shaft goes by the other way.
		if t>AWAY.fade and not calm then
			local lane=(t%2.3)/2.3
			self.floor.Position=UDim2.fromScale(.5,-.12+lane*1.24)
			landing(self,math.round((.5-.4*math.abs(lane-.5))*math.min(1,(t-AWAY.fade)/AWAY.dark)*20)/20)
		end
		glow(self,math.clamp((t-AWAY.fade)/AWAY.dark,0,1)*(if calm then .8 else .72+.1*math.noise(t*1.7,2.2)))
		if up.said then
			local since=t-up.said
			if since>=AWAY.least and not speaking(self) and not up.over then up.over=t end
			if since>=AWAY.most then up.over=up.over or t end
			if up.over and t>=up.over+AWAY.knock then
				-- Once.
				up.struck=t
				play(self,self.fist)
				play(self,self.plate)
				self.level,self.want=0,0
				for _,s in self.loops do s.it:Stop() end
				landing(self,0)
				glow(self,0)
				if ctx.eye and ctx.eye.shake then pcall(ctx.eye.shake,ctx.eye,.5,.3) end
			end
		end
	elseif t>=up.struck+AWAY.still then arrived(self) end
end

-- The sign ----------------------------------------------------------------------
local function letter(L,value)
	if math.abs(L.now-value)<.015 then return end
	L.now=value
	L.t.TextTransparency=1-value
	L.halo.Transparency=1-.13*value*value
end
local function sign(self,dt)
	local ctx=self.ctx
	local book=ctx.hud and ctx.hud.book
	local at=book and ctx.modal=="Lobby" and book.sign
	self.sign.Visible=not not at
	if not at then self.drawn=nil return end
	if self.drawn~=at then
		self.drawn=at
		self.sign.Position,self.sign.Size=xy(at.x,at.y),xy(at.w,at.size+8)
		-- The gaps are even, not the letters.
		local wide,total={},0
		for i,L in self.letters do
			wide[i]=Text:GetTextSize(L.t.Text,at.size,U.head,Vector2.new(4*at.size,2*at.size)).X
			total+=wide[i]
		end
		local gap=math.min(at.size*TRACK,(at.w-total-4)/(#WORD-1))
		local x=0
		for i,L in self.letters do
			L.t.TextSize=at.size
			L.t.TextXAlignment=Enum.TextXAlignment.Left
			L.t.Position,L.t.Size=xy(math.floor(x),0),xy(math.ceil(wide[i])+4,at.size+8)
			x+=wide[i]+gap
		end
	end
	self.tick+=dt
	if ctx.settings.reduced then
		for _,L in self.letters do letter(L,L.base) end
		return
	end
	local now=self.tick
	if now>=self.nextDeath then
		self.dying=self.random:NextInteger(1,#WORD)
		self.diedAt=now
		self.out=self.random:NextNumber(.7,2.6)
		self.nextDeath=now+self.out+self.random:NextNumber(3.5,9)
	end
	for i,L in self.letters do
		local value=L.base*(.95+.07*math.noise(now*.9,i*3.7))
		if i==self.dying then
			local d=now-self.diedAt
			if d<.09 then value*=.25 elseif d<.2 then value*=.8 elseif d<self.out then value=.07
			elseif d<self.out+.5 then value*=(d-self.out)*2 else self.dying=nil end
		end
		letter(L,value)
	end
end

-- The two small sounds a page makes: the sheet coming up off the clip, and the
-- keys that print the last words. Nothing on a menu clicks.
local function pages(self)
	local book=self.ctx.hud and self.ctx.hud.book
	local face=if self.ctx.modal and book and not self.fell then book.face else nil
	if face~=self.face then
		if face=="Paper" or self.face=="Paper" and self.phase~="Lost" then play(self,self.leaf,if face=="Paper" then 1 else .55) end
		self.face,self.struck=face,0
	end
	if face~="End" or not book.title then return end
	local at=book.title.MaxVisibleGraphemes or -1
	if at>self.struck and at%2==1 then
		play(self,self.key,self.random:NextNumber(.6,1))
	end
	self.struck=if at<0 then math.huge else at
end

-- Which sequence ------------------------------------------------------------------
local function watch(self)
	local ctx=self.ctx
	local s,p=ctx.state,ctx.me
	if not s or not p then return end
	if s.phase==self.phase and s.epoch==self.epoch then return end
	local before,epoch=self.phase,self.epoch
	self.phase,self.epoch=s.phase,s.epoch
	self.halted,self.lit,self.cutShort=nil,nil,nil
	if self.up then arrived(self) end
	if self.ride then release(self,false) end
	self.catch,self.coming=nil,nil
	local veil=ctx.veil
	local climb,fell=climbing(ctx),self.fell
	self.fell=nil
	if veil then
		veil:behind(s.phase=="Lost" or s.phase=="Won")
		-- There is no page for a fall. It is there, under the black, and nobody reads it.
		if s.phase=="Lost" and climb and veil.gui then veil.gui.DisplayOrder=veil.Order end
	end
	if s.phase=="Active" then
		local elapsed=s.now or 0
		local row=s.night and s.night.climb
		if before~=nil and epoch~=s.epoch and not p.rejoining and not s.paused and (fell or row and row.stage) then
			ctx.intro=false
			self.ridden=true
			motor(self,0)
			black(self,1,nil,HANDED)
			if ctx.send then ctx.send("Landed") end
			return
		end
		-- Walking back into a shift that is already running is not an arrival.
		if before==nil or epoch==s.epoch or p.rejoining or s.paused or elapsed>5 then
			if ctx.intro then ctx.intro=false end
			-- They have been down before, whichever door they came in by.
			self.ridden=true
			motor(self,0)
			if before==nil and p.rejoining and not climb then
				self.coming=0
				black(self,1,nil,ARRIVES+1)
			else black(self,0,.8) end
			return
		end
		begin(self,if not self.ridden then LONG elseif before=="Lost" and s.night then AGAIN else SHORT)
		self.ridden=true
	elseif s.phase=="Lost" then
		-- Nothing at all, first.
		hush(self)
		ctx.intro=false
		self.fell=climb or nil
		self.level,self.want=0,0
		for _,x in self.loops do x.it:Stop() end
		black(self,1)
	elseif s.phase=="Won" and climb and ctx.climb.stage=="Dawn" then
		ctx.intro=false
		self.up={at=0,walked=true}
		black(self,1,WALKED)
	elseif s.phase=="Won" then
		ctx.intro=false
		black(self,0,.2)
		leave(self)
	else
		ctx.intro=false
		hush(self)
		self.release=.7
		motor(self,0)
		black(self,0,1.6)
	end
end
local function reading(self)
	local pages,other=self.pages,self.ctx.noteView
	if pages and other and other~=pages then
		pages:destroy()
		self.pages=nil
	end
	return self.pages
end
function Title:cue(...)
	local pages=reading(self)
	if pages then pages:cue(...) end
end
function Title:early(dt)
	watch(self)
end
function Title:step(dt)
	watch(self)
	local held=reading(self)
	if held then held:step(dt) end
	dt=math.min(dt,.25)
	-- It was found to be on only after the ride had begun.
	if (self.ride or self.catch) and climbing(self.ctx) then release(self,false) end
	if self.ride then descend(self,dt) end
	if self.coming then
		self.coming+=dt
		local fitted=self.ctx.fitted
		-- Not a word means that nobody is fitting anything.
		if fitted or self.coming>=ARRIVES or fitted==nil and self.coming>=1 then
			self.coming=nil
			black(self,0,.8)
		end
	end
	if self.catch then
		self.catch+=dt
		local t,last=self.catch,CATCH[#CATCH]
		if t>=last[1] then
			self.catch=nil
			black(self,0)
		else
			for i=2,#CATCH do
				local a,b=CATCH[i-1],CATCH[i]
				if t<b[1] then black(self,a[2]+(b[2]-a[2])*(t-a[1])/(b[1]-a[1])) break end
			end
		end
	end
	if self.up then ascend(self,dt) end
	if self.lineLeft then
		local size=self.ctx.gui.AbsoluteSize
		local line=self.line
		local height=Text:GetTextSize(line.Text,line.TextSize,line.Font,Vector2.new(math.max(1,size.X-48),4096)).Y+4
		line.Size=UDim2.new(1,-48,0,height)
		line.Position=UDim2.fromOffset(24,math.max(0,math.floor(math.min(size.Y*.84,size.Y-height-8))))
		self.lineLeft-=dt
		if self.lineLeft<=0 then self.lineLeft,self.line.Visible=nil,false end
	end
	turn(self,dt)
	sign(self,dt)
	pages(self)
end
function Title:destroy()
	unlisten(self)
	if self.pages then self.pages:destroy() self.pages=nil end
	self.ride,self.up=nil,nil
	self.ctx.intro=false
	if self.ctx.veil then
		self.ctx.veil:behind(self.phase=="Lost" or self.phase=="Won")
		if self.phase=="Active" then self.ctx.veil:to(0,.3) end
	end
	-- Book prints a plain word when the sign is not there to do it.
	if self.sink then self.sink:Destroy() end
	self.sign:Destroy()
	self.gui:Destroy()
end
return Title
