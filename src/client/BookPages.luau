-- What every page says and what it is allowed to ask for. Book draws it.
local U=require(script.Parent.Stock)
local Pages={}
local count={"One","Two","Three","Four"}

local function place(id,ctx)
	local name=ctx.rules.Rooms[id]
	return if name then id..", "..name else "a passage"
end
local function pockets(p)
	local a,b=p.belt[1],p.belt[2]
	return (if a=="" then "empty" else a)..", "..(if b=="" then "empty" else b)
end
local function short(name)
	local stop=utf8.offset(name,15)
	return if stop then name:sub(1,stop-1) else name
end
local function roster(s,ctx,stack)
	local list,ready,total,inside={},0,0,{}
	local gap=if stack then "\n      " else "     "
	for i=1,4 do
		local p=s.crew[tostring(i)]
		if p and p.connected then
			total+=1
			if p.ready then
				ready+=1
				table.insert(inside,short(p.name))
			end
			local status=if s.phase=="Lobby" then (if p.ready then "In the lift" else "Not in yet")
				elseif p.life~="Up" then p.life.."  "..U.location(p.room,s.pings[tostring(i)])
				elseif p.aboard then "In the lift" else U.location(p.room)
			table.insert(list,ctx.rules.Marks[i].."  "..short(p.name)..gap..status)
		end
	end
	return table.concat(list,"\n"),ready,total,inside
end

-- Where a load is now, in the order a tired clerk would type it.
local function whereabouts(s,id,slot,source)
	local data,item=s.cargo[id],U.named(id)
	if data and data.slot==slot then return "You have the "..item.."." end
	if data and data.slot>0 then return "Crew "..data.slot.." has the "..item.."." end
	if data and data.room=="" then return "The "..item.." is loose in a passage." end
	if not data and id=="Triangle" then return "The "..item.." is in the drawer in L01." end
	return "The "..item.." is in "..(data and data.room or source).."."
end
local function fuses(s,slot)
	local j=s.jobs
	if j.fuses==2 then return "Both fuses are in. Give it power and wind the crank." end
	if j.seated.Triangle then return "Needs one more fuse. "..whereabouts(s,"Square",slot,"L06") end
	return (if j.fuses==0 then "Needs two fuses. " else "Needs one more fuse. ")..whereabouts(s,"Triangle",slot,"L01")
end
local function cans(s,slot)
	local j=s.jobs
	if j.cans==3 then return "All three cans are in. Give it power and run the rack." end
	return (if j.cans==0 then "Needs three cans. " elseif j.cans==1 then "Needs two more cans. " else "Needs one more can. ")
		..whereabouts(s,if not j.seated.Stripes then "Stripes" elseif not j.seated.Dots then "Dots" else "Bars",slot,"L01")
end
local function fan(s)
	local j=s.jobs
	local mark=({"I","II","III"})[j.target]
	if j.aligned then return "It is set. Give it power and test the fan." end
	if j.returnMark~=j.target then return "Set the red wheel in L04 to "..mark..", then the clutch here." end
	return "The red wheel is set. Now the fan clutch, to "..mark.."."
end
-- What the shift is, kept apart from the code that prints it. Another run
-- replaces these tables and touches nothing below them.
-- needs answers in one typed line, done names the finished flag in state.jobs,
-- hand is what the last shift wrote beside it.
Pages.jobs={
	{room="L03",name="Generator",done="generator",needs=fuses,hand="loud. it comes running"},
	{room="L02",name="Chemicals",done="chemicals",needs=cans,hand="cans rattle if you run",rig=true},
	{room="L06",name="Ventilation",done="ventilation",needs=fan,hand="it waited outside this door"},
}
Pages.sheet={title="Work order",ward="A lit room is a WARD. Nothing crosses into it.",
	scrawl="it can't see",second="when it stops, you stop",
	case="not worth it",lift="lights go at the end. hold your breath"}
-- The long night. says is why, for an act at a time, in words that anybody can read who
-- learned English at school. What to do now is Pages.goal. The other two are what the people
-- before them scratched beside it. later is what they wrote further down, once the fact it is
-- under has been dealt with: nobody wants sending back to the radio with the code in their hand.
Pages.night={
	{says="The power is out. The lift takes you home when three things run: the generator, the lab and the fans. The generator is first.",
		scrawl="it can't see",second="when it stops, you stop"},
	{says="The fuses are in. The big wheel starts the generator. Then come the lab and the fans, and then the lift takes you home.",
		scrawl="LET GO of it",second="it comes for the wheel. not for you"},
	{says="The generator runs, but it can only light one room at a time. The lab is next. It needs a chemical that is locked up in Medical.",
		scrawl="Dee's radio. Security",second="two voices. turn it down, see who's still talking",
		later={{"glass","hold it in the black","it hears the pump"},{"digits","cabinet. Medical","don't run with it"}}},
	{says="The generator and the lab run. The fans are last. He lives in the air pipes and blocks them, so he has to be shut in the cage.",
		scrawl="cage. Main Hall",second="it goes to a clock. don't get shut in",
		later={{"caged","it won't stay in there","count the blows"}}},
	{says="All three run, and the lift still will not move. It wants the foreman's wristband. He is wearing it.",
		scrawl="he sleeps in Medical",second="keep your light off him. move when he breathes OUT"},
	{says="Everything runs and you have the wristband. Now the lift can take you home.",
		scrawl="hold your breath",second="that isn't Dispatch"},
}
-- The Climb. Nobody reads this in the middle of it. It is for whoever comes back in half way,
-- and it is the only sheet that tells anybody to make a noise.
Pages.climb={
	says="He is on the lift with you. Keep him out until you are at the top.",
	scrawl="it KNOWS. be loud",second="never mind quiet. be quick",
}
-- One line under the word, a colder one each time they come back to it.
-- The first of them is the first thing that anybody reads, and it is how Dispatch knows what
-- he knows.
Pages.story={"The lift came up empty, with a page in it.","Day shift has not come back up.",
	"Somebody has been breathing on the line since.","Nobody up here has asked about you."}
-- The page that came up with the empty lift: how to live down there, and what it is all for,
-- from the fitter. He says he, and does not say who. Whose band it is comes in the fifth act.
Pages.left={title="Found in the lift",scrawl="IT CAN'T SEE",second="if a voice says it's safe, it isn't us",body={
	"Whoever comes down next. He's blind. He hears everything. He has the foreman's wristband on, and that ticks when he walks. When the ticking stops, so do you.",
	"You'll hear him breathing. Hold your breath. Let it go before you burst, then hold again.",
	"Keep hold of a thing and it goes, slowly. Hurry it and you will be heard. When the pumps run, be loud.",
	"The lift won't go without the generator, the lab and the fans. I'm sending it up with this in it, and then I'm pulling the fuses. Don't let him ride it. Hollis",
}}
-- The spring stays in Security after theft. Follow the load. A corridor
-- has no named ping target, so explicitly route that call to the shelf.
local function sale(s)
	if s.jobs.stowed then return "L09","Secured on shelf." end
	if not s.jobs.theft then return "L08","Optional. Lifting it rings the alarm and opens every shutter." end
	local item=s.cargo.Case
	if not item then return "L09","Check the freight shelf." end
	local carrier=if item.slot>0 then "Crew "..item.slot else "Loose"
	if s.lift.case then return "L09",carrier..". Held aboard." end
	if item.room=="" then return "L09",carrier.." in passage. It goes on the shelf." end
	if item.room=="L09" then return "L09",carrier..". Shelf or hold it." end
	return item.room,carrier..". Take it to L09."
end

