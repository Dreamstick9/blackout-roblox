-- All interactions begin and finish against server-owned handles. A late release
-- cancels only the hold for its original target. Starting a hold spends nothing.
local Hands={}
Hands.__index=Hands
local jobKind={Socket=true,Shelf=true,Work=true}
-- A dynamo needs one free hand. These loads take both.
local heavy={Stripes=true,Dots=true,Bars=true,Case=true}
local NEXT_TURN=.8
-- A hand that closed too soon is good for this long. It was closed where they are on their
-- own screen, and the body that is seen here is still on its way there.
local AHEAD=.6
function Hands.new(c)
	return setmetatable({c=c},Hands)
end

local function member(c,id)
	local n=string.match(id,"^Crew([1-4])$")
	return n and c.crew[tonumber(n)]
end

-- Keep one that is only too soon: what it was, and the last thing the hand has said since.
-- True if it is kept. It takes the first moment that it can, as if it had been let from the
-- start, and nobody is told that they were too far from a thing they have hold of. In the
-- building that is a hand on a thing. In the last lift it is whatever they press.
function Hands:later(p,a,id,revision,hurry)
	local c=self.c
	if p.life~="Up" or p.hold then return false end
	if c.haul.rows[id] and c.haul.rows[id].paused then return false end
	local target
	if a=="Take" then
		if not c.handles[id] or not c.haul.rows[id] then return false end
	elseif not c.climbing then
		if a~="Use" then return false end
		if not c.handles[id] then
			target=member(c,id)
			if not target or target==p or not target.connected or not target.root or target.life~="Down" or p.hand then return false end
		end
	elseif a=="Action" then
		if p.hand~="Band" then return false end
	elseif a~="Use" or not c.handles[id] or not c.night.climb:owns(id) then return false end
	p.ahead={a=a,id=id,revision=revision,root=p.root,epoch=c.epoch,at=c.now,hurry=hurry}
	if target then p.ahead.target,p.ahead.body,p.ahead.session=target,target.root,target.session end
	return true
end
local function soon(self,p,a,id,revision,hurry)
	local c=self.c
	local part=c.handles[id]
	local t=a=="Use" and member(c,id)
	if t and t.life=="Down" then return not c.reach(p,t.root,5) and self:later(p,a,id,revision,hurry) end
	return part and not c.reach(p,part) and self:later(p,a,id,revision,hurry)
end
local function catchUp(self,p)
	local c,w=self.c,p.ahead
	-- They meant the friend they saw on the floor, and nobody who came back in his place.
	local t=w.target
	if t and (w.gone or t~=member(c,w.id) or t.root~=w.body or t.session~=w.session or not t.connected or t.life~="Down") then
		p.ahead=nil
		return
	end
	local part=w.body or w.a~="Action" and c.handles[w.id]
	if c.now>w.at+AHEAD or w.epoch~=c.epoch or w.root~=p.root or w.a=="Action" and not c.climbing or p.life~="Up" or p.hold or part==nil then
		p.ahead=nil
		-- They never got there. It is said now, and not while they were still on their way.
		if w.a=="Use" and not c.climbing and c.now>w.at+AHEAD and p.life=="Up" and not p.hold then c.note(p,"Move closer") end
		return
	end
	if p.validated and p.validated.rejected or part and not c.reach(p,part,t and 5) then return end
	p.ahead=nil
	local running=p.sprint
	if w.a=="Action" then self:action(p,"") return end
	if w.a=="Use" then
		-- What has to be held is not begun for somebody who has let go of it already.
		if w.gone and (part:GetAttribute("Hold") or 0)>=.5 then return end
		local _,why=self:use(p,w.id,w.revision)
		-- Answer as soon as it takes. The screen has already waited for the feet.
		if p.hold then p.hold.seq=w.seq c.dirty=true end
		if why and not c.climbing then c.note(p,why) end
		return
	end
	local ok,why=c.haul:take(p,w.id,w.hurry,(w.gone or c.now)-w.at)
	if not ok then
		if why and not c.climbing then c.note(p,why) end
		return
	end
	-- They have done it and gone, all of it before anybody here had seen them arrive.
	if w.gone then
		self:cancel(p,w.place)
		p.sprint=running
	end
end

