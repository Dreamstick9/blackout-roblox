--!strict
-- One S01 booking in this server. The optional cell and its clock let
-- isolated fixtures hand the same entry to a second simulated writer.
local Checkpoint = {}
Checkpoint.__index = Checkpoint
local VERSION, LEASE = 2, 90

type Hook = {credits: number, charges: number, kit: {[number]: string}}
type Saved = {credits: number, charges: number, userId: number?, first: string?, second: string?}
type Receipt = {
	epoch: number, won: boolean, case: boolean, crew: boolean, gross: number, share: number,
	work: number, when: number, reason: string, aboard: number, count: number, night: boolean?,
}
-- What a wipe does not undo: the act, the facts, the code. ctx.night reads and
-- writes it. This only keeps it beside the seed it belongs to.
type Night = {act: number, facts: string, code: string, mercy: number, spent: number, kept: {[string]: string}}
type Entry = {
	version: number, rig: boolean, revision: number, epoch: number, seed: number,
	open: boolean, hooks: {Saved}, receipt: Receipt?, night: Night?,
}
export type Cell = {entry: Entry?, writer: number?, expires: number?, now: number?}
type State = {ctx: any, cell: Cell, writer: number, revision: number, receipt: Receipt?, pending: Entry?}
export type Store = typeof(setmetatable({} :: State, Checkpoint))

function Checkpoint.new(ctx: any, cell: Cell?): Store
	return setmetatable({ctx=ctx, cell=cell or {}, revision=0, writer=0} :: State, Checkpoint)
end

local function integer(n: any): boolean
	return type(n)=="number" and n%1==0 and math.abs(n)<2^53
end

-- Never retain a player, transient item reference, pose or an open hold.
local function pack(c: any, hooks: {Hook}): {Saved}
	local rows: {Saved} = {}
	for i=1,4 do
		local h,p = hooks[i],c.crew[i]
		rows[i] = {credits=h.credits, charges=h.charges, userId=if p then p.userId else nil,
			first=h.kit[1], second=h.kit[2]}
	end
	return rows
end

local function unpackHooks(entry: Entry): {Hook}
	local hooks: {Hook} = {}
	for i,h in entry.hooks do
		local kit: {[number]: string} = {}
		if h.first then kit[1]=h.first end
		if h.second then kit[2]=h.second end
		hooks[i]={credits=h.credits,charges=h.charges,kit=kit}
	end
	return hooks
end

local function seal(entry: Entry)
	for _,h in entry.hooks do table.freeze(h) end
	table.freeze(entry.hooks)
	table.freeze(entry)
end

-- Nobody is paid by the machine for the long night.
local NOTHING=table.freeze({Generator=0,Chemicals=0,Ventilation=0,Case=0,Crew=0})
local function rates(c: any, receipt: Receipt): {[string]: number}
	return if receipt.night then NOTHING else c.rules.Wages
end

local function valid(c: any, entry: Entry): boolean
	if entry.version~=VERSION or entry.rig~=c.rig or type(entry.open)~="boolean"
		or not integer(entry.epoch) or entry.epoch<1 or not integer(entry.revision) or entry.revision<1
		or not integer(entry.seed) or type(entry.hooks)~="table" or #entry.hooks~=4 then return false end
	for i in entry.hooks do
		if not integer(i) or i<1 or i>4 then return false end
	end
	local last=entry.receipt
	if not entry.open and (not last or entry.night) then return false end
	if entry.night and (not c.night or not c.night.valid(entry.night)) then return false end
	if last~=nil and (type(last)~="table" or not integer(last.epoch) or last.epoch<1
		or (if entry.open then last.epoch>=entry.epoch else last.epoch~=entry.epoch)
		or type(last.won)~="boolean" or not integer(last.share) or last.share<0
		or (last.night~=nil and last.night~=true) or type(last.crew)~="boolean" or type(last.case)~="boolean" or type(last.reason)~="string"
		or not integer(last.aboard) or not integer(last.count) or last.aboard<0 or last.aboard>last.count
		or last.count>4 or not integer(last.work) or type(last.when)~="number"
		-- Nights count all attempts, including time above the lift.
		or not (last.when>=0 and last.when<math.huge and (last.night and c.night or last.when<=c.rules.Deadline))
		or last.gross~=4*last.share or (not last.won and last.gross~=0)) then return false end
	if last then
		local rates=rates(c,last)
		local work=if not last.won then 0 elseif c.rig then rates.Chemicals
			else rates.Generator+rates.Chemicals+rates.Ventilation
		if last.work~=work or last.crew~=(last.won and last.aboard==4) or (last.won and last.aboard==0)
			or (last.case and not last.won)
			or last.gross~=work+(if last.case then rates.Case else 0)+(if last.crew then rates.Crew else 0) then
			return false
		end
	end
	local owners: {[number]: boolean} = {}
	local stock: {[string]: number} = {}
	local ownersPresent=0
	for slot=1,4 do
		local h = entry.hooks[slot]
		if type(h)~="table" or h.kit~=nil or not integer(h.credits) or h.credits<0 or not integer(h.charges) then return false end
		if h.userId==nil and (h.first~=nil or h.second~=nil) then return false end
		if h.userId~=nil then
			if not integer(h.userId) or owners[h.userId] then return false end
			owners[h.userId]=true
			ownersPresent+=1
		end
		for _,id in {h.first,h.second} do
			local item = c.rules.Stock[id]
			if not item then return false end
			stock[id]=(stock[id] or 0)+1
			if stock[id]>item.max then return false end
		end
		local scans=h.first=="Detector" or h.second=="Detector"
		if (if scans then h.charges<1 or h.charges>3 else h.charges~=0) then return false end
	end
	-- An open night can have fewer people than the one on the last receipt.
	return ownersPresent>0 and (not last or entry.open and entry.night~=nil or last.count<=ownersPresent)
