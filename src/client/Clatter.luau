-- Local footsteps can reach a corner before a server echo arrives. Use
-- the same edge geometry to give the runner immediate tactile feedback.
-- There is no outgoing message or local change to alert / inventory state.
local Clatter={}
Clatter.__index=Clatter
local flat=Vector3.new(1,0,1)

function Clatter.new(ctx,rims,play)
	local function clear(a,b)
		return workspace:Raycast(a,b-a,ctx.input.focus.rays)==nil
	end
	return setmetatable({ctx=ctx,play=play,rims=rims.new(ctx.world,clear),recent={}},Clatter)
end

-- A single physical rim can only respond once in 1.3 s. Two runners
-- may each anticipate the same impact. Reconcile the live emitter and the
-- caption to the winning point without playing a second attack transient.
function Clatter:receive(point,kind,epoch,stamp,push)
	local ctx=self.ctx
	local s=ctx.state
	if not s or s.epoch~=epoch or s.phase~="Active" or s.paused then return end
	local last=self.recent[kind]
	if last and last.epoch==epoch and last.predicted then
		if stamp<=last.at-1.3 then return end
		if stamp<last.at+1.3 then
			if ctx.hud.clinkPos==last.predicted then ctx.hud.clinkPos=point end
			if ctx.audio then ctx.audio:seatImpact(last.predicted,point) end
			last.at=math.min(stamp,last.at)
			last.predicted=nil
			return
		end
	end
	self.recent[kind]={at=stamp,epoch=epoch}
	self.play(point,kind,epoch,push)
end

function Clatter:step(dt)
	local ctx=self.ctx
	local p,s=ctx.me,ctx.state
	if ctx.stale or not p.connected or p.rejoining or p.life~="Up" or s.phase~="Active" or s.paused then
		self.root=nil
		return
	end
	local character=ctx.player.Character
	local root=character and character:FindFirstChild("HumanoidRootPart")
	if not root then self.root=nil return end
	local from,here=self.last,root.Position
	self.last=here
	if root~=self.root or self.epoch~=s.epoch or self.session~=p.session then
		self.root,self.epoch,self.session=root,s.epoch,p.session
		self.token={}
		return
	end
	local move=(here-from)*flat
	local d=move.Magnitude
	if d<.001 then return end
	if d>math.min(9,dt*23+.74) then self.token={} return end
	local kind,point,push=self.rims:cross(s.epoch,p.slot,self.token,from,here)
	if not kind then return end
	local keys=ctx.input.movement
	if not keys.Sprint or keys.Crouch or p.crouch or p.drag or p.pulledBy then return end
	if p.hand and (p.boostUntil or 0)<=ctx.now() then return end
	if root.CFrame.LookVector:Dot(move)<=.08*d or (root.AssemblyLinearVelocity*flat).Magnitude<=16 then return end
	local at=workspace:GetServerTimeNow()
	local last=self.recent[kind]
	if last and last.epoch==s.epoch and at-last.at<1.3 then return end
	self.recent[kind]={at=at,epoch=s.epoch,predicted=point}
	self.play(point,kind,s.epoch,push)
end
return Clatter
