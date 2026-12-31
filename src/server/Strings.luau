--!nonstrict
-- Two strings with five tins on each. The day shift hung them so that they could hear him
-- come. One is across the way from the bay down to Storage, and one across one of the ways
-- into the Generator, another one from night to night.
--
-- Whoever walks into one is heard. Whoever crouches goes under it. It can be taken down, it
-- goes into a pocket, and there are two bent nails at every way into every room but the lift
-- and the hall, to hang it on again. When he goes through one, everybody in the building
-- hears it. Then he stands there for a moment with his hand on it, and it lies on the floor.
-- It never rings by itself: whatever is heard there is somebody.
--
-- From act three he does it as well, once in a night: a string that hangs where he walks is
-- lifted off without a sound, and is across the way by which somebody came in. Never where
-- anybody sees it, and never without a dozen clear studs in front of it to see it in.
--
-- Nails stay at 2.8. A crouching helmet is higher, so the slack cord
-- lifts over it on the client. The creature catches the cord even on all fours.
-- For the others, on ctx.night.strings:
--   row(i)          {place="Up" "Floor" "Pocket" "Him", way=, at=, owner=}
--   hung(id)        which of them is across that way, or nil
--   crossed(slot)   the way by which they last came into a room, and when
-- Handles: String1 and String2 (Take it down, Pick it up) and Nail_ with the name of the way
-- (Hang it up), which is there for whoever has one in a pocket and is near it.
-- Cues, all where it is: StringRing(i/slot) somebody, StringHim(i) him, StringHung(i/slot),
-- StringDown(i/slot). snapshot() is two short lines, "Up L03toL01", "Floor x y z", "Pocket 2",
-- or nothing at all while he has it.
local Strings={}
Strings.__index=Strings
local V,C=Vector3.new,CFrame.new
local UP,FLAT=Vector3.yAxis,V(1,0,1)
local NAIL,HANGS=2.8,2.68
Strings.Nail,Strings.Hangs=NAIL,HANGS
-- How far they are heard who go into it, and how long he stops.
local WALK,RUN=40,58
local AGAIN,STOPS=1.3,1.5
Strings.Stops=STOPS
-- Not at the lift, which has a gate, and not in the hall, which has six of them.
local BARE={L05=true,L09=true}
-- The first one is in the first doorway that anybody goes through: a step outside of the
-- bay, where its lamps still are on it, with bare wall on both sides. Further along there is
-- the window of the cold store, and on the other hand the big letters and a sign.
local COLD={id="Cold",room="",at=V(-77,12.5,-34),out=V(0,0,-1)}
local ENGINE={"L03toL01","L03toL02","L03toL05","L03toL06"}
local REACH,PAUSE=16,.25
-- He: from which act, how near anybody may be, how long he carries it about before he has
-- had enough of it, and how much clear floor there has to be.
local HIS,NEAR,CARRIES,CLEAR=3,24,170,12
local SEES=math.cos(math.rad(66))

local function up(p) return p and p.connected and p.life=="Up" and not p.rejoining and p.root and p.root.Parent end

-- The ways --------------------------------------------------------------------------------
-- Wall on both sides of a point on the floor, square to the way, at the height of the nails.
local function between(ctx,at,out)
	local side=UP:Cross(out).Unit
	local ends={}
	for i,way in {side,-side} do
		local hit=workspace:Raycast(at+UP*NAIL,way*8,ctx.rays)
		if not hit then return nil end
		local far=((hit.Position-at)*FLAT).Magnitude
		if far<3.6 or far>7.6 or math.abs(hit.Normal:Dot(way))<.9 then return nil end
		ends[i]=hit.Position-way*.05
	end
	return ends,side
end
local function measure(ctx,row,point,out)
	local floor=workspace:Raycast(point+UP*1.5,-UP*6,ctx.rays)
	if not floor or floor.Normal.Y<.9 then return nil end
	local at=floor.Position
	local ends,side=between(ctx,at,out)
	if not ends then return nil end
	-- What somebody has in front of them on the way out of there.
	local eye=at+UP*3.4
	local far=workspace:Raycast(eye,-out*CLEAR,ctx.rays)
	row.at,row.out,row.side,row.a,row.b=at,out,side,ends[1],ends[2]
	row.half=((ends[1]-ends[2])*FLAT).Magnitude*.5
	row.mid=(ends[1]+ends[2])*.5
	row.mid=V(row.mid.X,at.Y+HANGS,row.mid.Z)
	row.clear=far==nil
	return row
