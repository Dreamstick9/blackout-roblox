-- Signed out. Hollis took both fuses on somebody else's number. Where they belong, on the
-- board in Storage, hangs that number, and the same number hangs over one of the four
-- coveralls on the rail. In the pocket of that one is his slip, with the room on it, and
-- the number is on the handle of the drawer as well. In the other three pockets is what
-- was in them.
--
-- Nothing here blocks. Whoever never looks at the rail pulls drawers, and Search has the
-- fuse in the fourth of them. What is in a pocket is one page, for whoever has the hand in
-- it, and it goes into the book with the others.
--
-- The loose cans and the small things that happen on the way belong to nobody's act. They
-- have files of their own, Openings and Cans, and are kept and shown with this one. If one
-- of them breaks it is put away and the rest goes on.
--
--   night.signed.number      what hangs on the board tonight
--   snapshot()               {number, tags={four, in the order of the hooks}, felt="1 3",
--                            drawer=the place the number hangs on, once anybody can know it}
local Signed={}
Signed.__index=Signed
local V=Vector3.new
local ROOM="L01"
-- As the suits hang there, from the hatch toward the door.
Signed.Names=table.freeze({"Dee","Pike","Reyes","Hollis"})
Signed.Hooks=table.freeze({-93.68,-91.84,-90,-88.16})
-- The slip, and what each of them had in a pocket.
local SLIP=10
local OWN={Dee=11,Reyes=12,Pike=13,Hollis=14}
-- He would not have signed on his own.
local LENT={"Dee","Reyes","Pike"}
-- Hip high, on the one side, a hand in front of the cloth.
local RAIL,HIP,SIDE=-87.3,10,.3
local QUIET,HURRIED=4,1.4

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
-- One out of a list for this night, never the one that last night had: as many nights as
-- there are things use all of them, and no join between two such rows repeats one. salt is
-- for whoever asks, so that two lists do not go round together.
function Signed.turn(seed,salt,list)
	seed=math.floor(math.abs(seed))
	local n=#list
	local function order(block) return shuffle(roller(block,salt),list) end
	local row=order(seed//n)
	if n>2 and row[1]==order(seed//n-1)[n] then row[1],row[2]=row[2],row[1] end
	return row[seed%n+1]
end
-- Whose number it is, and the four numbers in the order of the hooks.
function Signed.draw(seed)
	seed=math.floor(math.abs(seed))
	local whose=Signed.turn(seed,113,LENT)
	local tags=shuffle(roller(seed,127),{2,3,4,5,6,7,8,9})
	for i=8,5,-1 do tags[i]=nil end
	local at=table.find(Signed.Names,whose)
	return {whose=whose,pocket=at,tags=tags,number=tags[at]}
end

local function optional(name,ctx,owner)
	local folder=script.Parent
	local module=if typeof(folder)=="Instance" then folder:FindFirstChild(name) else folder[name]
	if not module then return nil end
	local ok,made=pcall(function() return require(module).new(ctx,owner) end)
	if ok then return made end
	warn("[BLACKOUT] "..name.." / "..tostring(made))
	return nil
end
-- One of the two others. Three faults and it is put away.
local function call(self,part,method,...)
	local it=part.it
	local work=it and it[method]
	if not work then return nil end
	local ok,result=pcall(work,it,...)
	if ok then return result end
	part.faults+=1
	self.ctx.trace("Broken",part.id.." / "..method.." / "..tostring(result))
	if part.faults==1 then warn("[BLACKOUT] "..part.id.." / "..tostring(result)) end
	if part.faults>=3 or method=="stage" then
		part.it=nil
		-- Rate goes back to its own figure.
		if self.ctx.night.openings==it then self.ctx.night.openings=nil end
	end
	return nil
end

function Signed.new(ctx)
	local self=setmetatable({ctx=ctx,handles={},felt={},others={}},Signed)
	for i,z in Signed.Hooks do
		local h=Instance.new("Part")
		h.Name="Pocket"..i
		h.Size,h.Transparency=V(.48,.48,.48),1
		h.Anchored,h.CanCollide,h.CanTouch,h.CanQuery,h.CastShadow=true,false,false,false,false
		-- The hand goes down into it, and in to the cloth: that is this part's -Z.
		local at=V(RAIL,HIP,z+SIDE)
		h.CFrame=CFrame.lookAt(at,at+V(-.28,-.96,0),V(1,0,0))
		h:SetAttribute("Kind","Fixture")
		h:SetAttribute("Label","Feel in the pocket")
		h:SetAttribute("Room",ROOM)
		h:SetAttribute("Travel",.34)
		h.Parent=ctx.world.Handles
		ctx.handles[h.Name]=h
		self.handles[i]=h
	end
	for _,id in {"Openings","Cans"} do
		table.insert(self.others,{id=id,key=string.lower(id),faults=0,it=optional(id,ctx,self)})
	end
	return self
end

-- Out of a pocket and into the light. What it says about the fuse is true from now on, if
-- it was not already.
local function read(self,i,p)
	local ctx=self.ctx
	local search=ctx.night.search
	self.felt[i]=true
	ctx.haul:remove("Pocket"..i)
	local code=tostring(OWN[Signed.Names[i]])
	if i==self.deal.pocket then
		local room=search and search:sign()
		if room then code=SLIP..":"..room end
	end
	if search and search.wrote then search:wrote("Pocket"..i,code) end
	ctx.emit("Page",self.handles[i].CFrame.Position,p.slot.." "..code)
	ctx.trace("Signed pocket",i.." / "..code.." / "..p.slot)
	ctx.checkpoint:mark(ctx.night:keep())
	ctx.dirty=true
end

local function sew(self,i)
	local ctx=self.ctx
	ctx.haul:add("Pocket"..i,{solver="Slide",part=self.handles[i],catch=false,hands=1,seconds=QUIET,hurried=HURRIED,room=ROOM,
		label="Feel in the pocket",
		onEvent=function(row,name)
			-- The whole rail goes. That is what he hears.
			if name=="scrape" then ctx.emit("Hangers",row.part.CFrame.Position,tostring(i)) end
		end,
		onDone=function(_,p) if p then read(self,i,p) else sew(self,i) end end})
end

function Signed:stage(act,facts)
	local ctx=self.ctx
	self.facts=facts
	if self.epoch~=ctx.epoch or self.seed~=ctx.night.seed then
		self.epoch,self.seed=ctx.epoch,ctx.night.seed
		self.deal=Signed.draw(self.seed)
		self.number=self.deal.number
		table.clear(self.felt)
		local saved=ctx.night.kept.Signed or ""
		for i in string.gmatch(string.match(saved,"felt=([^;]*);") or "","%d") do self.felt[tonumber(i)]=true end
		for i in Signed.Hooks do if not self.felt[i] then sew(self,i) end end
	end
	for _,part in self.others do call(self,part,"stage",act,facts,string.match(ctx.night.kept.Signed or "",part.key.."=([^;]*);")) end
end

function Signed:tick(dt)
	for _,part in self.others do call(self,part,"tick",dt) end
end

local function hands(self)
	local list={}
	for i in Signed.Hooks do if self.felt[i] then table.insert(list,i) end end
	return table.concat(list," ")
end

function Signed:save()
	local out="felt="..hands(self)..";"
	for _,part in self.others do
		local text=call(self,part,"save")
		if type(text)=="string" and text~="" and not string.find(text,";",1,true) then out..=part.key.."="..text..";" end
	end
	return out
end

-- Written down without a word to the night: nobody has got any further by it.
function Signed:write()
	local ctx=self.ctx
	ctx.night.kept.Signed=self:save()
	ctx.checkpoint:mark(ctx.night:row())
	ctx.dirty=true
end

function Signed:snapshot()
	if not self.deal then return nil end
	local search=self.ctx.night.search
	-- The number is on a handle from the moment that somebody can come and look for it.
	local known=search and search.plan and (search.plan.sign or self.felt[self.deal.pocket])
	local out={number=self.deal.number,tags=table.clone(self.deal.tags),felt=hands(self),drawer=if known then search:signed() else nil}
	for _,part in self.others do out[part.key]=call(self,part,"snapshot") end
	return out
end

return Signed
