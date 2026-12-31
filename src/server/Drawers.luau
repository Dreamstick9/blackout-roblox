-- Seeded field stock is fixed at shift entry. A drawer is a slide somebody draws
-- by hand. What is in it can be seen from the first inch on, and heard in it. Only one
-- that is all the way out creates a pickup, and only Cargo transfers it.
local Drawers={}
Drawers.__index=Drawers
-- What moves first when it starts to come. An experienced ear needs no more.
local HINT={Triangle="Metal",Square="Metal",Tin="Metal",Wedge="Metal",Decoy="Metal",Battery="Metal",
	Detector="Metal",Glass="Glass",Adrenaline="Glass"}
-- What it is, lying in the tray and coming out with it. Nobody can take hold of this one.
function Drawers.picture(id,at)
	local Models=require(script.Parent.CargoModels)
	local made=Models.build(id,assert(Models.catalog[id] or Models.props[id] or Models.gear[id],id),at)
	made.Name="Sample"
	return made
end

local function pose(row,fraction)
	if row.amount==fraction then return end
	row.amount=fraction
	if row.slide and row.slide.Parent then
		row.slide:PivotTo(row.closed*CFrame.new(0,0,-row.travel*fraction))
	end
end

local function mark(row,opened)
	row.opened=opened
	local h=row.handle
	h:SetAttribute("Occupied",opened)
	h:SetAttribute("Searched",opened)
	h:SetAttribute("Label",if opened then "Searched" elseif row.role=="Fuse" then "Pull fuse drawer" else "Search drawer")
	pose(row,if opened then 1 else 0)
end

local function allocate(c,spares,exposed)
	local seed=c.seed
	local reserved={}
	local function available(tool,fallback)
		local cap=c.rules.Stock[tool].max
		local n=reserved[tool] or c.stores:stock(tool)
		if n>=cap then return fallback end
		reserved[tool]=n+1
		return tool
	end
	-- Sorting removes the replication and hash iteration order from the draw.
	-- The guaranteed fuse, the selected spare, a stop and an empty cabinet are
	-- independent of the job alignment and encounter random sequences.
	if #spares>0 then
		table.sort(spares,function(a,b) return a.id<b.id end)
		local i=1+seed%#spares
		local tool=if math.floor(seed/3)%2==1 then "Wedge" else "Decoy"
		spares[i].key=available(tool,"Tin")
		if #spares>1 then spares[i%#spares+1].key="Block" end
	end
	if exposed then
		local tool=if math.floor(seed/4)%2==1 then "Detector" else "Battery"
		exposed.key=if seed%4==3 then available(tool,"Tin") else "Tin"
	end
end

function Drawers.new(c)
	return setmetatable({ctx=c,rows={}},Drawers)
end

local function reveal(c,row,p)
	if row.sample then row.sample:Destroy() row.sample=nil end
	mark(row,true)
	if row.key then
		row.pickup=c.cargo:reveal(row.key,row.home)
	end
	if row.onOpen then row.onOpen(row,p) end
end

-- It has begun to come, and what is in it with it. That is decided now if it never was,
-- and laid where the tray has got to, so that it arrives on the very spot where the thing
-- itself will be.
local function show(c,row)
	local tray=row.slide and row.slide.Parent and row.slide
	local home=if tray then tray.PrimaryPart.CFrame*(row.closed*CFrame.new(0,0,-row.travel)):Inverse()*row.home else nil
	local hint,inside=row.hint or HINT[row.key] or "Quiet",nil
	if row.onShow then hint,inside=row.onShow(home)
	elseif row.key and home and not row.sample then inside=Drawers.picture(row.key,home) end
	if inside then
		inside.Parent=tray
		row.sample=inside
	end
	c.emit("DrawerHint",row.handle.CFrame.Position,hint)
end

