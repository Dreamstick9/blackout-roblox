-- A suggested next move. Nothing here accepts jobs or advances work.
-- Re-evaluate from the same public crew, cargo and circuit state as the card.
local Guide={}
local deliveries={
	Triangle={"L03","Fit the triangle fuse"},
	Square={"L03","Fit the square fuse"},
	Stripes={"L02","Dock the striped can"},
	Dots={"L02","Dock the dotted can"},
	Bars={"L02","Dock the bars can"},
}
local pickup={
	Triangle={"L01","Take the triangle fuse"},
	Square={"L06","Take the square fuse"},
	Stripes={"L01","Take the striped can"},
	Dots={"L01","Take the dotted can"},
	Bars={"L01","Take the bars can"},
}
-- Spread the first choices across the crew. These are suggestions, not roles.
local tasks={
	{"generator","chemicals","ventilation"},
	{"generator","ventilation","chemicals"},
	{"chemicals","generator","ventilation"},
	{"ventilation","generator","chemicals"},
}
local fuses={"Triangle","Square"}
local reverse={"Square","Triangle"}
local cans={"Stripes","Dots","Bars"}
local numerals={"I","II","III"}

local function power(s,room,key,action)
	local g=s.grid
	if g.primary==room then return key,room,action end
	if g.pending and g.pending.room==room then return key,room,action end
	return "Panel"..room,room,"Send power to "..room,room
end

local function ingredient(s,p,list)
	for _,name in list do
		local item=s.cargo[name]
		if s.jobs.seated[name] or item and item.slot>0 then continue end
		if name=="Triangle" and not item then return "DrawerFuse","L01","Open the fuse drawer" end
		local spec=pickup[name]
		return name,if item then item.room else spec[1],spec[2]
	end
end
local function system(s,p,kind)
	local j=s.jobs
	if kind=="generator" then
		if j.fuses==2 then return power(s,"L03","Crank","Wind the crank for 6 s") end
		return ingredient(s,p,if p.slot==2 then reverse else fuses)
	elseif kind=="chemicals" then
		if j.cans==3 then return power(s,"L02","Rack","Run the rack for 6 s") end
		return ingredient(s,p,cans)
	else
		if j.aligned then return power(s,"L06","Fan","Run the fan for 6 s") end
		local mark=numerals[j.target]
		if j.returnMark~=j.target then return "Return","L04","Set the red wheel to "..mark end
		return "Clutch","L06","Set the fan clutch to "..mark
	end
end
function Guide.next(s,p,patient)
	if not p or p.life~="Up" or p.drag or p.rejoining or s.phase~="Active" or s.paused or s.rig then return end
	if patient and not p.hand and not patient.pulledBy then
		local ping=s.pings[tostring(patient.slot)]
		if ping and ping.emergency and ping.position then
			return "Crew"..patient.slot,ping.room,if p.medkit then "Revive with your medkit" else "Revive your teammate",nil,ping.position
		end
	end
	-- None of the work below is the work on the long night. Where to go next is
	-- on the paper and on the radio, and a friend on the floor is the exception.
	if s.night then return end
	local j=s.jobs
	if p.hand=="Case" and not j.stowed then return "Shelf","L09","Secure the case on the shelf" end
	for n=0,2 do
		local name=if n==0 then p.hand else p.belt[n]
		local delivery=deliveries[name]
		if delivery and not j.seated[name] then return "Seat"..name,delivery[1],delivery[2] end
		if n==0 and p.hand then return nil,p.room,"Put down "..p.hand.." to work" end
	end
	for _,kind in tasks[p.slot] do
		if j[kind] then continue end
		local key,room,action,supply=system(s,p,kind)
		if key then return key,room,action,supply end
	end
	if j.generator and j.chemicals and j.ventilation then
		if s.lift.armed and p.aboard and s.grid.primary=="L09" then return end
		return power(s,"L09","Arm",if s.lift.armed then "Get aboard the lift" else "Arm the lift from inside")
	end
	-- Every missing load is already being carried. Leave their controls clear.
	return nil,nil,"Wait for the delivery"
end

local center=Vector2.new(.5,.5)
local xy=UDim2.fromOffset
local GuideView={}
GuideView.__index=GuideView

