--!nonstrict
-- Local air, no screen fog. One patch of dust in the beam, one cold breath,
-- and a drop landing on actual wet ground (including the trail on the ramp).
local Air={}
Air.__index=Air
local V,C,RGB=Vector3.new,CFrame.new,Color3.fromRGB
local UP=Vector3.yAxis

local function point(self,name)
	local p=Instance.new("Part")
	p.Name,p.Size,p.Transparency=name,V(.06,.06,.06),1
	p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
	p.Parent=self.group
	return p
end

local function mist(self,name,tint)
	local p=point(self,name)
	local e=Instance.new("ParticleEmitter")
	e.Texture="rbxasset://textures/particles/smoke_main.dds"
	e.Color=ColorSequence.new(tint)
	e.LightInfluence,e.LightEmission=1,0
	e.Enabled,e.Rate=false,0
	e.Speed,e.Lifetime=NumberRange.new(.43,.72),NumberRange.new(.56,1.18)
	e.EmissionDirection,e.SpreadAngle=Enum.NormalId.Front,Vector2.new(16,16)
	e.Size=NumberSequence.new(.13,.83)
	e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),
		NumberSequenceKeypoint.new(.23,.84),NumberSequenceKeypoint.new(1,1)})
	e.Rotation,e.RotSpeed=NumberRange.new(0,360),NumberRange.new(-26,26)
	e.Parent=p
	return e
end

-- A short section of the cone where it crosses the oil mist.
local function shaft(pin)
	local a,b=Instance.new("Attachment"),Instance.new("Attachment")
	a.Parent,b.Parent=pin,pin
	local beam=Instance.new("Beam")
	beam.Attachment0,beam.Attachment1=a,b
	-- Both ends fade to zero. Keep a vertex inside the beam for the crest.
	beam.FaceCamera,beam.Segments=true,4
	beam.Texture,beam.TextureSpeed="rbxasset://textures/particles/smoke_main.dds",0
	beam.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),
		NumberSequenceKeypoint.new(.45,.85),NumberSequenceKeypoint.new(1,1)})
	beam.Color=ColorSequence.new(RGB(210,121,57))
	beam.Width0,beam.Width1,beam.Brightness=.21,.63,.38
	beam.LightEmission,beam.LightInfluence=1,0
	beam.Enabled,beam.Parent=false,pin
	return beam
end

function Air.new(ctx)
	local self=setmetatable({ctx=ctx,clock=0,exhale=0,group=Instance.new("Folder")},Air)
	self.group.Name="Building air"
	self.breath=mist(self,"Breath",RGB(138,166,173))
	self.oil=mist(self,"Oil",RGB(218,127,65))
	self.beam=shaft(self.oil.Parent)
	self.drop=point(self,"Drop")
	self.drop.Material,self.drop.Size,self.drop.Color=Enum.Material.Glass,V(.028,.23,.028),RGB(93,113,117)
	self.splash=mist(self,"Splash",RGB(122,146,148))
	self.splash.Texture="rbxasset://textures/particles/sparkles_main.dds"
	self.splash.Lifetime,self.splash.Size=NumberRange.new(.13,.25),NumberSequence.new(.06,0)
	self.splash.Speed,self.splash.Acceleration=NumberRange.new(1,2.8),-UP*21
	local rays=RaycastParams.new()
	rays.IncludeInstances={ctx.world.Scenery,ctx.world.Gates}
	rays.RespectCanCollide=true
	self.rays=rays
	return self
end

