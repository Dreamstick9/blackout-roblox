-- The pages the day shift left, and a pair of eyes on one. What a page says is
-- here and nowhere else. The server only names the page and the rooms on it, and
-- those are always true. No panel: it is a sheet of paper in the hand. Held up, it
-- can be read anywhere, in black dark too. Lying there, it is only as bright as
-- whatever is shining on it: one can see that somebody wrote on it, and pick it up.
local Input=game:GetService("UserInputService")
local View={}
View.__index=View
local V,C,A,RGB=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB

-- {a} and {b} are rooms. A capital makes one start a sentence. Under forty five
-- words each, however long the names are, because somebody may be coming.
-- The same hands initial the rota, the pages and the tag.
-- A page with nothing new to cross off (":tag") says this in that place, and the rest of it
-- is what it always was.
local TAGGED="The tag on the first fuse says where the other one is."
local CLEARED={"Checked {a}. 23:04. Checked {b}. No first fuse.","First fuse clear of {a} and {b}.","First one's clear of {a} and {b}.",
	"First fuse isn't in {a} or {b}.","Cross off {a} and {b} for the first fuse.","Cross off {a} and {b}."}
local HANDS={Marsh="PermanentMarker",Dee="SpecialElite",Hollis="PatrickHand",Reyes="IndieFlower",Pike="Bangers"}
local PAGES={
	{by="Dee",text="22:52. Checked {a}. 23:04. Checked {b}. No first fuse. 23:15. Hall camera picking up breathing. It has no microphone."},
	{by="Hollis",text="First fuse clear of {a} and {b}. Never hurry a drawer. The catch is loud. Give me a hand with the gate when you're done."},
	{by="Pike",text="Hollis? Was that you on the ramp? First fuse isn't in {a} or {b}. Hold the door for me."},
	{by="Reyes",text="Test 1. Pen dropped. He turned. Test 2. Torch on. Nothing. Test 3. I moved while he breathed out. He didn't turn. Don't call for me. First fuse clear of {a} and {b}."},
	{by="Marsh",text="One man on each door. Two men on the lift. First fuse still missing. Cross off {a} and {b}. Count again before you go up."},
	{by="Reyes",text="Test 3. I moved while he breathed out. He didn't turn. Don't call for me. First fuse clear of {a} and {b}."},
	{by="Dee",text="23:06. First fuse clear of {a} and {b}. 23:08. Reyes on camera two. 23:08. Reyes on camera five. Same minute. One of them is too tall."},
	-- The first that anybody reads. It asks. Why he did it is on a speaker, when it is done.
	{by="Hollis",text="I pulled both fuses and signed for them in Storage, on somebody else's number. Don't ask me why out loud. He can't read, so it's on paper. Go easy on the drawers. If it ticks, stand still."},
	{by="Pike",text="Dee? How did you get past me? Wait by the door. Cross off {a} and {b} for the first fuse."},
	-- Out of the pockets of four coveralls. The one of Hollis's is in somebody else's.
	{by="Hollis",text="It's in {a}. The drawer with this number on. Better if nobody knows."},
	{by="Dee",text="Shift ends at ten. Ring home. Buy bread. Ask Marsh why he's counting us twice."},
	{by="Reyes",text="Soft shoes. Pencil. String. Nothing that rattles."},
	-- It stops there.
	{by="Pike",text="Dear Mum, it's good money and the foreman's all right. Hollis says he'll teach me to",open=true},
	{by="Hollis",text="Saw. Bolts. Sixty foot of chain. The old gate. Don't say what it's for."},
	-- And three that lie where the later work is: the desk in Security, the cabinet in
	-- Medical, the gate of the lift.
	{by="Dee",text="23:08. Reyes on camera two. 23:08. Reyes on camera five. Same minute. I checked. One of them is too tall. 23:15. Hall camera picking up breathing. It has no microphone."},
	{by="Pike",text="Dee? How did you get past me? Wait by the door. I'm coming out. Dee? Say something else."},
	{by="Marsh",text="One man on each door. Two men on the lift. Count again before you go up. Count again. Count again."},
}
-- How many of them the drawers are dealt from.
local DEALT=9
-- Wired to the first fuse, by whoever pulled it. The only place the second one is written
-- down. He would rather they did not, and he does not say why.
local TAGS={
	"Other one's in {a}. Better if it stays there. Hollis",
	"2 of 2 in {a}. Leave it if you can. Hollis",
	"The other is in {a}. I'd leave it there. Hollis",
}
local SPOKEN={L01="storage",L02="the lab",L03="the generator room",L04="the cafeteria",L05="the main hall",
	L06="maintenance",L07="medical",L08="security",L09="the bay"}
