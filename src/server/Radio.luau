-- Fixed symbols only. Client text, target tracking and audio playback never become evidence.
local Radio={}
local ASK=6
Radio.__index=Radio
function Radio.new(c)
	return setmetatable({ctx=c,pings={},recent={},repeatAt={},serial=0},Radio)
end
function Radio:reset()
	self.pings={}
	self.repeatAt={}
	self.recent={}
	self.serial,self.askAt=0,0
	for _,p in self.ctx.crew do p.pingAt=0 p.tokens=2 end
end
function Radio:send(p,id,room)
	local c=self.ctx
	if not table.find(c.rules.Signals,id) then return false end
	local now=c.now
	local key=tostring(p.slot)
	-- A real emergency already has its own mark. No ordinary signal can
	-- move it away from the crew member or consume their response tokens.
	if p.life~="Up" then
		local pin=self.pings[key]
		if p.life=="Down" and id=="Help" and not room and pin and pin.emergency
			and now>=(self.repeatAt[key] or 0) and not p.selfAidUntil then
			self.repeatAt[key]=now+4
			pin.recall=self.repeatAt[key]
			c.emit("Distress",nil,key)
			if c.ears then c.ears.call(c,p) end
			return true
		end
		return false
	end
	local remote=c.rooms[room]
	local target=if remote then room else p.room
	p.tokens=math.min(2,(p.tokens or 2)+(now-(p.pingAt or 0))*.5)
	p.pingAt=now
	if p.tokens<1 then return false end
	local pos=p.root.Position
	if remote then pos=remote.Position
	else
		local hit=workspace:Raycast(pos+Vector3.yAxis,p.aim*28,c.rays)
		if hit and id~="Here" and id~="Help" then pos=hit.Position target=c.roomAt(pos) end
	end
	-- Two accepted requests may straddle an intervening mark. Compare the
	-- resolved room, and don't spend a token when suppressing a repeat.
	local recent=self.recent[key] or {}
	self.recent[key]=recent
	for i=#recent,1,-1 do
		local previous=recent[i]
		if previous.at+3<=now then table.remove(recent,i)
		elseif previous.id==id and previous.room==target then return false end
	end
	p.tokens-=1
	table.insert(recent,{at=now,id=id,room=target})
	self.serial+=1
	self.pings[key]={slot=p.slot,revision=self.serial,id=id,room=target,position=pos,expires=now+6,acks={}}
	c.emit("Ping",pos,key)
	if c.ears then c.ears.call(c,p) end
	return true
end
-- One voice on an open channel, and only for somebody working alone. It
-- carries through a wall, so an answer is paid for before it is heard.
function Radio:ask(p)
	local c=self.ctx
	if p.life~="Up" or not p.root or c.now<(self.askAt or 0) then return false end
	for _,q in c.crew do
		if q~=p and q.connected then return false end
	end
	self.askAt=c.now+ASK
	c.emit("Ask",p.root.Position,tostring(p.slot))
	c.noise(p.root.Position,c.rules.Noise.Ask,"Ask",p.slot)
	return true
end
function Radio:answer(p,id,revision)
	local pin=self.pings[id]
	if not pin or revision~=pin.revision or pin.slot==p.slot or pin.expires<=self.ctx.now then return false end
	if self.ctx.ears and not pin.acks[tostring(p.slot)] then self.ctx.ears.call(self.ctx,p) end
	pin.acks[tostring(p.slot)]=true
	return true
end
function Radio:tick()
	local c=self.ctx
	for key,ping in self.pings do
		local sender=c.crew[ping.slot]
		-- On the long night there is nothing left to come for, and they are looking on.
		if ping.expires<=c.now or not sender or not sender.connected or c.night and sender.life=="Dead"
			or (ping.emergency and sender.life=="Up") then
			self.pings[key]=nil
			c.dirty=true
		end
	end
	for slot,p in c.crew do
		if not p.connected or p.life=="Up" or c.night and p.life=="Dead" or not p.root or not p.root.Parent then continue end
		local key=tostring(slot)
		local current=self.pings[key]
		if current and current.emergency and current.room==p.room then continue end
		-- In a passage identify the deck once at the worker's last contact.
		-- The cell lookup uses only that point, never a pursuer or listener.
		local room=c.rooms[p.room]
		local pos=if room then room.Position else p.root.Position
		local nav=c.hunter and c.hunter.nav
		local cell=if p.room=="" and nav and nav.hearing then nav.hearing:locate(pos,pos) else nil
		local moving=current and current.emergency
		if not moving then
			self.serial+=1
			-- Personal receiver only. An injured worker changing rooms
			-- updates their known mark without ringing the receiver again.
			c.emit("Distress",nil,key)
		end
		self.pings[key]={slot=slot,revision=if moving then current.revision else self.serial,id="Help",room=p.room,position=pos,expires=c.rules.Deadline+1,
			emergency=true,passage=cell and cell.passage,recall=if moving then current.recall else nil,acks=if moving then current.acks else {}}
		c.dirty=true
	end
end
return Radio
