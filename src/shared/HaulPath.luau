-- What a pair of hands does to a thing. There is a hand on it or there is not, and
-- it is in a hurry or it is not. The rest is the clock. The server and the person
-- doing the work run the same steps, so the only news from the server is another
-- pair of hands or a word that came late.
--
--   local state=Path.new({solver="Slide",catch=.47})
--   local speed,events=Path.step(state,hand,dt,hands,hurry)
--
-- hand is true, or nil for nobody. hands is how many pairs. hurry is the run key.
-- state.at is how far it has got, 0 to 1. A Trace has x and y as well, a Wheel turn
-- and rate, and a Dial pos, which is at without the going round. state.sound names
-- the noise being made now and state.loud is its range. Nothing here ever goes back
-- by itself, but for the bar of a pump and the end of a dial that has ends.
--
-- Events, in the order they happen:
--   tick     a catch is coming. Three of them in the last tenth before it
--   catch    a quiet hand is on it, and stands there for a third of a second
--   yank     a hurried one has gone through it
--   scrape   it has begun to be heard
--   notch    a third of a channel, or one click of a wheel with numbers on
--   good     a lap. fast is a lap in a hurry, and a knock comes with it
--   ratchet  a third of a wheel, and state.stage is which
--   stroke   the bottom of a pump
--   found    a dial is dead on the right place
--   done     once, at the end
--
-- On the wire a hand is only taken, hurrying or not, and let go of. Path.write(state)
-- is the place it was let go at, and Path.read(text) is that place again.
local Rules=require(script.Parent.Contracts).Hands
local Things,Slide,Wheel,Dial,Trace=Rules.Things,Rules.Slide,Rules.Wheel,Rules.Dial,Rules.Trace
local START,RAMP=Rules.Start,Rules.Ramp
local Path={}
-- No step is longer than this, so a slow screen and a quick one agree.
local TICK=1/96
-- In more of a hurry than this it can be heard. More than that, and it goes through a
-- catch. The end that judges wants to be surer of it than the end that shows.
local HEARD,HARD=.3,.5
local pi=math.pi
local floor,abs,clamp,ceil,min,max=math.floor,math.abs,math.clamp,math.ceil,math.min,math.max
local none=table.freeze({})

-- What a hand is doing ----------------------------------------------------------------
-- How much of its pace it has over this step.
local function warm(s,hurry,dt)
	local want=if hurry or s.rush then 1 else 0
	s.hurry=if s.grip==0 then want else s.hurry+clamp(want-s.hurry,-dt/RAMP,dt/RAMP)
	local from=s.grip
	s.grip=min(1,from+dt/START)
	return (from+s.grip)*.5
end
local function pace(s,part,mate)
	return (s.slow+(s.fast-s.slow)*s.hurry)*part*(if mate then Rules[s.kind].Mate else 1)
end
local function scrape(s,out)
	if s.hurry>HEARD then
		s.loud=max(s.loud,Slide.Noise)
		if s.sound~="scrape" then table.insert(out,"scrape") end
		s.sound="scrape"
	else s.sound=nil end
end

-- Things that go from one end to the other -----------------------------------------------
-- Seven points of a slot that is nearly straight, from the mouth to the seat. The same
-- number draws the same slot everywhere.
function Path.channel(bend)
	local state=(floor(abs(bend or 0))*7919+104729)%2147483646+1
	local function roll()
		state=state*48271%2147483647
		return state/2147483647
	end
	local points={Vector2.new(0,0)}
	local side=if roll()<.5 then -1 else 1
	local y=0
	for i=1,Trace.Sections*2 do
		if roll()<.72 then side=-side end
		if y>.035 then side=-1 elseif y< -.035 then side=1 end
		y+=side*(.015+.025*roll())
		points[i+1]=Vector2.new(Trace.Length*i/(Trace.Sections*2),y)
	end
	return table.freeze(points)