-- One plain sentence for how it ended. In a crew nobody is named.
local alone={
	Ran="He heard you run.",Walked="He heard you walking.",Breathed="He heard you breathe.",Gasped="You ran out of breath.",
	Wound="He heard you charge the torch.",Threw="He heard where you threw from.",Worked="He heard you working.",
	Asked="He heard you on the radio.",Touched="You were in his way.",Hid="He heard you in there.",
	Kicked="He heard you kick a can.",SetOpened="He heard the lost set open.",
	-- In the lift he had no need to hear anybody.
	ClimbDoor="You stood too near the gap.",ClimbThrough="He got through the gate.",ClimbHatch="Nobody shut the hatch.",
	ClimbChase="He was faster than you.",ClimbLeft="The gate shut without you.",ClimbBand="You held on to the wristband.",
	ClimbSill="The wristband never made it out.",Fell="The lift fell.",
}
local together={
	Ran="He heard somebody run.",Walked="He heard somebody walking.",Breathed="He heard somebody breathe.",Gasped="Somebody ran out of breath.",
	Wound="He heard a torch being charged.",Threw="He heard where that was thrown from.",Worked="He heard you all working.",
	Asked="He heard the radio.",Touched="Somebody was in his way.",Hid="He heard somebody in there.",
	Kicked="He heard somebody kick a can.",SetOpened="He heard the lost set open.",
	ClimbDoor="Somebody stood too near the gap.",ClimbThrough="He got through the gate.",ClimbHatch="Nobody shut the hatch.",
	ClimbChase="He was faster than all of you.",ClimbLeft="The gate shut without them.",ClimbBand="Somebody held on to the wristband.",
	ClimbSill="The wristband never made it out.",Fell="The lift fell.",
}
-- And what to do about it the next time: short, and a thing that can be done. A hand on a key
-- is named by the action, and advice() puts in what it is called where they sit.
local lessons={
	Ran="Crouch when he is near. Crouching makes no sound.",
	Walked="Crouch when he is near. Crouching makes no sound.",
	Breathed="When he is close, hold your breath: {Vault}.",
	Gasped="Breathe as soon as the screen says it. Then hold again.",
	Wound="Charge the torch only when he is far away.",
	Threw="Throw it, and then walk away from there.",
	Worked="Let go when he comes. Stand still and hold your breath.",
	Asked="Use the radio only when he is far away.",
	Touched="Step out of his way. He walks straight on.",
	Hid="In a locker, hold your breath while he stands outside.",
	Kicked="Look at the floor. Walk around the cans.",
	SetOpened="Keep away from a radio that lies on the floor.",
	ClimbDoor="Push the doors from the side. Do not stand in the gap.",
	ClimbThrough="Push both doors shut before you turn the crank.",
	ClimbHatch="When the hatch in the roof opens, pull its chain first.",
	ClimbChase="Run as soon as the gate opens, and do not stop.",
	ClimbLeft="Pull the red lever and run straight back.",
	ClimbBand="Throw the wristband out of the gate at once.",
	ClimbSill="Stand in front of the open gate, then throw the wristband.",
	Fell="Repair each thing as soon as it breaks. Then the lift goes up.",
}
-- What a hand has to press, as it is called on what is in front of them.
local function cap(ctx,action,glass)
	local mode=ctx.mode()
	if mode=="Touch" then return glass or action end
	return if ctx.keys then ctx.keys:label(mode,action):upper() else action
end
-- The same end for another reason, further up. stage is the part of The Climb that it was in.
local higher={
	Halt={ClimbThrough="Run to the red lever at once. He comes into the lift to whoever waits in it."},
	Pull={Fell="Turn the crank on the side wall. Do not let go until you are at the top.",ClimbThrough="Take the wristband as soon as the box opens, and throw it out of the gate."},
}
function Pages.advice(cause,ctx,stage)
	local text=stage and higher[stage] and higher[stage][cause] or lessons[cause] or "He hears every step. Crouch, and stand still when he listens."
	return (text:gsub("{(%a+)}",function(action) return cap(ctx,action,"Breath") end))
end
-- Which part of The Climb they are in, if they are in it.
local function climbing(s)
	local row=s.night and s.night.climb
	local stage=type(row)=="table" and row.on~=false and row.stage
	return if stage and stage~="" then stage else nil
end
function Pages.verdict(r)
	if r.won then
		if r.count<=1 then return "You got out." end
		return if r.aboard>=r.count then "You all got out." else (count[r.aboard] or "Some").." of you got out."
	end
	if r.cause=="Time" or r.reason=="Shift expired" then return "The lift isn't coming." end
	if r.reason=="No crew aboard" then return "Nobody was left." end
	if r.reason=="Lift fell" then return alone.Fell end
	return (if r.count>1 then together else alone)[r.cause] or "He heard you."
end
-- How near they came. Nothing at all if they came nowhere near.
local function progress(s)
	local j,l=s.jobs,s.lift
	if l and l.armed and l.charge>0 then
		local left=math.max(1,math.ceil(20-l.charge))
		return if left==1 then "One second short." else left.." seconds short."
	end
	local done=(if j.generator then 1 else 0)+(if j.chemicals then 1 else 0)+(if j.ventilation then 1 else 0)
	return if done==0 then "" elseif done==3 then "All three were running." else count[done].." of three running."
end

-- What the crew has picked up, in the words it was written in.
local function found(s)
	local search=s.night.search
	local folder=script.Parent
	local module=if typeof(folder)=="Instance" then folder:FindFirstChild("NoteView") else folder.NoteView
	if not search or not module then return "" end
	local Notes=require(module)
	local out={}
	local tag=search.tag and Notes.tag(search.tag)
	if tag then table.insert(out,"The tag on the fuse:  "..tag) end
	for _,code in search.notes or {} do
		local page=Notes.read(code)
		if page then table.insert(out,page.text.."  "..page.sign) end
	end
	return table.concat(out,"\n\n")
end
-- What to do now --------------------------------------------------------------------------
-- One short sentence with the place in it, a second with why or how, and the room to walk to
-- by the signs on the walls. Whoever reads nothing else can finish the night with it, so there
-- are no riddles in here: those are for the notes and the voices. Everything comes from what
-- the whole crew is sent, so it is the same for all of them, and it is right at once for
-- somebody who has only just come or has just been brought back.
--   id      changes when there is something new to do
--   text    what to do
--   why     what it is for, or how it is done
--   count   how far they are, or nil
--   room    the code of the room, or nil. place is said instead where there is none
--   marks   the things themselves, by the name of the handle or the load. Never him: what
--           is on his arm is not in here
--   between two things, when it is the gap between them that counts
--   urgent  there is no time to get stuck first
local function handle(ctx,name)
	local folder=ctx.world and ctx.world.Handles
	return folder and folder:FindFirstChild(name) or nil
end
-- A load is on the floor of the building under its own name.
local function load(ctx,name)
	local folder=ctx.world and ctx.world.Items
	local found=folder and folder:FindFirstChild(name,true)
	if found and found:IsA("Model") then found=found.PrimaryPart end
	return found
end
-- The thing with that name, for whoever wants to point at it.
function Pages.thing(ctx,name) return handle(ctx,name) or load(ctx,name) end
local function live(ctx,name)
	local part=handle(ctx,name)
	return part~=nil and part:GetAttribute("Proof")~=true
end
local function grip(ctx)
	local word=if ctx.settings.latch then "Tap " else "Hold "
	return word..cap(ctx,if ctx.mode()=="Gamepad" and ctx.me.selected==0 then "Action" else "Use","Use")
