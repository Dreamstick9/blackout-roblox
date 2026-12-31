--!strict
-- Fixed exposure on a single side-by-side plate. The clean originals are
-- linear density bytes. Tint and grain are baked once, never while walking.
local Film={}
local w,h=384,480
local stops={
	{0,3,9,15},{16,7,21,30},{55,34,62,76},
	{115,89,131,145},{190,169,204,211},{255,239,246,245},
}
local palette:{number}=table.create(256,0)
for i=1,#stops-1 do
	local a,b=stops[i],stops[i+1]
	for s=a[1],b[1] do
		local u=(s-a[1])/(b[1]-a[1])
		local function channel(n:number)
			return math.round(a[n]+(b[n]-a[n])*u)
		end
		palette[s+1]=4278190080+channel(2)+256*channel(3)+65536*channel(4)
	end
end
function Film.size(half:boolean):(number,number)
	if half then return w/2,h/2 end
	return w,h
end

-- Two independent grains from a reproducible seed per plate. At half size,
-- integrate all four density samples before tinting, then halve the grain.
function Film.print(a:buffer,b:buffer,half:boolean,pause:(()->())?):(buffer,number,number)
	assert(buffer.len(a)==w*h and buffer.len(b)==w*h,"L07 negative size")
	local cols,rows=Film.size(half)
	local pixels=buffer.create(8*cols*rows)
	local read,put=buffer.readu8,buffer.writeu32
	local stride=if half then 2 else 1
	local gain=if half then 1/104 else 1/52
	for lane,source in {a,b} do
		local roll=if lane==1 then 745 else 358
		for y=0,rows-1 do
			local from=y*stride*w
			local offset=(y*2+lane-1)*cols*4
			for x=0,cols-1 do
				local s=read(source,from)
				if half then
					s=(s+read(source,from+1)+read(source,from+w)+read(source,from+w+1))*.25
				end
				roll=(roll*1664525+1013904223)%4294967296
				local grain=(bit32.rshift(roll,24)+bit32.extract(roll,16,8)-255)*gain
				local value=math.clamp(math.round(s+grain),0,255)
				put(pixels,offset,palette[value+1])
				offset+=4
				from+=stride
			end
			if pause and y%4==3 then pause() end
		end
	end
	return pixels,cols,rows
end
return Film
