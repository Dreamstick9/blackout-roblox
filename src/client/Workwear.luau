-- Local world presentation. Identity, reach, lamps, hitboxes, animation
-- and the underlying character all remain with their existing owners.
local Players=game:GetService("Players")
local Storage=game:GetService("ReplicatedStorage")
local Patterns=require(script.Parent.WorkwearPatterns)
local Motion=require(script.Parent.WorkwearMotion)

local Workwear={}
Workwear.__index=Workwear
local fields={upper="UpperArm",fore="LowerArm",hand="Hand",thigh="UpperLeg",shin="LowerLeg",boot="Foot"}

local function hide(r,p)
	if not (p:IsA("BasePart") or p:IsA("Decal")) or r.hidden[p]~=nil then return end
	r.hidden[p]=p.LocalTransparencyModifier
	p.LocalTransparencyModifier=1
end

local function restore(r,p)
	local old=r.hidden[p]
	if old==nil then return end
	if p.LocalTransparencyModifier==1 then p.LocalTransparencyModifier=old end
	r.hidden[p]=nil
end

-- The place it landed can arrive before the word that he let go.
-- Put it back there only if we were the last to move it.
local function setDown(r)
	local load=r.load
	if load and load.core.Parent and load.core.CFrame==load.put then load.core.CFrame=load.sent end
	r.load=nil
end

local function release(r)
	setDown(r)
	r.closed=true
	r.added:Disconnect()
	r.removing:Disconnect()
	if r.suit then r.suit.model:Destroy() end
	for p in r.hidden do restore(r,p) end
end

local function measure(r)
	local hum=r.character:FindFirstChildOfClass("Humanoid")
	return if hum and hum.HipHeight>0 then math.clamp((hum.HipHeight+r.root.Size.Y*.5)/3,.8,1.3) else 1
end

-- Accessory listeners belong to a character. When a shift restarts, also
-- check for a replaced bone whose removal callback has not run yet.
local function sameFit(r)
	for part,name in r.bones do
		if r.character:FindFirstChild(name)~=part then return false end
	end
	return r.scale==measure(r)
end

local function resetPose(r)
	r.last,r.swing,r.life,r.hand=nil,nil,nil,nil
	r.low,r.down,r.phase,r.native,r.gait,r.elapsed=0,0,0,0,0,0
	r.direction=Vector3.zero
	r.capture,r.release,r.crawling,r.assisting=nil,nil,0,0
	r.trail,r.towed=nil,0
	local suit=r.suit
	if not suit then return end
	-- Re-evaluate gloves and lamp at once. Motion may still skip an
	-- identical transform on a continuously mounted, anchored part.
	suit.on=nil
	for s=-1,1,2 do
		suit[s].hand.closed=nil
	end
end

local function bind(character,p)
	local r={character=character,session=p.session,userId=p.userId,hidden={},bones={}}
	local function get(id)
		local part=character:FindFirstChild(id)
		if not part or not part:IsA("BasePart") then return nil end
		r.bones[part]=id
		return part
	end
	r.root=get("HumanoidRootPart")
	r.head=get("Head")
	r.upper=get("UpperTorso")
	r.lower=get("LowerTorso")
	if not (r.root and r.head and r.upper and r.lower) then return nil end
	for s=-1,1,2 do
		local side=if s==1 then "Right" else "Left"
		local limb={}
		for field,bone in fields do
			limb[field]=get(side..bone)
			if not limb[field] then return nil end
		end
		r[s]=limb
	end
	r.scale=measure(r)
	resetPose(r)
	-- One snapshot, then incremental accessory/face handling. Invisible
	-- fixtures such as the real shoulder light remain attached and active.
	for _,part in character:GetDescendants() do hide(r,part) end
	r.added=character.DescendantAdded:Connect(function(part)
		if not r.closed then hide(r,part) end
	end)
	r.removing=character.DescendantRemoving:Connect(function(part)
		if r.bones[part] then r.changed=true end
		restore(r,part)
	end)
	return r
end

-- Seen from inside it, a helmet is a wall. Keep the collar and the gloves.
local function bare(suit,on)
	if suit.bare==on then return end
	suit.bare=on
	for i=suit.head.from,suit.head.to do suit.parts[i].LocalTransparencyModifier=if on then 1 else 0 end
