--!nonstrict
-- What The Climb sounds like. NightView runs this beside ClimbView and it draws
-- nothing. Read BLACKOUT-Development/TheClimb.md and ClimbRules first.
--
-- It has to be playable with your eyes shut. So everything that can go wrong in the
-- lift has a voice of its own, before it goes and for as long as it stays wrong, and
-- it comes from where the hands have to be. No two of the warnings share a recording:
--   the left brake    low iron giving, and one slow knock
--   the right brake   a high squeal, and two quick ones
--   the breaker       spitting, faster and faster
--   the hatch         a chain, and fingernails, and a fist that does not stop
--
-- There are three sorts of sound, and which sort a thing is decides who gives way.
-- What is about to kill somebody goes out by the ear that is never shut, and while it
-- speaks the motor, the wind and the score all stand back for it. The game's own voice
-- turns everything down, as it does everywhere. Nothing here is loud where people
-- shout, between nine hundred and three thousand, except for what they should be
-- shouting about.
--
-- The cues are edges and the attributes are the truth. A cue that never came costs one
-- noise. The beds are worked out again every frame from what the model says.
--
-- Most of it has been recorded for this since (assets/extras/sounds.json). Sound.New is
-- those, over the same names, and each is only used where all of it is there: until the
-- files have a number and have come down, a cue is what it always was. The warnings are the
-- same four, told apart by the same things. They are played by the knock, out of recordings
-- that have three or six in them, so that however long there is the last one still lands
-- just ahead.
local SoundService=game:GetService("SoundService")
local package=script.Parent
local Bank=require(package:WaitForChild("DreadBank",10))
local Shop=require(package:WaitForChild("AudioBank",10))
local function maybe(name)
	local module=package:WaitForChild(name,10)
	return module and require(module)
end
local Reel,Songs=maybe("SoundReel"),maybe("SoundScore")
local Sound={}
Sound.__index=Sound
local V=Vector3.new
local UP=Vector3.yAxis
local exp,max,min,clamp,abs,sin,floor=math.exp,math.max,math.min,math.clamp,math.abs,math.sin,math.floor
local GROUP,CLOSE="Blackout.S01","Blackout.Close"
local OPEN,SHUT=17000,260

local function smooth(x,a,b)
	local t=clamp((x-a)/(b-a),0,1)
	return t*t*(3-2*t)
end

-- What is said once ------------------------------------------------------------------
-- {recording, amount, pitch, delay, attack, glide}. In a warning the delay is a share
-- of however long there is before it goes, so the last knock always lands just ahead.
Sound.Warn={
	ClimbBrakeL={{"Creak",1.5,.42,0,.08,1.8},{"Groan1",1.05,.55,.02,.1},{"Plate2",1.1,.42,0},{"Plate2",1.2,.42,.41},{"Plate2",1.35,.42,.82}},
	ClimbBrakeR={{"Whine",1.5,.9,0,.06,1.9},{"Squeak2",.9,1.25,.3},{"Clang",.95,1.5,0},{"Clang",.95,1.72,.08},{"Clang",1.05,1.5,.41},{"Clang",1.05,1.72,.49},
		{"Clang",1.15,1.5,.8},{"Clang",1.15,1.72,.88}},
	ClimbBreaker={{"Static",1.3,1.3,0},{"Tock",.9,1.5,0},{"Static",1.3,1.4,.3},{"Tock",.9,1.6,.3},{"Static",1.4,1.5,.52},{"Tock",1,1.7,.52},
		{"Static",1.4,1.6,.68},{"Static",1.5,1.7,.8},{"Static",1.6,1.8,.89}},
	ClimbHatch={{"Links",1.1,.9,0},{"Nails",1.3,.62,0,.05,.8},{"Blow3",1.2,.52,.08},{"Blow3",1.2,.5,.24},{"Blow3",1.25,.52,.40},{"Links",1.1,1.1,.5},
		{"Nails",1.2,.72,.48,.05,.8},{"Blow3",1.3,.5,.56},{"Blow3",1.35,.48,.72},{"Blow3",1.4,.46,.88}},
}
Sound.Break={
	ClimbBrakeL={{"Wreck",1.4,.68},{"Slam",1.35,.6},{"Zip",.8,.5,.05},{"Groan3",.9,.6,.3,.1}},
	ClimbBrakeR={{"Wreck",1.3,1.05},{"Crack",1.35,1.15},{"Whine",1.4,1.7,.02,0,1.3},{"Groan3",.8,.8,.3,.1}},
	ClimbBreaker={{"Crack",1.5,.9},{"PowerOut",1.5,1},{"Static",1.5,.8,.02},{"MotorDown",.9,.6,.1}},
	ClimbHatch={{"Tear",1.5,.7},{"Slam",1.5,1},{"Mesh",1,.8},{"Links",1.2,.8,.1},{"ScreamTear",1.3,.7,.22}},
}
Sound.Mend={
	ClimbBrakeL={{"Slam",1.1,.82},{"Ratchet",.9,.7},{"Groan2",.6,.9,.12,.05}},
	ClimbBrakeR={{"Slam",1.1,1.18},{"Ratchet",.9,1.05},{"Squeak1",.4,.8,.1}},
	ClimbBreaker={{"Plate1",1.3,1.3},{"Tock",1.2,.9},{"PowerOut",.9,1.5,.06,.2,1.5}},
	ClimbHatch={{"Slam",1.5,.78},{"Links",1,1},{"Pawl",1.1,.7,.07},{"Growl",.8,.6,.2,.05}},
}
-- One spot, or several, for everything else. {where, layers...}. where is a spot in
-- PLACES. A cue brings its own position and the spot goes there, unless it is one of
-- those that are screwed down.
Sound.Cues={
	-- The two arms going back over their heads before one of them comes at somebody.
	ClimbArm={"Reach",{"Creak",1.35,.62,0,.03,2.1},{"Bones",.9,.6,.03},{"Wheeze1",1.1,.8,.05,.1}},
	-- Home, on top of whatever was in the way.
	ClimbLatch={"Leaf",{"Slam",1.5,1.05},{"Clang",.9,.8,.01},{"Pawl",1.1,.6,.05},{"Bones",.8,.7,.02}},
	-- On its arm. A bone of it goes, and it says so, and then there is nobody pushing.
	ClimbPinch={"Reach",{"Slam",1.4,.8},{"BonesWet",1.9,.9,.01},{"Crack",1.3,.72,.02},{"ScreamPig",1.8,.92,.05,.02,.8},{"ScreamTear",1.2,.75,.08,.02,.6},
		{"Nails",1.1,.7,.5,.05,.6},{"Wheeze1",1.1,.7,1.1,.1}},
	-- It takes, and the gate comes to on both arms.
	ClimbStart={"Motor",{"Boom1",1.3,1.1},{"Plate2",1.1,.7,.02},{"PowerOut",.8,1.5,.05,.2,1.5},{"Zip",.7,.8,.12}},
	ClimbBang={"Bang",{"Blow3",1.2,.78},{"Plate1",1.15,1.12,.005},{"Blow1",.8,.7}},
	-- Its head goes round, and then it goes.
	ClimbLure={"Roof",{"Bones",1,.62},{"Nails",1.1,.55,.08,.04,1.3},{"Growl",1.25,.72,.14}},
	-- It knows that one.
	ClimbDeaf={"Roof",{"Wheeze2",.9,.52},{"Rattle",.5,.6,.1}},
	-- A cable going is a gun, and then a car that has one less.
	ClimbSnap={"Cable",{"Crack",2,1.35},{"Blow1",1.7,1.2},{"Slam",1.7,1.5},{"Zip",1.3,1.7,.03,0,.5},{"Tear",1,1.3,.02,0,.6},
		{"Boom1",1.3,.7,.12},{"Groan2",1.4,.62,.42,.12},{"Creak",1.1,.4,.9,.2,.7},{"Groan3",1,.5,1.7,.3}},
	ClimbOpen={"Gate",{"Slam",1.2,.6},{"Hinge",1,.5,.1,.1},{"DoorFar1",.8,.7,.3},{"Drip1",.7,.8,1.1},{"Drip2",.7,.9,1.7}},
	ClimbRelease={"Release",{"Ratchet",1.2,.6},{"Slam",1.4,.7,.05},{"Plate2",1.1,.55,.06},{"Links",.7,.7,.1}},
	-- A wall, and then what came through it.
	ClimbBurst={"Behind",{"Wreck",1.7,.6},{"Slam",1.7,.55},{"Boom1",1.6,.7,.02},{"Tear",1.2,.55,.04},{"Splash",1,.5,.18},
		{"ScreamPig",1.8,.74,.3,.02,.85},{"ScreamFall",1.2,.55,.32,.02}},
	ClimbShut={"Gate",{"Slam",1.9,.58},{"Plate2",1.4,.5,.01},{"Pawl",1.2,.55,.07},{"Blow3",1.5,.42,.34},{"Plate1",1.3,.5,.35},{"Shriek",1.2,.56,.42,.02,.75}},
	-- Somebody is on the other side of it and the floor is going away.
	ClimbLeft={"Gate",{"Blow1",.9,.9,.2},{"Blow2",.9,.95,.42},{"Blow1",.7,.86,.62},{"Blow2",.5,.8,.9},{"Blow1",.3,.76,1.25}},
	ClimbThrown={"Reader",{"Swing",.9,1.1},{"Clang",.5,1.9,.42}},
	-- The best thing they have heard all night, going away.
	ClimbDive={"Falling",{"Nails",1.3,.8,0,0,.6},{"ScreamPig",1.7,.86,.12,.02,.6},{"ScreamFall",1.6,.8,.16,.02,.45},{"ScreamTear",1.1,.7,.3,.02,.5},
		{"ScreamFall",1.2,.6,1.3,.2,.5},{"Boom3",1,.8,3.1}},
	ClimbFall={"Cable",{"Crack",1.6,1.1},{"Slam",1.5,.7},{"Zip",1.4,1.2,.05,0,1.7},{"Whine",1.2,.7,.1,.3,2}},
	-- And everything stops.
	ClimbTop={"Gate",{"Clang",.5,.7,0,0,nil,.65},{"Hinge",.5,.7,.35,.1,nil,.72}},
}
-- Over the sill in three goes. Each is nearer than the last.
Sound.Clamber={
	{{"SlapWet",1.4,.62},{"Slap",1.3,.55},{"Nails",1.3,.6,.12,.03,.7},{"Slap",1.3,.5,.55},{"Plate1",.7,.6,.56}},
	{{"BonesWet",1.4,.6},{"Growl",1.4,.62,.1,.05},{"Nails",.9,.5,.5,.05,.8}},
	{{"Drag2",1.4,.7,0,.05},{"Fall",1.4,.6,.35},{"Blow3",1.4,.4,.35},{"ScreamTear",1.6,.62,.5},{"ScreamPig",1.3,.8,.52,.02,.8}},
}
-- How each stage begins. The first time down and every time after it.
Sound.Stages={
	Jolt={"Gate",{"Slam",1.8,.5},{"Wreck",1.2,.6,.04},{"Boom1",1.4,.7},{"PowerOut",1.2,.7,.05},{"ScreamPig",1.8,.64,.62,.03,.82},
		{"ScreamTear",1.3,.5,.66},{"ScreamMan",1,.6,.7,.02,.8},{"Groan2",1.1,.5,1.35,.15},{"Nails",1.1,.5,1.6,.05,.7}},
	Again={"Gate",{"Slam",1.8,.55},{"Boom1",1.2,.8},{"Shriek",1.5,.6,.18,.02,.75},{"Groan3",.8,.7,.45,.1}},
	-- The motor lets go of them, all at once, with nothing to say why.
	Jam={"Motor",{"MotorDown",1.4,.42},{"Slam",1.6,.55,.12},{"Groan1",1.1,.5,.3,.1},{"Creak",1,.42,.8,.2,.7}},
}
-- Out of the box in the lift, with all that hangs on it.
Sound.Rip={"Reader",{"Crack",1.2,1.3},{"Static",1.2,.9,.01},{"Tear",.6,1.3}}

