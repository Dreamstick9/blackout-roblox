-- A place for each connected crewmate, remembered on rejoin. It is laid behind the back of
-- whoever turns the red wheel in there, and every night needs that wheel. The plates go down
-- while a hand is on it. As the wheel comes home his lamp goes over to them, see Room_L04, and
-- a moment later a chair is set down. Without a hand on it, it is laid with the wheel done.
local Moment={}
local CHAIR=Vector3.new(-2.3,1.1,67.6)
-- How long after the wheel, and how long somebody can still be in there to hear it.
local AFTER,WAITS=1.4,25
function Moment.offer() return nil end

local function ready(night)
	if night.act>4 then return true end
	if night.act<4 or not night.facts.caged then return false end
	if night.facts.vane then return true end
	local cage,haul=night.cage,night.ctx.haul
	local row=haul and haul.rows.Return
	return cage~=nil and cage.phase=="Held" and row~=nil and row.hands[1]~=nil
end

-- It is only a noise. It waits for the floor, and nothing else is dealt just after it.
local function chair(night)
	local c,rate=night.ctx,night.rate
	if night.act~=4 or not night.facts.vane or rate.chaired then return end
	rate.chairAt=rate.chairAt or c.now+AFTER
	if c.now<rate.chairAt then return end
	if c.now>rate.chairAt+WAITS then rate.chaired=true return end
	for _,p in c.crew do
		if p.connected and p.life=="Up" and not p.rejoining and p.room=="L04" then
			if rate:real(c,45) then
				rate.chaired=true
				c.emit("ChairDown",CHAIR)
			end
			return
		end
	end
end

function Moment.watch(night)
	if not ready(night) then return end
	if night.kept.Moment_L04 then chair(night) return end
	local places=""
	for slot=1,4 do
		local p=night.ctx.crew[slot]
		if p and p.connected then places..=tostring(slot) end
	end
	if places=="" then return end
	night.kept.Moment_L04=places
	night.ctx.checkpoint:mark(night:row())
	night.ctx.dirty=true
end
return Moment
