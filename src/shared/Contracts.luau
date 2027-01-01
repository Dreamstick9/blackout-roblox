--!strict
-- Display IDs are never used as user IDs. The server validates all requests.
export type CrewMark = {slot:number, name:string, life:string, ready:boolean, ballot:number?, connected:boolean, room:string}
export type Hold = {id:string, start:number, finish:number}
export type Transfer = {slot:number, room:string, at:number}
export type Intent = {session:number, epoch:number, seq:number, action:string, id:string?, value:string?, revision:number?, aim:Vector3?}
local Contracts = {
	Ears=false,
	Version = 8, Deadline=7200, Launch=20, Reach=6, CrewReach=5, CrewSize=4, Advance=100,
	Walk=14,Sprint=21,Carry=10,Crouch=7,Down=4,Drag=8,GlassCrouch=5,
	NudgeHold=.35,
	-- Breath, wind and light. The client extrapolates these from edges.
	-- Lungs let go of before they are empty are silent for Rest seconds and fill at AirWith
	-- for as long. Nobody has to wait for its breath to do that.
	Air=8, AirGain=.9, AirWith=3, Rest=2, Forgive=.2, Beside=14,
	-- Legs. SprintAir is how many seconds somebody runs for from rested, in any act. A moment
	-- after they stop, SprintPause, it starts to come back: all of it in SprintWalk seconds on
	-- the move, and in SprintStill standing or low. Letting go short of empty costs nothing
	-- more. Run right down, they walk until WindedUntil of it is there again. With that thing
	-- after them there is SprintPush more, once, as the last PushAt of it goes.
	SprintAir=9.5, SprintPause=.5, SprintWalk=6, SprintStill=4, WindedUntil=.25, SprintPush=1.5, PushAt=1,
	-- A full charge is five minutes of light. A torch is for walking by, not a clock.
	CellLife=300, WindTime=2.6, WindBeat=.5,
	-- How wide and how far a good torch carries. Who is asked whether somebody can see a
	-- thing by their torch has to ask with the same numbers the light is drawn with.
	Beam=table.freeze({Angle=62,Range=75}),
	Blows=5, FinaleDark=14,
	-- Range minus route loss must reach Hearing (8) at the creature's ear.
	Noise=table.freeze({
		Crouch=0, CrouchWet=12, Walk=22, WalkWet=30, Sprint=46,
		Breath=19, LowBreath=14, Winded=24, Locker=11, Gasp=30, Wind=26, Ask=34, Hide=14,
		Drawer=18, Machine=64, Tin=58, Decoy=66,
		-- Each other pair of feet walking within WalkNear adds WalkMate.
		WalkMate=6, WalkMost=40, WalkNear=14,
		Bang=44, Clink=24, Smash=58, SetDown=14,
	}),
	BangAgain=4,
	-- Hands: hold, and it works. HaulPath reads these at both ends, and Hands.md is
	-- the page they are from. Seconds, travels, laps and studs, and loudness.
	Hands=table.freeze({
		-- Words a second about one hand, seconds between two noises, and between two words
		-- about one thing. A hand nobody has heard from for Stale stops, and after Gone it is
		-- off. Step is how far feet go before that is walking off.
		Rate=4, Beat=.25, Show=.1, Stale=1.2, Gone=5, Step=.8,
		-- A hand is at its pace in Start, and in or out of a hurry in Ramp. Late is the most
		-- a word may have been held up, and is made good.
		Start=.1, Ramp=.2, Late=.3,
		-- Seconds from nought to done for one quiet pair of hands and for one that hurries,
		-- by the name of the handle, or else by what kind of thing it is. share is how much of
		-- the way they are for when that is not all of it, and laps is laps a second. rush is
		-- in a hurry whatever anybody presses, and stroke goes to and fro for as long as it is
		-- held. Anything here can be said in haul:add as well, and that comes first.
		Things=table.freeze({
			Slide=table.freeze({seconds=4,hurried=1.4}),
			Trace=table.freeze({seconds=5.5,hurried=2.2}),
			Wheel=table.freeze({seconds=30,hurried=14}),
			Dial=table.freeze({seconds=12,hurried=4.5}),
			GlassSeat=table.freeze({seconds=4.5,hurried=2}),
			Strap=table.freeze({seconds=3.5,hurried=1.5,share=1/3}),
			BayGate=table.freeze({seconds=4,hurried=1.6}),
			Winch=table.freeze({seconds=.45,hurried=.45}),
			Reagent=table.freeze({seconds=1.2,hurried=.6}),
			RackPump=table.freeze({seconds=1.2,hurried=.5,stroke=true}),
			-- Both of these are for a gain of 1. Alone the great wheel has a third of that and
			-- the fan five sixths, which makes 8 and 4 a third for either of them. Nothing that is
			-- only turning takes one pair of hands longer than 25 seconds in all.
			Crank=table.freeze({seconds=8,hurried=4}),
			Fan=table.freeze({seconds=20,hurried=10}),
			Climb=table.freeze({seconds=.4,hurried=.4,laps=1.9,rush=true}),
			ClimbHatch=table.freeze({seconds=1,hurried=1,rush=true}),
		}),
		-- Mate is what a second pair of hands is worth. A catch ticks for the last Near of the
		-- way to it, and a quiet hand stands on it for Snag. Noise is any hand in a hurry, and
		-- it is a yank to the night, like the catch it goes through. What is in a drawer can be
		-- seen from Hint on.
		Slide=table.freeze({
			Mate=1.5, CatchFrom=.35, CatchTo=.65, Near=.10, Snag=1/3, Hint=.10,
			Noise=40, Yank=46,
		}),
		-- Rate is laps a second. Let go of, it runs down in Coast and takes nothing along.
		Wheel=table.freeze({
			Rate=.5, Mate=1.8, Push=.3, Coast=.8, Ratchets=3,
			Hum=44, HumFull=.5, Knock=56,
		}),
		-- Within Near of the right place it goes at Slow, and dead on it stays for Rest. Let go
		-- of in there it falls onto it in Fall. Seconds between two clicks of a wheel with
		-- numbers on, and how long one of them takes.
		Dial=table.freeze({Mate=1, Near=.05, Slow=1/3, Rest=1, Fall=.25, Click=.5, Quick=.2, Turn=.16}),
		-- Pace is what the straps on the bed measure a pull by.
		Trace=table.freeze({Mate=1, Length=1.6, Sections=3, Pace=.15}),
	}),
	-- Tilt is how hard the arms were made to change their mind over a fifth of a
	-- second, plus how fast the body turned, plus a run. At a walk, round a corner,
	-- setting off, pulling up and looking about all stay near or under Level. Past it
	-- the loss goes up with the square, so it is a run, a spin or a dead stop from
	-- either that empties it. Looking over a shoulder and back is not a spin: it takes Round
	-- degrees one way without a stop. Under Useful there is no point in carrying it on.
	Glass=table.freeze({Over=.2,Push=17,Turn=300,Round=360,Fast=13,Run=6,Level=1,Most=1.5,Spill=.6,Beat=.5,Eighths=8,Useful=.5,Still=.6}),
	Rooms={
		L01="Storage",L02="Laboratory",L03="Generator",
		L04="Cafeteria",L05="Main Hall",L06="Maintenance",
		L07="Medical",L08="Security",L09="Loading Bay"
	},
	Wages=table.freeze({Generator=150,Chemicals=200,Ventilation=150,Case=400,Crew=200}),
	Marks={"●","▲","Ⅱ","✚"},
	Signals={"Here","Danger","Power","Carry","Help","Wait"},
	Order={"Wedge","Decoy","Battery","Adrenaline","Detector"},
	Stock={
		Wedge={name="Door wedge",cost=75,max=2,hint="Lock a closed shutter for 12 s"},
		Decoy={name="Noise decoy",cost=100,max=2,hint="Throw to draw a search away"},
		Battery={name="Emergency cell",cost=150,max=2,hint="Protect one room for 10 s"},
		Adrenaline={name="Adrenaline",cost=200,max=2,hint="Sprint with a load for 8 s"},
		Detector={name="Motion detector",cost=300,max=1,hint="Three directional scans"},
	},
}
-- One-way contact with planted forearms, shared by the local movement
-- preview and accepted server travel. Never pull someone forward, trap a
-- side exit or turn a shoulder already behind the line into a new hit.
function Contracts.brace(origin: Vector3, heading: Vector3, from: Vector3, move: Vector3): Vector3?
	local d = from-origin
	local forward, closing = d:Dot(heading), -move:Dot(heading)
	if closing<=.00001 or forward<0 or forward-closing>=1.68 or math.abs(d.Y-1.4)>2.5 then return nil end
	local allowed = math.max(0,forward-1.68)
	local cross = d+move*(allowed/closing)
	if math.abs(cross:Dot(Vector3.yAxis:Cross(heading)))>1.38 then return nil end
	local lateral = move+heading*closing
	-- Scale elevation on an incline with the horizontal step that survives.
	local adjusted = lateral-heading*allowed
	local flat = Vector3.new(1,0,1)
	local ratio = math.min(1,(adjusted*flat).Magnitude/math.max(.00001,(move*flat).Magnitude))
	return adjusted*flat + Vector3.yAxis*(move.Y*ratio)
