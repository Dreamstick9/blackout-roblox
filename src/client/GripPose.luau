-- Grip matrices are in studs. For portable work the pivot is the object,
-- for an installed machine it is the physical part *after* WorldView's pose.
local Pose={}
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local half=math.pi*.5
local lid={Stripes=true,Dots=true,Bars=true}
local wheels={Crank=true,Fan=true,Rack=true}
local fuse={Triangle=true,Square=true}
local function smooth(v)
	v=math.clamp(v,0,1)
	return v*v*(3-2*v)
end

-- Device pose, yawed toward the operator. Clear the reticle and lower the
-- profile on a narrow display. No writes to the camera, character, or grip.
function Pose.tool(id:string,aspect:number,tan:number,touch:boolean,side:number,place:number,arm:number,work:number?)
	work=work or 0
	local tall=id=="Wedge" or id=="Adrenaline"
	local loose=fuse[id]
	local d=if loose then 2.23 else 1.96+.318*work
	local h=d*tan
	local x=((if touch then .395 else .486)-.121*work)*math.clamp(aspect,1,2.03)*h
	local y=if loose then .376 elseif tall then .711 else .661
	local tip=V(side*x,-h*(y+(if touch then .055 else 0)+place*.156-arm*.075-work*.132),-d)
	local frame=CFrame.lookAt(tip,tip*2)
	-- Lead with the wedge's thin edge or the cell's brass posts.
	local pitch=if loose then -.082 elseif id=="Battery" then .045-.518*work else .045
	local yaw=if id=="Wedge" then -.048-.501*work else -.048
	return frame*A(pitch,yaw*side,-side*(.105+arm*.167)),.385
end

-- With both hands on a load the elbows go out round it, by this much.
Pose.Wide=.5

-- Use the actual CargoModels pivots. The two steel lugs on a can are
-- 0.96 studs apart, on a shared line 2.025 studs above its base.
function Pose.load(id:string,aspect:number,tan:number,touch:boolean,side:number,place:number,arm:number,cast:number?)
	local big=lid[id] or id=="Case"
	local tin=id:sub(1,3)=="Tin"
	local d=if big then 2.29 elseif fuse[id] then 2.37 elseif tin then 1.98 else 2.06
	local rest=if big then .627 elseif fuse[id] then .424 elseif tin then .485 else .544
	local drop=rest+(if touch then .072 else 0)+place*(if big then .255 else .19)
	local h=d*tan
	local x=if big then .018 else side*.442*math.clamp(aspect,1,2.02)
	local tip=V(h*x,-h*drop,-d)
	if lid[id] then
		local frame=C(tip)*A(-.095,-.033,.008)
		return frame,.74,C(0,-2.025,0)*A(0,math.pi,0),
			C(.48,0,0)*A(0,half,0),C(-.48,0,0)*A(0,-half,0),"Grip"
	end
	if id=="Case" then
		-- Tip the top straps into view while carrying. Keep both wrists on
		-- the bar, and settle back to the low pose as a strike approaches.
		local carry=1-place
		local frame=C(tip+V(0,h*.048*carry,0))*A(-.159+.409*carry,.073,-.029)
		return frame,.585,C(0,-1.58,0)*A(0,math.pi,0),
			C(.216,0,0)*A(0,.318,0),C(-.216,0,0)*A(0,-.318,0),"Grip"
	end
	-- Reach towards the shoulder line with the prop still in the palm.
	-- The same frame drives both grip and item through wall clearance.
	local f=cast or 0
	if f>0 then tip=V(tip.X*(1-.88*f),tip.Y,tip.Z-.55*f) end
	local frame=CFrame.lookAt(tip,tip*2)*A(arm*.29-.08*f,side*.05,-side*(.13+arm*.29)*(1-.8*f))
	if string.match(id,"^Glass%d*$") then
		-- By the handle on its side, like a mug, and level. Whoever draws it keeps it
		-- level with the floor as well.
		local out=V(side*.94,0,.34)
		local wrist=V(side*.52,0,.85)
		local down=V(-side*.16,-.98,.10)
		wrist=(wrist-down*wrist:Dot(down)).Unit
		local fist=CFrame.fromMatrix(out*.455+V(0,.03,0),down.Unit*side,wrist:Cross(down.Unit*side),wrist)
		return C(tip)*A(arm*.29-.08*f,-side*.10,0),.44,C(0,-.57,0)*A(0,math.pi,0),
			if side>0 then fist else nil,if side<0 then fist else nil,"Grip"
	end
	local height=if id=="Bowl" then .24 elseif fuse[id] then .572 elseif tin then .396 else .259
	local radius=if id=="Bowl" then .522 elseif fuse[id] then .434 elseif tin then .282 else .374
	local support=if fuse[id]
		then C(.367*side,-.087,.271)*A(.065,.079*side,-half*side)
		else C((radius-.112)*side,-height+.069,.038)*A(.094,.794*side,math.pi)
	return frame,radius,C(0,-height,0)*A(0,math.pi,0),if side>0 then support else nil,if side<0 then support else nil,"Reach"
