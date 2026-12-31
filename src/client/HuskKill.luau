--!nonstrict
-- The two and a half seconds a grip lasts. A pure function of server time, so
-- a late packet, a slow frame or a second client all see the same instant.
-- Everything is measured from the victim's feet. The creature is on +Z.
--
-- It is not feeding. It takes the head in both hands, brings it to its own,
-- turns an ear to the mouth and listens to what is left. Then it opens.
-- That is somebody it means to keep. The last time it has finished listening, it
-- does not open. It turns the head it is holding, once, and lets go of it.
local palm=require(script.Parent.HuskPose).palm
local Kill={}
local C,R,V=CFrame.new,CFrame.Angles,Vector3.new
local sin,cos,exp,max,min,clamp,PI=math.sin,math.cos,math.exp,math.max,math.min,math.clamp,math.pi
-- When the listening is over and the mouth comes, and when it has shut. What is heard
-- of it, and what the far end does about it, goes by these.
Kill.BiteAt=1.85
Kill.FloorAt=2.17
Kill.Length=2.5
-- And when whoever is in it stops seeing. The teeth come up until they are the edge of
-- everything there is, and that is the last of it. The noise comes a tenth of a second
-- after, in the dark. Nobody is ever to see past them: there is nothing behind them but
-- the back of a mask. Dimming takes Fade, for anybody who has asked for nothing sudden.
Kill.ShutAt=2.04
Kill.Fade=.2
-- The last time: when the neck goes, when they reach the floor, and when that is all.
Kill.BreakAt=1.85
Kill.LandAt=2.20
Kill.EndAt=2.46
Kill.Variants=3
-- The one nobody comes back from takes a second and a half. No ear to the mouth:
-- it has already heard enough. It has you, it holds quite still, it opens. Real
-- seconds on the left, the longer gesture's own clock on the right.
Kill.Fatal=1.5
local swiftly={{0,0},{.30,.42},{.72,.86},{.80,1.52},{1.06,1.84},{1.31,2.16},{1.5,2.5}}
function Kill.clock(age)
	local a=swiftly[1]
	for i=2,#swiftly do
		local b=swiftly[i]
		if age<=b[1] then return a[2]+(b[2]-a[2])*max(0,(age-a[1])/(b[1]-a[1])) end
		a=b
	end
	return a[2]
end
-- The same moment on that clock.
Kill.FatalBlack=1.06+(Kill.ShutAt-1.84)*(1.31-1.06)/(2.16-1.84)
Kill.Distance=3.2
Kill.Face=1.5
local EYE,LIFT=4.48,1.06
-- Up toward a hatch it is a good deal further off the floor.
Kill.Hoist=4.2

local function ease(t,a,b)
	local v=clamp((t-a)/(b-a),0,1)
	return v*v*(3-2*v)
end
local function pulse(t,a,b,c) return ease(t,a,b)*(1-ease(t,b,c)) end
local function snap(t,at) return ease(t,at,at+.05) end
local function settle(t,at,rate,damp)
	local x=t-at
	return if x<=0 then 0 else sin(rate*x)*exp(-damp*x)
end

-- Variant and side from the strike's serial, which every client has.
function Kill.choose(serial)
	local n=math.floor(tonumber(serial) or 0)
	return n%Kill.Variants+1,if (n*7+math.floor(n/3))%2==0 then 1 else -1
end

-- Hang the trunk from the skull. dy, dz: how far above and behind it the
-- neck begins. The hips go wherever that leaves them.
local function crane(q,dy,dz)
	local s0,c0,s1,c1=sin(q.p0),cos(q.p0),sin(q.p1),cos(q.p1)
	local s2,c2,s3,c3=sin(q.p2),cos(q.p2),sin(q.p3),cos(q.p3)
	q.y=min(3.94,q.hy+dy-(.6*c0+.04*s0)-(.7*c1-.02*s1)-(.7*c2-.1*s2)-(.83*c3-.14*s3))
	q.z=clamp(q.hz+dz-(.04*c0-.6*s0)-(-.02*c1-.7*s1)-(-.1*c2-.7*s2)-(-.14*c3-.83*s3),-1.1,1.2)
end

