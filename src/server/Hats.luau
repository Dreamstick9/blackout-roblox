-- Four hats in a row by his bed, and an empty place. He counts them in his sleep, over and
-- over: a tick of the band for each hat, and then his hand pats the floor where there is
-- none. He never counts himself. Out of the fan comes the pass that says MARSH, FOREMAN, and
-- it belongs in that place.
--
--   The count    the first one six seconds after somebody has come near, and after that every
--                half a minute for as long as somebody is there. For nine seconds the wrist is
--                away from them: no new hand can take the strap, and one already on it
--                keeps its place until the count ends. His fingers drum for a moment first. And he
--                listens to himself: a step or a piece of glass is worth a quarter
--   The number   is wrong, and each time he sleeps a little less deeply for it
--   The pass     laid down in the empty place. He counts once more, and it comes to five. One
--                long breath. After that a strap takes half as long, a quiet one does not wake
--                him, he does not turn over and he does not count again
--
-- Nobody needs the pass. Without it the bed is what it always was.
--
--   What he keeps  before the first of the hats stand the clock that they rang for him in the hall, and
--                up to three tins that they left lying. The clock is wound, and it goes. He
--                has brought them while nobody was looking, some time after he has lain down,
--                and only what nobody has any more: never out of a hand, and never from beside
--                anybody. It is the clock itself. Whoever wants it back can take it
--
-- The pass itself is cargo with the id Pass, made like the band in Nest. It rides in a pocket
-- and can be set down. For Cage: found(p, where, room), out of the fan and into somebody's
-- pocket, or onto the floor there if p is nil. For everybody: pass, true once it lies in the
-- row, and counting(), true while his hand is on the hats.
--
-- Cues: HatDrum(wrist) his fingers, a moment before. HatCount(the first hat, how) with Aloud
-- the first time in a night, Quiet, or Five. When each hat is touched is in Hats.Beats, and in
-- the state count.at is when it began. HatPass(place, slot) it lies there. Handle: HatPass.
local Hats={}
Hats.__index=Hats
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local UP=Vector3.yAxis
local FLAT=V(1,0,1)
local ROOM,ITEM,PLACE="L07","Pass","HatPass"

-- The clock is next to the hats and the tins are beyond it. He takes nothing from nearer to
-- anybody than this, and nobody has to see it happen.
local CLOCK,TINS,BESIDE,SIGHT={0,"Clock"},{-1,-2,-3},24,.25

-- Seconds from the beginning. He says it at .94 of what he once said it at, and the hand is on
-- the hat as the word begins. Then twice on the bare floor, and a hat that has come tonight.
local BEATS={hats={0,1.86,3.90,5.94},pats={7.4,8.1},friend=8.75,five=8.2}
Hats.Beats=BEATS
local WINDOW,DRUM=9,1.2
local FIRST,NEAR,GAP=6,14,{25,35}
-- What a count that is wrong is worth to a sleeper, and the most that all of them are.
local LIGHTER,LIGHTEST=.06,.35
-- With the pass there: how long until he begins, and the one breath after it.
local AFTER,DEEP=3,6
local QUIET,HURRIED=2.2,.9
-- How long he waits for a scene to be over that somebody else is in the middle of.
local STILL=4

local DEF=table.freeze({label="works pass",size=V(.6,.1,.8),grip=V(0,.14,0),family="Fuse",hold=.25,quiet=true})
Hats.Pass=DEF

local function optional(name)
	local folder=script.Parent
	local module=if typeof(folder)=="Instance" then folder:FindFirstChild(name) else folder[name]
	if not module then return nil end
	local ok,result=pcall(require,module)
	if ok then return result end
	warn("[BLACKOUT] "..name.." / "..tostring(result))
	return nil
end
local function up(p)
	return p and p.connected and p.life=="Up" and p.root and p.root.Parent
end

-- Where its bed is, if whoever built the furniture has not come in.
local BED=CFrame.lookAt(V(82.5,12.5,75),V(81.5,12.5,75))
-- The fifth is the empty one, and the sixth is for whoever has died tonight.
function Hats.seat(base,i)
	return base*C(-3.66,0,(i-3)*1.12)*A(0,math.pi/2,0)
end

