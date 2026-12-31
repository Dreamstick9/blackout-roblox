--!nonstrict
-- Hands on a thing. Hold, and it goes: by itself, from where it is to done, on the
-- same frame here as the glove that is on it. The run key makes it hurry and nothing
-- else does anything to it. The mouse is the head, which is free the whole time.
--
--   press(handle,down,finger)  true if the hand closed. handle is a part of Kind Haul.
--                   down is whether the run key was down already: that is only a hurry
--                   if it still is SETTLED after the hand closed. finger is the touch
--                   that did it. It turns the head for as long as it stays down. After
--                   false a second true says that it was only too soon
--   look(finger)    another finger on the word, to look round with
--   release()       let go. It stays where it is, but for what takes no longer than a tap
--                   does: that was started by the press and finishes by itself
--   hurry(on)       the run key, pressed or let go of while there is a hand on something
--   active()        the hand is closed on something
--   over()          that is done, and the hand is only still on it. A press now is for
--                   the next thing, and takes it
--   left()          the handle they let go of a moment ago with more of it to do, or nil
--   spent(handle)   it is done here and the word of that is still on its way, or a tap has
--                   seen to it
--   busy()          that, or still on its way back from it. The ordinary right
--                   glove stays away for as long as this is true
--   owns(hold)      true if a crew row's hold is one of these
--   work()          the kind of thing in the hand, how far it has gone since the hand
--                   closed, and for how many seconds. nil with nothing in it
--   hurries()       true if the run key would do something here, and whether it is down
--   reach(id,eye)   the palm, its shape and the handle, for a teammate's arm
--   early(dt)       before anything that reads the camera, and before Eye,
--                   which lays its own breath and knocks over the top
--   step(dt)        after the ordinary gloves
-- held is the row of the thing in the hand, ids and rows are all of them. A row has at,
-- turn, amount, rate, point, frame, home, hurry and mine, and state while it is mine.
--
-- Nothing in here goes back because the server says so. The end that is behind catches
-- up, and the one that is ahead goes a little slower until it has. Only what the server
-- itself has put back goes back: a gate that fell, or a leaf with something behind it.
local package=script.Parent
local function need(id) return require(package:WaitForChild(id,10)) end
local Parts,Kit,Leather,Pose,Sound=need("GripParts"),need("GripKit"),need("GripLeather"),need("HaulPose"),need("HaulSound")
local View={}
View.__index=View
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local pi=math.pi
local abs,min,max,clamp,exp,floor,sin,rad=math.abs,math.min,math.max,math.clamp,math.exp,math.floor,math.sin,math.rad
local smooth,wrap=Pose.smooth,Pose.wrap
local FLAT=V(1,0,1)

-- How far a face goes in to a thing, how close to it it stops, and how long that takes,
-- there and back. An arm is only as long as it is, so from further off than a neck
-- reaches it is a step as well.
local LEAN,IN,LET=5,.33,.15
-- A drawer is looked down into, over the front of it: how far out from the hand the eye
-- is, how far above the bottom of the drawer if they are as tall as that, and how far in
-- what they are looking at lies. The hand and what is in there are both in the picture.
local PEEK,ABOVE,INTO=.8,3.05,.55
local NECK,BACK=1.2,.10
local KEEP={Slide=1.85,Wheel=1.75,Dial=1.6,Trace=1.7}
-- What is put into something is looked at from further off: the sign, the jaws, what goes
-- between them and the hand that has it, all in the middle of the picture.
local SEAT=2.5
local EDGE=.08
-- In the last lift nobody has the time for any of that.
local DASH,FLING=.13,.12
-- How far to either side of the work a neck turns, and up and down. The last SOFT of it is
-- stiff. The lean brings the work to within FRAMED of the middle, and after that nothing
-- but the player turns the head.
local ASIDE,UPDOWN,SOFT,FRAMED,LEVEL=rad(85),rad(55),rad(14),rad(6),rad(10)
-- Radians for a pixel of the finger that has hold of it, as the engine has it for one on
-- open glass, and how far a thumb rolls before it means anything.
local SWEEP,ROLL=Vector2.new(rad(1),rad(.66)),8
-- What takes less than this is a press and not a hold.
local BRIEF=.5
-- Nobody hurries because they came at a run. The key has to be down this long after.
local SETTLED=.4
-- Near enough to lean on, and how far off again before it has been let go of. How long
-- somebody has to lift the key that brought them here, and how much of a step they can
-- take after that with a hand on something.
local ARM,AWAY,ARRIVE,SLID,DRAG=2.4,.9,.6,.8,.25
local TILT=.8
-- And for this long after it has been let go of it is still the thing that is meant.
local AGAIN=1.5
-- Where an elbow is before anybody has worked it out, and how far out of the way it goes
-- for something that is let down into a slot.
local ELBOW=V(.9,-1.25,-.6)
local OUT=.45
-- A hand going out to a thing, and one coming away from it.
local CLOSE,FALL=.2,.25
-- How long the hand stays on what is done, and how long the word of it may take.
local HOME,SNAP,THROUGH=.3,.12,2.5
-- What goes on here for as long as nobody has answered, in seconds and two trips.
local TRUST,ASK,GIVE=.45,.7,1.7
-- History older than the post is no excuse for a difference. In tenths.
local SPAN=14
-- A little longer than the server goes between two words about one thing.
local POST=.125
local STRIKE={tick="Tick",catch="Catch",yank="Yank",done="Stop",knock="Knock",good="Tooth",ratchet="Ratchet",
	notch="Notch",stroke="Stroke",found="Found"}
View.Lean,View.In,View.Aside,View.UpDown,View.Settled=LEAN,IN,ASIDE,UPDOWN,SETTLED

-- Everywhere a number has been lately. The server is always behind, so any
-- place the thing has just been is agreement and not an argument.
local function span() return {lo=table.create(SPAN,0),hi=table.create(SPAN,0),at=-1} end
local function clear(s,v)
	for i=1,SPAN do s.lo[i],s.hi[i]=v,v end
	s.at=-1
end
local function note(s,v,clock)
	local n=floor(clock*10)
	if n~=s.at then
		-- A long frame leaves whole tenths with nothing written in them.
		for k=max(s.at+1,n-SPAN+1),n do
			local i=k%SPAN+1
			s.lo[i],s.hi[i]=v,v
		end
		s.at=n
	end
	local i=n%SPAN+1
	if v<s.lo[i] then s.lo[i]=v end
	if v>s.hi[i] then s.hi[i]=v end
end
-- How far outside all of that something is, and which way.
local function miss(s,v)
	local lo,hi=s.lo[1],s.hi[1]
	for i=2,SPAN do
		lo=min(lo,s.lo[i])
		hi=max(hi,s.hi[i])
	end
	return if v<lo then v-lo elseif v>hi then v-hi else 0
