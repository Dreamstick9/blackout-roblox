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
	case="not worth it",lift="lights go at the end. breathe when IT does"}
-- The long night. The one thing to do next, and where. Nobody is told how much
-- comes after it.
local keepPower="Keep the power on the Loading Bay."
local sendPower="Send the power to the Loading Bay."
local startLift=" Last one in, slide the gate shut to start. Stay inside for twenty seconds."
Pages.task={
	fuse1="The day shift hid the generator's two fuses in the drawers. Their notes say where the first fuse isn't.",
	fuse2="One more fuse. The tag on the first one says which room.",
	seat1="Fit both fuses in the fuse box in the Generator room. Slide them in slowly.",
	seat2="One more fuse to fit in the fuse box in the Generator room.",
	third1="Turn the big wheel in the Generator room by hand. Keep hold of it and it goes round. Let go when you hear it coming.",
	third2="Keep the big wheel going. What you have done so far will not slip back.",
	third3="Last third. While the wheel roars, it hunts by touch. After three quiet seconds it hears you again.",
	digits="The lab needs a chemical locked up in Medical. Dee is still reading out the code, on the radio in Security. Any power board will light that room.",
	code="The chemical is in the cabinet in Medical. Turn its little wheels to the code. Then pull the latch.",
	glass="Carry the chemical to the Laboratory. Keep it level.",
	rack="Send the power to the Laboratory. Pump the rack there and hold the needle in the black.",
	key="Day shift locked the pump in the Laboratory. Hollis has the key. The wash room is in the passage from the Laboratory to Medical.",
	caged="The fans are jammed. It has been living behind them. There is a cage for it in the Main Hall, and it goes to a ringing clock.",
	again="It got out. Shut it in again. The cage in the Main Hall, and a ringing clock at the back of it.",
	vane="Turn the small red wheel in the Cafeteria until the whistling stops.",
	fan="Turn the fan by hand in Maintenance. The same as the big wheel.",
	band="It needs the foreman's wristband. Marsh is wearing it, and he sleeps in Medical.",
	lift=keepPower..startLift,
}
-- The Climb. Nobody reads this in the middle of it. It is for whoever comes back in
-- half way, and it is the only sheet that tells anybody to make a noise.
Pages.climb={
	says="It is on the lift with you.",
	task="Keep it out. Mend what it breaks. Get to the top.",
	scrawl="it KNOWS. be loud",second="never mind quiet. be quick",
}
-- A lamp in the wrong place undoes two of those, and looks like help.
Pages.lit={
	L05="It won't go into a lit room. Send the power somewhere else.",
	L07="He won't sleep in a lit room. Send the power somewhere else.",
}
-- says is the top of the sheet: what happened here, how far it has got and how it
-- ends. short is what is left of an act once somebody has put a line through it, and
-- the other two are what the people before you scratched beside it. From the third on
-- they say where. later is what they wrote further down, once the fact it is under has
-- been dealt with: nobody wants sending back to the radio with the code in their hand.
Pages.night={
	{short="The fuses",says="Day shift stopped answering at 21:40, and none of them has come back up. The power is out. The lift brings you home once the generator runs, the lab has tested the air and the fans move it.",
		scrawl="it can't see",second="when it stops, you stop"},
	{short="The wheel",says="The fuses are in. Get the generator, the lab and the fans running, and the lift will bring you home.",
		scrawl="LET GO of it",second="it comes for the wheel. not for you"},
	{short="The code, the chemical",says="The generator is running, but it can only light one room at a time. The lab and the fans are next, and then the lift will bring you home.",
		scrawl="Dee's radio. Security",second="two voices. turn it down, see who's still talking",
		later={{"glass","hold it in the black","it hears the pump"},{"digits","cabinet. Medical","don't run with it"}}},
	{short="The fans",says="The generator and the lab are running. Get the fans going and the lift will bring you home.",
		scrawl="cage. Main Hall",second="it goes to a clock. don't get shut in",
		later={{"caged","it won't stay in there","count the blows"}}},
	{short="The wristband",says="Everything is running, and the lift still will not move.",
		scrawl="he sleeps in Medical",second="keep your light off him. move when he breathes OUT"},
	{short="Up",says="Everything is running and you have the wristband. That is all of it.",
		scrawl="breathe when IT does",second="that isn't Dispatch"},
}
-- After a while nobody is proud any more. The same words as Voice has for it, less
-- what he says about how to move a hand: hands go by themselves now.
Pages.plain={
	fuse1="Listen to me. The first fuse is in {room}.",fuse2="Listen to me. The second fuse is in {room}.",
	seat1="The fuse box, in the Generator room. Slide it in. Don't rush it.",seat2="Now the other fuse. Same again, same fuse box.",
	third1="When it comes to the door, let go, and stand still.",
	third2="If the ticking stops, it hasn't gone. It's waiting. Stay still till it starts again.",
	third3="Keep the generator between you and it.",
	set="Send the power to Security. Take hold of the radio, find her voice, and turn it up.",
	digits="The code is {code}.",code="The code is {code}. The cabinet's in Medical.",
	glass="Walk it over to the lab. Turn slowly, and stop slowly.",rack="Keep pumping till the needle's in the black. Hold it there till it stays.",
	key="Wipe the glass over the basins. The names are under the mist.",
	caged="Put the clock at the back of the cage, and set it ringing. When that thing walks in, drop the gate.",
	vane="Go to the Cafeteria. Turn the red wheel, slowly. When the whistling stops, leave it.",fan="Same as the big wheel.",
	band="Only move while he's breathing out. When he breathes in, stop.",lift="Breathe out when it breathes out. Nothing else matters.",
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
	"You'll hear him breathing. Let yours out while he lets his out.",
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
	Ran="You ran.",Walked="It heard you walking.",Breathed="It heard you breathe.",Gasped="You ran out of breath.",
	Wound="It heard you wind the torch.",Threw="It heard where you threw from.",Worked="It heard you working.",
	Asked="It heard you on the radio.",Touched="You were in its way.",Hid="It heard you in there.",
	Kicked="It heard you kick a can.",SetOpened="It heard the lost set open.",
	-- In the lift it had no need to hear anybody.
	ClimbDoor="You stood too near the gap.",ClimbThrough="It got through the gate.",ClimbHatch="Nobody shut the hatch.",
	ClimbChase="It was faster than you.",ClimbLeft="The gate shut without you.",ClimbBand="You held on to the wristband.",
	ClimbSill="The wristband never made it out.",Fell="The lift fell.",
}
local together={
	Ran="Somebody ran.",Walked="It heard somebody walking.",Breathed="It heard somebody breathe.",Gasped="Somebody ran out of breath.",
	Wound="It heard a torch being wound.",Threw="It heard where that was thrown from.",Worked="It heard you all working.",
	Asked="It heard the radio.",Touched="Somebody was in its way.",Hid="It heard somebody in there.",
	Kicked="It heard somebody kick a can.",SetOpened="It heard the lost set open.",
	ClimbDoor="Somebody stood too near the gap.",ClimbThrough="It got through the gate.",ClimbHatch="Nobody shut the hatch.",
	ClimbChase="It was faster than all of you.",ClimbLeft="The gate shut without them.",ClimbBand="Somebody held on to the wristband.",
	ClimbSill="The wristband never made it out.",Fell="The lift fell.",
}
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
	return (if r.count>1 then together else alone)[r.cause] or "It heard you."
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
-- The first thing in this act that is still to do. The server knows better, when
-- something that was done has come undone.
local ACTS={{"fuse1","fuse2","seat1","seat2"},{"third1","third2","third3"},{"digits","code","glass","rack"},{"caged","vane","fan"},{"band"},{"lift"}}
local function nextUp(night)
	if night.task then return night.task end
	for _,name in ACTS[night.act] or {} do if not night.facts[name] then return name end end
	return nil
