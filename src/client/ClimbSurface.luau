--!nonstrict
--!native
--!optimize 2
-- What the things in the building and in The Climb are made of. Twenty odd surfaces, painted once on each
-- client and shared by everything that is made of them.
--
-- The models carry their own colour in their vertices, and that is most of what is
-- seen. A SurfaceAppearance whose AlphaMode is Overlay leaves that paint alone wherever
-- its ColorMap is clear, so a ColorMap in here is only what lies ON the paint: chips,
-- rust, grit, scratches, water marks. The rest is relief, shine and metal, and shine is
-- what makes a thing real in the dark. Wet and dry are never near each other in here.
--
-- Most tiles cover four studs. Wall and Slab, the plaster and the floors of the building,
-- cover eight, and OldTile covers six.
-- All of it wraps, and nothing in it is so big or so odd that the eye finds it again on
-- the next tile. What is big and odd is the sculptor's to paint.
--
--   render(kind, side, pause)   the maps of one of them, as buffers. No engine needed
--   dress(part)   give a part with a Surface on it what it is made of, now or as soon
--                 as there is any. undress(part) forgets it
--   begin(urgent), release()   paint them, in the background; let go of them all
--   pictures(touch)   what room all of it needs, for Canvases
local Canvases=require(script.Parent.Canvases)
local Surface={}
local floor,abs,sin,cos,min,max,sqrt,clamp=math.floor,math.abs,math.sin,math.cos,math.min,math.max,math.sqrt,math.clamp
local readf32,writef32,writeu32=buffer.readf32,buffer.writef32,buffer.writeu32
local TAU=math.pi*2

-- In the order they are met: the walls and the floor one comes out of the lift into, what
-- stands on them, then the small things. What only the lift is made of comes last, it is
-- an hour away.
Surface.names={"Paint","Wall","Slab","OldTile","Steel","Concrete","Rust","Water","Enamel","Cast",
	"Galv","Cloth","Grease","Rubber","Tread","Brass","Glass","Prism","Paper","Wood","Tar","Skin","Tile","Plastic"}
-- Twice as sharp as the others. Everything that is ever a hand's width from the face.
Surface.near={Paint=true,Steel=true,Tread=true,Tar=true,Rust=true,Cast=true,Concrete=true,Cloth=true,Tile=true,Wall=true,Slab=true,OldTile=true}
-- What has metal in it. A metal map of the others would be black all over.
Surface.metal={Paint=true,Steel=true,Enamel=true,Rust=true,Cast=true,Galv=true,Tread=true,Brass=true}
-- What nobody can tell from the whole at a half of its size, or a quarter: soft dullness, metal
-- that is only in a scratch, and tar, which has one colour. tests/Canvases.luau measures them.
Surface.coarse={
	Slab={RoughnessMap=2},Concrete={RoughnessMap=2},Cloth={RoughnessMap=2},Paper={RoughnessMap=2},Rubber={RoughnessMap=2},
	Rust={RoughnessMap=2,MetalnessMap=2},Cast={RoughnessMap=2,MetalnessMap=2},Tar={ColorMap=4,RoughnessMap=2},
	Paint={MetalnessMap=2},Enamel={MetalnessMap=2},
	Water={NormalMap=2},Glass={NormalMap=2},Galv={NormalMap=2},Plastic={NormalMap=2},
}
-- What a part is until its maps are there, and for good if they never come. level is
-- how much of it is left out for the light to go through.
Surface.plain={
	Wall={Enum.Material.Plaster},Slab={Enum.Material.Concrete},OldTile={Enum.Material.CeramicTiles},
	Paint={Enum.Material.SmoothPlastic},Steel={Enum.Material.Metal},Rust={Enum.Material.CorrodedMetal},Galv={Enum.Material.Metal},
	Cast={Enum.Material.Metal},Tread={Enum.Material.Metal},Concrete={Enum.Material.Concrete},Tile={Enum.Material.SmoothPlastic},
	Rubber={Enum.Material.Rubber},Grease={Enum.Material.SmoothPlastic},Brass={Enum.Material.Metal},Glass={Enum.Material.Glass,.62},Prism={Enum.Material.Glass,.45},
	-- It burns, unless it is over a lamp of the set that does not.
	Lamp={Enum.Material.Neon},Enamel={Enum.Material.SmoothPlastic},Cloth={Enum.Material.Fabric},Plastic={Enum.Material.SmoothPlastic,.42},
	Paper={Enum.Material.Cardboard},Wood={Enum.Material.Wood},Tar={Enum.Material.SmoothPlastic},Skin={Enum.Material.SmoothPlastic},
	Water={Enum.Material.Glass,.16},
	-- The road and the rough edges of its hollows share the native grit even
	-- when there is no memory left for an editable image at the end of the ride.
	Asphalt={Enum.Material.Asphalt},
}

-- Making noise ------------------------------------------------------------------------
-- The same numbers on every machine.
local function dice(seed)
	seed=seed*7919%2147483646+1
	return function(a,b)
		seed=(seed*16807)%2147483647
		return a+(b-a)*seed/2147483647
	end
end
local function smooth(a,b,x)
	local t=(x-a)/(b-a)
	if t<=0 then return 0 elseif t>=1 then return 1 end
	return t*t*(3-2*t)
end
local function mix(a,b,t) return a+(b-a)*t end

-- A sum of soft noises that wrap. rows is {across, down, weight, ...}: how many lumps
-- there are to a tile each way. It comes out with the middle at 0 and nearly all of
-- it inside 1, whatever went into it. Cubic, because a crease in the noise is a
-- crease in the steel.
local function field(side,seed,rows,pause)
	local out=buffer.create(side*side*4)
	local w0,w1,w2,w3=table.create(side),table.create(side),table.create(side),table.create(side)
	local at=table.create(side)
	local function taps(n)
		for i=0,side-1 do
			local x=(i+.5)/side*n
			local c=floor(x)
			local t=x-c
			local s=1-t
			at[i+1]=c
			w0[i+1],w1[i+1],w2[i+1],w3[i+1]=s*s*s/6,(3*t*t*t-6*t*t+4)/6,(3*s*s*s-6*s*s+4)/6,t*t*t/6
		end
	end
	local power=0
	for r=1,#rows,3 do
		local nx,ny,weight=min(rows[r],side/2),min(rows[r+1],side/2),rows[r+2]
		local random=dice(seed*31+r)
		local lines=buffer.create(side*ny*4)
		taps(nx)
		local cell=table.create(nx)
		for j=0,ny-1 do
			for i=1,nx do cell[i]=random(-1,1)*weight end
			local line=j*side
			for i=1,side do
				local c=at[i]
				writef32(lines,(line+i-1)*4,cell[(c-1)%nx+1]*w0[i]+cell[c%nx+1]*w1[i]+cell[(c+1)%nx+1]*w2[i]+cell[(c+2)%nx+1]*w3[i])
			end
		end
		taps(ny)
		for j=0,side-1 do
			local c=at[j+1]
			local a,b,d,e=w0[j+1],w1[j+1],w2[j+1],w3[j+1]
			local la,lb,ld,le=(c-1)%ny*side*4,c%ny*side*4,(c+1)%ny*side*4,(c+2)%ny*side*4
			local line=j*side*4
			for i=0,side*4-4,4 do
				writef32(out,line+i,readf32(out,line+i)+readf32(lines,la+i)*a+readf32(lines,lb+i)*b+readf32(lines,ld+i)*d+readf32(lines,le+i)*e)
			end
			if pause and j%64==63 then pause() end
		end
	end
	for k=0,side*side*4-4,28 do
		local v=readf32(out,k)
		power+=v*v
	end
	local gain=.42/sqrt(power/(side*side/7))
	for k=0,side*side*4-4,4 do writef32(out,k,readf32(out,k)*gain) end
	if pause then pause() end
	return out
end
-- Nothing in it bigger than a pixel.
local function grain(side,seed)
	local out,random=buffer.create(side*side*4),dice(seed)
	for k=0,side*side*4-4,4 do writef32(out,k,random(-1,1)) end
	return out
end
-- Crystals. How far it is to the nearest edge, in cells, and which of them this is.
local function crystals(side,seed,n,pause)
	local edge,which=buffer.create(side*side*4),buffer.create(side*side*4)
	local random=dice(seed)
	local px,py,id=table.create(n*n),table.create(n*n),table.create(n*n)
	for i=1,n*n do px[i],py[i],id[i]=random(.06,.94),random(.06,.94),random(-1,1) end
	for j=0,side-1 do
		local y=(j+.5)/side*n
		local cj=floor(y)
		for i=0,side-1 do
			local x=(i+.5)/side*n
			local ci=floor(x)
			local one,two,mine=9,9,0
			for dj=-1,1 do
				local row=(cj+dj)%n*n
				for di=-1,1 do
					local k=row+(ci+di)%n+1
					local a,b=ci+di+px[k]-x,cj+dj+py[k]-y
					local d=a*a+b*b
					if d<one then two,one,mine=one,d,id[k] elseif d<two then two=d end
				end
			end
			local k=(j*side+i)*4
			writef32(edge,k,sqrt(two)-sqrt(one))
			writef32(which,k,mine)
		end
		if pause and j%16==15 then pause() end
	end
	return edge,which
end
-- Bowls, blisters and beads: count of them, from one size to another in 512ths of a
-- tile, most of them small. 1 in the middle of one and 0 where there is none.
local function bowls(side,seed,count,low,high,long)
	local out,random=buffer.create(side*side*4),dice(seed)
	local k=side/512
	for _=1,count do
		local x,y=random(0,side),random(0,side)
		local t=random(0,1)
		local r=max(.8,(low+(high-low)*t*t*t)*k)
		local tall=r*(long or 1)*random(.85,1.2)
		local lean=random(-.4,.4)
		local h=random(.55,1)
		for j=floor(y-tall),floor(y+tall)+1 do
			for i=floor(x-r*1.4),floor(x+r*1.4)+1 do
				local b=(j+.5-y)/tall
				local a=(i+.5-x)/r-lean*b
				local d=1-a*a-b*b
				if d>0 then
					local at=(j%side*side+i%side)*4
					d*=h
					if d>readf32(out,at) then writef32(out,at,d) end
				end
			end
		end
	end
	return out