end
local function shift(s,by)
	for i=1,SPAN do s.lo[i]+=by s.hi[i]+=by end
end

function View.new(ctx)
	local rays=RaycastParams.new()
	rays.IncludeInstances={ctx.world.Scenery,ctx.world.Gates}
	rays.RespectCanCollide=true
	local model=Instance.new("Model")
	model.Name="Working hand"
	local gloves=Instance.new("Model")
	gloves.Name="Work gloves"
	return setmetatable({ctx=ctx,path=require(ctx.shared:WaitForChild("HaulPath",10)),sound=Sound.new(ctx),rays=rays,
		gloves=gloves,batch={model=model,parts={},frames={}},rows={},ids={},live={},far={},
		clock=0,since=-9,arm=Pose.rest(),first=span(),lean=0,room=LEAN,nextRay=0,outAt=-9,out=V(),stood=V(),dropAt=-9,
		nextSurvey=0,nextLook=0,hurrying=false},View)
end

local function ping(ctx)
	return if ctx.player.GetNetworkPing then ctx.player:GetNetworkPing() else 0
end

-- The things ------------------------------------------------------------------------
local function draw(self,row)
	if row.points then
		row.x=row.at*row.long
		row.y=(self.path.centre(row.points,row.x))
	end
	local frame=Pose.frame(row,row.amount,row.x,row.y)
	-- Every frame it is alive, changed or not. The server moves some of these
	-- itself, late, and that must never be what is on the screen.
	Pose.put(row,frame)
	row.frame=frame
	-- What is turned with the fingers is always taken in the same place.
	row.point=if row.window then (row.home*row.rel).Position else (frame*row.rel).Position
	if row.piece then
		for i,p in row.piece.parts do p.CFrame=frame*row.piece.offsets[i] end
	end
	if row.riders then
		local level=if row.state then row.state.level else row.level or 0
		if row.at~=row.ridden or level~=row.loudness then
			row.ridden,row.loudness=row.at,level
			Pose.carry(row,row.at,level)
		end
	end
end

-- A fuse is somebody's load until it is home. While hands are on it, it is a copy that
-- goes down where it belongs, and the one on their body is put out of sight. One that comes
-- out of a pocket is the one that is on the shelf of profiles, as it is in GripView.
local function pocketed(ctx,id)
	local fine,link=pcall(function() return ctx.shared:FindFirstChild("Profiles"):FindFirstChild(id) end)
	return if fine and link and link.PrimaryPart and #link:GetChildren()==link:GetAttribute("Count") then link else nil
end
-- What is sculpted for a hand is put on whatever stands in the workspace as Work gloves / In
-- hand. The ordinary gloves have put theirs away for now, but can be there with nothing in
-- them. Without a sculpture it is still the same thing, in plain parts.
local function house(self,piece)
	local model,own=piece.model,self.gloves
	local gloves=workspace:FindFirstChild("Work gloves")
	local to=if gloves and gloves~=own then gloves else own
	if to==own and own.Parent~=workspace then own.Parent=workspace end
	if model.Parent~=to then model.Parent=to end
end
local function pack(row)
	local piece=row.piece
	if not piece then return end
	row.piece=nil
	piece:destroy()
	for p,old in row.masked do if p.Parent then p.LocalTransparencyModifier=old end end
	row.masked=nil
end
local brass=Color3.fromRGB(176,138,72)
local function unpack(self,row)
	if row.piece or row.kind~="Trace" or row.mover then return end
	local source=row.seat and self.ctx.world.Items:FindFirstChild(row.seat)
	local piece
	local like=if source and source.PrimaryPart then source elseif row.seat then pocketed(self.ctx,row.seat) else nil
	if like then
		piece=Parts.cargo(like)
		-- Turned so that its handle is on the side the hand is.
		if row.mug then for i,at in piece.offsets do piece.offsets[i]=A(0,pi,0)*at end end
	else
		piece=row.seat and Kit.new(row.seat)
		if piece then for i,at in piece.offsets do piece.offsets[i]=C(0,.95,0)*A(0,pi,0)*at end
		else
			piece=Parts.new("Tongue")
			piece:make("Tongue",C(0,0,-.05),V(.34,.11,.05),brass)
			piece:make("Bow",C(-.2,0,-.05),V(.08,.34,.09),brass)
		end
	end
	piece.model.Name="In hand"
	house(self,piece)
	row.piece,row.masked,row.source=piece,{},{}
	if source then for _,p in source:GetChildren() do if p:IsA("BasePart") then table.insert(row.source,p) end end end
end
-- The gloves let go of a load a frame after the hand closes on it here, and
-- give it back its face. Take it away again.
local function mask(row)
	for _,p in row.source do
		if p.LocalTransparencyModifier==1 then continue end
		if row.masked[p]==nil then row.masked[p]=p.LocalTransparencyModifier end
		p.LocalTransparencyModifier=1
	end
end

-- What the server last wrote on a handle.
local function told(self,row)
	local h=row.handle
	row.held=h:GetAttribute("Held") or 0
	local at=h:GetAttribute("At")
	if typeof(at)=="Vector2" then at=at.X/row.long end
	-- Its own number has gone down. That is no late post. Something has put it back.
	if row.told and at and at<row.told-1e-4 then row.back=self.clock end
	row.told=at
	if row.kind=="Wheel" then row.spinning=h:GetAttribute("Rate") or 0 end
	if row.riders then row.level=h:GetAttribute("Level") or 0 end
	if row.clicks and at and row.held==0 then
		-- With nobody on it, it is on a number and not beside one.
		row.told=floor(at*row.clicks+.5)/row.clicks
		if row.wrap then row.told%=1 end
	end
end
-- How far what is on the screen has to go to be what the server says. Nothing, for
-- something that has got further here than it has there: that end is only behind.
local function short(self,row)
	if row.told==nil then return 0 end
	local gap=row.told-row.at
	if row.wrap then return (gap+.5)%1-.5 end
	return if gap<0 and row.onward and self.clock-(row.back or -9)>.6 then 0 else gap
end

