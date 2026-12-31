--!strict
-- One full passage across U and sixteen studs along V. Only V repeats.
-- Keep the permanent and shutter guide stripes on their own geometry.
local WalkFinish={}
local abs,noise,clamp,max,round,sqrt=math.abs,math.noise,math.clamp,math.max,math.round,math.sqrt
local read,write=buffer.readf32,buffer.writeu32
local function fade(x:number):number
	local a=clamp(x,0,1)
	return a*a*(3-2*a)
end
local function byte(x:number):number
	return round(clamp(x,0,255))
end
local function pack(r:number,g:number,b:number):number
	return 4278190080+byte(r)+256*byte(g)+65536*byte(b)
end
local function roll(x:number,v:number,h:number,t:number,a:number,gain:number):number
	local f=noise(x,v*h,t)
	return if a==0 then f else (f+(noise(x,(v-1)*h,t)-f)*a)*gain
end

-- Use the same relief as the poured surface, including the saw cut and
-- polished grit. Wrap the derivative at the ends and clamp at the walls.
local function normals(height:buffer,px:number,output:buffer,pause:(()->())?)
	local row=4*px
	local du,dv=px/(2*12*280),px/(2*16*280)
	for j=0,px-1 do
		local top=if j==0 then (px-1)*row else -row
		local bottom=if j==px-1 then -(px-1)*row else row
		for i=0,px-1 do
			local k=j*row+i*4
			local u=(read(height,if i==0 then k else k-4)-read(height,if i==px-1 then k else k+4))*du
			local v=(read(height,k+bottom)-read(height,k+top))*dv
			local z=127.5/sqrt(1+u*u+v*v)
			write(output,k,pack(127.5+z*u,127.5+z*v,127.5+z))
		end
		if pause and j%6==5 then pause() end
	end
end

function WalkFinish.render(wet:boolean,px:number,pause:(()->())?)
	local bytes,row=px*px*4,px*4
	local color,rough,bump=buffer.create(bytes),buffer.create(bytes),buffer.create(bytes)
	local height=buffer.create(bytes)
	local joints=if wet then 3 else 2
	local seed=if wet then 8.74 else 1.31
	local step=16/px
	for j=0,px-1 do
		local v=(j+.5)/px
		-- Keep aggregate contrast through the blend between two noise fields.
		local mix=fade(v*4-3)
		local gain=1/sqrt(1-2*mix*(1-mix))
		local track=roll(2.14,v,2.8,seed,mix,gain)*.31
		local joint=((v*joints)%1-.5)*16/joints
		for i=0,px-1 do
			local u=(i+.5)/px
			local x=(u-.5)*12
			local wall=6-abs(x)
			local wash=roll(u*4.3,v,5.7,seed,mix,gain)
			local grit=roll(u*29,v,39,seed+2.1,mix,gain)
			local grain=roll(u*179,v,241,seed+4.5,mix,gain)
			local stone=roll(u*94,v,123,seed+6.2,mix,gain)+grain*.53
			local dark=fade((-stone-.41)*6)
			local quartz=fade((stone-.48)*7)

			-- A cart burnishes two broken trails inside the trowelled centre.
			local lane=fade((3.26-abs(x)+.52*wash)*.58)
			local distance=abs(abs(x-track)-1.27)
			local rut=fade((.31-distance+.049*grit)*5)*fade(.63+grit+wash*.44)
			local comb=roll(u*131+wash*.58,v,6.7,seed+8.34,mix,gain)
			local burnish=lane*(.48+comb*.41)+rut*.47
			local foot=fade((.62-wall)*1.62)
			local water,salt,film=0,0,0
			if wet then
				-- A broken drying line follows the gutters beside both guides.
				-- Its mask remains wide enough at the narrower shutter throats.
				local tide=1.76-wall+wash*1.31+grit*.49+grain*.21
				salt=fade(1-abs(tide+.098)*6)*fade(.61+grit+grain*.54)
				water=fade((tide+.17)*2.96)*fade((wall-.64)*2.6)
				film=water*fade(.85+wash*.85+grit*.45)
			end

			-- Cover the 14 mm joint by area, including at half resolution.
			local cut,chip=0,0
			if abs(joint)<.22 then
				local d=abs(joint+.009*grit)
				cut=clamp(.5+(.025-d)/step,0,1)
				chip=fade((.063+max(0,grit+.64*stone)*.115-d)*21)
			end
			local tone=wash*11+grit*7+grain*13+stone*4+quartz*20-dark*15+comb*5
				+burnish*4-foot*38-rut*6-12*water-5*film+14*salt-48*cut-10*chip
			tone=max(-78,tone)
			local s=.56+grit*.084+wash*.081+grain*.061-burnish*.26+dark*.11+salt*.08
			s+=(.15+wash*.063-s)*film+.23*cut+.072*chip
			local relief=(grit*.82+grain*.88+comb*.32+quartz*.34-dark*.89)*(1-.33*burnish)*(1-.82*film)
			local k=j*row+i*4
			write(color,k,pack(99+tone+salt*6+quartz*4,105+tone,102+tone-quartz*5-salt*6))
			write(rough,k,4278190080+65793*byte(255*clamp(s,.10,.89)))
			buffer.writef32(height,k,relief-cut*3.72-chip*1.25)
		end
		if pause and j%2==1 then pause() end
	end
	normals(height,px,bump,pause)
	return color,rough,bump
end
return table.freeze(WalkFinish)
