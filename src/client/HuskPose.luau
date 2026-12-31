--!nonstrict
-- Joint solver for the creature. Forward kinematics down the trunk, closed
-- two-bone solutions for neck, limbs and fingers. No state, no world access.
-- Every joint in HuskSkeleton is written as a world CFrame into one table.
local Skeleton=require(script.Parent.HuskSkeleton)
local Pose={}
local V,C,R=Vector3.new,CFrame.new,CFrame.Angles
local X,Y,Z,O=Vector3.xAxis,Vector3.yAxis,Vector3.zAxis,Vector3.zero
local acos,atan2,sqrt,clamp,sin,cos=math.acos,math.atan2,math.sqrt,math.clamp,math.sin,math.cos
local index=Skeleton.index
local function at(name) return index[name].at end

-- Local +X follows the hint and local +Y the bone.
local function basis(along,hint)
	local side=hint-along*hint:Dot(along)
	if side.Magnitude<.0001 then
		local spare=if math.abs(along.X)<.8 then X else Z
		side=spare-along*spare:Dot(along)
	end
	side=side.Unit
	return CFrame.fromMatrix(O,side,along,side:Cross(along))
end

local trunk={
	{"Spine1","Hips"},{"Spine2","Spine1"},{"Chest","Spine2"},
}
for _,row in trunk do row.step=at(row[1])-at(row[2]) end
local neck1=at("Neck1")-at("Chest")
local crane1,crane2=at("Neck2")-at("Neck1"),at("Head")-at("Neck2")
local neckBind1=basis(crane1.Unit,X):Inverse()
local neckBind2=basis(crane2.Unit,X):Inverse()
local CRANE1,CRANE2=crane1.Magnitude,crane2.Magnitude
local jawAt=at("Jaw")-at("Head")
Pose.Neck=CRANE1+CRANE2
Pose.Thigh=Skeleton.length("ShinR")
Pose.Shin=Skeleton.length("FootR")
Pose.Upper=Skeleton.length("ForeArmR")
Pose.Fore=Skeleton.length("HandR")
Pose.Reach=Pose.Upper+Pose.Fore
Pose.Leg=Pose.Thigh+Pose.Shin
-- Where the skull is read from. Offsets from the Head joint.
Pose.Face=V(0,.16,-.64)
Pose.Mouth=V(0,-.30,-.55)
Pose.Brow=V(0,.44,-.58)
Pose.Ear=V(.42,.21,.01)

-- A palm frame is authored flat: fingers along -Z, back of the hand up.
-- The skeleton binds the hand hanging, so convert between them once.
-- Middle joint to nail, and how far that already bends toward the palm.
-- The sculpture has no joint there. One nail on the left is missing.
local claws={.357,.593,.692,.611,.472}
local hooks={.20,.34,.29,.40,.45}
local arms,legs={},{}
for _,side in {-1,1} do
	local id=if side==1 then "R" else "L"
	local hand=at("Hand"..id)
	local fingers=(at("Finger3A"..id)-hand)
	fingers=(fingers-Z*fingers.Z).Unit
	local back=(Z*side):Cross(fingers).Unit
	local palm=CFrame.fromMatrix(O,fingers:Cross(back),back,-fingers)
	local inverse=palm:Inverse()
	local row={side=side,
		names={clavicle="Clavicle"..id,upper="UpperArm"..id,fore="ForeArm"..id,hand="Hand"..id},
		root=at("Clavicle"..id)-at("Chest"),
		socket=at("UpperArm"..id)-at("Clavicle"..id),
		foreAxis=(hand-at("ForeArm"..id)).Unit,
		upperBind=basis((at("ForeArm"..id)-at("UpperArm"..id)).Unit,Z):Inverse(),
		foreBind=basis((hand-at("ForeArm"..id)).Unit,Z):Inverse(),
		palm=inverse,digits={},
	}
	for j=1,5 do
		local a,b=at("Finger"..j.."A"..id),at("Finger"..j.."B"..id)
		local v=inverse*(b-a)
		local yaw=atan2(-v.X,-v.Z)
		local pitch=atan2(v.Y,sqrt(v.X*v.X+v.Z*v.Z))
		local length=v.Magnitude
		local tip=if side==-1 and j==4 then .369 else claws[j]
		row.digits[j]={a="Finger"..j.."A"..id,b="Finger"..j.."B"..id,
			at=inverse*(a-hand),yaw=yaw,near=length,far=tip,hook=hooks[j],
			bind=(R(0,yaw,0)*R(pitch,0,0)):Inverse()*inverse,
			reach=palm*(R(0,yaw,0)*R(pitch-hooks[j],0,0)*V(0,0,-tip))}
	end
	arms[side]=row
	local foot,toe=at("Foot"..id),at("Toe"..id)
	legs[side]={side=side,
		names={thigh="Thigh"..id,shin="Shin"..id,foot="Foot"..id,toe="Toe"..id},
		socket=at("Thigh"..id)-at("Hips"),
		ball=toe-foot,floor=toe.Y,
		thighBind=basis((at("Shin"..id)-at("Thigh"..id)).Unit,-Z):Inverse(),
		shinBind=basis((foot-at("Shin"..id)).Unit,-Z):Inverse(),
	}
