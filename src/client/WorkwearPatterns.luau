-- A cutting pattern is kept in source millimetres. The Sculta GLB axes are
-- X,Z,-Y and the worker faces -Y, so rotate the authored pose half a turn.
-- Arms, legs, boots and gloves are cut twice. All pieces are client-owned.
local Patterns={}
local V,C,A,RGB=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local M,Shape=Enum.Material,Enum.PartType
local half=math.pi/2
local turn=A(0,math.pi,0)
local upright=A(0,0,half)
local facing=A(0,half,0)
local black,web,steel=RGB(25,31,31),RGB(46,56,52),RGB(186,190,170)
local wax,drill,leather=RGB(70,101,96),RGB(53,79,78),RGB(111,74,49)
local cream,rust=RGB(222,212,169),RGB(211,105,42)
local glove,pad=RGB(42,48,46),RGB(140,98,62)
local rubber=M.Rubber
local cloth=M.Leather
local materials={
	Hood=rubber,Cap=M.SmoothPlastic,Seal=rubber,Visor=M.SmoothPlastic,Clips=M.SmoothPlastic,
	Jacket=cloth,Seat=cloth,Harness=rubber,Hardware=M.Metal,Silver=M.SmoothPlastic,
	Arm=cloth,Sleeve=cloth,Thigh=cloth,Shin=cloth,Boot=M.Leather,Tread=rubber,
}
local shadow={Jacket=true,Seat=true,Arm=true,Sleeve=true,Thigh=true,Shin=true,Boot=true,Tread=true}

-- Never install a fraction of the suit. Replication order between a Model
-- and its MeshPart children is arbitrary, as is the glove shelf's timing.
function Patterns.available(storage)
	local package=storage:FindFirstChild("Blackout")
	local shelf=package and package:FindFirstChild("Profiles")
	if not shelf then return nil,nil end
	local pattern=shelf:FindFirstChild("WorkHood")
	if pattern and pattern:GetAttribute("Count")==16 then
		for key in materials do
			local p=pattern:FindFirstChild(key)
			if not p or not p:IsA("MeshPart") then
				pattern=nil
				break
			end
		end
	else pattern=nil end
	for _,key in {"GripL","GripR","ReachL","ReachR"} do
		local p=shelf:FindFirstChild(key)
		if not p or not p:IsA("MeshPart") or typeof(p:GetAttribute("Center"))~="Vector3" then
			return pattern,nil
		end
	end
	return pattern,shelf
end

