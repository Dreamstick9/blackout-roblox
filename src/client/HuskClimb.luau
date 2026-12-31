--!nonstrict
-- The Climb. What it does on the outside of a lift, on the roof of one, and on its
-- way in. Like everything in HuskActs these are functions of the server's clock,
-- its marker and what somebody lends:
--   car             the lift. Its floor in the middle of the sill, +Z going in
--   gapL, gapR      studs of nothing either side of the middle of the gate, now
--   arm, due, wind  which arm is drawn back, 1 or -1, when it comes, and how long
--                   it is held there first
--   pinch           when a leaf last went home on an arm of it
--   attend          who it is all for
--   blow            when it last brought both hands down on the roof
--   step, stepped   how much of it is over the sill, and since when
-- Marks are in real studs in the frame of the lift. The body is solved at the size
-- it was sculpted and is made bigger afterwards, all of it about its own feet, so a
-- mark is brought in by as much before a hand is sent there.
local Pose=require(script.Parent.HuskPose)
local Climb={}
local V,C,R=Vector3.new,CFrame.new,CFrame.Angles
local up,O=Vector3.yAxis,Vector3.zero
local sin,cos,exp,abs,min,max,floor,clamp,atan2,sqrt=math.sin,math.cos,math.exp,math.abs,math.min,math.max,math.floor,math.clamp,math.atan2,math.sqrt
local PI=math.pi
local palm=Pose.palm
-- What the leaves are made of, from the middle of it, and what lies a palm on that.
Climb.Leaf=.1
local PALM=Climb.Leaf+.2
-- Where it stands at the gate, and at the hatch: from the middle of the one, and
-- how far back from the middle of the other its feet are.
local SILL,BACK=1.9,3.5
-- Nothing of its head goes between two leaves nearer than this, and no arm.
local HEAD,WRIST=1.12,.55
Climb.modes={ClimbDoor=true,ClimbRoof=true,ClimbHatch=true,ClimbSill=true,ClimbDive=true}

-- Which way an elbow goes for an arm to be through the gap and not through a leaf.
-- Its two ends are given, so the elbow is somewhere on a ring. from is outside and
-- to is in, all in the frame of the lift. high is about how far up it would like to
-- be, and x is the side it would like to keep to, if it matters. Every frame, for
-- two arms, so it is all plain numbers. low: down and out of the way instead, for
-- somebody who has their face in there.
local ring={}
for i=0,9 do ring[i+1]={cos(i*PI/5),sin(i*PI/5)} end
local THICK=.17
local TURN,SLIP=cos(.2),sin(.2)
local function bend(limb,from,to,l,r,k,high,x,dt,low)
	local U,F=Pose.Upper*k,Pose.Fore*k
	local fx,fy,fz,tx,ty,tz=from.X,from.Y,from.Z,to.X,to.Y,to.Z
	local vx,vy,vz=tx-fx,ty-fy,tz-fz
	local span=max(.01,sqrt(vx*vx+vy*vy+vz*vz))
	vx/=span vy/=span vz/=span
	local d=clamp(span,abs(U-F)+.02,U+F-.004)
	local along=(U*U-F*F+d*d)/(2*d)
	local out=sqrt(max(0,U*U-along*along))
	-- Toward them, square to the arm, and across that.
	local ax,ay,az=-vx*vz,-vy*vz,1-vz*vz
	local n=sqrt(ax*ax+ay*ay+az*az)
	if n<.05 then ax,ay,az,n=-vx*vy,1-vy*vy,-vz*vy,max(.01,sqrt(1-vy*vy)) end
	ax/=n ay/=n az/=n
	local bx,by,bz=vy*az-vz*ay,vz*ax-vx*az,vx*ay-vy*ax
	local mx,my,mz=fx+vx*along,fy+vy*along,fz+vz*along
	local lo,hi=THICK-l,r-THICK
	local was=limb.bent
	local stay,deep=if low then .10 else .18,if low then .03 else .06
	local wx,wy,wz=0,0,0
	if was then wx,wy,wz=was.X,was.Y,was.Z end
	local U0,V0,cost
	local function try(u,v)
		local px,py,pz=ax*u+bx*v,ay*u+by*v,az*u+bz*v
		local ex,ey,ez=mx+px*out,my+py*out,mz+pz*out
		local c=abs(ey-high)*.05-min(1.2,ez)*deep+max(0,(fx-ex)*x)*.10
		if was then c+=stay*(1-px*wx-py*wy-pz*wz) end
		-- It goes by the end of the leaf before the elbow, or after it.
		local at
		if ez<.06 then
			c+=.12
			if tz>0 and ez<0 then at=ex+(tx-ex)*ez/(ez-tz) end
		elseif fz<0 then at=fx+(ex-fx)*fz/(fz-ez) end
		if at then c+=3*max(0,lo-at,at-hi) end
		if not cost or c<cost then U0,V0,cost=u,v,c end
	end
	for _,row in ring do try(row[1],row[2]) end
	local u,v=U0,V0
	try(u*TURN-v*SLIP,u*SLIP+v*TURN)
	try(u*TURN+v*SLIP,v*TURN-u*SLIP)
	local best=V(ax*U0+bx*V0,ay*U0+by*V0,az*U0+bz*V0)
	local now=if was then was:Lerp(best,1-exp(-45*dt)) else best
	limb.bent=if now.Magnitude<.2 then best else now.Unit
	return limb.bent
