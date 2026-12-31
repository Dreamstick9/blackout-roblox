-- All the glass in the room begins to ring as the needle first comes into the black. It is
-- certain. Rate only makes room for it, and Reagents has the rest: how long, and when it
-- stops. What is left in here for afterwards is one carrier too many on the rail, rinsed.
local Moment={}

local function missing(rack)
	if #rack.puddles>0 then return true end
	for _,bay in rack.bays do
		if bay.level and bay.level<1 then return true end
	end
	for id,level in rack.seen do
		if level<rack.ctx.rules.Glass.Eighths then return true end
		local item=rack.ctx.cargo.records[id]
		if not item or item.state~="Loose" then continue end
		local onShelf=false
		for _,slot in rack.slots do
			if (item.pose.Position-slot.pose.Position).Magnitude<1 then onShelf=true end
		end
		if not onShelf then return true end
	end
	return false
end

function Moment.offer(night,p,saved)
	if saved or p.room~="L02" or night.act~=3 or not night.facts.glass or night.facts.rack then return end
	local rack=night.rack
	local pump=night.ctx.handles.RackPump
	if not pump or not rack or rack.looked or rack.ringAt or not rack.band or rack:out() or not rack.raw("L02") then return end
	if p.hold and p.hold.id~="RackPump" or (p.root.Position-pump.CFrame.Position).Magnitude>9 then return end
	-- He is on his way to the door for the noise of the pump. That is he, and no reason to wait.
	return {kind="GlassQuiet",seconds=2.5,quiet=1,near=false,every=0,keep=if missing(rack) then "Wash" else "Clear"}
end
-- The quiet second is over.
function Moment.confirm(night)
	local rack=night.rack
	if night.act~=3 or not rack or rack.looked or rack:out() then return false end
	rack:ring()
	return true
end

-- Only after the last witness has left. A late arrival and somebody
-- coming back on another connection should find exactly the same rail.
function Moment.tidy(night)
	if night.kept.Moment_L02~="Wash" or not night.facts.rack then return end
	local ctx=night.ctx
	for _,p in ctx.crew do
		if p.connected and p.room=="L02" then return end
	end
	night.kept.Moment_L02="Returned"
	ctx.checkpoint:mark(night:row())
	ctx.dirty=true
end

return Moment
