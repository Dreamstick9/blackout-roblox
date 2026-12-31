--!nonstrict
-- The wash room of the day shift, off GammaB. Numbers and pure functions, the same at
-- both ends, and no state. MirrorRoom.md section 2 is where the numbers are from.
--
--   Glass    the plane of the mirror, x. It looks to -X
--   Floor Ceiling Low High    the inside
--   Door     {at, wide, high, lane}. at is the floor in the middle of the opening
--   Panes    1 to 4 along the glass: {at, wide, low, high}
--   Streak   {wide, low, high}: what one stroke of the rag clears of a pane
--   Marks    where he may stand, one for each pane
--   inside(point, spare)      lane(point)    a point in here, moved to the door in GammaB
--   facing(look)              degrees between that way and square on to the glass
--   sees(eye, look, target, wiped)   whether somebody sees the picture of that point.
--            wiped[i] is how much of pane i the rag has been over, 0 to 1, from the left
--   picture(point)            where the picture of it stands
--   mark(z)                   where he stands behind somebody who is at z
--   pane(z)                   the pane somebody at z is in front of
local V=Vector3.new
local Place={}
local GLASS,FLOOR,CEILING,MIDDLE=54.3,12.5,23.42,-30.8
local HEIGHT=1.6
Place.Glass,Place.Floor,Place.Ceiling,Place.Middle,Place.Height=GLASS,FLOOR,CEILING,MIDDLE,HEIGHT
Place.Low,Place.High=V(43.27,FLOOR,-38.3),V(GLASS,CEILING,-23.3)
Place.Door=table.freeze({at=V(43.035,FLOOR,MIDDLE),wide=4.2,high=9.6,lane=V(37.8,FLOOR+HEIGHT,MIDDLE)})
Place.Streak=table.freeze({wide=2.3,low=FLOOR+4.3,high=FLOOR+7})
Place.Panes={}
for i=1,4 do
	Place.Panes[i]=table.freeze({at=V(GLASS,FLOOR+5.7,-38.3+3*i),wide=2.85,low=FLOOR+3.7,high=FLOOR+7.7})
end
table.freeze(Place.Panes)
-- How far behind somebody at a basin he stands, and a little to their right. At the last
-- pane the wall is in the way and it is less.
-- A hand at the limit of its six-stud reach still counts after letting go.
Place.Near,Place.Back,Place.Side=6,4.5,1.5
Place.Stand=GLASS-2.7
Place.Marks={}
for i=1,4 do
	Place.Marks[i]=V(Place.Stand-Place.Back,FLOOR+HEIGHT,math.min(Place.Panes[i].at.Z+Place.Side,-25.4))
end
table.freeze(Place.Marks)

-- Keep the whole stroke under the eye. For the basin, ease back until the water and
-- the reflected head both fit the narrowest (breath held) vertical field of view.
function Place.frame(z,basin)
	local eye=if basin then V(50.5,17.05,z) else V(52,17.3,z)
	local pitch=math.rad(if basin then -2 else 12)
	return CFrame.lookAt(eye,eye+V(math.cos(pitch),math.sin(pitch),0))
end

function Place.inside(point,spare)
	local s,low,high=spare or 0,Place.Low,Place.High
	return point.X>=low.X-s and point.X<=high.X+s and point.Z>=low.Z-s and point.Z<=high.Z+s
		and point.Y>=low.Y-1.5 and point.Y<=high.Y+s
end
-- To the ear the room is a bulge of the passage. Half in the doorway is in the passage.
function Place.lane(point)
	if not Place.inside(point) then return point end
	return V(Place.Door.lane.X,point.Y,Place.Door.lane.Z)
end

function Place.facing(look)
	local flat=math.sqrt(look.X*look.X+look.Z*look.Z)
	if flat<1e-4 then return 0 end
	return math.deg(math.acos(math.clamp(look.X/flat,-1,1)))
end
function Place.picture(point) return V(2*GLASS-point.X,point.Y,point.Z) end

-- Where on the glass that is, and through which pane.
function Place.through(eye,target)
	local far=2*GLASS-target.X-eye.X
	local near=GLASS-eye.X
	if near<=.01 or far<=near then return nil end
	local at=eye:Lerp(Place.picture(target),near/far)
	for i,pane in Place.Panes do
		if math.abs(at.Z-pane.at.Z)<=pane.wide*.5 and at.Y>=pane.low and at.Y<=pane.high then return i,at end
	end
	return nil,at
end
function Place.sees(eye,look,target,wiped,wide)
	if Place.facing(look)>(wide or 60) then return false end
	local i,at=Place.through(eye,target)
	if not i then return false end
	local streak,k=Place.Streak,wiped[i] or 0
	if k==true then k=1 elseif k==false then k=0 end
	if k<=0 or at.Y<streak.low or at.Y>streak.high then return false end
	local from=Place.Panes[i].at.Z-streak.wide*.5
	return at.Z>=from-.02 and at.Z<=from+streak.wide*k+.02
end

function Place.pane(z)
	local best,range=1,math.huge
	for i,pane in Place.Panes do
		local d=math.abs(pane.at.Z-z)
		if d<range then best,range=i,d end
	end
	return best
end
function Place.mark(z)
	return V(Place.Stand-Place.Back,FLOOR+HEIGHT,math.clamp(z+Place.Side,-36.1,-25.4))
end
return table.freeze(Place)