local function learn(self,handle)
	local row=Pose.bind(self.ctx.world,handle,self.path)
	if not row then return nil end
	row.bay=handle:GetAttribute("BayGate")
	row.swift=not row.bay and string.sub(handle.Name,1,5)=="Climb"
	row.look=if row.mover or row.seat then math.huge else self.clock+(if row.swift then .4 else 3)
	local rules=self.ctx.rules.Hands
	row.at,row.turn,row.x,row.y,row.amount=0,0,0,0,0
	row.pace,row.rate,row.spin,row.hurry,row.wait,row.bound=0,0,0,0,0,0
	row.grip={}
	row.wrap=handle:GetAttribute("Wrap")==true
	-- It only ever goes one way.
	row.onward=row.kind~="Dial" and handle:GetAttribute("Stroke")~=true
	local detents=handle:GetAttribute("Detents")
	row.clicks=if detents then (if row.wrap then detents else max(1,detents-1)) else nil
	row.gain=if row.kind=="Wheel" then clamp((handle:GetAttribute("Hum") or rules.Wheel.Hum)/rules.Wheel.Hum,.6,1.5) else 1
	-- Whoever stands side on to a thing turns their shoulders as well as their neck.
	local aside=handle:GetAttribute("Aside")
	row.aside=if aside then rad(aside) else ASIDE
	if row.kind=="Trace" then
		row.points=self.path.channel(handle:GetAttribute("Bend"))
		row.long=rules.Trace.Length
	end
	told(self,row)
	-- It was like this before anybody came in. Do not act it out.
	if row.told then row.at,row.turn=row.told,row.told end
	-- Only its steel is new. It had got further than that here already.
	local was=self.far[handle]
	self.far[handle]=nil
	if was and row.onward and row.told and was>row.told then row.at,row.turn=was,was end
	if row.kind=="Wheel" then row.turn=0 end
	row.amount=row.turn
	draw(self,row)
	self.rows[handle],self.ids[row.id]=row,row
	return row
end
local function forget(self,row)
	self.rows[row.handle],self.live[row]=nil,nil
	if self.ids[row.id]==row then self.ids[row.id]=nil end
	self.sound:free(row)
	pack(row)
end

-- Handles come and go with the act. A few a time, so nobody feels a room
-- being read.
local function survey(self)
	local left=3
	for handle,row in self.rows do
		if row==self.held or row.state then continue end
		-- Steel that came late, or that an act has since replaced.
		if handle.Parent and handle:GetAttribute("Kind")=="Haul" and self.clock<row.look
			and row.bay==handle:GetAttribute("BayGate") and (not row.mover or row.mover.Parent) then continue end
		-- Its number can have gone down since anybody looked, with the old steel gone as well.
		if handle.Parent then told(self,row) end
		self.far[handle]=if handle.Parent and handle:GetAttribute("Kind")=="Haul" and self.clock-(row.back or -9)>.6 then row.at else nil
		forget(self,row)
	end
	for _,handle in self.ctx.world.Handles:GetChildren() do
		if self.rows[handle] or handle:GetAttribute("Kind")~="Haul" then continue end
		if learn(self,handle) then
			left-=1
			if left==0 then self.nextSurvey=self.clock+.05 return end
		end
	end
	self.nextSurvey=self.clock+.5
end

-- Hands ---------------------------------------------------------------------------
local function ready(ctx)
	local s,me=ctx.state,ctx.me
	local camera=workspace.CurrentCamera
	return s~=nil and me~=nil and camera~=nil and s.phase=="Active" and not s.paused and me.connected~=false and me.life=="Up"
		and not me.rejoining and not me.hide and not ctx.stale and not ctx.modal and not ctx.biteCamera
		and camera.CameraType==Enum.CameraType.Custom
end
-- Gloves already cut for the torch or the kit are copied. Fresh ones cost
-- meshes, and there is a limit to those.
local kinds={}
for _,kind in Leather.Kinds do kinds[kind]=true end
local function wear(self)
	local ctx=self.ctx
	local view=ctx.torch and ctx.torch.view
	local from=ctx.grip and ctx.grip.rig or view and view.glove
	local source=from and from.hands and from.hands[1]
	local rig=self.rig
	if not source then
		self.rig=rig or Leather.new()
		return
	end
	if rig and not self.cut then return end
	if rig then
		local same=true
		for kind in kinds do if self.cut[kind]~=source[kind] then same=false end end
		if same then return end
		rig:destroy()
	end
	local hand,cut={},{}
	for kind in kinds do
		local bag=source[kind]
		if not bag then continue end
		local copy=Parts.new(kind)
		for i,p in bag.parts do
			local piece=p:Clone()
			piece.Size=bag.sizes[i]
			copy:add(piece,p.Name,bag.offsets[i],p.Color,p.Material)
		end
		hand[kind],cut[kind]=copy,bag
	end
	self.cut=cut
	self.rig=setmetatable({hands={[1]=hand},meshes={},closed=false},Leather)
end

-- What there is on the wire is that the hand is there, and whether it is in a hurry: at
-- once when that changes, and again now and then for as long as it is true.
local function say(self,id)
	self.beatAt=self.clock+1/self.ctx.rules.Hands.Rate
	self.ctx.send("Haul",id,if self.hurrying then "1" else "0")
end
local function unclaim(ctx)
	if ctx.localHold and ctx.localHold.haul then ctx.localHold=nil end
end

-- What came home here a moment ago is still on its way home there. The hand is seen to
-- open, and the word that it has goes when the other end has got there as well.
local function finish(self)
	local tail=self.tail
	if not tail then return end
	self.tail=nil
	self.ctx.send("Release",tail.row.id,tail.place)
end

local function let(self,how)
	local row=self.held
	if not row then return end
	local ctx,clock,state=self.ctx,self.clock,row.state
	self.held,self.sense,self.weight,self.finger,self.rushAt,self.tapped=nil,nil,nil,nil,nil,nil
	self.flung=row.swift
	row.mine=false
	unclaim(ctx)
	-- What was being fitted is a load again.
	pack(row)
	self.dropAt,self.letAt,self.latest=clock,clock,row
	self.live[row]=true
	-- What it is doing by itself it goes on doing, and by then there has been word of it.
	-- A wheel runs down here, and the word of that is late. If somebody else still has a hand
	-- on it, it does not run down at all.
	row.wait=clock+.25+2*ping(ctx)+(if row.kind=="Wheel" then ctx.rules.Hands.Wheel.Coast else 0)
	if row.kind=="Wheel" and self.hands==2 and not state.done then row.state,row.spin=nil,state.rate end
	local place=self.path.write(state)
	if how=="cut" then
		self.outAt,self.dropAt=-9,-9
		ctx.send("Release",row.id,place)
		return
	end
	self.outAt=clock
	self.sound:strike(row,"Let")
	if state.done and row.handle.Parent and not row.handle:GetAttribute("Occupied") then self.tail={row=row,place=place,untilAt=clock+THROUGH}
	else ctx.send("Release",row.id,place) end
end

function View:active() return self.held~=nil end
function View:over() return self.held~=nil and self.doneAt~=nil end
function View:spent(handle)
	local row=self.rows[handle]
	return row~=nil and row.state~=nil and (row.state.done or row.mine and self.tapped==true)
end
-- Let go of a moment ago, and not finished. Whoever presses now wants it back, though the eye
-- has not quite come round to it yet and there is something else beside it. A wheel with
-- numbers on is never finished, and it is let go of to get to the next.
function View:left()
	local row=self.latest
	return if row and not row.clicks and self.clock-self.letAt<AGAIN and row.at<1 and not self:spent(row.handle) then row.handle else nil
