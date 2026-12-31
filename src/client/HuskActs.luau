--!nonstrict
-- The long night. What it does when it is not hunting: sleeping, being woken,
-- feeling its way round a machine, being shut in, standing over somebody,
-- walking in somebody's footsteps, and taking them home.
--
-- Every one of these is a function of the server's clock, its marker and a few
-- attributes, so that two people watching it can agree on what they saw:
--   breath, cycle, out  when this breath began, how long, how much is letting go
--   turn, turned        Clasp, Hush, Roll or Warm while it sleeps, and since when
--   attend              what its ear is for. Asleep, the face it rolls toward.
--                       Caged, whoever is outside. Groping, the machine.
--   face, gap           whose face it is an inch above, and how thick that is
--   gate, blow          the way out, and when its shoulder next meets it, a
--                       second and a quarter ahead or more. No blow is no more
--                       blows: it stands with an ear to the gate
--   beside              the footfall phase of whoever it is walking behind
--   load                the root of whoever it has by the ankle
--   touch               somebody silent that it is feeling its way round
-- self.feel(from, way) is one ray at a wall. All the rest is arithmetic.
local Pose=require(script.Parent.HuskPose)
local Acts={place={}}
local V,C,R=Vector3.new,CFrame.new,CFrame.Angles
local up,O=Vector3.yAxis,Vector3.zero
local flat=V(1,0,1)
local sin,cos,exp,abs,min,max,floor,clamp,atan2=math.sin,math.cos,math.exp,math.abs,math.min,math.max,math.floor,math.clamp,math.atan2
local PI,TAU=math.pi,math.pi*2
local palm=Pose.palm

-- On its left side with its head to its own right of the way in, looking at
-- the way in. Along the bed is up the body, and up is out through its ribs.
Acts.Bed=CFrame.fromMatrix(O,V(0,1,0),V(-1,0,0),V(0,0,1))
-- How far round each shoulder is folded, lying down. The left is underneath.
Acts.Tuck={[1]=.42,[-1]=1.05}
-- How long it goes on after the gate comes down, if nobody says otherwise,
-- before it starts to think.
Acts.Frenzy=14
-- Nearer than this and it does not want you to know that it is there.
Acts.Wary=17
Acts.Rouse=1.9

local function level(v,spare)
	v*=flat
	return if v.Magnitude>.001 then v.Unit else spare
end
-- Heavy things move in heaves. Each stops short and is then finished.
local function heave(u,n,reduced)
	u=clamp(u,0,1)
	if reduced then return u*u*(3-2*u) end
	local whole=floor(u*n)
	local t=clamp((u*n-whole-.10)/.55,0,1)
	return min(1,(whole+t*t*(3-2*t))/n)
end

