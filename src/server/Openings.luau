-- What the building does to somebody on the way, in the first two acts. Two things, and
-- neither of them can hurt.
--
-- One small thing before the first fuse, for one of them: a locker shuts in an empty part
-- of the room, four fingers lie round the edge of a door, a tin rolls out of the dark to
-- their feet, or there is one step too many behind them. Never the one of last night. It
-- waits until they have been in Storage, and is for one who is out of there, on the way.
--
-- And somebody stands at the end of a long dark view. From ten seconds after the first
-- fuse on the server looks along everybody's eyes. Where there are fifty-five studs of
-- free line into a place without power, it asks for the floor, and after the four quiet
-- seconds he stands there, for two seconds of being looked at. If nobody looked he comes
-- again a minute later, until the second act is over. He is not the one that walks. That
-- one is never near when this happens.
--
-- The server says what, for whom, where and when. Omens draws it. Part of Signed.
--   snapshot()  {figure={id,x,y,z,side,at}, small={id=the number of the appointment, what}}
local Openings={}
Openings.__index=Openings
local V,UP=Vector3.new,Vector3.yAxis
local FLAT=V(1,0,1)
Openings.Kinds={"Locker","Fingers","Tin","Step"}
-- The figure: after the fuse, after nobody saw him, and after he found no place to stand.
local AFTER,AGAIN,RETRY=10,60,15
-- How long it leaves the floor to the dark that comes down a passage.
local LAMPS=30
-- How much free line there has to be, and how far along it he stands. A torch goes 56.
local LONG,NEAR,FAR,BEST=55,36,54,48
local CONE,TILT=math.cos(math.rad(15)),.42
-- How long he waits for somebody to look down such a line, how long he stands there
-- unseen, and how long once he has been seen.
local WAITS,STANDS,LASTS=2.5,4.5,2
local SEEN,WITHIN=.5,math.cos(math.rad(25))
-- The other one is at least this far from where he stands.
local REAL=60
local LAST=2
-- The small one: how long somebody has it, and from when on it does not wait for them to
-- have been in Storage.
local SECONDS,LATE=9,170
local CHARGE=.12
-- What a hand is over the floor on the map.
local OVER=1.6

function Openings.new(ctx,owner)
	local self=setmetatable({ctx=ctx,owner=owner,looks=0,serial=0},Openings)
	-- Rate has no figure of its own as long as there is this one.
	ctx.night.openings=self
	return self
end

function Openings:stage(act,facts,saved)
	local ctx=self.ctx
	self.act,self.facts=act,facts
	if self.epoch==ctx.epoch and self.seed==ctx.night.seed then return end
	self.epoch,self.seed=ctx.epoch,ctx.night.seed
	self.figured=string.find(saved or "","figure",1,true)~=nil
	self.heard=string.find(saved or "","small",1,true)~=nil
	self.show,self.wait,self.small=nil,nil,nil
	self.fuseAt,self.next,self.nextLook,self.nextSmall=nil,0,0,0
end

-- Points every few studs along the lines that he walks. There is floor under all of them
-- and room for him over it.
local function survey(self)
	if self.points then return self.points end
	local folder=self.ctx.world:FindFirstChild("Navigation")
	local posts,done,out={},{},{}
	for _,p in if folder then folder:GetChildren() else {} do if p:IsA("BasePart") then posts[p.Name]=p end end
	for name,p in posts do
		local a=p.CFrame.Position
		for id in string.gmatch(p:GetAttribute("Links") or "","[^,%s]+") do
			local q=posts[id]
			local key=if name<id then name.."/"..id else id.."/"..name
			if not q or done[key] then continue end
			done[key]=true
			local way=q.CFrame.Position-a
			local n=math.max(1,math.floor(way.Magnitude/4+.5))
			for i=0,n do table.insert(out,a+way*(i/n)-UP*OVER) end
		end
	end
	-- The same for the same building, whatever order its parts are in.
	table.sort(out,function(a,b) if a.X~=b.X then return a.X<b.X elseif a.Z~=b.Z then return a.Z<b.Z end return a.Y<b.Y end)
	self.points=out
	return out
