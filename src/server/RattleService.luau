--!strict
-- Guard.sample is the sole producer. Never accept a client collision claim.
local Rattle={}
Rattle.__index=Rattle

function Rattle.new(ctx:any,rims:any)
	return setmetatable({ctx=ctx,rims=rims.new(ctx.world,ctx.clear),nextAt={},epoch=ctx.epoch},Rattle)
end

function Rattle:sweep(p:any,from:Vector3,here:Vector3)
	local ctx=self.ctx
	if ctx.phase~="Active" or ctx.paused or ctx.preparing or p.rejoining or p.life~="Up" then return end
	local kind,point,push=self.rims:cross(ctx.epoch,p.slot,p.validated,from,here)
	if not kind then return end
	if self.epoch~=ctx.epoch then
		self.epoch=ctx.epoch
		table.clear(self.nextAt)
	end
	if not p.sprint or p.crouch or (p.hand and not p.boosting) or p.speed<=16 then return end
	if p.root.CFrame.LookVector:Dot(here-from)<=.08*(here-from).Magnitude then return end
	if ctx.now<(self.nextAt[kind] or 0) then return end
	self.nextAt[kind]=ctx.now+1.3
	ctx.emit("Clatter",point,kind,push)
	-- Cargo's impact merge and fatigue follow the fixture, regardless of operator.
	ctx.noise(point,24,"Impact",p.slot,"Rattle/"..kind)
	ctx.trace("Clatter",kind.." / "..p.slot)
end
return Rattle
