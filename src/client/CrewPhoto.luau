--!nonstrict
-- The day shift, on the wall of the lift: five of them against a window, behind glass that
-- nobody has cleaned since. No faces. The one in the middle does not fit the picture.
--
-- There was to be a photograph here, and Roblox would not have it. This is drawn out of
-- frames, and nothing of it is ever sent anywhere. It hangs over the paper that Room_L09 has
-- put there, on the same nail: PicturePlaces says where. Whoever is not in the bay has none.
-- NightView runs this: new(ctx), step and destroy.
local Photo={}
Photo.__index=Photo
local V,C,A,RGB=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local M=Enum.Material
local pi=math.pi

local ID="blackout_paper_crew"
local WOOD,BLACK,DIRT,PAPER=RGB(38,28,20),RGB(9,10,9),RGB(64,55,38),RGB(150,139,108)
local DENSE,NEAR,GONE=180,46,58
-- How much of the height is the mount with the date on it.
local MOUNT=.17
-- Across, the top of the head, and how wide in the shoulders. The tall one is behind the rest.
local CREW={
	{.50,.035,.215,long=true},
	{.125,.41,.175},{.875,.33,.18},{.315,.35,.185},{.685,.40,.17},
}
-- What is on the glass: across, down, how wide, how high, how much can be seen through it.
local SPOTS={
	{.05,.88,.62,.34,.52},{.96,.95,.55,.30,.45},{.02,.10,.34,.40,.68},{.98,.06,.42,.28,.62},{.50,1.02,.90,.22,.55},
	{.24,.18,.13,.10,.80},{.41,.62,.17,.12,.84},{.77,.24,.12,.16,.78},{.62,.78,.20,.14,.80},{.13,.55,.11,.17,.82},{.58,.12,.30,.07,.86},
}

local function part(parent,name,size,cf,color,material)
	local p=Instance.new("Part")
	p.Name,p.Size,p.CFrame,p.Color,p.Material=name,size,cf,color,material or M.Wood
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	p.TopSurface,p.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
	p.Parent=parent
	return p
end
local function sheet(p,w,h,z)
	local gui=Instance.new("SurfaceGui")
	gui.Name,gui.Face,gui.LightInfluence,gui.MaxDistance="Print",Enum.NormalId.Front,1,30
	gui.CanvasSize,gui.ClipsDescendants=Vector2.new(w*DENSE,h*DENSE),true
	gui.ZOffset=z or 0
	gui.Parent=p
	return gui
end
-- round is nil for something with corners, and 1 for something with none.
local function patch(parent,x,y,w,h,color,clear,round,turn)
	local f=Instance.new("Frame")
	f.AnchorPoint,f.Position,f.Size=Vector2.new(.5,.5),UDim2.fromScale(x,y),UDim2.fromScale(w,h)
	f.BackgroundColor3,f.BackgroundTransparency,f.BorderSizePixel,f.Rotation=color,clear or 0,0,turn or 0
	if round then
		local corner=Instance.new("UICorner")
		corner.CornerRadius=UDim.new(.5*round,0)
		corner.Parent=f
	end
	f.Parent=parent
	return f
end
-- Somebody with the light behind them. Everything under the shoulders goes on down out of
-- the picture. tall is how much higher than it is wide a thing has to be to look round.
local function figure(parent,row,tall)
	local x,y,w=row[1],row[2],row[3]
	local head=w*.44
	patch(parent,x,y+head*tall*.62,head,head*tall*1.22,BLACK,0,1)
	patch(parent,x,y+head*tall*1.3,head*.52,head*tall*.8,BLACK)
	local top=y+head*tall*1.42
	patch(parent,x,top+.12,w,.24,BLACK,0,.7)
	patch(parent,x,(top+.1+1.1)*.5,w*.94,1.1-top-.1,BLACK)
	if row.long then
		-- They have to be somewhere, and they hang down past everybody.
		for _,side in {-1,1} do
			patch(parent,x+side*w*.56,top+.31,w*.16,.52,BLACK,0,1,side*-3)
			for finger=-1,1 do patch(parent,x+side*(w*.6+finger*.011),top+.61,.0085,.16,BLACK,0,1,side*-4+finger*5) end
		end
	else
		-- A hat, on everybody who was given one.
		patch(parent,x,y+head*tall*.34,head*1.3,.022,BLACK)
	end
end