end
-- Hairs: scratches, cracks, fibre and strands. turn is the way most of them go, in
-- turns of a circle, stray is how far they may be from it and bend how much they curl.
local function hairs(side,seed,count,short,long,turn,stray,bend,pause)
	local out,random=buffer.create(side*side*4),dice(seed)
	local k=side/512
	for n=1,count do
		local x,y=random(0,side),random(0,side)
		local a=(turn+random(-stray,stray)*random(0,1))*TAU
		local curl=random(-bend,bend)/k
		local steps=floor(random(short,long)*k)
		local deep=random(.3,1)
		deep*=deep*deep
		local dx,dy=cos(a),sin(a)
		for s=0,steps do
			local t=s/max(1,steps)
			local h=deep*min(1,6*t*(1-t)+.1)
			-- Shared between the two pixels it runs between, so it is one line and not stairs.
			local fx,fy=floor(x-.5),floor(y-.5)
			local u,v=x-.5-fx,y-.5-fy
			for q=0,3 do
				local i,j=q%2,q//2
				local w=h*(if i==1 then u else 1-u)*(if j==1 then v else 1-v)*1.35
				local at=((fy+j)%side*side+(fx+i)%side)*4
				if w>readf32(out,at) then writef32(out,at,w) end
			end
			x+=dx
			y+=dy
			if curl~=0 then
				a+=curl
				dx,dy=cos(a),sin(a)
			end
		end
		if pause and n%64==0 then pause() end
	end
	return out
end

-- What more than one of them is made with, made once.
-- One bank to a size: the fine ones and the others take turns on the way through the list.
local banks={}
local shelf={
	-- Weather, cloud, breakage, grit. Two of each, that have nothing to do with each other.
	sky=function(s,p) return field(s,3,{5,5,.38,9,9,.5,16,16,.42},p) end,
	air=function(s,p) return field(s,5,{8,8,.36,13,13,.5,23,23,.44,41,41,.26},p) end,
	cloud=function(s,p) return field(s,7,{11,11,.44,19,19,.44,35,35,.32,67,67,.2},p) end,
	smoke=function(s,p) return field(s,11,{10,10,.5,21,21,.42,43,43,.34,87,87,.22},p) end,
	broken=function(s,p) return field(s,13,{19,19,.4,39,39,.42,79,79,.4,157,157,.32},p) end,
	torn=function(s,p) return field(s,17,{23,23,.4,47,47,.45,93,93,.42,187,187,.32},p) end,
	lumps=function(s,p) return field(s,19,{71,71,.5,119,119,.5},p) end,
	bumps=function(s,p) return field(s,23,{101,101,.45,173,173,.55},p) end,
	grit=function(s) return grain(s,29) end,
	-- Long one way: along the tile, and down it.
	drawn=function(s,p) return field(s,31,{3,256,.55,7,200,.4,13,120,.3},p) end,
	runs=function(s,p) return field(s,37,{37,2,.4,64,3,.5,111,5,.42},p) end,
	score=function(s,p) return hairs(s,41,560,8,150,0,.5,.0007,p) end,
	bead=function(s) return bowls(s,43,760,1.1,6.2,1.15) end,
	pit=function(s) return bowls(s,47,1500,.9,4.2) end,
}
local function get(side,name,pause)
	local bank=banks[side]
	if not bank then bank={} banks[side]=bank end
	local b=bank[name]
	if not b then
		b=shelf[name](side,pause)
		bank[name]=b
	end
	return b
end

-- What they are -------------------------------------------------------------------------
-- Each gets what it is made with and gives back a pixel at a time:
--   height in pixels of a 512 tile, then r, g, b and how much of that covers the paint,
--   then how rough it is, then how much of it is metal
-- k is the pixel, in bytes into anything in the bank. k2 and k3 are the same place in
-- the same noise somewhere else on the tile, turned over, so one noise does for three.
local make={}

-- Gloss, put on with a brush over the last lot, and kicked for fifty years. It is glass
-- where it is whole, chalk where the weather has had it, and it goes in flakes: primer
-- first, and steel in the middle of that, and the steel is brown.
function make.Paint(get)
	local sky,cloud,broken,torn,bumps,lumps=get("sky"),get("cloud"),get("broken"),get("torn"),get("bumps"),get("lumps")
	local smoke,grit,runs,score,air,bead=get("smoke"),get("grit"),get("runs"),get("score"),get("air"),get("bead")
	return function(k,k2,k3)
		local where=readf32(sky,k)
		local lay=readf32(runs,k)
		local g=readf32(grit,k)
		local h=.20*readf32(lumps,k)+.24*readf32(bumps,k)+.14*lay+.30*readf32(cloud,k2)
		-- Chips come in crowds, and where there are most the primer is long gone.
		local flake=readf32(cloud,k)*.52+where*.34+readf32(broken,k)*.60+readf32(torn,k2)*.34
		local gone=smooth(.80,.83,flake)
		local steel=smooth(.88,.93,flake)
		local lip=smooth(.70,.80,flake)*(1-gone)
		h+=.7*lip-1.5*gone-.6*steel
		local line=readf32(score,k)
		h-=.35*line
		-- Chalk where it is weathered, a skin of dirt that has run, and nothing else.
		local dull=smooth(-.20,.55,readf32(air,k)*.8+.4*readf32(smoke,k3)+.25*lay)
		local soot=smooth(-.05,1.0,readf32(cloud,k3)*.65+lay*.55+readf32(air,k2)*.45)
		local r,gr,b,a=.055,.046,.036,.42*soot+.05*max(0,g)*dull+.10*lip
		local rough=.16+.40*dull+.05*g*dull+.08*soot
		local metal=0
		if line>.05 then
			local w=line*.55
			r,gr,b,a=mix(r,.46,w),mix(gr,.44,w),mix(b,.40,w),max(a,w*.7)
			rough+=.10*w
		end
		if gone>0 then
			local rust=smooth(-.35,.35,readf32(torn,k3)+.35*g+.3*readf32(cloud,k))
			-- Red lead, then brown steel.
			local pr,pg,pb=.30+.04*g,.135+.03*g,.090
			local sr,sg,sb=mix(.20,.235+.06*g,rust),mix(.195,.125+.035*g,rust),mix(.19,.060,rust)
			r,gr,b=mix(r,mix(pr,sr,steel),gone),mix(gr,mix(pg,sg,steel),gone),mix(b,mix(pb,sb,steel),gone)
			a=max(a,gone*.94)
			rough=mix(rough,mix(.72,mix(.36,.88,rust),steel),gone)
			metal=gone*steel*(1-rust)*.9
			h+=gone*steel*rust*(.4*readf32(torn,k)+.25*g)
		end
		-- The brown runs out of them a little way, and water has come down over all of it.
		local weep=smooth(.62,.80,flake)*(1-gone)*smooth(-.1,.7,lay+.2)
		r,gr,b,a=mix(r,.21,weep),mix(gr,.105,weep),mix(b,.045,weep),max(a,.55*weep)
		local wet=smooth(.40,.54,readf32(runs,k2)*.62+readf32(air,k3)*.50+readf32(smoke,k)*.12)
		local drop=readf32(bead,k2)*(1-wet)*smooth(.0,.5,readf32(sky,k2)+.35)
		if wet>0 then
			rough=mix(rough,.055,wet)
			a=mix(a,max(a,.30),wet)
			h=mix(h,h*.45+.8,wet)
		end
		if drop>0 then
			h+=1.7*sqrt(drop)
			rough=mix(rough,.045,smooth(0,.12,drop))
		end
		return h,r,gr,b,a,rough,metal
	end
end

-- Bare plate. Rolled one way, blue-black where the scale is still on it, scored by
-- everything that has gone past, and somebody has wiped it down with an oily rag.
function make.Steel(get)
	local sky,air,cloud,broken,torn,drawn=get("sky"),get("air"),get("cloud"),get("broken"),get("torn"),get("drawn")
	local grit,score=get("grit"),get("score")
	return function(k,k2,k3)
		local line,g=readf32(drawn,k),readf32(grit,k)
		local fine=line*.7+g*.35
		local cut=.8*readf32(score,k)+.5*readf32(score,k2)
		local scale=smooth(.16,.30,readf32(cloud,k)*.75+readf32(broken,k)*.42+readf32(sky,k)*.4-.12)
		local oil=smooth(-.05,.42,readf32(air,k)+.35*readf32(cloud,k2)+.22*line)
		local h=.20*fine*(1-.6*scale)+.55*scale+.10*readf32(torn,k)*scale-.5*cut
		local rough=.33+.10*fine+.05*g
		local r,gr,b,a=.10,.105,.115,.10*max(0,-line)
		-- Scale is glassy and dark, and cracks off in plates.
		r,gr,b,a=mix(r,.070,scale),mix(gr,.076,scale),mix(b,.092,scale),mix(a,.52,scale)
		rough=mix(rough,.50+.10*readf32(torn,k),scale)
		rough=mix(rough,.15+.05*abs(line),oil*.62)
		a=max(a,oil*.16)
		local bright=clamp(cut,0,1)
		if bright>.05 then
			r,gr,b,a=mix(r,.74,bright),mix(gr,.75,bright),mix(b,.76,bright),mix(a,.66,bright)
			rough=mix(rough,.24,bright)
		end
		local metal=mix(.96,.62,scale)
		-- Freckles, where the oil is not.
		local fox=smooth(.66,.95,readf32(torn,k3)*.72+readf32(cloud,k3)*.50+.20*g-.35*oil)
		if fox>0 then
			local deep=.5+.5*readf32(broken,k2)
			r,gr,b,a=mix(r,.14+.17*deep+.07*g,fox),mix(gr,.080+.085*deep+.04*g,fox),mix(b,.045+.02*deep,fox),mix(a,.86,fox)
			rough,metal=mix(rough,.86,fox),mix(metal,.1,fox)
			h+=.35*fox+.2*g*fox
		end
		return h,r,gr,b,a,rough,metal
	end
end

