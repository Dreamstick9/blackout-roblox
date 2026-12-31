-- Borrow a real approach. No second actor and no change of post while anybody can see it.
local Entrance={}
local UP=Vector3.yAxis
local V=Vector3.new
local axes={V(1,0,0),V(-1,0,0),V(0,0,1),V(0,0,-1)}

local function watching(c,p,point)
	if not p or not p.connected or p.life~="Up" or p.hide or not p.root or not p.root.Parent then return false end
	local eye=p.root.Position+UP*1.4
	local d=point-eye
	return d.Magnitude>=25 and d.Magnitude<=35 and (p.aim or p.root.CFrame.LookVector):Dot(d.Unit)>.78
		and c.clear(eye,point)
end

-- Three prints or none. Probe every fingerhold so the row cannot bridge a gap.
function Entrance.palms(c,point,toward)
	local floor=workspace:Raycast(point+UP,-UP*9,c.rays)
	if not floor then return false end
	local mid=floor.Position+UP*4.45
	for i,axis in axes do
		local side=UP:Cross(axis)
		if side:Dot(toward)<0 then side=-side end
		local prints={}
		for j=-2,2 do
			local hit=workspace:Raycast(mid+side*(j*1.4)+UP*(j%2)*.28,axis*7,c.rays)
			if not hit or hit.Normal:Dot(axis)>-.98 then break end
			table.insert(prints,hit.Position)
		end
		if #prints<3 then continue end
		for _,pos in prints do c.emit("WetPalm",pos,tostring(i)) end
		return true
	end
	return false
end

function Entrance.step(presence)
	local c=presence.ctx
	local n,h=c.night,c.hunter
	if not n or n.act~=1 or not n.strings or not n.facts.fuse1 then return end
	if not n.kept.Palms then
		for _,p in c.crew do
			if p.connected and p.life=="Up" and p.root and p.root.Parent then
				local dir=p.root.CFrame.LookVector
				if Entrance.palms(c,p.root.Position+dir*7,dir) then
					n.kept.Palms="wet"
					c.checkpoint:mark(n:row())
					break
				end
			end
		end
	end
	if n.kept.Entrance or not h or not h.position or h.held or h.mode=="Recess" or h.mode=="Retreat" then return end
	local rate=n.rate
	local visit=presence.visit
	if visit then
		if h.beats.row~=visit then presence.visit=nil return end
		if visit.stage=="Stand" then
			if (h.position-presence.door.at).Magnitude<6 and watching(c,presence.witness,h.position+UP*3) then
				n.kept.Entrance="stood"
				c.trace("Entrance",presence.door.id)
				c.checkpoint:mark(n:row())
				presence.visit=nil
			end
		end
		return
	end
	if h:busy() or h.beats.row or h.senses.current or h.director:resting() or h.mode=="Chase" then return end
	if h.senses.memory and h.senses.memory.kind~="Lost" then return end
	for _,way in n.strings.ways do
		if (way.at-h.position).Magnitude>32 then continue end
		for _,p in c.crew do
			if not watching(c,p,way.mid) then continue end
			-- The approach itself is the warning. A four-second wait here
			-- would consume the entire ten-stud sightline of a walking witness.
			local at=rate:may(c,p,"Entrance",{near=false,quiet=0,seconds=8})
			if not at then continue end
			if presence.cold~=at then
				presence.cold=at
				-- Not a second time while the lamps are still coming back from the last.
				if c.now>=(presence.waved or -math.huge)+25 then
					presence.waved=c.now
					c.emit("ColdRun",h.position,tostring(c.now))
				end
			end
			if c.now<at then return end
			local to=p.root.Position-way.at
			local step=if way.out:Dot(to)>0 then way.out else -way.out
			local row=h.beats:visit({to=p.root.Position,stand=way.at+step*1.25+UP*1.6,listen=3.2,within=3})
			if row then
				presence.visit,presence.door,presence.witness=row,way,p
				Entrance.palms(c,way.mid-step*4,step)
				c.emit("BackLight",way.mid-step*3+UP*3,"")
			end
			return
		end
	end
end
return Entrance
