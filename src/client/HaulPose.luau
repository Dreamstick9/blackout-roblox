--!nonstrict
-- Where a hand goes and what goes with it. Frames and angles in, the same out.
-- Nothing here keeps time, asks the server anything or draws.
--
-- A thing that moves is a Model that says how. NightShellKit writes these:
--   Motion   "Slide", "Spin" or "Trace"
--   Home     its pivot at rest. Everything below is measured in that frame
--   Axis     the way it goes, or turns round. Across is a channel's other way
--   Travel   studs or radians from one end to the other
--   Handle   where its server handle stands, when a piece has more than one
--   Pitch    studs after which a chain looks the same again, so it never has
--            to go anywhere. The handle's Length is how much is hauled in all
-- and it has an Attachment called Hand on the metal, X along the grip.
-- The five old drawers and the handwheels came before that and are known by
-- their parts: a Tray with a Pull, a Dial with a Grip. A fuse is whatever is in
-- the hand, and the marker under its socket is where it ends.
local Pose={}
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local pi,tau=math.pi,math.pi*2
local abs,max,clamp,exp,cos,atan2,sqrt=math.abs,math.max,math.clamp,math.exp,math.cos,math.atan2,math.sqrt
local up=Vector3.yAxis
-- What a piece goes down for each stud of its channel. Higher than that nobody would lift it.
local DROP=.5
local flat=V(1,0,1)

local function smooth(t) t=clamp(t,0,1) return t*t*(3-2*t) end
Pose.smooth=smooth
-- The short way round.
local function wrap(a) return (a+pi)%tau-pi end
Pose.wrap=wrap

-- What it is ---------------------------------------------------------------------
function Pose.kind(handle)
	local solver=handle:GetAttribute("Solver")
	if solver=="Spin" then return if handle:GetAttribute("Dial")==true then "Dial" else "Wheel" end
	return if solver=="Slide" or solver=="Trace" then solver else nil
end

local function pivot(m)
	if m:IsA("BasePart") then return m.CFrame end
	local core=m.PrimaryPart
	return if core then core.CFrame else m:GetPivot()
end

-- The nearest moving child to this handle. A cabinet has two doors, a latch
-- and four wheels, and only one of them is under the hand.
local function moving(root,handle)
	local found,range
	local function try(m)
		if not m:GetAttribute("Motion") then return end
		local at=m:GetAttribute("Handle")
		local d=if at then (at.Position-handle.CFrame.Position).Magnitude else 40
		if not range or d<range then found,range=m,d end
	end
	try(root)
	for _,m in root:GetDescendants() do try(m) end
	return found,range or 99
end

local names={Slide={"Tray","Lid"},Wheel={"Dial","Wheel","Rotor"},Dial={"Knob","Dial","Vane"},Trace={"Fuse","Buckle"}}
local function find(scene,handle,kind)
	local id=handle.Name
	local root=scene:FindFirstChild(id) or scene:FindFirstChild(id,true)
	local best,range=nil,1
	if root then best=moving(root,handle) end
	if best then return best end
	-- All four code wheels sit inside the same cabinet. Only accept
	-- an exact match here, before trying the rest of the building.
	if id:match("^Reagent[1-4]$") then
		local cabinet=scene:FindFirstChild("Reagent")
		if cabinet and cabinet:GetAttribute("Piece") then
			local wheel,d=moving(cabinet,handle)
			if d==0 then return wheel end
		end
	end
	-- Built under a name of its own, and maybe bolted over something older. It
	-- still says where its handle is.
	for _,piece in scene:GetChildren() do
		for _,m in if piece:GetAttribute("Piece") then {piece} else piece:GetChildren() do
			if not m:GetAttribute("Piece") then continue end
			local part,d=moving(m,handle)
			if part and d<range then best,range=part,d end
		end
	end
	root=root or scene:FindFirstChild("Motor"..id)
	if best or not root then return best end
	for _,name in names[kind] do
		local m=root:FindFirstChild(name)
		if m then return m end
	end
	return nil
end