-- Chequer plate. Bars in pairs that take turns, thirty two to a tile. What boots reach
-- is polished, and what they do not is full of what was on the boots.
function make.Tread(get,side)
	local sky,air,cloud,broken,torn,drawn=get("sky"),get("air"),get("cloud"),get("broken"),get("torn"),get("drawn")
	local grit,score,bumps=get("grit"),get("score"),get("bumps")
	local n=20
	return function(k,k2,k3,x,y)
		-- Two lozenges to a square, one lying each way, on a lattice of forty five degrees.
		local a,b=(x+y)*n,(x-y)*n
		local ia,ib=floor(a),floor(b)
		local u,v=a-ia-.5,b-ib-.5
		if (ia+ib)%2==1 then u,v=v,u end
		local g=readf32(grit,k)
		local wander=.05*readf32(broken,k)
		-- A lens with blunt ends: long in u and thin in v.
		local lens=1-(u*u*4.9+v*v*46)+wander
		local bar=smooth(0,.62,lens)
		local worn=smooth(-.45,.75,readf32(sky,k)+.55*readf32(cloud,k)+.2*readf32(broken,k2))
		local cut=readf32(score,k)
		local h=3.8*bar-.75*bar*bar*worn+.16*readf32(bumps,k)+.10*g*(1-bar)-.35*cut*bar+.35*readf32(torn,k)*(1-bar)
		local dirt=(1-bar)*smooth(-.7,.45,readf32(air,k)+.55*readf32(torn,k)+.2*g)
		local crown=smooth(.40,.90,bar)*(.45+.55*worn)
		local wet=(1-bar)*smooth(.30,.42,readf32(air,k2)+.25*readf32(cloud,k3))
		local r,gr,bl,al=.058+.02*g,.050+.018*g,.040+.012*g,.74*dirt
		local rough=mix(.44+.08*g,.86+.06*g,dirt)
		local metal=mix(.86,.04,dirt)
		-- Rust in the angle at the foot of each bar.
		local foot=smooth(0,.25,bar)*(1-smooth(.3,.7,bar))*smooth(-.1,.6,readf32(cloud,k2)+.4*readf32(torn,k2))
		r,gr,bl,al=mix(r,.27,foot),mix(gr,.125,foot),mix(bl,.055,foot),max(al,foot*.8)
		rough,metal=mix(rough,.88,foot),mix(metal,.1,foot)
		r,gr,bl,al=mix(r,.80,crown),mix(gr,.80,crown),mix(bl,.78,crown),mix(al,.72,crown)
		rough=mix(rough,.20+.09*readf32(drawn,k)+.05*g+.12*cut,crown)
		metal=mix(metal,1,crown)
		if wet>0 then
			rough=mix(rough,.045,wet)
			al=mix(al,max(al,.40),wet)
			r,gr,bl=mix(r,.030,wet),mix(gr,.028,wet),mix(bl,.024,wet)
			metal*=1-wet
			-- It lies flat, whatever is under it.
			h=mix(h,.75,wet)
		end
		return h,r,gr,bl,al,rough,metal
	end
end

-- His. Hair and something that was hair, laid on wet and pulled. It is all one way and
-- never straight, and it is black, and it shines like the inside of a mouth.
function make.Tar(get,side,pause)
	local air,cloud,broken,torn,bumps,sky=get("air"),get("cloud"),get("broken"),get("torn"),get("bumps"),get("sky")
	local strand=field(side,211,{13,2,.40,29,3,.55,53,4,.55,97,6,.36},pause)
	local fibre=hairs(side,223,520,80,340,.25,.07,.005,pause)
	local bead=bowls(side,227,300,1.6,8,1.7)
	local N=side
	return function(k,k2,k3,x,y)
		-- It wanders sideways as it comes down.
		local push=.034*readf32(sky,k)+.020*readf32(cloud,k)+.004*readf32(broken,k)
		local i,j=floor((x+push)%1*N),floor(y*N)
		local s=readf32(strand,(j*N+i)*4)
		local rope=max(0,1-abs(s)*1.25)
		local thick=smooth(-.6,.6,readf32(air,k)+.45*readf32(cloud,k2))
		local f,drop=readf32(fibre,k),readf32(bead,k)
		local h=(3.4*rope*rope+2.2*s)*(1-.55*thick)+3.2*thick+.9*readf32(cloud,k)+.8*f+2.6*sqrt(drop)*(.3+.7*thick)
		-- Drying at the edges of the thin places, and only there.
		local dry=smooth(.10,.62,readf32(air,k2)+.4*readf32(torn,k)-.6*thick)*(1-smooth(0,.2,drop))
		local rough=.115+.07*abs(s)+.03*readf32(bumps,k)-.05*thick
		rough=mix(rough,.55+.12*readf32(torn,k),dry)
		local brown=dry*.55+.18*f
		return h,mix(.012,.062,brown),mix(.010,.042,brown),mix(.009,.029,brown),.66,rough,0
	end
end

-- Three sizes of it. Country, then scabs with an edge that lifts, then powder. Nothing
-- on it shines but where something has rubbed it down to the steel again.
function make.Rust(get,side,pause)
	local sky,air,cloud,smoke,broken,torn=get("sky"),get("air"),get("cloud"),get("smoke"),get("broken"),get("torn")
	local grit,pit,bumps=get("grit"),get("pit"),get("bumps")
	return function(k,k2,k3)
		local g,t=readf32(grit,k),readf32(torn,k)
		local land=readf32(cloud,k)*.62+readf32(sky,k)*.38
		local plate=readf32(smoke,k)*.62+readf32(broken,k)*.44+.16*t+.05*g
		-- Two layers of scab, one over the other, that end in crumbs.
		local one=smooth(.02,.14,plate+.25*land)
		local two=smooth(.40,.50,plate+.30*land)
		local foot=smooth(-.14,.03,plate+.25*land)*(1-one)+smooth(.30,.41,plate+.30*land)*(1-two)*one
		local hole=readf32(pit,k)*smooth(-.1,.5,readf32(cloud,k3)+.2)
		local h=.85*one+1.35*two+.62*t+.46*readf32(bumps,k)+.34*g-1.7*hole*hole
		-- Fresh is orange and old is nearly black.
		local old=clamp(.56+.50*readf32(cloud,k2)+.34*t+.22*two-.16*one+.16*g,0,1)
		local r,gr,b=mix(.36,.105,old),mix(.180,.062,old),mix(.075,.042,old)
		local bloom=smooth(.35,1.05,readf32(torn,k3)*.8+.45*readf32(air,k)+.35*g)
		r,gr,b=mix(r,.50,bloom*.6),mix(gr,.265,bloom*.6),mix(b,.105,bloom*.6)
		local dark=max(foot*.45,hole*.7)
		r,gr,b=r*(1-dark)+.025*g,gr*(1-dark)+.015*g,b*(1-dark)
		local rough=.88+.07*t+.05*g
		local metal=0
		-- And there is water in it, that it will not let go of.
		local damp=smooth(.16,.46,readf32(air,k2)*.62+readf32(cloud,k3)*.40+.08*t)
		r,gr,b=r*(1-.38*damp),gr*(1-.42*damp),b*(1-.42*damp)
		rough=mix(rough,.40+.06*t+.05*g,damp)
		local rub=smooth(.70,.95,readf32(air,k3)*.7+readf32(broken,k3)*.55+.2*two)
		if rub>0 then
			r,gr,b=mix(r,.25,rub),mix(gr,.20,rub),mix(b,.175,rub)
			rough,metal=mix(rough,.38,rub),.75*rub
		end
		return h,r,gr,b,.66+.16*old*one+.1*bloom,rough,metal
	end
end

-- Dipped in zinc, and every crystal in it lies its own way. White where it has been wet.
function make.Galv(get,side,pause)
	local air,cloud,torn,broken=get("air"),get("cloud"),get("torn"),get("broken")
	local grit,score,bumps=get("grit"),get("score"),get("bumps")
	local edge,which=crystals(side,307,38,pause)
	return function(k,k2,k3,x,y)
		local id,e,g=readf32(which,k),readf32(edge,k),readf32(grit,k)
		-- Feathers across it, at whatever angle it froze.
		local a=id*9.7
		local comb=sin((x*cos(a)+y*sin(a))*TAU*150)*smooth(0,.35,e)
		local h=.16*id+.05*comb-.16*(1-smooth(0,.10,e))+.12*readf32(bumps,k)+.25*readf32(cloud,k)
		local tone=.46+.20*id+.05*comb+.03*g
		local rough=.30+.16*id+.05*comb+.04*g
		local r,gr,b,al=tone*.97,tone,tone*1.02,.42
		local metal=.94
		local white=.8*smooth(.46,1.0,readf32(air,k)*.5+readf32(cloud,k)*.45+readf32(torn,k)*.45)
		r,gr,b,al=mix(r,.60+.06*g,white),mix(gr,.62+.06*g,white),mix(b,.61+.06*g,white),mix(al,.55,white)
		rough,metal=mix(rough,.80,white),mix(metal,.25,white)
		h+=white*(.45+.35*readf32(torn,k2))
		local cut=readf32(score,k)
		h-=.35*cut
		r,gr,b,al=mix(r,.78,cut),mix(gr,.79,cut),mix(b,.80,cut),mix(al,.6,cut)
		rough=mix(rough,.24,cut)
		-- And brown at last, in the scratches first.
		local brown=smooth(.70,1.0,readf32(cloud,k3)*.62+readf32(torn,k3)*.60+.4*cut+.15*g)
		local deep=.5+.5*readf32(broken,k)
		r,gr,b,al=mix(r,.15+.16*deep+.06*g,brown),mix(gr,.085+.085*deep+.03*g,brown),mix(b,.045+.02*deep,brown),mix(al,.85,brown)
		rough,metal=mix(rough,.85,brown),mix(metal,.05,brown)
		local dirt=smooth(.1,.9,readf32(cloud,k2)*.7+readf32(air,k3)*.4)*.35*(1-brown)
		r,gr,b=mix(r,.08,dirt),mix(gr,.075,dirt),mix(b,.065,dirt)
		rough=mix(rough,.7,dirt)
		return h,r,gr,b,al,rough,metal
	end
end