end
local function goal(id,text,why,room,marks,count,place)
	return {id=id,text=text,why=why,room=room,marks=marks or {},count=count,place=place}
end
local BOARD="any power board on a wall"
local WASH="the wash room, on the way from L02 LABORATORY to L07 MEDICAL"
local function power(ctx,room,why)
	local g,name=ctx.state.grid,ctx.rules.Rooms[room]
	if g.pending and g.pending.room==room then
		return goal("power "..room,"Wait. The power is on its way to "..name..".",why)
	end
	return goal("power "..room,"Send the power to "..name..".",why.." Press "..name.." on any power board.",nil,{"Panel"},nil,BOARD)
end
-- Somewhere that is not the room he has to walk into.
local function darken(ctx,room,why)
	local name=ctx.rules.Rooms[room]
	return goal("dark "..room,"Send the power away from "..name..".",why.." Press any other room on a power board.",nil,{"Panel"},nil,BOARD)
end

local todo={}
local function fuse(ctx,id)
	local at=ctx.state.night.where or {}
	local first=id=="fuse1"
	local count=if first then "0 of 2" else "1 of 2"
	-- A server that cannot say where still has drawers.
	local place=if at.room then nil else "every room with a closed drawer"
	if at.out then
		return goal(id.." out","Take the fuse out of the open drawer.","Two fuses start the generator.",at.room,{at.id},count,place)
	end
	return goal(id,if first then "Find 2 fuses. Open the closed drawers." else "Find the second fuse. Open the closed drawer.",
		if first then "They start the generator. Not every drawer has one." else "Two fuses start the generator.",at.room,{at.id},count,place)
end
function todo.fuse1(ctx) return fuse(ctx,"fuse1") end
function todo.fuse2(ctx) return fuse(ctx,"fuse2") end
function todo.seat1(ctx)
	return goal("seat1","Put the 2 fuses in the fuse box.",grip(ctx).." on the box with a fuse in your hand. This starts the generator.","L03",{"SeatTriangle","SeatSquare"},"0 of 2")
end
function todo.seat2(ctx)
	return goal("seat2","Put the other fuse in the fuse box.",grip(ctx).." on the box with the fuse in your hand.","L03",{"SeatTriangle","SeatSquare"},"1 of 2")
end
local function third(ctx,n)
	local night=ctx.state.night
	if night.cylinders and night.cylinders.open and night.cylinders.open:find("1",1,true) then
		-- Three levers, and it is the one that hisses. The other two do nothing.
		local spitting={}
		for i=1,3 do if night.cylinders.open:sub(i,i)=="1" then table.insert(spitting,"Cylinder"..i) end end
		return goal("levers","Pull the levers at the end of the engine.","A valve is open. Pull until the hissing stops, then turn the wheel again.","L03",spitting)
	elseif night.knife and night.knife.on then
		return goal("switch","Pull down the big switch on the wall.",grip(ctx).." when the two red lamps go dark. This turns on the light.","L03",{"FieldSwitch"})
	end
	return goal("wheel"..n,"Turn the big wheel.",grip(ctx).." on it. When he comes, let go: nothing is lost.","L03",{"Crank"})
end
function todo.third1(ctx) return third(ctx,0) end
function todo.third2(ctx) return third(ctx,1) end
function todo.third3(ctx) return third(ctx,2) end
function todo.digits(ctx)
	local night=ctx.state.night
	if ctx.state.grid.primary~="L08" then return power(ctx,"L08","The radio there gives you a code.") end
	local heard=night.dial and night.dial.heard
	return goal("digits","Get the 4 numbers from the radio.",grip(ctx).." on the radio until you hear a clear voice. Then listen.","L08",{"Radio"},
		if heard and heard:find("%d") then table.concat(heard:gsub("-","_"):split("")," ") else nil)
end
function todo.code(ctx)
	local code=ctx.state.night.code
	return goal("code","Open the cabinet in Medical."..(if code then " The code is "..code.."." else ""),"Turn the 4 small wheels to the code, then pull the latch. The chemical is inside.","L07",
		{"Reagent1","Reagent2","Reagent3","Reagent4","Reagent"})
end
-- How many more are wanted at the rack than are on their way to it, and the ones that are
-- still beside the cabinet.
local function glasses(ctx)
	local rack=ctx.state.night.rack
	local need=rack and rack.need or 1
	local seated=rack and rack.seated or 0
	local useful=ctx.rules.Glass.Useful*ctx.rules.Glass.Eighths
	local left,stock=need-seated,{}
	for id,item in ctx.state.cargo or {} do
		if not ctx.rules.isGlass(id) or not item.level or item.level<useful then continue end
		if item.state=="Loose" and item.room=="L07" then table.insert(stock,id)
		elseif item.state=="Hand" or item.state=="Loose" then left-=1 end
	end
	table.sort(stock)
	return left,stock,need,seated
end
function todo.glass(ctx)
	local left,stock,need,seated=glasses(ctx)
	local count=if need>1 then seated.." of "..need else nil
	local p=ctx.me
	if left>0 and stock[1] and not (p.hand and ctx.rules.isGlass(p.hand)) then
		return goal("glass fetch","Take a glass of the chemical in Medical.","The lab needs "..(if need>1 then need.." of them" else "it").." to test the air.","L07",stock,count)
	end
	return goal("glass","Carry the chemical to the Laboratory.","Walk, and turn slowly. Running spills it. Set it in the rack.","L02",{"GlassSeat"},count)
end
function todo.rack(ctx)
	if ctx.state.grid.primary~="L02" then return power(ctx,"L02","The pump needs it.") end
	return goal("rack","Work the pump in the Laboratory.",grip(ctx).." until the needle is in the black part. Keep it there for 20 seconds.","L02",{"RackPump"})
end
function todo.key(ctx)
	local wash=ctx.state.night.wash
	if wash and wash.key then
		return goal("lock","Take the lock off the pump in the Laboratory.","You have the key. "..grip(ctx).." on the lock.","L02",{"PumpLock"})
	elseif wash and wash.hollis then
		return goal("key water","Take the key out of the water.","It is in the basin under the name HOLLIS.",nil,{"WashKey"},nil,WASH)
	end
	local marks={}
	for i=1,4 do if not wash or (wash.done or ""):sub(i,i)~="1" then table.insert(marks,"Wipe"..i) end end
	return goal("key","Find the key of the pump in the wash room.",grip(ctx).." on a wet mirror. Look for the name HOLLIS.",nil,marks,nil,WASH)
end
function todo.caged(ctx)
	local s=ctx.state
	local cage=s.night.cage
	if s.night.lit=="L05" then return darken(ctx,"L05","He does not walk into a lit room.") end
	if cage and cage.phase=="Open" and (cage.from or 1)<1 then
		return goal("cage up","Pull the gate of the cage up again.",grip(ctx).." on the chain beside the cage until it stops.","L05",{"WinchChain"})
	end
	local clock=s.cargo and s.cargo.Clock
	if cage and cage.clock=="Spent" then
		return goal("clock again","Pick up the clock and set it down again.","It rings 6 seconds after you set it down. He comes to the ringing.","L05",{"Clock"})
	elseif clock and not (cage and cage.clock) then
		if clock.slot==0 then
			return goal("clock take","Take the clock. Put it in the cage, at the back.","The ringing brings him into the cage.",
				if clock.room and clock.room~="" then clock.room else "L05",{"Clock"})
		end
		-- The ring on the floor is only there for somebody who stands in the cage with it.
		return goal("clock","Put the clock at the back of the cage.",cap(ctx,"Drop","Drop").." sets it down. It rings after 6 seconds. Get out before that: he comes to it.","L05",
			{if handle(ctx,"CageClock") then "CageClock" else "Winch"})
	end
	return goal("caged","When he is in the cage, pull the pin.","Wait beside the chain and be silent. The gate falls behind him.","L05",{"Winch"})
