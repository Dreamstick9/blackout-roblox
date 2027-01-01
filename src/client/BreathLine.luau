-- The breath, for somebody who has never been told about it. One thin line at the bottom of
-- the screen that empties while it is held and fills when it is let go, and a few words that
-- are there every time he is close and not only the first:
--
--   he is close                     he is close. hold SPACE
--   and they walk, or turn a wheel  stop. hold SPACE
--   it is held                      keep holding. he cannot hear you
--   it is held, and they walk       stand still. he hears your steps
--   it is held, and they work       stop working. he hears it
--   it is nearly gone               let go of SPACE. breathe
--   it was let go of in time        good. breathe
--   that is nearly over             he is close. hold SPACE
--   he has gone                     he is gone. you can breathe
--   it ran out                      out of air. he heard you
--
-- When he runs, he runs to the last place that he heard somebody. Whoever that is, and nobody
-- else, reads this instead, and it is larger:
--
--   he is after them                stop. hold C to crouch
--   and they are down there         stay low. hold SPACE
--   it is held                      stay low. keep holding
--   and if they get up too soon     stop. hold C to crouch
--
-- Running is heard in three rooms and he is faster. Somebody low makes no sound with their
-- feet, and he goes past them: tests/sim/chase.luau has what becomes of everybody who does
-- something else. He goes on feeling about there for a while, and so it goes on being said
-- for LOW after that, as long as he is near. Whoever is low by then reads the same words until
-- he has gone or they get up.
--
-- There is always one of them and never two, and whoever does what it says and nothing else
-- is not heard: tests/BreathFollow.luau is somebody who does. Nothing that comes by itself
-- comes before the last one can be read, which is Read seconds. Only what their own hands or
-- feet have done is answered at once.
--
-- Nobody has to keep time with him. What the line shows is what Contracts makes of it, so it
-- is what the server counts. HUD prints says() where its lessons go, so that there is never
-- more than one of those. shown is true for as long as the line is there.
local U=require(script.Parent.Stock)
local Breath={}
Breath.__index=Breath
local xy=UDim2.fromOffset
local clamp,min,floor=math.clamp,math.min,math.floor
-- Studs. NEAR is as far as he has been noticed. HEARD is as far as he hears somebody who
-- stands and breathes, and the way he comes while a hand finds the key. That is said whether
-- he has been noticed or not. ASLEEP he has to be closer. Once it has been said it stays for
-- MORE.
local NEAR,HEARD,PANTED,ASLEEP,MORE=16,14,18,7,4
-- What has to be left of a noise when it gets to him, see Noise in Contracts.
local HEARS=8
-- Seconds of air left when it says to let go, and of quiet left when it says to hold again.
-- Whoever began with less has Hold seconds of it, and Least to let go in.
Breath.Low,Breath.Soon,Breath.Read,Breath.Hold,Breath.Least=2,.8,1.2,1.5,.9
-- How long the last two stay, and how long he has to be away before that is said.
local STAY,AWAY=2.5,1
-- How long he remembers whom he has just been after. His hand goes over somebody low.
local LOW=11
-- And how long they are told to get down. Whoever does not find the key has lungs as well.
local DUCK=3.5
-- Studs a second that is walking, and how long the word about it stays.
local PACE,PACED=3,.6
local FLAT=Vector3.new(1,0,1)
local WIDE=230
-- Busy with somebody, or nobody there to hear.
local deaf={Dormant=true,Chase=true,Plant=true,Lock=true,Pounce=true,Grip=true,Down=true,Stun=true,Retreat=true,Recess=true,Caged=true}
local hunting={Chase=true,Plant=true,Lock=true,Pounce=true,Grip=true,Down=true}
-- What waits for nobody to have read the last one.
local urgent={low=true,gasp=true,steps=true,work=true,stuck=true,duck=true}

