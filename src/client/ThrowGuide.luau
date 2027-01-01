--!nonstrict
-- Somebody has picked up a thing that can be thrown. For a moment it says which key throws it,
-- and shows where it would come down. It is the same key for all of them: a tin, the basin,
-- the clock, a decoy, and the wristband in the last lift, which BandGuide sees to.
-- While they are aiming, the place where it comes down stays. NightView runs this.
local U=require(script.Parent.Stock)
local Pointer=require(script.Parent.Pointer)
local Guide={}
Guide.__index=Guide
-- Seconds, the first times and after that. And how often the sums are done again.
local FIRST,AFTER,TIMES,EVERY=7,3,3,1/8

function Guide.new(ctx)
	local arc=ctx.shared and ctx.shared:FindFirstChild("CargoArc")
	return setmetatable({ctx=ctx,arc=arc and require(arc) or nil,clock=0,until_=0,count=0,nextPath=0},Guide)
end
-- What in their hands goes off with the throw key.
function Guide.load(ctx)
	local s,p=ctx.state,ctx.me
	if p.hand then
		-- Nobody is told to throw what they have just been told to put down.
		local goal=ctx.goalLine and ctx.goalLine.goal
		if p.hand=="Clock" and goal and goal.id=="clock" then return nil end
		local item=s.cargo and s.cargo[p.hand]
		return if item and item.prop then p.hand else nil
	end
	return if p.belt and p.belt[p.selected]=="Decoy" then "Decoy" else nil
end
function Guide.words(ctx)
	local latch=ctx.settings.latch
	if ctx.mode()=="Touch" then
		return if latch then "Tap Throw to aim, tap again to throw" else "Hold Throw to aim, let go to throw"
	end
	return U.keyed(ctx,"Action",if latch then "to aim, again to throw" else "to aim, let go to throw",nil,not latch)
end

function Guide:step(dt)
	local ctx=self.ctx
	self.clock+=dt
	local s,p=ctx.state,ctx.me
	local char=ctx.player.Character
	local root=char and char:FindFirstChild("HumanoidRootPart")
	local cam=workspace.CurrentCamera
	local live=s~=nil and s.phase=="Active" and s.night~=nil and p~=nil and p.life=="Up" and root~=nil and cam~=nil and self.arc~=nil
		and not p.fatalAt and not p.hide and not p.drag and not p.hold and not ctx.localHold and not ctx.modal and not ctx.reading
		and not s.paused and not ctx.stale and not (ctx.climb and ctx.climb.on) and not (ctx.haulView and ctx.haulView.held)
	local load=if live then Guide.load(ctx) else nil
	if live and load~=self.what then
		self.what=load
		if load then
			self.count+=1
			self.until_=self.clock+(if self.count<=TIMES then FIRST else AFTER)
		end
	end
	local charge=ctx.input and ctx.input.charge
	local aiming=charge~=nil and charge.key=="Action"
	local hint=load~=nil and self.clock<self.until_
	-- Whatever else is being said to them goes first: something new to do, the lift, a reason,
	-- a lesson. This is still so afterwards, as long as they have it in their hands.
	local lesson,now=ctx.hud and ctx.hud.lesson,os.clock()
	local waits=lesson~=nil and lesson.want~=nil or now-(ctx.goalAt or -math.huge)<.5 or now-(ctx.toldAt or -math.huge)<.5
	if hint and waits then self.until_+=dt end
	local kit=self.kit
	if not load or not (hint and not waits) and not aiming then
		if kit then kit:rest() kit:step(dt) end
		return
	end
	if not kit then kit=Pointer.new(ctx,"ThrowGuide") self.kit=kit end
	-- The aiming hand has its own word.
	local words=if hint and not aiming and not waits then Guide.words(ctx) else nil
	if words then ctx.ordered=now end
	kit:say("throw",words,if words then "He goes to the noise" else nil)
	if self.clock>=self.nextPath then
		self.nextPath=self.clock+EVERY
		local points,land=self.arc.preview(ctx.world,root.CFrame,cam.CFrame.LookVector)
		-- The first of it is in front of their own face.
		local out={}
		for i=math.min(#points,math.floor(#points*.15)+1),#points do table.insert(out,points[i]) end
		kit:trail(out,Pointer.Wait)
		kit:spot(land,Pointer.Go)
	end
	kit:step(dt)
end
function Guide:destroy() if self.kit then self.kit:destroy() self.kit=nil end end
return Guide