-- The same again, out of the new recordings. A name with no capital in it is one of those.
-- The seventh thing in a row is how much of it: "end" is as much of the end of it as the
-- warning is long, and a number is seconds. What a row takes the place of is as loud, by
-- what was measured, as all of that was together.
Sound.New={
	Warn={
		-- Iron, and one slow knock. It is played low, because the fists are iron as well.
		ClimbBrakeL={{"low_creak",1.2,.75,0,.06,nil,"end"},{"low_knock",1.4,.68,0},{"low_knock",1.5,.68,.41},{"low_knock",1.65,.68,.82}},
		-- A squeal that climbs, and two quick ones, at three thousand.
		ClimbBrakeR={{"high_squeal",1.3,1.1,0,.06,1.35,"end"},{"high_ping",1.1,1,0},{"high_ping",1.1,1.15,.08},{"high_ping",1.2,1,.41},{"high_ping",1.2,1.15,.49},
			{"high_ping",1.35,1,.8},{"high_ping",1.35,1.15,.88}},
		-- Nothing at all between one and the next, and less and less of it.
		ClimbBreaker={{"spit",1.3,1,0},{"spit",1.3,1.05,.3},{"spit",1.4,1.1,.52},{"spit",1.45,1.15,.68},{"spit",1.5,1.2,.8},{"spit",1.6,1.25,.89}},
		-- The chain is the end of the whole of it, under six that are let go by hand, and all of
		-- it a good deal higher than the brake. There are next to no nails in the recording, so
		-- those are the ones there were.
		ClimbHatch={{"lift_hatch_fists",.8,1.4,0,.04,nil,"end"},{"Nails",1.3,.62,0,.05,.8},{"Nails",1.2,.72,.48,.05,.8},
			{"fist",1.2,1.4,0},{"fist",1.25,1.4,.24},{"fist",1.3,1.45,.44},{"fist",1.35,1.48,.6},{"fist",1.45,1.52,.75},{"fist",1.6,1.55,.88}},
	},
	Break={
		ClimbBrakeL={{"lift_brake_go",2.1,.82}},
		ClimbBrakeR={{"lift_brake_go",2.1,1.22}},
		ClimbBreaker={{"lift_breaker_go",2.3,1}},
		ClimbHatch={{"lift_hatch_go",2.1,1},{"marsh_attack",1.4,.95,.3}},
	},
	Mend={ClimbHatch={{"Slam",1.5,.78},{"Links",1,1},{"Pawl",1.1,.7,.07},{"marsh_growl",.8,1,.2,.05,nil,1.8}}},
	Cues={
		-- The tendon is what says that it is an arm, and it is nobody's warning now but that.
		ClimbArm={"Reach",{"Creak",1.35,.62,0,.03,2.1},{"marsh_joints",1.1,1.2,.02,.01,nil,.75},{"marsh_in",1.1,1.5,.05,.08}},
		ClimbLatch={"Leaf",{"gate_home",2.1,1.05},{"marsh_joint",.8,.8,.03}},
		-- He is out of it for two seconds, and it is all said by then.
		ClimbPinch={"Reach",{"BonesWet",1.9,.9,.01},{"Crack",1.3,.72,.02},{"marsh_fury",2.3,1.05,.05,.01,nil,2.1}},
		ClimbStart={"Motor",{"motor_catch",2.1,1}},
		ClimbBang={"Bang",{"wall_blow",1.85,1}},
		ClimbLure={"Roof",{"marsh_joints",1.2,1,0,.01,nil,.9},{"marsh_growl",1.4,1,.2,.03}},
		ClimbDeaf={"Roof",{"marsh_out",1,1.1}},
		-- The recording has no front edge to speak of, and it is a gun.
		ClimbSnap={"Cable",{"Crack",2,1.35},{"Blow1",1.7,1.2},{"lift_cable_snap",2.2,1}},
		ClimbOpen={"Gate",{"place_gate_grind",1.4,1}},
		ClimbRelease={"Release",{"release_drop",2,1}},
		ClimbBurst={"Behind",{"place_wall_burst",3,1},{"marsh_see",2.1,.95,.3,.01}},
		-- It is shut on him and he says so, and then they are away and there is nothing to hear.
		ClimbShut={"Gate",{"lift_gate",2.6,.88},{"Blow3",1.5,.42,.34},{"marsh_fury",1.5,.95,.4,.02,nil,1.2}},
		-- All the way down, and what is at the bottom of it. It is where they are looking down
		-- from, because the recording goes away by itself.
		ClimbDive={"Sill",{"marsh_drop",2.4,1,.08}},
		ClimbFall={"Cable",{"Crack",1.6,1.1},{"fall_end",2.4,1}},
	},
	Stages={
		Jolt={"Gate",{"lift_slam",2.9,1},{"PowerOut",1.2,.7,.05},{"marsh_see",2.2,.92,.62,.02},{"Nails",1.1,.5,2.3,.05,.7}},
		Again={"Gate",{"lift_slam",2.3,1.05},{"marsh_attack",1.6,.95,.18,.01}},
		Jam={"Motor",{"motor_drop",1.5,1,0,.03,.45},{"lift_slam",2.1,.88,.12}},
	},
	Clamber={
		{{"marsh_palm",1.9,.8},{"Nails",1.3,.6,.12,.03,.7},{"marsh_palm",1.5,.72,.55}},
		{{"marsh_joints",1.5,1,0,.01,nil,1.6},{"marsh_growl",1.5,1,.1,.05}},
		{{"Drag2",1.4,.7,0,.05},{"Fall",1.4,.6,.35},{"Blow3",1.4,.4,.35},{"marsh_attack",2.1,.95,.5}},
	},
	Rip={Rip={"Reader",{"lift_rip",1.7,1}}},
}
-- What is played from further down than here: his weight, the first time and after that, the
-- motor when the band comes out of the box, and what there is of each.
Sound.Rows={
	Land={{"Boom1",1.6,.7},{"Slam",1.6,.5},{"Plate2",1.4,.45,.01},{"Blow3",1.5,.36}},
	Step={{"Blow3",1.25,.38},{"Plate1",.85,.44,.008}},
	Dead={{"MotorDown",1.4,.5,.1},{"Groan1",1,.55,.7,.15}},
}
Sound.New.Rows={
	Land={{"Boom1",1.6,.7},{"marsh_step",2.6,.7}},
	Step={{"marsh_step",1.6,.95}},
	Dead={{"lift_motor_die",1.7,1,.1}},
}
-- What nobody asks for once all of the new ones are there. None of it is even loaded then.
Sound.Spared={"Boom3","Wreck","Tear","Mesh","Static","Groan1","Bones","Growl","Shriek","ScreamPig","ScreamFall","ScreamTear","ScreamMan",
	"Wheeze1","Wheeze2","Rattle","MotorDown","DoorFar1","Drip1","Drip2","SlapWet","Splash","Squeak2","Squeak3","Motor1","Motor2","Gust","Seep"}
