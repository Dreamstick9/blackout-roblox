--!nonstrict
-- The rota belongs to the party that rode down. A replacement on the way
-- back cannot put a stranger's name or death into this party's picture.
local Before={}
Before.__index=Before

-- Keep this off until the owner approves retaining user ids in production.
local APPROVED=false
local DAYS=30*86400
local WAIT=4

local function store()
	if not APPROVED then return nil end
	local ok,map=pcall(function()
		if game:GetService("RunService"):IsStudio() then return nil end
		return game:GetService("MemoryStoreService"):GetHashMap("Blackout.Before")
	end)
	return ok and map or nil
end

local function valid(row)
	if type(row)~="table" or type(row.time)~="number" or type(row.ended)~="boolean" then return false end
	local age=DateTime.now().UnixTimestampMillis-row.time
	if not (age>=0 and age<DAYS*1000) then return false end
	if row.place==nil then return true end
	if type(row.place)~="table" then return false end
	for i=1,3 do
		local n=row.place[i]
		if type(n)~="number" or not (math.abs(n)<1e5) then return false end
	end
	return true
end

local function write(self,id,at,ending)
	local memory=self.memory
	local previous=memory[id]
	if not valid(previous) then previous=nil end
	local row={ended=ending or previous and previous.ended or false,
		place=if at then {at.X,at.Y,at.Z} else previous and previous.place,
		time=DateTime.now().UnixTimestampMillis}
	memory[id]=row
	task.spawn(function()
		local ok=pcall(function()
			self.map:UpdateAsync(tostring(id),function(old)
				if memory[id]~=row then return nil end
				if type(old)=="table" and type(old.time)=="number" and old.time>row.time then return nil end
				if valid(old) then
					if old.ended==true then row.ended=true end
					if not row.place then row.place=old.place end
				end
				return row
			end,DAYS)
		end)
		if not ok and memory[id]==row then memory[id]=nil end
	end)
end

function Before.new(ctx)
	local self=setmetatable({ctx=ctx,map=store(),memory={}},Before)
	if not self.map then return self end
	local emit=ctx.emit
	ctx.emit=function(kind,pos,detail,push)
		if kind=="Death" or kind=="Depart" then
			for slot,p in ctx.crew do
				if kind=="Death" and slot==tonumber(detail) then
					pcall(write,self,p.userId,pos,false)
				elseif kind=="Depart" and p.connected and p.life=="Up" then
					pcall(write,self,p.userId,nil,true)
				end
			end
		end
		return emit(kind,pos,detail,push)
	end
	return self
end

function Before:stage(act)
	local c=self.ctx
	if not self.map or self.run==c.night.run then return end
	self.run=c.night.run
	self.party=nil
	if act~=1 then return end
	self.party={}
	local party=self.party
	local untilAt=c.real+WAIT
	for slot,p in c.crew do
		if not p.connected then continue end
		local id=p.userId
		local member={id=id}
		party[slot]=member
		task.spawn(function()
			local row=self.memory[id]
			if not valid(row) then
				local ok,result=pcall(function() return self.map:GetAsync(tostring(id)) end)
				if not ok then return end
				row=result
			end
			if self.party~=party or c.real>untilAt or not valid(row) or row.ended~=true then return end
			member.known=true
			if row.place then member.at=Vector3.new(table.unpack(row.place,1,3)) end
			c.dirty=true
		end)
	end
end

function Before:snapshot()
	local c=self.ctx
	if not self.party or c.night.act>=6 then return nil end
	local places={}
	local any=false
	for slot,p in c.crew do
		if not p.connected then continue end
		local m=self.party[slot]
		if not m or not m.known or m.id~=p.userId then return nil end
		any=true
		places[tostring(slot)]=m.at
	end
	if any then return {places=places} end
	return nil
end
return Before