function Breath.new(ctx)
	local root=U.box(ctx.gui,"Breath",nil,0,0,WIDE,3)
	root.AnchorPoint=Vector2.new(.5,1)
	root.ZIndex=5
	root.Visible=false
	local back=U.box(root,"Room",U.paper,0,0,0,0)
	back.Size=UDim2.fromScale(1,1)
	back.BackgroundTransparency=1
	local air=U.box(root,"Air",U.paper,0,0,0,0)
	air.AnchorPoint=Vector2.new(.5,0)
	air.Position=UDim2.fromScale(.5,0)
	air.BackgroundTransparency=1
	return setmetatable({ctx=ctx,root=root,back=back,air=air,alpha=0,shown=false,near=false},Breath)
end

local function holding(ctx)
	if ctx.localBreath~=nil then return ctx.localBreath==true end
	return ctx.me.breath==true
end
local function usable(ctx)
	local s,p=ctx.state,ctx.me
	if not s or not p or s.phase~="Active" or s.paused or ctx.stale or p.life~="Up" or p.rejoining then return false end
	local climb=s.night and s.night.climb
	return not (type(climb)=="table" and climb.stage and climb.stage~="")
end
local function within(row,far)
	return row~=nil and row.distance~=nil and not deaf[row.mode] and row.distance<=(if row.mode=="Sleep" then min(far,ASLEEP) else far)
end
local function close(self)
	local ctx=self.ctx
	if self.dark then return true end
	local more=if self.near then MORE else 0
	-- Where he is, and not where he was heard. The building makes his noises without him, close
	-- by and on purpose, and what has been heard is remembered for a while. That may frighten
	-- them, but this line is the one thing in the night that never lies.
	local he=ctx.threat
	if (not ctx.dread or ctx.known) and within(he,NEAR+more) then return true end
	return within(he,(if ctx.me.winded then PANTED else HEARD)+more) and (he.hits or 0)==0
end
-- On somebody, and it may be them. It is no time to say that he is gone.
local function hunts(ctx)
	local he=ctx.threat
	return he~=nil and he.distance~=nil and hunting[he.mode]==true and he.distance<=NEAR*2
end
-- Steps are heard whatever the lungs do, unless they crouch.
local function afoot(self,clock)
	local ctx=self.ctx
	local p=ctx.me
	if p.crouch or p.hide then self.pacedAt=nil return false end
	local body=ctx.player and ctx.player.Character
	local root=body and body:FindFirstChild("HumanoidRootPart")
	if root and (root.AssemblyLinearVelocity*FLAT).Magnitude>PACE then self.pacedAt=clock end
	return self.pacedAt~=nil and clock-self.pacedAt<PACED
end
-- And so is a wheel, and a drawer in a hurry. A quiet hand on a buckle is not.
local function noisy(ctx)
	local hands=ctx.haulView
	local row=ctx.localHold and hands and hands.held
	local he=ctx.threat
	local loud=row and row.state and row.state.loud
	return loud~=nil and he~=nil and he.distance~=nil and loud-he.distance>=HEARS
end
-- The key is still down from before, and only a fresh press counts.
local function stuck(ctx)
	if ctx.settings.latch==true or not ctx.input or not ctx.input.down then return false end
	for _,edge in ctx.input.down do if type(edge)=="table" and edge.breath and not edge.latch then return true end end
	return false
end
-- He is after them, or he was a moment ago and is still about. In a locker it is the lungs
-- that count, and with their hands full nobody gets down.
local function sought(self,clock)
	local p=self.ctx.me
	if p.hunted==true then self.soughtAt=clock return true end
	return self.soughtAt~=nil and clock-self.soughtAt<LOW
end
local function canDuck(ctx)
	local p=ctx.me
	return not p.hide and ctx.rules.canCrouch(p,p.hold~=nil and not p.hold.haul)
end
function Breath:left()
	local ctx=self.ctx
	return if ctx.air then ctx.air() else ctx.rules.airLeft(ctx.me,ctx.now())
end

-- A wheel he hears from a good deal further off than a breath, and once he is in the door he has
-- a few seconds of patience with it and then he runs. So it is said while he is on his way, and
-- whoever has let go is told to leave it alone until he has gone, and then that he has.
local FAR=34
local function drawn(self,clock)
	local ctx=self.ctx
	local he=ctx.threat
	if he and he.distance and not deaf[he.mode] and he.mode~="Sleep" and he.distance<=FAR then
		if noisy(ctx) then self.waits=clock return "work" end
		if self.waits then self.waits=clock return "wait" end
	elseif self.waits then
		if clock-self.waits<STAY and not hunts(ctx) then return "clear" end
		self.waits=nil
	end
	return nil
