-- The Main Hall has six ways in, and a folding gate in every one of them. The cage is not
-- what catches him. The hall is, and the day shift learnt that the hard way: they stood at
-- the winch and looked at the cage, and he came in behind them.
--
-- Two of the six are shut from the beginning of act four. One is torn off its rail and
-- nobody shuts it any more, another one every night. That leaves three. With all five shut
-- there is one place that he can come from, and it is the one that everybody can see.
--
-- For Cage, and for whoever looks:
--   shut()          how many of the five are latched
--   sealed()        true while there is only the torn one left
--   way()           the way he comes by: a row of Ways, or nil while he may take any
--   by(id)          keeps him to one of them for as long as it is said. nil lets go of him
--   behind()        the open way nearest to the back of whoever kneels at the winch
--   outside(id)     floor under somebody who stands at that way and is not in yet
--   try(from)       the shut ones, the best to try first, for somebody who comes from there
--   shake(id, s)    both his hands in the mesh
--   onSeal          called when the last of the five goes shut
--   torn            the id of the torn one
--
-- What is latched holds him and holds people, and lets light and sound through. A gate that
-- is only half across is no gate: he puts it aside. Both sides can open one and shut one,
-- so nobody is ever locked in, or out.
--
-- Handles HallGate1 to 6, from either side, in order of Ways. Cues, at the middle of the way:
--   HallGate(id/Shut Open Aside)   HallShake(id)   HallThrough(id) he has come in by the torn one
local Gates={}
Gates.__index=Gates
local V,C=Vector3.new,CFrame.new
local UP=Vector3.yAxis
local FLAT=V(1,0,1)
local ACT,ROOM=4,"L05"
-- at is the middle of the opening on the floor, along runs from the end where it is folded
-- up to the end where it latches, and out is the way out of the hall. The one at the back of
-- the winch latches at the far end: there is no opening it by mistake for the chain.
local Z=Vector3.zAxis
local X=Vector3.xAxis
local ways={
	{id="Bay",node="L05toL09",at=V(-29.8,0,2.95),along=Z,out=-X,span=11.7,room="L09"},
	{id="Security",node="L05toL08",at=V(-29.8,0,16.15),along=Z,out=-X,span=13.2,room="L08"},
	{id="Laboratory",node="L05toL02",at=V(0,0,-25.8),along=X,out=-Z,span=11.9,room="L02"},
	{id="Maintenance",node="L05toL06",at=V(29.8,0,-2.5),along=-Z,out=X,span=11.9,room="L06"},
	{id="Storage",node="L05toL01",at=V(-29.8,0,-16.15),along=Z,out=-X,span=11.2,room="L01",early=true},
	{id="Generator",node="L05toL03",at=V(29.8,0,-16.65),along=-Z,out=X,span=11.6,room="L03",early=true},
}
for i,way in ways do way.index,way.handle=i,"HallGate"..i end
table.freeze(ways)
Gates.Ways=ways
-- A gate folded up, how far short of the far post the bars stop, so that a hand can get at
-- the latch, and the height and thickness of it.
local STACK,LATCH,TALL,THICK=1.4,.62,9.7,.3
local LEAVES=4
Gates.Stack,Gates.Tall,Gates.Latch=STACK,TALL,LATCH
local QUIET,HURRIED=4,1.4
-- How near he has to be to put one aside that is not latched, and how near he is through.
local ASIDE,THROUGH=6.5,3
local STAND=2.5
-- Put in order by nobody: not with anybody this near, and not where anybody looks.
local NEAR,TIDY=15,12

local function place(way,along,out,y)
	return way.at+way.along*along+way.out*(out or 0)+UP*(y or 0)
end
Gates.place=place

-- The part of a gate that stops a body, in four pieces, each of them there from when the
-- gate has got that far. Offline floors are laid with them as well.
function Gates.leaves(way)
	local out={}
	local half=way.span*.5
	local long=(way.span-LATCH)/LEAVES
	for k=1,LEAVES do
		local p=Instance.new("Part")
		p.Name="Barrier"
		p.Size=V(if math.abs(way.along.X)>.5 then long else THICK,TALL,if math.abs(way.along.X)>.5 then THICK else long)
		p.CFrame=C(place(way,-half+(k-.5)*long,0,TALL*.5))
		p.Transparency=1
		p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
		-- Bars. Whoever is on the other side can be seen, and heard.
		p:SetAttribute("SightGlass",true)
		-- And they are no wall between a hand and the gate it is sliding: see ctx.reach.
		p:SetAttribute("Handle",way.handle)
		out[k]=p
	end
	return out
