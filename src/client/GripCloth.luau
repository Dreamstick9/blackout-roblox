--!nonstrict
--!native
-- What a sleeve is made of: cotton drill, twenty threads to the inch and as heavy as
-- sailcloth, that has been wet for hours and dirty for years. The folds, the hem and the
-- stitching are GripShape's and are really there, and so is the colour, which is in the
-- vertices. This is only the weave: a rib every millimetre and a half, lying over to one
-- side, and where the water and the oil are in it.
--
-- Three maps, painted once per client and shared by every arm on the screen. Without them,
-- because there was no room or no time yet, a sleeve is plain dark cloth.
--
--   render(side, pause)   the maps as buffers. No engine needed
--   begin()               paint them, in the background. Safe to call again
--   wear(bag)             give the cloth of one arm its finish, when there is one
local Shape=require(script.Parent.GripShape)
local Canvases=require(script.Parent.Canvases)
local Cloth={}
Cloth.side=512
Cloth.over=true
local floor,abs,sin,min,max,sqrt,clamp=math.floor,math.abs,math.sin,math.min,math.max,math.sqrt,math.clamp
local writeu32,readf32,writef32=buffer.writeu32,buffer.readf32,buffer.writef32

local function smooth(a,b,x)
	local t=clamp((x-a)/(b-a),0,1)
	return t*t*(3-2*t)
end
local function dice(seed)
	return function(a,b)
		seed=(seed*16807)%2147483647
		return a+(b-a)*seed/2147483647
	end
end
-- Value noise that wraps, so many cells across and so many down, about -1 to 1.
local function field(random,nx,ny)
	local cell=table.create(nx*ny)
	for i=1,nx*ny do cell[i]=random(-1,1) end
	return function(x,y)
		x*=nx
		y*=ny
		local i,j=floor(x),floor(y)
		local u,v=x-i,y-j
		u,v=u*u*(3-2*u),v*v*(3-2*v)
		local i1,j0,j1=(i+1)%nx+1,j%ny*nx,(j+1)%ny*nx
		i=i%nx+1
		local a,b=cell[j0+i],cell[j1+i]
		a+=(cell[j0+i1]-a)*u
		b+=(cell[j1+i1]-b)*u
		return a+(b-a)*v
	end
end
-- Lint, hairs and broken ends.
local function hairs(random,side,count)
	local out=buffer.create(side*side*4)
	for _=1,count do
		local x,y,way,bend=random(0,side),random(0,side),random(0,6.28),random(-.22,.22)
		local strong=random(.3,1)
		for _=1,floor(random(6,20)*side/512) do
			x+=math.cos(way)
			y+=sin(way)
			way+=bend
			local at=(floor(y)%side*side+floor(x)%side)*4
			if strong>readf32(out,at) then writef32(out,at,strong) end
		end
	end
	return out
end

-- Reckoned as light and written as a screen has it.
local function lane(c) return floor(clamp(if c<=.0031308 then c*12.92 else 1.055*c^(1/2.4)-.055,0,1)*255+.5) end

