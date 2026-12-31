-- The seats are a record of visits, shared even by somebody joining late.
-- The count comes as soon as the floor is free. Everybody has to stand about in here in the
-- act of the cage, so that is when: the row is laid as they come up from the Laboratory, it
-- turns to the door that the first of them came in by, and he counts them from wherever he
-- is. Whoever did not get it then has it on the way home, if that goes through here.
local Moment={}
local V=Vector3.new
local doors={V(-30,0,3),V(30,0,-2.5),V(0,0,-26),V(-30,0,16),V(-30,0,-16),V(30,0,-16.5)}

-- How long it has to be empty before anything in it is moved, and before the cage is wanted.
local EMPTY,SOON=60,2

local function doorway(point)
	local best,distance=1,math.huge
	for i,door in doors do
		local gap=(door-point).Magnitude
		if gap<distance then best,distance=i,gap end
	end
	return best
end

local function witnesses(c,wanted)
	local director=c.hunter and c.hunter.director
	if not director or not director.observed then return true end
	-- The ray runs all the way to the Laboratory. Room_L05 only draws
	-- the seats within 68 studs. Leave a little for the camera.
	if wanted then
		local close=false
		for _,p in c.crew do
			if p.connected and p.life~="Dead" and p.root and p.root.Parent and p.root.Position.Magnitude<72 then close=true break end
		end
		if not close then return false end
	end
	for _,z in {-4.5,0,4.5} do
		if director:observed(V(6.4,1.55,z)) then return true end
	end
	return false
end

function Moment.watch(night,allowed)
	if night.kept.Moment_L05 or night.act>6 then return end
	local c=night.ctx
	local hall=night.rate.hall
	if not hall then
		hall={entry={}}
		night.rate.hall=hall
	end
	local occupied=false
	for _,p in c.crew do
		if p.connected and p.life~="Dead" and p.room=="L05" and p.root and p.root.Parent then
			occupied=true
			if not hall.entry[p.slot] then
				hall.entry[p.slot]={door=doorway(p.root.Position),act=night.act}
			end
		else
			hall.entry[p.slot]=nil
		end
	end
	if night.act==6 then
		if occupied and not hall.first then
			for slot=1,4 do
				local entry=hall.entry[slot]
				if entry then hall.first=entry.door break end
			end
		end
		return
	end
	-- The cage is wanted. He sets the row for them whether they have been in here or not.
	local wanted=night.act==4 and not night.facts.caged
	if occupied then
		if wanted and not hall.fourth then
			for slot=1,4 do
				local entry=hall.entry[slot]
				if entry then hall.fourth=entry.door break end
			end
		end
		hall.visited=true
		hall.empty=nil
		return
	end
	hall.empty,hall.fourth=hall.empty or c.now,nil
	if not hall.visited and not wanted then return end
	local last=night.kept.Setting_L05
	if last=="Line" or c.now-hall.empty<(if wanted then SOON else EMPTY) or not allowed and not wanted or night.act<2 then return end
	if c.now<(hall.check or 0) then return end
	hall.check=c.now+(if wanted then .25 else 1)
	if witnesses(c,wanted) then return end
	hall.visited=false
	-- By the time the fan has run, the empty hall can be laid for the
	-- whole crew even on a short route that skipped the first returns.
	night.kept.Setting_L05=if last=="One" or wanted or night.facts.fan then "Line" else "One"
	c.checkpoint:mark(night:row())
	c.dirty=true
end

function Moment.offer(night,p,saved)
	local first=night.act==4 and not night.facts.caged and night.kept.Setting_L05=="Line"
	if saved or not first and (night.act~=6 or not night.facts.fan or not night.facts.caged) then return end
	if not p or p.hide or p.rejoining or p.room~="L05" or p.life~="Up" or not p.connected then return end
	if not p.root or not p.root.Parent then return end
	local cage,hunter=night.cage,night.ctx.hunter
	-- On the pinned chain there is nothing to haul. They are listening.
	if p.hold and not (first and cage and cage.pinned and p.hold.id=="WinchChain") then return end
	-- With the gate up and nobody near it. Whatever comes up to the lip is him already.
	if cage and (cage.leaving or cage.phase~=(if first then "Open" else "Done")) then return end
	if not hunter or not hunter.position or hunter.mode=="Dormant" then return end
	-- On a rest he goes out of the world before the first word.
	local director=hunter.director
	if (hunter.mode=="Retreat" or hunter.mode=="Recess") and director
		and (director.resting and director:resting() or director.away and director:away()) then return end
	local hall=night.rate.hall
	local door=hall and (if first then hall.fourth else hall.first) or doorway(p.root.Position)
	return {kind="RollCall",seconds=17,quiet=4,every=25,shared=true,keep=door.."/5"}
end

-- The lead may have walked straight through during the four quiet seconds.
function Moment.confirm(night,p,saved)
	local row=Moment.offer(night,p,night.kept.Moment_L05)
	return row and row.keep==saved
end
return Moment