end

-- The crew walk through one another. With the eye in his sleeve the lens cuts it open and it
-- fills the screen, so whatever of a friend is that close goes, and is back a hand away. In
-- between it stays as it was: nobody stands about half there.
local GONE,BACK,CUT,EASE,CLOSE=.25,.4,.1,8,8
local none=Vector3.zero
local function clear(r,suit,eye,keep,dt)
	local close=not keep and (eye-r.root.CFrame.Position).Magnitude<CLOSE*r.scale
	if not close and not suit.parted then return end
	suit.parted=close
	for _,group in suit.groups do
		local near=BACK
		if close and group.frame then
			for i=group.from,group.to do
				local at=(group.frame*suit.offsets[i]):PointToObjectSpace(eye)
				near=math.min(near,(at:Abs()-suit.parts[i].Size*.5):Max(none).Magnitude)
			end
		end
		if near<GONE then group.away=true elseif near>=BACK then group.away=nil end
		local was,goal=group.gone or 0,if group.away then 1 else 0
		if was==0 and goal==0 then continue end
		local gone=if close then was+math.clamp(goal-was,-dt*EASE,dt*EASE) else 0
		gone=math.max(gone,math.clamp((GONE-near)/(GONE-CUT),0,1))
		group.gone=gone
		for i=group.from,group.to do
			local p=suit.parts[i]
			-- A glove has two shapes and shows one of them, and inside a helmet there is none.
			local hidden=(group==suit.head and suit.bare) or (p==group.Grip and not group.closed) or (p==group.Reach and group.closed==true)
			p.LocalTransparencyModifier=if hidden then 1 else gone
		end
	end
end

local function dress(self,r,p,camera,mine,dt)
	-- The default local camera may unhide its subject on camera swaps.
	if mine and r.head.LocalTransparencyModifier~=1 then
		for part in r.hidden do part.LocalTransparencyModifier=1 end
	end
	local lobby=self.ctx.state.phase=="Lobby" and not p.practice
	-- A lens may own the view without there being anybody to see in it.
	local taken=self.ctx.biteCamera and self.ctx.bites and self.ctx.bites[p.slot]~=nil
	if p.death or not camera or (mine and not lobby and not taken) then
		if r.suit and r.suit.model.Parent then
			r.suit.model.Parent=nil
			resetPose(r)
		end
		self.ctx.workLamp[p.slot],self.ctx.workLampHead[p.slot],self.ctx.workFace[p.slot]=nil,nil,nil
		return
	end
	local suit=r.suit
	local distance=(camera.CFrame.Position-r.head.CFrame.Position).Magnitude
	local replace=not suit or suit.pattern~=self.pattern or suit.shelf~=self.shelf
	r.elapsed+=dt
	if not replace and suit.model.Parent and r.life==p.life and r.hand==p.hand then
		-- Keep close hand-offs frame accurate. Distant crew never need
		-- the same update frequency as the player at arm's length.
		local limit=if distance>87 then .081 elseif distance>39 then .039 else 0
		if r.elapsed<limit then return end
	end
	if replace then
		r.suit=Patterns.new(p.slot,self.pattern,self.shelf,r.scale)
		if suit then suit.model:Destroy() end
		suit=r.suit
	end
	local within=mine and taken==true or self.ctx.watching~=nil and self.ctx.watching.slot==p.slot
	bare(suit,within)
	Motion.apply(self.ctx,r,p,self.batch,math.min(r.elapsed,.167))
	clear(r,suit,camera.CFrame.Position,within,math.min(r.elapsed,.167))
	r.life,r.hand,r.elapsed=p.life,p.hand,0
	if not suit.model.Parent then suit.model.Parent=workspace end
end

function Workwear.new(ctx)
	ctx.workLamp,ctx.workLampHead,ctx.workFace={},{},{}
	local self=setmetatable({ctx=ctx,rigs={},batch={parts={},frames={}},check=0},Workwear)
	ctx.workwear=self
	return self
end

