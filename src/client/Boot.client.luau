-- One presentation context. The panel is a view of server state, never a switch.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Input=game:GetService("UserInputService")
local guiService=game:GetService("GuiService")
local storage=game:GetService("ReplicatedStorage")
local player=Players.LocalPlayer
local gui=Instance.new("ScreenGui")
gui.Name="Shift"
gui.ResetOnSpawn=false
gui.DisplayOrder=8
gui.ScreenInsets=Enum.ScreenInsets.DeviceSafeInsets
gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
local LIMIT=120
gui.Parent=player:WaitForChild("PlayerGui",LIMIT)
if not gui.Parent then warn("[BLACKOUT] PlayerGui unavailable") return end
-- The whole map is here before anybody is let in, so there is nothing to stop the game for.
pcall(function() guiService:SetGameplayPausedNotificationEnabled(false) end)
-- Until the title or the ride is on the screen there is nothing on it. What stands behind this
-- is a bare car, which in Studio is there for a blink and over a line for seconds. It has no
-- words, it takes the stick and the jump button with it, and it never lasts longer than BLACK.
local BLACK=20
local ctx,cover,message
local touch=guiService.TouchControlsEnabled
local function uncover()
	if not cover then return end
	cover:Destroy()
	cover=nil
	-- A page puts them away by itself. Controls has done that already.
	guiService.TouchControlsEnabled=touch and not (ctx and ctx.modal)
end
do
	cover=Instance.new("ScreenGui")
	cover.Name="Before"
	cover.ResetOnSpawn=false
	cover.ScreenInsets=Enum.ScreenInsets.None
	cover.DisplayOrder=100
	local black=Instance.new("Frame")
	black.Name="Black"
	black.Size=UDim2.fromScale(1,1)
	black.BackgroundColor3=Color3.new()
	black.BorderSizePixel=0
	black.Active=true
	black.Parent=cover
	cover.Parent=gui.Parent
	guiService.TouchControlsEnabled=false
	task.delay(BLACK,uncover)
end
local function notice(text)
	if not message then
		message=Instance.new("TextLabel")
		message.Name="Preparation"
		message.Size=UDim2.fromScale(1,1)
		message.BackgroundColor3=Color3.fromRGB(20,25,24)
		message.TextColor3=Color3.fromRGB(235,231,210)
		message.TextWrapped=true
		message.Font=Enum.Font.RobotoCondensed
		message.TextSize=20
		message.Parent=gui
	end
	message.Text=text
end
-- A stale or missing remote cannot carry this status. Give replication a
-- fresh budget once the server is ready. Healthy clients take no forced wait.
local function connect()
	local started=os.clock()
	local status=storage:GetAttribute("BlackoutStartup")
	while status==nil or status=="Preparing" do
		local elapsed=os.clock()-started
		if elapsed>=LIMIT then error("Server startup timed out",0) end
		if elapsed>=3 and not message then notice("Preparing shift") end
		task.wait(.1)
		status=storage:GetAttribute("BlackoutStartup")
	end
	if status~="Ready" then error(status,0) end
	local deadline=os.clock()+LIMIT
	local function get(parent,id)
		local time=math.max(.01,deadline-os.clock())
		local obj=parent:WaitForChild(id,math.min(3,time))
		if not obj and os.clock()<deadline then
			notice("Loading facility")
			obj=parent:WaitForChild(id,math.max(.01,deadline-os.clock()))
		end
		if not obj then error("Loading timed out / "..id,0) end
		return obj
	end
	local shared=get(storage,"Blackout")
	local map=get(workspace,"Blackout")
	get(shared,"CargoArc")
	get(shared,"RailPath")
	get(shared,"HaulPath")
	local link={shared=shared,world=map,intent=get(shared,"Intent"),state=get(shared,"State"),
		cue=get(shared,"Cue"),rules=get(shared,"Contracts")}
	for _,id in {"FieldKeys","WorldView","PracticeView","LeverThrow","RackMotion","ReturnVane",
		"ColdStoreView","Workwear","GripView","HunterView","HUD","Controls"} do
		link[id]=get(script.Parent,id)
	end
	if map:GetAttribute("Detailed") then
		link.rims=get(shared,"RimSweep")
		link.Clatter=get(script.Parent,"Clatter")
	end
	return link