end
-- Middle of the slot this far in, and the cosine of its slope there.
function Path.centre(points,x)
	local n=#points-1
	local t=clamp(x/Trace.Length*n,0,n)
	local i=min(n,floor(t)+1)
	local a,b=points[i],points[i+1]
	local rise,run=b.Y-a.Y,b.X-a.X
	return a.Y+rise*(t-i+1),run/math.sqrt(run*run+rise*rise)
end

local function thread(s)
	s.x=s.at*Trace.Length
	s.y=(Path.centre(s.points,s.x))
end

local function along(s,hand,dt,mate,hurry,out)
	s.speed,s.loud=0,0
	if not hand then s.sound=nil return end
	local part=warm(s,hurry,dt)
	if s.caught then
		s.wait-=dt
		if s.wait>0 and not mate then s.sound=nil return end
		s.catch,s.caught,s.wait=nil,nil,nil
	end
	local go=pace(s,part,mate)*dt
	local from=s.at
	if s.stroke then
		-- It slows at either end, as a bar does that somebody is leaning on.
		local was=s.phase
		s.phase=was+go
		s.at=.5-.5*math.cos(pi*s.phase)
		s.way=if s.phase%2<1 then 1 else -1
		if floor((s.phase+1)*.5)>floor((was+1)*.5) then table.insert(out,"stroke") end
		s.speed=abs(s.at-from)/dt
		scrape(s,out)
		return
	end
	local to=min(1,from+go)
	local catch=s.catch
	if catch and mate then
		-- Four hands lift it over. Nobody has to know it was there.
		if to>=catch then s.catch=nil end
	elseif catch then
		local a,b=(catch-from)*3/Slide.Near,(catch-to)*3/Slide.Near
		for n=3,1,-1 do if a>n and b<=n then table.insert(out,"tick") end end
		if to>=catch then
			if s.hurry>=s.hard then
				s.catch=nil
				s.loud=Slide.Yank
				table.insert(out,"yank")
			else
				to=catch
				s.caught,s.wait=true,Slide.Snag
				table.insert(out,"catch")
			end
		end
	end
	s.at=to
	s.speed=(to-from)/dt
	if to>from then scrape(s,out) else s.sound=nil end
	if s.kind=="Trace" then
		s.speed*=Trace.Length
		thread(s)
		local stage=floor(to*Trace.Sections+1e-6)
		while s.stage<min(stage,Trace.Sections-1) do
			s.stage+=1
			table.insert(out,"notch")
		end
	end
	if to>=1 and s.ends then
		s.done=true
		if s.kind=="Trace" then s.stage=Trace.Sections end
		table.insert(out,"done")
	end
end

-- Wheels ------------------------------------------------------------------------------
local function wheel(s,hand,dt,mate,hurry,out)
	s.loud=0
	local was=s.rate
	if hand then
		warm(s,hurry,dt)
		local want=pace(s,1,mate)
		s.rate=was+clamp(want-was,-want/Wheel.Push*dt,want/Wheel.Push*dt)
	else
		-- It runs down by itself. What has been done stays done.
		s.rate=max(0,was-s.fast/Wheel.Coast*dt)
	end
	local gone=(was+s.rate)*.5*dt
	s.turn+=gone
	s.speed=s.rate
	if hand then
		s.since+=gone
		while s.since>=1 do
			s.since-=1
			if s.hurry>=HARD then
				s.loud=Wheel.Knock
				table.insert(out,"fast")
				table.insert(out,"knock")
			else table.insert(out,"good") end
		end
		if s.ends then
			s.at=min(1,s.at+gone*s.lap*s.gain)
			while s.stage<min(s.ratchets,floor(s.at*s.ratchets+1e-6)) do
				s.stage+=1
				table.insert(out,"ratchet")
			end
			if s.at>=1-1e-6 then
				s.at,s.done=1,true
				table.insert(out,"done")
			end
		end
	end
	s.loud=max(s.loud,s.hum*min(1,s.rate/Wheel.HumFull))
	s.sound=if s.rate>0 then "hum" else nil
end