end

-- Which of the four that can tear is torn. Every four nights each of them has been it once,
-- and never one of them twice running.
local function hand(block)
	local state=(block*7919+48271)%2147483646+1
	local list={1,2,3,4}
	for i=4,2,-1 do
		state=state*48271%2147483647
		local j=1+math.floor(state/64)%i
		list[i],list[j]=list[j],list[i]
	end
	return list
end
function Gates.tornOn(seed)
	seed=math.floor(math.abs(seed or 0))
	local block,n=seed//4,seed%4+1
	local list=hand(block)
	if block>0 and hand(block-1)[4]==list[1] then list[1],list[2]=list[2],list[1] end
	return ways[list[n]].id
end

-- What is painted on the floor --------------------------------------------------------------
local CHALK=Color3.fromRGB(196,200,190)
local function line(parent,x1,y1,x2,y2,thick,alpha)
	local f=Instance.new("Frame")
	f.Name="Chalk"
	f.AnchorPoint=Vector2.new(.5,.5)
	local dx,dy=x2-x1,y2-y1
	f.Position=UDim2.fromOffset((x1+x2)*.5,(y1+y2)*.5)
	f.Size=UDim2.fromOffset(math.sqrt(dx*dx+dy*dy)+thick*.6,thick)
	f.Rotation=math.deg(math.atan2(dy,dx))
	f.BackgroundColor3,f.BackgroundTransparency,f.BorderSizePixel=CHALK,alpha or .16,0
	f.Parent=parent
	return f
end
-- The hall from above, as it lies. North is where the Laboratory is.
local WIDE,DEEP,DOTS=4.4,3.6,130
local function plan(parent)
	local p=Instance.new("Part")
	p.Name="Hall plan"
	p.Size,p.CFrame=V(WIDE,.02,DEEP),C(-24.3,.03,-6.2)
	p.Transparency=1
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	local ui=Instance.new("SurfaceGui")
	ui.Name,ui.Face="Print",Enum.NormalId.Top
	ui.SizingMode,ui.PixelsPerStud=Enum.SurfaceGuiSizingMode.PixelsPerStud,DOTS
	ui.LightInfluence,ui.MaxDistance=1,34
	ui.Parent=p
	-- Studs of the hall to dots of the chalk, with room for the way round outside.
	local k=DOTS*.0485
	local ox,oy=WIDE*DOTS*.5,DEEP*DOTS*.445
	local function map(x,z) return ox+x*k,oy+z*k end
	local function stroke(x1,z1,x2,z2,thick,alpha)
		local a,b=map(x1,z1)
		local c,d=map(x2,z2)
		return line(ui,a,b,c,d,thick,alpha)
	end
	-- The four walls, and the six places where there is none.
	for _,row in {
		{-30,-26,-30,-21.9},{-30,-10.4,-30,-3},{-30,9,-30,9.6},{-30,22.8,-30,26},
		{30,-26,30,-22.4},{30,-10.9,30,-8.5},{30,3.5,30,26},
		{-30,-26,-6,-26},{6,-26,30,-26},{-30,26,30,26},
	} do stroke(row[1],row[2],row[3],row[4],7) end
	-- Two of them crossed out. Those two were shut.
	for _,at in {{-30,-16.1},{30,-16.6}} do
		stroke(at[1]-3.4,at[2]-4,at[1]+3.4,at[2]+4,6)
		stroke(at[1]-3.4,at[2]+4,at[1]+3.4,at[2]-4,6)
	end
	-- The cage, hatched.
	stroke(-17,-24.8,-7,-24.8,6) stroke(-17,-15.2,-7,-15.2,6)
	stroke(-17,-24.8,-17,-15.2,6) stroke(-7,-24.8,-7,-15.2,6)
	for i=0,3 do stroke(-17+i*2.5,-15.2,-14.5+i*2.5,-24.8,3,.4) end
	-- Somebody at the winch: a ring, and no more of them than that.
	do
		local x,y=map(-24.6,-2.5)
		local ring=Instance.new("Frame")
		ring.Name,ring.AnchorPoint,ring.BackgroundTransparency="Us",Vector2.new(.5,.5),1
		ring.Position,ring.Size=UDim2.fromOffset(x,y),UDim2.fromOffset(22,22)
		local round=Instance.new("UICorner")
		round.CornerRadius=UDim.new(.5,0)
		round.Parent=ring
		local edge=Instance.new("UIStroke")
		edge.Thickness,edge.Color,edge.Transparency=5,CHALK,.1
		edge.Parent=ring
		ring.Parent=ui
	end
	-- One line. Out of the cage, out by the Laboratory, all the way round, and in again at
	-- the back of whoever stands there. Drawn twice over, the way one goes over a thing.
	local trail={{-12,-19},{-11,-13},{-3,-14},{0,-22},{0,-31},{-20,-32.5},{-37,-31},{-39.5,-14},{-39.5,0},{-37,3.4},{-30,3},{-26.6,.6}}
	for i=2,#trail do
		local a,b=trail[i-1],trail[i]
		stroke(a[1],a[2],b[1],b[2],9,.06)
		stroke(a[1]+.5,a[2]+.4,b[1]-.3,b[2]+.3,4,.35)
	end
	stroke(-26.6,.6,-29,-.6,8,.06)
	stroke(-26.6,.6,-27.4,3.4,8,.06)
	local ink=Instance.new("TextLabel")
	ink.Name="Ink"
	ink.BackgroundTransparency=1
	ink.AnchorPoint,ink.Position,ink.Size=Vector2.new(.5,1),UDim2.fromScale(.5,1),UDim2.fromScale(1,.115)
	ink.Font,ink.TextColor3,ink.TextTransparency=Enum.Font.PatrickHand,CHALK,.05
	ink.TextScaled,ink.Text=true,"HE CAME IN BEHIND ME"
	ink.Parent=ui
	p.Parent=parent
	return p