-- Players for each file that is wanted here, by something that is in it. In the worst of it there are never
-- as many as that at once (tests/ClimbReel.luau).
Sound.Pools={marsh_see=14,air_ward=2,place_knock=2,b_pan_drip=1}

-- Enough of each that nothing is ever cut off by another of itself in the worst two
-- minutes there can be in there.
Sound.Stock={Slam=4,Plate1=9,Plate2=4,Blow3=11,Blow1=3,Blow2=2,Clang=7,Static=7,Tock=6,Links=4,Nails=5,Boom1=3,Boom3=1,Wreck=2,Crack=2,Zip=2,Tear=2,Mesh=1,
	Creak=3,Whine=2,Groan1=2,Groan2=2,Groan3=3,Bones=3,BonesWet=1,Growl=2,Shriek=2,ScreamPig=1,ScreamFall=2,ScreamTear=1,ScreamMan=1,
	Wheeze1=1,Wheeze2=1,Rattle=1,Ratchet=2,Pawl=4,PowerOut=2,MotorDown=2,Hinge=1,DoorFar1=1,Drip1=1,Drip2=1,Drag1=1,Drag2=1,Fall=1,
	Slap=6,SlapWet=1,Splash=7,Swing=1,Band=2,BandTail=2,Squeak1=4,Squeak2=2,Squeak3=4,
	LeafL=1,LeafR=1,SlipL=1,SlipR=1,Motor1=1,Motor2=1,Motor3=1,Buzz=1,Gale=1,Shaft=1,Gust=1,GateRun=1,Seep=1}

-- Where it comes from ------------------------------------------------------------------
-- In the car nothing is more than a stride away and nothing fades. Down a lane it does,
-- slowly, because how far behind it is is all there is to go on.
local near={[0]=1,[10]=1,[22]=.86,[40]=.4,[70]=0}
local long={[0]=1,[14]=1,[45]=.66,[100]=.34,[150]=.12,[200]=0}
-- kind is who it gives way to. shut is how much steel is in the way.
local PLACES={
	Roof={at=V(0,12.6,9),kind="Danger",shut=.24},
	Reach={at=V(0,4,0),kind="Danger"},
	ClimbBrakeL={kind="Danger"},ClimbBrakeR={kind="Danger"},ClimbBreaker={kind="Danger"},ClimbHatch={at=V(0,11.6,9),kind="Danger"},
	Behind={at=V(-21,2,-58),kind="Danger",curve=long},
	Sill={at=V(0,1,-1),kind="Danger",curve=long},
	Falling={at=V(0,-2,-2.2),kind="Danger",curve=long},
	Gate={at=V(0,5,.4),kind="Work",curve=long},
	Gutter={at=V(-2,13,-7.85),kind="Air",curve=near},
	Release={kind="Work",curve=long},
	Shutter={kind="Work",curve=long},
	Leaf={kind="Danger"},ClimbLeafL={kind="Danger"},ClimbLeafR={kind="Danger"},
	Bang={kind="Work"},Reader={kind="Work"},
	ClimbStarter={kind="Work"},ClimbHoistL={kind="Work"},ClimbHoistR={kind="Work"},
	Motor={at=V(0,20,9),kind="Bed",shut=.12},Cable={at=V(0,15,9),kind="Work",shut=.05},
	Bird1={at=V(-28,15,-62),kind="Air",curve=long},Bird2={at=V(31,19,-78),kind="Air",curve=long},Bird3={at=V(9,25,-98),kind="Air",curve=long},
}
-- Which grip a place that has no position of its own is at.
local GRIP={Reader="ClimbReader",Release="ClimbRelease",Leaf="ClimbLeafL",Bang="ClimbBangL"}
Sound.Places=PLACES

local function node(kind,name,parent)
	local n=Instance.new(kind)
	n.Name=name
	n.Parent=parent
	return n
end
local function wire(from,to,parent)
	local w=Instance.new("Wire")
	w.Name="Feed"
	w.SourceInstance,w.TargetInstance=from,to
	w.Parent=parent
	return w
end
local function filter(name,parent,kind,frequency,q)
	local f=node("AudioFilter",name,parent)
	f.FilterType=kind
	f.Frequency,f.Q=frequency,q
	return f
end
local function spot(name,parent,row,group)
	local pin=Instance.new("Part")
	pin.Name=name
	pin.Anchored=true
	pin.Size=V(.1,.1,.1)
	pin.CanCollide,pin.CanTouch,pin.CanQuery=false,false,false
	pin.CastShadow,pin.Transparency=false,1
	pin.Parent=parent
	local shut=row.shut or 0
	local input=node("AudioFader","In",pin)
	local wall=filter("Wall",pin,Enum.AudioFilterType.Lowpass24dB,OPEN*(SHUT/OPEN)^shut,.7)
	local mouth=node("AudioEmitter","Mouth",pin)
	mouth.AudioInteractionGroup=group
	mouth.DistanceAttenuationMode=Enum.DistanceAttenuationMode.Custom
	mouth:SetDistanceAttenuation(row.curve or near)
	wire(input,wall,pin)
	wire(wall,mouth,pin)
	return {name=name,part=pin,input=input,wall=wall,gain=1,kind=row.kind,shut=shut,want=shut}
end

-- The score ------------------------------------------------------------------------------
-- The coil out of the chase, read a few milliseconds at a time, and the same three
-- drums. All of it is under what a shout is made of or over it.
local period=512/48000
local stems={
	-- frequency, filter, Q, level, and how hard it has to be going before it comes in
	{41.2,46,5,3,.0},{82.4,82,6,2.6,.12},{123.5,121,7,2.5,.34},{174.6,171,7,2.2,.55},{247,241,7,1.7,.76},
}
local kit={
	-- recording, pitch, filter, Q, level, and what it plays in a bar of eighths
	{"Impact",.62,170,1.3,.19,{1,.86,0,0,.95,0,0,0},{1,.86,0,.5,.95,.8,0,.6}},
	{"Clunk",.92,620,1.4,.085,{0,0,0,0,.9,0,0,0},{0,0,.6,0,.9,0,.6,0}},
	{"Relay",2.3,6400,1.1,.05,{0,0,.5,0,0,0,.6,0},{.6,.35,.6,.35,.7,.35,.6,.45}},
}
Sound.Kit=kit
-- Beats a minute, how hard, and whether it is going twice as fast as the feet.
function Sound.pulse(stage,height,since,loose)
	if stage=="Jolt" then return 84,smooth(since,0,1.4)*.35+.15,false end
	if stage=="Doors" then return 100+70*height,.34+.1*smooth(since,0,12),false end
	if stage=="Rise" then
		-- Nothing at all, and then one beat ahead of the weight coming down.
		return 100+70*height,if since<2.3 then 0 else .3,false
	end
	if stage=="Roof" then return 104+82*height,.5+.42*smooth(height,.1,.56),false end
	if stage=="Jam" then return 0,.22,false end
	if stage=="Halt" then return 150,if loose then 1 else .62,true end
	if stage=="Pull" then return 118+58*height,if loose then .66+.34*height else .8,true end
	return 0,0,false
end

-- And the one that was recorded for it, where there is that. It is three minutes at a
-- hundred and fifty and gets uglier four times, so each part of the way up has its own part
-- of it, and every try comes in on a bar that the last one did not. SoundReel has the names
-- and tools/pack_extras.py the bars. Nothing plays while there is nothing to say: it starts
-- on its first beat and stops on whatever beat it is on.
--   climb_doors  iron, and gaps in it
--   climb_roof   it comes in on the end of the breath before the weight, and his weight is
--                the bar that it comes down on
--   climb_chase  the last of it, all at once, from when he is through the wall
--   pull_in      one blow at a time while he climbs in, and then hauling
function Sound.song(stage,since,loose,after,portrait)
	if stage=="Jolt" or stage=="Doors" then return "climb_doors" end
	if stage=="Rise" then return if after~="Pull" and since>=2.3 then "climb_roof" else nil end
	if stage=="Roof" then return if portrait then "score_dead" else "climb_roof" end
	if stage=="Halt" then return if loose then "climb_chase" else "climb_doors" end
	if stage=="Pull" then return if loose then "pull_haul" else "pull_in" end
	return nil
end
Sound.Songs={"climb_doors","climb_roof","climb_chase","pull_in","pull_haul"}

local Score={}
Score.__index=Score
function Score.new(group,out)
	local bus=node("AudioFader","Pulse",group)
	bus.Volume=0
	wire(bus,out,group)
	local self=setmetatable({group=group,bus=bus,stems={},drums={},level=0,heat=0,at=0,rate=0,drop=1,beats=0},Score)
	if Songs and Reel and Reel.names[Sound.Songs[1]] then
		-- It was not made to stay off the words, so it is taken off them here.
		local words=node("AudioEqualizer","Words",group)
		words.MidRange,words.MidGain=NumberRange.new(900,3000),-8
		wire(words,bus,group)
		self.songs=Songs.new(group,words)
		for _,name in Sound.Songs do self.songs:load(name) end
		self.songs:load("score_dead")
	else self:coil() end
	return self
