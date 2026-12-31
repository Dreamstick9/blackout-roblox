-- The camera is real equipment. Only the other three tubes losing sync
-- needs a draw. Rate checks for danger again after its four seconds of quiet.
local Moment={}

function Moment.offer(night,p,saved)
	if saved or night.act~=3 or night.facts.digits or p.room~="L08" then return end
	local dial=night.dial
	if not dial or not dial.on or dial.sag or not p.hold or p.hold.id~="Radio" then return end
	return {kind="LastTube",seconds=14,keep="four"}
end

return Moment
