-- The load coming off the real drum owns the cut. Night:fact has the moment of it.
local Moment={}
local V=Vector3.new
local floor={V(91,.095,-6.3),V(89,.12,-4),V(92,.21,-2),V(94.3,.03,-1.9)}

-- Every night, as the last of that job: what is left in there goes through the fan, and the
-- night itself says so when it catches. Nothing is dealt for it any more.
function Moment.offer(_night,_p,_saved)
	return nil
end

local function occupied(ctx)
	for _,p in ctx.crew do
		if p.connected and p.life~="Dead" and p.room=="L06" then return true end
	end
	return false
end

-- The attempt clock belongs to this Rate instance. A restored checkpoint
-- only knows where the pieces ended up. It never starts another flight.
function Moment.step(night)
	local clock,ctx=night.rate,night.ctx
	if occupied(ctx) then
		clock.emptySince=nil
		return
	end
	clock.emptySince=clock.emptySince or ctx.now
	if ctx.now-clock.emptySince<60 or ctx.now<(clock.inspectAt or 0) then return end
	clock.inspectAt=ctx.now+1
	local director=ctx.hunter and ctx.hunter.director
	if not director then return end
	for _,point in floor do
		if director:observed(point) then return end
	end
	night.kept.Moment_L06="clear"
	ctx.checkpoint:mark(night:row())
	ctx.dirty=true
end

return Moment
