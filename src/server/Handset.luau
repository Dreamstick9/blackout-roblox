-- Where she was when she let go of it. Dee read the code into a handset she had carried off
-- with her, and the last number is on the card in its case. It hangs on its cord by the power
-- board of one room, by the seed and never the one of last night, and turns. The line to the
-- set in Security is still open, and what is on it is that room: water into a pan, an engine
-- ticking over, a chain, hangers on a rail. Whoever has been in there can say which it is, and
-- whoever has not can go and listen, because the room really sounds like that.
--
-- One hand picks it up, for as long as it is held. By then the number can be read, and
-- Broadcast is told. It goes both ways: HandsetView has what is heard at either end, from
-- where everybody really is. With it at the ear there is not much of one's own room left.
--
-- Nobody is stuck for want of a good ear. After a while Dispatch says which room, and after a
-- longer one he says the number.
--
--   at        where it hangs. room is which room that is
--   near()    whether anybody could hear something that came out of it
--   say(kind) "Palms", "Breath" and "Hello": he is at the other end of it
local Broadcast=require(script.Parent.Broadcast)
local Handset={}
Handset.__index=Handset
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local UP=Vector3.yAxis
-- What there is to hear in each of them, and where that comes from.
Handset.Rooms=table.freeze({
	L03=table.freeze({sound="b_generator_run",from=V(82,9,-106)}),
	L04=table.freeze({sound="b_pan_drip",from=V(5.4,2.2,76.8)}),
	L09=table.freeze({sound="b_chain_loose",from=V(-88.9,15.2,23.84)}),
	L01=table.freeze({sound="place_hangers",from=V(-87.85,12.4,-90)}),
})
-- For one person, and for more. A rail of clothes is a long way off and hard to tell.
local FEW,MANY={"L03","L04","L09"},{"L03","L04","L09","L01"}
-- From the middle of the board: its case is bolted to the side of the housing that the first
-- aid box is not on, and the handset hangs under that, in front, where a hand can have it.
local CASE,HANGS=C(2.12,.42,.60),V(2.12,-1.12,.12)
-- What a hand does with it: off the cord and up to the right side of a head, clear of the card.
local LIFT,WAY,FAR={.6,.4},V(-.95,1.45,-1),2
-- Studs. To read four boxes on a card, and to hear a small speaker that nobody is holding.
local READS,HEARS=9,15
-- Seconds with three numbers and no fourth.
local ROOM,NUMBER=75,150
Handset.Reads,Handset.Hears,Handset.Room,Handset.Number=READS,HEARS,ROOM,NUMBER

-- Every room of the few comes once before any of them comes again, in an order of its own, and
-- the first of those is never the last of the ones before.
local function order(list,block)
	local state=(block*7919+61*104729+17)%2147483646+1
	local function roll(first,last)
		state=state*48271%2147483647
		return first+state%(last-first+1)
	end
	for _=1,3 do roll(0,1) end
	local out=table.clone(list)
	for i=#out,2,-1 do
		local j=roll(1,i)
		out[i],out[j]=out[j],out[i]
	end
	return out
end
function Handset.pick(seed,size)
	local list=if size>1 then MANY else FEW
	seed=math.floor(math.abs(seed or 0))
	local n=#list
	local block,i=seed//n,seed%n+1
	local now=order(list,block)
	if block>0 and now[1]==order(list,block-1)[n] then now[1],now[2]=now[2],now[1] end
	return now[i]
end

