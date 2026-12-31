-- Painted enamel on the roller and the tenth-floor post. All coordinates
-- are in the same 3:2 artwork space, even on the larger Halt plate.
local Signs={}
local RGB=Color3.fromRGB
local ivory,black,red=RGB(239,229,206),RGB(25,24,23),RGB(147,24,20)
local oxide,iron=RGB(152,76,29),RGB(67,39,24)

local function paint(gui,name,x,y,w,h,color,radius)
	local patch=Instance.new("Frame")
	patch.Name=name
	patch.BorderSizePixel=0
	patch.Position=UDim2.fromOffset(x,y)
	patch.Size=UDim2.fromOffset(w,h)
	patch.BackgroundColor3=color
	if radius then
		local edge=Instance.new("UICorner")
		edge.CornerRadius=UDim.new(0,radius)
		edge.Parent=patch
	end
	patch.Parent=gui
	return patch
end

local function line(gui,text,x,y,w,h,color)
	local label=Instance.new("TextLabel")
	label.BackgroundTransparency=1
	label.Position=UDim2.fromOffset(x,y)
	label.Size=UDim2.fromOffset(w,h)
	label.Font=Enum.Font.GothamBlack
	label.TextScaled=true
	label.TextColor3=color
	label.TextTransparency=0
	label.Text=text
	label.ZIndex=2
	label.Parent=gui
end

local function age(gui,inset)
	-- Chips along the lip and streaks under the upper fixings. Stable across remounts.
	for i=1,24 do
		local x=12+(i*71)%378
		local y=if i%2==0 then i%9 else 269+i%6
		local chip=paint(gui,"Rust",x,y,4+i%13,3+i%5,oxide)
		chip.Rotation=i%17-8
		chip.BackgroundTransparency=.16+i%4*.13
	end
	for _,x in {inset,420-inset} do
		paint(gui,"Stain",x-3,inset,5,51,oxide).BackgroundTransparency=.72
		for _,y in {inset,280-inset} do
			paint(gui,"Rust",x-14,y-14,28,28,oxide,14).BackgroundTransparency=.33
			paint(gui,"Screw",x-9,y-9,18,18,iron,9)
			paint(gui,"Slot",x-7,y-1,14,2,black).Rotation=-37
		end
	end
end

local function enamel(part,border,inset)
	local gui=Instance.new("SurfaceGui")
	gui.Face=Enum.NormalId.Front
	gui.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize=Vector2.new(420,280)
	gui.LightInfluence=1
	gui.AlwaysOnTop=false
	gui.Active=false
	paint(gui,"Rim",0,0,420,280,border,16)
	paint(gui,"Enamel",10,10,400,260,ivory,10)
	age(gui,inset)
	gui.Parent=part
	return gui
end

function Signs.blackout_paper_plate(part)
	local gui=enamel(part,black,26)
	line(gui,"GOODS LIFT",44,28,332,76,black)
	line(gui,"MAX 4 PERSONS",20,105,380,57,black)
	line(gui,"1974",102,163,216,44,black)
	line(gui,"WARD & SONS",43,209,334,45,black)
end

function Signs.blackout_paper_quarantine(part)
	local gui=enamel(part,red,18)
	line(gui,"QUARANTINE",17,24,386,81,red)
	paint(gui,"Band",25,114,370,74,red)
	line(gui,"NO ENTRY",32,116,356,70,ivory)
	line(gui,"LEVEL 10",37,193,346,68,red)
end

return Signs