-- Dials --------------------------------------------------------------------------------
-- How far it still is to the right place, the short way.
local function gap(s)
	if not s.found then return nil end
	local d=s.found-s.pos
	return if s.wrap then (d+.5)%1-.5 else d
end
local function settle(s,pos)
	s.pos=pos
	s.at=if s.wrap then pos%1 else pos
end
local function land(s,off,out)
	settle(s,s.pos+off)
	s.at=s.found
	table.insert(out,"found")
end

-- A wheel with numbers on. A tap is one click, and a hand that stays goes on clicking.
local function click(s,hand,fresh,dt,out)
	s.speed=0
	if hand then
		local every=Dial.Click+(Dial.Quick-Dial.Click)*s.hurry
		s.speed=s.tooth/every
		s.next=if fresh then 0 else s.next-dt
		if s.next<=0 then
			s.next+=every
			if not s.wrap and (s.goal+s.tooth*s.way>1+1e-6 or s.goal+s.tooth*s.way< -1e-6) then s.way=-s.way end
			s.goal+=s.tooth*s.way
			s.stage=floor(s.goal/s.tooth+.5)
			if s.wrap then s.stage%=s.detents end
			table.insert(out,"notch")
		end
	end
	local left=s.goal-s.pos
	local go=s.tooth/Dial.Turn*max(1,abs(left)/s.tooth)*dt
	settle(s,if abs(left)<=go then s.goal else s.pos+go*math.sign(left))
end

local function dial(s,hand,dt,mate,hurry,out)
	s.loud=0
	local fresh=s.grip==0
	local part=if hand then warm(s,hurry,dt) else 0
	if s.detents then click(s,hand,fresh,dt,out) return end
	s.speed=0
	local off=gap(s)
	if not hand then
		s.sound=nil
		if not s.fall then return end
		local go=Dial.Near/Dial.Fall*dt
		if not off or abs(off)<=go then
			s.fall=nil
			if off then land(s,off,out) end
		else settle(s,s.pos+go*math.sign(off)) end
		return
	end
	s.fall=nil
	local calm=s.hurry<HARD
	local rest=if s.stay then math.huge else Dial.Rest
	if fresh and calm and off and abs(off)<1e-3 then s.rest,s.rested=rest,true end
	if s.rest then
		s.rest-=dt
		if off and abs(off)<=Dial.Near and (s.stay or calm and s.rest>0) then
			-- The place may wander a little, and a hand that is on it goes along.
			local by=Dial.Near/Dial.Fall*dt
			if off~=0 then
				settle(s,s.pos+clamp(off,-by,by))
				if abs(off)<=by then s.at=s.found end
			end
			s.sound=nil
			return
		end
		s.rest=nil
	end
	-- One that stays with what it has found is on its way there, whichever side of it they are.
	if s.stay and off and calm then s.way,s.rested=if off<0 then -1 else 1,nil end
	local go=pace(s,part,mate)*dt
	if off then
		if abs(off)>Dial.Near then s.rested=nil end
		if calm then go*=Dial.Slow+(1-Dial.Slow)*clamp((abs(off)/Dial.Near-1)*2.5,0,1) end
		local over=not s.rested and off*s.way>=0 and abs(off)<=go
		-- In a hurry it goes past. But somebody who never lifts that key gets there as well: the
		-- second time it comes to a place that it stays with, it stays.
		if over and s.stay and not calm then s.passed=(s.passed or 0)+1 end
		if over and (calm or s.stay and s.passed>=2) then
			s.speed=abs(off)/dt
			land(s,off,out)
			s.rest,s.rested=rest,true
			return
		end
	end
	s.speed=go/dt
	local to=s.pos+go*s.way
	if not s.wrap then
		if to>1 then to,s.way=2-to,-1 elseif to<0 then to,s.way=-to,1 end
	end
	settle(s,to)
	scrape(s,out)
end

local solvers={Slide=along,Trace=along,Wheel=wheel,Dial=dial}

-- One of them -------------------------------------------------------------------------
-- What the page says about a thing with this name, or nil.
function Path.thing(id)
	return Things[id] or Things[string.match(id,"^%a+") or ""] or if string.sub(id,1,5)=="Climb" then Things.Climb else nil