local function drip(self,eye)
	local age=self.clock%3.8
	if self.last and age<self.last then self.wet,self.checked,self.falling=nil,nil,false end
	self.last=age
	if not self.checked then
		self.checked=true
		local ctx=self.ctx
		local trail=ctx.nightView and ctx.nightView.trail
		-- Only where a sole or a palm went, or on a marked wet slab.
		for i=#(trail or {}),1,-1 do
			local at=trail[i]
			if at.shown<1 and (at.part.CFrame.Position-eye).Magnitude<28 then
				self.wet=at.part.CFrame.Position
				break
			end
		end
		local room=ctx.roomLight.sets[ctx.me.room]
		if not self.wet and room and room.drip then
			local hit=workspace:Raycast(room.drip,-UP*9,self.rays)
			if hit and hit.Instance:GetAttribute("Wet") then self.wet=hit.Position end
		end
	end
	if not self.wet or age>.62 then
		if self.falling and self.wet then
			self.splash.Parent.CFrame=CFrame.lookAt(self.wet+UP*.04,self.wet+UP,Vector3.xAxis)
			self.splash:Emit(4)
		end
		self.falling=false
		self.drop.Transparency=1
		return
	end
	self.drop.CFrame=C(self.wet+UP*(.15+5*(1-(age/.62)^2)))
	self.drop.Transparency,self.falling=.33,true
end

local function off(self)
	if not self.group.Parent then return end
	self.group.Parent=nil
	self.oil.Enabled,self.beam.Enabled=false,false
	self.oil:Clear()
	self.breath:Clear()
	self.wet,self.checked,self.falling=nil,nil,false
end

local function inside(p,box)
	local q,h=p-box.center,box.half
	return math.abs(q.X)<h.X and math.abs(q.Y)<h.Y and math.abs(q.Z)<h.Z
end

function Air:step(dt)
	local ctx=self.ctx
	local rooms=ctx.roomLight
	local camera=workspace.CurrentCamera
	local s=ctx.state
	local active=camera and rooms and rooms.on and ctx.me and ctx.me.life=="Up" and not ctx.intro
		and not ctx.settings.reduced and not s.paused
	if not active then
		off(self)
		return
	end
	self.clock+=dt
	local eye=camera.CFrame
	local p=eye.Position
	local cold,oil,distance,tint=false,nil,45,nil
	for _,set in rooms.sets do
		if set.cold and inside(p,set.cold) then cold=true end
		local haze=set.haze or set.oil
		if haze and (haze-p).Magnitude<distance then
			oil,distance=haze,(haze-p).Magnitude
			tint=set.mistColor or (set.lead and set.lead.color) or RGB(218,127,65)
		end
	end
	local room=rooms.sets[ctx.me.room]
	if not cold and not oil and not (room and room.drip) then
		off(self)
		return
	end
	self.group.Parent=workspace
	local phone=rooms.kit.limit==1
	local torch=ctx.torch
	local lit=oil and torch and torch:finds(oil,14)
	if lit then
		local from=torch.cframe.Position
		lit=not workspace:Raycast(from,oil-from,self.rays)
	end
	if lit then
		if tint~=self.tint then
			self.tint=tint
			self.beam.Color=ColorSequence.new(tint)
			self.oil.Color=self.beam.Color
			self.oil:Clear()
		end
		local delta=oil-torch.cframe.Position
		if delta.Magnitude<.01 then delta=eye.LookVector*.01 end
		local offset=delta.Unit*math.min(1.25,delta.Magnitude*.5)
		self.oil.Parent.CFrame=CFrame.lookAt(oil,oil+UP,Vector3.xAxis)
		self.beam.Attachment0.Position=self.oil.Parent.CFrame:VectorToObjectSpace(-offset)
		self.beam.Attachment1.Position=Vector3.zero
		self.beam.Brightness=.38*math.clamp(torch.glow,0,1)
		self.beam.Enabled=true
		self.oil.Rate,self.oil.Enabled=3,not phone
	elseif self.beam.Enabled then
		self.oil.Enabled,self.beam.Enabled=false,false
		self.oil:Clear()
	end
	if cold and not ctx.me.breath and not ctx.localBreath and self.clock>=self.exhale then
		self.breath.Parent.CFrame=eye*C(.12,-.35,-.75)
		self.breath:Emit(if phone then 1 else 3)
		self.exhale=self.clock+2.7
	end
	drip(self,p)
end

function Air:destroy() self.group:Destroy() end
return Air