end
local ok,link=pcall(connect)
if not ok then
	uncover()
	gui:SetAttribute("Phase","Unavailable")
	notice("Shift unavailable\n\n"..tostring(link))
	return
end
local world,intent=link.world,link.intent
local function mode()
	local preference=Input.PreferredInput
	return if preference==Enum.PreferredInput.Touch then "Touch"
		elseif preference==Enum.PreferredInput.Gamepad then "Gamepad" else "Keyboard"
end
ctx={shared=link.shared,world=world,player=player,gui=gui,mode=mode,rules=require(link.rules),touch=touch,
	-- The building, the body and the sound do the telling, and one line in the corner says
	-- what to do. That one is on until somebody puts it out. The task guide,
	-- creature captions and edge warning are options, off until asked for.
	settings={latch=mode()=="Touch",reduced=guiService.ReducedMotionEnabled,subtitles=false,
		guidance=false,tell=false,speech=true,mic=true,goal=true,
		effects=1,ambience=1,radio=1,score=.8,lefty=false,scale=1,brightness=0},
	fear=0}
-- Follow the Roblox preference until the operator chooses another value.
-- A later platform preference change takes effect on the next frame.
local motionPref=guiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(function()
	ctx.settings.reduced=guiService.ReducedMotionEnabled
end)
ctx.bar=function()
	local area=guiService.TopbarInset
	local x=gui.AbsolutePosition.X
	return area.Min.X-x,area.Max.X-x,area.Height
end
local serial,stamp,epoch,generation=0,0,-1,0
ctx.send=function(action,id,value,revision,aim)
	if not ctx.state or not ctx.me then return end
	if ctx.stale and action~="Cancel" and action~="Release"
		and not ((action=="Sprint" or action=="Crouch" or action=="Breath" or action=="Wind") and id=="Off") then return end
	serial+=1
	value,revision=ctx.rules.approval(ctx.me,action,id,value,revision)
	intent:FireServer({session=ctx.me.session,epoch=ctx.state.epoch,seq=serial,action=action,id=id,
		value=value,revision=revision,aim=aim or workspace.CurrentCamera.CFrame.LookVector})
	return serial
end
ctx.torchPitch=function(degrees)
	intent:FireServer({action="TorchPitch",epoch=ctx.state.epoch,session=ctx.me.session,value=degrees})
end
ctx.now=function()
	local s=ctx.state
	if not s then return 0 end
	if s.paused or s.phase~="Active" then return s.now end
	return s.now+math.clamp(os.clock()-stamp,0,.45)
end
local packageRoot=script.Parent
-- Both LocalScripts require the same client module. Read the actual veil
-- after presentation has stepped, including a cut made by the death lens.
task.spawn(function()
	local module=packageRoot:WaitForChild("ModelReach",10)
	if module then
		local reach=require(module)
		reach.context=ctx
		script.Destroying:Connect(function()
			if reach.context==ctx then reach.context=nil end
		end)
	end
end)
ctx.keys=require(link.FieldKeys).new()
-- The parts the shift is drawn with. One that breaks is said so once and loses
-- that frame of its own. It never takes the frame from the parts after it, which
-- are the ones that lift the black, speak, and open the hands.
local core={}
local function guard(id,part)
	core[id]={id=id,part=part}
	return part
end
local function attempt(id,method,...)
	local item=core[id]
	local work=item and item.part and item.part[method]
	if not work then return end
	local fine,why=pcall(work,item.part,...)
	if fine or item.told then return end
	item.told=true
	warn("[BLACKOUT] "..id.." / "..method.." / "..tostring(why))