end
function Path.kind(spec)
	return if spec.solver~="Spin" then spec.solver elseif spec.dial then "Dial" else "Wheel"
end

-- spec.solver is "Slide", "Spin" or "Trace". Spin with dial=true is a dial. It takes
-- seconds, hurried, share, laps, rush and stroke, or slow and fast if somebody has
-- worked those out already, which is what the handle has on it.
function Path.new(spec)
	local kind=Path.kind(spec)
	assert(solvers[kind],"Unknown solver "..tostring(spec.solver))
	local s={kind=kind,at=0,speed=0,loud=0,stage=0,grip=0,hurry=0,done=false,ends=spec.ends~=false,
		rush=spec.rush==true,slow=spec.slow,fast=spec.fast}
	local plain=Things[kind]
	local quiet=spec.seconds or plain.seconds
	local quick=spec.hurried or (if spec.seconds then quiet/2.5 else plain.hurried)
	if kind=="Wheel" then
		s.ratchets=spec.ratchets or Wheel.Ratchets
		s.hum,s.gain=spec.hum or Wheel.Hum,spec.gain or 1
		s.slow=s.slow or spec.laps or Wheel.Rate
		s.fast=s.fast or s.slow*quiet/quick
		s.lap=spec.lap or 1/(quiet*s.slow)
		s.rate,s.turn,s.since=spec.rate or 0,0,0
	elseif not s.slow then
		-- The start, and standing on the catch, are part of the time it takes. A pump has
		-- many strokes and only the one start.
		local share,start=spec.share or 1,if spec.stroke then 0 else START*.5
		s.slow=share/max(.05,quiet-start-(if spec.catch then Slide.Snag else 0))
		s.fast=share/max(.05,quick-start)
		if spec.cap and not spec.seconds then s.slow,s.fast=min(s.slow,spec.cap/2.5),min(s.fast,spec.cap) end
	end
	if kind=="Slide" then
		s.catch,s.hard=spec.catch or nil,spec.hard or HARD
		s.stroke=spec.stroke==true
		if s.stroke then s.ends,s.phase,s.way=false,0,spec.way or 1 end
	elseif kind=="Trace" then
		s.bend,s.hard=spec.bend or 0,HARD
		s.points=Path.channel(s.bend)
	elseif kind=="Dial" then
		s.ends=false
		s.level,s.detents,s.wrap,s.found,s.way=spec.level or 0,spec.detents,spec.wrap==true,spec.found,spec.way or 1
		s.stay=spec.stay==true
		if s.detents then s.tooth,s.next=1/(if s.wrap then s.detents else max(1,s.detents-1)),0 end
	end
	Path.put(s,if kind=="Trace" and type(spec.at)=="number" then Vector2.new(spec.at,0) else spec.at or 0)
	return s
end

-- Something other than a hand has moved it, or it has only just been made. at is what a
-- handle shows: a number, or a Vector2 in a channel.
function Path.put(s,at)
	if typeof(at)=="Vector2" then at=at.X/Trace.Length end
	at=clamp(at,0,1)
	s.at=at
	if s.kind=="Slide" then
		if s.stroke then
			s.phase=math.acos(1-2*at)/pi
			if s.way==-1 then s.phase=2-s.phase end
			return
		end
		-- One that was left leaning on its catch is still on it.
		local left=if s.catch then s.catch-at else -1
		if left< -5e-4 then s.catch=nil end
		s.caught=if abs(left)<=5e-4 then true else nil
		s.wait=if s.caught then Slide.Snag else nil
	elseif s.kind=="Trace" then
		s.stage=clamp(floor(at*Trace.Sections+1e-6),0,Trace.Sections)
		thread(s)
	elseif s.kind=="Wheel" then s.stage=min(s.ratchets,floor(at*s.ratchets+1e-6))
	else
		s.fall,s.rest,s.rested,s.passed=nil,nil,nil,nil
		settle(s,at)
		if s.detents then
			s.stage=floor(at/s.tooth+.5)
			s.pos=s.stage*s.tooth
			s.goal=s.pos
			if s.wrap then s.stage%=s.detents end
			settle(s,s.pos)
		end
	end