end

-- Full to the brim and open at the top. The only load worth crouching with.
function Contracts.isGlass(id: string?): boolean
	return id~=nil and string.match(id,"^Glass%d*$")~=nil
end

-- How fast a body may go. The server counts by this, and their own machine moves by it from
-- the moment a key goes down, so both come to the same number from the same things.
-- velocity is what they do over the floor, and look is where the body faces.
function Contracts.pace(p: any, climbing: boolean, boosting: boolean, velocity: Vector3, look: Vector3): number
	if p.life=="Dead" or p.life=="Grabbed" or p.pulledBy or p.vault or p.hide or p.waking then return 0 end
	if p.life=="Down" then return Contracts.Down end
	if p.drag then return Contracts.Drag end
	if p.crouch then return if p.hand then Contracts.GlassCrouch else Contracts.Crouch end
	-- It weighs nothing, and the one who has it is the one who is wanted.
	if p.hand and not boosting and not (p.hand=="Band" and climbing) then return Contracts.Carry end
	if p.sprint and not p.winded and (velocity.Magnitude<1 or look:Dot(velocity.Unit)>.08) then return Contracts.Sprint end
	return if p.hand and not climbing then Contracts.Carry else Contracts.Walk
end
-- brush is what running into that thing leaves them for a moment, if anything. Nothing else is
-- slower than a walk, and being out of breath is a walk in every act.
function Contracts.wanted(p: any, climbing: boolean, boosting: boolean, brush: number?,
	velocity: Vector3, look: Vector3): number
	local want=Contracts.pace(p,climbing,boosting,velocity,look)
	return if brush then math.min(want,brush) else want
