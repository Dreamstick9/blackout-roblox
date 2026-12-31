-- Two bare feet, across from whoever has a hand in something in Storage. Every night, the
-- first time that somebody pulls one of the two drawers in there or feels in a pocket on the
-- rail, in a hurry or not. If nobody looked at them they were not there, and it is the next
-- hand. It never moves the hunter or reserves him against a real arrival: Rate has the
-- floor, and says no while he is anywhere near.
--
-- And the rail itself, a second time. Between the uniforms there is somebody. In Storage for
-- a crew that comes back to it, and for all the others in the passages of act three: from
-- then on a rail like that one stands where they come up out of Security, and if nobody saw
-- him there, on the way from Medical to the Laboratory. As soon as a torch has been on him,
-- or somebody is near, he is gone, and what hangs in his place is wet and swings.
--   rate.rail   {place, frame, at, gone, worn}, for Room_L01. frame is nil in Storage, at is
--               when he is there from, gone when he no longer is, worn if that is long ago
local Stature=require(script.Parent.Stature)
local Moment={}
local V,UP=Vector3.new,Vector3.yAxis
local FLAT=V(1,0,1)
-- How much further off than a reach they can be and still have been at it.
local STEP=6
-- Just behind the east fascia of the island. Turn the toes toward the active pull.
local floor=V(-76.12,6.025,-110.55)
local frames={
	DrawerFuse=CFrame.lookAt(floor,V(-55,floor.Y,-117.7)),
	Find01=CFrame.lookAt(V(-76.85,6.025,-111.05),V(-81,floor.Y,-119)),
}
-- On the shoe shelf, where the shoes should be, with each ankle up in the leg of another
-- uniform. Never under the one that they have the hand in, and not right beside it.
for i,z in {-89.08,-89.08,-92.76,-92.76} do
	local at=V(-87.8,6.178,z)
	frames["Pocket"..i]=CFrame.lookAt(at,at+V(1,0,if i<3 then -.36 else .36))
end

local function able(p)
	return p and p.connected and p.life=="Up" and not p.hide and not p.rejoining and not p.waking and p.root and p.root.Parent~=nil
end
-- Where their eyes are and where they look. A hand on something leaves the head free, and
-- then it is said with the hand.
local function sight(p)
	local root=p.root
	local body=root.Parent
	local head=body.FindFirstChild and body:FindFirstChild("Head")
	local eye=if head then head.Position else root.Position+UP*(if p.crouch then .75 else 1.48)
	if p.hold and p.aim then return eye,p.aim end
	local way=root.CFrame.LookVector
	local tilt=head and head:GetAttribute("TorchPitch")
	if tilt then
		local pitch=math.rad(tilt)
		way=V(way.X*math.cos(pitch),math.sin(pitch),way.Z*math.cos(pitch))
	elseif p.aim then way=p.aim end
	return eye,way
end
local function looks(c,p,at,cone)
	local eye,way=sight(p)
	local d=at-eye
	return d.Unit:Dot(way)>=cone and c.clear(eye,at),d.Magnitude
end

-- The feet --------------------------------------------------------------------------------
-- Half way through the pull they are there, or as soon as may be after it, and they go when
-- the head has come up and has seen them. In the first seconds somebody is still talking.
local HALF,LATE,SOON,LASTS,EARLY=.5,.92,.25,14,20
-- Seen is a quarter of a second of them anywhere in the picture. Three times at the most.
local GLANCE,NOTICED,TIMES=math.cos(math.rad(38)),.25,3

local function finished(night,id)
	local i=tonumber(string.match(id,"^Pocket(%d)$"))
	if i then return night.signed~=nil and night.signed.felt[i]==true end
	local spot=night.search and night.search.index[id]
	return spot~=nil and spot.opened==true
end

function Moment.pose(night,p,drawer)
	if night.act>5 then return end
	local c=night.ctx
	if not p or p.room~="L01" or not p.connected or p.life~="Up" or p.rejoining or p.hide then return end
	local grip=drawer or p.hold
	if not grip or grip.kind~="Haul" or not frames[grip.id] or not grip.part or grip.part~=c.handles[grip.id] then return end
	-- Only a completed pull goes on after the hand is off it, for as long as they are
	-- anywhere about and have what was in it. It is when they turn away that they see.
	if p.hold~=grip then
		if not finished(night,grip.id) or p.hold and p.hold.kind=="Haul"
			or (p.root.Position-grip.part.CFrame.Position).Magnitude>c.rules.Reach+STEP then return end
	end
	return frames[grip.id],Stature.scale
