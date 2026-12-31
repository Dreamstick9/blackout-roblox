-- First-aid brackets bolt to the side rails of six distribution boards.
-- The pack lives in a dedicated pocket. It is spent only on completed aid.
local Medical={}
Medical.__index=Medical
local C,V= CFrame.new,Vector3.new
local rooms={"L01","L02","L04","L06","L07","L08"}
local green=Color3.fromRGB(42,123,96)
local ink=Color3.fromRGB(230,240,209)

local function part(group,name,size,cf,color)
	local p=Instance.new("Part")
	p.Name=name
	p.Size,p.CFrame,p.Color=size,cf,color
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery=true,false,false,false
	p.Material=Enum.Material.Metal
	p.Parent=group
	return p
end

local function available(row,yes)
	row.handle:SetAttribute("Available",yes)
	row.handle:SetAttribute("Generation",(row.handle:GetAttribute("Generation") or 0)+1)
	row.light.Color=if yes then ink else Color3.fromRGB(107,93,65)
	row.light.Material=if yes then Enum.Material.Neon else Enum.Material.Metal
	for _,p in row.pack:GetChildren() do
		if p:IsA("BasePart") then p.Transparency=if yes then 0 else 1 end
	end
end

-- Some boards are free standing. The pack can be pulled from either side.
-- The sleeve and its back stamp belong to the removable assembly.
local function stamp(kit,at)
	local patch=part(kit,"Stamp",V(.65,.65,.028),at*C(0,.018,.262),Color3.fromRGB(32,98,72))
	for _,s in {V(.15,.49,.023),V(.49,.15,.021)} do
		local bar=part(kit,"Cross",s,patch.CFrame*C(0,0,.016),ink)
		bar.Material=Enum.Material.Neon
		bar.Color=Color3.fromRGB(137,158,136)
	end
end

local function station(ctx,room,group)
	local id="Aid"..room
	local board=ctx.handles["Panel"..room]
	local at=board.CFrame*C(-2.355,if room=="L07" then .41 else -.54,.51)
	local mount=part(group,"Cradle",V(1.53,.14,.09),at*C(0,-.59,.293),Color3.fromRGB(52,64,61))
	for _,side in {-1,1} do
		part(mount,"Clip",V(.105,1.06,.12),at*C(side*.592,-.046,.295),mount.Color)
	end
	part(mount,"Shelf",V(1.38,.055,.51),at*C(0,-.537,.011),mount.Color)
	local led=part(mount,"Pilot",V(.48,.038,.04),at*C(0,-.61,.353),ink)
	local kit=Instance.new("Model")
	kit.Name="Dressings"..room
	part(kit,"Box",V(1.21,.934,.49),at,green)
	part(kit,"Vertical",V(.16,.5,.02),at*C(0,0,-.25),ink)
	part(kit,"Horizontal",V(.5,.16,.02),at*C(0,0,-.252),ink)
	stamp(kit,at)
	kit.Parent=group
	local h=part(nil,id,V(.85,.75,.06),at*C(0,.025,-.36),ink)
	h.Transparency=1
	h:SetAttribute("Kind","Medkit")
	h:SetAttribute("Label","Take medkit")
	h:SetAttribute("Room",room)
	h:SetAttribute("Hold",.35)
	h:SetAttribute("Key",room)
	h:SetAttribute("Available",true)
	h.Parent=ctx.world.Handles
	ctx.handles[id]=h
	return {handle=h,pack=kit,at=at,light=led}
end

function Medical.new(ctx)
	local self=setmetatable({ctx=ctx,rows={}},Medical)
	local group=Instance.new("Folder")
	group.Name="FirstAid"
	group.Parent=ctx.world.Scenery
	for _,room in rooms do
		self.rows["Aid"..room]=station(ctx,room,group)
	end
	-- The controls and native fallback work during cold mesh creation.
	local common=ctx.shared
	local makes=typeof(common)=="Instance" and common:FindFirstChild("Makes")
	if makes or game:GetService("RunService"):IsStudio() then
		task.defer(function()
			if makes and not require(makes).server(common) then return end
			local library=game.ServerStorage:FindFirstChild("Sculta")
			if not library or not library:FindFirstChild("Preview") or not library:FindFirstChild("AidPack") then return end
			local ok,prefab=pcall(require(library.Preview),library.AidPack)
			if not ok then warn("[BLACKOUT] Medkit fallback",prefab) return end
			if group.Parent then
				for _,row in self.rows do
					local art=prefab:Clone()
					art.Name=row.pack.Name
					art:PivotTo(row.at*CFrame.Angles(0,math.pi,0))
					stamp(art,row.at)
					for _,p in art:GetChildren() do
						p.CanQuery=false
						if p.Name=="Badge" then p.Material=Enum.Material.Neon p.Color=Color3.fromRGB(137,158,136) end
						p.Transparency=if row.handle:GetAttribute("Available") then 0 else 1
					end
					row.pack:Destroy()
					row.pack=art
					art.Parent=group
				end
				group:SetAttribute("Detailed",true)
			end
			prefab:Destroy()
		end)
	end
	return self
end

function Medical:reset()
	local n=0
	for _,p in self.ctx.crew do if p.connected then n+=1 end end
	-- A night has fatal catches and no revives, whatever the crew size.
	local night=self.ctx.night
	self.solo=n==1 and not night
	self.useless=night~=nil
	for _,row in self.rows do
		row.readyAt=nil
		available(row,not self.useless)
	end
end

function Medical:canTake(p,id,rev)
	local row=self.rows[id]
	if not row or row.readyAt or self.useless or row.handle:GetAttribute("Generation")~=rev then return false,"Pack unavailable" end
	if p.medkit then return false,"Already carrying a medkit" end
	if self.solo and p.selfAidUsed then return false,"Solo recovery used" end
	return true
end

function Medical:take(p,id,rev)
	local ok,why=self:canTake(p,id,rev)
	if not ok then return false,why end
	local row=self.rows[id]
	p.medkit=true
	row.readyAt=self.ctx.now+45
	available(row,false)
	self.ctx.emit("Medkit",row.handle.Position,tostring(p.slot))
	return true,if self.solo then "Medkit   /   One automatic recovery" else "Medkit   /   Hold Use to revive"
end

function Medical:step()
	local c=self.ctx
	for _,row in self.rows do
		if row.readyAt and c.now>=row.readyAt then
			row.readyAt=nil
			available(row,true)
		end
	end
	if not self.solo then return end
	for _,p in c.crew do
		if not p.connected or not p.root or not p.root.Parent or p.life~="Down" then continue end
		if p.medkit and not p.selfAidUsed then
			p.medkit,p.selfAidUsed,p.selfAidUntil=nil,true,c.now+3
			c.dirty=true
		elseif p.selfAidUntil and c.now>=p.selfAidUntil then
			p.life,p.revivedAt,p.immuneUntil,p.selfAidUntil="Up",c.now,c.now+5,nil
			c.emit("Revive",p.root.Position,tostring(p.slot))
			c.trace("Recovery","Solo kit / "..p.slot)
		end
	end
end
return Medical
