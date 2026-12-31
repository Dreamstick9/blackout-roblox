--!strict
-- What the desk under the four tubes is for legs and for hands. Nobody sees any of it: the client
-- draws the desk, the cases and the switch, or a sculpture stands there. The places are in the
-- shared CameraEyes.
--
--   Shell.build(world)       Scenery/Cameras, with one solid block for the desk, and the blade of the
--                            knife switch as a thing with a Motion, so that a hand goes round with it
--   Shell.throw(model,page)  lays the blade where it is on that page, ready to go to the other one
-- Lower is toward whoever stands there, down the slope of the desk, and Upper is away from them.
local Eyes=require(game:GetService("ReplicatedStorage").Blackout.CameraEyes)
local Shell={}
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
-- The switch stands on a sloping top. The hinge is this far under the handle's own middle, the
-- grip this far out on the blade, and it goes over by Swing.
Shell.Slope=math.atan2(1.2,2.4)
Shell.Hinge=Eyes.Switch*C(0,-.42,0)*A(-Shell.Slope,0,0)*C(0,.1,0)
Shell.Arm,Shell.Swing=.46,math.rad(116)

local function unseen(name:string,size:Vector3,cf:CFrame,solid:boolean):Part
	local p=Instance.new("Part")
	p.Name=name
	p.Size,p.CFrame,p.Transparency=size,cf,1
	p.Anchored,p.CanTouch,p.CastShadow=true,false,false
	p.CanCollide,p.CanQuery=solid,solid
	return p
end

-- Where the blade stands on a page, as a frame on the hinge with the blade along Y.
function Shell.rest(page:string):CFrame
	return Shell.Hinge*A((if page=="Upper" then .5 else -.5)*Shell.Swing,0,0)
end

function Shell.throw(model:Model,page:string)
	local home=Shell.rest(page)
	model:SetAttribute("Home",home)
	model:SetAttribute("Axis",V(if page=="Upper" then -1 else 1,0,0))
	local blade=model.PrimaryPart
	if blade then blade.CFrame=home end
	model.WorldPivot=home
end

function Shell.build(world:Instance):(Folder,Model)
	local scenery=world:FindFirstChild("Scenery") :: Instance
	local folder=Instance.new("Folder")
	folder.Name="Cameras"
	local size=Eyes.DeskSize
	local desk=unseen("Desk",size,Eyes.Desk*C(0,size.Y/2,0),true)
	desk.Parent=folder
	local model=Instance.new("Model")
	model.Name="CamSwitch"
	-- A peg that points across, as far as a hand is concerned.
	local blade=unseen("Blade",V(.4,.1,.1),C(),false)
	blade.Shape=Enum.PartType.Cylinder
	local hand=Instance.new("Attachment")
	hand.Name,hand.Position="Hand",V(0,Shell.Arm,0)
	hand.Parent=blade
	blade.Parent=model
	model.PrimaryPart=blade
	model:SetAttribute("Motion","Spin")
	model:SetAttribute("Travel",Shell.Swing)
	model:SetAttribute("Handle",Eyes.Switch)
	model.Parent=folder
	Shell.throw(model,"Lower")
	folder.Parent=scenery
	return folder,model
end

return table.freeze(Shell)