end
-- The right hand is still being drawn here. It may have let go already.
function View:busy() return self.held~=nil or self.last~=nil end
function View:work()
	local row=self.held
	if not row then return nil end
	return row.kind,self.gone,self.clock-self.since
end
function View:hurries()
	local state=self.held and self.held.state
	return state~=nil and not state.rush and (state.detents~=nil or state.fast>state.slow*1.05),self.hurrying
end
function View:owns(hold) return hold~=nil and hold.id~=nil and self.ids[hold.id]~=nil end

function View:release()
	local row=self.held
	if not row then return end
	local state=row.state
	-- A tap between frames has already clicked at the other end. Send that number back.
	if state.detents and state.grip==0 then
		self.path.step(state,true,.001)
		self.sound:strike(row,"Detent",1)
	end
	if state.ends and state.slow and not state.lap and not state.done and 1/(if state.rush then state.fast else state.slow)<BRIEF then self.tapped=true return end
	let(self)
end
function View:hurry(on)
	on=on==true
	self.rushAt=nil
	if self.hurrying==on then return end
	self.hurrying=on
	if self.held then say(self,self.held.id) end
end

-- Another finger on the same word, once the one that began it is up. It is there to look
-- round with as well.
function View:look(finger)
	if not self.held or not finger then return end
	self.finger,self.rolled=finger,false
	self.fx,self.fy=finger.Position.X,finger.Position.Y
end

local function heading(way)
	return math.atan2(-way.X,-way.Z),math.asin(clamp(way.Y,-1,1))
end

function View:press(handle,down,finger)
	local ctx,clock=self.ctx,self.clock
	if self.held and self.tapped and not self.doneAt then return false,self.held.handle~=handle end
	if self.held and not self.doneAt or not handle or not handle.Parent or handle:GetAttribute("Kind")~="Haul"
		or handle:GetAttribute("Occupied") or handle:GetAttribute("PausedAt") or not ready(ctx) or ctx.me.drag then return false end
	-- The last one is done. The hand goes straight on to this.
	if self:spent(handle) then return false end
	if self.held then let(self) end
	local me=ctx.me
	local row=self.rows[handle] or learn(self,handle)
	if not row then return false end
	told(self,row)
	local slot=me.slot
	if me.hand and row.kind~="Trace" then return false end
	if row.seat and me.hand~=row.seat and not (me.belt and table.find(me.belt,row.seat)) then
		-- Nothing to put in it. Whoever keeps the board can say what it wants.
		ctx.send("Take",row.id)
		return false
	end
	-- There is no room on it, for as long as they stay.
	if row.held~=0 and row.held~=slot and (row.kind=="Trace" or handle:GetAttribute("Alone")
		or (handle:GetAttribute("Mate") or slot)~=slot) then return false,true end
	finish(self)
	self.hurrying,self.rushAt=false,if down==true then clock+SETTLED else nil
	if not ctx.send("Take",row.id,"0") then return false end
	self.beatAt=clock+1/ctx.rules.Hands.Rate
	wear(self)
	self.rig:show(self.batch,1,C(),nil,nil,1)

	-- It goes on from where it can be seen to be.
	local state=self.path.new(self.path.spec(handle))
	local last=row.state
	if row.kind=="Wheel" then
		row.base=row.turn
		state.rate=if last then last.rate elseif abs(row.spin)>.02 then row.spin else state.rate
	elseif last then
		state.way=last.way or state.way
		self.path.put(state,last.goal and (if last.wrap then last.goal%1 else last.goal) or last.at)
	elseif row.onward and row.at>state.at then self.path.put(state,row.at) end
	if row.kind=="Dial" then row.base=floor(row.turn-state.pos+.5) end
	row.state,row.mine,row.sound=state,true,nil
	-- When the hand comes off, measure again even if the server never moved.
	row.heading=nil
	self.weight,self.sense=nil,nil
	self.held,self.since,self.confirmed,self.missing,self.again=row,clock,false,nil,false
	self.waited=0
	self.planted,self.stand,self.nearest,self.doneAt,self.bodyAt=false,nil,nil,nil,nil
	-- The end of the last one has been heard of by now.
	self.clean=clock-(self.letAt or -9)>.2+3*ping(ctx)
	self.heldEpoch,self.heldSession=ctx.state.epoch,me.session
	self.gone,self.dropAt=0,-9
	row.grip.base=nil
	clear(self.first,if row.kind=="Dial" then state.pos else state.at)
	local eye=workspace.CurrentCamera.CFrame
	Pose.face(row,eye.Position)
	unpack(self,row)
	draw(self,row)

	-- The work is where it is as the hand closes, or the middle of what goes round.
	self.start,self.reached=if row.crank and not (row.swift and row.kind=="Slide") then row.centre elseif row.seat then row.home.Position else row.point,row.point
	self.lean,self.room,self.nextRay,self.closing=0,LEAN,0,0
	-- What is left of the last time they leant in to something.
	self.stood=self.leaning or V()
	self.finger,self.rolled=finger,false
	if finger then self.fx,self.fy=finger.Position.X,finger.Position.Y end
	local toward=self.start-eye.Position
	-- A moving rag is a poor target for a lean. See the whole pane and the room
	-- behind us, even when reaching from the basin next door.
	self.mirror=handle:GetAttribute("MirrorEye")
	if self.mirror then
		self.start=self.mirror.Position
		toward=self.mirror.LookVector
	end
	self.peek=nil
	local bottom=handle:GetAttribute("StockPose")
	if bottom then
		local forth=row.home:VectorToWorldSpace(row.axis)
		self.peek=forth*PEEK+Vector3.yAxis*(min(bottom.Position.Y+ABOVE,eye.Position.Y)-row.point.Y)
		toward=-forth*INTO-self.peek
	end
	local yaw,pitch=heading(eye.LookVector)
	self.yaw,self.pitch,self.leant=yaw,pitch,0
	self.frontYaw,self.frontPitch=yaw,pitch
	if toward.Magnitude>.05 then self.frontYaw,self.frontPitch=heading(toward.Unit) end
	local over,under=wrap(self.frontYaw-yaw),self.frontPitch-pitch
	local margin=if self.mirror then 0 else FRAMED
	self.overYaw=math.sign(over)*max(0,abs(over)-margin)
	self.overPitch=math.sign(under)*max(0,abs(under)-margin)
	local arm=self.arm
	arm.x,arm.y,arm.z,arm.vx,arm.vy,arm.vz=0,-.25,.1,0,0,0
	-- Everything else that wants to know if this hand is free asks for a hold.
	local now=ctx.now()
	ctx.localHold={id=row.id,start=now,finish=math.huge,hold=math.huge,haul=true}
	self.live[row]=true
	self.sound:strike(row,"Take")
	return true
end

