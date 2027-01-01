-- Act one. Two fuses, eighteen places to have put them, and a building that
-- answers whoever is loud about it.
--
-- Ten places hang open and empty. Eight are shut and every one holds something.
-- The second fuse is nowhere until the first is lifted. Then a drawer that was
-- hanging open is shut, a long way off, and only the tag on the first says where.
-- The seed and the order of opening decide the deal. What has been opened, read or carried survives a wipe.
--
-- Drawers and Haul do the pulling. This decides what is in each one, in the first inch
-- of it: from there on it is in there to be seen, and it is theirs when the drawer stops.
local Search={}
Search.__index=Search
local V,C=Vector3.new,CFrame.new
local UP=Vector3.yAxis
local FIRST,SECOND="Triangle","Square"
local PAPER_EDGE=true
local REYES_SECOND=true
local LOOSE_SQUARE=true
local FAR=140
local SQUARE_SOCKET=V(70.39,9,-115.4)
-- Where somebody who has read the slip in Storage finds the first one. The same five every
-- night, in an order of its own, and never the one that last night had first.
local SIGNED={"L02","L04","L06","L07","L08"}
-- Seconds of getting nowhere, a breath before Dispatch says where it is. By then it has
-- to be somewhere.
local LOST=149
-- Pages somebody wrote. The words are the client's. The rooms are the truth.
Search.Pages=9
-- The only one that says who it was, and that it is wearing a band. Four acts later
-- that is what everything hangs on, so every night has her page in it somewhere.
Search.Always=8
Search.Tags=3
local READ=.35
-- What an experienced ear makes of the first inch.
local HINT={Fuse="Metal",Second="Metal",Tin="Metal",Clock="Metal",Note="Paper",Glass="Glass"}
local RING,RINGS=6,8
local KNOCKS={95,60,28}
local S,N,E,W=V(0,0,1),V(0,0,-1),V(1,0,0),V(-1,0,0)

-- Floor point and facing. The five at the end were built with the rooms, and are
-- only here to be measured from.
local sites={
	{id="Find01",room="L01",kind="Cabinet",at=V(-81,6,-122.5),face=S},
	{id="Find02",room="L02",kind="Cabinet",at=V(16.5,12.5,-105.5),face=S},
	{id="Find03",room="L02",kind="Cabinet",at=V(-21,12.5,-62.5),face=N},
	{id="Find04",room="L03",kind="Cabinet",at=V(82.5,6,-122.5),face=S},
	{id="Find05",room="L04",kind="Cabinet",at=V(-10,0,75.5),face=N},
	{id="Find06",room="L05",kind="Cabinet",at=V(18,0,-24.4),face=S},
	{id="Find07",room="L05",kind="Cabinet",at=V(28.4,0,9),face=W},
	{id="Find08",room="L08",kind="Cabinet",at=V(-85,0,110.5),face=N},
	{id="Find09",room="L09",kind="Cabinet",at=V(-90,12.5,-22.4),face=S},
	{id="Find10",room="L09",kind="Cabinet",at=V(-66.5,12.5,16),face=W},
	{id="Find11",room="L06",kind="Chest",at=V(101,0,-14.5),face=W},
	{id="Find12",room="L06",kind="Chest",at=V(65,0,-9.5),face=E},
	{id="Find13",room="L08",kind="Chest",at=V(-72,0,77),face=S},
	{id="DrawerFuse",room="L01",kind="Drawer",at=V(-55,6,-120.4)},
	{id="DrawerLab",room="L02",kind="Drawer",at=V(23,12.5,-102)},
	{id="DrawerCanteen",room="L04",kind="Drawer",at=V(-25,0,51)},
	{id="DrawerTools",room="L06",kind="Drawer",at=V(96,0,15)},
	{id="DrawerMedical",room="L07",kind="Drawer",at=V(81,12.5,84)},
}
Search.Sites=sites
-- The bay is where they start and the hall is in the middle of everything, so
-- neither ever has the first one.
local FIRST_ROOMS={"L01","L02","L03","L04","L06","L07","L08"}
local ROOMS={"L01","L02","L03","L04","L05","L06","L07","L08","L09"}

local function roller(seed,salt)
	local state=(seed*7919+salt*104729+17)%2147483646+1
	local function roll(first,last)
		state=state*48271%2147483647
		return first+state%(last-first+1)
	end
	for _=1,3 do roll(0,1) end
	return roll
end
local function shuffle(roll,list)
	local out=table.clone(list)
	for i=#out,2,-1 do
		local j=roll(1,i)
		out[i],out[j]=out[j],out[i]
	end
	return out
end

local function gap(a,b) return (a.at-b.at).Magnitude end
local function inRoom(room)
	local out={}
	for _,site in sites do if site.room==room then table.insert(out,site) end end
	return out
end

-- Drawing the night ------------------------------------------------------------------
-- Seven nights use seven different rooms for the first fuse, in an order of their
-- own, and the join between two sevens never repeats one either.
local function firstRoom(seed)
	local n=#FIRST_ROOMS
	local block,i=seed//n,seed%n+1
	local function order(b) return shuffle(roller(b,31),FIRST_ROOMS) end
	local list=order(block)
	if list[1]==order(block-1)[n] then list[1],list[2]=list[2],list[1] end
	return list[i]
end
local function distant(from)
	local list={}
	for _,room in ROOMS do
		if room=="L09" then continue end
		for _,site in inRoom(room) do
			if gap(site,from)>=FAR then table.insert(list,room) break end
		end
	end
	return list
