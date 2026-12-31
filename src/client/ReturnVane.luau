-- Tissue strips and pressure recorders share the same air line. The remote
-- dial can be set without electricity. Only an L06 drive raises pressure.
local Vane={}
Vane.__index=Vane
local C,A,V,RGB,M=CFrame.new,CFrame.Angles,Vector3.new,Color3.fromRGB,Enum.Material
local ink,brass=RGB(44,49,42),RGB(165,124,71)
local paper,hem=RGB(222,218,193),RGB(208,200,169)
local folds=5

local function part(model,name,size,frame,tint,material)
	local p=Instance.new("Part")
	p.Name,p.Anchored=name,true
	p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=false,false,false,false
	p.Size,p.CFrame,p.Color,p.Material=size,frame,tint,material
	p.Parent=model
	return p
end

local function inert(p)
	return p and p:IsA("BasePart") and p.Anchored and not p.CanCollide and not p.CanTouch and not p.CanQuery
end

-- Other clips on the same rail carry order tickets. Select the one touching
-- the original fabric. Keep the original parts to restore on teardown.
local function hanging(scene)
	local room=scene:FindFirstChild("L04")
	local pass=room and room:FindFirstChild("TrayReturn",true)
	local strip=pass and pass:FindFirstChild("Tissue")
	local tail=pass and pass:FindFirstChild("Tail")
	if not inert(strip) or not inert(tail) then return end
	local top=strip.CFrame*V(0,strip.Size.Y*.5,0)
	for _,p in pass:GetChildren() do
		if p.Name=="Clip" and inert(p) and (p.CFrame.Position-top).Magnitude<.12 then
			return p.CFrame*C(0,-.064,0),strip,tail
		end
	end
end

local function witness(scene,index)
	local side=index.Name=="IndexClutch"
	local anchor,old,tail
	if side then
		local shell=index:FindFirstChild("DialHead")
		if not shell or not shell:IsA("BasePart") or not shell.Anchored then return end
		anchor=shell.CFrame*C(1.776,.772,-.781)
	else
		anchor,old,tail=hanging(scene)
		if not anchor then return end
	end
	local m=Instance.new("Model")
	m.Name="Air witness"
	local scale=if side then .86 else 1
	local cloth={root=anchor,scale=scale,index=index,model=m,panels={},marks={}}
	if side then
		-- The small slot screws onto the outside cheek, clear of the rim.
		part(m,"Manifold",V(.464,.502,1.006),anchor*C(0,.065,.57),RGB(68,83,80),M.Metal)
		part(m,"Mouth",V(.385,.279,.042),anchor*C(0,.068,.049),ink,M.Metal)
		for i=0,2 do
			part(m,"Louvre",V(.369,.039,.064),anchor*C(0,.022+i*.081,.016)*A(.36,0,0),brass,M.Metal)
		end
	end
	for i=1,folds do
		local size=V(.29-i*.012,.201,.021)*scale
		-- A fabric normal map at this scale can swallow the printed marks.
		cloth.panels[i]=part(m,"Tissue"..i,size,anchor,paper:Lerp(hem,(i-1)/4),M.SmoothPlastic)
	end
	for i=1,3 do
		cloth.marks[i]=part(m,"Notch"..i,V(.038,.129,.014)*scale,anchor,ink,M.SmoothPlastic)
	end
	if old then
		cloth.old,cloth.tail=old,tail
		cloth.first,cloth.last=old.Transparency,tail.Transparency
	end
	return cloth
end

local function modeOf(s)
	local j=s.jobs
	if s.phase~="Active" then return "rest" end
	if j.returnMark~=j.target or j.clutchMark~=j.target then
		return if j.returnMark==0 and j.clutchMark==0 then "rest" else "mismatch"
	end
	if not j.aligned or not s.grid.machines.L06 then return "indexed" end
	if j.ventilation then return "running" end
	for _,p in s.crew do
		local h=p.hold
		if h and h.id=="Fan" and p.connected and p.life=="Up" and not p.hand
			and p.room=="L06" and s.now>=h.start and s.now<h.finish then return "test" end
	end
	return "indexed"
end

-- Moving a notch gives one short mechanical flutter. A mismatched strip
-- turns inward at the unfinished dial, outward at its matched partner.
local function profile(mode,matched)
	if mode=="running" then return 1.4,.054 end
	if mode=="test" then return .99,.18 end
	if mode=="mismatch" then
		local sign=if matched then 1 else -1
		return sign*.16,sign*.31
	end
	if mode=="indexed" then return 0,0 end
	return .052,.217
end

local function pose(sheet,target,pulse,phase)
	local base=sheet.root
	local scale=sheet.scale
	local length=.187*scale
	for i,p in sheet.panels do
		local u=(i-1)/(folds-1)
		local wave=pulse*u*math.sin(phase-u*4)
		local angle=sheet.angle+sheet.curl*u+wave
		local at=base*A(.035+.07*u+wave*.25,0,angle)
		p.CFrame=at*C(0,-length*.5,0)
		base=C(at*V(0,-length,0))*sheet.root.Rotation
		if i==3 then
			for j,bar in sheet.marks do
				if j<=target then bar.CFrame=p.CFrame*C((j-(target+1)*.5)*.069*scale,0,-.014*scale) end
			end
		end
	end
