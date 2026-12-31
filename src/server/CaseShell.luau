--!strict
-- Exterior only. A change of treatment never changes the pickup, markings
-- or collision root. Prepare the welds off-tree before replacing the proxy.
local Shell={}
local required: {[string]: {[string]: boolean}}={
	TransitCase={Alloy=true,Drawbolts=true,Grip=true,Guards=true,Rails=true,
		Seat=true,Spruce=true,Swage=true,Ticket=true,Witness=true},
	KnifeLink={Porcelain=true,Palm=true,Shoes=true,Nickel=true,Gasket=true,Seal=true},
	CourierCan={Enamel=true,Collar=true,Tread=true,Handle=true,Clasp=true,Witness=true,Lid=true},
}
local families: {[string]: string}={Case="TransitCase",Triangle="KnifeLink",Square="KnifeLink",Stripes="CourierCan",Dots="CourierCan",Bars="CourierCan"}
local markings: {[string]: string}={Stripes="Stripe",Dots="Stud",Bars="Bar"}
local keep: {[string]: boolean}={Key=true,Price=true,Label=true,Inset=true,Stripe=true,Stud=true,Bar=true}

function Shell.valid(pattern: Model, family: string?): boolean
	local contract=required[family or "TransitCase"]
	if not contract then return false end
	local names: {[string]: boolean}=table.clone(contract)
	for _,v in pattern:GetChildren() do
		if not names[v.Name] or not v:IsA("MeshPart") then return false end
		if v.CFrame.Position.Magnitude>2.5 or #v:GetChildren()>0 then return false end
		names[v.Name]=nil
	end
	return next(names)==nil
end

function Shell.install(item: Model, pattern: Model): boolean
	local root=item.PrimaryPart
	local family=families[item.Name]
	if not family or not root or item:GetAttribute("TransitPanels") or not Shell.valid(pattern,family) then return false end
	local tint: Color3?=nil
	if family=="TransitCase" then
		if not item:FindFirstChild("Price") then return false end
	elseif family=="KnifeLink" then
		local count=0
		for _,p in item:GetChildren() do
			if p:IsA("Part") and p.Name=="Key" and p.Transparency<1 then count+=1 end
		end
		if count~=(if item.Name=="Triangle" then 3 else 4) then return false end
	else
		local band=item:FindFirstChild("Batch")
		if not band or not band:IsA("Part") or not item:FindFirstChild(markings[item.Name]) then return false end
		tint=band.Color
	end
	local old=item:GetChildren()
	local pieces=pattern:Clone()
	local count=0
	for _,v in pieces:GetChildren() do
		local panel=v :: MeshPart
		panel.Anchored=false
		panel.Massless=true
		panel.CanCollide,panel.CanQuery,panel.CanTouch=false,false,false
		panel.CastShadow=panel.Size.Magnitude>.6
		panel:SetAttribute("TransitPanel",family)
		if tint and panel.Name=="Enamel" then panel.Color=tint end
		panel.CFrame=root.CFrame*panel.CFrame
		local link=Instance.new("WeldConstraint")
		link.Part0,link.Part1=root,panel
		link.Parent=panel
		count+=1
	end
	for _,v in pieces:GetChildren() do v.Parent=item end
	pieces:Destroy()
	for _,p in old do
		if p:IsA("Part") and p.Transparency<1 and not keep[p.Name] and p~=root and not p:GetAttribute("Kind") then
			p:Destroy()
		end
	end
	item:SetAttribute("TransitPanels",count)
	return true
end

return Shell
