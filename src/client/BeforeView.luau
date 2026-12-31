--!nonstrict
-- The rota is a slip laid over yesterday's names. Only the live roster
-- supplies names. The saved places are positions of dropped kit.
local Before={}
Before.__index=Before
local V,C,A,RGB=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local amber=RGB(244,183,95)

local function piece(folder,name,cf,size,color)
	local p=Instance.new("Part")
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	p.Size,p.CFrame,p.Name,p.Color=size,cf,name,color
	p.Material=Enum.Material.Metal
	p.Parent=folder
	return p
end

local function helmet(folder,place)
	local at=C(place-V(0,2.64,0))*A(.18,.6,-.28)
	local crown=piece(folder,"Enamel",at,V(1.12,.8,1.18),RGB(125,103,61))
	local dome=Instance.new("SpecialMesh")
	dome.MeshType,dome.Parent=Enum.MeshType.Sphere,crown
	local rim=piece(folder,"Rim",at*C(0,-.2,-.11),V(.085,1.51,1.27),RGB(84,69,39))
	rim.CFrame*=A(0,0,math.pi*.5)
	rim.Shape=Enum.PartType.Cylinder
	local bulb=piece(folder,"Lens",at*C(0,.06,-.57),V(.28,.28,.14),amber)
	bulb.Material=Enum.Material.Neon
	local light=Instance.new("PointLight")
	light.Range,light.Color,light.Brightness,light.Shadows=3,amber,.17,false
	light.Parent=bulb
end

local function dress(folder,base,crew,places)
	for i=1,7 do
		local at=base*C(2.7*math.sin(i*4),.099,2.1*i)*A(0,i,0)
		local wet=piece(folder,"Water",at,V(5,.012,3.2),RGB(45,50,48))
		local mesh=Instance.new("SpecialMesh")
		mesh.MeshType,mesh.Parent=Enum.MeshType.Sphere,wet
		wet.Transparency,wet.Reflectance=.36,.22
	end
	local wall=base*C(9.73,6.25,3.75)*A(0,math.pi*.5,0)
	local slip=piece(folder,"Day",wall*C(-.98,-.33,-.036),V(1.39,1.25,.012),RGB(175,157,122))
	slip.Material=Enum.Material.Cardboard
	local gui=Instance.new("SurfaceGui")
	gui.CanvasSize,gui.LightInfluence,gui.MaxDistance=Vector2.new(320,280),1,24
	gui.Face,gui.Parent=Enum.NormalId.Front,slip
	for key,p in crew do
		if not p.connected then continue end
		local name=Instance.new("TextLabel")
		name.BackgroundTransparency,name.Font,name.TextScaled=1,Enum.Font.SpecialElite,true
		name.TextColor3,name.Text=RGB(49,42,34),p.name
		name.Size,name.Position=UDim2.fromScale(.9,.18),UDim2.fromScale(.02,(p.slot-1)*.25)
		name.Parent=gui
		if places[key] then helmet(folder,places[key]) end
	end
end

function Before.new(ctx) return setmetatable({ctx=ctx},Before) end

function Before:destroy()
	if self.folder then self.folder:Destroy() end
	self.folder,self.roster=nil,nil
end

function Before:step()
	local c=self.ctx
	local s=c.state
	local night=s and s.night
	local before=night and night.before
	if not before then
		if not s or s.phase=="Lobby" then self.said=nil end
		if self.folder then self:destroy() end
		return
	end
	if not self.said and night.act==1 and c.voice and c.voice.say then
		-- Alias the take so that its end doesn't queue the finale's count.
		self.said=c.voice:say("Before",{takes={"climb_down"},force=true})
	end
	local sill=c.world.Markers:FindFirstChild("CarSill")
	if not sill then return end
	local roster=tostring(s.epoch)
	for i=1,4 do
		local p=s.crew[tostring(i)]
		roster..="/"..(if p and p.connected then tostring(p.userId) else "")
	end
	if roster==self.roster then return end
	self:destroy()
	self.folder=Instance.new("Folder")
	self.folder.Name="Before"
	dress(self.folder,sill.CFrame*C(0,-5,0),s.crew,before.places)
	self.folder.Parent,self.roster=workspace,roster
end
return Before
