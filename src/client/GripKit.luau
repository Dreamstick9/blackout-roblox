-- Portable tools from Stores. All heights start at the centre of the grip.
-- +Z faces the operator. Equipment has no independent charge or timer.
local Parts=require(script.Parent.GripParts)
local Kit={}
local V,C,A,RGB=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local M=Enum.Material
local rubber,ink,steel,chrome=RGB(34,39,39),RGB(27,38,41),RGB(139,152,151),RGB(177,185,180)
local cream,brass,red,blue=RGB(207,209,190),RGB(185,131,57),RGB(160,65,33),RGB(60,81,86)
local gold=RGB(254,204,112)
local ivory=RGB(239,239,208)
local cylinder=Enum.PartType.Cylinder
local Y=A(0,0,math.pi*.5)
local Z=A(0,math.pi*.5,0)
local function vertical(g,name,x,y,z,length,d,color,mat)
	return g:make(name,C(x,y,z)*Y,V(length,d,d),color,mat,cylinder)
end
local function face(g,name,x,y,z,length,d,color)
	return g:make(name,C(x,y,z)*Z,V(length,d,d),color,M.Metal,cylinder)
end
local function fastener(g,x,y,z)
	face(g,"Screw",x,y,z,.022,.038,chrome)
	g:make("Slot",C(x,y,z+.012)*A(0,0,1.3+x*5),V(.024,.007,.007),ink)
end
local function bail(g,x)
	vertical(g,"Carry bar",x,0,0,.54,.14,rubber,M.Rubber)
	for _,s in {-1,1} do
		local h=.244*s
		g:make("Yoke",C(x-.089,h,0),V(.218,.079,.13),steel)
		vertical(g,"Collar",x,h,0,.091,.182,brass)
		vertical(g,"Fastener",x,h+s*.05,0,.042,.096,chrome)
	end
	g.grip=C(x,0,0)*A(0,0,-math.pi*.5)
end

local function detector(g)
	bail(g,.466)
	g:make("Bakelite",C(0,.077,0),V(.654,.742,.32),blue,M.SmoothPlastic)
	for _,s in {-1,1} do
		g:make("Rubber guard",C(s*.317,.077,0),V(.063,.76,.356),rubber,M.Rubber)
		g:make("Lip",C(0,.077+s*.367,0),V(.68,.039,.346),steel)
		for _,h in {-.225,.406} do fastener(g,s*.274,h,.164) end
	end
	g:make("Bezel",C(0,.2,.162),V(.554,.341,.052),ink)
	g:make("Damping",C(0,.204,.192),V(.479,.267,.026),cream,M.SmoothPlastic)
	local centre=C(0,.043,.208)
	for i=-4,4 do
		local a=centre*A(0,0,i*math.pi*.067)
		g:make("Scale",a*C(0,.249,0),V(.014,if i%2==0 then .048 else .026,.009),if i < -2 then red else ink)
	end
	g.needleIndex=#g.parts+1
	g:make("Cooldown",centre*C(0,.133,0),V(.014,.192,.013),red,M.SmoothPlastic)
	g:make("Dial foot",C(0,.049,.221),V(.458,.043,.029),blue)
	g:make("Rack",C(-.111,-.105,.18),V(.293,.147,.044),rubber,M.Rubber)
	g.lamps={}
	for j=1,3 do
		local lens=g:make("Remaining",C(-.114+(j-2)*.086,-.103,.206),V(.059,.083,.019),gold,M.Neon)
		table.insert(g.lamps,lens)
	end
	face(g,"Dial",.143,-.115,.183,.092,.204,brass)
	face(g,"Wheel",.143,-.115,.239,.042,.155,rubber)
	for _,s in {-1,1} do
		g:make("Tooth",C(.145,-.115+s*.076,.251),V(.023,.048,.06),chrome)
	end
	vertical(g,"Antenna root",-.209,.485,0,.081,.127,steel)
	vertical(g,"Antenna",-.209,.554,0,.092,.088,rubber,M.Rubber)
end

function Kit.read(g,charges:number,readyIn:number,side:number)
	local available=math.clamp(math.floor(charges),0,3)
	local step=math.clamp(math.ceil(readyIn*4),0,32)
	if available~=g.available then
		g.available=available
		for i,part in g.lamps do
			part.Material=if i<=available then M.Neon else M.SmoothPlastic
			part.Color=if i<=available then gold else RGB(83,77,62)
		end
	end
	if step~=g.step then
		g.step=step
		g.offsets[g.needleIndex]=C(0,.043,.208)*A(0,0,(step/32-.5)*1.64*side)*C(0,.133,0)
	end
end

local function battery(g)
	bail(g,.537)
	g:make("Cell",C(0,.033,0),V(.745,.493,.463),red,M.SmoothPlastic)
	for _,s in {-1,1} do
		g:make("Cap",C(0,.033+.258*s,0),V(.78,.111,.471),if s>0 then blue else rubber)
		vertical(g,"Post",.216*s,.391,0,.127,.171,brass)
		vertical(g,"Contact",.216*s,.458,0,.026,.126,chrome)
		g:make("Minus",C(.212*s,.135,.233),V(.134,.033,.019),cream)
		for i=-1,1 do
			g:make("Rib",C(.221*s,-.084+.049*i,.24),V(.224,.023,.025),red)
		end
	end
	g:make("Plus",C(-.212,.135,.233),V(.033,.134,.019),cream)
	g:make("Shield",C(0,.013,.243),V(.168,.334,.024),cream)
	-- One unit and a crossed motor mark indicate ward-only use.
	face(g,"No drive",0,.057,.259,.026,.119,blue)
	g:make("Cancel",C(0,.057,.276)*A(0,0,-.73),V(.033,.189,.012),red)
	g:make("Cell mark",C(0,-.078,.26),V(.077,.042,.025),blue)
