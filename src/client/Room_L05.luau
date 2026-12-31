-- Only the empty hall changes between visits. The live count belongs to
-- Rate, and what comes up the chain at the winch to CageView.
-- Light, what is taken away and what is painted on: all of it stands in HallLook.
local found,Hall=pcall(function() return require(script.Parent.HallLook) end)
if not found or type(Hall)~="table" or not Hall.new then Hall=nil end
local Room={look=Hall and Hall.look}
Room.__index=Room
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local doors={V(-30,0,3),V(30,0,-2.5),V(0,0,-26),V(-30,0,16),V(-30,0,-16),V(30,0,-16.5)}
local takes={"tape_marsh5","tape_marsh6"}
-- Knocked over, no two alike: one on its back, one on its left side, two on the right.
local side=A(0,0,math.pi/2)
local loose={C(5.6,1.03,-5.2)*A(0,.55,0)*A(-math.pi/2,0,0),C(8.1,.96,-1.2)*A(0,-1.2,0)*side,
	C(4.4,.96,1.6)*A(0,2.4,0)*side:Inverse(),C(7.6,.96,5.3)*A(0,.35,0)*side}
local TURN,WORDS,WAITS=2.1,2.65,4
local ramp=A(0,-math.pi/2,0)

-- The plain set has no mounted seats. Give it the same centre and +Z front
-- as the four ChairLine sites. Everything lives on this client.
local function plain()
	local seat=Instance.new("Model")
	seat.Name="Mess seat"
	local function part(name,size,at,paint)
		local p=Instance.new("Part")
		p.Name,p.Size,p.CFrame=name,size,at
		p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
		p.Material=Enum.Material.Metal
		p.Color=if paint then Color3.fromRGB(57,73,67) else Color3.fromRGB(46,47,44)
		p.Parent=seat
	end
	part("Pan",V(1.76,.15,1.61),C(0,1.57,0),true)
	part("Back",V(1.71,.93,.12),C(0,2.92,-.91)*A(-.11,0,0),true)
	for _,s in {-1,1} do
		part("Leg",V(.085,1.58,.085),C(.8*s,.79,.7))
		part("Stile",V(.085,3.28,.085),C(.8*s,1.64,-.73)*A(-.046,0,0))
		part("Stretcher",V(.07,.07,1.45),C(.8*s,.69,-.02))
	end
	part("Brace",V(1.61,.08,.08),C(0,1.42,.67))
	seat.WorldPivot=C()
	return seat
end

local function layout(setting,saved,count,i)
	if not saved and setting~="Line" and not (setting=="One" and i==2) then
		return loose[i]
	end
	local door,n
	if saved then door,n=saved:match("^([1-6])/([1-5])$") end
	if setting=="One" and not saved then return C(6.4,0,-1.2)*ramp end
	count=tonumber(n) or count
	if i>count then return nil end
	local at=V(6.4,0,(i-(count+1)/2)*2.4)
	local target=doors[tonumber(door)]
	if target then return CFrame.lookAt(at,at*2-target) end
	return C(at)*ramp
end

-- Keep the shared lamp and its plain steel. Where the dimensional mesh is
-- installed, it supplies the fine grid and replaces only the drawn strokes.
local panels={["Back wall"]=true,["West wall"]=true,["East wall"]=true,
	["Front west"]=true,["Front east"]=true,["Over gate"]=true,Roof=true}
local leaves={CageGate=true,CageGateBent=true,CageGateTorn=true}
local function clearSteel(self)
	for part,old in self.steel do
		if part.Parent then
			if part:IsA("SurfaceGui") then part.Enabled=old else part.CastShadow=old end
		end
	end
	table.clear(self.steel)
	self.frame,self.gate,self.cage=nil,nil,nil
