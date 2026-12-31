--!nonstrict
-- Stationary condensation on the warm face of the inspection sash. Work in
-- full-resolution texels so a smaller map keeps the same streaks and ice.
local Canvases=require(script.Parent.Canvases)
local ColdPane={}
local abs,clamp,min,max,round,noise=math.abs,math.clamp,math.min,math.max,math.round,math.noise
local write,read=buffer.writeu32,buffer.readu8
local function ease(t)
	t=clamp(t,0,1)
	return t*t*(3-2*t)
end

-- The last two values are lateral travel and the radius of the pooled end.
local trails={
	{18,11,76,-1.8,1.56},{27,58,168,2.34,1.73},{51,9,44,1.15,1.03},
	{76,5,28,-.87,.93},{169,6,40,-1.02,1.15},{425,3,33,.91,.92},
	{545,12,59,1.72,1.24},{598,6,108,-1.42,1.78},{608,35,77,.76,.89},
	{623,17,155,2.05,1.39},{16,146,238,1.58,1.72},{41,171,233,-.72,1.47},
	{110,204,241,-1.33,1.09},{214,218,243,.75,.95},{489,205,237,1.52,1.41},
	{567,198,245,-.56,1.16},{590,137,214,-2.47,1.89},{614,183,240,-.89,1.26},
}

function ColdPane.draw(touch,pause)
	local scale=if touch then .5 else 1
	local w,h=640*scale,250*scale
	local color,rough=buffer.create(4*w*h),buffer.create(4*w*h)
	local seed=3721
	local function roll()
		seed=(seed*16807)%2147483647
		return seed/2147483647
	end
	local function put(k,tone,a,grit)
		local gray=round(clamp(tone,0,236))
		write(color,k,gray*65793+12*256+17*65536+round(clamp(a,0,220))*16777216)
		write(rough,k,4278190080+round(clamp(grit,22,237))*65793)
	end

	-- Dry glass remains transparent. The frame conducts the cold, most
	-- strongly at its corners. At the bottom the water gathers on the seal.
	for i=0,w-1 do write(rough,i*4,0xff686868) end
	for j=1,h-1 do buffer.copy(rough,j*w*4,rough,0,w*4) end
	for j=0,h-1 do
		local y=(j+.5)/scale
		local dy=min(y,250-y)
		local lower=if y>125 then 1 else 0
		local wide=dy<53
		for i=0,w-1 do
			local x=(i+.5)/scale
			local dx=min(x,640-x)
			if dx>115 and not wide then continue end
			if pause and i%128==0 then pause() end
			local edge=min(dx,dy)
			local draft=noise(x*.019,y*.027,5.418)
			local pocket=ease((119-dx-dy*.91+draft*24)/103)
			local cold=if (x<320)==(y>125) then pocket else pocket*.65
			local side=ease(1-dx/(40+41*cold+draft*21))
			local band=ease(1-dy/(21+lower*12+16*cold+draft*16))
			local film=max(side,band)+cold*.47
			if film<.008 then continue end
			local grain=noise(x*.48,y*.53,33.66)
			local flake=noise(x*.121+y*.094,y*.158-x*.051,1.337)
			local limit=5.1+lower*1.37+6*cold+draft*6.4+flake*5+grain*4.7
			local ice=ease((limit-edge)*.38+.48)
			local dew=ease((grain+.31*flake-.29)*7)*film
			local haze=film*(27+draft*15+grain*24+flake*16)
			local alpha=haze+ice*(43+51*flake+37*grain)+dew*47
			local tint=132+ice*44+dew*29+grain*31+flake*20
			put((j*w+i)*4,tint,alpha,104+film*45+ice*63-dew*95)
		end
		if pause then pause() end
	end

	-- Feather ice grows in small, uneven fans from the gasket. A branch
	-- cannot brighten a stronger crystal twice where it joins its stem.
	local function line(x,y,a,length,strength)
		local dx,dy=math.cos(a),math.sin(a)
		local n=math.ceil(length*scale*1.4)
		for step=0,n do
			local t=step/n
			local u,v=(x+dx*length*t)*scale-.5,(y+dy*length*t)*scale-.5
			local peak=strength*(1-.57*t)
			for j=math.floor(v),math.floor(v)+1 do
				if j<0 or j>=h then continue end
				for i=math.floor(u),math.floor(u)+1 do
					if i<0 or i>=w then continue end
					local k=(j*w+i)*4
					local alpha=peak*(1-abs(i-u))*(1-abs(j-v))
					if alpha>read(color,k+3) then put(k,203+22*t,alpha,214) end
				end
			end
		end
	end
	for n=1,158 do
		local top=n%2==0
		local across=n<=103
		local span=if across then 640 else 250
		local offset=roll()^1.78*span*.5
		local pos=if roll()<.5 then offset else span-offset
		local x=if across then pos elseif top then 1 else 639
		local y=if not across then pos elseif top then 1 else 249
		local normal=if across then (if top then math.pi/2 else -math.pi/2) elseif top then 0 else math.pi
		local a=normal+(roll()-.5)*1.53
		local length=5+roll()*(6+19*ease(1-offset/96))
		local strength=(93+100*roll())*(.6+.4*scale)
		line(x,y,a,length,strength)
		for tooth=1,math.floor(length/1.64) do
			local t=(tooth*1.64-.68*roll())/length
			local u,v=x+math.cos(a)*length*t,y+math.sin(a)*length*t
			local sign=if tooth%2==0 then 1 else -1
			line(u,v,a+sign*(.81+roll()*.29),length*(1-t)*(.21+roll()*.34),strength*.87)
		end
		if pause and n%4==0 then pause() end
	end

	-- A hanging drop has a clear belly, a darker upper rim and a small
	-- catchlight. The bright crescent on the lower edge follows gravity.
	local function bead(x,y,r,stretch,strength)
		local cx,cy=x*scale-.5,y*scale-.5
		local rx,ry=r*scale,r*scale*stretch
		for j=max(0,math.floor(cy-ry)),min(h-1,math.ceil(cy+ry)) do
			local v=(j-cy)/(ry+.28)
			for i=max(0,math.floor(cx-rx)),min(w-1,math.ceil(cx+rx)) do
				local u=(i-cx)/((rx+.28)*(1+.14*v))
				local d=u*u+v*v
				if d>1.19 then continue end
				local k=(j*w+i)*4
				local rim=ease((d-.16)*2)
				local glint=ease(1-((u+.29)^2+(v+.36)^2)*3.84)
				local caustic=ease((v+.28*u-.08)*2.32)
				local wet=ease((1.19-d)*2.1)*min(1,rx*1.34)*strength
				local a=wet*(18+58*rim+134*glint+caustic*64)
				put(k,49+171*caustic+187*glint,a+(1-wet)*read(color,k+3),37)
			end
		end
	end
	for n=1,1070 do
		local side=roll()<.45
		local x=if side then 6+roll()^2*81 else roll()*640
		local y=if side then roll()*250 else 6+roll()^2*44
		if roll()<.56 then y=250-y end
		if roll()<.47 then x=640-x end
		local coast=min(x,640-x,y,250-y)
		local damp=ease((55-coast+noise(x*.042,y*.049,4.9)*27)/39)
		bead(x,y,.36+roll()^4*1.08,1+.35*roll(),.22+.78*damp)
		if pause and n%36==0 then pause() end
	end
	for _,trail in trails do
		local x,first,last,drift,r=table.unpack(trail)
		local function path(t,y)
			return x+drift*t+noise(x*.61,y*.053,2.16)*1.63+noise(x,y*.13,8.32)*.43
		end
		for j=math.ceil(first*scale),math.floor(last*scale) do
			local y=(j+.5)/scale
			local t=(y-first)/(last-first)
			local u=path(t,y)*scale-.5
			local width=.79*r*scale
			local water=ease(t*10)*(.65+.84*noise(x*.57,y*.086,3.79))
			for i=math.floor(u-width),math.ceil(u+width) do
				local k=(j*w+i)*4
				local lip=ease(1-abs(abs(i-u)-width)*1.21)
				local coverage=water*(if touch then .81 else 1)
				local a=read(color,k+3)*(1-.76*coverage)+coverage*(7+lip*53)
				put(k,if i<u then 66 else 187,a,51)
			end
		end
		bead(path(1,last),last,r,1.39,1)
		if pause then pause() end
	end
	return color,rough,w,h
