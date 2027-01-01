--!nonstrict
-- The radio, and the thing that has been listening to it.
--
-- Everything anyone says is in Voice.Words, once, under the name of its recording.
-- assets/voice/script.json is the same list for whoever makes the recordings, and
-- tests/Voice.luau fails if the two differ by a word.
--
-- A recording is used when VoiceTakes has one and it has arrived. Failing that the
-- platform's own speech reads the line, and failing that the caption is the line. The
-- ones in Voice.Taped are the other way about: without the recording nobody says them.
--
-- One voice at a time. Dispatch, the set in Security, the speakers on the walls and the
-- creature share one floor: whoever has it finishes, and the others wait, or are not
-- heard at all. A word that can be heard is on the glass and a word that cannot be is
-- not. Everybody who worked here is signed, the first time in a night with what they did.
-- The thing at the door is not. Nobody points this out.
--
-- Some of it is in every night, in one order (StoryLine): the ten in Voice.Spine and what
-- is in Voice.Must. Nothing else begins while one of the ten is speaking, or for a second
-- after it. What is cut off goes on from the beginning of the sentence it was cut in, and
-- it has been said when its last sentence has been.
local SoundService=game:GetService("SoundService")
local package=script.Parent
local Bank=require(package:WaitForChild("DreadBank",10))
local U=require(package:WaitForChild("Stock",10))
-- Whatever else is fetched waits until the first words of the ride have come. See AudioLine.
local Line
pcall(function() Line=require(package:WaitForChild("AudioLine",5)) end)
local Voice={}
Voice.__index=Voice
local V=Vector3.new
local FLAT=V(1,0,1)
local abs,max,min,clamp,floor,ceil,sin,exp=math.abs,math.max,math.min,math.clamp,math.floor,math.ceil,math.sin,math.exp
local GROUP="Blackout.S01"
-- Recordings by name, {asset, length}. Without the module there are none.
local Takes={}
do
	local module=package:FindFirstChild("VoiceTakes")
	if module then
		local ok,list=pcall(require,module)
		if ok and type(list)=="table" then Takes=list end
	end
	-- He counts slowly in his sleep, with a second and a half between one and the next, so
	-- each of the four can be said by itself. Where they are in it, and how long.
	local all=Takes.tape_marsh5
	if all and all.start and not Takes.count1 then
		Takes=table.clone(Takes)
		for i,cut in {{0,.52},{1.82,.48},{3.86,.5},{5.9,.44}} do
			Takes["count"..i]={asset=all.asset,start=all.start+cut[1],length=cut[2],gain=all.gain}
		end
	end
end
-- A recording that is also said without its last sentence, for when that is not true yet.
-- The act opens on the lights having gone to Medical by themselves, and he is not asleep.
Voice.Cuts={act5_early={of="act5",length=8.1}}
Takes=table.clone(Takes)
for id,cut in Voice.Cuts do
	local whole=Takes[cut.of]
	if whole then Takes[id]={asset=whole.asset,start=whole.start,length=min(cut.length,whole.length)} end
end

-- Who can speak, for as long as the platform has to do it. Pitch is in semitones and
-- both are baked in. Nobody's playback is ever hurried or slowed but the creature's.
Voice.Cast={
	Dispatch={voice="1",pitch=0,speed=1,sign="DISPATCH"},
	-- Dee, on the Security desk, at the end of a long day.
	Dee={voice="2",pitch=0,speed=.95,sign="DEE"},
	-- The rest of the day shift. There is nothing left of them but what they said into the
	-- walls, and nobody reads that out for them.
	Marsh={pitch=0,speed=1,sign="MARSH"},Hollis={pitch=0,speed=1,sign="HOLLIS"},Reyes={pitch=0,speed=1,sign="REYES"},Pike={pitch=0,speed=1,sign="PIKE"},
}
-- Nobody who comes down here has met any of them. Said once, with the first word.
Voice.Trade={Dee="SECURITY",Marsh="FOREMAN",Hollis="FITTER",Reyes="TECHNICIAN",Pike="LABOURER"}
Voice.Words={
	Dispatch={
		-- The ride down. Who they are, what happened, what it can do, and the way home.
		intro1="Relief crew, this is Dispatch. Day shift stopped answering at nine forty.",
		intro2="Nobody's come back up. The power's out, and something got in.",
		intro3="It's blind, but it hears everything. So go slow, and stay quiet.",
		intro4="Get the generator, the lab and the fans running, and that lift can bring you home.",
		-- One of these opens each act: what is wrong, and where. The rest are remarks.
		act1="Start with the generator. The day shift hid its two fuses in the drawers. Look for the notes they left.",
		pumps="That's only the water pumps. I can't hear you over that. Neither can it.",
		sighting="Relief. Who's that with you?",
		fuse1="That's one. Read the tag on it. It'll tell you where the other one went.",
		fuse2="That's both of them. They go in the fuse box, in the Generator room.",
		act2="Good. Now start it up. There's a big wheel in the Generator room. Turn it by hand.",
		third1="I saw the needle move. Keep going.",
		third2="You're over halfway. Don't stop now.",
		lights="There she goes. I've got lights on your whole floor. One down, two to go.",
		out="And there they go. It can only light one room at a time. Pick one, on any power board.",
		act3="The lab needs a chemical, locked up in Medical. Dee had the code. She's still reading it out, on the radio in Security.",
		loud="Turn it down! It's at your door!",
		digits="That was Dee. We never heard from her again. If you do, it isn't her.",
		glass="Good, that's in. Now send the power to the Laboratory, and start pumping. Keep the needle in the middle, on the black.",
		lab="That's the lab running. Two down, one to go.",
		act4="The fans are jammed. That thing's been living behind them. The day shift built a cage for it, in the Main Hall.",
		two="Relief, you just asked me to open the lift. You sounded calm. Nobody's calm down there. That wasn't you.",
		caged="What was that? What did you just shut? Then go, before it gets out. Cafeteria, then Maintenance.",
		cagelit="It won't go into a lit room. Send the power somewhere else, out of the Main Hall.",
		cageout="No. No, it's out of the cage. You'll have to shut it in again.",
		fans="There's air moving. That's the fans. All three are running.",
		act5="The lift won't move without the foreman's wristband. Marsh is wearing it. That ticking noise? That's him. He's asleep, in Medical.",
		act5_early="The lift won't move without the foreman's wristband. Marsh is wearing it. That ticking noise? That's him.",
		nestlit="He won't sleep in a lit room. Send the power somewhere else, out of Medical.",
		band="You've got it. I can hear it ticking on you. So you won't hear him coming.",
		act6="That's everything. Get back to the lift, and send the power to the Loading Bay. I'll bring you home.",
		charge="Twenty seconds. Stay inside. If I say it's safe, that's not me.",
		-- The lift weighs what it carries. It is not wrong.
		win2="I've got you moving. It says there's two of you in there.",
		win3="I've got you moving. It says there's three of you in there.",
		win4="I've got you moving. It says there's four of you in there.",
		win5="I've got you moving. It says there's five of you in there.",
		-- The Climb. Shouted, over a noise he can hear, by somebody who can do nothing.
		-- Left and right are theirs, as they stand looking out of the gate.
		climb_doors="He's got the doors! Hold them shut!",
		climb_motor="Somebody start that motor!",
		climb_roof="He's on the roof!",
		climb_left="Brake! Left side!",
		climb_right="Brake! Right side!",
		climb_breaker="Breaker! On the back wall!",
		climb_hatch="The hatch! Pull the chain!",
		climb_bang="Hit the wall! Draw him away!",
		climb_cable="That was a cable! Don't lose another!",
		climb_run="You're stuck. The release is at the far end. Run!",
		climb_back="Get back! Get back in!",
		climb_wrist="It's the wristband! Throw it out!",
		climb_crank="Turn the crank! By hand!",
		climb_see="I can see you. I can see you!",
		-- He told them what to think of anybody who says it is safe.
		climb_top="I won't tell you it's safe. Go and look.",
		-- The same things again, for the next try and the one after it.
		climb_doors_b="The doors! Get on the doors!",climb_doors_c="Hold it shut! Hold it!",
		climb_motor_b="The motor! Get it started!",
		climb_roof_b="Above you! He's above you!",climb_roof_c="That's him on the roof. Watch the brakes!",
		climb_left_b="Left brake! Left!",climb_right_b="Right brake! Right!",
		climb_breaker_b="Lights are going! Breaker!",climb_hatch_b="He's at the hatch! Pull the chain down!",
		climb_run_b="Get out and go! Far end, pull the lever!",climb_run_c="It's stuck again. Same lever. Run for it!",
		climb_back_b="He's behind you! Don't look, run!",climb_back_c="Shut the gate! Shut it!",
		climb_wrist_b="The wristband! Down the shaft with it!",
		climb_crank_b="Both cranks! Keep on turning!",climb_crank_c="Don't let go of it. Keep turning!",
		-- The second of three.
		climb_cable_b="That's another cable! There's one left!",
		-- Going down, with them in it.
		climb_lost1="The brakes have gone!",climb_lost2="Relief? Relief, answer me!",
		climb_lost3="Hold on to something!",climb_lost4="I had you. I nearly had you.",
		-- And then there is somebody there after all.
		climb_again1="You're still there. Then get up. Get up!",
		climb_again2="It caught. The brakes caught. Go again!",
		climb_again3="He'll come the same way. You know it now.",
		climb_again4="Somebody on each side. Talk to each other!",
		climb_again5="I'm not leaving this desk. Go again.",
		climb_again6="Listen for it. It creaks before it goes.",
		climb_quiet1="He's let go. Where is he?",climb_quiet2="I can't hear him. I don't like that.",
		climb_half="That's half way! Keep it moving!",climb_near="I've got daylight on the camera. Nearly there!",
		climb_more="He's climbing back up. Turn faster!",
		-- Nobody says anything after this.
		climb_down="Relief? The lift's going back down. Tell me that's you.",
		-- Said once to anybody who has got nowhere for a while.
		nudge_fuse1="Only bother with the drawers that are shut. The open ones are empty.",
		nudge_fuse2="Look at the tag on that first fuse. It says where the other one is.",
		nudge_seat1="You've got the fuses. They go in the fuse box, in the Generator room.",
		nudge_seat2="There's one more fuse to go in. Same fuse box, in the Generator room.",
		nudge_third1="Go to the Generator room, and take hold of the big wheel. Round and round, nice and steady.",
		nudge_third2="Go back to the wheel. You won't have lost any of it.",
		nudge_digits="Send the power to Security. Any power board will do it. Then go and turn the radio up.",
		nudge_code="The cabinet is in Medical. Turn the little wheels slowly, and set the code.",
		nudge_glass="Take the chemical out of the cabinet. Carry it to the Laboratory, and keep it level.",
		nudge_rack="Send the power to the Laboratory. Then work that pump. You want the needle in the middle, on the black.",
		nudge_caged="It goes after noise. Set a clock ringing, right at the back of that cage, in the Main Hall.",
		nudge_vane="There's a small red wheel in the Cafeteria. Turn it till the whistling stops.",
		nudge_fan="Now it's the fan, in Maintenance. Turn it by hand, same as the big wheel.",
		nudge_band="Marsh is asleep in Medical. Go and take the wristband. Don't shine your light on him.",
		nudge_lift="Send the power to the Loading Bay. Then get in the lift, pull the lever, and stay in.",
		-- Asked for by a crew of one.
		ans_fuse1="There's two fuses, hidden in the drawers.",
		ans_fuse2="There's one more fuse. The tag tells you which room it's in.",
		ans_seat1="The fuse box, in the Generator room. Slide it in. Don't rush it.",
		ans_seat2="Now the other fuse. Same again, same fuse box.",
		ans_third1="The big wheel, in the Generator room. Round and round.",
		ans_third2="Keep going round. It won't slip back past where you left it.",
		ans_third3="Last bit.",
		ans_digits="Find the radio, in Security. It won't work till you send that room the power.",
		ans_code="You've got the code. It opens the cabinet in Medical.",
		ans_glass="The lab's still waiting on that chemical. Walk it there. Don't run.",
		ans_rack="Keep working that pump, in the lab. The needle won't stay up by itself.",
		ans_caged="The fans won't turn while that thing's loose. Shut it in the cage, in the Main Hall.",
		ans_vane="There's no air getting through. Go to the Cafeteria, and turn the small red wheel.",
		ans_fan="The air's getting through now. Go to Maintenance, and turn the fan by hand.",
		ans_band="Marsh is wearing it. Take the wristband off him while he's asleep, in Medical.",
		ans_lift="You've got everything. Get in the lift. It needs the power for twenty seconds.",
		ans_unknown="Say again, relief? You're breaking up.",
		-- When nobody is proud any more. A row that stops short is finished by a room or by four digits, each a recording of its own.
		plain_fuse1="Listen to me. The first fuse is in...",
		plain_fuse2="Listen to me. The second fuse is in...",
		plain_seat="Slide it in slowly. Hold your breath, it'll steady your hand.",
		plain_third1="When it comes to the door, let go, and stand still.",
		plain_third2="If the ticking stops, it hasn't gone. It's waiting. Stay still till it starts again.",
		plain_third3="Keep the generator between you and it.",
		plain_set="Send the power to Security. Take hold of the radio, find her voice, and turn it up.",
		plain_code="Here's the code for that cabinet in Medical. Write it down.",
		plain_glass="Walk it over to the lab. Turn slowly, and stop slowly.",
		plain_rack="Keep pumping till the needle's in the black. Hold it there till it stays.",
		plain_caged="Put the clock at the back of the cage, and set it ringing. When that thing walks in, drop the gate.",
		plain_vane="Go to the Cafeteria. Turn the red wheel, slowly. When the whistling stops, leave it.",
		plain_fan="Same as the big wheel.",
		plain_band="Only move while he's breathing out. When he breathes in, stop.",
		plain_lift="Breathe out when it breathes out. Nothing else matters.",
		room_l01="Storage.",room_l02="The Laboratory.",room_l03="The Generator room.",room_l04="The Cafeteria.",room_l05="The Main Hall.",
		room_l06="Maintenance.",room_l07="Medical.",room_l08="Security.",room_l09="The Loading Bay.",
		d0="Zero.",d1="One.",d2="Two.",d3="Three.",d4="Four.",
		d5="Five.",d6="Six.",d7="Seven.",d8="Eight.",d9="Nine.",
		-- Not him.
		lie1="It's all clear, relief. You can breathe now.",
		lie2="It's gone. I watched it go.",
		lie3="That's twenty seconds. You can breathe out now.",
		lie4="It's gone back to sleep. You're all right.",
		lie5="You're safe now. Say something so I know you're there.",
		lie6="You're moving now. It can't reach you. Breathe.",
	},
	Dee={
		-- The last thing the day shift sent. There is no number in it but the four.
		log1="Dee again, on Security. There's a new code on the Medical cabinet.",
		log2="Marsh went in to look at the fans.",
		log3="He hasn't come back.",
		log4="Hello? Is somebody there?",
		n0="Zero.",n1="One.",n2="Two.",n3="Three.",n4="Four.",
		n5="Five.",n6="Six.",n7="Seven.",n8="Eight.",n9="Nine.",
		tape_dee1="I've got Reyes on camera two. I've got Reyes on camera five.",
		tape_dee2="Somebody keeps calling the lift. There's nobody down there.",
		wall_dee="Is it morning?",
	},
	-- tape_ is on one of the speakers, from the day shift. wall_ is on the wall of the shaft,
	-- and it is tonight.
	Marsh={
		tape_marsh1="It's Marsh. I'm going in to look at the fans. Ten minutes.",
		tape_marsh2="Something's stuck in the fan. It moved.",
		tape_marsh3="Nobody goes up till I've counted you. That's the rule.",
		-- These three are on no tape. It is still his voice, and there is nobody in it.
		tape_marsh4="I'm all right. Open the door. I'm all right.",
		tape_marsh5="One. Two. Three. Four.",
		tape_marsh6="That's not everybody.",
	},
	Hollis={
		tape_hollis1="I've pulled the fuses. If the lift won't run, he can't go up. Neither can we.",
		tape_hollis2="We made it out of the old gate. If he goes in, drop it. And don't listen to him.",
		tape_hollis3="Give me a hand with this, would you?",
		tape_hollis4="He counts. If he stops at you, run.",
		wall_hollis="Don't let him count you.",
	},
	Reyes={
		tape_reyes1="I'm sitting in the dark, keeping still. Something next to me is breathing.",
		tape_reyes2="If you're the next shift, don't call out to each other. It learns voices.",
		tape_reyes3="It took Pike. And then Pike asked me to open the door.",
		tape_reyes4="Over here. Quick!",
		wall_reyes="Keep going.",
	},
	Pike={
		tape_pike1="Marsh is back. He's just standing in the hall. He won't turn round.",
		tape_pike2="That's Dee's voice. Why's he got Dee's voice?",
		tape_pike3="Wait for me! Hold the door!",
		tape_pike4="Hollis? Is that you?",
		wall_pike="Don't leave me down here.",
	},
}
-- What is cut out of one of those. There are no recordings of these.
Voice.Pieces={count1="One.",count2="Two.",count3="Three.",count4="Four."}
local whose={}
for who,list in Voice.Words do for id in list do whose[id]=who end end
for id in Voice.Pieces do whose[id]="Marsh" end
local function wording(id) return Voice.Pieces[id] or Voice.Words[whose[id]][id] end
-- Where every sentence but the first of it begins, in seconds, and how long all of it is.
-- Measured in assets/voice/ready. A line that is not here is one thing, and is said again
-- from the start.
Voice.Sentences={
	act1={1.9,4.78,6.09},act2={.78,2.62,4.78,5.72},act3={3.46,4.86,7.48},act4={1.6,4.26,7.23},
	act5={3.9,5.7,7.3,8.44,10.35},act6={1.22,4.82,5.76},
	lights={2.28,4.76,6.79},out={2.22,6.02,8.08},digits={2.3,4.9,7.54},glass={1.88,5.62,7.69},lab={2.1,3.9},
	two={4.5,6.32,8.72,9.63},caged={3,3.94,5.44,7.27},fans={1.44,2.7,3.71},band={1.22,4.02,6.54},
	fuse1={1.08,2.72,4.36},fuse2={1.46,4.49},charge={1.22,3.14,5.77},
	win2={2.62,4.35},win3={1.88,3.63},win4={2.28,4.92},win5={1.72,3.91},
	tape_hollis1={3.12,7.86,8.76},tape_hollis2={2.88,6.5,7.83},tape_dee2={3.36,4.74},
	tape_marsh1={1.42,3.64,4.29},tape_marsh2={3.28,4.2},tape_marsh3={2.68,3.43},
	tape_pike1={2.08,4.56,5.54},tape_reyes3={1.78,4.4},
}
-- These came when the night could already do without them. Nothing reads them out. Until
-- somebody has put the recording in, not one of them is said, and all of it is as it was.
Voice.Taped={}
for id in whose do
	for _,like in {"^tape_","^wall_","^climb_%a+_[bc]$","^climb_%a+%d$","^climb_half$","^climb_near$","^climb_more$","^climb_down$"} do
		if id:match(like) then Voice.Taped[id]=true end
	end
