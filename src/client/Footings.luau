-- Local floor occlusion at fixed Sculta supports. Paint once after SurfaceWear.
-- Distances use the same millimetres as the source drawings (280 mm per stud).
local Canvases=require(script.Parent.Canvases)
local Footings={}
local abs,max,min,sqrt=math.abs,math.max,math.min,math.sqrt
local function fall(d,r)
	local a=max(0,1-d/r)
	return a*a
end
local function offset(x,z,hx,hz)
	local u,v=max(abs(x)-hx,0),max(abs(z)-hz,0)
	return sqrt(u*u+v*v)
end

-- Match the straight runs and 57 mm corner radius of the gasket.
local function cabinet(x,z)
	local d=max(0,offset(x,z,448,184)-57)
	return .30*fall(d,48)+.16*fall(d,148)
end

-- A short line where the tread meets the floor, a larger soft lobe
-- directly under the wheel. The caster axle runs across local Z.
local function caster(x,z)
	local u,v=abs(x)-748,abs(z)-331
	local line=offset(u,v,14,19)
	return .51*fall(line,64)+.35*fall(offset(u,v,33,29),114)
end

-- Keep clear space between the two forks. Front rollers are in tandem,
-- with separate tread lines 92 mm apart. Steering tyres face across X.
local function truck(x,z)
	x=abs(x)
	local fork=x-238
	local wheel=x-91
	local roller=min(abs(z-734),abs(z-826))
	local steering=offset(wheel,z+516,22,15)
	local tread=offset(fork,roller,41,6)
	local rail=max(0,offset(fork,z-332,56,596)-30)
	local bridge=offset(x,z+328,245,48)
	local pump=offset(x,z+534,58,58)
	return max(
		.46*fall(steering,64)+.30*fall(offset(wheel,z+516,28,26),131),
		.47*fall(tread,48)+.28*fall(tread,91),
		.22*fall(rail,119),.12*fall(bridge,177),.15*fall(pump,184)
	)
end

-- Last column positions the map centre forward of the jack's origin.
local shapes={
	Switchboard={cabinet,80,48,1344,808,0},
	Cot={caster,96,48,2082,1096,0},
	PalletJack={truck,56,112,980,1984,160},
}
local function paint(shape,run)
	local shade,w,h,width,depth,centre=table.unpack(shape)
	local pixels=buffer.create(4*w*h)
	local since=os.clock()
	for j=0,h-1 do
		local z=((j+.5)/h-.5)*depth+centre
		for i=0,w-1 do
			local x=((i+.5)/w-.5)*width
			local a=math.round(255*shade(x,z))
			buffer.writeu32(pixels,4*(j*w+i),0x171716+16777216*a)
		end
		if j%8==7 and os.clock()-since>.001 then
			run.Heartbeat:Wait()
			since=os.clock()
		end
	end
	return pixels,Vector2.new(w,h)
end

-- Only retire the original small wheel discs and freight rectangle.
-- Keep the diffuse cot frame shade and every wet, abraded or painted mark.
local function originals(wear,cot,jack)
	local list={}
	for _,p in wear:GetChildren() do
		if p.Name~="Contact" then continue end
		local a=cot.CFrame:PointToObjectSpace(p.CFrame.Position)
		local b=jack.CFrame:PointToObjectSpace(p.CFrame.Position)
		local bed=abs(a.Y)<.03 and abs(abs(a.X)-2.67)<.01 and abs(abs(a.Z)-1.18)<.01
		local truck=abs(b.Y)<.03 and ((abs(abs(b.X)-.85)<.01 and abs(b.Z-2.79)<.01)
			or (abs(abs(b.X)-.32)<.01 and abs(b.Z+1.84)<.01))
		if bed or truck then
			local print=assert(p:FindFirstChild("WearPrint"),"Incomplete wear pass")
			list[print]=print.Transparency
		end
	end
	for _,p in jack.Parent:GetChildren() do
		if p.Name=="Contact" and (p.CFrame.Position-(jack.CFrame*CFrame.new(0,.018,-.23)).Position).Magnitude<.01 then
			list[p]=p.Transparency
		end
	end
	return list
end

local flat=CFrame.Angles(-math.pi/2,0,0)
local function mount(root,anchor,shape,master)
	local slab=Instance.new("Part")
	slab.Name=anchor:GetAttribute("Hardware")
	slab.Transparency=1
	slab.Anchored=true
	slab.CanCollide=false
	slab.CanQuery=false
	slab.CanTouch=false
	slab.CastShadow=false
	slab.Size=Vector3.new(shape[4]/280,shape[5]/280,.02)
	-- Back normal points up. Image rows therefore advance along local +Z.
	slab.CFrame=anchor.CFrame*CFrame.new(0,.012,shape[6]/280)*flat
	slab.Parent=root
	local d=master:Clone()
	d.Face=Enum.NormalId.Back
	d.Parent=slab
end

function Footings.install(world)
	local run=game:GetService("RunService")
	local shared=game:GetService("ReplicatedStorage"):FindFirstChild("Blackout")
	local makes=shared and shared:FindFirstChild("Makes")
	if not (if makes then require(makes).client(shared,0) else run:IsStudio()) or not world:GetAttribute("Detailed") then return end
	local scene=world.Scenery
	local wear=scene.Wear
	if not wear:GetAttribute("Maps") or scene:FindFirstChild("Footings") then return end
	local assets=game:GetService("AssetService")
	local root=Instance.new("Folder")
	root.Name="Footings"
	root.Parent=scene
	local maps,stamps,previous,links={},{},{},{}
	local active=true
	local function clear()
		if not active then return end
		active=false
		for _,link in links do link:Disconnect() end
		for p,alpha in previous do if p.Parent then p.Transparency=alpha end end
		root:Destroy()
		for _,stamp in stamps do stamp:Destroy() end
		for _,m in maps do Canvases.drop(m) end
	end
	links[1]=scene.Destroying:Connect(clear)
	links[2]=script.Destroying:Connect(clear)
	local function stage()
		local cot=scene.L07.DressingRoom.Mount_Cot
		local jack=scene.L09["Quarantine freight"].Mount_PalletJack
		local heads={}
		for i=1,9 do table.insert(heads,scene["BoardL0"..i].Mount_Switchboard) end
		local refs={Switchboard=heads,Cot={cot},PalletJack={jack}}
		local stock=originals(wear,cot,jack)
		local count=0
		for _ in stock do count+=1 end
		assert(count==9,"Incomplete support set")
		local bytes=0
		for _,id in {"Switchboard","Cot","PalletJack"} do
			local shape=shapes[id]
			local rgba,size=paint(shape,run)
			if not active then return end
			local image=assert(Canvases.paint(rgba,size.X,size.Y),"No surface memory available")
			table.insert(maps,image)
			bytes+=buffer.len(rgba)
			local master=assets:CreateDecalAsync({TextureContent=Content.fromObject(image)})
			if not active then master:Destroy() return end
			stamps[id]=master
		end
		-- Publish everything in one frame. Until then retain the fallback.
		for id,master in stamps do
			for _,anchor in refs[id] do mount(root,anchor,shapes[id],master) end
			master:Destroy()
		end
		table.clear(stamps)
		previous=stock
		for p in stock do p.Transparency=1 end
		root:SetAttribute("Count",#root:GetChildren())
		root:SetAttribute("Maps",#maps)
		root:SetAttribute("Bytes",bytes)
	end
	local ok,reason=pcall(stage)
	if not ok and active then
		clear()
		warn("[BLACKOUT] Contact finish / "..tostring(reason))
	end
	if active then return clear end
end
return Footings