end

-- A revision advances on every start and once for each settlement.
-- Retain the maximum possible balance even if all earlier clears paid
-- the crew and case bonuses. No history of personal spending is needed.
local function plausible(c:any, entry:Entry):boolean
	local rates=c.rules.Wages
	local last,completed=entry.receipt,entry.revision-entry.epoch
	if completed<0 or completed>entry.epoch or (last==nil)~=(completed==0)
		or (last and completed>last.epoch) or entry.revision>=2^53-2 or entry.seed>=2^53-1 then return false end
	local best=(rates.Generator+rates.Chemicals+rates.Ventilation+rates.Case+rates.Crew)/4
	local limit=c.rules.Advance
	if last and not c.rig then limit+=best*(completed-1)+last.share end
	for _,h in entry.hooks do
		if h.credits>limit or h.credits>=2^53-best then return false end
		-- An interrupted first entry predates any field finds or transfers.
		if not last then
			local cost=(if h.first then c.rules.Stock[h.first].cost else 0)
				+(if h.second then c.rules.Stock[h.second].cost else 0)
			if h.credits+cost~=c.rules.Advance then return false end
		end
	end
	return true
end

-- Schema 1 is the two-string pocket fixture. Upgrade a copy, leaving an
-- unreadable entry untouched. Schema 2 uses named pockets for sparse kits.
local function read(c: any, raw: any): Entry?
	if type(raw)~="table" then return nil end
	if raw.version==1 then
		if type(raw.hooks)~="table" then return nil end
		for index in raw.hooks do
			if not integer(index) or index<1 or index>4 then return nil end
		end
		local copy=table.clone(raw)
		copy.version,copy.hooks=VERSION,{}
		for slot=1,4 do
			local h=raw.hooks[slot]
			if type(h)~="table" or type(h.kit)~="table" or type(h.kit[1])~="string"
				or type(h.kit[2])~="string" then return nil end
			for index in h.kit do if index~=1 and index~=2 then return nil end end
			copy.hooks[slot]={credits=h.credits,charges=h.charges,userId=h.userId,
				first=if h.kit[1]~="" then h.kit[1] else nil,second=if h.kit[2]~="" then h.kit[2] else nil}
		end
		raw=copy
	end
	return if valid(c,raw) and plausible(c,raw) then raw else nil
end

local function roster(c: any, entry: Entry, allowNew: boolean): boolean
	for slot,h in entry.hooks do
		local p=c.crew[slot]
		if p and (p.slot~=slot or not integer(p.userId)) then return false end
		if h.userId~=nil then
			if not p or p.userId~=h.userId then return false end
		elseif p and not allowNew then return false end
	end
	return true
end

local function owns(self: Store): boolean
	local cell=self.cell
	return self.writer~=0 and cell.writer==self.writer and (cell.now or 0)<(cell.expires or 0)
		and (type(cell.entry)=="table" and cell.entry.revision==self.revision)
end

function Checkpoint.renew(self: Store): boolean
	if not owns(self) then return false end
	self.cell.expires=(self.cell.now or 0)+LEASE
	return true
end

-- No yields or external calls between writer check and whole-record commit.
local function commit(self: Store, entry: Entry): boolean
	local cell=self.cell
	if self.writer==0 then
		if (cell.now or 0)<(cell.expires or 0) then return false end
		self.writer=(cell.writer or 0)+1
		cell.writer=self.writer
		cell.expires=(cell.now or 0)+LEASE
	elseif not owns(self) then return false end
	self.revision,self.receipt=entry.revision,entry.receipt
	cell.entry=entry
	return true
end

