--!nonstrict
-- One tube: the glass, what is on it, and everything that is the matter with it.
--
--   Picture.new(player,plane,wide,ids)   plane is the glass, a part. wide is how wide that is, in
--                      studs, and ids are the cameras that it can show. The gui goes into
--                      PlayerGui with the glass for its Adornee: in the world the frame stays empty
--   :build(deadline)   some more of the pieces, until os.clock() is that far. True when all are there
--   :show(id,at)       that camera from now on. at is when, for the roll between two of them
--   :level(k)          how much of a picture there is, 0 to 1. At nothing the gui is off
--   :spot(on)          the point in the middle of a set that has only just enough to glow
--   :draw(bodies)      a new picture. bodies has husk, size and friends. True if anything moved in it
--   :roll(now,calm,shift,hold)   grain, lines and the slow band, which are no new pictures
--   :wake(at)          a set that has only just come on rolls twice, slower and slower, and holds
--   :die(at)  :burn(id,floor,size)   it stops, falls into a line and a point, and what is left is in the
--                      glass: he, on that floor, looking up. :healthy() takes that away again
--   :holds(point,pad)  whether that is in front of the lens
--   :destroy()
--
-- Every number that says how grey it is stands up here, and nowhere else. BLACKOUT-Development/
-- CameraRoom.md section 12 says what to compare it with in the engine.
local Plates=require(script.Parent.CameraPlates)
local Figure=require(script.Parent.CameraFigure)
local Canvases=require(script.Parent.Canvases)
local Picture={}
Picture.__index=Picture
local V,C,RGB,V2=Vector3.new,CFrame.new,Color3.fromRGB,Vector2.new
local clamp,floor=math.clamp,math.floor
Picture.Wide,Picture.High=320,240
local W,H=Picture.Wide,Picture.High
-- Infrared: a lamp on the lens, flat, with no colour of its own.
Picture.Ambient,Picture.Light,Picture.Tint=115,191,RGB(178,255,209)
Picture.Brightness,Picture.Far=1.6,66
Picture.Swap=.35
Picture.Settle,Picture.Rolls=1.8,2
-- It stops with him in it, and then it falls in.
Picture.Hold,Picture.Fall=.4,.3
Picture.Ghost=.06
local GRAIN,SIDE,FLICKS=.03,128,12
local LINES,ROWS=8,9
local DARK=RGB(4,6,5)
local white=RGB(255,255,255)

-- One sheet of grain for all of them. Without room for one there is none.
local sheet
local function grain()
	if sheet~=nil then return sheet or nil end
	sheet=false
	pcall(function()
		local data=buffer.create(SIDE*SIDE*4)
		local state=7919
		for i=0,SIDE*SIDE-1 do
			state=state*48271%2147483647
			local v=state%256
			-- Lighter and darker than it is, and never by much.
			local bright=v>127
			local a=floor(math.abs(v-127.5)/127.5*GRAIN*2.4*255)
			buffer.writeu32(data,i*4,(if bright then 0xFFFFFF else 0)+16777216*a)
		end
		local images=assert(Canvases.take("Tube",{Grain={SIDE,SIDE}}),"no image memory")
		Canvases.fill(images.Grain,data,SIDE,SIDE)
		sheet={images=images,content=Content.fromObject(images.Grain),users=0}
	end)
	return sheet or nil
end
local function release()
	if not sheet then return end
	sheet.users-=1
	if sheet.users>0 then return end
	local images=sheet.images
	sheet=nil
	pcall(Canvases.give,"Tube",images)
end

local function box(parent,name,color,clear,z)
	local f=Instance.new("Frame")
	f.Name,f.BorderSizePixel,f.BackgroundColor3,f.BackgroundTransparency,f.ZIndex=name,0,color,clear,z
	f.Size=UDim2.fromScale(1,1)
	f.Parent=parent
	return f
end
local function fade(parent,points,angle)
	local g=Instance.new("UIGradient")
	local keys={}
	for i,p in points do keys[i]=NumberSequenceKeypoint.new(p[1],p[2]) end
	g.Transparency,g.Rotation=NumberSequence.new(keys),angle or 0
	g.Parent=parent
	return g
end

