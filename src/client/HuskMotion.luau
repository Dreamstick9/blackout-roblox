--!nonstrict
-- How it moves. State, clock and the server's marker go in, joint frames come
-- out. Nothing here touches the scene: the caller lends one floor probe.
--
-- Three layers. Limbs own contacts in world space and are driven by ground
-- actually covered, so a planted hand cannot slide. The trunk is a set of
-- numbers blended vertebra by vertebra. A seeded, uneven clock then holds
-- those numbers still between beats, which is what makes it look wrong.
local Pose=require(script.Parent.HuskPose)
local Acts=require(script.Parent.HuskActs)
local Climb=require(script.Parent.HuskClimb)
local Motion={}
Motion.__index=Motion
local V,C,R=Vector3.new,CFrame.new,CFrame.Angles
local up,O=Vector3.yAxis,Vector3.zero
local flat=V(1,0,1)
local sin,cos,exp,abs,min,max,floor,clamp=math.sin,math.cos,math.exp,math.abs,math.min,math.max,math.floor,math.clamp
local PI,TAU=math.pi,math.pi*2
local HEIGHT=1.6
-- Up on its feet, and down off them. The server stands it still for exactly as
-- long, so neither is ever done on the move.
Motion.Rise,Motion.Drop=.95,.70

local function ease(t,a,b)
	local v=clamp((t-a)/(b-a),0,1)
	return v*v*(3-2*v)
end
local function pulse(t,a,b,c) return ease(t,a,b)*(1-ease(t,b,c)) end
local function wrap(a) return (a+PI)%TAU-PI end

-- One integer in, 0 to 1 out. Every client agrees on it. Reduce first so
-- that a server clock in the billions keeps its low bits in a double.
local function hash(seed,k,salt)
	local n=((k%1048573)*374761+(salt or 0)*668265+seed*82129+97)%4294967296
	n=bit32.bxor(n,bit32.rshift(n,13))
	n=((n%2097152)*1597334677)%4294967296
	n=bit32.bxor(n,bit32.rshift(n,16))
	n=((n%2097152)*1274126177+n)%4294967296
	return bit32.bxor(n,bit32.rshift(n,15))/4294967296
end
Motion.hash=hash
-- The beat it is on. Boundaries fall anywhere in the first part of a slot
-- and one slot in six is swallowed, so nothing about it can be tapped to.
local function beat(seed,now,rate)
	local t=now*rate
	local k=floor(t)
	if t-k<.7*hash(seed,k,1) then k-=1 end
	if hash(seed,k,2)<.17 then k-=1 end
	return k
end
Motion.beat=beat
-- Two rendered frames in which something else has hold of it.
local function spasm(seed,now)
	local k=floor(now/2.3)
	if hash(seed,k,3)>.38 then return nil end
	local t=now-k*2.3-(.2+1.8*hash(seed,k,4))
	return if t>=0 and t<.042 then k else nil
end
Motion.spasm=spasm
-- Its lungs. began, cycle and out are what the server says about them, so
-- the chest a player watches is the clock the server listens by. Returns how
-- full they are and how far the mouth has fallen open: only ever while it is
-- letting go, which is the whole of the lesson.
function Motion.lung(now,began,cycle,out)
	if not began or not cycle or cycle<.4 then return 0,0,false end
	local give=clamp(out or cycle*.44,.1,cycle-.1)
	local t,draw=(now-began)%cycle,cycle-give
	-- Four parts in and one part held.
	if t<draw then return ease(t,0,draw*.8),0,false end
	local u=(t-draw)/give
	return (1-u)^1.35,ease(t,draw,draw+.16)*(1-ease(u,.80,1)),true
end

-- Trunk numbers, in the order a change of posture reaches them.
local fields={
	{"x",0},{"y",0},{"z",0},{"p0",0},{"t0",0},{"b0",0},{"tall",0},
	{"p1",1},{"p2",2},{"p3",3},{"t3",3},{"b3",3},{"shrug",3},
	{"hx",4},{"hy",4},{"hz",4},{"hw",4},{"hp",4},{"hr",4},{"jaw",4},{"skew",4},
}
local function copy(from,to)
	for _,row in fields do to[row[1]]=from[row[1]] end
	return to
end
-- Author a crouch from the shoulders. The hips follow from the curve.
local function hang(q,y,z)
	local s0,c0,s1,c1,s2,c2=sin(q.p0),cos(q.p0),sin(q.p1),cos(q.p1),sin(q.p2),cos(q.p2)
	q.y=y-(.6*c0+.04*s0)-(.7*c1-.02*s1)-(.7*c2-.1*s2)
	q.z=z-(.04*c0-.6*s0)-(-.02*c1-.7*s1)-(-.1*c2-.7*s2)
end
local function post(row)
	for _,f in fields do row[f[1]]=row[f[1]] or 0 end
	if row.cy then hang(row,row.cy,row.cz) end
	return row
end
-- ax, az: where a hand rests. fx, fz: the ball of a foot. arch: palm raised
-- off its fingertips. elbow, knee: which way those joints break.
local crawl=post{cy=1.72,cz=-.62,p0=1.30,p1=1.56,p2=1.92,p3=1.80,shrug=.34,
	hy=1.16,hz=-2.10,hp=-.18,jaw=.42,
	ax=1.86,az=-1.62,arch=.62,fx=1.34,fz=.92,heel=.72,elbow=V(.50,1,.62),knee=V(.95,.72,-.60)}
local intent=post{cy=1.92,cz=-.55,p0=1.38,p1=1.62,p2=1.86,p3=1.62,shrug=.30,
	hy=1.62,hz=-2.12,hp=-.06,jaw=.55,
	ax=1.70,az=-1.72,arch=.52,fx=1.20,fz=.98,heel=.78,elbow=V(.46,1,.70),knee=V(.90,.72,-.62)}
local snuffle=post{cy=1.42,cz=-.80,p0=1.18,p1=1.62,p2=2.06,p3=2.02,shrug=.48,
	hy=.74,hz=-2.02,hp=-.42,jaw=.62,
	ax=1.96,az=-1.30,arch=.72,fx=1.30,fz=.80,heel=.80,elbow=V(.42,1,.55),knee=V(.95,.80,-.55)}
local gallop=post{cy=2.12,cz=-.78,p0=1.50,p1=1.58,p2=1.62,p3=1.58,shrug=.20,
	hy=2.02,hz=-2.36,hp=.02,jaw=.95,
	ax=1.02,az=-1.45,arch=.30,fx=.84,fz=.95,heel=.80,elbow=V(.80,.55,.75),knee=V(.55,.60,-.90)}
local stand=post{y=3.94,z=.20,p0=.05,p1=.12,p2=.30,p3=.56,shrug=-.16,
	hy=6.72,hz=-1.26,hp=-.24,hr=.16,jaw=.46,tall=1,
	fx=.46,fz=.10,heel=.04,elbow=V(.42,.1,1),knee=V(.18,0,-1)}
local stoop=post{y=3.72,z=.62,p0=.22,p1=.42,p2=.66,p3=.92,shrug=.10,
	hy=5.62,hz=-1.52,hp=-.16,hr=.10,jaw=.50,tall=1,
	fx=.62,fz=.20,heel=.10,elbow=V(.62,.2,1),knee=V(.30,0,-1)}
local rise=post{cy=2.72,cz=-.35,p0=.98,p1=1.06,p2=1.10,p3=1.02,shrug=.22,
	hy=2.96,hz=-1.52,hp=-.04,jaw=.46,
	ax=1.62,az=-1.62,arch=.48,fx=1.12,fz=.72,heel=.50,elbow=V(.70,.62,.8),knee=V(.85,.55,-.75)}
local coil=post{cy=1.34,cz=-.42,p0=1.06,p1=1.50,p2=2.02,p3=1.90,shrug=.62,
	hy=1.16,hz=-1.92,hp=.10,jaw=.74,
	ax=1.26,az=-2.02,arch=0,fx=1.12,fz=.66,heel=.82,elbow=V(.72,1,.42),knee=V(.95,.85,-.45)}
local scream=post{cy=2.98,cz=.22,p0=.86,p1=.66,p2=.40,p3=.18,shrug=.30,
	hy=4.20,hz=-.46,hp=.58,jaw=1.42,
	ax=1.26,az=-2.02,arch=0,fx=1.12,fz=.66,heel=.60,elbow=V(1,.35,.55),knee=V(.95,.65,-.65)}
local leap=post{cy=2.62,cz=-1.05,p0=1.36,p1=1.38,p2=1.44,p3=1.42,shrug=.30,
	hy=2.94,hz=-2.62,hp=.16,jaw=1.34,
	ax=.72,az=-2.4,arch=0,fx=.62,fz=2.2,heel=.9,elbow=V(1,.25,.4),knee=V(.5,-.2,-1)}
local sprawl=post{cy=1.02,cz=-.95,p0=1.10,p1=1.62,p2=2.02,p3=1.72,t0=-.24,t3=.62,b3=.26,shrug=.50,
	hx=.30,hy=.88,hz=-2.34,hp=-.30,hw=-.62,hr=.85,jaw=1.05,
	ax=1.98,az=-1.72,arch=.10,fx=1.50,fz=1.15,heel=.70,elbow=V(.70,1,.2),knee=V(1,.55,-.35)}
local reel=post{cy=3.10,cz=.72,p0=.76,p1=.50,p2=.26,p3=.06,t3=.52,b3=.34,shrug=.42,
	hx=.44,hy=4.30,hz=.36,hp=.30,hw=.95,hr=-.72,jaw=1.18,
	ax=1.90,az=-1.05,arch=.25,fx=1.14,fz=.72,heel=.42,elbow=V(1,.35,.5),knee=V(.95,.6,-.6)}
local shriek=post{y=3.62,z=.62,p0=-.10,p1=-.20,p2=-.30,p3=-.34,shrug=.30,
	hy=6.92,hz=.62,hp=.62,jaw=1.58,tall=1,
	fx=.82,fz=.20,heel=.05,elbow=V(1,.30,-.30),knee=V(.45,0,-1)}