function Acts.install(act,kit)
	local ease,pulse,hash,beat,take,hang,ear=kit.ease,kit.pulse,kit.hash,kit.beat,kit.take,kit.hang,kit.ear
	local post,idle,postures=kit.post,kit.idle,kit.postures
	local place=Acts.place

	-- Asleep -------------------------------------------------------------------
	-- Knees to the jaw. x is height off the floor, y is toward the head.
	local curled={x=.62,y=-.57,z=.80,p0=-.50,p1=.02,p2=.58,p3=1.18,t0=0,t3=.10,b0=-.13,b3=-.02,shrug=.05,
		hx=.47,hy=1.32,hz=-.70,hw=.0,hp=-1.05,hr=.0,jaw=.26,skew=.05,tall=0}
	local propped=post{x=0,y=.85,z=1.1,p0=1.25,p1=1.32,p2=1.34,p3=1.12,shrug=.30,
		hy=1.8,hz=-2.0,jaw=.34,ax=1.35,az=-1.30,arch=.1,fx=1.1,fz=.9,heel=.4,elbow=V(.9,.7,.3),knee=V(.9,.6,-.6)}
	-- Where the hand begins. The band is just behind it, where the nest says
	-- the wrist is: out over the near side, with the buckles up and the hand
	-- open on the floor beyond, on somebody's pass.
	local WRIST=V(.66,.56,-2.14)
	local function bank(self,i,frame,rate,row)
		row=row or {}
		row.frame,row.rate=frame,rate
		self.hold[i]=row
		return row
	end
	local function legs(self,den,k)
		-- Feet to the haunches, one laid on the other.
		local turn=den.Rotation*Acts.Bed
		bank(self,3,C(den*V(1.22,.62,-.84))*turn*R(-.22,0,0),10,{still=true,heel=.25,low=.30,
			pole=den:VectorToWorldSpace(V(-1,.05,-.55))})
		bank(self,4,C(den*V(1.34,.19,-.60))*turn*R(-.12,0,0),10,{still=true,heel=.30,low=.17,
			pole=den:VectorToWorldSpace(V(-1,-.02,-.50))})
	end
	local function under(self,den)
		-- The arm it lies on goes round its own shins and holds them there.
		return bank(self,2,palm(den*V(.52,.26,-1.04),den:VectorToWorldSpace(V(.10,.90,.32)),den:VectorToWorldSpace(V(-.12,.25,-1))),
			10,{still=true,free=true,curl=.66,hook=.66,spread=.95,low=.06,pole=den:VectorToWorldSpace(V(-.35,.03,-1))})
	end
	local function flung(self,den,now,rise)
		local wrist=den*(WRIST+V(0,.055*self.air,0))
		-- It dreams. Now and then the fingers close on something.
		local k=floor(now/3.7)
		local t=now/3.7-k-.55*hash(self.seed,k,81)
		local dream=if hash(self.seed,k,82)<.45 and self.turn==nil then pulse(t,.02,.05,.24) else 0
		return bank(self,1,palm(wrist,den:VectorToWorldSpace(V(-.36,-.19,-.88)),den:VectorToWorldSpace(V(-.18,-1,.10))),
			12,{still=true,free=true,curl=.12+.26*dream,hook=.38+.20*dream,spread=1.12,low=.30,
				pole=den:VectorToWorldSpace(V(.7,.85,1))})
	end
	function act.Sleep(self,q,e,now,s)
		take(q,propped)
		local bq=self.bq
		take(bq,curled)
		local den,fold,reduced=self.den,self.fold,self.reduced
		-- Going down to it, if anybody ever sees that.
		local settled=self.lastMode==nil or self.lastMode=="Sleep"
		for i=1,5 do fold[i]=if settled then 0 else min(fold[i],1-ease(e,.10+.12*i,.75+.15*i)) end
		legs(self,den)
		under(self,den)
		local hand=flung(self,den,now)
		if s.emptyHand and s.banded==false and not self.turn then
			-- First it searches with one extended finger. The tips fold
			-- only after the knuckles. The hand stays on its real support.
			local k=s.emptyHand
			hand.point=if reduced then 0 else 3.6*k*(1-k)
			hand.curl=.07+1.17*k
			hand.hook=.22+1.04*k*k
			hand.spread=1.16-.34*k
		end
		local turn=self.turn
		local age=if turn then now-self.turnAt else 0
		if turn=="Clasp" then
			-- Two frames. After that it does not tighten and does not let go.
			local w=ease(age,0,if reduced then .5 else .07)
			local wrist=den*(WRIST+V(0,.10,.04))
			hand.frame=palm(wrist,den:VectorToWorldSpace(V(-.30,.06,-.95)),den:VectorToWorldSpace(V(-.10,-1,-.06)))
			hand.rate=if reduced then 6 else 60
			hand.curl,hand.hook,hand.spread=.12+1.08*w,.38+.68*w,1.12-.24*w
		end
		if turn=="Warm" then
			-- A torch on it. It has no idea what that is. The skull comes up off the
			-- floor and round to it, and the mouth shuts, and it goes back down.
			local w=ease(age,.05,if reduced then .7 else .32)*(1-ease(age,1.55,2.15))
			bq.hx+=.74*w
			bq.hy+=.10*w
			bq.hz-=.16*w
			-- As far round as a neck goes from lying on its side.
			local bed=den*Acts.Bed
			local way=bed:VectorToObjectSpace((s.attend or den*V(3,2,-6))-bed*V(bq.hx,bq.hy,bq.hz)).Unit
			local turned=clamp((atan2(-way.X,-way.Z)-bq.hw+PI)%TAU-PI,-1.25,1.25)
			local tipped=clamp(math.asin(clamp(way.Y,-1,1))-bq.hp,-1.3,1.5)
			bq.hw+=turned*w
			bq.hp+=tipped*w
			bq.p3-=.42*w
			bq.p2-=.12*w
			bq.jaw=bq.jaw*(1-.8*w)
		end
		-- Over it comes, in three efforts, with its arm left where it was.
		local over=self.over or 0
		if turn=="Roll" then over=if age>4 then 1 else min(1,over+self.dt/1.35)
		else over=max(0,over-self.dt/1.8) end
		self.over=over
		if over>0 then
			local face=den:PointToObjectSpace(s.attend or den*V(.35,2.2,-3.95))
			local way=level(V(-.05,0,-.5)-face,V(0,0,1))
			-- The ear is a foot and a half from them. The skull is behind it.
			local x,y,z=face.X+way.X*1.92,clamp(face.Y-.21,.62,3.2),face.Z+way.Z*1.92
			q.hx,q.hy,q.hz=clamp(x,-1.6,1.9),y,clamp(z,-2.6,-1.1)
			q.hw,q.hp,q.hr=atan2(way.Z,-way.X),-.10,.10
			q.x=q.hx*.55
			q.jaw=.36
			-- The trunk is hung from the skull and only follows it so far.
			local seat=V(q.x,y-.40,q.hz+.52)
			local lean=clamp(atan2(seat.Z*-1+1.15,max(.2,seat.Y-.75)),.75,1.45)
			q.p0,q.p1,q.p2,q.p3=lean+.08,lean+.05,lean,lean-.10
			q.y,q.z=0,0
			hang(q,seat.Y-.83*cos(q.p3),seat.Z+.83*sin(q.p3))
			q.t0,q.t3=.42,-.10
			fold[1]=.50*heave(over/.75,2,reduced)
			fold[2]=.70*heave((over-.05)/.8,3,reduced)
			fold[3]=.88*heave((over-.10)/.8,3,reduced)
			fold[4]=heave((over-.12)/.82,3,reduced)
			fold[5]=heave((over-.2)/.8,2,reduced)
			if over>.22 then
				-- What it was lying on comes out and takes the weight.
				local w=ease(over,.22,.60)
				local row=self.hold[2]
				local prop=palm(den*V(-1.15,.17,-1.55),den:VectorToWorldSpace(V(-.35,0,-1)),up)
				row.frame,row.curl,row.hook,row.spread=row.frame:Lerp(prop,w)+up*(.5*sin(PI*w)),.62-.58*w,.62-.32*w,.95+.3*w
				row.pole=den:VectorToWorldSpace(V(-1,.8*w,-1+1.6*w))
			end
		end
		return propped,"sleep",.2
	end

	-- Woken --------------------------------------------------------------------
	-- A leg first, straight up, for no reason. It comes down behind it and the
	-- hips are hauled after it, and only then does the rest find out.
	function act.Rouse(self,q,e,now,s)
		take(q,postures.intent)
		local bq=self.bq
		take(bq,curled)
		local den,fold,reduced=self.den,self.fold,self.reduced
		local n=if reduced then 1 else 2
		fold[1]=heave((e-.40)/.55,n,reduced)
		fold[2]=heave((e-.58)/.55,n,reduced)
		fold[3]=heave((e-.78)/.52,n,reduced)
		fold[4]=heave((e-.98)/.50,n,reduced)
		fold[5]=ease(e,1.52,if reduced then 1.85 else 1.60)
		self.shallow=nil
		legs(self,den)
		local kick=self.hold[3]
		if e<.98 then
			local turn=den.Rotation
			local high=C(den*V(2.15,3.55,1.45))*turn*R(1.05,-1.2,.5)
			local down=C(den*V(1.45,.12,2.75))*turn*R(0,-.5,0)
			local a,b=ease(e,.10,if reduced then .5 else .26),ease(e,.50,.70)
			kick.frame=kick.frame:Lerp(high,a):Lerp(down,b)
			kick.rate=26
			kick.heel=.25+.75*a-.35*b
			kick.pole=den:VectorToWorldSpace(V(-1+2.2*a,.05+.9*a,-.55+.2*a))
		else self.hold[3]=nil end
		if e>1.0 then self.hold[4]=nil end
		if e<1.12 then
			local row=under(self,den)
			-- The hand underneath comes out past its own ear and hangs there.
			local w=ease(e,.86,1.06)
			local reach=palm(den*V(-2.1,2.5,-.9),den:VectorToWorldSpace(V(-.6,-.35,-.8)),den:VectorToWorldSpace(V(-.2,1,-.2)))
			row.frame,row.rate=row.frame:Lerp(reach,w),24
			row.curl,row.hook,row.spread=.62-.4*w,.62,.95+.4*w
			row.pole=den:VectorToWorldSpace(V(-.8-.4*w,-.05+1.2*w,-1+1.4*w))
		end
		if e<1.34 then
			local row=flung(self,den,0)
			-- The one with the band on it shuts, and drags home last.
			local w=ease(e,.06,.20)
			row.frame*=R(-.20*w,0,0)
			row.curl,row.hook,row.spread=.12+.60*w,.38+.76*w,1.12+.2*w
		end
		self.landing[1],self.landing[2],self.landing[3],self.landing[4]=.34,.10,.18,.22
		q.jaw=.50+.65*pulse(e,1.50,1.60,1.95)
		if s.attend and e>1.5 then
			local yaw,side,w=ear(self,now,s.attend)
			q.hw+=yaw*.8*w
			q.hr+=side*.26*w
		elseif not reduced then q.hr+=.5*sin(e*34)*exp(-max(0,e-1.56)*7)*(if e>1.56 then 1 else 0) end
		return postures.intent,"rouse",.12
	end

	-- Deaf ----------------------------------------------------------------------
	-- The wheel is louder than anything it can hear, so it has put its head
	-- against the machine and is looking for you with its hands.
	local feeler=post{y=3.30,z=.30,p0=.34,p1=.46,p2=.62,p3=.80,shrug=.12,
		hy=4.30,hz=-1.02,hp=-.40,jaw=.66,tall=1,
		fx=.62,fz=.18,heel=.10,elbow=V(1,.15,.35),knee=V(.40,0,-1)}
	local STAND=1.66
	local compass={V(0,0,-1),V(1,0,0),V(-1,0,0),V(0,0,1)}
	local function casing(self,s,now)
		local from=self.core
		local c=self.casing
		if c and (c.from-from).Magnitude<.4 and now<c.again and c.attend==s.attend then return c end
		c=c or {}
		self.casing=c
		c.from,c.again,c.attend=from,now+.5,s.attend
		local look=s.cframe.Rotation
		local best,point,goal
		local function try(way)
			local p,n=self.feel(from+up*1.9,way*7)
			if not p then return end
			n=level(n,-way)
			local gap=(from-p):Dot(n)
			if not best or gap<best then best,point,goal=gap,p,n end
		end
		if self.feel then
			-- The machine it was told about, then the one it had its hands on.
			if s.attend then try(level(s.attend-from,-flat.Unit)) end
			if not best and c.middle then try(level(c.middle-from,-flat.Unit)) end
			if not best then for _,way in compass do try(level(look*way,V(0,0,-1))) end end
		end
		-- Standing off a corner it would otherwise keep changing its mind.
		if best and c.goal and goal:Dot(c.goal)<.9 and c.turned and (from-c.turned).Magnitude<.9 then best=nil end
		if best then
			if c.goal and goal:Dot(c.goal)<.9 then c.turned=from end
			c.point,c.goal=point,goal
			c.middle=s.attend or point-goal*2
		elseif not c.point then
			local way=level(if s.attend then s.attend-from else look.LookVector,V(0,0,-1))
			c.point,c.goal=from+way*STAND,-way
		end
		c.normal=c.normal or c.goal
		return c
	end
	function place.Grope(self,s,now,e,fresh)
		local c=casing(self,s,now)
		-- Round a corner the shoulders arrive before the wall does.
		if fresh then c.normal=c.goal
		else
			local n=c.normal:Lerp(c.goal,1-exp(-7*self.dt))
			c.normal=level(n,c.goal)
		end
		c.depth=(self.core-c.point):Dot(c.goal)
		local step=clamp(STAND-c.depth,-1.7,1.7)
		return c.goal*step,4,-c.normal
	end
	local function gropeHand(self,l,now,D,going)
		local side=l.side
		local grips=self.grips
		local g=grips[side]
		if not g then
			g={state="On",x=side*1.0,y=if side==1 then 6.0 else 3.35}
			grips[side]=g
		end
		local base,m=self.base,self.sidle
		local turn=base.Rotation
		local c=self.casing
		local function touch(x,y)
			-- A print on the face of the metal, wherever the body has got to.
			local p=base*V(x,0,0)
			p+=-c.goal*((p-c.point):Dot(c.goal)-.17)
			return p*flat+up*(base.Position.Y+y)
		end
		if not g.at then g.at,g.tilt=touch(g.x,g.y),hash(self.seed,floor(now),83)-.5 end
		local here=base:PointToObjectSpace(g.at)
		local trailing=side==-m
		if g.state=="On" then
			-- One of them is always on it.
			local other=grips[-side]
			local alone=other and other.state~="On"
			local left=going and here.X*m<(if alone then -2.5 else -.95) or abs(here.X)>3 or abs(here.Z)>D+1.4
				or l.socket and (g.at-l.socket).Magnitude>Pose.Reach-.12
			if left or not going and not alone and trailing and now-self.restAt>.35 then
				g.state,g.t,g.u=if left then "Over" else "Sweep",now,0
			end
		elseif g.state=="Sweep" and going then g.state,g.u="Over",.5
		elseif g.state=="Over" and not going and trailing and g.u<.45 then g.state,g.t="Sweep",now end
		if g.state=="On" then
			-- Reading it with the fingers.
			local k=beat(self.seed+side,now,3.1)
			local tap=hash(self.seed+side,k,84)
			return {frame=palm(g.at,turn*V(-side*.22+.3*g.tilt,.92,-.12),c.goal),rate=26,still=true,free=true,
				curl=.06+.30*tap*(if going then .4 else 1),hook=.20+.25*tap,spread=1.35}
		end
		local t=now-g.t
		local function air(a)
			-- Shoulder height on them. From beside the machine to right behind.
			local r=3.15
			local p=base*V(side*(.55+r*cos(a)*.86),3.05+.55*sin(a*1.7+side),.1+r*sin(a))
			return p+c.goal*max(0,.30-(p-c.point):Dot(c.goal))
		end
		if g.state=="Sweep" then
			-- There and back, never in the same time twice.
			local k=floor(t/2.1)
			local u=t/2.1-k
			local a=.05+1.50*(if k%2==0 then ease(u,.04,.80) else 1-ease(u,.04,.80))
			local p=air(a)
			local out=level(p-base*V(side*.9,0,.2),turn*V(side,0,0))
			return {frame=palm(p,(out-up*.10).Unit,up),rate=9,free=true,curl=.16+.5*pulse(u,.78,.90,1),hook=.34,spread=1.55,
				pole=turn*V(side*.3,-1,-.4)}
		end
		-- Off the metal, out through the air behind it, and on again past the
		-- other hand.
		-- One goes high and one goes low, so neither has to fold up to the
		-- shoulder to be passed. The faster it is led the faster they go.
		local T=min(.86,2.3/max(.1,self.speed))
		local u=g.u+self.dt/T
		g.u=u
		if u>=1 then
			g.state="On"
			g.at,g.tilt=touch(m*1.75,g.y+.5*(hash(self.seed,floor(now*3),85)-.5)),hash(self.seed,floor(now),83)-.5
			u=1
		end
		local land=touch(m*1.75,g.y)
		local p=if u<.62 then air(.1+1.35*sin(PI*min(1,u/.62))) else air(.1):Lerp(land,ease(u,.60,.98))+up*(.7*sin(PI*ease(u,.60,.98)))
		local out=level(p-base.Position,turn*V(side,0,0))
		local w=ease(u,.60,.95)
		local loose=palm(p,(out-up*.1).Unit,up)
		return {frame=loose:Lerp(palm(p,turn*V(-side*.2,.95,-.1),c.goal),w),rate=22,free=true,
			curl=.2,hook=.35,spread=1.5}
	end
	function act.Grope(self,q,e,now,s)
		take(q,feeler)
		local c=self.casing
		local D=clamp((self.base.Position-c.point):Dot(c.goal),1.0,3.4)
		local lean=D-STAND
		local going=self.speed>.7
		if going then
			local v=self.course:Dot(self.base.RightVector)
			if abs(v)>.25 then self.sidle=if v>0 then 1 else -1 end
			self.restAt=now
		end
		self.sidle=self.sidle or (if self.seed%2==0 then 1 else -1)
		self.restAt=self.restAt or now
		local m=self.sidle
		-- Its brow never comes off the metal. It is dragged along it.
		local k=beat(self.seed+5,now,.85)
		q.hr=m*.22+(hash(self.seed,k,86)-.5)*.75
		q.hy+=(hash(self.seed,k,87)-.5)*.55
		q.hx=-m*.16
		q.hw=-m*.14
		q.hz=-(D-.73)
		q.z-=lean*.75
		self.close=true
		q.p0+=lean*.10
		q.p1+=lean*.14
		q.b3+=m*.10
		q.t3-=m*.20
		q.jaw+=.25*hash(self.seed,beat(self.seed+6,now,1.7),88)
		self.grips=self.grips or {}
		-- Nothing to feel with until it is up.
		for i=1,2 do
			local l=self.limbs[i]
			if self.key==nil or l.socket and l.socket.Y-self.base.Position.Y>4.1 then self.hold[i]=gropeHand(self,l,now,D,going) end
		end
		return feeler,"grope",.35
	end

	-- Shut in ---------------------------------------------------------------------
	local cling=post{cy=3.75,cz=-.10,p0=.55,p1=.48,p2=.42,p3=.36,shrug=.46,
		hy=5.15,hz=-.86,hp=.22,jaw=1.30,tall=1,
		fx=.86,fz=.35,heel=.45,elbow=V(1,.05,.65),knee=V(.8,.2,-.8)}
	local pressed=post{y=3.55,z=.42,p0=.26,p1=.36,p2=.48,p3=.60,shrug=.14,
		hy=5.30,hz=-.86,hp=.0,jaw=.36,tall=1,
		fx=.58,fz=.12,heel=.05,elbow=V(.9,-.2,.55),knee=V(.28,0,-1)}
	local shoulder=post{y=2.95,z=.28,p0=.42,p1=.66,p2=.92,p3=1.10,shrug=.42,
		hy=4.05,hz=-1.38,hp=-.10,jaw=.60,tall=1,
		fx=.92,fz=.10,heel=.22,elbow=V(.8,.0,.7),knee=V(.75,.1,-.8)}
	local ELBOW=2.5
	local function wire(self,from,way)
		local p,n
		if self.feel then p,n=self.feel(from+up*1.9,way*9) end
		if not p then p,n=from+way*4,-way end
		p,n=p*flat+up*from.Y,level(n,-way)
		-- Room for its elbows. It does not go right into a corner.
		if self.feel then
			for i=-1,1,2 do
				local along=up:Cross(n)*i
				local q=self.feel(p+n*.6+up*1.9,along*ELBOW)
				if q then p-=along*(ELBOW-((q-p)*flat):Dot(along)) end
			end
		end
		return p,n
	end
	-- Which side it goes for next. Never one it is still on.
	local function side4(seed,k) return (k+(if hash(seed,k,91)<.45 then 1 else 0))%4 end
	local SLOT=1.22
	function place.Caged(self,s,now,e,fresh)
		local from=self.core
		local near=s.attend and ((s.attend-from)*flat).Magnitude<=Acts.Wary
		local perch=self.perch
		if not perch then
			perch={}
			self.perch=perch
		end
		-- The blows are the server's, because the gate is. When it takes the
		-- next one away the thing has stopped, and that is not a rest.
		if s.blow then perch.told=true end
		local state=if near then "Still" elseif s.blow then "Gate" elseif perch.told or e>=Acts.Frenzy then "Hushed" else "Frenzy"
		if perch.state~=state then perch.state,perch.point=state,nil end
		if state=="Still" or state=="Hushed" then
			local p,n=perch.point,perch.normal
			if not p or now>=perch.again then
				-- It follows you round, but only when you have gone too far
				-- for it to reach, and then all at once.
				-- With nobody there it is the way out that it listens at.
				local way=level(if state=="Still" then s.attend-from elseif s.gate then s.gate.Position-from else s.cframe.LookVector,V(0,0,-1))
				local a,b=wire(self,from,way)
				perch.again=now+.4
				if not p or (a-p).Magnitude>2.1 then
					perch.point,perch.normal=a,b
					p,n=a,b
				end
			end
			return (p+n*1.34-from)*flat,if self.reduced then 6 else 13,-n
		elseif state=="Frenzy" then
			local slot=if self.reduced then SLOT*2 else SLOT
			local k=floor(now/slot)
			if perch.k~=k or not perch.point then
				local a=side4(self.seed,k)*PI/2+(hash(self.seed,k,93)-.5)*.8
				perch.k,perch.t,perch.last=k,k*slot,perch.normal
				perch.point,perch.normal=wire(self,from,s.cframe:VectorToWorldSpace(V(sin(a),0,-cos(a)))*flat.Unit)
			end
			-- It is flung back off one side before it has turned to the next.
			local quick=if self.reduced then 6 else 17
			return (perch.point+perch.normal*1.42-from)*flat,quick,-(if perch.last and now-perch.t<1.4/quick then perch.last else perch.normal)
		end
		if not perch.point then
			if s.gate then perch.point,perch.normal=s.gate.Position*flat+up*from.Y,level(-s.gate.LookVector,V(0,0,1))
			else perch.point,perch.normal=wire(self,from,level(s.cframe.LookVector,V(0,0,-1))) end
		end
		-- The moment its shoulder arrives. In between it stands and hears
		-- whether anything has given.
		local t=now-s.blow
		perch.t=t
		perch.wind=ease(t,-1.25,-.40)*(1-ease(t,-.16,0))
		perch.drive=ease(t,-.14,0)*(1-ease(t,.55,1.1))
		-- Thrown at it, the shoulder is a stud further out than the feet are.
		-- Side on when it gets there. The right shoulder is the higher one.
		local far=(from+self.astray-perch.point):Dot(perch.normal)>3.2
		return (perch.point+perch.normal*(1.80+.95*perch.wind+.34*perch.drive)-from)*flat,if t>-.2 and t<.1 then 14 else 5,
			if far then -perch.normal else up:Cross(-perch.normal)
	end
	-- Both arms down in front of it. Ten studs is not a lot of room for
	-- something this long to turn round in.
	local function gather(self)
		local base,turn=self.base,self.base.Rotation
		for i=1,2 do
			local s2=self.limbs[i].side
			self.hold[i]={frame=palm(base*V(s2*.45,1.75,-.75),turn*V(-s2*.1,-1,-.25),turn*V(s2*.6,0,-1)),rate=40,free=true,
				curl=.7,hook=.8,spread=1.2,pole=turn*V(s2*.45,-.3,1)}
		end
	end
	function act.Caged(self,q,e,now,s)
		local perch=self.perch
		local base,turn=self.base,self.base.Rotation
		local state=perch.state
		local n=perch.normal
		local D=clamp((base.Position-perch.point):Dot(n),.9,6)
		if state=="Still" or state=="Hushed" then
			take(q,pressed)
			-- One ear flat on the wire. The other is no use to it now.
			local side=self.earSide or (if self.seed%2==0 then 1 else -1)
			self.earSide=side
			q.hw=side*1.52
			q.hr=side*.05
			local lean=clamp(D-1.34,-.4,.5)
			q.hz=-(1.34+lean-.45)
			q.hx=side*.06
			q.z-=.4*lean
			for i=1,if D<2.7 then 2 else 0 do
				-- Through it to the second knuckle, and hooked down over it.
				local s2=self.limbs[i].side
				local lift=if s2==side then 6.85 else 3.85
				self.hold[i]={frame=palm(perch.point+n*.80+turn*V(s2*(if s2==side then 1.02 else 1.16),0,0)+up*(base.Position.Y+lift-perch.point.Y),
					turn*V(-s2*.10,.20,-1),up),rate=15,still=true,free=true,curl=.98,hook=.86,spread=1.22,
					pole=turn*V(s2,-.25,.7)}
			end
			self.tempo=0
			return pressed,"pressed",.30
		elseif state=="Gate" then
			local t=perch.t
			take(q,shoulder)
			local drive,wind=perch.drive,perch.wind
			-- Behind the shoulder, then all of it into the shoulder.
			q.b0-=.20*drive-.14*wind
			q.b3-=.42*drive-.26*wind
			q.x+=.34*drive-.30*wind
			q.hx+=.30*drive-.34*wind
			q.y-=.24*wind
			q.shrug+=.28*wind
			q.hr=.34*wind-.62*drive
			q.hw=-.55+.35*drive
			q.hp=-.34*drive
			q.jaw=.50+.55*pulse(t,-.05,.03,.45)
			if not self.reduced then q.x+=.07*sin(t*52)*exp(-max(0,t)*9)*(if t>0 then 1 else 0) end
			-- Afterwards it listens to the metal.
			local listen=ease(t,1.1,1.5)*(1-ease(t,-1.6,-1.3))
			q.hr-=.35*listen
			q.hx+=.18*listen
			-- The near arm is folded away. The far one has hold of a bar.
			self.tempo=0
			if D>3 then
				gather(self)
				return shoulder,"shoulder",.22
			end
			local grab=palm(perch.point+n*.55+turn*V(0,0,-1.35)+up*(base.Position.Y+4.9-perch.point.Y),turn*V(1,.25,-.05),turn*V(-.2,1,0))
			self.hold[2]={frame=grab,rate=16,still=true,free=true,curl=1.05,hook=.9,spread=1,pole=turn*V(-.3,-1,.5)}
			self.hold[1]={frame=palm(base*V(.10,2.95,-1.05),turn*V(-.9,.35,-.2),turn*V(.2,.5,-1)),rate=14,free=true,curl=1.1,hook=1,spread=.8,
				pole=turn*V(-.7,-1,-.1)}
			return shoulder,"shoulder",.22
		end
		-- All of it at the wire at once, and then somewhere else.
		self.limit=-(D-.60)
		self.brisk=true
		if D<4.7 then
			for i=1,2 do
				local s2=self.limbs[i].side
				local pull=if self.reduced or D>2 then 0 else .13*(sin((now-perch.t)*TAU*4.6)*(s2*.6+.4))
				self.hold[i]={frame=palm(perch.point+n*(.78+pull)+turn*V(s2*1.32,0,0)+up*(base.Position.Y+6.0-.7*hash(self.seed,perch.k or 0,94+s2)-perch.point.Y),
					turn*V(-s2*.12,.45,-1),turn*V(0,1,.45)),rate=30,still=true,free=true,curl=1.0,hook=.9,spread=1.3,
					pole=turn*V(s2*.7,-.6,.9)}
			end
		end
		self.tempo=0
		self.shallow=.4
		if D<3.5 then
			take(q,cling)
			local t=now-perch.t
			local shake=if self.reduced then 0 else 1
			local beat5=sin(t*TAU*4.6)
			-- The hands get there first and drag the rest of it in after them.
			q.hz=max(-(D-.70),-1.5)+.16*shake*beat5
			q.z-=.22*max(0,beat5)*shake
			q.hr=.55*sin(now*17+self.seed)*shake
			q.hw=.50*sin(now*13.3)*shake
			q.t3=.20*sin(now*11)*shake
			q.b3=.16*sin(now*14.7+1)*shake
			q.jaw=1.15+.40*abs(sin(now*9))*shake
			-- And a foot, because it would climb if it could.
			local kick=self.limbs[3+perch.k%2]
			self.hold[kick.key]={frame=C(perch.point+n*.20+turn*V(kick.side*.75,0,0)+up*(base.Position.Y+1.95-perch.point.Y))*turn*R(1.25,-kick.side*.3,0),
				rate=22,still=true,heel=.35,low=.5,pole=turn*V(kick.side*1,.3,-.8)}
			return cling,"cling",.09
		end
		if base.LookVector:Dot(-n)<.8 then
			-- Round first, reared up. There is no room to turn at full stretch.
			gather(self)
			take(q,cling)
			q.hz=-.62
			q.jaw=1.35
			return cling,"cling",.09
		end
		take(q,postures.gallop)
		q.jaw=1.2
		q.hr=.4*sin(now*19)*(if self.reduced then 0 else 1)
		q.hz=max(q.hz,-(D-.75))
		return postures.gallop,"dash",.08
	end

	-- Beside them -----------------------------------------------------------------
	-- What it is listening for is a face, and the face is right there. It bends
	-- down out of the dark and puts the side of its head next to it.
	local bowed=post{y=2.94,z=1.30,p0=.45,p1=.80,p2=1.15,p3=1.40,shrug=.16,
		hy=4.3,hz=-1.5,hp=.0,jaw=.34,tall=1,
		fx=.70,fz=.72,heel=.10,elbow=V(.55,.0,1),knee=V(.42,.0,-1)}
	local CLOSE,LOW,HIGH=5.2,1.9,5.8
	local upright=act.Listen
	function act.Listen(self,q,e,now,s)
		local f=s.attend and self.base:PointToObjectSpace(s.attend)
		local gap=f and (f*flat).Magnitude or 99
		if e<.30 or gap>CLOSE or gap<.8 or f.Y<LOW or f.Y>HIGH then return upright(self,q,e,now,s) end
		take(q,bowed)
		local yaw,side,w=ear(self,now,s.attend)
		local way=level(-f,V(0,0,1))
		local near=1.92
		q.hx=clamp(f.X+way.X*near,-1.3,1.3)
		q.hy=clamp(f.Y-.21,2.2,5.6)
		q.hz=clamp(f.Z+way.Z*near,-3.0,-.7)
		q.hw,q.hr=yaw,side*.10*w
		q.x=q.hx*.45
		-- Hung from the skull again, as far down as its legs will let it.
		local seat=V(q.x,q.hy+.05,q.hz+.64)
		local k=clamp((q.hy-2.6)/2.4,0,1)
		q.p0,q.p1,q.p2,q.p3=1.05-.72*k,1.38-.70*k,1.64-.58*k,1.72-.40*k
		q.y,q.z=0,0
		hang(q,seat.Y-.83*cos(q.p3),seat.Z+.83*sin(q.p3))
		q.y,q.z=clamp(q.y,1.9,3.8),clamp(q.z,-.4,1.7)
		return bowed,"bowed",.85
	end

	-- Over them -------------------------------------------------------------------
	-- Its hands are on the floor either side and its face is where theirs is.
	-- It is not looking at them. It is listening to hear who will come.
	local arch=post{y=3.5,z=.8,p0=1.03,p1=1.48,p2=1.97,p3=2.3,shrug=.30,
		hy=2.7,hz=-2.3,hp=-1.36,jaw=.34,
		ax=1.42,az=-2.55,arch=.22,fx=.94,fz=.62,heel=.16,elbow=V(1,.30,.42),knee=V(.55,.05,-1)}
	local FAR=2.25
	function place.Loom(self,s,now,e,fresh)
		if not s.face then return O,6,nil end
		local gap=(s.face-self.core)*flat
		local way=level(s.cframe.LookVector,V(0,0,-1))
		if gap.Magnitude>.9 then way=gap.Unit end
		local step=gap-way*FAR
		if step.Magnitude>2 then step=step.Unit*2 end
		return step,6,way
	end
	function act.Loom(self,q,e,now,s)
		take(q,arch)
		local f=self.base:PointToObjectSpace(s.face or self.base*V(0,1.25,-FAR))
		f=V(clamp(f.X,-.8,.8),clamp(f.Y,.45,3.4),clamp(f.Z,-3.1,-1.3))
		local k=clamp((f.Y-.5)/2.8,0,1)
		q.p0,q.p1,q.p2,q.p3=1.22-.67*k,1.70-.75*k,2.16-.71*k,2.46-.56*k
		if s.attend then
			local yaw,side,w=ear(self,now,s.attend)
			q.hw=yaw
			q.hr=side*.14*w
			-- It lifts that side to hear, and does not lift the face.
			q.b3=-side*.07*w
		else
			local j=beat(self.seed+7,now,.34)
			q.hw=(hash(self.seed,j,96)-.5)*.7
		end
		local turn=R(0,q.hw,0)*R(q.hp,0,0)*R(0,0,q.hr)
		local head=f-turn*(Pose.Face.Unit*(Pose.Face.Magnitude+(s.gap or .16)))
		q.hx,q.hy,q.hz=head.X,head.Y,head.Z
		q.x=head.X*.5
		local seat=V(0,head.Y+.36,head.Z+.60)
		hang(q,seat.Y-.83*cos(q.p3),seat.Z+.83*sin(q.p3))
		q.y=min(q.y,3.86)
		local shape=self.archway
		if not shape then
			shape=table.clone(arch)
			self.archway=shape
		end
		shape.az=clamp(f.Z-.35,-2.9,-1.9)
		if seat.Y>3.75 then
			-- They are up on their knees. The hands hang either side of them.
			for i=1,2 do
				local l=self.limbs[i]
				self.hold[i]={frame=palm(self.base*V(f.X+l.side*1.02,f.Y+.15,f.Z+.25),self.base.Rotation*V(l.side*-.10,-.92,-.35),self.base.Rotation*V(l.side,-.05,-.15)),
					rate=8,curl=.55,hook=.75,spread=1.35}
			end
		end
		return shape,"loom",.55
	end

	-- In step ---------------------------------------------------------------------
	-- Bolt upright. Its arms do not swing, because it has only copied the feet.
	local shade=post{y=3.95,z=.08,p0=0,p1=.03,p2=.13,p3=.28,shrug=-.22,
		hy=7.02,hz=-.84,hp=-.08,jaw=.34,tall=1,
		fx=.30,fz=.06,heel=.03,elbow=V(.22,0,1),knee=V(.10,0,-1)}
	-- How long its foot stays up after yours has come down.
	local LATE=.46
	function act.Shadow(self,q,e,now,s)
		take(q,shade)
		local side=if self.seed%2==0 then 1 else -1
		if self.travel>.002 then
			self.walked=now
			self.halt=nil
		elseif not self.halt and self.walked and now-self.walked>.05 then
			self.halt=now
			-- One foot finishes the step it was on. The other is the one too
			-- many: whichever has furthest to go, or else whichever is behind.
			local a,b=self.limbs[3],self.limbs[4]
			if a.down and b.down then
				local base=self.base
				self.late=if base:PointToObjectSpace(a.frame.Position).Z>=base:PointToObjectSpace(b.frame.Position).Z then 3 else 4
				self.last=self.late
			else self.last=if a.down then 4 elseif b.down then 3 elseif a.u<b.u then 3 else 4 end
		end
		local still=if self.halt then now-self.halt else -1
		self.hang=if still>=0 and still<LATE then self.last else nil
		-- The same steps as whoever is in front, at the same moments.
		if s.beside and self.speed>1 and s.stride then
			self.cadence=clamp(s.stride,2.6,9)
			local gap=(s.beside-self.phase+.5)%1-.5
			self.phase+=gap*(1-exp(-5*self.dt))
		end
		-- A step that long needs a little give in the knees.
		q.y-=.20*self.moving
		q.hy-=.10*self.moving
		local more=if still<0 then 0 elseif self.reduced then ease(still,.8,2) else ease(still,1.05,1.12)
		q.hr=side*(.40+.44*more)
		q.hw=side*.10*more
		q.hx=side*-.05
		if s.attend and still>1.8 then
			local yaw,near,w=ear(self,now,s.attend)
			q.hw+=(yaw-q.hw)*w
		end
		return shade,"shade",.95
	end

	-- Taking them home ------------------------------------------------------------
	-- Bent forward on two legs, one arm out behind it and somebody on the end.
	local tow=post{y=2.98,z=.46,p0=.66,p1=.92,p2=1.18,p3=1.30,t0=.18,t3=.86,b3=.10,shrug=.20,
		hy=4.12,hz=-1.92,hp=-.12,hr=-.20,jaw=.62,tall=1,
		fx=.66,fz=.22,heel=.20,elbow=V(.5,-.2,1),knee=V(.45,.05,-1)}
	function act.Haul(self,q,e,now,s)
		take(q,tow)
		local base=self.base
		local a=self.phase*TAU
		-- It throws itself at each step and the weight comes after.
		local pull=self.moving*(.5+.5*sin(a*2+.6))
		q.z-=.20*pull
		q.hz-=.24*pull
		q.p1+=.08*pull
		q.b0+=.07*sin(a)*self.moving
		q.hr+=.10*sin(a)*self.moving
		local behind=if s.load then level(s.load-base.Position,-base.LookVector) else -base.LookVector
		-- Its left hand. The right one still has the band on it, and ticks.
		if behind:Dot(-base.LookVector)<.25 then behind=level(behind-base.LookVector*1.2,-base.LookVector) end
		local wrist=base.Position+behind*1.95-base.RightVector*.62+up*(1.72+.10*pull)
		local grip=palm(wrist,base.RightVector*.75-up*.45+behind*.55,up*.75+behind*.55-base.RightVector*.2)
		self.hold[2]={frame=grip,rate=18,free=true,curl=1.26,hook=1.06,spread=.86,pole=-base.RightVector*.7-up*.3+behind*.2}
		self.towing=behind
		if s.attend then
			local yaw,near,w=ear(self,now,s.attend)
			q.hw+=yaw*.7*w
			q.hr+=near*.16*w
		else idle(self,q,now,.6) end
		return tow,"tow",.45
	end

	-- In a doorway ----------------------------------------------------------------
	-- It has hold of the frame, and that is the real one: a wall that stops within
	-- reach, with its fingers round the end of it. If the server has only been able
	-- to say which door, it goes over to the side when it has done with getting up.
	local HIGH,SPAN,BESIDE=6.1,7.6,2.9
	local SETTLED=2.05
	-- Every one of them has an iron upright let into the end of the wall. It is only
	-- drawn, and this is how far it stands out into the room.
	local LIP=.19
	local function jamb(self,s)
		local from,d=self.core,self.jamb
		local look=level(s.cframe.LookVector,V(0,0,-1))
		local now,tries=self.clock or 0,0
		if d and (d.from-from).Magnitude<.4 then
			if now<d.again then return if d.at then d else nil end
			if d.look:Dot(look)>.94 then
				if d.at then return d end
				-- It is still turning to face it, perhaps. After that there is none.
				if d.tries>=3 then return nil end
				tries=d.tries+1
			end
		end
		d={from=from,look=look,tries=tries,again=now+.35}
		self.jamb=d
		if not self.feel then return nil end
		local eye=from+up*(HIGH-1.6)
		local right=look:Cross(up)
		local spare=if self.seed%2==0 then -1 else 1
		local best
		for i=0,11 do
			local way=R(0,i*PI/6,0)*look
			local p,n=self.feel(eye,way*SPAN)
			if not p then continue end
			n=level(n,-way)
			local gap=(eye-p):Dot(n)
			if gap<1.2 or gap>6.7 then continue end
			for turn=-1,1,2 do
				-- Along it, the way it is looking, to where it stops.
				local t=up:Cross(n)*turn
				if t:Dot(look)<.3 then continue end
				local function wall(far)
					local q=self.feel(eye+t*far,-n*(gap+.5))
					return q~=nil and abs((eye-q):Dot(n)-gap)<.4
				end
				local a,b=clamp((p-eye):Dot(t),-.6,2.6),nil
				if not wall(a) then continue end
				while a<3.5 do
					if wall(a+.45) then a+=.45 else b=a+.45 break end
				end
				if not b then continue end
				for _=1,4 do
					local mid=(a+b)*.5
					if wall(mid) then a=mid else b=mid end
				end
				local side=if (-n):Dot(right)>=0 then 1 else -1
				local far=gap+.6*abs(a)+(if side==spare then .3 else 0)
				if not best or far<best then
					best=far
					d.at,d.n,d.t,d.gap,d.along,d.side=eye-n*gap+t*a,n,t,gap,a,side
					-- Its feet, a little behind the end of the wall and beside it.
					d.move=-n*clamp(gap-BESIDE,-.8,3.3)+t*clamp(a-1.9,-1.1,.7)
				end
			end
		end
		return if d.at then d else nil
	end
	-- Where the wrist goes, given how high its shoulder is by now.
	local function hold(self,d,e,rate)
		local l=self.limbs[if d.side==1 then 1 else 2]
		if not l.socket then return end
		local floor=self.base.Position.Y
		-- Once on the way up, and then where it is going to stay.
		local climb=if self.stands==false then 0 elseif self.rising then ease(e,.40,.72) else 1
		local high=2.75+(HIGH-2.75)*climb
		local off=if self.rising then .55*sin(PI*climb) else 0
		local wrist=d.at*flat+d.t*(LIP-.70)+d.n*(.21+off)+up*(floor+high)
		if (wrist-l.socket).Magnitude>Pose.Reach-.12 then return end
		-- One finger at a time, and not often.
		local k=beat(self.seed+9,self.clock or 0,.8)
		local tap=if hash(self.seed,k,97)<.35 then .16 else 0
		self.hold[l.key]={frame=palm(wrist,d.t+up*.10,d.n),rate=rate,still=true,free=true,
			curl=1.02-tap,hook=.66+tap,spread=1.32,pole=d.n*.5-up*.75-d.t*.45}
		return true
	end
	local function lean(q,side,much)
		-- The weight is on that arm. The head comes round the end of the wall.
		q.x+=side*.24*much
		q.b0+=side*.035*much
		q.b3+=side*.15*much
		q.t3+=side*.12*much
		q.z-=.10*much
		q.hz-=.10*much
	end
	local function doorway(self,s,now,e)
		-- An act on its own stage has no doors in it.
		if not self.stands or not self.told then return O,14,nil end
		self.clock=now
		local d=jamb(self,s)
		if not d then return O,14,nil end
		local move=d.move*flat
		if move.Magnitude<.9 or e<SETTLED and self.astray.Magnitude<.05 then return O,14,nil end
		return move,if self.reduced then 1.2 else 1.75,nil
	end
	place.Siege,place.Lurk=doorway,doorway
	local function frame(name)
		local plain=act[name]
		act[name]=function(self,q,e,now,s)
			self.clock=now
			local d=if s.tall and self.told then jamb(self,s) else nil
			self.doorSide=if d then d.side else nil
			local posture,key,blend=plain(self,q,e,now,s)
			if d and key~="bowed" and hold(self,d,e,if self.rising then 16 else 9) then lean(q,d.side,if self.rising then ease(e,.4,.95) else 1) end
			return posture,key,blend
		end
	end
	frame("Siege") frame("Lurk") frame("Listen")

	-- Round somebody ---------------------------------------------------------------
	-- There is something in its way, and it is warm, and it has made no sound. The
	-- hand on that side comes up off the floor and goes over them without quite
	-- arriving, for as long as it takes the rest of it to get by.
	local function feeling(name)
		local plain=act[name]
		act[name]=function(self,q,e,now,s)
			local posture,key,blend=plain(self,q,e,now,s)
			local base=self.base
			if not s.touch or not base or self.rush or posture.tall>.5 then self.touchSide=nil return posture,key,blend end
			local to=base:PointToObjectSpace(s.touch)
			local range=(to*flat).Magnitude
			if range>6.2 or range<1.2 or to.Z>2.6 then self.touchSide=nil return posture,key,blend end
			local side=self.touchSide
			if not side or abs(to.X)>1.1 then side=if to.X>=0 then 1 else -1 end
			self.touchSide=side
			local l=self.limbs[if side==1 then 1 else 2]
			if not l.socket then return posture,key,blend end
			local out=level(l.socket-s.touch,V(0,0,1))
			local across=up:Cross(out)
			-- Up past the chest to the face, and not in one go.
			local k=beat(self.seed+13,now,1.7)
			local high=s.touch.Y-base.Position.Y-.62+.6*hash(self.seed,k,98)
			local over=(hash(self.seed,k,99)-.5)*.9
			local wrist=s.touch*flat+out*1.42+across*over+up*(base.Position.Y+high)
			self.hold[l.key]={frame=palm(wrist,up*.96-out*.16+across*(-over*.5),out),rate=9,free=true,round=s.touch,
				curl=.16,hook=.34,spread=1.55,pole=base:VectorToWorldSpace(V(side*.8,.9,.5))}
			-- The skull comes round to that side after it.
			q.hw+=side*-.38
			q.hr+=side*.20
			return posture,key,blend
		end
	end
	feeling("Prowl") feeling("Investigate") feeling("Search")
end

return Acts