end

function Climb.install(act,place,kit)
	local ease,pulse,hash,beat,take,hang=kit.ease,kit.pulse,kit.hash,kit.beat,kit.take,kit.hang
	local post,postures=kit.post,kit.postures

	-- The lift, if nobody has lent one: it is at the gate of it, looking in.
	local function lift(self,s) return s.car or self.base*R(0,PI,0)*C(0,0,SILL) end
	local function marks(self,s)
		local car,base,k=lift(self,s),self.base,s.size or 1
		return function(x,y,z) return base*(base:PointToObjectSpace(car*V(x,y,z))/k) end,
			function(x,y,z) return car:VectorToWorldSpace(V(x,y,z)) end,
			function(p) return base:PointToObjectSpace(car*p)/k end,
			-- And where a joint of it really is in there.
			function(p) return car:PointToObjectSpace(base*(base:PointToObjectSpace(p)*k)) end
	end
	local function keep(self,i,frame,rate,row)
		row=row or {}
		row.frame,row.rate,row.still,row.free,row.deep,row.low=frame,rate,true,true,true,row.low or -99
		self.hold[i]=row
		return row
	end
	-- Hang the trunk from where the neck begins. q.x, y, z are wherever that leaves it.
	local function under(q,seat)
		q.y,q.z=0,0
		hang(q,seat.Y-.83*cos(q.p3),seat.Z+.83*sin(q.p3))
		q.x=seat.X
	end
	-- How far round a head may lie and still go between two things this far apart.
	local function roll(w)
		local r=0
		for _=1,8 do
			local more=r+.2
			if .98*cos(more)+2.05*sin(more)>w-.42 then break end
			r=more
		end
		return r
	end

	-- In the gate -------------------------------------------------------------------
	-- Its feet are on the ledge outside with the shaft at its back, and there are three
	-- studs of that. One arm is through over its head and one under its chin, because
	-- there is never room for them beside it.
	local cling=post{y=2.4,z=.4,p0=.10,p1=.20,p2=.42,p3=.66,shrug=.18,
		hy=4.2,hz=-1,jaw=1.0,tall=1,
		fx=1.3,fz=-.9,heel=.7,elbow=V(1,.1,-.6),knee=V(1,.5,.2)}
	local function mouth(s)
		local l,r=s.gapL or 1.2,s.gapR or 1.2
		return l,r,l+r,(r-l)*.5
	end
	function place.ClimbDoor(self,s,now,e,fresh)
		local _,_,w,mid=mouth(s)
		local car=s.car
		local into=if car then car:VectorToWorldSpace(V(0,0,1)) else s.cframe.LookVector
		-- It goes along behind them to wherever there is most room.
		return (if car then car:VectorToWorldSpace(V(mid*(if w<.3 then 0 else 1),0,0)) else O),7,into
	end
	function act.ClimbDoor(self,q,e,now,s)
		take(q,cling)
		self.brisk=true
		local at,way,mark,real=marks(self,s)
		local l,r,w,mid=mouth(s)
		local reduced=self.reduced
		local live=if reduced then 0 else 1
		-- It throws its weight at it, stops, and throws it again.
		local k=floor(now*1.15)
		local t=now*1.15-k-.25*hash(self.seed,k,101)
		local heave=pulse(t,.02,.22,.80)*(.6+.4*hash(self.seed,k,102))
		local shake=(.6*sin(now*39)+.4*sin(now*57+1))*heave*live
		-- Shut on its arm. All of it comes out of the gate, and for as long as that hurts it is
		-- out there with its head back and leaves them alone.
		local gone=if s.pinch then now-s.pinch else 9
		local sore=ease(gone,0,.07)*(1-ease(gone,1.25,1.9))
		local come=ease(w,HEAD,2.3)*(1-sore)
		local more=ease(w,3.2,5.2)*(1-sore)

		-- Which of them is coming, and how far that has got.
		local arm=if s.arm and s.arm~=0 and s.due then s.arm else nil
		local since=if arm then now-s.due else 0
		local drawn=if arm then ease(since,-(s.wind or .7),-(s.wind or .7)*.35)*(1-ease(since,.03,.11)) else 0
		local thrown=if arm then ease(since,-.01,.06)*(1-ease(since,.30,.62)) else 0
		local prey=s.attend and lift(self,s):PointToObjectSpace(s.attend) or V(mid,3,6)

		-- It goes after an arm as far as it has to.
		local lunge=thrown*clamp((prey.Z-3.2)/2,0,1)
		local mouthX=if w>HEAD then clamp(mid+.10*sin(now*1.7),HEAD*.5-l,r-HEAD*.5) else mid
		heave*=1-sore
		local z=-1.30+1.36*come+.62*more+.13*heave*come+.35*lunge*come-.16*drawn-.35*sore
		-- With room for its shoulders it is half way in already.
		q.p1+=.22*more q.p2+=.32*more q.p3+=.34*more
		local head=V(mouthX,5.15-.45*more+.10*heave,z+.55*more)
		local seat=V(mouthX+.12*sin(now*.9),5.98-.35*more,-1.24+.64*come+1.35*more+.12*heave+.28*lunge-.08*drawn)
		local h,n=mark(head),mark(seat)
		q.hx,q.hy,q.hz=h.X,h.Y,h.Z
		under(q,n)
		-- A cheek first, as far over as there is room to lay it.
		local side=if self.seed%2==0 then -1 else 1
		local lay=min(1.15,roll(w))
		local toward=clamp(atan2(prey.X-head.X,max(1,prey.Z-head.Z)),-.7,.7)
		q.hr=side*lay*(1-.6*drawn)+.05*shake
		q.hw=-toward*(.35+.65*drawn)*come+side*.34*come*(1-drawn)+.04*shake
		q.hp=-.10-.16*come+.20*heave*come+.42*sore
		q.hr+=.16*sin(now*23)*sore*live
		q.jaw=.95+.45*heave+.55*drawn*(1-.3*heave)+.12*sin(now*7.3)*live+.5*sore
		-- One shoulder ahead of the other, or they would never go in.
		local thin=1-ease(w,1.6,3.4)
		-- It leads with the right. If it is the other one that is wanted it comes round.
		local busy=if arm==-1 then max(drawn,thrown) else 0
		q.t3=.55*thin*(1-busy)-.68*busy+(if arm==1 then .25*thrown else 0)+.05*shake
		q.b3=.20*thin*(1-busy)
		q.b0=-.08*thin*(1-busy)
		q.shrug+=.16*heave

		-- A gate that is being slammed on them. They come out before it gets there.
		local g=self.gate or {w=w,by=0}
		self.gate=g
		g.by+=((w-g.w)/max(self.dt,.001)-g.by)*(1-exp(-20*self.dt))
		g.w=w
		local shutting=max(0,-g.by)
		local open=(w-min(.7,shutting*.14))*(1-sore)
		local K=s.size or 1
		for i=1,2 do
			local limb=self.limbs[i]
			local s2=limb.side
			-- Its right hand is on the leaf at the left, for somebody looking out.
			local x=-s2
			local edge=if x<0 then -l else r
			local shut=abs(edge)<.14
			local high=s2==1
			-- The upper one is through as soon as there is a way through. The lower has the
			-- end of the leaf in its fingers until there is room for the two of them.
			local through=if high then ease(open,WRIST,1.02) else ease(open,1.8,2.3)
			local from=limb.socket and real(limb.socket) or V(mid+x*.9,5.6,-1)
			local lift=0
			if shut and w>.7 then
				-- That one is home. It beats on it.
				lift=.75*pulse((now*2.7+(if high then .5 else 0))%1,.05,.55,.72)
			end
			-- Flat on the steel, with the fingers through it.
			local wrist=V(edge+x*(1.72+.05*heave),if high then 7.45 else 1.95,PALM+lift)
			local fingers=V(x,if high then .55 else -.18,.02)
			local back=V(0,.12*lift,1)
			local curl,hook,spread=.05+.16*heave,.22+.20*heave,1.42
			local rate=if shut then 34 else 26
			-- About how high the elbow would be if it had the choosing of it.
			local crook=if high then 7.7 else 2.6
			if through<1 then
				-- Edge on through what is left, and then both of them on the outside, by turns.
				local out=V(edge+x*(if high then .8 else 1.1),if high then 6.3 else 3.6,-.62)
				local hooked=if high then 0 else ease(open,.62,.95)
				if through<.3 and hooked<1 then
					local b=(now*2.3+(if high then .5 else 0))%1
					out+=V(0,.55,-.55)*pulse(b,.05,.55,.72)
				end
				local a,b=ease(through,.05,.45),ease(through,.55,1)
				local gate=V(mid,if high then 6.6 else 3.9,-.5+.9*b)
				wrist=out:Lerp(gate,a):Lerp(wrist,b)
				fingers=V(x*.2*(1-a),.8-.8*a,.1+.9*a):Lerp(fingers,b)
				back=V(-x*a,0,-(1-a)):Lerp(back,b)
				spread=1.42-.8*sin(PI*through)
				curl,hook=curl*b,hook*b+.1
				if hooked>0 and a<1 then
					local g=hooked*(1-a)
					wrist=wrist:Lerp(V(edge-x*.24,2.55+.1*heave,-.72+.1*heave),g)
					fingers=fingers:Lerp(V(x*.12,0,1),g)
					back=back:Lerp(V(-x,0,.1),g)
					curl,hook,spread=curl+(.95+.15*heave-curl)*g,hook+(.75-hook)*g,1.1
				end
				rate=if shutting>1 then 80 else 30
			end
			if arm==s2 and open>.8 then
				local cross=if x<0 then min(-l+.30,mid) else max(r-.30,mid)
				-- If it was still outside it comes in by the gap first, and goes out by it.
				local gate=V(mid,if high then 6.4 else 4.6,.30)
				local slip=1-through
				local w2,f2,b2,c2,h2,p2=wrist,fingers,back,curl,hook,spread
				if since<0 then
					-- Up off it and over its own head, with everything open. The hand points where
					-- it is going to go for the whole of the time.
					local cock=V(cross+x*.35,9.25-.10*sin(now*2),.62)
					local aim=(prey+V(0,1.2,0)-cock).Unit+V(0,.55,0)
					local one,two=ease(drawn,0,.45)*slip,if slip>0 then ease(drawn,.35,1) else drawn
					wrist=wrist:Lerp(gate,one):Lerp(cock,two)+V(.05*sin(now*47),.06*sin(now*41+1),0)*drawn*live
					fingers=fingers:Lerp(V(0,.3,1),one):Lerp(aim,two)
					back=back:Lerp(V(-x,0,.1),one):Lerp(V(-x*.15,1,-.45),two)
					curl,hook,spread=curl+(.36-curl)*two,hook+(.58-hook)*two,p2+(1.67-p2)*two
					crook+=(7.6-crook)*drawn
					rate=if two<1 and slip>0 then 44 else 20
				elseif since<.64 then
					-- As far as it goes. If that was not far enough it comes back along the floor.
					local joint=from+(V(cross,6,0)-from).Unit*Pose.Upper*K
					local reach=prey+V(0,1.3,0)-joint
					local far=joint+reach.Unit*min(max(.8,reach.Magnitude-1.1),Pose.Fore*K*.97)
					local fall=ease(since,.14,.34)
					local rake=V(mid+clamp((prey.X-mid)*.4,-1.4,1.4),.6,1.5)
					wrist=far:Lerp(rake,fall)
					fingers=(reach.Unit):Lerp(V(0,-.45,1),fall)
					back=V(0,1,.2)
					curl,hook,spread=.10+.7*fall,.35+.5*fall,1.6
					crook=6.6-2.4*fall
					rate=if since<.14 then 60 else 22
					if since>.34 then
						local home=ease(since,.34,.62)
						local one,two=ease(home,0,.5)*slip,if slip>0 then ease(home,.5,1) else home
						wrist=wrist:Lerp(gate,one):Lerp(w2,two)+V(0,0,.35*sin(PI*home)*(1-slip))
						fingers=fingers:Lerp(V(0,.2,1),one):Lerp(f2,two)
						back=back:Lerp(V(-x,0,.1),one):Lerp(b2,two)
						curl,hook,spread=curl+(c2-curl)*home,hook+(h2-hook)*home,spread+(p2-spread)*home
					end
				end
			end
			local f=palm(at(wrist.X,wrist.Y,wrist.Z),way(fingers.X,fingers.Y,fingers.Z),way(back.X,back.Y,back.Z))
			local row=keep(self,i,f,rate,{curl=curl,hook=hook,spread=spread})
			local hand=if limb.socket and limb.frame then real(limb.frame.Position) else wrist
			-- Outside there is all the room there is to either side, and none behind it.
			local p=if hand.Z<0 then V(x,-.45,-.25) else bend(limb,from,hand,l,r,K,crook,if arm==s2 then x else 0,self.dt)
			row.pole=way(p.X,p.Y,p.Z)
		end
		for i=3,4 do
			local x=-self.limbs[i].side
			-- Wide apart, on what little there is to stand on.
			local foot=at(mouthX+x*1.75,.14,-.66)
			keep(self,i,C(foot)*self.base.Rotation*R(0,-self.limbs[i].side*.55,0),16,{heel=.62+.12*heave,pole=way(x,.42,-.10)})
		end
		return cling,"clinging",.16
	end

	-- On the roof ---------------------------------------------------------------------
	-- Nobody sees more of it than goes past a hole. It goes about low and in no doubt,
	-- and at a thing it stands over it and digs.
	local roofed=postures.intent
	function act.ClimbRoof(self,q,e,now,s)
		take(q,roofed)
		local b=if s.blow then now-s.blow else 9
		local a=(self.phase%1)*2*PI
		q.b0+=.16*sin(a+.6)*self.moving
		q.b3-=.18*sin(a+1.1)*self.moving
		q.t3+=.14*sin(a)*self.moving
		q.hy-=.62
		q.hp-=.30
		q.jaw+=.3
		if b<.55 then
			-- Both hands, and all of the rest of it after them.
			local down=1-ease(b,.08,.5)
			q.y-=.42*down
			q.hy-=.30*down
			q.p3+=.35*down
			q.jaw=1.35
			q.hr+=.35*sin(b*40)*exp(-b*9)*(if self.reduced then 0 else 1)
		elseif self.speed<1 then
			local k=floor(now*3.2)
			local t=now*3.2-k
			local i=k%2+1
			local side=self.limbs[i].side
			local base=self.base
			local dig=sin(PI*clamp(t*1.2,0,1))
			self.hold[i]={frame=palm(base*V(side*(.55+.3*dig),.35+.75*dig,-2.3+.7*t),base:VectorToWorldSpace(V(-side*.1,-.75+.2*dig,-.65)),base:VectorToWorldSpace(V(0,.6,-.8))),
				rate=26,curl=.55,hook=.8,spread=1.3}
			q.t3+=side*.16*dig
			q.hr+=(hash(self.seed,floor(now*2),104)-.5)*.6
		end
		return roofed,"roofed",.16
	end

	-- Through the hatch ------------------------------------------------------------------
	-- It is lying on the roof with its hips at the edge and the rest of it over. One hand
	-- has hold of the edge. The other is for them.
	local slung=post{y=.8,z=0,p0=1.72,p1=2.12,p2=2.62,p3=2.98,shrug=-.10,
		hy=-2.2,hz=-3,jaw=1.1,
		ax=1.5,az=-.6,arch=.3,fx=1.25,fz=1.35,heel=.8,elbow=V(1,.6,.4),knee=V(1,.7,-.3)}
	function place.ClimbHatch(self,s,now,e,fresh)
		return -(s.cframe.LookVector*V(1,0,1)).Unit*BACK,12,s.cframe.LookVector
	end
	-- In front of its feet, along the way it lies. 0 is the middle of the hole.
	function act.ClimbHatch(self,q,e,now,s)
		take(q,slung)
		self.brisk=true
		local base,k=self.base,s.size or 1
		local live=if self.reduced then 0 else 1
		local function at(x,y,z) return base*(V(x,y,-(BACK+z))/k) end
		-- It lets itself down as far as it goes, and swings there.
		local out=ease(e,0,.45)
		local sway=.10*sin(now*1.3)+.05*sin(now*2.9+1)
		local prey=if s.attend then base:PointToObjectSpace(s.attend) else V(0,-8,-BACK-3)
		local px,pz=clamp(prey.X,-7,7),clamp(-prey.Z-BACK,-7,7)
		-- A long slow look for them, and then all of the arm at once.
		local n=floor(now/1.25)
		local t=now/1.25-n
		local rake=ease(t,.52,.68)
		local wild=(hash(self.seed,n,105)-.5)*1.6
		q.p3+=.10*sin(now*1.1)
		q.p0+=.06*rake
		q.z=-.35-.30*out
		q.y=.92-.18*out
		q.t3=.24*sin(now*.9)-.5*(rake-.5)
		q.b3=.10*sway
		q.shrug=-.16+.2*rake
		-- Wherever that leaves the neck, the head goes on from there, and it is upside
		-- down. It is looking at them.
		local y=q.y+.6*cos(q.p0)+.7*cos(q.p1)+.7*cos(q.p2)+.83*cos(q.p3)
		local z=q.z-.6*sin(q.p0)-.7*sin(q.p1)-.7*sin(q.p2)-.83*sin(q.p3)
		q.hx,q.hy,q.hz=.16*sway+.10*clamp(px/5,-1,1),y-.62*out-.10*(1-out),z-.16+.10*rake
		q.hr=PI
		q.hw=clamp(atan2(-(prey.X-q.hx*k),-(prey.Z-q.hz*k)),-1.4,1.4)*.8
		q.hp=.55-.35*clamp(sqrt(px*px+pz*pz)/6,0,1)+.12*sin(now*2.1)*live
		q.jaw=1.0+.5*rake*(1-ease(t,.72,.95))+.08*sin(now*9)*live
		-- The one that comes down for them.
		local far=V(px+wild,0,pz+.4*wild)
		if far.Magnitude>4.6 then far=far.Unit*4.6 end
		local before=V(clamp(px*.25-1.1,-1.7,1.7),-3.6,clamp(pz*.25-.6,-1.6,1.6))
		local after=V(far.X,-6.4+.03*far.Magnitude*far.Magnitude,far.Z)
		local through=V(-far.X*.35,-5.2,-far.Z*.3)
		local hand=before:Lerp(after,rake):Lerp(through,ease(t,.70,.98))
		hand=hand:Lerp(before,1-out)
		local reach=(V(px,-9,pz)-before).Unit
		local row=keep(self,1,palm(at(hand.X,hand.Y,hand.Z),base:VectorToWorldSpace((V(reach.X,reach.Y,-reach.Z)):Lerp(V(reach.X*.6,-1,-reach.Z*.6),rake)),
			base:VectorToWorldSpace(V(-.2,.45,-1))),if rake>0 and t<.72 then 30 else 9,{curl=.30+.45*ease(t,.66,.86),hook=.55,spread=1.55})
		row.pole=base:VectorToWorldSpace(V(1,.4,.5))
		-- The one that has hold of the edge, and it is pulling the rest of it back up by it.
		row=keep(self,2,palm(at(-1.75,.22,-2.75),base:VectorToWorldSpace(V(-.15,-.12,-1)),up),18,{curl=.55,hook=.75,spread=1.25})
		row.pole=base:VectorToWorldSpace(V(-.3,1,.7))
		return slung,"slung",.22
	end

	-- Over the sill ----------------------------------------------------------------------
	-- Two hands come over it and lie down on the floor in there. Then they pull.
	local hung=post{y=0,z=0,p0=.02,p1=.06,p2=.16,p3=.34,shrug=-.45,
		hy=0,hz=0,jaw=.8,tall=1,
		fx=1.1,fz=-.6,heel=.8,elbow=V(1,1,.2),knee=V(1,.4,-.4)}
	local low=post{cy=1.30,cz=-.62,p0=1.22,p1=1.62,p2=1.96,p3=1.72,shrug=.52,
		hy=1.35,hz=-2.18,hp=.16,jaw=1.0,
		ax=1.95,az=-1.70,arch=.42,fx=1.42,fz=.86,heel=.78,elbow=V(.50,1,.55),knee=V(1,.75,-.5)}
	function act.ClimbSill(self,q,e,now,s)
		self.brisk=true
		local at,way,mark=marks(self,s)
		local live=if self.reduced then 0 else 1
		local step=if s.step and s.step>0 then s.step else 3
		local t=now-(s.stepped or now)
		local prey=s.attend and lift(self,s):PointToObjectSpace(s.attend) or V(0,3,8)
		if step>=3 then
			take(q,low)
			-- It does not get up. It has its head up, and that is on whoever it is.
			local f=s.attend and self.base:PointToObjectSpace(s.attend) or V(0,1,-8)
			local yaw=clamp(atan2(-f.X,-f.Z),-1.2,1.2)
			local a=(self.phase%1)*2*PI
			q.b0+=.16*sin(a+.6)*self.moving
			q.b3-=.20*sin(a+1.1)*self.moving
			q.t3+=.16*sin(a)*self.moving
			q.hw=yaw*.9
			q.hr=(hash(self.seed,beat(self.seed+7,now,1.1),106)-.5)*.9
			q.jaw=if s.speak then .16+1.2*s.speak else .9+.35*pulse((now*.8)%1,.1,.3,.7)
			if t<.85 then
				-- Over the edge: it comes in on its chest.
				local over=1-ease(t,.25,.85)
				q.y-=.35*over
				q.hy-=.25*over
				self.landing[1],self.landing[2]=.10,.16
			end
			return low,"inside",.20
		end
		take(q,hung)
		-- The first hand is there before the second is, and neither of them slips.
		local rise=if step==2 then ease(t,.05,.75) else 0
		local reach=if step==2 then 1 else ease(t,.0,.22)
		local second=if step==2 then 1 else ease(t,.42,.70)
		local pull=pulse((now*.9)%1,.05,.30,.85)
		local seat=V(.12*sin(now*.8),-1.15+3.55*rise+.16*pull*(1-rise*.5),-1.35+.62*rise)
		local n=mark(seat)
		local toward=clamp(atan2(prey.X,max(1,prey.Z+.5)),-1,1)
		local head=seat+V(.10*sin(now*1.2),.55-.35*rise,.52+.25*rise)
		local h=mark(head)
		q.p1,q.p2,q.p3=.06+.14*rise,.16+.36*rise,.34+.62*rise
		under(q,n)
		q.hx,q.hy,q.hz=h.X,h.Y,h.Z
		q.hw=-toward*rise
		q.hr=(hash(self.seed,beat(self.seed+7,now,1.2),107)-.5)*.8*rise
		q.hp=.10*rise+.15*pull
		q.jaw=if s.speak then .16+1.2*s.speak else .6+.7*rise+.10*sin(now*8)*live
		q.t3=.10*sin(now*1.4)*rise
		for i=1,2 do
			local limb=self.limbs[i]
			local x=-limb.side
			local done=if i==1 then reach else second
			-- Over the edge from below, feeling for it, and then down flat.
			local far=if step==2 then 1.75+(if i==1 then .55 else 0)*ease(t,.0,.25) else 1.05+(if i==1 then .35 else 0)
			local rest=V(x*(1.55-.2*rise),.30,far)
			local below=V(x*2.4,-3.7,-1.25)
			local over=V(x*1.45,1.0,-.62)
			-- Out to the side on its way up, or it would have to fold in behind itself.
			local p=if done<.5 then below:Lerp(over,done*2)+V(x*1.7*sin(PI*done*2),0,0) else over:Lerp(rest,done*2-1)
			local flat=ease(done,.55,1)
			local slide=.05*pull
			local f=palm(at(p.X,p.Y,p.Z-slide),way(x*.12,1-1.05*flat,.06+.94*flat),way(0,.06+.94*flat,-1+flat))
			local row=keep(self,i,f,24,{curl=.30-.22*flat+.12*pull,hook=.50-.25*flat+.16*pull,spread=1.4})
			-- Up over the edge and down again. Never through it.
			local laid=ease(done,.55,.95)
			row.pole=way(x*(1-.5*laid*(1-rise)),.20+.80*laid,-.30*laid)
		end
		for i=3,4 do
			local x=-self.limbs[i].side
			-- Against the wall under the sill, one higher than the other.
			local foot=at(x*1.25,-6.1+2.6*rise+(if i==3 then .7 else 0),-.95)
			keep(self,i,C(foot)*self.base.Rotation*R(.9,0,0),12,{heel=.4,pole=way(x*.9,.6,-.35)})
		end
		return hung,"sill",.12
	end

	-- After it --------------------------------------------------------------------------
	-- It is out there and it is ticking. Round, and gone.
	local spring=post{cy=1.70,cz=-.6,p0=1.45,p1=1.52,p2=1.60,p3=1.55,shrug=.10,
		hy=1.9,hz=-2.5,hp=.1,jaw=1.2,
		ax=1.2,az=-1.7,arch=.2,fx=.9,fz=.8,heel=.85,elbow=V(.7,.7,.6),knee=V(.8,.6,-.7)}
	function act.ClimbDive(self,q,e,now,s)
		take(q,spring)
		local base=self.base
		local turn=base.Rotation
		if e<.32 then
			-- The head goes round before any of the rest of it knows.
			local lead=clamp(self.lead or 0,-1.2,1.2)
			q.hw=.9*lead
			q.t3-=.35*lead
			q.b3-=.2*lead
			q.y-=.25*ease(e,.05,.28)
			q.jaw=1.3
			return spring,"sprung",.08
		end
		-- Straight out along the way it is going, and that is soon down.
		local v=if self.dt>0 then self.moved/self.dt else O
		local steep=if v.Magnitude>2 then clamp(atan2(-v.Y,max(.01,(v*V(1,0,1)).Magnitude)),-.5,PI/2) else 0
		self.steep=(self.steep or 0)+(steep-(self.steep or 0))*(1-exp(-16*self.dt))
		local tip=self.steep
		for _,name in {"p0","p1","p2","p3"} do q[name]=1.50+tip*.95 end
		local along=turn*V(0,-sin(tip),-cos(tip))
		local top=turn*V(0,cos(tip),-sin(tip))
		local side=turn*V(1,0,0)
		q.y,q.z=1.7-.6*tip,.5-.2*tip
		-- The skull is out in front of it all, looking where it is going.
		local neck=V(0,q.y,q.z)
		neck+=V(0,-sin(tip),-cos(tip))*2.83
		q.hx,q.hy,q.hz=0,neck.Y-.62*sin(tip),neck.Z-.62*cos(tip)
		q.hp=.25-tip*.8
		q.jaw=1.35
		for i=1,2 do
			local limb=self.limbs[i]
			local s2=limb.side
			local from=limb.socket or base*V(s2*.9,q.y,neck.Z)
			keep(self,i,palm(from+along*(3.7+.2*s2)+side*(-s2*.30)+top*.15,along-side*(s2*.05),top),30,
				{curl=.12,hook=.4,spread=1.5,pole=side*s2+top*.5})
		end
		for i=3,4 do
			local s2=self.limbs[i].side
			local hip=base*V(s2*.4,q.y,q.z)
			keep(self,i,C(hip-along*(3.25-.35*s2)+side*(s2*.25)-top*.1)*CFrame.fromMatrix(O,side,-top,along),20,
				{heel=1.0,pole=side*s2*.6-top})
		end
		self.brisk=true
		return spring,"dive",.10
	end
