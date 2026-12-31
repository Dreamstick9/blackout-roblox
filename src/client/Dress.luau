--!nonstrict
-- What a room takes away, tints or dims of its plain parts for the night. The list stands in
-- the look.dress of its own Room_L0x (or in the look of a walk), one row for each path:
--
--	{"Freight fittings/Plate",hide=true}             gone, with its print, decals and shadow
--	{"Interior/Marker",tint=Color3.fromRGB(58,54,42)}  this colour. material= and gloss= go with it
--	{"Bench/Label",dim=.6}                          its colour and all print on it, times .6
--	{"Scenery/BoardL05/Plate",at=Vector3.new(0,4.7,8.1),dim=1}
--
-- A path starts in Scenery/<this place>, or at the world if it begins with Scenery, Gates,
-- Handles or Items. "*" is any name. Every part of that name is meant, unless at= names the
-- centre of one (within near=, .3 stud). A folder or a model means all parts in it, except the
-- names in keep={}. "**/Name" is any part of that name in the place, however deep. Three more
-- ways to say which: says="FEED" has to be printed on it, thin=.03 is the most it may measure one
-- way, bright=true is only what is brighter than Paper.
-- If two rows find one part, the first counts. late=true: it is only built later in the night, so
-- tests/RoomLook does not look for it. tools/models/plain.luau L05 lists the paths.
--
-- What is the same in all rooms and all walks stands below and comes after a place's own rows.
--
-- Print on a part that is tinted or dimmed takes the light of the room and is never brighter
-- than Paper. Nothing solid changes, no lamp goes out, and what a script colours in every frame
-- (keys, pilots, tubes) stays with that script. At the end all of it is given back.
local Dress={}
Dress.__index=Dress
Dress.Paper=Color3.fromRGB(150,146,128)
local roots={Scenery=true,Gates=true,Handles=true,Items=true}