function Checkpoint.launch(self: Store): (boolean,string?)
	local c,prior=self.ctx,self.cell.entry
	if c.phase~="Lobby" or (prior~=nil and (not owns(self) or prior.epoch~=c.epoch or prior.seed~=c.seed
		or ((prior.open or not c.night) and not roster(c,prior,not prior.open)))) then return false,"Check crew and entry" end
	local candidate=c.stores:prepare()
	if not candidate then return false,"Review the issue counter" end
	local hooks=pack(c,candidate)
	for i,h in hooks do
		local before=if prior then prior.hooks[i] else nil
		if not integer(h.credits) or h.credits>(if before then before.credits else c.rules.Advance) then
			return false,"Check hook balance"
		end
		-- A simulated server restart must use the already purchased entry.
		if before and prior and prior.open and (before.credits~=h.credits or before.charges~=h.charges
			or before.first~=h.first or before.second~=h.second) then return false,"Restore entry gear" end
	end
	local entry: Entry={version=VERSION,rig=c.rig,revision=self.revision+1,epoch=c.epoch+1,
		seed=c.seed,open=true,hooks=hooks,receipt=self.receipt}
	if c.night then
		-- An entry somebody walked out of keeps its night. Anything else is new.
		local walked=if prior and prior.open then prior.night else nil
		c.night:load(walked,c.seed)
		entry.night=c.night:row()
	end
	if not valid(c,entry) or not roster(c,entry,false) then return false,"Check entry equipment" end
	seal(entry)
	if not commit(self,entry) then return false,"Entry in use" end
	c.stores:activate(candidate)
	return true,nil
end

local function matches(last: Receipt?, receipt: Receipt): boolean
	if not last then return false end
	for key,v in last :: any do
		if (receipt :: any)[key]~=v then return false end
	end
	return true
end

local function settlement(c: any, entry: Entry, receipt: Receipt): Entry?
	-- Keep price, split and custody rules in Stores. Its isolated draft may
	-- be discarded without paying out or changing a single live pocket.
	local draft=table.clone(c.stores)
	draft.hooks,draft.last=unpackHooks(entry),if entry.receipt then entry.receipt.epoch else 0
	if not draft:collect(receipt) then return nil end
	local result: Receipt={epoch=receipt.epoch,won=receipt.won,case=receipt.case,crew=receipt.crew,
		work=receipt.work,gross=receipt.gross,share=receipt.share,reason=receipt.reason,when=receipt.when,
		aboard=receipt.aboard,count=receipt.count,night=receipt.night}
	local nextEntry: Entry={version=VERSION,rig=c.rig,revision=entry.revision+1,epoch=entry.epoch,
		seed=entry.seed+(if result.won then 1 else 0),open=false,hooks=pack(c,draft.hooks),receipt=result}
	table.freeze(result)
	seal(nextEntry)
	return if valid(c,nextEntry) then nextEntry else nil
end

function Checkpoint.settle(self: Store, receipt: Receipt): (boolean,string?)
	local c,entry=self.ctx,self.cell.entry
	if not entry or not owns(self) then return false,"Entry in use" end
	if c.phase=="Recovery" then return false,"Entry interrupted" end
	if entry.receipt and receipt.epoch==entry.receipt.epoch then
		if matches(entry.receipt,receipt) then return true,nil end
		return false,"Receipt conflict"
	end
	if not entry.open or receipt.epoch~=entry.epoch or c.epoch~=entry.epoch or c.shift.receipt~=receipt
		or not roster(c,entry,false) then return false,"Entry changed" end
	-- Going down is not an outcome of the night. again() takes it from here.
	if entry.night and not receipt.won then return true,nil end
	-- A retry must use the pockets secured at the cutoff. A subsequent
	-- disconnect or a dropped tool during cleanup cannot change them.
	local draft=self.pending or settlement(c,entry,receipt)
	if not draft or not matches(draft.receipt,receipt) then return false,"Receipt conflict" end
	if not commit(self,draft) then
		self.pending=draft
		return false,"Receipt pending"
	end
	self.pending=nil
	c.stores.hooks,c.stores.last=unpackHooks(draft),entry.epoch
	return true,nil
end

local function recover(c: any, entry: Entry)
	c.seed,c.epoch=entry.seed,entry.epoch
	c.stores.hooks=unpackHooks(entry)
	c.stores.last=if entry.receipt then entry.receipt.epoch else 0
end