-- What it does back ------------------------------------------------------------------
local function knock(self,pitch,yaw,roll,shake,seconds)
	local ctx=self.ctx
	local eye=ctx.eye
	if ctx.settings.reduced or not eye then return end
	eye:kick(pitch,yaw,roll)
	if shake then eye:shake(shake,seconds) end
end

local function strike(self,row,name)
	local kind=STRIKE[name]
	if name=="notch" and row.kind=="Dial" then kind="Detent" elseif name=="done" and row.kind=="Trace" then kind="Seat" end
	if kind then self.sound:strike(row,kind,if name=="done" and row.kind=="Slide" then .45+.6*row.hurry else 1) end
end

local function react(self,row,name)
	local arm=self.arm
	if name=="done" then
		if self.doneAt then return end
		self.doneAt=self.clock
	end
	-- Nobody is told off for going too fast in there.
	if name=="knock" and row.swift then return end
	strike(self,row,name)
	if self.ctx.settings.reduced or row.id=="BayGate" then return end
	if name=="catch" then
		-- The hand is carried over it, and set down.
		arm.vz-=1.1
		arm.vy+=.5
	elseif name=="yank" then
		arm.vz+=7.5
		arm.vx+=1.6
		arm.vy+=1.1
		knock(self,.046,-.014,.034,.45,.28)
	elseif name=="done" then
		if row.kind=="Slide" then
			local hard=.25+.75*row.hurry
			arm.vz-=3*hard
			knock(self,-.018*hard,0,.008*hard)
		else arm.vz-=.8 end
	elseif name=="knock" then
		-- Every lap of it, for as long as they are in a hurry. It is felt in the arm. The eye
		-- is looking for something else and is left alone.
		arm.vy+=1.1
	elseif name=="ratchet" then
		arm.vy-=1.8
		knock(self,-.012,0,.010,.35,.35)
	elseif name=="notch" and row.kind=="Trace" then arm.vz-=.45 end
end

-- The work ---------------------------------------------------------------------------
-- What the thing on the screen is doing, from what the hand here has made of it.
local function follow(self,row,dt)
	local state=row.state
	row.hurry,row.pace=state.hurry,state.speed
	if row.kind=="Wheel" then
		row.at=max(row.at,state.at)
		row.turn=row.base+state.turn
		row.rate=state.rate
	else
		local was=row.turn
		local to=if row.kind=="Dial" then row.base+state.pos else state.at
		if row.onward and to<was-1e-6 and not row.pitch and was-to<.6 and not row.handle:GetAttribute("Lean") then
			-- It was put back, by something that is not a hand. That is quick, and seen.
			to=was+(to-was)*(1-exp(-dt*14))
		end
		row.turn=to
		row.at=if row.kind=="Dial" then state.at else to
		row.rate=if dt>0 then abs(to-was)/dt else 0
		if row.kind=="Trace" then row.rate*=row.long end
	end
	row.amount=row.turn
end

-- The other end is behind by the post and that is as it should be. If it has got further
-- than this one ever was, this one catches up. If this one ran off before the other had
-- heard of the hand, it goes on at a bit less than its pace until the two are one.
local function agree(self,row,dt,before)
	local state,at,clock=row.state,row.told,self.clock
	local here=if row.kind=="Dial" then state.pos else state.at
	note(self.first,here,clock)
	if not self.confirmed or at==nil or state.stroke or state.detents or state.done then return end
	-- It is over its catch there. Then it is here.
	if state.catch and at>state.catch+.01 then state.catch,state.caught,state.wait=nil,nil,nil end
	local gap=at-state.at
	local e=miss(self.first,here+(if state.wrap then (gap+.5)%1-.5 else gap))
	if abs(e)<.002 then return end
	local by
	if row.onward and e<0 and (clock-(row.back or -9)<.6 or row.handle:GetAttribute("Lean")) then
		if abs(e)>.6 then self.path.put(state,at) clear(self.first,state.at) return end
		by=e*(1-exp(-dt*9))
	else
		local moved=here-before
		by=e*(1-exp(-dt*3))
		if e*moved<=0 then by=clamp(by,-.6*abs(moved),.6*abs(moved)) end
	end
	self.path.ease(state,by)
	shift(self.first,by)
end

-- Feet let go of things, and keys do not. Whoever comes to it goes on until they are there,
-- and then leans on it. Anybody else is held by the hand they have on it: not at all for
-- as long as it takes to lift the key that brought them, and after that a quarter of a step
-- at a time, until they have really gone.
local function stays(self,row)
	local ctx,clock=self.ctx,self.clock
	local body=ctx.player.Character
	local hum=body and body:FindFirstChildOfClass("Humanoid")
	local root=body and body.FindFirstChild and body:FindFirstChild("HumanoidRootPart")
	local way=hum and hum.MoveDirection or Vector3.zero
	-- On a pad the key that hurries is the stick they walk with, and nobody presses that dead
	-- straight. While it is down only all of the way over is a step.
	if self.hurrying and way.Magnitude<TILT and ctx.mode and ctx.mode()=="Gamepad" then
		way=Vector3.zero
		if ctx.player.Move then ctx.player:Move(way,false) end
	end
	local at=root and root.Position
	local to=if at then (row.handle.CFrame.Position-at)*FLAT else nil
	if to then
		-- A gate that comes across puts whoever is in its way beside it, a stud and a half in
		-- one go, and the server takes the grip along: see push in HallGates. That was the
		-- gate and not their feet, so the hand stays on here as well.
		local was=self.bodyAt
		self.bodyAt=at
		local jump=if was then (at-was)*FLAT else Vector3.zero
		if jump.Magnitude>.7 and jump.Magnitude<2.5 and (way.Magnitude<=.1 or to.Magnitude>.01 and way:Dot(to.Unit)>.25) then
			if self.stand then self.stand+=jump end
			self.nearest=nil
		end
		self.nearest=min(self.nearest or to.Magnitude,to.Magnitude)
		if to.Magnitude>self.nearest+AWAY then return false end
		self.stand=self.stand or at
		if ((at-self.stand)*FLAT).Magnitude>ctx.rules.Hands.Step*.95 then return false end
	end
	if way.Magnitude<=.1 then
		self.planted=true
		-- They have not come to a stop yet.
		if clock-self.since<SLID then self.stand=at end
		return true
	end
	if self.doneAt then return false end
	local function go(pace) if ctx.player.Move then ctx.player:Move(way*pace,false) end end
	-- One press has done it, or as good as. They may be on their way to the next thing, and
	-- the third of a second that this takes is not lost by that.
	if self.tapped or row.swift and not row.state.lap and row.state.fast*BRIEF>1 and clock-self.since<=BRIEF then
		self.stand=at
		go(0)
		return true
	end
	if to and (to.Magnitude<.3 or way:Dot(to.Unit)>.25) then
		self.stand=at
		if self.planted or to.Magnitude<ARM or clock-self.since>.5 then go(0) end
		return true
	end
	if not self.planted and clock-self.since<=ARRIVE then self.stand=at go(0) return true end
	self.planted=true
	go(DRAG)
	return true
