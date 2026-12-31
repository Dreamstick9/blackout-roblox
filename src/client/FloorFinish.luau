--!strict
-- Local print in slab space. Each repeat follows an integer number of
-- expansion bays. -1 stud offset accounts for the original upstand.
local Rolls={}
local abs,noise,max,clamp,round,floor,sqrt=math.abs,math.noise,math.max,math.clamp,math.round,math.floor,math.sqrt
local profiles={
	L02={span=4,size=512},
	L04={span=3,size=432},
	L07={span=4,size=384},
}
function Rolls.bounds(id:string,w:number,d:number,touch:boolean)
	local p=profiles[id]
	return (w-2)/math.ceil((w-2)/4)*p.span,(d-2)/math.ceil((d-2)/4)*p.span,p.size/(if touch then 2 else 1)
end
local function smooth(a:number)
	local s=clamp(a,0,1)
	return s*s*(3-2*s)
end
-- Blend translated copies only around the two wrapping edges.
local function fabric(x:number,z:number,sx:number,sz:number,t:number)
	local k,h=smooth(6*x-5),smooth(6*z-5)
	local a,b=x*sx,z*sz
	local c=noise(a,b,t)
	if k>0 then c+=(noise(a-sx,b,t)-c)*k end
	if h<=0 then return c end
	local d=noise(a,b-sz,t)
	if k>0 then d+=(noise(a-sx,b-sz,t)-d)*k end
	return c+(d-c)*h
end
local function value(x:number):number return round(clamp(x,0,255)) end
local function pack(r:number,g:number,b:number):number
	return 4278190080+value(r)+256*value(g)+65536*value(b)
end
local function edge(x:number,count:number,px:number)
	local v=x*count
	local a=(v-round(v))*(px/count)
	local d=abs(a)
	local blend=smooth(1.28-d)
	return blend,math.sign(a)*smooth(1.91-d),floor(v)
end
function Rolls.render(id:string,px:number,pause:(()->())?)
	local bytes=px*px*4
	local color,rough,relief=buffer.create(bytes),buffer.create(bytes),buffer.create(bytes)
	local med,bay=id=="L07",id=="L04"
	local div=profiles[id].span
	for j=0,px-1 do
		local z=(j+.5)/px
		for i=0,px-1 do
			local x=(i+.5)/px
			local w=fabric(x,z,4.5,4.1,9.8)
			local f=fabric(x,z,27,24,3.87)
			local n=noise(x*256,z*256,12.613)
			local h=noise(x*256,z*256,9.52)
			local sx,dx=edge(x,div,px)
			local sz,dz=edge(z,div,px)
			local seam=max(sx,sz)
			local r,g,b,s,rx,rz
			if bay then
				-- Speckled quarry tile, bonded into courses of three.
				local a,t,u=edge(x,div*3,px)
				local c,l,v=edge(z,div*3,px)
				local grout=max(a,c)
				local kiln=noise(u*1.843,v*1.554,2.813)
				local tone=kiln*11+f*4+n*9+w*5-grout*17-seam*13
				r,g,b=127+tone,121+tone,101+tone
				s=.353+kiln*.06+f*.08+grout*.22
				rx,rz=n*.033-t*.145,h*.043+l*.145
			elseif med then
				-- Fine mottling with lengthwise warm strands in the sheet.
				local grain=fabric(x,z,110,8,5.2)
				local streak=fabric(x,z,58,11,6.8)
				local weld=edge(x,div/2,px)
				local tone=f*5+w*6+n*6+grain*7+streak*6-weld*5-seam*25
				r,g,b=111+tone,119+tone,109+tone
				s=.312+grain*.055+streak*.065+w*.12+seam*.14
				rx,rz=streak*.019-dx*.067,n*.018+dz*.067
			else
				-- Overlapping wax passes, sand and exposed mica.
				local mark=fabric(x,z,47.5,3,1.37)
				local dark=smooth((-n-.426)*6)
				local white=smooth((n-.515)*6)
				local tone=f*5+w*8+mark*3+n*8-dark*13+white*20-seam*35
				r,g,b=104+tone,117+tone,118+tone
				s=.323+f*.069+w*.09+mark*.1+dark*.145+seam*.21
				rx,rz=n*.04-dx*.076,h*.027+dz*.076
			end
			local k=(j*px+i)*4
			buffer.writeu32(color,k,pack(r,g,b))
			buffer.writeu32(rough,k,4278190080+65793*value(255*s))
			buffer.writeu32(relief,k,pack(127.5+rx*127.5,127.5+rz*127.5,127.5+127.5*sqrt(max(0,1-rx*rx-rz*rz))))
		end
		if pause and j%3==2 then pause() end
	end
	return color,rough,relief
end
return table.freeze(Rolls)