end

-- What somebody lends ---------------------------------------------------------------
-- The numbers, once. nil until they have come, and for good if they are not there.
local rules
function Climb.rules(ctx)
	if rules==nil then
		local module=ctx and ctx.shared and ctx.shared:FindFirstChild("ClimbRules")
		if not module then return nil end
		local ok,got=pcall(require,module)
		rules=if ok and type(got)=="table" then got else false
	end
	return rules or nil
end
-- How far shut a leaf is: where it is drawn by now, if it is drawn. Otherwise what
-- its handle was last told.
local leaves={}
local function leaf(ctx,set,name)
	local row=leaves[name]
	if not row or row.set~=set or row.part.Parent==nil then
		row=nil
		local model=set and set:FindFirstChild(name)
		local part,home=model and model.PrimaryPart,model and model:GetAttribute("Home")
		local axis,travel=home and model:GetAttribute("Axis"),home and model:GetAttribute("Travel")
		if part and axis and travel then row={set=set,part=part,home=home:Inverse(),axis=axis,travel=travel} end
		leaves[name]=row
	end
	if row then return (row.home*row.part.CFrame.Position):Dot(row.axis)/row.travel end
	local handles=ctx.world and ctx.world:FindFirstChild("Handles")
	local handle=handles and handles:FindFirstChild(name)
	return handle and handle:GetAttribute("At")
