--!strict
-- Pigment directly on the native stamped header and ceramic buttons.
-- The operating numerals, signal lenses and mesh finishes are independent.
local min,max,abs,noise=math.min,math.max,math.abs,math.noise
local function rgba(r:number,g:number,b:number,a:number):number
	return r+256*g+65536*b+16777216*math.round(255*math.clamp(a,0,1))
end

-- A porcelain cap measures 185 x 76 mm. Grease darkens the return corners.
-- Flakes reveal ivory along one lip. Leave the central 96 mm entirely bare.
local function cap(u:number,v:number,side:number):number
	local x=if side==1 then u else 1-u
	local edge=min(x,1-x)
	if edge>=.24 then return 0 end
	local seal=math.min(1,(.24-edge)*7)
	local grain=noise(u*24,v*12,side+.7)
	local grit=noise(u*56,v*23,side+.9)
	local endWear=max(0,1-edge*20)
	local lip=max(0,1-min(v,1-v)*10)
	local wear=math.max(endWear,lip)*(.24+grain*.27+grit*.17)
	local thumb=math.max(0,1-((x-.098)*6)^2-((v-.71)*1.9)^2)
	local score=abs(v-(if side==1 then .57 else .82)+(x-.1)*(if side==1 then 1.3 else -.8)+.015*grit)
	if thumb>.03 and score<.022 then return rgba(246,231,192,thumb*.5*seal) end
	if v<.073 and x>.83 and grain+grit>.16 then return rgba(250,239,211,.53*seal) end
	local chip=if x<.08 and v>.76 and grain*.8+grit>.11 then .43 else 0
	return rgba(78,57,32,seal*(wear+thumb*(.14+.12*grain)+chip))
end

-- A scratched lacquer line on the stamped legend. The top is recessed under
-- the hood. The exposed lower edge catches contact when the box is serviced.
local function brass(u:number,v:number,_side:number):number
	local x=min(u,1-u)
	local y=min(v,1-v)
	if x>.05 and y>.13 then return 0 end
	local lip=max(0,1-min(x*21,y*8))
	local patina=noise(u*31,v*6,.33)
	local speck=noise(u*129,v*29,.67)
	if v>.954 and patina+speck>.12 or x<.012 and speck>.25 then
		return rgba(252,216,131,.36+.31*speck)
	end
	local rub=max(0,1-x*9)*max(0,1-(1-v)*3)
	return rgba(52,42,26,lip*(.29+.33*patina+.23*speck+.35*rub))
end

type Targets={[BasePart]:number}
type Publish=(Targets,buffer,number,number)->()
return function(scene:Instance,pause:()->(),publish:Publish)
	local pads:{Targets}={{},{},{}}
	-- Give the three jobs and freight two patterns of finger wear.
	-- Other routes retain the original glaze.
	for i=1,9 do
		local board=scene:FindFirstChild("BoardL0"..i)
		if not board then continue end
		for _,p in board:GetChildren() do
			if p.Name=="Plate" and p:IsA("BasePart") then
				local ink=p:FindFirstChild("Ink",true)
				if ink and ink:IsA("TextLabel") and ink.Text:sub(1,5)=="POWER" then
					pads[3][p]=.64+.035*i
				end
			end
		end
		for j,id in {2,3,6,9} do
			local key=board:FindFirstChild("K"..id)
			if not key or not key:IsA("BasePart") then continue end
			local weight=if id==i or id==9 then .95 else .56+.08*((i+id)%4)
			pads[1+(j+i)%2][key]=weight
		end
	end
	for side,targets in pads do
		if not next(targets) then continue end
		local width,height,shade=64,26,cap
		if side==3 then width,height,shade=160,35,brass end
		local data=buffer.create(width*height*4)
		for j=0,height-1 do
			for i=0,width-1 do
				local pixel=shade((i+.5)/width,(j+.5)/height,side)
				buffer.writeu32(data,(j*width+i)*4,pixel)
			end
			pause()
		end
		publish(targets,data,width,height)
	end
end