-- $ is the name of the room. The lines at the sills told the ways apart when there was light.
-- Now each is the brightest thing on its floor. The dark rectangles were shadows once.
local steel,teal,zinc=Color3.fromRGB(58,54,42),Color3.fromRGB(42,50,44),Color3.fromRGB(62,61,54)
Dress.Rooms={
	{"Band",hide=true},
	{"Return",hide=true},
	{"Interior/Gate trim",hide=true},
	{"Interior/Porcelain",thin=.03,hide=true},
	{"Interior/Marker",tint=steel},
	-- The bare edge between a floor and its sills.
	{"Slab",tint=Color3.fromRGB(46,45,40)},
	{"Interior/Upstand",tint=Color3.fromRGB(46,45,40)},
	{"**/Contact",thin=.03,hide=true},
	-- Ducts, brackets and pipes under the ceiling, and the door frames: zinc nobody has cleaned.
	{"Interior/Air",tint=zinc},
	{"Interior/Fin",tint=zinc},
	{"Interior/Lip",tint=zinc},
	{"Interior/Separator",tint=zinc},
	{"Interior/Coping",tint=zinc},
	{"Interior/Coupling",tint=zinc},
	{"Interior/Reveal",tint=zinc},
	{"Interior/Weather seal",tint=zinc},
	{"Interior/Stud",tint=zinc},
	{"Interior/Seal",tint=steel},
	{"Interior/Jet",tint=Color3.fromRGB(84,74,54)},
	{"Interior/Sprinkler",tint=Color3.fromRGB(58,34,27)},
	-- The board. Its keys, its readout and NO POWER are what somebody comes for, and stay.
	{"Scenery/Board$/Plate",says="/   FEED",hide=true},
	{"Scenery/Board$/Plate",says="POWER   /",tint=Color3.fromRGB(118,88,40)},
	{"Scenery/Board$/Plate",says="ONE ROOM",tint=Color3.fromRGB(104,98,80)},
	{"Scenery/Board$/Casing/Housing",tint=teal},
	{"Scenery/Board$/Casing/Wing",tint=teal},
	{"Scenery/Board$/Casing/Crown",tint=steel},
	{"Scenery/Board$/Casing/Post",tint=steel},
	-- Whatever card nobody has named.
	{"**/Plate",bright=true,dim=1},
}
Dress.Walks={{"**/Plate",bright=true,dim=1},{"Gates/$/Sweep",hide=true}}
local function rowsOf(id,set)
	local shared=if set.walk then Dress.Walks elseif id:match("^L%d%d$") then Dress.Rooms else nil
	if not shared then return set.dress end
	local rows=table.clone(set.dress or {})
	table.move(shared,1,#shared,#rows+1,rows)
	return rows
end

-- Children are listed once in a pass, by name. Many rows share a folder.
local function below(index,parent,name,deep)
	if name=="*" then return if deep then parent:GetDescendants() else parent:GetChildren() end
	local key=if deep then "**" else parent
	local names=index[key]
	if deep and names and names["**"]~=parent then names=nil end
	if not names then
		names={}
		index[key]=names
		if deep then names["**"]=parent end
		for _,child in if deep then parent:GetDescendants() else parent:GetChildren() do
			local id=child.Name
			names[id]=names[id] or {}
			table.insert(names[id],child)
		end
	end
	return names[name] or {}
end

local function split(id,row)
	local path=string.split((string.gsub(row.path or row[1],"%$",id)),"/")
	if not roots[path[1]] then
		table.insert(path,1,id)
		table.insert(path,1,"Scenery")
	end
	return path
end

local function says(part,words)
	for _,text in part:GetDescendants() do
		if text:IsA("TextLabel") and string.find(text.Text,words,1,true) then return true end
	end
	return false
end

-- The parts one row means, in a world as it stands now. tests/RoomLook asks the same.
function Dress.find(world,id,row,index)
	index=index or {}
	local found={world}
	local deep=false
	for _,name in split(id,row) do
		if name=="**" then deep=true continue end
		local after={}
		for _,parent in found do
			for _,child in below(index,parent,name,deep) do table.insert(after,child) end
		end
		found,deep=after,false
	end
	local parts={}
	local function add(part)
		if not part:IsA("BasePart") then return end
		if row.at and (part.CFrame.Position-row.at).Magnitude>(row.near or .3) then return end
		if row.keep and table.find(row.keep,part.Name) then return end
		local size,color=part.Size,part.Color
		if row.thin and math.min(size.X,size.Y,size.Z)>row.thin then return end
		if row.bright and color.R<=Dress.Paper.R and color.G<=Dress.Paper.G and color.B<=Dress.Paper.B then return end
		if row.says and not says(part,row.says) then return end
		table.insert(parts,part)
	end
	for _,object in found do
		if object:IsA("BasePart") then add(object)
		else
			for _,part in object:GetDescendants() do add(part) end
		end
	end
	return parts
end

function Dress.new(ctx,sets)
	local self=setmetatable({ctx=ctx,lists={},order={},names={},due={},rows={},seen={},dressed={},clock=0,on=false},Dress)
	for id,set in sets do
		local rows=rowsOf(id,set)
		if not rows or not next(rows) then continue end
		self.lists[id]=rows
		table.insert(self.order,id)
		-- What has to arrive, or arrive in it, for this place to be looked at again, and where.
		for _,row in rows do
			local path=split(id,row)
			local last=if path[#path]=="*" then path[#path-1] else path[#path]
			self.names[last]=self.names[last] or {}
			self.names[last][id]=self.names[last][id] or {}
			self.names[last][id][path[1].."/"..(path[2] or "*")]=true
		end
	end
	table.sort(self.order)
	if self.order[1] and game:GetService("RunService"):IsRunning() then
		self.added=ctx.world.DescendantAdded:Connect(function(object) self:arrived(object) end)
	end
	return self
end

-- A part, its print or a new line in the print can come late, or come again.
function Dress:arrived(object)
	if not self.on then return end
	local world=self.ctx.world
	local node,second,first=object,nil,nil
	while node and node~=world do
		first,second=node,first
		node=node.Parent
	end
	if not node or not first then return end
	local at=first.Name.."/"
	local folder=at..(if second then second.Name else "*")
	node=object
	while node~=world do
		for id,folders in self.names[node.Name] or {} do
			if folders[folder] or folders[at.."*"] then self.due[id]=self.due[id] or self.clock+.4 end
		end
		node=node.Parent
	end
end

local function write(self,object,key,value)
	local old=object[key]
	if old==value then return end
	object[key]=value
	-- The engine rounds a colour. Compare with what it kept.
	table.insert(self.rows,{object,key,old,object[key]})
end

local function times(color,k,most)
	local r,g,b=color.R*k,color.G*k,color.B*k
	local over=if most then math.max(r/most.R,g/most.G,b/most.B,1) else 1
	return Color3.new(math.min(1,r/over),math.min(1,g/over),math.min(1,b/over))
end

local inks={TextLabel="TextColor3",TextButton="TextColor3",TextBox="TextColor3",ImageLabel="ImageColor3",ImageButton="ImageColor3"}
local function letter(self,row,face)
	local function new(object)
		if self.seen[object] then return false end
		self.seen[object]=true
		return true
	end
	if face:IsA("Decal") then
		if not new(face) then return end
		if row.hide then write(self,face,"Transparency",1)
		else write(self,face,"Color3",times(face.Color3,row.dim or 1,Dress.Paper)) end
	elseif face:IsA("SurfaceGui") or face:IsA("BillboardGui") then
		if new(face) then
			if row.hide then write(self,face,"Enabled",false) else write(self,face,"LightInfluence",1) end
		end
		if row.hide then return end
		for _,mark in face:GetDescendants() do
			if not (mark:IsA("GuiObject") or mark:IsA("UIStroke")) or not new(mark) then continue end
			local keys=if mark:IsA("UIStroke") then {"Color"} else {"BackgroundColor3",inks[mark.ClassName]}
			for _,key in keys do write(self,mark,key,times(mark[key],row.dim or 1,Dress.Paper)) end
		end
	end
end

local function put(self,row,part)
	-- Another row had this part first, and has its print too.
	local owner=self.dressed[part]
	if owner and owner~=row then return end
	if not owner then
		self.dressed[part]=row
		if row.hide then
			write(self,part,"Transparency",1)
			write(self,part,"CastShadow",false)
		else
			if row.material then
				write(self,part,"MaterialVariant","")
				write(self,part,"Material",row.material)
			end
			if row.gloss then write(self,part,"Reflectance",row.gloss) end
			if row.tint or row.dim then
				write(self,part,"Color",times(row.tint or part.Color,row.dim or 1,if row.tint then nil else Dress.Paper))
			end
		end
		-- ModelSkins leaves a dressed part its colour and its missing shadow.
		part:SetAttribute("Dressed",if row.hide then "hide" else "paint")
	end
	for _,face in part:GetChildren() do letter(self,row,face) end
end

function Dress:look(id)
	local index={}
	for _,row in self.lists[id] do
		for _,part in Dress.find(self.ctx.world,id,row,index) do put(self,row,part) end
		-- What it has dimmed is not bright any more, and may still be waiting for its print.
		if not row.bright then continue end
		for part,owner in self.dressed do
			if owner==row and part.Parent then put(self,row,part) end
		end
	end
end

-- Another script may have written since. Then what it wrote stays.
local function giveBack(self)
	for i=#self.rows,1,-1 do
		local object,key,old,mine=table.unpack(self.rows[i])
		if object.Parent and object[key]==mine then object[key]=old end
	end
	for part in self.dressed do
		if part.Parent then part:SetAttribute("Dressed",nil) end
	end
	for _,name in {"rows","seen","dressed","due"} do table.clear(self[name]) end
end

-- One place in a frame, the one that somebody stands in first.
function Dress:step(on,dt)
	self.clock+=dt
	if on~=self.on then
		self.on=on
		if not on then giveBack(self) return end
		for _,id in self.order do self.due[id]=self.clock end
	end
	if not on or not next(self.due) then return end
	local room=self.ctx.me and self.ctx.me.room
	local first
	for _,id in self.order do
		local at=self.due[id]
		if at and at<=self.clock and (not first or id==room) then first=id end
	end
	if not first then return end
	self.due[first]=nil
	self:look(first)
end

function Dress:destroy()
	if self.added then self.added:Disconnect() end
	if self.on then giveBack(self) end
	self.on=false
end

return Dress
