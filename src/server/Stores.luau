-- A hook owns its settled equipment. The tray only holds priority and
-- spending room. Checkpoint.launch adopts the candidate once the entry seals.
local Stores={}
Stores.__index=Stores
local WINDOW=5

local function reset(self)
	self.trays,self.lines,self.due={},{},math.huge
	for i=1,self.ctx.rules.CrewSize do self.trays[i]={} end
	for _,id in self.ctx.rules.Order do self.lines[id]={} end
end

function Stores.new(c)
	local self=setmetatable({ctx=c,hooks={},last=0,ticket=0,cursor=0},Stores)
	for i=1,c.rules.CrewSize do self.hooks[i]={credits=c.rules.Advance,kit={},charges=0} end
	reset(self)
	return self
end

local function owns(self,i,id)
	local n=0
	for _,key in self.hooks[i].kit do if key==id then n+=1 end end
	for _,unit in self.trays[i] do if unit.id==id then n+=1 end end
	return n
end
function Stores:stock(id)
	local n=0
	for i in self.hooks do n+=owns(self,i,id) end
	return n
end

local function free(self,i,id)
	local h,tray=self.hooks[i],self.trays[i]
	local credit=h.credits
	for _,unit in tray do credit-=self.ctx.rules.Stock[unit.id].cost end
	if credit<self.ctx.rules.Stock[id].cost then return nil,"Short of credit" end
	for j=1,2 do
		if not h.kit[j] and not tray[j] then return j end
	end
	return nil,"Both pockets full"
end

local function revise(self,p)
	-- A queued Ready for an earlier basket must not buy a promoted unit.
	p.ballot=(p.ballot or 0)+1
	self.ctx.dirty=true
end
local function ticket(self)
	self.ticket+=1
	return self.ticket
end
local function stage(self,p,id,pocket)
	self.trays[p.slot][pocket]={id=id,slot=p.slot,pocket=pocket,ticket=ticket(self)}
	self.cursor=p.slot
	revise(self,p)
end
local function release(self,unit)
	self.trays[unit.slot][unit.pocket]=nil
	revise(self,self.ctx.crew[unit.slot])
end

-- A contested second uncommitted copy goes first. Otherwise the oldest
-- unready holder has five real seconds to secure this unit. A committed
-- carryover is never a candidate. The head of the line cannot be overtaken.
local function first(self,id)
	local candidate
	for slot,tray in self.trays do
		for _,u in tray do
			if u.id~=id or self.ctx.crew[slot].ready then continue end
			if owns(self,slot,id)>1 then
				local other=tray[3-u.pocket]
				return if other and other.id==id and other.ticket>u.ticket then other else u,true
			end
			if not candidate or candidate.ticket>u.ticket then candidate=u end
		end
	end
	return candidate,false
end

local function dispute(self,id)
	local c,line=self.ctx,self.lines[id]
	local now=c.real or 0
	for index=#line,1,-1 do
		local p=c.crew[line[index].slot]
		if not p or not p.connected or p.ready or not free(self,p.slot,id) or owns(self,p.slot,id)>0 then
			table.remove(line,index)
			c.dirty=true
		end
	end
	while #line>0 do
		if self:stock(id)>=c.rules.Stock[id].max then
			local unit,duplicate=first(self,id)
			if not unit then return end
			unit.due=unit.due or now+WINDOW
			if not duplicate and now<unit.due then
				-- Publish only the next change of the whole-second countdown.
				self.due=math.min(self.due,unit.due-math.ceil(unit.due-now)+1)
				return
			end
			release(self,unit)
			c.note(c.crew[unit.slot],id.." released to queue")
		end
		local p=c.crew[table.remove(line,1).slot]
		stage(self,p,id,assert(free(self,p.slot,id)))
		c.note(p,id.." in tray")
	end
	-- A later dispute gets a new window. Standing down during a live
	-- dispute leaves the original deadline intact.
	for _,tray in self.trays do
		for _,u in tray do if u.id==id then u.due=nil end end
	end
end

function Stores:step(force)
	local c=self.ctx
	if c.phase~="Lobby" or (not force and (c.real or 0)<self.due) then return end
	self.due=math.huge
	if not force then c.dirty=true end
	for _,id in c.rules.Order do if #self.lines[id]>0 then dispute(self,id) end end
end

function Stores:buy(p,id)
	local c=self.ctx
	if c.night then return false,"The stores are shut" end
	if c.phase~="Lobby" or not p.connected or p.ready then return false,"Unready to change kit" end
	local item=c.rules.Stock[id]
	if not item then return false,"Unknown tool" end
	local pocket,why=free(self,p.slot,id)
	if not pocket then return false,why end
	if self:stock(id)<item.max then
		stage(self,p,id,pocket)
		self:step(true)
		return true,id.." in tray"
	end
	local staged=false
	for _,tray in self.trays do for _,u in tray do if u.id==id then staged=true end end end
	if not staged or owns(self,p.slot,id)>0 then return false,"Crew limit reached" end
	for _,list in self.lines do
		for _,q in list do if q.slot==p.slot then return false,"Already in line" end end
	end
	table.insert(self.lines[id],{slot=p.slot,ticket=ticket(self)})
	dispute(self,id)
	return true,if owns(self,p.slot,id)>0 then nil else "Waiting for "..id
end

