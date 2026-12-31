-- Presentation of the optional proving floor. Controls do not modify hinges,
-- light timers, flight outcomes or the live shift's cargo and inventory.
local Players=game:GetService("Players")
local U=require(script.Parent.Stock)
local View={}
View.__index=View
local V,C,A,M=Vector3.new,CFrame.new,CFrame.Angles,Enum.Material
local dim=Color3.fromRGB(75,82,81)
local cone=math.cos(math.rad(18))

-- Replication and client finishes can both arrive after the rack is in use.
-- Coalesce source changes into one swap before GripView reads this frame.
local function template(self,source)
	for _,link in self.tinLinks do link:Disconnect() end
	table.clear(self.tinLinks)
	self.tinSource=source
	if not source then return end
	local function changed() self.tinDirty=true end
	self.tinLinks={
		source.DescendantAdded:Connect(changed),
		source.DescendantRemoving:Connect(changed),
		source:GetAttributeChangedSignal("TransitPanels"):Connect(changed),
		source:GetPropertyChangedSignal("PrimaryPart"):Connect(changed),
	}
	changed()
end
local function refresh(self)
	self.tinDirty=false
	local source=self.tinSource
	if not source or not source.Parent or not source.PrimaryPart then return end
	-- Keep the last complete copy through a split delivery of native parts
	-- and mesh panels. Practice has only the origin and the visual pieces.
	local count=source:GetAttribute("TransitPanels")
	local parts=source:GetChildren()
	if #parts~=(count or 6)+1 then return end
	for _,p in parts do
		if p~=source.PrimaryPart and not p:IsA(if count then "MeshPart" else "Part") then return end
	end
	local copy=source:Clone()
	if not copy then return end
	copy.Name="Tin on loan"
	if self.tin then self.tin:Destroy() end
	self.tin,self.resting=copy,nil
end
function View.new(ctx)
	local self=setmetatable({ctx=ctx,signs={},lamps={},panels={},tinLinks={}},View)
	local site=ctx.world.Scenery:FindFirstChild("Practice")
	if not site then return self end
	self.site=site
	self.tinAdded=ctx.shared.ChildAdded:Connect(function(child)
		if child.Name=="PracticeTin" then template(self,child) end
	end)
	self.tinRemoved=ctx.shared.ChildRemoved:Connect(function(child)
		if child==self.tinSource then template(self,nil) end
	end)
	template(self,ctx.shared:FindFirstChild("PracticeTin"))
	for _,name in {"Car controls","Return controls"} do
		local body=site[name]
		local lever,button=body.Shifter,body.Plunger
		table.insert(self.panels,{lever=lever,button=button,axle=lever:GetPivot(),rest=button:GetPivot(),
			lamps={body.Delay1,body.Delay2,body.Delay3},lit=body.Delay1:GetAttribute("LitColor")})
	end
	self.targets=site.Controls:GetChildren()
	for _,part in site.Signals:GetDescendants() do
		local lane=part:GetAttribute("LiveLane")
		local id=lane or part:GetAttribute("OpenLane")
		if id and (part:IsA("BasePart") or part:IsA("TextLabel")) then
			table.insert(self.signs,{obj=part,lane=id,power=lane~=nil,lit=part:GetAttribute("LitColor")})
		elseif part:IsA("Light") and part.Parent:GetAttribute("LiveLane") then
			table.insert(self.signs,{obj=part,lane=part.Parent:GetAttribute("LiveLane"),power=true})
		end
	end
	for _,p in site:GetDescendants() do
		if p:IsA("Light") and not p:IsDescendantOf(site.Signals) and p.Enabled then
			table.insert(self.lamps,p)
		end
	end
	return self
end
local function switch(self,state)
	for _,item in self.signs do
		local on=false
		if state then
			if item.power then on=state.power==item.lane
			elseif item.lane=="A" then on=state.aOpen else on=state.bOpen end
		end
		if on==item.on then continue end
		item.on=on
		local obj=item.obj
		if obj:IsA("Light") then obj.Enabled=on==true
		elseif obj:IsA("TextLabel") then
			if item.power then obj.Text=if on then "LIVE" else "DARK"
			else obj.Text=if on then "OPEN" else "SHUT" end
		else
			obj.Color=if on then item.lit else dim
			obj.Material=if on then M.Neon else M.SmoothPlastic
		end
	end
end
function View:clock()
	return (self.real or 0)+math.clamp(os.clock()-(self.received or os.clock()),0,.8)
end
local function move(self,d,dt,snap)
	local count=if d.feed then math.clamp(math.ceil(d.at-self:clock()),1,3) else 0
	if self.count~=count then
		self.count=count
		for _,r in self.panels do
			for i,led in r.lamps do
				led.Material=if i<=count then M.Neon else M.SmoothPlastic
				led.Color=if i<=count then r.lit else dim
			end
		end
	end
	local release=if d.feed then .088 else 0
	local gate=if d.moving or (d.aOpen==d.bOpen) then 0 elseif d.aOpen then .82 else -.82
	if self.angle==gate and self.travel==release then return end
	if snap or self.ctx.settings.reduced or self.angle==nil then self.angle,self.travel=gate,release
	else
		self.angle+=math.clamp(gate-self.angle,-dt*6.4,dt*6.4)
		self.travel+=math.clamp(release-self.travel,-dt*.79,dt*.79)
	end
	for _,r in self.panels do
		r.lever:PivotTo(r.axle*A(self.angle,0,0))
		r.button:PivotTo(r.rest*C(0,0,self.travel))
	end