end
-- After a miss the cage stays in Open, starting from the floor,
-- until the last tooth seats the pin and Open starts again from the top.
local function needsHaul(night)
	local cage=night.cage
	return cage and cage.phase=="Open" and cage.from==0
end
-- Only send them back if the glasses already on the way or set down
-- outside Medical cannot fill the remaining cradles.
local function needsMedical(ctx)
	local rack=ctx.state.night.rack
	if not rack or not rack.open then return false end
	local needed=rack.need-rack.seated
	local rules=ctx.rules
	local useful=rules.Glass.Useful*rules.Glass.Eighths
	local stocked=false
	for id,item in ctx.state.cargo or {} do
		if not rules.isGlass(id) or not item.level or item.level<useful then continue end
		if item.state=="Loose" and item.room=="L07" then
			stocked=true
		elseif item.state=="Hand" or item.state=="Loose" then
			needed-=1
		end
	end
	return stocked and needed>0
end
local function orders(ctx,count)
	local night,primary,lift=ctx.state.night,ctx.state.grid.primary,ctx.state.lift
	local task=nextUp(night)
	local words=if task then Pages.task[if task=="caged" and night.facts.caged then "again" else task] else sendPower..startLift
	-- What is so, and not what to do about it.
	if night.cylinders and night.cylinders.open then words="The wheel goes round and the needle only jumps. Something on that engine is letting its breath out."
	elseif night.knife and night.knife.on then words="The engine runs, and nothing is lit." end
	if task=="lift" then
		words=if lift and primary=="L09" then keepPower else sendPower
		if lift and lift.armed then
			if lift.gate then words..=" Last one in, slide the gate shut." end
			words..=if ctx.me.life=="Up" and not ctx.me.aboard then " Head for the lift." else " Stay inside the lift."
		elseif lift and lift.count and lift.count>1 and lift.aboard<lift.count then
			words..=if lift.starterWait or lift.barred then " Wait for everyone. Slide the gate shut."
				else " Wait for everyone or pull the lever to start short. Slide the gate shut."
		else words..=startLift end
	end
	if task=="glass" and night.rack and night.rack.need==2 then
		local left=night.rack.need-night.rack.seated
		words=(if left==2 then "Two glasses" else "One more glass").." to the Laboratory. Keep level."
	elseif task=="glass" and count>=2 then
		words="Keep it level to the Laboratory. Creep, or light a friend's glass."
	end
	if task=="glass" and needsMedical(ctx) then words="Glass in Medical. "..words end
	if task=="digits" and count>=2 then
		local heard=night.dial and night.dial.heard or "----"
		words=(if primary=="L08" then "" else "Power Security. ").."Security radio. Medical cabinet. Hold a wheel. It clicks twice at two numbers."
			..(if count>=3 then " A hand on the latch quiets it." else "").."\n"
			..table.concat(heard:gsub("-","_"):split("")," ")
	end
	if task=="rack" and count>=2 then words="Power the Laboratory. Pump into the black. Two knocks, let go." end
	-- The job is still "key" until the lock comes off, even after a lift return.
	if task=="key" and night.wash and night.wash.key then
		words="We've got the key. Take the lock off the pump in the Laboratory."
	end
	if task=="caged" and needsHaul(night) then words="Main Hall winch. Haul chain." end
	-- Whoever heard it wrote it down.
	if night.code and not night.facts.code then words..="\n"..table.concat(night.code:split(""),"  ") end
	local lit=night.lit and Pages.lit[night.lit]
	return if lit then words.." "..lit else words