end

-- Which of those it ought to be now.
local function pick(self,clock)
	local ctx=self.ctx
	local after=sought(self,clock)
	local near=close(self) or ctx.me.hunted==true
	self.near=near
	if near then self.nearAt=clock end
	local away=clock-(self.nearAt or -math.huge)
	local held=holding(ctx)
	local quiet=((ctx.lungs or ctx.me).airTo or 0)-ctx.now()
	if held~=self.held then
		self.held,self.turned=held,true
		if held then self.lowAt=clamp(self:left()-Breath.Hold,Breath.Least,Breath.Low)
		-- Long enough for both: to read that it is safe, and to hold it again.
		else self.restAt=if quiet>=Breath.Read+.5 then clock else nil end
	end
	-- The feet first. It is those that he runs to.
	-- Somebody low who holds it reads the same words for as long as he is there, and not others
	-- for the moment in which he turns from one sound to the next.
	local low=ctx.me.crouch==true
	self.chased=not ctx.me.hide and (near or low and held and away<AWAY) and (after or self.chased==true and low)
	if (ctx.me.crouch==true)~=self.down then
		self.down=ctx.me.crouch==true
		if self.chased then self.turned=true end
	end
	if not self.chased or ctx.me.crouch then self.duckAt=nil
	elseif canDuck(ctx) and not (held and self:left()<=self.lowAt) then
		if held then self.heldAt=clock end
		if noisy(ctx) then return "work" end
		self.duckAt=self.duckAt or clock
		if clock-self.duckAt<DUCK then return "duck" end
	end
	if held then
		self.heldAt=clock
		if self:left()<=self.lowAt then return "low" end
		if not near and away>=AWAY then return if hunts(ctx) then nil else "gone" end
		return if afoot(self,clock) then "steps" elseif noisy(ctx) then "work" else "held"
	end
	if clock<(self.gaspedTo or 0) then return "gasp" end
	if not near then
		local hands=drawn(self,clock)
		if hands then return hands end
		return if not hunts(ctx) and clock-(self.heldAt or -math.huge)<STAY and away>=AWAY and away<AWAY+STAY then "gone" else nil
	end
	if self.restAt and quiet>0 and (quiet>Breath.Soon or clock-self.restAt<Breath.Read) then return "rest" end
	self.restAt=nil
	if noisy(ctx) then self.waits=clock end
	if self.waits then self.waits=clock end
	if stuck(ctx) then return "stuck" end
	return if afoot(self,clock) or noisy(ctx) then "stop" else "want"
end
-- And which it is, for somebody who has to read it. dark is the minute in the lift with the
-- lamps out, when he is there whatever anybody has noticed.
function Breath:kind(dark)
	self.dark=dark==true
	if not usable(self.ctx) then self.near,self.held,self.said,self.soughtAt,self.chased,self.waits=false,nil,nil,nil,false,nil return nil end
	local clock=os.clock()
	self.turned=false
	local kind=pick(self,clock)
	if kind==self.said then return kind end
	local age=clock-(self.saidAt or -math.huge)
	if kind and self.said and not self.turned and not urgent[kind] and age<Breath.Read then return self.said end
	self.said,self.saidAt=kind,clock
	return kind
end
-- The key, or the button on glass.
local function key(ctx,action)
	if ctx.mode()=="Touch" then return if action=="Crouch" then "Low" else "Breath" end
	local cap=if ctx.keys then ctx.keys:label(ctx.mode(),action or "Vault") else action or "Breath"
	return '<font face="RobotoMono">'..cap:upper().."</font>"
