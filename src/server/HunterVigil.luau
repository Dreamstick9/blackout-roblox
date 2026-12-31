--!nonstrict
-- A short listen at the place of death. The body's root may be gone.
local Rules = require(script.Parent.HunterRules)
local Vigil = {}
local UP = Vector3.yAxis
function Vigil.begin(self, p)
	if not p.root or not p.root.Parent then self.vigil = nil return end
	self.vigil = {slot=p.slot, point=if p.root then p.root.Position else self.position}
end

function Vigil.task(self)
	return {kind="Loom", untilAt=self.ctx.now + Rules.Loom, turnAt=0}
end

function Vigil.loom(self, dt, task)
	local v, now = self.vigil, self.ctx.now
	if not v then self.task = nil return end
	self:transition("Loom","Over "..v.slot,v.slot)
	if now >= task.turnAt then
		task.turnAt = now + self.dice:between(2.2,4)
		local way = CFrame.Angles(0,self.dice:between(-math.pi,math.pi),0):VectorToWorldSpace(self.facing)
		task.ear = if self.echo and now - self.evidenceAt < 6 then self.echo else self.position + way*16 + UP
	end
	self.attend = task.ear
	self:face(v.point,120,dt)
	if now >= task.untilAt then
		self.vigil, self.task, self.waypoint, self.excluded = nil, nil, nil, {}
		self.nextListen = now + self.dice:between(4,7)
	end
end

return Vigil
