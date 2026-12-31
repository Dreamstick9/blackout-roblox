--!nonstrict
--!native
-- Wet dead skin for the creature. Three maps that tile in both directions, painted once
-- per client and shared by every body. The sculpture carries the colour in its vertices.
-- Under AlphaMode Overlay that stays, and the colour in here is only what lies on it: dirt
-- in the creases, ash on what stands proud of them.
--
-- What makes it skin and not plastic is that it is dull. The wet is in the folds and runs
-- along them in short pieces, and a lamp a hand's breadth away finds those and nothing in
-- between.
local Canvases=require(script.Parent.Canvases)
local Hide={}
Hide.side=512
Hide.over=true
-- A place the sculpture knows of, in turns of the tile, no bigger than a drop: nails and
-- the band are parked on it, and what is black at the back of his head. How wide it is is
-- Patch.
Hide.Smooth,Hide.Patch={.998,.959},.012
-- The teeth have a picture of their own: so many sorts side by side, in two rows, and
-- below Strip what is behind them, which is black. tools/husk/anatomy.py lays them out.
Hide.Mouth,Hide.Sorts,Hide.Ranks,Hide.Strip=256,8,2,.90
-- What is meant to be black has its normals turned from whoever is looking, and has to be
-- smooth as well. The engine lights up anything rough that faces away: at .4 there is
-- nothing to be seen of it, at .5 it glows, and at .9 it is as pale as paper.
Hide.Black=.20
local floor,abs,sin,cos,min,max,sqrt,clamp=math.floor,math.abs,math.sin,math.cos,math.min,math.max,math.sqrt,math.clamp
local TAU=2*math.pi
local writeu32,readf32,writef32=buffer.writeu32,buffer.readf32,buffer.writef32

local function smooth(a,b,x)
	local t=clamp((x-a)/(b-a),0,1)
	return t*t*(3-2*t)
end
local function rgb(r,g,b)
	return 4278190080+floor(clamp(r,0,1)*255+.5)+floor(clamp(g,0,1)*255+.5)*256+floor(clamp(b,0,1)*255+.5)*65536
end
-- Reckoned as light and written as a screen has it.
local function root(c) return if c<=.0031308 then c*12.92 else 1.055*c^(1/2.4)-.055 end
-- How a surface of these heights leans. Rows run down the image and green points up it, and
-- it wraps.
local function slopes(relief,normal,side,scale,pause)
	for j=0,side-1 do
		local above,below=(j-1)%side*side,(j+1)%side*side
		for i=0,side-1 do
			local x=(readf32(relief,(j*side+(i-1)%side)*4)-readf32(relief,(j*side+(i+1)%side)*4))*scale
			local y=(readf32(relief,(below+i)*4)-readf32(relief,(above+i)*4))*scale
			local k=.5/sqrt(x*x+y*y+1)
			writeu32(normal,(j*side+i)*4,rgb(.5+x*k,.5+y*k,.5+k))
		end
		if pause and j%4==3 then pause() end
	end
end
-- Half as big each way. Dirt has no edges, and a quarter of the room is a quarter.
local function halved(color,side)
	local n=side//2
	local out=buffer.create(n*n*4)
	for j=0,n-1 do
		for i=0,n-1 do
			local red,green,blue,cover=0,0,0,0
			for q=0,1 do
				for p=0,1 do
					local at=((2*j+q)*side+2*i+p)*4
					local a=buffer.readu8(color,at+3)+1
					red+=buffer.readu8(color,at)*a
					green+=buffer.readu8(color,at+1)*a
					blue+=buffer.readu8(color,at+2)*a
					cover+=a
				end
			end
			local at=(j*n+i)*4
			buffer.writeu8(out,at,floor(red/cover+.5))
			buffer.writeu8(out,at+1,floor(green/cover+.5))
			buffer.writeu8(out,at+2,floor(blue/cover+.5))
			buffer.writeu8(out,at+3,floor(cover/4-.5))
		end
	end
	return out
end
-- The same numbers on every device.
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
-- One pore or blister somewhere in every cell: how deep in one every pixel is.
local function pits(random,side,n,low,high)
	local out=buffer.create(side*side*4)
	local cell=side/n
	for j=0,n-1 do
		for i=0,n-1 do
			local x,y,r=(i+random(.18,.82))*cell,(j+random(.18,.82))*cell,random(low,high)*cell
			for q=floor(y-r),floor(y+r)+1 do
				for p=floor(x-r),floor(x+r)+1 do
					local a,b=(p+.5-x)/r,(q+.5-y)/r
					local d=1-a*a-b*b
					if d>0 then
						local at=(q%side*side+p%side)*4
						if d>readf32(out,at) then writef32(out,at,d) end
					end
				end
			end
		end
	end
	return out
