-- The sealed cold store shares its high-speed winding with Maintenance.
-- Only its window film and the fan rotors are client-side effects.
local Pane=require(script.Parent.ColdPane)
local Canvases=require(script.Parent.Canvases)
local Store={}
Store.__index=Store
local turn=2*math.pi
local A=CFrame.Angles

local function bind(wheel,model)
	-- Model.WorldPivot may start at the bounding-box center on a peer.
	-- All parts arrive in the rest pose, including the off-centre boss.
	model.WorldPivot=wheel.home
	wheel.model=model
end

function Store.new(ctx)
	local self=setmetatable({ctx=ctx,wheels={}},Store)
	local scene=ctx.world:FindFirstChild("Scenery")
	local ramp=scene and scene:FindFirstChild("L09_L01")
	local room=ramp and ramp:FindFirstChild("Cold store")
	local pane=room and room:FindFirstChild("Inspection pane")
	if not pane then return self end
	self.window=pane.CFrame
	self.half=pane.Size*.5
	for _,anchor in room:GetDescendants() do
		if anchor:GetAttribute("Hardware")~="ColdRotor" then continue end
		local i=anchor:GetAttribute("Bank")
		local proxy=anchor:FindFirstChild("Proxy")
		if (i~=1 and i~=2) or not proxy or not proxy.Value then continue end
		local w={home=anchor.CFrame,proxy=proxy.Value,ratio=if i==1 then 1 else 4.87/5.2}
		w.center=self.window:PointToObjectSpace(w.home.Position)
		bind(w,w.proxy)
		table.insert(self.wheels,w)
	end
	-- The rebuilt walk has a closed wall where the window was. Frost on it would be for nobody.
	local makes=ctx.shared and ctx.shared:FindFirstChild("Makes")
	if not Canvases.covered("L09_L01") and (makes or game:GetService("RunService"):IsStudio()) then
		local touch=game:GetService("UserInputService").TouchEnabled
		task.spawn(function()
			if makes and not require(makes).client(ctx.shared,120) then return end
			local film=Pane.mount(pane,touch,function() return not self.dead end)
			if self.dead then film:destroy() return end
			self.film=film
			if film.reason then warn("[BLACKOUT] Cold film unavailable",film.reason) end
		end)
	end
	return self
end

local function reset(self)
	for _,w in self.wheels do
		w.angle=0
		if w.model.Parent then w.model:PivotTo(w.home) end
	end
	self.speed=nil
end

-- In this corridor a point on a rotor can be seen only through the
-- inspection glass. Test its whole bounding sphere, first against the four
-- edges of the glass as seen from the eye, then against the camera frustum.
-- An invalidated local shadow in this area can redraw an entire shadow pass.
local radius=1.82
local function outside(a,b,half,z,depth)
	local v=a-half
	return v*depth+(b-half)*z>radius*math.sqrt(v*v+z*z)
end
local function visible(self,w,eye,camera)
	local p,h=w.center,self.half
	if outside(eye.X,p.X,h.X,eye.Z,-p.Z) or outside(-eye.X,-p.X,h.X,eye.Z,-p.Z)
		or outside(eye.Y,p.Y,h.Y,eye.Z,-p.Z) or outside(-eye.Y,-p.Y,h.Y,eye.Z,-p.Z) then return false end
	local size=camera.ViewportSize
	if size.Y<=1 then return true end
	if self.lens~=camera.FieldOfView or self.size~=size then
		self.size,self.lens=size,camera.FieldOfView
		local v=math.tan(math.rad(self.lens)*.5)
		self.tv,self.th=v*1.05,v*size.X/size.Y*1.08
		self.padX=radius*math.sqrt(1+self.th^2)
		self.padY=radius*math.sqrt(1+self.tv^2)
	end
	local pt=camera.CFrame:PointToObjectSpace(w.home.Position)
	return pt.Z<radius and math.abs(pt.X)<=self.padX-self.th*pt.Z
		and math.abs(pt.Y)<=self.padY-self.tv*pt.Z
end

function Store:step(dt)
	if not self.window or self.dead then return end
	local s=self.ctx.state
	if not s or s.phase~="Active" or self.ctx.settings.reduced then
		if self.speed then reset(self) end
		return
	end
	if self.ctx.stale or s.paused then return end
	if self.epoch~=s.epoch then
		reset(self)
		self.epoch=s.epoch
	end
	local live=s.grid.machines.L06
	local target=if live then 5.2 else .36
	local old=self.speed or target
	-- Integrate the decaying difference exactly, including unseen travel.
	local tau=if live then .78 else 1.63
	local speed=target+(old-target)*math.exp(-dt/tau)
	self.speed=speed
	local d=target*dt+(old-speed)*tau
	local camera=workspace.CurrentCamera
	local eye=camera and self.window:PointToObjectSpace(camera.CFrame.Position)
	local near=eye and eye.Z>0 and eye:Dot(eye)<36*36
	for _,w in self.wheels do
		w.angle=(w.angle-d*w.ratio)%turn
		if not near or not visible(self,w,eye,camera) then continue end
		if not w.model.Parent then bind(w,w.proxy) end
		if w.model==w.proxy then
			local ref=w.proxy:FindFirstChild("Render")
			if ref and ref.Value then
				w.proxy:PivotTo(w.home)
				bind(w,ref.Value)
			end
		end
		if w.model.Parent then w.model:PivotTo(w.home*A(0,0,w.angle)) end
	end
end

function Store:destroy()
	if self.dead then return end
	self.dead=true
	if self.film then self.film:destroy() end
	reset(self)
end

return Store