end

-- Beginning ------------------------------------------------------------------------------------
-- The steel return of the duct on the high side of the Bay ramp.
-- Leave the middle and the south rail clear for the crossing.
function Gates.returnPanel()
	local panel=Instance.new("Part")
	panel.Name="DuctReturn"
	panel.Anchored=true
	panel.Size=V(.3,6,4)
	panel.CFrame=C(-52,11.2,7)
	panel.Material=Enum.Material.Metal
	panel.Color=Color3.fromRGB(80,80,72)
	panel.CanCollide=true
	return panel
end

function Gates.new(ctx)
	local self=setmetatable({ctx=ctx,rows={},live=false,held=nil},Gates)
	local folder=Instance.new("Folder")
	folder.Name="HallGates"
	for i,way in ways do
		local model=Instance.new("Model")
		model.Name="HallGate"..way.id
		local bars=Gates.leaves(way)
		for _,p in bars do p.Parent=model end
		model.Parent=folder
		self.rows[way.id]={way=way,index=i,model=model,bars=bars,cover=0,latched=false,torn=false}
	end
	plan(folder)
	Gates.returnPanel().Parent=folder
	folder.Parent=ctx.world.Scenery
	self.folder=folder
	return self
end

local function crew(ctx)
	local out={}
	for _,p in ctx.crew do
		if p.connected and p.life~="Dead" and p.root and p.root.Parent then table.insert(out,p) end
	end
	return out
end

local function hunter(self)
	local h=self.ctx.hunter
	return if type(h)=="table" and h.nav and h.nav.byId then h else nil
end

-- The map ------------------------------------------------------------------------------------------
-- He never comes out of the ceiling in there. If he could, it would not matter what was shut.
-- Both of these belong to one hunter and are made anew with it.
local function fence(self,h)
	if self.fenced==h.nav then return end
	self.fenced=h.nav
	local nav,director=h.nav,h.director
	local hidden=nav.hidden
	nav.hidden=function(g,goal,most)
		local list=hidden(g,goal,most)
		if not self.live then return list end
		-- The powered Bay itself is off limits. The ramp below its lamps
		-- still has a blind landing behind the steel return.
		if self.torn=="Bay" and self:sealed() and self.ctx.grid:ward("L09")
			and (goal-self.rows.Bay.way.at).Magnitude<8 then
			local at=h.physics:support(V(-56,11.5,7.1))
			if at and not h.physics:protected(at) and g:path(at,goal) then
				table.insert(list,1,{id="RampReturn",point=at,length=(goal-at).Magnitude})
			end
		end
		for i=#list,1,-1 do if list[i].room==ROOM then table.remove(list,i) end end
		return list
	end
	if director and director.validPost then
		local valid=director.validPost
		director.validPost=function(d,post)
			if self.live and post.room==ROOM then return false end
			return valid(d,post)
		end
	end
