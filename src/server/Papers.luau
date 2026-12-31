--!nonstrict
-- Paper that is not in a drawer.
--
-- The sheets that were printed for another shift come down as the night is set up. They
-- are in the saved map, they name fuses and people that this night has never heard of, and
-- two of them hang in the lift, where everybody begins. In the frame that one of those
-- leaves in the lift there is a card instead: the rule of the place, and it is the one the
-- end is made of. Whoever does not read it loses nothing that they need.
--
-- Three pages lie where the later work is. They are taken up with the same tap as the ones
-- in the drawers and nobody has to. Search has them, and writes down who has read what:
--   Desk    act 3, on the counter in Security, where the old report was. Dee's
--   Glass   act 3, taped to the door under the cabinet in Medical. Pike's
--   Gate    act 6, on the floor by the gate of the lift. Marsh's, and he was still himself
-- One of them is put down while nobody is in that room.
--
-- Without Search none of this happens and nothing is said about it.
local Papers={}
Papers.__index=Papers
local V,C,A,RGB=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local OLD={Exchange=true,Relief=true,Stores=true,Pressure=true,Manifest=true,Security=true,Motor=true}
local PLAN="Walk"
-- Only those in the lift can be made out from across it.
local LIFT=30
local CARD,PRINT,MARKER=RGB(214,196,150),RGB(36,34,30),RGB(16,16,19)
Papers.Rule={"NOBODY GOES UP","UNTIL THE FOREMAN","HAS COUNTED.","THE LIFT GOES UP","FOR HIS BAND ONLY."}

-- One of the old ones, and not a sign that happens to have the same name.
local function printed(p)
	if not p:IsA("BasePart") or not (OLD[p.Name] or p.Name==PLAN) then return nil end
	local gui=p:FindFirstChild("Print")
	if not gui or not gui:IsA("SurfaceGui") then return nil end
	for _,ink in gui:GetChildren() do if ink:IsA("TextLabel") and ink.Text=="MERIDIAN" then return gui end end
	return nil
end

local function card(sheet,gui)
	gui:ClearAllChildren()
	sheet.Name,sheet.Color="Card",CARD
	local w,h=gui.CanvasSize.X,gui.CanvasSize.Y
	local function rule(y)
		local f=Instance.new("Frame")
		f.Name="Rule"
		f.BorderSizePixel,f.BackgroundColor3=0,PRINT
		f.Position,f.Size=UDim2.fromOffset(w*.07,h*y),UDim2.fromOffset(w*.86,3)
		f.Parent=gui
	end
	local function line(text,y,tall,font,color)
		local t=Instance.new("TextLabel")
		t.Name="Ink"
		t.BackgroundTransparency,t.BorderSizePixel=1,0
		t.Position,t.Size=UDim2.fromOffset(w*.05,h*y),UDim2.fromOffset(w*.9,h*tall)
		t.Font,t.TextColor3,t.Text=font,color,text
		t.TextSize=math.floor(h*tall*.92)
		t.Parent=gui
		return t
	end
	rule(.045)
	for i=1,3 do line(Papers.Rule[i],.085+(i-1)*.105,.092,Enum.Font.Oswald,PRINT) end
	rule(.44)
	for i=4,5 do line(Papers.Rule[i],.48+(i-4)*.095,.082,Enum.Font.Oswald,PRINT) end
	rule(.7)
	line("Marsh",.76,.13,Enum.Font.PermanentMarker,MARKER).Rotation=-5
end

-- Down with them, and up with the card. Gives where the ones were that lay on something, by
-- name: flat, with whoever reads it at its -Z.
function Papers.hang(world)
	local was={}
	local list={}
	for _,p in world:GetDescendants() do
		local gui=printed(p)
		if gui then table.insert(list,{p,gui}) end
	end
	for _,row in list do
		local p,gui=row[1],row[2]
		if p.Name==PLAN then
			-- It is still the way about the place. Only its last line is out of another game.
			for _,ink in gui:GetChildren() do
				if ink:IsA("TextLabel") and string.match(ink.Text,"^WARD") then ink.Text="A LIT ROOM   keeps it out" end
			end
		elseif p.Name=="Exchange" and gui.MaxDistance>=LIFT then card(p,gui)
		else
			local cf=p.CFrame
			was[p.Name]=CFrame.fromMatrix(cf.Position+cf.LookVector*.012,cf.RightVector,cf.LookVector,cf.UpVector)
			p:Destroy()
		end
	end
	return was
end

local DESK=C(-84.53,3.29,96.88)*A(0,.102,0)
local CABINET=CFrame.lookAt(V(80.6,12.5,90.7),V(80.6,12.5,80))
-- 7 is the same page of Dee's, as it is dealt to a drawer. Nobody finds it twice.
Papers.Lies={
	{key="Desk",act=3,room="L08",note="15",other="7"},
	{key="Glass",act=3,room="L07",note="16",at=CABINET*C(-.95,1.72,-.826)*A(-math.pi/2,0,.05)},
	{key="Gate",act=6,room="L09",note="17",at=CFrame.lookAt(V(-96.8,12.535,10.4),V(-90,12.535,11.8))},
}

function Papers.new(ctx)
	local self=setmetatable({ctx=ctx,act=0,left={},nextAt=0},Papers)
	self.was=Papers.hang(ctx.world)
	return self
end

function Papers:stage(act)
	self.act=act
	-- Search puts back what it has been told of and nobody has read. It has to hear it again.
	self.left={}
	self.nextAt=0
end

local function empty(ctx,room)
	for _,p in ctx.crew do if p.connected and p.room==room then return false end end
	return true
end
-- A drawer can be open for a long time before anybody reads the page.
local function dealt(search,number)
	for _,note in search.plan and search.plan.notes or {} do if string.match(note,"^%d+")==number then return true end end
	for _,note in search.order or {} do if string.match(note,"^%d+")==number then return true end end
	return false
end

function Papers:tick()
	local ctx=self.ctx
	local search=ctx.night.search
	if not search or not search.leave or ctx.now<self.nextAt then return end
	self.nextAt=ctx.now+.5
	for _,row in Papers.Lies do
		if self.left[row.key] or self.act<row.act then continue end
		-- It is there from the start of a try. Otherwise they never see it come.
		if ctx.now>2 and not empty(ctx,row.room) then continue end
		self.left[row.key]=true
		if row.other then
			if dealt(search,row.other) then continue end
			local left=search.plan and search.plan.left
			if left then left[row.other]=true end
		end
		search:leave(row.key,row.note,row.at or self.was.Security or DESK,row.room)
	end
end

return Papers