View.Pages,View.Last,View.Tags=DEALT,#PAGES,#TAGS

local function fill(text,rooms)
	local names={a=SPOKEN[rooms[1]] or "?",b=SPOKEN[rooms[2]] or "?"}
	return (text:gsub("{(%a)}",function(key)
		local name=names[key:lower()]
		return if key==key:upper() then name:sub(1,1):upper()..name:sub(2) else name
	end))
end
local function parse(code)
	local number,list=string.match(code or "","^(%d+):?(.*)$")
	if not number then return nil end
	local rooms={}
	for room in list:gmatch("L%d%d") do table.insert(rooms,room) end
	return tonumber(number),rooms
end
-- {by, typed, text, sign}, or nil for a page nobody here has seen.
function View.read(code)
	local number,rooms=parse(code)
	local page=PAGES[number]
	if not page then return nil end
	local text=page.text
	if code:match(":tag$") then
		for _,words in CLEARED do
			local from,to=text:find(words,1,true)
			if from then text=text:sub(1,from-1)..TAGGED..text:sub(to+1) break end
		end
	end
	return {by=page.by,font=HANDS[page.by],typed=page.by=="Dee",text=fill(text,rooms),sign=if page.open then "" else page.by}
end
function View.tag(code)
	local number,rooms=parse(code)
	return TAGS[number] and fill(TAGS[number],rooms) or nil
end
function View.room(id) return SPOKEN[id] end

-- The hand -------------------------------------------------------------------------
-- color is the card itself, for whatever light there is. tone is what the page shows
-- of its own.
local PAPER={page={size=V(.74,1.02,.004),color=RGB(171,160,128),tone=RGB(188,176,142),at=V(.05,-.10,-1.02),turn=A(math.rad(-9),math.rad(-3),math.rad(2.4)),density=430},
	tag={size=V(.46,.30,.006),color=RGB(150,120,78),tone=RGB(194,164,116),at=V(.08,-.10,-.82),turn=A(math.rad(-6),math.rad(4),math.rad(-5)),density=560}}
-- Bounds of the tilted paper, with room for the hand to shake.
for _,plan in PAPER do
	local x=plan.turn.RightVector*plan.size.X*.5
	local y=plan.turn.UpVector*plan.size.Y*.5
	plan.half=V(math.abs(x.X)+math.abs(y.X),math.abs(x.Y)+math.abs(y.Y),math.abs(x.Z)+math.abs(y.Z))+V(.016,.016,.003)
end
local function readingPosition(plan,camera)
	local size=camera.ViewportSize
	if not size or size.X<=0 or size.Y<=0 or not camera.FieldOfView then return plan.at end
	local half,at=plan.half,plan.at
	local slope=math.tan(math.rad(camera.FieldOfView*.5))
	local depth=math.max(half.X*size.Y/size.X,half.Y)/slope+half.Z
	local z=math.max(-at.Z,depth)
	local h=(z-half.Z)*slope
	-- Centre it only as far as the edges require.
	return V(math.min(at.X,math.max(0,h*size.X/size.Y-half.X)),math.max(at.Y,math.min(0,half.Y-h)),-z)
end
local RISE,FALL=.38,.24
local GRACE=.3
local STRAY=4.5
local LOWER={[Enum.KeyCode.E]=true,[Enum.KeyCode.Q]=true,[Enum.KeyCode.ButtonX]=true,[Enum.KeyCode.ButtonB]=true}

-- Four fifths of what is seen of a held page is its own and one fifth is the room's.
-- So in the dark it is as bright as paper under a weak torch, a red room only tints
-- it, and with the beam full on it nothing burns out. It is no lamp: not the hand, not
-- the wall behind, and nothing that hunts has any of it. A little of the sculpted sheet
-- shows through, which is where a torch still finds the creases.
local ROOM=.2
local SHEER=.14
local INK,PENCIL=RGB(20,16,26),RGB(24,20,20)
local function run(list)
	local keys={}
	for i,k in list do keys[i]=NumberSequenceKeypoint.new(k[1],k[2]) end
	return NumberSequence.new(keys)
end
local function flat(parent,name,color,clear,x,y,w,h,z)
	local f=Instance.new("Frame")
	f.Name,f.BorderSizePixel,f.ZIndex=name,0,z
	f.BackgroundColor3,f.BackgroundTransparency=color,clear
	f.Position,f.Size=UDim2.fromScale(x,y),UDim2.fromScale(w,h)
	f.Parent=parent
	return f