-- Iron that was poured into sand. You could strike a match on it.
function make.Cast(get)
	local air,cloud,broken,torn,lumps,bumps=get("air"),get("cloud"),get("broken"),get("torn"),get("lumps"),get("bumps")
	local grit,pit=get("grit"),get("pit")
	return function(k,k2,k3)
		local g=readf32(grit,k)
		local sand=.95*readf32(lumps,k)+.75*readf32(bumps,k2)
		local hole=readf32(pit,k2)*.9
		local h=sand+.7*readf32(broken,k)+.8*readf32(cloud,k)+.24*g-1.8*hole
		local low=smooth(.35,-.85,sand+.5*readf32(broken,k))
		local oil=smooth(-.05,.55,readf32(air,k)+.35*readf32(cloud,k2))
		-- High places have been handled. Low ones have soot and old oil in them.
		local high=smooth(.55,1.35,sand+.5*readf32(cloud,k3))
		local r,gr,b,a=.042+.012*g,.038+.010*g,.033,.62*low+.4*hole
		local rough=mix(.66+.07*g,.36,oil*(.45+.55*low))
		local metal=mix(.55,.12,low)
		r,gr,b,a=mix(r,.46,high),mix(gr,.45,high),mix(b,.43,high),mix(a,.42,high)
		rough,metal=mix(rough,.33+.05*g,high),mix(metal,.92,high)
		local rust=smooth(.50,.95,readf32(torn,k3)*.6+readf32(cloud,k3)*.6+.15*g-.4*oil)
		r,gr,b,a=mix(r,.25+.05*g,rust),mix(gr,.115+.03*g,rust),mix(b,.05,rust),mix(a,.72,rust)
		rough,metal=mix(rough,.90,rust),mix(metal,.05,rust)
		return h,r,gr,b,a,rough,metal
	end
end

-- Poured between boards. Their grain is in it, and the line where one was proud of the
-- next, and a hole for every bubble that was against the wood. Wet is a fifth as rough
-- as dry and half as light.
function make.Concrete(get,side,pause)
	local sky,air,cloud,smoke,broken,torn=get("sky"),get("air"),get("cloud"),get("smoke"),get("broken"),get("torn")
	local grit,runs,bumps=get("grit"),get("runs"),get("bumps")
	local wood=field(side,401,{2,96,.5,5,170,.55,9,256,.4},pause)
	local hole=bowls(side,409,820,.8,5.6,.85)
	local crack=hairs(side,419,26,90,260,.02,.5,.022,pause)
	local random=dice(421)
	local boards=7
	local proud,tone={},{}
	for i=1,boards do proud[i],tone[i]=random(-1,1),random(-1,1) end
	return function(k,k2,k3,x,y)
		local g=readf32(grit,k)
		local v=y*boards+.045*readf32(sky,k2)
		local n=floor(v)
		local t=v-n
		n%=boards
		local seam=smooth(.030,.008,t)+smooth(.970,.992,t)
		local face=readf32(wood,k)
		local h=1.3*proud[n+1]+.85*face+.45*readf32(torn,k)+.22*g+.5*readf32(broken,k2)
		-- Grout got out between them in some places and not in others.
		local fin=seam*readf32(cloud,k2)
		h+=if fin>0 then 2.2*fin else 2.8*fin
		local bubble=readf32(hole,k)*smooth(-.55,.15,readf32(smoke,k3)+.25*tone[n+1])
		local pock=smooth(.05,.35,bubble)
		h-=4.6*bubble
		local c=readf32(crack,k)
		h-=2.4*c
		-- Damp comes down it.
		local wet=smooth(-.06,.46,readf32(air,k)*.40+readf32(runs,k)*.52+readf32(cloud,k)*.26+readf32(torn,k2)*.10)
		local spot=.030*tone[n+1]
		local r,gr,b=.33+spot+.05*g,.325+spot+.05*g,.30+spot+.045*g
		local a=.16+.10*abs(face)+.10*max(0,readf32(torn,k3))
		-- Stones show where the skin has gone.
		local stone=smooth(.62,.80,readf32(broken,k3)*.7+readf32(cloud,k3)*.5)
		r,gr,b,a=mix(r,.24+.2*readf32(bumps,k),stone),mix(gr,.235+.19*readf32(bumps,k),stone),mix(b,.225+.17*readf32(bumps,k),stone),mix(a,.5,stone)
		h+=stone*(.9*readf32(bumps,k)-.5)
		local dark=max(pock*.85,c*.9,seam*.45*(1-smooth(-.2,.3,fin)))
		r,gr,b,a=mix(r,.035,dark),mix(gr,.033,dark),mix(b,.030,dark),mix(a,.86,dark)
		-- Lime, run down and dried.
		local lime=smooth(.72,1.05,readf32(runs,k2)*.62+readf32(smoke,k2)*.42+.1*g)*(1-dark)
		r,gr,b,a=mix(r,.62,lime),mix(gr,.61,lime),mix(b,.56,lime),mix(a,.5,lime)
		local rough=.90+.05*g+.04*face
		h+=lime*.5
		if wet>0 then
			-- It is seen by its shine. Any darker and the same stain would be on every tile.
			a=mix(a,max(a,.21),wet)
			r,gr,b=mix(r,.045,wet*.75),mix(gr,.044,wet*.75),mix(b,.040,wet*.75)
			rough=mix(rough,.17+.08*abs(face)+.05*g,wet)
			h=mix(h,h*.55,wet)
		end
		return h,r,gr,b,a,rough,0
	end
end

-- The upper half of the building. It was poured between boards and painted, twice, and the
-- paint has let go of it: it stands in flakes with a lip, and between them is the grey the
-- boards left. Fourteen boards to eight studs. Water has come down over all of it in long
-- films, never in spots.
function make.Wall(get,side,pause)
	local sky,air,cloud,smoke,broken,torn=get("sky"),get("air"),get("cloud"),get("smoke"),get("broken"),get("torn")
	local grit,bumps,lumps=get("grit"),get("bumps"),get("lumps")
	local wood=field(side,1501,{4,128,.5,9,200,.5,17,256,.4},pause)
	-- Long, thin at both ends, and no two of a length.
	local fall=bowls(side,1511,38,.9,5.2,44)
	local hole=bowls(side,1523,520,.8,4.4,.85)
	local crack=hairs(side,1531,13,120,420,.22,.5,.020,pause)
	local edge,which=crystals(side,1543,44,pause)
	local random=dice(1549)
	local boards=14
	local proud,tone={},{}
	for i=1,boards do proud[i],tone[i]=random(-1,1),random(-1,1) end
	return function(k,k2,k3,x,y)
		local g,t=readf32(grit,k),readf32(torn,k)
		-- What is under it, a quieter thing than the wall of the shaft.
		local v=y*boards+.040*readf32(sky,k2)
		local n=floor(v)
		local u=v-n
		n%=boards
		local seam=smooth(.045,.012,u)+smooth(.955,.988,u)
		local face=readf32(wood,k)
		local ground=.8*proud[n+1]+.62*face+.40*t+.20*g
		local fin=seam*readf32(cloud,k2)
		ground+=if fin>0 then 2.4*fin else 2.6*fin
		local pock=readf32(hole,k)
		local dent=smooth(.05,.35,pock)
		ground-=3.6*pock
		local split=readf32(crack,k)
		ground-=1.8*split
		-- The paint. It breaks along its own cracks, so a flake has corners, and it goes
		-- in crowds.
		local id,e=readf32(which,k),readf32(edge,k)
		local loose=readf32(cloud,k)*.40+readf32(sky,k)*.62+.15*id+readf32(broken,k3)*.44+.10*t+.10*seam+.22*split
		local bare=smooth(.44,.468,loose)
		local lip=smooth(.27,.44,loose)*(1-bare)
		-- Before it goes it cracks like mud.
		local craze=(1-smooth(.02,.075,e+.02*t))*smooth(.02,.40,loose)*(1-bare)
		local coat=.42*ground+.22*readf32(bumps,k)+.12*readf32(lumps,k)+.30*readf32(smoke,k2)+1.5+1.5*lip-1.3*craze
		local h=mix(coat,ground,bare)
		-- Dirt lies on the paint. It is thickest where the paint is about to go.
		local soot=smooth(-.10,1.0,readf32(cloud,k3)*.55+readf32(air,k2)*.50+.25*face)
		local r,gr,b,a=.070,.060,.045,.30*soot+.10*max(0,g)*soot
		r,gr,b,a=mix(r,.020,craze),mix(gr,.017,craze),mix(b,.013,craze),max(a,.78*craze)
		a=max(a,.16*seam*(1-bare))
		local rough=.38+.13*soot+.05*g+.06*t
		-- Bare it is dark, because it drinks. In places a brown coat is still on it.
		local spot=.018*tone[n+1]
		local under=smooth(.02,.20,readf32(smoke,k3)*.6+readf32(air,k)*.55)
		local cr,cg,cb=.150+spot+.035*g+.03*face,.138+spot+.033*g+.03*face,.112+spot+.027*g+.025*face
		cr,cg,cb=mix(cr,.135+.03*g,under),mix(cg,.082+.02*g,under),mix(cb,.050+.01*g,under)
		local stone=smooth(.55,.80,readf32(broken,k)*.7+readf32(cloud,k2)*.5)
		cr,cg,cb=mix(cr,.20+.12*t,stone),mix(cg,.19+.11*t,stone),mix(cb,.165+.10*t,stone)
		local dark=max(dent*.9,split*.9,seam*.5*(1-smooth(-.2,.3,fin)))
		-- The paint throws its own thickness over the edge of the hole.
		dark=max(dark,.75*(1-smooth(.468,.56,loose)))
		cr,cg,cb=mix(cr,.024,dark),mix(cg,.021,dark),mix(cb,.017,dark)
		r,gr,b,a=mix(r,cr,bare),mix(gr,cg,bare),mix(b,cb,bare),mix(a,.88,bare)
		rough=mix(rough,.90+.05*g,bare)
		-- A crack goes through both, and a hole now and then.
		local through=max(split*.8,dent*smooth(.3,.7,readf32(smoke,k)+.3*id))*(1-bare)
		r,gr,b,a=mix(r,.022,through),mix(gr,.019,through),mix(b,.015,through),max(a,.85*through)
		h-=1.3*through
		-- And the water that has come down it.
		local film=readf32(fall,k)
		local wet=if film>0 then smooth(.03,.24,film+.10*t+.12*readf32(broken,k2)) else 0
		if wet>0 then
			r,gr,b=mix(r,.034,wet*.8),mix(gr,.029,wet*.8),mix(b,.021,wet*.8)
			a=mix(a,max(a,.24),wet)
			rough=mix(rough,.17+.07*abs(face)+.05*g+.05*bare,wet)
			h=mix(h,h*.5+.5+1.3*film,wet)
		end
		return h,r,gr,b,a,rough,0
	end