-- Haul owns the pull itself: the pace, the catch, the noise and the people on it.
local function arm(self,row)
	local c=self.ctx
	row.shown=false
	c.haul:add(row.id,{solver="Slide",part=row.handle,at=row.amount,
		onMove=function(hauled)
			if row.shown or hauled.at<c.rules.Hands.Slide.Hint then return end
			row.shown=true
			show(c,row)
		end,
		onDone=function(_,p)
			if row.opened then return end
			c.emit("Drawer",row.handle.CFrame.Position,row.id)
			c.trace("Search",row.id.." / "..(row.key or "empty").." / "..(if p then p.slot else 0))
			reveal(c,row,p)
			if p and not row.key and not row.onOpen then c.note(p,"Empty") end
		end})
end

function Drawers:reset()
	local c=self.ctx
	for _,row in self.rows do
		if row.sample then row.sample:Destroy() end
	end
	table.clear(self.rows)
	self.nextMove=0
	local spares,exposed={},nil
	for id,h in c.handles do
		if h:GetAttribute("Kind")~="Drawer" then continue end
		local role=h:GetAttribute("Key")
		local fixture=c.world.Scenery:FindFirstChild(id)
		local slide=fixture and fixture:FindFirstChild("Tray")
		local row={id=id,handle=h,slide=slide,role=role,closed=h:GetAttribute("Closed"),
			home=h:GetAttribute("StockPose"),travel=h:GetAttribute("Travel")}
		assert(row.closed and row.home and row.travel,"Missing drawer geometry "..id)
		if role=="Fuse" then row.key="Triangle"
		elseif role=="Exposed" then
			assert(not exposed,"Only one exposed drawer per floor")
			exposed=row
		elseif role~="Act" then table.insert(spares,row) end
		self.rows[id]=row
		mark(row,false)
	end
	allocate(c,spares,exposed)
	if exposed and exposed.slide then
		-- The preview is part of the moving tray, outside Items and Handles.
		local closed=exposed.home*CFrame.new(0,0,exposed.travel)
		exposed.sample=c.cargo:sample(exposed.key,closed)
		exposed.sample.Parent=exposed.slide
	end
	-- Startup checks the authored handles as they were built, in the lobby.
	if c.phase=="Active" then
		for _,row in self.rows do arm(self,row) end
	end
end

-- An act decides what is in one. Call it after reset, from stage(). what has
--   key      the cargo it holds, or nil        hint   Metal, Paper, Glass or Quiet
--   open     already out, nothing in it
--   onShow   function(home) as it begins to come, for somebody who has not decided yet.
--            home is where the StockPose is by now, or nil if there is no tray to see.
--            Gives back the hint and something to lie in the tray, or nil
--   onOpen   function(row, p) once it is all the way out
-- A handle with the Key "Act" and the attributes a drawer needs is left alone by
-- the draw above and waits for this.
function Drawers:assign(id,what)
	local row=self.rows[id]
	if not row then return false end
	if row.sample then row.sample:Destroy() row.sample=nil end
	row.key,row.hint,row.onShow,row.onOpen=what.key,what.hint,what.onShow,what.onOpen
	if what.open then
		self.ctx.haul:remove(id)
		mark(row,true)
	else
		mark(row,false)
		if self.ctx.phase=="Active" then arm(self,row) end
	end
	return true
end

function Drawers:tick()
	local c=self.ctx
	if not next(self.rows) or c.now<self.nextMove then return end
	self.nextMove=c.now+c.rules.Hands.Show
	for id,row in self.rows do
		if row.opened then continue end
		-- A missing quest pull must never strand the fuse inside the cabinet.
		if row.key=="Triangle" and (not row.handle.Parent or c.handles[id]~=row.handle) then
			c.haul:remove(id)
			reveal(c,row)
			c.trace("DrawerRecovery",id)
			continue
		end
		local hauled=c.haul.rows[id]
		if hauled then pose(row,hauled.at) end
	end
end

return Drawers