end

local function wedge(g)
	g.grip=C(0,0,.197)
	g:make("Sole",C(-.044,.256,-.098),V(.861,.069,.494),rubber,M.Rubber)
	for i=0,7 do
		local height=.063+i*.047
		g:make("Tooth",C(-.421+i*.107,.285+height*.5,-.099),V(.09,height,.44),brass)
	end
	g:make("Biting face",C(-.049,.516,-.098)*A(0,0,.412),V(.92,.052,.498),red)
	for _,s in {-1,1} do
		g:make("Stirrup",C(.256*s,.139,.163),V(.067,.306,.091),steel)
		face(g,"Lock",s*.256,.263,.196,.079,.091,chrome)
	end
	g:make("Handle",C(0,0,.197),V(.61,.137,.137),rubber,M.Rubber,cylinder)
	face(g,"Pin",.274,.437,-.099,.546,.098,steel)
	face(g,"Cap",.274,.437,.183,.039,.136,brass)
end

local function adrenaline(g)
	g.grip=A(0,0,-math.pi*.5)
	vertical(g,"Body",0,.085,0,.749,.186,blue,M.SmoothPlastic)
	vertical(g,"Rubber",0,-.052,0,.4,.182,rubber,M.Rubber)
	vertical(g,"Base",0,-.297,0,.116,.282,blue)
	vertical(g,"Vial",0,.299,0,.278,.232,cream,M.SmoothPlastic)
	vertical(g,"Collar",0,.466,0,.077,.262,chrome)
	vertical(g,"Cap",0,.576,0,.142,.212,red)
	g:make("Index",C(0,.299,.115),V(.032,.229,.02),red)
	for i=1,4 do
		g:make("Scale",C(.039,.188+i*.038,.108),V(.048,.012,.021),ink)
	end
end

local function decoy(g)
	g.grip=C(0,0,.162)
	vertical(g,"Base",0,.242,-.062,.163,.568,blue)
	vertical(g,"Rim",0,.334,-.062,.074,.596,brass)
	vertical(g,"Bell",0,.4,-.062,.084,.497,red)
	vertical(g,"Tappet",0,.473,-.062,.086,.132,chrome)
	for _,s in {-1,1} do
		g:make("Suspension",C(.231*s,.105,.128),V(.071,.244,.092),steel)
	end
	g:make("Handle",g.grip,V(.522,.149,.149),rubber,M.Rubber,cylinder)
	for i=1,3 do
		g:make("Pulse",C(.051*(i-2),.263,.221),V(.026,.088,.013),ivory)
	end
end

local function fuse(g)
	local n=if g.model.Name=="Triangle" then 3 else 4
	g.grip=C(.128,0,.019)
	g:make("Ceramic",C(0,-.421,0),V(.785,.51,.406),cream,M.SmoothPlastic)
	for _,s in {-1,1} do
		g:make("Contact",C(s*.208,-.816,0),V(.133,.309,.155),brass)
		g:make("Shoulder",C(s*.344,-.086,0),V(.11,.176,.172),steel)
		fastener(g,s*.294,-.277,.211)
	end
	g:make("Handle",C(0,0,.019),V(.821,.157,.154),blue)
	for i=1,n do
		local f=C(0,-.43,.21)*A(0,0,i*math.pi*2/n)
		g:make("Key",f*C(0,if n==3 then -.1 else -.122,0),V(if n==3 then .386 else .29,.056,.026),ink)
	end
end

local build={Detector=detector,Battery=battery,Decoy=decoy,Wedge=wedge,Adrenaline=adrenaline,
	Triangle=fuse,Square=fuse}
function Kit.new(id:string)
	local make=build[id]
	if not make then return nil end
	local g=Parts.new(id)
	make(g)
	return g
end
-- Use the same segmented case and captive handle as the cabinet.
-- A local copy must stay visible even after the server empties its bracket.
function Kit.aid(world)
	local bag=Parts.new("Field kit")
	local group=world.Scenery:FindFirstChild("FirstAid")
	local pack=group and group:FindFirstChild("DressingsL01")
	if pack and pack:FindFirstChild("Furniture") then
		local base=pack:GetPivot()
		for _,v in pack:GetChildren() do
			if not v:IsA("MeshPart") then continue end
			local part=v:Clone()
			part.Transparency,part.LocalTransparencyModifier=0,0
			if part.Name=="Badge" then part.Material=M.SmoothPlastic part.Color=cream end
			bag:add(part,v.Name,base:ToObjectSpace(v.CFrame),part.Color,part.Material)
		end
	else
		bag:make("Housing",C(),V(1.22,.94,.48),RGB(34,109,81),M.SmoothPlastic)
		for _,s in {-1,1} do
			vertical(bag,"Riser",.22*s,.556,0,.174,.069,steel)
			bag:make("Clasp",C(s*.48,.32,.254),V(.118,.189,.059),brass)
		end
		bag:make("Handle",C(0,.645,0),V(.51,.086,.086),rubber,M.Rubber,cylinder)
		bag:make("Badge",C(0,0,.25),V(.53,.16,.017),cream)
		bag:make("Badge",C(0,0,.251),V(.16,.53,.017),cream)
	end
	bag.grip=C(0,.642,0)
	return bag
end
return Kit