end

-- What everybody walks on: poured, floated by hand and never painted. No grain to it and no
-- way that it goes. It is dull enough for a light to lie on. Wet it is only where it has
-- sunk a little, in rounds with a soft edge, and every wheel has left some stones bare.
function make.Slab(get,side,pause)
	local sky,air,cloud,smoke,broken,torn=get("sky"),get("air"),get("cloud"),get("smoke"),get("broken"),get("torn")
	local grit,bumps,lumps,pit=get("grit"),get("bumps"),get("lumps"),get("pit")
	local sunk=field(side,1601,{3,3,.55,5,4,.5,8,9,.34},pause)
	-- The float went round and round.
	local swirl=hairs(side,1607,150,60,240,0,1,.012,pause)
	local crack=hairs(side,1613,9,300,900,0,1,.0045,pause)
	local chip=bowls(side,1619,95,1.4,9)
	local edge,which=crystals(side,1621,74,pause)
	return function(k,k2,k3)
		local g,t=readf32(grit,k),readf32(torn,k)
		local s=readf32(sunk,k)
		local mark=readf32(swirl,k)
		-- The skin of cement, and the stones where it is off.
		local id,e=readf32(which,k),readf32(edge,k)
		local worn=smooth(.34,.62,readf32(cloud,k)*.55+readf32(smoke,k2)*.42+readf32(sky,k3)*.34+.12*t)
		local stone=worn*smooth(.13,.34,e+.05*t+.03*g)*smooth(-.15,.05,id+.25*readf32(broken,k))
		local h=.34*readf32(cloud,k2)+.22*readf32(bumps,k)+.12*g+.10*readf32(lumps,k)+.42*mark
		h+=worn*(.9*stone*(.6+.4*id)-.75)
		local c=readf32(crack,k)
		h-=1.5*c
		local bit=readf32(chip,k)
		h-=1.9*bit
		-- Everything that lies on it is darker than it is.
		local dirt=smooth(-.45,.80,readf32(air,k)*.42+readf32(cloud,k3)*.46+.30*readf32(broken,k2)+.16*t)
		local r,gr,b,a=.070,.059,.044,.06+.50*dirt+.10*max(0,g)*dirt
		r,gr,b,a=mix(r,.25,mark*.35),mix(gr,.24,mark*.35),mix(b,.21,mark*.35),max(a,.20*mark)
		local sr,sg,sb=.155+.060*id+.03*g,.145+.055*id+.03*g,.125+.045*id+.025*g
		r,gr,b,a=mix(r,mix(.062,sr,stone),worn),mix(gr,mix(.054,sg,stone),worn),mix(b,mix(.042,sb,stone),worn),mix(a,.60,worn)
		local dark=max(c*.95,smooth(.04,.30,bit)*.8)
		r,gr,b,a=mix(r,.020,dark),mix(gr,.017,dark),mix(b,.013,dark),mix(a,.86,dark)
		-- Oil, long ago, in small rounds.
		local oil=smooth(.52,.80,readf32(air,k3)*.62+readf32(smoke,k)*.45)
		r,gr,b,a=mix(r,.040,oil),mix(gr,.033,oil),mix(b,.024,oil),mix(a,max(a,.46),oil)
		local rough=.82+.05*g+.05*t-.06*mark-.16*oil-.10*worn*stone
		local wet=smooth(.34,.66,s+.16*readf32(smoke,k3)+.05*t)
		if wet>0 then
			a=mix(a,max(a,.34),wet)
			r,gr,b=mix(r,.040,wet*.7),mix(gr,.035,wet*.7),mix(b,.027,wet*.7)
			rough=mix(rough,.14+.05*abs(t)+.16*worn*stone,wet)
			h=mix(h,h*.42,wet)
		end
		return h,r,gr,b,a,rough,0
	end
end

-- What is left of the tiled rooms. Twelve to a side, eight inches square, white once. The
-- joints have been full of fat and mould for so long that they are black and take no light.
-- The glaze shines between them, no two tiles alike. Keep the ceramic of the lift
-- independent, including its original seeds and gloss.
function make.OldTile(get,side,pause)
	local torn,runs,air,cloud,smoke,broken=get("torn"),get("runs"),get("air"),get("cloud"),get("smoke"),get("broken")
	local grit=get("grit")
	local craze=crystals(side,1567,84,pause)
	local random=dice(1523)
	local wear,lean,tip,age={},{},{},{}
	for i=1,144 do wear[i],lean[i],tip[i],age[i]=random(-1,1),random(-1,1),random(-1,1),random(0,1) end
	return function(k,k2,k3,x,y)
		local u,v=(x*12+.5)%12,(y*12+.5)%12
		local id=floor(v)*12+floor(u)+1
		local mine=wear[id]
		u,v=u%1-.5,v%1-.5
		local t,g=readf32(torn,k),readf32(grit,k)
		local rim=.5-max(abs(u),abs(v))+.012*t+.010*readf32(broken,k)
		local on=smooth(.030,.052,rim)
		-- A corner off here and there, and it is biscuit underneath.
		local chip=on*smooth(.60,.68,readf32(broken,k3)*.7+readf32(cloud,k3)*.3+1.7*smooth(.17,.02,rim)-1.05)
		local pillow=1-smooth(.05,.16,rim)
		local h=mix(-2.4+.6*t+.3*g,(lean[id]*u+tip[id]*v)*4.0-1.0*pillow+.32*readf32(cloud,k),on)
		local line=(1-smooth(0,.10,readf32(craze,k)+.03*readf32(broken,k)))*smooth(.35,.9,age[id]*.85+.4*readf32(cloud,k2))
		h-=.30*line*on
		local split=0
		if mine>.80 then
			split=(1-smooth(.006,.030,abs(u-.63*v-.085*sin(11*v+id)-.04*t)))*on
			h-=.9*split
		end
		-- Every tile has aged in its own way. What has run down them has dried on them.
		local film=smooth(-.10,.80,readf32(smoke,k)*.5+readf32(runs,k)*.35+readf32(air,k)*.45+.25*mine)
		local r,gr,b,a=.115,.098,.068,.05+.13*max(0,-mine)+.34*film
		r,gr,b,a=mix(r,.055,line),mix(gr,.044,line),mix(b,.030,line),mix(a,.50,line)
		r,gr,b,a=mix(r,.030,split),mix(gr,.026,split),mix(b,.020,split),mix(a,.9,split)
		local rough=.13+.07*abs(mine)+.36*film+.05*g*film
		r,gr,b,a=mix(r,.24+.05*g,chip),mix(gr,.18+.04*g,chip),mix(b,.125+.03*g,chip),mix(a,.88,chip)
		rough=mix(rough,.88,chip)
		h-=1.3*chip
		-- It creeps out of the joint over the edge of the tile.
		local creep=on*smooth(.20,.03,rim)*smooth(-.10,.70,readf32(cloud,k)*.6+.5*readf32(torn,k3))
		r,gr,b,a=mix(r,.034,creep),mix(gr,.030,creep),mix(b,.022,creep),max(a,creep*.82)
		rough=mix(rough,.60,creep)
		local bed=.026+.014*max(0,t)
		r,gr,b,a=mix(bed,r,on),mix(bed*.9,gr,on),mix(bed*.72,b,on),mix(.95,a,on)
		return h,r,gr,b,a,mix(.92,rough,on),0
	end
end

-- Half a foot square and glazed, eight to a side, and no two set quite level: in the
-- dark each one shows the lamp in its own place. The glaze has crazed. The rest is in
-- the joints.
function make.Tile(get,side,pause)
	local air,cloud,smoke,broken,torn=get("air"),get("cloud"),get("smoke"),get("broken"),get("torn")
	local grit,runs,score,bead=get("grit"),get("runs"),get("score"),get("bead")
	local craze=crystals(side,503,92,pause)
	local random=dice(509)
	local n=8
	local lean,tip,tone,age={},{},{},{}
	for i=1,n*n do lean[i],tip[i],tone[i],age[i]=random(-1,1),random(-1,1),random(-1,1),random(0,1) end
	return function(k,k2,k3,x,y)
		local g=readf32(grit,k)
		local u,v=x*n,y*n
		local i,j=floor(u),floor(v)
		local id=j*n+i+1
		u,v=u-i-.5,v-j-.5
		local rim=.5-max(abs(u),abs(v))+.006*readf32(torn,k)
		-- A pressed tile is a pillow with a hard edge.
		local on=smooth(.016,.038,rim)
		local pillow=1-smooth(.04,.16,rim)
		local h=mix(-2.6+.5*readf32(torn,k)+.25*g,(lean[id]*u+tip[id]*v)*4.2-1.1*pillow+.35*readf32(cloud,k),on)
		local line=readf32(craze,k)
		local fine=(1-smooth(.0,.11,line+.03*readf32(broken,k)))*smooth(.30,.95,age[id]*.8+.45*readf32(cloud,k2)+.1)
		h-=.32*fine*on
		local cut=readf32(score,k2)*on
		-- Lime in rings where drops have dried, and soap, and hands.
		local film=smooth(-.05,.75,readf32(smoke,k)*.55+readf32(runs,k)*.45+readf32(air,k)*.4)
		local drop=readf32(bead,k2)
		local ring=smooth(0,.12,drop)*(1-smooth(.12,.34,drop))
		local rough=.065+.02*abs(tone[id])+.30*film+.25*ring+.22*cut
		local r,gr,b,a=.20,.185,.150,.05+.05*max(0,tone[id])
		r,gr,b,a=mix(r,.120,fine),mix(gr,.092,fine),mix(b,.060,fine),mix(a,.46,fine)
		a=max(a,.12*film)
		-- One corner in a few has come off, and it is biscuit underneath.
		local chip=smooth(.60,.66,readf32(broken,k3)*.8+readf32(cloud,k3)*.3+1.6*smooth(.16,.0,rim)-1.0)*on
		r,gr,b,a=mix(r,.40,chip),mix(gr,.30,chip),mix(b,.22,chip),mix(a,.85,chip)
		rough=mix(rough,.88,chip)
		h-=1.4*chip
		-- What is in the joints.
		local joint=1-on
		local mould=smooth(-.4,.4,readf32(cloud,k)+.4*readf32(torn,k2))
		r,gr,b,a=mix(r,mix(.17,.028,mould),joint),mix(gr,mix(.155,.027,mould),joint),mix(b,mix(.125,.020,mould),joint),mix(a,.93,joint)
		rough=mix(rough,mix(.92,.42,smooth(.1,.5,readf32(air,k2))),joint)
		-- And it creeps out over the edge of the tile.
		local creep=on*smooth(.17,.02,rim)*smooth(.05,.75,readf32(torn,k3)+.5*readf32(cloud,k)-.1)
		r,gr,b,a=mix(r,.06,creep),mix(gr,.052,creep),mix(b,.034,creep),max(a,creep*.7)
		rough=mix(rough,.55,creep)
		return h,r,gr,b,a,rough,0
	end