end
-- Every way into a room, from the navigation points of the building itself. The first place
-- outside of the door with a wall on either hand is where the nails are: some of the doors
-- are cut at a slant, and there it is a few steps further out.
function Strings.survey(ctx)
	local posts,list={},{}
	local folder=ctx.world:FindFirstChild("Navigation")
	for _,p in if folder then folder:GetChildren() else {} do if p:IsA("BasePart") then posts[p.Name]=p end end
	local links={}
	for name,p in posts do
		for id in string.gmatch(p:GetAttribute("Links") or "","[^,%s]+") do
			if not posts[id] then continue end
			links[name],links[id]=links[name] or {},links[id] or {}
			links[name][id],links[id][name]=true,true
		end
	end
	local gates={}
	for _,p in posts do
		local gate,lane=p:GetAttribute("Gate"),p:GetAttribute("SoundLane")
		if gate and gate~="" and lane then gates[lane]=gate end
	end
	for name,p in posts do
		local room=string.match(name,"^(L0%d)toL0%d$")
		local lane=p:GetAttribute("SoundLane")
		if not room or not lane or BARE[room] then continue end
		local from=p.CFrame.Position
		local outer
		for id in links[name] or {} do
			local q=posts[id]
			if q:GetAttribute("SoundLane")~=lane or q:GetAttribute("Room")==room then continue end
			local d=(q.CFrame.Position-from)*FLAT
			if d.Magnitude>.1 and (not outer or d.Magnitude>outer.Magnitude) then outer=d end
		end
		if not outer then continue end
		for step=1,11 do
			local far=if room=="L03" and step==1 then 0 else step*.8
			local row=measure(ctx,{id=name,room=room,gate=gates[lane]},from+outer.Unit*far,outer.Unit)
			if row then table.insert(list,row) break end
		end
	end
	local cold=measure(ctx,table.clone(COLD),COLD.at,COLD.out)
	if cold then table.insert(list,cold) end
	table.sort(list,function(a,b) return a.id<b.id end)
	return list
end

-- Where a step from the one point to the other goes through it, if it does.
function Strings.through(way,a,b)
	local from,to=(a-way.at):Dot(way.out),(b-way.at):Dot(way.out)
	if from==to or from*to>0 or from==0 then return nil end
	local at=a:Lerp(b,from/(from-to))
	local d=at-way.at
	if d.Y<-1.5 or d.Y>7 or math.abs(d:Dot(way.side))>way.half+.4 then return nil end
	return at,to>from
end

-- Beginning --------------------------------------------------------------------------------
local function part(ctx,name,label)
	local h=Instance.new("Part")
	h.Name=name
	h.Size,h.Transparency=V(.48,.48,.48),1
	h.Anchored,h.CanCollide,h.CanTouch,h.CanQuery,h.CastShadow=true,false,false,false,false
	h:SetAttribute("Kind","Fixture")
	h:SetAttribute("Label",label)
	h:SetAttribute("Travel",.2)
	h.Parent=ctx.world.Handles
	ctx.handles[name]=h
	return h
end
function Strings.new(ctx)
	local self=setmetatable({ctx=ctx,rows={},last={},came={},quiet={},nextNear=0,nextHis=0},Strings)
	self.ways=Strings.survey(ctx)
	self.by={}
	for _,way in self.ways do
		self.by[way.id]=way
		way.nail=part(ctx,"Nail_"..way.id,"Hang it up")
		way.nail.CFrame=C(way.a)
		way.nail:SetAttribute("NailA",way.a)
		way.nail:SetAttribute("NailB",way.b)
	end
	for i=1,2 do
		self.rows[i]={i=i,place="Him",handle=part(ctx,"String"..i,"Take it down")}
		self.rows[i].handle.CFrame=C(0,-60-i,0)
	end
	return self
end

local function holds(self,p)
	for _,row in self.rows do if row.place=="Pocket" and row.owner==p.userId then return row end end
	return nil
end
function Strings:row(i) return self.rows[i] end
function Strings:hung(id)
	for _,row in self.rows do if row.place=="Up" and row.way==id then return row end end
	return nil
end
function Strings:crossed(slot)
	local row=self.came[slot]
	if row then return row.way,row.at end
	return nil
end

-- What is written down. In a pocket, or in his hand, it is where it was last.
local function mark(self)
	local ctx=self.ctx
	if not ctx.night or not ctx.checkpoint then return end
	ctx.night.kept.Strings=self:save()
	ctx.checkpoint:mark(ctx.night:row())
	ctx.dirty=true