end
-- Everything that the recorded one does without.
function Score:coil()
	if #self.stems>0 then return end
	local group,bus=self.group,self.bus
	for i,row in stems do
		local s=node("AudioPlayer","String"..i,group)
		s.AutoLoad,s.Volume,s.Looping=true,0,true
		s.Asset=Shop.Coil.asset
		s.PlaybackSpeed=row[1]*period
		s.PlaybackRegion,s.LoopRegion=NumberRange.new(0,1),NumberRange.new(0,period)
		local tone=filter("Tone",s,Enum.AudioFilterType.Bandpass,row[2],row[3])
		wire(s,tone,s)
		wire(tone,bus,s)
		self.stems[i]=s
	end
	for i,row in kit do
		local s=node("AudioPlayer","Drum"..i,group)
		s.AutoLoad,s.Volume,s.Looping=true,0,false
		s.Asset=Shop[row[1]].asset
		local tone=filter("Tone",s,if i==3 then Enum.AudioFilterType.Highpass12dB else Enum.AudioFilterType.Lowpass24dB,row[3],row[4])
		wire(s,tone,s)
		wire(tone,bus,s)
		self.drums[i]=s
	end
end
function Score:taped()
	for _,name in Sound.Songs do if not self.songs or not self.songs:has(name) then return false end end
	return true
end
function Score:hit(step,double,soft)
	self.beats+=1
	for i,s in self.drums do
		local row=kit[i]
		local strength=row[if double then 7 else 6][step]
		if strength==0 or not s.IsReady then continue end
		local clip=Shop[row[1]]
		s:Stop()
		s.PlaybackSpeed=row[2]*(if i==1 and step==2 then .9 else 1)
		s.Volume=row[5]*strength*(soft or 1)
		s.PlaybackRegion=NumberRange.new(clip.start,clip.stop)
		s.TimePosition=clip.start
		s:Play()
	end
end
function Score:stop()
	if not self.running then return end
	self.running,self.level,self.heat,self.bus.Volume=false,0,0,0
	for _,s in self.stems do s:Stop() end
	for _,s in self.drums do s:Stop() end
	if self.songs then self.songs:stop() end
end
-- The recorded one. off is that nobody is to hear any: a hush only turns it down, and it is
-- where it would have been when it comes back.
function Score:tape(dt,heat,volume,falling,name,try,height,off)
	local songs=self.songs
	if falling then name=songs.name end
	if off or not name then
		if not self.running then return end
		-- A twentieth of a second, so that it is a stop and not a click.
		self.level-=dt/.05
		if off or self.level<=0 then self:stop() else self.bus.Volume=volume*self.level end
		return
	end
	if name~=songs.name then
		if not songs:start(name,try) then return end
		if not self.running then self.heat=heat*.5 end
		self.running,self.level,self.drop=true,1,1
	end
	self.heat+=(heat-self.heat)*(1-exp(-dt*(if heat>self.heat then 2.4 else 6)))
	self.drop+=((if falling then .35 else 1)-self.drop)*(1-exp(-dt*(if falling then 1.4 else 12)))
	self.bus.Volume=volume
	-- A shade quicker for every floor of it.
	songs:set(max(0,self.heat)^.7,(1+.05*clamp(height or 0,0,1))*self.drop)
end
-- volume is what the player and everybody who is talking have left it. A beat is
-- never made up: after a stall it comes in on the next one.
function Score:step(dt,tempo,heat,double,volume,falling)
	local want=if heat>0 then 1 else 0
	self.level+=(want-self.level)*(1-exp(-dt*(if want>self.level then 5 else 9)))
	self.heat+=(heat-self.heat)*(1-exp(-dt*(if heat>self.heat then 2.4 else 6)))
	if want==0 and self.level<.01 or volume<=0 then self:stop() return end
	if not self.running then
		self.running,self.at,self.last,self.drop=true,0,nil,1
		for _,s in self.stems do
			s.TimePosition=0
			s:Play()
		end
	end
	self.bus.Volume=volume*self.level
	if tempo>0 and heat>0 then
		self.at+=dt*tempo/30*(if double then 2 else 1)
		local index=floor(self.at)
		if index~=self.last then
			self.last=index
			self:hit(index%8+1,double,.55+.45*self.heat)
		end
	end
	-- Bowed, and leaning on the beat. In the fall the whole of it slides off.
	self.drop+=((if falling then .35 else 1)-self.drop)*(1-exp(-dt*(if falling then 1.4 else 12)))
	local lean=.72+.28*(1-self.at%1)
	for i,s in self.stems do
		local row=stems[i]
		local on=smooth(self.heat,row[5],row[5]+.24)
		s.Volume=row[4]*on*(if i==1 then 1 else lean)
		s.PlaybackSpeed=row[1]*period*self.drop*(1+.004*sin(self.at*2.1+i))
	end
end

-- The motor --------------------------------------------------------------------------------
-- Level, pitch, how much it throbs and how fast. o is what the lift is doing:
-- starter 0 to 1 and turning in laps a second, height, stuck, and fed while the band
-- is in the box.
function Sound.motor(stage,since,o)
	if stage=="Doors" then
		if o.turning<.05 then return .12*o.starter,.22+.1*o.starter,1,2 end
		-- It turns over. It does not want to.
		return .34+.5*o.starter,.26+.32*o.starter,1-.35*o.starter,2.2+5*o.starter
	elseif stage=="Rise" then return smooth(since,0,.6),.62+.3*smooth(since,0,1.8),.08,9
	elseif stage=="Roof" then
		if o.stuck then return .95,.40+.05*sin(since*1.7),.7,3.1 end
		return .8,.7+.42*o.height,.1,8
	elseif stage=="Pull" and o.fed then return .7,.5+.05*sin(since*2.3),.45,4 end
	return 0,.2,0,0
end

-- Making and taking down ----------------------------------------------------------------------
function Sound.new(ctx)
	local self=setmetatable({ctx=ctx,clock=0,random=Random.new(),alarm=0,alarmUntil=0},Sound)
	local module=ctx.shared and ctx.shared:WaitForChild("ClimbRules",10)
	self.rules=module and require(module)
	return self
end

-- All of it is made on the last walk to the lift and not before. Most nights end
-- without anybody ever hearing it.
local function make(self)
	if self.rack or not self.rules then return end
	local ctx,rules=self.ctx,self.rules
	local group=node("Folder","BlackoutClimb",SoundService)
	local places=node("Folder","BlackoutClimb",workspace)
	local out=node("AudioDeviceOutput","Lift",group)
	out.Player=ctx.player
	local guard=node("AudioLimiter","Guard",group)
	guard.MaxLevel=-3
	wire(guard,out,group)
	-- What is all round and has no side to it stays low, and stays off the words.
	local wind=filter("Wind",group,Enum.AudioFilterType.Lowpass24dB,1100,.6)
	wire(wind,guard,group)
	self.group,self.places,self.spots=group,places,{}
	local air=node("AudioFader","Air",group)
	wire(air,wind,group)
	self.air={input=air,gain=1,kind="Air"}
	self.ear={input=guard,gain=1,kind="Danger"}
	self.rack=Bank.Rack.new(group,{})
	if Reel then self.rack:reel(Reel,Sound.Pools) end
	self.score=Score.new(group,guard)
	-- The ear that is never shut is Dread's. Without it there is only the other one.
	local close=if ctx.dread then CLOSE else GROUP
	for name,row in PLACES do
		local s=spot(name,places,row,if row.kind=="Danger" then close else GROUP)
		self.spots[name]=s
		self:put(s,if row.at then rules.world(row.at) elseif name=="Shutter" then rules.world(rules.Shutter+V(0,5,0)) else rules.grip(GRIP[name] or name).Position)
	end
	self.list,self.madeAt,self.fresh={},self.clock,nil
end
-- Whether everything that has been recorded for this is there.
local function fresh(self)
	if not Reel or next(Reel.names)==nil then return false end
	for _,list in Sound.New do for _,rows in list do for _,row in rows do
		if type(row)=="table" and row[1]:match("^%l") and not self.rack:has(row[1]) then return false end
	end end end
	for _,name in {"lift_motor","lift_crank","marsh_gallop","air_morning"} do if not self.rack:has(name) then return false end end
	return self.score:taped()
end
-- A few players a frame, unless it has already begun. If the long files are on their way
-- there is the walk to the lift to wait for them in, and then only what is still needed is
-- made. If they do not come, or it has begun, everything is.
local function stock(self,count)
	local list=self.list
	if not list then return end
	if self.fresh==nil then
		self.fresh=fresh(self)
		if not self.fresh and count<100 and Reel and next(Reel.names) and self.clock-self.madeAt<8 then self.fresh=nil return end
		local spared={}
		if self.fresh then for _,key in Sound.Spared do spared[key]=true end else self.score:coil() end
		if not self.rack:has("b_pan_drip") then spared.Drip2=nil end
		for key,copies in Sound.Stock do if not spared[key] then for _=1,copies do table.insert(list,key) end end end
	end
	for _=1,count do
		local key=table.remove(list)
		if not key then self.list=nil return end
		self.rack:add(key)
	end
end

function Sound:put(s,at)
	if s.at and (s.at-at).Magnitude<.03 then return end
	s.at=at
	s.part.Position=at
end

local function strip(self)
	if not self.rack then return end
	self.score:stop()
	self.rack:destroy()
	self.group:Destroy()
	self.places:Destroy()
	self.rack,self.group,self.places,self.spots,self.score,self.list=nil,nil,nil,nil,nil,nil
end