end

function Moment.offer(night,p,saved)
	if saved or not p or not p.hold or not Moment.pose(night,p) then return end
	local row=night.ctx.haul and night.ctx.haul.rows[p.hold.id]
	local s=row and row.state
	if not s or row.done or s.at<=0 or s.at>LATE then return end
	local pace=s.slow+((s.fast or s.slow)-s.slow)*math.clamp(s.hurry or 0,0,1)
	-- Whoever else is in Storage can see them too.
	return {kind="Shelf",seconds=LASTS,quiet=math.max(SOON,(HALF-s.at)/pace),early=EARLY,talk=true,
		shared=night.ctx.standing and night.ctx.standing()>1,keep="feet"}
end

local function feet(night,rate)
	local c,event,row=night.ctx,rate.event,rate.feet
	local on=event~=nil and event.name=="Moment_L01" and rate.started==event.id
	if on and (not row or row.id~=event.id) then
		row={id=event.id,seen=0,last=c.now}
		rate.feet=row
	end
	if not row then return end
	if on then
		local dt=c.now-row.last
		row.last=c.now
		local at=Moment.pose(night,c.crew[event.slot],rate.drawer)
		for _,p in if at then c.crew else {} do
			if able(p) and p.room=="L01" and looks(c,p,at.Position+at.LookVector*.6+UP*.3,GLANCE) then row.seen+=dt break end
		end
		return
	end
	rate.feet=nil
	rate.shown=(rate.shown or 0)+1
	if row.seen<NOTICED and rate.shown<TIMES and night.kept.Moment_L01=="feet" then
		night.kept.Moment_L01=nil
		c.checkpoint:mark(night:row())
		c.dirty=true
	end
end

-- The rail --------------------------------------------------------------------------------
-- Where it stands, which of its places he has, and who is coming up to it with it before them.
-- They are asked for while they are still further off than a torch shows anything.
local function ahead(p,x,z)
	local way=p.root.CFrame.LookVector*FLAT
	return way.Magnitude>.1 and way.Unit:Dot(V(x,0,z).Unit)>.45
end
local rails={
	{spot=CFrame.lookAt(V(-87.85,6,-90),V(-80,6,-90))*CFrame.new(3.68,0,0),
		near=function(p) return p.room=="L01" end},
	{frame=CFrame.lookAt(V(14.72,12.5,95.04),V(14.72-.735,12.5,95.04-.678)),
		near=function(p,at) return (p.room=="" or p.room=="L08") and at.X>-64 and at.X<-4 and math.abs(at.Z-98)<8 and ahead(p,1,0) end},
	{frame=CFrame.lookAt(V(35.6,12.5,20.4),V(36.5,12.5,20.4+.42)),
		near=function(p,at) return (p.room=="" or p.room=="L07") and at.Y>10 and at.Z>31 and at.Z<80 and at.X>40 and at.X<72 and ahead(p,-.52,-.86) end},
}
for i,row in rails do
	row.spot=row.spot or row.frame
	table.freeze(row)
end
Moment.Rails=rails
-- How long he is there for, how long it is quiet before, how far from there he is himself and
-- how far from them, how much sooner than usual after somebody else's scene, and how far off
-- all of them are yet. Room_L01 lets nobody nearer than UNSEEN see him come.
local HANGS,HUSH,REAL,APART,EVERY,AGAIN,UNSEEN=16,1.5,60,24,25,6,45
-- His face. In the middle of a torch for as long as this, or with somebody as near as this.
local FACE,BEAM,FAR,HELD,CLOSE=6.4,math.cos(math.rad(22)),30,.7,12
local FADE=2

local function place(night)
	local kept=night.kept
	if kept.Rail then return tonumber(kept.Rail) end
	if night.act<3 then return if kept.Storage=="away" then 1 else nil end
	return if night.facts.code then 3 else 2
end