end
local function firstSpot(seed)
	local options={}
	for _,site in inRoom(firstRoom(seed)) do if #distant(site)>=3 then table.insert(options,site) end end
	return options[roller(seed,37)(1,#options)]
end
-- Three rooms at least a hundred and forty studs from that drawer.
local function reach(seed)
	local pick=shuffle(roller(seed,41),distant(firstSpot(seed)))
	return {pick[1],pick[2],pick[3]}
end
-- The last night of each seven chooses freely, so that no answer depends on a
-- chain of older ones. The rest walk round it and round each other.
local function secondRoom(seed)
	local n=#FIRST_ROOMS
	local last=seed%n==n-1
	local options=reach(seed)
	local free=options[roller(seed,43)(1,#options)]
	if last then return free end
	local avoid={}
	if seed>0 then avoid[secondRoom(seed-1)]=true end
	if seed%n==n-2 then avoid[secondRoom(seed+1)]=true end
	local start=roller(seed,47)(1,#options)
	for k=0,#options-1 do
		local room=options[(start+k-1)%#options+1]
		if not avoid[room] then return room end
	end
	return free
end

-- A night saved before the opening-order deal keeps its original drawers.
function Search.draw(seed)
	seed=math.floor(math.abs(seed))
	local roll=roller(seed,53)
	local first,room=firstSpot(seed),secondRoom(seed)
	local far={}
	for _,site in inRoom(room) do if gap(site,first)>=FAR then table.insert(far,site) end end
	local second=far[roll(1,#far)]
	-- The other seven, one to a room before any room has two, and never in the
	-- same room as the first fuse while there is anywhere else.
	local rest={}
	for _,site in shuffle(roll,sites) do if site~=first and site~=second then table.insert(rest,site) end end
	local live,chosen,used={},{},{[first.room]=1}
	for depth=0,3 do
		for _,site in rest do
			if #live==7 then break end
			if chosen[site.id] or (used[site.room] or 0)>depth then continue end
			chosen[site.id]=true
			used[site.room]=(used[site.room] or 0)+1
			table.insert(live,site)
		end
	end
	local holds={[first.id]="Fuse"}
	for i,what in {"Note","Note","Note","Tin","Tin","Clock","Glass"} do holds[live[i].id]=what end
	-- Rooms with something shut in them are the ones worth ruling out.
	local out,idle={},{}
	for _,id in shuffle(roll,ROOMS) do
		if id==first.room or id==room then continue end
		table.insert(if used[id] then out else idle,id)
	end
	for _,id in idle do table.insert(out,id) end
	local pages=shuffle(roll,(function() local t={} for i=1,Search.Pages do t[i]=i end return t end)())
	local always=table.find(pages,Search.Always)
	if always>3 then
		local place=1+seed%3
		pages[always],pages[place]=pages[place],Search.Always
	end
	local notes,n={},0
	for _,site in live do
		if holds[site.id]~="Note" then continue end
		n+=1
		notes[site.id]=("%d:%s,%s"):format(pages[n],out[2*n-1],out[2*n])
	end
	return {first=first.id,room=first.room,second=second.id,away=room,holds=holds,notes=notes,
		tag=("%d:%s"):format(roll(1,Search.Tags),room),choices=reach(seed)}
end

-- Compatibility for the old route-first bookings. Replay their stock order
-- and finish any drawers that were still closed when the shift resumed.
local function stock(self)
	local plan=self.plan
	local bag={}
	for _,site in sites do
		local id=site.id
		local kind=plan.holds[id]
		if kind and kind~="Fuse" then
			table.insert(bag,{kind=kind,note=plan.notes[id]})
			plan.holds[id],plan.notes[id]="Stock",nil
		end
	end
	for i,card in bag do
		if card.note then bag[1],bag[i]=card,bag[1] break end
	end
	self.bag,self.dealt=bag,{}
end

local function deal(self,id)
	local plan=self.plan
	if not self.bag then return end
	if id==plan.second then
		-- A crew going straight from fuse to fuse still finds a page.
		-- Unwrap the square, leaving just the broken glass in its place.
		if #self.dealt==0 then
			local wrap=self.bag[1]
			if wrap and wrap.note then
				plan.notes[id]=wrap.note
				self.bag[1]={kind="Glass"}
			end
			table.insert(self.dealt,id)
		end
		return
	end
	if plan.holds[id]~="Stock" then return end
	local bag=self.bag
	local tins=0
	for _,card in bag do if card.kind=="Tin" then tins+=1 end end
	local previous=plan.holds[self.dealt[#self.dealt]]
	local choices={}
	for i,card in bag do
		if #self.dealt==0 and not card.note then continue end
		if card.kind=="Tin" then
			if previous=="Tin" then continue end
		elseif #bag==2*tins-1 then
			-- Need all the remaining separators.
			continue
		end
		table.insert(choices,i)
	end
	local roll=roller(self.seed,67+#self.dealt)
	local card=table.remove(bag,choices[roll(1,#choices)])
	plan.holds[id],plan.notes[id]=card.kind,card.note
	table.insert(self.dealt,id)
end

-- What the third page can be, for whoever goes on opening them. Marsh's is not in a drawer.
local THIRD={1,7,3,9,2}

-- The hand reading the slip can scout for two carriers. Keep the
-- original triangle. If the only distant square trays are shut, leave
-- one open by putting its stock in another drawer of the same room.
local function reserve(plan,room)
	local first
	for _,s in sites do
		if s.room==room and plan.holds[s.id] then first=s break end
	end
	local tray,other
	for _,s in sites do
		if s.room==room or s.room=="L05" or gap(first,s)<FAR then continue end
		if (s.at-SQUARE_SOCKET).Magnitude<FAR then continue end
		if not plan.holds[s.id] then return end
		for _,spare in inRoom(s.room) do
			if not plan.holds[spare.id] then
				tray,other=s,spare
				break
			end
		end
	end
	if tray then
		plan.holds[tray.id],plan.holds[other.id]=nil,"Shut"
	end
end

-- Only the furniture is chosen at shift start. A saved opening order replays
-- the same deal, even if the number of hands has changed since the wipe.
-- Whoever reads nothing and only pulls has it by the last of limit shut drawers and not
-- before. Whoever finds out where it is goes straight there: see Search:sign. old is a
-- night that was saved before anybody could sign for anything.
function Search.layout(seed,size,old,reserved)
	local plan={hints=true,holds={},notes={},order={},limit=(if size==1 then 3 else 4)+(if old then 0 else 1),reyes=REYES_SECOND,signs=not old,left={}}
	if size>1 and not old then plan.carry=if size==2 then FAR/2 else FAR end
	for _,room in ROOMS do
		if room=="L05" then continue end
		local options=inRoom(room)
		local pick=roller(seed,53+tonumber(room:sub(2)))(1,#options)
		plan.holds[options[pick].id]="Shut"
	end
	if reserved==nil then reserved=size>=3 and not old end
	if reserved then
		plan.reserved=true
		reserve(plan,Search.Signing(seed)[1])
	end
	return plan
end

function Search.deal(plan,seed,id)
	if plan.holds[id]~="Shut" then return plan.holds[id] end
	local site
	for _,s in sites do if s.id==id then site=s break end end
	table.insert(plan.order,id)
	local n=#plan.order
	local cards={"Note","Tin","Note","Clock","Glass","Tin","Note"}
	-- A second empty-handed pull gets Reyes's pen experiment. Keep the
	-- fuse draw, total stock and clock index independent of the swap.
	if plan.reyes then cards[2],cards[3]=cards[3],cards[2] end
	if seed%3==0 then cards[4],cards[5]=cards[5],cards[4] end
	-- The first page rules out one of the other shut drawers. Don't
	-- leave the fuse till the last pull if that drawer is still shut.
	if plan.signs then
		if plan.sign then
			if site.room==plan.sign then plan.fuseAt=n end
		elseif not plan.first and n>=plan.limit then plan.fuseAt=n end
	elseif n==1 then
		local other={}
		for _,s in sites do
			if s.id~=id and plan.holds[s.id]=="Shut" then table.insert(other,s.id) end
		end
		plan.clear=other[roller(seed,73)(1,#other)]
	elseif not plan.first and id~=plan.clear then
		local last=plan.limit-(if plan.holds[plan.clear]=="Shut" then 1 else 0)
		if n>=last or roller(seed,n+91)(1,plan.limit-n+1)==1 then plan.fuseAt=n end
	end
	if plan.fuseAt then table.insert(cards,plan.fuseAt,"Fuse") end
	if plan.clockOut and n>plan.clockIndex then table.remove(cards,table.find(cards,"Clock")) end
	local what=cards[n]
	plan.holds[id]=what
	if what=="Fuse" then
		plan.first,plan.room=id,site.room
		-- An open tray at the other end of the building, for the second fuse. The tag and the closing tray always agree.
		local far,best=nil,0
		local tray,longest=nil,0
		for _,s in shuffle(roller(seed,47),sites) do
			if plan.holds[s.id] or s.room==site.room or s.room=="L05" then continue end
			local d=gap(site,s)
			-- First keep the fuses apart. If no tray qualifies, retain
			-- the original fallback of maximum separation.
			if d>best then best,far=d,s end
			if d<FAR then continue end
			-- Keep the original draw if it gives a pair half a crossing,
			-- or a crew with a scout a full one. Otherwise look for a
			-- full crossing and keep the longest carry if none fits.
			if not plan.carry then break end
			local carry=(s.at-SQUARE_SOCKET).Magnitude
			if not tray and carry>=plan.carry then break end
			if carry>longest then longest,tray=carry,s end
			if carry>=FAR then break end
		end
		far=tray or far
		plan.second,plan.away=far.id,far.room
		plan.tag=("%d:%s"):format(1+seed%Search.Tags,far.room)
	elseif what=="Note" then
		local pages={8,if seed%2==0 then 7 else 1,({3,4,6,9})[1+seed%4]}
		if plan.reyes then
			pages[3],pages[2]=pages[2],4
		end
		if plan.signs then
			-- One that lies about tonight is not in a drawer as well.
			for k=0,#THIRD-1 do
				pages[3]=THIRD[1+(seed+k)%#THIRD]
				if not plan.left[tostring(pages[3])] then break end
			end
		end
		for _ in plan.notes do table.remove(pages,1) end
		local page=pages[1]
		local excluded=site.room
		if n==1 and not plan.signs then
			for _,s in sites do if s.id==plan.clear then excluded=s.room break end end
		end
		if n==1 or not plan.hints then
			plan.notes[id]=("%d:%s,L05"):format(page,excluded)
		else
			-- Before the deal any eligible drawer could still win. Once dealt,
			-- cross off only untouched rooms the first sheet didn't name.
			local clear={}
			if plan.first then
				for _,s in sites do
					if s.id~=plan.clear and plan.holds[s.id]=="Shut" then table.insert(clear,s.room) end
				end
			end
			plan.notes[id]=if #clear>=2 then ("%d:%s,%s"):format(page,clear[1],clear[2]) else page..":tag"
		end
	end
	return what
end

-- The five in tonight's order. The one that last night had first is the last of them, so
-- it is only ever used when there is nothing else shut.
local function signing(seed)
	local function order(n) return shuffle(roller(n,97),SIGNED) end
	local n=#SIGNED
	-- Blocks of five nights use five rooms, and no join between two of them repeats one.
	local function head(night)
		local list=order(night//n)
		if list[1]==order(night//n-1)[n] then list[1],list[2]=list[2],list[1] end
		return list[night%n+1]
	end
	local tonight,last=head(seed),if seed>0 then head(seed-1) else nil
	local out={tonight}
	for _,room in order(seed+7) do if room~=tonight and room~=last then table.insert(out,room) end end
	if last and last~=tonight then table.insert(out,last) end
	return out
end
Search.Signing=signing
-- The place in that room that is still shut with nobody knowing what is in it, or nil.
local function sealed(plan,room)
	for _,s in sites do if s.room==room and plan.holds[s.id]=="Shut" then return s.id end end
	return nil
end
-- From now on the first fuse is in the shut place of this room, or of the first in tonight's
-- order that still has one. Gives back the room that it is in, which can be another one:
-- once it has been found, or signed for, it stays where it is.
function Search.assign(plan,seed,room)
	if plan.room or plan.sign or not plan.signs then return plan.room or plan.sign end
	if not room or not sealed(plan,room) then
		room=nil
		for _,id in signing(seed) do if sealed(plan,id) then room=id break end end
	end
	-- Everything of the five is open, and it was in none of them. Then whatever is left.
	if not room then
		for _,s in sites do if plan.holds[s.id]=="Shut" then room=s.room break end end
	end
	plan.sign=room
	return room
end

-- Furniture ---------------------------------------------------------------------------
local function optional(name)
	local folder=script.Parent
	local module=if typeof(folder)=="Instance" then folder:FindFirstChild(name) else folder[name]
	if not module then return nil end
	local ok,result=pcall(require,module)
	if ok then return result end
	warn("[BLACKOUT] "..name.." / "..tostring(result))
	return nil
end

local function slab(parent,name,size,cf,color,solid)
	local p=Instance.new("Part")
	p.Name,p.Size,p.CFrame,p.Color=name,size,cf,color
	p.Anchored,p.CanTouch=true,false
	p.CanCollide,p.CanQuery,p.CastShadow=solid==true,solid==true,solid==true
	p.Material=Enum.Material.Metal
	p.Parent=parent
	return p
end
-- Plain steel, for a building whose cabinet maker has not come in.
local function plain(kind,base)
	local chest=kind=="Chest"
	local w,h,d=if chest then 2.3 else 3.7,if chest then 2.5 else 3.6,if chest then 1.2 else 2.1
	local y,travel=if chest then .83 else 1.95,if chest then .95 else 1.35
	local grey,dark=Color3.fromRGB(96,104,94),Color3.fromRGB(38,41,40)
	local model=Instance.new("Model")
	model.Name=kind
	slab(model,"Hull",V(w,h,d),base*C(0,h/2,.13),grey,true)
	local tray=Instance.new("Model")
	tray.Name="Tray"
	tray.Parent=model
	local liner=slab(tray,"Liner",V(w-.4,.07,d-.1),base*C(0,y,0),dark)
	tray.PrimaryPart=liner
	slab(tray,"Face",V(w-.2,1.42,.1),base*C(0,y+.6,-d/2+.03),grey)
	local bar=y+.72
	slab(tray,"Pull",V(w*.55,.14,.12),base*C(0,bar,-d/2-.1),Color3.fromRGB(150,152,144))
	model:SetAttribute("Closed",liner.CFrame)
	model:SetAttribute("StockPose",base*C(0,y+.04,-travel+.1))
	model:SetAttribute("Travel",travel)
	model:SetAttribute("Handle",base*C(0,bar,-d/2-.27))
	return model
end

function Search.new(ctx)
	local self=setmetatable({ctx=ctx,spots={},index={},pages={},opened={},read={},poses={},order={},extra={},laid={}},Search)
	self.shell=optional("NightShell")
	local scenery=ctx.world.Scenery
	local folder=Instance.new("Folder")
	folder.Name="Search"
	folder.Parent=scenery
	self.folder=folder
	for i,site in sites do
		local spot={id=site.id,room=site.room,kind=site.kind,number=i}
		if site.kind=="Drawer" then
			-- Five were always here. They keep their steel and their handles.
			spot.handle,spot.native=ctx.handles[site.id],true
			if not spot.handle then continue end
			spot.home=spot.handle:GetAttribute("StockPose")
		else
			spot.base=CFrame.lookAt(site.at,site.at+site.face)
			local h=Instance.new("Part")
			h.Name=site.id
			h.Size,h.Transparency=V(.48,.48,.48),1
			h.Anchored,h.CanCollide,h.CanTouch,h.CanQuery,h.CastShadow=true,false,false,false,false
			-- Drawers picks these up at the next reset and waits to be told.
			h:SetAttribute("Kind","Drawer")
			h:SetAttribute("Key","Act")
			h:SetAttribute("Label",if site.kind=="Chest" then "Open chest" else "Pull drawer")
			h:SetAttribute("Hold",0)
			h:SetAttribute("Room",site.room)
			spot.handle=h
			self:furnish(spot,false)
			h.Parent=ctx.world.Handles
			ctx.handles[site.id]=h
		end
		self.index[site.id]=spot
		table.insert(self.spots,spot)
	end
	return self
end

-- One of the new ones, hanging open for good or able to move. The steel stands
-- where Drawers looks for it.
function Search:furnish(spot,hung)
	local ctx,old=self.ctx,spot.model
	if old and spot.hung==hung then return end
	if old then old:Destroy() end
	local model
	if self.shell then
		local ok,made=pcall(self.shell.build,if hung then spot.kind.."Open" else spot.kind,spot.base,spot.number)
		if ok then model=made else warn("[BLACKOUT] "..tostring(made)) end
	end
	model=model or plain(spot.kind,spot.base)
	model.Name=spot.id
	model.Parent=ctx.world.Scenery
	spot.model,spot.hung,spot.home=model,hung,model:GetAttribute("StockPose")
	local h=spot.handle
	h.CFrame=model:GetAttribute("Handle")
	for _,name in {"Closed","StockPose","Travel"} do h:SetAttribute(name,model:GetAttribute(name)) end
	local row=ctx.drawers.rows[spot.id]
	if row then
		-- One that was left hanging is already in the only place it goes.
		row.slide,row.amount=if hung then nil else model:FindFirstChild("Tray"),nil
		row.closed,row.home,row.travel=h:GetAttribute("Closed"),spot.home,h:GetAttribute("Travel")
	end
end

-- Shut, with something in it, or out and finished with.
local function arrange(self,spot,opened)
	spot.opened=opened
	self.ctx.drawers:assign(spot.id,if opened then {open=true} else {
		onShow=function(home) return self:shown(spot,home) end,
		onOpen=function(_,p) self:turned(spot,p) end})
end

-- Fold the corner over the moving front, clear of both the stencil and
-- pull. The page belongs to the first hand anywhere on the floor.
local function corner(self)
	if self.fold then self.fold:Destroy() self.fold=nil end
	local plan=self.plan
	if not PAPER_EDGE or not plan.order or #plan.order>0 then return end
	for _,spot in self.spots do
		if spot.room~="L09" or spot.opened then continue end
		local tray=spot.model:FindFirstChild("Tray")
		if not tray then return end
		local base=spot.base*C(0,3.28,-1.10)
		local fold=Instance.new("Folder")
		fold.Name="Fold"
		local paper=Color3.fromRGB(196,184,150)
		slab(fold,"Crease",V(.81,.018,.31),base,paper).Material=Enum.Material.Cardboard
		slab(fold,"Corner",V(.81,.42,.018),base*C(0,-.203,-.18)*CFrame.Angles(.12,0,0),paper).Material=Enum.Material.Cardboard
		fold.Parent=tray
		self.fold,self.folded=fold,spot.id
		return
	end
end

-- A fuse goes into the board along a channel, once there is one to put in it. Left half
-- way it goes on from there, whoever comes back to it.
local function board(self,id,key,at)
	local ctx=self.ctx
	local handle=ctx.handles[id]
	if not handle or self.taken[key] then return end
	ctx.haul:add(id,{solver="Trace",part=handle,label="Fit fuse",at=at,
		can=function(p) return ctx.cargo:holds(p,key),"It wants the "..string.lower(key).." one" end,
		onDone=function(_,p)
			ctx.haul:remove(id)
			local ok=p and ctx.jobs:fit(p,handle,true)
			-- Whatever went wrong, it is still an empty socket. What they had done of it is done.
			if ok then self.taken[key]=true
			else board(self,id,key,Vector2.new(ctx.rules.Hands.Trace.Length*.96,0)) end
		end})
end

-- Loads ------------------------------------------------------------------------------------
local function lift(self,id)
	local cargo,ctx=self.ctx.cargo,self.ctx
	local item=cargo.records and cargo.records[id]
	if not item or item.owner then return end
	if item.grip then
		if ctx.handles[id]==item.grip then ctx.handles[id]=nil end
		item.grip:Destroy()
		item.grip=nil
	end
	if item.model then item.model:Destroy() item.model=nil end
	cargo.records[id]=nil
	self.away[id]=item
end

-- Where a load was when everybody went down, if anywhere still makes sense.
local function resting(self,id,spot)
	local text=self.poses[id]
	local x,y,z=string.match(text or "","^(%S+) (%S+) (%S+)$")
	-- The tray supports it only in its own frame, however the cabinet faces.
	local at=x and V(tonumber(x),tonumber(y),tonumber(z))
	return if at and at~=spot.home.Position then C(at) else spot.home
end

local function place(self,id,spot)
	self.ctx.cargo:uncover(id,self.away[id],resting(self,id,spot),spot.home)
	self.away[id]=nil
end

-- The card itself. Note says which page it is, and the client writes that on it.
local function sheet(self,spot,home)
	local p=Instance.new("Part")
	p.Name="Page"..spot.number
	p.Size=V(.72,.02,.98)
	p.CFrame=home*C(if spot.holds=="Second" then -.78 else .1,.02,.35)*CFrame.Angles(0,.22,0)
	p.Color,p.Material=Color3.fromRGB(196,184,150),Enum.Material.Cardboard
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	p:SetAttribute("Note",self.plan.notes[spot.id])
	return p
end
local function paper(self,spot)
	if self.read[spot.id] or self.pages[spot.id] then return end
	local ctx=self.ctx
	local p=sheet(self,spot,spot.home)
	p:SetAttribute("Kind","Work")
	p:SetAttribute("Label","Read")
	p:SetAttribute("Hold",READ)
	p:SetAttribute("Room",spot.room)
	p.Parent=ctx.world.Handles
	ctx.handles[p.Name]=p
	self.pages[spot.id]={id=p.Name,part=p,note=self.plan.notes[spot.id],spot=spot}
end
-- One that lies about, where the later work is. It was never in a drawer, and it is there
-- until somebody takes it up.
local function lying(self,key)
	local row=self.laid[key]
	if not row or self.read[key] or self.pages[key] then return end
	local ctx=self.ctx
	local p=slab(nil,"Page"..row.number,V(.72,.02,.98),row.at,Color3.fromRGB(196,184,150))
	p.Material=Enum.Material.Cardboard
	p:SetAttribute("Note",row.note)
	p:SetAttribute("Kind","Work")
	p:SetAttribute("Label","Read")
	p:SetAttribute("Hold",READ)
	p:SetAttribute("Room",row.room)
	p.Parent=ctx.world.Handles
	ctx.handles[p.Name]=p
	self.pages[key]={id=p.Name,part=p,note=row.note}
end
local function clearPage(self,key)
	local page=self.pages[key]
	if not page then return end
	if self.ctx.handles[page.id]==page.part then self.ctx.handles[page.id]=nil end
	page.part:Destroy()
	self.pages[key]=nil
end

local function shards(self,home)
	local group=Instance.new("Model")
	group.Name="Glass"
	local roll=roller(self.seed,59)
	for i=1,9 do
		local p=slab(group,"Shard",V(.12+roll(0,30)/100,.02,.1+roll(0,22)/100),
			home*C(roll(-110,110)/100,.02+i*.004,roll(-20,90)/100)*CFrame.Angles(0,roll(0,628)/100,0),Color3.fromRGB(150,172,165))
		p.Material,p.Transparency=Enum.Material.Glass,.45
	end
	return group
end

-- Wire and card on the front of the fuse. It leaves with whoever takes it.
local function label(self,spot,home)
	if self.facts.fuse1 or not self.shell then return nil end
	local ok,tag=pcall(self.shell.build,"FuseTag",home*C(-.18,.94,-.31),spot.number)
	if not ok then return nil end
	tag.Name="Tag"
	return tag
end

-- What was in it, now that it is out.
local function turnOut(self,spot)
	local what=spot.holds
	if what=="Fuse" then
		self.card=self.card or label(self,spot,spot.home)
		if self.card then self.card.Parent=self.folder end
		if not self.taken[FIRST] then place(self,FIRST,spot) end
	elseif what=="Second" then
		if self.plan.notes[spot.id] then paper(self,spot) end
		if not self.taken[SECOND] then place(self,SECOND,spot) end
	elseif what=="Note" then paper(self,spot)
	elseif what=="Tin" then self.ctx.cargo:reveal("Tin",spot.home)
	elseif what=="Clock" and not self.ctx.cargo.records.Clock then place(self,"Clock",spot)
	elseif what=="Glass" and not spot.shards then
		spot.shards=shards(self,spot.home)
		spot.shards.Parent=self.folder
	end
end

-- What it is going to be. Once that has been seen it stays that, whoever lets go of it.
local function decide(self,spot)
	local before=spot.holds
	if before=="Shut" then spot.holds=Search.deal(self.plan,self.seed,spot.id) end
	if self.bag then deal(self,spot.id) end
	if spot.holds=="Stock" then spot.holds=self.plan.holds[spot.id] end
	-- The one with the corner of a page in it keeps that until somebody has the page.
	if self.fold and self.folded~=spot.id then corner(self) end
	return spot.holds~=before
end

-- It has begun to come. home is where the bottom of the tray has got to.
function Search:shown(spot,home)
	if decide(self,spot) then
		self.ctx.checkpoint:mark(self.ctx.night:keep())
		self.ctx.dirty=true
	end
	local what=spot.holds
	if not home then return HINT[what] end
	local picture=self.ctx.drawers.picture
	local inside=Instance.new("Model")
	inside.Name="Inside"
	local function put(thing) if thing then thing.Parent=inside end end
	if self.plan.notes[spot.id] and not self.read[spot.id] then put(sheet(self,spot,home)) end
	if what=="Fuse" then
		put(label(self,spot,home))
		if not self.taken[FIRST] then put(picture(FIRST,home)) end
	elseif what=="Second" then
		if not self.taken[SECOND] then put(picture(SECOND,home)) end
	elseif what=="Clock" then
		if not self.ctx.cargo.records.Clock then put(picture("Clock",home)) end
	elseif what=="Tin" then put(picture("Tin",home))
	elseif what=="Glass" then put(shards(self,home)) end
	return HINT[what],inside
end

-- All the way out. Drawers has already left it standing open.
function Search:turned(spot,p)
	if spot.opened then return end
	decide(self,spot)
	spot.opened=true
	self.opened[spot.id]=true
	turnOut(self,spot)
	self.ctx.trace("Found",spot.id.." / "..spot.holds.." / "..(if p then p.slot else 0))
	self.ctx.checkpoint:mark(self.ctx.night:keep())
	self.ctx.dirty=true
end
-- Out, and nobody's hand was on it.
function Search:undo(spot)
	if spot.opened then return end
	self.ctx.drawers:assign(spot.id,{open=true})
	self:turned(spot)
end

-- Pages are read with an ordinary press, which comes here through the jobs.
-- The pockets on the rail in Storage are its own as well: somebody who tears at one of
-- those has made the same noise as somebody who tears at a drawer.
function Search:owns(id)
	return self.index[id]~=nil or self:page(id)~=nil or string.match(id,"^Pocket[1-4]$")~=nil
end
-- Somebody knows where it is. room is where they would like it to be, or nil. Gives back
-- where it really is from now on. Nothing that is open already can be meant.
function Search:sign(room)
	local plan=self.plan
	if not plan then return nil end
	local before=plan.sign
	local where=Search.assign(plan,self.seed,room)
	if plan.sign~=before then
		self.ctx.trace("Signed",tostring(where))
		-- Written down without a word to the night: nobody has got anywhere yet, and keep()
		-- would say that they had.
		local night=self.ctx.night
		night.kept.Search=self:save()
		self.ctx.checkpoint:mark(night:row())
		self.ctx.dirty=true
	end
	return where
end
-- The shut place, or the one that was, in the room where the first fuse is or was.
function Search:signed()
	local plan=self.plan
	if not plan then return nil end
	return plan.first or plan.sign and sealed(plan,plan.sign) or nil
end
-- A page that somebody has read and that was in no drawer of these. It is written down
-- with the others. True the first time.
function Search:wrote(key,note)
	if self.read[key] then return false end
	self.read[key],self.extra[key]=true,note
	table.insert(self.order,note)
	self.ctx.dirty=true
	return true
end
-- A page that lies somewhere and not in a drawer. key is a word of letters and numbers and
-- stays the same all night, note is what NoteView reads, cf is the middle of the sheet with
-- the reader at its -Z, and room is where that is. Say it again on every stage: one that has
-- been read is not put back. Its number is dealt to no drawer after that.
function Search:leave(key,note,cf,room)
	if not self.plan or not string.match(key,"^%a%w*$") or self.index[key] then return false end
	local plan=self.plan
	local page=string.match(note,"^%d+")
	if plan.left and page then plan.left[page]=true end
	if self.read[key] then return false end
	local row=self.laid[key]
	if not row then
		self.sheets=(self.sheets or 59)+1
		row={number=self.sheets}
		self.laid[key]=row
	elseif row.note~=note or row.at~=cf then clearPage(self,key) end
	row.note,row.at,row.room=note,cf,room
	lying(self,key)
	return true
end
function Search:page(id)
	for key,page in self.pages do if page.id==id then return page,key end end
	return nil
end
function Search:canStart(p,handle)
	if p.hand then return false,"Free your hands" end
	return self:page(handle.Name)~=nil,"Nothing there"
end
function Search:open(p,handle)
	local ctx=self.ctx
	local page,key=self:page(handle.Name)
	if not page then return false end
	local at=handle.CFrame.Position
	if self.laid[key] then self:wrote(key,page.note)
	else
		self.read[key]=true
		table.insert(self.order,page.note)
	end
	clearPage(self,key)
	if self.fold and self.folded==key then corner(self) end
	ctx.emit("Page",at,p.slot.." "..page.note)
	ctx.checkpoint:mark(ctx.night:keep())
	ctx.dirty=true
	return true
end

-- Beginning -----------------------------------------------------------------------------------
local function unpackState(self,text)
	self.opened,self.read,self.poses,self.order,self.extra={},{},{},{},{}
	self.shut=false
	self.bag,self.dealt=nil,nil
	local dealt=string.match(text or "","^deal=([^;]*);")
	if dealt and not self.plan.order then
		stock(self)
		for id in string.gmatch(dealt or "","%w+") do
			if self.index[id] then deal(self,id) end
		end
	end
	for key,value in string.gmatch(text or "","(%w+)=([^;]*);") do
		if key=="open" then for id in string.gmatch(value,"%S+") do if self.index[id] then self.opened[id]=true end end
		elseif key=="read" then
			for id in string.gmatch(value,"%S+") do
				if self.plan.notes[id] and not self.read[id] then
					self.read[id]=true
					table.insert(self.order,self.plan.notes[id])
				end
			end
		elseif key=="page" then
			for id,note in string.gmatch(value,"(%w+)~(%S+)") do self:wrote(id,note) end
		elseif key=="shut" then self.shut=value=="1"
		elseif key~="deal" and key~="reyes" and key~="carry" and key~="reserved" and key~="hints" and key~="sign" and key~="left" and value~="" then self.poses[key]=value end
	end
end

function Search:save()
	local opened,read={},{}
	for _,spot in self.spots do if self.opened[spot.id] then table.insert(opened,spot.id) end end
	for _,note in self.order do
		for id,text in self.plan and self.plan.notes or {} do if text==note then table.insert(read,id) end end
	end
	local out="open="..table.concat(opened," ")..";read="..table.concat(read," ")..";shut="..(if self.shut then "1" else "0")..";"
	if self.dealt then out="deal="..table.concat(self.dealt," ")..";"..out end
	local extra={}
	for key,note in self.extra do table.insert(extra,key.."~"..note) end
	table.sort(extra)
	if extra[1] then out..="page="..table.concat(extra," ")..";" end
	if self.plan and self.plan.order then
		if self.plan.hints then out..="hints=1;" end
		if self.plan.signs then
			local left={}
			for page in self.plan.left do table.insert(left,page) end
			table.sort(left)
			if left[1] then out..="left="..table.concat(left," ")..";" end
			out..="sign="..(self.plan.sign or "")..";"
		end
		if self.plan.reyes then out..="reyes=1;" end
		if self.plan.carry then out..="carry="..self.plan.carry..";" end
		if self.plan.reserved then out..="reserved=1;" end
		if self.plan.clockOut then out..="clockOut="..self.plan.clockOut.." "..self.plan.clockIndex..";" end
		out..="deal="..self.plan.limit.." "..table.concat(self.plan.order," ")..";"
	end
	local records=self.ctx.cargo.records or {}
	for _,id in {FIRST,SECOND,"Clock"} do
		local item=records[id]
		local at
		if item and (item.state=="Loose" or item.state=="Settling") then at=item.pose.Position
		elseif item and item.owner and item.owner.root then at=item.owner.root.Position-UP*3 end
		-- Round-trip the float32 position. Rounding a valid drop toward a
		-- neighbour can make the next support audit send it back to its drawer.
		if at then out..=("%s=%.9g %.9g %.9g;"):format(id,at.X,at.Y,at.Z) end
	end
	return out
end

local function lay(self)
	local ctx,facts=self.ctx,self.facts
	local night=ctx.night
	self.seed=night.seed
	local saved=night.kept.Search
	local limit,order=string.match(saved or "","deal=([345]) ([^;]*);")
	-- One from before there was anything to sign for goes on by the rules it began with.
	local sign=string.match(saved or "","sign=(%w*);")
	if saved and saved~="" and not limit then
		self.plan=Search.draw(night.seed)
	else
		local reserved=if limit then saved:find("reserved=1;",1,true)~=nil else nil
		self.plan=Search.layout(night.seed,night.size,limit~=nil and sign==nil,reserved)
		if limit then
			if sign and sign~="" then self.plan.sign=sign end
			if sign then for page in string.gmatch(string.match(saved,"left=([^;]*);") or "","%d+") do self.plan.left[page]=true end end
			-- Reproduce even a partially opened older deal exactly.
			self.plan.hints=saved:find("hints=1;",1,true)~=nil
			self.plan.reyes=saved:find("reyes=1;",1,true)~=nil
			self.plan.carry=tonumber(saved:match("carry=(%d+);"))
			self.plan.limit=tonumber(limit)
			local clockOut,index=saved:match("clockOut=(%w+) (%d);")
			self.plan.clockOut,self.plan.clockIndex=clockOut,tonumber(index)
			for id in order:gmatch("%S+") do Search.deal(self.plan,night.seed,id) end
			if clockOut and self.index[clockOut] then
				self.plan.clockOut=clockOut
				self.plan.holds[clockOut]="Clock"
			end
		end
	end
	unpackState(self,saved)
	self.away,self.taken={},{}
	self.knocks,self.lastKnock,self.bell,self.held={},nil,nil,nil
	self.swapAt,self.nextCheck,self.rattled,self.settleAt=nil,0,nil,nil
	if self.fold then self.fold:Destroy() self.fold=nil end
	for key in self.pages do clearPage(self,key) end
	for key in self.laid do
		if self.read[key] then self.laid[key]=nil else lying(self,key) end
	end
	if self.card then self.card:Destroy() self.card=nil end
	local seat=facts.seat2 and "Both" or facts.seat1 and (night.kept.Seated or FIRST)
	self.taken[FIRST]=seat=="Both" or seat==FIRST
	self.taken[SECOND]=seat=="Both" or seat==SECOND
	for _,id in {FIRST,SECOND} do if not self.taken[id] then lift(self,id) end end
	for _,spot in self.spots do
		if spot.shards then spot.shards:Destroy() spot.shards=nil end
		spot.holds=self.plan.holds[spot.id]
		local second=spot.id==self.plan.second
		if second and self.shut then spot.holds="Second" end
		local hung=not spot.holds and not second
		if not spot.native then self:furnish(spot,hung) end
		local opened=not spot.holds or self.opened[spot.id]==true
		arrange(self,spot,opened)
		if opened and spot.holds then turnOut(self,spot) end
	end
	corner(self)
	-- A fuse that has been in somebody's hands is never put back in a drawer that
	-- is shut again. If the record says so, it is lying in the open one.
	if facts.fuse1 and self.plan.first and not self.taken[FIRST] and not ctx.cargo.records[FIRST] then self:undo(self.index[self.plan.first]) end
	if facts.fuse2 and self.plan.second and not self.taken[SECOND] and not ctx.cargo.records[SECOND] then
		self.shut=true
		local spot=self.index[self.plan.second]
		spot.holds,spot.opened="Second",false
		self:undo(spot)
	end
	if facts.fuse1 and self.plan.second and not self.shut then self.swapAt=0 end
	if not facts.seat2 then
		board(self,"Seat"..FIRST,FIRST)
		board(self,"Seat"..SECOND,SECOND)
	end
end

-- Later acts want the clock. If nobody found it, somebody left it out.
local function setOut(self)
	if self.plan.order and not self.ctx.cargo.records.Clock then
		for _,spot in self.spots do
			if spot.holds=="Clock" then
				if not spot.opened then self:undo(spot) end
				return
			end
		end
		-- Bring out just the clock, without searching the rest for them.
		for _,spot in self.spots do
			if spot.holds=="Shut" then
				self.plan.clockOut,self.plan.clockIndex=spot.id,#self.plan.order
				self.plan.holds[spot.id],spot.holds="Clock","Clock"
				self:undo(spot)
				return
			end
		end
	end
	for _,spot in self.spots do
		if spot.holds=="Clock" and not spot.opened then self:undo(spot) return end
	end
	if not self.bag or self.ctx.cargo.records.Clock then return end
	for _,card in self.bag do
		if card.kind=="Clock" then
			place(self,"Clock",self.index[self.plan.first])
			return
		end
	end
end

function Search:stage(act,facts)
	self.facts=facts
	if self.epoch~=self.ctx.epoch then
		self.epoch=self.ctx.epoch
		lay(self)
	end
	if act>=4 then setOut(self) end
end

-- Afterwards -------------------------------------------------------------------------------------
-- Loud hands get an answer. Something knocks on another cabinet, nearer each time.
function Search:answer(pos,count)
	local want=KNOCKS[math.min(count,#KNOCKS)]
	local best,score
	for _,spot in self.spots do
		local at=spot.handle.CFrame.Position
		local far=(at-pos).Magnitude
		if far<14 or self.lastKnock and far>=self.lastKnock.far then continue end
		local off=math.abs(far-want)
		if not score or off<score then best,score=spot,off end
	end
	if not best then return end
	local at=best.handle.CFrame.Position
	local due=self.ctx.now+1.1+.35*count
	if self.lastKnock then due=math.max(due,self.lastKnock.at+1.3) end
	self.lastKnock={at=due,pos=at,far=(at-pos).Magnitude,count=count}
	table.insert(self.knocks,self.lastKnock)
end

function Search:ringing()
	local bell=self.bell
	return if bell and bell.rung>0 and bell.rung<RINGS then bell.pos else nil
end

-- Six seconds after it leaves a hand, however it left. A hand on it stops it.
local function clock(self,now)
	local ctx=self.ctx
	local item=ctx.cargo.records and ctx.cargo.records.Clock
	if not item then return end
	if item.owner then
		self.held,self.bell=true,nil
		return
	end
	if self.held then
		self.held=nil
		self.bell={at=now+RING,rung=0}
	end
	local bell=self.bell
	if not bell then return end
	bell.pos=item.pose.Position
	while bell.rung<RINGS and now>=bell.at+bell.rung-1e-6 do
		bell.rung+=1
		ctx.emit("ClockRing",bell.pos,tostring(bell.rung))
		ctx.noise(bell.pos,ctx.rules.Noise.Decoy,"Decoy",nil,"Clock")
	end
	if bell.rung>=RINGS and now>=bell.at+RINGS then self.bell=nil end
end

local function owner(self,id)
	local item=self.ctx.cargo.records and self.ctx.cargo.records[id]
	return item and item.owner
end

-- The drawer that was hanging open. Nobody has to have been near it.
local function swap(self,now)
	local ctx=self.ctx
	local spot=self.index[self.plan.second]
	local at=spot.handle.CFrame.Position
	spot.empty=nil
	spot.handle:SetAttribute("Empty",nil)
	self.swapAt,self.shut,self.settleAt=nil,true,now+1.5
	spot.holds="Second"
	if not spot.native then self:furnish(spot,false) end
	self.opened[spot.id]=nil
	arrange(self,spot,false)
	ctx.emit("Shut",at,spot.id)
	ctx.trace("SecondFuse",spot.id)
	ctx.dirty=true
end

-- The latch usually falls a building away. Let the loose ceramic settle
-- once in earshot, on the actual tray, while there's still a reason to look.
local function settle(self,now)
	if not LOOSE_SQUARE or not self.shut or self.rattled or self.facts.fuse2 then return end
	local ctx=self.ctx
	local spot=self.index[self.plan.second]
	if not spot or spot.opened or ctx.night.pumps.on or now<(self.settleAt or 0) then return end
	local at=spot.handle.CFrame.Position
	for _,p in ctx.crew do
		if p.connected and p.life=="Up" and p.room==spot.room and p.root and not p.hide
			and (p.root.Position-at).Magnitude<23 then
			self.rattled=true
			ctx.emit("DrawerHint",at,"Metal")
			return
		end
	end
end

-- Nothing in there that anybody could take. nil while there is.
local function vain(self,spot)
	if self.pages[spot.id] then return nil end
	for _,item in self.ctx.cargo.records do
		if item.state=="Loose" and (item.pose.Position-spot.home.Position).Magnitude<1.5 then return nil end
	end
	return if spot.shards then "broken glass" else "empty"
end

-- A small amber work light, like the ones over the doors. Only light
-- a destination once it is known, using the same drawer as the brass tag.
local function lamp(folder,cf,exit)
	-- A tube in an iron frame with a wire guard, the kind that is hung up on a nail. The
	-- same from the front and from behind, because nobody here knows which way it looks.
	-- The grade in there turns a plain amber to acid yellow, so the glass is redder than
	-- the light that comes out of it.
	local amber,iron=Color3.fromRGB(255,186,83),Color3.fromRGB(41,37,33)
	local function steel(name,size,at)
		local p=slab(folder,name,size,cf*at,iron)
		p.Material=Enum.Material.CorrodedMetal
		return p
	end
	-- Beside a sign it has to be seen past the edge of the case, so it is longer there and
	-- hangs a little further out.
	local long=if exit then .8 else .54
	if exit then cf*=C(0,0,-.05) end
	local lens=slab(folder,"WorkLight",V(long,.08,.08),cf,Color3.fromRGB(205,84,22))
	lens.Material=Enum.Material.Neon
	-- Beside a sign nothing may stand out past the glass: the letters are read from the side.
	local thick=if exit then .1 else .15
	for _,x in {-1,1} do steel("Lamp cap",V(.08,thick,thick),C(x*(long*.5+.04),0,0)) end
	if not exit then
		steel("Lamp rail",V(long+.2,.045,.13),C(0,.1,0))
		for _,x in {-long*.19,long*.19} do
			for _,z in {-.07,.07} do steel("Lamp wire",V(.014,.16,.014),C(x,.02,z)) end
		end
	end
	local light=Instance.new(if exit then "SurfaceLight" else "PointLight")
	if exit then light.Face=Enum.NormalId.Front end
	light.Color,light.Range,light.Brightness=amber,8,1.4
	light.Parent=lens
end

local function doorway(self,room,destination)
	local scenery=self.ctx.world.Scenery:FindFirstChild(room)
	if not scenery then return end
	for _,plate in scenery:GetChildren() do
		local face=plate.Name=="Plate" and plate:FindFirstChild("Print")
		local label=face and face:FindFirstChild("Destination")
		if label and label.Text:sub(1,3)==destination then
			-- Recess into the exit cassette beside the printed face, clear of the relay.
			local side=if room=="L08" and destination=="L05" then 1 else -1
			local edge=plate.CFrame*C(side*(plate.Size.X/2+.095),.15,.055)
			lamp(self.lights,edge*CFrame.Angles(0,0,math.pi/2),true)
			return
		end
	end
end

-- Let the tag come up and the swapped tray settle before lighting it.
-- A loose fuse takes priority, in the same order as the work order.
local function recovery(self,night)
	local records=self.ctx.cargo.records
	local first,second=records[FIRST],records[SECOND]
	if first and first.state=="Loose" or night.facts.fuse2 and second and second.state=="Loose" then
		local plain=night:plain()
		if plain and plain.recover then
			local item=if plain.fact=="fuse1" then first else second
			return nil,plain.room,item.pose
		end
	elseif not night.facts.fuse2 and self.shut and self.ctx.now>=(self.settleAt or 0) then
		local spot=self.index[self.plan.second]
		if spot then return spot,spot.room end
	end
end

-- Main Hall connects every wing except Cafeteria and Medical, which
-- share the Security junction. Include the lift for a returning crew.
local function returnDoors(self,room)
	local branch=room=="L04" or room=="L07"
	local via=if branch then "L08" else room
	if room~="L09" then
		doorway(self,"L09",if via=="L08" or room=="L01" or room=="L02" then via else "L05")
	end
	if via~="L05" then doorway(self,"L05",via) end
	if branch then doorway(self,"L08",room)
	elseif room~="L08" then doorway(self,"L08","L05") end
	local from=self.plan.room
	if from and from~=room and from~="L08" and from~="L05" and from~="L09" then
		doorway(self,from,if from=="L04" or from=="L07" then "L08" else "L05")
	end
end

-- Once Dispatch sends the crew to the fuse box, use the direct ramps
-- from Maintenance and the Laboratory. Keep the signs useful after a detour.
local function generatorLights(self,lightBox)
	doorway(self,"L01","L05")
	doorway(self,"L02","L03")
	doorway(self,"L04","L08")
	doorway(self,"L05","L03")
	doorway(self,"L06","L03")
	doorway(self,"L07","L06")
	doorway(self,"L08","L05")
	doorway(self,"L09","L05")
	if not lightBox then return end
	local triangle=self.ctx.handles.SeatTriangle
	local square=self.ctx.handles.SeatSquare
	if triangle and square then
		lamp(self.lights,triangle.CFrame:Lerp(square.CFrame,.5)*C(0,.75,0))
	end
end

local function workLights(self)
	local night=self.ctx.night
	local target,room,drop,lightBox
	if not night.facts.fuse1 then
		local first=self.plan.first
		if self.plan.sign or (first and self.opened[first]) then
			target=self.index[self:signed()]
		end
		if target then
			room=target.room
		elseif self.fold then
			target=self.index[self.folded]
		elseif #self.order>0 then
			room="L01"
		end
	elseif night.act==1 then
		target,room,drop=recovery(self,night)
		if not room and night.facts.fuse2 and not night.facts.seat2 then
			room="L03"
			lightBox=true
		end
	elseif night.act==2 and not night.facts.third3 then
		-- On a wipe the crew returns to Loading Bay while the wheel
		-- is still in Generator. The sockets no longer need attention.
		room="L03"
	end
	if target==self.lit and room==self.litRoom and drop==self.litDrop and lightBox==self.litBox then return end
	self.lit,self.litRoom,self.litDrop,self.litBox=target,room,drop,lightBox
	if self.lights then self.lights:Destroy() self.lights=nil end
	if not target and not room then return end
	self.lights=Instance.new("Folder")
	self.lights.Name="WorkLights"
	self.lights.Parent=self.folder
	if drop then
		lamp(self.lights,drop*C(0,.12,0))
	elseif target then
		-- Fixed rail above the moving tray. Leave it on until the pickup.
		if target.native then
			lamp(self.lights,target.handle:GetAttribute("Closed")*C(0,.72,-1.15))
		elseif target.kind=="Chest" then
			lamp(self.lights,target.base*C(0,2.3,-.70))
		else
			lamp(self.lights,target.base*C(0,3.41,-1.10))
		end
	end
	if lightBox or night.act==2 then
		generatorLights(self,lightBox)
	elseif night.facts.fuse1 then
		returnDoors(self,room)
	elseif room=="L04" or room=="L07" or room=="L08" then
		doorway(self,"L01","L05")
		doorway(self,"L05","L08")
		doorway(self,"L09","L08")
		if room~="L08" then doorway(self,"L08",room) end
	elseif room=="L06" then
		doorway(self,"L01","L05")
		doorway(self,"L09","L05")
		doorway(self,"L05",room)
	elseif room then
		doorway(self,"L09",room)
		-- Storage, where the slip is read, and the hall have doors of their own to the laboratory.
		if room=="L02" then
			doorway(self,"L01",room)
			doorway(self,"L05",room)
		end
	end
end

function Search:tick(_dt)
	local ctx=self.ctx
	local now=ctx.now
	local night=ctx.night
	if not self.plan then return end
	local facts=night.facts
	-- Nobody has found out where it is, and Dispatch is about to say.
	if not facts.fuse1 and not self.plan.room and not self.plan.sign and (night.mercy>=1 or night.idle>=LOST) then self:sign() end
	if not facts.fuse1 then
		local p=owner(self,FIRST)
		if p then
			if self.card then self.card:Destroy() self.card=nil end
			night:fact("fuse1",p.slot)
			ctx.emit("Tag",p.root.Position,p.slot.." "..self.plan.tag)
			self.swapAt=now
		end
	elseif not facts.fuse2 then
		local p=owner(self,SECOND)
		if p then night:fact("fuse2",p.slot) end
	end
	if self.swapAt then swap(self,now) end
	settle(self,now)
	local knock=self.knocks[1]
	if knock and now>=knock.at then
		table.remove(self.knocks,1)
		ctx.emit("Knock",knock.pos,tostring(knock.count))
	end
	clock(self,now)
	workLights(self)
	if now<self.nextCheck then return end
	self.nextCheck=now+.5
	for _,spot in self.spots do
		-- Lost furniture gives up what was in it. Nothing stays where no hand can go.
		if spot.holds and not spot.opened and (not spot.handle.Parent or ctx.handles[spot.id]~=spot.handle) then
			self:turned(spot)
		end
		-- What it says to a hand that goes into it for nothing.
		local empty=if not spot.opened then nil else vain(self,spot)
		if empty~=spot.empty then
			spot.empty=empty
			spot.handle:SetAttribute("Empty",empty)
		end
	end
end

-- Site order is stable across crew snapshots and checkpoint replay.
function Search:nextDrawer()
	local plan=self.plan
	if not plan then return nil end
	for _,site in sites do
		if plan.holds[site.id]=="Shut" and site.id~=plan.clear then return site.room end
	end
	return nil
end

-- The next place worth opening: where the fuse is once that is settled, and until then the
-- first that is still shut. Its room and its name.
function Search:target(name)
	local plan=self.plan
	if not plan then return nil end
	if name=="fuse2" then return plan.away,plan.second end
	local id=self:signed()
	if id and (plan.room or plan.sign) then return plan.room or plan.sign,id end
	for _,site in sites do
		if plan.holds[site.id]=="Shut" and site.id~=plan.clear then return site.room,site.id end
	end
	return nil
end

function Search:where(name)
	if not self.plan then return nil end
	return if name=="fuse1" then self.plan.room or self.plan.sign elseif name=="fuse2" then self.plan.away else nil
end

function Search:snapshot()
	if not self.plan then return nil end
	local notes={}
	for i,note in self.order do notes[i]=note end
	return {notes=notes,tag=if self.facts and self.facts.fuse1 then self.plan.tag else nil}
end

return Search
