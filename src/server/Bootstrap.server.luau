-- Server-side ownership of the test session. Tests can require Session with an
-- isolated context. No debug intents or test permissions on the client channel.
local Players=game:GetService("Players")
local Physics=game:GetService("PhysicsService")
local Replicated=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
-- No authored server dependency is needed to hold a crew or publish a
-- diagnostic. ReplicatedStorage itself also outlives a missing map.
local STATUS="BlackoutStartup"
Replicated:SetAttribute(STATUS,"Preparing")
local preparing=true
local held,guards={},{}
local function hold(player)
	if not preparing or (guards and guards[player]) then return end
	local function park(character)
		if not preparing then return end
		local function lock(root)
			if preparing and player.Character==character and not root.Anchored then
				root.Anchored=true
				if held then held[root]=player end
			end
		end
		local root=character:FindFirstChild("HumanoidRootPart")
		if root then lock(root) return end
		-- The character can precede its root. A failed server must still
		-- hold a late part without blocking startup or a regular respawn.
		local watcher
		watcher=character.ChildAdded:Connect(function(part)
			if part.Name~="HumanoidRootPart" then return end
			watcher:Disconnect()
			lock(part)
		end)
		if guards then guards[character]=watcher end
	end
	local guard=player.CharacterAdded:Connect(park)
	if guards then guards[player]=guard end
	if player.Character then park(player.Character) end
end
-- As in Hides, or the first steps out of it belong to the server.
local function release(root,player)
	root.Anchored=false
	pcall(function() root:SetNetworkOwner(player) end)
end
local arrivals=Players.PlayerAdded:Connect(hold)
for _,player in Players:GetPlayers() do hold(player) end

local shared=Replicated:FindFirstChild("Blackout")
local world=workspace:FindFirstChild("Blackout")
local function channel(name)
	local remote=Instance.new("RemoteEvent")
	remote.Name=name
	return remote
end
local input,state,cue=channel("Intent"),channel("State"),channel("Cue")
local function signal(player,kind,pos,detail,epoch,push)
	if player then cue:FireClient(player,kind,pos,detail,epoch)
	elseif kind=="Clatter" then cue:FireAllClients(kind,pos,detail,epoch,workspace:GetServerTimeNow(),push)
	else cue:FireAllClients(kind,pos,detail,epoch) end
end
-- A new booking gets a night of its own. A saved entry keeps the one it was
-- launched with, and a rehearsal repeats. Set Seed on the map to replay one.
local function vary(session)
	local folder=script.Parent
	local rehearsal=session.rig or not world:GetAttribute("Detailed")
		or typeof(folder)=="Instance" and folder:GetAttribute("Rehearsal")
	if rehearsal or session.epoch~=0 or session.phase~="Lobby" or session.checkpoint.cell.entry then return end
	local chosen=world:GetAttribute("Seed")
	session.seed=if type(chosen)=="number" then math.floor(math.abs(chosen))%2^31 else os.time()%2^31
end
local function prepare()
	if not shared then error("Check ReplicatedStorage.Blackout",0) end
	if not world then error("Check Workspace.Blackout",0) end
	for _,id in {"Contracts","CargoArc","RailPath","HaulPath","RimSweep"} do
		if id=="RimSweep" and not world:GetAttribute("Detailed") then continue end
		local source=shared:FindFirstChild(id)
		if not source or not source:IsA("ModuleScript") then error("Check Blackout."..id,0) end
	end
	local Session=require(script.Parent.Session)
	local StateStream=require(script.Parent.StateStream)
	-- The optional practice tin is a visual copy only. It never has a pickup
	-- handle, a quantity, or an entry in this shift's cargo ledger.
	local bay=world.Scenery:FindFirstChild("Practice")
	if bay then
		local cargo=require(script.Parent.CargoModels)
		local tin=cargo.build("Tin1",cargo.catalog.Tin1,CFrame.identity)
		for _,piece in tin:GetChildren() do
			piece.Anchored=true
			local weld=piece:FindFirstChildOfClass("WeldConstraint")
			if weld then weld:Destroy() end
		end
		tin.Name="PracticeTin"
		tin.Parent=shared
	end
	local session=Session.new(world,signal,if bay then require(script.Parent.Practice) else nil)
	require(script.Parent.ContentCheck)(session)
	vary(session)
	local stream=StateStream.new(session,state)
	-- A smaller build may do without this one.
	local folder=script.Parent
	local source=if typeof(folder)=="Instance" then folder:FindFirstChild("NightKeep") else folder.NightKeep
	local keep=if source then require(source).new(session) else nil
	-- Check the namespace after module loads, immediately before publishing.
	local channels={"Intent","State","Cue"}
	if session.rules.Ears then
		session.ears=require(script.Parent.Ears)
		table.insert(channels,"MicLevel")
	end
	for _,id in channels do
		if shared:FindFirstChild(id) then error("Check Blackout."..id.." (already present)",0) end
	end
	return session,stream,keep