-- What it looks like -----------------------------------------------------------------------
-- A card in a sleeve that went brown long ago, with the wire still through it. Whoever sculpts
-- it finds it as Pass, and its face looks along the +Y of the thing it is part of.
local CARD,SLEEVE,INK,WIRE=Color3.fromRGB(186,174,140),Color3.fromRGB(66,54,40),Color3.fromRGB(34,31,26),Color3.fromRGB(84,82,76)
function Hats.dress(model)
	local origin=model.PrimaryPart
	if model:GetAttribute("Works") then return end
	for _,p in model:GetChildren() do
		if p:IsA("BasePart") and p~=origin and not p:GetAttribute("Kind") then p:Destroy() end
	end
	local function add(name,size,at,color,material)
		local p=Instance.new("Part")
		p.Name,p.Size,p.CFrame,p.Color,p.Material=name,size,origin.CFrame*at,color,material
		p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow,p.Massless=false,false,false,false,false,true
		local weld=Instance.new("WeldConstraint")
		weld.Part0,weld.Part1,weld.Parent=origin,p,p
		p.Parent=model
		return p
	end
	add("Sleeve",V(.60,.026,.80),C(0,.014,0),SLEEVE,Enum.Material.SmoothPlastic)
	local card=add("Card",V(.53,.012,.71),C(0,.03,.01),CARD,Enum.Material.SmoothPlastic)
	add("Wire",V(.018,.018,.34),C(.06,.03,-.52)*A(0,.5,0),WIRE,Enum.Material.Metal)
	add("Wire",V(.018,.018,.22),C(.1,.05,-.72)*A(.3,-.7,0),WIRE,Enum.Material.Metal)
	local ui=Instance.new("SurfaceGui")
	ui.Name,ui.Face="Print",Enum.NormalId.Top
	ui.SizingMode,ui.PixelsPerStud=Enum.SurfaceGuiSizingMode.PixelsPerStud,240
	ui.LightInfluence,ui.MaxDistance=1,40
	local function line(text,y,size,font)
		local t=Instance.new("TextLabel")
		t.Name="Ink"
		t.BackgroundTransparency,t.Position,t.Size=1,UDim2.fromScale(0,y),UDim2.fromScale(1,size/171)
		t.Font,t.TextSize,t.TextColor3,t.Text=font,size,INK,text
		t.Parent=ui
	end
	-- Where a face was there is a square that somebody's thumb has worn away.
	local face=Instance.new("Frame")
	face.Name="Worn"
	face.BorderSizePixel,face.BackgroundColor3,face.BackgroundTransparency=0,SLEEVE,.45
	face.Position,face.Size=UDim2.fromScale(.31,.17),UDim2.fromScale(.38,.34)
	face.Parent=ui
	line("MERIDIAN WORKS",.03,13,Enum.Font.Oswald)
	line("MARSH",.55,34,Enum.Font.SpecialElite)
	line("FOREMAN",.78,20,Enum.Font.SpecialElite)
	ui.Parent=card
	model:SetAttribute("Works",true)
end

function Hats.new(ctx)
	local shell=optional("NightShell")
	local base=BED
	for _,site in if shell then shell.Sites else {} do if site.kind=="Nest" then base=site.base break end end
	local self=setmetatable({ctx=ctx,base=base,pass=false,said=false,out=false,taken=false,counts=0},Hats)
	self.place=Hats.seat(base,5)
	return self
end

-- The pass ----------------------------------------------------------------------------------
local function record(self)
	local records=self.ctx.cargo.records
	return records and records[ITEM]
end
local function lay(self,pose)
	local cargo=self.ctx.cargo
	local item=record(self) or {id=ITEM,def=DEF,generation=0}
	item.home,item.pose,item.safe=pose,pose,pose
	item.state,item.available="Settling",self.ctx.now
	item.owner,item.pocket,item.recallAt,item.votes,item.missingAt=nil,nil,nil,nil,nil
	cargo.records[ITEM]=item
	return item
end
local function keep(self)
	local ctx=self.ctx
	ctx.checkpoint:mark(ctx.night:keep())
	ctx.dirty=true
end

-- It has come out of the fan. Into a pocket if there is one, and otherwise it lies there.
function Hats:found(p,where,_room)
	if self.out or self.pass then return false end
	local ctx=self.ctx
	self.out=true
	local item=lay(self,where)
	local pocket=if not up(p) then nil elseif not p.belt[1] then 1 elseif not p.belt[2] then 2 else nil
	if pocket then
		item.owner,item.progressAt,item.closest=p,ctx.now,math.huge
		item.start,item.last,item.met,item.votes=p.root.Position,p.root.Position,{},{}
		item.generation+=1
		item.state,item.pocket,item.available="Belt",pocket,nil
		p.belt[pocket]=ITEM
		self.taken=true
	end
	ctx.trace("Pass",if pocket then "Out of the fan / "..p.slot else "Out of the fan / floor")
	ctx.dirty=true
	return pocket~=nil
end

