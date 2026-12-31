--!strict
-- A still film of condensation collects at the metal reveal. On the exposed
-- sash, water coalesces into streaks. Cold clinical panes stay clear above
-- their sill except at the very edges. Returns pigment and roughness RGBA.
local Glass={}
local clamp,min,max,noise=math.clamp,math.min,math.max,math.noise
local floor=math.floor
local function ease(t:number):number
	t=clamp(t,0,1)
	return t*t*(3-2*t)
end

function Glass.draw(w:number,h:number,exposed:boolean,pause:(()->())?):(buffer,buffer)
	local color=buffer.create(w*h*4)
	local polish=buffer.create(w*h*4)
	local seed=if exposed then .524 else 2.546
	local edgeByX:{number}={}
	for x=0,w-1 do
		local u=(x+.5)/w
		edgeByX[x]=ease((.074-min(u,1-u))*18)
	end
	for y=0,h-1 do
		local v=(y+.5)/h
		local sill=ease((v-.64)*3.36)
		local lintel=ease((.14-v)*9)
		local offset=if exposed then v*1.86 else 0
		for x=0,w-1 do
			if pause and x%24==0 then pause() end
			local u=(x+.5)/w
			local k=(y*w+x)*4
			local edge=max(sill,lintel*.45,edgeByX[x])
			if not exposed and edge==0 then
				buffer.writeu32(polish,k,116*65793+4278190080)
				continue
			end
			-- Fine irregular rivulets keep mostly vertical as the air changes.
			local pool=noise(u*13,v*4,seed)
			local line=noise(u*159+offset*.46+pool*.34,v*2.41,seed+7)
			local grain=noise(u*209,v*93,seed+16)
			local rivulet=ease((line-.236+grain*.183)*5.66)
			local bead=ease((grain-.392+pool*.18)*9)
			local frost=edge*clamp(.51+pool*.47+grain*.64,0,1)
			local wet=math.max(bead,rivulet)
			local alpha=if exposed then frost*53+wet*63+bead*36
				else frost*(72+bead*105+rivulet*72)
			-- Droplets take the lamp highlight while dry fog diffuses it.
			local luma=min(241,floor(142+grain*33+pool*17+bead*52+frost*17))
			buffer.writeu32(color,k,luma*65793+11*256+14*65536+floor(alpha)*16777216)
			local rough=floor(116+frost*84-wet*99)
			buffer.writeu32(polish,k,rough*65793+4278190080)
		end
	end
	return color,polish
end
return table.freeze(Glass)