local function characterOf(ctx,mate)
	if not mate or not mate.connected or mate.rejoining then return nil end
	local player=if ctx.me and ctx.me.slot==mate.slot then ctx.player else Players:GetPlayerByUserId(mate.userId)
	return player and player.Character
end

-- What a friend has in his hands. The server puts it down in front of him twenty-four times a
-- second, where he is by its own reckoning, and on a real line that is up to a stud behind the
-- body one sees here. On this screen it goes with the body, and his hands go with it. Only how
-- high he holds it is still the server's to say, and reach is measured over there as ever.
local LOW,HIGH=-.56,.5
local function bring(self,r,p,dt)
	local ctx=self.ctx
	local item=p.hand and p.life=="Up" and ctx.world and ctx.world:FindFirstChild("Items")
	item=item and item:FindFirstChild(p.hand)
	local core=item and item.PrimaryPart
	local size=item and item:GetAttribute("Footprint")
	if not core or not size or item:GetAttribute("State")~="Hand" or item:GetAttribute("Carrier")~=p.slot then
		setDown(r)
		return
	end
	if self.arc==nil then
		local module=ctx.shared and ctx.shared:FindFirstChild("CargoArc")
		self.arc=module and require(module) or false
		self.ray=self.arc and self.arc.filter(ctx.world)
	end
	if not self.arc then return end
	local root,load=r.root.CFrame,r.load
	if not load or load.core~=core then
		setDown(r)
		load={core=core}
		r.load=load
	end
	-- Anything but what was put there from here has come from the server.
	if core.CFrame~=load.put then
		load.sent=core.CFrame
		load.said=math.clamp(core.CFrame.Position.Y-root.Position.Y+size.Y/2,LOW,HIGH)
	end
	load.lift=if load.lift then load.lift+(load.said-load.lift)*(1-math.exp(-12*dt)) else load.said
	core.CFrame=self.arc.carry(self.ray,root.Position,self.arc.horizontal(root),load.lift,size)
	load.put=core.CFrame
end

function Workwear:step(dt)
	if self.closed then return end
	local ctx=self.ctx
	local state,camera=ctx.state,workspace.CurrentCamera
	local fresh=state and (state.epoch~=self.epoch or (state.phase=="Lobby" and self.phase~="Lobby"))
	if state then self.epoch,self.phase=state.epoch,state.phase end
	self.check-=dt
	if self.check<=0 and not (self.pattern and self.shelf) then
		self.pattern,self.shelf=Patterns.available(Storage)
		self.check=.21
	end
	local batch=self.batch
	table.clear(batch.parts)
	table.clear(batch.frames)
	-- A new snapshot can move a character to an earlier slot. Restore
	-- every old mask before taking a snapshot of any replacement.
	for i,rig in self.rigs do
		local mate=state and state.crew[tostring(i)]
		if rig.changed or rig.character~=characterOf(ctx,mate) or not rig.character.Parent
			or rig.session~=mate.session or rig.userId~=mate.userId or (fresh and not sameFit(rig)) then
			release(rig)
			ctx.workLamp[i],ctx.workLampHead[i],ctx.workFace[i]=nil,nil,nil
			self.rigs[i]=nil
		elseif fresh then
			resetPose(rig)
		end
	end
	for i=1,4 do
		local mate=state and state.crew[tostring(i)]
		local rig=self.rigs[i]
		if not rig then
			local character=characterOf(ctx,mate)
			if not character or not character.Parent then continue end
			rig=bind(character,mate)
			self.rigs[i]=rig
		end
		if rig then
			local mine=ctx.me and ctx.me.slot==i
			if not mine then bring(self,rig,mate,dt) end
			dress(self,rig,mate,camera,mine,dt)
		end
	end
	if #batch.parts>0 then
		workspace:BulkMoveTo(batch.parts,batch.frames,Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function Workwear:destroy()
	if self.closed then return end
	self.closed=true
	for _,rig in self.rigs do release(rig) end
	table.clear(self.rigs)
	table.clear(self.ctx.workLamp)
	table.clear(self.ctx.workLampHead)
	table.clear(self.ctx.workFace)
	table.clear(self.batch.parts)
	table.clear(self.batch.frames)
end

return Workwear
