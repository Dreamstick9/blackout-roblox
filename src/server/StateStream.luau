-- Send changed sections on one ordered channel and periodic complete snapshots.
-- Each list of pings is cloned to avoid comparing a live reference with itself.
local Stream={}
Stream.__index=Stream
local function same(a,b)
	if a==b then return true end
	if type(a)~="table" or type(b)~="table" then return false end
	for key,v in a do if not same(v,b[key]) then return false end end
	for key in b do if a[key]==nil then return false end end
	return true
end
local function copy(t)
	local out={}
	for k,v in t do out[k]=if type(v)=="table" then copy(v) else v end
	return out
end
-- A movement, lamp, breath or torch edge can replace just its own fields. Any
-- other change, including removal of an optional value, still replaces the row.
local control={lamp=true,lampSeq=true,sprint=true,crouch=true,breath=true,air=true,airAt=true,airTo=true,
	winded=true,wind=true,windAt=true,gait=true,push=true,cell=true,cellAt=true,winding=true,struggle=true,level=true,hunted=true}
local function crewUpdate(row,prior)
	if not prior then return row end
	local short
	for key,v in row do
		if not same(v,prior[key]) then
			if not control[key] then return row end
			short=short or {slot=row.slot,controlsOnly=true,
				lamp=row.lamp,lampSeq=row.lampSeq}
			short[key]=v
		end
	end
	for key in prior do if row[key]==nil then return row end end
	return short
end
local function changedCrew(current,previous)
	local changed
	for slot,row in current do
		local update=crewUpdate(row,previous[slot])
		if update then
			changed=changed or {}
			changed[slot]=update
		end
	end
	return changed
end
function Stream.new(c,remote)
	return setmetatable({ctx=c,remote=remote,nextAt=0,fullAt=0,urgent=0},Stream)
end
function Stream:step()
	local c=self.ctx
	local now=c.real
	if now<self.nextAt and (not c.dirty or now<self.urgent) then return end
	if not next(c.crew) then return end
	local state=c:snapshot()
	local full=now>=self.fullAt or not self.last or state.epoch~=self.last.epoch or state.phase~=self.last.phase
	if not full then
		for slot in self.last.crew do
			if not state.crew[slot] then full=true break end
		end
	end
	local packet
	if not full then
		packet={epoch=state.epoch,now=state.now,phase=state.phase,serial=state.serial}
		for key,value in state do
			if key=="crew" then packet.crew=changedCrew(value,self.last.crew)
			elseif not same(value,self.last[key]) then packet[key]=value end
		end
	else
		packet=table.clone(state)
		self.fullAt=now+3
	end
	packet.full=full
	self.remote:FireAllClients(packet)
	self.last=state
	state.pings=copy(state.pings)
	self.nextAt=now+(if c.phase=="Active" then .2 else .6)
	self.urgent=now+.045
	c.dirty=false
end
return Stream
