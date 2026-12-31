--!nonstrict
-- He stops under a camera and lifts his face to it. There are no eyes in that face. He has heard
-- it whine.
--
--   Stare.lift(out,lens,age)   out is a finished pose, every joint a CFrame in the world. The two
--                              necks and the skull are turned to the lens and the jaw falls open.
--                              It is written back into the same table
--
-- age is how long it has been going up, in seconds, and it is up after Rise. A negative age is
-- how long it still has until it is down again: the server writes the moment that it will be over
-- into LensAt when somebody has disturbed him, and he lowers his head by himself.
--
-- The real body and the figure on the tubes are the same joints, so what is seen there is what
-- happens there. tools/cams/stare.py has the same sums and the pictures they were chosen by.
local Stare={}
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local up=Vector3.yAxis
Stare.Rise=.8
-- What each neck gives of what is still missing, in every one of three rounds. The skull does the
-- rest, squarely, a little to one side.
local NECK={.22,.34}
local ROUNDS,TILT,JAW=3,.2,.6
Stare.Jaw=JAW
local chain={"Neck1","Neck2","Head","Jaw"}

local function smooth(t) t=math.clamp(t,0,1) return t*t*(3-2*t) end
function Stare.weight(age) return smooth(math.abs(age)/Stare.Rise) end

-- As much of the shortest way round from a to b.
local function between(a,b,w)
	local axis=a:Cross(b)
	local s=axis.Magnitude
	if s<1e-5 then return nil end
	return CFrame.fromAxisAngle(axis/s,math.atan2(s,a:Dot(b))*w)
end

function Stare.lift(out,lens,age)
	local w=Stare.weight(age)
	local head=out.Head
	if w<=0 or not head or not out.Neck1 or not out.Neck2 or not out.Jaw then return out end
	if (lens-head.Position).Magnitude<.5 then return out end
	for _=1,ROUNDS do
		for i=1,2 do
			local o=out[chain[i]].Position
			local h=out.Head
			local turn=between(h.LookVector,(lens-h.Position).Unit,NECK[i]*w)
			if not turn then continue end
			for k=i,4 do
				local cf=out[chain[k]]
				out[chain[k]]=C(o+turn*(cf.Position-o))*turn*cf.Rotation
			end
		end
	end
	head=out.Head
	local o=head.Position
	local way=(lens-o).Unit
	local right=way:Cross(up)
	-- Straight over him there is no side to lean to. He does not look there.
	if right.Magnitude>1e-3 then
		right=right.Unit
		local over=right:Cross(way)
		local c,s=math.cos(TILT),math.sin(TILT)
		local square=CFrame.fromMatrix(V(),right*c+over*s,over*c-right*s,-way)
		local turned=head.Rotation:Lerp(square,w)
		local jaw=head:ToObjectSpace(out.Jaw)
		out.Head=C(o)*turned
		out.Jaw=out.Head*jaw
	end
	out.Jaw*=A(-JAW*w,0,0)
	return out
end

return table.freeze(Stare)