function Guide.new(ctx,field,U,fit)
	local route=require(script.Parent.Wayfinder).new(ctx.world)
	-- The guide is asked for in Settings. It is written on the dark like
	-- everything else, with no card behind it.
	local card=U.box(field,"Task",nil,0,0,0,0)
	card.Visible=false
	local top=U.type(card,"Room",U.typed,13,U.ash,12,5,270,18)
	local text=U.type(card,"Next",U.typed,18,U.quiet,12,24,270,24)
	for _,t in {top,text} do
		t.TextStrokeColor3=Color3.new()
		t.TextStrokeTransparency=.72
	end
	local mark=U.box(field,"Waypoint",nil,0,0,0,0)
	mark.Visible=false
	local function shape(key,color,w)
		local face=U.box(mark,key,color,0,0,w,w)
		face.AnchorPoint=center
		face.Rotation=45
		return face
	end
	shape("Outline",U.black,9).BackgroundTransparency=.4
	shape("Diamond",U.quiet,6)
	local head=U.box(field,"Heading",nil,0,0,54,46)
	head.AnchorPoint=center
	head.Visible=false
	local shaft=U.box(head,"Shaft",U.quiet,26,23,26,2)
	shaft.AnchorPoint=center
	for _,sign in {-1,1} do
		local stroke=U.box(head,if sign<0 then "Top" else "Bottom",U.quiet,36,23+sign*4,12,2)
		stroke.AnchorPoint=center
		stroke.Rotation=sign*-45
	end
	return setmetatable({ctx=ctx,U=U,fit=fit,route=route,card=card,top=top,text=text,
		mark=mark,head=head,timer=0},GuideView)
end

local function overlaps(tab,x,y,w,h)
	if not tab.Visible then return false end
	local size=tab.Size
	local tw,th=size.X.Offset,size.Y.Offset
	local a=tab.Position.X.Offset-tw*tab.AnchorPoint.X
	local b=tab.Position.Y.Offset-th*tab.AnchorPoint.Y
	return x<a+tw+5 and x+w>a-5 and y<b+th+5 and y+h>b-5
end
local function obscured(hud,touch,x,y,w,h)
	if overlaps(hud.alert.t,x,y,w,h) or overlaps(hud.feed.t,x,y,w,h)
		or overlaps(hud.issue.t,x,y,w,h) or overlaps(hud.press.t,x,y,w,h)
		or overlaps(hud.held.t,x,y,w,h) then return true end
	if touch then
		for _,button in hud.touch.tabs do
			if overlaps(button,x,y,w,h) then return true end
		end
	end
	return false
end
local function card(self,hud,w,h,touch,destination,action)
	local ctx,U=self.ctx,self.U
	local s=ctx.state
	local compact=w<700 or h<420
	local guided=ctx.rules.Rooms[destination]
	local location=if guided then destination.." "..guided elseif destination=="" then "Passage" else "Crew"
	if action:sub(1,6)=="Go to " then location="NEXT STOP" end
	local done=0
	for _,key in tasks[1] do if s.jobs[key] then done+=1 end end
	local time=if touch then "" else U.time(s.deadline-ctx.now()).."    "
	-- Nobody is timed or counted on the long night.
	local heading=if s.night then location else time..location.."    "..done.."/3"
	local x,y=if compact then 12 else 20,if compact then 54 else 62
	if touch and ctx.settings.lefty then x+=92 end
	local limit=math.min(w-x-(if touch and not ctx.settings.lefty then 112 else 18),math.floor(w*.6))
	local scale=ctx.settings.scale
	if limit<144 or h<294 then return end
	if self.label~=action or self.scale~=scale or self.header~=heading or self.limit~=limit or self.compact~=compact then
		self.label,self.scale,self.header,self.limit,self.compact=action,scale,heading,limit,compact
		local margin=if compact then 9 else 13
		local available=limit-2*margin
		local first=self.fit.singleLine(heading,math.round((if compact then 12 else 13)*scale),U.typed,available)
		local second=self.fit.singleLine(action,math.round((if compact then 16 else 18)*scale),U.typed,available)
		local box=Vector2.new(2048,384)
		local textService=game:GetService("TextService")
		local a=textService:GetTextSize(heading,first,U.typed,box)
		local b=textService:GetTextSize(action,second,U.typed,box)
		local width=math.min(available,math.ceil(math.max(a.X,b.X))+5)
		local t=math.max(first,a.Y)+4
		local d=math.max(second,b.Y)+4
		local pad=if compact then 3 else 6
		self.top.Text,self.text.Text=heading,action
		self.top.TextSize,self.text.TextSize=first,second
		self.top.Position,self.text.Position=xy(margin,pad),xy(margin,pad+t)
		self.top.Size,self.text.Size=xy(width,t),xy(width,d)
		self.card.Size=xy(width+2*margin,t+d+2*pad)
	end
	local size=self.card.Size
	if obscured(hud,touch,x,y,size.X.Offset,size.Y.Offset) then return end
	local edge=if ctx.settings.contrast then 0 else .72
	if self.edge~=edge then
		self.edge=edge
		self.top.TextStrokeTransparency,self.text.TextStrokeTransparency=edge,edge
	end
	self.card.Position=xy(x,y)
	self.card.Visible=true
end

