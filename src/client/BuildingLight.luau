-- Fixed sockets are in world space. The second point is on the receiving
-- surface beyond the thing that casts. Never use an interaction pivot as a mount.
local V,RGB=Vector3.new,Color3.fromRGB
local function spot(at,target,color,range,angle,power)
	return {at=at,target=target,color=color,range=range,angle=angle,power=power,priority=40}
end
local sets={
	-- Under the outer lip of the west rack, clear of the cartons.
	L01={lead=spot(V(-85.65,9.7,-113),V(-80,6,-113),RGB(236,168,86),19,84,.98),
		haze=V(-83,10.4,-110.2)},
	-- Below the sill, behind the two glass cradles and pump.
	L02={lead=spot(V(-3.75,17.35,-104.6),V(-3.1,14.2,-99),RGB(159,198,190),12,92,1.13),
		fedOnly=true,haze=V(-3,16,-100)},
	L04={lead=spot(V(-12.25,6.5,47.4),V(-13.5,0,58),RGB(233,170,96),21,74,1.84),
		haze=V(-12.1,5.5,51.1)},
	L05={lead=spot(V(-12.8,10.3,-22.85),V(-3.7,0,-4),RGB(240,166,84),32,62,1.23),
		haze=V(-10,5,-14)},
	L06={lead=spot(V(99.08,7.54,-4),V(84,0,-4),RGB(239,106,67),22,58,1.46),
		drip=V(79,6,-7),haze=V(92,5,-4)},
	L07={lead=spot(V(86.1,18,74.2),V(81,13,75),RGB(134,171,194),21.5,48,.86),
		cold={center=V(81,16,74),half=V(6,5,6)}},
	L08={lead=spot(V(-88.7,10.7,105.1),V(-92,3.6,105.5),RGB(173,199,191),11,44,.61),
		fedOnly=true,radio=V(-91.6,3.54,105.5)},
	L09={lead=spot(V(-103,21.5,2),V(-107,12.6,2),RGB(255,176,104),21,95,1.25),
		drip=V(-85,18.5,0),sodium=RGB(255,176,104),haze=V(-100,17,1)},
}

-- The passages. One lamp each, at one end, in the colour of the room it stands at: the colour
-- says what comes before the sign can be read. Three or four studs in front of it something hangs
-- (HANG in places/Walks.py) and throws its shadow down the floor. The numbers are final ones.
-- Aim at the far end of the straight: RoomLight keeps the shadow for whoever is near that line.
-- The little that comes back is on the ceiling over the lamp, never beyond the thing that hangs.
local Sodium,Amber,Ember=RGB(255,176,104),RGB(236,160,80),RGB(250,112,56)
local Grey,Tube,Cold=RGB(150,186,172),RGB(112,204,150),RGB(134,172,205)
local steel,worn=RGB(40,41,37),RGB(58,54,42)
local rails={}
for _,id in {"L09_L01","L01_L02","L02_L03","L03_L06","L06_L07","L07_L04","L08_L05","L05_L09","L05_L02",
	"AlphaA","BetaA","GammaA","DeltaB"} do rails[id]=true end
local guards={L09_L01=true,L05_L09=true,L05_L02=true}
local dials={L05_L06=true,L06_L07=true,BetaB=true,GammaB=true}
-- The bright lines are gone. What was a line on the floor is worn paint in the floor now.
local function bare(id)
	local rows={
		{"Guide",hide=true},
		-- What shows of the slab in the joints between the floor sheets is dirt.
		{"Way",tint=RGB(34,33,29)},
		{"Folded edge",tint=worn,gloss=0},
		{"Bullnose",tint=steel,gloss=0},
	}
	-- The yellow boards with the name of a passage. The black ones that name the rooms stay.
	if not id:find("_") then table.insert(rows,{"**/Plate",bright=true,dim=.62}) end
	if dials[id] then table.insert(rows,{"Instrument air/Case/Chart",dim=.5}) end
	if rails[id] then
		table.insert(rows,{"Grip rail",tint=RGB(44,46,43),gloss=.03})
		table.insert(rows,{"Standoff",tint=steel})
	end
	if guards[id] then
		table.insert(rows,{"Ramp services/Trolley guards",tint=RGB(48,47,41),gloss=0})
		table.insert(rows,{"Ramp services/Rail returns",tint=RGB(44,46,43)})
	end
	return rows
end
-- And a breath of the same colour along the whole passage, without a shadow: the walls are just
-- told from the black. The engine takes no square of the way off a lamp, so half a candle does.
local function breath(at,target,color,power)
	local p=at:Lerp(target,.5)
	return {{at=V(p.X,at.Y+(target.Y-at.Y)*.35,p.Z),color=color,
		range=math.clamp((target-at).Magnitude*.75+16,34,56),power=power}}
end
local function walk(id,at,target,color,range,angle,power)
	sets[id]={walk=true,wide=breath(at,target,color,.5),lead={at=at,target=target,color=color,range=range,angle=angle,power=power,
		priority=24,back=.8,round=12,returnAt=at+V(0,1.5,0)}}