-- place is where they saw it stop, if it was their own hand that came off.
function Hands:cancel(p,place)
	local h=p.hold
	if h and h.kind=="Haul" then self.c.haul:drop(p,false,place) return end
	if h and h.kind=="Revive" and h.target.life=="Down" then
		h.target.partial={by=p.slot,at=self.c.now,elapsed=math.clamp(3-(h.finish-self.c.now)*(if h.medkit then 2.5 else 1),0,2.92)}
	end
	if h and h.bids and self.c.now<h.finish then
		p.workRetry={id=h.id,expires=self.c.now+NEXT_TURN,bids=h.bids}
	end
	p.hold=nil
end

-- Session may check Work twice at one simulation timestamp. Measure only
-- time observed behind the same door, never the interval before first sight.
local function shutOut(c,p,h)
	if not c.gripClear then return false end
	local clear,door=c.gripClear(p,h.part)
	if clear or not door then
		h.door,h.blockedAt=nil,nil
	elseif door~=h.door then
		h.door,h.blockedAt=door,c.now
	else
		return c.now-h.blockedAt>=.6
	end
	return false
end

-- Two reach for one thing, and the other one is quicker. That is not too far away.
local function taken(c,p,id)
	local load=c.cargo and c.cargo.records and c.cargo.records[id]
	local owner=load and load.owner
	return if owner and owner~=p then "Taken by crew "..owner.slot else nil
end
local function permitted(c,p,h)
	if not p.connected or p.life~="Up" or p.drag or p.vault or p.hide or p.waking then return false,"Hands unavailable" end
	if h.kind=="Confirm" then
		local vote=c.grid.vote
		return vote and vote.solo and vote.slot==p.slot and h.rev==c.grid.revision,"Vote ended"
	end
	if h.kind=="Sign" then
		if not c.inCar(p) or not c.shift.armed then return false,"Stand inside" end
		local manifest=c.shift:manifest()
		if manifest.aboard==manifest.count then return false,"Crew secured" end
		for slot in manifest.missed do
			if not h.missing[slot] then return false,"Crew changed / sign again" end
		end
		-- A passenger who returned during the hold is no longer named.
		h.missing=manifest.missed
		return true
	end
	local reach=if p.hold==h and c.handRange then c.handRange else c.reach
	if p.hold==h and shutOut(c,p,h) then return false,"Grip out of reach" end
	if h.target then
		if not h.target.connected or h.target.root~=h.part or not reach(p,h.part,5) then return false,"Move closer" end
		if h.kind=="Nudge" then return c.motion:nudgeSafe(p,h.target),"No contact" end
		-- A refused helper must not reserve the shoulder before the veto expires.
		if h.kind=="Drag" and (h.target.refuse[p.slot] or 0)>c.now then return false,"Strap refused" end
		return h.target.life=="Down" and not p.hand and not h.target.pulledBy,"Rescue interrupted"
	end
	if h.part~=c.handles[h.id] then return false,taken(c,p,h.id) or "Grip out of reach" end
	-- Haul owns foot travel and settling. Looking away alone never breaks the grip.
	if h.kind=="Haul" and p.hold==h then
		return c.haul:allows(p,h)
	end
	if not reach(p,h.part) then return false,"Grip out of reach" end
	if jobKind[h.kind] then return c.jobs:canStart(p,h.part) end
	if h.kind=="Haul" then return c.haul:allows(p,h) end
	if p.hand then return false,"Set load down" end
	if h.kind=="Medkit" then return c.medicine:canTake(p,h.id,h.rev) end
	if h.kind=="Hide" then return c.hides:canEnter(p,h.id) end
	if h.tool and h.tool~=p.belt[p.selected] then return false,"Tool changed" end
	if h.kind=="Pickup" and h.rev~=h.part:GetAttribute("Generation") then return false,"Grip moved" end
	return true
end