local function stand(night,rate)
	local c,kept=night.ctx,night.kept
	local row=rate.rail
	if row and row.at then
		local spot=rails[row.place].spot
		if not row.gone and not rate:holds("Rail") then
			-- Called off, or nobody came. He was not there.
			row.at,rate.railAt=nil,c.now+AGAIN
			c.dirty=true
			return
		end
		if row.gone then
			if c.now>=row.gone+FADE then
				rate:over("Rail")
				row.at,row.gone,row.worn=nil,nil,true
				c.dirty=true
			end
			return
		end
		local dt=c.now-(row.last or c.now)
		row.last=c.now
		if c.now<row.at then return end
		local face=spot.Position+UP*FACE
		for slot,p in c.crew do
			if not able(p) then row.held[slot]=nil continue end
			local seen,far=looks(c,p,face,BEAM)
			local lit=p.lamp and (p.winding or c.rules.cellLeft(p,c.now)>=.12)
			row.held[slot]=if seen and lit and far<=FAR then (row.held[slot] or 0)+dt else nil
			if (row.held[slot] or 0)>=HELD or far<CLOSE and c.clear(p.root.Position+UP,face) then
				row.gone,kept.Rail=c.now,tostring(row.place)
				c.emit("Hangers",face,"Rail")
				c.trace("Moment","Rail / "..row.place)
				c.checkpoint:mark(night:row())
				c.dirty=true
				return
			end
		end
		return
	end
	local n=place(night)
	if (row and row.place)~=n then
		row=n and {place=n,frame=rails[n].frame,worn=kept.Rail~=nil or nil} or nil
		rate.rail=row
		c.dirty=true
	end
	if not row or kept.Rail or c.now<(rate.railAt or 0) then return end
	-- While he is on his way to one of them, nobody else sees him on the rail.
	if night.act==1 and night.size>1 and not kept.Warned and c.presence and c.presence.sent then return end
	local real=c.allowHunter~=false and type(c.hunter)=="table" and c.hunter.mode~="Dormant" and c.hunter.position or nil
	if row.frame then
		for _,p in c.crew do if able(p) and (p.root.Position-row.frame.Position).Magnitude<UNSEEN then return end end
	end
	for _,p in c.crew do
		if not able(p) or p.hold or not rails[n].near(p,p.root.Position) then continue end
		-- Never both of them at once.
		if real and ((real-rails[n].spot.Position).Magnitude<REAL or c.clear(p.root.Position+UP*1.5,real+UP*2)) then continue end
		local at=rate:may(c,p,"Rail",{seconds=HANGS,quiet=HUSH,near=APART,every=EVERY,talk=true,shared=true})
		if at then
			row.at,row.held,row.last=at,{},c.now
			c.dirty=true
			return
		end
	end
end
-- What clients are told of it.
function Moment.rail(rate)
	local row=rate.rail
	if not row then return nil end
	return {place=row.place,frame=row.frame,at=row.at,gone=row.gone,worn=row.worn}
end

-- Count a crew visit, not four arrivals. A disconnect, wipe or pause in the
-- doorway isn't a departure. Remember the empty room across checkpoints.
function Moment.visit(night,rate)
	-- Only two scares. One that breaks is put away, and everything else goes on.
	for name,work in {feet=feet,rail=stand} do
		if rate.broken and rate.broken[name] then continue end
		local ok,why=pcall(work,night,rate)
		if ok then continue end
		rate.broken=rate.broken or {}
		rate.broken[name]=true
		if name=="rail" then rate.rail=nil rate:over("Rail") end
		warn("[BLACKOUT] Moment_L01 / "..name.." / "..tostring(why))
	end
	local c,kept=night.ctx,night.kept
	if kept.Storage=="away" then return end
	local away=false
	for _,p in c.crew do
		if not p.connected or p.rejoining or p.life~="Up" then continue end
		if p.room=="L01" then
			rate.storageExit=nil
			if not kept.Storage then
				kept.Storage="in"
				c.checkpoint:mark(night:row())
			end
			return
		end
		if p.room and p.room~="" then away=true end
	end
	if not away or not kept.Storage then rate.storageExit=nil return end
	rate.storageExit=rate.storageExit or c.now
	if c.now-rate.storageExit>=3 then
		kept.Storage="away"
		c.checkpoint:mark(night:row())
		c.dirty=true
	end
end
return Moment