end
local function round(f,radius)
	local c=Instance.new("UICorner")
	c.CornerRadius=radius
	c.Parent=f
end
-- Handled paper: warmer in the middle, darker where it was held and along the edges.
local function stock(ui,plan)
	local base=flat(ui,"Stock",plan.tone,SHEER,.008,.006,.984,.988,1)
	round(base,UDim.new(0,8))
	local worn=Instance.new("UIGradient")
	worn.Rotation=63
	worn.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,RGB(255,253,248)),
		ColorSequenceKeypoint.new(.6,RGB(246,242,233)),ColorSequenceKeypoint.new(1,RGB(230,224,210))})
	worn.Parent=base
	for i,turn in {0,90} do
		local edge=flat(ui,"Edge"..i,RGB(52,40,24),0,.008,.006,.984,.988,2)
		round(edge,UDim.new(0,8))
		local fade=Instance.new("UIGradient")
		fade.Rotation=turn
		fade.Transparency=run({{0,.5},{.02,.76},{.075,1},{.94,1},{.98,.8},{1,.55}})
		fade.Parent=edge
	end
end
-- A fold catches the light on one side of itself and loses it on the other.
local function crease(ui,y)
	for i,row in {{RGB(60,48,30),.74,0,3},{RGB(250,238,206),.8,3,2}} do
		local f=flat(ui,if i==1 then "Fold" else "Lit fold",row[1],row[2],.01,y,.98,0,3)
		f.Position+=UDim2.fromOffset(0,row[3])
		f.Size+=UDim2.fromOffset(0,row[4])
	end
end
local function sheet(kind)
	local plan=PAPER[kind]
	local p=Instance.new("Part")
	p.Name=if kind=="tag" then "Tag in hand" else "Page in hand"
	p.Size,p.Color,p.Material=plan.size,plan.color,Enum.Material.Cardboard
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	local ui=Instance.new("SurfaceGui")
	ui.Name,ui.Face="Ink",Enum.NormalId.Back
	-- So many pixels to the page, not to the stud: it is sometimes held smaller.
	ui.SizingMode,ui.CanvasSize=Enum.SurfaceGuiSizingMode.FixedSize,Vector2.new(plan.size.X*plan.density,plan.size.Y*plan.density)
	ui.LightInfluence=ROOM
	ui.Parent=p
	stock(ui,plan)
	return p,ui,plan
end
local function line(ui,name,text,font,size,ink,x,y,w,h,turn)
	local t=Instance.new("TextLabel")
	t.Name=name
	t.BackgroundTransparency,t.ZIndex=1,4
	t.Font,t.TextSize,t.Text,t.TextColor3=font,size,text,ink
	t.TextWrapped=true
	t.TextXAlignment,t.TextYAlignment=Enum.TextXAlignment.Left,Enum.TextYAlignment.Top
	t.Position,t.Size=UDim2.fromScale(x,y),UDim2.fromScale(w,h)
	t.Rotation=turn or 0
	t.Parent=ui
	return t
end
-- The same hand on a held page and on the one that is still lying there.
local function write(ui,page,scale)
	local font=Enum.Font[page.font]
	line(ui,"Words",page.text,font,math.floor((if page.typed then 23 else 26)*scale),PENCIL,.09,.08,.84,.73,-1.4)
	line(ui,"Sign",page.sign,font,math.floor(30*scale),PENCIL,.24,.83,.72,.12,-4)
	crease(ui,.335)
	crease(ui,.667)
end

-- Still lying there ----------------------------------------------------------------
-- The server puts down a bare card called Page and a number, flat, with the reader at
-- its -Z. It gets its writing here, at its own size: pencil and nothing else, so it is
-- seen by the light that falls on it and by no other. Across a room one can tell that it
-- is written on. The words are there for whoever stands over it with a torch.
local LAID=300
local function lay(self,p)
	if not p:IsA("BasePart") or not string.match(p.Name,"^Page%d+$") or self.laid[p] then return end
	local ui=Instance.new("SurfaceGui")
	ui.Name,ui.Face="Writing",Enum.NormalId.Top
	ui.SizingMode,ui.PixelsPerStud=Enum.SurfaceGuiSizingMode.PixelsPerStud,LAID
	ui.LightInfluence,ui.MaxDistance=1,24
	-- On a top face right is +Z and down is -X. A quarter turn stands it up for the reader.
	local leaf=Instance.new("Frame")
	leaf.Name,leaf.BackgroundTransparency="Leaf",1
	leaf.AnchorPoint,leaf.Position=Vector2.new(.5,.5),UDim2.fromScale(.5,.5)
	leaf.Size,leaf.Rotation=UDim2.fromOffset(p.Size.X*LAID,p.Size.Z*LAID),90
	leaf.Parent=ui
	local page=View.read(p:GetAttribute("Note"))
	if page then write(leaf,page,LAID/448)
	else
		-- Nobody has said which one it is. Lines of somebody's hand, then.
		for i,w in {.8,.72,.83,.5,.78,.81,.66,.3} do flat(leaf,"Line"..i,PENCIL,.35,.09,.03+i*.085,w,.012,4) end
		crease(leaf,.335)
		crease(leaf,.667)
	end
	ui.Parent=p
	self.laid[p]=ui