end
function todo.vane(ctx)
	return goal("vane","Turn the small red wheel in the Cafeteria.",grip(ctx).." until the whistling stops. Then let go.","L04",{"Return"})
end
function todo.fan(ctx)
	if handle(ctx,"Rag") then
		return goal("rag","Pull the rag out of the fan.","The fan is stuck. "..grip(ctx).." on the rag, then turn the fan again.","L06",{"Rag"})
	end
	return goal("fan","Turn the fan in Maintenance.",grip(ctx).." on its wheel. Be quick: the cage does not hold him for long.","L06",{"Fan"})
end
function todo.band(ctx)
	local night=ctx.state.night
	local nest=night.stir
	if night.lit=="L07" then return darken(ctx,"L07","He does not sleep in a lit room.") end
	if nest and (nest.phase=="Coming" or nest.phase=="Rouse" or nest.phase=="Awake") then
		return goal("bed","Hide, and wait until he sleeps in Medical.","He wears the wristband that the lift needs.","L07")
	end
	return goal("band","Take the wristband off his arm while he sleeps.",grip(ctx).." on a buckle while he breathes out. Let go while he breathes in.","L07",nil,
		if nest and (nest.undone or 0)>0 then nest.undone.." of 4" else nil)
end
function todo.lift(ctx)
	local s=ctx.state
	local lift,band=s.lift or {},s.cargo and s.cargo.Band
	-- On the floor of the lift it is where it has to be, and the server says so.
	if band and band.slot==0 and (band.state=="Loose" or band.state=="Settling") and (lift.starterWait or band.room~="L09") then
		return goal("band floor","Pick up the foreman's wristband.","The lift does not move without it.",if band.room~="" then band.room else nil,{"Band"},nil,
			if band.room=="" then "it lies in a passage" else nil)
	end
	if s.grid.primary~="L09" then return power(ctx,"L09","The lift needs it.") end
	local inside=if lift.count and lift.count>1 then lift.aboard.." of "..lift.count else nil
	if lift.armed then
		if not ctx.me.aboard and ctx.me.life=="Up" then return goal("lift in","Get in the lift, now.","It is about to leave.","L09",{"Arm"},inside) end
		if lift.gate then return goal("gate","Slide the gate shut.",grip(ctx).." on the gate, from inside the lift.","L09",{"BayGate","ClimbLeafL"},inside) end
		return goal("ride","Stay in the lift and be silent.",if lift.dark then "He is right outside. Hold your breath." else "It leaves after 20 seconds.","L09",nil,
			math.min(20,math.floor(lift.charge or 0)).." of 20 s")
	end
	if not ctx.me.aboard then return goal("lift","Get in the lift.","When everybody is inside, the last one shuts the gate.","L09",{"Arm"},inside) end
	if lift.starterWait then return goal("lift band","Bring the wristband into the lift.","The lift does not move without it.","L09",{"Band"},inside) end
	if lift.count and lift.aboard<lift.count then
		return goal("lift wait","Wait for the others in the lift.",if lift.barred then "Everybody has to be inside." else "Or pull the lever to leave now. The others stay down here.","L09",nil,inside)
	end
	return goal("gate","Slide the gate shut.",grip(ctx).." on the gate. Then stay inside for 20 seconds.","L09",{"BayGate","ClimbLeafL"},inside)
end

-- In the last lift. All of it is in reach, so there is nowhere to walk to.
local mend={
	ClimbBrakeL={"Pull the brake on the side wall.","It is the long lever on the left, seen from the gate."},
	ClimbBrakeR={"Pull the brake on the side wall.","It is the long lever on the right, seen from the gate."},
	ClimbBreaker={"Push the breaker up, at the back wall.","The sparks show you where."},
	ClimbHatch={"Pull the chain. Shut the hatch in the roof.","He reaches in from above."},
}
local climb={}
function climb.Jolt() return goal("jolt","Get ready. He is on the lift.","Keep him out until you are at the top.") end
function climb.Doors(ctx)
	local n=0
	for _,mate in ctx.state.crew do if mate.connected and mate.life=="Up" then n+=1 end end
	return goal("doors",if n>1 then "Push both doors shut. One of you turns the crank." else "Push the doors shut. Then turn the crank.",
		grip(ctx)..". The crank is on the back wall. Do not stand in the gap.",nil,{"ClimbStarter","ClimbLeafL","ClimbLeafR"})
end
function climb.Rise() return goal("rise","The lift goes up. Get ready.","He is still out there.") end
function climb.Roof(_,row)
	local broken=row.broken or {}
	local first=broken[1] and mend[broken[1]]
	if first then
		return goal("roof "..broken[1],first[1],(if broken[2] then "Two things are broken. " else "")..first[2].." The lift waits until it is done.",nil,broken)
	end
	return goal("roof","He breaks things. Repair each one at once.","The lift only goes up while nothing is broken.")
end
function climb.Jam() return goal("jam","The lift is stuck. Get ready to run.","The gate opens now.") end
function climb.Halt(ctx)
	if handle(ctx,"ClimbRelease") and not live(ctx,"ClimbRelease") then
		return goal("back","Run back into the lift.","The gate shuts. Do not stop.")
	end
	local n=0
	for _,mate in ctx.state.crew do if mate.connected and mate.life=="Up" then n+=1 end end
	return goal("halt",if n>1 then "One of you runs to the red lever, pulls it and runs back." else "Run to the red lever. Pull it. Run back.",
		"It is at the far end, out of the gate."..(if n>1 then " The others hold the gate when it closes." else " It lets the lift go."),nil,{"ClimbRelease"})
end
function climb.Pull(ctx)
	local band=ctx.state.cargo and ctx.state.cargo.Band
	if ctx.me.hand=="Band" then
		local g=goal("throw","Throw the wristband out of the gate.","Look out of the open gate. "..cap(ctx,"Action","Throw").." throws it. Be quick: he wants it.")
		-- There are two seconds for it, so the gate is shown at once.
		g.between,g.urgent={"ClimbLeafL","ClimbLeafR"},true
		return g
	elseif band then
		return goal("throw","Throw the wristband out of the gate.",if band.slot>0 then "One of you has it. Shout." else "It is on the floor of the lift.",nil,{"Band"})
	elseif live(ctx,"ClimbHoistL") or live(ctx,"ClimbHoistR") then
		return goal("hoist","Turn the 2 cranks on the side walls.",grip(ctx).." and do not let go. You are nearly at the top.",nil,{"ClimbHoistL","ClimbHoistR"})
	end
	return goal("box","Take the wristband out of the box by the gate.","Then look out of the open gate at once. "..cap(ctx,"Action","Throw").." throws it out.",nil,{"ClimbReader"})
end
function climb.Dawn() return goal("dawn","Walk out of the lift.","You are at the top. You got out.") end

-- The first thing in this act that is still to do, for a server that does not say.
local ACTS={{"fuse1","fuse2","seat1","seat2"},{"third1","third2","third3"},{"digits","code","glass","rack"},{"caged","vane","fan"},{"band"},{"lift"}}
local function nextUp(night)
	if night.task then return night.task end
	for _,name in ACTS[night.act] or {} do if not night.facts[name] then return name end end
	return nil