-- A palm on the metal, and which way the bar under it runs when that is not
-- the way the mark says: a crank is held by a peg, and pegs point at people.
local function palm(mover,handle,now,home)
	if not mover then return handle.CFrame,nil end
	local at,bar
	local mark=mover:FindFirstChild("Hand",true)
	if mark and mark:IsA("Attachment") then
		bar=mark.Parent
		at=bar.CFrame*mark.CFrame
	else
		bar=mover:FindFirstChild("Pull",true)
		if bar then at=bar.CFrame*C(-.262,0,-.031)
		else
			bar=mover:FindFirstChild("Grip",true)
			at=if bar then C(bar.CFrame.Position)*home.Rotation else handle.CFrame
		end
	end
	-- As it stands at rest, however far out it was found.
	local along,tall=nil,false
	if bar and bar:IsA("Part") then
		if bar.Shape==Enum.PartType.Cylinder then
			along=now:VectorToObjectSpace(bar.CFrame.RightVector)
			tall=bar.Size.X>2.2*bar.Size.Y and abs(bar.CFrame.RightVector.Y)>.8
		elseif bar.Size.Y>3*max(bar.Size.X,bar.Size.Z) then along,tall=now:VectorToObjectSpace(bar.CFrame.UpVector),true end
	end
	return home*now:ToObjectSpace(at),along,tall
end

-- Turn the hand to whoever is standing there: wrist toward them, back of the
-- hand up. On a peg the wrist comes in from their right and a little below.
function Pose.face(row,from)
	-- This one lies in the hand already, and goes in as it lies.
	if row.seat and not row.mug then return end
	local at=row.home*row.rel
	local out=(from-at.Position)*flat
	if out.Magnitude<.05 then return end
	out=out.Unit
	local right=up:Cross(out)
	if row.hold=="Rope" then
		-- Something that hangs. A fist closes round it thumb uppermost, with the
		-- back of the hand to the right.
		local a=row.home:VectorToWorldSpace(row.along)
		if a.Y>0 then a=-a end
		local wrist=out+right*.3
		wrist=(wrist-a*a:Dot(wrist)).Unit
		row.rel=row.home:ToObjectSpace(CFrame.fromMatrix(at.Position,a,wrist:Cross(a),wrist))
		return
	end
	if row.hold=="Peg" then
		local a=row.home:VectorToWorldSpace(row.along)
		local wrist=right*.9-up*.4+out*.35
		wrist-=a*a:Dot(wrist)
		if wrist.Magnitude<.1 then return end
		wrist=wrist.Unit
		local back=wrist:Cross(a)
		if back.Y<0 then a,back=-a,-back end
		row.rel=row.home:ToObjectSpace(CFrame.fromMatrix(at.Position,a,back,wrist))
		return
	end
	if at.ZVector:Dot(out+right*.4-up*.2)<0 then
		row.rel*=A(0,pi,0)
		at=row.home*row.rel
	end
	if at.YVector.Y<-.3 then row.rel*=A(0,0,pi) end
end

-- Small things that go along with a dial: the needle over a scale, the other
-- knob on the same set, and the number behind a thumbwheel.
local function riders(kind,mover)
	local root=kind=="Dial" and mover and mover.Parent
	if not root then return nil end
	local n=string.match(mover.Name,"%d$")
	local window=n and root:FindFirstChild("Window"..n)
	local reel=window and window:FindFirstChild("Reel",true)
	local needle,volume=root:FindFirstChild("Needle"),root:FindFirstChild("Volume")
	if needle and not needle:GetAttribute("Motion") then needle=nil end
	if volume and (volume==mover or not volume:GetAttribute("Motion")) then volume=nil end
	return if reel or needle or volume then {reel=reel,needle=needle,volume=volume} else nil
end