end
Pose.arms,Pose.legs=arms,legs
Pose.Ball=legs[1].floor

-- Bend toward the pole. Lengths never stretch: an unreachable goal is
-- answered with a straight limb, which the tests treat as a failure.
local function chain(a,b,first,second,pole)
	local delta=b-a
	local span=delta.Magnitude
	local axis=if span>.001 then delta/span else -Y
	local gap=clamp(span,math.abs(first-second)+.01,first+second-.002)
	local along=(first*first-second*second+gap*gap)/(2*gap)
	local out=pole-axis*pole:Dot(axis)
	if out.Magnitude<.001 then
		local spare=if math.abs(axis.Y)<.8 then Y else Z
		out=spare-axis*spare:Dot(axis)
	end
	return a+axis*along+out.Unit*sqrt(math.max(0,first*first-along*along)),a+axis*gap
end
Pose.chain=chain

-- The skull is placed in the room and the neck is made to follow. That is
-- what holds the head still over a body that is not.
local function crane(out,chest,want,turn)
	local seat=chest*neck1
	local reach=want-seat
	local span=reach.Magnitude
	if span>CRANE1+CRANE2-.012 then want=seat+reach*((CRANE1+CRANE2-.012)/span)
	elseif span<.30 then want=seat+(if span>.01 then reach.Unit else chest.UpVector)*.30 end
	local head=C(want)*turn
	local joint=chain(seat,want,CRANE1,CRANE2,chest.ZVector+chest.UpVector*.15)
	local across,skull=chest.RightVector,head.RightVector
	out.Neck1=C(seat)*basis((joint-seat).Unit,across*2+skull)*neckBind1
	out.Neck2=C(joint)*basis((want-joint).Unit,across+skull*2)*neckBind2
	out.Head=head
	return head,span
end

-- Spine pitches lean forward from vertical in the frame of the root. Twist
-- turns about the spine itself, bend is sideways. They mean the same thing
-- upright and on all fours, so a transition never crosses a gimbal.
function Pose.trunk(out,root,q)
	local base=root.Rotation
	local place=root*V(q.x,q.y,q.z)
	local twist,bend=q.t3-q.t0,q.b3-q.b0
	local frame=C(place)*base*R(-q.p0,0,0)*R(0,q.t0,0)*R(0,0,q.b0)
	out.Hips=frame
	frame=C(frame*trunk[1].step)*base*R(-q.p1,0,0)*R(0,q.t0+twist*.34,0)*R(0,0,q.b0+bend*.34)
	out.Spine1=frame
	frame=C(frame*trunk[2].step)*base*R(-q.p2,0,0)*R(0,q.t0+twist*.7,0)*R(0,0,q.b0+bend*.7)
	out.Spine2=frame
	local chest=C(frame*trunk[3].step)*base*R(-q.p3,0,0)*R(0,q.t3,0)*R(0,0,q.b3)
	out.Chest=chest
	local head,span=crane(out,chest,root*V(q.hx,q.hy,q.hz),base*R(0,q.hw,0)*R(q.hp,0,0)*R(0,0,q.hr))
	out.Jaw=head*C(jawAt)*R(-q.jaw,0,(q.skew or 0))
	return head,span
end

-- Part of the way out of one posture and into another, when the two were
-- authored about different roots. weights: how far each of hips, waist, ribs,
-- shoulders and skull has gone from `from` to what is already in `out`. The
-- bones keep their length and the whole goes where most of it wants to be.
local order={"Hips","Spine1","Spine2","Chest"}
local turns={}
function Pose.fold(out,from,weights)
	local at,off,first=O,O,O
	for i,name in order do
		local a,b=from[name],out[name]
		local w=weights[i]
		local goal=a.Position:Lerp(b.Position,w)
		at=if i==1 then goal else at+turns[i-1]*trunk[i-1].step
		off+=(goal-at)*.25
		turns[i]=(a:Lerp(b,w)).Rotation
		if i==1 then first=at end
	end
	at=first+off
	for i,name in order do
		if i>1 then at+=turns[i-1]*trunk[i-1].step end
		out[name]=C(at)*turns[i]
	end
	local a,b,w=from.Head,out.Head,weights[5]
	local jaw=(a:ToObjectSpace(from.Jaw)):Lerp(b:ToObjectSpace(out.Jaw),w).Rotation
	local head,span=crane(out,out.Chest,a.Position:Lerp(b.Position,w),(a:Lerp(b,w)).Rotation)
	out.Jaw=head*C(jawAt)*jaw
	return head,span
end

function Pose.shoulder(out,side,shrug,protract)
	local arm=arms[side]
	local girdle=out.Chest*C(arm.root)*R(0,side*protract,0)*R(0,0,side*shrug)
	out[arm.names.clavicle]=girdle
	return girdle*arm.socket
end
function Pose.hip(out,side)
	return out.Hips*legs[side].socket
end