end

-- Yield during production. Do not publish partial textures or leave image
-- allocations behind if the player exits during CreateDecalAsync.
function ColdPane.mount(pane,touch,alive)
	local token={ready=false}
	local images={}
	local decal,cleanup
	local stopped,cancelled=false,false
	function token:destroy()
		if stopped then return end
		stopped=true
		self.ready=false
		if cleanup then cleanup:Disconnect() cleanup=nil end
		if decal then decal:Destroy() decal=nil end
		for _,image in images do Canvases.drop(image) end
		table.clear(images)
	end
	local function current()
		return not stopped and pane.Parent~=nil and alive()
	end
	local ok,reason=pcall(function()
		if not current() then return end
		cleanup=pane.Destroying:Connect(function() token:destroy() end)
		local run=game:GetService("RunService")
		local assets=game:GetService("AssetService")
		local start=os.clock()
		local function pause()
			if os.clock()-start<.00075 then return end
			run.Heartbeat:Wait()
			if not current() then
				cancelled=true
				error("Sash removed",0)
			end
			start=os.clock()
		end
		local color,rough,w,h=ColdPane.draw(touch,pause)
		if not current() then return end
		local function content(data)
			local image=Canvases.paint(data,w,h)
			if not image then return nil end
			table.insert(images,image)
			return Content.fromObject(image)
		end
		local pigment=assert(content(color),"No image capacity")
		pause()
		local polish=content(rough)
		if not current() then return end
		local created=assets:CreateDecalAsync({TextureContent=pigment,RoughnessMapContent=polish})
		if stopped then created:Destroy() return end
		decal=created
		if not current() then return end
		decal.Face=Enum.NormalId.Back
		decal.Name="Cold film"
		decal.Parent=pane
		token.ready=true
	end)
	if not ok and not cancelled and not stopped then token.reason=tostring(reason) end
	if not token.ready then token:destroy() end
	return token
end

return table.freeze(ColdPane)