end

local function work(self,row,dt)
	local ctx,clock,state=self.ctx,self.clock,row.state
	local handle,hold,slot=row.handle,ctx.me.hold,ctx.me.slot
	local mate=handle:GetAttribute("Mate")
	local paused=handle:GetAttribute("PausedAt")
	if paused then
		-- Reconcile even a predicted last notch. Keep sending heartbeats while frozen.
		self.doneAt,state.done=nil,false
		self.path.put(state,paused)
		-- Nothing moves, so nothing may sound or be felt as if it did.
		state.speed=0
		clear(self.first,paused)
	end
	told(self,row)
	if hold and hold.id==row.id or row.held==slot or mate==slot then self.confirmed,self.missing=true,nil
	elseif state.done then self.missing=nil
	elseif self.confirmed then
		-- Right after another grip, what is heard of can still be that one, and its end.
		self.missing=self.missing or (if self.clean then clock else max(clock,self.since+.4+3*ping(ctx)))
		if handle:GetAttribute("Occupied") and row.told and row.told>=1 and state.ends then
			-- It is home there. A hair more, and it is home here.
			self.path.put(state,1-1e-6)
		elseif clock-self.missing>(if self.clean then .05 else .15) then let(self) return end
	else
		-- Asked once more, in case they were too far off for the other end the first time.
		-- Counted in frames that were drawn. While the machine stands still for a second no
		-- answer can come in either, and that is no reason to open a hand.
		self.waited=(self.waited or 0)+min(dt,.1)
		local late=self.waited-2*ping(ctx)
		-- Or somebody else has just done it, or it is shut, and nobody is wanted there any more.
		if late>GIVE or late>.1 and handle:GetAttribute("Occupied") then let(self) return end
		if late>ASK and not self.again then
			self.again=true
			ctx.send("Take",row.id,if self.hurrying then "1" else "0")
		end
	end
	if not stays(self,row) or self.doneAt and clock-self.doneAt>(if row.swift then SNAP else HOME) then let(self) return end
	if self.rushAt and clock>=self.rushAt then self:hurry(true) end
	if clock>=self.beatAt then say(self,row.id) end
	if paused then
		follow(self,row,0)
		draw(self,row)
		return
	end
	self.hands=if row.held~=0 and row.held~=slot or mate and mate~=slot then 2 else 1
	if state.gain or row.kind=="Trace" then
		state.gain=handle:GetAttribute("Gain") or state.gain
		-- It has gone lighter under their hands, or it is as heavy as it was.
		state.slow,state.fast=handle:GetAttribute("Slow") or state.slow,handle:GetAttribute("Fast") or state.fast
	end
	if row.kind=="Dial" then
		state.found=handle:GetAttribute("Found")
		-- How loud it is is somebody else's business.
		state.level=row.level or state.level
	end
	-- Something is pushing it the other way, and it is this hand that it is pushing.
	local lean=self.confirmed and not state.done and handle:GetAttribute("Lean")
	if lean then
		self.path.ease(state,lean*dt)
		shift(self.first,lean*dt)
	end
	-- Nobody has answered for a good while. It waits, with the hand on it.
	if not self.confirmed and clock-self.since>TRUST+2*ping(ctx) then
		row.pace,row.rate=0,0
		draw(self,row)
		return
	end
	local before=if row.kind=="Dial" then state.pos else state.at
	local turned=state.turn
	local _,events=self.path.step(state,true,dt,self.hands,self.hurrying)
	agree(self,row,dt,before)
	self.gone+=abs((if row.kind=="Dial" then state.pos else state.at)-before)
	if turned and state.at==before then self.gone+=state.turn-turned end
	follow(self,row,dt)
	draw(self,row)
	for _,name in events do
		react(self,row,name)
		if self.held~=row then return end
	end
end

-- The face ---------------------------------------------------------------------------
-- As far as a neck goes, and the last of it is stiff. from and to are off the middle.
local function neck(from,to,low,high)
	local d=to-from
	local left=if d>0 then high-from else from-low
	return clamp(from+d*clamp(left/SOFT,0,1),min(from,low),max(from,high))
end

-- The finger that pressed the word has nothing to do but look round, and there is no
-- other on that side of the glass.
local function swept(self)
	local finger=self.finger
	if not finger then return 0,0 end
	if finger.UserInputState==Enum.UserInputState.End or finger.UserInputState==Enum.UserInputState.Cancel then self.finger=nil return 0,0 end
	local x,y=finger.Position.X-self.fx,finger.Position.Y-self.fy
	if not self.rolled and x*x+y*y<ROLL*ROLL then return 0,0 end
	self.fx,self.fy=finger.Position.X,finger.Position.Y
	if not self.rolled then self.rolled=true return 0,0 end
	return -x*SWEEP.X,-y*SWEEP.Y
end

