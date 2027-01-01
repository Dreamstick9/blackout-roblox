--!nonstrict
-- The last of The Climb, in words. The monster hangs in the gate and follows the ticking of the
-- foreman's wristband. It has to come out of its box, out of the gate, and then the lift has to
-- be cranked up. For as long as that lasts one line says the one thing to do now, and the
-- place for it is ringed and lit. Everybody in the car gets it, and who has the band.
--
-- The server says how far they are, in state.night.climb: task, and by for whose hand it is in.
-- Whether a throw goes out is Rules.outward, the same as over there. NightView runs this.
local U=require(script.Parent.Stock)
local Pointer=require(script.Parent.Pointer)
local Guide={}
Guide.__index=Guide
local V,C=Vector3.new,CFrame.new
local HOISTS={"ClimbHoistL","ClimbHoistR"}
-- From here, and looking at it, a hand gets to it. Only then is the key for it worth saying:
-- this is as far round as Focus takes it, and anywhere else the key does nothing.
local NEAR,SEEN=6,math.cos(math.rad(33))
-- The sign is green a little later than the server would take it.
local SPARE=.08
local FOLLOWS="He follows the ticking"

local function none() return nil end

function Guide.new(ctx)
	local shared=ctx.shared
	local rules,arc=shared and shared:FindFirstChild("ClimbRules"),shared and shared:FindFirstChild("CargoArc")
	return setmetatable({ctx=ctx,rules=rules and require(rules) or nil,arc=arc and require(arc) or nil},Guide)
end

local function named(ctx,slot)
	local q=ctx.state.crew[tostring(slot)]
	local name=q and q.name or ""
	return if name~="" then U.safe(name) else "Crew "..slot
end
local function handle(ctx,id)
	local folder=ctx.world:FindFirstChild("Handles")
	return folder and folder:FindFirstChild(id)
end
local function others(ctx)
	local n=0
	for _,q in ctx.state.crew do if q.connected and q.life=="Up" and q.slot~=ctx.me.slot then n+=1 end end
	return n
end
local function reach(root,at)
	local cam=workspace.CurrentCamera
	if not at or not cam or (at-root.Position).Magnitude>NEAR then return false end
	local way=at-cam.CFrame.Position
	return way.Magnitude<.05 or cam.CFrame.LookVector:Dot(way.Unit)>=SEEN
end
-- A press, with what to press on this device. near is whether it would do anything from here.
local function press(ctx,near,words,glass)
	if not near then return words end
	if ctx.mode()=="Touch" then return glass end
	return U.keyed(ctx,"Use",words)
end
local function crank(ctx,near)
	if not near then return "Turn a crank" end
	local mode=ctx.mode()
	if mode=="Touch" then return if ctx.settings.latch then "Tap Hold to turn the crank" else "Keep a thumb on Hold to turn the crank" end
	local action=if mode=="Gamepad" and ctx.me.selected==0 then "Action" else "Use"
	local tap=ctx.settings.latch or mode=="Gamepad" and ctx.keys~=nil and ctx.keys.gripTap~=nil and ctx.keys:gripTap(action)
	return U.keyed(ctx,action,"to turn the crank",nil,not tap)
end

-- What it says, and the place. root is where they stand.
local task={}
function task.Wait(self)
	return "Go to the box beside the gate",FOLLOWS,self:at("ClimbReader")
end
function task.Box(self,root)
	local ctx,at=self.ctx,self:at("ClimbReader")
	return press(ctx,reach(root,at),"Take the ticking wristband","Tap Use to take the wristband"),FOLLOWS,at
end
function task.Floor(self,root)
	local ctx=self.ctx
	local items=ctx.world:FindFirstChild("Items")
	local model=items and items:FindFirstChild("Band")
	local part=model and model.PrimaryPart
	local at=part and part.CFrame.Position
	return press(ctx,reach(root,at),"Pick up the wristband","Tap Use to pick up the wristband"),
		"It is on the floor, still ticking",at and at+V(0,.4,0)
end
-- Which of the two cranks somebody is wanted at: one with nobody on it, and then the nearer.
function Guide:crank(root)
	local best,score
	for _,id in HOISTS do
		local h=handle(self.ctx,id)
		local at=self:at(id)
		local held=h and h:GetAttribute("Held") or 0
		local s=(at-root.Position).Magnitude+(if held~=0 and held~=self.ctx.me.slot then 100 else 0)
		if not score or s<score then best,score=id,s end
	end
	return best,self:at(best)
