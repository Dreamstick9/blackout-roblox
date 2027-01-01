-- For somebody who is getting nowhere: the next thing itself, seen faintly through the dark
-- for a few seconds. A small ring that stays where the thing is, whatever is in between, with
-- the number of the room beside it while that is another one. GoalLine says when. What there
-- is to point at is the list in the goal, and he is never in it.
local U=require(script.Parent.Stock)
local Pages=require(script.Parent.BookPages)
local Mark={}
Mark.__index=Mark
local xy=UDim2.fromOffset
local clamp,floor=math.clamp,math.floor
local PEAK,RISE,FALL=.6,.4,.9
-- Over the floor, in the middle of a door.
local DOOR=5

function Mark.new(ctx)
	local root=U.box(ctx.gui,"GoalMark",nil,0,0,0,0)
	root.ZIndex=5
	root.Visible=false
	local ring=U.box(root,"Ring",nil,-9,-9,18,18)
	local dot=U.box(root,"Dot",U.paper,-2,-2,4,4)
	for _,part in {ring,dot} do
		local round=Instance.new("UICorner")
		round.CornerRadius=UDim.new(1,0)
		round.Parent=part
	end
	local edge=Instance.new("UIStroke")
	edge.Color,edge.Thickness,edge.Transparency=U.paper,1.5,1
	edge.Parent=ring
	local label=U.type(root,"Room",U.typed,14,U.quiet,-40,12,80,18,true)
	label.TextStrokeColor3=Color3.new()
	return setmetatable({ctx=ctx,root=root,edge=edge,dot=dot,label=label,alpha=0},Mark)
end

-- The nearest of them that there is something to be done with.
local function nearest(ctx,goal,eye)
	local pair=goal.between
	local a,b=pair and Pages.thing(ctx,pair[1]),pair and Pages.thing(ctx,pair[2])
	if a and b then return {Position=(a.Position+b.Position)*.5} end
	local best,range
	local function weigh(part)
		if not part or not part:IsA("BasePart") or part:GetAttribute("Proof")==true then return end
		local d=(part.Position-eye).Magnitude
		if not best or d<range then best,range=part,d end
	end
	for _,name in goal.marks do
		local part=Pages.thing(ctx,name)
		if part then weigh(part) continue end
		-- The name of a whole kind: the boards, or the empty places in the rack.
		local folder=ctx.world.Handles
		for _,other in folder and folder:GetChildren() or {} do
			if other.Name:sub(1,#name)==name then weigh(other) end
		end
	end
	return best
end
function Mark.find(ctx,goal)
	local camera=workspace.CurrentCamera
	if not goal or not camera then return nil end
	-- In another room it is the next door on the way there. What is behind three walls is of no
	-- use to anybody.
	if goal.room and ctx.me.room~=goal.room then
		local body=ctx.player and ctx.player.Character and ctx.player.Character:FindFirstChild("HumanoidRootPart")
		local room,at=Pages.way(ctx,goal.room,body and body.Position)
		if room then return {Position=at+Vector3.new(0,DOOR,0)},room end
	end
	local part=nearest(ctx,goal,camera.CFrame.Position)
	if part then return part end
	-- Nothing to point at in there, so it is the room, for as long as they are not in it.
	if not goal.room or ctx.me.room==goal.room then return nil end
	local rooms=ctx.world.Rooms
	return rooms and rooms:FindFirstChild(goal.room) or nil
end

function Mark:show(seconds) self.till=os.clock()+seconds end
function Mark:hide() self.till=nil self.alpha=0 self.root.Visible=false end
function Mark:step(dt,goal)
	local ctx=self.ctx
	local part,door
	if self.till and os.clock()<self.till then part,door=Mark.find(ctx,goal) end
	self.alpha+=clamp((if part then 1 else 0)-self.alpha,-dt/FALL,dt/RISE)
	self.at=if part then part.Position else self.at
	local camera=workspace.CurrentCamera
	local on=self.alpha>0 and self.at~=nil and camera~=nil
	if self.root.Visible~=on then self.root.Visible=on end
	if not on then return end
	local size,view=ctx.gui.AbsoluteSize,camera.ViewportSize
	local w,h=size.X,size.Y
	local point=camera:WorldToViewportPoint(self.at)
	local x,y=point.X*w/view.X,point.Y*h/view.Y
	local edge=if ctx.mode()=="Touch" then w*.24 else 56
	if point.Z<=0 then
		-- Behind them. It waits on the side that is the shorter way round.
		local right=(self.at-camera.CFrame.Position):Dot(camera.CFrame.RightVector)>=0
		x,y=if right then w-edge else edge,h*.5
	end
	x,y=clamp(x,edge,w-edge),clamp(y,h*.16,h*.72)
	self.root.Position=xy(floor(x),floor(y))
	local a=PEAK*self.alpha
	self.edge.Transparency,self.dot.BackgroundTransparency=1-a,1-a
	if part then self.room=door or (if goal and goal.room and ctx.me.room~=goal.room then goal.room else "") end
	local room=self.room or ""
	if self.label.Text~=room then self.label.Text=room end
	self.label.TextTransparency,self.label.TextStrokeTransparency=1-a,1-a*.5
end
function Mark:destroy() self.root:Destroy() end
return Mark