end
-- As he says them. A board has no room for the rest of it.
local where={L02="the Laboratory",L03="the Generator room",L04="the Cafeteria",L05="the Main Hall",L09="the Loading Bay"}
local function plainly(ctx,plain)
	if plain and plain.fact=="set" and ctx.state.grid.primary=="L08" then return nil end
	local words=plain and not plain.asked and Pages.plain[plain.fact]
	if words and plain.fact=="caged" and needsHaul(ctx.state.night) then return nil end
	if words and plain.fact=="key" then
		local wash=ctx.state.night.wash
		if wash and wash.key then return nil end
		if wash and wash.hollis then words="Feel in the water under Hollis's name." end
	end
	if words and plain.tray then words="Take the first fuse from the open drawer in {room}." end
	if words and plain.recover then
		words=if plain.passage then "Pick up the fuse in the passage by {room}." else "Pick up the dropped fuse in {room}."
	end
	if words and plain.search then words="Try the shut drawer in {room}." end
	if not words then return nil end
	return (words:gsub("{room}",where[plain.room] or ctx.rules.Rooms[plain.room] or "here"):gsub("{code}",plain.code or "gone"))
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
				.."Drag to look. Tap Order for the work order.\n"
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
				..cap("Card").." work order."..(if mode=="Keyboard" then "  "..cap("Settings").." settings." else "")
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
		-- Who sent for them and why, then one thing to do. What is behind them has a
		-- line through it, and nobody is told how much is in front.
		local night=s.night
		local act=Pages.night[night.act] or Pages.night[1]
		page.key=if g.pending then "Power moving to "..(ctx.rules.Rooms[g.pending.room] or g.pending.room) else "For the relief crew"
		page.calm=not g.pending
		page.title=if id=="Rejoin" then "Back on duty" else Pages.sheet.title
		local _,_,count=roster(s,ctx)
		local lead=if id=="Rejoin" then "Relief crew." else act.says
		local climb=climbing(s)
		if climb then act,lead=Pages.climb,Pages.climb.says end
		local band=s.cargo and s.cargo.Band
		if night.act==6 and not climb then
			if l.armed then lead="The lift is armed."
			elseif band and band.slot==0 and (band.state=="Loose" or band.state=="Settling") then
				lead="Wristband on the floor. "..(ctx.rules.Rooms[band.room] or "Passage").."."
			end
		end
		if id=="Rejoin" then
			if p.session==1 then page.title="You're late" end
			if not climb then lead..=" It's blind. It hears everything." end
			local friends={}
			for slot=1,4 do
				local mate=s.crew[tostring(slot)]
				if mate and mate.connected and mate.slot~=p.slot then
					local room=if mate.aboard then "lift" else ctx.rules.Rooms[mate.room] or "passage"
					table.insert(friends,short(mate.name).." — "..room)
				end
			end
			if #friends>0 then lead..="   "..table.concat(friends,"   ") end
		end
		local hands=count
		if night.act==3 then
			hands=0
			for _,mate in s.crew do
				if mate.connected and mate.life=="Up" then hands+=1 end
			end
		end
		page.copy=lead.."\n\n"..(if climb then Pages.climb.task else orders(ctx,hands))
		-- The last listener still has the numbers their friends wrote down.
		if night.act==3 and hands==1 and count>1 and nextUp(night)=="digits" and night.dial and night.dial.heard then
			page.copy..="\n"..table.concat(night.dial.heard:gsub("-","_"):split("")," ")
		end
		local help=not climb and plainly(ctx,night.plain)
		if help and night.plain.recover then
			page.copy=lead.."\n\n"..help
		elseif help then page.copy..="\nDispatch:  "..help end
		page.scrawl,page.second=act.scrawl,act.second
		if night.act==6 and l.heavy and not climb then
			page.scrawl,page.second="too heavy","aim out. hold Drop on the band"
		end
		for _,note in act.later or {} do
			if night.facts[note[1]] and night.task~=note[1] then page.scrawl,page.second=note[2],note[3] break end
		end
		if id=="Rejoin" then row("Acknowledge","",ready) end
		for i=1,night.act-1 do
			local entry=row(Pages.night[i].short,"",function() end)
			entry.done=true
		end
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
		page.notes=found(s)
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
		toggle("Creature captions","subtitles","Writes down the sounds it makes.")
		toggle("Edge warning","tell","A mark at the screen edge when it goes for you.")
		if not s.night then row("Task guide",if prefs.guidance==false then "Off" else "On",function()prefs.guidance=prefs.guidance==false end,"Points to your next job.") end
		row("Text size",math.floor(100*prefs.scale).."%",function()prefs.scale=if prefs.scale==1.5 then 1 else prefs.scale+.25 end)
		toggle("High contrast","contrast")
		toggle("Reduce motion","reduced","No flicker, shake or strobing.")
		prefs.muted=prefs.muted or {}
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
			-- The reason, on black, and then the lift again. There is nothing to press.
			page.bare=true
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
