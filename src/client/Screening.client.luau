-- The two glass plates remain physical in Edit and on clients that may make
-- no pictures or have no room left. Only the local film sleeves are exchanged.
local Run=game:GetService("RunService")
local Canvases=require(script.Parent.Canvases)
Canvases.arrived()
local world=workspace:WaitForChild("Blackout")
if not world:GetAttribute("Detailed") then return end
local scenery=world:WaitForChild("Scenery")
local room=scenery:WaitForChild("L07"):WaitForChild("DressingRoom")
local box=room:WaitForChild("Illuminator")
local light=box:WaitForChild("Ballast"):WaitForChild("SurfaceLight")
local plates={box:WaitForChild("A"):WaitForChild("GroundGlass"),box:WaitForChild("B"):WaitForChild("GroundGlass")}
for _,plate in plates do
	plate:WaitForChild("Negative"):WaitForChild("Sleeve")
end
local stopped=false
local image
local links={}
local function reset()
	box:SetAttribute("ExposureWidth",nil)
	for _,plate in plates do
		if not plate.Parent then continue end
		local film=plate:FindFirstChild("Negative")
		if not film then continue end
		film.ImageContent=Content.none
		if film:FindFirstChild("Sleeve") then film.Sleeve.Visible=true end
	end
	if image then Canvases.drop(image) image=nil end
end
local function stop()
	if stopped then return end
	stopped=true
	for _,link in links do link:Disconnect() end
	reset()
end
local nominal=assert(light:GetAttribute("Live"))
local dormant=Color3.fromRGB(138,149,152)
local exposed=Color3.new(1,1,1)
local idleRim,litRim=Color3.fromRGB(138,148,144),Color3.fromRGB(128,155,154)
local function expose()
	-- Follow actual spill through the relay's .24 s rise and fall, including
	-- the reduced client gain. The glass remains reflective in a cut.
	local power=if light.Enabled then math.clamp(light.Brightness/nominal,0,1) else 0
	local u=power^(1/3)
	for _,plate in plates do
		plate.LightInfluence=1-.945*u
		plate.Brightness=1+.4*u
		plate.Negative.ImageColor3=dormant:Lerp(exposed,u)
		plate.Parent.Color=idleRim:Lerp(litRim,u)
		plate.Parent.Material=if u>.22 then Enum.Material.Neon else Enum.Material.SmoothPlastic
	end
end
table.insert(links,script.Destroying:Connect(stop))
table.insert(links,box.Destroying:Connect(stop))
table.insert(links,light:GetPropertyChangedSignal("Enabled"):Connect(expose))
table.insert(links,light:GetPropertyChangedSignal("Brightness"):Connect(expose))
expose()
local shared=game:GetService("ReplicatedStorage"):WaitForChild("Blackout")
local makes=shared:FindFirstChild("Makes")
if not (if makes then require(makes).client(shared,120) else Run:IsStudio()) then return end
if not Canvases.able() then return end
local Film=require(script.Parent.Emulsion)
local enc=game:GetService("EncodingService")
local touch=game:GetService("UserInputService").TouchEnabled
local function install()
	local stock=shared:WaitForChild("FilmStock",15)
	if stopped or not stock then return end
	local function read(name)
		local coded=assert(stock:WaitForChild(name,12),"Missing negative").Value
		local bytes=enc:Base64Decode(buffer.fromstring(coded))
		return enc:DecompressBuffer(bytes,Enum.CompressionAlgorithm.Zstd)
	end
	-- Let the entry and local character claim their resources first.
	task.wait(1.5)
	if stopped then return end
	local stamp=os.clock()
	local function pause()
		if os.clock()-stamp>.00075 then
			Run.Heartbeat:Wait()
			stamp=os.clock()
		end
		assert(not stopped,"Viewer removed")
	end
	local a=read("A")
	Run.Heartbeat:Wait()
	if stopped then return end
	local b=read("B")
	pause()
	local w,h=Film.size(touch)
	local pixels=Film.print(a,b,touch,pause)
	pause()
	image=Canvases.paint(pixels,2*w,h,1,pause)
	if not image and not touch then image=Canvases.paint(pixels,2*w,h,2,pause) end
	if not image then return end
	w,h=image.Size.X/2,image.Size.Y
	local content=Content.fromObject(image)
	for i,plate in plates do
		local film=plate.Negative
		film.ImageRectOffset=Vector2.new((i-1)*w,0)
		film.ImageRectSize=Vector2.new(w,h)
		film.ImageContent=content
		film.Sleeve.Visible=false
	end
	box:SetAttribute("ExposureWidth",w)
end
local ok,why=pcall(install)
if not ok and not stopped then
	reset()
	warn("[BLACKOUT] L07 film "..tostring(why))
end
