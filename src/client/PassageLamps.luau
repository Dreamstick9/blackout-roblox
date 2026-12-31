--!nonstrict
-- Battery lamps in the long passages. Somebody hung them there when the power first went and
-- nobody has changed the cells since: each of them is hardly more than a point to walk to,
-- three or four in every passage of more than sixty studs.
--
-- They are here for what they do when he comes. They go out one after the other, the
-- farthest first, each with one clack, and it stays dark for four seconds (LampLife.shadow).
-- From the moment the band is off his wrist they go out behind whoever has passed, with all
-- the other lamps in there (ctx.lastLight). White light is power. These are yellow, and none
-- of them has anything to do with being safe.
--
-- A lamp is a plain box, a cage and a glass, one model, "Battery lamp", so that a sculpted
-- one can take its place. NightView runs this: new(ctx), step, cue and destroy.
local package=script.Parent
local Life=require(package.LampLife)
local Lamps={}
Lamps.__index=Lamps
local V,C,A,RGB,M=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB,Enum.Material
local UP=Vector3.yAxis
local clamp,noise,pi=math.clamp,math.noise,math.pi
local YELLOW,COAL,CASE,BARE=RGB(238,186,112),RGB(38,31,22),RGB(66,70,58),RGB(120,116,102)
-- Over the lockers and the signs, and under the pipes.
local HIGH=9
local POWER,REACH=.44,11
-- Farther off than this nobody can tell whether it is on.
local SEEN,HEARD=150,78
-- {passage, half of its width, from, to, {how far along, which wall}, ...}. The floors are the
-- ones in world/Plan.luau. Right of whoever walks from the one to the other is 1.
local ROUTES={
	{"L09_L01",6,V(-77,12.5,-24),V(-77,12.5,-43),{.45,1}},
	{"L09_L01",6,V(-77,12.5,-43),V(-77,6,-66),{.5,-1}},
	{"L09_L01",6,V(-77,6,-66),V(-77,6,-84),{.25,1}},
	{"L03_L06",6,V(79,6,-84),V(79,6,-67),{.55,1}},
	{"L03_L06",6,V(79,6,-67),V(79,0,-42),{.5,-1}},
	{"L03_L06",6,V(79,0,-42),V(79,0,-20),{.5,1}},
	{"L08_L05",6,V(-62,0,76),V(-42,0,22),{.16,1},{.5,-1},{.84,1}},
	{"AlphaA",5,V(-53,6,-83),V(-53,0,-65),{.5,1}},
	{"AlphaA",5,V(-53,0,-65),V(-53,0,-55),{.3,-1}},
	{"AlphaA",5,V(-53,0,-47),V(-42,0,-22),{.2,1},{.85,-1}},
	{"AlphaB",5,V(-24,12.5,-71),V(-44.5,12.5,-42),{.25,1},{.7,-1}},
	{"AlphaB",5,V(-44.5,12.5,-42),V(-65,12.5,-13),{.25,1},{.75,-1}},
	{"BetaA",5,V(59,6,-83),V(59,0,-65),{.5,-1}},
	{"BetaA",5,V(59,0,-65),V(59,0,-57),{.3,1}},
	{"BetaA",5,V(59,0,-49),V(42,0,-23),{.25,-1},{.8,1}},
	{"GammaA",5,V(35,12.5,84),V(20,12.5,84),{.5,1}},
	{"GammaA",5,V(0,12.5,98),V(-38,0,98),{.15,-1},{.7,1}},
	{"GammaA",5,V(-38,0,98),V(-53,0,98),{.6,-1}},
	{"GammaB",5,V(56,12.5,56),V(37.8,12.5,26),{.45,1}},
	{"GammaB",5,V(37.8,12.5,11),V(37.8,12.5,-66),{.18,-1},{.5,1},{.85,-1}},
	{"DeltaA",5,V(-45,6,-115),V(3,6,-115),{.25,1},{.72,-1}},
	{"DeltaA",5,V(3,6,-115),V(51,6,-115),{.3,1},{.75,-1}},
}
-- Every one of them: the passage, and a frame on the wall that looks into it.
function Lamps.sites()
	local out={}
	for _,row in ROUTES do
		local walk,half,a,b=row[1],row[2],row[3],row[4]
		local d=((b-a)*V(1,0,1)).Unit
		local right=d:Cross(UP)
		for i=5,#row do
			local side=row[i][2]
			local at=a:Lerp(b,row[i][1])+UP*HIGH+right*(side*half)
			table.insert(out,{walk=walk,cf=CFrame.lookAt(at,at-right*side),side=side})
		end
	end
	return out
end
Lamps.High,Lamps.Reach,Lamps.Power=HIGH,REACH,POWER

local function part(parent,name,size,cf,colour,material)
	local p=Instance.new("Part")
	p.Name,p.Size,p.CFrame,p.Color,p.Material=name,size,cf,colour,material or M.Metal
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	p.TopSurface,p.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
	p.Parent=parent
	return p