function Hands:hold(p,h,seconds)
	if p.hold then return false,"Release first" end
	local c=self.c
	local ok,msg=permitted(c,p,h)
	if not ok then return false,msg end
	if h.kind=="Revive" or h.kind=="Drag" or h.kind=="Work" then
		for _,q in c.crew do
			if q~=p and q.hold and q.hold.id==h.id then
				-- Record only an otherwise legal request for the same motor.
				if h.kind=="Work" and seconds>1 then
					q.hold.bids=q.hold.bids or {}
					q.hold.bids[p.slot]={session=p.session,at=c.now}
				end
				return false,"Occupied by crew "..q.slot
			end
		end
	end
	if h.kind=="Work" and p.workRetry then
		local prior=p.workRetry
		if prior.id==h.id and c.now<prior.expires then
			-- An early release gives another present worker a fresh attempt.
			-- No automatic start, carried progress or delay if the bid went stale.
			for slot,bid in prior.bids do
				local q=c.crew[slot]
				if q and q.session==bid.session and c.now-bid.at<2*NEXT_TURN and q.root and q.root.Parent
					and not q.hold and not q.rejoining and permitted(c,q,h) then
					return false,"Let crew "..slot.." take the handle"
				end
			end
		end
		p.workRetry=nil
	end
	if h.kind=="Revive" then
		local prior=h.target.partial
		if prior then
			local partial=math.max(0,prior.elapsed-math.max(0,c.now-prior.at-.75))
			seconds-=if prior.by==p.slot then partial else math.min(2,partial)
		end
		if p.medkit then
			h.medkit=true
			seconds=math.max(.08,seconds*.4)
		end
		c.hunter:guardRescue(p,h.target)
	elseif jobKind[h.kind] then
		c.hunter:worked(p)
	end
	-- Teeth the machine kept through a power cut shorten the next pull.
	if h.kind=="Work" and c.jobs.kept then
		h.kept=c.jobs:kept(h.id)
		seconds-=h.kept
	end
	self:wind(p,false)
	h.door,h.blockedAt=nil,nil
	h.start=c.now
	h.slot=p.slot
	h.finish=c.now+seconds
	p.hold=h
	p.sprint=false
	if not h.tool then p.selected=0 end
	return true
end

function Hands:complete(p,h)
	local c=self.c
	if jobKind[h.kind] then return c.jobs:complete(p,h.part) end
	if h.kind=="Medkit" then return c.medicine:take(p,h.id,h.rev) end
	if h.kind=="Pickup" then return c.cargo:take(p,h.id,h.rev) end
	if h.kind=="Lever" then return c.doors:pull(p,h.key,h.rev) end
	if h.kind=="Eject" then return c.doors:eject(p,h.key,h.rev) end
	if h.kind=="Revive" then
		local ok,msg=c.hunter:revive(p,h.target)
		if ok then
			h.target.partial=nil
			if h.medkit then p.medkit=nil end
		end
		return ok,msg
	end
	if h.kind=="Drag" then
		local ok,msg=c.motion:link(p,h.target)
		if ok then c.emit("Strap",h.target.root.Position) end
		return ok,msg
	end
	if h.kind=="Nudge" then return c.motion:nudge(p,h.target) end
	if h.kind=="Confirm" then return c.grid:confirm(p,1,h.rev) end
	if h.kind=="Sign" then return c.shift:sign(p) end
	if h.kind=="Tool" then return c.stores:tool(p,h.part,h.rev) end
	if h.kind=="Hide" then return c.hides:enter(p,h.id) end
	return false,"Control unavailable"
end

local function free(p)
	return p.connected and p.life=="Up" and p.root and p.root.Parent and not p.rejoining
		and not p.hand and not p.hold and not p.crouch and not p.vault and not p.drag and not p.pulledBy and not p.hide
end

local function pocket(c,donor,p,id)
	if donor==p or not free(donor) or not free(p) or not c.rules.Stock[id]
		or donor.selected~=1 and donor.selected~=2 or donor.belt[donor.selected]~=id then return nil end
	if id=="Detector" and (donor.charges<1 or p.belt[1]==id or p.belt[2]==id) then return nil end
	if not p.belt[1] then return 1 elseif not p.belt[2] then return 2 end
	return nil
end

local function withdraw(c,p)
	for _,q in c.crew do
		if q.offerFrom and q.offerFrom.p==p then q.offerFrom=nil end
	end
end

local function offered(c,p)
	local offer=p.offerFrom
	if not offer then return nil end
	local donor=offer.p
	if c.now>=offer.expires or not p.connected or not donor.connected or p.life~="Up" or donor.life~="Up"
		or p.root~=offer.to or donor.root~=offer.from or not p.root.Parent or not donor.root.Parent
		or p.hand or p.drag or p.hold or p.crouch or p.hide or donor.hide or donor.hold or (donor.root.Position-p.root.Position).Magnitude>5 then
		p.offerFrom=nil
	elseif offer.token then
		if donor.selected~=offer.slot or not pocket(c,donor,p,offer.item)
			or offer.item=="Detector" and offer.scans~=donor.charges then p.offerFrom=nil end
	elseif donor.hand~=offer.item or not c.cargo:holds(donor,offer.item) then p.offerFrom=nil end
	return p.offerFrom