local function forget(self)
	self.stage,self.since,self.told,self.seen=nil,0,nil,nil
	self.slip,self.steps,self.laps,self.leaves={},0,{},{}
	self.latched,self.bandAt,self.thrown,self.falls,self.topped=nil,nil,nil,nil,nil
	self.closing,self.burst,self.stride,self.nextTick,self.nextGroan,self.nextBird=nil,nil,0,0,nil,nil
	self.level,self.pitch,self.landed,self.dived,self.cog,self.over=0,.2,false,false,0,nil
	self.alarmUntil=0
	self.beatAt=nil
	self.warned=nil
end

local function begin(self,epoch)
	self.epoch=epoch
	forget(self)
	if not self.rack then return end
	self.rack:silence()
	self.score:stop()
end

-- What it says -----------------------------------------------------------------------------------
-- The motor, the wind and the score stand back for this long.
local function heed(self,seconds) self.alarmUntil=max(self.alarmUntil,self.clock+seconds) end

-- The way of saying it that there is something to say it with.
local function way(self,list,name)
	local new=Sound.New[list] and Sound.New[list][name]
	for _,row in new or {} do
		if type(row)=="table" and not self.rack.rows[row[1]] and not self.rack:has(row[1]) then new=nil break end
	end
	return new or (if list=="Rip" then Sound.Rip elseif list=="Clamber" then Sound.Clamber[name] else Sound[list][name])
end
-- stretch turns shares of a warning into seconds of it.
local function lay(self,s,rows,scale,pitch,stretch)
	for _,row in rows do
		if type(row)~="table" then continue end
		local much=row[7]
		-- Links has no authored end. One short pull of chain must not
		-- follow the car from a repaired hatch into the next landing.
		if row[1]=="Links" and not much then much=.7 end
		self.rack:play(row[1],s,row[2]*(scale or 1),row[3]*(pitch or 1),(row[4] or 0)*(stretch or 1),row[5],row[6],nil,
			if much=="end" then stretch else nil,if type(much)=="number" then much else nil)
	end
end
local function say(self,row,pos,scale,pitch)
	local s=self.spots[row[1]]
	if pos then self:put(s,pos) end
	lay(self,s,row,scale,pitch)
	return s
end
local function between(self,a,b) return self.random:NextNumber(a,b) end

local function standing(self)
	local n=0
	local state=self.ctx.state
	for _,p in state and state.crew or {} do if p.connected~=false and p.life=="Up" then n+=1 end end
	return max(1,n)
end
local function fact(self,name)
	local model=self.model
	local value=model and model:GetAttribute(name)
	if value~=nil then return value end
	local s=self.ctx.state
	local row=s and s.night and s.night.climb
	if type(row)~="table" then return nil end
	if name=="Broken" then return if type(row.broken)=="table" then table.concat(row.broken," ") else row.broken end
	return row[name:lower()]
end
-- How long there is to mend that. The needle says how much of the roof is behind them, and
-- there is less of it by then.
local function window(self,name)
	local rules=self.rules
	local from,to=rules.Height.Roof,rules.Height.Jam
	return rules.window(name,self.crew or 1,fact(self,"Tries") or 0,((fact(self,"Height") or 0)-from)/(to-from),
		string.find(tostring(fact(self,"Fresh") or ""),name,1,true)~=nil)
end
-- Off the handle a hand holds, or off the metal it is holding.
local function reading(self,name,key)
	local folder=self.ctx.world:FindFirstChild("Handles")
	local h=folder and folder:FindFirstChild(name)
	local value=h and h:GetAttribute(key)
	if value~=nil or not self.model then return value end
	local piece=self.model:FindFirstChild(name)
	return piece and piece:GetAttribute(key)
end

-- A new stage. late is for somebody who walked in on it.
local function turn(self,stage,late)
	if stage==self.stage then return end
	local old=self.stage
	self.stage,self.since=stage,late or 0
	local fresh=not late or late<1.2
	local rack=self.rack
	self.slip={}
	-- It can be on the model for a moment before anybody is let in to hear it.
	self.unheard=if fresh then nil else stage
	if stage=="Jolt" then
		self.latched,self.bandAt,self.thrown,self.falls,self.closing,self.burst,self.dived=nil,nil,nil,nil,nil,nil,false
		self.alarmUntil=0
		rack:silence()
		if fresh then say(self,way(self,"Stages",if (fact(self,"Tries") or 0)>0 then "Again" else "Jolt")) end
	elseif stage=="Jam" and fresh then say(self,way(self,"Stages","Jam"))
	-- Its weight is on them a moment before anybody is told that it is the roof.
	elseif stage=="Rise" then self.landed=false
	elseif stage=="Roof" and not fresh then self.landed=true
	elseif stage=="Halt" then self.leaves={}
	elseif stage=="Pull" then
		self.clamber=0
		self.nextTick=0
	elseif stage=="Fall" then self.bandAt=nil
	elseif stage=="Dawn" then
		-- Whatever was still on its way does not come.
		for name,s in self.spots do if s.kind~="Air" and name~="Gate" then rack:hush(s,.25) end end
		self.topAt=self.clock-(late or 0)
		self.tinAt=if (late or 0)<3.85 then self.topAt+3.85 else nil
		self.nextBird=self.clock+3.4
	end
	if old=="Roof" and self.warned then
		rack:hush(self.spots[self.warned],.12)
		self.warned=nil
	end
	if old=="Doors" then self.latched=nil end
	if stage~="Halt" then self.closing,self.burst=nil,nil end
end

-- How long there is before a thing it is standing over goes.
local function notice(self)
	local rules=self.rules
	return rules.by(rules.Warn,self.crew or 1)*rules.ease(fact(self,"Tries") or 0)
end

local act={}
function act.ClimbStage(self,_,detail)
	if self.unheard==detail and detail=="Jolt" and self.stage==detail then self.stage=nil end
	turn(self,detail)
end
function act.ClimbWarn(self,pos,name)
	local s=self.spots[name]
	if not Sound.Warn[name] or not s then return end
	local rows=way(self,"Warn",name)
	local left=notice(self)
	self.warned=name
	heed(self,left+.2)
	lay(self,s,rows,1.15,1,left)
end
-- Whatever it was about to do, it is not doing it.
local function called(self)
	if self.warned then self.rack:hush(self.spots[self.warned],.12) end
	self.warned=nil
end
function act.ClimbBreak(self,_,name)
	local s=self.spots[name]
	if not Sound.Break[name] or not s then return end
	if self.warned==name then self.warned=nil end
	heed(self,.8)
	lay(self,s,way(self,"Break",name),1.1)
	self.slip[name]=self.clock
end
function act.ClimbMend(self,_,detail)
	local name=tostring(detail):match("^(%S+)")
	local s=self.spots[name or ""]
	if not Sound.Mend[name or ""] or not s then return end
	self.slip[name]=nil
	self.rack:hush(s,.08)
	lay(self,s,way(self,"Mend",name))
end
-- Where it has put its weight. Lower on the left of them and higher on the right, for
-- anybody who only has the one speaker. A drag after every third.
function act.ClimbStep(self,pos)
	if not pos then return end
	local at=self.rules.Base:PointToObjectSpace(pos)
	local side=1+clamp(at.X,-8,8)*.014
	local s=self.spots.Roof
	self:put(s,self.rules.world(V(at.X,12.6,at.Z)))
	self.steps+=1
	if not self.landed then
		-- The whole of it, all at once, on to the roof.
		self.landed=true
		heed(self,1)
		lay(self,s,way(self,"Rows","Land"))
		lay(self,self.spots.Cable,{{"Groan2",1.1,.6,.2,.1}})
		return
	end
	lay(self,s,way(self,"Rows","Step"),between(self,.92,1.08),side)
	-- And what it drags after it, when it is not in a hurry.
	if self.clock-(self.dragged or -9)>3 then
		self.dragged=self.clock
		lay(self,s,{{"Drag1",.7,.6,.12,.1}},1,side)
	end
end
function act.ClimbArm(self,pos,slot)
	heed(self,self.rules.ArmWind+.25)
	local row=way(self,"Cues","ClimbArm")
	local mine=self.ctx.me and tostring(slot)==tostring(self.ctx.me.slot)
	say(self,row,pos,if mine then 1.25 else .9)
	-- For the one it is meant for it is in the ear as well, and over in time to move.
	if mine then self.rack:play("Whine",self.ear,.45,1.4,0,.05,1.5) end
end
function act.ClimbLatch(self,pos,name)
	local s=self.spots[name] or self.spots.Leaf
	lay(self,s,way(self,"Cues","ClimbLatch"),1,if name=="ClimbLeafR" then 1.16 else .94)
	-- It hammers on it for as long as it stays home.
	self.latched=self.latched or {}
	self.latched[name]={at=self.clock,next=self.clock+.55}
end
function act.ClimbPinch(self,pos)
	self.alarmUntil=self.clock
	say(self,way(self,"Cues","ClimbPinch"),pos)
	-- Nobody is hammering on that one until it has its breath back.
	local sore=self.rules.Flinch*self.rules.ease(fact(self,"Tries") or 0)
	for _,home in self.latched or {} do home.at+=sore home.next=max(home.next,self.clock+sore) end
end
function act.ClimbLure(self,pos)
	called(self)
	say(self,way(self,"Cues","ClimbLure"))
end
function act.ClimbSnap(self,_,left)
	heed(self,.5)
	-- What was missed is still off, and has as long again.
	for name,began in self.slip do
		if self.clock-began>window(self,name)*.9 then self.slip[name]=self.clock end
	end
	local n=tonumber(left) or 0
	say(self,way(self,"Cues","ClimbSnap"),nil,1.1,1+.06*(2-n))
	self.nextGroan=self.clock+3.5
