--!nonstrict
-- What is on the speakers, and when. Every night has the ten of the spine in it, in this
-- order, whatever the crew does and however often they are sent back: eight on the walls,
-- and the two that are said out of his mouth (at the bed, in the black) have places of
-- their own. The rest are for rooms that somebody lights without having to, and none of
-- them comes before the one that it needs. BLACKOUT-Development/Story.md says why.
--
-- Night has a table of what is so (view), and asks once a tick:
--   Story.mark(n, now)   write down when each moment came. The only thing that changes n
--   Story.due(n, now)    the row to begin now and its room, or nil. Changes nothing
--   Story.extra(n, now)  the same, for a room that has nothing of the spine
--   n.act, n.facts       of the night
--   n.said {id=true}     what the walls have said tonight, without the tape_ in front
--   n.rooms {L05=true}   where somebody is on their feet
--   n.hands {Fan=true}   what somebody has a hand on
--   n.power              the room that has it, or nil
--   n.order              when Dispatch begins with this act, and its length is in Orders
--   n.rag                what is in the fan
--   n.shown, n.bay       when the needle first moved, and for how long there has been
--                        somebody in the bay since the band was taken
--   n.lever              somebody has pulled it
--   n.free               nothing begins before this
--   n.hot                it is after somebody
--   n.fresh              the room has only just been given the power, and has said nothing
local Story={}

-- From the crackle to the first word. Voice has the same.
Story.Warm=.95
-- Two of them never come nearer together than this.
Story.Apart=8
-- How long he talks as each act begins, and the room the lamps at the end of the second
-- take up, from the switch to the end of "pick one, on any power board".
Story.Orders={6.1,5.8,7.5,7.3,10.4,5.8}
Story.Lamps={.8,23.6}

local function lit(room) return function(n) return n.power==room and n.rooms[room]==true end end
-- id, the act that it belongs to and the last in which it is still true, where, what
-- brings it (on), how long after that (wait), how long it is, and all for the three that
-- everybody hears, out of the nearest board. told is for one that lets Dispatch say what
-- the act is about first. late is a moment by which it has to have been said: from then on
-- it is said wherever they are.
Story.Spine={
	{id="hollis1",act=1,last=2,room="L03",all=true,wait=1,seconds=8.8,
		on=function(n) return n.facts.seat2 end},
	-- He says that there are lights. A second after his last word, and the lamps go out in
	-- the middle of hers.
	{id="dee2",act=2,last=3,room="L03",all=true,wait=7.95,seconds=4.8,
		on=function(n) return n.facts.third3 end},
	{id="marsh1",act=3,last=3,room="L08",wait=.6,seconds=4.3,told=true,
		on=lit("L08"),late=function(n) return n.facts.digits end},
	-- With a hand on the first of the four wheels, and nobody has sent that room anything.
	{id="pike1",act=3,last=4,room="L07",wait=1.2,seconds=5.6,after={digits=11},
		on=function(n) return n.hands.Reagent1 or n.hands.Reagent2 or n.hands.Reagent3 or n.hands.Reagent4 end,
		late=function(n) return n.facts.code end},
	{id="reyes3",act=3,last=4,room="L02",wait=1,seconds=4.4,
		on=lit("L02"),late=function(n) return n.facts.rack end},
	{id="hollis2",act=4,last=4,room="L05",wait=1.4,seconds=7.9,told=true,
		on=function(n) return n.rooms.L05 end,late=function(n) return n.facts.caged end},
	-- On the thud. Wait for the jam even if the fan has already moved.
	{id="marsh2",act=4,last=5,room="L06",wait=.6,seconds=4.2,
		on=function(n) return n.rag=="stuck" end},
	-- When he has gone into the lift and has not come out. If nobody has seen that, when
	-- they have been about in there for a while. The lever does not silence him.
	{id="marsh3",act=6,last=6,room="L09",all=true,wait=0,seconds=3.5,
		on=function(n,now)
			return (n.bay or 0)>=20 or n.shown~=nil and now>=n.shown+1
		end},
}
-- For a room that is lit without need. The first that fits, but one that is at home there
-- comes before that. Nobody hears one that he is in the wrong place for: her cameras are
-- hers, and after the last digit nothing of hers is to be believed.
Story.Extras={
	{id="reyes2",needs={"digits"},seconds=5.1,crew=true},
	{id="pike2",needs={"digits","pike1"},home={L08=true},seconds=3.2},
	{id="dee1",needs={"marsh1"},home={L08=true},seconds=8.6,
		on=function(n) return not n.facts.digits and not n.hands.Radio end},
	{id="pike4",needs={"hollis1","pike1"},home={L04=true},seconds=1.9},
	{id="hollis3",needs={"hollis1"},home={L06=true},seconds=2.2,
		on=function(n) return not n.hands.Fan end},
	{id="reyes4",needs={"reyes3"},home={L02=true,L01=true},seconds=1.4},
	{id="reyes1",needs={"reyes3"},home={L01=true,L07=true},seconds=7},
}
-- What he never says back. These are the reasons, and out of that mouth nobody would
-- believe them any more.
Story.Kept={hollis1=true,hollis2=true,dee2=true,marsh3=true}

