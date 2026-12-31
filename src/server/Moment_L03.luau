-- A quiet return. Rate still checks every torch while the rim turns.
local Moment={}
function Moment.offer() return nil end

function Moment.returning(night)
	local c=night.ctx
	local crank=c.handles.Crank
	if not crank then return false end
	for _,p in c.crew do
		if p.connected and p.life=="Up" and not p.hide and not p.rejoining and not p.hold
			and p.room=="L03" and p.root and p.root.Parent and (p.root.Position-crank.CFrame.Position).Magnitude<=48 then
			return true
		end
	end
	return false
end
return Moment