end
function act.ClimbRelease(self,pos)
	say(self,way(self,"Cues","ClimbRelease"),pos)
	self.closing=self.clock
	self.closes=self.rules.by(self.rules.Close,self.crew or 1)*self.rules.ease(fact(self,"Tries") or 0)
	self.cog=0
	-- And the way they came, coming down.
	lay(self,self.spots.Shutter,{{"Zip",1.3,.7,.12},{"Links",.9,.8,.15},{"Plate2",1.6,.55,.55},{"Slam",1.6,.75,.55}})
end
function act.ClimbBurst(self,pos)
	heed(self,1.4)
	say(self,way(self,"Cues","ClimbBurst"),pos)
	self.burst=self.clock
	self.wasAt,self.pace=nil,24
end
function act.ClimbShut(self)
	self.closing,self.burst=nil,nil
	self.rack:hush(self.spots.Behind,.2)
	say(self,way(self,"Cues","ClimbShut"))
end
function act.ClimbClamber(self,pos,detail)
	local n=clamp(floor(tonumber(detail) or 1),1,3)
	self.clamber=n
	heed(self,1.2)
	local s=self.spots.Sill
	if pos then self:put(s,pos) end
	lay(self,s,way(self,"Clamber",n),1.1)
end
function act.ClimbBand(self,_,slot)
	say(self,way(self,"Rip","Rip"))
	lay(self,self.spots.Motor,way(self,"Rows","Dead"))
	self.bandAt,self.ripped=tostring(slot),self.clock
	self.nextTick=0
end
function act.ClimbThrown(self)
	say(self,way(self,"Cues","ClimbThrown"))
	-- It is ticking all the way down.
	self.thrown,self.bandAt=self.clock,nil
	self.falls={at=self.rules.Base*V(0,1.5,-3),speed=-4}
	self.nextTick=0
end
function act.ClimbDive(self)
	self.dived=true
	self.alarmUntil=0
	self.falls=self.falls or {at=self.rules.Base*V(0,0,-2.2),speed=-6}
	say(self,way(self,"Cues","ClimbDive"))
end
function act.ClimbFall(self)
	turn(self,"Fall")
	self.rack:hush(self.spots.Motor,.1)
	say(self,way(self,"Cues","ClimbFall"),nil,1.1)
end
function act.ClimbTop(self)
	self.topped=true
	say(self,way(self,"Cues","ClimbTop"))
end

function Sound:cue(kind,pos,detail,epoch)
	if kind:sub(1,5)~="Climb" or not self.rules then return end
	local s=self.ctx.state
	if not s or epoch and s.epoch and epoch<s.epoch or s.phase~="Active" then return end
	make(self)
	stock(self,1000)
	if s.epoch~=self.epoch then begin(self,s.epoch) end
	local work=act[kind]
	if work then work(self,pos,detail) return end
	if not Sound.Cues[kind] then return end
	local row=way(self,"Cues",kind)
	-- What is screwed down stays where it is, whatever the cue says.
	say(self,row,if PLACES[row[1]].at then nil else pos)
end

-- What goes on -------------------------------------------------------------------------------------
-- When a leaf is moving by itself, and how much anybody ought to mind. At the top it is
-- only a gate.
local GRINDS={Jolt=1,Doors=1,Jam=1,Pull=.8,Dawn=.22}
-- A leaf being pushed open. The wider it has got the higher it is, and the two of them
-- are far enough apart to tell which.
local function leaves(self,dt)
	local rack=self.rack
	local on=GRINDS[self.stage]
	for _,name in {"ClimbLeafL","ClimbLeafR"} do
		local at=reading(self,name,"At")
		local row=self.leaves[name]
		if not row then row={at=at,slide=0} self.leaves[name]=row end
		local s=self.spots[name]
		local bed=if name=="ClimbLeafL" then "LeafL" else "LeafR"
		if not at or not on then
			rack:bed(bed,s,0,nil,9)
			row.at=at
			continue
		end
		local rate=if row.at and dt>0 then (row.at-at)/dt else 0
		row.at=at
		-- Told ten times a second. It does not move ten times a second.
		row.slide+=(max(0,rate)-row.slide)*(1-exp(-dt*(if rate>0 then 6 else 3)))
		local open=1-at
		local move=clamp(row.slide/.15,0,1.4)
		-- Even at the stop it is still forcing its way in.
		if self.stage=="Doors" and open>=self.rules.Through then move=max(move,1) end
		-- A leaf that is nearly out of the way is worth hearing over one that has begun.
		rack:bed(bed,s,on*move*(.34+.62*open),(if name=="ClimbLeafL" then .5 else .78)*(1+.45*open),10,if name=="ClimbLeafL" then .2 else .7)
		if self.stage=="Doors" and at<1-self.rules.ArmGap then heed(self,.12) end
		-- Fists, on one that has been shoved home. They get faster and it gives.
		local home=self.latched and self.latched[name]
		if home then
			local k=(self.clock-home.at)/(self.rules.Latch*self.rules.ease(fact(self,"Tries") or 0))
			if k>=1 or at<self.rules.Home-.08 and self.clock-home.at>.4 then self.latched[name]=nil
			elseif self.clock>=home.next then
				home.next=self.clock+.62-.36*k
				local pitch=if name=="ClimbLeafL" then .5 else .66
				lay(self,s,{{"Blow3",.8+.5*k,pitch},{"Plate1",.55+.5*k,pitch*1.2,.004}})
				if k>.7 and not home.gives then
					home.gives=true
					self.rack:play("Creak",s,1.1,pitch,0,.1,1.7)
				end
			end
		end
	end
end

-- What is broken goes on being broken, louder and higher until somebody comes. That
-- is the only clock there is on it.
local function broken(self,dt)
	local rack,clock,rules=self.rack,self.clock,self.rules
	local list=" "..tostring(fact(self,"Broken") or "").." "
	local stuck=false
	for name in rules.Window do
		local s=self.spots[name]
		local on=(self.stage=="Roof" or self.stage=="Jam") and list:find(" "..name.." ",1,true)~=nil
		-- The cue and the model each get here in their own time. Either is enough to
		-- begin, and it takes the model to end it if the mend was never heard.
		if on and not self.slip[name] then self.slip[name]=clock
		elseif not on and self.slip[name] and clock-self.slip[name]>.6 then self.slip[name]=nil end
		local began=self.slip[name]
		local k=if began then clamp((clock-began)/window(self,name),0,1) else 0
		if began then stuck=true end
		if began and k>.6 then heed(self,.12) end
		local loud=if began then .62+.6*k else 0
		if name=="ClimbBrakeL" then rack:bed("SlipL",s,loud,.42+.24*k,12,.1)
		elseif name=="ClimbBrakeR" then rack:bed("SlipR",s,loud*.9,1.3+.7*k,12,.6)
		elseif name=="ClimbBreaker" then
			rack:bed("Buzz",s,if began then loud*(.35+.65*max(0,sin(clock*(9+9*k))*sin(clock*3.7+1))) else 0,.9+.5*k,30,3)
		else
			rack:bed("Gale",s,loud*1.1,1.5+.3*k,8,5)
			if began and clock>=(self.nextClaw or 0) then
				self.nextClaw=clock+.8-.45*k
				rack:play("Nails",s,.6+.4*k,between(self,.6,.8),0,.04,.8)
				rack:play("Slap",s,.7+.5*k,between(self,.44,.56),.12)
			end
		end
	end
	return stuck
end

-- Two cranks and a starter. A pawl for the hand, and something heavy once a lap.
local function cranks(self,dt)
	local turning=0
	local stage=self.stage
	-- Under one's own hand it is heard as it is seen. The news of anybody else's is late.
	local mine=self.ctx.haulView and self.ctx.haulView.held
	for name,pitch in {ClimbStarter=.6,ClimbHoistL=.74,ClimbHoistR=.96} do
		local on=if name=="ClimbStarter" then stage=="Doors" else stage=="Pull"
		local rate=if on then abs((if mine and mine.id==name then mine.rate else reading(self,name,"Rate")) or 0) else 0
		if rate<.04 then
			self.laps[name]=nil
			if self.rack.beds[name] then self.rack:bed(name,self.spots[name],0,nil,16) end
			continue
		end
		turning=max(turning,rate)
		local s=self.spots[name]
		local old=self.laps[name] or 0
		local lap=old+rate*dt
		self.laps[name]=lap
		-- Hands on iron, as fast as they are going. It is hers or his by how high it is.
		local taped=self.rack:has("lift_crank")
		if taped then self.rack:bed(name,s,1.1*min(1,rate*2.5),clamp((.45+.55*rate)*(.68+.4*pitch),.4,1.7),16,nil,"lift_crank") end
		if not taped and floor(lap*5)~=floor(old*5) then
			self.rack:play("Pawl",s,.95,pitch*between(self,.96,1.05))
			if name~="ClimbStarter" then self.rack:play("Tock",s,.4,pitch*1.5) end
		end
		if floor(lap)~=floor(old) then
			if not taped then self.rack:play("Plate1",s,.6,pitch*.9) end
			-- Each one is the car, hauled up another foot by the arms of whoever it is.
			if stage=="Pull" then self.rack:play("Blow3",self.spots.Cable,1,.3) else self.rack:play("Blow3",self.spots.Motor,1,.42) end
		end
	end
	return turning
end