local function overlay(self,face)
	-- The lines of the tube. A gradient takes no more than twenty points, so it is nine at a time.
	local points={}
	for i=0,ROWS*2 do points[i+1]={i/(ROWS*2),if i%2==0 then 1 else .82} end
	for i=1,LINES do
		local f=box(face,"Lines",RGB(0,0,0),0,4)
		f.Position,f.Size=UDim2.fromScale(0,(i-1)/LINES),UDim2.fromScale(1,1/LINES)
		fade(f,points,90)
	end
	for _,turn in {0,90} do
		fade(box(face,"Rim",RGB(0,0,0),0,6),{{0,.30},{.09,.74},{.22,1},{.78,1},{.91,.74},{1,.30}},turn)
	end
	local band=box(face,"Band",white,0,5)
	band.Size=UDim2.fromScale(1,.17)
	fade(band,{{0,1},{.35,.955},{.8,.93},{1,1}},90)
	self.band=band
	local noise=grain()
	if noise then
		noise.users+=1
		local label=Instance.new("ImageLabel")
		label.Name,label.BackgroundTransparency,label.BorderSizePixel="Grain",1,0
		label.Size=UDim2.fromOffset(W+SIDE,H+SIDE)
		label.ScaleType,label.TileSize=Enum.ScaleType.Tile,UDim2.fromOffset(SIDE,SIDE)
		label.ImageContent,label.ZIndex=noise.content,3
		label.Parent=face
		self.grain=label
	end
end

function Picture.new(player,plane,wide,ids)
	local gui=Instance.new("SurfaceGui")
	gui.Name="Tube"
	gui.Face,gui.SizingMode,gui.CanvasSize=Enum.NormalId.Front,Enum.SurfaceGuiSizingMode.FixedSize,V2(W,H)
	gui.LightInfluence,gui.Brightness,gui.MaxDistance=0,Picture.Brightness,Picture.Far
	gui.AlwaysOnTop,gui.ResetOnSpawn,gui.ClipsDescendants,gui.Active=false,false,true,false
	gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
	gui.Enabled=false
	local face=box(gui,"Face",DARK,0,1)
	face.ClipsDescendants=true
	local view=Instance.new("ViewportFrame")
	view.Name="Picture"
	view.Size,view.BackgroundColor3,view.BorderSizePixel,view.ZIndex=UDim2.fromScale(1,1),DARK,0,2
	view.AnchorPoint,view.Position=V2(.5,.5),UDim2.fromScale(.5,.5)
	view.Ambient=RGB(Picture.Ambient,Picture.Ambient,Picture.Ambient)
	view.LightColor=RGB(Picture.Light,Picture.Light,Picture.Light)
	view.ImageColor3=Picture.Tint
	local camera=Instance.new("Camera")
	camera.Parent=view
	view.CurrentCamera=camera
	view.Parent=face
	-- What is left when a set has nothing to draw with. It is there before the first of them wakes.
	local spot=box(face,"Spot",RGB(150,255,190),0,7)
	spot.AnchorPoint,spot.Position,spot.Size=V2(.5,.5),UDim2.fromScale(.5,.5),UDim2.fromOffset(4,4)
	spot.Visible=false
	local round=Instance.new("UICorner")
	round.CornerRadius,round.Parent=UDim.new(1,0),spot
	local self=setmetatable({gui=gui,face=face,view=view,camera=camera,point=spot,wide=wide,ids=ids,
		plates={},friends={},shown=0,at=1,row=1,on=false,bright=Picture.Brightness,seed=(plane.CFrame.Position.X*7.3+plane.CFrame.Position.Z*3.1)%5},Picture)
	overlay(self,face)
	self.world=Instance.new("Folder")
	self.world.Name="Bodies"
	self.world.Parent=view
	gui.Adornee=plane
	gui.Parent=player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui",10)
	return self
end

-- Pieces -------------------------------------------------------------------------------------
local turns={}
local function turned(at,i)
	if i==0 then return C(at) end
	local cf=turns[i]
	if not cf then
		local t=Plates.Turns[i]
		-- Written down to three places, and that is not quite square.
		cf=CFrame.fromMatrix(V(),V(t[1],t[2],t[3]),V(t[4],t[5],t[6])):Orthonormalize()
		turns[i]=cf
	end
	return C(at)*cf