end
local function hang(folder,site,i)
	local m=Instance.new("Model")
	m.Name="Battery lamp"
	m:SetAttribute("Walk",site.walk)
	-- It has hung there for years, and never quite straight.
	local at=site.cf*A(0,0,.05*noise(i*3.7,1.3))
	part(m,"Case",V(1.02,.46,.30),at*C(0,0,-.15),CASE,M.CorrodedMetal)
	part(m,"Lid",V(1.06,.07,.34),at*C(0,.25,-.15),CASE,M.Metal)
	part(m,"Strap",V(.09,.50,.33),at*C(-.34,0,-.15),BARE)
	part(m,"Hook",V(.26,.13,.08),at*C(0,.34,-.03),BARE)
	local neck=part(m,"Collar",V(.10,.36,.36),at*C(.14,-.02,-.33)*A(0,pi*.5,0),BARE)
	neck.Shape=Enum.PartType.Cylinder
	local glass=part(m,"Glass",V(.27,.27,.27),at*C(.14,-.02,-.41),COAL,M.SmoothPlastic)
	glass.Shape=Enum.PartType.Ball
	for _,turn in {0,pi*.5} do part(m,"Guard",V(.03,.36,.03),at*C(.14,-.02,-.56)*A(0,0,turn),BARE) end
	local mouth=part(m,"Mouth",V(.1,.1,.1),at*C(.14,-.1,-.85),COAL)
	mouth.Transparency=1
	local light=Instance.new("PointLight")
	light.Name="Battery"
	light.Color,light.Range,light.Brightness,light.Enabled,light.Shadows=YELLOW,REACH,0,false,false
	light.Parent=mouth
	m.Parent=folder
	return {model=m,walk=site.walk,at=glass.CFrame.Position,glass=glass,light=light,seed=i*7.31,shown=-1}
end

function Lamps.new(ctx)
	return setmetatable({ctx=ctx,clock=0,look=0},Lamps)
end
local function build(self)
	local folder=Instance.new("Folder")
	folder.Name="BlackoutPassageLamps"
	folder.Parent=workspace
	self.folder,self.rows=folder,{}
	for i,site in Lamps.sites() do self.rows[i]=hang(folder,site,i) end
end
local function away(self)
	if self.folder then self.folder:Destroy() end
	self.folder,self.rows=nil,nil
end

local function clack(self,row,eye)
	local dread=self.ctx.dread
	if not dread or not dread.foley or (row.at-eye).Magnitude>HEARD then return end
	dread:foley("Tock",row.at,.95,.5)
	dread:foley("Plate1",row.at,.18,1.8,.01)
end

function Lamps:step(dt)
	dt=clamp(dt,0,.25)
	self.clock+=dt
	local ctx=self.ctx
	local s=ctx.state
	local night=s and s.phase=="Active" and s.night
	local camera=workspace.CurrentCamera
	if not night or not camera or night.climb or ctx.climb and ctx.climb.on then
		if self.folder then away(self) end
		return
	end
	if not self.folder then build(self) end
	local eye,now=camera.CFrame.Position,ctx.now()
	local gain=ctx.lights and ctx.lights.gain and ctx.lights.gain() or 1
	local wave,last,calm=ctx.coldRun,ctx.lastLight,ctx.settings.reduced
	if wave and now-wave.at>Life.Wave then wave=nil end
	for _,row in self.rows do
		local far=(row.at-eye).Magnitude
		local k=0
		if far<SEEN then
			-- The last of the cell. It sinks a little, and thinks better of it.
			k=if calm then .9 else .88+.16*noise(self.clock*.31,row.seed)
			if wave then
				local gone=Life.shadow(wave,row.at,now)
				if gone>.5 and row.ran~=wave.at then
					row.ran=wave.at
					-- One that is out already has nothing to say.
					if not last or not last.scale or last:scale(row.walk)>.5 then clack(self,row,eye) end
				end
				k*=1-gone
			end
			if last and last.scale then k*=last:scale(row.walk) end
			if k<.02 then k=0 end
		end
		if math.abs(k-row.shown)<.012 and (k>0)==(row.shown>0) and self.gain==gain then continue end
		row.shown=k
		row.light.Brightness=POWER*k*gain
		if row.light.Enabled~=(k>0) then row.light.Enabled=k>0 end
		row.glass.Color=COAL:Lerp(YELLOW,k)
		local stuff=if k>0 then M.Neon else M.SmoothPlastic
		if row.glass.Material~=stuff then row.glass.Material=stuff end
	end
	self.gain=gain
end

-- Along the ceiling. Where it goes is the same for everybody who is in there, and what it
-- sounds like is in Omens. src/server/Overhead.luau says when.
function Lamps:cue(kind,pos,detail,epoch)
	if kind~="Overhead" or not pos then return end
	local ctx=self.ctx
	local s,omens,camera=ctx.state,ctx.omens,workspace.CurrentCamera
	if not s or not ctx.me or ctx.me.life~="Up" or not camera or not omens or not omens.trigger or epoch and s.epoch and epoch<s.epoch then return end
	if (camera.CFrame.Position-pos).Magnitude>40 then return end
	local x,z=string.match(tostring(detail or ""),"^%d+ (%-?[%d%.]+) (%-?[%d%.]+)$")
	if x then omens:trigger("Duct",{from=pos,way=V(tonumber(x),0,tonumber(z))}) end
end

function Lamps:destroy() away(self) end
return Lamps
