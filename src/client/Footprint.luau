-- Reuse two installed contact masks. Receiving, the tray counter and
-- the wash sink already have a native shade. Leave their feet alone.
local C,V=CFrame.new,Vector3.new
local flat=CFrame.Angles(-math.pi/2,0,0)

return function(scene)
	local root=scene:FindFirstChild("Footings")
	if not root or root:FindFirstChild("Footprint") then return end
	local gasket=root:FindFirstChild("Switchboard")
	if not gasket or not gasket:FindFirstChildOfClass("Decal") then return end
	local group=Instance.new("Folder")
	group.Name="Footprint"
	group.Parent=root
	local function seat(base,stamp,width,depth,weight)
		local piece=stamp:Clone()
		piece.Name=base.Parent.Name
		piece.Size=V(width,depth,.02)
		piece.CFrame=base.CFrame*C(0,.018-base.Size.Y*.5,0)*flat
		local ink=piece:FindFirstChildOfClass("Decal")
		ink.Face=Enum.NormalId.Back
		ink.Transparency=1-weight
		piece.Parent=group
	end
	-- The 1010 by 482 mm gasket occupies a 1344 by 808 mm image.
	-- Stretch only the local carrier. Keep the cabinet face and pull free.
	local function plinth(key,name,weight)
		local unit=scene:FindFirstChild(key)
		local part=unit and unit:FindFirstChild(name)
		if not part then return end
		seat(part,gasket,part.Size.X*1344/1010,part.Size.Z*808/482,weight)
	end
	for _,key in {"DrawerLab","DrawerCanteen","DrawerTools","DrawerMedical"} do
		plinth(key,"Plinth",.84)
	end
	for _,key in {"IndexReturn","IndexClutch"} do plinth(key,"Foot",.9) end
	for _,key in {"L02","L04","L07"} do plinth(key,"Bench",.68) end
	local dot=scene.Wear:FindFirstChild("Contact")
	local infusion=scene.L07.DressingRoom:FindFirstChild("Infusion")
	if infusion and dot and dot:FindFirstChildOfClass("Decal") then
		for _,p in infusion:GetChildren() do
			if p.Name=="Caster" then seat(p,dot,.52,.48,.87) end
		end
	end
	group:SetAttribute("Count",#group:GetChildren())
	return group
end