end
function Picture:build(deadline)
	while self.at<=#self.ids do
		local id=self.ids[self.at]
		local list=Plates.List[id]
		local folder=self.plates[id]
		if not folder then
			folder=Instance.new("Folder")
			folder.Name=id
			self.plates[id]=folder
		end
		local r,step=list.rows,Plates.Step
		while self.row<=#r do
			local i=self.row
			local p=Figure.part(folder,r[i],V(r[i+6],r[i+7],r[i+8]),r[i+1])
			p.CFrame=turned(V(r[i+3],r[i+4],r[i+5]),r[i+2])
			self.row+=step
			if deadline and os.clock()>=deadline then return false end
		end
		self.at+=1
		self.row=1
		-- In one piece, and never a room that puts itself together.
		if self.id==id and not self.burnt then folder.Parent=self.view self.stale=true end
	end
	if not self.him then
		self.him=Figure.him(self.world)
		if deadline and os.clock()>=deadline then return false end
	end
	while #self.friends<4 do
		table.insert(self.friends,Figure.friend(self.world))
		if deadline and os.clock()>=deadline then return false end
	end
	self.ready=true
	return true
end
-- Things that stand in one of the pictures and are not in its plate.
function Picture:add(id,kind,size,grey,cf,name)
	local p=Figure.part(self.plates[id],kind,size,grey,name)
	p.CFrame=cf
	return p
end

-- What is on it ----------------------------------------------------------------------------------
local function aim(self,id)
	local list=Plates.List[id]
	self.lens=CFrame.lookAt(list.at,list.to)
	self.tall=math.tan(math.rad(list.fov)/2)
	self.camera.CFrame,self.camera.FieldOfView=self.lens,list.fov
	self.view.LightDirection=self.lens.LookVector
end
-- Puts one folder into the frame and takes the other out of it.
local function insert(self,id)
	for other,folder in self.plates do
		local to=if other==id and not self.burnt and table.find(self.ids,id)<self.at then self.view else nil
		if folder.Parent~=to then folder.Parent=to end
	end
	self.id=id
	-- The last occupants belonged to a different lens. Wait for a fresh draw.
	self.drawn=false
	self.stale=true
	aim(self,id)
end
local function whole(self)
	self.view.Position,self.view.Size=UDim2.fromScale(.5,.5),UDim2.fromScale(1,1)
	self.point.Visible,self.pointed=false,false
end
local function clean(self)
	if self.last then self.last:destroy() self.last=nil end
	self.burnt,self.dying=nil,nil
	self.view.ImageTransparency=0
	whole(self)
end

function Picture:show(id,at)
	if self.want==id then return end
	local first=self.want==nil
	self.want=id
	if first or not at or self.shown<=0 or self.burnt or self.dying then
		self.swap=nil
		clean(self)
		insert(self,id)
	else self.swap=at end
end

function Picture:level(k)
	k=clamp(k,0,1)
	self.shown=k
	local on=k>0 or self.spotted==true or self.burnt~=nil or self.dying~=nil
	on=on and self.near==true
	-- What has been set is known here. Asking the gui every frame costs more than telling it.
	if self.on~=on then self.on=on self.gui.Enabled=on end
	if not on then return end
	-- A set that comes up is dim before it is bright, and dull before that.
	local bright=(self.glare or Picture.Brightness)*(if k>0 then .08+.92*k else 1)
	if math.abs(self.bright-bright)>.004 then self.bright=bright self.gui.Brightness=bright end
	local seen=k>0 or self.burnt~=nil or self.dying~=nil
	if self.seen~=seen then self.seen=seen self.view.Visible=seen end
	-- What a set does by itself it does only while there is one.
	local running=k>0
	if self.running~=running then
		self.running=running
		self.band.Visible=running and not self.calm
		if self.grain then self.grain.Visible=running end
	end
	if self.dying then return end
	local spot=self.spotted==true and k<=0
	if self.pointed~=spot then self.pointed=spot self.point.Visible=spot end
end
function Picture:spot(on) self.spotted=on==true end

function Picture:holds(point,pad)
	if not self.lens then return false end
	pad=pad or 0
	local p=self.lens:PointToObjectSpace(point)
	local far=-p.Z
	if far< -pad then return false end
	local y=self.tall
	local x=y*W/H
	-- How far outside the four sides it is, straight across them.
	return (math.abs(p.X)-far*x)/math.sqrt(1+x*x)<=pad and (math.abs(p.Y)-far*y)/math.sqrt(1+y*y)<=pad
end