-- What a shriek folds into. Only the joints it breaks at are its own.
local clutch=table.clone(shriek)
clutch.elbow=V(.62,-.75,-1)
clutch.knee=V(.30,0,-1)
local over=post{cy=2.06,cz=-.55,p0=1.02,p1=1.46,p2=1.96,p3=1.98,shrug=.46,
	hy=1.22,hz=-1.92,hp=-.52,jaw=.36,
	ax=1.72,az=-1.62,arch=.55,fx=1.26,fz=.78,heel=.70,elbow=V(.55,1,.55),knee=V(.95,.8,-.55)}
local backing=post{cy=1.84,cz=-.40,p0=1.22,p1=1.50,p2=1.84,p3=1.56,shrug=.50,
	hy=1.80,hz=-1.86,hp=-.04,jaw=.60,
	ax=1.92,az=-1.70,arch=.55,fx=1.40,fz=.95,heel=.74,elbow=V(.48,1,.5),knee=V(.98,.75,-.5)}
-- Glass in its face. Back on its heels with both hands over it, then down on one
-- of them, and then away: low, and all arms.
local cringe=post{cy=2.52,cz=.34,p0=.62,p1=.92,p2=1.36,p3=1.78,b3=.14,shrug=.52,
	hx=.10,hy=2.16,hz=-.98,hp=-.74,hw=.30,hr=.34,jaw=.96,
	ax=1.62,az=-1.10,arch=.30,fx=1.08,fz=.42,heel=.42,elbow=V(1,.05,.35),knee=V(.92,.62,-.62)}
local nurse=post{cy=1.72,cz=-.28,p0=1.12,p1=1.48,p2=1.92,p3=1.94,t3=.20,b3=.22,shrug=.44,
	hx=.22,hy=1.26,hz=-1.66,hp=-.62,hw=.42,hr=.52,jaw=.74,
	ax=1.74,az=-1.52,arch=.34,fx=1.34,fz=.82,heel=.70,elbow=V(.60,1,.45),knee=V(.95,.78,-.5)}
local flee=post{cy=1.82,cz=-.86,p0=1.46,p1=1.60,p2=1.72,p3=1.70,shrug=.26,
	hy=1.52,hz=-2.42,hp=-.10,jaw=.86,
	ax=1.22,az=-1.52,arch=.30,fx=.98,fz=.95,heel=.80,elbow=V(.72,.72,.70),knee=V(.70,.62,-.80)}
local huddle=post{cy=1.98,cz=.10,p0=.60,p1=1.20,p2=1.72,p3=1.96,shrug=.36,
	hy=1.36,hz=-1.12,hp=-.50,hr=.42,jaw=.30,
	ax=1.18,az=-1.10,arch=.66,fx=.94,fz=.05,heel=.62,elbow=V(.85,.7,.4),knee=V(.62,1,-.5)}
Motion.postures={crawl=crawl,intent=intent,snuffle=snuffle,gallop=gallop,stand=stand,stoop=stoop,
	rise=rise,coil=coil,scream=scream,leap=leap,sprawl=sprawl,reel=reel,shriek=shriek,over=over,
	backing=backing,huddle=huddle,cringe=cringe,nurse=nurse,flee=flee}

-- Touchdown of right hand, left hand, right foot, left foot within a stride.
-- The creep is not a walk any animal uses. Both left limbs arrive late and
-- close together, and it is caught by the right hand every time.
local creep={0,.70,.27,.52}
local bound={0,.12,.50,.61}
-- Getting away. One hand after the other and a foot under each, nearly crosswise.
-- Both hands together is how it comes at you. Seen from behind, that is a frog.
local scuttle={0,.44,.58,.09}
local limp={0,0,0,.43}
-- A person's. It has somebody to copy.
local even={0,0,0,.5}

local function limb(key,side,hand)
	return {key=key,side=side,hand=hand,down=false,free=true,load=0,arch=0,heel=0,u=1,
		curl=.3,hook=.4,spread=1,tips=if hand then {O,O,O,O,O} else nil}
end

-- How long he takes over the ground between two of his markers: the least, the most, and
-- against the time between them.
local EVERY,LATE,GLIDE=.056,.12,1.35
-- Where the line has been dead for a moment he makes up what he is behind at so many times
-- his pace. Only when he is further off than he can have run meanwhile has he been put
-- there, and then he is simply there.
local HASTE,THROWN,TOP=1.8,7,40
function Motion.new(seed)
	local self=setmetatable({
		seed=seed or 1,out={},q=copy(crawl,{}),from=copy(crawl,{}),live=copy(crawl,{}),shown=copy(crawl,{}),
		limbs={limb(1,1,true),limb(2,-1,true),limb(3,1,false),limb(4,-1,false)},
		patches={},phase=0,speed=0,course=V(0,0,-1),yaw=0,elbow=crawl.elbow,knee=crawl.knee,
		reduced=false,coarse=.8,
		-- For the acts that lie down, lean on things or carry something.
		hold={},landing={},fold={1,1,1,1,1},bq=copy(crawl,{}),laid=copy(crawl,{}),drawn=copy(crawl,{}),side={},
		astray=O,air=0,give=0,
	},Motion)
	return self
end

function Motion:reset()
	self.at=nil
	table.clear(self.patches)
end

-- Reuse a floor plane over short moves. The server owns collision; this only
-- stops hands and feet sinking where a ramp meets a landing.
local function plane(self,key,p)
	local probe=self.probe
	if not probe then return p,up end
	local patch=self.patches[key]
	if not patch or (patch.sample-p).Magnitude>self.coarse then
		local point,normal=probe(p)
		if not point then
			self.patches[key]=nil
			-- Too far up or down the grade to be found from here. It is still the
			-- floor the rest of it is on.
			local under=self.patches[0]
			if key==0 or not under then return p,up end
			local n=under.normal
			return p+up*((under.point-p):Dot(n)/n.Y),n
		end
		if not patch then
			patch={}
			self.patches[key]=patch
		end
		patch.sample,patch.point,patch.normal=p,point,normal
	end
	local n=patch.normal
	local dy=(patch.point-p):Dot(n)/n.Y
	if abs(dy)>1.6 then return p,up end
	return p+up*dy,n
end
local function rest(point,normal,look)
	local right=look:Cross(normal)
	if right.Magnitude<.001 then right=V(1,0,0) end
	return CFrame.fromMatrix(point,right.Unit,normal)
end
-- A palm is long enough to bridge the seam of a ramp. Lay it on the chord.
local function seat(self,limb,p,look)
	local point,n=plane(self,limb.key,p)
	if self.probe and limb.hand and self.coarse<1 then
		-- Looked for along the floor it has found, not out in the air beside it.
		local tip,m=plane(self,limb.key+4,point+look*1.35-up*(1.35*look:Dot(n)/n.Y))
		if m:Dot(n)<.9999 and self.patches[limb.key+4] then
			local along=tip-point
			local across=look:Cross(up)
			if along.Magnitude>.2 and across.Magnitude>.001 then
				n=across.Unit:Cross(along.Unit)
				look=along.Unit
			end
		end
	end
	return rest(point,n,look)
end
local function resting(limb,ground,arch)
	if not limb.hand then return ground*C(0,Pose.Ball,0) end
	return ground*C(0,.15+.25*arch+.74*sin(.80*arch),-.30*arch)*R(-.80*arch,0,0)
end

local function release(limb)
	limb.down,limb.free,limb.ground=false,true,nil
	limb.load=0
end
local function lift(self,limb,duration,window)
	limb.down,limb.free=false,false
	limb.from=limb.frame
	limb.u=0
	limb.time=duration
	limb.window=window
	limb.began=limb.arch
	limb.sole=limb.heel
	-- Some hands go looking for the floor before they trust it.
	limb.count=(limb.count or 0)+1
	limb.feel=limb.hand and window~=nil and self.stride<8.6 and hash(self.seed,limb.count,10+limb.key)<.34
end
local function settle(limb)
	limb.down,limb.free,limb.u=true,false,1
	limb.ground=limb.goal
	limb.frame=resting(limb,limb.ground,limb.arch)
	if limb.hand then Pose.tips(limb.side,limb.ground,limb.spread,limb.tips) end
end

-- Turn the side of the skull, not the face, to whatever it heard. Either ear
-- reaches any bearing within a quarter turn, so take the nearer one.
local function ear(self,now,point)
	local d=self.base:PointToObjectSpace(point)
	local bearing=math.atan2(-d.X,-d.Z)
	local right,left=wrap(bearing+PI/2),wrap(bearing-PI/2)
	local keep=self.earSide or (if self.seed%2==0 then 1 else -1)
	local side=if abs(right)+(if keep==1 then -.4 else 0)<abs(left)+(if keep==-1 then -.4 else 0) then 1 else -1
	local goal=clamp(if side==1 then right else left,-1.5,1.5)
	if not self.earGoal or abs(goal-self.earGoal)>.34 or side~=self.earSide then
		self.earFrom=self.earNow or 0
		self.earGoal,self.earSide,self.earAt=goal,side,now
		self.earCue=floor(now*4)
	end
	local e,k=now-self.earAt,self.earCue
	-- Two or three snaps with nothing at all between them.
	local one=.16+.24*hash(self.seed,k,21)
	local two=one+.34+.42*hash(self.seed,k,22)
	local three=two+.40+.55*hash(self.seed,k,23)
	local size=.42+.2*hash(self.seed,k,24)
	local w=if self.reduced then ease(e,0,1.1)
		else size*ease(e,one,one+.05)+(.86-size)*ease(e,two,two+.045)+.14*ease(e,three,three+.04)
	self.earNow=self.earFrom+(self.earGoal-self.earFrom)*w
	-- The ear is cupped up or down to the height of the sound.
	local rise=clamp(math.atan2(point.Y-self.base.Y-self.live.hy,max(1,(d*flat).Magnitude)),-.5,.5)
	return self.earNow,side,w,rise
end

local act={}
local folding={"y","z","p0","p1","p2","p3","hy","hz","hp"}
local function take(q,p)
	copy(p,q)