local function face(self,dt)
	local row,clock,ctx=self.held,self.clock,self.ctx
	self.leaning=nil
	-- Keep the bay in view. The hand crosses the bars under a free eye.
	if row and row.id=="BayGate" then
		self.out=V()
		-- But the finger that is on the word is not on open glass, so that is seen to here.
		local x,y=swept(self)
		local camera=workspace.CurrentCamera
		if camera and (x~=0 or y~=0) then
			local yaw,pitch=heading(camera.CFrame.LookVector)
			camera.CFrame=C(camera.CFrame.Position)*A(0,yaw+x,0)*A(clamp(pitch+y,-1.35,1.35),0,0)
			camera.Focus=camera.CFrame*C(0,0,-2)
		end
		return
	end
	local since=(clock-self.outAt)/(if self.flung then FLING else LET+BACK*max(0,self.out.Magnitude-NECK))
	if not row and since>=1 then return end
	local camera=workspace.CurrentCamera
	if not camera then return end
	if not row then
		if self.out.Magnitude<1e-4 then return end
		if not ready(ctx) then self.outAt=-9 return end
		-- Only the place comes back. The heading is already yours.
		self.leaning=self.out*(1-smooth(since))
		camera.CFrame+=self.leaning
		-- The body faces along the line from the eye to this. Left where it was, half
		-- a stud in front of a head that has not leant, it is behind the eye for a
		-- moment, and whoever is holding the drawer spins round on the spot.
		camera.Focus=camera.CFrame*C(0,0,-2)
		return
	end
	local here=camera.CFrame
	local eye=here.Position
	local t=clock-self.since
	local take=if row.swift then DASH else IN
	local k=smooth(t/take)
	-- In to it, and no nearer than an arm needs. What comes out at them they give way to.
	local to=(if self.peek then row.point+self.peek else self.start)-eye
	local far=to.Magnitude
	if far<.05 and not self.mirror then return end
	local wheel=row.crank and not (row.swift and row.kind=="Slide")
	local aside=if wheel then row.centre-eye elseif row.seat then to else row.point-eye
	local keep=if row.seat then SEAT elseif wheel then KEEP.Wheel+EDGE*(1-abs(row.home:VectorToWorldSpace(row.axis):Dot(aside.Unit))) else KEEP[row.kind]
	local want=clamp(if self.peek or self.mirror then far else aside.Magnitude-keep,0,LEAN)
	if far<.05 then
		self.room=0
	elseif clock>=self.nextRay then
		self.nextRay=clock+.05
		local hit=workspace:Spherecast(eye,.34,to/far*(LEAN+.2),self.rays)
		self.room=if hit then clamp(hit.Distance-.12,0,LEAN) else LEAN
	end
	want=min(want,self.room)
	-- A wall is met at once. Anything else is leant into.
	self.lean=if self.lean>self.room then self.room else self.lean+(want-self.lean)*(1-exp(-dt*(if t<take then 40 else 7)))
	local off=to/math.max(far,.05)*(self.lean*k)
	-- The foot comes down half way.
	if not ctx.settings.reduced and t<take then off-=Vector3.yAxis*(.06*sin(pi*t/take)*clamp(self.lean-NECK,0,1)) end
	off+=self.stood*(1-k)
	self.out,self.leaning=off,off
	-- Where the player has turned it to, and the share of the lean that is left.
	local yaw,pitch=heading(here.LookVector)
	local x,y=swept(self)
	yaw+=x+self.overYaw*(k-self.leant)
	pitch+=y+self.overPitch*(k-self.leant)
	self.leant=k
	local a,b=wrap(self.yaw-self.frontYaw),wrap(yaw-self.frontYaw)
	-- The short way, however long the frame was.
	b=a+wrap(b-a)
	yaw=self.frontYaw+neck(a,b,-row.aside,row.aside)
	-- Level is always allowed, whatever they are bending over.
	pitch=neck(self.pitch,pitch,min(self.frontPitch-UPDOWN,-LEVEL),max(self.frontPitch+UPDOWN,LEVEL))
	self.yaw,self.pitch=yaw,pitch
	local frame=C(eye+off)*A(0,yaw,0)*A(pitch,0,0)
	camera.CFrame=frame
	camera.Focus=frame*C(0,0,-2)
end

function View:early(dt)
	dt=clamp(dt,0,.25)
	self.clock+=dt
	self.ahead=true
	local ctx=self.ctx
	local row=self.held
	local s=ctx.state
	if row and (not ready(ctx) or not row.handle.Parent or row.mover and not row.mover.Parent
		or ctx.me.session~=self.heldSession or s.epoch~=self.heldEpoch) then
		let(self,"cut")
	end
	if s and ctx.me then
		if self.epoch~=s.epoch or self.session~=ctx.me.session then
			self.epoch,self.session=s.epoch,ctx.me.session
			self.tail=nil
			self.dropAt,self.outAt=-9,-9
			self.nextSurvey=0
			for _,r in self.rows do r.wait=0 r.fresh=true self.live[r]=true end
		end
	end
	local tail=self.tail
	if tail then
		local h=tail.row.handle
		if not h.Parent or h:GetAttribute("Occupied") or h:GetAttribute("Kind")~="Haul" then self.tail=nil
		elseif self.clock>=tail.untilAt or not ready(ctx) then finish(self)
		elseif self.clock>=self.beatAt then say(self,tail.row.id) end
	end
	if self.held then work(self,self.held,dt) end
	face(self,dt)
end

-- What everybody sees -----------------------------------------------------------------
-- Somebody else's hands, or the server's last word on something just put down.
local function drift(self,row,dt)
	if row.mine then return true end
	local clock=self.clock
	if row.fresh then
		row.fresh,row.state=nil,nil
		row.spin,row.pace,row.rate,row.hurry=0,0,0,0
		if row.kind=="Wheel" then row.at=row.told or 0 elseif row.told then row.at,row.turn=row.told,row.told end
	end
	local state=row.state
	if state then
		-- My own hand has just come off it. A dial falls into its place, a wheel runs down.
		self.path.step(state,nil,dt)
		follow(self,row,dt)
		draw(self,row)
		local slot=self.ctx.me and self.ctx.me.slot
		if clock<row.wait and (row.held==0 or row.held==slot) or not self.path.still(state) and not state.done and clock<row.wait+1 then return true end
		row.state=nil
		row.spin=if row.kind=="Wheel" then state.rate else 0
		if row.kind=="Dial" then row.at=state.at end
	end
	local loud=row.hush~=nil and clock<row.hush
	row.hurry+=((if loud then 1 else 0)-row.hurry)*(1-exp(-dt*12))
	if row.kind=="Wheel" then
		row.spin+=(row.spinning-row.spin)*(1-exp(-dt*6))
		if row.spinning==0 and abs(row.spin)<.012 then row.spin=0 end
		row.turn+=row.spin*dt
		row.amount=row.turn
		row.at=row.told or row.at
		row.rate,row.pace=abs(row.spin),abs(row.spin)
		draw(self,row)
		return row.spin~=0 or row.spinning~=0
	end
	if row.told==nil then return false end
	local gap=short(self,row)
	-- Word comes ten times a second. Go evenly from one to the next: an
	-- arm that eases into every one of them is a machine.
	if row.told~=row.heading then row.heading,row.bound=row.told,abs(gap)/POST end
	local go=clamp(gap,-row.bound*dt,row.bound*dt)
	row.at+=go
	row.turn+=go
	if row.wrap then row.at%=1 end
	row.amount=row.turn
	local left=abs(gap-go)
	row.rate=if dt>0 then abs(go)/dt*(row.long or 1) else 0
	row.pace+=(row.rate-row.pace)*(1-exp(-dt*8))
	draw(self,row)
	if left>=2e-4 or row.pace>.004 or row.held~=0 then return true end
	row.pace,row.rate=0,0
	return false
end

local function hide(self)
	if not self.batch.model.Parent then return end
	self.batch.model.Parent=nil
	self.rig:show(self.batch,1,C(),nil,nil,1)
	table.clear(self.batch.parts)
	table.clear(self.batch.frames)
end

-- The palm on a thing. Which way the hand lies is up to the elbow, and where the
-- elbow is depends on the hand. They have settled it after two goes. trunk is where the
-- shoulders are: they stay with the work when the head turns.
function View:lie(row,trunk,wrist,sway,raise)
	local on=Pose.grasp(row,row.frame,row.amount,wrist)
	local elbow,hand=trunk*ELBOW,on
	for _=1,2 do
		hand=Leather.palm(Pose.lay(row,on,elbow),row.shape)
		elbow=Leather.elbow(trunk,hand,1,sway,raise)
	end
	return hand