end

-- Every load is drawn with its face to whoever has it, which leaves the handle of a
-- glass on the wrong side of it for a right hand. How far round to put it.
function Pose.handle(side:number):number
	return if side>0 then -math.pi-.35 else .35
end

function Pose.prepare(age:number)
	local t=age*50
	return (1-(1+t)*math.exp(-t))*(1-smooth((age-.2)/.12))
end

-- Open palm after a real release. The wrist continues under the flight
-- path, turns out and drops below the frame. Start in the last drawn pose
-- so a narrow screen or a close wall doesn't cause a jump on release.
function Pose.toss(hand:CFrame,side:number,age:number,scale:number)
	local lift=smooth(age/.109)
	local settle=smooth((age-.084)/.219)
	local reach=lift*(1-.72*settle)
	local p=hand.Position
	local travel=V(-p.X*.39*reach+side*.16*scale*settle,
		scale*(.56*reach-1.18*settle),scale*(-.43*reach+.55*settle))
	return (hand+travel)*A(.38*reach-.26*settle,-.22*reach*side,.24*side*lift)
end

local function machine(ctx,eye:CFrame,id:string,t:number)
	local scene=ctx.world.Scenery
	local fixture=ctx.world.Handles:FindFirstChild(id)
	local kind=fixture and fixture:GetAttribute("Kind")
	-- Anything that is really being moved knows where the hand on it is, and an
	-- act may have hung its own iron over an old wheel.
	if kind=="Haul" then
		local palm,shape=nil,nil
		if ctx.haulView then palm,shape=ctx.haulView:reach(id,eye) end
		return palm,shape,palm and fixture or nil
	end
	if wheels[id] then
		local machine=scene:FindFirstChild("Motor"..id)
		local dial=machine and machine:FindFirstChild("Dial")
		local grip=dial and dial:FindFirstChild("Grip")
		if grip then
			local axis=grip.CFrame.RightVector
			if eye.LookVector:Dot(axis)<0 then axis=-axis end
			local z=axis:Cross(Vector3.yAxis)
			if z.Magnitude>.01 then
				-- Test the reach to the hub, so turning the wheel through
				-- the bottom of its arc never releases an otherwise valid grasp.
				return CFrame.fromMatrix(grip.Position,axis,z.Unit:Cross(axis),z.Unit),"Grip",fixture
			end
		end
	end
	if not fixture then return nil end
	if kind=="Drawer" then
		local model=scene:FindFirstChild(id)
		local tray=model and model:FindFirstChild("Tray")
		local pull=tray and tray:FindFirstChild("Pull")
		if pull then
			-- Curl between the centre stamp and the right bridge. Follow
			-- the live tray, including reversals and replication corrections.
			local pitch=math.clamp(eye.LookVector.Y*.52,-.37,.2)
			return pull.CFrame*A(0,math.pi,0)*C(.262,0,.031)*A(pitch,0,0),"Grip"
		end
	end
	if kind=="Lever" or id=="Return" or id=="Clutch" then
		local at=fixture.CFrame*A(0,math.pi,0)
		-- The wide enamel detent is palmed, the wheel handle wrapped.
		local turn=if kind=="Lever" then 0 else math.rad(28)*t
		return at*C(.014,-.071,.188)*A(0,0,-turn),"Reach"
	end
	return nil
end

-- Where the right hand goes for a hold that is only timed. It is put on the thing
-- itself. If that is further than an arm, GripLeather holds it out along the same
-- line of sight, at its own size, and nothing is stretched to get there.
function Pose.operation(ctx,eye:CFrame,id:string,now:number,hold,lowMotion:boolean,startedAt:number?,firstPerson:boolean?)
	local elapsed=math.max(0,now-hold.start)
	local duration=math.max(.09,hold.hold or (hold.finish-hold.start))
	local f=math.clamp(elapsed/duration,0,1)
	-- Server acknowledgement can arrive after local input. Keep the reach
	-- continuous without advancing the authoritative work fraction.
	local weight=if lowMotion then 1 else smooth(math.max(elapsed,now-(startedAt or hold.start))/.128)
	local point,shape,hub=machine(ctx,eye,id,f)
	local shift=if wheels[id] and not lowMotion then math.sin(elapsed*math.pi*2/3)*.056 else 0
	local hand=eye*C(.63+shift,-1.38+weight*.658,-1.66)*A(.267,.473,-.476+shift)
	if point then
		local rel=eye:PointToObjectSpace(point.Position)
		-- A six-stud root reach includes the setback of the camera and the
		-- height of the eye. Use the hub for the whole revolution.
		local gap=if hub then (hub.CFrame.Position-eye.Position).Magnitude else rel.Magnitude
		local reach=if hub and firstPerson then smooth((7.55-gap)/.55) else smooth((5.06-gap)/.59)
		-- In front of the face, once an arm has made of it what it can.
		local deep=-rel.Z*(if firstPerson then math.min(1,2.4/math.max(rel.Magnitude,.01)) else 1)
		reach*=smooth((deep-.73)/.32)*weight
		if reach>0 then
			return hand:Lerp(point,reach),if reach>=.89 then shape else "Reach"
		end
	end
	return hand,"Reach"