end
-- Left alone it carries its head low and lets it fall to one side or the
-- other, never for a reason and never on the same count twice.
local function idle(self,q,now,amount)
	local k=beat(self.seed+7,now,.62)
	q.hr+=(hash(self.seed,k,31)-.5)*1.1*amount
	q.hw+=(hash(self.seed,k,32)-.5)*.8*amount
	q.jaw+=(hash(self.seed,k,33)-.5)*.3*amount
end
-- A lizard's spine: hips and shoulders swing against each other.
local function writhe(self,q,amount)
	local a=(self.phase%1)*TAU
	q.b0+=amount*sin(a+.6)
	q.b3-=amount*1.2*sin(a+1.1)
	q.t0+=amount*.55*sin(a+2.2)
	q.t3+=amount*.8*sin(a)
	q.p1+=amount*.35*sin(2*a+.8)
end

-- Faster than a crawl can be crawled. Low, stretched out, all four of them at it
-- and never a look back.
local function scramble(self,q)
	take(q,flee)
	local a=(self.phase%1)*TAU
	local much=self.moving*clamp((self.speed-4)/10,0,1)
	-- Whichever hand is going forward, that shoulder goes with it, and the hips the
	-- other way. It drops on to each hand in turn.
	writhe(self,q,.20*much)
	q.t3+=.20*sin(a+.5)*much
	q.x+=.12*sin(a+.9)*much
	local drop=cos(a*2+.6)*much
	q.p0-=.10*drop
	q.p3+=.09*drop
	hang(q,flee.cy+.10*drop,flee.cz)
	q.hr+=(if self.hurt then .30 else .12)*sin(a+.4)*much
	q.jaw+=.22*sin(a*2+.7)*self.moving
	return flee,"flee",.22
end
function act.Prowl(self,q,e,now,s)
	if self.rush then return scramble(self,q) end
	take(q,crawl)
	writhe(self,q,.17*self.moving)
	idle(self,q,now,1)
	if s.attend then q.hw+=.35*clamp(ear(self,now,s.attend),-1,1) end
	return crawl,"crawl",.42
end
function act.Investigate(self,q,e,now,s)
	if self.rush then return scramble(self,q) end
	take(q,intent)
	writhe(self,q,.15*self.moving)
	if s.attend then
		local yaw,side,w=ear(self,now,s.attend)
		q.hw+=yaw*.62
		q.hr+=side*.22*w
	else idle(self,q,now,.6) end
	return intent,"intent",.22
end
function act.Search(self,q,e,now,s)
	take(q,snuffle)
	writhe(self,q,.12*self.moving)
	-- The skull goes along the floor ahead of the chest, side to side, and
	-- stops dead at a different place each time.
	local k=beat(self.seed+3,now,1.5)
	local a,b=hash(self.seed,k,34)*2-1,hash(self.seed,k-1,34)*2-1
	local t=(now*1.5-k)*.8
	local x=b+(a-b)*ease(t,0,.55)
	q.hx+=.42*x
	q.hw-=.85*x
	q.hr+=.55*x
	q.b3-=.20*x
	q.hy+=.10*hash(self.seed,k,35)
	return snuffle,"snuffle",.30
end
function act.Chase(self,q,e,now,s)
	take(q,gallop)
	local a=(self.phase%1-.46)*TAU
	-- Doubled up at the gather, drawn out past straight in the leap.
	local bend=cos(a)*self.moving*clamp((self.speed-4)/12,0,1)
	q.p0-=.66*bend
	q.p1-=.26*bend
	q.p2+=.26*bend
	q.p3+=.40*bend
	hang(q,gallop.cy+.16*bend,gallop.cz+.10*bend)
	q.y+=.10*sin(a)*self.moving
	q.b3+=.07*sin(a*.5)
	q.jaw+=(.30*sin(a*2+.7)+.12*sin(now*23))*self.moving
	q.hr+=.10*sin(self.phase*PI)
	-- From nothing. The body is left behind for an instant, then is not.
	local lag=if self.lastMode~="Chase" then exp(-e*15) else 0
	q.z+=.75*lag
	q.y-=.35*lag
	return gallop,"gallop",.13
end
function act.Listen(self,q,e,now,s)
	-- Whoever has no server behind them gets up when they are ready.
	local tall=self.stands
	if tall==nil then tall=e>1.25 or self.lastTall end
	local p=if tall then stand else crawl
	take(q,p)
	if not tall then
		q.hy+=.30
		q.p3-=.12
	end
	q.jaw=if tall then .52 else .60
	if s.attend then
		local yaw,side,w,height=ear(self,now,s.attend)
		q.hw=yaw
		q.hr=side*(.16+.20*w)+side*height*.7
		q.hp*=1-w
		-- The neck settles with a click some while after the turn.
		local click=beat(self.seed+11,now,.9)
		if not self.reduced and w>.8 then q.hr+=side*(hash(self.seed,click,36)-.5)*.13 end
	else idle(self,q,now,.5) end
	return p,if tall then "stand" else "still",if tall then .95 else .10
end
function act.Lurk(self,q,e,now,s)
	take(q,stand)
	q.x+=.034*sin(now*.71+self.seed)+.016*sin(now*1.23)
	q.z+=.026*sin(now*.53+1.7*self.seed)
	q.b0+=.010*sin(now*.71+self.seed)
	if s.attend then
		local yaw,side,w,height=ear(self,now,s.attend)
		q.hw=yaw
		q.hr=side*(.18+.24*w)+side*height*.6
	else
		q.hr=(if self.seed%2==0 then .42 else -.42)
		q.hp=-.10
	end
	return stand,"stand",.95
end
-- Waiting at the light. Mostly it stands. It walks the line, tries a hand
-- across it, or rests its brow against nothing as if the light were glass.
local REACH=3.1
Motion.REACH=REACH
function act.Siege(self,q,e,now,s)
	local began=self.reachAt
	if not self.told then
		local k=floor(e/7.4)
		began=now-e+k*7.4+2.1+1.4*hash(self.seed,k,41)
	end
	local r=if began then now-began else -1
	local reaching=r>=0 and r<REACH and self.speed<2.5
	local k=floor((e+3.7)/7.4)
	local press=not reaching and self.speed<1 and k>0 and pulse((e+3.7)%7.4,.5,1.4,3.6) or 0
	take(q,if press>.02 then stoop else stand)
	-- The hand that is not on the frame is the one that tries the light.
	local face,side=0,if self.doorSide then -self.doorSide elseif self.seed%2==0 then 1 else -1
	if s.attend then
		local d=self.base:PointToObjectSpace(s.attend)
		face=clamp(math.atan2(-d.X,-d.Z),-1.3,1.3)
	end
	q.hw=face+side*.34
	q.hr=side*.30
	q.x+=.03*sin(now*.71+self.seed)
	if press>.02 then
		q.hw=face
		q.hr=0
		q.hp=-.62
		q.jaw=.30
		q.hz-=.22
		return stoop,"press",1.3
	end
	if reaching then
		local out=ease(r,.05,1.95)
		local back=ease(r,2.42,2.52)
		q.p2+=.14*out*(1-back)
		q.p3+=.20*out*(1-back)
		q.t3+=side*.34*out*(1-back)
		q.hz-=.30*out*(1-back)
		q.hy-=.30*out*(1-back)
		q.hw+=side*.95*back*(1-ease(r,2.7,3.1))
		q.jaw+=.55*back*(1-ease(r,2.7,3.1))
		self.reaching,self.reachSide,self.reachTime=out*(1-back),side,r
	end
	return stand,"stand",.95
end
-- From where it stands to the face of a locker door. The door itself is only
-- drawn, so there is nothing for a ray to find.
local DOOR=2.36
function act.Check(self,q,e,now,s)
	take(q,stoop)
	local side=if self.seed%2==0 then 1 else -1
	-- Fold until the ear is where a hidden face would be, then nothing.
	local door=DOOR
	local close=ease(e,.10,.70)
	q.hw=side*1.44*close
	q.hr=side*.16*close
	q.hy=5.62-.92*close
	q.hz=-(door-.50)*close+stoop.hz*(1-close)
	q.hx=side*-.10
	q.hp=.02
	q.z+=clamp(1.72-door,-.6,.9)
	q.p3+=.18*close
	q.jaw=.34
	self.palmSide=side
	self.scrape=ease(e,1.42,2.25)
	return stoop,"check",.55
end
function act.Plant(self,q,e,now,s)
	take(q,coil)
	return coil,"coil",.12
end
function act.Lock(self,q,e,now,s)
	if s.driving then
		act.Chase(self,q,1,now,s)
		q.hy+=.55
		q.hp+=.12
		q.jaw=1.42
		return gallop,"drive",.12
	end
	take(q,scream)
	-- It goes on opening after it should have stopped.
	local pull=ease(e,.18,.85)
	q.jaw+=.22*pull
	q.z+=.16*pull
	q.hz+=.10*pull
	q.p3-=.10*pull
	if not self.reduced then
		local shake=ease(e,.10,.24)
		q.hr+=.07*sin(now*71)*shake
		q.hw+=.05*sin(now*53+1)*shake
		q.jaw+=.05*sin(now*89)*shake
		q.t3+=.025*sin(now*47)*shake
	end
	return scream,"scream",.17
end
function act.Pounce(self,q,e,now,s)
	take(q,leap)
	local fall=ease(e,.12,.27)
	q.y-=.30*fall
	q.hy-=.30*fall
	return leap,"leap",.07
end
function act.Miss(self,q,e,now,s)
	local side=if s.serial and s.serial%2==1 then -1 else 1
	if e<.80 then
		take(q,sprawl)
		-- Momentum goes over the hands, then the hips swing out past it.
		local skid=1-ease(e,0,.34)
		q.z-=.55*skid
		q.t0+=.42*(1-skid)
		q.b0-=.34*(1-skid)
		q.p0-=.16*skid
		-- It tries to get up before it has finished falling.
		local heave=pulse(e,.26,.36,.44)+.7*pulse(e,.52,.60,.68)
		q.p3-=.42*heave
		q.p2-=.20*heave
		q.hy+=.52*heave
		q.hw+=.8*heave
		q.hr-=.6*heave
	else
		take(q,crawl)
		q.hy+=.28
		q.hw=.62*sin(e*24)*exp(-(e-.8)*4.6)
		q.jaw=.72
	end
	if side==-1 then
		for _,key in {"t0","t3","b0","b3","hx","hw","hr"} do q[key]=-q[key] end
	end
	self.tangle=if e<.72 then side else nil
	return if e<.80 then sprawl else crawl,if e<.80 then "sprawl" else "gather",if e<.80 then .09 else .36