end

-- The owner keeps custody until the other operator accepts this particular
-- offer. A delayed Use for a load or rescue must never spend a belt item.
function Hands:offerTool(p,t,value,session)
	local c=self.c
	local id=p.belt[p.selected]
	if not t or t.session~=session or not pocket(c,p,t,id)
		or value~=p.selected.."/"..id or not c.reach(p,t.root,5) then return false,"Check hands and belt" end
	if offered(c,t) or offered(c,p) then return false,"Handoff pending" end
	withdraw(c,p)
	self.token=(self.token or 0)+1
	t.offerFrom={p=p,from=p.root,to=t.root,item=id,slot=p.selected,scans=p.charges,token=self.token,expires=c.now+2}
	c.note(t,"Take "..id.." from "..p.slot)
	return true,"Offered to "..t.slot
end

function Hands:takeTool(p,t,id,token)
	local c=self.c
	local offer=offered(c,p)
	if not offer or not token or token~=offer.token or offer.p~=t or id~=offer.item then return false,"Offer ended" end
	local slot=pocket(c,t,p,id)
	if not slot or not c.reach(t,p.root,5) or not c.reach(p,t.root,5) then return false,"Face each other" end
	p.offerFrom=nil
	t.belt[offer.slot],t.selected=nil,0
	p.belt[slot]=id
	if id=="Detector" then
		p.charges,p.scanAt=t.charges,t.scanAt
		t.charges,t.scanAt=0,0
	end
	c.trace("Gift",id.." / "..t.slot.." to "..p.slot)
	c.emit("Pass",p.root.Position,id)
	c.note(t,"Passed "..id.." to "..p.slot)
	return true,"Received "..id
end

-- The torch is a dynamo. A charge is an edge, like a breath: the amount left
-- at one moment, and whether a lamp or a hand is changing it since.
local function settle(c,p)
	p.cell,p.cellAt=c.rules.cellLeft(p,c.now),c.now
	c.dirty=true
end

function Hands:freshTorch(p,charge)
	p.torch,p.cell,p.cellAt="Good",charge,self.c.now
	p.lamp,p.lampOut,p.winding,p.windNext=true,nil,false,0
end

-- Damage takes half the charge with it, until the crew is on to something else.
function Hands:crack(p)
	if p.torch=="Cracked" then return end
	settle(self.c,p)
	p.torch="Cracked"
	p.cell=math.min(p.cell,.5)
	if p.root then self.c.emit("TorchCrack",p.root.Position,tostring(p.slot)) end
end

-- Tape and a new pane. What charge it had is what it has.
function Hands:mend(p)
	if p.torch~="Cracked" then return end
	settle(self.c,p)
	p.torch="Good"
end

function Hands:setLamp(p,on)
	local c=self.c
	if on==p.lamp then return true end
	settle(c,p)
	-- A dead cell gives nothing until somebody winds it.
	if on and (p.hide or p.cell<=0) then return false end
	p.lamp,p.lampOut=on,nil
	c.emit("Lamp",p.root.Position,tostring(p.slot))
	return true
end

-- What has to be in a cell before a turn of the crank makes the lamp a lamp again.
local CATCH=.02
local function canWind(c,p)
	return p.life=="Up" and not p.hold and not p.drag and not p.pulledBy and not p.vault and not p.hide and not p.waking
		and not (p.hand and (heavy[p.hand] or c.rules.isGlass(p.hand)))
end

function Hands:wind(p,on)
	local c=self.c
	if on==(p.winding==true) then return true end
	if on and c.climbing then return false end
	if on then
		if not canWind(c,p) then return false end
		p.sprint=false
	end
	settle(c,p)
	p.winding=on
	-- The first turn is as loud as the rest. Letting go and starting again
	-- cannot charge the cell between two beats.
	if on then p.windNext=math.max(c.now,p.windNext or 0) end
	return true
end