end

-- Perished. Dead flat but where it has been rubbed, with dust in its cracks.
function make.Rubber(get,side,pause)
	local air,cloud,smoke,torn,lumps,bumps=get("air"),get("cloud"),get("smoke"),get("torn"),get("lumps"),get("bumps")
	local grit,score=get("grit"),get("score")
	local edge=crystals(side,601,58,pause)
	return function(k,k2,k3)
		local g=readf32(grit,k)
		local old=smooth(-.05,.6,readf32(air,k)+.4*readf32(cloud,k))
		local split=(1-smooth(.0,.13,readf32(edge,k)+.07*readf32(torn,k)))*old
		local h=.40*readf32(bumps,k)+.32*readf32(lumps,k)+.4*readf32(cloud,k2)-1.1*split+.14*g
		local scuff=clamp(readf32(score,k)*.8+smooth(.55,1.05,readf32(smoke,k3)*.6+readf32(torn,k3)*.5),0,1)
		local dust=smooth(.0,.95,readf32(cloud,k3)*.6+readf32(air,k2)*.5+.15*g)
		local r,gr,b,a=.21,.195,.17,.20*dust
		r,gr,b,a=mix(r,.30,scuff),mix(gr,.29,scuff),mix(b,.275,scuff),max(a,.34*scuff)
		r,gr,b,a=mix(r,.13,split),mix(gr,.11,split),mix(b,.085,split),mix(a,.7,split)
		local rough=.60+.16*dust+.05*g+.10*scuff
		-- Hands and boots have closed it up here and there.
		local shiny=smooth(.35,.9,readf32(air,k3)+.35*readf32(cloud,k))
		rough=mix(rough,.34,shiny*(1-split))
		return h,r,gr,b,a,rough,0
	end
end

-- Put on with a stick, years ago and again last week. Ridges that shine, and grit.
function make.Grease(get,side,pause)
	local sky,air,cloud,smoke,broken,torn=get("sky"),get("air"),get("cloud"),get("smoke"),get("broken"),get("torn")
	local grit,bumps=get("grit"),get("bumps")
	local swipe=field(side,701,{5,17,.55,9,34,.6,14,67,.42,22,120,.22},pause)
	local speck=bowls(side,709,1500,.7,2.2)
	local N=side
	return function(k,k2,k3,x,y)
		local g=readf32(grit,k)
		local push=.060*readf32(sky,k)+.030*readf32(cloud,k)
		local s=readf32(swipe,(floor((y+push)%1*N)*N+floor(x*N))*4)
		-- Thick where it was left, and combed thin where something has run in it.
		local fat=smooth(-.45,.60,readf32(cloud,k)*.8+.5*readf32(air,k)+.25*s)
		local h=4.4*s*(.35+.65*(1-fat))+4.2*fat+1.1*readf32(smoke,k)*fat+.35*readf32(broken,k)+.12*readf32(bumps,k)
		local bit=readf32(speck,k)*smooth(-.7,.1,readf32(cloud,k2))
		h+=1.1*bit
		local thin=1-smooth(-.62,-.12,readf32(cloud,k)*.8+.5*readf32(air,k)+.45*s)
		local skin=smooth(-.1,.6,readf32(smoke,k2)*.6+readf32(air,k2)*.6)
		local rough=.17+.16*skin+.05*abs(s)+.36*thin+.05*g*thin+.4*bit
		local r,gr,b=mix(.060,.165,thin),mix(.038,.100,thin),mix(.020,.045,thin)
		local tan=smooth(.1,.8,s+.4*readf32(torn,k))*(1-thin)*.35
		r,gr,b=mix(r,.21,tan),mix(gr,.125,tan),mix(b,.05,tan)
		r,gr,b=mix(r,.03,bit),mix(gr,.028,bit),mix(b,.024,bit)
		return h,r,gr,b,mix(.80,.36,thin),rough,.06*thin
	end
end

-- Rubbed bright where it is touched and brown where it is not, and green in the corners.
function make.Brass(get)
	local air,cloud,smoke,broken,torn,drawn=get("air"),get("cloud"),get("smoke"),get("broken"),get("torn"),get("drawn")
	local grit,score,pit,bumps=get("grit"),get("score"),get("pit"),get("bumps")
	return function(k,k2,k3)
		local g,line=readf32(grit,k),readf32(drawn,k)
		local cut=clamp(.8*readf32(score,k)+.6*readf32(score,k3),0,1)
		local brown=smooth(-.35,.60,readf32(cloud,k)*.62+readf32(air,k)*.55+readf32(broken,k)*.25)
		local green=smooth(.74,.92,readf32(smoke,k2)*.66+readf32(torn,k2)*.45+.22*brown+.08*g)
		local ding=readf32(pit,k3)
		local h=.09*line+.05*g+.25*readf32(cloud,k2)-.32*cut-.9*ding*ding+.12*readf32(bumps,k)*brown
		local r,gr,b,a=.085,.052,.024,.10+.62*brown
		local rough=mix(.17+.05*line+.03*g,.48+.08*readf32(broken,k),brown)
		local metal=mix(1,.70,brown)
		r,gr,b,a=mix(r,.93,cut*.8),mix(gr,.78,cut*.8),mix(b,.47,cut*.8),mix(a,.45,cut*.8)
		rough=mix(rough,.26,cut)
		r,gr,b,a=mix(r,.075+.05*g,green),mix(gr,.225+.07*g,green),mix(b,.180+.06*g,green),mix(a,.80,green)
		rough,metal=mix(rough,.92,green),mix(metal,.05,green)
		h+=green*(.6+.4*g)
		return h,r,gr,b,a,rough,metal
	end
end

-- Thick, and cleaned once with a sleeve. What is in front of a lamp is pressed in ribs, in
-- a mould that was worn, and that is Prism.
local function glazed(get,ribs)
	local sky,air,cloud,smoke,torn,lumps=get("sky"),get("air"),get("cloud"),get("smoke"),get("torn"),get("lumps")
	local grit,score,bead,runs=get("grit"),get("score"),get("bead"),get("runs")
	return function(k,k2,k3,x,y)
		local g=readf32(grit,k)
		local saw=1
		if ribs then
			local t=x*ribs+.10*readf32(sky,k)
			saw=abs(t-floor(t)-.5)*2
		end
		local h=(if ribs then 1.5*saw*saw*(3-2*saw)+.18*readf32(lumps,k) else 0)+.6*readf32(cloud,k)
		local wipe=smooth(-.35,.35,sin((x*1+y*2+.12*readf32(sky,k2)+.05*readf32(cloud,k2))*TAU))
		local dust=smooth(-.55,.8,readf32(smoke,k)*.5+readf32(air,k)*.5+readf32(runs,k)*.3)*(.30+.70*wipe)
		local lie=dust*(.70+.30*(1-saw))
		local drop=readf32(bead,k)
		local ring=smooth(0,.10,drop)*(1-smooth(.10,.40,drop))
		local cut=readf32(score,k)
		h-=.3*cut
		local fly=smooth(1.02,1.12,readf32(torn,k2)+.25*readf32(cloud,k3))
		local r,gr,b,a=.27+.05*g,.24+.05*g,.19+.04*g,.44*lie+.10*max(0,g)*lie
		a=max(a,ring*.42,cut*.30)
		r,gr,b,a=mix(r,.05,fly),mix(gr,.038,fly),mix(b,.024,fly),mix(a,.8,fly)
		local rough=.045+.52*lie+.35*ring+.3*cut+.5*fly
		return h,r,gr,b,a,rough,0
	end
end
function make.Glass(get) return glazed(get,nil) end
function make.Prism(get) return glazed(get,32) end