local function motor(self,dt,stuck,turning)
	local rack,s=self.rack,self.spots.Motor
	local height=fact(self,"Height") or 0
	local o=self.lift or {}
	self.lift=o
	o.starter,o.turning,o.height,o.stuck=reading(self,"ClimbStarter","At") or 0,turning,height,stuck
	o.fed=not self.bandAt and not self.thrown and not self.dived
	local level,pitch,throb,rate=Sound.motor(self.stage,self.since,o)
	if self.stage=="Roof" and self.ctx.climb and self.ctx.climb.portrait then level=0 end
	-- Up at once. Down the way a thing that weighs a ton comes to a stop.
	self.level+=(level-self.level)*(1-exp(-dt*(if level>self.level then 7 else 2.6)))
	self.pitch+=(pitch-self.pitch)*(1-exp(-dt*(if stuck then 5 else 3)))
	local beat=1-throb*(.5+.5*sin(self.clock*rate*math.pi*2))*.7
	local loud=if self.level<.01 then 0 else self.level*beat
	local taped=rack:has("lift_motor")
	if taped then rack:bed("motor",s,loud*1.3,self.pitch*1.2,22,nil,"lift_motor")
	else
		rack:bed("Motor1",s,loud*1.05,self.pitch*1.1,22,2)
		rack:bed("Motor2",s,loud*.8,self.pitch*.8,22,1)
	end
	-- Straining is the top of it, going up while the rest goes nowhere.
	local top=if stuck then .75 elseif self.stage=="Rise" then .5 else .2+.25*height
	rack:bed("Motor3",s,if self.level<.02 or taped and not stuck then 0 else self.level*top*(if stuck then .7+.3*beat else 1),if stuck then 1.25+.12*sin(self.clock*2.2) else self.pitch*1.05,14)
	-- The shaft, going by.
	local speed=abs(fact(self,"Speed") or 0)
	if self.stage=="Fall" then speed=max(speed,30+60*self.since) end
	rack:bed("Shaft",self.air,if self.stage=="Dawn" then 0 else .7*min(1.5,speed/26),.75+.012*min(speed,90),if self.stage=="Fall" then 9 else 4,1)
end

-- However many it has left, the car goes on complaining about the rest.
local function complain(self)
	local left=fact(self,"Cables")
	if type(left)~="number" or left>=3 or self.stage~="Roof" and self.stage~="Pull" then return end
	if self.clock<(self.nextGroan or 0) then return end
	self.nextGroan=self.clock+(if left<=1 then between(self,2.6,4) else between(self,5.5,8))
	local s=self.spots.Cable
	if self.random:NextInteger(1,2)==1 then self.rack:play("Groan3",s,.62+.2*(2-left),between(self,.5,.62),0,.15)
	else self.rack:play("Creak",s,.8+.2*(2-left),between(self,.36,.46),0,.15,1.4) end
end

-- The needle going the wrong way, with nothing holding it but them.
local function sinking(self)
	local height=fact(self,"Height") or 1
	local low=if self.stage=="Pull" and self.dived then clamp((.24-height)/.24,0,1) else 0
	self.rack:bed("SlipL",self.spots.Cable,low*.9,.4+.3*low,6)
	if low>.5 then heed(self,.12) end
end

-- The gate, from the far end of a lane. How high it has got is how much of it is left,
-- and a tooth goes by for each part of the way, closer together towards the end.
local function shutting(self,dt)
	local rack,s=self.rack,self.spots.Gate
	local k=0
	if self.closing then
		local left,right=reading(self,"ClimbLeafL","At"),reading(self,"ClimbLeafR","At")
		k=if left and right then min(left,right) else (self.clock-self.closing)/self.closes
		k=clamp(k,0,1)
		self.cog+=dt*(1.1+4.4*k*k)
		if floor(self.cog)~=self.tooth then
			self.tooth=floor(self.cog)
			rack:play("Plate1",s,1.05+.5*k,.62+.4*k)
			rack:play("Pawl",s,.9,.8+.5*k)
		end
	end
	rack:bed("GateRun",s,if self.closing then 1.1+.5*k else 0,.62+.7*k,if self.closing then 5 else 14,2)
	-- ClimbDread has the whole of that floor, if there is a recording of it.
	rack:bed("Seep",self.air,if self.stage=="Halt" and not rack:has("air_ward") then .3 else 0,.8,2,4)
end

-- Four hands in a foot of water. It is paced by how far it has really come, so when it
-- gains on somebody they can hear that too.
local STRIDE=7.4
local function gallop(self,dt)
	if not self.burst or self.stage~="Halt" then
		-- There is a gate between them and it.
		if self.rack.beds.gallop then self.rack:bed("gallop",self.spots.Behind,0,nil,16) end
		return
	end
	local model=self.ctx.world:FindFirstChild("Crawler")
	local root=model and model:FindFirstChild("Root")
	if not root then return end
	local at=root.Position
	local moved=if self.wasAt then (at-self.wasAt).Magnitude else 0
	self.wasAt=at
	local s=self.spots.Behind
	self:put(s,at)
	local camera=workspace.CurrentCamera
	local far=if camera then (camera.CFrame.Position-at).Magnitude else 40
	s.want=.42*smooth(far,24,110)
	if far<34 then heed(self,.2) end
	-- It did not run forty feet in a frame.
	if moved>12 then return end
	-- It is told where it is twenty times a second and the frames are quicker than that.
	self.pace+=(moved/max(dt,1/240)-self.pace)*(1-exp(-dt*5))
	if self.rack:has("marsh_gallop") then
		-- The same thing told by one recording: it goes as fast as he does, and when he does
		-- not there is none of it.
		self.rack:bed("gallop",s,1.25*smooth(self.pace,3,14),clamp(.5+.5*self.pace/24,.6,1.3),9,nil,"marsh_gallop")
		self.stride+=moved/STRIDE
		if self.stride>9 then
			self.stride-=9
			self.rack:play("marsh_growl",s,1.1,between(self,.9,1.05),0,.05,nil,"any",nil,1.3)
		end
		return
	end
	local old=self.stride
	self.stride+=moved/STRIDE
	if floor(self.stride)==floor(old) then return end
	local fast=clamp(self.pace/24,.6,1.3)
	for i,late in {0,.085,.19} do
		late/=fast
		self.rack:play("Slap",s,1,.5+.04*i,late)
		if i==2 then continue end
		self.rack:play("Splash",s,.62+.1*i,.62+.04*i,late)
		self.rack:play("Blow3",s,1.15,.36,late)
	end
	if floor(self.stride)%3==0 then self.rack:play("Growl",s,1.1,between(self,.62,.78),.1) end
end

-- The band. In the box, in a hand, and then a long way down.
local function tick(self,dt)
	local dread=self.ctx.dread
	local rack=self.rack
	local falls=self.falls
	if falls then
		-- As long as anybody could hear it and a little longer.
		falls.speed-=42*dt
		falls.at+=UP*(falls.speed*dt)
		local s=self.spots.Falling
		local deep=self.rules.Base.Position.Y-falls.at.Y
		self:put(s,falls.at)
		s.want=clamp(deep/190,0,.75)
		if deep>210 then self.falls=nil return end
	end
	if self.stage~="Pull" or self.clock<self.nextTick then return end
	if self.thrown then
		if not falls then return end
		self.nextTick=self.clock+.17
		-- Going away from them, so every one is lower than the last.
		local pitch=1.12/(1+min(-falls.speed,110)/170)
		rack:play("Band",self.spots.Falling,1.7,pitch)
		rack:play("BandTail",self.spots.Falling,.6,pitch*1.2,.05)
		return
	end
	local at
	local state=self.ctx.state
	local row=state and state.cargo and state.cargo.Band
	-- A friend can arrive after the rip.
	if row and not self.bandAt then self.bandAt,self.ripped=tostring(row.slot or 0),self.clock end
	-- It has been put back, whoever or whatever did it.
	if self.bandAt and not row and self.clock-self.ripped>.8 then self.bandAt=nil end
	if self.bandAt and row and (row.slot or 0)==0 then
		-- About their feet somewhere.
		self.nextTick=self.clock+.2
		local items=self.ctx.world:FindFirstChild("Items")
		local model=items and items:FindFirstChild("Band")
		at=model and model.PrimaryPart and model.PrimaryPart.Position
	elseif self.bandAt then
		-- Whoever has it is the one it is looking at.
		self.nextTick=self.clock+.2
		local who=state and state.crew[if row then tostring(row.slot) else self.bandAt]
		if who and self.ctx.me and who.slot==self.ctx.me.slot then
			local camera=workspace.CurrentCamera
			at=camera and camera.CFrame.Position-UP*1.4
		else
			local player=who and who.userId and game:GetService("Players"):GetPlayerByUserId(who.userId)
			local body=player and player.Character
			local root=body and body:FindFirstChild("HumanoidRootPart")
			at=root and root.Position
		end
	else
		self.nextTick=self.clock+.46-.09*(self.clamber or 0)
		at=self.spots.Reader.at
	end
	if at and dread and dread.tick then
		dread:tick(at,1.1)
		-- His jaw goes with this when he is talking.
		self.ctx.climbTick=(self.ctx.climbTick or 0)+1
	end
end