end

local WEIGHT={Far=0,Near=.012,Lip=.026,Under=.048,In=.078}
local function hands(self,dt)
	local row,clock,ctx=self.held,self.clock,self.ctx
	if not row and not self.last then
		hide(self)
		return
	end
	local camera=workspace.CurrentCamera
	local calm=ctx.settings.reduced
	local drop=clock-self.dropAt
	if not camera or not row and (drop>FALL or not ready(ctx)) then
		self.last=nil
		hide(self)
		return
	end
	local eye=camera.CFrame
	local trunk=eye
	local arm=self.arm
	-- Letting a fuse down, the elbow is up and out of the way of it.
	local raise=(self.raise or 0)+((if row and row.kind=="Trace" then OUT else 0)-(self.raise or 0))*(1-exp(-dt*10))
	self.raise=raise
	local hand,shape
	if row then
		local middle=if row.crank then row.centre else row.point
		local toward=middle-eye.Position
		if toward.Magnitude>.05 and abs(toward.Unit.Y)<.99 then trunk=CFrame.lookAt(eye.Position,middle) end
		-- The shoulder goes where the hand has gone, a little after it.
		local moved=trunk:VectorToObjectSpace(row.point-self.reached)
		if calm then arm.x,arm.y,arm.z,arm.vx,arm.vy,arm.vz=0,0,0,0,0,0
		else Pose.spring(arm,clamp(moved.X*.25,-.4,.4),clamp(moved.Y*.22,-.35,.35),clamp(moved.Z*.3,-.4,.6),dt,13,.5) end
		local wrist,loose=0,false
		if row.window then wrist,loose=Pose.regrip(row.grip,row.travel*row.amount,row.window,dt,if row.motion=="Slide" then 11 else nil) end
		hand,shape=self:lie(row,trunk,wrist,V(arm.x,arm.y,arm.z),raise),row.shape
		-- What comes up the chain from whatever is standing at the other end of it. The cage
		-- moves the links, and the fist goes up and down with them.
		if row.id=="WinchChain" and (ctx.chainWeight or self.weight) then
			hand+=V(0,ctx.chainWeight or -self.weight,0)
		end
		self.closing=min(1,self.closing+dt/CLOSE)
		local close=smooth(self.closing)
		if close<1 then hand=(trunk*Pose.empty(close)):Lerp(hand,close) end
		-- Fingers on a small thing hardly open to take it again. A fist does.
		if close<.8 or loose and shape=="Grip" then shape="Reach" end
	else
		hand,shape=eye*self.last:Lerp(Pose.empty(0),smooth(drop/FALL)),"Reach"
	end
	local batch=self.batch
	table.clear(batch.parts)
	table.clear(batch.frames)
	-- Where no arm would reach, it is held out on the same line of sight.
	hand=self.rig:show(batch,1,trunk,hand,shape,1,V(arm.x,arm.y,arm.z),raise)
	if row then self.last=eye:ToObjectSpace(hand) end
	if not batch.model.Parent then batch.model.Parent=workspace end
	if #batch.parts>0 then workspace:BulkMoveTo(batch.parts,batch.frames,Enum.BulkMoveMode.FireCFrameChanged) end
end

function View:step(dt)
	if not self.ahead then self:early(dt) end
	self.ahead=false
	dt=clamp(dt,0,.25)
	local clock=self.clock
	if clock>=self.nextSurvey then survey(self) end
	if clock>=self.nextLook then
		self.nextLook=clock+.05
		-- A shared cabinet can replace its latch between surveys.
		for handle,row in self.rows do
			if self.live[row] then continue end
			if not handle.Parent then forget(self,row) continue end
			told(self,row)
			if row.held~=0 or (if row.kind=="Wheel" then row.spinning~=0 else abs(short(self,row))>2e-4)
				or row.riders and row.level~=row.loudness then self.live[row]=true end
		end
	end
	local slot=self.ctx.me and self.ctx.me.slot or 0
	for row in self.live do
		if not row.mine and not row.handle.Parent then forget(self,row) continue end
		if not row.mine then told(self,row) end
		local theirs=row.held~=0 and row.held~=slot
		if theirs then unpack(self,row) end
		if not drift(self,row,dt) and not row.lane then self.live[row]=nil end
		if row.piece then
			if row.mine or theirs then mask(row) house(self,row.piece) else pack(row) end
		end
		self.sound:feed(row)
	end
	hands(self,dt)
	if self.gloves.Parent and #self.gloves:GetChildren()==0 then self.gloves.Parent=nil end
	self.sound:step(dt)
end

-- Everybody hears what everybody's hands did. My own I have already heard.
function View:cue(kind,_pos,detail)
	if kind=="Weight" and self.held then
		local id,sense=detail:match("^(%w+)/(%a+)$")
		if id==self.held.id then self.weight,self.sense=WEIGHT[sense],sense end
		return
	end
	if kind~="Haul" or type(detail)~="string" or not self.ctx.me then return end
	local name,id,slot=string.match(detail,"^(%a+)/(.+)/(%d+)$")
	local row=id and self.ids[id]
	if not row then return end
	if tonumber(slot)==self.ctx.me.slot then
		if self.held==row then
			-- Home there, and only a hair short of it here.
			if name=="done" and not row.state.done then self.path.put(row.state,1-1e-6) end
			return
		elseif self.clock-self.dropAt<1 then return end
	end
	self.live[row]=true
	if name=="scrape" then row.hush=self.clock+.42 return end
	strike(self,row,name)
end

-- For the arm of somebody else's suit. With my own hand on the same thing theirs is
-- beside it, and mine stays as it lies.
local BESIDE=.40
function View:reach(id,eye)
	local row=self.ids[id]
	if not row or not row.frame then return nil end
	local mine=row.mine
	if mine then row=setmetatable({mine=false,rel=row.rel},{__index=row}) end
	Pose.face(row,eye.Position)
	local wrist=if row.window then row.window*sin(row.travel*row.amount/row.window) else 0
	local palm=Leather.palm(Pose.lay(row,Pose.grasp(row,row.frame,row.amount,wrist),eye*ELBOW),row.shape)
	if mine then palm+=palm.XVector*(if (eye.Position-palm.Position):Dot(palm.XVector)<0 then -BESIDE else BESIDE) end
	return palm,"Grip",row.handle
end

function View:destroy()
	if self.held then let(self,"cut") end
	finish(self)
	if self.rig then
		hide(self)
		self.rig:destroy()
		self.rig=nil
	end
	self.batch.model:Destroy()
	for _,row in self.rows do pack(row) end
	self.gloves:Destroy()
	self.sound:destroy()
	table.clear(self.live)
	table.clear(self.rows)
	table.clear(self.ids)
	table.clear(self.far)
end
return View