end
function Breath:says(dark)
	local ctx=self.ctx
	local kind=self:kind(dark)
	if not kind then return nil end
	local tap=ctx.settings.latch==true
	local press=if not tap then "hold " elseif ctx.mode()=="Touch" then "tap " else "press "
	if kind=="duck" then
		-- On a pad it is the thumb that has to hold the breath next, and so a tap is enough.
		local thumb=ctx.mode()=="Gamepad" and (not ctx.keys or ctx.keys:gripTap("Crouch"))
		return "stop. "..(if thumb then "press " else press)..key(ctx,"Crouch").." to crouch"
	elseif self.chased and ctx.me.crouch and (kind=="want" or kind=="stop") then return "stay low. "..press..key(ctx)
	elseif self.chased and ctx.me.crouch and kind=="held" and not tap then return "stay low. keep holding"
	elseif kind=="want" then return "he is close. "..press..key(ctx)
	elseif kind=="stop" then return "stop. "..press..key(ctx)
	elseif kind=="held" then return if tap then "good. he cannot hear you" else "keep holding. he cannot hear you"
	elseif kind=="steps" then return "stand still. he hears your steps"
	elseif kind=="work" then return "stop working. he hears it"
	elseif kind=="wait" then return "wait. he is listening"
	elseif kind=="clear" then return "he is gone. go on"
	elseif kind=="low" then return (if tap then press else "let go of ")..key(ctx)..". breathe"
	elseif kind=="stuck" then return "let go of "..key(ctx)..". then hold it again"
	elseif kind=="rest" then return "good. breathe"
	elseif kind=="gone" then return "he is gone. you can breathe" end
	return "out of air. he heard you"
end

function Breath:cue(kind,_,detail)
	local me=self.ctx.me
	-- Legs that give out gasp as well, and that has nothing to do with this.
	if kind=="Gasp" and me and tostring(detail)==tostring(me.slot) and os.clock()-(self.heldAt or -math.huge)<1 then
		self.gaspedTo=os.clock()+STAY
	end
end

function Breath:step(dt)
	local ctx=self.ctx
	local on=usable(ctx) and not ctx.modal and not ctx.biteCamera and ctx.intro~=true
	local full=ctx.rules.Air
	local left,held=full,false
	if on then left,held=clamp(self:left(),0,full),holding(ctx) end
	local near=on and self.near
	local show=on and (held or near or left<full-.05)
	local goal=if show then (if held then 1 elseif near then .8 else .5) else 0
	self.alpha+=clamp(goal-self.alpha,-dt/.35,dt/.15)
	self.shown=self.alpha>0
	local root=self.root
	if root.Visible~=self.shown then root.Visible=self.shown end
	if not self.shown then return end
	local size=ctx.gui.AbsoluteSize
	-- The legs have their line right under this one, and a word beside it. That one goes up
	-- with the size of the type, and so does this.
	local wide=floor(min(WIDE,size.X*.34))
	local touch=ctx.mode()=="Touch"
	local over=touch and size.X>size.Y and size.X>=568 and size.Y>=320
	local y=size.Y-(if over then 6 elseif touch then 13 else floor((if size.Y<480 then 9 else 14)*math.max(1,ctx.settings.scale or 1)))
	if self.wide~=wide or self.x~=size.X or self.y~=y then
		self.wide,self.x,self.y=wide,size.X,y
		root.Size,root.Position=xy(wide,3),xy(floor(size.X*.5),y)
	end
	-- It goes in from both ends, so there is no need to look at it to see how much is left.
	self.air.Size=UDim2.fromScale(left/full,1)
	local low=held and left<=(self.lowAt or Breath.Low)
	local resting=not held and ((ctx.lungs or ctx.me).airTo or 0)>ctx.now()
	local colour=if low then U.wound elseif resting then U.verde else U.paper
	if self.air.BackgroundColor3~=colour then self.air.BackgroundColor3=colour end
	local beat=if low and not ctx.settings.reduced then .75+.25*math.sin(os.clock()*12) else 1
	self.air.BackgroundTransparency=1-.9*self.alpha*beat
	self.back.BackgroundTransparency=1-(if ctx.settings.contrast then .4 else .16)*self.alpha
end
function Breath:destroy() self.root:Destroy() end
return Breath