-- A bird is a hinge, four times too fast. A handful of short ones, or two long ones and
-- a gap. None of them has any idea.
local CALLS={
	{{"Squeak1",3.6,0,1.25},{"Squeak1",3.9,.09,1.2},{"Squeak1",3.5,.19,1.3},{"Squeak1",4,.27,.8}},
	{{"Squeak2",2.5,0,1.35},{"Squeak2",2.1,.22,.75}},
	{{"Squeak3",3.1,0,.8},{"Squeak3",3.4,.12,.8},{"Squeak3",3.1,.36,.8},{"Squeak3",3.4,.48,.8}},
}
Sound.Calls=CALLS
local function morning(self)
	local rack=self.rack
	local up=self.stage=="Dawn"
	local t=if up then self.clock-(self.topAt or self.clock) else 0
	-- First there is nothing. That is the loudest thing in it.
	local gone=if self.over then 1-smooth(self.clock-self.over,1.5,7) else 1
	if up and self.tinAt and self.clock>=self.tinAt and not self.over then
		self.tinAt=nil
		if rack:has("b_pan_drip") then
			rack:play("b_pan_drip",self.spots.Gutter,.32,1,0,.008,nil,0,nil,1.6)
		else
			rack:play("Drip2",self.spots.Gutter,.32,1.14)
			rack:play("Plate1",self.spots.Gutter,.055,1.55,.025,.005)
		end
	end
	if rack:has("air_morning") then
		-- With its own birds in it, and what is running off the roof.
		rack:bed("morning",self.air,if up then smooth(t,1.4,5)*.6*gone else 0,1,1.4,nil,"air_morning")
		return
	end
	rack:bed("Gust",self.air,if up then smooth(t,1.4,5)*(.30+.08*sin(self.clock*.7)*sin(self.clock*.31))*gone else 0,.62+.05*sin(self.clock*.23),1.4,2)
	if not up or self.clock<(self.nextBird or math.huge) or gone<.1 then return end
	self.nextBird=self.clock+between(self,1.1,3.2)
	local s=self.spots["Bird"..self.random:NextInteger(1,3)]
	local call=CALLS[self.random:NextInteger(1,#CALLS)]
	local key=between(self,.93,1.08)
	for _,note in call do rack:play(note[1],s,.34*gone,note[2]*key,note[3],.008,note[4]) end
end

-- Who gives way to whom --------------------------------------------------------------------------------
function Sound:levels(dt)
	local ctx=self.ctx
	local set,me=ctx.settings,ctx.me
	local duck=clamp(ctx.voice and ctx.voice.duck or 0,0,1)
	local want=if self.clock<self.alarmUntil then 1 else 0
	self.alarm+=(want-self.alarm)*(1-exp(-dt*(if want>self.alarm then 22 else 2.6)))
	local heard=1
	if me and me.fatalAt then heard=smooth(me.fatalAt-ctx.now(),.17,.62)
	elseif me and me.death then
		if ctx.watching then
			self.helmet=(self.helmet or 0)+dt
			heard=.53*smooth(self.helmet,0,.1)
		else self.helmet=nil heard=0 end
	else self.helmet=nil end
	local fx,air=(set.effects or 1)*heard,(set.ambience or 1)*heard
	-- The brake pattern and the hand on the roof are warnings. Only
	-- the car and its machinery make way for the actual words.
	local open,back=1-.55*duck,self.alarm
	if ctx.voice and ctx.voice.speaking then open*=.10 end
	if ctx.voice and ctx.voice.now then open=min(open,.04) end
	if self.stage=="Rise" and ctx.voice and ctx.voice.now then open*=.12 end
	-- The first scream comes through the gate. Keep it and the sound of
	-- the gap widening on the warning mix. Duck the other emitters after
	-- their rack envelopes so a retreat reveals the current motor speed.
	local proximity=if ctx.soundWarning then (ctx.workGain or 1) else 1
	-- Half a second of nothing before the worst of it. A warning is no part of that.
	local still=1-clamp(ctx.climbHush or 0,0,1)
	-- Dispatch is nearly always shouting about it. He does not get to cover it.
	local danger,work,bed,wind=fx*(1-.25*duck),fx*open,fx*open*(1-.5*back),air*open*(1-.6*back)
	for _,s in self.spots do
		local warning=s.kind=="Danger" or s.name=="Gate" and self.stage=="Jolt"
		s.input.Volume=if warning then 1 else proximity
		s.gain=if warning then danger elseif s.kind=="Work" then work elseif s.kind=="Bed" then bed*still else wind*still
		if abs(s.want-s.shut)>.004 then
			s.shut+=(s.want-s.shut)*(1-exp(-dt*8))
			s.wall.Frequency=OPEN*(SHUT/OPEN)^s.shut
		end
	end
	self.air.input.Volume=proximity
	self.air.gain,self.ear.gain=wind*still,danger
	self.music=clamp(set.score or .8,0,1)*heard*open*(1-.42*back)*still*proximity
	self.deaf=(set.score or .8)<=0 or heard<=0
end

-- How the place itself answers. A steel box, a drowned hall, and nothing at all.
Sound.Rooms={Halt={2.3,-13},Jam={1.5,-17},Dawn={.25,-44},Car={.42,-23}}

function Sound:step(dt)
	dt=clamp(dt,0,.25)
	self.clock+=dt
	local ctx=self.ctx
	local s,me=ctx.state,ctx.me
	if not self.rules or not s then return end
	if s.epoch~=self.epoch then begin(self,s.epoch) end
	local night=s.night
	local phase=s.phase
	if phase=="Active" and night and (night.act or 1)>=6 then
		make(self)
		stock(self,if self.stage then 1000 else 6)
	elseif phase=="Lobby" then strip(self) end
	if not self.rack then return end
	if s.paused then
		if not self.held then
			self.held=true
			self.beatAt=nil
			self.rack:silence()
			self.score:stop()
		end
		return
	end
	self.held=nil
	local scenery=ctx.world:FindFirstChild("Scenery")
	local model=scenery and scenery:FindFirstChild("Climb")
	self.model=model
	local live=phase=="Active" and me~=nil and not me.rejoining
	if live then
		-- Whichever of the three has moved. None of them is ever undone by the others
		-- being a moment behind.
		local told=fact(self,"Stage")
		-- What the last try ended on can still be written on the model.
		if told=="" or told=="Fall" and not self.stage then told=nil end
		if told~=self.seen then
			self.seen=told
			local began=model and model:GetAttribute("Began")
			if told then turn(self,told,if began then max(0,workspace:GetServerTimeNow()-began) else nil)
			elseif self.stage then
				self.stage=nil
				self.rack:drain(6)
			end
		end
	elseif phase=="Won" and self.stage=="Dawn" then
		-- The morning goes on for a little after they have gone out into it.
		self.over=self.over or self.clock
	elseif self.stage then
		self.stage=nil
		for _,q in self.spots do self.rack:hush(q,.12) end
		self.rack:drain(14)
	end
	self.since+=dt
	if self.stage~=self.counted then
		self.counted=self.stage
		self.crew=standing(self)
	end
	self:levels(dt)
	if self.stage then
		local stuck=broken(self,dt)
		if self.stage~="Halt" then leaves(self,dt) end
		motor(self,dt,stuck,cranks(self,dt))
		complain(self)
		if self.stage=="Pull" then
			-- Only the empty shaft lights the hand cranks.
			if not self.thrown and (reading(self,"ClimbHoistL","Alarm") or reading(self,"ClimbHoistR","Alarm")) then
				self.thrown,self.dived,self.bandAt=self.clock,true,nil
			end
			sinking(self)
		end
		shutting(self,dt)
		gallop(self,dt)
		morning(self)
		local mix=ctx.audio and ctx.audio.mix
		if mix and mix.decay then
			local room=Sound.Rooms[self.stage] or Sound.Rooms.Car
			mix.decay,mix.wet=room[1],room[2]
		end
	end
	tick(self,dt)
	local tempo,heat,double=0,0,false
	-- The first time they are torn loose it goes up for longer, and what is timed to the weight
	-- on the roof is later by as much.
	local since=self.since
	if self.stage=="Rise" then since-=max(0,(tonumber(fact(self,"Whole")) or 0)-self.rules.Rise) end
	if self.stage then tempo,heat,double=Sound.pulse(self.stage,fact(self,"Height") or 0,since,self.burst~=nil or self.dived) end
	-- In a fall what there was of it goes down with them.
	local falling=self.stage=="Fall"
	if falling then heat=.5 end
	self.tempo,self.double=tempo,double
	-- NightView limits motion to a quarter second. Keep the beat on the
	-- attempt clock across a longer frame, without playing the missed hits.
	local now=ctx.now()
	local elapsed=if dt==.25 and self.beatAt then clamp(now-self.beatAt,dt,self.rules.Hitch) else dt
	self.beatAt=now
	if self.fresh then
		local height=fact(self,"Height")
		local loose=if self.stage=="Halt" then self.burst~=nil else self.dived
		local portrait=ctx.climb and ctx.climb.portrait and self.score.songs:has("score_dead")
		local song=self.stage and Sound.song(self.stage,since,loose,fact(self,"Next"),portrait)
		self.score:tape(dt,heat,self.music,falling,song,fact(self,"Tries") or 0,height,self.deaf)
	else self.score:step(elapsed,tempo,heat,double,self.music,falling) end
	self.rack:step(dt)
end

-- Every recording the tables above ask for by name.
function Sound.keys()
	local keys={}
	local function add(rows) for _,row in rows do if type(row)=="table" then keys[row[1]]=true end end end
	for _,list in {Sound.Warn,Sound.Break,Sound.Mend,Sound.Cues,Sound.Stages,Sound.Clamber,Sound.Rows} do for _,rows in list do add(rows) end end
	add(Sound.Rip)
	for _,call in CALLS do add(call) end
	return keys
end

function Sound:destroy() strip(self) end
return Sound