-- The thing itself --------------------------------------------------------------------------
-- Plain, and worn like the rest. Everything in it has a name, so that something better can
-- take its place.
local function furnish(kit,base,kind)
	local P,M=kit.paint,Enum.Material
	local dark=kit.shade(P.black,1.15)
	local s=kit.open("Handset",base,5)
	-- A field case of webbing and pressed steel on two bolts. The lid hangs down open.
	local function box(name,size,cf,color,material) return s:box(name,size,CASE*cf,color,material) end
	box("Strap",V(1.02,.09,.40),C(0,.46,.02),P.iron)
	box("Strap",V(1.02,.09,.40),C(0,-.46,.02),P.iron)
	box("Case",V(.94,1.16,.32),C(0,0,.02),P.olive,M.Fabric).CastShadow=true
	box("Edge",V(.98,.05,.36),C(0,.59,.02),kit.shade(P.olive,.7),M.Fabric)
	box("Lid",V(.92,.05,.34),C(0,-.63,-.24)*A(math.rad(24),0,0),kit.shade(P.olive,.86),M.Fabric)
	for _,x in {-.36,.36} do box("Tab",V(.12,.22,.03),C(x,-.52,-.16),kit.shade(P.walnut,1.1),M.Fabric) end
	box("Socket",V(.16,.14,.10),C(-.33,-.40,-.16),P.iron)
	local lamp=s:disc("Lamp",.035,.03,CASE*C(.36,-.38,-.155),Color3.fromRGB(70,24,18),M.SmoothPlastic)
	lamp:SetAttribute("Lit",Color3.fromRGB(255,62,34))
	-- The card, behind a strip of tape. Whoever wrote on it had a wet thumb by the end.
	local card=box("Card",V(.80,.56,.02),C(0,.16,-.155)*A(0,0,math.rad(-2)),P.bone,M.Cardboard)
	local ui=kit.sheet(card,190,nil,.9,20)
	local head=kit.words(ui,"MED. CABINET",15,Color3.fromRGB(74,66,52),Enum.Font.SpecialElite,Vector2.new(.5,.15))
	head.Name="Head"
	for i=1,4 do
		local at=Vector2.new(.13+(i-1)*.247,.60)
		local frame=Instance.new("Frame")
		frame.Name="Box"..i
		frame.AnchorPoint,frame.Position,frame.Size=Vector2.new(.5,.5),UDim2.fromScale(at.X,at.Y),UDim2.fromScale(.21,.56)
		frame.BackgroundTransparency=1
		local edge=Instance.new("UIStroke")
		edge.Color,edge.Thickness,edge.Transparency=Color3.fromRGB(96,84,64),1.6,.2
		edge.Parent=frame
		frame.Parent=ui
		if i<4 then
			-- Four strokes of what was a number, all dragged the one way.
			for n=1,5 do
				kit.stroke(ui,at.X*152+s:pick(i*9+n,9)-4,at.Y*106+(n-3)*8,20+s:pick(i*7+n,12),6+s:pick(n+i,4),-12+s:pick(i+n*3,9),Color3.fromRGB(70,68,78),.42+.09*n)
			end
		else
			local ink=kit.words(ui,"",48,Color3.fromRGB(30,30,40),Enum.Font.PermanentMarker,at,3)
			ink.Name="Last"
		end
	end
	box("Tape",V(.30,.10,.012),C(-.22,.45,-.168)*A(0,0,math.rad(9)),P.tape,M.Fabric)
	-- What she was talking into. It hangs from the lower end of its cord by the mouth of it.
	local set=s:child("Receiver")
	local at=C(HANGS)
	local grip=s:post("Grip",.085,.62,at,dark,M.SmoothPlastic,set)
	grip.CastShadow=true
	s:mover(set,grip,"Slide",WAY.Unit,FAR)
	for _,y in {.38,-.38} do
		s:disc("Cup",.18,.13,at*C(0,y,-.07),dark,M.SmoothPlastic,set)
		s:disc("Rose",.115,.02,at*C(0,y,-.145),kit.shade(P.iron,.8),M.Metal,set)
	end
	s:box("Neck",V(.13,.12,.12),at*C(0,.31,-.02),dark,M.SmoothPlastic,set)
	s:box("Neck",V(.13,.12,.12),at*C(0,-.31,-.02),dark,M.SmoothPlastic,set)
	-- Rubbed bare where a thumb was, all night long.
	s:post("Worn",.089,.2,at*C(0,-.04,0),kit.shade(P.black,1.9),M.SmoothPlastic,set)
	s:box("Label",V(.11,.26,.012),at*C(0,.05,.088),P.tape,M.Fabric,set)
	set:SetAttribute("Handle",s.base*C(HANGS)*C(0,0,-.2))
	s:point("Hand",at*C(0,0,-.09),grip)
	s:point("Cord",at*C(0,.5,0),grip)
	-- Five lengths of coiled flex. The other end draws them to wherever the thing is.
	local from,to=(CASE*C(-.33,-.48,-.16)).Position,(at*C(0,.5,0)).Position
	for i=1,5 do
		s:rod("Flex"..i,from:Lerp(to,(i-1)/5),from:Lerp(to,i/5),.036,P.coal,M.Rubber)
	end
	s.model:SetAttribute("Flex",s.base*C(from))
	s.model:SetAttribute("Sound",kind)
	return s.model
