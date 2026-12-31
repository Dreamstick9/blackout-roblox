-- The floor owns the suit now. It must survive the character going away.
--
-- It is the suit that they had on, the same cut, with their own mark on the back, face down where it
-- happened, one arm out before it. The cap has come off and lies beside the head. Their
-- name is sewn on under the mark. The torch burns on on the floor as long as LastTorch leaves it
-- there, not quite steadily, so that one finds them by a light at the end of a passage. The
-- body, the cap and the marks on the floor stay until the act is played again.
local Patterns=require(script.Parent.WorkwearPatterns)
local Bones=require(script.Parent.WorkwearMotion)
local Aftermath={}
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local up=Vector3.yAxis
local coal=Color3.fromRGB(24,25,26)
local rubber=Color3.fromRGB(34,35,31)
local tape=Color3.fromRGB(150,130,88)
local burn=Color3.fromRGB(236,200,140)
local POWER,REACH=.75,25
-- How far it is along a body: hip to knee and to the ankle, shoulder to elbow and to the wrist.
local THIGH,SHIN,ARM,FORE=282/280,266/280,235/280,259/280
-- The hips are behind the middle of what lies there, and the back is this high.
local SEAT,LIES=.85,.54
local function shape(group,name,size,at,colour,material)
	local p=Instance.new("Part")
	p.Name,p.Size,p.CFrame=name,size,at
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery=true,false,false,false
	p.Color,p.Material=colour,material or Enum.Material.Fabric
	p.Parent=group
	return p
end

-- Where everything goes. base is on the floor, its -Z toward the head. fore and back are how
-- much room there is that way: against a wall the arm stays at the side and the knees are drawn up.
function Aftermath.lay(base,fore,back)
	local out={arms={},legs={}}
	local prone=CFrame.fromMatrix(Vector3.zero,Vector3.xAxis,-Vector3.zAxis,Vector3.yAxis)
	local function at(x,y,z) return base*V(x,y,z) end
	out.hips=base*C(0,LIES,SEAT)*prone*A(.05,0,0)
	out.chest=base*C(0,LIES,SEAT)*prone*A(-.03,.05,0)
	-- On one cheek.
	out.head=C(out.chest*V(0,615/280,0))*out.chest.Rotation*A(-.06,1.18,.10)
	local side=base.RightVector
	for _,s in {-1,1} do
		local shoulder=out.chest*V(s*235/280,392/280,0)
		-- The right one reached for something. The other lies along the body with the palm up.
		local reached=s==1 and fore>3.1
		local wrist=if reached then at(1.16,.17,-2.14) else at(s*1.32,.17,.94-.07*s)
		local elbow=Bones.joint(shoulder,wrist,ARM,FORE,side*s)
		local hand=CFrame.lookAt(Vector3.zero,base:VectorToWorldSpace(if reached then V(.12,0,-1) else V(s*.12,0,1)),
			if reached then base.UpVector else -base.UpVector)
		out.arms[s]={upper=Bones.bone(shoulder,elbow,side),fore=Bones.bone(elbow,wrist,side),
			hand=C(wrist)*hand*C(-.024*s,-.055,-.349)}
		local hip=out.hips*V(s*100/280,0,0)
		-- One leg straight and the other with the knee out.
		local far=math.clamp(back-SEAT-1.05,.75,if s==1 then 1.88 else 1.5)
		local ankle=at(if s==1 then .50 else -.86,.33,SEAT+far)
		local knee=Bones.joint(hip,ankle,THIGH,SHIN,side*s-up*.05)
		-- The instep is on the floor and the sole looks up.
		local toe=base:VectorToWorldSpace(V(s*.34,-.10,1).Unit)
		out.legs[s]={thigh=Bones.bone(hip,knee,side),shin=Bones.bone(knee,ankle,side),
			boot=CFrame.lookAt(ankle,ankle+toe,-base.UpVector)}
	end
	return out
end

local function put(suit,g,frame)
	for i=g.from,g.to do suit.parts[i].CFrame=frame*suit.offsets[i] end
end

