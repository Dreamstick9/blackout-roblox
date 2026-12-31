-- The lift is still at its sill. Only its motor runs. The other outlet
-- is at the return wheel and takes its timing from the body in the cage.
local Bank=require(script.Parent.DreadBank)
local Sound={}
Sound.__index=Sound
local V=Vector3.new
local GRILLE=V(-17,5.4,52.24)
local DRIVE=V(-100,23.85,2)

function Sound.new(ctx)
	local p=Instance.new("Part")
	p.Name,p.Size,p.Transparency="Works outlet",V(.1,.1,.1),1
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	local emitter=Instance.new("AudioEmitter")
	emitter.AudioInteractionGroup="Blackout.S01"
	emitter.DistanceAttenuationMode=Enum.DistanceAttenuationMode.Custom
	emitter:SetDistanceAttenuation({[0]=1,[7]=.9,[25]=.38,[60]=0})
	emitter.Parent=p
	p.Parent=workspace
	local rack=Bank.Rack.new(p,{Motor1=1,Motor2=1,Wheeze1=1,Wheeze3=1})
	if rack.reel and script.Parent.SoundReel then
		rack:reel(require(script.Parent.SoundReel),{lift_motor=1})
	end
	return setmetatable({ctx=ctx,pin=p,bus={input=emitter,gain=1},rack=rack},Sound)
end

local function source(ctx)
	local s,me=ctx.state,ctx.me
	if not s or s.phase~="Active" or not me or me.life~="Up" or s.paused then return end
	local n=s.night
	if not n or ctx.climb and ctx.climb.on then return end
	if n.act==6 then
		local bay=n.rooms and n.rooms.L09
		local motor=bay and bay.motor
		if not motor then return end
		local age=ctx.now()-motor.at
		if age<0 then
			local camera=workspace.CurrentCamera
			if camera and (camera.CFrame.Position-DRIVE).Magnitude<132 and ctx.dread and ctx.dread.hush then
				ctx.dread:hush(-age)
			end
		elseif age<motor.seconds then
			return "Motor",age,motor.seconds
		end
	elseif n.act==4 and n.facts.vane and me.room=="L04" and not (me.rejoining or me.breath or ctx.localBreath) then
		local body=ctx.world:FindFirstChild("Crawler")
		local root=body and body:FindFirstChild("Root")
		if not root or root:GetAttribute("Mode")~="Caged" then return end
		-- Dread already moved this creature's recorded lungs to the grille.
		local first=ctx.dread and ctx.dread.beasts and ctx.dread.beasts[1]
		if first and first.root==root and first.duct then return end
		local start=root:GetAttribute("Breath")
		local cycle,out=root:GetAttribute("Cycle"),root:GetAttribute("Out")
		if not start or not out or not ctx.dread or not ctx.dread.breath then return end
		local clock=if start>1e6 then workspace:GetServerTimeNow() else ctx.now()
		local side,age,length=ctx.dread.breath(clock-start,cycle,out)
		if side=="In" or side=="Out" then return side,age,length end
	end
end

function Sound:step(dt)
	local ctx=self.ctx
	local kind,age,length=source(ctx)
	if kind~=self.kind then
		self.rack:silence()
		self.kind=kind
		self.recorded=kind=="Motor" and self.rack.has and self.rack:has("lift_motor")
		if kind then
			self.pin.Position=if kind=="Motor" then DRIVE else GRILLE
			self.bus.input:SetDistanceAttenuation(if kind=="Motor"
				then {[0]=1,[7]=.9,[25]=.38,[60]=.19,[112]=.07,[132]=0}
				else {[0]=1,[7]=.9,[25]=.38,[60]=0})
		end
	end
	if not kind then return end
	self.bus.gain=ctx.settings.effects or 1
	if kind=="Motor" then
		if ctx.soundWarning then self.bus.gain=0 end
		local spin=math.clamp(math.min(age/.43,(length-age)/.65),0,1)
		if self.recorded then
			self.rack:bed("lift_motor",self.bus,.44*spin,.93,14,age*.93)
		else
			self.rack:bed("Motor1",self.bus,.52*spin,.48+.4*spin,14)
			self.rack:bed("Motor2",self.bus,.28*spin,.74+.39*spin,18)
		end
	else
		local level=math.sin(math.pi*age/length)
		local outward=kind=="Out"
		self.rack:bed(if outward then "Wheeze3" else "Wheeze1",self.bus,
			level*(if outward then .41 else .21),if outward then .61 else .72,16)
	end
	self.rack:step(dt)
end

function Sound:destroy()
	self.rack:destroy()
	self.pin:Destroy()
end
return Sound