-- Everything about an object that does not change while it is worked. nil if
-- it is not a thing to be hauled. mover is nil when the steel has not arrived:
-- the hand still works, on the handle itself.
function Pose.bind(world,handle,rules)
	local kind=Pose.kind(handle)
	local scene=kind and world:FindFirstChild("Scenery")
	if not scene then return nil end
	local bay=handle:GetAttribute("BayGate")
	local mover=if bay then scene:FindFirstChild("BayLeaf") else find(scene,handle,kind)
	local function mark(name) return mover and mover:GetAttribute(name) end
	local motion=mark("Motion") or (if kind=="Slide" then "Slide" elseif kind=="Trace" then "Trace" else "Spin")
	local now=if mover then pivot(mover) else handle.CFrame
	local home=mark("Home") or mover and handle:GetAttribute("Closed") or now
	local axis=mark("Axis") or (if bay then -Vector3.xAxis elseif motion=="Slide" then V(0,0,-1) elseif motion=="Trace" then Vector3.xAxis else Vector3.zAxis)
	local across=mark("Across") or Vector3.yAxis
	local pitch=mark("Pitch")
	local travel=if pitch then handle:GetAttribute("Length") or 4.8 else mark("Travel") or handle:GetAttribute("Travel")
	if kind=="Wheel" then travel=tau
	elseif not travel then travel=if motion=="Slide" then 1.08 elseif motion=="Spin" then (if handle:GetAttribute("Wrap") then tau else 1.7*pi) else 1 end
	local rel,along,tall
	local markers=world:FindFirstChild("Markers")
	local seat=kind=="Trace" and not mover and markers and markers:FindFirstChild(handle.Name)
	local mug=seat and string.match(handle:GetAttribute("Key") or "","^Glass%d*$")~=nil
	if kind=="Trace" and not mover then
		local ends=Pose.seat(rules,handle)
		if seat then
			-- From just over the jaws and down between them. It stops exactly where
			-- Cargo is about to put the real one.
			axis,across=-Vector3.yAxis,Vector3.xAxis
			home=seat.CFrame*C(-axis*ends.X*DROP-across*ends.Y)
			-- A glass has a handle down its side, like a mug. A fuse is held as it is when
			-- they walk about with it: a palm along the right hand end, over the jaw. It
			-- faces whoever stands in front of it, and what is painted on it can be read.
			rel=if mug then CFrame.fromMatrix(V(-.45,.60,-.02),-Vector3.yAxis,V(-.42,0,.91),V(-.91,0,-.42))
				else A(0,-pi,0)*C(.367,.485,.271)*A(.065,.079,-pi*.5)
		else
			home=handle.CFrame*C(-axis*ends.X*.5)
			rel=C()
		end
	elseif not mover and kind=="Wheel" then rel,along=C(0,-.75,-.2),Vector3.zAxis
	else
		local at
		at,along,tall=palm(mover,handle,now,home)
		rel=home:ToObjectSpace(at)
	end
	local arm=rel.Position-axis*axis:Dot(rel.Position)
	-- A crank is gripped away from its middle and the fist rides round with
	-- it. Anything smaller is turned with the fingers.
	local crank=motion=="Spin" and arm.Magnitude>.3
	-- Longer than an arm and it is taken in hand over hand.
	local stroke=if motion=="Slide" and (pitch or travel>2.4) then 1.3 else nil
	-- How a hand goes onto it. A knob is held by its edges, a wheel the width of a
	-- thumb is rolled with a finger, and everything else gets a fist.
	local hold=if kind=="Trace" then "Load" elseif pitch or tall then "Rope" elseif crank then "Peg"
		elseif kind=="Dial" then (if handle:GetAttribute("Detents") then "Tip" else "Knob") else "Bar"
	if handle.Name=="BayGate" then hold,along="Rope",up end
	if pitch then along=axis end
	if hold=="Peg" and not along then hold="Bar" end
	return {
		id=handle.Name,handle=handle,kind=kind,mover=mover,motion=motion,home=home,axis=axis,across=across,
		-- The middle of the circle a hand on it goes round in.
		centre=home*(axis*axis:Dot(rel.Position)),
		travel=travel,pitch=pitch,rel=rel,along=along,crank=crank,riders=riders(kind,mover),
		mug=mug or nil,hold=hold,shape=if hold=="Knob" or hold=="Load" and not seat then "Pinch" elseif hold=="Tip" then "Point" elseif seat and not mug then "Reach" else "Grip",drop=if seat then DROP else nil,seat=seat and handle:GetAttribute("Key") or nil,
		-- How far the hand goes either way before it has to be moved. nil if
		-- it never does.
		window=if stroke then stroke*.5 elseif motion~="Spin" or crank then nil
			elseif handle:GetAttribute("Detents") then .55 else .7,
		style=handle:GetAttribute("Style") or (if pitch then "Chain" elseif kind=="Trace" then "Thread" else kind),
	}
