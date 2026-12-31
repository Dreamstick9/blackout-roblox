--!strict
-- Original coverage and roughness masks. Parameters u,v run left to right
-- and top to bottom. The first and last texels stay clear on every side.
local Ink={}
local abs,clamp,noise,min,max,sqrt=math.abs,math.clamp,math.noise,math.min,math.max,math.sqrt
local function fade(t:number):number
	t=clamp(t,0,1)
	return t*t*(3-2*t)
end

-- The two exposed layers have different edges. Zinc polished by a moving
-- load is narrow and bright. Red-brown undercoat breaks away in flakes.
local function rake(u:number,v:number)
	local tooth=noise(78*u,93*v,3.46)
	local grit=noise(31*u,44*v,7.2)+.59*tooth
	local flank=noise(6*u,13*v,3.4)
	local track=v-.083*u+.047*u*u
	local grain=noise(u*4,track*81,1.8)
	local sweep=fade((.28-abs(track-.536+.044*flank))*5)*fade((u+.085)*2.4)
	local dent=fade((.58-u)*2.7)*fade((.15-abs(track-.658))*10)
	local abrasion=fade(.39+grain*1.86+flank*.92+grit*.38)*sweep
	local gap=min(abs(track-.53+.036*u),abs(track-.579+.009*u))
	local second=abs(track-.721+.175*u)
	local gouge=fade((.0095-gap+.006*tooth)*101)*fade((u-.185)*6.2)
		+fade((.012-second+.005*tooth)*94)*fade((.46-u)*8)
	local nick=fade((.125-abs(u-.854))*15)*fade((.13-abs(v-.462))*13)
	local breakage=max(dent,nick)*.49+sweep*.16+flank*.68+grit*.45+grain*.36
	local chip=fade((breakage-.39)*7)
	local metal=max(fade((breakage-.68+tooth*.22)*8),gouge)
	local alpha=.128*sweep+.216*abrasion+.5*chip+.383*gouge
	local r,g,b=79+metal*90+tooth*31,52+metal*123+tooth*28,39+metal*126+tooth*25
	return r,g,b,alpha,.75-.53*metal+.15*tooth
end

-- Loose cement at a transverse joint. Most of the breakage is on the lip
-- struck by a wheel. Preserve the dark straight rubber fill at the centre.
local function spall(u:number,v:number)
	local grit=noise(u*181,v*33,7.6)
	local aggregate=noise(u*67+v*.66,v*12,5.32)+grit*.67
	local veins=noise(u*23,v*4.1,9.13)
	local t=abs(v-.5)
	local chipped=noise(u*9.4,if v<.5 then 4.37 else 17.53,48.65)
	local edge=.029+.171*max(0,chipped+.57*veins+.385*aggregate)
	local broken=fade((edge-t)*52)
	local lip=fade(1-abs(t-edge-.008)*39)*fade((edge-.035)*11)
	local gritLine=fade((.131-t)*9)*(.196+abs(aggregate)*.38+veins*.19)
	local dots=fade((aggregate-.5)*6)*fade((.32-t+veins*.14)*4)
	local control=fade((t-.018)*83)*fade(min(u,1-u)*6)
	local alpha=control*(.59*broken+.39*lip+.45*dots+gritLine)
	local pale=clamp(lip+dots*.51+max(0,.94*grit-.049),0,1)
	local tone=32+120*pale+22*veins
	return tone+7,tone+5,tone,alpha,.821+.105*aggregate-.101*broken
end

-- Scattered salts migrate slightly higher than the previous tide line.
-- Broad porous darkening collects against the metal skirting at the bottom.
local function wick(u:number,v:number)
	local fleck=noise(u*179,v*44,1.89)
	local fines=noise(u*89,v*25,8.1)
	local grain=noise(u*28,v*6,7.37)
	local clay=noise(6.73*u,1.42*v,17.48)
	local top=.514+.39*clay+.21*grain+.081*fines+.032*fleck
	local h=v-top
	local pores=fade(.44+fines+.54*fleck+.64*clay)
	local tide=fade((h+.11)*5)
	local salt=fade(1-abs(h+.016)*19)*pores
	local old=fade(1-abs(h+.162-.092*grain)*27)*fade(.26+grain+.67*fines)
	local dust=fade((v-.751)*4)*(.206+.155*fines+.096*grain)
	local alpha=.242*tide*(.76+.64*pores)+.46*salt+.24*old+dust
	local mineral=clamp(1.5*salt+old+max(0,fleck-.33)*.68,0,1)
	alpha*=fade(min(u,1-u)*5.5)
	return 26+144*mineral,32+122*mineral,27+99*mineral,alpha,.77+.13*mineral-.24*tide+.12*fleck