end

-- One more was sculpted into the floor of the generator room, bare, with its foot torn
-- off. Whoever stands over it with a light can read what the order says of the wheel. Its
-- top is away from the torn edge. Without the sculpted floor there is no sheet and no ink.
local FLOOR=CFrame.fromMatrix(V(69.0495,6.0126,-112.0546),V(-.96363,0,.26724),V(0,1,0))
View.floor={"LET GO of it","it comes for the wheel. not for you"}
local function underfoot(self)
	if self.clock<self.nextFloor then return end
	self.nextFloor=self.clock+.5
	local skins=workspace:FindFirstChild("Skins_L03")
	local floor=skins and skins:FindFirstChild("FloorGenerator")
	local there=floor and floor:FindFirstChild("FloorGenerator Paper")
	local p=self.under
	if not there then
		if p and p.Parent then p.Parent=nil end
		return
	end
	if not p then
		p=Instance.new("Part")
		p.Name,p.Size,p.CFrame,p.Transparency="Writing on the floor",V(.68,.01,1.05),FLOOR,1
		p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
		local ui=Instance.new("SurfaceGui")
		ui.Name,ui.Face="Writing",Enum.NormalId.Top
		ui.SizingMode,ui.PixelsPerStud=Enum.SurfaceGuiSizingMode.PixelsPerStud,200
		ui.LightInfluence,ui.MaxDistance=1,24
		line(ui,"Words",View.floor[1],Enum.Font.PermanentMarker,29,PENCIL,.06,.1,.92,.3,-2)
		line(ui,"Under",View.floor[2],Enum.Font.PermanentMarker,17,PENCIL,.08,.42,.86,.4,1.5)
		ui.Parent=p
		self.under=p
	end
	if not p.Parent then p.Parent=workspace end
end

-- One that is lying in a drawer on its way out is no handle yet. Whoever has a hand on a
-- drawer says which.
local function coming(self)
	if self.clock<self.nextTray then return end
	self.nextTray=self.clock+.1
	local s,world=self.ctx.state,self.ctx.world
	for _,p in s and s.crew or {} do
		local drawer=p.hold and p.hold.haul and world.Scenery:FindFirstChild(p.hold.id)
		local inside=drawer and drawer:FindFirstChild("Inside",true)
		for _,thing in inside and inside:GetChildren() or {} do lay(self,thing) end
	end
end

function View.new(ctx)
	local self=setmetatable({ctx=ctx,up=0,clock=0,nextFloor=0,nextTray=0,laid=setmetatable({},{__mode="k"})},View)
	local world=ctx.world
	if not world then return self end
	-- What a page must not be held into. The same two folders the gloves keep out of.
	self.rays=RaycastParams.new()
	self.rays.IncludeInstances={world.Scenery,world.Gates}
	self.rays.RespectCanCollide=true
	self.arrivals=world.Handles.ChildAdded:Connect(function(p) lay(self,p) end)
	for _,p in world.Handles:GetChildren() do lay(self,p) end
	return self
end

local function clear(self)
	if self.part then self.part:Destroy() end
	self.part,self.plan,self.from,self.up,self.going,self.dismiss=nil,nil,nil,0,nil,nil
	if self.ctx.reading then self.ctx.reading=nil end
	if self.keys then self.keys:Disconnect() self.keys=nil end
end

local function raise(self,kind,part,plan)
	clear(self)
	local avatar=self.ctx.player.Character
	local root=avatar and avatar:FindFirstChild("HumanoidRootPart")
	self.part,self.plan,self.kind,self.since=part,plan,kind,self.clock
	self.scale,self.nextLook=1,0
	self.from=root and root.Position
	self.ctx.reading=true
	-- The press which took the page is still on its way up.
	self.keys=Input.InputBegan:Connect(function(input)
		if self.clock==self.since then return end
		local kind=input.UserInputType
		if LOWER[input.KeyCode] or kind==Enum.UserInputType.Touch or kind==Enum.UserInputType.MouseButton1 then self:lower() end
	end)