end
-- The blow that did it. The skull goes round, the hands come open, and then
-- they come back for its own face. It goes over on its heels, down onto one hand,
-- and is still holding what is left with the other when it has had enough.
local function hurt(self,q,e,now,side)
	local reduced=self.reduced
	local down=e>=.56
	-- It does not get down. It goes down, as fast as anything falls.
	self.brisk=true
	take(q,if e<.13 then reel elseif down then nurse else cringe)
	if e<.13 then
		local snap=exp(-e*7)
		q.hw+=.55*snap
		q.hr-=.42*snap
		q.hp+=.34*snap
		q.z+=.40*snap
		q.jaw=1.46
	else
		local shake=if reduced then 0 else 1
		-- Trying to get it off, and it does not come off.
		local rub=pulse(e,.26,.40,.62)+.8*pulse(e,.70,.84,1.18)
		q.hw+=.34*sin(e*29)*rub*shake
		q.hr+=.20*sin(e*23+1)*rub*shake
		q.t3+=.10*sin(e*29+.6)*rub*shake
		q.jaw+=.34*pulse(e,.16,.24,.60)
		if down then
			-- One look for the way out. It has not got eyes, but it knows.
			local turn=ease(e,1.02,1.26)
			q.hw+=.55*turn
			q.hy+=.24*turn
			q.p3-=.12*turn
		end
	end
	if side==-1 then
		for _,key in {"t0","t3","b0","b3","hx","hw","hr"} do q[key]=-q[key] end
	end
	if e<.13 then self.flung,self.clasp=1,0 else self.mask=if down then side else 0 end
	return if e<.13 then reel elseif down then nurse else cringe,if e<.13 then "snap" elseif down then "nurse" else "cringe",
		if e<.13 then .05 elseif down then .26 else .30
end
function act.Stun(self,q,e,now,s)
	local side=if s.serial and s.serial%2==1 then -1 else 1
	if self.hurt then return hurt(self,q,e,now,side) end
	if e<.62 then
		take(q,reel)
		local kick=exp(-e*9)
		q.z+=.35*kick
		q.hr-=.35*kick
	else
		take(q,backing)
		q.hw=.95-.25*ease(e,.62,1.2)
		q.hr=-.34
	end
	if not self.reduced then q.hw+=.30*sin(e*31)*exp(-e*4.2) end
	if side==-1 then
		for _,key in {"t0","t3","b0","b3","hx","hw","hr"} do q[key]=-q[key] end
	end
	if e>=.62 then
		-- Then it goes back to finding out where you are.
		local yaw,near,w=ear(self,now,s.attend or self.base*V(0,2.6,-5))
		q.hw+=(yaw-q.hw)*w
		q.hr+=(near*.3-q.hr)*w
	end
	self.shield=if e<.86 then side else nil
	return if e<.62 then reel else backing,if e<.62 then "reel" else "cower",if e<.62 then .07 else .24
end
function act.Release(self,q,e,now,s)
	if e<1.05 then
		take(q,shriek)
		-- Thrown open, then folded up round whatever that noise was.
		local fold=ease(e,.34,.62)
		for _,name in folding do q[name]+=(stoop[name]-q[name])*fold end
		q.hp-=.42*fold
		q.shrug+=.30*fold
		q.jaw-=.34*fold
		if not self.reduced then
			local shake=1-ease(e,.7,1)
			q.hw+=.16*sin(now*61)*shake
			q.jaw+=.06*sin(now*83)*shake
			q.t3+=.06*sin(now*37)*shake
		end
		self.flung=1-ease(e,.92,1.05)
		self.clasp=ease(e,.14,.30)
		return if fold>.3 then clutch else shriek,"shriek",.10
	end
	take(q,backing)
	local yaw,side,w=ear(self,now,s.attend or self.watch or self.base*V(0,3,-6))
	q.hw=yaw
	q.hr=side*.3*w
	return backing,"cower",.34
end
function act.Down(self,q,e,now,s)
	take(q,over)
	-- It stays to hear whether that is all.
	local yaw,side,w=ear(self,now,s.attend or self.base*V(0,.4,-2.6))
	q.hw=yaw*.9
	q.hr=side*.42*w
	return over,"over",.30
end
function act.Retreat(self,q,e,now,s)
	-- Round first, and the head goes round before the rest of it does.
	local lead=clamp(self.lead or 0,-1.1,1.1)
	if self.speed<4 and e<1.2 then
		local p=if self.hurt then nurse else backing
		take(q,p)
		if self.hurt then
			local side=if s.serial and s.serial%2==1 then -1 else 1
			if side==-1 then for _,key in {"t0","t3","b0","b3","hx","hw","hr"} do q[key]=-q[key] end end
			-- It lets go of its face when it needs the hand.
			if e<.42 then self.mask=side end
		end
		q.hw=q.hw*.3+.8*lead
		q.t3-=.30*lead
		q.b3-=.16*lead
		return p,if self.hurt then "nurse" else "cower",.20
	end
	local posture,key,blend=scramble(self,q)
	q.hw=.55*lead
	return posture,key,blend
end
function act.Recess(self,q,e,now,s)
	take(q,huddle)
	if s.attend then
		local yaw,side,w=ear(self,now,s.attend)
		q.hw=yaw*.8
		q.hr=side*.4*w
	else idle(self,q,now,.5) end
	return huddle,"huddle",.8
end
act.Dormant=act.Recess

local kit={ease=ease,pulse=pulse,hash=hash,beat=beat,post=post,take=take,hang=hang,
	ear=ear,idle=idle,postures=Motion.postures}
Acts.install(act,kit)
-- What it does on the lift. These have no floor under them, or are half way through it.
local slung={}
Climb.install(slung,Acts.place,kit)
Motion.climbs=slung
-- How much of each breath can be seen. The strikes have none to spare.
local lungs={Prowl=.9,Investigate=.9,Search=1,Listen=1,Lurk=1,Siege=1,Check=.55,Recess=1,Dormant=1,Retreat=.8,Down=1,
	Release=.3,Stun=.5,Miss=.5,Chase=.35,Loom=1,Shadow=1,Caged=1,Grope=1,Haul=.9,Sleep=1,Rouse=.4,
	ClimbDoor=.3,ClimbRoof=.5,ClimbHatch=.5,ClimbSill=.6}
-- Ribs, shoulders, a lift of the head, and a mouth that is nearly shut until
-- it falls open to let go. That one can be read in the dark, from in front.
local function swell(q,air,give,depth,abed)
	local a=air*depth
	q.jaw=q.jaw*(1-.55*depth*(1-give))+.40*give*depth
	if abed then
		q.shrug+=.24*a
		q.p3-=.12*a
		q.b0-=.08*a
		q.b3-=.15*a
		q.t3-=.10*a
		q.hx+=.05*a
	else
		q.shrug+=.25*a
		q.p3-=.16*a
		q.p2-=.06*a
		if q.tall<.5 then q.y+=.06*a end
		q.hy+=.14*a
		q.hp+=.07*a
	end
end

-- Beats per second at which each mode is allowed to change its mind.
-- Zero is live: a warning, a strike and true stillness are never held back.
local rates={Prowl=8,Investigate=9,Search=8,Chase=15,Listen=0,Lurk=0,Siege=9,Check=0,Plant=0,Lock=0,
	Pounce=0,Grip=0,Miss=13,Stun=0,Release=0,Down=7,Retreat=15,Recess=5,Dormant=5,
	Sleep=0,Rouse=0,Loom=0,Shadow=0,Grope=8,Caged=0,Haul=9,
	ClimbDoor=0,ClimbRoof=11,ClimbHatch=0,ClimbSill=0,ClimbDive=0}
local twitchy={Prowl=1,Investigate=.8,Search=1,Siege=.7,Retreat=.9,Recess=.6,Dormant=.6,Down=.8,Lurk=.45,Loom=.35,Haul=.8,Grope=.7}
local fast={Plant=true,Lock=true,Pounce=true,Grip=true,Chase=true,ClimbDive=true}
-- Which end of it is on the floor is the server's to say. Between hearing that
-- it means to do something and being in a position to, it does the other thing.
local feet={Listen="Listen",Lurk="Listen",Siege="Listen",Check="Listen",Loom="Down",Grope="Listen",Shadow="Listen"}
local hands={Prowl=true,Investigate=true,Search=true,Chase=true,Retreat=true,Recess=true}
Motion.modes=act
-- What it may be doing while it has somebody by the ankle.
local towing={Prowl=true,Investigate=true,Search=true,Listen=true,Lurk=true,Retreat=true,Down=true,Loom=true,Haul=true}

-- How far a loose hand sticks out of its wrist in some direction, from the
-- same knuckles that Pose.arm will bend. Keeps it out of floors and doors.
local function proud(l,way)
	local d=l.frame:VectorToObjectSpace(way)
	local y,z=-d.Y,-d.Z
	local a=l.curl
	local b=a+l.hook+.29
	local my,mz=.63*sin(a),.74+.63*cos(a)
	local far=max(.74*z,y*my+z*mz,y*(my+.69*sin(b))+z*(mz+.69*cos(b)))
	if (l.point or 0)>0 then
		a*=1-l.point
		b=a+l.hook*(1-l.point)+.34
		my,mz=.56*sin(a),.74+.56*cos(a)
		far=max(far,y*(my+.59*sin(b))+z*(mz+.59*cos(b)))
	end
	return far
end
-- How far a hand in the air has to rise to clear the floor it is crossing.
-- On a seam that is a little of the floor it left and a little of the next.
local function clearance(l,ground,t)
	local old=l.ground or ground
	local n,m=ground.UpVector,old.UpVector
	local high=(l.frame.Position-ground.Position):Dot(n)*t+(l.frame.Position-old.Position):Dot(m)*(1-t)
	return max(0,max(.20,.075+proud(l,-n:Lerp(m,1-t)))-high)