end

local place
local function take(self,row,p)
	if row.place~="Up" and row.place~="Floor" then return end
	local at=row.handle.CFrame.Position
	row.place,row.owner,row.at,row.seen="Pocket",p.userId,nil,p.root.Position
	self.ctx.haul:remove("String"..row.i)
	row.handle.CFrame=C(0,-60-row.i,0)
	self.ctx.emit("StringDown",at,row.i.."/"..p.slot)
	self.ctx.trace("String",row.i.." / pocket / "..p.slot)
	self.nextNear=0
	mark(self)
end
-- Something to get hold of: the middle of it while it hangs, or the heap that it is in.
local function offer(self,row)
	local ctx=self.ctx
	local lying=row.place=="Floor"
	row.handle.CFrame=if lying then CFrame.lookAt(row.at+UP*.3,row.at-UP) else C(self.by[row.way].mid)
	ctx.haul:add("String"..row.i,{solver="Slide",part=row.handle,catch=false,hands=1,
		seconds=if lying then .6 else 1.2,hurried=if lying then .4 else .5,room="",
		label=if lying then "Pick it up" else "Take it down",
		-- One each. The other pocket has a clock in it, or a fuse.
		can=function(p) return holds(self,p)==nil end,
		onDone=function(_,p) if p and holds(self,p)==nil then take(self,row,p) else offer(self,row) end end})
end
function place(self,row,what,way,at)
	row.place,row.way,row.at,row.owner=what,way or row.way,at,nil
	offer(self,row)
	self.ctx.dirty=true
end
-- On the floor beside where it hung, near the one wall, so that nobody has to look for it.
local function heap(way)
	return way.at+way.side*(way.half*.5)
end
local function floorUnder(ctx,point,fallback)
	local hit=workspace:Raycast(point+UP*.5,-UP*8,ctx.rays)
	return if hit then hit.Position else fallback
end