-- So many ribs to a tile, across and down. They lie at sixty degrees.
local ACROSS,DOWN=84,46
Cloth.Ribs={ACROSS,DOWN}
function Cloth.render(side,pause)
	local random=dice(7411)
	local soak,cloud,smear=field(random,4,4),field(random,9,8),field(random,5,13)
	local slub,uneven,speck,grit=field(random,96,11),field(random,37,41),field(random,61,67),field(random,173,181)
	local lint=hairs(random,side,340)
	local size=side*side*4
	local color,normal,rough,relief=buffer.create(size),buffer.create(size),buffer.create(size),buffer.create(size)
	local reach=.030
	for j=0,side-1 do
		local y=(j+.5)/side
		for i=0,side-1 do
			local x=(i+.5)/side
			local g=grit(x,y)
			local u8,un=slub(x,y),uneven(x,y)
			-- A rib, and where in it: a yarn goes over three and under one.
			local t=x*ACROSS+y*DOWN+.30*un+.10*g
			local rib=floor(t)
			local u=t-rib-.5
			local s=(y*ACROSS-x*DOWN)*.52+.5*(rib%2)+.12*u8
			local v=s-floor(s)-.5
			local over=1-3.7*u*u
			local yarn=1-2.2*v*v
			local gap=smooth(.56,.12,over)
			local h=.95*over+.34*yarn*over+.30*u8+.20*g
			local f=readf32(lint,(j*side+i)*4)
			h+=.35*f
			-- Wet through, nearly all of it. Where it has begun to dry it is paler and dull,
			-- and oil never dries.
			local a,b=soak(x,y),cloud(x,y)
			local wet=smooth(-.85,.45,a*.7+b*.42+.10*un)
			local oil=smooth(.10,.85,smear(x+.3,y)*.75+cloud(x+.5,y+.4)*.45+.10*u8)
			local mud=smooth(.46,.95,speck(x,y)*.62+cloud(x+.2,y+.7)*.5+.18*g)*(1-oil)
			local red,green,blue,cover=.0052,.0042,.0034,.62*gap
			cover=max(cover,.14+.24*wet)
			cover=max(cover,.16+.24*wet+.26*oil)
			-- Dust on it, a breath of it where it has dried and none where it has not.
			local pale=clamp(.34*f*(1-.6*oil)+.30*mud,0,.6)
			red+=(.070-red)*pale
			green+=(.053-green)*pale
			blue+=(.037-blue)*pale
			cover=max(cover,.5*pale)
			h+=.4*mud
			local r=.92-.27*wet+.08*gap+.03*g-.13*wet*smooth(.6,1,over)
			r+=(.37+.12*gap-r)*oil
			r+=(.95-r)*mud*.8
			local p,q=(x-Shape.Bare[1]+.5)%1-.5,(y-Shape.Bare[2]+.5)%1-.5
			local plain=1-smooth(reach*.55,reach,sqrt(p*p+q*q))
			if plain>0 then
				h*=1-plain
				cover*=1-plain
				r+=(.36-r)*plain
			end
			local at=(j*side+i)*4
			writef32(relief,at,h)
			writeu32(color,at,lane(red)+lane(green)*256+lane(blue)*65536+floor(clamp(cover,0,1)*255+.5)*16777216)
			writeu32(rough,at,4278190080+floor(clamp(r,.2,1)*255+.5)*65793)
		end
		if pause and j%4==3 then pause() end
	end
	-- Wrapped differences. Rows run down the image and green points up it.
	local scale=side/512*.62
	for j=0,side-1 do
		local above,below,row=(j-1)%side*side*4,(j+1)%side*side*4,j*side*4
		for i=0,side-1 do
			local x=(readf32(relief,row+(i-1)%side*4)-readf32(relief,row+(i+1)%side*4))*scale
			local y=(readf32(relief,below+i*4)-readf32(relief,above+i*4))*scale
			local k=127.5/sqrt(x*x+y*y+1)
			writeu32(normal,row+i*4,4278190080+floor(128+x*k)+floor(128+y*k)*256+floor(128+k)*65536)
		end
		if pause and j%16==15 then pause() end
	end
	return {ColorMap=color,NormalMap=normal,RoughnessMap=rough}
end

-- What room it needs, for Canvases. A weave is as dull at half its size.
function Cloth.pictures(touch)
	local n=if touch then Cloth.side//2 else Cloth.side
	return {{name="Sleeve",maps={ColorMap={n,n},NormalMap={n,n},RoughnessMap={n//2,n//2}}}}
end

-- One set for the whole client -----------------------------------------------------------
-- The engine makes a finish out of pictures that can still be written to and out of nothing
-- else, and one that is thrown away takes the finish with it. So they are kept.
local surface
local state="none"
local function print_(images)
	local asset=game:GetService("AssetService")
	local run=game:GetService("RunService")
	local last=os.clock()
	local function pause()
		if os.clock()-last>.0012 then
			run.Heartbeat:Wait()
			last=os.clock()
		end
	end
	local content={}
	local side=images.ColorMap.Size.X
	for key,rgba in Cloth.render(side,pause) do
		pause()
		Canvases.fill(images[key],rgba,side,side,pause)
		content[key]=Content.fromObject(images[key])
	end
	local made=asset:CreateSurfaceAppearanceAsync(content)
	made.Name="Drill"
	-- The dye is in the vertices and stays there.
	made.AlphaMode=Enum.AlphaMode.Overlay
	return made
end
function Cloth.begin()
	if state~="none" then return end
	-- Saved with the place, out of uploaded pictures. Then there is nothing to paint.
	surface=Canvases.kept("Drill",true)
	if surface then state="done" return end
	state="busy"
	task.spawn(function()
		surface=Canvases.kept("Drill")
		if surface then state="done" return end
		local touch=game:GetService("UserInputService").PreferredInput==Enum.PreferredInput.Touch
		local row=Cloth.pictures(touch)[1]
		local images=Canvases.take(row.name,row.maps)
		local fine,made=false,"No room for a weave"
		if images then fine,made=pcall(print_,images) end
		if fine then surface,state=made,"done"
		else
			if images then Canvases.give(row.name,images) end
			state="refused"
			warn("[BLACKOUT] Sleeve / "..tostring(made))
		end
	end)
end
function Cloth.state() return state end
-- bag is one of GripParts' groups. Every frame it is drawn, so it only looks once.
function Cloth.wear(bag)
	if bag.woven or not surface then return end
	bag.woven=true
	for _,part in bag.parts do
		if part:IsA("MeshPart") and not part:FindFirstChildOfClass("SurfaceAppearance") then surface:Clone().Parent=part end
	end
end
return Cloth
