-- What there is to know about the torch, said once and then left alone.
-- A fifth left, and a twentieth: one short nod of the light and a line with the key that
-- charges it. A cracked glass says so the day it happens. Whoever has had it switched off for
-- a while in the dark is told the key, twice in all. While a hand is on the crank there
-- are four small bars under the middle of the view, the same four as on the torch itself,
-- and when they are full it is full. Nothing else, and nothing at all the rest of the time.
--
-- ControlsLamp drives it. The line is written by the HUD among its other lessons, which is
-- how it never lies across one of them: due() names the occasion, words() are the words.
local U=require(script.Parent.Stock)
local Sign={}
Sign.__index=Sign
local clamp,min,max,sin,pi=math.clamp,math.min,math.max,math.sin,math.pi
-- What is left when it is said, and how far up it has to be wound before it counts again.
local LOW,LAST,OVER=.2,.05,.03
Sign.Low,Sign.Last=LOW,LAST
-- How long the nod takes and how deep it goes. How long the news of a cracked glass keeps.
local NOD,BOW=.55,.42
local NEWS=25
-- Switched off, in the dark, for this long: a thumb on the wrong key, more often than not.
local UNLIT,TOLD=6,2
-- He would hear it being wound.
local EARSHOT=16
-- Four bars, their size and the gap.
local BARS,WIDE,TALL,GAP=4,22,3,5
-- What takes both hands, as the server has it in Hands.
local BOTH={Stripes=true,Dots=true,Bars=true,Case=true}
-- How long a full torch is looked at.
local DONE=.9

function Sign.new(ctx)
	local self=setmetatable({ctx=ctx,rank=0,count=0,alpha=0,offs=0,drawn={}},Sign)
	ctx.torchSign=self
	return self
end

-- The charge as the hand on the crank feels it. The other end counts from when it heard, so
-- the first tenths are made up here, and it never goes back while it is being turned.
function Sign:level(me,cell:number,turning:boolean,clock:number):number
	if not turning then
		self.from=nil
		return cell
	end
	local most=if me.torch=="Cracked" then .5 else 1
	if not self.from then self.from,self.since,self.top=cell,clock,cell end
	local felt=cell
	if me.winding~=true then felt=min(most,self.from+(clock-self.since)/self.ctx.rules.WindTime) end
	self.top=max(self.top,felt)
	return self.top
end

-- One nod, down and up again.
function Sign:nod(clock:number):number
	local t=clock-(self.nodAt or -math.huge)
	return if t<NOD then 1-BOW*sin(pi*t/NOD)^2 else 1
end

-- The name of what there is to say, if there is anything. The same name is the same news.
function Sign:due():string?
	local ctx=self.ctx
	if self.crackAt and os.clock()-self.crackAt<NEWS then return "crack"..self.count end
	if self.turning or not self.up or self.rank==0 and not self.dark then return nil end
	local t=if ctx.dread then ctx.known else ctx.threat
	if t and t.distance and t.distance<=EARSHOT and t.mode~="Dormant" then return nil end
	return if self.dark then "off"..self.offs else "low"..self.count
end
-- Are they being told to hold the key right now? Then a tap on it is somebody who has read
-- the word and not the first half of it, and the last thing they want is the light to go out.
function Sign:asking():boolean
	local row=self.ctx.hud and self.ctx.hud.teaching
	return row~=nil and row.id=="torch" and not self.dark and self.rank>0
		and not (self.crackAt and os.clock()-self.crackAt<NEWS)
end
function Sign:words(me):string
	local ctx=self.ctx
	if self.crackAt and os.clock()-self.crackAt<NEWS then return "the torch is cracked. it holds half a charge" end
	local touch=ctx.mode()=="Touch"
	if self.dark then return if touch then "Light turns the torch on" else U.keyed(ctx,"Light","turns the torch on") end
	local how=if touch then "hold Light to charge it" else U.keyed(ctx,"Light","to charge it",nil,true)
	-- That takes both hands.
	if me.hand and (BOTH[me.hand] or ctx.rules.isGlass(me.hand)) then
		how=if touch then "drop it, then hold Light to charge" else U.keyed(ctx,"Drop","set it down, then charge it")
	end
	return (if self.rank==2 then "the torch is nearly empty     " else "the torch is low     ")..how
end