local function fallen(self,p)
	local rays,wear=self.rays,self.ctx.workwear
	local pose=p.death.pose
	local hit=workspace:Raycast(pose.Position,-up*7,rays)
	local at=if hit then hit.Position else pose.Position-up*3
	local normal=if hit then hit.Normal else up
	local along=normal:Cross(pose.RightVector)
	local base=CFrame.lookAt(at,at+along,normal)
	local function room(z)
		local wall=workspace:Raycast(base*V(0,.8,0),base:VectorToWorldSpace(V(0,0,z)),rays)
		return if wall then (wall.Position-base*V(0,.8,0)).Magnitude else math.abs(z)
	end
	local group=Instance.new("Model")
	group.Name="Fallen"..p.slot
	local lies=Aftermath.lay(base,room(-4.4),room(4.6))
	local suit=Patterns.new(p.slot,wear and wear.pattern,wear and wear.shelf,1)
	put(suit,suit.head,lies.head)
	put(suit,suit.chest,lies.chest)
	put(suit,suit.hips,lies.hips)
	for _,s in {-1,1} do
		local limb,arm,leg=suit[s],lies.arms[s],lies.legs[s]
		put(suit,limb.upper,arm.upper)
		put(suit,limb.fore,arm.fore)
		put(suit,limb.hand,arm.hand)
		put(suit,limb.thigh,leg.thigh)
		put(suit,limb.shin,leg.shin)
		put(suit,limb.boot,leg.boot)
		-- An open hand.
		if limb.hand.Grip then limb.hand.Grip.LocalTransparencyModifier,limb.hand.Reach.LocalTransparencyModifier=1,0 end
	end
	-- What was on the head lies beside it.
	for i=suit.head.from,suit.head.to do
		local part=suit.parts[i]
		if part.Name=="Cap" or part.Name=="Peak" or part.Name=="Tape" then part.Transparency=1 end
	end
	suit.lens.Color,suit.lens.Material=Color3.fromRGB(102,120,121),Enum.Material.SmoothPlastic
	suit.model.Name="Suit"
	suit.model.Parent=group
	local cap=Patterns.returnedCap(base*C(-1.62,.30,-1.72)*A(.18,.75,-.42),p.slot)
	cap.Name="Cap"
	cap.Parent=group
	-- Sewn on across the back, under the mark. It is read from right over it.
	local badge=shape(group,"Name strip",V(1.18,.30,.03),lies.chest*C(0,.45,.455)*A(.06,0,0),tape)
	local patch=Instance.new("SurfaceGui")
	patch.Face,patch.CanvasSize,patch.Parent=Enum.NormalId.Back,Vector2.new(336,86),badge
	local text=Instance.new("TextLabel")
	text.Size,text.BackgroundTransparency=UDim2.fromScale(1,1),1
	text.TextColor3,text.Font,text.TextScaled=coal,Enum.Font.RobotoCondensed,true
	text.Text,text.Parent=p.name or "",patch
	-- The way that they were pulled before he let go of them.
	for i=1,4 do
		shape(group,"Drag",V(.045*i,.012,1.9+i*.25),base*C(i*.23-.61,.015,4.1+.1*i)*A(0,-.05+.02*i,0),rubber)
	end
	local torch=shape(group,"Torch",V(.29,.29,.89),base*C(1.45,.16,.6)*A(0,-1.05,0),coal)
	local lens=shape(group,"Lens",V(.28,.28,.04),torch.CFrame*C(0,0,-.45),burn,Enum.Material.Neon)
	local beam=Instance.new("SpotLight")
	beam.Color,beam.Brightness,beam.Angle,beam.Range=burn,POWER,34,REACH
	beam.Shadows,beam.Parent=true,lens
	-- A little of it comes back off the floor, and that is what is seen from far away.
	local pool=Instance.new("PointLight")
	pool.Color,pool.Brightness,pool.Range,pool.Shadows=burn,POWER*.5,9,false
	pool.Parent=lens
	group.Parent=workspace
	return group,{beam=beam,pool=pool,lens=lens}
end

-- A cell that is nearly done. It sinks and recovers, and once in a while it all but goes. Never
-- quicker than twice in a second.
local function guttering(lamp,t,seed,calm)
	local k=if calm then .9 else .86+.22*math.noise(t*.9,seed)
	local dip=math.noise(t*.31,seed+7.7)
	if not calm and dip>.24 then k*=1-math.min(.75,(dip-.24)*5) end
	k=math.clamp(k,.1,1)
	lamp.beam.Brightness,lamp.pool.Brightness=POWER*k,POWER*.5*k
	lamp.lens.Color=coal:Lerp(burn,.35+.65*k)
end

function Aftermath.bodies(self,crew)
	self.fallen=self.fallen or {}
	for slot,old in self.fallen do
		local p=crew and crew[slot]
		if not p or not p.death or old.id~=p.userId or old.at~=p.death.at then
			old.model:Destroy()
			self.fallen[slot]=nil
		end
	end
	for slot,p in crew or {} do
		if p.death and not self.fallen[slot] then
			local model,lamp=fallen(self,p)
			self.fallen[slot]={model=model,lamp=lamp,id=p.userId,at=p.death.at}
		end
		local night=self.ctx.state and self.ctx.state.night
		local lamps=night and night.lasttorch
		local row=self.fallen[slot]
		if row and lamps and lamps[tostring(slot)] and not row.gone then
			row.model.Torch:Destroy()
			row.model.Lens:Destroy()
			row.gone,row.lamp=true,nil
		end
		if row and row.lamp then
			guttering(row.lamp,self.ctx.now(),(tonumber(slot) or 1)*3.3,self.ctx.settings and self.ctx.settings.reduced)
		end
	end
end

-- Select only a streamed, living helmet. Never move the player's character.
function Aftermath.helmet(self,advance)
	local ctx=self.ctx
	local start=(self.slot or 1)+(if advance then 1 else 0)
	for i=0,3 do
		local slot=1+(start+i-1)%4
		local p=ctx.state.crew[tostring(slot)]
		if not p or p.life~="Up" or not p.connected or p.rejoining then continue end
		local player=self.players:GetPlayerByUserId(p.userId)
		local head=player and player.Character and player.Character:FindFirstChild("Head")
		if head then
			-- Cycling all the way back to the only helmet lets us watch their back.
			if self.slot~=slot then
				self.rear=false
			elseif advance then
				self.rear=not self.rear
			end
			self.slot=slot
			local pitch=math.rad(head:GetAttribute("TorchPitch") or 0)
			local frame=head.CFrame*A(pitch,0,0)*C(0,.14,-.24)
			-- Look behind the wearer even when their lamp points straight up or down.
			if self.rear then frame=C(frame.Position)*head.CFrame.Rotation*A(0,math.pi,0) end
			-- What the floor under them is doing they do not have to be alive to feel.
			local eye=ctx.eye
			if eye and eye.borne then frame*=eye:borne() end
			return p,frame
		end
	end
	self.rear=false
end
return Aftermath
