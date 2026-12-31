--!strict
-- Fine-scale surface response for close hardware. The GLB determines pigment,
-- reflectivity and sheen family. UVs come from the original welded model.
local Finish={}
local abs,clamp,floor,sqrt=math.abs,math.clamp,math.floor,math.sqrt
local sin,cos,noise=math.sin,math.cos,math.noise
local tau=math.pi*2
local families={
	Enamel={rough=.405,metal=.13,relief=.038},
	Brass={rough=.31,metal=.72,relief=.021},
	Brush={rough=.345,metal=.76,relief=.029},
	Cast={rough=.565,metal=.48,relief=.081},
	Rubber={rough=.785,metal=.016,relief=.055},
	Linen={rough=.875,metal=.005,relief=.094},
}
-- What is so nearly even that it may be smaller than the rest: by how much.
Finish.coarse={
	Enamel={ColorMap=2,NormalMap=2,MetalnessMap=2},
	Brush={NormalMap=2,MetalnessMap=4},
	Rubber={ColorMap=2,NormalMap=2},
	Brass={ColorMap=2,NormalMap=2,MetalnessMap=2},
}

local uncoated={
	Exhaust={Rotor=true},Bulkhead={Lens=true},Terminal={Screen=true,Indicator=true},
	Rotavap={Sample=true,Distillate=true,Etching=true,GlassFlasks=true,GlassJacket=true},
	Chamber={Window=true,Tag=true},Microscope={Optics=true},
}
function Finish.kind(model:string,part:string,surface:string,metal:number,rough:number):string?
	local exceptions:{[string]:boolean}?=(uncoated::any)[model]
	if exceptions and exceptions[part] then return nil end
	local s=string.lower(surface)
	if s:find("rubber") or s:find("urethane") or s:find("neoprene") or part=="Rubber" or s:find("phenolic") then return "Rubber" end
	if s:find("wool") or s:find("cotton") or s:find("stitched") then return "Linen" end
	if s:find("copper") or s:find("brass") or s:find("bronze") then return "Brass" end
	if s:find("cast") or (metal>.35 and rough>.50) then return "Cast" end
	if metal>=.58 then return "Brush" end
	if rough>.62 then return "Rubber" end
	return "Enamel"
end

local function lane(v:number):number
	return floor(clamp(v,0,1)*255+.5)
end
local function pixel(r:number,g:number,b:number):number
	return 4278190080+lane(r)+256*lane(g)+65536*lane(b)
end

-- The authored atlas includes differently oriented islands. Keep stains and
-- chips on the world-space decals, and only microscopic patterns in these maps.
local function texture(kind:string,u:number,v:number,n:number,f:number,s:number)
	if kind=="Brush" then
		local line=noise(u*4,191*v,3.7)
		local wheel=sin(tau*(108*v+.15*f))*.34+.77*line
		local score=math.max(0,abs(line)-.34)
		return .938+.055*wheel+.02*n,.177*wheel-.24*score,n*.025, s*.36,wheel+f*.3
	elseif kind=="Brass" then
		local d=math.max(0,n+.22*f-.09)
		return .961+.031*f-.18*d,.103*f+d*.32,-.55*d,f+.2*s,s-.6*f
	elseif kind=="Rubber" then
		return .905+.087*n+.048*f,.13*f+.085*n,0,s+f*.73,f-s*.32
	elseif kind=="Cast" then
		local p=math.max(0,.59*n-f-.255)
		return .93+.038*n-.161*p,.178*f+.11*p,-.43*p,f+s*.27,s-f*.36
	elseif kind=="Linen" then
		local a,b=cos(tau*46*u),sin(tau*46*v)
		local weft=a*b
		return .893+.062*weft+.062*f+.014*n,.085*weft+.069*f,0,a*.83+s*.47,b*.83+f*.64
	end
	local orange=noise(u*39,v*39,1.03)
	return .957+.024*n+.03*orange,.157*orange+.075*f,.08*f,orange+s*.68,f-.59*orange
end

type ChannelMaps={ColorMap:buffer,RoughnessMap:buffer,MetalnessMap:buffer,NormalMap:buffer}
function Finish.render(kind:string,size:number,pause:(()->())?):ChannelMaps
	local profile:{rough:number,metal:number,relief:number}=assert((families::any)[kind])
	local bytes=size*size*4
	local out:ChannelMaps={ColorMap=buffer.create(bytes),RoughnessMap=buffer.create(bytes),
		MetalnessMap=buffer.create(bytes),NormalMap=buffer.create(bytes)}
	for j=0,size-1 do
		local v=(j+.5)/size
		for i=0,size-1 do
			local u=(i+.5)/size
			local n=noise(7*u+.73,9*v+20,1.7)
			local f=noise(83*u,84*v,42.7)
			local s=noise(151*u,126*v,23.78)
			local pigment,bias,blend,x,y=texture(kind,u,v,n,f,s)
			local k=(j*size+i)*4
			buffer.writeu32(out.ColorMap,k,4278190080+lane(pigment)*65793)
			buffer.writeu32(out.RoughnessMap,k,4278190080+lane(profile.rough+bias)*65793)
			buffer.writeu32(out.MetalnessMap,k,4278190080+lane(profile.metal+blend)*65793)
			local nx,ny=x*profile.relief,y*profile.relief
			local nz=sqrt(math.max(.01,1-nx*nx-ny*ny))
			buffer.writeu32(out.NormalMap,k,pixel(.5*nx+.5,.5*ny+.5,.5*nz+.5))
		end
		if pause and j%5==4 then pause() end
	end
	return out
end
return table.freeze(Finish)