local function group(suit,name)
	local g={suit=suit,from=#suit.parts+1}
	if suit.groups then table.insert(suit.groups,g) end
	if name then suit[name]=g end
	return g
end

local function put(g,p,name,at,color,mat)
	local suit=g.suit
	p.Anchored,p.Massless=true,true
	p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=false,false,false,shadow[name]==true
	p.Name=name
	p.Material=mat
	p.Color=color
	local s=suit.scale
	if s~=1 then
		p.Size*=s
		at=C(at.Position*s)*at.Rotation
	end
	p.CFrame=at
	p.Parent=suit.model
	local i=#suit.parts+1
	suit.parts[i],suit.offsets[i],g.to=p,at,i
	return p
end

local function part(g,name,at,size,color,mat,shape)
	local p=Instance.new("Part")
	p.Size=size
	if shape then p.Shape=shape end
	return put(g,p,name,at,color,mat)
end

local function profile(g,key,x,z,flip)
	local p=g.suit.pattern[key]:Clone()
	local cf=(if flip then turn else CFrame.identity)*turn*C(p.Position-V(x,z,0)/280)
	if key=="Visor" then p.Reflectance=.11 end
	put(g,p,key,cf,p.Color,materials[key])
end

-- Stitch the actual slot symbol into a square. Keep the symbols opaque and
-- subject to light, occlusion and perspective even at minimum quality.
local function patch(g,cf,w,slot)
	local function plate(name,x,y,d,a,b,t,color)
		part(g,name,cf*C(x*w,y*w,d),V(a*w,b*w,t),color,M.SmoothPlastic)
	end
	plate("Patch seam",0,0,0,1,1,.071,black)
	plate("Ivory square",0,0,-.035,.92,.92,.025,cream)
	if slot==1 then
		part(g,"Circle",cf*C(0,0,-.051)*facing,V(.02,.62*w,.62*w),black,rubber,Shape.Cylinder)
	elseif slot==2 then
		for _,s in {-1,1} do
			local p=Instance.new("WedgePart")
			p.Size=V(.02,.594*w,.348*w)
			put(g,p,"Triangle",cf*C(.174*w*s,.016*w,-.051)*A(0,-s*half,0),black,rubber)
		end
	elseif slot==3 then
		for _,s in {-1,1} do plate("Bar",s*.159,0,-.051,.174,.624,.02,black) end
	else
		plate("Cross",0,0,-.051,.218,.665,.02,black)
		plate("Cross",0,0,-.052,.665,.218,.02,black)
	end
end

-- The same articulation and crew marks work without any mesh allocation.
local function hardHat(g,paint)
	part(g,"Cap",C(0,.298,0),V(.92,.636,1.04),paint,M.SmoothPlastic,Shape.Ball)
	part(g,"Peak",C(0,.155,-.074)*upright,V(.054,1.015,1.152),paint,M.SmoothPlastic,Shape.Cylinder)
	part(g,"Tape",C(0,.256,0)*upright,V(.057,.906,1.047),rust,M.SmoothPlastic,Shape.Cylinder)
end

-- The same shell and sewn insignia as the native uniform, resting on its rim.
function Patterns.returnedCap(at,slot,paint)
	local suit={model=Instance.new("Model"),parts={},offsets={},scale=1}
	suit.model.Name=if slot then "Returned"..slot else "Cap"
	local g=group(suit)
	hardHat(g,paint or cream)
	if slot then
		-- The chin webbing has been flattened, doubled and laid under the peak.
		for _,s in {-1,1} do
			part(g,"Webbing",C(s*.21,.133,-.72)*A(0,s*.54,0),V(.091,.035,.68),leather,cloth)
			part(g,"Stud",C(s*.444,.26,0)*facing,V(.082,.073,.038),steel,M.Metal,Shape.Cylinder)
		end
		part(g,"Buckle",C(0,.14,-.982),V(.28,.041,.144),steel,M.Metal)
		part(g,"Webbing",C(0,.166,-.982),V(.17,.025,.088),leather,cloth)
		patch(g,C(0,.484,-.42)*A(.78,0,0),.35,slot)
	end
	for i,p in suit.parts do p.CFrame=at*C(0,-.102,0)*suit.offsets[i] end
	return suit.model
end

local function plainHead(g)
	part(g,"Hood",C(0,-.101,0),V(.778,1.03,.96),web,rubber,Shape.Ball)
	hardHat(g,cream)
	part(g,"Strap",C()*upright,V(.141,.84,.965),black,rubber,Shape.Cylinder)
	part(g,"Seal",C(0,-.03,-.361),V(.87,.346,.51),black,rubber,Shape.Ball)
	part(g,"Visor",C(0,-.019,-.461),V(.78,.255,.294),RGB(41,80,87),M.SmoothPlastic,Shape.Ball).Reflectance=.1
	part(g,"Valve",C(0,-.281,-.334),V(.54,.36,.491),black,rubber,Shape.Ball)
	for _,s in {-1,1} do
		local at=C(s*.316,-.283,-.448)*A(0,half-s*.66,0)
		part(g,"Filter",at,V(.182,.273,.273),cream,M.SmoothPlastic,Shape.Cylinder)
		part(g,"Intake",at*C(.086,0,0),V(.036,.188,.188),black,rubber,Shape.Cylinder)
	end
end

local function plainCoat(g)
	part(g,"Jacket",C(0,.886,0),V(1.51,1.81,.912),wax,cloth,Shape.Ball)
	part(g,"Collar",C(0,1.539,0),V(.94,.436,.89),drill,cloth,Shape.Ball)
	part(g,"Belt",C(0,.193,0)*upright,V(.18,1.269,.787),web,M.Leather,Shape.Cylinder)
	for _,s in {-1,1} do
		part(g,"Harness",C(s*.471,.899,0)*A(0,0,-s*.095),V(.163,1.431,.751),web,M.Leather)
		part(g,"Silver",C(s*.49,1.021,0)*A(0,0,-s*.095),V(.083,.683,.778),steel,M.SmoothPlastic)
	end
	part(g,"Battery",C(.554,1.393,-.455),V(.232,.402,.31),black,rubber)
	part(g,"Lamp",C(.556,1.64,-.49)*facing,V(.269,.248,.248),web,M.Metal,Shape.Cylinder)
end

local function plainHand(g,s)
	part(g,"Palm",C(0,.114,.16)*A(.22,0,0),V(.362,.212,.471),glove,M.Leather,Shape.Ball)
	part(g,"Thumb",C(-s*.166,.025,.129)*A(-.85,s*.4,0),V(.145,.126,.318),glove,M.Leather,Shape.Ball)
	for i=1,4 do
		part(g,"Finger",C((i-2.5)*.086,.026,-.096)*A(-.38,0,0),V(.093,.281,.135),glove,M.Leather,Shape.Ball)
	end
end

local function hand(g,s)
	local shelf=g.suit.shelf
	if not shelf then
		plainHand(g,s)
		return
	end
	for _,shape in {"Grip","Reach"} do
		local key=shape..(if s==1 then "R" else "L")
		local p=shelf[key]:Clone()
		-- Counter the warm leather vertex dye on these local overgloves.
		g[shape]=put(g,p,key,C(p:GetAttribute("Center")),RGB(67,111,161),M.Leather)
	end
end

local function limb(suit,s)
	local limb={}
	suit[s]=limb
	local fine=suit.pattern
	local arm=group(suit)
	limb.upper=arm
	if fine then profile(arm,"Arm",-235,1052)
	else part(arm,"Arm",C(0,-.378,0),V(.616,1.303,.676),wax,cloth,Shape.Ball) end
	part(arm,"Visibility tape",C(0,-.291,.008)*upright,V(.067,.606,.66),steel,M.SmoothPlastic,Shape.Cylinder)
	local fore=group(suit)
	limb.fore=fore
	if fine then profile(fore,"Sleeve",-235,817)
	else part(fore,"Sleeve",C(0,-.41,0),V(.511,1.223,.525),wax,cloth,Shape.Ball) end
	part(fore,"Glove cuff",C(0,-.929,0)*upright,V(.218,.354,.354),glove,M.Leather,Shape.Cylinder)
	part(fore,"Welt",C(0,-.987,0)*upright,V(.027,.357,.357),pad,M.Leather,Shape.Cylinder)
	limb.hand=group(suit)
	hand(limb.hand,s)
	part(limb.hand,"Palm grip",C(0,.009,.177)*A(.23,0,0),V(.232,.088,.183),pad,M.Leather,Shape.Ball)
	local thigh=group(suit)
	limb.thigh=thigh
	if fine then profile(thigh,"Thigh",-100,660,s<0)
	else part(thigh,"Thigh",C(0,-.503,0),V(.71,1.426,.773),drill,cloth,Shape.Ball) end
	local shin=group(suit)
	limb.shin=shin
	if fine then profile(shin,"Shin",-100,378)
	else part(shin,"Shin",C(0,-.388,0),V(.525,1.162,.601),drill,cloth,Shape.Ball) end
	part(shin,"Turnup",C(0,-.587,.011)*upright,V(.042,.541,.558),steel,M.SmoothPlastic,Shape.Cylinder)
	local boot=group(suit)
	limb.boot=boot
	if fine then
		profile(boot,"Boot",-100,112)
		profile(boot,"Tread",-100,112)
	else
		part(boot,"Boot",C(0,-.042,-.139),V(.494,.577,.924),leather,M.Leather,Shape.Ball)
		part(boot,"Tread",C(0,-.338,-.139),V(.492,.124,.924),black,rubber)
	end
end

function Patterns.new(slot,pattern,shelf,scale)
	local suit={model=Instance.new("Model"),pattern=pattern,shelf=shelf,scale=scale,parts={},offsets={},groups={}}
	suit.model.Name="Workwear"..slot
	suit.model:SetAttribute("Pattern",if pattern then "WorkHood" else "Native")
	local head=group(suit,"head")
	if pattern then
		for _,key in {"Hood","Seal","Cap","Visor","Clips"} do profile(head,key,0,1275) end
	else plainHead(head) end
	local chest=group(suit,"chest")
	if pattern then
		for _,key in {"Jacket","Harness","Silver","Hardware"} do profile(chest,key,0,660) end
	else plainCoat(chest) end
	patch(chest,C(-.216,1.146,-.448),.334,slot)
	patch(chest,C(0,.972,.407)*turn,.686,slot)
	local at=C(V(156,460,-137)/280)*A(-math.rad(5),0,0)*C(0,0,-.147)
	suit.lamp=C(at.Position*scale)*at.Rotation*C(0,0,-.014*scale)
	suit.lens=part(chest,"Lamp lens",at*facing,V(.024,.157,.157),steel,M.SmoothPlastic,Shape.Cylinder)
	local hips=group(suit,"hips")
	if pattern then profile(hips,"Seat",0,660)
	else part(hips,"Seat",C(0,-.042,0),V(1.325,.759,.832),drill,cloth,Shape.Ball) end
	limb(suit,-1)
	limb(suit,1)
	return suit
end

return Patterns