function Hands:light(p)
	local c=self.c
	local now=c.now
	-- The Climb keeps them lit. There is no hand free to wind one.
	if c.climbing then
		if p.winding then self:wind(p,false) end
		return
	end
	if p.winding and (p.sprint or not canWind(c,p)) then self:wind(p,false) end
	if p.winding then
		if now>=p.windNext then
			local beat=c.rules.WindBeat
			p.windNext=if now-p.windNext<beat then p.windNext+beat else now+beat
			c.emit("Wind",p.root.Position,tostring(p.slot))
			c.noise(p.root.Position,c.rules.Noise.Wind,"Wind",p.slot)
		end
		-- The first turn of the dynamo lights it, whether it ran dry or was switched off.
		-- Somebody who turns the crank wants light, and bars that fill in the dark are a fault.
		if not p.lamp and c.rules.cellLeft(p,now)>=CATCH then self:setLamp(p,true) end
		if c.rules.cellLeft(p,now)>=(if p.torch=="Cracked" then .5 else 1) then self:wind(p,false) end
	elseif p.lamp and c.rules.cellLeft(p,now)<=0 then
		self:setLamp(p,false)
		p.lampOut=true
	elseif p.torch=="Cracked" and p.cell>.5 then settle(c,p) end
end

function Hands:step(p)
	local c=self.c
	if p.offerFrom then offered(c,p) end
	if p.ahead then
		-- The hand was aimed when it closed. They may have looked away since.
		local look=p.aim
		p.aim=p.ahead.aim or look
		catchUp(self,p)
		local turned=p.aim~=look
		p.aim=look
		if p.ahead and turned then catchUp(self,p) end
	end
	local h=p.hold
	if not h then return end
	local ok,reason=permitted(c,p,h)
	if not ok then
		self:cancel(p)
		-- Up there it is always that they have gone on to the next thing.
		if reason and not c.climbing then c.note(p,reason) end
		return
	end
	if c.now<h.finish then return end
	local accepted,msg=self:complete(p,h)
	if p.hold==h then p.hold=nil end
	if msg then c.note(p,msg) end
	c.trace(if accepted then "Use" else "Refusal",p.slot.." / "..h.id)
end

function Hands:use(p,id,revision)
	local c=self.c
	local t=member(c,id)
	if t then
		if t==p or not t.connected or not c.reach(p,t.root,5) or p.hold or p.drag then return false,"Move closer" end
		if t.life=="Down" then return self:hold(p,{kind="Revive",id=id,target=t,part=t.root},3) end
		if t.life=="Grabbed" then return false,"Shove to free" end
		if p.hand then
			if t.hand or t.hold or t.drag or t.vault or t.hide then return false,"Their hands are full" end
			if t.crouch then return false,"They must stand" end
			local prior=offered(c,t)
			if prior then return false,if prior.p==p then "Already offered" else "Waiting on another handoff" end
			withdraw(c,p)
			t.offerFrom={p=p,expires=c.now+2,item=p.hand,from=p.root,to=t.root}
			c.note(t,"Take "..c.rules.loadName(p.hand).." from "..p.slot)
			return true,"Offered to "..t.slot
		end
		local offer=offered(c,p)
		if offer and not offer.token and offer.p==t then
			p.offerFrom=nil
			return c.cargo:pass(t,p)
		end
		return false,"No handoff"
	end
	local part=c.handles[id]
	if not part or not c.reach(p,part) then return false,taken(c,p,id) or "Move closer" end
	local kind=part:GetAttribute("Kind")
	local key=part:GetAttribute("Key")
	if kind=="Arm" then return c.shift:lever(p) end
	if kind=="Panel" then return false,"Select a circuit" end
	if kind=="Haul" then return c.haul:take(p,id) end
	local seconds=part:GetAttribute("Hold") or 0
	if kind=="Lever" and c.doors:snapshot()[key].wedged then kind="Eject" seconds=2 end
	return self:hold(p,{kind=kind,id=id,key=key,rev=revision,part=part},seconds)
end

