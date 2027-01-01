-- The name over a friend's helmet, so that a crew finds one another in the dark.
--
-- In sight it is plain for sixty studs. Behind a wall it is hardly there, and only for
-- forty. Nobody has one over themselves, or over the helmet that they are looking out of,
-- and it has none. It hangs on the real body and never on a copy, so there is none in the
-- mirror or on the camera pictures. Nothing in the building that is only imagined has the
-- shape of a friend. What sounds like one has no name over it, and never had.
--
-- Whoever is down keeps theirs, in red, where it happened, with what can be done about it or
-- how long it takes. Somebody who has just come back sees all of them at once, and where
-- they are, until ctx.foundUntil.
local U=require(script.Parent.Stock)
local Tags={}
Tags.__index=Tags
local V,XY=Vector3.new,UDim2.fromOffset
local CLEAR,DIM=.92,.34
-- Plain as far as this, and gone by that. The same through a wall.
local SEEN,GONE,WALL,PAST=60,70,34,42
-- Near enough to get a friend up.
local HAND=9
local RED=Color3.fromRGB(226,92,74)
local LOOK=.12
Tags.Red=RED

function Tags.strength(gap,seen,found)
	if found then return CLEAR end
	if seen then return CLEAR*math.clamp((GONE-gap)/(GONE-SEEN),0,1) end
	return DIM*math.clamp((PAST-gap)/(PAST-WALL),0,1)
end

-- What is under the name, and true if it is red.
function Tags.words(ctx,p,gap,now,found)
	if p.life=="Dead" then
		local back=p.death and p.death.back
		if back=="Halt" then return "back at the half way stop",true end
		if type(back)=="number" then return "back in "..math.max(1,math.ceil(back-now)),true end
		return "",true
	elseif p.life=="Down" then
		for _,q in ctx.state.crew do
			if q.connected and q.hold and q.hold.revive==p.slot then return "getting up",true end
		end
		if gap>HAND then return "down. help them up",true end
		local words="help up, "..(if ctx.me and ctx.me.medkit then "1" else "3").." seconds"
		return if ctx.mode()=="Touch" then "hold to "..words else U.keyed(ctx,"Use",words,nil,true),true
	elseif p.life=="Grabbed" then return "caught",true end
	local night=ctx.state.night
	return if found and not (night and night.climb) then ctx.rules.Rooms[p.room] or "in a passage" else "",false
end

function Tags.new(ctx)
	local rays=RaycastParams.new()
	rays.FilterType=Enum.RaycastFilterType.Include
	rays.FilterDescendantsInstances={ctx.world.Scenery,ctx.world.Gates}
	rays.RespectCanCollide=true
	return setmetatable({ctx=ctx,rays=rays,rows={},players=game:GetService("Players")},Tags)
end

local function make(self,slot)
	local gui=Instance.new("BillboardGui")
	gui.Name="Crew"..slot
	gui.AlwaysOnTop,gui.LightInfluence,gui.ResetOnSpawn,gui.Active=true,0,false,false
	gui.Size,gui.SizeOffset=XY(260,48),Vector2.new(0,.5)
	gui.Enabled=false
	local row={gui=gui,alpha=0,lookAt=0}
	for i,name in {"Name","Under"} do
		local t=U.type(gui,name,U.typed,16,U.paper,0,0,260,22,true)
		t.AnchorPoint,t.Position=Vector2.new(0,1),UDim2.new(0,0,1,if i==1 then -19 else 0)
		t.TextStrokeColor3=Color3.new()
		t.RichText=i==2
		row[name]=t
	end
	gui.Parent=self.ctx.gui.Parent
	self.rows[slot]=row
	return row
end
-- A place on the floor for the name of somebody who has no body any more.
local function mark(row,at)
	if not row.place then
		local p=Instance.new("Part")
		p.Name="Name place"
		p.Size,p.Transparency=V(.2,.2,.2),1
		p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
		p.Parent=workspace
		row.place=p
	end
	row.place.CFrame=CFrame.new(at)
	return row.place
end
local function drop(row)
	if row.place then row.place:Destroy() end
	row.gui:Destroy()
end

local function body(self,p)
	if p.death then return p.death.pose.Position,nil end
	local player=self.players:GetPlayerByUserId(p.userId)
	local head=player and player.Character and player.Character:FindFirstChild("Head")
	return head and head.CFrame.Position,head
end

function Tags:step(dt)
	local ctx=self.ctx
	local s,me,camera=ctx.state,ctx.me,workspace.CurrentCamera
	local on=s and me and camera and ctx.settings.tags~=false and not ctx.intro and not ctx.biteCamera
		and (s.phase=="Active" or s.phase=="Lobby")
	local clock=os.clock()
	local found=(ctx.foundUntil or 0)>clock
	for slot=1,4 do
		local p=on and s.crew[tostring(slot)]
		local row=self.rows[slot]
		local at,head
		if p and p.connected and not p.rejoining and slot~=me.slot and not (ctx.watching and ctx.watching.slot==slot) then
			at,head=body(self,p)
		end
		if not at then
			if row and row.gui.Enabled then row.gui.Enabled,row.alpha=false,0 end
			continue
		end
		row=row or make(self,slot)
		local eye=camera.CFrame.Position
		local gap=(at-eye).Magnitude
		if clock>=row.lookAt then
			row.lookAt=clock+LOOK
			row.seen=gap<=GONE and workspace:Raycast(eye,at-eye,self.rays)==nil
		end
		local goal=Tags.strength(gap,row.seen,found)
		row.alpha+=math.clamp(goal-row.alpha,-dt*4,dt*4)
		local show=row.alpha>.02
		if row.gui.Enabled~=show then row.gui.Enabled=show end
		if not show then continue end
		local hang=head or mark(row,at-V(0,1.2,0))
		if row.gui.Adornee~=hang then row.gui.Adornee=hang end
		row.gui.StudsOffsetWorldSpace=V(0,if head then 1.25 else 1.6,0)
		local under,red=Tags.words(ctx,p,gap,ctx.now(),found)
		local ink=if red then RED else U.paper
		local size=math.round(15*(ctx.settings.scale or 1))
		for name,text in {Name=p.name or "",Under=under} do
			local t=row[name]
			if t.Text~=text then t.Text=text end
			t.TextColor3,t.TextSize=ink,if name=="Name" then size else size-1
			t.TextTransparency,t.TextStrokeTransparency=1-row.alpha,1-row.alpha*.5
		end
		-- Nothing under it, and it sits right over the helmet.
		row.Name.Position=UDim2.new(0,0,1,if under=="" then 0 else -size-4)
	end
end

function Tags:destroy()
	for _,row in self.rows do drop(row) end
	table.clear(self.rows)
end
return Tags