-- They have been put back at the lift. What one of them had on them lies in the car with
-- them, and what nobody ever picked up is still where it fell.
local function again(self)
	local ctx=self.ctx
	if not self.out or self.pass or record(self) then return end
	local item=lay(self,self.left or self.place)
	if not self.taken then return end
	local car=ctx.car
	local floor=car.CFrame*C(0,-car.Size.Y*.5,0)
	for _,at in {{-2.4,1.5},{2.6,-1.5},{-2.4,-3},{2.6,4},{0,5},{0,-4},{0,0}} do
		local hit=workspace:Raycast((floor*C(at[1],2,at[2])).Position,-UP*4,ctx.rays)
		local pose=hit and C(hit.Position)
		if pose and ctx.cargo.sites:clear(item,pose) then lay(self,pose) return end
	end
	lay(self,floor)
end

function Hats:holder()
	local item=record(self)
	return item and item.owner
end

local function put(self,p)
	local ctx=self.ctx
	if self.pass then return end
	ctx.cargo:spend(ITEM)
	self.pass,self.laidAt=true,ctx.now
	self.next=ctx.now+AFTER
	ctx.emit("HatPass",self.place.Position,tostring(p and p.slot or 0))
	ctx.trace("Pass","In the row / "..tostring(p and p.slot))
	local nest=ctx.night.stir
	if nest and nest.counted then nest:counted() end
	ctx.night:progress()
	keep(self)
end

-- There is something to do there for as long as somebody has it on them and he is asleep.
local function unrig(self)
	if not self.handle then return end
	self.ctx.haul:remove(PLACE)
	self.handle:Destroy()
	self.card:Destroy()
	self.handle,self.card=nil,nil
end
local function rig(self)
	if self.handle then return end
	local ctx=self.ctx
	-- It is pushed over the tiles the last bit of the way, and the card goes with the hand.
	local from=self.place*C(0,.012,-.5)
	local card=Instance.new("Model")
	card.Name=PLACE
	local core=Instance.new("Part")
	core.Name="Origin"
	core.Size,core.Transparency,core.CFrame=V(.08,.08,.08),1,from
	core.Anchored,core.CanCollide,core.CanTouch,core.CanQuery=true,false,false,false
	core.Parent=card
	card.PrimaryPart=core
	local palm=Instance.new("Attachment")
	palm.Name="Hand"
	palm.CFrame=C(0,.05,-.2)
	palm.Parent=core
	card:SetAttribute("Motion","Slide")
	card:SetAttribute("Home",from)
	card:SetAttribute("Axis",Vector3.zAxis)
	card:SetAttribute("Travel",.5)
	card.Parent=ctx.world.Scenery
	local h=Instance.new("Part")
	h.Name=PLACE
	h.Size,h.Transparency=V(.7,.4,.9),1
	h.Anchored,h.CanCollide,h.CanTouch,h.CanQuery,h.CastShadow=true,false,false,false,false
	h.CFrame=self.place*C(0,.15,-.25)
	self.handle,self.card=h,card
	ctx.haul:add(PLACE,{solver="Slide",part=h,at=0,catch=false,hands=1,seconds=QUIET,hurried=HURRIED,
		label="Put his pass down",room=ROOM,
		can=function(p)
			-- It is in somebody else's pocket, and they have to come here with it.
			if self:holder()~=p or self.count then return false end
			local nest=ctx.night.stir
			return p.life=="Up" and nest~=nil and nest.phase=="Asleep"
		end,
		onDone=function(_,p)
			if self:holder()==p then put(self,p) end
			self.done=true
		end})
	-- HatsView owns Proof for each pocket. Occupied blocks even a remembered
	-- grip from the drum onward, including a pass picked up mid-count.
	h:SetAttribute("Occupied",self.count~=nil)
	h.Parent=ctx.world.Handles
end

-- The count -----------------------------------------------------------------------------------
function Hats:counting() return self.count~=nil and self.count.began==true end

local function stop(self)
	local nest=self.ctx.night.stir
	if self.count and nest and nest.counting then nest:counting(false) end
	self.count=nil
	if self.handle then self.handle:SetAttribute("Occupied",false) end
	self.ctx.dirty=true
end
-- Who is near enough for it to be worth his while.
local function visitor(self,within)
	local ctx=self.ctx
	local bed=self.base.Position
	for slot=1,4 do
		local p=ctx.crew[slot]
		if up(p) and not p.hide and p.room==ROOM and ((p.root.Position-bed)*FLAT).Magnitude<=within then return p end
	end
	return nil