end
-- How far into the bare place.
local function bare(x,y,at)
	local a,b=(x-at[1]+.5)%1-.5,(y-at[2]+.5)%1-.5
	return 1-smooth(Hide.Patch*.62,Hide.Patch,sqrt(a*a+b*b))
end

function Hide.render(side,pause)
	local random=dice(4081)
	-- These are wanted in half a dozen places at once, so they are worked out once and read.
	local function sheet(n)
		local noise,out=field(random,n,n),buffer.create(side*side*4)
		for j=0,side-1 do
			for i=0,side-1 do writef32(out,(j*side+i)*4,noise((i+.5)/side,(j+.5)/side)) end
			if pause and j%32==31 then pause() end
		end
		-- So many pixels along from here, and so many down.
		return function(i,j) return readf32(out,(j%side*side+i%side)*4) end
	end
	local broad,blotch,warp,cloth,fine=sheet(3),sheet(7),sheet(5),sheet(11),sheet(71)
	local function part(k) return floor(k*side) end
	local p1,p2,p3,p4,p5,p6,p7,p8=part(.1),part(.2),part(.3),part(.37),part(.4),part(.5),part(.6),part(.7)
	-- Folds run the way the limb does: many of them across a tile and few along it.
	local fold,crepe,split=field(random,17,8),field(random,59,27),field(random,13,37)
	local ends,ends2=field(random,13,17),field(random,31,29)
	local grit=field(random,167,167)
	local pore,scab,bead=pits(random,side,43,.14,.38),pits(random,side,9,.08,.22),pits(random,side,47,.10,.34)
	local size=side*side*4
	local color,normal,rough,relief=buffer.create(size),buffer.create(size),buffer.create(size),buffer.create(size)
	for j=0,side-1 do
		local y=(j+.5)/side
		for i=0,side-1 do
			local x,at=(i+.5)/side,(j*side+i)*4
			local a,b=broad(i,j),blotch(i,j)
			local bend,near=warp(i,j),cloth(i,j)
			local grain=fine(i,j)*.6+grit(x,y)*.4
			-- Skin that has nothing under it any more. Between two creases it is slack, and
			-- the crease is where it has stuck to the bone.
			local f=fold(x+bend*.060+.022*near,y+b*.05)+.22*b
			local c=crepe(x+bend*.045+.020*cloth(i+p5,j),y+.035*cloth(i+p1,j-p2))
			local s=split(x+.03*b,y+bend*.02)
			local deep,thin,short=max(0,1-abs(f)*2.7),max(0,1-abs(c)*2.2),max(0,1-abs(s)*2.4)
			-- None of them goes on for long.
			deep*=deep*smooth(-.35,.30,ends(x,y))
			thin*=thin*smooth(-.45,.25,ends2(x,y))
			short*=short*smooth(-.1,.5,a+.5*b)
			-- Two cords that wander across the tile and sink where they please.
			local line=abs(sin(TAU*(x+.13*warp(i,j+p4)+.045*near+.10*sin(TAU*y))))
			local branch=abs(sin(TAU*(x-y+.16*warp(i+p6,j)+.05*cloth(i+p3,j+p2)+.3)))
			local vein=max(smooth(.15,.0,line)*smooth(-.5,.2,b+a*.5),smooth(.09,.0,branch)*.75*smooth(-.1,.4,blotch(i+p6,j+p6)))
			local pit=readf32(pore,at)
			pit*=smooth(-.7,.1,a+.6*bend)
			local sore=readf32(scab,at)*smooth(.05,.45,b-a*.4)
			-- Where it is wet at all, and where in that it still is.
			local wet=smooth(-.30,.24,a*.62+bend*.50+.30*cloth(i+p2,j+p7))
			local run=max(smooth(.14,.48,deep),.80*smooth(.26,.70,thin))*smooth(-.40,.02,fine(i+p3,j+p2)+.45*grain)
			local drop=readf32(bead,at)*wet*smooth(-.1,.4,cloth(i+p8,j+p1))
			local film=max(run*wet,smooth(.02,.2,drop))
			local slack=min(abs(f),.55)*1.9+min(abs(c),.5)*.62
			local height=.30*b+.80*vein+slack-.62*deep-.34*thin-.42*short-.55*pit*pit+.17*grain
				+.55*sore*(1-sore)*2-.40*sore*sore+.42*sqrt(drop)
			local r=.72+.07*grain+.03*pit-.05*wet-.04*vein-(.42+.08*grain)*film
			-- Dirt goes where the water went. No blue in it, and no red.
			-- And wet skin is darker than dry.
			local dark=max(.46*deep,.22*thin,.28*short,.40*pit*pit,.50*sore*sore)
			dark+=(1-dark)*(.07+.18*wet+.20*film)
			local ash=smooth(.30,.85,abs(f)+.35*grain)*(1-wet)*.13
			local red,green,blue,cover=.017,.0125,.0095,dark
			if ash>cover then red,green,blue,cover=.36,.33,.29,ash end
			local plain=bare(x,y,Hide.Smooth)
			if plain>0 then
				height*=1-plain
				cover*=1-plain
				r+=(Hide.Black-r)*plain
			end
			writef32(relief,at,height)
			writeu32(color,at,rgb(red,green,blue)-4278190080+floor(clamp(cover,0,1)*255+.5)*16777216)
			writeu32(rough,at,4278190080+floor(clamp(r,.18,.80)*255+.5)*65793)
			-- A whole row is more than one frame should pay for.
			if pause and i%16==15 then pause() end
		end
	end
	slopes(relief,normal,side,side/256*.62,pause)
	return {ColorMap=halved(color,side),NormalMap=normal,RoughnessMap=rough}