-- A connection break has no result. Leave the launched entry untouched
-- until the crew unanimously retries it, then supersede only its attempt ID.
function Checkpoint.retry(self: Store): (boolean,string?)
	local c,entry=self.ctx,self.cell.entry
	if c.phase~="Recovery" or c.shift.receipt or self.pending or c.receiptPending then
		return false,"No interrupted entry"
	end
	if not entry or not owns(self) then return false,"Entry in use" end
	if not entry.open or entry.epoch~=c.epoch or not valid(c,entry) or not roster(c,entry,false) then
		return false,"Check crew and entry"
	end
	local retry=table.clone(entry)
	retry.epoch+=1
	retry.revision+=1
	if not commit(self,retry) then return false,"Entry in use" end
	table.freeze(retry)
	-- Session advances the epoch once in its immediate reset to Active.
	recover(c,entry)
	if entry.night then c.night:load(entry.night,entry.seed) end
	return true,nil
end

-- What has been done tonight, written down as it happens. The revision counts
-- attempts and settlements, and this is neither.
function Checkpoint.mark(self: Store, row: Night): boolean
	local c,entry=self.ctx,self.cell.entry
	if not entry or not entry.open or not entry.night or not owns(self) or entry.epoch~=c.epoch then return false end
	local copy=table.clone(entry)
	copy.night=row
	self.cell.entry=table.freeze(copy)
	return true
end

-- Somebody came down late. Their name goes in the book beside the others, or the
-- lift would not know them at the end of it. It can go over the name of somebody who
-- has been gone a long while. Nobody owns anything in a night, so nothing is lost.
function Checkpoint.enroll(self: Store, slot: number, userId: number, instead: number?): boolean
	local c,entry=self.ctx,self.cell.entry
	if not integer(userId) or not entry or not entry.open or not entry.night or not owns(self)
		or entry.epoch~=c.epoch then return false end
	local free=entry.hooks[slot]
	if not free or free.userId~=instead then return false end
	for _,h in entry.hooks do if h.userId==userId then return false end end
	local copy,row=table.clone(entry),table.clone(free)
	row.userId=userId
	copy.hooks=table.clone(entry.hooks)
	copy.hooks[slot]=table.freeze(row)
	if not valid(c,copy) then return false end
	table.freeze(copy.hooks)
	self.cell.entry=table.freeze(copy)
	return true
end

-- Everybody went down. The same night, the same seed, one more attempt, and
-- whoever is here now goes with it.
function Checkpoint.again(self: Store): (boolean,string?)
	local c,entry=self.ctx,self.cell.entry
	if c.phase~="Lost" or not c.night or self.pending then return false,"No night to go back to" end
	if not entry or not owns(self) then return false,"Entry in use" end
	if not entry.open or not entry.night or entry.epoch~=c.epoch then return false,"Entry changed" end
	local following: Entry={version=VERSION,rig=entry.rig,revision=entry.revision+1,epoch=entry.epoch+1,seed=entry.seed,
		open=true,hooks=pack(c,unpackHooks(entry)),receipt=entry.receipt,night=c.night:row()}
	if not valid(c,following) or not roster(c,entry,true) then return false,"Check crew and entry" end
	seal(following)
	if not commit(self,following) then return false,"Entry in use" end
	recover(c,entry)
	c.night:load(following.night,entry.seed)
	c.receiptPending=nil
	return true,nil
end

-- A cold booking has no roster yet. Validate the record and claim its
-- writer before Session reserves each seat for the recorded identity.
function Checkpoint.reopen(self: Store): (boolean,string?)
	local c,cell=self.ctx,self.cell
	if self.writer~=0 or c.phase~="Lobby" or c.epoch~=0 or next(c.crew) then return false,"Entry busy" end
	if (cell.writer==nil)~=(cell.expires==nil) then return false,"Incomplete booking lease" end
	local writer=if cell.writer==nil then 0 else cell.writer
	local now=if cell.now==nil then 0 else cell.now
	local expires=if cell.expires==nil then 0 else cell.expires
	if not integer(writer) or writer<0 or writer>=2^53-1
		or type(now)~="number" or not (now>=0 and now<2^53-LEASE)
		or type(expires)~="number" or not (expires>=0 and expires<2^53) then
		return false,"Invalid booking clock"
	end
	local entry=read(c,cell.entry)
	if not entry then return false,"Entry unavailable" end
	if not commit(self,entry) then return false,"Entry in use" end
	recover(c,entry)
	return true,nil
end

function Checkpoint.restore(self: Store): (boolean,string?)
	local c=self.ctx
	if c.phase=="Active" or c.phase=="Recovery" or (self.writer~=0 and c.phase=="Lobby") then
		return false,"Entry busy"
	end
	local entry=read(c,self.cell.entry)
	if not entry or (self.writer~=0 and (entry.open or entry.epoch~=c.epoch)) then
		return false,"Entry unavailable"
	end
	if not roster(c,entry,not entry.open) then return false,"Check crew" end
	if not commit(self,entry) then return false,"Entry in use" end
	recover(c,entry)
	return true,nil
end

return Checkpoint