end
-- Nobody is in the middle of being told something, and nothing else has just begun. He does
-- not wait for that for ever: he is really there.
local function clear(self,p)
	local night=self.ctx.night
	if night.talking and night:talking() then return false end
	local rate=night.rate
	-- The first of them is the scene. After that it is only what he does in there.
	if self.said or not rate or not rate.may then return true end
	return rate:may(self.ctx,p,"Hats",{seconds=WINDOW,quiet=STILL,near=false,kind=false})
end
local function begin(self,how,now)
	local ctx=self.ctx
	self.count={how=how,at=now+DRUM}
	if self.handle then self.handle:SetAttribute("Occupied",true) end
	ctx.emit("HatDrum",(ctx.night.stir.wrist or self.base).Position)
	ctx.dirty=true
end
local function turn(self,now)
	local ctx=self.ctx
	local nest,count=ctx.night.stir,self.count
	if not count.began then
		if now<count.at then return end
		count.began,count.at=true,now
		self.counts+=1
		nest:counting(true)
		ctx.emit("HatCount",Hats.seat(self.base,1).Position,count.how)
		ctx.trace("Hats",count.how.." / "..self.counts)
		if count.how=="Aloud" then
			self.said=true
			local h=ctx.hunter
			local head=type(h)=="table" and h.position or self.base.Position
			ctx.emit("Mimic",head+UP*.6,"four")
			keep(self)
		end
		ctx.dirty=true
		return
	end
	local spent=now-count.at
	if count.how=="Five" and not count.five and spent>=BEATS.five then
		count.five=true
		-- It is not his voice, and it is not in his bed that she ever said that.
		local h=ctx.hunter
		local head=type(h)=="table" and h.position or self.base.Position
		ctx.emit("Mimic",head+UP*.6,"5")
	end
	if spent<WINDOW then return end
	local five=count.how=="Five"
	stop(self)
	if five then
		self.over=true
		nest:deep(DEEP)
		keep(self)
	else
		if self.pass then return end
		nest:lighter(LIGHTER,LIGHTEST)
		self.next=count.at+self.roll(GAP[1]*10,GAP[2]*10)/10
	end
end

-- The act ------------------------------------------------------------------------------------------
local function unpack(text)
	local kept={}
	for key,value in string.gmatch(text or "","(%w+)=([%w%.%-,]*);") do kept[key]=value end
	return kept
end
function Hats:save()
	local item=record(self)
	-- Where it is, for as long as nobody has ever had it.
	local at=if self.out and not self.pass and not self.taken and item and item.pose then item.pose.Position else nil
	return ("pass=%d;said=%d;out=%d;taken=%d;over=%d;"):format(if self.pass then 1 else 0,if self.said then 1 else 0,
		if self.out then 1 else 0,if self.taken then 1 else 0,if self.over then 1 else 0)
		..(if at then ("at=%.2f,%.2f,%.2f;"):format(at.X,at.Y,at.Z) else "")
end

function Hats:stage(act,_facts)
	local ctx=self.ctx
	local fresh=self.epoch~=ctx.epoch
	if fresh then
		self.epoch=ctx.epoch
		unrig(self)
		self.count,self.next,self.nearAt,self.done,self.laidAt=nil,nil,nil,nil,nil
		local kept=unpack(ctx.night.kept.Hats)
		self.pass,self.said,self.out,self.taken,self.over=kept.pass=="1",kept.said=="1",kept.out=="1",kept.taken=="1",kept.over=="1"
		local x,y,z=string.match(kept.at or "","^(%-?[%d%.]+),(%-?[%d%.]+),(%-?[%d%.]+)$")
		self.left=if x then C(tonumber(x),tonumber(y),tonumber(z)) else nil
		self.counts=0
		self.brought,self.tins,self.bringAt=nil,nil,nil
		self.roll=ctx.night:dice(613+(ctx.epoch or 0)*23)
		self.set=false
	end
	self.act=act
	-- The cabinet has its own empty-room rule. The relief cap is there from
	-- the fan onward even if somebody has stayed in sight of the cabinet.
	if act>=5 and not ctx.night.kept.ReliefHat then
		ctx.night.kept.ReliefHat=ctx.night.kept.MedicalMark or "-"
	end
	if act~=5 then
		if self.count then stop(self) end
		unrig(self)
	end
	ctx.dirty=true
end

-- What he keeps ----------------------------------------------------------------------------------
-- Somebody is near enough to it to miss it, or has it before his eyes.
local function noticed(self,point,near)
	local ctx=self.ctx
	for _,p in ctx.crew do
		if not p.connected or not p.root or not p.root.Parent or p.life=="Dead" then continue end
		local d=point-p.root.Position-UP*1.4
		if near and d.Magnitude<near then return true end
		if d.Magnitude<90 and (d.Magnitude<4 or (p.aim or p.root.CFrame.LookVector):Dot(d.Unit)>SIGHT)
			and ctx.clear(p.root.Position+UP*1.4,point+UP*.3) then return true end
	end
	return false