local function build(self)
	local small=U.box(self.ctx.gui,"Torch charge",nil,0,0,BARS*WIDE+(BARS-1)*GAP,TALL)
	small.AnchorPoint,small.Position=Vector2.new(.5,0),UDim2.new(.5,0,.5,0)
	small.ZIndex,small.Visible=5,false
	self.bars={}
	for i=1,BARS do
		local x=(i-1)*(WIDE+GAP)
		local back=U.box(small,"Rest"..i,U.fog,x,0,WIDE,TALL)
		local fill=U.box(small,"Lit"..i,U.paper,x,0,0,TALL)
		fill.ZIndex=2
		self.bars[i]={back=back,fill=fill}
	end
	self.frame=small
end
local function hide(self)
	self.alpha,self.untilAt=0,nil
	if self.frame and self.frame.Visible then self.frame.Visible=false end
end
function Sign:away()
	hide(self)
	self.rank,self.from,self.crackAt,self.cracked,self.turning,self.up=0,nil,nil,nil,false,false
	self.offAt,self.dark=nil,false
end

local function gauge(self,level,h)
	local ctx=self.ctx
	local cap=if h.cracked then .5 else 1
	if h.turning then self.untilAt=h.clock+(if level>=cap-.02 then DONE else .25) end
	-- Nobody can turn it in the lift, and it does not go down in there.
	local on=self.untilAt~=nil and h.clock<self.untilAt and not ctx.modal and not ctx.biteCamera and ctx.gui~=nil
		and not (ctx.climb and ctx.climb.on)
	self.alpha=clamp(self.alpha+(if on then h.dt/.1 else -h.dt/.3),0,1)
	if self.alpha<=0 then return hide(self) end
	if not self.frame then build(self) end
	local frame=self.frame
	if not frame.Visible then frame.Visible=true end
	-- Under the word that is under the sight. On glass, and in a low window, the next line
	-- begins right below that.
	local small=ctx.gui.AbsoluteSize.Y<480
	local y=(if small then 20 else 26)+math.round(22*(ctx.settings.scale or 1))
		+(if small or ctx.mode()=="Touch" then 1 else 10)
	if y~=self.y then self.y=y frame.Position=UDim2.new(.5,0,.5,y) end
	local a=math.floor(self.alpha*20+.5)/20
	for i,bar in self.bars do
		local part=math.floor(clamp(level*BARS-(i-1),0,1)*WIDE+.5)
		-- Half of a cracked one is not there to be filled.
		local there=(i-1)/BARS<cap
		local key=part+a*1000+(if there then 0 else 5000)
		if self.drawn[i]==key then continue end
		self.drawn[i]=key
		bar.fill.Size=UDim2.fromOffset(part,TALL)
		bar.fill.BackgroundTransparency=1-.9*a
		bar.back.BackgroundTransparency=1-(if there then .5 else .12)*a
	end
end

-- h: lit, turning, cracked, up, dt, clock.
function Sign:step(me,cell:number,h)
	self.up=h.up and not me.hide
	self.turning=h.turning
	-- Somebody who comes back with it broken knows.
	if h.cracked and self.cracked==false then self.count+=1 self.crackAt=h.clock
	elseif not h.cracked then self.crackAt=nil end
	self.cracked=h.cracked
	local rank=if cell<=0 then self.rank elseif cell<=LAST then 2 elseif cell<=LOW then 1 else 0
	if cell<=0 then
		-- There is a lesson of its own for an empty one, and it comes back.
		self.rank=0
	elseif rank>self.rank and h.lit and not h.turning then
		self.rank=rank
		self.count+=1
		self.nodAt=h.clock
	elseif rank<self.rank and cell>(if self.rank==2 then LAST else LOW)+OVER then self.rank=rank end
	-- Off, with something in it, and nothing else to see by.
	local g=self.ctx.state and self.ctx.state.grid
	local lit=g~=nil and (g.wards~=nil and g.wards[me.room] or g.machines~=nil and g.machines[me.room])
	if h.lit or cell<=0 or h.turning or not self.up or lit then self.offAt,self.dark=nil,false
	else
		self.offAt=self.offAt or h.clock
		if not self.dark and self.offs<TOLD and h.clock-self.offAt>=UNLIT then self.offs+=1 self.dark=true end
	end
	gauge(self,if h.turning then self.top or cell else cell,h)
end

function Sign:destroy()
	if self.frame then self.frame:Destroy() self.frame=nil end
	if self.ctx.torchSign==self then self.ctx.torchSign=nil end
end
return Sign