local function engine(self)
	local ctx=self.ctx
	local list={}
	for _,id in ENGINE do
		local way=self.by[id]
		if way then table.insert(list,id) end
	end
	if not list[1] then return nil end
	return list[ctx.night:dice(1301)(1,#list)]
end

function Strings:stage(act)
	local ctx=self.ctx
	self.act=act
	if self.epoch==ctx.epoch and self.seed==ctx.night.seed then return end
	self.epoch,self.seed=ctx.epoch,ctx.night.seed
	table.clear(self.last)
	table.clear(self.came)
	table.clear(self.quiet)
	self.trip,self.hisAt,self.hisRoot,self.nextNear,self.nextHis=nil,nil,nil,0,0
	local saved=ctx.night.kept.Strings or ""
	self.tidied=string.find(saved,"tidy;",1,true)~=nil
	for _,way in self.ways do ctx.haul:remove("Nail_"..way.id) way.offered=nil end
	local used
	for i,row in self.rows do
		ctx.haul:remove("String"..i)
		row.place,row.way,row.at,row.owner,row.since="Him",nil,nil,nil,nil
		local how,id=string.match(saved,i.."=(%a+):(%w+);")
		if not self.by[id] then how,id="Up",if i==1 then "Cold" else engine(self) end
		if id==used and how=="Up" then how="Floor" end
		local way=self.by[id]
		if not way then continue end
		used=id
		if how=="Floor" then place(self,row,"Floor",id,heap(way)) else place(self,row,"Up",id) end
	end
end

function Strings:save()
	local out=""
	for i,row in self.rows do
		if row.way then out..=i.."="..(if row.place=="Floor" then "Floor" else "Up")..":"..row.way..";" end
	end
	return out..(if self.tidied then "tidy;" else "")
end

-- The nails, for whoever has one with them -------------------------------------------------
local function nails(self)
	local ctx=self.ctx
	for _,way in self.ways do
		local who,near
		if not self:hung(way.id) then
			for _,p in ctx.crew do
				if not up(p) or not holds(self,p) then continue end
				local d=(p.root.Position-way.at).Magnitude
				if d<REACH and (not near or d<near) then who,near=p,d end
			end
		end
		local id="Nail_"..way.id
		local row=ctx.haul.rows[id]
		if not who then
			if row and not row.hands[1] then ctx.haul:remove(id) way.offered=nil end
			continue
		end
		if row and row.hands[1] then continue end
		-- The one they are standing nearer to. A hand never has to go across the passage.
		local at=who.root.Position
		local nail=if (at-way.a).Magnitude<=(at-way.b).Magnitude then way.a else way.b
		if way.offered==nail and row then continue end
		way.offered=nail
		way.nail.CFrame=CFrame.lookAt(nail+(way.mid-nail).Unit*.16,nail)
		if row then continue end
		ctx.haul:add(id,{solver="Slide",part=way.nail,catch=false,hands=1,seconds=2,hurried=.8,room="",label="Hang it up",
			can=function(p) return holds(self,p)~=nil and self:hung(way.id)==nil end,
			onDone=function(_,p)
				ctx.haul:remove(id)
				way.offered=nil
				self.nextNear=0
				local mine=p and holds(self,p)
				if not mine or self:hung(way.id) then return end
				place(self,mine,"Up",way.id)
				ctx.emit("StringHung",way.mid,mine.i.."/"..p.slot)
				ctx.trace("String",mine.i.." / "..way.id.." / "..p.slot)
				mark(self)
			end})
	end
end

-- Whoever had it with them and is not there any more has left it there.
local function owners(self)
	local ctx=self.ctx
	for _,row in self.rows do
		if row.place~="Pocket" then continue end
		local who
		for _,p in ctx.crew do if p.userId==row.owner then who=p end end
		if who and who.connected and who.life~="Dead" then
			if who.root and who.root.Parent and who.life=="Up" then row.seen=who.root.Position end
			continue
		end
		local pose=who and (who.death and who.death.pose or who.lastPose)
		local from=pose and pose.Position or row.seen
		local at=from and floorUnder(ctx,from+(if pose then pose.RightVector*-1.6 else V()),nil) or from and floorUnder(ctx,from,nil)
		local way=self.by[row.way]
		place(self,row,"Floor",row.way,at or heap(way))
		ctx.trace("String",row.i.." / left lying")
		mark(self)
	end
end

-- Through it --------------------------------------------------------------------------------
local function feet(self)
	local ctx=self.ctx
	for slot=1,4 do
		local p=ctx.crew[slot]
		if not up(p) or p.hide then self.last[slot]=nil continue end
		local at,last=p.root.Position,self.last[slot]
		self.last[slot]=at
		if not last or last==at or (at-last).Magnitude>9 then continue end
		for _,way in self.ways do
			if (at-way.at).Magnitude>14 then continue end
			local where,outward=Strings.through(way,last,at)
			if not where then continue end
			if way.room~="" and not outward then self.came[slot]={way=way.id,at=ctx.now} end
			local row=self:hung(way.id)
			if not row or p.crouch or p.vault then continue end
			local key=row.i*8+slot
			if ctx.now<(self.quiet[key] or 0) then continue end
			self.quiet[key]=ctx.now+AGAIN
			local ran=p.sprint and (p.speed or 0)>16
			ctx.emit("StringRing",way.mid,row.i.."/"..slot)
			-- What gives them away is that they walked there. The fixture is what he knows it by.
			ctx.noise(at,if ran then RUN else WALK,"Impact",slot,"Rattle/String"..row.i)
			ctx.trace("StringRing",row.i.." / "..way.id.." / "..slot)
		end
	end
end

-- Whether anybody could see somebody at work there.
local function watched(self,way)
	local ctx=self.ctx
	for _,p in ctx.crew do
		if not p.connected or p.life=="Dead" or not p.root or not p.root.Parent then continue end
		local eye=p.root.Position+UP*1.5
		local to=way.mid-eye
		if to.Magnitude<NEAR*.6 then return true end
		if to.Magnitude>70 or not ctx.clear(eye,way.mid) then continue end
		local look=p.aim or p.root.CFrame.LookVector
		if to.Magnitude<NEAR or look:Dot(to.Unit)>SEES then return true end
	end
	return false
end
local function him(self)
	local ctx=self.ctx
	local h=ctx.hunter
	if ctx.allowHunter==false or type(h)~="table" or not h.position or h.held or h.script then return nil end
	return h
end
-- When he has better things to do than to hang up tins.
local function occupied(self,h)
	local ctx=self.ctx
	local rider=ctx.night.rider
	return h:busy() or h.mode=="Chase" or h.vigil~=nil or h.senses.memory~=nil or ctx.finaleDark or ctx.shift.armed
		or self.act<HIS or self.act>=6 and rider~=nil and rider.shown~=nil
end

local function his(self)
	local ctx=self.ctx
	local h=him(self)
	local last,root=self.hisAt,self.hisRoot
	self.hisAt,self.hisRoot=h and h.position,h and h.root
	if not h or not last or root~=h.root or (h.position-last).Magnitude>8 or h.position==last then return end
	for _,way in self.ways do
		if (h.position-way.at).Magnitude>12 then continue end
		local row=self:hung(way.id)
		if not row or not Strings.through(way,last,h.position) then continue end
		if not self.tidied and not occupied(self,h) and h.mode~="Retreat" and h.mode~="Recess" and not watched(self,way) then
			-- Not a sound. He has it now.
			self.tidied=true
			ctx.haul:remove("String"..row.i)
			row.handle.CFrame=C(0,-60-row.i,0)
			row.place,row.at,row.since="Him",nil,ctx.now
			ctx.trace("String",row.i.." / he has it / "..way.id)
			mark(self)
			continue
		end
		place(self,row,"Floor",way.id,heap(way))
		ctx.emit("StringHim",way.mid,tostring(row.i))
		h:snag(way.mid,STOPS)
		ctx.trace("StringHim",row.i.." / "..way.id)
		mark(self)
	end
end

-- Somebody is in a room, and there is one way that they know: the one they came in by.
local function behind(self)
	local ctx=self.ctx
	local best,score
	for slot=1,4 do
		local p,row=ctx.crew[slot],self.came[slot]
		if not up(p) or not row or p.room=="" or ctx.now-row.at<6 then continue end
		local way=self.by[row.way]
		if way.room~=p.room or not way.clear or self:hung(way.id) or ctx.grid:ward(way.room) then continue end
		if way.gate and not ctx.doors:open(way.gate) then continue end
		if (p.root.Position-way.at).Magnitude<16 or watched(self,way) then continue end
		local h=ctx.hunter
		local d=(h.position-way.at).Magnitude
		if not score or d<score then best,score=way,d end
	end
	return best
end
local function returned(self,row)
	local ctx=self.ctx
	local way=self.by[row.way]
	self.trip=nil
	place(self,row,"Floor",row.way,heap(way))
	ctx.trace("String",row.i.." / he let it go")
	mark(self)
end
local function carrying(self)
	local ctx=self.ctx
	if ctx.now<self.nextHis then return end
	self.nextHis=ctx.now+.5
	local row
	for _,r in self.rows do if r.place=="Him" and r.way and r.since then row=r end end
	if not row then self.trip=nil return end
	local h=him(self)
	local late=ctx.now-row.since>=CARRIES
	if late or self.act>=6 and h and occupied(self,h) and not h:busy() then
		-- Where it hung before, and not in front of anybody.
		if not watched(self,self.by[row.way]) or ctx.now-row.since>=CARRIES+60 then returned(self,row) end
		return
	end
	if self.trip then
		if h and h.beats.row==self.trip.row then return end
		self.trip=nil
	end
	if not h or occupied(self,h) or h.beats.row or h.beats.over or h.beats.call or h.director:called()
		or h.director:away() or h.director:resting() or h.mode=="Retreat" or h.mode=="Recess" then return end
	local way=behind(self)
	if not way then return end
	local trip={way=way}
	trip.row=h.beats:visit({to=way.at+UP*1.6,stand=way.at+way.out*1.8,listen={2.2,3},leave="Go",done=function(result)
		if self.trip~=trip then return end
		self.trip=nil
		if result~="Left" or row.place~="Him" or self:hung(way.id) or watched(self,way) then return end
		place(self,row,"Up",way.id)
		ctx.trace("String",row.i.." / he hung it / "..way.id)
		mark(self)
	end})
	if trip.row then self.trip=trip end
end

function Strings:tick()
	local ctx=self.ctx
	if ctx.climbing or not self.ways[1] then return end
	feet(self)
	his(self)
	if ctx.now>=self.nextNear then
		self.nextNear=ctx.now+PAUSE
		owners(self)
		nails(self)
	end
	carrying(self)
end

local function tenth(n) return tostring(math.round(n*10)/10) end
function Strings:snapshot()
	if self.epoch==nil or not self.ways[1] then return nil end
	local out={}
	for i,row in self.rows do
		out[i]=if row.place=="Up" then "Up "..row.way
			elseif row.place=="Floor" then "Floor "..tenth(row.at.X).." "..tenth(row.at.Y).." "..tenth(row.at.Z)
			elseif row.place=="Pocket" then "Pocket "..self:slot(row) else ""
	end
	return out
end
function Strings:slot(row)
	for slot,p in self.ctx.crew do if p.userId==row.owner then return slot end end
	return 0
end

return Strings
