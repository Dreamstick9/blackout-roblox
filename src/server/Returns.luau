-- Who comes back, when, and where to.
--
-- Twenty seconds after a death its owner is on their feet again, whatever it is doing
-- by then, as long as one of the crew still is. Something the crew gets done brings
-- them back sooner. In The Climb nobody comes back before the stuck floor, which is
-- half way. There all of them do, and from then on it is twenty seconds again, in the
-- car, until the morning.
--
-- While the winch winds up nobody comes back either. It takes twenty seconds, whoever is
-- dead goes up in the lift with the rest, and it does not wait for somebody who has just
-- got up at the other end of the building. If it has not gone by then, they are back.
--
-- death.back is the second on the shift's clock at which it is over, or "Halt" for
-- somebody who has to wait for the stuck floor, or nil if there is no coming back.
-- Session does the getting up. This only says when and where.
local Returns={}
-- How long it takes, how long it leaves them alone after that, and how near it may be
-- to where they come to. That is further than it hears a walk.
local WAIT,SAFE,FAR=20,5,40
-- How long after the winch should have gone.
local LATE=2
Returns.Wait,Returns.Safe,Returns.Far,Returns.Late=WAIT,SAFE,FAR,LATE
local UP=Vector3.yAxis

function Returns.time(c,death)
	local climb=c.climbing and c.night.climb
	if climb then
		if climb.phase=="Dawn" or climb.phase=="Fall" then return nil end
		if not climb.half then return "Halt" end
	end
	local back=death.at+WAIT-(death.waited or 0)
	local winch=not climb and c.shift.started
	return if winch then math.max(back,winch+c.rules.Launch+LATE) else back
end

-- Somebody to come back to. Whoever it has hold of this second still counts.
function Returns.anybody(c)
	for _,p in c.crew do
		if p.connected and p.root and p.root.Parent and (p.life=="Up" or p.life=="Grabbed") then return true end
	end
	return false
end

-- Another room than the one it is in, and a long way off.
local function away(c,at,him)
	local room=c.roomAt(at)
	return (at-him).Magnitude>=FAR and (room=="" or room~=c.roomAt(him))
end
local function unseen(c,at,him)
	local physics=c.hunter.physics
	return not physics or not physics:solidClear(him+UP*2,at+UP*1.5)
end

-- The lift, if it is not about there. Otherwise the front of an empty locker where it
-- neither sees nor hears them, as near to a friend as there is one. There is always an
-- answer: with nothing better left it is whatever is furthest from it.
function Returns.place(c,p)
	local climb=c.climbing and c.night.climb
	if climb then return climb:spawn(p.slot) end
	local usual=c.world.Spawns[tostring(p.slot)].CFrame
	local him=c.hunter.position
	if not him or away(c,c.car.Position,him) then return usual end
	local best,most=usual,(usual.Position-him).Magnitude
	for _,row in if c.hides then c.hides:list() else {} do
		local stand=c.hides.index[row.id].stand
		local at=stand.Position
		local near,free=900,row.slot==nil
		for _,q in c.crew do
			if q==p or not q.connected or q.life~="Up" or not q.root or not q.root.Parent then continue end
			local gap=(q.root.Position-at).Magnitude
			if gap<3 then free=false end
			near=math.min(near,gap)
		end
		if not free then continue end
		local worth=if not away(c,at,him) then (at-him).Magnitude elseif unseen(c,at,him) then 3000-near else 2000-near
		if worth>most then best,most=stand,worth end
	end
	return best
end

return Returns
