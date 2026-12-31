-- One place beyond Pike. The only public information about the casualty
-- is the insignia on the suit. The checkpoint owns the choice.
local Moment={}
local V=Vector3.new
local targets={V(85.86,13,78.66),V(79.1,16,88),V(82.1,16,88)}
local function unseen(ctx)
	local physics=ctx.hunter and ctx.hunter.physics
	for _,p in ctx.crew do
		if not p.connected or p.life=="Dead" then continue end
		if p.room=="L07" or not p.root or not p.root.Parent then return false end
		local eye=p.root.Position+V(0,1.5,0)
		for _,at in targets do
			if (eye-at).Magnitude<18 or not physics or physics:sight(eye,at) then return false end
		end
	end
	return true
end

-- Called by the cabinet, independently of the dealer. Entering even
-- briefly starts the empty minute over. Sample the distant rays at 2 Hz.
function Moment.empty(rack)
	local ctx=rack.ctx
	for _,p in ctx.crew do
		if p.connected and p.life~="Dead" and p.room=="L07" then
			rack.emptySince=nil
			return
		end
	end
	if ctx.now<(rack.checkAt or 0) then return end
	rack.checkAt=ctx.now+.5
	if unseen(ctx) then rack.emptySince=rack.emptySince or ctx.now
	else rack.emptySince=nil end
end

function Moment.offer(night,p,saved)
	local rack=night.rack
	if saved or night.act~=5 or not night.facts.code or not rack or not rack.emptySince
		or night.ctx.now-rack.emptySince<60 or not unseen(night.ctx) then return end
	-- The sixth cap belongs to a relief worker. Only the suit patch goes
	-- beside the four named day passes, including on a restored booking.
	local mark=night.kept.ReliefHat or night.kept.MedicalMark
	local patch=type(mark)=="string" and mark:match("^[1-4]$")
	return {kind="SetOut",seconds=5,keep="shut"..(patch or "")}
end

return Moment