end
local function chart(self)
	local h=hunter(self)
	if not h then return end
	fence(self,h)
	local nav=h.nav
	local changed=false
	for id,row in self.rows do
		local node=nav.byId[row.way.node]
		if not node then continue end
		local shut=self.live and (row.latched or self.held~=nil and self.held~=id) or false
		if (node.shut==true)~=shut then
			node.shut=if shut then true else nil
			changed=true
		end
	end
	if changed then nav.revision+=1 end
end

-- The bars ----------------------------------------------------------------------------------------------
-- Nobody is left standing in the steel. They go whichever way was nearer.
-- A worker absent during the sweep can return while only some leaves
-- are solid. Match the push for a bystander, even before the latch catches.
function Gates:reentry(cf)
	if math.abs(cf.Position.Y-3)>6 then return end
	for _,row in self.rows do
		local way=row.way
		local half=(way.span-LATCH)/LEAVES*.5
		for _,bar in row.bars do
			if not bar.CanCollide then continue end
			local rel=cf.Position-bar.CFrame.Position
			local off=rel:Dot(way.out)
			if math.abs(rel:Dot(way.along))<=half+1 and math.abs(off)<1.35 then
				local side=if off<0 then -1 else 1
				return cf+way.out*(side*1.6-off)
			end
		end
	end
end

local function push(self,row,k)
	local way,ctx=row.way,self.ctx
	local bar=row.bars[k]
	local half=(way.span-LATCH)/LEAVES*.5
	for _,p in crew(ctx) do
		if p.hide then continue end
		local rel=p.root.Position-bar.CFrame.Position
		local off=rel:Dot(way.out)
		if math.abs(rel:Dot(way.along))>half+1 or math.abs(off)>=1.35 or math.abs(p.root.Position.Y-3)>6 then continue end
		local grip=p.hold
		local drawing=grip and grip.part==row.part
		-- At the centreline, leave the operator on the winch side.
		local side=if off<0 or (drawing and math.abs(off)<.01) then -1 else 1
		local shift=way.out*(side*1.6-off)
		ctx:position(p,p.root.CFrame+shift)
		-- Haul measures walking from the grip origin. Move it by only
		-- the gate's own push so a voluntary step still lets go.
		if drawing and grip.from then
			grip.from+=shift
		end
	end
end
local function cover(self,row,at)
	local changed=(row.cover==1)~=(at==1)
	row.cover=at
	local way=row.way
	local long=(way.span-LATCH)/LEAVES
	local edge=STACK+(way.span-STACK-.15)*at
	for k,bar in row.bars do
		if changed then bar:SetAttribute("GripDoor",if at==1 then way.handle else nil) end
		local on=at>0 and edge>=long*k-1e-3
		if bar.CanCollide~=on then
			bar.CanCollide,bar.CanQuery=on,on
			if on then push(self,row,k) end
		end
	end
end

local rig
local function say(self,row,what)
	self.ctx.emit("HallGate",place(row.way,0,0,4),row.way.id.."/"..what)
	self.ctx.trace("Hall",row.way.id.." / "..what)
end

function Gates:shut()
	local n=0
	for _,row in self.rows do if row.latched then n+=1 end end
	return n
end
function Gates:sealed() return self.live and self:shut()==#ways-1 end

local function latch(self,row,on,quiet)
	if row.latched==on then return end
	local whole=self:sealed()
	row.latched=on
	self.inspected={}
	if not quiet then
		say(self,row,if on then "Shut" else "Open")
		if on then self.ctx.night:progress() end
	end
	chart(self)
	self.ctx.dirty=true
	if not whole and self:sealed() and self.onSeal then self.onSeal(not quiet) end