end
walk("L09_L01",V(-79,20.2,-27),V(-77.5,7,-80),Sodium,50,78,1.6)
walk("L01_L02",V(-26.6,20.1,-95.2),V(-44.5,6.5,-93.8),Grey,40,80,1.7)
walk("L02_L03",V(48.5,13.9,-95.2),V(31,12.8,-93.8),Ember,46,78,1.9)
walk("L03_L06",V(81.2,7.7,-23),V(79.5,4,-82),Ember,58,74,3.6)
walk("L04_L08",V(-50.5,7.6,83.4),V(-39.5,1.5,69.5),Tube,40,80,2.3)
walk("L08_L05",V(-62.7,7.7,71.5),V(-43.5,1,24),Tube,58,74,3)
walk("L05_L06",V(53.5,7.6,-4.7),V(18,0,-3),Ember,60,80,5)
walk("AlphaA",V(-51,13.3,-81.5),V(-52.8,.5,-49),Amber,44,80,2)
walk("AlphaB",V(-25.4,20.1,-65.9),V(-63,13,-16),Grey,48,76,1.5)
walk("BetaA",V(61,13.3,-81.5),V(59.5,.5,-50),Ember,44,80,1.9)
walk("BetaB",V(55.2,8,11.9),V(50,2.5,17.3),Ember,24,96,.75)
walk("GammaA",V(46.8,20.2,85.6),V(22,13.5,84.2),Cold,34,82,1.8)
-- On the side away from the laundry, so that the wall behind the hanging sheets is lit in stripes.
walk("GammaB",V(35.9,20.2,-62.5),V(37.8,13.5,8),Grey,60,74,5.5)
walk("DeltaA",V(-16.9,18.2,-125.3),V(-13,7,-112),RGB(138,182,178),44,104,5)
walk("DeltaB",V(-82.6,20.1,27),V(-81,.5,67),Sodium,52,78,2.2)
-- This one burns in the rain, over the transformer. No wire of ours goes to it.
sets.DeltaA.weather=true
-- Two shutters close behind the lamp. What comes back there would wash out the shadow on them.
sets.GammaA.lead.back,sets.GammaA.lead.round=.3,8
sets.BetaB.lead.back,sets.BetaB.lead.round=.25,8
sets.BetaB.wide[1].power=.3
-- What comes back stays in the passage. The canvas behind the door of Maintenance is a black wing.
sets.L05_L06.lead.returnAt=V(49.5,9.1,-4.7)
sets.L05_L06.wide[1].at,sets.L05_L06.wide[1].range=V(30,5.4,-3.5),27
-- Up these four one sees the light of the room above, and nothing else burns on the way. Their
-- lamp is dead. It still hangs there, black in front of that light. What falls down the ramp has
-- the colour of the room it comes from.
local function dead(id,at,target,color)
	sets[id]={walk=true,wide=breath(at,target,color,.45),lead={at=at,target=target,color=Grey,range=8,angle=70,power=0,priority=0}}
end
dead("L06_L07",V(74.3,19.9,52.5),V(74.8,9,42),Cold)
dead("L07_L04",V(45.8,19.9,62.2),V(35,9,62.8),Cold)
dead("L05_L09",V(-61.8,19.9,4.8),V(-51,9,4.2),Sodium)
dead("L05_L02",V(-1.8,19.9,-57.8),V(-1.2,9,-47),Grey)
for id,set in sets do
	if set.walk then set.dress=bare(id) end
end
sets.L09_L01.cold={center=V(-77,17,-37),half=V(6,6,12)}
sets.GammaB.cold={center=V(37.8,17,-25),half=V(6,6,35)}

-- Behind the engine, low, and hardly there. Until somebody turns the wheel it is only enough
-- to know that there is something big in the way.
sets.L03={ember=true,lead=spot(V(78.8,9.3,-110.5),V(70,9.2,-118.5),RGB(206,44,26),24,96,.42)}

-- Set the shadow and its return together. The rack, glass and radio
-- have very different distances to the wall that receives the spill. The last word was
-- had by standing in the rooms: a half to two thirds of what is seen there is black.
local rooms={
	-- Key multiplier, return brightness, return reach, reflected colour.
	L01={5,2.45,24,RGB(239,188,122)},
	L02={1.7,1.75,24},
	L03={3.4,2.5,25,RGB(227,103,68)},
	L04={1.4,1.8,24},
	L05={4.4,4.1,31,RGB(237,182,114)},
	L06={2.4,1.25,26,RGB(242,154,109)},
	L07={.98,.81,24},
	L08={4.2,3.7,20.5},
	L09={1.3,1.17,30},
}
-- Carry the sill light along the bench and the radio light past the desk.
sets.L02.lead.returnAt=V(1,17,-94)
sets.L08.lead.returnAt=V(-76,8,101)
for id,setting in rooms do
	local lead=sets[id].lead
	lead.range=math.min(60,lead.range*1.6)
	lead.power*=setting[1]
	lead.back,lead.round,lead.returnColor=setting[2],setting[3],setting[4]
end
return sets