end

-- Ground covered turns the stride over. Time only ever finishes a step that
-- the body has stopped paying for.
local function stride(self,dt,p,gait,upright,mode,e)
	local travel,speed=self.travel,self.speed
	local run=gait==bound or gait==scuttle
	-- On its hands it takes long slow ones. It is a big thing and there is no hurry.
	local length=self.cadence or (if upright then 1.9+.34*speed elseif gait==creep then 2.9+.42*speed else 2.3+.40*speed)
	self.stride=length
	-- An arm that long is not thrown forward in less than a quarter of a second,
	-- however slowly the rest of it is going.
	local duty=clamp((if upright then 2.2 else 4.3)/length,.29,if upright then .64 else .66)
	self.duty=duty
	self.phase+=travel/length
	local going=clamp(speed/3,0,1)
	-- At a run the next print is sampled less often. On a grade it is
	-- looked for up or down the slope, not out in the air ahead.
	self.coarse=if run then 1.4 else .8
	local n=self.base.UpVector
	local way=self.course-up*(self.course:Dot(n)/n.Y)
	local reach=duty*length*.5*going
	-- In a listening pause a raised hand stays raised.
	local frozen=mode=="Listen" and not self.stands and e<1.15
	local air=0
	for _,l in self.limbs do if not l.down and not l.free then air+=1 end end
	for i,l in self.limbs do
		if l.free then continue end
		local cycle=self.phase-gait[i]
		local index=floor(cycle)
		local psi=cycle-index
		local side=l.side
		local drag=not l.hand and side==self.lame and not upright and (mode=="Prowl" or mode=="Search")
		local home=if l.hand then V(side*p.ax,0,p.az) else V(side*(p.fx+(if drag then .14 else 0)),0,p.fz+(if drag then .42 else 0))
		local spot=self.base*home
		local toe=if l.hand then (if self.strict then 0 else -side*(if run then .06 else .30))
			else -side*(if upright then .16 else (if drag then .95 else .42))
		if l.down then
			local gone=l.ground.Position-spot
			local behind=-gone:Dot(self.course)
			local due=going>.2 and l.index~=index and psi>=duty and 1-psi>.10
			local socket=l.socket or spot
			local taut=if l.hand then (l.frame.Position-socket).Magnitude>Pose.Reach-.10
				else (Pose.ankle(side,l.frame,l.heel).Position-socket).Magnitude>Pose.Leg-.05
			local far=if going>.2 then behind>reach+1.1 or (gone*flat).Magnitude>reach+2.4
				else (gone*flat).Magnitude>(if mode=="Shadow" then 2.4 elseif upright then .85 else 1.35) and air<1 and not frozen
			-- It has turned over its own feet. Nothing stands with them crossed.
			if not l.hand and going<=.2 and air<1 and not frozen and mode~="Shadow"
				and side*self.base:PointToObjectSpace(l.ground.Position).X<(if upright then .20 else .45) then far=true end
			-- As near as it is going to get. Picking it up again would not help.
			if taut and not l.hand and going<=.2 and (gone*flat).Magnitude<.12 then taut=false end
			-- Fallen on top of its own hand. It has to come out from under.
			if l.hand and (l.frame.Position-socket).Magnitude<.8 then taut=true end
			-- In somebody else's step it goes a little early rather than twice.
			if taut and gait==even and going>.2 and l.index~=index and psi>duty-.16 then due=true end
			if self.late==i then
				-- One more than there should have been.
				self.late=nil
				lift(self,l,.34)
				air+=1
			elseif due then
				l.index=index
				lift(self,l,nil,1-psi)
				air+=1
			elseif taut or far then
				l.index=index
				lift(self,l,if going>.2 then .13 else (if taut then .16 else .30))
				air+=1
			else
				-- Weight rolls off the heel of the hand and out through the tips.
				local late=clamp(behind/2.2,0,1)
				if l.hand then
					l.arch=p.arch+(.92-p.arch)*late*going*.7
					l.frame=resting(l,l.ground,l.arch)
				else
					l.heel+=(p.heel+(1.02-p.heel)*late*going-l.heel)*(1-exp(-16*dt))
				end
				l.load=min(1,l.load+dt*22)
			end
		end
		if not l.down and not l.free then
			local left
			if self.halt then
				-- One comes down with yours. The other is held up in the air
				-- until you have had time to be sure.
				l.u=if self.hang==i then min(max(l.u,.42),l.u+dt/.3) else min(1,l.u+dt/.17)
				left=0
			elseif l.window then
				l.u=min(1,l.u+max(travel/(length*l.window),if frozen then 0 else dt/.52*(1-going)))
				left=(1-l.u)*l.window*length
			else
				l.u=min(1,l.u+dt/l.time)
				left=(1-l.u)*l.time*speed
			end
			local u=l.u
			local target=spot+way*(left+reach)
			local look=self.base.LookVector
			look=(CFrame.fromAxisAngle(up,toe)*look)
			local ground=seat(self,l,target,look)
			l.goal=ground
			if l.hand then
				l.spread=if run then 1.05 else 1.22
				local arch=if run then .12 else p.arch
				l.arch=l.began+(arch-l.began)*u
				local down=resting(l,ground,l.arch)
				local t=u*u*(3-2*u)
				local high=if run then 1.15 else .60+.02*speed
				local h=high*sin(PI*u^(if run then .72 else .82))
				local over=O
				if l.feel then
					-- Past the mark, a touch, back a little, then the weight.
					local touch=pulse(u,.34,.60,.80)
					h*=1-.93*pulse(u,.46,.60,.72)
					over=self.course*.62*touch
				end
				local trail=-(if run then .55 else .80)*pulse(u,0,.30,.66)+.34*pulse(u,.42,.72,1)
				l.frame=(l.from:Lerp(down,t)+over+up*h)*R(trail,0,0)
				l.curl=.12+.95*pulse(u,.02,.26,.72)
				l.hook=.20+.62*pulse(u,.05,.34,.80)
				if u<.8 then l.load=min(l.load,max(0,1-u*6))
				else
					-- The nails arrive first and the palm comes down behind them.
					Pose.tips(side,ground,l.spread,l.tips)
					l.load=max(l.load,(u-.8)*5)
				end
				l.frame+=up*(clearance(l,ground,t)*min(1,2-2*l.load))
			else
				local down=resting(l,ground)
				local t=u*u*(3-2*u)
				local h=(if self.halt and self.last==i then .62 elseif drag then .07 elseif run then .80 elseif upright then .22 else .34)*sin(PI*u^.8)
				local tip=if drag then -.55 else -.75*pulse(u,0,.3,.8)+.18*pulse(u,.5,.8,1)
				l.frame=(l.from:Lerp(down,t)+up*h)*R(tip*(if drag then sin(PI*u) else 1),0,0)
				l.heel=l.sole+(p.heel-l.sole)*u+.42*sin(PI*u)
			end
			if u>=1 then settle(l) end
		end
	end
end

-- A free hand or foot chases its goal and never quite holds it.
local function drift(l,goal,weight)
	-- Fed back into itself every frame, so it must stay square.
	l.frame=if l.frame then l.frame:Lerp(goal,weight):Orthonormalize() else goal
end
local function catch(self,l,duration)
	if l.free then
		l.free,l.down=false,false
		l.index=nil
		lift(self,l,duration)
	end
end

local hanging=R(-1.42,0,0)
local function cover(self,side)
	return self.out.Head*Pose.palm(V(side*.66,-.72,.06),V(-side*.10,.95,.10),V(side,.10,-.10))
end
-- And over the front of it, heel to the jaw and the fingers up past the brow.
local function mask(self,side)
	return self.out.Head*Pose.palm(V(side*.34,-.80,-.70),V(-side*.26,.95,-.02),V(side*.30,.10,-1))
end
-- What to add to a limb so that its end stays this far from its root.
local function room(delta,out,least,n)
	local gap=least-delta.Magnitude
	if gap<=0 then return O end
	-- Along the floor only. Its height was chosen to clear it.
	local high=delta:Dot(n)
	local level=delta-n*high
	out-=n*out:Dot(n)
	return (level+out*gap*2).Unit*math.sqrt(max(0,least*least-high*high))-level
end