function Stores:cancel(p,action,id,value,revision)
	if self.ctx.phase~="Lobby" or p.ready then return false,"Stand down first" end
	if action=="ReturnKit" then
		local unit=self.trays[p.slot][tonumber(id)]
		if unit and unit.id==value and unit.ticket==revision then
			release(self,unit)
			dispute(self,value)
			return true,value.." returned"
		end
	elseif self.lines[id] then
		for index,q in self.lines[id] do
			if q.slot==p.slot and q.ticket==revision then
				table.remove(self.lines[id],index)
				dispute(self,id)
				return true,"Left the line"
			end
		end
	end
	return false,"Tray changed"
end

function Stores:leave(p)
	if self.ctx.phase~="Lobby" then return end
	table.clear(self.trays[p.slot])
	for id,line in self.lines do
		for index,q in line do
			if q.slot==p.slot then table.remove(line,index) break end
		end
		dispute(self,id)
	end
	self.ctx.dirty=true
end

function Stores:counter()
	local c,out=self.ctx,{}
	if c.phase~="Lobby" or c.night then return nil end
	for _,id in c.rules.Order do
		local units,queue={},{}
		local priority=if #self.lines[id]>0 then first(self,id) else nil
		for i,h in self.hooks do
			for j=1,2 do
				local u=self.trays[i][j]
				if h.kit[j]==id then
					table.insert(units,{slot=i,pocket=j,charges=if id=="Detector" then h.charges else nil})
				elseif u and u.id==id then
					local seconds=if priority==u and u.due then math.max(0,math.ceil(u.due-(c.real or 0))) else nil
					table.insert(units,{slot=i,pocket=j,ticket=u.ticket,seconds=seconds,charges=if id=="Detector" then 3 else nil})
				end
			end
		end
		for _,q in self.lines[id] do table.insert(queue,table.clone(q)) end
		out[id]={left=c.rules.Stock[id].max-#units,units=units,queue=queue}
	end
	return out
end

function Stores:prepare()
	local candidate={}
	for i,h in self.hooks do
		local out={kit=table.clone(h.kit),credits=h.credits,charges=h.charges}
		for j,u in self.trays[i] do
			local p=self.ctx.crew[i]
			local gear=self.ctx.rules.Stock[u.id]
			if not p or not p.connected or out.kit[j] or not gear or out.credits<gear.cost
				or self:stock(u.id)>gear.max then return nil end
			out.credits-=gear.cost
			out.kit[j]=u.id
			if u.id=="Detector" then out.charges=3 end
		end
		candidate[i]=out
	end
	return candidate
end
function Stores:activate(candidate)
	self.hooks=candidate
	reset(self)
end

function Stores:equip(p)
	local h=self.hooks[p.slot]
	p.belt=table.clone(h.kit)
	p.charges=h.charges
	p.selected=0
	p.scanAt,p.boostUntil=0,0
end

function Stores:collect(receipt)
	if receipt.epoch<=self.last then return false end
	self.last=receipt.epoch
	if not receipt.won or self.ctx.rig then return true end
	for slot,h in self.hooks do
		h.credits+=receipt.share
		local p=self.ctx.crew[slot]
		if p and p.participating~=false then
			h.kit={}
			h.charges=0
			if not p.connected or p.life=="Grabbed" or not self.ctx.inCar(p) then continue end
			for i,id in p.belt do
				if self.ctx.rules.Stock[id] then h.kit[i]=id end
				if id=="Detector" then h.charges=p.charges end
			end
		end
	end
	return true
end

function Stores:consume(p)
	p.belt[p.selected]=nil
	p.selected=0
end

function Stores:tool(p,h,revision)
	local c=self.ctx
	local id=p.belt[p.selected]
	local ok,reason
	if id=="Wedge" and h and h:GetAttribute("Kind")=="Lever" then
		local key=h:GetAttribute("Key")
		local blade=c.doors:snapshot()[key]
		if not blade or blade.revision~=revision then return false,"Gate moved" end
		ok,reason=c.doors:wedge(p,key)
	elseif id=="Battery" and h and h:GetAttribute("Kind")=="Panel" then
		ok,reason=c.grid:battery(h:GetAttribute("Room"),10)
	elseif id=="Adrenaline" then
		if p.boostUntil>c.now then return false,"Already active" end
		p.boostUntil=c.now+8
		c.emit("Boost",p.root.Position,"8")
		ok=true
	elseif id=="Decoy" then
		ok,reason=c.cargo:decoy(p,p.aim)
	elseif id=="Detector" then
		if p.scanAt>c.now or p.charges<=0 then return false,"Detector cooling" end
		p.scanAt=c.now+8
		p.charges-=1
		local msg="No movement"
		local a=c.hunter
		local b=c.second
		if b and b.position and b.lastTap and c.now-b.lastTap<.65 and math.abs(b.position.Y-p.root.Position.Y)<6
			and (not a.position or not a.lastTap or c.now-a.lastTap>=.65 or math.abs(a.position.Y-p.root.Position.Y)>=6
				or b.nav:distance(p.root.Position,b.position)<a.nav:distance(p.root.Position,a.position)) then a=b end
		if a.position and a.lastTap and c.now-a.lastTap<.65 and math.abs(a.position.Y-p.root.Position.Y)<6 then
			local route=a.nav:distance(p.root.Position,a.position)
			if route and route<=40 then
				local v=p.root.CFrame:PointToObjectSpace(a.position)
				local d=if math.abs(v.X)>math.abs(v.Z) then (if v.X>0 then "right" else "left")
					else (if v.Z<0 then "ahead" else "behind")
				msg=(if route<=18 then "Near" else "Far").."  /  "..d
			end
		end
		c.note(p,msg)
		c.emit("Scan",p.root.Position,"")
		if p.charges>0 then return true end
		ok=true
	else
		return false,"Select equipment"
	end
	if ok then self:consume(p) end
	return ok,reason
end
return Stores