-- Fired on, a skin of white glass on iron, and it has been out in the rain. The beads
-- stand up on it. Where it has been hit the iron is black, with a brown ring round that.
function make.Enamel(get)
	local sky,air,cloud,broken,torn=get("sky"),get("air"),get("cloud"),get("broken"),get("torn")
	local grit,runs,score,bead,lumps=get("grit"),get("runs"),get("score"),get("bead"),get("lumps")
	return function(k,k2,k3)
		local g=readf32(grit,k)
		local h=.55*readf32(cloud,k)+.10*readf32(lumps,k)
		local flake=readf32(cloud,k2)*.56+readf32(broken,k2)*.54+readf32(sky,k)*.30+.10*readf32(torn,k)
		local gone=smooth(.94,.97,flake)
		local halo=smooth(.64,.94,flake)*(1-gone)
		h-=2.2*gone-.3*readf32(torn,k)*gone
		local drop=readf32(bead,k)*(1-gone)*smooth(-.1,.35,readf32(sky,k3)+.25*readf32(cloud,k3)+.1)
		local on=smooth(0,.10,drop)
		-- Some of it has run together and gone down in a sheet.
		local sheet=smooth(.44,.56,readf32(runs,k2)*.62+readf32(air,k3)*.50)*(1-gone)
		h=mix(h,h*.5+.9,sheet)+2.0*sqrt(max(0,drop))*(1-sheet)
		local wet=max(on,sheet)
		local film=smooth(-.05,.75,readf32(runs,k)*.55+readf32(air,k)*.5+readf32(cloud,k3)*.3)
		local cut=readf32(score,k3)*(1-gone)
		local r,gr,b,a=.12,.095,.060,.26*film+.22*cut
		local streak=halo*(.45+.55*smooth(-.4,.6,readf32(runs,k)))
		r,gr,b,a=mix(r,.27+.05*g,streak),mix(gr,.140+.03*g,streak),mix(b,.055,streak),mix(a,.66,streak)
		r,gr,b,a=mix(r,.055+.04*g,gone),mix(gr,.040+.025*g,gone),mix(b,.032,gone),mix(a,.95,gone)
		local rough=.055+.36*film+.12*cut+.14*halo
		rough=mix(mix(rough,.80+.06*g,gone),.035,wet)
		return h,r,gr,b,a,rough,.35*gone*(1-wet)
	end
end

-- Drill: over two and under one, a step along each time, so it runs in cords from corner
-- to corner. From near by they are felt more than seen. Wet it is dark and shines a little
-- on the folds. Dry it is dust.
function make.Cloth(get,side,pause)
	local sky,air,cloud,smoke=get("sky"),get("air"),get("cloud"),get("smoke")
	local grit=get("grit")
	local fuzz=hairs(side,811,2600,4,13,0,1,.10,pause)
	local slub=field(side,821,{12,256,.5,256,12,.5},pause)
	local cords=if side>=512 then 96 else 48
	return function(k,k2,k3,x,y)
		local g=readf32(grit,k)
		-- Cords, and the bites the cross threads take out of them.
		local t=(x+y)*cords+.10*readf32(slub,k)
		local u=t-floor(t)-.5
		local cross=(x-y*.5)*cords*2+.5*floor(t)
		local v=cross-floor(cross)-.5
		local over=1-3.4*u*u-.9*v*v
		local h=.30*over+.24*readf32(slub,k)+.16*g
		local fold=max(0,1-abs(readf32(cloud,k)*.7+.7*readf32(air,k))*1.5)
		h+=1.7*fold*fold*(3-2*fold)+2.0*readf32(cloud,k2)+.8*readf32(smoke,k3)
		local f=readf32(fuzz,k)
		h+=.4*f
		local soak=readf32(air,k)*.7+readf32(cloud,k3)*.42+readf32(smoke,k)*.14
		local wet=smooth(-.10,.34,soak)
		local gap=smooth(.62,.0,over)
		local r,gr,bl,al=.045,.040,.034,.10*gap+.12*max(0,readf32(slub,k))
		r,gr,bl,al=mix(r,.36,f*.5),mix(gr,.34,f*.5),mix(bl,.31,f*.5),max(al,f*.24*(1-wet))
		-- Salt where it dried last.
		local tide=smooth(-.20,-.10,soak)*(1-smooth(-.10,-.02,soak))
		r,gr,bl,al=mix(r,.42,tide*.5),mix(gr,.40,tide*.5),mix(bl,.36,tide*.5),max(al,.16*tide)
		local stain=smooth(.30,.90,readf32(smoke,k2)*.6+readf32(sky,k2)*.5)
		al=max(al,stain*.30)
		al=mix(al,max(al,.30+.10*gap),wet)
		r,gr,bl=mix(r,.026,wet),mix(gr,.024,wet),mix(bl,.021,wet)
		return h,r,gr,bl,al,mix(.94+.03*g,.47+.08*gap+.05*g,wet),0
	end
end

-- Strips that everybody has pushed through for thirty years. Clouded where shoulders go,
-- and every trolley has left its line.
function make.Plastic(get,side,pause)
	local sky,air,cloud,smoke,torn=get("sky"),get("air"),get("cloud"),get("smoke"),get("torn")
	local grit,runs,lumps=get("grit"),get("runs"),get("lumps")
	local rub=hairs(side,907,1100,30,240,.25,.11,.0015,pause)
	return function(k,k2,k3)
		local g=readf32(grit,k)
		local cut=readf32(rub,k)
		local h=1.7*readf32(air,k)+.55*readf32(cloud,k)+.10*readf32(lumps,k)-.55*cut
		local haze=smooth(-.35,.85,readf32(smoke,k)*.5+readf32(sky,k)*.5+readf32(runs,k)*.35)
		local grime=smooth(.05,.95,readf32(runs,k2)*.6+readf32(cloud,k3)*.5)
		local r,gr,b,a=.44,.36,.20,.16+.18*haze
		r,gr,b,a=mix(r,.115,grime),mix(gr,.078,grime),mix(b,.035,grime),mix(a,.62,grime)
		r,gr,b,a=mix(r,.60,cut*.8),mix(gr,.56,cut*.8),mix(b,.44,cut*.8),mix(a,.48,cut*.8)
		local spot=smooth(1.02,1.14,readf32(torn,k)*.85+readf32(cloud,k2)*.35)
		r,gr,b,a=mix(r,.03,spot),mix(gr,.026,spot),mix(b,.018,spot),mix(a,.85,spot)
		local rough=.10+.26*haze+.20*grime+.24*cut+.3*spot+.02*g
		return h,r,gr,b,a,rough,0
	end
end

-- It has been wet, and dried in somebody's pocket.
function make.Paper(get,side,pause)
	local sky,air,cloud,smoke,torn,bumps=get("sky"),get("air"),get("cloud"),get("smoke"),get("torn"),get("bumps")
	local grit=get("grit")
	local fibre=hairs(side,1009,3400,6,26,0,1,.09,pause)
	local fold=hairs(side,1013,11,90,330,0,.5,.004,pause)
	return function(k,k2,k3)
		local g,f=readf32(grit,k),readf32(fibre,k)
		local c=readf32(fold,k)
		local h=1.9*readf32(cloud,k)+2.2*readf32(air,k)+.35*readf32(bumps,k)+.42*f+2.3*c+.10*g
		-- A tide mark: the brown is at the edge of where the water got to.
		local line=readf32(sky,k)*.75+readf32(cloud,k2)*.3
		local tide=smooth(.12,.34,line)*(1-smooth(.34,.40,line))
		local damp=smooth(.34,.40,line)
		local r,gr,b,a=.27,.175,.085,.05+.05*max(0,g)+.10*f+.12*damp+.50*tide
		local fox=smooth(.92,1.12,readf32(torn,k3)*.7+readf32(smoke,k3)*.55)
		r,gr,b,a=mix(r,.24,fox),mix(gr,.125,fox),mix(b,.05,fox),mix(a,.55,fox)
		r,gr,b,a=mix(r,.60,c*.7),mix(gr,.58,c*.7),mix(b,.52,c*.7),max(a,c*.45)
		return h,r,gr,b,a,.90+.05*g-.10*damp-.06*c,0
	end
end

-- Ash, or was. Grain along it, open pores, splits, and varnish left where no hand goes.
function make.Wood(get,side,pause)
	local sky,air,cloud,smoke,torn=get("sky"),get("air"),get("cloud"),get("smoke"),get("torn")
	local grit=get("grit")
	local pore=hairs(side,1103,2600,10,60,0,.008,0,pause)
	local split=hairs(side,1109,40,60,300,0,.012,.0010,pause)
	local lines=field(side,1117,{2,37,.55,3,71,.5,5,150,.4},pause)
	local N=side
	return function(k,k2,k3,x,y)
		local g=readf32(grit,k)
		local push=.022*readf32(sky,k)+.008*readf32(air,k)
		local at=(floor((y+push)%1*N)*N+floor(x*N))*4
		local ring=readf32(lines,at)
		local late=smooth(.05,.75,ring)
		local p,s=readf32(pore,k),readf32(split,k)
		local varnish=smooth(-.10,.05,readf32(air,k2)*.7+readf32(cloud,k)*.5+readf32(torn,k)*.2)
		local h=.95*late-.9*p*(1-.7*varnish)-4.2*s+.16*g*(1-varnish)+.6*varnish+.35*readf32(cloud,k2)
		local r,gr,b,a=.085,.048,.024,.10+.36*late+.45*p
		r,gr,b,a=mix(r,.020,s),mix(gr,.015,s),mix(b,.011,s),mix(a,.92,s)
		local black=smooth(.35,.95,readf32(smoke,k)*.6+readf32(cloud,k3)*.5)
		a=max(a,black*.55)
		local grey=(1-varnish)*.22
		r,gr,b,a=mix(r,.30,grey),mix(gr,.28,grey),mix(b,.25,grey),a+.10*(1-varnish)
		local rough=mix(.84+.05*g,.24+.10*late+.12*p,varnish)
		rough=mix(rough,.42,black*.5)
		return h,r,gr,b,a,rough+.3*s,0
	end
end