-- Hands that are not on the ground. Everything is relative to a shoulder so
-- an arm trails the chest it hangs from.
local function handle(self,l,mode,e,now,shoulder,dt,given)
	local side=l.side
	local turn=self.base.Rotation
	local curl,hook,spread,point=.34,.52,1,0
	local rate,goal=9,nil
	local held=if given then nil else self.hold[l.key]
	if given then
		goal,rate=given[side],1e4
		curl,hook,spread=given.curl or .3,given.hook or .5,given.spread or 1
	elseif held then
		goal,rate=held.frame,held.rate or 14
		curl,hook,spread,point=held.curl or .3,held.hook or .5,held.spread or 1.1,held.point or 0
	elseif mode=="Pounce" then
		local t=ease(e,0,.10)
		goal=C(self.base*V(side*(1.10-.42*t),2.95+.50*t,-3.2-1.55*t))*turn*R(.62,side*.10,side*.22)
		curl,hook,spread,rate=.10,.55,1.5,34
	elseif self.flung and self.flung>0 then
		-- The hands come off as if burnt, one high and one low, and then
		-- go to its own head.
		local high=side==(if self.seed%2==0 then 1 else -1)
		local f,w=self.flung,self.clasp
		local wild=C(shoulder+turn*(if high then V(side*1.7,1.9,-1.1) else V(side*2.3,-.7,.9)))
			*turn*R(if high then 1.0 else .35,-side*.5,-side*.45)
		goal=wild:Lerp(cover(self,side),w)
		curl,hook,spread,rate=.10+.08*w,.85-.35*w,1.45-.3*w,if w<1 then 30 else 24*f+6
	elseif self.mask==side or self.mask==0 then
		-- Held there, and dragged down it.
		goal=mask(self,side)*C(0,.03*sin(now*17+side),0)
		curl,hook,spread,rate=.34,.46,1.15,26
	elseif self.shield==side then
		-- Clapped over the ear, because that is what was hurt.
		goal=cover(self,side)
		curl,hook,rate=.18,.5,24
	elseif self.reaching and self.reachSide==side then
		local w,r=self.reaching,self.reachTime
		local tremble=if self.reduced then 0 else .035*w*sin(now*41)
		if r<2.42 then
			goal=C(shoulder+turn*V(side*(.30-.45*w),-3.5+2.9*w+tremble,-.4-3.35*w))*turn*R(-1.35+1.42*w,0,side*.25*w)
			curl,hook,spread,rate=.32-.42*w,.5-.28*w,1+.6*w,7
		else
			-- Burnt, or believes it. The hand goes to the chest and is held.
			goal=C(shoulder+turn*V(-side*.35,-1.05,-.85))*turn*R(-.2,side*1.1,side*1.2)
			curl,hook,spread,rate=.95,1.1,.7,30
		end
	elseif mode=="Check" and self.palmSide==side then
		-- Flat against the door, fingers up. One of them comes down it.
		local w=ease(e,.38,.80)
		local door=DOOR
		local drop=1.55*self.scrape
		-- The palm comes off the metal and leaves the one nail on it. How
		-- near the wrist may come is settled below, by what is touching.
		local hook2=ease(e,1.22,1.46)
		local flatHand=C(self.base*V(side*.98,4.70-drop,-(door-.18)))*turn*R(PI/2-.80*hook2,0,0)*R(0,-side*.16,0)
		local hang=C(shoulder+turn*V(side*.3,-3.6,.5))*turn*hanging
		goal=hang:Lerp(flatHand,w)
		curl,hook,spread=.34*(1-w)+1.05*hook2,.5*(1-w)+1.0*hook2,1+.55*w
		point,rate=hook2,if w<1 then 9 else 22
	else
		-- Dead weight. The palms face back and the fingers reach the shins.
		local swing=if self.speed>1 and mode~="Shadow" then .5*sin((self.phase+(if side==1 then .5 else 0))*TAU)*min(1,self.speed/8) else 0
		goal=C(shoulder+turn*V(side*.34,-3.98,-.22+swing))*turn*hanging*R(0,side*.35,0)
		rate=if self.speed>1 then 6 else 4.2
		if hash(self.seed+side,floor(now*1.9),51)<.10 then hook+=.55 end
	end
	-- Carried along, so a lunge does not leave the hands behind.
	if l.frame and not given and not (held and held.still) then l.frame+=self.moved*(if mode=="Pounce" or held then 1 else .8) end
	-- A stooped back would put slack fingers through the floor.
	if not given and not held and goal.LookVector.Y<-.4 then
		local clear=self.base.Position.Y+.24-1.9*goal.LookVector.Y
		if goal.Position.Y<clear then goal+=up*(clear-goal.Position.Y) end
	end
	local delta=goal.Position-shoulder
	if delta.Magnitude>Pose.Reach-.06 then goal=goal-delta*(1-(Pose.Reach-.06)/delta.Magnitude) end
	drift(l,goal,1-exp(-rate*dt))
	if held and held.round then
		-- By way of the air beside them. Neither end of it goes through anybody.
		for _,at in {l.frame.Position,l.frame*V(0,0,-1.4)} do
			local off=(at-held.round)*flat
			local span=off.Magnitude
			if span<1.12 then l.frame+=(if span>.05 then off.Unit else turn.LookVector*-1)*(1.12-span) end
		end
	end
	delta=l.frame.Position-shoulder
	if delta.Magnitude>Pose.Reach-.03 then l.frame=l.frame-delta*(1-(Pose.Reach-.03)/delta.Magnitude) end
	local w=1-exp(-(if given then 1e4 else 20)*dt)
	l.curl+=(curl-l.curl)*w
	l.hook+=(hook-l.hook)*w
	l.spread+=(spread-l.spread)*w
	l.point=point
	l.load=0
	-- Down through a hole, or over an edge. There is no floor to keep it out of.
	if held and held.deep then return end
	-- Somewhere it was put on purpose. On the way there it still has to miss
	-- the floor.
	local placed=held and held.still and held.free
	if given or placed and (l.frame.Position-goal.Position).Magnitude<.05 then return end
	-- Upright it stands plumb, and the floor beside it on a ramp does not.
	local under=if given then nil else self.patches[0]
	local n,floor=self.base.UpVector,self.base.Position
	if under then n,floor=under.normal,under.point end
	local low=.04+proud(l,-n)-(l.frame.Position-floor):Dot(n)
	if low>0 then l.frame+=n*low end
	if placed then return end
	l.frame+=room(l.frame.Position-shoulder,turn*V(side*.86,0,-.5),.92,n)
	if mode=="Check" then
		local look=self.base.LookVector
		local deep=(l.frame.Position-self.base.Position):Dot(look)+max(.12,proud(l,look))-(DOOR-.02)
		if deep>0 then l.frame-=look*deep end
	end
end