end
function Pages.goal(ctx)
	local s=ctx.state
	local night=s and s.night
	if not night or s.phase~="Active" or not ctx.me then return nil end
	local stage=climbing(s)
	if stage then return climb[stage] and climb[stage](ctx,night.climb) end
	local at=night.where
	-- A fuse that somebody had and has lost is before anything else in the first act.
	if at and at.loose then
		return goal("fuse floor","Pick up the fuse that was dropped.","Two fuses start the generator.",if at.passage then nil else at.room,{at.id},nil,
			if at.passage then "the passage beside "..at.room.." "..(ctx.rules.Rooms[at.room] or ""):upper() else nil)
	end
	return (todo[nextUp(night) or "lift"] or todo.lift)(ctx)
end
-- The way to another room, over the halls that are open now. Every door has the number of the
-- room behind it on it, so what is of any use is the next of them and not the last: from, where
-- they stand, out comes the room to go into first, and the floor in front of that door. Nil if
-- there is nothing to go by.
local function halls(world)
	local nodes,gates=world:FindFirstChild("Navigation"),world:FindFirstChild("Gates")
	if not nodes then return nil end
	local shut={}
	for _,gate in gates and gates:GetChildren() or {} do
		local bar,a,b=gate:FindFirstChild("Barrier"),gate:GetAttribute("From"),gate:GetAttribute("To")
		if bar and bar.CanCollide and a and b then shut[a..b],shut[b..a]=true,true end
	end
	local out={}
	for _,node in nodes:GetChildren() do
		local a,b=string.match(node.Name,"^(L%d%d)to(L%d%d)$")
		local far=a and not shut[a..b] and nodes:FindFirstChild(b.."to"..a)
		if far then
			out[a]=out[a] or {}
			out[a][b]={at=node.Position,far=far.Position}
		end
	end
	return out
end
function Pages.way(ctx,goal,from)
	local map=ctx.world and ctx.world.FindFirstChild and halls(ctx.world)
	if not map or not from or not map[goal] then return nil end
	local here=map[ctx.me.room] and ctx.me.room
	-- From every door of the room they are in. In a hall, from the nearer end of it on.
	local cost,first,door,done,entry={},{},{},{},{}
	local function reach(room,far,name,at,length)
		if not cost[room] or length<cost[room] then cost[room],first[room],door[room],entry[room]=length,name,at,far end
	end
	if here then
		done[here]=true
		for room,hall in map[here] do reach(room,hall.far,room,hall.at,(hall.at-from).Magnitude+(hall.far-hall.at).Magnitude) end
	else
		-- The hall that they are in is the one that is the least of a way round through here.
		local found,round
		for room,doors in map do
			for _,hall in doors do
				local more=(hall.at-from).Magnitude+(hall.far-from).Magnitude-(hall.far-hall.at).Magnitude
				if not round or more<round then found,round=hall,more end
			end
		end
		for room,doors in map do
			for _,hall in doors do
				if hall.at==found.at or hall.at==found.far then reach(room,hall.at,room,hall.at,(hall.at-from).Magnitude) end
			end
		end
	end
	while true do
		local room,least
		for name,length in cost do if not done[name] and (not least or length<least) then room,least=name,length end end
		if not room then return nil end
		if room==goal then return first[room],door[room] end
		done[room]=true
		for name,hall in map[room] do
			if not done[name] then reach(name,hall.far,first[room],door[room],least+(hall.at-entry[room]).Magnitude+(hall.far-hall.at).Magnitude) end
		end
	end
end
-- Where that is, in the words that are painted over the doors.
function Pages.sign(ctx,g)
	if g.place then return g.place end
	if not g.room then return nil end
	if ctx.me.room==g.room then return "you are in the right room" end
	local function name(room) return room.." "..ctx.rules.Rooms[room]:upper() end
	local body=ctx.player and ctx.player.Character and ctx.player.Character:FindFirstChild("HumanoidRootPart")
	local by=Pages.way(ctx,g.room,body and body.Position)
	return if by and by~=g.room then "go to "..name(by)..", then "..name(g.room) else "go to "..name(g.room)
end

-- The journal. Four questions, and what is on the keys.
local function keys(ctx)
	local hold=if ctx.settings.latch then "tap" else "hold"
	if ctx.mode()=="Touch" then
		return "Use: take, open, read.  "..hold:gsub("^%l",string.upper).." Use: work on a thing.\nLow: crouch.  Run: run.  Breath: hold your breath.\nLight: torch. Hold it to charge the torch."
	end
	local function k(action) return cap(ctx,action) end
	local work=if ctx.mode()=="Gamepad" and ctx.me.selected==0 then "Action" else "Use"
	return k("Use")..": take, open, read.  "..hold.." "..k(work)..": work on a thing.\n"
		..k("Crouch")..": crouch.  "..k("Sprint")..": run.  hold "..k("Vault")..": hold your breath.\n"
		..k("Light")..": torch.  hold "..k("Light")..": charge the torch.  "..k("Drop")..": put down.  "..k("Action")..": throw."
		..(if ctx.mode()=="Keyboard" then "\n"..k("CameraLock")..": toggle mouse lock." else "")
end
local function answers(ctx,act)
	local now=Pages.goal(ctx)
	local out={}
	if now then
		table.insert(out,{"What do we do now?",now.text..(if now.count then "  "..now.count.."." else "").." "..(now.why or "")})
	end
	table.insert(out,{"Why?",act.says})
	local sign=now and Pages.sign(ctx,now)
	if sign then table.insert(out,{"Where?",sign:sub(1,1):upper()..sign:sub(2).."."}) end
	table.insert(out,{"How do we stay alive?",if act==Pages.climb then "He knows where you are. Be quick and be loud."
		else "When he is close, stand still and hold your breath: "..cap(ctx,"Vault","Breath")..". The screen says when to breathe. "
			.."He is blind, but he hears steps, running and wheels. Crouching is silent."})
	table.insert(out,{"Keys",keys(ctx)})
	return out
end