end

-- Where it is --------------------------------------------------------------------
-- amount is travels, laps or the reading of a dial. A channel takes x and y.
function Pose.frame(row,amount,x,y)
	if row.motion=="Trace" then return row.home*C(row.axis*x*(row.drop or 1)+row.across*y) end
	if row.motion=="Slide" then
		local far=row.travel*amount
		return row.home*C(row.axis*(if row.pitch then far%row.pitch else far))
	end
	return row.home*CFrame.fromAxisAngle(row.axis,row.travel*amount)
end
function Pose.put(row,frame)
	local m=row.mover
	if not m or not m.Parent then return end
	if m:IsA("BasePart") then m.CFrame=frame else m:PivotTo(frame) end
end

local function ride(m,amount)
	local home,axis,far=m:GetAttribute("Home"),m:GetAttribute("Axis"),m:GetAttribute("Travel")*amount
	m:PivotTo(home*(if m:GetAttribute("Motion")=="Slide" then C(axis*far) else CFrame.fromAxisAngle(axis,far)))
end
function Pose.carry(row,at,level)
	local with=row.riders
	if with.needle then ride(with.needle,at) end
	if with.volume then ride(with.volume,level) end
	if with.reel then with.reel.Position=UDim2.fromScale(0,-at*10) end
end

-- The first pull takes the brass. Each fresh grip takes the nearest
-- upright on one of the three sliding panels at the right jamb. Keep
-- that upright until the fingers open, even when the panels overlap.
local bars={-1.124,-.78,-.4,0,.4,.78,1.124}
local function gateGrip(row,amount,wrist)
	local start=clamp(amount-wrist/row.travel,0,1)
	if start<.09 then return Pose.frame(row,amount)*row.rel end
	local best,depth,reach=math.huge,0,0
	for i=0,2 do
		local open=8.23+i*.073
		local travel=open-(1.185+i*2.33)
		local middle=open-travel*start
		for _,bar in bars do
			local gap=abs(middle+bar-7.15)
			if gap<best then
				best,depth,reach=gap,.67+i*.153,open-travel*amount+bar-7.15
			end
		end
	end
	return row.home*C(depth,0,reach)*row.rel
end

-- Where it is held. wrist is the angle the hand itself has turned through, for
-- something turned with the fingers, or how far down a chain it has gone.
function Pose.grasp(row,frame,amount,wrist)
	if row.id=="BayGate" and not (row.mine and row.grip.loose) then
		return gateGrip(row,amount,wrist)
	end
	if row.id=="ClimbLeafL" or row.id=="ClimbLeafR" then
		-- While the fingers are open they can travel between bars. A closed
		-- fist, including the one on another suit, goes on the nearest Grab.
		if not (row.mine and row.grip.loose) then
			local spacing=1.17 -- HELD in ClimbShell
			local bar=clamp(math.round((row.travel*amount-wrist)/spacing),0,2)
			return frame*C(-row.axis*spacing*bar)*row.rel
		end
	end
	if row.window and row.motion=="Slide" then return row.home*C(row.axis*wrist)*row.rel end
	local on=frame*row.rel
	if row.motion=="Spin" then
		if row.hold=="Peg" then
			local angle=row.travel*amount
			-- The knob turns in the fist. What is left over is the wrist.
			return C(on.Position)*(row.home*row.rel).Rotation*A(0,0,.12*(cos(angle)-1))
		end
		if not row.crank then
			local round=row.home*CFrame.fromAxisAngle(row.axis,wrist)*row.rel
			-- A finger end goes all the way with a small wheel. The hand behind it nods.
			return if row.hold=="Tip" then C(round.Position)*(row.home*CFrame.fromAxisAngle(row.axis,wrist*.4)*row.rel).Rotation else round
		end
	end
	return on