end
-- Studs of nothing, left and right. told: what the marker says, if that is all.
function Climb.gate(ctx,toldL,toldR)
	local r=Climb.rules(ctx)
	local scenery=r and ctx.world and ctx.world:FindFirstChild("Scenery")
	local set=scenery and scenery:FindFirstChild("Climb")
	if r then
		local a,b=leaf(ctx,set,"ClimbLeafL"),leaf(ctx,set,"ClimbLeafR")
		if a and b then
			local x,y=r.gap(clamp(a,0,1),clamp(b,0,1))
			return abs(x),abs(y),true
		end
	end
	return toldL or 1.2,toldR or 1.2,false
end

-- Where somebody is wanted who has been taken through a gate or a hatch, and what
-- HuskKill has to know about it. nil if it is an ordinary one. marker is its own, and
-- foot is the floor under them.
function Climb.hold(ctx,marker,way,foot,look)
	if way==nil then return nil end
	local rules=(way=="Gate" or way=="Hatch") and Climb.rules(ctx)
	local far={from=CFrame.lookAt(foot,foot-look)}
	if not rules then return nil,far end
	local car=rules.Base
	far.way=way
	if way=="Gate" then
		local l,r=Climb.gate(ctx,marker:GetAttribute("GapL"),marker:GetAttribute("GapR"))
		far.wide=l+r
		local at=car*V((r-l)*.5,.08,1.5)
		-- Both arms by the gap as well, however they have to go to be holding somebody. With
		-- room for them they only hang down, and are not in front of anything.
		if l+r<2.1 then
			local bent={[-1]={},[1]={}}
			far.crook=function(side,socket,wrist,dt)
				local to=car:PointToObjectSpace(wrist)
				return car:VectorToWorldSpace(bend(bent[side],car:PointToObjectSpace(socket),to,l,r,1,-1,0,dt,true))
			end
		end
		return CFrame.lookAt(at,at+car.ZVector),far
	end
	-- They hang in front of the hole, and it lies the way its marker says.
	local lie=marker.CFrame.LookVector*V(1,0,1)
	lie=if lie.Magnitude>.1 then lie.Unit else car.XVector
	local hole=rules.Hatch
	local at=car*V(hole.X,.08,hole.Z)+lie*2.3
	local stage=CFrame.lookAt(at,at+lie)
	local up=car*V(hole.X,rules.Marks.ClimbHatch.Y-1.6,hole.Z)-lie*2.9
	far.root=C(up)*stage.Rotation
	return stage,far
end

-- Made bigger about its own feet, all of it alike. What a hand was sent to is where
-- the hand still is.
function Climb.grow(base,out,k,into)
	for name,joint in out do into[name]=joint+(joint.Position-base.Position)*(k-1) end
	return into
end

return Climb