end
-- By the set in Security, on the hook where it belongs.
local function cradle(kit,base)
	local P,M=kit.paint,Enum.Material
	local s=kit.open("HandsetCradle",base,6)
	s:rod("Hook",V(-1.28,2.55,-.1),V(-1.50,2.55,-.1),.035,P.iron)
	s:box("Loop",V(.05,.72,.10),C(-1.50,2.18,-.1),kit.shade(P.walnut,.8),M.Fabric)
	s:box("Loop",V(.05,.60,.10),C(-1.72,1.98,-.1)*A(0,0,math.rad(14)),kit.shade(P.walnut,.7),M.Fabric)
	s:box("Cup",V(.34,.10,.26),C(-1.62,1.70,-.1),kit.shade(P.walnut,.75),M.Fabric)
	s:disc("Buckle",.05,.03,C(-1.50,2.30,-.16),P.brass)
	s:plate("Tag",V(.62,.34,.015),C(-1.74,2.34,-.20)*A(0,math.rad(8),math.rad(-5)),"PORTABLE\nDEE HAS IT",.095,P.bone,P.ink,Enum.Font.SpecialElite)
	return s.model
end
Handset.furnish,Handset.cradle=furnish,cradle

-- What only she could have read out, and all of it is known.
local function three(self)
	local night=self.ctx.night
	local dial=night.dial
	-- Put away, it has no say in anything.
	if night.handset~=self or self.act~=3 or not dial or self.facts.digits or not dial.heard or dial.heard[4] then return false end
	return dial.heard[1] and dial.heard[2] and dial.heard[3] and true or false
end

function Handset.new(ctx)
	local self=setmetatable({ctx=ctx,act=0,since=nil},Handset)
	self.kit=Broadcast.optional("NightShellKit")
	-- After a fall Dispatch is plain about whatever they are at. About the set there is nothing
	-- more to be said once they have all three out of it.
	local night=ctx.night
	local plain=night.plain
	night.plain=function(n)
		if three(self) then return nil end
		return plain(n)
	end
	return self
end

local function clear(self)
	Broadcast.ungrip(self.ctx,"Handset")
	self.row,self.up,self.told=nil,false,nil
end
local function drop(self)
	if self.model then self.model:Destroy() self.model=nil end
	if self.hook then self.hook:Destroy() self.hook=nil end
end

function Handset:save()
	if not self.room then return "" end
	local saved="room="..self.room..";"
	if three(self) and self.waited>0 then
		saved..=("wait=%.17g;"):format(self.waited)
	end
	return saved
end

-- It has been there since twenty to ten. Nobody can do anything with it before the third act.
local function hang(self)
	local ctx=self.ctx
	local kept=string.match(ctx.night.kept.Handset or "","room=(L%d%d);")
	local room=if kept and Handset.Rooms[kept] then kept else Handset.pick(ctx.seed or ctx.night.seed,ctx.night.size)
	if self.room==room and self.model and self.model.Parent then return end
	drop(self)
	self.room=room
	local panel=ctx.handles["Panel"..room]
	assert(panel,"No board in "..room)
	local cf=panel.CFrame
	self.base=CFrame.lookAt(cf.Position,cf.Position+cf.LookVector)
	self.at=(self.base*C(HANGS)).Position
	self.home=self.base*C(HANGS)*C(0,0,-.2)
	if not self.kit then return end
	local ok,model=pcall(furnish,self.kit,self.base,Handset.Rooms[room].sound)
	if ok then
		model:SetAttribute("From",Handset.Rooms[room].from)
		model.Parent=ctx.world.Scenery
		self.model=model
	else warn("[BLACKOUT] "..tostring(model)) end
	local radio=ctx.world.Scenery:FindFirstChild("Radio")
	local base=if radio and radio:IsA("Model") then radio.WorldPivot else nil
	if base then
		local fine,hook=pcall(cradle,self.kit,base)
		if fine then
			hook.Parent=ctx.world.Scenery
			self.hook=hook
		else warn("[BLACKOUT] "..tostring(hook)) end
	end
end