end

function Vane.new(ctx)
	local self=setmetatable({ctx=ctx,sheets={},gauges={},clock=0,elapsed=0},Vane)
	local w=ctx.world
	if not w:GetAttribute("Detailed") or w:GetAttribute("Rig") then return self end
	for key,name in {returnMark="IndexReturn",clutchMark="IndexClutch"} do
		local index=w.Scenery:FindFirstChild(name)
		if index then self.sheets[key]=witness(w.Scenery,index) end
	end
	for _,lane in w.Scenery:GetChildren() do
		local station=lane:FindFirstChild("Instrument air")
		local axis=station and station:FindFirstChild("Mount_Barograph")
		local blade=axis and axis:FindFirstChild("Needle")
		if inert(blade) then self.gauges[blade]={axis=axis.CFrame,home=blade.CFrame} end
	end
	local hall=w.Scenery:FindFirstChild("L05")
	local face=hall and hall:FindFirstChild("Return air",true)
	local pivot=face and face:FindFirstChild("Spindle")
	local pointer=pivot and pivot:FindFirstChild("Needle")
	if inert(pointer) then
		self.gauges[pointer]={axis=pivot.CFrame,home=pointer.CFrame,
			sweep=pivot:GetAttribute("Sweep"),centre=pivot:GetAttribute("Centre")}
	end
	return self
end

function Vane:step(dt)
	local ctx=self.ctx
	local s=ctx and ctx.state
	if not s or not s.jobs or not s.jobs.target or not s.grid or s.paused or ctx.stale then return end
	if not next(self.sheets) and not next(self.gauges) then return end
	local j=s.jobs
	local reduced=ctx.settings.reduced
	local reset=s.epoch~=self.epoch or reduced~=self.reduced
	local mode=self.mode
	if reset or self.serial~=s.serial or s.serial==nil then
		mode=modeOf(s)
		self.serial=s.serial
	end
	local changed=reset or mode~=self.mode or j.returnMark~=self.first or j.clutchMark~=self.second or j.target~=self.target
	if changed then
		self.epoch,self.reduced,self.mode=s.epoch,reduced,mode
		self.startPressure=self.pressure or 0
		self.goalPressure=if mode=="running" then 1 elseif mode=="test" then .57 else 0
		self.first,self.second,self.target=j.returnMark,j.clutchMark,j.target
		self.time=if mode=="test" then .38 elseif mode=="running" then .29 else .31
		self.settle=if mode=="mismatch" then .81 else self.time
		self.elapsed=if reduced or reset then 1 else 0
		for key,sheet in self.sheets do
			sheet.from,sheet.bend=sheet.angle or 0,sheet.curl or 0
			sheet.to,sheet.fold=profile(mode,j[key]==j.target)
			for i,bar in sheet.marks do bar.Transparency=if i<=self.target then 0 else 1 end
		end
	elseif self.elapsed>=self.settle and (mode~="test" or reduced) then return end
	self.clock+=dt
	if self.clock<1/30-.00001 and not changed then return end
	self.elapsed+=self.clock
	self.clock=0
	local t=math.min(1,self.elapsed/self.time)
	local k=t*t*(3-2*t)
	local pulse=if reduced then 0 elseif mode=="test" then .163*k
		elseif mode=="mismatch" then .28*math.max(0,1-self.elapsed/self.settle)^2 else 0
	local pressure=self.startPressure+(self.goalPressure-self.startPressure)*k
	if mode=="test" then pressure+=.18*pulse*math.sin(self.elapsed*15) end
	if pressure~=self.pressure then
		self.pressure=pressure
		local hand=A(0,0,(.5-pressure)*math.pi)*C(0,121/280,150/280)
		for blade,gauge in self.gauges do
			local pose=if gauge.sweep then A(0,0,(.5-pressure)*gauge.sweep)*C(0,gauge.centre,0) else hand
			blade.CFrame=gauge.axis*pose
		end
	end
	for _,sheet in self.sheets do
		sheet.angle=sheet.from+(sheet.to-sheet.from)*k
		sheet.curl=sheet.bend+(sheet.fold-sheet.bend)*k
		pose(sheet,self.target,pulse,self.elapsed*21)
		if sheet.index then
			-- Publish only the complete, posed strip on the first snapshot.
			if sheet.old then sheet.old.Transparency,sheet.tail.Transparency=1,1 end
			sheet.model.Parent=sheet.index
			sheet.index=nil
		end
	end
end

function Vane:destroy()
	for blade,gauge in self.gauges do
		if blade.Parent then blade.CFrame=gauge.home end
	end
	table.clear(self.gauges)
	for _,sheet in self.sheets do
		if sheet.old and sheet.old.Parent then sheet.old.Transparency=sheet.first end
		if sheet.tail and sheet.tail.Parent then sheet.tail.Transparency=sheet.last end
		sheet.model:Destroy()
	end
	table.clear(self.sheets)
	self.ctx=nil
end
return Vane