end
local ok,session,stream,keep=pcall(prepare)
if not ok then
	-- No live command listener, attempt, seat, or checkpoint. Keep a late
	-- arrival in preparation too, even when the whole map is absent.
	warn("[BLACKOUT] Preparation failed",session)
	local reason=tostring(session):gsub("^.-:%d+: ",""):sub(1,100)
	if world then world:SetAttribute("ServerReady",false) end
	held,guards=nil,nil
	Replicated:SetAttribute(STATUS,reason)
	return
end
state.Parent,cue.Parent=shared,shared
input.Parent=shared
local group="BlackoutCrew"
if not Physics:IsCollisionGroupRegistered(group) then Physics:RegisterCollisionGroup(group) end
Physics:CollisionGroupSetCollidable(group,group,false)
-- Somebody who has to wait for a hook. Until there is one he stands in the lift where nobody
-- can see him or walk into him, and he cannot walk about either. Returns what undoes it.
local function aside(player)
	local cons,seen={},{}
	local root
	local function fade(part)
		if part:IsA("Humanoid") then part.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None end
		if not (part:IsA("BasePart") or part:IsA("Decal")) or seen[part] then return end
		seen[part]=part.Transparency
		part.Transparency=1
		if part:IsA("Decal") then return end
		part.CollisionGroup=group
		if part.Name=="HumanoidRootPart" then root=part part.Anchored=true end
	end
	local function take(character)
		if cons.parts then cons.parts:Disconnect() end
		table.clear(seen)
		root=nil
		cons.parts=character.DescendantAdded:Connect(fade)
		for _,part in character:GetDescendants() do fade(part) end
	end
	cons.body=player.CharacterAdded:Connect(take)
	if player.Character then take(player.Character) end
	return function()
		for _,connection in cons do connection:Disconnect() end
		for part,was in seen do part.Transparency=was end
		if root and root.Parent then release(root,player) end
	end
end
-- How often he is asked for again. No hook is kept for longer than Session.Kept.
local ASK=2
local seats={}
if session.ears then
	local levels=channel("MicLevel")
	levels.OnServerEvent:Connect(function(player,...)
		session.ears.receive(session,seats[player],player,...)
	end)
	levels.Parent=shared