end
function task.Hand(self,root,by)
	local ctx=self.ctx
	if by~=ctx.me.slot then
		local _,at=self:crank(root)
		return "Stand by a crank",named(ctx,by).." has the wristband. It has to go out of the gate",at
	end
	local cam=workspace.CurrentCamera
	local ok=cam~=nil and self.rules.outward(root.Position,cam.CFrame.LookVector,root.CFrame.LookVector,SPARE)
	self.ok=ok
	if not ok then return "Turn to the gate",FOLLOWS,nil end
	return if ctx.mode()=="Touch" then "Tap Throw to throw it out of the gate" else U.keyed(ctx,"Action","Throw it out of the gate"),FOLLOWS,nil
end
function task.Out(self,root)
	local ctx=self.ctx
	local me,view=ctx.me,ctx.haulView
	local mine=me.hold and me.hold.id or view and view.held and view.held.id
	local id,at=self:crank(root)
	local more=others(ctx)>0
	if mine and table.find(HOISTS,mine) then
		local other=if mine==HOISTS[1] then HOISTS[2] else HOISTS[1]
		local h=handle(ctx,other)
		local empty=more and h~=nil and (h:GetAttribute("Held") or 0)==0
		local model=ctx.world:FindFirstChild("Scenery") and ctx.world.Scenery:FindFirstChild("Climb")
		local up=model and model:GetAttribute("Height")
		return "Keep turning"..(if up then "   "..math.clamp(math.floor(up*100),0,100).."% up" else ""),
			if empty then "Somebody has to turn the other crank" else "To the top, and you are out",nil
	end
	return crank(ctx,reach(root,at)),
		if more then "He is gone. Turn both cranks, or the lift falls" else "He is gone. The lift falls if nobody turns a crank",at
end

function Guide:at(id) return self.rules.Base*self.rules.Grips[id].at end

-- Where it goes from here, as far as a little way out.
local function path(self,root)
	if not self.arc then return nil end
	local rules=self.rules
	local flight=self.arc.start(root.CFrame,rules.toss(root.Position),none)
	local points,out={},{}
	self.arc.advance(flight,.9,none,points)
	for i,p in points do
		if i<5 then continue end
		table.insert(out,p)
		if rules.Base:PointToObjectSpace(p).Z<-5 then break end
	end
	return out
end

function Guide:step(dt)
	local ctx=self.ctx
	local s,p=ctx.state,ctx.me
	local row=s and s.night and s.night.climb
	local char=ctx.player.Character
	local root=char and char:FindFirstChild("HumanoidRootPart")
	local what=self.rules and type(row)=="table" and row.stage=="Pull" and row.task or nil
	local live=what~=nil and root~=nil and s.phase=="Active" and p~=nil and p.life=="Up" and not p.fatalAt and not p.rejoining
		and not s.paused and not ctx.stale and not ctx.modal
	if not live then
		if self.kit then self.kit:rest() self.kit:step(dt) end
		return
	end
	local kit=self.kit
	if not kit then kit=Pointer.new(ctx,"BandGuide") self.kit=kit end
	-- It has left their hand here, and the word of it is still on its way.
	if what=="Hand" and row.by==p.slot and p.hand~="Band" then what="Air" end
	local hand=what=="Hand"
	local mine=hand and row.by==p.slot
	self.ok=nil
	local work=task[what]
	local words,why,at
	if work then words,why,at=work(self,root,row.by) end
	if words then ctx.ordered,ctx.guided=os.clock(),os.clock() end
	kit:say(what..(if mine then (if self.ok then "/go" else "/turn") else ""),words,why)
	kit:ring(at)
	local gate=self.rules.Base*V(0,5,0)
	kit:side(if mine and not self.ok then kit:bearing(gate,true) else kit:bearing(at))
	kit:frame(if hand then self.rules.Base*C(0,5,-.2) else nil,13.6,9.6,if mine and self.ok then Pointer.Go else Pointer.Wait)
	kit:trail(if mine and self.ok then path(self,root) else nil,Pointer.Go)
	kit:step(dt)
end
function Guide:destroy() if self.kit then self.kit:destroy() self.kit=nil end end
return Guide