end

-- What a hand does here depends on where the gate is, and so does everything a client has
-- worked out about it. So it is a new handle each time.
local function strip(self,row)
	self.ctx.haul:remove(row.way.handle)
	if row.post then row.post:Destroy() row.post=nil end
	if row.part then row.part:Destroy() row.part=nil end
end
function rig(self,row)
	strip(self,row)
	if not self.live or row.torn then return end
	local ctx,way=self.ctx,row.way
	local closing=not row.latched
	local half=way.span*.5
	local far=way.span-STACK-.15
	local from=if closing then -half+STACK else half-.15
	local dir=if closing then way.along else -way.along
	local spot=place(way,from,0,3.35)
	-- The post that a hand goes on, with a bar the height of a person to pull at.
	local post=Instance.new("Model")
	post.Name=way.handle
	local bar=Instance.new("Part")
	bar.Name="Post"
	bar.Shape=Enum.PartType.Cylinder
	bar.Size=V(2.2,.13,.13)
	bar.CFrame=CFrame.lookAt(spot,spot+dir)*CFrame.Angles(0,0,math.pi*.5)
	bar.Color,bar.Material=Color3.fromRGB(70,66,56),Enum.Material.Metal
	bar.Anchored,bar.CanCollide,bar.CanTouch,bar.CanQuery=true,false,false,false
	bar.Parent=post
	post.PrimaryPart=bar
	local home=bar.CFrame
	post:SetAttribute("Motion","Slide")
	post:SetAttribute("Home",home)
	post:SetAttribute("Axis",home:VectorToObjectSpace(dir))
	post:SetAttribute("Travel",far)
	local mark=Instance.new("Attachment")
	mark.Name="Hand"
	mark.Parent=bar
	post.Parent=self.folder.Parent
	row.post=post
	local h=Instance.new("Part")
	h.Name=way.handle
	h.Size,h.Transparency=V(.5,1.6,.5),1
	h.Anchored,h.CanCollide,h.CanTouch,h.CanQuery,h.CastShadow=true,false,false,false,false
	h.CFrame=CFrame.lookAt(spot,spot+dir)
	-- Whoever draws the lattice has to know which end of the way it starts from.
	h:SetAttribute("Closing",closing)
	h.Parent=ctx.world.Handles
	row.part=h
	ctx.haul:add(way.handle,{solver="Slide",part=h,at=if closing then row.cover else 1-row.cover,catch=false,hands=1,
		seconds=QUIET,hurried=HURRIED,label=if closing then "Slide it shut" else "Slide it back",room=ROOM,
		can=function(p) return p.life=="Up" end,
		onMove=function(haul)
			cover(self,row,if closing then haul.at else 1-haul.at)
			if not closing and haul.at>.02 then latch(self,row,false) end
		end,
		onDone=function(_,p)
			row.by=p and p.slot
			if not self.live then row.tidy=false end
			cover(self,row,if closing then 1 else 0)
			latch(self,row,closing)
			if not closing then say(self,row,"Back") end
			rig(self,row)
			ctx.checkpoint:mark(ctx.night:keep())
		end})
end

-- He does not know what a gate is. What is not latched goes aside.
local function aside(self,row)
	cover(self,row,0)
	say(self,row,"Aside")
	rig(self,row)
end

-- For Cage -----------------------------------------------------------------------------------------------------
function Gates:way() return self.held and self.rows[self.held].way or self:sealed() and self.rows[self.torn].way or nil end
function Gates:by(id)
	if not self.live or id and (not self.rows[id] or self.rows[id].latched) then id=nil end
	if self.held==id then return id~=nil end
	self.held=id
	chart(self)
	return id~=nil
end
-- In the order of ways: at their backs first.
function Gates:behind()
	for _,way in ways do if not self.rows[way.id].latched and not self.ctx.grid:ward(way.room) then return way.id end end
	return self.torn
end
function Gates:outside(id)
	local way=self.rows[id].way
	return place(way,if id=="Bay" or id=="Security" then 1.2 else 0,STAND,1.6),place(way,0,0,4.4)
end
function Gates:open(id) return not self.rows[id].latched end

