-- The old hatch has only a sill and the cage uses flat, clear mesh
-- panels. Thin local steel at the fittings gives both a real silhouette.
local Screens={}
Screens.__index=Screens
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
-- The lamp of Maintenance burns behind the blades, and they are a skin that comes late or not
-- at all. Until then the plain duct is solid there, so the lamp hangs in front of it, in its
-- old place, and six small paddles do what the blades will do.
local HUB,FRONT,FLOOR=99.42,V(99.08,7.54,-4),V(84,0,-4)

local function steel(group,name,size,cf)
	local p=Instance.new("Part")
	p.Name,p.Size,p.CFrame=name,size,cf
	p.Material,p.Color=Enum.Material.Metal,Color3.fromRGB(48,55,51)
	p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch=true,false,false,false
	p.CastShadow,p.Parent=true,group
	return p
end

function Screens.new(ctx,sets)
	local self=setmetatable({group=Instance.new("Folder"),blades={},angle=0,casts={}},Screens)
	self.group.Name="Lamp screens"
	-- The pool alone disappears beyond the crest of a ramp. Leave a
	-- sliver of the tube visible from the opposite landing.
	self.tubes={}
	for id,set in sets do
		if not set.walk or not set.lead then continue end
		local at=set.lead.at
		local axis=(set.lead.target-at)*V(1,0,1)
		local cf=CFrame.lookAt(at,at+axis)
		steel(self.group,"Conduit",V(.064,3.64,.064),cf*C(0,2,0))
		steel(self.group,"Shade",V(2.43,.15,.38),cf*C(0,.17,0))
		local tube=steel(self.group,"End tube",V(2.14,.114,.14),cf)
		tube.CastShadow=false
		tube.Material=Enum.Material.Neon
		self.tubes[id]={part=tube,lead=set.lead}
	end
	if sets.L01 and sets.L01.lead then
		-- The bulkhead on the west rack. The lens goes out with its lamp. The cage is the
		-- model StoreLamp, and until that has come these ten rods throw the same bars.
		local lead=sets.L01.lead
		local cf=CFrame.lookAt(lead.at,lead.target)
		local lens=steel(self.group,"Store lens",V(.13,.47,.55),cf*C(0,0,.15)*A(0,math.pi/2,0))
		lens.Shape,lens.CastShadow,lens.Material=Enum.PartType.Cylinder,false,Enum.Material.Neon
		self.tubes.L01={part=lens,lead=lead}
		self.guard={}
		for i=0,9 do
			table.insert(self.guard,steel(self.group,"Rack guard",V(.037,.63,.037),cf*A(0,math.rad(46-i*10.7),0)*C(0,.03,-.43)))
		end
	end
	if sets.L04 and sets.L04.lead then
		self.laths={}
		for i=0,4 do
			self.laths[i+1]=steel(self.group,"Hatch lath",V(8.56,.115,.16),C(-16.49,5.36+i*.26,48.83)*A(-.28,0,0))
		end
	end
	if sets.L05 and sets.L05.lead and ctx.world.Scenery:FindFirstChild("Cage") then
		-- The two fixed panels either side of the falling gate.
		self.panels={}
		for _,x in {-15.78,-8.22} do
			for i=-1,1 do table.insert(self.panels,steel(self.group,"Warp",V(.09,9.96,.08),C(x+i*.63,5.1,-15.29))) end
			for i=1,12 do table.insert(self.panels,steel(self.group,"Weft",V(2.08,.082,.08),C(x,i*.78,-15.29))) end
		end
	end
	if sets.L08 and sets.L08.lead then
		-- The rods of the folded leaf are a finger thick. Too thin for a shadow across a room.
		for i=0,6 do steel(self.group,"Leaf rod",V(.09,8.62,.09),C(-78.17,4.4,102.5+i*.7215)).Color=Color3.fromRGB(24,24,21) end
	end
	if sets.L06 and sets.L06.lead then
		-- Couple this to the hand drive.
		local lead=sets.L06.lead
		self.behind=if lead.at.X>HUB then lead else nil
		self.origin=(if self.behind then CFrame.lookAt(FRONT,FLOOR) else CFrame.lookAt(lead.at,lead.target))*C(0,0,-1.24)
		for i=1,6 do
			self.blades[i]=steel(self.group,"Shutter",V(.14,.61,.055),self.origin)
		end
		self.fan=ctx.world.Handles:FindFirstChild("Fan")
	end
	return self
