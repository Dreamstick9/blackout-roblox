--!strict
-- Meridian portable equipment. Local +Y is height, -Z faces the operator.
-- An anchored, noncolliding origin drives each welded model in one transform.
local Models = {}
local V, C, R = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local steel = Color3.fromRGB(152, 161, 162)
local nickel = Color3.fromRGB(204, 207, 200)
local rubber = Color3.fromRGB(33, 37, 39)
local blued = Color3.fromRGB(57, 73, 80)
local enamel = Color3.fromRGB(211, 211, 190)
local brass = Color3.fromRGB(190, 137, 64)
local ink = Color3.fromRGB(27, 36, 40)
local oxy = Color3.fromRGB(166, 73, 41)
local canColor: {[string]: Color3} = {Stripes = oxy, Dots = Color3.fromRGB(51, 113, 133), Bars = Color3.fromRGB(179, 140, 63)}

type Def = {label: string, size: Vector3, grip: Vector3, family: string, hold: number, tool: string?, quiet: boolean?}
local function item(name: string, size: Vector3, grip: Vector3, kind: string, hold: number): Def
	return {label = name, size = size, grip = grip, family = kind, hold = hold}
end

local fuse, can = V(0.94, 1, 0.56), V(1.55, 2.1, 1.55)
local tin = item("Tin", V(0.6, 0.77, 0.6), V(0, 0.4, 0), "Prop", 0.25)
local block = item("Rubber stop", V(0.80,0.47,0.54), V(0,0.28,0), "Prop", 0.25)
block.quiet = true
Models.props = {Tin=tin, Block=block,
	Glass = item("Chemical glass", V(0.78, 1.04, 0.78), V(0, 0.55, 0), "Glass", 0.4),
	Clock = item("Clock", V(0.62, 0.8, 0.46), V(0, 0.42, 0), "Prop", 0.25)}
Models.catalog = {
	Triangle = item("Triangle fuse", fuse, V(0, 0.55, -0.18), "Fuse", 0.25),
	Square = item("Square fuse", fuse, V(0, 0.55, -0.18), "Fuse", 0.25),
	Stripes = item("Stripes", can, V(0, 1.1, -0.4), "Can", 0.4),
	Dots = item("Dots", can, V(0, 1.1, -0.4), "Can", 0.4),
	Bars = item("Bars", can, V(0, 1.1, -0.4), "Can", 0.4),
	Case = item("Case", V(2.36, 1.65, 0.70), V(0, 1.31, -0.12), "Case", 1),
	Tin1 = tin, Tin2 = tin, Tin3 = tin, Tin4 = tin,
	Block1 = block, Block2 = block, Block3 = block,
	Bowl = item("Steel basin", V(1.1, 0.42, 1.1), V(0, 0.32, 0), "Prop", 0.25),
}
Models.decoy = item("Decoy", V(0.65, 0.45, 0.65), V(0, 0.25, 0), "Decoy", 0)

local function tool(id: string, label: string, size: Vector3): Def
	local def = item(label,size,V(0,size.Y*0.6,-size.Z*0.21),"Tool",0.25)
	def.tool = id
	return def
end

Models.gear = {
	Wedge = tool("Wedge","Door wedge",V(.94,.45,.59)),
	Decoy = tool("Decoy","Noise decoy",Models.decoy.size),
	Battery = tool("Battery","Emergency cell",V(.84,.8,.56)),
	Detector = tool("Detector","Motion detector",V(.76,.94,.44)),
	Adrenaline = tool("Adrenaline","Adrenaline",V(.38,.88,.38)),
}

local function inert(part: BasePart)
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
end

local function weld(origin: BasePart, part: BasePart)
	local link = Instance.new("WeldConstraint")
	link.Part0 = origin
	link.Part1 = part
	link.Parent = part
end