-- On foot from there to that way, outside. nil if there is none.
function Gates:walk(from,id)
	local h=hunter(self)
	if not h or not from then return nil end
	local d=h.nav:distance(from,(self:outside(id)),nil,false)
	return if d<math.huge then d else nil
end
-- Whichever he passes, and then one that is not far from the torn one. That order.
function Gates:try(from)
	local list={}
	local goal=self:outside(self.torn)
	-- Keep his departure out of view of the hand on the chain. Across the
	-- west pair he would have to walk directly past the operator.
	local back={}
	for id,row in self.rows do
		-- He cannot reach the other side of a gate in a powered room.
		if row.latched and not self.ctx.grid:ward(row.way.room) then
			local choices=if id=="Bay" or id=="Security" then back else list
			table.insert(choices,{id=id,near=self:walk(from or goal,id) or 400,last=self:walk(goal,id) or 400,index=row.index})
		end
	end
	if #list<2 then for _,row in back do table.insert(list,row) end end
	table.sort(list,function(a,b)
		if a.last==b.last then return a.index<b.index end
		return a.last<b.last
	end)
	local second=list[1]
	-- Finish away from the long straight sightline down the laboratory ramp.
	if second and second.id=="Laboratory" then second=list[2] or second end
	table.sort(list,function(a,b)
		if a.near==b.near then return a.index<b.index end
		return a.near<b.near
	end)
	local first=list[1]
	if first==second then first=list[2] end
	local out={}
	if first and not self.inspected[first.id] then table.insert(out,first.id) end
	if second and not self.inspected[second.id] then table.insert(out,second.id) end
	return out
end
function Gates:shake(id,seconds)
	local row=self.rows[id]
	self.shaken={id=id,at=self.ctx.now,seconds=seconds or 3}
	self.ctx.emit("HallShake",place(row.way,0,0,4),id)
	self.ctx.trace("Hall","He tries "..id)
	self.ctx.dirty=true
end

-- The act --------------------------------------------------------------------------------------------------------
local function unpack(text)
	local kept={}
	for key,value in string.gmatch(text or "","(%w+)=([%w ]*);") do kept[key]=value end
	return kept
end
function Gates:save()
	if not self.seeded then return nil end
	local list={}
	for _,way in ways do if self.rows[way.id].latched then table.insert(list,way.id) end end
	return ("shut=%s;early=%d;"):format(table.concat(list," "),if self.early then 1 else 0)
end

-- Nobody in there or near it, and nobody looking.
local function unseen(self,row)
	local ctx=self.ctx
	local at=place(row.way,0,0,4)
	for _,p in crew(ctx) do
		if p.room==ROOM or (p.root.Position-at).Magnitude<NEAR then return false end
	end
	local h=hunter(self)
	if h and h.position and (h.position-at).Magnitude<TIDY then return false end
	return not (h and h.director and h.director.observed and h.director:observed(at))
end

function Gates:stage(act,_facts)
	local ctx=self.ctx
	local fresh=self.epoch~=ctx.epoch
	if fresh then
		self.epoch,self.held,self.shaken,self.was,self.fenced=ctx.epoch,nil,nil,nil,nil
		-- The clock begins again with each ride. A time from the last one would keep the gates
		-- from looking who stands there for as long as that one had lasted.
		self.nextLook=nil
		local kept=unpack(ctx.night.kept.HallGates)
		self.torn=Gates.tornOn(ctx.seed)
		self.seeded=true
		self.early=kept.early=="1"
		for id,row in self.rows do
			strip(self,row)
			row.torn=id==self.torn
			row.latched,row.done,row.tidy=false,nil,nil
			cover(self,row,0)
		end
		-- What they shut stays shut, and they come back into it by opening one.
		if act==ACT then
			for id in string.gmatch(kept.shut or "","%w+") do
				local row=self.rows[id]
				if row and not row.torn then
					cover(self,row,1)
					row.latched=true
				end
			end
		end
	end
	local live=act==ACT
	if live and (fresh or not self.live) then
		self.inspected={}
		self.live=true
		for _,row in self.rows do rig(self,row) end
	elseif not live and (self.live or fresh) then
		self.live,self.held=false,nil
		for _,row in self.rows do
			-- As it was left, until somebody tidies up behind them. What is shut can still be
			-- opened by hand. What is only half across goes back at once: nobody sees that it is
			-- there any more.
			row.tidy=act>ACT and row.latched
			if not row.tidy then
				strip(self,row)
				cover(self,row,0)
			end
		end
		self.shaken=nil
	end
	chart(self)
	ctx.dirty=true