-- Grey, wet, and it has been in the water. Pores, the small diamonds skin folds into,
-- and what runs under it.
function make.Skin(get,side,pause)
	local sky,air,cloud,smoke,torn,lumps=get("sky"),get("air"),get("cloud"),get("smoke"),get("torn"),get("lumps")
	local grit,bead=get("grit"),get("bead")
	local edge=crystals(side,1201,84,pause)
	local pore=bowls(side,1213,5200,.9,2.4)
	return function(k,k2,k3,x,y)
		local g=readf32(grit,k)
		local fold=1-smooth(0,.20,readf32(edge,k))
		local q=readf32(pore,k)
		local bend=readf32(sky,k)
		local line=abs(sin(TAU*(x+.14*bend+.05*readf32(cloud,k)+.10*sin(TAU*y))))
		local other=abs(sin(TAU*(x-y*2+.17*readf32(sky,k2)+.05*readf32(cloud,k2)+.3)))
		local vein=max(smooth(.12,0,line)*smooth(-.4,.3,readf32(air,k)),.8*smooth(.10,0,other)*smooth(-.2,.5,readf32(air,k2)))
		local long=max(0,1-abs(readf32(smoke,k)+.5*bend)*4)
		local h=-.62*fold-.95*q+.34*readf32(lumps,k)+1.5*vein+.9*readf32(cloud,k)-1.3*long*long
		local wet=smooth(-.35,.25,readf32(air,k3)+.45*readf32(cloud,k3))
		local r,gr,b,a=.13,.12,.125,.10*fold+.22*q+.26*long
		r,gr,b,a=mix(r,.105,vein),mix(gr,.125,vein),mix(b,.165,vein),max(a,.30*vein)
		local sore=smooth(.55,1.0,readf32(torn,k)*.5+readf32(smoke,k2)*.6)
		r,gr,b,a=mix(r,.15,sore),mix(gr,.085,sore),mix(b,.080,sore),mix(a,.34,sore)
		local drop=readf32(bead,k3)*wet
		h+=1.5*sqrt(drop)
		local rough=mix(.56+.05*g,.19+.10*fold+.12*q,wet)
		if drop>.02 then rough=mix(rough,.06,smooth(.02,.12,drop)) end
		return h,r,gr,b,a,rough,0
	end
end

-- An inch of it, black, and nothing has moved it for years. It has a skin of dust and
-- oil, in rafts, with clean black between them, and that is a mirror.
function make.Water(get,side,pause)
	local sky,air,cloud,smoke,broken,torn=get("sky"),get("air"),get("cloud"),get("smoke"),get("broken"),get("torn")
	local grit=get("grit")
	local foam=crystals(side,1301,60,pause)
	return function(k,k2,k3)
		local g=readf32(grit,k)
		local raft=readf32(cloud,k)*.60+readf32(sky,k)*.50+readf32(broken,k)*.16
		local on=smooth(.16,.26,raft)
		local rim=on*(1-smooth(.26,.40,raft))
		local h=.55*readf32(air,k)+.20*readf32(cloud,k2)
		local bubble=(1-smooth(0,.12,readf32(foam,k)))*rim*smooth(0,.6,readf32(smoke,k))
		h+=.22*on+.35*bubble+on*.12*readf32(torn,k)
		local speck=smooth(1.02,1.14,readf32(torn,k2)*.85+readf32(cloud,k3)*.35)
		local r,gr,b,a=.080+.02*g,.072+.02*g,.052+.015*g,on*(.20+.16*rim)
		r,gr,b,a=mix(r,.30,bubble),mix(gr,.28,bubble),mix(b,.22,bubble),max(a,.40*bubble)
		r,gr,b,a=mix(r,.020,speck),mix(gr,.017,speck),mix(b,.012,speck),mix(a,.9,speck)
		h+=.5*speck
		return h,r,gr,b,a,.022+.20*on+.14*rim+.03*on*g+.4*speck,0
	end
end

-- Printing them ------------------------------------------------------------------------
local function lane(v) return floor((if v<0 then 0 elseif v>1 then 1 else v)*255+.5) end
function Surface.render(kind,side,pause)
	local bytes=side*side*4
	local color,normal,rough,metal,relief=buffer.create(bytes),buffer.create(bytes),buffer.create(bytes),buffer.create(bytes),buffer.create(bytes)
	local paint=make[kind](function(name) return get(side,name,pause) end,side,pause)
	-- Where else in the same noise, and how far apart they are at any size.
	local ai,aj,bi,bj=floor(side*.19),floor(side*.41),floor(side*.63),floor(side*.27)
	for j=0,side-1 do
		local y=(j+.5)/side
		local j2,j3=(j+aj)%side*side,(j+bj)%side
		for i=0,side-1 do
			local at=(j*side+i)*4
			local h,r,g,b,a,q,m=paint(at,(j2+(i+ai)%side)*4,((i+bi)%side*side+j3)*4,(i+.5)/side,y)
			writef32(relief,at,h)
			writeu32(color,at,lane(r)+lane(g)*256+lane(b)*65536+lane(a)*16777216)
			writeu32(rough,at,4278190080+lane(if q<.02 then .02 else q)*65793)
			writeu32(metal,at,4278190080+lane(m)*65793)
		end
		if pause and j%4==3 then pause() end
	end
	-- Rows run down the image and green points up it.
	local scale=side/1024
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
	return {ColorMap=color,NormalMap=normal,RoughnessMap=rough,MetalnessMap=if Surface.metal[kind] then metal else nil}
end
-- What they were made with is a dozen maps on its own.
function Surface.forget() table.clear(banks) end

-- How large every one of them is, in the order of the names.
local function sizes(kind,touch)
	local side=(if touch then 128 else 256)*(if Surface.near[kind] then 2 else 1)
	local coarse,maps=Surface.coarse[kind] or {},{}
	for _,key in {"ColorMap","NormalMap","RoughnessMap","MetalnessMap"} do
		if key=="MetalnessMap" and not Surface.metal[kind] then continue end
		local n=side//(coarse[key] or 1)
		maps[key]={n,n}
	end
	return maps
end
function Surface.pictures(touch)
	local list={}
	for i,kind in Surface.names do list[i]={name="Surface_"..kind,maps=sizes(kind,touch)} end
	return list
end

-- One set for the whole client ------------------------------------------------------------
-- What is waiting to be told what it is made of, by surface, and what has been. The first
-- holds on to what is in it: a part that nothing in here is looking at any more is still a
-- part on the screen.
local waiting,worn={},setmetatable({},{__mode="k"})
local ready,images={},{}
local state="none"
local hurry=false
local function wear(part,kind)
	local made=ready[kind]
	if not made or part:FindFirstChildOfClass("SurfaceAppearance") then return end
	made:Clone().Parent=part
	worn[part]=true
end
-- A part that is lit, or nothing in particular, is left as it is.
function Surface.dress(part)
	local kind=part:GetAttribute("Surface")
	if not kind or not make[kind] then return end
	if ready[kind] then wear(part,kind) return end
	if state=="refused" or state=="done" then return end
	local list=waiting[kind]
	if not list then list={} waiting[kind]=list end
	list[part]=true
end
function Surface.undress(part)
	local kind=part:GetAttribute("Surface")
	if kind and waiting[kind] then waiting[kind][part]=nil end
	if worn[part] then
		worn[part]=nil
		local made=part:FindFirstChildOfClass("SurfaceAppearance")
		if made then made:Destroy() end
	end
end
function Surface.ready(kind) return ready[kind]~=nil end
function Surface.state() return state end
function Surface.imageMB()
	local bytes=0
	for _,set in images do
		for _,image in set do bytes+=image.Size.X*image.Size.Y*4 end
	end
	return bytes/1e6
end

local function clear()
	for _,made in ready do made:Destroy() end
	for kind,set in images do Canvases.give("Surface_"..kind,set) end
	table.clear(images)
	table.clear(ready)
	table.clear(waiting)
	table.clear(worn)
	Surface.forget()
end
local serial=0
local function print_(kind,touch,pause)
	-- Saved with the place, out of uploaded pictures. Then there is nothing to paint.
	local ours=Canvases.kept("Climb_"..kind)
	if ours then return ours:Clone() end
	local generation=serial
	local asset=game:GetService("AssetService")
	-- The engine makes a finish out of pictures that can still be written to and out of
	-- nothing else, and one that is thrown away takes the finish with it. So they are kept.
	-- A client has some seventy megabytes for all such things in the whole game, and Canvases
	-- keeps the room for these. What is looked at from near by is fine and the rest is half of
	-- that. If there was less room it may all be half of that again.
	local mine=assert(Canvases.take("Surface_"..kind,sizes(kind,touch)),"No room for "..kind)
	local fine,made=pcall(function()
		local side=0
		for _,image in mine do side=math.max(side,image.Size.X) end
		local content={}
		for key,rgba in Surface.render(kind,side,pause) do
			local image=mine[key]
			if not image then continue end
			Canvases.fill(image,rgba,side,side,pause)
			content[key]=Content.fromObject(image)
			pause()
		end
		local surface=asset:CreateSurfaceAppearanceAsync(content)
		surface.Name="Climb_"..kind
		surface.AlphaMode=Enum.AlphaMode.Overlay
		return surface
	end)
	-- CreateSurfaceAppearanceAsync can finish after release or even a new begin.
	-- The caller discards stale appearances. Keep their maps out of the new bank.
	if fine and generation==serial then images[kind]=mine else Canvases.give("Surface_"..kind,mine) end
	if not fine then error(made,0) end
	return made
end
-- Safe to call again. With urgent they are standing in it already.
function Surface.begin(urgent)
	-- Every caller says how it stands now. Under the black it may take more, once one can see it less.
	if urgent~=nil then hurry=urgent==true end
	if state~="none" then return end
	state="busy"
	serial+=1
	local mine=serial
	task.spawn(function()
		local run=game:GetService("RunService")
		local touch=game:GetService("UserInputService").PreferredInput==Enum.PreferredInput.Touch
		local last=os.clock()
		local spent=0
		local function pause()
			local now=os.clock()
			if now-last>(if hurry then .0035 else .0014) then
				spent+=now-last
				run.Heartbeat:Wait()
				last=os.clock()
				if serial~=mine then error("Put away",0) end
			end
		end
		local missing=0
		for _,kind in Surface.names do
			local fine,made=pcall(print_,kind,touch,pause)
			if serial~=mine then if fine then made:Destroy() end return end
			if not fine then
				-- One that does not fit is one that is only painted. A smaller one may still go in.
				missing+=1
				waiting[kind]=nil
				if missing<=2 then warn("[BLACKOUT] Surface "..kind.." / "..tostring(made)) end
				continue
			end
			ready[kind]=made
			local list=waiting[kind]
			waiting[kind]=nil
			for part in list or {} do
				if part.Parent then wear(part,kind) pause() end
			end
		end
		Surface.forget()
		table.clear(waiting)
		state=if next(ready) then "done" else "refused"
		Surface.spent=spent+os.clock()-last
	end)
end
function Surface.release()
	serial+=1
	for part in worn do
		local made=part:FindFirstChildOfClass("SurfaceAppearance")
		if made then made:Destroy() end
	end
	clear()
	state,hurry="none",false
end

return Surface