end

local function able(p)
	return p.connected and p.life=="Up" and not p.hide and not p.rejoining and not p.waking and p.root and p.root.Parent
end
-- Where their eyes are and where they look.
local function sight(p)
	local root=p.root
	local body=root.Parent
	local head=body.FindFirstChild and body:FindFirstChild("Head")
	local eye=if head then head.Position else root.Position+UP*(if p.crouch then .75 else 1.48)
	local way=root.CFrame.LookVector
	local tilt=head and head:GetAttribute("TorchPitch")
	if tilt then
		local pitch=math.rad(tilt)
		way=V(way.X*math.cos(pitch),math.sin(pitch),way.Z*math.cos(pitch))
	elseif p.aim then way=p.aim end
	return eye,way
end
local function lit(ctx,p)
	return p.lamp and (p.winding or ctx.rules.cellLeft(p,ctx.now)>=CHARGE)
end

local function realHunter(ctx)
	local h=ctx.hunter
	return ctx.allowHunter~=false and type(h)=="table" and h.mode~="Dormant" and h.position or nil
end

-- A place for him in front of this one, or nil.
local function ahead(self,p)
	local ctx=self.ctx
	if not able(p) or p.hold or not lit(ctx,p) or p.room~="" and ctx.grid:ward(p.room) then return nil end
	local eye,look=sight(p)
	if math.abs(look.Y)>TILT then return nil end
	local real=realHunter(ctx)
	-- Never both of them at once.
	if real and ctx.clear(eye,real+UP*2) then return nil end
	local way=look*FLAT
	if way.Magnitude<.1 then return nil end
	way=way.Unit
	local list={}
	for _,at in survey(self) do
		local d=(at-eye)*FLAT
		local range=d.Magnitude
		if range<NEAR or range>FAR then continue end
		local dot=d.Unit:Dot(way)
		if dot<CONE then continue end
		table.insert(list,{at=at,s=3*dot-math.abs(range-BEST)/20})
	end
	table.sort(list,function(a,b) return a.s>b.s end)
	for i=1,math.min(#list,6) do
		local at=list[i].at
		local room=ctx.roomAt(at+UP*3)
		if room~="" and ctx.grid:ward(room) or real and (at-real).Magnitude<REAL then continue end
		if not ctx.clear(eye,at+UP*1.6) or not ctx.clear(eye,at+UP*5.6) then continue end
		-- And the dark goes on behind him.
		if ctx.clear(eye,eye+(at+UP*4-eye).Unit*LONG) then return at end
	end
	return nil
end

local function done(self,name)
	self.ctx.trace("Opening",name)
	self.owner:write()
end

local function standing(self,now,dt)
	local ctx,show=self.ctx,self.show
	-- He can come round a corner while the figure stands there.
	local real,visible=realHunter(ctx),false
	for slot,p in ctx.crew do
		if not able(p) then show.looked[slot]=nil continue end
		local eye,look=sight(p)
		if real and ctx.clear(eye,real+UP*2) then visible=true break end
		if show.seen then continue end
		local d=show.where+UP*5-eye
		if d.Magnitude>90 or d.Unit:Dot(look)<WITHIN or not ctx.clear(eye,show.where+UP*5.6) then
			show.looked[slot]=nil
			continue
		end
		show.looked[slot]=(show.looked[slot] or 0)+dt
		if show.looked[slot]>=SEEN then show.seen=now end
	end
	if not visible and now<show.at+STANDS and not (show.seen and now>=show.seen+LASTS-SEEN) then return end
	self.show=nil
	ctx.night.rate:over("Figure")
	ctx.dirty=true
	if show.seen then
		self.figured=true
		done(self,"Figure seen")
	else
		self.next=now+AGAIN
		ctx.trace("Opening","Figure and nobody looked")
	end
end

local function figure(self,now,dt)
	local ctx=self.ctx
	local rate=ctx.night.rate
	if self.show then return standing(self,now,dt) end
	if self.figured or self.act>LAST or not self.facts.fuse1 then
		if self.wait then self.wait=nil rate:over("Figure") end
		return
	end
	self.fuseAt=self.fuseAt or now
	if now<self.fuseAt+AFTER or now<self.next then return end
	-- The lamps of the passage have the first word (Presence), if they find one soon.
	if self.act==1 and ctx.allowHunter and ctx.presence and not ctx.night.kept.LampRun and now<self.fuseAt+LAMPS then return end
	local wait=self.wait
	if wait then
		if not rate:holds("Figure") then
			self.wait,self.next=nil,now+RETRY
			return
		end
		if now<wait.at then return end
		-- Whoever it is for, and if they have turned away, whoever is with them.
		local first=ctx.crew[wait.slot]
		local where=first and ahead(self,first)
		if not where and first then
			for _,p in ctx.crew do
				if p~=first and p.room==wait.room then where=ahead(self,p) if where then break end end
			end
		end
		if where then
			self.serial+=1
			self.wait=nil
			self.show={where=where,at=now,looked={},id=((ctx.night.run or 0)*100+(ctx.epoch or 0))*10+self.serial%10,side=if self.serial%2==0 then 1 else -1}
			ctx.trace("Opening",("Figure %.0f %.0f %.0f"):format(where.X,where.Y,where.Z))
			ctx.dirty=true
		elseif now>=wait.at+WAITS then
			self.wait,self.next=nil,now+RETRY
			rate:over("Figure")
		end
		return
	end
	if rate.event or now<self.nextLook then return end
	-- His first visit has only this act. The figure has two.
	local visit=ctx.presence and ctx.presence.sent
	if self.act==1 and visit and ctx.hunter.beats.row==visit then return end
	self.nextLook=now+.25
	for i=1,4 do
		local p=ctx.crew[(self.looks+i-1)%4+1]
		if not p or not ahead(self,p) then continue end
		local at=rate:may(ctx,p,"Figure",{seconds=WAITS+STANDS,kind="Sighting",shared=true})
		if at then
			self.wait={at=at,slot=p.slot,room=p.room}
			self.looks=p.slot
			return
		end
	end
end

local function small(self,now)
	local ctx=self.ctx
	local rate=ctx.night.rate
	local row=self.small
	if row then
		if rate:holds("Small") and now<row.at+SECONDS and not (self.facts.fuse1 and now<row.at) then return end
		self.small=nil
		rate:over("Small")
		ctx.dirty=true
		if now>=row.at then
			self.heard=true
			done(self,"Small "..row.what)
		else self.nextSmall=now+RETRY end
		return
	end
	if self.heard or self.act~=1 or self.facts.fuse1 or rate.event or now<self.nextSmall then return end
	local late=(ctx.night.spent or 0)+now>=LATE
	if not ctx.night.kept.Storage and not late then return end
	self.nextSmall=now+.5
	for i=1,4 do
		local p=ctx.crew[(self.looks+i-1)%4+1]
		if not p or not able(p) or p.hold or p.winding or p.room=="L01" and not late or p.room~="" and ctx.grid:ward(p.room) then continue end
		local at=rate:may(ctx,p,"Small",{seconds=SECONDS,kind="Omen"})
		if at then
			self.looks=p.slot
			self.small={at=at,id=rate.event.id,what=self.owner.turn(self.seed,131,Openings.Kinds)}
			ctx.dirty=true
			return
		end
	end
end

function Openings:tick(dt)
	if not self.facts or self.ctx.climbing then return end
	local now=self.ctx.now
	small(self,now)
	figure(self,now,dt)
end

function Openings:save()
	return (if self.figured then "figure " else "")..(if self.heard then "small" else "")
end

function Openings:snapshot()
	local show,row=self.show,self.small
	return {
		figure=if show then {id=show.id,x=show.where.X,y=show.where.Y,z=show.where.Z,side=show.side,at=show.at} else nil,
		small=if row then {id=row.id,what=row.what} else nil,
	}
end
return Openings
