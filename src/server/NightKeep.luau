-- A night nobody finished, for whoever comes back to it.
--
-- The building closes behind the last of them. If a line goes down half way through,
-- the server that had their night is gone before they can get back to it, and the lift
-- would only take them down to a new one. So whoever is last out leaves the booking
-- in the game's own short memory, and the first of them into an empty building picks
-- it up again, whichever building that is. Once, and only for a while.
--
--   open(player,waiting) before anybody is let in. The first one may wait a few seconds
--   leave(all)     when there may be nobody left, or with all when the doors are shutting
--   back()         one of them has come back to this building after all
--
-- It holds the booking and four user ids and it forgets them by itself. There is none
-- of it in Studio. Whatever goes wrong in here, the lift goes down all the same.
local Keep={}
Keep.__index=Keep
local STORE,KEPT,PATIENCE="Blackout.Nights",1200,4

function Keep.new(session)
	local ok,map=pcall(function()
		if not session.night or game:GetService("RunService"):IsStudio() then return nil end
		return game:GetService("MemoryStoreService"):GetHashMap(STORE)
	end)
	return setmetatable({session=session,map=ok and map or nil,name="Night "..tostring(ok and map and game.JobId or ""),opened=false,busy=0},Keep)
end

-- An answer, or nil if it is too long in coming. late is told if it comes after that.
local function ask(self,work,late,failed)
	local over,given,answer=false,false,nil
	self.busy+=1
	task.spawn(function()
		local ok,out=pcall(work)
		self.busy-=1
		if not ok then
			warn("[BLACKOUT] Night keep / "..tostring(out))
			out=nil
			if failed then failed() end
		end
		over,answer=true,out
		if given and out and late then late(out) end
	end)
	local untilAt=os.clock()+PATIENCE
	while not over and os.clock()<untilAt do task.wait() end
	given=not over
	return answer
end

local function put(self,entry,revision)
	-- The first write may still be on its way when they come back and leave again.
	local written=self.map:UpdateAsync(self.name,function(row)
		if row and ((row.revision or 0)>(revision or 0) or row.revision==revision and row.taken) then return nil end
		return {entry=entry,revision=revision}
	end,KEPT)
	if not written then return end
	for _,hook in entry.hooks do
		if hook.userId then self.map:SetAsync("User "..hook.userId,self.name,KEPT) end
	end
end
-- One of them gets it. Nobody else is handed the same night.
local function take(self,name,revision,userId,waiting)
	local entry
	self.map:UpdateAsync(name,function(row)
		entry=nil
		-- Cancel even a write that has yet to arrive, but never a later one.
		if revision then
			if row and (row.revision or 0)>revision then return nil end
			return {taken=true,revision=revision}
		end
		if type(row)~="table" or row.taken then return nil end
		if userId then
			-- An answer after the wait can already point to this crew's next night.
			if not self.asking or waiting and not waiting() then return nil end
			local member=false
			for _,hook in row.entry.hooks do
				if hook.userId==userId then member=true break end
			end
			if not member then return nil end
		end
		entry=row.entry
		return {taken=true,revision=row.revision}
	end,KEPT)
	return entry
end

function Keep:open(player,waiting)
	while self.asking do task.wait() end
	if self.opened then return end
	self.opened=true
	local session=self.session
	if not self.map or session.epoch~=0 or next(session.crew) then return end
	self.asking=true
	local entry=ask(self,function()
		local name=self.map:GetAsync("User "..player.UserId)
		return if type(name)=="string" then take(self,name,nil,player.UserId,waiting) else nil
	end,function(row) pcall(put,self,row) end)
	self.asking=nil
	if not entry then
		if waiting and not waiting() then self.opened=false end
		return
	end
	local ok,why=session:resume({entry=entry})
	session.trace("Kept",if ok then "Act "..entry.night.act else tostring(why))
end

function Keep:leave(all)
	local session=self.session
	if not self.map then return end
	-- The first person can leave after the claim and before it reaches us.
	if all and self.asking then
		local untilAt=os.clock()+PATIENCE
		while self.asking and os.clock()<untilAt do task.wait() end
	end
	if not self.left or self.failed then
		if not all then for _,p in session.crew do if p.connected then return end end end
		-- Where everything is lying now, and not where it was at the last thing they did.
		if session.phase=="Active" then session.checkpoint:mark(session.night:keep()) end
		local entry=session.checkpoint.cell.entry
		if not entry or not entry.open or not entry.night or entry.night.facts=="" then return end
		if session.phase=="Active" then
			entry=table.clone(entry)
			entry.night=table.clone(entry.night)
			entry.night.spent+=session.now
		end
		-- One of the names may have failed after another was written. It is
		-- still the same departure, whether retried or taken back.
		local revision=self.left or (self.revision or 0)+1
		self.revision,self.left,self.failed=revision,revision,nil
		ask(self,function() put(self,entry,revision) end,nil,function()
			if self.left==revision then self.failed=true end
		end)
	end
	-- The doors do not shut on somebody still writing.
	local untilAt=os.clock()+PATIENCE
	while all and self.busy>0 and os.clock()<untilAt do task.wait() end
end

function Keep:back()
	if not self.left then return end
	local revision=self.left
	self.left,self.failed=nil,nil
	task.spawn(pcall,take,self,self.name,revision)
end

return Keep