end
-- Into a run and out of one again takes a moment. Nothing else does.
function Contracts.ramp(speed: number, want: number, dt: number): number
	if want==Contracts.Sprint or speed>Contracts.Walk and want==Contracts.Walk then
		return speed+math.clamp(want-speed,-dt*40,dt*35)
	end
	return want
end
-- What the legs are doing. speed is how fast they may go and moving is how fast they do go. Any
-- part of a second over a walk is a run, so short presses are not a cheaper way to run.
function Contracts.gait(speed: number, moving: number, low: boolean): string
	if moving<1.5 then return "Still" end
	return if speed>Contracts.Walk+.05 then "Run" elseif low then "Still" else "Walk"
end
-- One step of somebody's legs. The server counts by this, and their own machine draws and walks
-- by it from the moment the key goes down. chased is for the server alone to say.
export type Legs = {wind:number, rest:number, winded:boolean, push:boolean}
function Contracts.tire(legs: Legs, dt: number, gait: string, chased: boolean)
	local full=Contracts.SprintAir
	local wind=legs.wind
	if gait=="Run" then
		legs.rest=Contracts.SprintPause
		if legs.winded then wind=0
		else
			wind-=dt
			if chased and not legs.push and wind<=Contracts.PushAt then
				legs.push=true
				wind=math.max(0,wind)+Contracts.SprintPush
			elseif wind<=0 then wind,legs.winded=0,true end
		end
	else
		local over=math.max(0,dt-legs.rest)
		legs.rest=math.max(0,legs.rest-dt)
		wind=math.min(full,wind+over*full/(if gait=="Still" then Contracts.SprintStill else Contracts.SprintWalk))
		if legs.winded and wind>=full*Contracts.WindedUntil then legs.winded=false end
		-- There is another one in them once all of it is back and nothing is after them.
		if wind>=full and not chased then legs.push=false end
	end
	legs.wind=wind
end
-- The same from an edge in a row. windAt is when it began to go, or begins to come back.
type Spent = {wind:number?, windAt:number?, gait:string?}
function Contracts.windLeft(row: Spent, now: number): number
	local full=Contracts.SprintAir
	local wind,since=row.wind or full,math.max(0,now-(row.windAt or 0))
	if row.gait=="Run" then return math.max(0,wind-since) end
	return math.min(full,wind+since*full/(if row.gait=="Still" then Contracts.SprintStill else Contracts.SprintWalk))
end
-- Level hands can go down slowly, and so can hands on something fixed. busy is a hold of any
-- other kind.
function Contracts.canCrouch(p: any, busy: boolean): boolean
	return p.life=="Up" and not p.drag and not p.vault and not busy and (not p.hand or Contracts.isGlass(p.hand))
end

-- Stable instance keys travel over the wire. Spare stock from a drawer
-- uses the same short name as the pieces already set out on the floor.
function Contracts.loadName(id: string): string
	if string.match(id,"^Tin%d+$") then return "Tin" end
	if string.match(id,"^Block%d+$") then return "Rubber stop" end
	if Contracts.isGlass(id) then return "Chemical glass" end
	if id=="Bowl" then return "Steel basin" end
	return id