-- blows: server times since contact of each struggle, oldest first.
-- last: nobody is going to wake up after this one.
-- swift: it does not stop to listen first.
-- far: they were somewhere else, or had their back to it, and it has long arms. from
-- is their feet and the way they faced when it had them, and stage is where it wants
-- them. way is "Gate" or "Hatch" if all of it is not in here with them, and for a
-- hatch root is its own feet, up on the roof. wide is how far apart the leaves are, and
-- crook says which way an elbow has to go to be between them.
function Kill.sample(stage,t,k,serial,blows,reduced,last,swift,far)
	local variant,side=Kill.choose(serial)
	local way=far and far.way
	local hung=way=="Hatch"
	-- How much of what it does with its head there is room for between two leaves. And
	-- through a hatch it is the wrong way up already.
	local slack=if way=="Gate" then clamp((far.wide-1.05)/1.6,0,1) else 1
	if variant==3 and (hung or slack<1) then variant=1 end
	local D=Kill.Distance
	local live=if reduced then 0 else 1
	local eye=EYE*k
	local raised=(if hung then Kill.Hoist else LIFT)*ease(t,.10,.52)*(1-(if last then ease(t,1.96,2.20) else ease(t,2.17,2.44)))
	-- What a blow does: the skull goes aside, the hands slip, it comes back.
	local jar,slip,recoil=0,0,0
	if blows then
		for i,at in blows do
			local x=t-at
			if x<0 then continue end
			local away=if i%2==0 then -1 else 1
			local hit=min(1,x/.035)*exp(-x*7.5)
			jar+=away*hit
			slip+=hit
			recoil+=min(1,x/.04)*exp(-x*4)
		end
		slip,recoil=min(slip,1.4),min(recoil,1.3)
	end

	local taken=ease(t,0,.15)
	local hold=ease(t,.16,.42)
	local lean=if swift then 0 else ease(t,.94,1.10)*(1-ease(t,1.50,1.585))
	local open=ease(t,1.53,1.62)*.34+ease(t,1.65,1.71)*.30+ease(t,1.75,1.84)*.36
	-- It gets faster all the way in.
	local come=clamp((t-1.85)/.30,0,1)
	come*=come
	local after=ease(t,2.17,2.46)
	-- A hand's breadth the one way first. Then all the way round the other.
	local wrench,sag=0,0
	if last then
		open,come=0,0
		wrench=-.10*ease(t,1.64,1.82)*(1-ease(t,1.85,1.87))+ease(t,1.85,1.93)
		sag=ease(t,1.96,Kill.LandAt)
		sag*=sag
		after=ease(t,1.98,2.24)
	end

	-- Skull, in the creature's own frame.
	local face=Kill.Face+.66
	local q={x=0,y=0,z=0,p0=.10,p1=.30,p2=.55,p3=1.0,t0=0,t3=0,b0=0,b3=0,
		hx=0,hy=0,hz=0,hw=0,hp=0,hr=0,jaw=.4,skew=0,shrug=.34,tall=1}
	local head=eye+raised
	local near=2.75+(face-2.75)*hold
	-- Up there its own head stays where it is, and they are brought to that.
	local perch=if hung then eye+Kill.Hoist else head
	local x,y,z=0,perch-.17,near
	local yaw,pitch,roll,jaw=0,-.02,0,1.15-.80*ease(t,.12,.40)
	if variant==1 then
		-- Considers you. Two small corrections of the head, like a bird's.
		roll=side*(.16*snap(t,.50)+.26*snap(t,.74))
	elseif variant==2 then
		-- Already there when the hand comes away.
		z-=.42*ease(t,.40,.80)
		roll=-side*.12
		jaw+=.10*ease(t,.60,.92)
	else
		-- Wrong way up, or nearly, and in no hurry to put it right.
		roll=side*(1.95*ease(t,.04,.30)-.16*snap(t,.66))*(1-ease(t,1.52,1.60))
		y+=.42*ease(t,.04,.30)*(1-ease(t,1.52,1.60))
	end
	-- The ear goes to the mouth. Its other side is all there is to look at.
	local keep=1-lean
	x=x*keep+side*.06*lean
	y=y*keep+(head-.66)*lean
	z=z*keep+1.17*lean
	yaw+=side*1.46*lean
	roll=roll*keep-side*.10*lean
	pitch=pitch*keep+.05*lean
	jaw=jaw*keep+.24*lean
	-- Off its hinge, in three stages, each past where it should end.
	jaw+=open*1.36
	-- The skull goes back as it opens, so that what comes is all of it, a ring with
	-- nothing in the middle. And away a little first. Then in.
	pitch+=1.06*open
	z+=((if far then 1.96+.08*slack else 1.90)-z)*open
	z+=(.64-z)*come
	y-=.10*open-.06*come
	roll+=side*.16*open*(1-come)
	jaw-=1.55*ease(t,2.13,2.20)
	if last then
		-- It has stopped listening. It puts its head on one side and looks away.
		jaw+=1.55*ease(t,2.13,2.20)
		roll+=side*(.42*ease(t,2.00,2.14))
		yaw+=side*.55*ease(t,2.10,2.40)
		z+=.55*after
	else
		z+=1.05*after
		y-=.55*after
		pitch-=.75*after
	end
	x+=.34*jar
	yaw+=.72*jar
	roll-=.55*jar
	z+=.34*recoil*(1-come)
	jaw+=.32*slip
	local still=(1-lean)*live
	roll+=.016*sin(t*43)*still*hold+.05*sin(t*61)*open*(1-after)*live
	yaw+=.012*sin(t*37+1)*still*hold
	yaw*=slack
	roll*=slack
	local root=stage*C(0,0,D)
	q.hx,q.hy,q.hz=x,y,z-D
	q.hw,q.hp,q.hr,q.jaw=yaw,pitch,roll,clamp(jaw,-.25,1.9)
	q.t3=side*(.10*hold+.16*lean)+.20*jar
	q.b3=-side*.10*lean-.14*jar
	q.p1+=.10*lean+.16*come
	q.p2+=.12*lean+.22*come
	q.p3+=.10*lean+.14*come-.10*recoil
	q.shrug+=.10*open+.12*slip
	-- One shoulder first, if that is the only way they go.
	q.t3+=.60*(1-slack)
	q.b3+=.25*(1-slack)
	if hung then
		-- All of that the wrong way up, about their eyes, from the roof. Its hips are in
		-- the hole and so is the rest.
		root=far.root
		local at=root:PointToObjectSpace(stage*V(x,2*perch-y,z))
		q.hx,q.hy,q.hz,q.hp,q.hr=at.X,at.Y,at.Z,-pitch,roll+PI
		q.p0,q.p1,q.p2,q.p3=1.95+.1*come,2.45+.1*come,2.80,2.98-.12*recoil
		q.t3,q.b3,q.shrug=q.t3*.5,q.b3*.5,-.05
		-- From behind the skull and not from over the jaw, or the jaw opens into the neck and
		-- the skin of it comes up through the mouth.
		q.y,q.z=q.hy+.52,q.hz+.40
		for i,p in {q.p0,q.p1,q.p2,q.p3} do
			local bone=if i==1 then .6 elseif i==4 then .83 else .7
			q.y-=bone*cos(p)
			q.z+=bone*sin(p)
		end
	else crane(q,.50,.46-.10*come) end

	-- What there is to look at, and then what is coming: halfway between the edges of both
	-- rows as the eye has them, so that they reach the top and the bottom of it together.
	local look=stage*V(x*.8,if hung then 2*perch-y-.12 else y+.12+.08*lean,z-.55*(1-lean))
	if open>0 then
		local skull=root*C(q.hx,q.hy,q.hz)*R(0,q.hw,0)*R(q.hp,0,0)*R(0,0,q.hr)
		local from=stage*V(0,head-.02,.06)
		-- On the lift all of it is bigger, but its joints are where they were.
		local big=if far then 1.22 else 1
		local over,under=skull*(V(0,-.34,-.67)*big)-from,skull*C(0,-.04,-.14)*R(-q.jaw,0,0)*(V(0,-.37,-.51)*big)-from
		look=look:Lerp(from+(over.Unit+under.Unit)*.6,open)
	end

	-- Where they are by now. It brings them to it.
	local spot=stage
	if far and far.from then spot=far.from:Lerp(stage,if reduced then 1 else ease(t,.02,.40)) end
	-- The one being held. Lifted by the head until the boots leave the floor.
	local dangle=ease(t,.20,.55)
	local limp=ease(t,2.02,2.25)
	local fall=after
	local kick=dangle*(1-limp)*(if reduced then .35 else 1)
	local up=1-fall
	local hips=spot*C(0,(2.345*k+raised)*up+1.065*k*fall,-.10*hold*up+.02*fall)*R(0,PI,0)
		*R((.06*hold+.10*slip)*up,.05*kick*sin(t*7.1),.05*kick*sin(t*9.3))
	local chest=hips*R((.10*hold+.14*slip-.32*limp)*up-1.10*fall,side*.05*kick*sin(t*11.7)-side*.10*fall,.04*kick*sin(t*8.3+1))
	local skull=chest*C(0,2.196*k,0)
	local lookAt=stage*V(x,y+.30*(1-come),z-.4)
	skull=C(skull.Position)*(if t<2.05 then CFrame.lookAt(skull.Position,lookAt,stage.UpVector).Rotation
		else chest.Rotation*R(-.55*limp*up+.50*fall,0,side*.35*limp*up))
	if last then skull*=R(0,side*1.5*wrench,side*.35*wrench) end
	local victim={stage=stage,hips=hips,chest=chest,head=skull,down=fall,kneel=fall,lift=dangle*up,boots={}}
	for _,s in {-1,1} do
		-- They kick, and then they do not.
		local swing=kick*(.34*sin(t*13+s*1.4)+.14*sin(t*21+s))
		local hang=hips*C(V(s*.34,-1.90+.10*kick*sin(t*13+s*1.4),-.10+swing)*k)*R(-.62*dangle-.5*swing,-s*.10,0)
		-- On the way down the toes meet the floor and stay there.
		local sole=.76*k-stage:PointToObjectSpace(hang.Position).Y
		victim.boots[s]=if sole>0 then hang+stage.UpVector*sole else hang
	end

	-- Its hands. Heels under the jaw, fingers up over the temples, thumbs
	-- across the cheeks, where the eyes can only just see them.
	local centre=spot*V(0,head-.02,0)
	local turn=stage.Rotation
	local grips={}
	for _,s in {-1,1} do
		local tight=hold*(1-.55*slip)
		local set=palm(centre+turn*V(s*(1.00-.12*tight+.12*slip)+.10*jar,-.92-.22*slip,.58+.10*slip),
			turn*V(-s*(.24+.06*tight),.92,-.20),turn*V(s,.24,-.06))
		local wide=palm(centre+turn*V(s*2.0,-.35,1.55),turn*V(-s*.55,.35,-.8),turn*V(s*.7,.7,.1))
		local g=wide:Lerp(set,taken)
		if variant==2 and s==side then
			-- One of them goes over the face first and stays there.
			local over=ease(t,.02,.14)*(1-ease(t,.66,.92))
			local cover=palm(centre+turn*V(s*.16,-.98,.78),turn*V(-s*.10,.97,-.12),turn*V(s*.10,.06,1))
			g=g:Lerp(cover,over)
		elseif variant==3 or hung then
			-- Taken from above instead, so the thumbs come down past the brow.
			local top=palm(centre+turn*V(s*(.98-.10*tight),1.02-.18*slip,.56),turn*V(-s*.22,-.93,-.20),turn*V(s,-.22,-.04))
			g=g:Lerp(top,taken*(if hung then 1 else 1-ease(t,1.50,1.66)))
		end
		if last then g=C(centre)*turn*R(0,side*1.2*wrench,side*.22*wrench)*(C(centre)*turn):Inverse()*g end
		local let=if last then ease(t,1.95,2.08) else ease(t,2.14,2.34)
		local loose=palm(stage*V(s*(if way=="Gate" then clamp(far.wide*.5-.35,.1,1.2) else 1.55),2.5,2.3),turn*V(s*.1,-.9,-.4),turn*V(s*.4,.2,-.8))
		grips[s]=g:Lerp(loose,let)
		-- Gloves go to its wrists, because there is nothing else to do.
		local mate=-s
		local free=chest*C(V(mate*1.10,.70+.2*sin(t*9),-.55)*k)*R(-.41,mate*.13,mate*.32)
		local clutch=C(grips[s].Position+turn*V(s*.10,-.24,-.02))*chest.Rotation*R(.93,mate*.41,-mate*.63)
		local spent=chest*C(V(mate*.98,.32,-.12)*k)*R(-1.35,0,mate*.1)
		local floor=stage*C(V(-mate*.83,.08,1.83+.12*mate)*k)*R(0,PI+mate*.38,0)*R(-.325,0,0)
		victim[mate]=free:Lerp(clutch,ease(t,.12,.40)):Lerp(spent,limp):Lerp(floor,ease(t,2.26,2.48))
	end
	-- Through a gate the elbows go down and in, or they would be in the leaves.
	local elbow=if way=="Gate" then V(-.52,-1,.04) else V(1,if variant==3 or hung then .55 else .05,.45)
	return {
		at=t,variant=variant,side=side,stage=stage,scale=k,way=way,
		root=root,q=q,[-1]=grips[-1],[1]=grips[1],
		stance=if way=="Gate" then V(1.5,.04,-1.06) elseif hung then V(1.05,0,.12) else nil,
		-- Where it all ends up, for one still view of it.
		rest=if far then {eye=stage*V(0,eye+(if hung then Kill.Hoist else LIFT)-.12,.06),focus=stage*V(0,eye+(if hung then Kill.Hoist else LIFT)-.20,Kill.Face+.2)} else nil,
		curl=.04+.10*hold*(1-slip)-.10*open,hook=.16+.16*hold,spread=if variant==2 then 1.35 else 1.12,
		elbow=elbow,crook=far and far.crook,
		victim=victim,taken=taken,hold=hold,listen=lean,open=open,come=come,slip=slip,jar=jar,
		bite=come,fall=fall,black=t>=(if last then Kill.EndAt elseif reduced then Kill.ShutAt-Kill.Fade else Kill.ShutAt),
		last=last==true,wrench=wrench,sag=sag,
		eye=(centre+turn*V(0,0,.06-.10*slip)):Lerp(stage*V(side*.62,.44,-.34),sag),
		focus=look,
	}
end

return table.freeze(Kill)
