--!strict
-- A small set of original, deterministic wear masks. Return sRGB, coverage
-- and perceptual roughness. The edges must resolve to zero coverage on all sides.
local Grain={}
local clamp,abs,sqrt,max,min=math.clamp,math.abs,math.sqrt,math.max,math.min
local noise=math.noise
-- How much smaller the dullness of a mark may be than its colour.
Grain.coarse={Rubber=2,Scuff=2,Wipe=2}
local function smooth(t:number):number
	t=clamp(t,0,1)
	return t*t*(3-2*t)
end

local function tyre(x:number,y:number,n:number,f:number,grain:number)
	-- Fork rollers make a tighter inside turn. Each contact picks up two
	-- ridges of rubber, broken along the length where the tread unloaded.
	local z=y+.18
	local arc=x-z*z*.67+.23*z*z*z
	local d1=abs(arc+.18)
	local d2=abs(arc-.19+z*z*.18)
	local d=min(d1,d2)
	local line=smooth((.046-d)*94)
	local ridges=1-.47*smooth((.012-abs(d-.018))*240)
	local dragged=noise(126*arc,9*y,2.2)
	local load=smooth(.6+n*1.95+f*.37+grain*.12)
	local cut=clamp(.72+dragged*.78+.23*grain,0,1)
	local toner=(line*ridges*cut+.16*smooth((.11-d)*17))*load*smooth((.87-abs(y)) * 3)
	local fade=smooth((.91-abs(arc)) * 2)
	return 41+f*8,40+f*7,34+f*7,toner*.69+fade*max(0,grain-.4)*.18,.56+grain*.13
end

local function pool(x:number,y:number,n:number,f:number,grain:number)
	-- Standing water retreats in fragments. The dry mineral edge is duller
	-- than the centre, so a lamp reflection should break at its perimeter.
	local p=x+f*.09
	local q=y+n*.18
	local r=sqrt(p*p+q*q)
	local d=.56-r+.64*n+.17*f+.047*grain
	local water=smooth(d*28)
	local salt=smooth(1-abs(d+.018)*38)
	local dark=smooth((d+.15)*6)
	local stipple=max(0,f+grain*.33-.33)*smooth((.96-r)*4)
	local alpha=water*.38+salt*.28+dark*.17+stipple*.52
	return 42+salt*116+grain*4,54+salt*94+grain*4,53+salt*78+grain*4,alpha,.8-water*.745
end

local function lime(x:number,y:number,n:number,f:number,grain:number)
	local r=sqrt(x*x+y*y)
	local d=abs(r-.678+.043*n+.005*f)
	local streak=clamp(.39+2*n+f*.5+.1*grain,0,1)
	local hard=smooth((.021-d)*105)
	local soft=smooth((.15-d)*8)
	local trail=smooth((.77-r)*11)*max(0,n+.6*f)
	return 202+grain*16,190+grain*15,153+grain*14,(hard*.48+soft*.21)*streak+trail*.23,.89
end

local function drag(x:number,y:number,n:number,f:number,grain:number)
	local d=y+noise(x*2,5.1)*.075
	local smudge=noise(x*4.5,d*56,9.2)*.5+noise(x*14,d*103,2.5)*.5
	local marks=smooth((.65-abs(d)) * 2)*clamp(.14+smudge*.8+n*.5+grain*.16,0,1)
	local scratch=abs(d+.19-.065*x)
	local score=smooth((.018-scratch)*118)*smooth(.35+noise(x*6.2,7.2))
	return 49+f*8,47+f*8,40+grain*5,marks*.44+score*.44,.49+smudge*.31
end

-- Occlusion falls away with distance from a support. No light direction
-- is baked in. The same caster stays grounded under white and amber light.
local function footprint(x:number,y:number,n:number,f:number,grain:number)
	local r=sqrt(x*x+y*y)
	local inner=smooth((.44-r)*3.4)
	local outer=smooth((.97-r)*1.18)
	return 22,22,20,.37*outer+.54*inner,.68
end
local function wipe(x:number,y:number,n:number,f:number,grain:number)
	local d=noise(x*2.1,29*y+2.4,8.7)*.61+noise(x*3.8,82*y,.37)*.39
	local field=smooth(1-abs(y)*.96)*clamp(.68+n*1.42+grain*.28,0,1)
	local cut=smooth((.009-abs(y+.2*x+.08))*181)*smooth((.92-abs(x))*2)
	local mix=field*clamp(.16+d*.73+f*.27,0,1)
	return 194+grain*33,193+grain*32,181+f*29,mix*.77+.42*cut,.61+d*.32-.28*cut
end

type Recipe=(number,number,number,number,number)->(number,number,number,number,number)
local recipes:{[string]:Recipe}={Rubber=tyre,Damp=pool,Scale=lime,Scuff=drag,Contact=footprint,Wipe=wipe}

local function byte(value:number):number
	return math.clamp(math.floor(value+.5),0,255)
end
function Grain.render(name:string,size:number,pause:(()->())?):(buffer,buffer)
	local map=buffer.create(size*size*4)
	local rough=buffer.create(size*size*4)
	local paint=assert(recipes[name])
	for j=0,size-1 do
		local y=(j+.5)/size*2-1
		for i=0,size-1 do
			local x=(i+.5)/size*2-1
			local n=noise(x*2.87+42.1,y*3.4-.9,12.17)
			local f=noise(x*15.7,y*16.2,1.3)
			local grain=noise(x*94,y*102,5.8)
			local r,g,b,a,v=paint(x,y,n,f,grain)
			local t=smooth((.986-max(abs(x),abs(y)))*6.4)
			local k=(j*size+i)*4
			buffer.writeu32(map,k,byte(r)+256*byte(g)+65536*byte(b)+16777216*byte(t*a*255))
			buffer.writeu32(rough,k,byte(v*255)*65793+4278190080)
		end
		if pause and j%6==5 then pause() end
	end
	return map,rough
end
return table.freeze(Grain)