function Pages.get(book)
	local ctx=book.ctx
	local id,s,p=ctx.modal,ctx.state,ctx.me
	local now=ctx.now()
	local g,j,l=s.grid,s.jobs,s.lift or {}
	local rows={}
	local page={rows=rows,title="",key="",foot="",copy=""}
	local tray
	if s.phase=="Lobby" and s.counter then
		tray=require(script.Parent.IssuePages).summary(ctx)
		page.warning=tray.warning
	end
	local function row(name,value,run,line,held)
		local entry={name=name,value=value or "",line=line,run=run,held=held}
		table.insert(rows,entry)
		return entry
	end
	local function nextPage(target) return function() book:open(target) end end
	local function ready() ctx.send("Ready") end
	local function back() book:back() end
	local function ping(room,key)
		return function()
			ctx.send("Ping",key or "Here",room)
			book:open(nil)
		end
	end
	local function pinNotice()
		if not g.pin then return "" end
		local left=math.ceil(g.pin.expires-now)
		if left<=0 then return "" end
		return ("Crew wants %s next.  %d s"):format(g.pin.room,left)
	end
	if s.phase=="Lobby" and s.readyIn and (id=="Lobby" or id=="Guide") then
		local _,_,crew=roster(s,ctx)
		page.foot=math.ceil(crew/2).." of "..crew.." can go down "..(if s.readyIn>0 then "in "..s.readyIn.." s" else "now")
	end
	if id=="Lobby" then
		local _,readyCount,crew,inside=roster(s,ctx)
		local missing=0
		for _,mate in s.crew do if not mate.connected then missing+=1 end end
		page.title="BLACKOUT"
		page.copy=if s.rig then "Test floor, three rooms. Dock three cans. Power L02, then L09."
			else Pages.story[1+s.epoch%#Pages.story]
		local funds=p.credits.." cr"
		if tray then
			if tray.reserved>0 then
				funds=tray.reserved.." cr set aside"
				page.copy="Yours when the lift leaves: "..table.concat(tray.names,", ").."."
			elseif tray.waiting then
				page.copy="Waiting for "..tray.waiting..". Going down gives up your place."
			end
		end
		local tally=if crew>1 then readyCount.." of "..crew else ""
		row(if p.ready then "Step out" elseif missing>0 then "Start short" else "Go down",
			tally,ready,
			if crew>1 then (if #inside>0 then "In the lift: "..table.concat(inside,", ") else "Nobody is in the lift yet.") else nil)
		row("How to play","",nextPage("Guide"))
		-- The bay behind the hall teaches the short shift. Nothing in it is true at night.
		if s.practice and not p.ready and not s.night then
			row("Practice","",function()ctx.send("Practice","Enter")end)
		end
		-- After a loss this page can open before the counter does.
		if s.phase=="Lobby" and not s.night then row("Kit",funds,nextPage("Stores")) end
		row("Settings","",nextPage("Settings"))
	elseif id=="Pause" or id=="Recovery" then
		local waiting=id=="Pause"
		local _,yes,crew=roster(s,ctx)
		local tally=if crew>1 then yes.." of "..crew else ""
		page.title=if waiting then "The line went dead" else "Where you left off"
		page.copy=if waiting and s.night then "Waiting for the crew to reconnect."
			elseif waiting then "Nobody still on their feet is connected. The shift will wait a little for them. You can go back early if everyone agrees."
			elseif s.night then "The last shift was cut short. Whatever you got done down there is still done."
			else "The last shift was cut short. You keep the same kit and the same money."
		if waiting then
			if not s.night then row(if p.ready then "Keep waiting" else "Go back to the start",tally,function()ctx.send("Return")end) end
		else
			row(if p.ready then "Step out" else "Go down again",tally,ready)
			page.bare=true
		end
		page.foot=if waiting then "Waiting "..tostring(s.paused).." s" else ""
	elseif id=="Guide" then
		local left=Pages.left
		page.title,page.scrawl,page.second=left.title,left.scrawl,left.second
		page.notes=table.concat(left.body,"\n\n")
		local touch=ctx.mode()=="Touch"
		local use=if ctx.settings.latch then "Tap " else "Hold "
		-- The whole of the work, in two lines. What is quick is a tap, and the rest of the
		-- night is a hand on a thing.
		local function hands(cap,hurry,tap,quick)
			return "Tap "..quick.." to take, read or hide.\n"
				..(if tap then "Tap " else use)..cap.." on a thing and it goes. Hold "..hurry.." too to hurry it. That is loud.\n"
		end
		local connected=0
		for _,mate in s.crew do if mate.connected then connected+=1 end end
		if touch then
			page.copy=(if s.night then "Tap Use to take, read or hide.\n"..use.."Use on a thing and it goes. Hold Hurry too for speed. That is loud.\n" else use.."Use to open, fit, pass and help.\n").."Hold Breath and stand still.\nTap Light for the torch. Hold it to wind.\n"
				.."Drag to look. Tap Journal: what to do and why.\n"
				..(if connected<=1 then "Tap Ask for Dispatch." else "Tap Radio to call. Hold it to choose what to say.")
		else
			local mode=ctx.mode()
			local function cap(key) return ctx.keys:label(mode,key) end
			page.copy=(if not s.night then use..cap("Use").." to open, fit, pass and help.\n"
				elseif mode=="Gamepad" then hands(cap("Action"),cap("Sprint"),ctx.keys:gripTap("Action"),cap("Use").." or "..cap("Action"))
				else hands(cap("Use"),cap("Sprint"),false,cap("Use").." or "..cap("Action")))
				.."Hold "..cap("Vault").." for breath. Tap while moving to vault.\n"
				..cap("Light").." torch. Hold it to wind.\n"
				..cap("Sprint").." run.  "..cap("Crouch").." crouch.  "..cap("Action")..(if s.night then " throw.  " else " throw or shove.  ")..cap("Drop").." put down.\n"
				..cap("Slot1").." and "..cap("Slot2").." take out what is in your pockets.  "..cap("Drag").." drag.  "..cap("Cancel").." stop.\n"
				..cap("Radio")..(if connected<=1 then " ask Dispatch.  " else " radio.  "..cap("Accept").." agree.  ")
				..cap("Card").." journal: what to do and why."..(if mode=="Keyboard" then "  "..cap("Settings").." settings." else "")
		end
		if page.foot=="" then page.foot=U.key(ctx,"Up and Down to read     Q   Back","D-pad to read     B   Back","") end
	elseif id=="Stores" or id=="Purchase" then
		require(script.Parent.IssuePages).page(book,page,row,back,tray)
	elseif id=="Panel" then
		page.key="Panel "..book.id:sub(-3)
		page.title=if book.pingOnly then "Request only" else "Route power"
		page.copy="On in "..place(g.primary,ctx)
		if g.pending then page.copy..=", moving to "..g.pending.room
		elseif now<g.coolUntil then page.copy..=("   locked %.1f s"):format(g.coolUntil-now) end
		if pinNotice()~="" then page.copy..="\n"..pinNotice() end
		if book.grid then
			page.key="HERE "..book.id:sub(-3).."     LIVE "..g.primary
			if g.pending then
				page.key..=(" > %s   %d s"):format(g.pending.room,math.clamp(math.ceil(g.pending.at-now),1,3))
			elseif now<g.coolUntil then
				page.key..=("     LOCK %d s"):format(math.ceil(g.coolUntil-now))
			elseif g.pin and now<g.pin.expires then
				page.key..="     NEXT "..g.pin.room
			end
		end
		if g.dead then
			page.copy="Nothing left in it."
			page.key="PANEL "..book.id:sub(-3).."     DEAD"
		end
		for i=1,9 do
			local code="L0"..i
			if not ctx.world.Rooms:FindFirstChild(code) then continue end
			local key=if g.primary==code then "LIVE" elseif g.pin and g.pin.room==code then "CREW" elseif g.wards[code] then "WARD" else ""
			local here=0
			for _,v in s.crew do if v.room==code and v.connected then here+=1 end end
			if here>0 then key=if key~="" then key.."   "..here else here.." here" end
			local rev=g.revision
			row(U.room(code,ctx),key,function()
				if book.pingOnly then ctx.send("Ping","Power",code)
				else ctx.send("Power",book.id,code,rev) end
				book:open(nil)
			end)
			rows[#rows].room=code
			rows[#rows].revision=rev
		end
		row(if book.pingOnly then "Route power" else "Request only","",function()
			book.pingOnly=not book.pingOnly
			book.nextAt=0
		end)
		page.foot=if book.pingOnly then U.key(ctx,"E   Select     Q   Back","A   Select     B   Back","No power is moved")
			elseif book.grid and ctx.mode()=="Keyboard" then U.caps(ctx,"R   Ping selected room     3 s to move, then locked 5 s")
			else "3 s to move, then locked 5 s"
		if not book.pingOnly and ctx.routePower and not g.pending and not g.vote then
			page.foot="Select "..ctx.routePower..", "..ctx.rules.Rooms[ctx.routePower]
		end
	elseif s.night and (id=="Card" or id=="Rejoin") then
		-- One page with the four things that anybody wants to know, in that order. What they
		-- have picked up comes under it.
		local night=s.night
		local act=Pages.night[night.act] or Pages.night[1]
		local climb=climbing(s)
		if climb then act=Pages.climb end
		page.key=if g.pending then "Power moving to "..(ctx.rules.Rooms[g.pending.room] or g.pending.room) else "For the relief crew"
		page.calm=not g.pending
		page.title=if id=="Rejoin" then (if p.session==1 then "You're late" else "Back on duty") else "Journal"
		page.answers=answers(ctx,act)
		if id=="Rejoin" then
			local friends={}
			for slot=1,4 do
				local mate=s.crew[tostring(slot)]
				if mate and mate.connected and mate.slot~=p.slot then
					local room=if mate.aboard then "lift" else ctx.rules.Rooms[mate.room] or "passage"
					table.insert(friends,short(mate.name).." — "..room)
				end
			end
			if #friends>0 then table.insert(page.answers,1,{"Your crew",table.concat(friends,"   ")}) end
		end
		local lines={}
		for _,pair in page.answers do table.insert(lines,pair[1].."\n"..pair[2]) end
		page.copy=table.concat(lines,"\n\n")
		page.scrawl,page.second=act.scrawl,act.second
		if night.act==6 and l.heavy and not climb then
			page.scrawl,page.second="too heavy","aim out. hold Drop on the band"
		end
		for _,note in act.later or {} do
			if night.facts[note[1]] and night.task~=note[1] then page.scrawl,page.second=note[2],note[3] break end
		end
		if id=="Rejoin" then row("Acknowledge","",ready) end
		if l.armed and not climb and l.missing~="" and p.aboard and not l.signed[tostring(p.slot)] and p.life=="Up" then
			row("Bring "..l.missing.." up","Hold 2 s",function()ctx.send("Sign",nil,l.missing)end,"Most of you have to sign.",true)
		end
		for slot,sig in s.pings do
			if slot~=tostring(p.slot) then
				row(ctx.rules.Marks[sig.slot].."   "..sig.id.."   "..U.location(sig.room,sig),if sig.acks[tostring(p.slot)] then "Heard" else "Answer",
					function()ctx.send("Acknowledge",slot,nil,sig.revision)end)
				rows[#rows].revision=sig.revision
			end
		end
		local notes=found(s)
		page.notes=if notes=="" then "" else "Notes you found\n\n"..notes
		if p.medkit then page.notes="You have a medkit."..(if page.notes=="" then "" else "\n\n"..page.notes) end
		row("How to play","",nextPage("Guide")).small=true
		row("Settings","",nextPage("Settings")).small=true
		if id=="Card" then row("Put it away","",back).small=true end
		page.bare=true
	elseif id=="Card" or id=="Rejoin" then
		-- A transfer must stay visible while the crew scrolls the work order.
		page.key=if g.pending then "Power moving to "..g.pending.room else ""
		page.time=U.time(s.deadline-now).." left"
		page.title=if id=="Rejoin" then "Back on duty" else Pages.sheet.title
		page.emptyBelt=p.belt[1]=="" and p.belt[2]==""
		page.copy="Power is on in "..place(g.primary,ctx)..".\n"..(if page.emptyBelt then "Pockets empty." else "Pockets: "..pockets(p)..".")
		if s.epoch==1 then page.copy..="\n"..Pages.sheet.ward end
		page.scrawl,page.second=Pages.sheet.scrawl,Pages.sheet.second
		if id=="Rejoin" then row("Acknowledge","",ready) end
		local circled=false
		for _,job in Pages.jobs do
			if s.rig and not job.rig then continue end
			local done=j[job.done]==true
			local entry=row(job.room.."   "..job.name,if done then "Done" else "",ping(job.room),if done then nil else job.needs(s,p.slot))
			entry.done,entry.hand,entry.rule=done,if done then nil else job.hand,true
			if not done and not circled then
				entry.ring=#job.room
				circled=true
			end
		end
		if not s.rig then
			local room,detail=sale(s)
			local entry=row(room.."   Case","+"..ctx.rules.Wages.Case,ping(room),detail)
			entry.revision,entry.done,entry.hand,entry.rule=detail,j.stowed==true,if j.stowed then nil else Pages.sheet.case,true
		end
		local required=j.chemicals and (s.rig or (j.generator and j.ventilation))
		if required or l.armed then
			local entry=row("L09   Freight lift",l.aboard.." of "..l.count.." in",ping("L09"),
				if l.armed then ("%d of 20 s. Keep the power on L09."):format(l.charge)
					else "Pull the lever inside. Then 20 s of power on L09.")
			entry.hand,entry.rule=Pages.sheet.lift,true
			if required and not circled then entry.ring=3 end
		end
		if l.armed and l.missing~="" and p.aboard and not l.signed[tostring(p.slot)] and p.life=="Up" then
			row("Leave without "..l.missing,"Hold 2 s",function()ctx.send("Sign",nil,l.missing)end,"Most of you have to sign. No crew bonus.",true)
		end
		local crew,_,total=roster(s,ctx)
		page.notes=if total>1 then crew else ""
		if p.medkit then page.notes="You have a medkit."..(if page.notes=="" then "" else "\n"..page.notes) end
		for slot,sig in s.pings do
			if slot~=tostring(p.slot) then
				local location=U.location(sig.room,sig)
				row(ctx.rules.Marks[sig.slot].."   "..sig.id.."   "..location,if sig.acks[tostring(p.slot)] then "Heard" else "Answer",
					function()ctx.send("Acknowledge",slot,nil,sig.revision)end)
				rows[#rows].revision=sig.revision
			end
		end
		for name,item in s.cargo do
			if item.recallAt then
				local left=math.clamp(math.ceil(item.recallAt-now-1e-6),0,5)
				local who=if item.slot==p.slot then "You" else "Crew "..item.slot
				local due=if left>0 then "return in "..left.." s" else "returning"
				page.notes..="\n"..who.."   "..name.."   /   "..due
			elseif item.stalled and item.slot>0 and item.slot~=p.slot and p.life=="Up" and id=="Card" then
				local at=if item.room~="" then item.room else "Passage"
				row("Recall "..name,at,function()ctx.send("Recall",name)end,"Crew "..item.slot.." has it. Needs two of you.")
				rows[#rows].revision=item.generation
			end
		end
		local function small(...) row(...).small=true end
		if not s.rig then small("Shutters","",nextPage("Board")) end
		if s.lightStamp and s.epoch>1 and id=="Card" then
			small("Three in the light","",nextPage("Route"))
		end
		small("How to play","",nextPage("Guide"))
		small("Settings","",nextPage("Settings"))
		if id=="Card" then small("Put it away","",back) end
		page.foot=if total>1 then U.key(ctx,"E   Tell the crew     Q   Back","A   Tell the crew     B   Back","Tap a job to tell the crew") else ""
		-- Nothing to say, or no way back to point at.
		page.bare=total<=1 or id=="Rejoin"
	elseif id=="Route" then
		local stamp=s.lightStamp
		page.title="Three in the light"
		page.copy="A dare from the last crew. Wind the crank at L03 first. Then lift all three cans from L01, have three different people seat them at L02, and finish the rack before thirty seconds of light run out."
		local reasons={Early="A can moved before the crank did.",Racker="One person seated two cans.",
			Order="The rack ran before the crank.",Expired="The light ran out first."}
		local result=reasons[stamp.reason] or (if stamp.status=="Live" then "The light is on. The rack still needs power." else "Waiting on the crank.")
		if stamp.elapsed then
			local elapsed=("%.1f s"):format(math.floor(10*stamp.elapsed)/10)
			result="Rack done in "..elapsed.."."..(if stamp.status=="Missed" then "\n"..result else "")
		end
		page.notes=result
		row("L02   Rack","Tell the crew",ping("L02"))
		row("Back","",back)
	elseif id=="Board" then
		page.title="Shutters"
		page.copy="Each lever opens one and closes its pair."
		for _,key in {"Alpha","Beta","Gamma","Delta"} do
			for _,letter in {"A","B"} do
				local name=key..letter
				local door=ctx.world.Gates:FindFirstChild(name)
				local leaf=s.doors[name]
				if not door or not leaf then continue end
				local from,to=door:GetAttribute("From"),door:GetAttribute("To")
				row(from.." to "..to,if leaf.open then "Open" else "Shut",ping(from))
			end
		end
		row("Back","",back)
	elseif id=="Radio" then
		page.key="From "..(if p.room~="" and ctx.gui.AbsoluteSize.X<550 then p.room else place(p.room,ctx))
		page.title="Radio"
		page.copy=pinNotice()
		local options=g.pinOptions
		local eligible=options and options.eligible[tostring(p.slot)]
		local prior=eligible and options.previous
		local offered={}
		if eligible then
			for i=1,4 do
				local call=options.calls[tostring(i)]
				if not call or call.expires<=now then continue end
				local code=call.room
				offered[code]=true
				if i==p.slot then
					page.copy="Waiting for a second mark on "..code.."."
				else
					row("Support "..code,ctx.rules.Marks[i].."   "..math.ceil(call.expires-now).." s",function()
						ctx.send("Pin",code) book:open(nil)
					end,"Power goes here next")
					rows[#rows].revision=call.expires
				end
			end
		end
		if prior and prior~=g.primary and not g.pending and not offered[prior] then
			row("Reserve "..prior,"2 marks",function()ctx.send("Pin",prior) book:open(nil) end,
				"Give it back to "..ctx.rules.Rooms[prior])
		end
		for i=1,4 do
			local slot=tostring(i)
			local call=s.pings[slot]
			if i==p.slot or not call or call.acks[tostring(p.slot)] then continue end
			local location=U.location(call.room,call)
			row(ctx.rules.Marks[i].."    "..call.id.."   "..location,"Heard",function()
				ctx.send("Acknowledge",slot,nil,call.revision)
				book:open(nil)
			end)
			rows[#rows].revision=call.revision
		end
		page.signals=#rows+1
		for _,key in ctx.rules.Signals do row(key,"",ping(nil,key)) end
		for i=1,9 do
			local code="L0"..i
			if not ctx.world.Rooms:FindFirstChild(code) then continue end
			row(U.room(code,ctx),"Power",ping(code,"Power"))
			if eligible and not offered[code] and code~=prior and code~=g.primary and (not g.pending or g.pending.room~=code) then
				row("Reserve "..code,"2 marks",function()ctx.send("Pin",code) book:open(nil) end)
			end
		end
		row("Close","",back)
	elseif id=="Keyboard" or id=="Gamepad" then
		local controls=require(script.Parent.BindingPage)
		controls(book,page,row)
	elseif id=="Settings" then
		page.title="Settings"
		local prefs=ctx.settings
		local function toggle(label,k,line)
			row(label,if prefs[k] then "On" else "Off",function()prefs[k]=not prefs[k] end,line)
		end
		for _,pair in {{"Effects","effects"},{"Ambience","ambience"},{"Radio","radio"}} do
			local k=pair[2]
			row(pair[1],(prefs[k]*100).."%",function()prefs[k]=if prefs[k]==0 then 1 else prefs[k]-.25 end)
		end
		local score=math.round((prefs.score or .8)*5)
		row("Chase music",(score*20).."%",function()prefs.score=(if score==0 then 5 else score-1)/5 end)
		row("Radio captions",if prefs.speech==false then "Off" else "On",function()prefs.speech=prefs.speech==false end)
		if ctx.rules.Ears then toggle("Creature hears mic","mic","Only loudness. Voice chat stays on.") end
		if s.night then row("Goal on screen",if prefs.goal==false then "Off" else "On",function()prefs.goal=prefs.goal==false end,"What to do now, in the top left corner.") end
		toggle("Creature captions","subtitles","Writes down the sounds it makes.")
		toggle("Edge warning","tell","A mark at the screen edge when it goes for you.")
		if not s.night then row("Task guide",if prefs.guidance==false then "Off" else "On",function()prefs.guidance=prefs.guidance==false end,"Points to your next job.") end
		row("Name tags",if prefs.tags==false then "Off" else "On",function()prefs.tags=prefs.tags==false end,"Names over your crew.")
		row("Text size",math.floor(100*prefs.scale).."%",function()prefs.scale=if prefs.scale==1.5 then 1 else prefs.scale+.25 end)
		toggle("High contrast","contrast")
		toggle("Reduce motion","reduced","No flicker, shake or strobing.")
		prefs.muted=prefs.muted or {}
		local steps={[-1]="Darker",[0]="Normal",[1]="Brighter",[2]="Brightest"}
		row("Brightness",steps[prefs.brightness or 0] or steps[0],function()
			local n=prefs.brightness or 0
			prefs.brightness=if n>=2 then -1 else n+1
		end,"The whole picture, torch and all.")
		row("Room lights",if prefs.lamps=="Dim" then "Fewer" elseif prefs.lamps=="Full" then "All" else "Auto",function()
			prefs.lamps=if not prefs.lamps then "Dim" elseif prefs.lamps=="Dim" then "Full" else nil
		end)
		toggle("Tap instead of holding","latch")
		toggle("Left-handed buttons","lefty")
		for _,family in {"Keyboard","Gamepad"} do
			local changed=ctx.keys:changed(family)
			row(if family=="Keyboard" then "Keyboard" else "Controller",if changed then "Changed" else "Standard",nextPage(family))
		end
		row("Let the crew shove me",if p.consent then "Yes" else "No",function()ctx.send("Consent")end)
		for slot,v in s.crew do
			if v.connected and v.slot~=p.slot then
				local id=v.userId
				row("Radio   "..v.name,if prefs.muted[slot]==id then "Muted" else "On",function()
					prefs.muted[slot]=if prefs.muted[slot]==id then nil else id
				end)
			end
		end
	elseif id=="Result" then
		-- The receipt can trail the phase by a packet. The words must not.
		local r=s.receipt or {won=s.phase=="Won",count=1,aboard=1,when=now}
		local _,yes,crew=roster(s,ctx)
		local tally=if crew>1 then yes.." of "..crew else ""
		-- Out by the top. The last thing they are told is that, and nobody counts them, or
		-- weighs a lift that everybody has walked out of.
		local walked=s.night~=nil and r.won and ctx.topped==s.epoch
		page.title=if walked then "You got out." else Pages.verdict(r)
		page.won=r.won
		if s.night and not r.won then
			-- The reason on black, what to do about it, and then the lift again. There is nothing
			-- to press.
			page.bare=true
			page.copy=if r.reason=="No crew aboard" or r.cause=="Time" then "" else Pages.advice(if r.reason=="Lift fell" then "Fell" else r.cause,ctx)
		elseif r.won then
			local t=math.floor(r.when)
			page.copy=("%d min %02d s down there."):format(t//60,t%60)
			-- Out of there is not out of the game.
			local home=if s.night then "Done" else "Sign out"
			if s.receiptPending then page.notes=if s.night then "The office has not written it down yet. Try again in a moment."
				else "The office has not confirmed your pay yet. Sign out to check again."
			elseif not s.rig and not walked and (r.gross or r.night) then page.docket=r end
			row(if p.ready then "Waiting for the others" else home,tally,ready)
		else
			page.copy=progress(s)
			row(if p.ready then "Waiting for the others" else "Again",tally,ready)
			row("Leave","",function() book:leave() end)
		end
	end
	return page
end
return Pages