end

local function fallback(self,key,parts,replacement)
	if self[key]==replacement then return end
	self[key]=replacement
	for _,part in parts do
		part.Transparency=if replacement then 1 else 0
	end
end

function Screens:step(ctx,dt)
	if self.group.Parent~=workspace then self.group.Parent=workspace end
	if self.guard then
		local skins=workspace:FindFirstChild("Skins_L01")
		fallback(self,"rail",self.guard,skins and skins:FindFirstChild("StoreLamp"))
	end
	if self.panels then
		local skins=workspace:FindFirstChild("Skins_L05")
		fallback(self,"frame",self.panels,skins and skins:FindFirstChild("CageFrame"))
	end
	if self.laths then
		local skins=workspace:FindFirstChild("Skins_L04")
		fallback(self,"hatch",self.laths,skins and skins:FindFirstChild("ServingHatch"))
	end
	if not self.origin then return end
	local skins=workspace:FindFirstChild("Skins_L06")
	local fan=skins and skins:FindFirstChild("FanBlades")
	local s=ctx.state
	local steady=(ctx.settings.reduced or s.night.facts.fan or s.jobs and s.jobs.ventilation) and true or false
	local rate=self.fan and math.abs(self.fan:GetAttribute("Rate") or 0) or 0
	-- Six openings per turn. At 1.2 rad/s even both edges give 2.30/s.
	if not steady and s.night.act==4 and not s.paused then
		self.angle=(self.angle+math.min(rate,1)*1.2*dt)%(2*math.pi)
	end
	-- By hand it is one dark pass a second. On its motor the fan makes nine, and that is a
	-- strobe. From the moment it runs, and for whoever has asked for less, no blade throws.
	if self.rotor~=fan then
		self.rotor,self.steady=fan,nil
		table.clear(self.casts)
		for _,p in if fan then fan:GetChildren() else {} do
			if p:IsA("BasePart") and p.CastShadow then table.insert(self.casts,p) end
		end
	end
	if self.steady~=steady then
		self.steady=steady
		for _,p in self.casts do p.CastShadow=not steady end
	end
	self.fitted=self.behind~=nil and fan~=nil and skins:FindFirstChild("FanHousing")~=nil
	local idle=steady or self.fitted
	if self.last==self.angle and self.idle==idle then return end
	self.last,self.idle=self.angle,idle
	for i,p in self.blades do
		p.CFrame=self.origin*A(0,0,self.angle+i*math.pi/3)*C(0,.38,0)
		p.Transparency=if idle then 1 else 0
	end
end
function Screens:finish(leads)
	local lamp=self.behind and leads.L06
	if lamp and self.hung~=(self.fitted==true) then
		self.hung=self.fitted==true
		local lead=self.behind
		lamp.Parent.CFrame=if self.hung then CFrame.lookAt(lead.at,lead.target) else CFrame.lookAt(FRONT,FLOOR)
		lamp.Angle=if self.hung then lead.angle else 58
	end
	for id,row in self.tubes do
		local lamp=leads[id]
		local level=if lamp.Enabled then math.clamp(lamp.Brightness/row.lead.power,0,1) else 0
		if row.level~=level then
			row.level=level
			row.part.Color=Color3.fromRGB(18,21,20):Lerp(row.lead.color,level*.8)
			row.part.Material=if level>0 then Enum.Material.Neon else Enum.Material.Metal
		end
	end
end
return Screens
