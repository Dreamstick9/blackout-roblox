-- The plain parts a fixture is drawn with until it has a model. The server puts the model in as
-- soon as it has made it, and over a line there is nothing of that to be seen for a while yet. So
-- the plain parts stay for as long as it takes to come, and are put away here and not there.
local Standins={}
Standins.__index=Standins
-- How many times one that would not come is asked for again, and after how many seconds. After
-- that it is as it always was: the model is shown, whatever there is of it.
local TRIES,AGAIN=3,10
local function fetch(parts)
	local failed=false
	local fine=pcall(function()
		game:GetService("ContentProvider"):PreloadAsync(parts,function(_,status)
			if status~=Enum.AssetFetchStatus.Success then failed=true end
		end)
	end)
	return fine and not failed
end

function Standins.new(world,preload)
	local self=setmetatable({scenery=world:WaitForChild("Scenery"),fetch=preload or fetch,rows={},designs={},done={},connections={}},Standins)
	-- What they look like, before anybody has touched them.
	for _,anchor in self.scenery:GetDescendants() do
		local source=anchor:GetAttribute("Hardware")
		local link=source and anchor:FindFirstChild("Proxy")
		local proxy=link and link.Value
		if not proxy then continue end
		local row={at=anchor.CFrame.Position,proxy=proxy,parts={}}
		local function take(part)
			if part:IsA("BasePart") and part.Transparency<1 then
				table.insert(row.parts,{part=part,clear=part.Transparency,cast=part.CastShadow})
			end
		end
		take(proxy)
		for _,part in proxy:GetDescendants() do take(part) end
		self.rows[source]=self.rows[source] or {}
		table.insert(self.rows[source],row)
	end
	return self
end

local function show(row,on)
	for _,old in row.parts do
		local part=old.part
		-- Dress may have taken it away for the night.
		if not part.Parent or part:GetAttribute("Dressed")=="hide" then continue end
		local clear,cast=if on then old.clear else 1,on and old.cast
		if part.Transparency~=clear then part.Transparency=clear end
		if part.CastShadow~=cast then part.CastShadow=cast end
	end
end

-- All that share a design share its files, so one of them is fetched for all.
local function await(self,source,model)
	local design={rows={}}
	self.designs[source]=design
	task.spawn(function()
		local parts={}
		-- It can be here before its pieces are.
		for _=1,20 do
			task.wait(.1)
			for _,part in model:GetChildren() do if part:IsA("MeshPart") then table.insert(parts,part) end end
			if parts[1] or self.gone then break end
		end
		for turn=1,TRIES do
			if self.fetch(parts) or self.gone or turn==TRIES then break end
			task.wait(AGAIN)
		end
		design.here=true
		if self.gone then return end
		for _,row in design.rows do show(row,false) end
	end)
	-- The word that they are gone may come behind the model.
	task.spawn(function()
		while not design.here and not self.gone do
			for _,row in design.rows do show(row,true) end
			task.wait(.1)
		end
	end)
	return design
end

-- A model has come in. Its name is the design and a number.
function Standins:arrived(model)
	if self.done[model] or not model:IsA("Model") then return end
	local source=model.Name:match("^(%a+)_%d+$")
	local rows=source and self.rows[source]
	if not rows then return end
	self.done[model]=true
	local at=model:GetPivot().Position
	for _,row in rows do
		-- A wheel hangs its model on the plain dial, and may be turning already.
		if model.Parent~=row.proxy and (row.at-at).Magnitude>.05 then continue end
		local design=self.designs[source] or await(self,source,model)
		show(row,not design.here)
		if not design.here then table.insert(design.rows,row) end
		return
	end
end

function Standins:watch()
	local function listen(folder)
		table.insert(self.connections,folder.ChildAdded:Connect(function(model) self:arrived(model) end))
		for _,model in folder:GetChildren() do self:arrived(model) end
	end
	for source,rows in self.rows do
		if source=="Handwheel" then for _,row in rows do listen(row.proxy) end end
	end
	local folder=self.scenery:FindFirstChild("Hardware")
	if folder then listen(folder) return end
	local link
	link=self.scenery.ChildAdded:Connect(function(child)
		if child.Name~="Hardware" then return end
		link:Disconnect()
		listen(child)
	end)
	table.insert(self.connections,link)
end

function Standins:destroy()
	self.gone=true
	for _,link in self.connections do link:Disconnect() end
	for _,design in self.designs do
		if not design.here then for _,row in design.rows do show(row,false) end end
	end
end
return Standins