end

function Gates:tick(_dt)
	local ctx,now=self.ctx,self.ctx.now
	local h=hunter(self)
	if h and self.fenced~=h.nav then chart(self) end
	if not self.live then
		-- The next act has no use for them. They are folded back when nobody is there.
		if now<(self.nextLook or 0) then return end
		self.nextLook=now+.5
		for _,row in self.rows do
			if not row.tidy then continue end
			local him=h and h.position and h.position-row.way.at
			-- The fan has released the catches. A person pushing against
			-- the folded steel can now move it as easily as he can.
			for _,p in crew(ctx) do
				local off=p.root.Position-row.way.at
				if math.abs(off:Dot(row.way.out))<3.5 and math.abs(off:Dot(row.way.along))<row.way.span*.5 and math.abs(off.Y)<6 then
					him=off
					break
				end
			end
			if him and math.abs(him:Dot(row.way.out))<ASIDE and math.abs(him:Dot(row.way.along))<row.way.span*.5+2 and math.abs(him.Y)<8 then
				-- Nobody has shut anything in his way since. This one gives.
				row.tidy,row.latched=false,false
				cover(self,row,0)
				say(self,row,"Aside")
				strip(self,row)
				ctx.dirty=true
			elseif row.tidy and unseen(self,row) then
				row.tidy,row.latched=false,false
				strip(self,row)
				cover(self,row,0)
				ctx.dirty=true
			end
		end
		return
	end
	if not self.early and now>=(self.nextLook or 0) then
		self.nextLook=now+.5
		local left=false
		for _,row in self.rows do
			if not row.way.early or row.latched then continue end
			if row.done then continue end
			if row.cover==0 and unseen(self,row) then
				row.done=true
				cover(self,row,1)
				latch(self,row,true,true)
				rig(self,row)
			else left=true end
		end
		if not left then self.early=true end
	end
	-- A half-drawn lattice has no catch. It gives under a shoulder
	-- against the steel once the person drawing it lets go.
	for _,row in self.rows do
		if row.cover<=0 or row.latched then continue end
		local slide=ctx.haul.rows[row.way.handle]
		if not slide or slide.hands[1] then continue end
		-- A tap can move the post without extending even the first leaf.
		-- Only steel that has actually crossed the path can be shouldered.
		local way=row.way
		local reach=0
		for _,bar in row.bars do
			if bar.CanCollide then reach+=(way.span-LATCH)/LEAVES end
		end
		if reach==0 then continue end
		for _,p in crew(ctx) do
			local rel=p.root.Position-way.at
			local along=rel:Dot(way.along)+way.span*.5
			if not p.hide and math.abs(rel.Y)<7 and math.abs(rel:Dot(way.out))<1.35
				and along>0 and along<reach+1 then
				aside(self,row)
				break
			end
		end
	end
	local at=h and h.position
	if not at then self.was=nil return end
	for id,row in self.rows do
		local way=row.way
		local rel=at-way.at
		local off,along=rel:Dot(way.out),rel:Dot(way.along)
		if math.abs(rel.Y)>8 or math.abs(along)>way.span*.5+2 then continue end
		if row.cover>0 and not row.latched and math.abs(off)<ASIDE then
			-- Whoever has a hand on it has him in front of them.
			aside(self,row)
		end
		if row.torn and math.abs(off)<THROUGH then
			local side=if off>0 then 1 else -1
			if self.was and self.was==1 and side==-1 then
				ctx.emit("HallThrough",place(way,0,0,3),id)
				ctx.trace("Hall","Through "..id)
			end
			self.was=side
		end
	end
end

-- Who has a gate where. Where one is while a hand is on it is on the handle.
function Gates:snapshot()
	if not self.seeded then return nil end
	local shut={}
	for id,row in self.rows do if row.latched then shut[id]=true end end
	return {torn=self.torn,live=self.live or nil,shut=shut,
		shake=if self.shaken then {id=self.shaken.id,at=math.round(self.shaken.at*1000)/1000,seconds=self.shaken.seconds} else nil}
end

return Gates