local function build(self,at,w,h)
	local folder=Instance.new("Folder")
	folder.Name="CrewPhoto"
	local tall=h*(1-MOUNT)
	-- All of the paper that is behind it is behind this.
	part(folder,"Backing",V(w+.1,h+.1,.05),at*C(0,0,-.045),WOOD)
	local mount=part(folder,"Mount",V(w,h,.01),at*C(0,0,-.075),PAPER,M.Cardboard)
	local words=sheet(mount,w,h)
	local label=Instance.new("TextLabel")
	label.BackgroundTransparency,label.Size,label.Position=1,UDim2.fromScale(.72,MOUNT*.62),UDim2.fromScale(.14,1-MOUNT*.84)
	label.TextColor3,label.TextScaled,label.Font=RGB(48,43,35),true,Enum.Font.Code
	label.Text,label.Parent="LAST DAY BEFORE CHRISTMAS",words
	local print=part(folder,"Photograph",V(w*.94,tall*.94,.01),at*C(0,h*.5-tall*.5-.01,-.085),RGB(58,56,45),M.SmoothPlastic)
	local gui=sheet(print,w*.94,tall*.94)
	-- A works window with the afternoon in it, and what is left of that after all these years.
	local pane=patch(gui,.5,.4,1.02,.9,RGB(148,140,108))
	local fade=Instance.new("UIGradient")
	fade.Rotation=90
	fade.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,RGB(178,172,150)),ColorSequenceKeypoint.new(.6,RGB(150,142,116)),ColorSequenceKeypoint.new(1,RGB(58,54,42))})
	fade.Parent=pane
	for i=1,6 do patch(gui,i/7,.4,.009,.9,RGB(52,49,39),.15) end
	for _,y in {.2,.46,.72} do patch(gui,.5,y,1.02,.013,RGB(52,49,39),.15) end
	for _,row in CREW do figure(gui,row,w/tall) end
	-- And the floor of the picture, where it has got damp.
	patch(gui,.5,.98,1.1,.16,RGB(20,19,15),.12)
	local glass=part(folder,"Glass",V(w,h,.012),at*C(0,0,-.115),RGB(118,116,96),M.Glass)
	glass.Transparency,glass.Reflectance=.82,.04
	local dirt=sheet(glass,w,h,1)
	for i,row in SPOTS do
		-- Two of each. The middle of it is always thicker.
		patch(dirt,row[1],row[2],row[3],row[4],DIRT,row[5],1,i*37%50-25)
		patch(dirt,row[1],row[2],row[3]*.6,row[4]*.58,DIRT,math.min(.92,row[5]+.1),1,i*61%70-35)
	end
	for i=0,5 do
		local long=.16+.09*((i*5)%4)
		patch(dirt,.09+i*.163,.02+long*.5,.007+.003*(i%2),long,DIRT,.62,1)
	end
	for _,side in {-1,1} do
		part(folder,"Frame",V(w+.2,.1,.12),at*C(0,side*(h*.5+.05),-.09),WOOD)
		part(folder,"Frame",V(.1,h,.12),at*C(side*(w*.5+.05),0,-.09),WOOD)
	end
	self.folder=folder
end

function Photo.new(ctx) return setmetatable({ctx=ctx},Photo) end

local function site(self)
	if self.site~=nil then return self.site end
	self.site=false
	local shared=self.ctx.shared
	local module=shared and shared:FindFirstChild("PicturePlaces")
	local fine,places=pcall(function() return module and require(module) end)
	if not fine or not places or not places.L09 then return false end
	for _,row in places.L09 do if row.id==ID and row.gate then self.site=row end end
	return self.site
end

function Photo:step()
	local ctx=self.ctx
	local s,camera=ctx.state,workspace.CurrentCamera
	local night=s and s.night
	local live=night and s.phase=="Active" and not night.climb and not (ctx.climb and ctx.climb.on) and camera
	local sill=live and ctx.world.Markers:FindFirstChild("CarSill")
	local far=if sill then (camera.CFrame.Position-sill.CFrame.Position).Magnitude else math.huge
	if far>GONE then
		if self.folder and self.folder.Parent then self.folder.Parent=nil end
		return
	end
	if self.folder then
		if far<NEAR and not self.folder.Parent then self.folder.Parent=workspace end
		return
	end
	if far>NEAR then return end
	local row=site(self)
	if not row then return end
	-- The same wall as Room_L09 has it: the right hand side of the car, seen from inside.
	build(self,sill.CFrame*C(0,-5,0)*C(9.73,6.25,3.75)*A(0,pi/2,0)*row.gate,row.width,row.height)
	self.folder.Parent=workspace
end

function Photo:destroy()
	if self.folder then self.folder:Destroy() end
	self.folder=nil
end
Photo.Crew=CREW
return Photo