end
local view=guard("WorldView",require(link.WorldView).new(ctx))
ctx.practice=guard("PracticeView",require(link.PracticeView).new(ctx))
guard("LeverThrow",require(link.LeverThrow).new(ctx))
guard("RackMotion",require(link.RackMotion).new(ctx))
guard("ReturnVane",require(link.ReturnVane).new(ctx))
guard("ColdStoreView",require(link.ColdStoreView).new(ctx))
guard("Workwear",require(link.Workwear).new(ctx))
ctx.grip=guard("GripView",require(link.GripView).new(ctx))
guard("HunterView",require(link.HunterView).new(ctx))
ctx.hud=guard("HUD",require(link.HUD).new(ctx))
ctx.input=guard("Controls",require(link.Controls).new(ctx))
if link.rims then
	local rims=require(link.rims)
	guard("Clatter",require(link.Clatter).new(ctx,rims,function(pos,kind,e,push)
		attempt("WorldView","clatter",kind,push)
		attempt("HUD","cue","Clatter",pos,kind)
		attempt("Audio","cue","Clatter",pos,kind,e)
	end))
end
-- Presentation that can fail without taking the shift with it. Each part may
-- offer early(dt), step(dt), cue(...) and destroy(). Three faults retire it.
-- The order matters twice. HaulView locks the view before Eye breathes on it, and
-- the pages have to be there before the title card looks for them.
local extras={}
local function call(item,method,...)
	local work=item.part and item.part[method]
	if not work then return end
	local fine,why=pcall(work,item.part,...)
	if fine then return end
	item.faults+=1
	if item.faults==1 then warn("[BLACKOUT] "..item.id.." / "..tostring(why)) end
	if item.faults<3 then return end
	local part=item.part
	item.part,ctx[item.key]=nil,nil
	if part.destroy then pcall(part.destroy,part) end
	-- Nobody is left to end the ride down, and the screen stays empty until it is.
	if item.id=="Title" then ctx.intro=false end
end
local function each(method,...)
	for _,item in extras do call(item,method,...) end
end
if ctx.rules.Ears then
	task.spawn(function()
		local module=packageRoot:WaitForChild("Microphone",10)
		if module then
			table.insert(extras,{id="Microphone",key="microphone",part=require(module).new(ctx),faults=0})
		end
	end)
end
-- There is no title before it has been made, or has turned out not to be there. Nobody waits
-- for ever for that either.
local titled=not link.rims
if link.rims then
	task.delay(BLACK,function() titled=true end)
	task.spawn(function()
		local deadline=os.clock()+10
		for _,id in {"Veil","HaulView","Eye","NoteView","Title","BreathLine","GoalLine","Dread","Voice","Omens","Traces","HideView","BoardView","NightView","MirrorView","CrewTags","ReturnView","WorkGauge"} do
			if id=="Dread" then titled=true end
			local module=packageRoot:WaitForChild(id,math.max(.05,deadline-os.clock()))
			if not module then continue end
			local fine,part=pcall(function() return require(module).new(ctx) end)
			if not fine then warn("[BLACKOUT] "..id.." / "..tostring(part)) continue end
			local key=id:sub(1,1):lower()..id:sub(2)
			ctx[key]=part
			table.insert(extras,{id=id,key=key,part=part,faults=0})
		end
	end)
end
local primary,pendingState
-- Whoever has heard of a crew for this long and is not in it is waiting for a place, and that can
-- take minutes. He has the car to look at meanwhile. Anybody else is in long before.
local ASIDE=8
local function aside()
	if ctx.me then return end
	if message then message:Destroy() message=nil end
	uncover()