end
local connections={}
local function add(player)
	if connections[player] then return end
	local cons={}
	connections[player]=cons
	local function bind(sig,cb) table.insert(cons,sig:Connect(cb)) end
	local function waiting()
		return connections[player]==cons and not seats[player] and player.Parent and player.Presence==Enum.PlayerPresence.Connected
	end
	local asking=false
	local function ready()
		if asking or not waiting() then return end
		if keep then
			-- They may have left a night behind in another building.
			keep:open(player,waiting)
			-- They may have gone while the booking was being handed over.
			if not waiting() then keep:leave() return end
		end
		local p=session:admit(player)
		if not p and session:vacant() then
			-- One is being kept for somebody who has gone. They come back or it is his.
			asking=true
			local back=aside(player)
			local since=session.real
			repeat
				task.wait(ASK)
				if not waiting() then break end
				p=session:admit(player)
				-- Somebody else may have gone just as the first one came back.
				for _,q in session.crew do
					if not q.connected then since=math.max(since,q.leftAt or 0) end
				end
			until p or not session:vacant() or session.real>=since+session.Kept+ASK*2
			back()
			asking=false
			if not p and not waiting() then return end
		end
		if not p then
			player:Kick("This crew is full. The lift takes four.")
			return
		end
		seats[player]=p
		if session.ears then session.ears.bindChat(session,p,player,bind) end
		if keep then keep:back() end
		player:SetAttribute("CrewSlot",p.slot)
		-- One pending character and one collision listener per seat.
		-- Named connections share the player's normal teardown.
		local outfit,pending
		local function stop()
			if cons.parts then cons.parts:Disconnect() cons.parts=nil end
			pending=nil
		end
		local function clear()
			if cons.clothing then cons.clothing:Disconnect() cons.clothing=nil end
			outfit=nil
		end
		local function current(character)
			return player.Character==character and player.Parent and connections[player]==cons
				and p.player==player and seats[player]==p and character~=outfit
		end
		local function attach(character)
			if pending~=character or not current(character) then return end
			local root=character:FindFirstChild("HumanoidRootPart")
			local hum=character:FindFirstChild("Humanoid")
			if not root or not hum then return end
			stop()
			local function fit(part)
				if part:IsA("BasePart") then part.CollisionGroup=group end
			end
			clear()
			outfit=character
			cons.clothing=character.DescendantAdded:Connect(fit)
			for _,part in character:GetDescendants() do fit(part) end
			session:attach(p,root,hum)
			stream.fullAt=0
		end
		local function spawn(character)
			if not current(character) then return end
			stop()
			pending=character
			attach(character)
			if pending~=character then return end
			-- Characters can precede either part. Never block other seats or
			-- abandon this one solely because a part took too long.
			cons.parts=character.ChildAdded:Connect(function(part)
				if part.Name=="HumanoidRootPart" or part.Name=="Humanoid" then attach(character) end
			end)
		end
		bind(player.CharacterAdded,spawn)
		bind(player.CharacterRemoving,function(character)
			if pending==character then stop() end
			if character~=outfit then return end
			if p.player==player and p.connected then session:detach(p,false) end
			clear()
		end)
		if player.Character then task.spawn(spawn,player.Character) end
	end
	bind(player:GetPropertyChangedSignal("Presence"),ready)
	ready()
end
Players.PlayerRemoving:Connect(function(player)
	local p=seats[player]
	if p and p.player==player then session:detach(p,true) end
	seats[player]=nil
	for _,connection in connections[player] or {} do connection:Disconnect() end
	connections[player]=nil
	if keep then keep:leave() end
end)
if keep then game:BindToClose(function() keep:leave(true) end) end
Players.PlayerAdded:Connect(add)
preparing=false
arrivals:Disconnect()
for _,guard in guards do guard:Disconnect() end
for root,player in held do release(root,player) end
held,guards=nil,nil
for _,player in Players:GetPlayers() do task.spawn(add,player) end
input.OnServerEvent:Connect(function(player,intent)
	local p=seats[player]
	if not p or p.player~=player then return end
	if type(intent)=="table" and intent.action=="TorchPitch" then
		local tilt=intent.value
		if session.phase~="Active" or intent.session~=p.session or intent.epoch~=session.epoch
			or not p.root or p.life~="Up" or session.real<(p.nextPitch or 0)
			or type(tilt)~="number" or not (tilt>=-90 and tilt<=90) then return end
		p.nextPitch=session.real+.1
		local head=p.root.Parent and p.root.Parent:FindFirstChild("Head")
		if head then head:SetAttribute("TorchPitch",math.round(tilt)) end
		return
	end
	if intent=="Sync" then
		if session.real>=(p.nextSync or 0) then
			p.nextSync=session.real+2
			stream.fullAt=0
			session.dirty=true
		end
		return
	end
	session:enqueue(p,intent)
end)
Run.Heartbeat:Connect(function(dt)
	session:step(dt)
	stream:step()
end)
world:SetAttribute("ServerReady",true)
Replicated:SetAttribute(STATUS,"Ready")
print("[BLACKOUT] "..(if session.rig then "Three-room rehearsal" else "Meridian / S01").." ready")