local function lift(self)
	local ctx=self.ctx
	local part=Broadcast.grip(ctx,"Handset",self.home,self.room)
	self.row=ctx.haul:add("Handset",{solver="Slide",part=part,catch=false,ends=false,hands=1,seconds=LIFT[1],hurried=LIFT[2],
		label="Pick it up",room=self.room})
end

function Handset:stage(act,facts)
	local ctx=self.ctx
	if self.epoch==ctx.epoch and self.act==act then return end
	-- A new night may have another room.
	if act<3 and self.seed~=ctx.seed then self.room=nil end
	self.seed,self.epoch,self.act,self.facts=ctx.seed,ctx.epoch,act,facts
	clear(self)
	hang(self)
	self.last=nil
	self.waited,self.saidAt=0,nil
	if act~=3 then return end
	-- Broadcast has already restored the pad. Older saves kept only the room.
	if three(self) then
		local saved=ctx.night.kept.Handset or ""
		local waited=tonumber(saved:match("^room="..self.room..";wait=([^;]+);$") or "")
		if waited and waited>=0 and waited<NUMBER then self.waited=waited end
	end
	lift(self)
end

local function each(self,within,fn)
	for _,p in self.ctx.crew do
		if p.connected and p.life=="Up" and p.root and p.root.Parent and not p.hide then
			local d=(p.root.Position-self.at).Magnitude
			if d<=within then fn(p,d) end
		end
	end
end
function Handset:near()
	local any=false
	each(self,HEARS,function() any=true end)
	return any
end

-- He is at the other end. The palms and the breath belong to whoever draws the line. The word
-- goes to those who can hear it, out of the thing itself, or at the side of the head that has it.
function Handset:say(kind)
	local ctx=self.ctx
	ctx.emit("Line",self.at,kind)
	ctx.trace("Line",kind)
	if kind~="Hello" then return end
	local hand=self.row and self.row.hands[1]
	each(self,HEARS,function(p)
		ctx.private(p,"Mimic",if hand and hand.p==p then p.root.Position+UP*1.5+p.root.CFrame.RightVector*.7 else self.at,"help")
	end)
end

-- Seconds of having three and not the fourth. Whoever has it at the ear is on their way.
local function help(self,dt)
	local ctx=self.ctx
	if not three(self) then self.waited=0 return end
	-- What Dispatch has to say about the set is no good to them now.
	ctx.night:progress()
	local up=false
	for _,p in ctx.crew do if p.connected and p.life=="Up" then up=true end end
	if not up then return end
	-- Only crossing a threshold speaks. Restoring elapsed time must not replay a cue.
	local before=self.waited
	self.waited+=dt
	if before+1e-6<ROOM and self.waited+1e-6>=ROOM then
		self.told,self.saidAt="room",ctx.now
		ctx.trace("Handset","Told the room")
		ctx.dirty=true
	elseif before+1e-6<NUMBER and self.waited+1e-6>=NUMBER then
		self.told,self.saidAt="number",ctx.now
		ctx.trace("Handset","Told the number")
		ctx.dirty=true
		ctx.night.dial:found(nil)
	end
end

function Handset:tick(dt)
	local ctx=self.ctx
	if self.act~=3 or not self.at then return end
	local row=self.row
	local hand=row and row.hands[1]
	-- A number on a card is known to whoever has stood in front of it, and to nobody else.
	if not self.last then
		each(self,READS,function(p) if p.room==self.room then self.last=string.sub(ctx.night.code,4,4) ctx.dirty=true end end)
	end
	if row then
		if not hand then
			-- Nobody is holding it up.
			if row.at>0 then ctx.haul:set("Handset",0) end
			if self.up then self.up=false ctx.emit("Line",self.at,"Down") end
		elseif row.at>=1-1e-3 and not self.up then
			self.up=true
			self.last=string.sub(ctx.night.code,4,4)
			ctx.emit("Line",self.at,"Up")
			if ctx.night.dial then ctx.night.dial:found(hand.p) end
		end
	end
	help(self,dt)
end

-- last is there once somebody has been near enough to read it. told is what Dispatch has said
-- of it, and at is when.
function Handset:snapshot()
	if not self.room then return nil end
	return {room=self.room,sound=Handset.Rooms[self.room].sound,live=self.act==3,last=self.last,
		told=self.told,at=self.saidAt,code=if self.told=="number" then self.ctx.night.code else nil}
end

return Handset