-- A single next turn. Avoid clutter near a world prompt, and never
-- show a route behind a closed door or a second copy of the reticle.
local function project(self,hud,w,h,touch)
	local camera,point=workspace.CurrentCamera,self.point
	if not camera or not point or w<250 or h<240 then return end
	local screen=camera:WorldToViewportPoint(point)
	local x,y=screen.X*w/camera.ViewportSize.X,screen.Y*h/camera.ViewportSize.Y
	local edge=if touch then math.min(116,w*.26) else 52
	local top,bottom=60,if touch then math.max(98,h-135) else h-46
	local side=0
	local firstTurn=self.room=="L01" and self.ctx.me.aboard and camera.CFrame.LookVector.X>.8
	if firstTurn or screen.Z<=0 or x<edge or x>w-edge then
		side=if firstTurn or (point-camera.CFrame.Position):Dot(camera.CFrame.RightVector)<0 then -1 else 1
		x=if side<0 then edge else w-edge
		y=math.min(h*.47,bottom)
		if firstTurn then x,y=w*.38,h*.54 end
		if obscured(hud,touch,x-27,y-23,54,46) then
			if not touch then return end
			local open=false
			for step=0,7 do
				x=w*(.5+side*(if step<4 then .12 else .06))
				y=h*(.43-.06*(step%4))
				if not obscured(hud,touch,x-27,y-23,54,46) and not overlaps(self.card,x-27,y-23,54,46) then open=true break end
			end
			if not open then return end
		end
		if overlaps(self.card,x-27,y-23,54,46) then return end
		self.head.Rotation=if side<0 then 180 else 0
		self.head.Position=xy(math.round(x),math.round(y))
		self.head.Visible=true
		return
	end
	y=math.clamp(y-(if self.final then 18 else 0),top,bottom)
	if (x-w*.5)^2+(y-h*.5)^2<18^2 then y-=24 end
	if overlaps(self.card,x-12,y-12,24,24) or obscured(hud,touch,x-18,y-13,36,26) then return end
	self.mark.Position=xy(math.round(x),math.round(y))
	self.mark.Visible=true
end
local function target(ctx,key)
	local fixed=ctx.world.Handles:FindFirstChild(key)
	if fixed then return fixed end
	for part in ctx.input.focus.handles do
		if part.Name==key and part.Parent then return part end
	end
end
function GuideView:step(hud,dt,live,patient)
	local ctx=self.ctx
	local s,p=ctx.state,ctx.me
	self.card.Visible=false
	self.mark.Visible=false
	self.head.Visible=false
	if ctx.settings.guidance~=true or ctx.stale or ctx.biteCamera or s.rig or not live or p.life~="Up" then
		if ctx.modal~="Panel" then ctx.routePower=nil end
		self.timer=0
		return
	end
	local a=s.hunter
	if a and a.target==p.slot and (a.mode=="Plant" or a.mode=="Lock" or a.mode=="Pounce") then return end
	local key,room,action,power,call=Guide.next(s,p,patient)
	self.room=room
	ctx.routePower=power
	if not action then return end
	local touch=ctx.mode()=="Touch"
	local size=ctx.gui.AbsoluteSize
	local f=ctx.focus
	local close=key and f and f.id==key
	if close and f.kind=="Panel" and power then action="Choose "..power.." on the panel"
	elseif key and room and room~="" and p.room~=room then
		if p.room=="L09" and room=="L01" and p.aboard and not call then
			action="Turn left outside the lift"
		elseif p.room=="L09" and room=="L01" and not call and workspace.CurrentCamera and workspace.CurrentCamera.CFrame.LookVector.X>.75 then
			action="Take the left hall to Storage"
		elseif not call and ctx.rules.Rooms[room] then
			action="Go to "..room.." "..ctx.rules.Rooms[room]
		end
	elseif key=="DrawerFuse" then
		if self.id==key and self.final then
			action="Aim at the drawer · "..(if ctx.settings.latch then "Tap " else "Hold ")..self.U.field(ctx,"Use","%s","Use")
		else
			action="Approach the fuse drawer"
		end
	end
	if not close or power then card(self,hud,size.X,size.Y,touch,room,action) end
	if not key or close or p.hold or ctx.localHold or ctx.preview then return end
	self.timer-=dt
	if self.timer<=0 or self.id~=key or self.epoch~=s.epoch then
		self.timer,self.id,self.epoch=.10,key,s.epoch
		local avatar=ctx.player.Character
		local root=avatar and avatar:FindFirstChild("HumanoidRootPart")
		local part=not call and target(ctx,key) or nil
		local goal=call or part and part.Position
		if call and patient.room==p.room and patient.userId then
			local teammate=game:GetService("Players"):GetPlayerByUserId(patient.userId)
			local body=teammate and teammate.Character
			local person=body and body:FindFirstChild("HumanoidRootPart")
			if person then goal=person.Position end
		end
		self.point=nil
		if root and goal then
			self.point,self.final=self.route:next(root.Position,key,room,part,goal,s.doors)
		end
	end
	project(self,hud,size.X,size.Y,touch)
end
return Guide