function Hands:action(p,id,revision)
	local c=self.c
	local item=p.belt[p.selected]
	if p.hand then
		if c.climbing and p.hand=="Band" and p.aim then return c.night.climb:throw(p,p.aim) end
		return c.cargo:throw(p,p.aim)
	end
	if item then
		if item=="Wedge" or item=="Battery" then
			local part=c.handles[id]
			local wants=if item=="Wedge" then "Lever" else "Panel"
			if not part or part:GetAttribute("Kind")~=wants then return false,"Aim at "..string.lower(wants) end
			return self:hold(p,{kind="Tool",id=id,part=part,rev=revision,tool=item},if item=="Wedge" then .6 else .8)
		end
		if item=="Triangle" or item=="Square" then return false,"Fit at L03" end
		return c.stores:tool(p)
	end
	-- Nobody shoves anybody in there, and there is no shoving that.
	if c.climbing then return false end
	local t=member(c,id)
	if t and t~=p and t.life=="Up" and p.consent and t.consent and not c.hunter.combat:inReach(p,p.aim)
		and not (c.second and c.second.combat:inReach(p,p.aim)) then
		return self:hold(p,{id=id,kind="Nudge",target=t,part=t.root},c.rules.NudgeHold)
	end
	return c.hunter:shove(p,p.aim)
end

-- Flat on the floor there is one thing left to do for the others: hammer on it
-- until whatever is after them comes here instead.
local function bang(c,p)
	if c.now<(p.bangAt or 0) or not p.root or not p.root.Parent then return false end
	p.bangAt=c.now+c.rules.BangAgain
	c.emit("Bang",p.root.Position,tostring(p.slot))
	c.noise(p.root.Position,c.rules.Noise.Bang,"Bang",p.slot,"Floor"..p.slot)
	c.trace("Bang",tostring(p.slot))
	return true
end

-- Lungs that are let go of before they are empty are silent for a moment, and fill three
-- times as fast for as long. That is all anybody has to know. Let go while it is breathing
-- out, the moment lasts as long as that breath of its does, and that is only a present.
-- One edge says all of it.
function Hands:breathe(p,on)
	local c=self.c
	local held=p.breath==true
	local ok=c.motion:breathe(p,on)
	if p.breath then p.airTo=0 end
	if on or not held or p.breath then return ok end
	local left=0
	if c.exhale and c.exhale(p) then
		for _,body in {c.hunter,c.second} do
			if type(body)=="table" and body.breathAt and body.covers and body:covers(p) then
				left=math.max(left,c.rules.outLeft(c.now-body.breathAt,body.cycle,body.out))
			end
		end
	end
	local rest=c.rules.restFor(p.air,left)
	p.airTo=if rest>0 then c.now+rest else 0
	if left>0 then c.trace("Together",("%d / %.2f"):format(p.slot,left)) end
	return ok
end

-- Only the creature holding this person decides what a blow is worth.
function Hands:struggle(p)
	local c=self.c
	if p.life=="Down" then return bang(c,p) end
	if p.life~="Grabbed" then return false end
	for _,body in {c.hunter,c.second} do
		local combat=body.combat
		local strike=combat and combat.strike
		if strike and strike.player==p then
			return combat.struggle~=nil and combat:struggle(p)
		end
	end
	return false
end