end

local function leach(u:number,v:number)
	-- Two fixing ears. One leaves a long, intermittent oxide trace, its
	-- neighbour only a faint bloom. Their spacing comes from the casting.
	local bolt=109/280/1.78
	local right=u>.5
	local localX=u-.5-(if right then bolt else -bolt)
	local t=v/(if right then .48 else .94)
	local tooth=noise(u*83,v*112,3.93)
	local grain=noise(u*27,v*23,7.9)
	local drift=.017*noise(7.1,t*4.5,1.29)+grain*.012+.016*t
	local d=abs(localX-drift-.004*tooth)
	local flare=fade((.166-abs(localX)) * 8.1)*fade((.261-v)*4.9)
	local root=fade((.071-d+.024*grain)*18)*fade((.44-t)*2.8)
	local run=fade((.029-d+tooth*.009-.011*t)*48)*fade((1-t)*4.3)
	local wash=fade((.12-d+.032*grain)*10)*fade((.93-t)*1.65)
	local loss=fade(.711+grain*.73+tooth*.5)
	local stain=(.23*flare+.44*root+.61*run+.23*wash)*(.58+.42*loss)
	local hue=clamp(run+.21*grain+.26,0,1)
	return 65+42*hue,55+7*hue,41-10*hue,stain*(if right then .57 else 1),.87+.08*tooth-.154*run
end

-- One contact at the foot, then a very soft penumbra. This stays neutral
-- when a player switches the lights or a daylight strip is out of view.
local function foot(u:number,v:number)
	local x,y=u-.5,v-.5
	local d=sqrt(x*x+y*y)
	return 17,18,17,.51*fade((.22-d)*6.03)+.39*fade((.489-d)*2.28),.76
end

local function glides(x:number,z:number,leg:number,span:number)
	local dx,dz=abs(x)-leg,abs(z)-span
	local d=sqrt(dx*dx+dz*dz)
	local center=fade((leg+.644-abs(x))*.83)*fade((span+.571-abs(z))*.93)
	local shadow=.49*fade((.232-d)*5.8)+.31*fade((.555-d)*2.06)+.128*center
	return 18,19,18,shadow,.76
end

local function chair(u:number,v:number)
	-- The glides are 235 mm either side, 436 mm front to rear.
	return glides((u-.5)*3.14,(v-.5)*3,235/280,218/280)
end

local function formica(u:number,v:number)
	return glides((u-.5)*8.65,(v-.5)*4.1,3.228,1.175)
end

type Recipe=(number,number)->(number,number,number,number,number)
local recipes:{[string]:Recipe}={Rake=rake,Spall=spall,Wick=wick,Leach=leach,Chair=chair,Table=formica,Foot=foot}
Ink.sizes={
	Rake={144,144}, Spall={288,56}, Wick={288,72}, Leach={96,160},
	Foot={48,48}, Chair={112,112}, Table={256,112},
}
-- The dullness of broken concrete, at half the size of its colour.
Ink.coarse={Spall=2}
local function byte(v:number):number
	return clamp(math.floor(v+.5),0,255)
end

function Ink.render(name:string,w:number,h:number,pause:(()->())?):(buffer,buffer)
	local recipe=assert(recipes[name])
	local color,rough=buffer.create(w*h*4),buffer.create(w*h*4)
	for y=0,h-1 do
		local v=(y+.5)/h
		local edge=fade(min(y,h-1-y)/max(2,h*.023))
		for x=0,w-1 do
			local u=(x+.5)/w
			local red,green,blue,alpha,finish=recipe(u,v)
			local coverage=edge*fade(min(x,w-1-x)/max(2,w*.057))*alpha
			local i=(y*w+x)*4
			buffer.writeu32(color,i,byte(red)+256*byte(green)+65536*byte(blue)+16777216*byte(255*coverage))
			buffer.writeu32(rough,i,4278190080+65793*byte(255*finish))
		end
		if pause and y%4==3 then pause() end
	end
	return color,rough
end
return table.freeze(Ink)