-- A row of friends has character, lamp, life, crouch and at.
local PAD,TALL,FAR=3.6,7,95
function Picture:draw(bodies)
	if not self.ready or self.burnt or self.dying then return false end
	local changed=self.stale==true
	self.stale=nil
	local husk=bodies.husk
	local at=husk and husk.Hips.Position
	if at and (at-self.lens.Position).Magnitude<FAR and self:holds(at,TALL) then
		changed=self.him:set(husk,bodies.size) or changed
	else changed=self.him:park() or changed end
	for i,friend in self.friends do
		local row=bodies.friends[i]
		if row and (row.at-self.lens.Position).Magnitude<FAR and self:holds(row.at,PAD) then
			changed=friend:set(row.character,row.lamp,row.life,row.crouch) or changed
		else changed=friend:park() or changed end
	end
	return changed
end

-- The end of one ----------------------------------------------------------------------------------
function Picture:die(at)
	if self.burnt then return end
	self.dying=at
	-- It is the old picture that stops, though somebody has just asked for another.
	if self.swap then self.swap=nil insert(self,self.want) whole(self) end
end
function Picture:burn(id,floorAt,size)
	if self.burnt==id then return end
	clean(self)
	self.swap,self.want=nil,id
	self.burnt=id
	insert(self,id)
	self.him:park()
	for _,friend in self.friends do friend:park() end
	self.last=Figure.last(self.view,self.lens.Position,floorAt,size)
	self.view.ImageTransparency=1-Picture.Ghost
end
function Picture:healthy()
	if not self.burnt and not self.dying then return end
	local id=self.want
	clean(self)
	insert(self,id)
end

function Picture:wake(at) self.woke=at end
-- What a set does by itself, on the frame. None of it draws anything new. now is the time here,
-- and shift that of the night, which is what a set wakes by. hold is that another one has changed
-- what it shows in this frame already. Gives whether it has fallen in, and whether it changed.
function Picture:roll(now,calm,shift,hold)
	if self.dying then
		local t=now-self.dying-Picture.Hold
		if t>0 then
			local k=clamp(t/Picture.Fall,0,1)
			-- Flat first, and then the line runs together.
			local high,across=math.max(.008,1-k*2.2),if k<.45 then 1 else math.max(0,1-(k-.45)/.45)
			self.view.Size=UDim2.fromScale(across,high)
			self.point.Visible,self.pointed=k>.8,k>.8
		end
		if t>=Picture.Fall then return true end
		return false
	end
	local changed=false
	if self.swap then
		local t=(now-self.swap)/Picture.Swap
		if t>=.5 and self.id~=self.want then
			if hold then t=.5
			else
				changed=true
				insert(self,self.want)
			end
		end
		if self.id==self.want and (t>=1 or calm and t>=.5) then
			self.swap=nil
			whole(self)
		elseif not calm then
			-- Out at the top, and in from below.
			self.view.Position=UDim2.fromScale(.5,.5+(if t<.5 then -2*t else 2*(1-t)))
		end
	end
	if self.woke and not self.swap then
		local t=(shift-self.woke)/Picture.Settle
		if t>=1 or calm then
			self.woke=nil
			whole(self)
		elseif t>=0 then
			local turns=Picture.Rolls*(1-(1-t)^2)
			self.view.Position=UDim2.fromScale(.5,.5-((turns+.5)%1-.5))
		end
	end
	if calm then
		if self.calm~=true then
			self.calm=true
			self.band.Visible=false
		end
		return false,changed
	elseif self.calm then
		self.calm=nil
		self.band.Visible=self.running==true
	end
	local tick=floor(now*FLICKS)
	if tick~=self.tick and self.on then
		self.tick=tick
		if self.grain then
			local n=(tick*48271+floor(self.seed*1000))%2147483647
			self.grain.Position=UDim2.fromOffset(-(n%SIDE),-(floor(n/SIDE)%SIDE))
		end
		-- Up once in nine to thirteen seconds, every one of them at its own pace.
		local every=9+self.seed*.8
		self.band.Position=UDim2.fromScale(0,1.05-(now%every)/every*1.3)
	end
	return false,changed
end

function Picture:destroy()
	if self.closed then return end
	self.closed=true
	if self.grain then release() end
	self.gui:Destroy()
	for _,folder in self.plates do folder:Destroy() end
	if self.him then self.him:destroy() end
	for _,friend in self.friends do friend:destroy() end
	if self.last then self.last:destroy() end
	table.clear(self.friends)
	table.clear(self.plates)
end
return Picture