end
function View:step(dt)
	local site,ctx=self.site,self.ctx
	if not site then return end
	local d=ctx.state.practice
	local live=ctx.me.practice==true and ctx.state.phase=="Lobby" and d~=nil
	local snap=live~=self.live
	if snap then
		self.live=live
		for _,lamp in self.lamps do lamp.Enabled=live end
		if not live then
			switch(self,nil)
			if self.tin then self.tin.Parent=nil end
			self.real,self.revision,self.resting=nil,nil,nil
		end
	end
	if not live then return end
	if self.real~=d.real then self.received,self.real=os.clock(),d.real end
	move(self,d,dt,snap)
	if self.serial~=ctx.state.serial then
		self.serial=ctx.state.serial
		switch(self,d)
	end
	if self.tinDirty then refresh(self) end
	if not self.tin then return end
	local cf
	local f=d.flight
	if f then
		local elapsed=math.clamp(self:clock()-f.start,0,f.finish-f.start)
		cf=C(f.origin+f.velocity*elapsed-V(0,32*elapsed*elapsed,0))*A(elapsed*9,elapsed*2,0)*C(0,-.385,0)
	elseif d.carrier~=0 then
		if d.carrier~=ctx.me.slot then
			local q=ctx.state.crew[tostring(d.carrier)]
			local player=q and Players:GetPlayerByUserId(q.userId)
			local hand=player and player.Character and player.Character:FindFirstChild("RightHand")
			if hand then cf=hand.CFrame*C(0,-.49,-.36) end
		end
	else
		if self.resting and self.tin.Parent then return end
		cf=site.TinRest.CFrame
	end
	self.resting=d.carrier==0 and f==nil
	if cf then
		self.tin:PivotTo(cf)
		if not self.tin.Parent then self.tin.Parent=site end
	elseif self.tin.Parent then self.tin.Parent=nil end
end
function View:scan(root,camera)
	local d=self.ctx.state.practice
	if not self.site or not d or not root or not camera then return nil end
	local eye=camera.CFrame
	local which,best=nil,cone
	local rays=self.ctx.input.focus.rays
	for _,part in self.targets do
		if not part:IsA("BasePart") then continue end
		local at=part.Position
		local delta=at-eye.Position
		if delta.Magnitude<.02 or (root.Position-at).Magnitude>self.ctx.rules.Reach then continue end
		local dot=delta.Unit:Dot(eye.LookVector)
		if dot<best or workspace:Raycast(eye.Position,delta,rays) then continue end
		which,best=part,dot
	end
	if not which then return nil end
	local label=which:GetAttribute("Label")
	local id=which.Name
	local now=self:clock()
	local unavailable
	if self.ctx.me.practiceTin then unavailable="Return tin first"
	elseif id=="Bell" then unavailable="Try a tin from the rack"
	elseif id=="Rack" then
		if d.carrier~=0 then unavailable="Tin on loan"
		elseif d.flight then unavailable="Tin in flight" end
	elseif id:sub(1,4)=="Feed" then
		if d.feed then unavailable="Switching"
		elseif now<d.coolUntil then unavailable="Ready in "..math.ceil(d.coolUntil-now).." s" end
	elseif d.moving then unavailable="Moving"
	elseif now<d.gateUntil then unavailable="Ready in "..math.ceil(d.gateUntil-now).." s" end
	return {part=which,id=id,label=unavailable or label,usable=not unavailable,revision=d.revision}
end
function View:prompt()
	local ctx=self.ctx
	local d,p=ctx.state.practice,ctx.me
	if not d or ctx.stale then return nil,"Waiting for signal" end
	local now=self:clock()
	local top
	if d.feed then
		top="Feed to "..d.feed.."   /   "..math.clamp(math.ceil(d.at-now),1,3).." s"
	elseif d.moving then top="Opening lane "..d.moving
	elseif d.blocked then top="Safety stop   /   Flip again"
	elseif d.ping and now<d.ping.untilAt then
		top=ctx.rules.Marks[d.ping.slot].."   /   Lane "..d.ping.lane
	else
		local here,ready=0,0
		for _,mate in ctx.state.crew do
			if mate.connected then
				here+=1
				if mate.ready then ready+=1 end
			end
		end
		if ready>0 then top=ready.." / "..here.."   ready" end
	end
	local f=ctx.focus
	local line
	if ctx.preview then line=ctx.preview
	elseif p.practiceTin then
		line=if ctx.settings.latch then U.field(ctx,"Action","%s   Aim at bell","Tap Throw to aim")
			else U.field(ctx,"Action","Hold %s   Aim at bell","Hold Throw to aim")
	elseif f and f.label~="Moving" and f.label~="Switching" then
		line=if f.usable then U.field(ctx,"Use","%s   ")..f.label else f.label
	end
	local ready=if ctx.mode()=="Keyboard" then "     Enter   Ready" else U.field(ctx,"Accept","     %s   Ready")
	local hint=if ctx.preview then U.field(ctx,"Cancel","%s   Cancel aim")
		elseif p.practiceTin then U.field(ctx,"Drop","%s   Return tin")..ready
		else U.field(ctx,"Cancel","%s   Counter")..U.field(ctx,"Radio","     %s   Ping")..ready
	return line,top,if hint~="" then hint else nil
end
function View:destroy()
	if self.tinAdded then self.tinAdded:Disconnect() end
	if self.tinRemoved then self.tinRemoved:Disconnect() end
	template(self,nil)
	if self.tin then self.tin:Destroy() end
	self.tin=nil
end
return View