end

-- His teeth. The shape of each is the sculptor's and so is most of the colour. This is what
-- years have done to the outside of it: a crust where the gum was, cracks up and down,
-- stripes of brown, pits. All of it is dull, but for one line where the wet runs.
function Hide.mouth(side,pause)
	local random=dice(977)
	local rough_,stain,fine=field(random,64,14),field(random,56,4),field(random,120,60)
	local size=side*side*4
	local color,normal,rough,relief=buffer.create(size),buffer.create(size),buffer.create(size),buffer.create(size)
	local sorts={}
	for i=1,Hide.Sorts*Hide.Ranks do
		sorts[i]={wet=random(-.62,.62),bend=random(-.25,.25),from=random(-.05,.25),to=random(.62,1.1),
			crack=random(-.7,.7),lean=random(-.3,.3),crack2=random(-.8,.8),crust=random(.16,.46),pit=random(-.6,.6),low=random(.35,.85),deep=random(.05,.13),swing=random(0,6)}
	end
	for j=0,side-1 do
		local y=(j+.5)/side
		for i=0,side-1 do
			local x,at=(i+.5)/side,(j*side+i)*4
			local h,r,red,green,blue,cover=0,Hide.Black,0,0,0,1
			if y<Hide.Strip then
				local across,down=x*Hide.Sorts,y/Hide.Strip*Hide.Ranks
				local row=sorts[floor(down)*Hide.Sorts+floor(across)+1]
				-- Across the front of it, and up from the gum.
				local u,f=(across%1-.5)/.40,(down%1-.04)/.86
				local a,b,g=rough_(x,y),stain(x,y),fine(x,y)
				local line=smooth(.115,.035,abs(u-row.wet-row.bend*sin(f*4+row.swing)))*smooth(row.from-.05,row.from+.05,f)*(1-smooth(row.to-.05,row.to+.05,f))
				line*=smooth(-.75,-.35,a)
				local crack=max(smooth(.040,.008,abs(u-row.crack-row.lean*(f-.5)-.05*a))*smooth(-.4,.1,b),.7*smooth(.035,.006,abs(u-row.crack2+row.lean*(f-.4)-.04*a))*smooth(0,.4,-b))
				local crust=smooth(row.crust+.05,row.crust-.09,f+.10*a+.05*g)
				local p,q=u-row.pit,(f-row.low)*2.4
				local pit=smooth(row.deep,row.deep*.45,sqrt(p*p+q*q)+.03*a)
				h=.30*a+.20*g-.9*crack+crust*(.9+.9*a+.5*g)-1.5*pit+.55*line
				r=.66+.10*a+.05*g+.20*crust+.10*pit
				r+=(.17-r)*line*(1-.6*crust)
				-- Brown in the stripes and in the crust, black in what has gone through.
				local brown=smooth(.05,.75,b+.25*a)*.42
				cover=max(brown,.62*crust,.80*crack,.92*pit)
				red,green,blue=.050,.031,.014
				if crust*.62>=cover-.02 then red,green,blue=.060,.050,.026 end
				if crack*.8>=cover-.02 or pit*.92>=cover-.02 then red,green,blue=.012,.008,.005 end
			end
			writef32(relief,at,h)
			writeu32(color,at,rgb(root(red),root(green),root(blue))-4278190080+floor(clamp(cover,0,1)*255+.5)*16777216)
			writeu32(rough,at,4278190080+floor(clamp(r,.15,.92)*255+.5)*65793)
			if pause and i%32==31 then pause() end
		end
	end
	slopes(relief,normal,side,side/256*.55,pause)
	return {ColorMap=color,NormalMap=normal,RoughnessMap=rough}