end
local function receive(packet)
	local s=ctx.state or pendingState
	if s and packet.serial<=s.serial then return end
	if packet.full then
		s={}
		ctx.stale=false
	elseif not s or packet.epoch~=s.epoch or packet.serial~=s.serial+1 or ctx.stale then
		if s and not ctx.stale then
			ctx.stale=true
			-- Do this on the missing packet. A full reply can arrive before
			-- the next render and must never resume an old touch or throw.
			attempt("Controls","interrupt")
			intent:FireServer("Sync")
		end
		return
	end
	-- Their own feet are ahead of the server in their row. It goes back first.
	if ctx.plain then ctx.plain() end
	if not packet.full then s.hunter=primary end
	ctx.rules.merge(s,packet)
	primary=s.hunter
	local slot=player:GetAttribute("CrewSlot")
	local me=s.crew[tostring(slot)]
	-- The slot attribute can arrive after the first full packet.
	if not me then
		if not ctx.state then
			if not pendingState then task.delay(ASIDE,aside) end
			pendingState=s
		end
		return
	end
	pendingState=nil
	-- Preserve both independent attacks on the wire, then use the
	-- local operator's own warning, brace and camera in preference.
	if s.hunter2 and (s.hunter2.target==slot or not primary or primary.mode=="Dormant") then
		s.hunter=s.hunter2
	end
	if epoch~=s.epoch or generation~=me.session then
		epoch,generation=s.epoch,me.session
		serial=0
		ctx.chaseUntil=nil
	end
	ctx.state,ctx.me,stamp=s,me,os.clock()
	gui:SetAttribute("Phase",s.phase)
	gui:SetAttribute("Epoch",s.epoch)
end
local conn=link.state.OnClientEvent:Connect(receive)
local cues=link.cue.OnClientEvent:Connect(function(kind,pos,detail,e,impactAt,push)
	if not ctx.state or e<ctx.state.epoch then return end
	each("cue",kind,pos,detail,e)
	if kind=="Spotted" then
		ctx.chaseUntil=ctx.now()+1.8
		return
	end
	if kind=="Clatter" then
		attempt("Clatter","receive",pos,detail,e,impactAt,push)
		return
	end
	attempt("HUD","cue",kind,pos,detail)
	attempt("Audio","cue",kind,pos,detail,e)
end)
intent:FireServer("Sync")
task.spawn(function()
	local package=packageRoot:WaitForChild("Audio",12)
	if package then
		ctx.audio=guard("Audio",require(package).new(ctx))
		local score=packageRoot:WaitForChild("ChaseScore",10)
		if score then ctx.score=guard("ChaseScore",require(score).new(ctx,ctx.audio.mix)) end
	end
end)
-- Input, then the world, then whoever is in it, then what is said about it.
local ORDER={"Controls","Clatter","WorldView","PracticeView","LeverThrow","RackMotion","ReturnVane","ColdStoreView",
	"HunterView","Workwear","GripView","HUD","Audio","ChaseScore"}
local drawn=0
Run:BindToRenderStep("BlackoutView",Enum.RenderPriority.Camera.Value+5,function(dt)
	if not ctx.me then
		each("step",dt)
		return
	end
	each("early",dt)
	for _,id in ORDER do attempt(id,"step",dt) end
	each("step",dt)
	if drawn<2 and titled then
		-- The first of these may still be the page being opened.
		drawn+=1
		if drawn==2 then
			if message then message:Destroy() message=nil end
			uncover()
		end
	end
end)
-- How fast their own feet go is settled before the physics, and after whatever the server has
-- written over it since the last picture.
local legs=Run.PreSimulation and Run.PreSimulation:Connect(function(dt)
	if ctx.me then attempt("Controls","legs",dt) end
end)
script.Destroying:Connect(function()
	Run:UnbindFromRenderStep("BlackoutView")
	if legs then legs:Disconnect() end
	uncover()
	conn:Disconnect()
	cues:Disconnect()
	motionPref:Disconnect()
	each("destroy")
	for _,id in {"Controls","HUD","HunterView","GripView","Workwear","ColdStoreView","ReturnVane","RackMotion","LeverThrow",
		"PracticeView","WorldView","Audio"} do attempt(id,"destroy") end
	gui:Destroy()
end)