end
local function clock(self)
	for id,item in self.ctx.cargo.records or {} do if string.match(id,"^Clock%d*$") then return item end end
	return nil
end
local function bring(self,now)
	local ctx=self.ctx
	if now<(self.bringAt or 0) then return end
	self.bringAt=now+1
	if self.brought and self.tins then return end
	if not self.brought then
		local spot=Hats.seat(self.base,CLOCK[1])
		local item=clock(self)
		if noticed(self,spot.Position) then return end
		if not item then
			-- They have been put back at the lift, and nobody knows where it was.
			self.brought=ctx.cargo.reveal and ctx.cargo:reveal(CLOCK[2],spot)
		elseif not item.owner and (item.state=="Loose" or item.state=="Settling") and not noticed(self,item.pose.Position,BESIDE) then
			if item.grip then
				if ctx.handles[item.id]==item.grip then ctx.handles[item.id]=nil end
				item.grip:Destroy()
				item.grip=nil
			end
			item.home,item.pose,item.safe=spot,spot,spot
			item.state,item.available="Settling",now
			self.brought=item.id
		end
		if self.brought then
			ctx.trace("Kept","The clock")
			ctx.dirty=true
		end
	end
	if not self.tins then
		local cans
		for _,part in ctx.night.signed and ctx.night.signed.others or {} do if part.id=="Cans" then cans=part.it end end
		if not cans or not cans.collect then self.tins=0 return end
		local spots={}
		for _,i in TINS do
			local at=Hats.seat(self.base,i)
			if noticed(self,at.Position) then return end
			table.insert(spots,at.Position)
		end
		self.tins=cans:collect(spots,function(at) return noticed(self,at,BESIDE) end)
		if self.tins>0 then ctx.trace("Kept",self.tins.." tins") end
	end
end
-- Where the clock goes on, for as long as it stands there.
local function going(self)
	local item=self.brought and self.ctx.cargo.records and self.ctx.cargo.records[self.brought]
	if not item or item.owner or not item.pose then return nil end
	local at=Hats.seat(self.base,CLOCK[1]).Position
	if (item.pose.Position-at).Magnitude>1 then return nil end
	return {x=at.X,y=at.Y+.4,z=at.Z}
end

function Hats:tick(_dt)
	local ctx=self.ctx
	local now=ctx.now
	if not self.set then
		-- The loads have all been put back by now.
		self.set=true
		again(self)
	end
	local item=record(self)
	if item then
		-- Nobody is voted down for having it, and nobody has to look at a fuse.
		item.progressAt=now
		if item.owner then self.taken=true end
		if item.model and item.model~=self.dressed and item.model.PrimaryPart then
			self.dressed=item.model
			Hats.dress(item.model)
		end
	end
	if self.act~=5 then return end
	local nest=ctx.night.stir
	if not nest or nest.phase~="Asleep" then
		if self.count then stop(self) end
		if self.handle then unrig(self) end
		self.nearAt=nil
		-- He was put out in the middle of it. When he sleeps again he has not forgotten.
		if self.pass and not self.over then self.next=now+AFTER end
		return
	end
	bring(self,now)
	if self.done then self.done=nil unrig(self) end
	if self:holder() and not self.pass then rig(self) elseif self.handle then unrig(self) end
	if self.count then
		turn(self,now)
		return
	end
	if self.over then return end
	if self.pass then
		if now+DRUM>=(self.next or 0) and not nest.turn then begin(self,"Five",now) end
		return
	end
	local near=visitor(self,if self.said then NEAR+6 else NEAR)
	if not near then self.nearAt=nil return end
	self.nearAt=self.nearAt or now
	local due=self.next or self.nearAt+FIRST
	if now+STILL<due or nest.turn then return end
	-- Not while somebody is pushing the pass over to him.
	local row=ctx.haul.rows[PLACE]
	if row and row.hands[1] then return end
	if not self.said then
		local at=clear(self,near)
		if not at then return end
		if type(at)=="number" then due=math.max(due,at) end
	end
	if now+DRUM<due then return end
	begin(self,if self.said then "Quiet" else "Aloud",now)
end

function Hats:snapshot()
	local count=self.count
	if self.act<5 and not self.pass and not count and not self.out then return nil end
	return {pass=self.pass or nil,clock=going(self),friend=tonumber(self.ctx.night.kept.ReliefHat),count=if count and count.began then {at=math.round(count.at*1000)/1000,how=count.how} else nil}
end

return Hats