end
local function steel(self,frame,gate)
	-- ModelSkins restores the original print state on unload. Saving its
	-- already suppressed state here would hide the plain lattice again.
	if frame and frame:GetAttribute("OwnsLattice") then frame=nil end
	if gate and gate:GetAttribute("OwnsLattice") then gate=nil end
	local cage=self.ctx.world.Scenery:FindFirstChild("Cage")
	if self.cage==cage and self.frame==frame and self.gate==gate then return end
	clearSteel(self)
	if not cage then return end
	self.cage,self.frame,self.gate=cage,frame,gate
	for _,skin in {frame,gate} do
		for _,p in skin:GetChildren() do
			if p:IsA("BasePart") then
				self.steel[p]=p.CastShadow
				p.CastShadow=true
			end
		end
	end
	for _,p in cage:GetDescendants() do
		if p:IsA("SurfaceGui") and p.Name=="Print" and
			(frame and panels[p.Parent.Name] or gate and p.Parent.Name=="Web") then
			self.steel[p]=p.Enabled
			p.Enabled=false
		end
	end
end
local function restore(self)
	for model,site in self.homes do
		-- A streamed model can come back as the same instance. Restore its
		-- original site while detached as well. Destroyed clones have no parts.
		if model.Parent or site.part and site.part.Parent==model then model:PivotTo(site.home) end
	end
	for p,alpha in self.hidden do
		if p.Parent then p.LocalTransparencyModifier=alpha end
	end
	table.clear(self.homes)
	table.clear(self.hidden)
	for _,seat in self.plain do seat.Parent=nil end
	self.layout=nil
end

local function chairs(self,n,row,now)
	local setting,saved=row and row.setting,row and row.saved
	local count=math.clamp(n.size or 1,1,4)
	local key=saved or (setting or "Down")..count
	if self.layout==key and now<self.scan then return end
	self.scan=now+.3
	local folder=workspace:FindFirstChild("Skins_L05")
	local fitted={}
	local frame,gate
	if folder then
		for _,m in folder:GetChildren() do
			if m.Name=="CageFrame" then frame=m end
			if leaves[m.Name] then gate=m end
			if m.Name=="ChairLine" and m:IsA("Model") then
				local site=self.homes[m]
				local home=if site then site.home else m:GetPivot()
				local index=math.clamp(math.round(home.Position.Z/2.4+2.5),1,4)
				fitted[index]=m
			end
		end
	end
	steel(self,frame,gate)
	local changed=self.layout~=key
	for i=1,4 do if fitted[i]~=self.fitted[i] then changed=true end end
	if not changed then return end
	restore(self)
	self.layout,self.fitted=key,fitted
	for i=1,5 do
		local cf=layout(setting,saved,count,i)
		local m=fitted[i]
		if m then
			self.homes[m]={home=m:GetPivot(),part=m:FindFirstChildWhichIsA("BasePart")}
			if not cf then
				for _,p in m:GetChildren() do
					if p:IsA("BasePart") then
						self.hidden[p]=p.LocalTransparencyModifier
						p.LocalTransparencyModifier=1
					end
				end
			end
		elseif cf then
			m=self.plain[i] or plain()
			self.plain[i]=m
		end
		if cf then
			m:PivotTo(cf)
			if not fitted[i] then m.Parent=self.folder end
		end
	end
end

-- Everybody sees the same pose at the same server time. Start on the
-- ramp line and seat the last foot before the first word.
local function turn(self,row,now)
	if not row or row.kind~="RollCall" or row.setting~="Line" or not row.saved then return end
	local age=now-row.at
	if age>TURN and not self.turning then return end
	self.turning=age<TURN and not self.ctx.settings.reduced
	-- Near a half turn, shortest-path interpolation can send adjacent
	-- chairs in opposite directions. Turn the row toward the same aisle.
	local door=doors[tonumber(row.saved:match("^(%d)/"))]
	if not door then return end
	for i=1,5 do
		local m=self.fitted[i] or self.plain[i]
		local target=layout("Line",row.saved,1,i)
		if target and m and m.Parent then
			local alpha=if self.turning then math.clamp((age-(i-1)*.16)/1.62,0,1) else 1
			local delta=door-target.Position
			local angle=math.atan2(delta.Z,-delta.X)
			if door.X>0 and angle<0 then angle+=2*math.pi end
			m:PivotTo(C(target.Position)*ramp*A(0,angle*alpha*alpha*(3-2*alpha),0))
		end
	end