end

-- A little one way or the other, for an end that is out of step. Never past its catch or
-- its end: it gets there by itself, and says so.
function Path.ease(s,by)
	local most=if s.catch then max(s.at,s.catch-1e-4) else max(s.at,1-1e-4)
	if s.kind=="Dial" then settle(s,if s.wrap then s.pos+by else clamp(s.pos+by,0,1)) return end
	s.at=clamp(s.at+by,0,most)
	if s.kind=="Trace" then thread(s) end
end

-- The same thing again, from the marks the server leaves on a handle.
Path.Marks=table.freeze({"Slow","Fast","Lap","Ends","Rush","Stroke","Hum","Gain","Ratchets","Detents","Wrap","Bend","Dial","Found","Stay"})
function Path.spec(handle)
	local spec={}
	for _,name in Path.Marks do spec[string.lower(name)]=handle:GetAttribute(name) end
	for _,name in {"Solver","At","Catch","Level","Rate","Way"} do spec[string.lower(name)]=handle:GetAttribute(name) end
	return spec
end

-- What a handle shows: a number, or a Vector2 in a channel.
function Path.at(s)
	return if s.kind=="Trace" then Vector2.new(s.x,s.y) else s.at
end
-- True when more time with nobody holding it would change nothing.
function Path.still(s)
	if s.grip~=0 then return false end
	if s.kind=="Wheel" then return s.rate==0 end
	return s.kind~="Dial" or not s.fall and (not s.detents or s.pos==s.goal)
end

-- The hand has come off. It stays where it is, but near the right place a dial falls
-- the last of the way.
local function loosen(s)
	s.grip,s.hurry,s.sound=0,0,nil
	if s.caught then s.wait=Slide.Snag end
	if s.kind=="Dial" and not s.detents then
		local off=gap(s)
		s.fall=if off and off~=0 and abs(off)<=Dial.Near then true else nil
		s.rest,s.rested,s.passed=nil,nil,nil
	end
end

-- Any length of frame.
function Path.step(s,hand,dt,hands,hurry)
	local out={}
	if not hand and s.grip>0 then loosen(s) end
	if s.done then
		s.speed,s.loud,s.sound=0,0,nil
		-- What a wheel was turning has it now, and it is somebody else who stops it.
		if s.kind=="Wheel" then
			s.turn+=s.rate*dt
			s.speed=s.rate
		end
		return s.speed,none
	end
	if dt<=0 then return s.speed,none end
	local n=ceil(dt/TICK-1e-6)
	local loud,mate=0,(hands or 1)>1
	local solve=solvers[s.kind]
	for _=1,n do
		solve(s,hand==true,dt/n,mate,hurry==true,out)
		loud=max(loud,s.loud)
		if s.done then break end
	end
	-- The loudest moment of the frame, not whatever it happened to end on.
	s.loud=loud
	return s.speed,if #out>0 then out else none
end

-- The same small number for a name on both ends, whatever order things load in.
function Path.seed(seed,id)
	local n=floor(abs(seed or 0))%1000003
	for i=1,#id do n=(n*131+string.byte(id,i))%1000003 end
	return n
end
function Path.catch(seed)
	return Slide.CatchFrom+(Slide.CatchTo-Slide.CatchFrom)*(seed*7919%1009)/1008
end

-- The wire ------------------------------------------------------------------------------
-- Where it was let go of, in ten thousandths of the way.
function Path.write(s)
	local at=if s.detents then (if s.wrap then s.goal%1 else s.goal) else s.at
	return tostring(floor(at*10000+.5))
end
function Path.read(text)
	local n=if type(text)=="string" and string.match(text,"^%d%d?%d?%d?%d?$") then tonumber(text) else nil
	return if n and n<=10000 then n/10000 else nil
end

return table.freeze(Path)
