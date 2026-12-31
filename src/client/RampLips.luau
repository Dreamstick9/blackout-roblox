--!nonstrict
-- The edge at the top of every ramp. The floor goes away there in the dark, and painted concrete
-- says nothing about it. So there is a band of bare steel across the whole width, the zinc walked off it
-- long ago: three tenths of a stud flat on the landing, a low nose turned up towards whoever comes, and
-- as much again bent over the edge. The nose stands almost upright. That is the whole point of it: a
-- torch held level comes straight back off it from the other end of the landing, and there is a
-- bright broken line on the floor before there is anything else.
--
-- It is in five pieces and they are not all there. It only lies on the floor. Nobody trips over it,
-- nothing stops at it and no ray finds it. NightView runs this: new(ctx), step and destroy.
local Lips={}
Lips.__index=Lips
local V,C,A,RGB,M=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB,Enum.Material
local UP=Vector3.yAxis
local FLAT=V(1,0,1)
local noise=math.noise
-- {passage, half of its width, the edge, the foot of the ramp}. The floors are the ones in world/Plan.luau.
local RAMPS={
	{"L03_L06",6,V(79,6,-67),V(79,0,-42)},
	{"L09_L01",6,V(-77,12.5,-43),V(-77,6,-66)},
	{"L01_L02",6,V(-25.5,12.5,-93),V(-43.5,6,-93)},
	{"L02_L03",6,V(31.5,12.5,-93),V(49.5,6,-93)},
	{"L06_L07",6,V(76,12.5,54.75),V(76,0,21.25)},
	{"L07_L04",6,V(48.1,12.5,64),V(14.9,0,64)},
	{"L05_L09",6,V(-64.1,12.5,3),V(-30.9,0,3)},
	{"L05_L02",6,V(0,12.5,-60.1),V(0,0,-26.9)},
	{"AlphaA",5,V(-53,6,-83),V(-53,0,-65)},
	{"BetaA",5,V(59,6,-83),V(59,0,-65)},
	{"GammaA",5,V(0,12.5,98),V(-38,0,98)},
	{"DeltaB",5,V(-81,12.5,26),V(-81,0,60)},
}
Lips.Ramps=RAMPS
-- How deep it is on the floor, how thick, how high the nose is and how far it leans back.
local DEEP,THICK,NOSE,LEAN=.30,.04,.12,.05
-- Seen from no further than this.
local SEEN=130

local function steel(parent,class,name,size,cf,shade,shine)
	local p=Instance.new(class)
	p.Name,p.Size,p.CFrame=name,size,cf
	p.Color,p.Material,p.Reflectance=RGB(150,154,152):Lerp(RGB(214,216,208),shade),M.Metal,shine
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	p.TopSurface,p.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
	p.Parent=parent
	return p
end
-- One of them. Its frame is on the edge, with -Z the way down and X across.
function Lips.build(row,i)
	local model=Instance.new("Model")
	model.Name="Ramp lip "..row[1]
	local edge,foot,half=row[3],row[4],row[2]
	local base=CFrame.lookAt(edge,edge+(foot-edge)*FLAT)
	local fall=math.atan2(edge.Y-foot.Y,((foot-edge)*FLAT).Magnitude)
	local wide=(half*2-.16)/5
	for k=1,5 do
		-- Worn shorter at one end, and one a little lifted.
		local gap=.05+.16*math.abs(noise(i*3.1,k*1.7))
		local long=wide-gap
		local at=base*C(-half+.08+wide*(k-.5)+(gap*.5-.03)*(if k%2==0 then 1 else -1),0,0)*A(0,0,.004*noise(i*1.9,k*2.3+5))
		local shade=math.clamp(.55+.9*noise(i*2.7+9,k*1.3),.15,1)
		steel(model,"Part","Flat",V(long,THICK,DEEP),at*C(0,THICK*.5+.004,DEEP*.5),shade,.08)
		-- Its upright side is where they come from, and leans back enough to look them in the face.
		steel(model,"WedgePart","Nose",V(long,NOSE,LEAN),at*C(0,NOSE*.5+.004,DEEP-LEAN*.5)*A(0,math.pi,0),math.min(1,shade+.25),.14)
		steel(model,"Part","Bent edge",V(long,THICK,DEEP),at*A(-fall,0,0)*C(0,THICK*.5+.006,-DEEP*.5),shade*.8,.06)
	end
	return model
end

function Lips.new(ctx)
	return setmetatable({ctx=ctx,look=0,clock=0},Lips)
end
local function away(self)
	if self.folder then self.folder:Destroy() end
	self.folder,self.rows=nil,nil
end
function Lips:step(dt)
	self.clock+=dt
	local ctx=self.ctx
	local s=ctx.state
	local night=s and s.phase=="Active" and s.night
	local camera=workspace.CurrentCamera
	if not night or not camera or night.climb or ctx.climb and ctx.climb.on then
		if self.folder then away(self) end
		return
	end
	if not self.folder then
		self.folder,self.rows=Instance.new("Folder"),{}
		self.folder.Name="BlackoutRampLips"
		self.folder.Parent=workspace
		self.look=0
	end
	if self.clock<self.look then return end
	self.look=self.clock+.5
	local eye=camera.CFrame.Position
	for i,row in RAMPS do
		local near=(row[3]-eye).Magnitude<SEEN
		if near and not self.rows[i] then self.rows[i]=Lips.build(row,i) end
		local model=self.rows[i]
		if model and (model.Parent~=nil)~=near then model.Parent=if near then self.folder else nil end
	end
end
function Lips:destroy()
	for _,model in self.rows or {} do model:Destroy() end
	away(self)
end
return Lips