end

-- What room it needs, for Canvases. The colour is half as fine as the rest. The mouth first: it
-- is small, and what is behind his teeth has to be black.
function Hide.pictures(touch)
	local share=if touch then 2 else 1
	local m,n=Hide.Mouth//share,Hide.side//share
	return {{name="Teeth",maps={ColorMap={m,m},NormalMap={m,m},RoughnessMap={m,m}}},
		{name="Hide",maps={ColorMap={n//2,n//2},NormalMap={n,n},RoughnessMap={n,n}}}}
end

-- One set for the whole client. Whoever asks first paints, the rest wait.
local held,finish={},{}
local users,state=0,"none"
local function clear()
	for _,made in finish do made:Destroy() end
	table.clear(finish)
	for name,images in held do Canvases.give(name,images) end
	table.clear(held)
	state="none"
end
local function paint(row,render)
	-- Saved with the place, out of uploaded pictures. Then there is nothing to paint.
	local ours=Canvases.kept(row.name)
	if ours then finish[row.name]=ours:Clone() return end
	local asset=game:GetService("AssetService")
	local run=game:GetService("RunService")
	local last=os.clock()
	local function pause()
		if os.clock()-last>.0012 then
			run.Heartbeat:Wait()
			last=os.clock()
		end
	end
	local images=assert(Canvases.take(row.name,row.maps),"No room for a skin map")
	held[row.name]=images
	local content={}
	for key,rgba in render(images.NormalMap.Size.X,pause) do
		pause()
		local n=math.sqrt(buffer.len(rgba)/4)
		Canvases.fill(images[key],rgba,n,n,pause)
		content[key]=Content.fromObject(images[key])
	end
	local made=asset:CreateSurfaceAppearanceAsync(content)
	made.Name=row.name
	-- Without this a colour map takes the place of the painted vertices, and the whole
	-- body comes out in the one colour.
	made.AlphaMode=Enum.AlphaMode.Overlay
	finish[row.name]=made
end

-- Yields. A refusal leaves the vertex colours and a faint shine, which hold up.
function Hide.apply(rig)
	if rig.closed or rig.maps then return end
	rig.maps=true
	users+=1
	while state=="busy" do task.wait(.1) end
	if state=="none" then
		state="busy"
		local touch=game:GetService("UserInputService").PreferredInput==Enum.PreferredInput.Touch
		-- They are near three megabytes. Where there is less room Canvases has a quarter of that.
		-- One that is not to be had does not take the other with it.
		local refused
		for i,row in Hide.pictures(touch) do
			local ok,why=pcall(paint,row,if i==1 then Hide.mouth else Hide.render)
			if ok then continue end
			if held[row.name] then Canvases.give(row.name,held[row.name]) held[row.name]=nil end
			refused=refused or row.name.." / "..tostring(why)
		end
		if refused then warn("[BLACKOUT] Husk skin / "..refused) end
		if next(finish) then state="done" else
			clear()
			state="refused"
		end
	end
	if rig.closed or state~="done" then
		if rig.closed and users==0 and state=="done" then clear() end
		return
	end
	for _,part in rig.parts do
		local ours=finish[if part.Name=="HuskTeeth" then "Teeth" else "Hide"]
		if ours and part:IsA("MeshPart") and not part:FindFirstChildOfClass("SurfaceAppearance") then
			part.Reflectance=0
			ours:Clone().Parent=part
		end
	end
	rig.model:SetAttribute("Skinned",true)
end
function Hide.release(rig)
	if not rig.maps then return end
	rig.maps=nil
	users-=1
	if users==0 and state=="done" then clear() end
end
return Hide
