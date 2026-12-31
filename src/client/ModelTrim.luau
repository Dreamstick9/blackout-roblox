-- Cut only local, decorative copies. A strip can cross several installed
-- panels, a blank stretch and a panel which is still loading.
local Trim={}

local tiled={L02=true,L04=true,L07=true}
-- The clean coats of tools/models/dirt.py. All dirt is in the vertices already.
local plaster=Color3.fromRGB(103,96,79)
local oil=Color3.fromRGB(48,58,47)

-- Only structural faces and the original strips that ModelTrim cuts.
-- A Sill on a cabinet or a Corner on a counter belongs to that prop.
function Trim.wallColours(place)
	-- The exposed parts have no colour overlay. Match the mean of the
	-- sheet after its map, including at the rail.
	local top=Color3.fromRGB(58,54,44)
	local bottom=if tiled[place.id] then Color3.fromRGB(40,39,32) else Color3.fromRGB(27,32,26)
	local low=Color3.fromRGB(13,14,12)
	if place.kind=="Walk" then
		return {Spandrel=top,["Form joint"]=top,Dado=bottom,["Dado return"]=bottom,
			Boot=low,["Boot return"]=low,Tape=bottom,["Tape return"]=bottom,Bullnose=bottom}
	end
	return {Wall=top,Header=top,Corner=top,["Interior/Left pier"]=top,["Interior/Right pier"]=top,
		["Interior/Sill"]=top,["Interior/Head"]=top,["Interior/Joint"]=top,["Interior/Top course"]=top,
		["Interior/Dado"]=bottom,["Interior/Course"]=bottom,["Interior/Skirt"]=low,
		["Interior/Border"]=bottom,["Interior/Crash strip"]=bottom}
end

local function wash(id,x,z)
	-- A slow fall in room coordinates, across the Kit repeats. The way it goes
	-- black toward the ceiling is painted in the upper sheets themselves.
	if id=="L05" then
		return .97+.018*x/30-.012*z/26
	elseif id=="L04" then
		return .975+.016*(x+10)/24+.009*(z-58)/19
	elseif id=="L06" then
		-- The fan is the light. The west wall is furthest from it.
		return math.clamp(.78+.22*(x-56)/40,.78,1)
	end
	return 1
end

-- Ceilings are painted pale and kept dark here, so that one of them can be a screen: over
-- the bed in Medical the light from below throws whoever goes past it. Other places can
-- have a value of their own. Tune it in a running game, nothing has to be packed again.
Trim.ceiling={dark=.35,L07={x={70,84},z={58,70},shade=1}}
local function overhead(id,row)
	local f,half=row.frame,4*(if row.scale then row.scale[2] else 1)
	-- A ceiling sheet hangs from the middle of one edge.
	local x,z=f[1]+f[5]*half,f[3]+f[11]*half
	local own=Trim.ceiling[id]
	if own and x>own.x[1] and x<own.x[2] and z>own.z[1] and z<own.z[2] then return own.shade end
	return Trim.ceiling.dark
end

local function crossesDado(row)
	for _,cut in row.trim or {} do
		if cut.path:match("/Dado$") then return true end
	end
	return false
end

-- Short sheets under sills have the same two pieces as full panels.
-- Fit their common edge at the rail, retaining both outer edges. A
-- graded return must keep its original slope on both sides of the cut.
-- A narrow infill that ends under the rail belongs to the lower coat.
local line=4.18
local function fit(row,name)
	local scale=row.scale and row.scale[2] or 1
	local source=row.source or row.asset
	if source:match("^WallSheetPatch") then
		return 3*scale<=line+.1 and crossesDado(row),1,0
	end
	local kind=source:match("^WallSheet(.*)$") or source:match("^WallTileSheet(.*)$")
	local full=kind and (kind:match("^[A-D]$") or kind:match("^Loss[A-D]$") or kind=="Pale" or kind=="Post")
	local graded=row.asset:find("_walk") and not row.asset:match("_walkUp0$")
	if full and not graded and scale<1 and scale*11>line then
		if name:sub(-2)~="_0" then return false,1/scale,0 end
		local stretch=(11*scale-line)/((11-line)*scale)
		return false,stretch,line*(1-scale*stretch)
	end
	return false,1,0
end

-- What a painted piece is tinted with, and how its height is fitted. Walls and their
-- sheets, and the ceiling sheets. The steel of a bay keeps the colour it was made in.
function Trim.wallFinish(id,row,name)
	local source=row.source or row.asset
	-- A Color3 cannot be multiplied in the engine, though it can offline.
	if source:sub(1,4)=="Ceil" then
		local shade=overhead(id,row)
		return Color3.new(shade,shade,shade),1,0
	end
	local under,stretch,shift=fit(row,name)
	local shade=math.min(1,wash(id,row.frame[1],row.frame[3]))
	if under then
		return Color3.new(oil.R/plaster.R*shade,oil.G/plaster.G*shade,oil.B/plaster.B*shade),stretch,shift
	end
	return Color3.new(shade,shade,shade),stretch,shift
end

local function insert(rects,l,b,r,t)
	if r-l>.0001 and t-b>.0001 then table.insert(rects,{l,b,r,t}) end
end

function Trim.remaining(x,y,cuts)
	local rects={{-x,-y,x,y}}
	for _,cut in cuts do
		local nextRects={}
		for _,rect in rects do
			local l,b,r,t=table.unpack(rect)
			local a,h=math.max(l,cut[1]),math.max(b,cut[2])
			local u,v=math.min(r,cut[3]),math.min(t,cut[4])
			if a>=u or h>=v then
				table.insert(nextRects,rect)
			else
				insert(nextRects,l,b,a,t)
				insert(nextRects,u,b,r,t)
				insert(nextRects,a,b,u,h)
				insert(nextRects,a,v,u,t)
			end
		end
		rects=nextRects
	end
	return rects
end

function Trim.draw(part,axis,skew,cuts,parent)
	local copies={}
	local size=part.Size
	local x,y=(if axis==1 then size.X else size.Z)/2,size.Y/2
	local function copy(at,dimensions,wedge)
		local p=part:Clone()
		p:ClearAllChildren()
		p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
		p.LocalTransparencyModifier=0
		if wedge then p.Shape=Enum.PartType.Wedge end
		p.Size,p.CFrame=dimensions,part.CFrame*at
		p.Parent=parent
		table.insert(copies,p)
	end
	for _,rect in Trim.remaining(x,y,cuts) do
		local l,b,r,t=table.unpack(rect)
		local d=math.abs(skew)*y
		if d>.0001 then
			-- A square cut through an inclined board would leave a gap at
			-- an upright post. End each tilted strip with a triangular return.
			for _,sign in {1,-1} do
				local edge=if sign==1 then l else r
				if math.abs(edge)>=x-.0001 then continue end
				local flip=-math.sign(skew)*sign
				copy(CFrame.new(0,0,edge,flip*sign,0,0,0,flip,0,0,0,sign),Vector3.new(size.X,2*y,2*d),true)
			end
			if l>-x+.0001 then l+=d end
			if r<x-.0001 then r-=d end
			if r<=l then continue end
		end
		local mid,high=(l+r)/2,(b+t)/2
		if axis==1 then
			copy(CFrame.new(mid,high,0),Vector3.new(r-l,t-b,size.Z))
		else
			copy(CFrame.new(0,high,mid),Vector3.new(size.X,t-b,r-l))
		end
	end
	return copies
end

return Trim