function Hands:dispatch(p,a,id,value,revision)
	local c=self.c
	if p.railPress and a~="Sprint" and a~="Lamp" and a~="Release" and a~="Breath" then p.railPress=nil end
	local ahead=p.ahead
	if ahead then
		if a=="Haul" and id==ahead.id then ahead.hurry=value return true
		elseif a=="Release" and (id=="" or id==ahead.id) then ahead.gone,ahead.place=ahead.gone or c.now,value return true
		elseif a=="Take" or a=="Use" or a=="Cancel" or a=="Action" then p.ahead=nil end
	end
	if a=="Haul" then return c.haul:feed(p,id,value) end
	if a=="Breath" then return self:breathe(p,id=="On")
	elseif a=="Struggle" then return self:struggle(p)
	elseif p.waking then
		-- Not awake enough to move. Letting go still counts.
		if a=="Sprint" or a=="Crouch" then p[string.lower(a)]=false return true end
		return a=="Release" or a=="Cancel" or a=="Wind" and id~="On"
	elseif a=="Hide" then return id=="Off" and p.hide~=nil and c.hides:leave(p)
	elseif a=="Cancel" and p.hide then return c.hides:leave(p)
	elseif p.hide and a~="Ask" then
		-- Nothing else reaches past the door. Letting go still counts.
		if a=="Sprint" or a=="Crouch" then p[string.lower(a)]=false return true end
		return a=="Release" or a=="Wind" and id~="On"
	elseif a=="Wind" then return self:wind(p,id=="On")
	elseif a=="Ask" then return c.radio:ask(p) end
	if a=="Release" then
		if p.hold and (id=="" or id==p.hold.id) then self:cancel(p,value) end
		return true
	elseif a=="Cancel" then
		withdraw(c,p)
		local offer=offered(c,p)
		if offer then
			c.motion:cancelNudges(p)
			p.offerFrom=nil
			c.note(offer.p,"Crew "..p.slot.." declined")
			return true,"Offer declined"
		end
		self:cancel(p)
		self:wind(p,false)
		c.motion:unlink(p,true)
		for _,q in c.crew do
			if q.hold and q.hold.target==p then self:cancel(q) end
		end
		p.selected=0
		return true
	elseif a=="Lamp" then return self:setLamp(p,not p.lamp)
	elseif a=="Consent" then
		c.motion:cancelNudges(p)
		p.consent=not p.consent
		return true
	elseif a=="Sprint" then
		p.sprint=id=="On" and p.life=="Up" and not p.hold
		if p.sprint then self:wind(p,false) end
		return true
	elseif a=="Crouch" then
		if id=="On" and not c.rules.canCrouch(p,p.hold~=nil and p.hold.kind~="Haul") then return false,"Free your hands" end
		p.crouch=id=="On" return true
	end
	if p.life~="Up" then return false end
	if a=="Drag" and value=="Unclip" then
		if not p.drag or id~="Crew"..p.drag or not revision or revision~=p.dragToken then return false end
		c.motion:unlink(p)
		return true
	end
	-- A retry while the wrist is away cannot replace an existing grip.
	if (a=="Take" or a=="Use") and c.haul.rows[id] and c.haul.rows[id].paused then return false end
	-- A new grip ends the old one, even on the same handle.
	-- Asked for once more with the hand still on it, that is the same tap.
	if a=="Take" then c.haul:drop(p,p.hold~=nil and p.hold.id==id) end
	if p.hold or p.vault or p.drag then return false end
	if (a=="Action" or a=="Drop") and value~=(p.hand or p.belt[p.selected] or "") then return false,"Hands changed" end
	if a=="OfferTool" then return self:offerTool(p,member(c,id),value,revision)
	elseif a=="TakeTool" then return self:takeTool(p,member(c,id),value,revision)
	elseif a=="Use" or a=="Take" then
		local ok,why
		if a=="Use" then ok,why=self:use(p,id,revision) else ok,why=c.haul:take(p,id,value) end
		if not ok and soon(self,p,a,id,revision,value) then return true end
		return ok,why
	elseif a=="Confirm" then
		if revision~=c.grid.revision then return false,"Vote ended" end
		if c.grid.vote and c.grid.vote.solo then
			return self:hold(p,{id="Confirm",kind="Confirm",rev=revision},1)
		end
		return c.grid:confirm(p,0,revision)
	elseif a=="Sign" then
		local manifest=c.shift:manifest()
		if value~=manifest.missing then return false,"Crew changed / sign again" end
		return self:hold(p,{id="Sign",kind="Sign",missing=manifest.missed},2)
	elseif a=="Pin" then return c.grid:pin(p,id)
	elseif a=="Recall" then return c.cargo:recall(p,id)
	elseif a=="Drop" then return c.cargo:drop(p,false)
	elseif a=="Drag" then
		local t=member(c,id)
		if not t or t==p then return false end
		return self:hold(p,{id=id,kind="Drag",target=t,part=t.root},.3)
	elseif a=="Power" then
		local part=c.handles[id]
		-- Whoever walks up to it is a stride further on their own screen than they are here.
		if part and part:GetAttribute("Kind")=="Panel" and c.reach(p,part,c.rules.Reach+1.4) then
			c.motion:cancelNudges(p)
			return c.grid:request(p,value,revision)
		end
		return false,"Stand by the panel"
	elseif a=="Action" then return self:action(p,id,revision)
	elseif a=="Vault" then return c.motion:vault(p,true)
	elseif a=="Select" and not p.hand and (id=="1" or id=="2") then
		withdraw(c,p)
		local n=tonumber(id)
		p.selected=if n==p.selected or not p.belt[n] then 0 else n
		return true
	end
	return false
end
return Hands