-- MeshShelf supplies one Studio-only template. A failed or absent template
-- leaves the native tin available, including in rehearsals without a shelf.
local tinPattern: Model? = nil
function Models.setTinPattern(pattern: Model?): boolean
	if pattern then
		if not pattern.Archivable then return false end
		local names: {[string]: boolean} = {Tinplate=true, Oxide=true, Ivory=true, KeySteel=true}
		for _,p in pattern:GetChildren() do
			if not names[p.Name] or not p:IsA("MeshPart") or not p.Archivable or #p:GetChildren()>0 then return false end
			local center,half = p.CFrame.Position,p.Size*.5
			if p.CFrame.Rotation~=CFrame.identity or p.Transparency>0
				or math.abs(center.X)+half.X>.301 or math.abs(center.Z)+half.Z>.301
				or center.Y-half.Y<-.001 or center.Y+half.Y>.771 then return false end
			if p.Name=="Tinplate" and ((p.Size-tin.size).Magnitude>.003 or math.abs(center.Y-half.Y)>.001) then return false end
			if p.Name=="KeySteel" and (center.Z<=0 or center.Y<.70) then return false end
			names[p.Name]=nil
		end
		if next(names) then return false end
	end
	tinPattern=pattern
	return true
end

local function dressTin(model: Model, root: BasePart, old: {BasePart}?): boolean
	local pattern=tinPattern
	if not pattern then return false end
	local copy=pattern:Clone()
	if not copy then return false end
	local panels=copy:GetChildren()
	if #panels~=4 then copy:Destroy() return false end
	local practice=model.Name=="PracticeTin"
	for _,v in panels do
		local p=v :: MeshPart
		inert(p)
		p.Anchored=practice
		p.CastShadow=p.Size.Magnitude>.6
		p:SetAttribute("TransitPanel","StoresTin")
		p.CFrame=root.CFrame*p.CFrame
		if not practice then weld(root,p) end
	end
	for _,p in panels do p.Parent=model end
	copy:Destroy()
	if old then
		for _,p in old do p:Destroy() end
	end
	model:SetAttribute("TransitPanels",#panels)
	return true
end

-- A tin can already be loose, moving, on the Medical slide or on loan
-- when the preview finishes. Retain its origin, generation and any grip.
function Models.refitTin(model: Model): boolean
	local root=model.PrimaryPart
	local size,grip=model:GetAttribute("Footprint"),model:GetAttribute("GripOffset")
	if not root or model:GetAttribute("TransitPanels") or typeof(size)~="Vector3" or typeof(grip)~="Vector3"
		or (size-tin.size).Magnitude>.0001 or (grip-tin.grip).Magnitude>.0001 then return false end
	local old: {BasePart}={}
	for _,name in {"Tin","Foot","Label","Band","Lid","Tab"} do
		local p=model:FindFirstChild(name)
		if not p or not p:IsA("Part") or p==root or p:GetAttribute("Kind") then return false end
		table.insert(old,p)
	end
	return dressTin(model,root,old)
end

function Models.grip(model: Model, def: Def, room: string, generation: number, alarm: boolean): Part
	local root: BasePart = assert(model.PrimaryPart)
	local part = Instance.new("Part")
	inert(part)
	part.Name = model.Name
	part.Size = V(0.42, 0.42, 0.42)
	part.Transparency = 1
	part.CFrame = root.CFrame * C(def.grip)
	part:SetAttribute("Kind", "Pickup")
	if def.tool then part:SetAttribute("Tool", def.tool) end
	part:SetAttribute("Key", model.Name)
	local title=if def.family=="Prop" or def.family=="Glass" then string.lower(def.label) else def.label
	part:SetAttribute("Label", if alarm then "Take case · opens all gates" else "Take "..title)
	part:SetAttribute("Hold", if def.family == "Case" and not alarm then 0.4 else def.hold)
	part:SetAttribute("Room", room)
	part:SetAttribute("Generation", generation)
	weld(root, part)
	part.Parent = model
	return part
end

local function tag(plate: Part, caption: string)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Stamp"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(288, 90)
	gui.MaxDistance = 32
	gui.LightInfluence = 0.9
	gui.Parent = plate
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.RobotoMono
	label.TextSize = 72
	label.TextColor3 = ink
	label.Text = caption
	label.Parent = gui
end

-- The surface in the glass, in eighths. Nothing else in the model moves.
local BRIM = 0.8
function Models.fill(model: Model, eighths: number)
	model:SetAttribute("Level", eighths)
	local pool, root = model:FindFirstChild("Reagent"), model.PrimaryPart
	if not pool or not pool:IsA("BasePart") or not root then return end
	local height = math.max(0.02, BRIM*eighths/8)
	pool.Transparency = if eighths > 0 then 0.18 else 1
	pool.Size = V(height, 0.55, 0.55)
	pool.CFrame = root.CFrame * C(0, 0.09 + height/2, 0) * R(0, 0, math.pi/2)
end

function Models.build(id: string, def: Def, pose: CFrame): Model
	local model = Instance.new("Model")
	model.Name = id
	model:SetAttribute("Footprint", def.size)
	model:SetAttribute("GripOffset", def.grip)
	local root = Instance.new("Part")
	root.Name = "Origin"
	inert(root)
	root.Anchored = true
	root.Transparency = 1
	root.Size = V(0.08, 0.08, 0.08)
	root.CFrame = pose
	root.Parent = model
	model.PrimaryPart = root
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	if def==tin and dressTin(model,root,nil) then return model end

	local function part(name: string, size: Vector3, at: CFrame, color: Color3, material: Enum.Material?, cylinder: boolean?): Part
		local p = Instance.new("Part")
		inert(p)
		p.Name = name
		p.Size = size
		p.Color = color
		p.Material = material or M.Metal
		p.CFrame = pose * at
		if cylinder then p.Shape = Enum.PartType.Cylinder end
		p.CastShadow = size.Magnitude > 0.6
		weld(root, p)
		p.Parent = model
		return p
	end
	local function ring(name: string, y: number, h: number, d: number, color: Color3, material: Enum.Material?): Part
		return part(name, V(h, d, d), C(0, y, 0) * R(0, 0, math.pi/2), color, material, true)
	end

	if def.family == "Can" then
		local color = canColor[id]
		ring("Heel", 0.08, 0.16, 1.55, rubber, M.Rubber)
		ring("Liner", 0.92, 1.58, 1.37, enamel, M.SmoothPlastic)
		ring("Ferrule", 0.22, 0.14, 1.46, steel)
		ring("Seal", 1.61, 0.11, 1.46, rubber, M.Rubber)
		ring("Clamp", 1.70, 0.105, 1.55, steel)
		ring("Lid", 1.775, 0.055, 1.40, nickel)
		ring("Fill port", 1.83, 0.09, 0.42, blued)
		ring("Plug", 1.895, 0.09, 0.35, brass)
		for _, side in {-1, 1} do
			local face = R(0, if side == 1 then 0 else math.pi, 0)
			part("Label", V(0.94, 0.92, 0.20), face*C(0,0.92,-0.596), ink)
			part("Inset", V(0.86, 0.84, 0.03), face*C(0,0.92,-0.708), enamel)
			for i = -1, 1 do
				local at = face * C(0, 0.92, -0.741)
				if id == "Dots" then
					part("Stud", V(0.035,0.20,0.20), at*C(0,i*0.246,0)*R(0,math.pi/2,0), ink, nil, true)
				elseif id == "Bars" then
					part("Bar", V(0.68,0.13,0.035), at*C(0,i*0.24,0), ink)
				else
					part("Stripe", V(0.104,0.645,0.035), at*C(i*0.225,0,0)*R(0,0,-0.39), ink)
				end
			end
			local x = side * 0.48
			for _, z in {-0.29, 0.29} do
				part("Lug", V(0.105,0.25,0.11), C(x,1.905,z), steel)
			end
			part("Grip", V(0.15,0.15,0.70), C(x,2.025,0), rubber, M.Rubber)
		end
		ring("Batch", 1.465, 0.115, 1.39, color)
		ring("Batch", 0.35, 0.098, 1.39, color)
	elseif def.family == "Fuse" then
		for _, x in {-0.24, 0.24} do
			part("Contact", V(0.16,0.37,0.18), C(x,0.185,0), brass)
		end
		part("Ceramic", V(0.84,0.58,0.43), C(0,0.60,0), enamel, M.SmoothPlastic)
		part("Grip", V(0.94,0.16,0.56), C(0,0.92,0), blued)
		local n = if id == "Triangle" then 3 else 4
		for i = 1, n do
			local a = math.pi * 2 * i / n
			local frame = C(0,0.58,-0.247) * R(0,0,a)
			part("Key", V(if n == 3 then 0.44 else 0.37,0.075,0.065), frame*C(0,if n == 3 then -0.12 else -0.15,0), ink)
		end
	elseif def.family == "Case" then
		part("Shell", V(2.28,1.22,0.61), C(0,0.65,0), blued)
		part("Crush gasket", V(2.34,1.26,0.11), C(0,0.65,0), rubber, M.Rubber)
		for _, side in {-1, 1} do
			for _, y in {0.085, 1.215} do
				part("Guard", V(0.26,0.17,0.7), C(1.05*side,y,0), steel)
			end
			part("Drawbolt", V(0.2,0.27,0.22), C(0.75*side,1.20,-0.225), brass)
			part("Clasp", V(0.12,0.19,0.08), C(0.75*side,1.19,-0.3), rubber)
			part("Grip mount", V(0.1,0.34,0.13), C(0.39*side,1.415,0), steel)
			part("Rib", V(0.054,0.79,0.665), C(0.62*side,0.62,0), ink)
		end
		part("Grip", V(0.91,0.14,0.15), C(0,1.58,0), rubber, M.Rubber)
		local plate = part("Price", V(0.98,0.34,0.045), C(0,0.66,-0.324), enamel)
		tag(plate, "400")
	elseif def.tool == "Wedge" then
		part("Sole",V(.94,.08,.59),C(0,.04,0),rubber,M.Rubber)
		for i=0,4 do
			local height = .06+i*.065
			part("Tooth",V(.185,height,.55),C(-.37+i*.185,.08+height*.5,0),brass)
		end
		part("Ramp",V(.978,.046,.56),C(0,.287,0)*R(0,0,.315),oxy)
		part("Pin",V(.59,.115,.115),C(.3,.179,0)*R(0,math.pi/2,0),steel,nil,true)
	elseif def.tool == "Adrenaline" then
		ring("Heel",.074,.148,.38,blued)
		ring("Ampoule",.41,.542,.306,enamel,M.SmoothPlastic)
		ring("Collar",.693,.1,.362,steel)
		ring("Seal",.81,.14,.29,oxy)
		part("Index",V(.063,.39,.028),C(0,.429,-.151),oxy)
	elseif def.tool == "Battery" then
		part("Heel",V(.84,.102,.56),C(0,.051,0),rubber,M.Rubber)
		part("Cell",V(.814,.49,.53),C(0,.34,0),oxy,M.SmoothPlastic)
		part("Cover",V(.84,.108,.56),C(0,.64,0),blued)
		for _,s in {-1,1} do
			part("Terminal",V(.11,.173,.173),C(.238*s,.744,0)*R(0,0,math.pi/2),brass,nil,true)
			part("Sign",V(.147,.04,.02),C(.219*s,.399,-.275),enamel)
		end
		part("Sign",V(.04,.147,.02),C(.219,.399,-.275),enamel)
	elseif def.tool == "Detector" then
		part("Case",V(.72,.818,.388),C(0,.41,0),blued,M.SmoothPlastic)
		part("Lamp",V(.61,.383,.042),C(0,.56,-.194),rubber,M.Glass)
		for _,s in {-1,1} do
			part("Band",V(.06,.82,.44),C(s*.349,.41,0),rubber,M.Rubber)
		end
		for i=0,3 do
			part("Bar",V(.065,.06+.046*i,.02),C(-.174+.116*i,.465+.023*i,-.21),enamel)
		end
		part("Dial",V(.08,.17,.17),C(.13,.177,-.18)*R(0,math.pi/2,0),brass,nil,true)
		part("Aerial",V(.12,.12,.12),C(-.204,.88,0)*R(0,0,math.pi/2),steel,nil,true)
	elseif def.family == "Decoy" or def.tool == "Decoy" then
		ring("Base", 0.13, 0.26, 0.65, blued)
		ring("Contact", 0.275, 0.07, 0.61, brass)
		ring("Bell", 0.36, 0.10, 0.5, oxy)
		ring("Pin", 0.43, 0.04, 0.18, steel)
	elseif def.family == "Glass" then
		-- A tall beaker in a wire carrier. No lid, which is the whole trouble.
		ring("Foot", 0.035, 0.07, 0.72, steel)
		ring("Reagent", 0.49, BRIM, 0.55, Color3.fromRGB(196, 206, 120), M.SmoothPlastic)
		ring("Wall", 0.53, 0.92, 0.64, Color3.fromRGB(196, 214, 212), M.Glass).Transparency = 0.7
		ring("Rim", 1.0, 0.05, 0.68, Color3.fromRGB(214, 228, 226), M.Glass).Transparency = 0.35
		ring("Band", 0.62, 0.05, 0.69, steel)
		for _, x in {-0.35, 0.35} do
			part("Wire", V(0.045, 0.62, 0.045), C(x, 0.34, 0), steel)
		end
		part("Handle", V(0.06, 0.5, 0.16), C(0.375, 0.6, 0), rubber, M.Rubber)
		Models.fill(model, 8)
	elseif def.label == "Clock" then
		-- Wound by hand, with two bells and a hammer between them.
		part("Body", V(0.24, 0.56, 0.56), C(0, 0.38, 0)*R(0, math.pi/2, 0), blued, nil, true)
		part("Face", V(0.02, 0.48, 0.48), C(0, 0.38, -0.125)*R(0, math.pi/2, 0), enamel, M.SmoothPlastic, true)
		part("Hour", V(0.03, 0.14, 0.012), C(0.045, 0.42, -0.14)*R(0, 0, -0.9), ink)
		part("Minute", V(0.022, 0.2, 0.012), C(-0.04, 0.45, -0.143)*R(0, 0, 0.5), ink)
		for _, side in {-1, 1} do
			part("Bell", V(0.1, 0.24, 0.24), C(0.15*side, 0.68, 0)*R(0, 0, math.pi/2 - 0.45*side), nickel, nil, true)
			part("Foot", V(0.05, 0.16, 0.05), C(0.18*side, 0.075, 0)*R(0, 0, 0.4*side), steel)
		end
		part("Hammer", V(0.05, 0.13, 0.05), C(0, 0.72, 0), steel)
		part("Key", V(0.16, 0.08, 0.03), C(0, 0.38, 0.17), brass)
	elseif id == "Bowl" then
		ring("Foot", 0.04, 0.08, 0.68, steel)
		ring("Bowl", 0.205, 0.26, 0.92, nickel)
		ring("Lip", 0.363, 0.11, 1.1, steel)
		ring("Interior", 0.408, 0.024, 1.01, blued)
	elseif def.quiet then
		part("Foot",V(.8,.097,.54),C(0,.049,0),rubber,M.Rubber)
		part("Stop",V(.74,.318,.5),C(0,.247,0),blued,M.Rubber)
		for i=-2,2 do
			part("Rib",V(.095,.08,.496),C(i*.156,.43,0),rubber,M.Rubber)
		end
		part("Stripe",V(.103,.296,.025),C(-.19,.244,-.26)*R(0,0,-.36),enamel)
	else
		ring("Tin", 0.38, 0.71, 0.565, steel)
		ring("Foot", 0.026, 0.052, 0.60, nickel)
		ring("Label", 0.398, 0.424, 0.574, oxy)
		ring("Band", 0.274, 0.05, 0.58, enamel)
		ring("Lid", 0.72, 0.058, 0.60, nickel)
		part("Tab", V(0.19,0.025,0.25), C(0,0.756,0.08), blued)
	end
	return model
end

return Models