end

local function stopCount(self)
	if self.cut then self.cut() self.cut=nil end
	self.speaker=nil
end

local function count(self,n,row,now)
	local ctx,deal=self.ctx,n.rate
	if not deal or deal.kind~="RollCall" or deal.room~="L05" then stopCount(self) return end
	local age=now-deal.at
	if age<0 then
		if self.prepared~=deal.id then
			self.prepared=deal.id
			if ctx.dread and ctx.dread.hush then ctx.dread:hush(-age) end
			if ctx.voice and ctx.voice.prepare then ctx.voice:prepare(takes) end
		end
		return
	end
	local actor=ctx.world:FindFirstChild("Crawler")
	local root=actor and actor:FindFirstChild("Root")
	if not row or row.kind~="RollCall" or row.id~=deal.id or age>=row.seconds or not root
		or self.speaker and self.speaker~=root or root:GetAttribute("Mode")=="Dormant" then
		stopCount(self)
		return
	end
	if self.turned~=row.id then
		self.turned=row.id
		if age<.55 and row.setting=="Line" and not ctx.settings.reduced then
			local mix=ctx.audio and ctx.audio.mix
			local source=V(6.4,.15,0)
			if not (mix and mix.record and mix:record("b_chairs_turn",source,46,.24,1,2,age,TURN-age)) then
				if ctx.dread and ctx.dread.foley then ctx.dread:foley("Creak",source,.13,.8) end
			end
		end
	end
	-- If a speaker has the word he waits for it. All of it still fits into the scene.
	if self.spoken==row.id or age<WORDS or age>WORDS+(if self.waits==row.id then WAITS else .6) or not ctx.voice then return end
	self.waits=row.id
	if ctx.voice.roomCall then
		self.cut=ctx.voice:roomCall("HallCount",takes,root)
		if not self.cut then return end
		self.speaker=root
	elseif ctx.threat then
		ctx.voice:say("HallCount",{takes=takes,mimic=true,keep=.5})
	end
	self.spoken=row.id
end

function Room.new(ctx)
	local folder=Instance.new("Folder")
	folder.Name="Hall seats"
	return setmetatable({ctx=ctx,folder=folder,hall=Hall and Hall.new(ctx),plain={},fitted={},homes={},hidden={},steel={}},Room)
end
function Room:step()
	local ctx=self.ctx
	local s,me=ctx.state,ctx.me
	if s and s.epoch~=self.epoch then
		self.epoch,self.spoken,self.prepared,self.turned,self.waits=s.epoch,nil,nil,nil,nil
		self.turning=nil
		stopCount(self)
		clearSteel(self)
		restore(self)
	end
	local n=s and s.night
	if not n or s.phase~="Active" or not me or me.rejoining or me.life~="Up" or ctx.climb and ctx.climb.on then
		stopCount(self)
		clearSteel(self)
		if self.layout then restore(self) end
		self.folder.Parent=nil
		if self.hall then self.hall:step(false) end
		return
	end
	if s.paused then return end
	local now=ctx.now()
	local row=n.rooms and n.rooms.L05
	local camera=workspace.CurrentCamera
	local close=me.room=="L05" or camera~=nil and camera.CFrame.Position.Magnitude<68
	if self.hall then self.hall:step(close) end
	if close then
		if not self.folder.Parent then self.folder.Parent=workspace end
		chairs(self,n,row,now)
		turn(self,row,now)
	elseif self.layout then
		clearSteel(self)
		restore(self)
		self.folder.Parent=nil
	end
	if me.room=="L05" then count(self,n,row,now) else stopCount(self) end
end
function Room:destroy()
	stopCount(self)
	clearSteel(self)
	restore(self)
	for _,m in self.plain do m:Destroy() end
	if self.hall then self.hall:destroy() end
	self.folder:Destroy()
end
return Room