-- Tips of a hand resting flat in this seat, for the digits to keep.
function Pose.tips(side,seat,spread,into)
	into=into or {}
	for j,d in arms[side].digits do
		local yaw=d.yaw*spread
		local length=(d.near+d.far)*.90
		into[j]=seat*V(d.at.X-sin(yaw)*length,.03,d.at.Z-cos(yaw)*length)
	end
	return into
end

-- palm: world palm frame at the wrist. load: how far the digits are committed
-- to their tips on the floor. curl, hook: bend of the two free knuckles. point keeps the
-- first finger out of it.
function Pose.arm(out,side,shoulder,palm,pole,load,tips,curl,hook,spread,point)
	local arm=arms[side]
	local names=arm.names
	local elbow,wrist=chain(shoulder,palm.Position,Pose.Upper,Pose.Fore,pole)
	local forward=(wrist-elbow).Unit
	local lift=elbow-(shoulder+wrist)*.5
	if lift.Magnitude<.02 then lift=pole end
	out[names.upper]=C(shoulder)*basis((elbow-shoulder).Unit,lift)*arm.upperBind
	local fore=basis(forward,lift)*arm.foreBind
	local flat=C(wrist)*palm.Rotation
	local hand=flat*arm.palm
	-- Share the roll of the wrist with the forearm, as two bones would.
	local axis,angle=(fore:Inverse()*hand.Rotation):ToAxisAngle()
	local roll=2*atan2(axis:Dot(arm.foreAxis)*sin(angle*.5),cos(angle*.5))
	if roll>math.pi then roll-=2*math.pi elseif roll<-math.pi then roll+=2*math.pi end
	out[names.fore]=C(elbow)*fore*CFrame.fromAxisAngle(arm.foreAxis,roll*.55)
	out[names.hand]=hand
	for j,d in arm.digits do
		local yaw,first,second=d.yaw*spread,-curl,-curl-hook
		if j==1 then
			first*=.55
			second=first-hook*.6
		elseif j==2 and point>0 then
			first*=1-point
			second*=1-point
		end
		if load>0 then
			local q=flat:PointToObjectSpace(tips[j])-d.at
			local flatway=sqrt(q.X*q.X+q.Z*q.Z)
			local span=clamp(sqrt(flatway*flatway+q.Y*q.Y),math.abs(d.near-d.far)+.04,d.near+d.far-.004)
			local rise=atan2(q.Y,flatway)
			local a=rise+acos(clamp((d.near*d.near+span*span-d.far*d.far)/(2*d.near*span),-1,1))
			local b=atan2(sin(rise)*span-d.near*sin(a),cos(rise)*span-d.near*cos(a))
			yaw+=(atan2(-q.X,-q.Z)-yaw)*load
			first+=(a-first)*load
			second+=(b+d.hook-second)*load
		end
		local turn=flat*C(d.at)*R(0,yaw,0)
		out[d.a]=turn*R(first,0,0)*d.bind
		out[d.b]=turn*C(0,d.near*sin(first),-d.near*cos(first))*R(second,0,0)*d.bind
	end
	return elbow,wrist,roll
end

-- The band the foreman wore, on its right wrist. -Z runs on toward the
-- fingers. +Y is the side that lies uppermost while it sleeps, a little
-- round from the inside of the wrist, which is where the buckles are.
do
	local arm=arms[1]
	local along=arm.foreAxis
	local inner=arm.palm:VectorToObjectSpace(-Y)
	inner=(inner-along*inner:Dot(along)).Unit
	local across=along:Cross(inner)
	Pose.band=CFrame.fromMatrix((at("HandR")-at("ForeArmR"))*.915+V(.010,.004,.012),across,inner)*R(0,0,1.435)
end
function Pose.wrist(out)
	return out.ForeArmR*Pose.band
end

-- A palm from the way its fingers run and the way its back faces.
function Pose.palm(position,fingers,back)
	fingers=fingers.Unit
	back=(back-fingers*back:Dot(fingers)).Unit
	return CFrame.fromMatrix(position,fingers:Cross(back),back)
end
function Pose.nail(out,side,j)
	local d=arms[side].digits[j]
	return out[d.b]*(d.reach)
end

-- toe: world frame of the ball of the foot. heel lifts the ankle about it.
function Pose.ankle(side,toe,heel)
	local foot=toe.Rotation*R(-heel,0,0)
	return C(toe.Position-foot*legs[side].ball)*foot
end
function Pose.leg(out,side,hip,toe,heel,pole)
	local leg=legs[side]
	local names=leg.names
	local foot=Pose.ankle(side,toe,heel)
	local knee,ankle=chain(hip,foot.Position,Pose.Thigh,Pose.Shin,pole)
	local bulge=knee-(hip+ankle)*.5
	if bulge.Magnitude<.02 then bulge=pole end
	out[names.thigh]=C(hip)*basis((knee-hip).Unit,bulge)*leg.thighBind
	out[names.shin]=C(knee)*basis((ankle-knee).Unit,bulge)*leg.shinBind
	out[names.foot]=C(ankle)*foot.Rotation
	out[names.toe]=toe+(ankle-foot.Position)
	return knee,ankle
end

return table.freeze(Pose)