end
-- Other ways he has of shouting the same thing. The first time that it is so he says the one
-- that tells them what to do about it, whichever try that is, and every time after that the
-- next one, so that nobody hears the same shout twice running and nobody is told that they
-- are stuck again who never was.
Voice.Others={
	climb_doors={"climb_doors_b","climb_doors_c","climb_back_c"},climb_motor={"climb_motor_b"},climb_roof={"climb_roof_b","climb_roof_c"},
	climb_left={"climb_left_b"},climb_right={"climb_right_b"},climb_breaker={"climb_breaker_b"},climb_hatch={"climb_hatch_b"},
	climb_run={"climb_run_b","climb_run_c"},climb_back={"climb_back_b"},
	climb_wrist={"climb_wrist_b"},climb_crank={"climb_crank_b"},
}
Voice.Taped.count1,Voice.Taped.count2,Voice.Taped.count3,Voice.Taped.count4=true,true,true,true
local function another(id)
	for _,other in Voice.Others[id] or {} do if Takes[other] then return true end end
	return false
end
-- How often they have been put back in the lift.
local function triesOf(ctx)
	local s=ctx.state
	local row=s and s.night and s.night.climb
	return if type(row)=="table" then row.tries or 0 else 0
end
function Voice.turn(id,times)
	local list={}
	if Takes[id] or not another(id) then list[1]=id end
	for _,other in Voice.Others[id] or {} do if Takes[other] then table.insert(list,other) end end
	return list[times%#list+1]
end
-- Several recordings, one after another, as one thing said.
function Voice.phrase(ids)
	local list={}
	for i,id in ids do list[i]=wording(id) end
	return table.concat(list," ")
end

-- keep is how many seconds a line may wait for a safe moment, and for ever is for as long
-- as it is true (Voice.Until). calm is for the long ones: he would rather begin a little
-- later than be cut off by somebody at the door. force is whatever is standing there, and
-- again marks the
-- ones that belong to an attempt, and patient ones wait for the next time it is
-- true if nobody could be told. Everything else is said once in a night, and
-- going back in does not make it news.
Voice.Lines={
	-- One call, in four breaths. He does not let go of the key between them.
	intro1={keep=20,holds=true},intro2={keep=30,holds=true},intro3={keep=30,holds=true},intro4={keep=40},
	act1={keep=90},pumps={keep=2,patient=true},sighting={keep=10},fuse1={keep=20},fuse2={keep=20},
	act2={keep=90},third1={keep=6},third2={keep=6},lights={keep=5,force=true},out={keep=math.huge},
	act3={keep=90,calm=true},loud={keep=2},digits={keep=math.huge},glass={keep=20},lab={keep=8},
	act4={keep=90},two={keep=math.huge,calm=true},caged={keep=4},cagelit={keep=12},cageout={keep=20},fans={keep=8},
	act5={keep=90,calm=true},nestlit={keep=12},band={keep=math.huge},
	act6={keep=90},charge={keep=4,again=true,force=true},
	-- keep is nothing here. A shout is said when it is true or it is not said. first is
	-- for the first try and never after it. The rest are once in a night, whichever try
	-- it is that gets them that far, but for the three that are true every time. Where
	-- two want to be said at once the higher rank is, and it does not wait for the end
	-- of the other. All of that is while there is one recording of each. What he has other
	-- ways of saying he says once in every try, and what is in Voice.Taped not in two
	-- tries running. gain is how loud, beside a shout.
	climb_doors={keep=0,shout=3,first=true},climb_motor={keep=0,shout=1,first=true},climb_roof={keep=0,shout=3,first=true},
	climb_left={keep=0,shout=2,first=true},climb_right={keep=0,shout=2,first=true},climb_breaker={keep=0,shout=2,first=true},
	climb_hatch={keep=0,shout=2,first=true},climb_bang={keep=0,shout=1,first=true},climb_cable={keep=0,shout=2,first=true},
	climb_run={keep=0,shout=4},climb_back={keep=0,shout=5,again=true},climb_wrist={keep=0,shout=4},climb_crank={keep=0,shout=4},
	climb_see={keep=0,shout=3,again=true},climb_top={keep=0,shout=6,again=true,gain=.8},
	climb_cable_b={keep=0,shout=2,again=true},climb_half={keep=0,shout=3,again=true},climb_near={keep=0,shout=3,again=true},climb_crank_c={keep=0,shout=3,again=true},
	-- To them and not at them. None of it is any help to anybody in the next second, so
	-- everything that is comes first. The six are once each in a night.
	climb_lost1={keep=0,shout=0,again=true},climb_lost2={keep=0,shout=0,again=true},climb_lost3={keep=0,shout=0,again=true},climb_lost4={keep=0,shout=0,again=true,gain=.9},
	climb_again1={keep=0,shout=0},climb_again2={keep=0,shout=0},climb_again3={keep=0,shout=0,gain=1},
	climb_again4={keep=0,shout=0},climb_again5={keep=0,shout=0,gain=.9},climb_again6={keep=0,shout=0,gain=.9},
	climb_quiet1={keep=0,shout=0,again=true,gain=.8},climb_quiet2={keep=0,shout=0,again=true,gain=.8},
	climb_down={keep=30,gain=.45},
	-- Up there it is the first thing he says to them when they have torn loose, and it is once
	-- in a night. Without The Climb it is on the way up.
	win={keep=12,shout=2,act=6,takes=function(ctx) return {"win"..clamp(Voice.aboard(ctx)+1,2,5)} end},
}
-- What every night has in it. It has not been said until they have heard the last sentence,
-- whatever it was that came between. The act it is true until, for the ones that wait.
Voice.Must={act1=true,act2=true,out=true,act3=true,digits=true,act4=true,two=true,act5=true,band=true,act6=true}
Voice.Until={act1=1,act2=2,out=3,act3=3,digits=3,act4=4,two=5,act5=5,band=6,act6=6}
-- And the ones on the walls. all is for everybody, out of the nearest board, wherever they
-- are. The rest are for whoever is there, so that there is something to tell the others.
Voice.Spine={tape_hollis1="all",tape_dee2="all",tape_marsh1="here",tape_pike1="here",tape_reyes3="here",
	tape_hollis2="here",tape_marsh2="here",tape_marsh3="all"}
-- One for each thing that can be left undone. The keys are the night's facts.
Voice.Nudges={
	fuse1="nudge_fuse1",fuse2="nudge_fuse2",seat1="nudge_seat1",seat2="nudge_seat2",
	third1="nudge_third1",third2="nudge_third2",third3="nudge_third2",
	digits="nudge_digits",code="nudge_code",glass="nudge_glass",rack="nudge_rack",
	caged="nudge_caged",vane="nudge_vane",fan="nudge_fan",band="nudge_band",lift="act6",
}
Voice.Answers={
	fuse1="ans_fuse1",fuse2="ans_fuse2",seat1="ans_seat1",seat2="ans_seat2",
	third1="ans_third1",third2="ans_third2",third3="ans_third3",
	digits="ans_digits",code="ans_code",glass="ans_glass",rack="ans_rack",
	caged="ans_caged",vane="ans_vane",fan="ans_fan",band="ans_band",lift="ans_lift",
	Unknown="ans_unknown",
}
-- set is where the number is being read out, for somebody who has not earned it.
Voice.Plain={
	fuse1={"plain_fuse1","{room}"},fuse2={"plain_fuse2","{room}"},seat1={"ans_seat1"},seat2={"ans_seat2"},
	third1={"plain_third1"},third2={"plain_third2"},third3={"plain_third3"},
	set={"plain_set"},digits={"plain_code","{code}"},code={"plain_code","{code}"},glass={"plain_glass"},rack={"plain_rack"},
	caged={"plain_caged"},vane={"plain_vane"},fan={"plain_fan"},band={"plain_band"},
	-- plain_lift is not said any more: it told them to breathe along with it, and nobody has to.
	lift={"ans_lift"},
}
for _,id in Voice.Nudges do Voice.Lines[id]=Voice.Lines[id] or {keep=40} end
for id,row in Voice.Lines do
	row.takes=row.takes or if Voice.Others[id] then function(_,voice) return {Voice.turn(id,voice and voice.times[id] or 0)} end else {id}
end
-- When Dispatch speaks without being asked. The first time `when` has held for
-- `after` seconds. w is the view of the run built in look. w.gone(id) is for how long they
-- have had one of the walls behind them, or nil, and w.told(id) the same for a line of his.
Voice.Beats={
	-- Title runs these four over the ride. Without it somebody still has to.
	{id="intro1",after=1,when=function(w) return w.untold end},
	{id="intro2",after=1.1,when=function(w) return w.untold end},
	{id="intro3",after=1.2,when=function(w) return w.untold end},
	{id="intro4",after=1.3,when=function(w) return w.untold end},
	{id="act1",after=6,opens=1,when=function(w) return w.open and w.act==1 end},
	{id="pumps",after=.7,when=function(w) return w.act==1 and w.pumps and w.finished.act1 end},
	{id="fuse1",after=1.4,when=function(w) return w.act==1 and w.facts.fuse1 end},
	{id="fuse2",after=.9,when=function(w) return w.act==1 and w.facts.fuse2 end},
	{id="act2",after=4,opens=2,when=function(w) return w.open and w.act==2 end},
	{id="third1",after=2.5,when=function(w) return w.act==2 and w.facts.third1 end},
	{id="third2",after=2.5,when=function(w) return w.act==2 and w.facts.third2 end},
	-- The last third ends the act, so the lights come under the next one.
	{id="lights",after=.8,when=function(w) return w.act==3 and w.surge>w.now end},
	-- She has the lamps go out in the middle of what she says, and he lets her finish.
	{id="out",after=.2,when=function(w) return w.act==3 and w.surge>0 and w.now>=w.surge and ((w.gone("tape_dee2") or 0)>=1.3 or w.now>=w.surge+7) end},
	{id="act3",after=20,opens=3,when=function(w) return w.open and w.act==3 end},
	{id="digits",after=2.5,when=function(w) return w.act==3 and w.facts.digits end},
	{id="glass",after=2,when=function(w) return w.act==3 and w.facts.glass end},
	{id="lab",after=.8,when=function(w) return w.act==4 and w.facts.rack end},
	{id="act4",after=12,opens=4,when=function(w) return w.open and w.act==4 end},
	-- Every night. Not on top of what Hollis has to say about it, and if the gate falls first
	-- they are let run.
	{id="two",after=0,when=function(w)
		local since=w.told("act4")
		if w.act~=4 or not since then return false end
		if w.facts.caged then return since>=8 and (w.told("caged") or w.since("caged"))>=25 end
		return since>=35 and ((w.gone("tape_hollis2") or 0)>=8 or since>=240)
	end},
	-- At once or not at all. He is not to ask who has told them already where to go.
	{id="caged",after=2,when=function(w) return w.act==4 and w.facts.caged and w.since("caged")<6 and not w.plained.vane end},
	{id="fans",after=.8,when=function(w) return w.act==5 and w.facts.fan end},
	{id="act5",after=12,opens=5,when=function(w) return w.open and w.act==5 end},
	{id="band",after=4,when=function(w) return w.act==6 and w.facts.band end},
	{id="act6",after=12,opens=6,when=function(w) return w.open and w.act==6 end},
	{id="charge",after=.5,when=function(w) return w.charge>0 and w.charge<8 end},
}
-- Seconds of getting nowhere, with nothing after them, before somebody says a word.
-- A hand on something counts for a third. Twice that and the server speaks plainly.
-- Looking through drawers is not being lost, or not for a good while.
Voice.Stall,Voice.Patient=75,{fuse1=130}
-- What it has picked up: the same recordings, out of another throat. `heard` is a
-- line it can only know once it was sent. cue is for the ones only an act may ask
-- for. None of it before act three.
Voice.Mimics={
	{id="hello",take="log4",speed=.84},
	{id="back",take="log3",speed=.82},
	{id="duct",take="log2",speed=.8},
	-- He does not do Dispatch before Dispatch has found out about it.
	{id="relief",take="intro1",speed=.84,heard="two"},
	{id="with",take="sighting",speed=.82,heard="two",also="sighting"},
	{id="help",take="log4",speed=.88,cue=true},
	-- His own, once in a night each, and each of them has its place. It is Marsh, and by then
	-- they have heard what he used to sound like. At the door of a room he cannot come into:
	-- the server says when. In his bed, at the hats: Hats does. And in the black, when he has
	-- been round all of them and the number is wrong.
	{id="open",take="tape_marsh4",speed=.94,own=true,once=true,cue=true},
	{id="four",take="tape_marsh5",speed=.94,own=true,once=true,cue=true},
	{id="count",take="tape_marsh6",speed=.94,own=true,once=true,cue=true},
}
-- What is on the walls of a night that was saved before StoryLine was written, in the order
-- that it happened. A room has no say in what is on its speaker: whichever speaks next has
-- whatever comes next, so nobody can light the end of it before the beginning. Where there
-- are several, the room comes into it, and it is one of them.
Voice.Story={
	{"tape_hollis1"},{"tape_dee1"},{"tape_reyes1"},{"tape_pike1"},
	{"tape_hollis3","tape_reyes4","tape_pike4","tape_dee2"},
	{"tape_hollis2"},{"tape_pike2"},{"tape_pike3"},{"tape_reyes3"},{"tape_reyes2"},
	{"tape_hollis4"},{"tape_marsh3"},
}
Voice.Home={tape_hollis3="L06",tape_reyes4="L02",tape_pike4="L04",tape_dee2="L09"}
-- These offsets belong to the old Voice.Story list. The last slot is for the lift.
Voice.Chapter={[3]=5,[4]=6,[5]=8,[6]=11}
-- A tape that has been heard may come back, when they have had the time to put it away, and
-- from somewhere else. Not the ones that say why: out of that mouth nobody would believe
-- them any more. Nor the one that tells them to run. What a friend would say comes first.
Voice.Never={tape_hollis1=true,tape_hollis2=true,tape_dee2=true,tape_marsh3=true,tape_hollis4=true}
Voice.Small={tape_reyes4=true,tape_hollis3=true,tape_pike4=true}
Voice.Stale,Voice.Apart=240,40
for _,step in Voice.Story do
	for _,id in step do
		if not Voice.Never[id] then table.insert(Voice.Mimics,{id=id,take=id,speed=.86,heard=id,learnt=true,small=Voice.Small[id]}) end
	end
end
-- With five and a half seconds of the dark left, one of these. They all come to
-- the same thing. Everybody in the lift hears the same one, and nobody hears it
-- again until they have been through the other five.
Voice.Lies={}
for i=1,6 do Voice.Lies[i]={id="lie"..i,take="lie"..i,speed=.97,close=true,act=6} end
for _,list in {Voice.Mimics,Voice.Lies} do for _,row in list do row.text,row.who=wording(row.take),whose[row.take] end end
Voice.Left=5.5
-- The set going round and round. at is when she says it and till is when she has to
-- have finished: nothing is stretched to fit, so there is room to spare in all of it.
-- In the recording there is of her she says three words a second, and leaves the best
-- part of another between one sentence and the next. digit is which of the four.
Voice.Log={length=28,
	{at=.3,till=5.85,id="log1"},
	{at=6,till=7,digit=1},
	{at=8,till=11.05,id="log2"},
	{at=11.2,till=12.2,digit=2},
	{at=13.2,till=16.25,id="log3"},
	{at=16.4,till=17.4,digit=3},
	{at=18.4,till=21.45,id="log4"},
	-- She drops it, and after that there is no voice on it: only the room that it fell in, and
	-- HandsetView has that. The last number is in there with it.
	clatter={at=21.6,till=22,id="clatter"},
	open={at=22,till=27.6,open=true},
}
-- How near the mark the needle has to be, and how loud, before anybody could make
-- out a word of it. The server's own figures.
Voice.Tuned,Voice.Loud=.85,.45
-- What to have ready before it is wanted, act by act, in the order it is likely to
-- be needed.
Voice.Reel={
	{"intro1","intro2","intro3","intro4","act1","fuse1","pumps","sighting","fuse2"},
	{"tape_hollis1","act2","third1","third2","lights","tape_dee2","out"},
	{"tape_marsh1","act3","n1","n2","n3","n4","n5","n6","n7","n8","n9","n0","log1","log2","log3","log4","loud","digits","tape_pike1","glass","tape_reyes3","tape_marsh4","lab"},
	{"act4","tape_hollis2","two","caged","tape_marsh2","fans"},
	{"act5","tape_marsh5","band"},
	{"act6","tape_marsh3","charge","count1","count2","count3","count4","lie","tape_marsh6","win","climb_doors","climb_motor","climb_roof","climb_left","climb_right","climb_breaker","climb_hatch",
		"climb_run","climb_back","climb_wrist","climb_crank","climb_bang","climb_cable","climb_see","climb_top",
		"climb_quiet1","climb_lost1","climb_lost2","climb_lost3","climb_lost4","climb_again1","climb_again2","climb_again3","climb_again4","climb_again5","climb_again6",
		"climb_doors_b","climb_motor_b","climb_roof_b","climb_left_b","climb_right_b","climb_breaker_b","climb_hatch_b","climb_cable_b",
		"climb_run_b","climb_back_b","climb_wrist_b","climb_crank_b","climb_half","climb_near","climb_quiet2",
		"climb_doors_c","climb_roof_c","climb_run_c","climb_back_c","climb_crank_c",
		"wall_reyes","wall_pike","wall_hollis","wall_dee","climb_down"},
}
Voice.Near=20
Voice.Rest=50
local ACTS={
	{"fuse1","fuse2","seat1","seat2"},{"third1","third2","third3"},{"digits","code","glass","rack"},
	{"caged","vane","fan"},{"band"},{"lift"},
}
local strike={Plant=true,Lock=true,Pounce=true,Grip=true,Chase=true}

-- A number from 0 up to 1 out of a few others, the same for everybody.
local function chance(seed,a,b)
	local n=7919
	for _,k in {seed,a,b} do
		n=(n*48271+(k%1000003)*7907+12289)%2147483647
		n=(n*16807+3)%2147483647
	end
	return n/2147483647
end
-- Which tape each of these rooms has had. fed is a list of {act, room} in the order that
-- they spoke. One that is false had nothing on it.
function Voice.deal(seed,fed)
	local out,last,before={},0,0
	for i,row in fed do
		local act,room=clamp(row.act,3,6),row.room
		if act==6 and room=="L09" then
			out[i]="tape_marsh3"
			last=#Voice.Story
		elseif last>=#Voice.Story then
			out[i]=false
		elseif room=="L08" then
			out[i]="tape_dee1"
			if last<2 then last+=1 end
		elseif last<4 then
			last+=1
			out[i]=if last==2 and out[1]=="tape_dee1" then "tape_hollis1" else Voice.Story[last][1]
		else
			local from=Voice.Chapter[act]
			if act==4 and before~=4 then from+=floor(chance(seed,41,0)*3) end
			if act==5 and before~=5 then from+=floor(chance(seed,47,last)*3) end
			last=max(last+1,from)
			-- Pike's last plea has a slot in the old story but no shipped take.
			-- Advance the cursor too, so the next board cannot repeat Reyes.
			if last==8 and not Takes.tape_pike3 then last+=1 end
			local list=last<#Voice.Story and Voice.Story[last]
			out[i]=false
			if list then
				out[i]=list[floor(chance(seed,43,i)*#list)+1]
				for _,id in list do if Voice.Home[id]==room then out[i]=id end end
			end
		end
		before=act
	end
	return out
end

local function node(kind,name,parent)
	local n=Instance.new(kind)
	n.Name=name
	n.Parent=parent
	return n
end
local function wire(from,to,parent)
	local w=node("Wire","Feed",parent)
	w.SourceInstance,w.TargetInstance=from,to
	return w
end
local function filter(name,parent,kind,frequency,q)
	local f=node("AudioFilter",name,parent)
	f.FilterType=kind
	f.Frequency,f.Q=frequency,q
	return f
end
local function press(name,parent,threshold,ratio,makeup)
	local c=node("AudioCompressor",name,parent)
	c.Threshold,c.Ratio,c.Attack,c.Release,c.MakeupGain=threshold,ratio,.003,.12,makeup
	return c
end

local normalReach={[0]=1,[8]=1,[20]=.66,[40]=.34,[60]=.14,[80]=0}
local function speaker(name,places)
	local pin=Instance.new("Part")
	pin.Name=name
	pin.Anchored=true
	pin.Size=V(.1,.1,.1)
	pin.CanCollide,pin.CanTouch,pin.CanQuery=false,false,false
	pin.CastShadow,pin.Transparency=false,1
	pin.Parent=places
	local mouth=node("AudioEmitter","Mouth",pin)
	mouth.AudioInteractionGroup=GROUP
	mouth.DistanceAttenuationMode=Enum.DistanceAttenuationMode.Custom
	mouth:SetDistanceAttenuation(normalReach)
	return pin,mouth
end
-- A radio with nothing wrong with it. The grit is in the man and not in the wire, so
-- a recording goes through next to nothing. The platform's voice is cleaner than any
-- radio and gets a telephone's band, with the edge of the consonants lifted. Neither
-- is ever distorted. The click and the hiss join after both.
local function radio(group,out,places,name)
	local line=node("AudioFader","Line",group)
	local take=node("AudioFader","Take",group)
	local low=filter("Low",group,Enum.AudioFilterType.Highpass12dB,220,.7)
	local high=filter("High",group,Enum.AudioFilterType.Lowpass12dB,4500,.7)
	local hold=press("Hold",group,-16,2,5)
	wire(take,low,group)
	wire(low,high,group)
	wire(high,hold,group)
	wire(hold,line,group)
	local talk=node("AudioFader","Talk",group)
	local thin=filter("Thin",group,Enum.AudioFilterType.Highpass12dB,280,.7)
	local edge=filter("Edge",group,Enum.AudioFilterType.Peak,2400,.8)
	edge.Gain=4
	local band=filter("Band",group,Enum.AudioFilterType.Lowpass12dB,3600,.8)
	local grip=press("Grip",group,-18,2.5,6)
	wire(talk,thin,group)
	wire(thin,edge,group)
	wire(edge,band,group)
	wire(band,grip,group)
	wire(grip,line,group)
	local set=node("AudioFader","Set",group)
	set.Volume=0
	wire(line,set,group)
	wire(set,out,group)
	-- The same set, lying on a floor somewhere.
	local pin,mouth=speaker(name or "Set",places)
	local field=node("AudioFader","Field",pin)
	field.Volume=0
	local wall=filter("Wall",pin,Enum.AudioFilterType.Lowpass24dB,9000,.7)
	wire(line,field,pin)
	wire(field,wall,pin)
	wire(wall,mouth,pin)
	return {take={talk=take,level=1},talk={talk=talk,level=1},set=set,field=field,part=pin,mouth=mouth,wall=wall,cut=9000,
		input=line,gain=1,hand=0,far=0}
end
-- The same words in a throat. Everything the radio keeps has been taken out,
-- and another voice an octave down is a little late with all of it.
local function throat(places)
	local pin,mouth=speaker("Borrowed",places)
	local input=node("AudioFader","In",pin)
	input.Volume=0
	local hollow=node("AudioEqualizer","Hollow",pin)
	hollow.MidRange=NumberRange.new(700,2600)
	local under=node("AudioPitchShifter","Under",pin)
	under.Pitch=.5
	local second=node("AudioFader","Second",pin)
	local late=node("AudioEcho","Late",pin)
	late.DelayTime,late.Feedback,late.DryLevel,late.WetLevel=.045,.08,-80,0
	local wall=filter("Wall",pin,Enum.AudioFilterType.Lowpass24dB,9000,.7)
	local hall=node("AudioReverb","Hall",pin)
	hall.DryLevel,hall.WetLevel,hall.DecayTime=0,-17,1.7
	wire(input,hollow,pin)
	wire(hollow,wall,pin)
	wire(input,under,pin)
	wire(under,second,pin)
	wire(second,late,pin)
	wire(late,wall,pin)
	wire(wall,hall,pin)
	wire(hall,mouth,pin)
	return {part=pin,mouth=mouth,talk=input,input=wall,hollow=hollow,second=second,hall=hall,wall=wall,cut=9000,gain=1,level=0}
end

-- What is said in the ride and as the doors open. It is all in one file.
local RIDE={"intro1","intro2","intro3","intro4","act1"}
-- And for how long, in all, a line of it is held back for the recording.
local SPARED=6
function Voice.new(ctx)
	local group=node("Folder","BlackoutVoice",SoundService)
	local places=node("Folder","BlackoutVoice",workspace)
	local out=node("AudioDeviceOutput","Handset",group)
	out.Player=ctx.player
	local ears=node("AudioEqualizer","Ears",group)
	-- A hard consonant goes a little over. It goes no further than this.
	local ceiling=node("AudioLimiter","Ceiling",group)
	ceiling.MaxLevel=-1.5
	wire(ears,ceiling,group)
	wire(ceiling,out,group)
	local gui=Instance.new("ScreenGui")
	gui.Name="Radio"
	gui.ResetOnSpawn=false
	gui.ScreenInsets=Enum.ScreenInsets.DeviceSafeInsets
	gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder=40
	gui.Parent=ctx.gui.Parent
	local self=setmetatable({ctx=ctx,group=group,places=places,ears=ears,gui=gui,random=Random.new(),
		line=U.line(gui,"Caption",18,U.quiet),clock=0,speaking=false,
		radio=radio(group,ears,places),desk=radio(group,ears,places,"Desk"),throat=throat(places),queue={},
		rack=Bank.Rack.new(group,{Key=2,Open=1,Close=2,Static=5,Hiss=1,Carrier=1,Crackly=1,Tick1=1,Tick2=1,Slam=1,Pawl=1},true),
		spare=SPARED,takes={},tapes={},wanted={},sent={},nextAsk=0,nextAhead=0,view={facts={},finished={}},shut=0,typed=-1,shown=0,
		inTune=0,duck=0,closedAt=-9,stall=0,stallAt="",nextMutter=0,underUntil=0},Voice)
	local view=self.view
	function view.gone(id) return self.finished[id] and self.clock-self.finished[id] end
	view.told=view.gone
	function view.since(name) return self.doneAt[name] and self.clock-self.doneAt[name] end
	self:reset()
	-- Many lines share a file. One player for each file, that never plays, has all of them
	-- fetched while they are still at the counter, so that no line waits for its own.
	self.files={}
	for _,known in Takes do
		if self.files[known.asset] then continue end
		local made,it=pcall(Instance.new,"AudioPlayer")
		if not made then break end
		it.Name,it.Volume,it.AutoLoad,it.Asset,it.Parent="File",0,true,known.asset,group
		self.files[known.asset]=it
	end
	-- Have the ride in the can before anybody can leave the counter.
	for _,id in RIDE do self:prepare(id) end
	return self
end

local drop,hushWall,hushLow,floored,borrow
-- again is the same night, from the lift. What was said has been said, unless
-- it was the sentence that opens the act and they never got to hear it.
function Voice:reset(again)
	if not again then drop(self) end
	self:stop()
	self:broadcast(nil)
	local said,finished=self.said,self.finished
	self.said,self.since={},{}
	if again then
		for id in said do
			-- A reminder goes by the line and what it was about, "act6/lift".
			local row=Voice.Lines[id:match("^[^/]+")]
			if not row or row.again then continue end
			if (id:match("^act%d$") or Voice.Must[id]) and not finished[id] then continue end
			self.said[id]=true
		end
	else
		self.lastWall,self.cameraRoom=nil,nil
		self.finished,self.heard,self.repeats={},{},{}
		self.hinted=nil
		-- The rooms that have been lit, what has been played in them, who has whispered, what
		-- he shouted on which try, and how often he has had to.
		self.fed,self.kept,self.words,self.whispered,self.shouted,self.times,self.lostTo={},{},0,{},{},{},nil
		-- Who has been signed with what he did here, what has been begun on a wall and not been
		-- heard to the end, when each thing was done, and what they have been told plainly.
		self.met,self.owed,self.doneAt,self.plained={},{},{},{}
	end
	-- He says it on the lever, every time. Until he has, nobody pretends to be him.
	self.warned,self.hissing,self.openUntil,self.fifth=nil,nil,nil,nil
	self.floorUntil=self.clock
	-- The power goes back to the bay by itself for every attempt.
	self.live,self.given,self.wiredFor=nil,nil,nil
	self.openAt,self.plainSaid,self.plainAt=nil,nil,nil
	self.climb,self.climbTold,self.pending,self.topped,self.ripped,self.dived=nil,nil,nil,nil,nil,nil
	self.lamentAt,self.cheerAt,self.lullAt,self.agape,self.best=nil,nil,nil,nil,nil
	self.nextMimic,self.lieAt,self.lieFrom=self.clock+20,nil,nil
	self.mood,self.moodAt=nil,0
	self.nextLook,self.nextReply,self.remindedAt=0,0,nil
	self.stall,self.stallAt,self.lookedAt,self.nudging,self.readied,self.nextLit=0,"",self.clock,nil,nil,nil
end

-- Recordings -------------------------------------------------------------------
-- Nobody counts how many of these are asked for. On a slow line one can take this long, and
-- until then it is worth more than somebody else reading it out.
local LATE=25
-- And this long nobody opens his mouth before it is there.
local WAITS=12
local function tape(self,id)
	local row=self.tapes[id]
	if row~=nil then return row or nil end
	local known=Takes[id]
	local made,it
	if known then made,it=pcall(Instance.new,"AudioPlayer") end
	if not made then self.tapes[id]=false return nil end
	it.Name=id
	it.Volume=0
	it.AutoLoad=true
	it.Asset=known.asset
	it.Parent=self.group
	local w=node("Wire","Feed",it)
	w.SourceInstance=it
	row={id=id,it=it,wire=w,length=known.length,from=known.start,at=self.clock}
	self.tapes[id]=row
	return row
end
-- One for every part of it, or it is not worth having.
local function reel(self,ids)
	local list={}
	for i,id in ids do
		local row=tape(self,id)
		if not row then return nil end
		list[i]=row
	end
	return list
end
local function arrived(list)
	if not list then return false end
	for _,row in list do if not row.it.IsReady then return false end end
	return true
end
-- Somebody has recorded it, and it is here.
local function has(self,id) return Takes[id]~=nil and arrived(reel(self,{id})) end
-- It is recorded, and it is still on its way. Nobody waits for one that will not come.
function Voice:coming(id)
	if not Takes[id] then return false end
	local list=reel(self,{id})
	return list~=nil and not arrived(list) and self.clock-list[1].at<=LATE
end
-- One of the two may still turn up.
local function hopeful(self,call)
	for _,row in call.tapes do
		if not row.it.IsReady and self.clock-row.at>LATE then
			-- When this was asked for nobody had given the recording up, and nobody else was asked.
			local own=call.speech
			return own==nil or own.state=="Loading" or own.state=="Wanted"
		end
	end
	return true
end
-- The line is for everybody once the ride is here, or when there is no ride.
local function clearLine(self)
	if not Line or Line.free then return end
	local s=self.ctx.state
	if not self:coming(RIDE[1]) or s and s.phase=="Active" and not self.ctx.intro then Line.open() end
end

-- The platform's speech -----------------------------------------------------------
-- The platform allows a server 1+6n requests a minute. No minute of this
-- client's holds more than seven, two of them kept for what nobody foresaw,
-- and it never asks twice for the same words.
local MINUTE,MOST,SPARE=61,7,2
-- Only the speech synthesizer sees alternate spellings.
local SIX={"six.","Siks","Sicks","6"}
Voice.Spoken={["Six."]=SIX[1]}
local function take(self,text,who)
	local key=who.."/"..text
	local row=self.takes[key]
	if row then return row end
	local cast=Voice.Cast[who]
	local made,it=pcall(Instance.new,"AudioTextToSpeech")
	row={text=text,who=who,tries=0,at=0,state=if made then "Wanted" else "Failed"}
	self.takes[key]=row
	if not made then return row end
	it.Name=who
	it.AutoLocalize=false
	it.Text,it.VoiceId,it.Pitch,it.Speed=Voice.Spoken[text] or text,cast.voice,cast.pitch,cast.speed
	it.Volume=0
	it.Parent=self.group
	local w=node("Wire","Feed",it)
	w.SourceInstance=it
	row.it,row.wire=it,w
	return row
end
local function record(self,row)
	table.insert(self.sent,self.clock)
	self.nextAsk=self.clock+.4
	row.state="Loading"
	row.tries+=1
	task.spawn(function()
		local six=row.who=="Dee" and row.text=="Six."
		local fine,status=pcall(function()
			if six and row.tries>1 then row.it.Text=SIX[row.tries] end
			return row.it:LoadAsync()
		end)
		if self.gone then return end
		if fine and (status==Enum.AssetFetchStatus.Success or row.it.IsLoaded) then row.state="Ready" return end
		-- Refused for volume is refused at once. Give the minute time to pass.
		local delay=if six then .4 else 11*row.tries
		row.state,row.at=if row.tries>=4 then "Failed" else "Wanted",self.clock+delay
		if row.state=="Wanted" then table.insert(self.wanted,row) end
	end)
end
local function want(self,row,now)
	if row.state~="Wanted" then return end
	local at=table.find(self.wanted,row)
	if at then
		if not now then return end
		table.remove(self.wanted,at)
	end
	if now then
		row.at,row.now=0,true
		table.insert(self.wanted,1,row)
	else table.insert(self.wanted,row) end
end
local function recording(self)
	local sent=self.sent
	if sent[1] and self.clock-sent[1]>=MINUTE then table.remove(sent,1) end
	if self.clock<self.nextAsk or not self.wanted[1] then return end
	for i,row in self.wanted do
		if row.state~="Wanted" then table.remove(self.wanted,i) return end
		if self.clock>=row.at and #sent<(if row.now then MOST else MOST-SPARE) then
			table.remove(self.wanted,i)
			record(self,row)
			return
		end
	end
end
-- What there is to play for a set of names: recordings if they have all come, the
-- platform's reading of the whole of it if that has, or nothing.
local function source(self,call)
	if arrived(call.tapes) then return "Tape" end
	local own=call.speech
	if own and own.state=="Ready" and own.it.TimeLength>0 then return "Speech" end
	return nil
end
-- Ask for whichever of the two there is any hope of. True if that means a request.
local function fetch(self,call,now)
	call.tapes=if call.ids[1] then reel(self,call.ids) else nil
	local list=call.tapes
	if list then
		local lost=false
		for _,row in list do if not row.it.IsReady and self.clock-row.at>LATE then lost=true end end
		if not lost then return false end
	end
	-- Nobody is asked to do somebody else's last words.
	if Voice.Taped[call.ids[1] or ""] then return false end
	call.speech=call.speech or take(self,call.text,call.who)
	if call.speech.state~="Wanted" then return false end
	want(self,call.speech,now)
	return true
end

local function crew(ctx)
	local n=0
	local s=ctx.state
	if s then for _,p in s.crew do if p.connected then n+=1 end end end
	return n
end
-- Whoever is in the lift, as far as the lift can tell.
function Voice.aboard(ctx)
	local s=ctx.state
	local n=s and (s.receipt and s.receipt.aboard or s.lift and s.lift.aboard)
	return if n and n>0 then n else max(1,crew(ctx))
end
local function nightOf(ctx)
	local s=ctx.state
	return s and s.night
end
-- The same six for everybody, a different one every time they are let down.
function Voice:lie()
	local s=self.ctx.state
	local night=nightOf(self.ctx)
	local sum=s and s.epoch or 0
	for digit in (night and night.code or ""):gmatch("%d") do sum+=tonumber(digit) end
	return Voice.Lies[sum%#Voice.Lies+1]
end
-- The names of the recordings something is made of.
function Voice:parts(id)
	if id=="lie" then return {self:lie().take} end
	local row=Voice.Lines[id]
	if row then return if type(row.takes)=="function" then row.takes(self.ctx,self) else row.takes end
	return if whose[id] then {id} else nil
end
-- Load something before it is needed. True if that still means a request.
function Voice:prepare(id)
	local ids=if type(id)=="table" then id else self:parts(id)
	if not ids then return false end
	return fetch(self,{ids=ids,text=Voice.phrase(ids),who=whose[ids[1]]})
end

-- The sentence that they were in the middle of: where it begins, in seconds, and the words
-- from there on. long is how long this recording of it is.
local function sentence(id,at,long)
	local text,list=wording(id),Voice.Sentences[id]
	if not list then return 0,text end
	local k=long/list[#list]
	local from,n=0,0
	for i=1,#list-1 do if list[i]*k<=at+.05 then from,n=list[i]*k,i end end
	for _=1,n do text=text:match("^.-[%.%?!]%s+(.+)$") or text end
	return from,text
end
-- When the sentence somebody is in the middle of is over, in seconds of the call, and the
-- words up to there. Nobody is stopped in the middle of a word: a radio that breaks off
-- sounds broken, and starting again sounds worse. What is as good as finished is finished.
local TAIL=1.7
local function sentenceEnd(call)
	if #call.ids>1 then
		-- A room, or four digits, are the end of what he was saying. Nobody is left with half of that.
		for i=max(2,call.next or 1),if call.mode=="Tape" then #call.ids else 0 do
			local id=call.ids[i]
			if not id:match("^room_") and not id:match("^d%d$") then return call.plan[i].at,Voice.phrase({table.unpack(call.ids,1,i-1)}) end
		end
		return call.length,nil
	elseif call.mode~="Tape" then
		-- Nobody has measured this one. A letter takes as long as a letter.
		local text=call.text
		local a=1
		while true do
			local _,b=text:find("[%.%?!]+%s+",a)
			if not b then return call.length,nil end
			local over=call.length*b/#text
			if over>call.age then
				if call.length-over<=TAIL then return call.length,nil end
				return over,(text:sub(1,b):gsub("%s+$",""))
			end
			a=b+1
		end
	end
	local id,row=call.ids[1],call.tapes[1]
	local list=Voice.Sentences[id]
	if not list then return call.length,nil end
	local long=row.length or call.length
	local k,had=long/list[#list],call.resume or 0
	local at=had+call.age*call.speed
	local text,written=call.text,""
	for i=1,#list do
		local over=list[i]*k
		if over<=had+.05 then continue end
		local head,rest=text:match("^(.-[%.%?!])%s+(.+)$")
		written..=(if written=="" then "" else " ")..(head or text)
		text=rest or ""
		if over>at+.05 then
			if i==#list or long-over<=TAIL*call.speed or text=="" then return call.length,nil end
			return (over-had)/call.speed,written
		end
	end
	return call.length,nil
end
-- The same for a tape on a wall, in seconds of the tape.
local function lastWord(id,at,long)
	local list=Voice.Sentences[id]
	if not list then return long end
	local k=long/list[#list]
	for i=1,#list do
		local over=list[i]*k
		if over>at+.05 then return if long-over<=TAIL then long else over end
	end
	return long
end
-- With what he did here, the first time in a night.
local function signed(self,who)
	local name,trade=Voice.Cast[who].sign,Voice.Trade[who]
	if not trade or self.met[who] then return name end
	self.met[who]=true
	return name..", "..trade
end

-- Speaking -----------------------------------------------------------------------
-- Too close to be talking. The radio knows as much as the player does.
-- One that shut up for something nobody had heard would be a detector.
local function feared(ctx) return if ctx.dread then ctx.known else ctx.threat end
-- It has them, or it is on its way to. Then even half a sentence is too much.
local function hunted(self)
	local ctx=self.ctx
	local threat=feared(ctx)
	if (ctx.chaseUntil or 0)>ctx.now() then return true end
	return threat~=nil and strike[threat.mode]==true and threat.distance<55
end
local function dire(self)
	local ctx=self.ctx
	return ctx.me~=nil and ctx.me.life~="Up" and ctx.state.phase=="Active" or hunted(self)
end
local function unsafe(self)
	local threat=feared(self.ctx)
	return dire(self) or threat~=nil and threat.mode~="Dormant" and threat.distance<Voice.Near
end
-- About, and on its feet. Not the time to begin on something that takes ten seconds.
local ROOM,CALM=40,25
local function crowded(self)
	local threat=feared(self.ctx)
	return threat~=nil and threat.mode~="Dormant" and threat.mode~="Sleep" and threat.distance<ROOM
end

local function pause(row)
	if row.length then row.it:Stop() else row.it:Pause() end
end
local function hush(call)
	local on=call.on
	if on then
		pause(on)
		on.it.Volume=0
	end
	call.on=nil
end
-- End whatever is in the air. What is still waiting its turn is left alone.
function drop(self)
	local now=self.now
	self.now,self.speaking=nil,false
	if now and now.body then self.throat.mouth:SetDistanceAttenuation(normalReach) end
	if now then hush(now) end
	if self.air and self.air.word then
		hush(self.air.word)
		self.air.done,self.air.word=self.air.word.row,nil
	end
	self.line:clear()
	self.showing,self.typed=nil,-1
end

local function utterance(self,id,ids,o)
	local call={id=id,ids=ids,text=o.text or Voice.phrase(ids),who=o.who or whose[ids[1]],speed=o.speed or 1,
		throat=o.throat,from=o.from,force=o.force,close=o.close,own=o.own,number=o.number,soft=o.soft,at=self.clock+(o.delay or 0)}
	call.upto=call.at+(o.keep or 0)
	call.keep=o.keep
	fetch(self,call,true)
	return call
end

-- Every line is said once in an attempt. All options may be left out.
--   delay  seconds to wait first
--   from   a point in the world to hear the radio from, not the handset
--   force  next, whatever is standing there. Whoever is talking still finishes
--   takes  say these recordings and not the line in the table. May be repeated
--   text   say this, which nobody has recorded. May be repeated
--   who    a name from Voice.Cast, for text
--   mimic  the creature says it, from its own throat or from `from`
--   keep   seconds it may wait for a safe moment
--   again  even if it has been said tonight
--   task   it is about what there is to do now. Once that is done it is not said any more
function Voice:say(id,opts)
	opts=opts or {}
	local s=self.ctx.state
	local phase=s and s.phase
	if phase~="Active" and phase~="Won" then return false end
	-- He has said what he had to say to them, and there is nobody still in the lift.
	if id=="win" and self.topped then return true end
	-- Nobody is told anything in there that is not shouted. That is not done from here.
	-- But what he has picked up is his to say, and ClimbDread says when.
	if self.climb and phase=="Active" and not opts.mimic then return false end
	local row=Voice.Lines[id]
	local free=opts.takes or opts.text
	if not free and not row or self.said[id] and not opts.force and not opts.again and not free then return false end
	self.said[id]=true
	local ids=opts.takes or not opts.text and self:parts(id) or {}
	if id=="caged" and Voice.task(s.night)=="fan" then ids={"ans_fan"} end
	local force=opts.force or not free and row~=nil and row.force
	local call=utterance(self,id,ids,{text=opts.text,who=if opts.text then opts.who or "Dispatch" else nil,delay=opts.delay,
		keep=opts.keep or row and row.keep or 10,from=opts.from,force=force,throat=opts.mimic,speed=if opts.mimic then .84 else 1})
	if id=="plain" or opts.task or id:sub(1,6)=="nudge_" then call.task=Voice.task(s.night) end
	if force then table.insert(self.queue,1,call) else table.insert(self.queue,call) end
	return true
end

function Voice:stop()
	-- What he shouts down the shaft after them goes on after the lift has gone, and it is in
	-- the black that it is heard.
	if not (self.now and self.now.falling) then drop(self) end
	table.clear(self.queue)
	hushWall(self)
	hushLow(self)
	-- One that every night has in it goes on when they are on their feet again.
	local wall=self.wall
	if wall and wall.spine and (wall.mine or wall.near) then
		wall.mine=true
		table.insert(self.owed,1,wall)
	end
	self.wall=nil
end

local function level(bus,value)
	if abs(bus.level-value)<.015 and (value>0 or bus.level==0) then return end
	bus.level=value
	bus.talk.Volume=value
end
-- Out of a mouth, or out of the handset.
local function begin(self,call)
	local rack=self.rack
	self.now=call
	self.speaking=call.id
	call.stage,call.age="Open",0
	self.showing=nil
	self.heard[call.id]=true
	if call.tail then call.opens=0
	elseif call.throat then
		-- It has the breath ready. A number it says as she would.
		call.opens=if call.close then .3 elseif call.number then .02 else .1
		-- It has heard the click as well. It does that part with its teeth.
		if call.close then rack:play("Tick1",self.throat,.8,1.15) rack:play("Tick2",self.throat,.5,1.3,.09) end
	elseif call.shout then
		-- His thumb has been on it since the lift stopped.
		call.opens=.05
		rack:play("Open",self.radio,.5,1.12)
	elseif self.clock-self.closedAt<.9 then
		-- He has not let go of the key. Between two things that have nothing to do with each
		-- other he takes a breath all the same.
		call.opens=if self.holds then .12 else .45
	else
		local k=if call.id=="climb_down" then .4 else 1
		call.opens=.34
		rack:play("Key",self.radio,.7*k,1)
		rack:play("Open",self.radio,.6*k,1,.05)
		rack:play("Static",self.radio,.4*k,1,.08)
	end
end
local function guess(text) return .4+#text*.066 end
-- What is on the glass. from is how many letters of it had gone by before anybody
-- was listening. Nothing is written over somebody who has not finished: there is one
-- floor, and only whoever has it calls this.
local function write(self,text,sign,length,o)
	-- A new voice owns the glass on its first frame, even while the
	-- previous line would normally still be fading.
	self.line:clear()
	self.typed=nil
	self.shown+=1
	local head=if sign then '<font face="RobotoMono" size="12">'..sign.."</font>    " else ""
	self.showing={at=self.clock,length=length*.88,upto=self.clock+length+(o.linger or 1),text=text,sign=sign,
		count=utf8.len(text) or #text,lead=if sign then #sign+4 else 0,words=head..U.safe(text),throat=o.throat}
end
-- It stops where the voice did, at the end of the last whole word.
local function snip(self)
	local row=self.showing
	if not row or row.cut then return end
	local reached=floor(row.count*clamp((self.clock-row.at)/max(.01,row.length*1.13),0,1)+.5)
	if row.whole then row.stop=row.whole
	elseif reached<row.count then
		local head=row.text:sub(1,reached)
		row.stop=#(head:match("^(.*)%s%S*$") or "")
	end
	row.cut=self.clock
	row.upto=self.clock+.7
end
local function start(call,row,bus,at)
	local it=row.it
	call.on=row
	row.wire.TargetInstance=bus
	it.PlaybackSpeed=call.speed
	-- Several lines can share a file, each with silence round it.
	local from=row.from or 0
	if row.from then it.PlaybackRegion=NumberRange.new(max(0,from-.04),from+row.length+.12)
	elseif row.length then it.PlaybackRegion=NumberRange.new(0,max(row.length,it.TimeLength)) end
	it.TimePosition=from+(at or 0)
	it.Volume=1
	it:Play()
end
local function span(row) return if row.from then row.length elseif row.it.TimeLength>0 then row.it.TimeLength else row.length or 0 end
-- Between two recordings of one sentence, and between the digits of a number.
local BREATH=.16
local function rest(text,late,length)
	if late<.12 then return text end
	local at=floor(#text*clamp(late/length,0,1))
	local from=#(text:sub(1,at+1):match("^(.*%s)%S*$") or "")
	return if from==0 then text else "... "..text:sub(from+1)
end
-- A recording of a single instruction can pick up where the warning
-- interrupted it. Numbers and multi-take sentences need their whole phrase.
local function talk(self,call)
	call.stage,call.age="Talk",0
	call.mode=source(self,call)
	call.bus=if call.throat then self.throat.talk elseif call.mode=="Tape" then self.radio.take.talk else self.radio.talk.talk
	if call.mode=="Tape" then
		call.plan,call.next={},1
		local at=0
		for i,row in call.tapes do
			call.plan[i]={row=row,at=at}
			at+=span(row)/call.speed+(if not call.tapes[i+1] then 0 elseif call.body then 1.12 else BREATH)
		end
		call.length=at
		if call.resume then
			call.plan[1].offset=call.resume
			call.length-=call.resume/call.speed
		end
	elseif call.mode=="Speech" then
		call.length=call.speech.it.TimeLength/call.speed
		start(call,call.speech,call.bus)
	else call.length=guess(call.text)/call.speed end
	local dread=self.ctx.dread
	if call.throat and dread then
		if call.number or call.own then
			-- Anybody who heard that knows where it is standing. It has no breath to go with it.
			local at=call.from or self.ctx.threat and self.ctx.threat.position
			if at and dread.heardAt then dread:heardAt(at,58) end
		elseif dread.murmur then dread:murmur(call.length) end
	end
	if call.body then return end -- Each breath has its own caption at the tape edge.
	write(self,call.text,if call.throat or call.tail then nil else signed(self,call.who),call.length,{throat=call.throat and not call.number,
		linger=if call.throat and not call.number then 1.6 else 1})
end
-- How many seconds from the end it makes no difference any more.
local ENOUGH=.3
-- Nobody has let go of the key, and nobody says anything. It hisses. A long way down a gate
-- shuts, and then there is somebody else on it: he has the lift, and he begins. If the
-- pass that says MARSH lies with the others by the bed he does not stop at four, and the
-- fifth is in somebody else's voice. Nothing explains it. The number was right.
local GATE,ONE,FIFTH,FAINT,BLACK=1.2,2,1.2,.24,1
local function after(self,call)
	local ctx,clock=self.ctx,self.clock
	if call.id~="climb_down" then
		if self.queue[1] and self.queue[1].tail then return end
		self.openUntil,self.hissing=clock+BLACK,nil
		-- Whoever has the needle over the doors goes by this.
		if call.id=="n5" then self.fifth=clock self.openUntil=clock+3.5 end
		return
	end
	local night=nightOf(ctx)
	local pass=ctx.counted or type(night)=="table" and type(night.hats)=="table" and night.hats.pass
	local first=if pass then "tape_marsh5" else "count1"
	if not has(self,first) then return end
	self.hissing=true
	self.rack:play("Slam",self.radio,.16,.52,GATE)
	self.rack:play("Pawl",self.radio,.12,.6,GATE+.12)
	local function add(id,delay,speed)
		local row=utterance(self,id,{id},{delay=delay,force=true,speed=speed,keep=30})
		row.tail=FAINT
		table.insert(self.queue,row)
	end
	add(first,ONE,.94)
	if pass and has(self,"n5") then add("n5",ONE+Takes.tape_marsh5.length/.94+FIFTH,.84) end
end
local function finish(self,cut)
	local call=self.now
	if call.body then self.throat.mouth:SetDistanceAttenuation(normalReach) end
	hush(call)
	local single=cut and call.mode=="Tape" and #call.tapes==1 and not call.throat and not self.climb
	-- The final release can coincide with a knock. Even a standing
	-- order is complete when only that release remains.
	local ended=not cut or call.stage=="Talk" and call.length-call.age<=(if single then ENOUGH else 0)
	-- He got to the end of a sentence, and was not stopped in one.
	local whole=call.stopAt~=nil and call.age>=call.stopAt
	local again
	local function resume()
		local from,rest=sentence(call.ids[1],(call.resume or 0)+call.age*call.speed,span(call.tapes[1]))
		again.resume,again.text=if from>0 then from else nil,rest
	end
	if not ended and not call.throat and not self.climb and (call.keep or 0)>=20
		and (single or call.keep==math.huge or call.keep>=60 and (#call.ids>1 or call.age<call.length*.7)) then
		-- There was some of it that nobody heard. He says that sentence again, and the rest.
		again=table.clone(call)
		again.at,again.upto=self.clock+5,self.clock+call.keep
		again.stopAt,again.words,again.waits=nil,nil,nil
		if single then resume()
		elseif whole and call.mode=="Tape" then
			-- What he has said of it he has said.
			again.ids,again.tapes={table.unpack(call.ids,call.next)},{table.unpack(call.tapes,call.next)}
			again.text,again.part=Voice.phrase(again.ids),true
		end
	elseif not ended and single and whole and not call.force and (call.keep or 0)>=4 then
		-- It is about something that has only just happened. The rest of it is said soon or not at all.
		again=table.clone(call)
		again.at,again.upto=self.clock+1.5,self.clock+12
		again.stopAt,again.words,again.waits=nil,nil,nil
		resume()
	elseif not ended and call.id=="charge" then
		-- There is no later. It is that or nothing.
		again=table.clone(call)
		again.at,again.upto,again.resume=self.clock+.4,self.clock+5,nil
		again.stopAt,again.words,again.waits=nil,nil,nil
		if single and whole then resume() end
	end
	if again then table.insert(self.queue,again)
	else
		self.finished[call.id]=self.clock
		if call.id=="charge" then self.warned=ended end
	end
	call.stage,call.age="Close",0
	if cut then snip(self) end
	if call.throat then return end
	self.closedAt=self.clock
	-- That is that. He does not hang up on them, and after him nobody says anything to them.
	if call.id=="climb_down" or call.tail then after(self,call) return end
	-- Somebody with more to say does not hang up in the middle of it.
	local following=self.queue[1]
	local line=Voice.Lines[call.id]
	self.holds=not cut and line~=nil and line.holds==true
	if not cut and (line and line.holds or following and not following.throat and self.clock+.3>=following.at) then return end
	self.rack:play("Close",self.radio,if cut then 1 else .65,if cut then .8 else 1)
	self.rack:play("Static",self.radio,if cut then .7 else .32,if cut then .8 else 1.05,.03)
end
-- A timed room line never waits in the radio queue. Its caller can retire
-- only this utterance when the listener leaves or the body streams away.
function Voice:roomCall(id,takes,body)
	-- The wall cannot start while the chairs have the room.
	local counting=id=="HallCount" and self.ctx.holdSpeech=="RollCall"
	if self.ctx.soundWarning or self.now or self.low or floored(self,counting) or self.wall and self.wall.word or self.air and self.air.word then return end
	if not body.Parent or not arrived(reel(self,takes)) then return end
	local call=utterance(self,id,takes,{throat=true,own=true,from=body.CFrame.Position,speed=.94})
	call.body=body
	self.throat.mouth:SetDistanceAttenuation({[0]=1,[8]=1,[40]=.34,[100]=.26,[150]=.16,[190]=0})
	begin(self,call)
	return function()
		if self.now==call and call.stage~="Close" then finish(self,true) end
	end
end

-- A queued direction can go stale while the listener hides.
local function powered(self,row)
	local state=self.ctx.state
	local grid,night,lift=state.grid,state.night,state.lift
	if night then
		-- The other fuse can turn up while he is waiting for his turn.
		if row.id=="fuse1" and night.facts and night.facts.fuse2 then return true end
		if row.id=="fuse2" and night.act>1 then return true end
		if row.id=="nudge_fuse1" and night.plain and night.plain.tray then return true end
		if night.plain and night.plain.recover and (row.id=="fuse2" or row.id:sub(1,6)=="nudge_") then return true end
		if row.task and row.task~=Voice.task(night) then return true end
		if row.id=="caged" then
			if night.act~=4 or not night.cage or night.cage.phase~="Held" then return true end
			local task=Voice.task(night)
			if task~="vane" and task~="fan" then return true end
		end
		local act=row.keep==math.huge and Voice.Until[row.id]
		if act and (act<night.act or act==6 and lift and lift.started) then return true end
	end
	if row.id=="nudge_digits" or row.ids[1]=="plain_set" then
		-- Once they have all three, the fourth is on the handset even with Security dark.
		local dial=night and night.handset and night.dial
		if dial and dial.heard and dial.heard:match("^%d%d%d%-$") then return true end
		return grid and grid.primary=="L08"
	end
	return false
end
local function speech(self,dt)
	local call,clock=self.now,self.clock
	-- His own proximity is the warning. Silencing his throat here delays the
	-- bed count until the next act and drops the numbers at the lift entirely.
	local mouth=call or self.queue[1]
	local hisTurn=mouth and mouth.throat and not mouth.body and (mouth.own or mouth.close)
	local hall=call and call.body and self.ctx.moment=="RollCall" and not self.ctx.soundWarning
	if self.ctx.holdSpeech and not hall and not hisTurn then
		if not call then return end
		if call.stage=="Open" then
			drop(self)
			table.insert(self.queue,1,call)
			return
		elseif call.stage=="Talk" then
			-- No later than the sentence, whatever has come up. A tape on a body is a trick of its own.
			if call.body then finish(self,true) return end
			if not call.stopAt then call.stopAt,call.words=sentenceEnd(call) end
		end
	end
	if not call then
		-- She is in the middle of a word.
		if self.air and self.air.word then return end
		local wall=self.wall
		local held=self.ctx.localBreath or self.ctx.me and self.ctx.me.breath
		local quiet=held or #self.queue>0 and unsafe(self)
		-- Nobody talks over the one thing they are trying to hear.
		local listening=self.air~=nil and self.air.clear
		local floor=floored(self)
		for i,row in self.queue do
			if clock<row.at or self.ctx.holdSpeech and row~=mouth then continue end
			-- He waits, and it is not held against him. Only what is at the door does not.
			if floor and row.id~="loud" then
				-- A number is worth nothing late, and somebody might write it down.
				if not row.number and not row.soft then row.upto=max(row.upto,clock+.5) end
				continue
			end
			local late=row.number or row.soft
			local free=row.throat and not late or row.force
			local expired=clock>row.upto
			-- While they get clear of the gate somebody may finish the vane.
			-- Allow one more window for the fan, never for the old Cafeteria call.
			if expired and row.id=="caged" and clock<=row.upto+row.keep then
				expired=not (quiet or listening or Voice.task(self.ctx.state.night)=="fan")
			end
			if powered(self,row) or expired and not free then
				table.remove(self.queue,i)
				local line=Voice.Lines[row.id]
				if line and line.patient then self.said[row.id]=nil end
				return
			end
			if (quiet or listening) and not free and not late then continue end
			local calm=Voice.Lines[row.id]
			if calm and calm.calm and not free and clock<row.at+CALM and crowded(self) then continue end
			-- A line whose recording is still on its way is waited for. Words on the glass that
			-- nobody says are worse than words that come late.
			-- Whoever asked hears the radio open at once, and the wait is there.
			if not row.throat and not row.shout and row.id~="ask" and not source(self,row) and row.tapes and not arrived(row.tapes) and hopeful(self,row)
				and not (self.spare>0 and table.find(RIDE,row.ids[1])) then
				local since=row.waits or clock
				row.waits=since
				if clock-since<WAITS then row.upto=max(row.upto,clock+.5) return end
			end
			if wall and wall.word then
				-- What is on the wall is let finish, by anybody who can wait that long.
				if not row.force and not row.throat and row.upto-clock>wall.length-(clock-wall.began)+.5 then return end
				-- And by everybody else as far as the sentence, but for what cannot wait.
				if not row.shout and not row.throat and row.id~="loud" and row.id~="charge" and row.id~="ask" then
					wall.yield=true
					row.upto=max(row.upto,clock+.5)
					return
				end
				hushWall(self,true)
			end
			hushLow(self)
			table.remove(self.queue,i)
			local night=self.ctx.state.night
			if night and row.id=="caged" then
				local id=if Voice.task(night)=="fan" then "ans_fan" else "caged"
				if row.ids[1]~=id then row=utterance(self,row.id,{id},{keep=row.keep}) end
			end
			if night and (row.id=="act5" or row.id=="nudge_band") and not row.resume and not row.part
				and (night.lit=="L07" or not night.stir or night.stir.phase~="Asleep") then
				-- Asked as it is said: it may have waited on the radio while the lights changed. With
				-- the lamps on in there the next thing he says is that, and where it is.
				row=utterance(self,row.id,if row.id=="nudge_band" then {"ans_band"} elseif night.lit=="L07" then {"act5_early"}
					else {"act5_early","ans_band"},{keep=row.keep})
			end
			begin(self,row)
			return
		end
		return
	end
	call.age+=dt
	if call.stage=="Open" then
		-- The lock can come off during the radio click, after the queue check.
		if call.id=="ask" and call.task=="key" and call.ids[1]=="room_l02" and powered(self,call) then
			self.now,self.speaking=nil,false
			return
		end
		-- Static covers a slow recording. Past that the caption goes alone. The first thing that
		-- is said to anybody is worth a few seconds more, once.
		local patience=if call.shout then .2 elseif call.close or call.number then .4 elseif call.tapes and not call.waits and hopeful(self,call) then 6 else 1.5
		local coming=not source(self,call) and (call.tapes~=nil or call.speech~=nil and call.speech.state=="Loading")
		if coming and call.tapes and self.spare>0 and table.find(RIDE,call.ids[1]) then
			self.spare-=dt
			return
		end
		if call.age<call.opens or coming and call.age<call.opens+patience then return end
		-- It was there when he pressed the key. Then it is a click and nothing.
		if Voice.Taped[call.ids[1] or ""] and not source(self,call) then call.keep=0 finish(self,true) return end
		talk(self,call)
	elseif call.stage=="Talk" then
		if not call.throat and not call.force and not call.shout then
			local me=self.ctx.me
			if me and me.life~="Up" and self.ctx.state.phase=="Active" then finish(self,true) return end
			if dire(self) then
				if not call.stopAt then call.stopAt,call.words=sentenceEnd(call) end
			elseif not self.ctx.holdSpeech then call.stopAt,call.words=nil,nil end
		elseif not self.ctx.holdSpeech then call.stopAt,call.words=nil,nil end
		if call.stopAt and call.age>=call.stopAt and call.stopAt<call.length-.05 then
			if call.words and self.showing then self.showing.whole=#call.words end
			finish(self,true)
			return
		end
		local due=call.plan and call.plan[call.next]
		if due and call.age>=due.at then
			hush(call)
			call.next+=1
			start(call,due.row,call.bus,due.offset)
			if call.body then
				write(self,wording(due.row.id),nil,span(due.row)/call.speed,{throat=true,linger=.45})
			end
		end
		if call.age>=call.length then finish(self) end
	elseif call.age>=.2 then
		self.now=nil
		self.speaking=false
	end
end

-- The Climb ------------------------------------------------------------------------
-- One pair of lungs, no queue, and nothing said late. What is due next is kept here for
-- as long as it takes the noise it is about to be over, and a thing that matters more
-- takes its place.
local STALE=.3
-- What is left of a sentence that is nobody's to cut short.
local LAST=.35
local function above(self)
	local night=nightOf(self.ctx)
	local row=night and night.climb
	return if type(row)=="table" and row.on~=false then row else nil
end
local function shout(self,id,after,wait)
	local row=Voice.Lines[id]
	local try=triesOf(self.ctx)
	if self.said[id] or row.first and try>0 and not another(id) then return false end
	-- There is only the one of these, and it is not what they heard the last time.
	if Voice.Taped[id] and (not has(self,id) or self.shouted[id]==try-1) then return false end
	local old=self.pending
	if old and Voice.Lines[old.id].shout>row.shout then return false end
	self.pending={id=id,at=self.clock+(after or 0),wait=wait}
	return true
end
local BROKE={ClimbBrakeL="climb_left",ClimbBrakeR="climb_right",ClimbBreaker="climb_breaker",ClimbHatch="climb_hatch"}
local BRAKE={ClimbBrakeL=true,ClimbBrakeR=true}
-- True, and no help with whatever it is about to do next.
local AFTER={climb_cable=true,climb_cable_b=true,climb_bang=true,climb_roof=true}
-- Whatever he says to them and not at them.
local function aside(call) return call~=nil and call.shout==true and Voice.Lines[call.id].shout==0 end

-- The lift has gone, and there is somebody in it.
local function lament(self)
	local aboard=0
	for _,p in self.ctx.state.crew do if p.connected and p.life=="Up" then aboard+=1 end end
	if aboard==0 then return end
	-- They were a few turns of a crank from the top of it.
	if self.nearly and shout(self,"climb_lost4") then return end
	local try=triesOf(self.ctx)
	for i=0,2 do if shout(self,"climb_lost"..({1,3,2})[(try+i)%3+1]) then return end end
end
-- What lost it, for whoever has to get them on to their feet.
local function blame(self)
	local receipt=self.ctx.state.receipt
	local cause=receipt and receipt.cause
	local fell=self.climb=="Fall"
	local stage=if fell then self.fellFrom else self.climb
	self.lostTo={stage=stage,fell=fell,creaks=stage=="Roof" and (cause=="ClimbHatch" or fell and BRAKE[self.snapped or ""]==true)}
end
-- And they are back up. By which try it is and what lost it, and every one of them once.
local function hearten(self)
	local try,lost=triesOf(self.ctx),self.lostTo or {}
	if try<1 then return end
	local fit={
		-- Nobody was left to answer him, or the lift went down and he heard it stop.
		not lost.fell,lost.fell==true,try>=2,
		crew(self.ctx)>1 and (lost.stage=="Doors" or lost.stage=="Pull"),try>=3,
	}
	-- The fourth try is when he makes them a promise. After that it is not every time.
	local order=if try==1 then {2,1} elseif try==2 then {4,3,2,1} elseif try==3 then {5,4,3,2,1} elseif try%2==1 then {4,3,5,2,1} else {}
	for _,n in order do if fit[n] and shout(self,"climb_again"..n,0,1) then return end end
end
-- Three seconds of nothing but going up. He does not always say anything, and what he does
-- say is about there being nothing to hear. So it is when the noise that they got away with
-- is over, and he is done just as the weight comes down on the roof. The long one is not
-- about that, and has only just time.
local function creaky(self) return self.lostTo~=nil and self.lostTo.creaks==true and triesOf(self.ctx)>0 and not self.said.climb_again6 and has(self,"climb_again6") end
local function weighing(self)
	local night=nightOf(self.ctx)
	local row=night and night.climb
	return type(row)=="table" and (row.whole or 0)>4 and not self.said.win
end
local function hushed(self) return if self.rose=="Halt" then 1.5 elseif weighing(self) then .25 elseif creaky(self) then .3 else .75 end
local function lull(self)
	if self.rose=="Halt" then shout(self,"climb_quiet2") return end
	if self.rose~="Doors" then return end
	-- He has a needle for what the lift carries. The lift gives him the time to read it out,
	-- once in a night, and it is one more than got in.
	if weighing(self) and shout(self,"win",0,1) then return end
	local try=triesOf(self.ctx)
	if creaky(self) and shout(self,"climb_again6") then return end
	if try%3==0 then shout(self,"climb_quiet"..(try//3%2+1)) end
end

-- How much of it he has still to say.
local function remains(call)
	if not call or call.stage=="Close" then return 0 end
	if call.stage=="Talk" then return max(0,call.length-call.age) end
	local long=0
	for _,row in call.tapes or {} do long+=span(row) end
	return if long>0 then long else guess(call.text)
end
local TALLY
for _,row in Voice.Mimics do if row.id=="count" then TALLY=row end end
local function enter(self,stage,late)
	if stage==self.climb then return end
	if not self.climb then
		-- Whatever he was in the middle of, and whatever was in the middle of being him.
		self:stop()
		self.lieAt=nil
		self.mended,self.banged=0,false
		-- Which of the four that is can be known by now, and it is wanted in a quarter of a minute.
		if not self.said.win then self:prepare("win") end
	end
	local from=self.climb
	self.climb,self.climbAt=stage,self.clock
	self.lullAt,self.agape=nil,nil
	if late and (stage=="Halt" or stage=="Doors" or stage=="Roof") then
		self.pending=nil
		if stage=="Halt" then self.released=nil end
		return
	end
	if stage=="Doors" then
		-- He may not have finished getting them up. Then it waits, and it is said if it is
		-- still so.
		if self.cheerAt or aside(self.now) or self.pending and Voice.Lines[self.pending.id].shout==0 then self.agape=true
		else shout(self,"climb_doors",.5) end
	elseif stage=="Rise" then
		self.rose=if from=="Jam" then "Halt" else from
		self.lullAt=self.clock+hushed(self)
	elseif stage=="Roof" then
		self.broken={}
		shout(self,"climb_roof",.7)
	elseif stage=="Halt" then
		self.released=nil
		shout(self,"climb_run",.4)
	elseif stage=="Fall" or stage=="Jolt" then
		self.nearly=self.dived~=nil and (self.best or 0)>=.5
		self.pending,self.dived,self.ripped,self.best=nil,nil,nil,nil
		if self.now and not self.now.falling then drop(self) end
		-- Another go, if nobody has started the night's clock again for it.
		for id in self.said do
			local row=Voice.Lines[id]
			if row and row.shout and (row.again or another(id)) then self.said[id]=nil end
		end
		if stage=="Fall" then self.fellFrom,self.lamentAt=from,from and self.clock+.1 or nil
		-- Not under the slam that they come back to.
		else
			self.cheerAt=self.clock+.4
			-- He has been round all of them, and this is what it comes to. It is over where he
			-- begins to scream.
			if not late and triesOf(self.ctx)==0 and not self.repeats.count and has(self,TALLY.take) then borrow(self,TALLY,.02) end
		end
	elseif stage=="Dawn" then
		self.topped=true
		-- Long enough for them to have noticed how quiet it is. He has nearly always still been
		-- shouting when the gate went, and he is let finish that first.
		shout(self,"climb_top",max(2.6,remains(self.now)+1.4))
	end
end
local function report(self,kind,detail)
	if kind=="ClimbStage" then enter(self,detail) return end
	local due=self.pending
	if due then
		local fixed=kind=="ClimbMend" and BROKE[tostring(detail):match("^%S+")]
		if due.id==fixed or kind=="ClimbBang" and due.id=="climb_bang"
			or kind=="ClimbThrown" and due.id=="climb_wrist" then self.pending=nil end
	end
	if not self.climb then return end
	-- Something is about to come at them, and they have to hear it do it. He is not to be
	-- in the way of that, whatever he was telling them.
	if kind=="ClimbWarn" or kind=="ClimbBreak" then
		if aside(self.now) and not self.now.falling and self.now.stage~="Close" then finish(self,true) end
		if due and Voice.Lines[due.id].shout==0 then self.pending=nil end
		-- What he makes of the last one is under the next one.
		if kind=="ClimbWarn" and self.now and self.now.shout and AFTER[self.now.id] then self.underUntil=self.clock+1.4 end
	elseif kind=="ClimbArm" and aside(self.now) then self.underUntil=self.clock+1.1 end
	if kind=="ClimbBreak" then
		if self.broken then table.insert(self.broken,detail) end
		if BROKE[detail] then shout(self,BROKE[detail],.35) end
	elseif kind=="ClimbMend" then
		local at=self.broken and table.find(self.broken,tostring(detail):match("^%S+"))
		if at then table.remove(self.broken,at) end
		-- With two behind them there is time for a better idea.
		self.mended+=1
		if self.mended>=2 and not self.banged then shout(self,"climb_bang",.3) end
	elseif kind=="ClimbBang" then self.banged=true
	elseif kind=="ClimbSnap" then
		local left=tonumber(detail) or 0
		-- It is the one that has been waiting longest that goes. The hatch costs no cable.
		for _,name in self.broken or {} do if name~="ClimbHatch" then self.snapped=name break end end
		if left>0 and not (left==1 and shout(self,"climb_cable_b",.9)) then shout(self,"climb_cable",.9) end
	elseif kind=="ClimbRelease" then self.released=true
	elseif kind=="ClimbBurst" then
		-- It also comes in by the front, if they sit there. Then there is nowhere to get back to.
		if self.released then shout(self,"climb_back",.9) end
	elseif kind=="ClimbClamber" then
		if tostring(detail)=="2" and not self.ripped then shout(self,"climb_wrist",.3) end
	elseif kind=="ClimbBand" then self.ripped=true
	elseif kind=="ClimbDive" then
		self.dived=self.clock
		shout(self,"climb_crank",.9)
	elseif kind=="ClimbTop" then enter(self,"Dawn") end
end
-- Up by the strength of their arms. He has the needle in front of him, and a camera at the
-- top. As soon as it has stopped falling he says what it says, and that is once: it is a
-- quarter of a minute from the bottom to the top, and he is not to talk all the way through
-- it. The last stretch is kept clear for somebody else, until he can see them.
local APART,CLEAR=5,6
local function pulling(self,height)
	local clock=self.clock
	if not self.best then
		if height<.4 then self.best,self.low0,self.lowAt=height,height,clock end
		return
	end
	self.best=max(self.best,height)
	if height<self.low0 then self.low0,self.lowAt=height,clock end
	if self.now or clock-self.closedAt<APART or height>=.66 then return end
	if height>=.5 then
		-- They are quicker than he is.
		if (.82-height)*(clock-self.lowAt)<CLEAR*(height-self.low0) then return end
		if not shout(self,"climb_half") and not self.said.climb_half and height>=.58 then shout(self,"climb_near") end
	-- It went down after the band. There is only so far down that it can have gone. Nobody can
	-- turn any faster than it goes. What loses it is a hand that is not there.
	elseif clock-self.dived>6 and (self.best-height>=.05 or clock-self.dived>12) then shout(self,"climb_crank_c") end
end
local function shouting(self)
	local ctx,clock,stage=self.ctx,self.clock,self.climb
	if self.lamentAt and clock>=self.lamentAt then
		self.lamentAt=nil
		if stage=="Fall" then lament(self) end
	end
	if self.cheerAt and clock>=self.cheerAt then
		-- He is still shouting down after them.
		if stage~="Jolt" and stage~="Doors" or clock-self.cheerAt>1 then self.cheerAt=nil
		elseif not self.now then self.cheerAt=nil hearten(self) end
	end
	if self.lullAt and clock>=self.lullAt then self.lullAt=nil lull(self) end
	local handles=stage=="Doors" and ctx.world:FindFirstChild("Handles")
	if self.agape and not self.cheerAt and not self.now and not self.pending then
		self.agape=nil
		for _,name in {"ClimbLeafL","ClimbLeafR"} do
			local leaf=handles and handles:FindFirstChild(name)
			if clock-self.climbAt<4.5 and leaf and (leaf:GetAttribute("At") or 1)<.6 then shout(self,"climb_doors") end
		end
	end
	if stage=="Doors" and clock-self.climbAt>5 and crew(ctx)>1 then
		local starter=handles and handles:FindFirstChild("ClimbStarter")
		if (starter and starter:GetAttribute("At") or 0)<.15 then shout(self,"climb_motor") end
	elseif stage=="Pull" then
		local scenery=ctx.world:FindFirstChild("Scenery")
		local model=scenery and scenery:FindFirstChild("Climb")
		local height=model and model:GetAttribute("Height") or 0
		if self.dived then pulling(self,height) end
		-- On his board, and then through the gate.
		if self.dived and height>=.82 then shout(self,"climb_see") end
	end
	local due=self.pending
	if not due or clock<due.at then return end
	local now=self.now
	local rank=Voice.Lines[due.id].shout
	if not now then
		if rank<=3 and stage=="Pull" then
			-- There is somebody out there with hardly any voice, and it is only the once.
			if self.low or self.leaning and clock-self.leaning<.12 then return end
		end
		hushLow(self)
		self.pending=nil
		local ids=self:parts(due.id)
		if ids[1]~=due.id and not has(self,ids[1]) and whose[due.id] then ids={due.id} end
		self.said[due.id],self.shouted[ids[1]]=true,triesOf(ctx)
		self.times[due.id]=(self.times[due.id] or 0)+1
		local call=utterance(self,due.id,ids,{})
		call.shout,call.falling=true,due.id:match("^climb_lost")~=nil
		begin(self,call)
	elseif now.stage=="Close" then
		-- He is only letting go of the key.
		return
	elseif not now.shout or Voice.Lines[now.id].shout<rank then
		if aside(now) and now.stage=="Talk" and now.length-now.age<LAST then return end
		finish(self,true)
		due.at=clock
	elseif clock-due.at>(due.wait or STALE) then self.pending=nil end
end
-- The needle over the gate has gone round to the bottom, and nobody is in there to have
-- sent it. After whatever he was saying, and after this nobody says anything.
function Voice:last()
	if not self.topped or self.said.climb_down or not has(self,"climb_down") then return false end
	self.said.climb_down=true
	-- A returning listener can join after Medical and never request the bed reel.
	self:prepare({"count1"})
	self:prepare({"tape_marsh5"})
	self:prepare({"n5"})
	local call=utterance(self,"climb_down",{"climb_down"},{delay=max(.5,remains(self.now)+1.2),keep=30,force=true})
	table.insert(self.queue,call)
	return true
end
-- For whoever has the page that comes after it. True for as long as he has not finished,
-- nor whoever is down there, and for a moment of nothing after that.
function Voice:closing()
	if self.now and (self.now.id=="climb_down" or self.now.tail) then return true end
	for _,row in self.queue do if row.id=="climb_down" or row.tail then return true end end
	return self.clock<(self.openUntil or 0)
end

-- Its turn ------------------------------------------------------------------------
-- It learns to talk from the set in Security. Nothing says anything in anybody's
-- voice before that, and until it has heard the number read it has nothing to say.
local function mouthy(self)
	local night=nightOf(self.ctx)
	return night~=nil and (night.act>3 or night.act==3 and night.facts~=nil and night.facts.digits==true)
end
-- away is for somebody who is too far off for any of it. It has been said all the same.
function borrow(self,row,delay,from,away)
	self.repeats[row.id]=(self.repeats[row.id] or 0)+1
	self.nextMimic=self.clock+(delay or 0)+Voice.Rest+self.random:NextNumber(0,25)
	if away then self.heard[row.id]=true return end
	table.insert(self.queue,1,utterance(self,row.id,{row.take},{delay=delay,throat=true,from=from,speed=row.speed,close=row.close,own=row.own}))
end
-- One number, from its mouth, as near as it can get to the way she says it.
-- Late, it is worth nothing.
local function count(self,digit,from)
	table.insert(self.queue,1,utterance(self,"n"..digit,{"n"..digit},{keep=1.6,throat=true,from=from,number=true,own=nightOf(self.ctx).act==5}))
	self.nextMimic=max(self.nextMimic,self.clock+20)
end
-- In the lift it is his own, and it is them. One at the ear of each, and very quietly. He
-- cannot be put off by it, and there is no saying it later either.
local function tally(self,digit,from)
	local id="count"..digit
	if not Voice.Pieces[id] or not has(self,id) then return end
	table.insert(self.queue,1,utterance(self,id,{id},{keep=1.2,throat=true,own=true,soft=true,from=from,speed=.94}))
end
-- Whether it could say that now. mode is what it is doing, and near is how far it is from
-- the nearest of them.
-- at is where it would say it.
local function put(self,row,at)
	for _,kept in self.kept do
		if kept.id==row.id then
			if self.clock-kept.at<Voice.Stale or not at or not kept.pos or (kept.pos-at).Magnitude<Voice.Apart then return false end
			local rooms=self.ctx.world:FindFirstChild("Rooms")
			local area=rooms and kept.room and rooms:FindFirstChild(kept.room)
			if area and area.CFrame and area.Size then
				local localAt=area.CFrame:PointToObjectSpace(at)
				if math.abs(localAt.X)<=area.Size.X/2 and math.abs(localAt.Z)<=area.Size.Z/2 then return false end
			end
			return true
		end
	end
	return false
end
local function fits(self,row,mode,near,at)
	if row.cue or row.heard and not self.heard[row.heard] or row.also and not self.heard[row.also]
		or Voice.Taped[row.take] and not has(self,row.take) then return false end
	-- They have had the time to put it away, and it is not the wall that it came out of.
	if row.learnt and not put(self,row,at) then return false end
	if row.once and self.repeats[row.id] then return false end
	local night=nightOf(self.ctx)
	return (not row.act or night~=nil and night.act>=row.act) and (not row.mode or row.mode==mode) and (not row.within or near~=nil and near<row.within)
end
-- The one it has used least, and only words it has had the chance to hear.
function Voice:repertoire(mode,near)
	local best,least
	local at=self.ctx.threat and self.ctx.threat.position
	for _,row in Voice.Mimics do
		if not fits(self,row,mode,near,at) then continue end
		local used=(self.repeats[row.id] or 0)+self.random:NextNumber(0,.6)
		if not least or used<least then best,least=row,used end
	end
	return best
end
local function closest(self,at)
	local best=math.huge
	local function ask(body)
		local root=body and body:FindFirstChild("HumanoidRootPart")
		if root then best=min(best,(root.Position-at).Magnitude) end
	end
	ask(self.ctx.player.Character)
	local players=game:GetService("Players")
	for _,p in if players.GetPlayerByUserId then self.ctx.state.crew else {} do
		local player=p.connected and p.life=="Up" and p.userId and players:GetPlayerByUserId(p.userId)
		if player then ask(player.Character) end
	end
	return best
end
-- The server says when, and names one of the four things it had to say before anybody
-- turned a light on. Every other time it is something it got off a wall instead: the one
-- it has used least, what a friend would say before the rest, and the newest first. There
-- are no dice in it, so whoever has been here as long comes to the same one.
local function learnt(self,row,at)
	local threat=self.ctx.threat
	local mode,near=threat and threat.mode,closest(self,at)
	self.words+=1
	-- The server does not know what has got through to them. Until Dispatch has found out,
	-- it does not do Dispatch.
	if not fits(self,row,mode,near,at) then
		for _,other in Voice.Mimics do if not other.learnt and fits(self,other,mode,near,at) then row=other break end end
	end
	if not fits(self,row,mode,near,at) then return nil end
	if self.words%2==0 then return row end
	local best,least
	for i=#self.kept,1,-1 do
		for _,other in Voice.Mimics do
			if other.id~=self.kept[i].id or not fits(self,other,mode,near,at) then continue end
			local used=(self.repeats[other.id] or 0)*2+(if other.small then 0 else 1)
			if not least or used<least then best,least=other,used end
		end
	end
	return best or row
end
-- Past this nobody could say what it was.
local FAR=66
local function beyond(at)
	local camera=workspace.CurrentCamera
	return camera~=nil and (camera.CFrame.Position-at).Magnitude>FAR
end
local function still(ctx)
	local avatar=ctx.player.Character
	local root=avatar and avatar:FindFirstChild("HumanoidRootPart")
	return not root or (root.AssemblyLinearVelocity*FLAT).Magnitude<9
end
-- What he said on the lever he has still to say, if there was somebody else talking then.
local function clearChatter(self,all)
	for i=#self.queue,1,-1 do
		local row=self.queue[i]
		if row.keep~=math.huge and (all or row.id~="charge") then table.remove(self.queue,i) end
	end
end
local function mimic(self)
	local ctx,clock=self.ctx,self.clock
	local threat=ctx.threat
	if self.lieAt then
		if clock<self.lieAt then return end
		self.lieAt=nil
		-- They have not been told that it would do that, so it does not.
		if not self.warned then return end
		clearChatter(self)
		borrow(self,self.lieWord or self:lie())
		return
	end
	if ctx.state.night and ctx.state.night.openAt then return end
	local mode=threat and mouthy(self) and threat.mode
	local mood=if mode=="Siege" then "Siege" elseif mode=="Lurk" and still(ctx) then "Lurk" else nil
	if mood~=self.mood or not mood then
		self.mood,self.moodAt=mood,clock+self.random:NextNumber(if mood=="Lurk" then 3.5 else 5,if mood=="Lurk" then 7 else 11)
		return
	end
	if clock<self.moodAt or clock<self.nextMimic or self.now then return end
	-- Within a yard of you it has no need of words. Past the next room they are lost.
	if threat.distance<6 or threat.distance>58 or ctx.me.life~="Up" or ctx.state.lift and ctx.state.lift.dark then return end
	if ctx.dread and ctx.dread.hush then ctx.dread:hush(2.4) end
	borrow(self,self:repertoire(mode,threat.distance),1.3)
end

-- What Dispatch can see ---------------------------------------------------------------
-- What this act is waiting for. The server's word for it, which knows when a thing
-- has to be done twice, or else the first of them that is not written down.
function Voice.task(night)
	if not night then return nil end
	if type(night.task)=="string" then return night.task end
	local facts=night.facts or {}
	for _,name in ACTS[night.act] or {} do if not facts[name] then return name end end
	return nil
end
local function look(self,late)
	local ctx,w=self.ctx,self.view
	local s=ctx.state
	local night=s.night
	w.now,w.finished=ctx.now(),self.finished
	w.held=night and night.cage and night.cage.phase=="Held"
	w.act,w.facts=if night then night.act else 0,night and night.facts or {}
	-- When each thing was done. Whoever has only just come in was not here for it.
	for name in w.facts do if not self.doneAt[name] then self.doneAt[name]=if late then -math.huge else self.clock end end
	w.plained=self.plained
	-- Only while there is still enough of them left to talk about.
	local pumps=night and night.pumps
	w.pumps=pumps~=nil and pumps.on==true and w.now-(pumps.at or 0)<2.5
	w.plain,w.task=night and night.plain,Voice.task(night)
	w.surge=s.grid and s.grid.respiteUntil or 0
	w.charge=s.lift and s.lift.charge or 0
	w.untold=self.untold
	if not self.openAt and not ctx.intro and (not ctx.veil or ctx.veil.alpha<.15) then self.openAt=self.clock end
	w.open=self.openAt~=nil
	return w
end
-- A room is one recording and a number is four. Nil if nobody has said which.
local function filled(self,list,plain)
	-- There is no recording of "try the drawer in". The room comes after what he says about
	-- drawers, or by itself if he has only just said that.
	if plain.search and self.clock-(self.remindedAt or -math.huge)>45 then list={"nudge_fuse1","{room}"}
	elseif plain.search or plain.passage then list={"{room}"} end
	local out={}
	for _,id in list do
		if id=="{room}" then
			local name="room_"..(plain.room or ""):lower()
			if not whose[name] then return nil end
			table.insert(out,name)
		elseif id=="{code}" then
			if not plain.code then return nil end
			for digit in plain.code:gmatch("%d") do table.insert(out,"d"..digit) end
		else table.insert(out,id) end
	end
	return out
end
-- They have been getting nowhere, or have been sent back to this. No more riddles.
local function plainly(self,w)
	local plain=w.plain
	local fact=plain and not plain.asked and plain.fact
	local key=if fact and plain.search then "search" elseif fact and plain.recover then "recover"..fact..plain.room else fact
	if fact~=self.plainFact then self.plainFact,self.plainAt=fact,nil end
	if not fact or not w.open or self.plainSaid==key then return end
	local night=self.ctx.state.night
	self.plainAt=self.plainAt or self.clock+(if night.plainAt then night.plainAt-w.now elseif self.plainSaid then 5 else 9)
	if self.clock<self.plainAt or not Voice.Plain[fact] then return end
	self.plainSaid,self.plained[fact]=key,true
	self:say("plain",{takes=filled(self,Voice.Plain[fact],plain) or {Voice.Answers[fact]},keep=60})
end
-- The last two thirds share a recording, but each gets its own reminder.
local function remind(self,task,id)
	local key=id.."/"..task
	if not self.said[key] and self:say(id,{again=true,task=task}) then self.said[key],self.remindedAt=true,self.clock end
end
-- Nobody has got anywhere for a while. Once for each thing there is to do.
local function nudge(self,w)
	local since=self.clock-(self.lookedAt or self.clock)
	self.lookedAt=self.clock
	local night,me=self.ctx.state.night,self.ctx.me
	local mark=tostring(w.task).."/"..tostring(night and night.dial and night.dial.heard)
	if mark~=self.stallAt then self.stallAt,self.stall,self.nudging=mark,0,nil end
	local id=w.task and Voice.Nudges[w.task]
	if not id or self.said[id.."/"..w.task] or w.plain and not w.plain.asked or not w.open or not self.finished["act"..w.act] then return end
	-- With the glass in their hands they have not forgotten where it was.
	if me.life~="Up" or me.hide or w.task=="glass" and me.hand or unsafe(self) then return end
	local most=Voice.Patient[w.task] or Voice.Stall
	self.stall+=min(since,.5)*(if me.hold then 1/3 else 1)
	if self.stall>=most-20 and not self.nudging then self.nudging=true self:prepare(id) end
	if self.stall<most then return end
	self.nudging=nil
	remind(self,w.task,id)
end
-- He has still to say it, or he is in the middle of it.
local function waiting(self,id)
	if self.now and self.now.id==id then return true end
	for _,row in self.queue do if row.id==id then return true end end
	return false
end
local function listen(self,here)
	local w=look(self,here)
	local night=self.ctx.state.night
	if night and night.openAt and w.open then
		local id="act"..w.act
		-- He does not send them home before he has told them what they have in their hand.
		local owed=w.act==6 and (w.gone("band") or if here or self.said.band and not waiting(self,"band") then math.huge else -1)
		if not self.said[id] and not (owed and owed<0) then
			if w.act==5 and Takes.act5_early then self:prepare({"act5_early"}) end
			self:say(id,{delay=max(0,night.openAt-w.now,if owed then min(3,3-owed) else 0),keep=math.huge})
		end
		-- First what he has on his wrist, and then what is keeping him up.
		if w.act==5 and night.lit=="L07" and self.finished.act5 and not self.said.nestlit then
			self.nextLit=self.clock+90
			self:say("nestlit",{keep=40})
		end
		local hint=night.hint and Voice.Nudges[night.hint]
		if hint and not w.plain then remind(self,night.hint,hint) end
	end
	for _,beat in Voice.Beats do
		local id=beat.id
		if self.said[id] or beat.opens and night and night.openAt then continue end
		if not beat.when(w) then self.since[id]=nil continue end
		-- Walked in on a night already running. What is done is not news, but
		-- somebody still has to say what they are here for.
		if here and beat.opens~=w.act then self.said[id]=true continue end
		local since=self.since[id]
		if not since then
			since=self.clock
			self.since[id]=since
			self:prepare(id)
			if here then self.late=id end
		end
		if self.clock-since>=(if self.late==id then min(6,beat.after) else beat.after) then self:say(id) end
	end
	plainly(self,w)
	if not night or not night.openAt then nudge(self,w) end
	-- Whatever they might ask next.
	if w.task and w.task~=self.readied and crew(self.ctx)<=1 and not self.wanted[1] then
		self.readied=w.task
		self:prepare({Voice.Answers[w.task] or Voice.Answers.Unknown})
	end
end

-- What he would say if he were asked now, and the recordings it is made of.
function Voice:answer()
	local night=nightOf(self.ctx)
	local task=Voice.task(night)
	local plain=night and night.plain
	local ids
	-- The key is still the job until the lock comes off. Give the room only on Ask.
	if task=="key" and night.act==3 and plain and plain.fact=="key"
		and night.wash and night.wash.key and not night.wash.off then
		ids={"room_l02"}
	elseif task and plain and (plain.recover or plain.fact==task or plain.fact=="set" and task=="digits") and Voice.Plain[plain.fact] then
		ids=filled(self,Voice.Plain[plain.fact],plain)
	end
	-- A lid that spits and a switch that will not go are nothing that he can see from there, and
	-- what he has to say about the wheel would only send them back to it.
	if night and (night.cylinders and night.cylinders.open or night.knife and night.knife.on) then ids={Voice.Answers.Unknown} end
	ids=ids or {Voice.Answers[task or ""] or Voice.Answers.Unknown}
	return Voice.phrase(ids),ids
end
local function asked(self)
	if self.clock<self.nextReply then return end
	self.nextReply=self.clock+2.5
	if unsafe(self) then
		-- Nobody picks up. Something else might.
		self.rack:play("Key",self.radio,.8,1)
		self.rack:play("Static",self.radio,.7,.9,.05)
		self.rack:play("Static",self.radio,.5,.8,.4)
		local threat=self.ctx.threat
		if threat and mouthy(self) and not strike[threat.mode] and threat.distance>6 and self.clock>=self.nextMimic then borrow(self,self:repertoire(threat.mode,threat.distance),1.6) end
		return
	end
	-- He is already saying it.
	if self.speaking=="ask" then return end
	for i=#self.queue,1,-1 do
		local row=self.queue[i]
		-- A reminder of the lift is the call that opened the act, said again.
		if row.id=="ask" or row.id:sub(1,6)=="nudge_" or row.id=="act6" and row.task then table.remove(self.queue,i) end
	end
	local _,ids=self:answer()
	local night=nightOf(self.ctx)
	local pump=night and night.task=="key" and ids[1]=="room_l02"
	-- If the snapshot arrived with the cue, this very Ask may have earned
	-- the next answer. Recovery help doesn't require a previous call.
	if pump and night.plain.asked and not (self.view.plain and self.view.plain.fact=="key") then
		ids={Voice.Answers.Unknown}
	end
	self:say("ask",{takes=ids,keep=12,task=pump})
	table.insert(self.queue,1,table.remove(self.queue))
end

function Voice:cue(kind,pos,detail,epoch)
	local ctx=self.ctx
	local s,me=ctx.state,ctx.me
	if not s or not me or s.phase~="Active" or epoch and s.epoch and epoch<s.epoch then return end
	if kind:sub(1,5)=="Climb" then report(self,kind,detail)
	elseif self.climb and kind~="CrawlerGrip" then return
	elseif kind=="Ask" then
		if tostring(detail)==tostring(me.slot) and crew(ctx)<=1 then asked(self) end
	elseif kind=="Mimic" then
		-- The server says when and from where. It is never told to before it can.
		local night=s.night
		if not night or night.act<3 then return end
		local digit=type(detail)=="string" and detail:match("^%d$")
		if digit then (if night.act>=6 then tally else count)(self,digit,pos)
		else
			for _,row in Voice.Mimics do
				if row.id~=detail then continue end
				if row.once and self.repeats[row.id] then break end
				if not row.cue and pos then row=learnt(self,row,pos) end
				if not row then break end
				borrow(self,row,0,pos,pos~=nil and beyond(pos))
				break
			end
		end
	elseif kind=="SetFalter" then
		-- Once. After that they know what it means.
		if me.room=="L08" then self:say("loud",{force=not self.said.loud}) end
	elseif kind=="CageLit" or kind=="NestLit" then
		if kind=="NestLit" and s.night and s.night.openAt and not self.finished.act5 then return end
		-- It will happen again for as long as the lamps are on. It is not said each time.
		if self.clock>=(self.nextLit or 0) then
			self.nextLit=self.clock+90
			self:say(if kind=="CageLit" then "cagelit" else "nestlit",{again=true})
		end
	elseif kind=="CageOut" then
		if detail==nil or detail=="" then self:say("cageout",{again=true,delay=3}) end
	elseif kind=="SetCut" or kind=="SetDark" then
		-- The state is a moment behind.
		self:broadcast(nil)
		self.cutAt=self.clock
	elseif kind=="FinaleDark" then
		-- Long enough in the dark to be wondering, and too long for one breath.
		clearChatter(self)
		local full=ctx.rules and ctx.rules.Launch or 20
		local left=full-(s.lift and s.lift.charge or full-6)
		local at,index=tostring(detail):match("^([%d.]+)/(%d)$")
		self.lieFrom=pos
		self.lieWord=Voice.Lies[tonumber(index)]
		local night=nightOf(ctx)
		local early=(tonumber(night and night.code) or 0)%3
		self.lieAt=self.clock+(if at then tonumber(at)-ctx.now() else max(1.6,left-Voice.Left-early))
		self:prepare("lie")
	elseif kind=="LiftReset" then
		self.lieAt,self.warned,self.said.charge,self.since.charge=nil,nil,nil,nil
	elseif kind=="CrawlerGrip" and tostring(detail)==tostring(me.slot) then
		self.lieAt=nil
		clearChatter(self,true)
		if self.now and self.now.stage=="Talk" then finish(self,true) end
	end
end

-- The next few recordings, and one request of the platform for whatever has none.
local AHEAD=3
local function ahead(self)
	if Line and not Line.free or self.clock<self.nextAhead then return end
	self.nextAhead=self.clock+.5
	local night=nightOf(self.ctx)
	local act=clamp(night and night.act or 1,1,#Voice.Reel)
	local fetched=0
	for a=act,#Voice.Reel do
		for _,id in Voice.Reel[a] do
			-- Which of these it will be is not known before it is time.
			if a==6 and act<6 and (id=="lie" or id=="win") then continue end
			-- Most nights never get there, and what is wanted first comes first.
			if act<4 and Voice.Lines[id] and Voice.Lines[id].shout then continue end
			local ids=self:parts(id)
			local known=true
			for _,name in ids do known=known and Takes[name]~=nil end
			if known and a>act+1 then continue end
			for _,name in ids do
				if known and self.tapes[name]==nil then tape(self,name) fetched+=1 end
			end
			if fetched>=AHEAD then return end
			-- Nothing to do here for a recording that has come. One that never does is read out.
			if not self.wanted[1] and self:prepare(id) then return end
		end
	end
end

-- The set in Security ------------------------------------------------------------------
-- What the set in the world is doing now, or nil when there is nothing on it.
--   digits  the four, "4718" or {4,7,1,8}. Anything else in a place is static
--   volume  0 to 1. tune 0 to 1, where 1 is dead on the mark
--   sag     the lamps are going and she is under it
--   at      attempt time her first word went out. from, a point in the world
-- Ask as often as you like. Nothing restarts unless `at` has changed.
local SITE=V(-92,3.2,105.5)
local function silence(self,cut)
	local air=self.air
	local word=air and air.word
	if not word then return end
	hush(word)
	air.done,air.word=word.row,nil
	if cut then snip(self) end
end
function Voice:broadcast(o)
	local air=self.air
	if not o then
		silence(self,true)
		self.air,self.inTune=nil,0
		return
	end
	if not air then
		air={volume=0,tune=0,at=0,digits={}}
		self.air=air
	end
	air.volume,air.tune,air.sag=clamp(o.volume or 0,0,1),clamp(o.tune or 0,0,1),o.sag~=nil and o.sag~=false
	if o.at and abs(o.at-air.at)>.05 then
		-- It has stopped and started. Where she was is not where she is.
		if abs(o.at-air.at)>.3 then silence(self,true) end
		air.at,air.done=o.at,nil
	end
	air.from=o.from or air.from
	local list=o.digits
	if list and list~=air.list then
		air.list=list
		table.clear(air.digits)
		for i=1,4 do
			local n=if type(list)=="string" then tonumber(list:sub(i,i)) else tonumber(list[i])
			air.digits[i]=n
			-- These four now, and never mind what is next on the reel.
			if n then
				local id="n"..n
				fetch(self,{ids={id},text=wording(id),who="Dee"},true)
			end
		end
	end
end
-- How far it carries. The same sum the server does.
function Voice.carry(volume) return if volume<.03 then 0 else 14+44*volume end

local function placed(self)
	local handles=self.ctx.world:FindFirstChild("Handles")
	local h=handles and handles:FindFirstChild("Radio")
	return self.air.from or h and h.Position or SITE
end
-- Is there a wall between here and there? The mixer has the rays for it.
local function walled(self,pos)
	local mix=self.ctx.audio and self.ctx.audio.mix
	if not mix or not mix.audibility then return false end
	local _,blocked=mix:audibility(pos,80)
	return blocked==true
end
local function hears(self,pos,range)
	if range<=0 then return false end
	local mix=self.ctx.audio and self.ctx.audio.mix
	if mix and mix.audibility then return (mix:audibility(pos,range)) end
	local camera=workspace.CurrentCamera
	return camera~=nil and (camera.CFrame.Position-pos).Magnitude<range
end
-- A note about the set, on the glass, when nobody is using it.
local function remark(self,text,length)
	local old=self.showing
	if old and old.note and old.text==text then old.upto=self.clock+length return end
	if self.now or self.air.word or old and self.clock<old.upto-.4 then return end
	self.shown+=1
	self.showing={at=self.clock-9,length=1,upto=self.clock+length,text=text,count=#text,lead=0,words=text,throat=true,note=true}
end
local function onAir(self,dt)
	local air=self.air
	if not air then return end
	if self.ctx.holdSpeech or self.low or floored(self) then
		silence(self,true)
		air.clear,self.inTune=false,0
		return
	end
	local t=(self.ctx.now()-air.at)%Voice.Log.length
	local row
	if air.volume>=.03 and not air.sag then
		for _,r in ipairs(Voice.Log) do if t>=r.at and t<r.till then row=r break end end
	end
	air.row=row
	if row~=air.done then air.done=nil end
	local tuned=air.tune>=Voice.Tuned
	-- Five times a second is often enough to ask about walls.
	if self.clock>=(air.askAt or 0) or air.volume~=air.asked then
		air.askAt,air.asked=self.clock+.2,air.volume
		local at=placed(self)
		air.near,air.beside=hears(self,at,Voice.carry(air.volume)),hears(self,at,16)
	end
	local near=air.near
	-- Whether a word of it could be made out from here.
	local clear=tuned and near and air.volume>=Voice.Loud and not air.sag
	air.clear=clear
	self.inTune=if clear then self.inTune+dt else 0
	local word=air.word
	if word then
		word.age+=dt
		-- She may run on into the gap. She does not run on into the next thing she says.
		if word.age>=word.length then silence(self) elseif not clear or row and row~=word.row then silence(self,true) end
		if air.word then return end
	end
	if not row or row==air.done then return end
	local late=t-row.at
	local digit=row.digit and air.digits[row.digit]
	if not clear then
		-- Somebody is there. That is all that can be said for it.
		if air.tune>.3 and near and self.clock>=self.nextMutter then
			self.nextMutter=self.clock+self.random:NextNumber(.13,.3)
			self.rack:play("Static",self.desk,.12+.3*air.tune,self.random:NextNumber(1.2,1.7))
		end
		local close=near and air.beside
		if close and tuned and air.volume<Voice.Loud then remark(self,"( too quiet )",.6)
		elseif close and not tuned and air.tune>.3 and air.volume>=Voice.Loud and not self.hinted then
			self.hinted=true
			remark(self,"( somebody talking, under the static )",3)
		end
		return
	end
	-- Whoever has the floor finishes. She is under it until then.
	if self.now and self.now.stage~="Close" then return end
	if row.digit then
		if not digit then
			-- It may be a packet behind. After that it is lost, and they can see it is.
			if late<.25 then return end
			self.rack:play("Static",self.desk,1,.8)
			self.rack:play("Static",self.desk,.8,.7,.3)
			air.done=row
			if late<.6 then remark(self,"( lost in the static )",1.2) end
			return
		end
		if late>.25 then air.done=row return end
		-- Nobody joins a number half way.
		late=0
	end
	local id=if row.digit then "n"..digit else row.id
	local call=air.ready
	if not call or call.id~=id then
		call={id=id,ids={id},text=wording(id),who="Dee",speed=1}
		air.ready=call
	end
	fetch(self,call,true)
	local mode=source(self,call)
	local length=if mode=="Tape" then span(call.tapes[1]) elseif mode=="Speech" then call.speech.it.TimeLength else min(guess(call.text),row.till-row.at)
	if length-late<.4 then air.done=row return end
	word={row=row,age=late,length=length,speed=1,mode=mode}
	hushWall(self,true)
	air.word,air.done=word,nil
	self.now=nil
	self.speaking=false
	if mode then start(word,if mode=="Tape" then call.tapes[1] else call.speech,(if mode=="Tape" then self.desk.take else self.desk.talk).talk,late)
	else self.rack:play("Static",self.desk,.9,.9) end
	write(self,rest(call.text,late,length),signed(self,"Dee"),length-late,{linger=.8})
end
local function tuning(self,s)
	local night=s.night
	local dial=night and night.dial
	if self.cutAt and self.clock-self.cutAt<1 then return end
	if type(dial)=="table" and dial.on~=false and (night.act==3 or dial.on==true) then
		self.dialled=true
		self:broadcast({digits=dial.digits or night.code,volume=dial.volume,tune=dial.tune,at=dial.at,sag=dial.sag,from=dial.position})
	elseif self.dialled then
		self.dialled=nil
		self:broadcast(nil)
	end
end

-- What is left on the walls ---------------------------------------------------------------
-- Every power board has a speaker in it, and it has kept the last thing that anybody said
-- into it. Which of them speaks, and when, the server says: night.fed is the act, the room
-- and the tape, "1L03hollis1 3L08marsh1". It is only played: the server makes no noise of
-- it, so nothing hears it but people.
--
-- The ones in Voice.Spine are in every night. They run on whatever is left in the board, with
-- the power or without it, and the lever does not end them. While one of them is speaking it
-- has the floor. Only somebody being hunted ends it, or somebody walking away from it, and
-- then it goes on, when that is over, from the beginning of the sentence, out of the board
-- that is nearest to whoever was listening. If there is somebody left in the room with it
-- they have the rest of it and whoever went has missed it.
--
-- The others are for a room that somebody has lit. It comes up with a crackle and says it once
-- in a night, from where it is, as loud as somebody standing there. The power is always sent
-- from another room, so it waits until there is somebody in this one, and whoever is not has
-- missed it. Whoever has the floor finishes first, and she is never spoken over while anybody
-- is listening to her.
--   WARM   from the crackle to the first word. StoryLine has the same
--   LATE   how long a recording may take to come, and SLOW is for one of the spine
--   HOLD   how long it goes on waiting for somebody else to have finished
--   LANDED how long the one at the lift lets them be when they are put down in it again
--   AGAIN  how long it is quiet before it goes on, and LOST is when it no longer does
local WARM,HOLD,LANDED,SLOW,AGAIN,LOST=.95,30,14,20,2,300
-- How far it is a voice, and how far it is anything.
local WORDY,REACH=38,48
-- For somebody in another room it comes through the building: no further off than this, and
-- a third as loud. With no power it is a little quieter and a little duller.
local THROUGH,FAINTLY,WORN=15,.34,.8
local function deck(self)
	local d=self.wallSet
	if not d then
		d=radio(self.group,self.ears,self.places,"Wall")
		d.mouth:SetDistanceAttenuation({[0]=1,[8]=1,[20]=.62,[34]=.28,[REACH]=0})
		self.wallSet=d
	end
	return d
end
local function silent(self)
	return not self.ctx.holdSpeech and self.now==nil and not self.low and not (self.air and (self.air.word or self.air.clear))
end
-- One of the spine is speaking, or would be if somebody stopped for breath, or has only just
-- finished.
function floored(self,counting)
	local wall=self.wall
	return wall~=nil and wall.spine==true and (wall.word~=nil or not counting and (wall.warm~=nil or wall.due==true)) or self.clock<(self.floorUntil or 0)
end
local function behind(self,wall)
	self.finished[wall.id]=self.clock
	if self.wall==wall then self.wall=nil end
end
-- Something wants the floor. It gets it when the sentence is over, not before. True then.
local function yields(self,wall,at,wanted)
	if not wanted then wall.stopAt=nil return false end
	-- They have their hand on the dial, and she is counting.
	if self.air and (self.air.word or self.air.clear) then wall.stopAt=at return true end
	wall.stopAt=wall.stopAt or lastWord(wall.id,at,wall.length)
	if at<wall.stopAt or wall.stopAt>=wall.length then return false end
	local row=wall.word and wall.word.shown
	if row and row==self.showing then
		local _,left=sentence(wall.id,wall.stopAt,wall.length)
		row.whole=#(row.text:sub(1,max(0,#row.text-#left)):gsub("%s+$",""))
	end
	return true
end
-- They stopped hearing it, at so many seconds of it.
local function broken(self,wall,at)
	local word=wall.word
	if word then
		hush(word)
		if self.showing==word.shown then snip(self) end
	end
	wall.word,wall.warm,wall.began,wall.due,wall.stopAt,wall.yield=nil,nil,nil,nil,nil,nil
	if at>=wall.length then behind(self,wall) return end
	if not wall.all and not wall.near and not hunted(self) then
		for _,p in self.ctx.state.crew do
			if p~=self.ctx.me and p.connected and p.life=="Up" and p.room==wall.room then behind(self,wall) return end
		end
	end
	wall.from,wall.text=sentence(wall.id,at,wall.length)
	wall.mine,wall.at,wall.askAt=true,self.clock+AGAIN,nil
end
function hushWall(self,cut)
	local wall=self.wall
	local word=wall and wall.word
	if not word then return end
	if wall.spine then broken(self,wall,wall.from+self.clock-wall.began) return end
	hush(word)
	wall.word=nil
	-- Somebody else has the floor, and it does not go back for what it had left.
	if cut then wall.over=true end
	if (cut or not wall.near) and self.showing==word.shown then snip(self) end
end
-- On top of the board in the middle of the room, where nothing is between it and anybody.
-- Every board is the same board. If there is not one, wherever the room is.
local function board(self,room)
	local world=self.ctx.world
	local scenery,rooms=world:FindFirstChild("Scenery"),world:FindFirstChild("Rooms")
	local model=scenery and scenery:FindFirstChild("Board"..room)
	local cap=model and model:FindFirstChild("K5")
	if cap then return if cap.CFrame then cap.CFrame*V(0,2.75,.66) else cap.Position end
	local area=rooms and rooms:FindFirstChild(room)
	return if area then area.Position else nil
end
local function eyes()
	local camera=workspace.CurrentCamera
	return if camera then camera.CFrame.Position else nil
end
local function nearest(self)
	local eye=eyes()
	local best,far
	for i=1,if eye then 9 else 0 do
		local at=board(self,"L0"..i)
		local d=at and (at-eye).Magnitude
		if d and (not far or d<far) then best,far=at,d end
	end
	return best
end
local function play(self,n)
	local fed=self.fed[n]
	local id=if fed.id then fed.id elseif fed.lost then nil else Voice.deal(nightOf(self.ctx).omens or 0,self.fed)[n]
	local spine=if fed.id then Voice.Spine[id] else nil
	if spine and self.finished[id] then return end
	local row=if id then tape(self,id) else nil
	-- In an old night another board can get Dee's cameras before Security.
	-- Let the screens have their own copy once, even on a quick crossing.
	local cameras=not fed.id and fed.room=="L08" and id=="tape_dee1"
		and self.cameraRoom~=nil and self.cameraRoom~=fed.room
	if not spine and not cameras and self.lastWall and self.lastWall[id] and self.clock-self.lastWall[id]<180 then return end
	local at=board(self,fed.room)
	if not row or not at then return end
	local wall={id=id,row=row,pos=at,room=fed.room,at=self.clock,upto=self.clock+HOLD,length=row.length or span(row)}
	if spine then
		wall.spine,wall.all,wall.from,wall.text=true,spine=="all",0,wording(id)
		-- They come one after the other, and there may be one that has not been heard out.
		if self.wall and self.wall.spine then table.insert(self.owed,wall) return end
	elseif self.wall and self.wall.spine and crew(self.ctx)>1 then
		-- A friend lighting another room cannot take away a sentence we still need.
		return
	end
	hushWall(self,true)
	deck(self).part.Position=at
	self.wall=wall
end
-- From when the lever goes over there is his breath to listen for, and nothing else.
local function leaving(s) return s.lift~=nil and (s.lift.started or (s.lift.charge or 0)>0) and true or false end
-- Which speakers have spoken tonight, in what order and in which act. The server writes it
-- down for anybody who comes back. A night from before there were names in it has the act and
-- the room, "3L08 3L02 4L05", and Voice.deal says what is on them. Without even that it is
-- what has been seen from here, by the same rule: a room has the power, and one of them is
-- in it.
local function wired(self,s,late)
	local night,grid=s.night,s.grid
	local room=grid and grid.primary
	if not night or not night.facts then return end
	local fed=self.fed
	-- The bay has what is left over from the start. That is not somebody sending it there,
	-- until it is the one room that they need it in.
	if night.act==6 or room~=(self.live or "L09") then self.given=true end
	self.live=room
	local had,known,named=#fed,false,night.fed==""
	for _,row in fed do known=known or row.room==room end
	if type(night.fed)=="string" then
		local n=0
		for act,name,id in night.fed:gmatch("(%d)(L%d%d)(%w*)") do
			n+=1
			if id~="" then named,id=true,"tape_"..id end
			-- The server may be a little newer than this is.
			fed[n]=fed[n] or {act=tonumber(act),room=name,id=if whose[id] then id else nil,lost=id~="" and not whose[id]}
		end
	elseif room and not known and self.given and night.facts.third3 and (room~="L09" or self.ctx.now()>=LANDED) and not leaving(s) then
		local there=false
		for _,p in s.crew do there=there or p.connected and p.life=="Up" and p.room==room end
		if there then table.insert(fed,{act=night.act,room=room}) end
	end
	if #fed>had then
		-- Whoever has just come in was not here for it.
		if late then for n=had+1,#fed do if fed[n].id then self.finished[fed[n].id]=-math.huge end end
		else for n=had+1,#fed do if fed[n].id or n==#fed then play(self,n) end end end
	elseif room and not named and not known and self.given and self.wiredFor~=room..night.act then
		-- Have it in before anybody opens the door.
		self.wiredFor=room..night.act
		local list=table.clone(fed)
		table.insert(list,{act=night.act,room=room})
		local id=Voice.deal(night.omens or 0,list)[#list]
		if id then tape(self,id) end
	end
end
local function crackle(self)
	local d,rack=deck(self),self.rack
	rack:play("Open",d,.9,.7)
	rack:play("Static",d,1,.6,.05)
	rack:play("Static",d,.6,.75,.45)
	rack:play("Static",d,.35,.62,.7)
end
-- It was said in this building tonight, whoever was there. Something may have been.
local function recorded(self,wall)
	if wall.kept then return end
	wall.kept=true
	self.lastWall=self.lastWall or {}
	self.lastWall[wall.id]=self.clock
	if wall.id=="tape_dee1" then self.cameraRoom=wall.room end
	self.heard[wall.id]=true
	table.insert(self.kept,{id=wall.id,pos=wall.pos,room=wall.room,at=self.clock})
end
local function onSpine(self,wall)
	local ctx,clock=self.ctx,self.clock
	local s,me=ctx.state,ctx.me
	if s.phase~="Active" or self.climb or not me or not self.openAt then wall.due=nil return end
	if clock>=(wall.askAt or 0) then
		wall.askAt=clock+.2
		local at=if wall.all or wall.mine then nearest(self) or wall.pos else wall.pos
		wall.away=wall.all and me.room~=wall.room
		local eye=eyes()
		if wall.away and eye and (at-eye).Magnitude>THROUGH then at=eye+(at-eye).Unit*THROUGH end
		if wall.pos~=at then
			if not wall.away then wall.pos=at end
			deck(self).part.Position=at
		end
		wall.near=wall.all or hears(self,at,WORDY)
		-- He is not sending anybody there. It is what was left in it.
		wall.worn=not s.grid or s.grid.primary~=wall.room or wall.mine
	end
	local word=wall.word
	if word then
		local at=wall.from+clock-wall.began
		if at>=wall.length then
			self.rack:play("Close",deck(self),.6,.8)
			hush(word)
			wall.word=nil
			behind(self,wall)
			-- Nothing else begins on the end of it.
			self.floorUntil=clock+1
		elseif not wall.near then broken(self,wall,at)
		elseif yields(self,wall,at,wall.yield or hunted(self) or not silent(self)) then broken(self,wall,wall.stopAt) end
		return
	end
	local since=clock-wall.at
	if not wall.mine and since>=WARM then recorded(self,wall) end
	if since>(if wall.mine then LOST elseif wall.row.it.IsReady then 120 else SLOW) then behind(self,wall) return end
	if not wall.mine then
		if wall.near then
			-- They have come in on it.
			if wall.passed then
				-- Finish the board's crackle before seeking into the words.
				if since<WARM then return end
				wall.from=since-WARM
				if wall.length-wall.from<.6 then behind(self,wall) return end
			end
		else
			-- Dispatch can still be speaking as the last one walks out.
			if wall.due and not wall.passed and crew(ctx)>1 then broken(self,wall,0) return end
			-- It goes on without them.
			wall.passed=true
			if since>WARM+wall.length then behind(self,wall) end
			return
		end
	end
	if since<0 or not wall.near or not wall.row.it.IsReady or hunted(self) or self.air and (self.air.word or self.air.clear) then
		wall.due,wall.warm=nil,nil
		return
	end
	wall.due=true
	if not silent(self) then return end
	if not wall.passed or wall.mine then
		if not wall.warm then
			wall.warm=clock
			crackle(self)
		end
		if clock-wall.warm<WARM then return end
	end
	wall.length=span(wall.row)
	wall.began=clock
	recorded(self,wall)
	word={id=wall.id,speed=1}
	wall.word=word
	start(word,wall.row,deck(self).take.talk,wall.from)
	-- From the beginning of a sentence it is that sentence. From the middle of one it is what
	-- there is left of it.
	write(self,if wall.passed and not wall.mine then rest(wording(wall.id),wall.from,wall.length) else wall.text,
		signed(self,whose[wall.id]),wall.length-wall.from,{linger=.8})
	word.shown=self.showing
end
local function onWall(self)
	local wall,clock=self.wall,self.clock
	if not wall then
		-- What they were in the middle of when they were taken. They are let look round first.
		local s=self.ctx.state
		local next=self.owed[1]
		if not next or not s or s.phase~="Active" or self.climb or not self.openAt or clock<self.openAt+3 then return end
		table.remove(self.owed,1)
		next.at,next.askAt=if next.mine then clock else clock-.1,nil
		self.wall,wall=next,next
	end
	if wall.spine then onSpine(self,wall) return end
	-- With nothing to run on it stops where it is.
	local grid=self.ctx.state.grid
	local battery=wall.room=="L01" and self.ctx.state.night.act==1
	if not battery and grid and grid.primary~=wall.room or leaving(self.ctx.state) then
		if wall.word then hushWall(self,true) end
		self.wall=nil
		return
	end
	if clock>=(wall.askAt or 0) then
		wall.askAt=clock+.2
		wall.near=hears(self,wall.pos,WORDY)
	end
	if not wall.began then
		-- Nobody gave it the chance, or it never came.
		if clock>wall.upto or not wall.row.it.IsReady and clock-wall.at>LATE then self.wall=nil return end
		-- They have to be able to see where they are, and there may be somebody else talking.
		if not wall.row.it.IsReady or not self.openAt or not silent(self) then return end
		for _,row in self.queue do if row.at<clock+wall.length+WARM and row.upto<clock+wall.length+WARM+1 then return end end
		if not wall.warm or clock-wall.warm>3 then
			wall.warm=clock
			crackle(self)
		end
		if clock-wall.warm<WARM then return end
		wall.began=clock
		recorded(self,wall)
	end
	local word,late=wall.word,clock-wall.began
	if late>=wall.length then
		if word then self.rack:play("Close",deck(self),.6,.8) end
		hushWall(self)
		self.finished[wall.id]=clock
		self.wall=nil
		return
	end
	if word then
		if not wall.near then hushWall(self) elseif yields(self,wall,late,wall.yield or not silent(self)) then hushWall(self,true) end
	elseif wall.near and not wall.over and wall.length-late>.5 then
		if not silent(self) then wall.over=late>0 return end
		word={id=wall.id,speed=1}
		wall.word=word
		start(word,wall.row,deck(self).take.talk,late)
		write(self,rest(wording(wall.id),late,wall.length),signed(self,whose[wall.id]),wall.length-late,{linger=.8})
		word.shown=self.showing
	end
end

-- On the wall of the shaft ---------------------------------------------------------------
-- Four of them, once each in a night, with hardly any voice between them. ClimbHaunt has
-- the bodies and says who, and it goes on saying where for as long as they go by. It is
-- so quiet that anybody might have made it up, and it is the first thing to stop for
-- anything else. It is written down for people who have asked for what it is that makes
-- a noise to be written down, and not with a name.
Voice.Faint={wall_reyes=1,wall_pike=.9,wall_hollis=1.25,wall_dee=2.2}
local function grille(self)
	local g=self.grille
	if not g then
		local pin,mouth=speaker("Grille",self.places)
		mouth:SetDistanceAttenuation({[0]=1,[6]=1,[14]=.6,[24]=.22,[34]=0})
		local input=node("AudioFader","In",pin)
		input.Volume=0
		local mesh=filter("Mesh",pin,Enum.AudioFilterType.Highpass12dB,300,.7)
		wire(input,mesh,pin)
		wire(mesh,mouth,pin)
		g={part=pin,talk=input,level=0}
		self.grille=g
	end
	return g
end
function hushLow(self)
	local low=self.low
	if not low then return end
	hush(low)
	self.low=nil
	if low.shown and self.showing==low.shown then snip(self) end
end
local function captionWhisper(self,low)
	if low.shown or not self.ctx.settings.subtitles then return end
	-- Enabling captions mid-word keeps the original typing and fade times.
	write(self,wording(low.id),nil,low.length,{throat=true,linger=.6})
	low.shown=self.showing
	low.shown.whisper=true
	low.shown.at-=low.age
	low.shown.upto-=low.age
end
-- at is in the world. True while it is being said.
function Voice:whisper(id,at)
	local low=self.low
	if low then
		if low.id~=id then return false end
		low.at=at
		return true
	end
	if self.whispered[id] or not self.climb or not has(self,id) then return false end
	-- He is talking. As soon as he stops for breath.
	self.leaning=self.clock
	if self.air and self.air.word or self.wall and self.wall.word then return false end
	if self.now or self.queue[1] or self.pending and self.pending.at<self.clock+.5 and not (self.climb=="Pull" and Voice.Lines[self.pending.id].shout<=3) then return false end
	self.whispered[id]=true
	local row=self.tapes[id]
	low={id=id,at=at,speed=1,age=0,length=row.length or span(row)}
	self.low=low
	start(low,row,grille(self).talk)
	captionWhisper(self,low)
	return true
end

-- The set and the mouth --------------------------------------------------------------
-- How loud the end of a sentence is, when there is something else to listen to. It is on the
-- glass as well, and words that nobody hears are worse than none.
local UNDER=.5
local function graph(self,dt)
	local ctx,call,clock=self.ctx,self.now,self.clock
	local gain=ctx.settings.radio or 1
	local on=call~=nil and not call.throat
	local talking=on and call.stage=="Talk"
	local r=self.radio
	-- A little unsteady, and never so that a word goes missing.
	local swell=.97+.03*sin(clock*2.3)*sin(clock*.71)
	-- He is shouting, and so is everything else in there.
	if on then
		local line=Voice.Lines[call.id]
		swell*=call.tail or line and line.gain or if call.shout then 1.25 else 1
		if clock<self.underUntil then swell*=.4 end
	end
	level(r.take,if talking and call.mode=="Tape" then 1.4*swell else 0)
	level(r.talk,if talking and call.mode=="Speech" then 1.4*swell else 0)
	-- The set on the desk. Off the mark there is a set hissing. On the mark there is
	-- her, and the hiss gets out of her way while she is speaking.
	local d,air=self.desk,self.air
	local loud=if air then air.volume else 0
	local plain=if air then clamp((air.tune-.3)/.55,0,1) else 0
	plain*=plain
	local word=air and air.word
	level(d.take,if word and word.mode=="Tape" then 1.7*swell else 0)
	level(d.talk,if word and word.mode=="Speech" then 1.7*swell else 0)
	local wall,w=self.wall,self.wallSet
	if w then
		local said=wall and wall.word
		level(w.take,if said then 1.5*swell*(if not wall.spine then 1 elseif wall.away then FAINTLY elseif wall.worn then WORN else 1) else 0)
		-- The speaker may still have its warm-up static scheduled.
		-- A sentence that is let finish is heard to its end, under whatever has come up.
		local field=if not wall then 0 elseif not ctx.holdSpeech then gain*.95 elseif said then gain*.95*UNDER else 0
		if field~=w.far then
			w.far=field
			w.field.Volume=field
		end
		if wall and clock>=(w.look or 0) then
			w.look=clock+.24
			local cut=if wall.away then 2400 elseif walled(self,wall.pos) then 850 elseif wall.spine and wall.worn then 4200 else 9000
			if w.cut~=cut then
				w.cut=cut
				w.wall.Frequency=cut
			end
		end
	end
	local low,g=self.low,self.grille
	if g then
		if low then
			low.age+=dt
			captionWhisper(self,low)
			if low.age>=low.length then
				hush(low)
				self.low,low=nil,nil
			else g.part.Position=low.at end
		end
		level(g,if low then .5*Voice.Faint[low.id]*(ctx.settings.effects or 1) else 0)
	end
	-- Everything else, out of the way of whoever is speaking. Dread turns down with it. A wall
	-- does not know that there is somebody at the door, and nothing stands back for it then.
	local want=if talking then 1 elseif word then .7 elseif wall and wall.word and not unsafe(self) then .55 else 0
	self.duck+=(want-self.duck)*(1-exp(-dt*(if want>self.duck then 14 else 3.5)))
	if want==0 and self.duck<.01 then self.duck=0 end
	local field=if loud<.03 then 0 else gain*(.34+.9*loud)*(if talking then .3 else 1)
	if abs(field-d.far)>.004 or field==0 and d.far~=0 then
		d.far=field
		d.field.Volume=field
	end
	if air then
		local at=placed(self)
		if d.at~=at then
			d.at=at
			d.part.Position=at
		end
		local reach=floor(loud*8+.5)
		if d.reach~=reach then
			d.reach=reach
			local range=max(14,Voice.carry(reach/8))
			d.mouth:SetDistanceAttenuation({[0]=1,[5]=1,[range*.4]=.55,[range*.75]=.2,[range]=0})
		end
		if clock>=(d.look or 0) then
			d.look=clock+.24
			local cut=if walled(self,at) then 850 else 9000
			if d.cut~=cut then
				d.cut=cut
				d.wall.Frequency=cut
			end
		end
	end
	-- It is half of that with nobody's hand on the set, and swells as one closes on it.
	local hiss=if not air or loud<.03 then 0 elseif air.sag then 1.1+.3*sin(clock*5.1)*sin(clock*1.7) elseif word then .09 else (.3+.8*(1-plain))*(.25+.75*min(1,loud/.6))
	-- The desk can acquire a signal after the ordinary mixer ran this frame.
	if ctx.workGain and (word or talking or wall and wall.word) and ctx.workGain>.016 then
		local ratio=.016/ctx.workGain
		ctx.workGain=.016
		local mix=ctx.audio and ctx.audio.mix
		if mix and mix.refocus then mix:refocus() end
		local works=ctx.dread and ctx.dread.works
		if works then
			-- A plate already ringing on the plant bus bypasses AudioMix.
			works.plant.gain*=ratio
			works.rack:step(0)
		end
	end
	-- Leave the tuning contour intact but give the log real gaps.
	-- Any carrier tail yields immediately to the first digit.
	d.gain=if ctx.holdSpeech then 0 elseif word and word.mode or talking or wall and wall.word then .0002 else .16
	self.rack:bed("Hiss",d,hiss,1.18+.5*(1-plain)-(if air and air.sag then .35 else 0),if air then 14 else 24,2)
	local away=on and call.from
	if ctx.holdSpeech then gain*=if talking then UNDER else 0 end
	-- In the shaft the order has a deadline. Keep it running beneath
	-- the hand or foot on the car, then return it to full level.
	-- He is at the car for two thirds of all that is shouted in there, so beneath is not
	-- so far down that there is only the caption.
	if call and (call.id=="climb_quiet1" or call.id=="climb_quiet2") then
		gain*=.15
	elseif ctx.soundWarning and ctx.state and ctx.state.night and ctx.state.night.climb then
		-- Not the handset opening transient. It can coincide with
		-- the leaves parting as Marsh reaches the stopped car.
		gain*=if talking then UNDER else .06
	end
	local hand,far=if away then 0 else gain*.9,if away then gain else 0
	if hand~=r.hand or far~=r.far then
		r.hand,r.far=hand,far
		r.set.Volume,r.field.Volume=hand,far
	end
	if away and r.at~=away then
		r.at=away
		r.part.Position=away
	end
	-- The set that nobody has switched off, after the last word.
	self.rack:bed("Carrier",self.radio,if self.hissing then .1 else 0,1.18,3,2)
	-- No recording came. Let the set mangle something with the same rhythm.
	local babble=talking and not call.mode
	self.rack:bed("Crackly",self.radio,if babble then .75*max(0,sin(clock*19)*sin(clock*6.1+1))+.04 else 0,1.25,28,0)
	local threat=ctx.threat
	local q=self.throat
	q.gain=ctx.settings.effects or 1
	local mouth=call~=nil and call.throat==true
	level(q,if mouth and call.stage=="Talk" then 1.9*q.gain*(if call.soft then .5 else 1) else 0)
	if mouth then
		local at=if call.body then call.body.CFrame.Position else call.from or threat and threat.position or self.lieFrom
		if at and (not self.mouthAt or (at-self.mouthAt).Magnitude>.05) then
			self.mouthAt=at
			q.part.Position=at
		end
		if q.told~=call then
			q.told=call
			q.hid=if call.from then walled(self,call.from) else nil
			-- The lie is nearly right. The rest are not trying as hard.
			-- A number has the shape of the set she came out of, and no set.
			-- What is its own needs nothing done to it.
			local close,number=call.close or call.own,call.number
			q.second.Volume=if number then .07 elseif close then .16 else .62
			q.hollow.LowGain=if number then -16 elseif close then 1 else 5
			q.hollow.MidGain=if number then 3 elseif close then -2 else -9
			q.hollow.HighGain=if number then -13 elseif close then -5 else 1
			q.hall.WetLevel=if number then -24 elseif close then -21 else -13
		end
		local hid=q.hid
		if hid==nil then hid=threat~=nil and threat.blocked==true end
		-- It is up against the other side of the door, and it wants to be understood.
		local cut=if hid then (if call.own then 1700 else 900) elseif call.close then 5200 else 7600
		if q.cut~=cut then
			q.cut=cut
			q.wall.Frequency=cut
		end
		if call.on then
			-- It holds the shape of the words until the last of them.
			local t=clamp(call.age/call.length,0,1)
			local sag=if call.number or call.body then 1 elseif call.close then 1-.05*max(0,t-.72)/.28 else 1+.035*sin(clock*5.3)-.22*max(0,t-.66)/.34
			call.on.it.PlaybackSpeed=call.speed*sag
		end
	elseif q.told then q.told=nil end
	-- A held breath shuts the ears on this as well.
	local shut=ctx.dread and ctx.dread.muffle or 0
	if abs(shut-self.shut)>.02 or shut==0 and self.shut~=0 then
		self.shut=shut
		self.ears.HighGain,self.ears.MidGain=-26*shut,-9*shut
	end
end

-- Over a page that they have open, or a note in their hand, these would be letters on letters.
-- Then there is a dark strip under them, for as long as they are there.
local PAD,EDGE=14,6
local function under(self)
	local ctx,line,strip=self.ctx,self.line,self.strip
	local on=(ctx.modal~=nil and ctx.modal~=false or ctx.reading==true) and line.t.Visible and ctx.state~=nil and ctx.state.phase=="Active"
	if not on then if strip and strip.Visible then strip.Visible=false end return end
	if not strip then
		strip=U.box(self.gui,"Strip",U.black,0,0,0,0)
		strip.AnchorPoint,strip.ZIndex=Vector2.new(.5,0),0
		self.strip=strip
	end
	local size=line.t.Size
	strip.Position=UDim2.fromOffset(line.px,line.py-EDGE)
	strip.Size=UDim2.fromOffset(size.X.Offset+PAD*2,size.Y.Offset+EDGE*2)
	strip.BackgroundTransparency=1-.94*min(1,line.alpha/U.rest)
	strip.Visible=true
end

local function caption(self,dt)
	local ctx,line,row=self.ctx,self.line,self.showing
	local hidden=if row and row.whisper then not ctx.settings.subtitles else ctx.settings.speech==false
	if row and (self.clock>=row.upto or hidden) then
		if self.clock>=row.upto then self.showing=nil end
		row=nil
	end
	if not row and not line.want and line.alpha<=0 then under(self) return end
	if row then
		local since=self.clock-row.at
		local typed=if row.stop then row.lead+row.stop elseif since>=row.length then -1 else row.lead+ceil(row.count*clamp(since/row.length,0,1))
		if typed~=self.typed then
			self.typed=typed
			line.t.MaxVisibleGraphemes,line.shade.MaxVisibleGraphemes=typed,typed
		end
	end
	line:say(if row then row.words else "",self.shown,if row and row.throat then .74 else U.rest)
	local size=ctx.gui.AbsoluteSize
	local w,h=size.X,size.Y
	local touch=ctx.mode()=="Touch"
	local phase=ctx.state and ctx.state.phase
	local over=ctx.intro==true or phase=="Won"
	local mid,lane=w*.5,min(w-48,1040)
	if touch and not over then
		-- And the answer to a vote, beside the journal.
		local vote=ctx.hud and ctx.hud.touch and ctx.hud.touch.tabs and ctx.hud.touch.tabs.Accept
		local reserve=if h>w and w<520 then 0 elseif vote and vote.Visible then 184 else 90
		mid=(w+(if ctx.settings.lefty then reserve else -reserve))*.5
		lane=w-reserve-24
	end
	line:at(floor(mid),0,lane)
	line:step(dt,ctx.settings)
	local tall=line.t.Size.Y.Offset
	local y
	if over then y=max(0,min(h*.84,h-tall-8))
	elseif touch then
		-- The thumbs have the bottom of the glass.
		local feed=ctx.hud and ctx.hud.feed
		y=(if h>w and w<520 then 109 else U.top(ctx,50))+(if feed and feed.t.Visible then feed.t.Size.Y.Offset+4 else 0)
	else y=h-(if h<480 then 12 else 28)*max(1,ctx.settings.scale)-tall end
	line:put(floor(mid),floor(y))
	under(self)
end

function Voice:step(dt)
	dt=min(dt,.25)
	local ctx=self.ctx
	local s,me=ctx.state,ctx.me
	local phase=s and s.phase
	if s and s.paused then
		-- Nobody is listening. Hold the breath mid-word and pick it up again.
		if not self.frozen then
			self.frozen=true
			if self.now and self.now.on then pause(self.now.on) end
			silence(self,true)
			hushWall(self)
			hushLow(self)
			self.rack:silence()
		end
		return
	elseif self.frozen then
		self.frozen=nil
		if self.now and self.now.on then self.now.on.it:Play() end
	end
	self.clock+=dt
	recording(self)
	clearLine(self)
	ahead(self)
	local here=false
	if s and (s.epoch~=self.epoch or phase~=self.phase) then
		local before=self.phase
		if s.epoch~=self.epoch or phase=="Active" or phase=="Lobby" then
			-- Down again from the lift, or down for the first time.
			local act=s.night and s.night.act or 0
			self:reset(act>0 and phase=="Active" and (before=="Lost" or before=="Active") and act>=(self.act or 1))
		end
		self.act=s.night and s.night.act
		if phase=="Lost" then
			if self.climb then blame(self) end
			self:stop()
		end
		if phase=="Won" then
			-- Keep "win". Anything that was still waiting belongs down there.
			self.lieAt=nil
			for i=#self.queue,1,-1 do
				local row=self.queue[i]
				if row.id~="win" and row.id~="climb_down" and not row.tail then table.remove(self.queue,i) end
			end
			if not ctx.title then self:say("win",{delay=5}) end
		end
		here=phase=="Active" and before==nil
		self.untold=ctx.title==nil and not here
		if here then self.fresh=true elseif phase=="Lobby" or phase=="Won" then self.fresh=nil end
		self.epoch,self.phase=s.epoch,phase
	end
	if phase=="Active" and me and not me.rejoining then
		if self.clock>=self.nextLook or self.fresh then
			self.nextLook=self.clock+.12
			local late=self.fresh
			self.fresh=nil
			local climb=above(self)
			if climb and climb.stage and climb.stage~="" and climb.stage~=self.climbTold then
				self.climbTold=climb.stage
				local lateStage=climb.since and ctx.now()-climb.since>STALE
				enter(self,climb.stage,lateStage)
			end
			if not self.climb then
				listen(self,late)
				wired(self,s,late)
			end
		end
		if self.climb then shouting(self) else
			mimic(self)
			tuning(self,s)
		end
	elseif self.dialled then tuning(self,{}) end
	speech(self,dt)
	onAir(self,dt)
	onWall(self)
	graph(self,dt)
	caption(self,dt)
	self.rack:step(dt)
end

function Voice:destroy()
	drop(self)
	self:stop()
	self.gone=true
	self.rack:destroy()
	self.group:Destroy()
	self.places:Destroy()
	self.gui:Destroy()
	table.clear(self.takes)
	table.clear(self.tapes)
	table.clear(self.wanted)
end

return Voice
