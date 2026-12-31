-- A dead player's lamp has a single home: floor, another cell, or the wrist. For two minutes
-- it burns beside them, and whoever looks for them has that to go by. Then he has it.
local Torch={}
Torch.__index=Torch
local V=Vector3.new
-- How long it lies there, when he may be seen with it after that, and until when.
local BURNS,FROM,TO,SEEN=120,3,55,75

function Torch.new(ctx)
	return setmetatable({ctx=ctx,rows={},handles={}},Torch)
end

local function remove(self,slot)
	self.ctx.haul:remove("LostTorch"..slot)
	self.handles[slot].CFrame=CFrame.new(0,-80,0)
	self.ctx.dirty=true
end

function Torch:stage(act)
	if self.act==act and self.epoch==self.ctx.epoch then return end
	for slot in self.rows do remove(self,slot) end
	self.rows,self.act,self.epoch,self.wrist={},act,self.ctx.epoch,nil
	self.visit,self.shown,self.carried=nil,nil,nil
	self.taken={}
end

local function drop(self,p)
	local c,slot,death=self.ctx,p.slot,p.death
	local id="LostTorch"..slot
	local part=self.handles[slot]
	if not part then
		part=Instance.new("Part")
		part.Name,part.Size,part.Transparency=id,V(.4,.4,.9),1
		part.Anchored,part.CanCollide,part.CanTouch,part.CanQuery,part.CastShadow=true,false,false,false,false
		part:SetAttribute("Kind","Fixture")
		part:SetAttribute("Travel",.1)
		part.Parent=c.world.Handles
		self.handles[slot],c.handles[id]=part,part
	end
	-- A late hand can have their hook. The same death cannot give up a second cell.
	if self.taken[death] then
		self.rows[slot]={death=death,gone=true}
		remove(self,slot)
		return
	end
	local pose=death.pose
	local hit=workspace:Raycast(pose.Position,-Vector3.yAxis*7,c.rays)
	local at=if hit then hit.Position else pose.Position-Vector3.yAxis*3
	local up=if hit then hit.Normal else Vector3.yAxis
	part.CFrame=CFrame.lookAt(at,at+up:Cross(pose.RightVector),up)*CFrame.new(1.45,.16,.6)*CFrame.Angles(0,-1.05,0)
	local row={death=death,expires=death.at+BURNS,show=death.at+BURNS+c.night:dice(772+slot)(FROM,TO)}
	self.rows[slot]=row
	local function available()
		return not row.gone and c.now<row.expires and self.rows[slot]==row
	end
	c.haul:add(id,{part=part,solver="Slide",hands=1,catch=false,seconds=.5,hurried=.5,
		label="Take the torch",room="",can=available,onDone=function(_,who)
			if not who or not available() then return end
			row.gone,self.taken[death]=true,true
			c.hands:freshTorch(who,1)
			remove(self,slot)
			c.trace("TorchTaken",slot.." / "..who.slot)
		end})
end

local function passage(self,row)
	local c=self.ctx
	local h=c.hunter
	if self.shown or c.now<row.show or c.now>row.expires+SEEN or not h or not h.position then return end
	if h.mode=="Dormant" or h.mode=="Recess" or h.mode=="Retreat" or c.climbing then return end
	if self.visit then
		if h.beats.row~=self.visit then self.visit=nil
		elseif self.visit.stage=="Stand" then self.shown=true end
		return
	end
	if h:busy() or h.beats.row or h.senses.memory or h.held or h.director:resting() then return end
	for _,p in c.crew do
		if not p.connected or p.life~="Up" or p.hide or not p.root then continue end
		local eye=p.root.Position+Vector3.yAxis
		local d=h.position-eye
		if d.Magnitude<51 or d.Magnitude>100 or (p.aim or p.root.CFrame.LookVector):Dot(d.Unit)<.88 then continue end
		local goal=h.position+Vector3.yAxis:Cross(d.Unit)*6
		if not c.clear(eye,goal) or c.roomAt(goal)~="" then continue end
		local at=c.night.rate:may(c,p,"LastTorch",{seconds=5,near=false})
		if at and c.now>=at then
			self.visit=h.beats:visit({to=goal,stand=goal,within=2,listen=3.2})
		end
		return
	end
end

function Torch:tick()
	local c=self.ctx
	for slot,p in c.crew do
		local row=self.rows[slot]
		if row and row.death~=p.death then
			remove(self,slot)
			self.rows[slot],row=nil,nil
		end
		if p.death and p.death.act==self.act and not row then
			drop(self,p)
			row=self.rows[slot]
		end
		if row and not row.gone and c.now>=row.expires then
			row.gone=true
			remove(self,slot)
			if not self.wrist then self.wrist,self.carried=slot,row end
		end
	end
	if self.carried then passage(self,self.carried) end
end

function Torch:snapshot()
	if not self.wrist and not next(self.rows) then return nil end
	local out={wrist=self.wrist}
	for slot,row in self.rows do if row.gone then out[tostring(slot)]=true end end
	return out
end
return Torch