end
-- A carried object leaves deliveries and standing handoffs available.
-- Rescue prompts can still name the person before a carrier sets it down.
-- A slot takes the very thing that is in the hand, so it says which one.
function Contracts.needsFreeHands(kind: string, life: string?, key: string?, hand: string?): boolean
	if kind=="Haul" and key~=nil and key==hand then return false end
	return kind=="Panel" or kind=="Drawer" or kind=="Lever" or kind=="Work" or kind=="Hide" or kind=="Haul"
		or kind=="Crew" and life=="Down"
end
-- One reading of an edge for both ends of the wire. Seconds of breath left,
-- then torch charge from 0 to 1, at the given attempt time.
-- airTo is when the quiet after letting go is over. Until then nobody hears them, the air
-- comes back at AirWith, and at the ordinary pace after.
type Lungs = {breath:boolean?, air:number?, airAt:number?, airTo:number?}
function Contracts.airLeft(row: Lungs, now: number): number
	local from=row.airAt or 0
	local since=math.max(0,now-from)
	local air=row.air or Contracts.Air
	if row.breath then return math.max(0,air-since) end
	local with=math.clamp((row.airTo or 0)-from,0,since)
	return math.min(Contracts.Air,air+with*Contracts.AirWith+(since-with)*Contracts.AirGain)
end
-- Seconds of its out-breath still to come, `since` seconds into a breath of
-- cycle seconds that ends in out seconds of it. Forgiven a little either side.
function Contracts.outLeft(since: number, cycle: number, out: number): number
	if cycle<=0 or out<=0 then return 0 end
	local t,slack=since%cycle,Contracts.Forgive
	if t<=slack then return slack-t end
	return if t>=cycle-out-slack then cycle-t+slack else 0
end
-- How long letting go is silent: as long as it takes to fill up again, and Rest at the
-- most. A tap is worth nothing, because there is nothing to fill. `left` is from outLeft, and
-- can only make it longer.
function Contracts.restFor(air: number, left: number): number
	return math.max(left,math.min(Contracts.Rest,(Contracts.Air-air)/Contracts.AirWith))
end
-- Nobody hears lungs that are held, or that have just been let go of in time.
function Contracts.quiet(row: Lungs, now: number): boolean
	return row.breath==true or (row.airTo or 0)>now
end
-- The row after somebody lets go. Both ends of the wire write this one down, so the lungs on
-- the screen are the ones that count.
function Contracts.letGo(row: Lungs, now: number, left: number): Lungs
	local air=Contracts.airLeft(row,now)
	local rest=Contracts.restFor(air,left)
	return {breath=false,air=air,airAt=now,airTo=if rest>0 then now+rest else 0}
end
type Torch = {lamp:boolean?, winding:boolean?, cell:number?, cellAt:number?, torch:string?}
function Contracts.cellLeft(row: Torch, now: number): number
	local since=math.max(0,now-(row.cellAt or 0))
	local cell=row.cell or 1
	if row.winding then cell+=since/Contracts.WindTime
	elseif row.lamp then cell-=since/Contracts.CellLife end
	return math.clamp(cell,0,if row.torch=="Cracked" then .5 else 1)
end
-- A vote names the choice shown on one hook. Acknowledging a replacement
-- character depends only on its generation, even when another player joins.
function Contracts.approval(me: {ready:boolean, rejoining:boolean?, ballot:number?, session:number},
	action:string,id:string?,value:string?,revision:number?): (string?,number?)
	if action=="Ready" and me.rejoining then return "Ack",me.session end
	if action=="Buy" then return value,me.ballot end
	if action=="Ready" or action=="Return" or (action=="Practice" and id=="Ready") then
		return if me.ready then "Off" else "On",me.ballot
	end
	return value,revision
end
-- After checking epoch and sequence, apply one State packet. Callers start
-- with a fresh image on every full baseline. No edits to previously sent rows.
function Contracts.merge(state: {[string]: any}, packet: {[string]: any})
	for key,value in packet do
		if key=="crew" and not packet.full then
			local crew=table.clone(state.crew)
			for slot,row in value do
				if row.controlsOnly then
					-- A short row lists only what it replaces. Losing an
					-- optional value always arrives as a whole row.
					local nextRow=table.clone(crew[slot])
					for field,v in row do
						if field~="controlsOnly" then nextRow[field]=v end
					end
					crew[slot]=nextRow
				else crew[slot]=row end
			end
			state.crew=crew
		else
			state[key]=value
		end
	end
end
return table.freeze(Contracts)