Story.Of={}
for _,list in {Story.Spine,Story.Extras} do
	for _,row in list do
		row.spine=list==Story.Spine or nil
		Story.Of[row.id]=table.freeze(row)
	end
	table.freeze(list)
end
table.freeze(Story.Of)

-- kept.Fed is the act, the room and the tape: "1L03hollis1 3L08marsh1". A night from before
-- there were names in it is "3L08 3L02", and what is on those is Voice's to say.
function Story.read(text)
	local list,said,named={},{},true
	for act,room,id in string.gmatch(text or "","(%d)(L%d%d)(%w*)") do
		table.insert(list,{act=tonumber(act),room=room,id=if id~="" then id else nil})
		if id=="" then named=false else said[id]=true end
	end
	return list,said,named
end
function Story.write(text,act,room,id)
	return (if text and text~="" then text.." " else "")..act..room..(id or "")
end

-- He has told them what this act is about, or has had the time to.
local function told(n,now)
	return n.order~=nil and now>=n.order+(Story.Orders[n.act] or 0)+1
end
function Story.mark(n,now)
	local since=n.since
	for name in n.facts do since[name]=since[name] or now end
	for _,row in Story.Spine do
		if since["on "..row.id] or n.said[row.id] or n.act<row.act then continue end
		if row.told and not told(n,now) and not (row.late and row.late(n)) then continue end
		if row.on(n,now) or row.late and row.late(n) then since["on "..row.id]=now end
	end
end
local function place(n,row)
	if row.all or n.rooms[row.room] then return row.room end
	-- They have left it behind them. Then wherever there is somebody.
	if row.late and row.late(n) then
		for i=1,9 do if n.rooms["L0"..i] then return "L0"..i end end
	end
	return nil
end
function Story.due(n,now)
	if now<(n.free or 0) then return nil end
	for _,row in Story.Spine do
		if n.said[row.id] or n.act>row.last then continue end
		-- One after the other. Nobody hears the second who has not had the first.
		local at=n.since["on "..row.id]
		if not at or now<at+row.wait or n.hot and not row.all then return nil end
		for fact,seconds in row.after or {} do
			local since=n.since[fact]
			if not since or now<since+seconds then return nil end
		end
		local room=place(n,row)
		if room then return row,room end
		return nil
	end
	return nil
end

-- One in each room and lighting, from the third act on. The bay has what is left over from
-- the start, and in the last act it is his.
function Story.extra(n,now)
	local room=n.power
	if not room or not n.fresh or not n.rooms[room] or n.act<3 or n.act==6 and room=="L09" or n.lever or n.hot
		or not n.facts.third3 or now<(n.free or 0) or n.spent and n.spent[room] then return nil end
	-- There is one of the others still to come in here.
	for _,row in Story.Spine do
		if not n.said[row.id] and row.act<=n.act and row.last>=n.act and (row.room==room or row.all) then return nil end
	end
	local pick
	for _,row in Story.Extras do
		if n.said[row.id] or row.crew and (n.size or 1)<2 or row.on and not row.on(n) then continue end
		local ready=true
		for _,need in row.needs do ready=ready and (n.said[need]==true or n.facts[need]==true) end
		if not ready or row.id=="dee1" and room~="L08" then continue end
		if row.home and row.home[room] then return row,room end
		-- Nobody by themselves has anybody to call out to.
		if not pick then pick=row end
	end
	return if pick then pick else nil,room
end

return table.freeze(Story)