-- s: {cframe, mode, began, attend, pace, serial, driving}, and for the long
-- night {touch, breath, cycle, out, turn, turned, face, gap, beside, gate, blow,
-- drag, load}. What each is for is written down in HuskActs, and in HuskClimb
-- what it is lent for the last three minutes. A grip carries
-- its own performance, sampled from the victim, in place of a mode.
function Motion:step(dt,s,now,grip)
	local mode=if grip then "Grip" elseif act[s.mode] or slung[s.mode] then s.mode else "Listen"
	if s.drag and towing[mode] then mode="Haul" end
	local marker=s.cframe
	self.dt=dt
	local e=max(0,now-(s.began or now))
	local stands
	if s.tall~=nil and (feet[mode] or hands[mode]) then
		stands=s.tall
		if s.poised then
			if now<s.poised then stands=not stands
			elseif feet[mode] then e=min(e,now-s.poised) end
		end
		if stands and hands[mode] then mode="Listen" elseif not stands and feet[mode] then mode=feet[mode] end
	end
	self.stands=stands
	-- What became of it the last time, and how lately.
	self.hurt=s.hurt~=nil and now-s.hurt<20
	local where=marker.Position
	local hit=fast[mode]
	-- The marker arrives some twenty times a second, and never quite evenly. Cross each gap
	-- in as long as the last few of them took to come, so that ground covered is even and
	-- the stride does not stutter with it. Any quicker and he stands and leaps by turns.
	local fresh=not self.at or (self.to-where).Magnitude>max(THROWN,min(self.went,TOP)*min(now-self.cameAt+.15,.75))
	if fresh then
		self.at,self.core,self.to,self.fromAt,self.k=where,where,where,where,1
		self.every,self.cameAt,self.went=EVERY,now,s.pace or 0
		self.yaw=math.atan2(-marker.LookVector.X,-marker.LookVector.Z)
		self.course=(marker.LookVector*flat).Unit
		-- Already walking when it came into view, so already in stride.
		self.speed=if s.pace and s.pace>1 then s.pace else 0
		self.moving,self.travel=if self.speed>1 then 1 else 0,0
		self.mode,self.key,self.earGoal,self.earNow,self.watch=nil,nil,nil,nil,nil
		self.reachAt,self.lastTall=nil,nil
		self.tilt,self.turn,self.over=nil,nil,nil
		self.halt,self.late,self.hang,self.cadence=nil,nil,nil,nil
		self.casing,self.perch,self.grips=nil,nil,nil
		self.den,self.jamb=nil,nil
		for i=1,5 do self.fold[i]=1 end
		table.clear(self.patches)
	elseif where~=self.to then
		self.fromAt,self.to,self.k=self.core,where,0
		-- Longer than that and he had stopped, or the line had.
		local gap=now-self.cameAt
		if gap<.16 then self.every+=(clamp(gap*GLIDE,EVERY,LATE)-self.every)*.2 end
		self.cameAt,self.went=now,min(s.pace or self.speed,TOP)
	end
	local before=self.at
	local cross=self.every
	if hit and mode~="Chase" then cross=.034
	elseif self.went>1 then cross=max(cross,(self.to-self.fromAt).Magnitude/(self.went*HASTE)) end
	self.k=min(1,self.k+dt/cross)
	local core=self.core
	self.core=self.fromAt:Lerp(self.to,self.k)
	if mode~=self.mode then
		self.lastMode=self.mode
		self.lastTall=self.live.tall>.5 and self.mode~=nil
		self.mode=mode
		self.reachAt=nil
		self.halt,self.late,self.hang,self.cadence=nil,nil,nil,nil
		self.casing,self.perch,self.grips=nil,nil,nil
		self.gate,self.steep,self.limbs[1].bent,self.limbs[2].bent=nil,nil,nil,nil
		table.clear(self.landing)
		if mode=="Release" then
			self.watch=s.attend or (if self.base then self.base*V(0,2.4,-7) else marker*V(0,1,-7))
		end
		self.lame=if self.seed%2==0 then 1 else -1
		if mode~="Listen" and mode~="Lurk" and mode~="Siege" and mode~="Check" and mode~="Investigate" and mode~="Retreat" then
			self.earGoal=nil
			self.earNow=0
		end
	end
	-- Some acts are up against something the server only knows roughly. The
	-- drawn body closes the last stud or two and gives it back afterwards.
	local place,want,quick,toward=if grip then nil else Acts.place[mode],O,14,nil
	if place then want,quick,toward=place(self,s,now,e,fresh)
	elseif not grip and not fresh and (not hit or mode=="Chase") then
		-- It is given back while it is going somewhere, not all at once and never
		-- while it is getting down.
		local changing=stands==false and s.poised~=nil and now<s.poised+Motion.Drop+.05
		quick=if changing or (self.core-core).Magnitude<.0005 then 0 elseif hit then 7 else 1.2+.22*(s.pace or 7)
	end
	local short=want-self.astray
	local span=short.Magnitude
	if fresh or span<=quick*dt then self.astray=want
	elseif span>0 then self.astray+=short*(quick*dt/span) end
	self.at=self.core+self.astray
	local under=self.patches[0]
	if under then
		-- Along the floor it is standing on, not through it.
		local n=under.normal
		self.at-=up*(self.astray:Dot(n)/n.Y)
	end
	if fresh then
		before=self.at
		if toward then self.yaw=math.atan2(-toward.X,-toward.Z) end
	end
	local gone=(self.at-before)*flat
	self.travel,self.moved=gone.Magnitude,self.at-before
	local speed=self.travel/max(dt,1/500)
	self.speed+=(speed-self.speed)*(1-exp(-14*dt))
	if self.travel<.0005 and self.speed<.4 then self.speed=0 end
	self.moving+=((if self.speed>1 then 1 else 0)-self.moving)*(1-exp(-10*dt))
	self.rush=self.speed>(if self.rush then 11.5 else 13.2)
	if self.travel>.004 then
		-- By angle. Blending opposite vectors would leave it reaching the
		-- wrong way for as long as it takes rounding to decide a side.
		local swing=math.atan2(self.course:Cross(gone).Y,self.course:Dot(gone))
		self.course=(CFrame.fromAxisAngle(up,swing*(1-exp(-26*dt)))*self.course*flat).Unit
	end

	-- It is drawn the way it is going. Nothing walks away from you backwards.
	local aim=toward or marker.LookVector
	local yaw=math.atan2(-aim.X,-aim.Z)
	self.lead=wrap(yaw-self.yaw)
	self.yaw+=self.lead*(1-exp(-(if hit then 60 elseif mode=="Retreat" then 26 else 15)*dt))
	local point,normal=plane(self,0,self.at-up*HEIGHT)
	local abed=mode=="Sleep" or mode=="Rouse"
	if abed and self.probe and not self.patches[0] then
		-- Laid on the floor by whoever put it there, not held over it.
		point,normal=plane(self,0,self.at-up*.2)
	end
	local tall=self.live.tall
	self.tilt=if self.tilt then self.tilt:Lerp(normal:Lerp(up,clamp(tall,0,1)),1-exp(-12*dt)) else normal
	local tilt=self.tilt.Unit
	local look=V(-sin(self.yaw),0,-cos(self.yaw))
	local base=if grip then grip.root else rest(point,tilt,look)
	-- Attack marks keep the bearing. Only their rise follows a grade.
	if mode=="Plant" or mode=="Lock" then
		local straight=(marker.LookVector*flat).Unit
		straight-=up*(straight:Dot(tilt)/tilt.Y)
		base=rest(point,tilt,straight.Unit)
	end
	if grip and self.key~="grip" then self.slide=if self.base and not fresh then self.base else nil self.slideAt=now end
	if not grip and self.key=="grip" then self.slide,self.slideAt=self.base,now end
	if self.slide then
		local w=ease(now-self.slideAt,0,if grip then .16 else .30)
		if w>=1 or fresh or hit and not grip then self.slide=nil else base=self.slide:Lerp(base,w) end
	end
	self.base=base
	if mode=="Sleep" or mode=="Rouse" and not self.den then self.den=base end
	-- Which of the three things it does in its sleep, and for how long now.
	if abed and s.turn~=self.turn then
		self.turn=s.turn
		self.turnAt=s.turned or (if fresh then now-9 else now)
	elseif not abed then self.turn=nil end

	self.reaching,self.tangle,self.shield,self.flung,self.clasp,self.palmSide,self.mask,self.doorSide=nil,nil,nil,nil,nil,nil,nil,nil
	local q,posture,key,blend=self.q,nil,nil,nil
	table.clear(self.hold)
	self.tempo,self.shallow,self.brisk,self.close,self.limit=nil,nil,nil,nil,nil
	if not abed then
		-- Whatever was still lying down gets up with the rest of it.
		for i=1,5 do self.fold[i]=min(1,self.fold[i]+dt*(if hit then 12 else 3.4)) end
	end
	if grip then
		copy(grip.q,q)
		posture,key,blend=grip.posture or stoop,"grip",.14
	else posture,key,blend=(act[mode] or slung[mode])(self,q,e,now,s) end

	-- In a high room the nape straightens last. The same rig can then
	-- hinge all the way down to its four-point gait under the next lintel.
	if s.size and key=="stand" and not s.folded then
		q.y,q.p1,q.p2,q.p3=4.05,.08,.12,.18
		q.hy,q.hz=7.61,-.54
	end

	-- A new posture starts from whatever was on screen. Standing up and
	-- getting down travel along the spine, a joint at a time, in lurches.
	if key~=self.key then
		local crossing=abs(q.tall-self.live.tall)>.5 and not fresh and not self.brisk
		copy(self.live,self.from)
		self.key=key
		-- A strike does not wait for the packet that announced it.
		self.shiftAt=if hit then now-min(e,.07) else now
		self.shift=if fresh then 0 elseif crossing and not hit and not grip then (if q.tall>.5 then Motion.Rise else Motion.Drop) else blend
		self.stagger=if crossing and not grip then .52 elseif hit then 0 else .25
		self.lurch=crossing and not hit and not self.reduced
		-- Getting up begins at the hips. Getting down begins with the head.
		self.rising=crossing and not hit and not grip
		self.falling=crossing and hit and not grip
		self.bow=self.rising and q.tall<.5
		-- Told of it a moment late, it is a moment further into it.
		if self.rising and stands~=nil and s.poised then self.shiftAt=clamp(s.poised,now-.12,now) end
	end
	local live=self.live
	local t=now-self.shiftAt
	if t<self.shift then
		local each=self.shift*(1-self.stagger)
		for _,row in fields do
			local name=row[1]
			local turn=if self.bow then 4-row[2] else row[2]
			local w=clamp((t-self.shift*self.stagger*turn*.25)/each,0,1)
			if self.lurch then
				local n=w*3
				local whole=floor(n)
				w=min(1,(whole+ease(n-whole,.12,.56))/3)
			else w=w*w*(3-2*w) end
			live[name]=self.from[name]+(q[name]-self.from[name])*w
		end
	else copy(q,live) end
	if self.limit then live.hz=max(live.hz,self.limit) end

	local shown=self.shown
	-- Nor is getting up or down ever done in steps, or going down at a run.
	local rate=if self.reduced or (self.rising or self.falling) and t<self.shift then 0 else self.tempo or rates[mode] or 8
	if rate==0 or fresh then
		copy(live,shown)
		self.beat=nil
	else
		local k=beat(self.seed,now,rate)
		if k~=self.beat then
			self.beat=k
			copy(live,shown)
		elseif self.close then
			-- Up against something. How far off it is cannot wait for a beat.
			shown.z,shown.hz=live.z,live.hz
		end
	end
	-- Breath is never held to a beat. It goes on underneath all of it.
	local air,give=Motion.lung(now,s.breath,s.cycle,s.out)
	-- Asleep or on its feet, a breath that has stopped has stopped halfway.
	local stopped=self.turn=="Hush" or s.breath~=nil and s.out~=nil and s.out<=.05
	if stopped then
		if fresh then air,give=.55,0 else air,give=self.air,self.give end
	end
	if fresh then self.air,self.give=air,give
	else
		self.air+=clamp(air-self.air,-5*dt,5*dt)
		self.give+=clamp(give-self.give,-9*dt,9*dt)
	end
	-- A figure with nobody's clock behind it is not seen to breathe.
	local depth=if s.breath then (lungs[mode] or 0)*(1-.6*clamp((self.speed-9)/10,0,1))*(self.shallow or 1) else 0
	local drawn=copy(shown,self.drawn)
	swell(drawn,self.air,self.give,depth)
	-- Upright on a ramp one foot is lower than the other, and it stands on both.
	local low=0
	if not grip and not abed and drawn.tall>.3 then
		for i=3,4 do
			local l=self.limbs[i]
			local ground=l.goal or l.ground
			if ground and not l.free then low=max(low,clamp(base.Position.Y-ground.Position.Y,0,1)*drawn.tall) end
		end
	end
	self.sunk=if fresh then low else (self.sunk or 0)+(low-(self.sunk or 0))*(1-exp(-10*dt))
	drawn.y-=self.sunk
	drawn.hy-=self.sunk
	local out=self.out
	local fit=if self.reduced or not twitchy[mode] then nil else spasm(self.seed,now)
	if fit then
		local a=twitchy[mode]
		local function kick(salt) return (hash(self.seed,fit,salt)*2-1)*a end
		drawn.hr+=1.0*kick(61)
		drawn.hw+=.7*kick(62)
		drawn.t3+=.34*kick(63)
		drawn.b3+=.26*kick(64)
		drawn.jaw+=.5*abs(kick(65))
		drawn.shrug+=.4*abs(kick(66))
	end
	Pose.trunk(out,base,drawn)
	local fold,lying=self.fold,0
	for i=1,5 do lying=max(lying,1-fold[i]) end
	if lying>.001 then
		-- One body, two postures. What has not got up yet is still in the den.
		local laid=copy(self.bq,self.laid)
		swell(laid,self.air,self.give,if not s.breath then 0 elseif mode=="Sleep" then 1 else .4,true)
		Pose.trunk(self.side,self.den*Acts.Bed,laid)
		Pose.fold(out,self.side,fold)
	end
	self.fit=fit

	local ease12=1-exp(-(if fresh or hit then 40 else 12)*dt)
	self.elbow=if fresh then posture.elbow else self.elbow:Lerp(posture.elbow,ease12)
	self.knee=if fresh then posture.knee else self.knee:Lerp(posture.knee,ease12)
	local limbs=self.limbs
	local upright=posture.tall>.5
	local slam=(mode=="Plant" or mode=="Lock") and not s.driving
	local flying=mode=="Pounce"
	self.strict=mode=="Lock" or mode=="Plant"
	local turn=base.Rotation
	for i=1,2 do
		local l=limbs[i]
		local side=l.side
		-- A long reach draws the whole girdle round after it.
		local lead=if l.frame then clamp(-base:PointToObjectSpace(l.frame.Position).Z-1.4,-1.6,2.6) else 0
		local shrug,round=drawn.shrug,if upright then .10 else clamp(.20*lead,-.35,.5)
		if fold[4]<1 then
			shrug=self.laid.shrug+(shrug-self.laid.shrug)*fold[4]
			round=Acts.Tuck[side]+(round-Acts.Tuck[side])*fold[4]
		end
		l.socket=Pose.shoulder(out,side,shrug,round)
	end
	for i=3,4 do limbs[i].socket=Pose.hip(out,limbs[i].side) end
	if fresh then
		for _,l in limbs do
			l.free,l.down=true,false
			l.index=nil
			l.arch,l.heel=if l.hand then posture.arch or 0 else 0,posture.heel
			l.spread=1.2
			local home=if l.hand then V(l.side*(posture.ax or 1),0,posture.az or -1) else V(l.side*posture.fx,0,posture.fz)
			l.frame=resting(l,seat(self,l,base*home,look),l.arch)
			l.point=0
			local held=self.hold[l.key]
			if held then
				l.frame,l.heel=held.frame,held.heel or l.heel
				l.curl,l.hook,l.spread=held.curl or l.curl,held.hook or l.hook,held.spread or l.spread
			end
		end
	end
	for i,l in limbs do
		local side=l.side
		local free=self.hold[l.key]~=nil or (if l.hand then upright or flying or grip~=nil or self.shield==side or self.mask==side or self.mask==0
			or (self.flung or 0)>0
			else flying)
		-- Coming down off its feet, a hand hangs until the floor is near
		-- enough to take it. The body has to arrive first.
		if l.hand and l.free and not free and not slam and not fresh
			and (base*V(side*(posture.ax or 1),0,posture.az or -1)-l.socket).Magnitude>Pose.Reach-.25 then free=true end
		if free then
			if l.down or not l.free then release(l) end
		elseif slam and l.hand then
			-- Both palms at once, square to the lane, from wherever they were.
			local mark=base*V(side*coil.ax,0,coil.az)
			local ground=seat(self,l,mark,base.LookVector)
			local off=not l.ground or (l.ground.Position-ground.Position).Magnitude>.03
				or l.ground.LookVector:Dot(ground.LookVector)<.99999
			if l.free or (l.down and off) or not l.slam then
				l.free=false
				local rush=if mode=="Plant" then max(.055,.125-e) else .05
				lift(self,l,rush)
				l.slam=true
			end
			l.goal=ground
			l.spread=.92
			if not l.down then
				l.u=if fresh or (mode=="Lock" and e>.2) then 1 else min(1,l.u+dt/l.time)
				-- Nothing lands before the shoulders are low enough to reach.
				if (resting(l,ground,0).Position-l.socket).Magnitude>Pose.Reach-.002 then l.u=min(l.u,.5) end
				local u=l.u
				l.arch=l.began*(1-u)
				l.frame=(l.from:Lerp(resting(l,ground,0),u*u)+up*(.95*sin(PI*u)*(1-u)))*R(.7*sin(PI*u),0,0)
				l.curl,l.hook=.05,.3
				-- Fingers flatten into the slam instead of through it.
				Pose.tips(side,ground,l.spread,l.tips)
				l.load=max(0,u*2-1)
				l.frame+=up*(clearance(l,ground,1)*(1-l.load))
				if u>=1 then
					l.arch=0
					settle(l)
				end
			else l.load=min(1,l.load+dt*30) end
			continue
		elseif l.free then catch(self,l,if self.landing[l.key] then self.landing[l.key] elseif self.tangle then .10 elseif l.hand then .15+.05*side*(if self.seed%2==0 then 1 else -1) else .16) end
		l.slam=nil
	end
	if not grip then
		local gait=if mode=="Shadow" then even elseif upright then limp elseif mode=="Chase" or s.driving then bound elseif key=="flee" then scuttle else creep
		if slam then
			for i=1,2 do limbs[i].free=true end
			stride(self,dt,posture,gait,upright,mode,e)
			for i=1,2 do limbs[i].free=false end
		else stride(self,dt,posture,gait,upright,mode,e) end
	else
		self.stride,self.duty=3,.6
		for i=3,4 do
			local l=limbs[i]
			local side=l.side
			local stance=grip.stance
			local home=if stance then grip.root*V(side*stance.X,stance.Y,stance.Z) else grip.root*V(side*(.72+.06*side),0,.15-.34*side)
			if l.down and (l.ground.Position-home).Magnitude>1.1 then lift(self,l,.22) end
			if not l.down then
				l.u=min(1,l.u+dt/(l.time or .2))
				l.goal=seat(self,l,home,CFrame.fromAxisAngle(up,-side*.26)*grip.root.LookVector)
				local u=l.u
				l.frame=l.from:Lerp(resting(l,l.goal),u*u*(3-2*u))+up*(.3*sin(PI*u))
				l.heel=l.sole*(1-u)+.08*u
				if u>=1 then settle(l) end
			end
		end
	end
	-- One hand explores on its own while the rest of it is still.
	local pat
	if mode=="Search" and self.speed<1.2 then
		local k=floor(now/1.9)
		pat=if hash(self.seed,k,71)<.5 then 1 else 2
		local l=limbs[pat]
		if l.down then
			local a=now/1.9-k
			local n=floor(a*4)
			local x=l.side*(.7+1.3*hash(self.seed,k*4+n,72))
			local z=-2.0-1.5*hash(self.seed,k*4+n,73)
			local lifted=sin(PI*clamp((a*4-n)*1.5,0,1))
			local spot,m=plane(self,limbs[pat].key+8,base*V(x,0,z))
			if a<.92 and not self.reduced then
				l.pat=true
				local goal=rest(spot,m,CFrame.fromAxisAngle(up,-l.side*.3)*look)*C(0,.26+.46*lifted,0)*R(.22*lifted,0,0)
				l.wander=if l.wander then l.wander:Lerp(goal,1-exp(-24*dt)) else l.frame:Lerp(goal,.3)
			end
		end
	end
	for i=1,2 do
		local l=limbs[i]
		if l.wander and (i~=pat or not l.down or not l.pat) then
			-- Come back to the same print without having left it.
			l.wander=nil
			if l.down then
				l.from=l.last or l.frame
				l.down=false
				l.u,l.time,l.window,l.feel=0,.16,nil,false
				l.began=l.arch
			end
		end
		l.pat=nil
	end

	for i=1,2 do
		local l=limbs[i]
		local side=l.side
		local e2=e
		if l.free then handle(self,l,mode,e2,now,l.socket,dt,grip) end
		local frame,load=l.frame,l.load
		if s.ceiling and s.size and side==-1 and l.free and not s.folded and key=="stand" and mode=="Listen" then
			local press=ease(e,.8,2)*(1-ease(e,3.2,4.3))
			local reach=base*V(-1.16,(s.space-.32)/s.size,-.35)
			if (reach-l.socket).Magnitude<Pose.Reach then
				frame=frame:Lerp(Pose.palm(reach,base.LookVector,-base.UpVector),press)
				load*=1-press
			end
		end
		if l.wander then frame,load,l.curl,l.hook=l.wander,0,.10,.24 end
		l.last=frame
		-- A hand passing under its own shoulder would fold the arm shut and
		-- throw the elbow through the floor. It goes round instead.
		if not l.down and not l.free then
			frame+=room(frame.Position-l.socket,turn*V(side*.86,0,-.5),1.2,base.UpVector)
			l.last=frame
		end
		local bend=self.elbow
		if grip and grip.elbow then bend=grip.elbow end
		local held=l.free and self.hold[l.key] or nil
		local pole=if grip and grip.crook then grip.crook(side,l.socket,frame.Position,dt) else held and held.pole or turn*V(side*bend.X,bend.Y,bend.Z)
		local elbow=Pose.arm(out,side,l.socket,frame,pole,load,l.tips,l.curl,l.hook,l.spread,l.point or 0)
		local under=not l.free and (l.ground or l.goal) or base
		local low=(held and held.low or .40)-(elbow-under.Position):Dot(under.UpVector)
		if low>0 then Pose.arm(out,side,l.socket,frame,pole:Lerp(up*1.4,min(1,low/.30)),load,l.tips,l.curl,l.hook,l.spread,l.point or 0) end
	end
	for i=3,4 do
		local l=limbs[i]
		local side=l.side
		local held=l.free and self.hold[l.key] or nil
		if held then
			if not held.still then l.frame+=self.moved end
			local w=1-exp(-(held.rate or 14)*dt)
			drift(l,held.frame,w)
			l.heel+=((held.heel or .2)-l.heel)*w
			local span=Pose.ankle(side,l.frame,l.heel).Position-l.socket
			if span.Magnitude>Pose.Leg-.04 then l.frame=l.frame-span*(1-(Pose.Leg-.04)/span.Magnitude) end
		elseif l.free then
			-- Only a leap takes the feet from under it. They come last.
			local goal=base*C(side*.58,1.35,3.45-.25*side)*R(-1.25,-side*.2,0)
			l.frame+=self.moved
			drift(l,goal,1-exp(-22*dt))
			l.heel+=(1.0-l.heel)*(1-exp(-18*dt))
			local socket=l.socket
			local span=Pose.ankle(side,l.frame,l.heel).Position-socket
			if span.Magnitude>Pose.Leg-.04 then l.frame=l.frame-span*(1-(Pose.Leg-.04)/span.Magnitude) end
		end
		local toe=l.frame
		if not l.down and not held then
			toe+=room(Pose.ankle(side,toe,l.heel).Position-l.socket,turn*V(side*.8,0,.6),1.2,base.UpVector)
		end
		local bend=self.knee
		local pole=held and held.pole or turn*V(side*bend.X,bend.Y,bend.Z)
		local knee=Pose.leg(out,side,l.socket,toe,l.heel,pole)
		-- Turning on the spot can cross a leg under it. The joint goes over.
		local under=l.ground or l.goal or base
		local low=(held and held.low or .62)-(knee-under.Position):Dot(under.UpVector)
		if low>0 then Pose.leg(out,side,l.socket,toe,l.heel,pole:Lerp(up*1.4,min(1,low/.34))) end
	end
	-- Where the ankle it is holding really is, now that the arm has reached.
	if mode=="Haul" then self.towed=out.HandL*Pose.arms[-1].palm:Inverse()*V(0,-.24,-.62) end
	return out
end

-- The server names the moment it tries the light. A figure with no server
-- behind it keeps its own time.
function Motion:reach(now)
	self.reachAt=now
end

return Motion