end

-- One hand steadies the casualty or takes the case by its handle. The
-- other reaches in, presses, then lifts. Both use the server's hold clock.
function Pose.assist(now,hold,reduced,aspect,lamp)
	local span=math.max(.08,hold.finish-hold.start)
	local t=math.clamp((now-hold.start)/span,0,1)
	local place=if reduced then 1 else smooth(t/.2)*(1-smooth((t-.83)/.17))
	local contact=if reduced then .76 else smooth((t-.13)/.25)*(1-smooth((t-.8)/.17))
	local press=if reduced then 0 else math.sin(math.pi*t*(if hold.medkit then 2 else 4))^2*contact
	local narrow=math.clamp((1-aspect)*1.72,0,1)
	local x=1-narrow*.49
	local lower=.115*narrow
	local right=C((.69-.375*contact)*x,-1.52+.96*place-.092*press-lower,-1.27-.42*place-.32*contact-.10*press)
		*A(.39-.586*contact,.31-.198*contact,-.41+.57*contact)
	local other=C(-.63*x,-1.54+.98*place-.151*contact-lower,-1.43-.50*place)
		*A(.13-.19*contact,-.215,.176)
	local case=C((-.94+.145*place)*x,-1.982+.918*place-.087*press-lower,-1.685-.492*place)
		*A(-.276+.122*contact,.328-.062*press,-.383+.32*place)
	if lamp and lamp.Z < -1 then
		-- Project both jacket seams into glove space. Point the fingers
		-- into the canvas, even if we approach from the casualty's feet.
		local a,b=lamp*V(.28,-.18,.40),lamp*V(-1.39,-.18,.40)
		if a.X/math.max(.4,-a.Z)<b.X/math.max(.4,-b.Z) then a,b=b,a end
		local function palm(point,side,weight)
			local depth=math.clamp(-point.Z,.8,10)
			-- As far down as an arm goes. The rest of the way is the kneeling.
			local z=math.clamp(depth*.83,1.62,2.12)
			local h=math.clamp(point.X/depth*z,-.76*x,.76*x)
			local v=math.clamp(point.Y/depth*z,-.64,.46)
			local motion=if side==1 then press else 0
			local seat=C(h+side*.052,v+.067*(1-motion),-z+.095*(1-motion))
				*A(-.62-.14*motion,side*.31,.157*side)*C(0,-.122,-.043)
			return weight:Lerp(seat,contact)
		end
		right=palm(a,1,right)
		other=palm(b,-1,other)
	end
	return right,other,case
end

-- A palm clamped over the mouth. Only the thumb and the top of the fingers
-- come above the bottom of the view, which is what you would see. `spent` is
-- how much of the breath has gone: the hand presses harder, then climbs.
function Pose.hush(cover:number,spent:number,tan:number,side:number)
	local up=smooth(cover)
	local d=.97
	local at=V(.075*side,-d*tan-.095+.06*spent-.40*(1-up),-d-.10*(1-up))
	-- Fingers across the face, thumb by the nose, back of the glove outward.
	return CFrame.fromMatrix(at,V(0,side*-1,0),V(0,0,-1),V(side,0,0))*A(0,-.16*side,-.92*side)*A(.17-.4*(1-up),0,0)
end

-- The hand dynamo. The left fist holds the bar and the right goes round with
-- the knob. Turned a little inward so the crank is seen, not its edge.
Pose.Throw=.205
function Pose.dynamo(raise:number,turn:number,aspect:number,tan:number)
	local up=smooth(raise)
	local d=1.94
	local x=-.115*math.clamp(aspect,.7,1.6)/1.6
	local pull=math.sin(turn)
	return C(x*d*tan*1.4+.010*pull,-d*tan*(.86+.62*(1-up))+.012*math.cos(turn),-d)
		*A(.12+.022*pull,-.46,.035*math.cos(turn)-.12*(1-up))
end
function Pose.crank(turn:number)
	return C(.33,.47,0)*A(turn,0,0)
end
function Pose.knob(turn:number)
	-- The fist stays level while the knob travels, so nothing twists.
	return C(.44,.47+math.cos(turn)*Pose.Throw,math.sin(turn)*Pose.Throw)*A(-.24,0,-.05)
end

function Pose.shove(eye:CFrame,age:number,lowMotion:boolean)
	local p=smooth(age/.096)*(1-smooth((age-.135)/.179))
	local drive=if lowMotion then .55 else 1
	return eye*C(.47-.17*p,-1.16+(.56+.32*drive)*p,-1.57-.423*p*drive)*A(.45+.74*p,.04,-.17)
end
return Pose