end

function View:show(code)
	local page=View.read(code)
	if not page then return false end
	local part,ui,plan=sheet("page")
	write(ui,page,1)
	raise(self,"page",part,plan)
	return true
end
function View:label(code)
	local words=View.tag(code)
	if not words then return false end
	local part,ui,plan=sheet("tag")
	line(ui,"Words",words,Enum.Font[HANDS.Hollis],31,INK,.13,.14,.8,.76,-2)
	local hole=flat(ui,"Hole",RGB(12,11,10),0,.05,.5,0,0,4)
	hole.AnchorPoint,hole.Size=Vector2.new(.5,.5),UDim2.fromOffset(14,14)
	round(hole,UDim.new(.5,0))
	raise(self,"tag",part,plan)
	return true
end
function View:lower()
	if not self.part or self.going or self.clock==self.since then return end
	if self.up<1 then self.dismiss=true else self.going=true end
end

-- "2 5:L01,L04" is the page crew two has just taken out.
function View:cue(kind,_pos,detail)
	if kind~="Page" and kind~="Tag" then return end
	local slot,code=string.match(tostring(detail),"^(%d) (.+)$")
	local me=self.ctx.me
	if not me or tonumber(slot)~=me.slot then return end
	if kind=="Page" then self:show(code) else self:label(code) end
end

local function busy(ctx,me)
	return me.life~="Up" or me.hide or me.hold or me.sprint or me.hand or me.waking or ctx.modal or ctx.biteCamera or ctx.intro
end

-- A cupboard or a wall can be nearer than the page. Then the page is held nearer still
-- and smaller by as much: to the eye the same page in the same place, and never inside
-- the steel. In steps, because the sculpted sheet is fitted again at every new size.
local BALL=.3
local STEPS={1,.8,.62,.48,.4}
local function clearance(self,eye,far)
	if not self.rays or self.clock<self.nextLook then return self.scale end
	self.nextLook=self.clock+.06
	local hit=workspace:Spherecast(eye.Position,BALL,eye.LookVector*far,self.rays)
	local most=if hit then (hit.Distance+BALL-.05)/far else 1
	local scale=STEPS[#STEPS]
	for _,step in STEPS do if step<=most then scale=step break end end
	if scale~=self.scale then
		self.scale=scale
		self.part.Size=self.plan.size*scale
	end
	return scale
end

function View:step(dt)
	self.clock+=dt
	-- And until the sculpted floor is gone again, which can be after they have left.
	if self.ctx.me and self.ctx.me.room=="L03" or self.under and self.under.Parent then underfoot(self) end
	if self.ctx.world then coming(self) end
	if not self.part then return end
	local ctx,me=self.ctx,self.ctx.me
	local s=ctx.state
	if not s or not me or s.phase~="Active" then clear(self) return end
	local avatar=ctx.player.Character
	local root=avatar and avatar:FindFirstChild("HumanoidRootPart")
	if self.clock-self.since>GRACE and busy(ctx,me) or not root or self.from and (root.Position-self.from).Magnitude>STRAY then self:lower() end
	self.up=math.clamp(self.up+(if self.going then -dt/FALL else dt/RISE),0,1)
	if self.dismiss and self.up==1 then self.going=true end
	if self.going and self.up<=0 then clear(self) return end
	local camera=workspace.CurrentCamera
	if not camera then return end
	local t=self.up*self.up*(3-2*self.up)
	-- A hand is never quite still, and less so with something in the room.
	local shake=if ctx.settings.reduced then 0 else .0035+.010*(ctx.fear or 0)
	local sway=V(math.sin(self.clock*1.7)*shake,math.sin(self.clock*2.3+1)*shake,0)
	local plan=self.plan
	local at=readingPosition(plan,camera)
	local scale=clearance(self,camera.CFrame,plan.half.Z-at.Z)
	self.part.CFrame=camera.CFrame*C((at+sway+V(.12,-.75,.14)*(1-t))*scale)*plan.turn*A(math.rad(-38)*(1-t),0,0)
	if not self.part.Parent then self.part.Parent=workspace end
end

function View:destroy()
	clear(self)
	if self.arrivals then self.arrivals:Disconnect() self.arrivals=nil end
	if self.under then self.under:Destroy() self.under=nil end
	for _,ui in self.laid do ui:Destroy() end
	table.clear(self.laid)
end

return View