end

-- And the hand on that. A forearm comes from its own elbow, so the hand lies over
-- as far as what it is holding lets it, and the wrist does what is left. elbow is
-- a place in the world. Returns the palm for a fist. For fingers it is the place
-- they meet, -Z into it with the wrist hanging down -Y, and GripLeather has the rest.
local LEVEL,TWIST=.87,.24
function Pose.lay(row,on,elbow)
	local hold=row.hold
	if hold=="Load" and row.seat then return on end
	local to=elbow-on.Position
	if to.Magnitude<.05 then return on end
	if hold=="Knob" or hold=="Tip" or hold=="Load" then
		-- Hanging from the fingers, straight down or out to the side.
		local base=row.home*row.rel
		local a=atan2(to:Dot(base.XVector),-to:Dot(base.YVector))
		a=if hold=="Tip" then clamp(a*.5,-.25,.5) else clamp(a*.9,-.35,1.0)
		return on*A(0,0,a)*C(0,0,if hold=="Tip" then 0 else -.05)
	end
	local x,y,z=to:Dot(on.XVector),to:Dot(on.YVector),to:Dot(on.ZVector)
	-- A peg lies across a palm from corner to corner, and a bar does not.
	local most,over=LEVEL,TWIST
	if hold=="Peg" then most,over=1.5,.5 end
	-- Round the bar first, then a little across it.
	local tip=if y*y+z*z<.01 then 0 else clamp(atan2(-y,z)*.9,-most,most)
	local flatly=sqrt(y*y+z*z)
	return on*A(tip,0,0)*A(0,clamp(atan2(x,flatly)*.6,-over,over),0)
end

-- Fingers on a small wheel can only follow it so far. Then they let go, come
-- back and take it again. Returns the angle of the hand, and if it is open. An arm
-- going back up a chain has further to go than a finger, and is not as quick.
function Pose.regrip(hand,angle,window,dt,quick)
	if not hand.base then hand.base,hand.angle,hand.loose=angle,0,false end
	local want=angle-hand.base
	if abs(want)>window then
		local back=math.ceil((abs(want)-window)/(window*1.8))*window*1.8*(if want<0 then -1 else 1)
		hand.base+=back
		want-=back
	end
	local gap=want-hand.angle
	if hand.loose or abs(gap)>.3 then
		hand.angle+=gap*(1-exp(-dt*(quick or 20)))
		hand.loose=abs(want-hand.angle)>.06
	end
	if not hand.loose then hand.angle=want end
	return hand.angle,hand.loose
end

-- The slot ------------------------------------------------------------------------------
-- The far end of a channel.
function Pose.seat(rules,handle)
	local points=rules.channel(handle:GetAttribute("Bend"))
	return points[#points]
end

-- The body --------------------------------------------------------------------------
-- Weight on a spring, in steps small enough that nobody's frame rate matters.
function Pose.spring(s,x,y,z,dt,stiff,loose)
	local n=max(1,math.ceil(dt*120))
	local h=dt/n
	local k,c=stiff*stiff,2*loose*stiff
	for _=1,n do
		s.vx+=((x-s.x)*k-s.vx*c)*h
		s.vy+=((y-s.y)*k-s.vy*c)*h
		s.vz+=((z-s.z)*k-s.vz*c)*h
		s.x+=s.vx*h
		s.y+=s.vy*h
		s.z+=s.vz*h
	end
end
function Pose.rest() return {x=0,y=0,z=0,vx=0,vy=0,vz=0} end

-- A hand that has nothing yet, low on the right.
function Pose.empty(raise)
	return C(.63,-1.46+raise*.62,-1.60)*A(.267,.473,-.476)
end
return Pose
