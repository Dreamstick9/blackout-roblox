-- The motor is already a Rate draw. Its residue belongs to that draw, even
-- when the wheel got the act's one sighting. Never deal a second performance.
local Bay={}
Bay.__index=Bay
local C=CFrame.new
local ID="BayGate"
function Bay.offer(_night,_p,_saved)
	return nil
end

-- Paired contacts end facing the back wall.
local WET=table.freeze({
	-.38,-12, .38,-9.6, -.38,-7.2, .38,-4.8, -.38,-2.4, .38,0,
	-.38,2.4, .38,4.8, -.38,7.2, .38,9.6, -.38,12, .38,12,
})
-- A hand short of shut. For as long as Rider is up there it goes no further than this.
local REST=.88

function Bay.new(ctx)
	-- Count a death during this ride even if the other passengers survive it.
	-- A restart on the way back through the hall does not shorten a listen.
	local emit=ctx.emit
	ctx.emit=function(kind,pos,detail,push)
		if kind=="Death" and ctx.shift.armed and not ctx.climbing and ctx.night.act==6 then
			local kept=ctx.night.kept
			kept.LiftDeaths=tostring(math.min(2,(tonumber(kept.LiftDeaths) or 0)+1))
			ctx.checkpoint:mark(ctx.night:row())
		end
		return emit(kind,pos,detail,push)
	end
	return setmetatable({ctx=ctx},Bay)
end

function Bay:approaching(p)
	local c=self.ctx
	if p.room~="L09" or not p.root or not c.car or self.row and self.row.at>=1 then return false end
	local eye=p.root.Position+Vector3.new(0,1.48,0)
	local target=c.car.CFrame.Position
	return (eye-target).Magnitude<35 and c.clear(eye,target)
end

local function ready(c,p)
	if c.climbing or c.shift.armed or not c.inCar(p) then return false,"Stand inside the lift" end
	-- A late passenger stepping back across the sill cannot snatch a grip.
	if p.hold and p.hold.id==ID then return true end
	local riders=c.shift:manifest()
	if riders.aboard<riders.count then return false,"Wait for the crew" end
	-- Nobody draws seven studs of steel across to be told at the end of it what was missing.
	local nest=c.night.stir
	if nest and nest.shows then return nest:shows() end
	return true
end

function Bay:resetGate()
	local c,handle=self.ctx,self.handle
	self.row=c.haul:add(ID,{
		part=handle,room="L09",label="Slide gate shut",solver="Slide",hands=1,catch=false,
		can=function(p) return ready(c,p) end,
		-- It goes no further than that for as long as he is up there, and what brings him
		-- down is a noise somewhere else. The chain by the far wall makes one. In the light he
		-- does not come down for anything, and nobody is sent to that chain for nothing: he has
		-- had enough of it by himself after a minute. See GIVE in Rider.
		why=function(row)
			local rider=c.night.rider
			if row.at<REST-.02 or c.shift.armed or not rider or not rider.bars then return nil end
			-- Only to ask does not call for his fingers.
			if not (if #row.hands>0 then rider:bars() else rider:wouldBar()) then return nil end
			if c.grid:ward("L09") then return "he holds it from the roof: wait, he lets go soon",nil,true end
			return "he holds it from the roof: make a noise over there",if c.handles.RiderChain then "RiderChain" else nil,true
		end,
		-- They push against his, and the end that shows it is told how hard.
		onMove=function(row)
			local rider=c.night.rider
			local barred=row.at>REST and rider and rider.bars and rider:bars()
			local lean=if barred then -math.round(math.max(row.speed,.1)*100)/100 else nil
			if barred then
				row.state.done=false
				c.haul:set(ID,REST)
			end
			if row.part:GetAttribute("Lean")~=lean then row.part:SetAttribute("Lean",lean) end
		end,
		onDone=function(_,p)
			-- Only the real starter can accept the band, feed and manifest.
			if not p then return end
			local ok,why=ready(c,p)
			if ok then ok,why=c.shift:arm(p) end
			if not ok then c.note(p,why) end
		end,
	})
end

function Bay:clear()
	local c=self.ctx
	if self.handle then
		c.haul:remove(ID)
		self.handle:Destroy()
		self.handle,self.row=nil,nil
	end
end

function Bay:stage(act)
	self:clear()
	local c=self.ctx
	if act~=6 or c.climbing or c.night.kept.Climb then return end
	local sill=c.world.Markers:FindFirstChild("CarSill")
	if not sill then return end
	local h=Instance.new("Part")
	h.Name,h.Size,h.Transparency=ID,Vector3.new(.18,1.9,.18),1
	h.Anchored,h.CanCollide,h.CanTouch,h.CanQuery,h.CastShadow=true,false,false,false,false
	h.CFrame=sill.CFrame*C(7.15,-1.1,.6)*CFrame.Angles(0,math.pi/2,0)
	h:SetAttribute("Travel",7.016)
	self.handle=h
	self:resetGate()
	h.Parent=c.world.Handles
end

function Bay:tick()
	local c,row=self.ctx,self.row
	if not row then return end
	if row.done and not c.shift.armed then self:resetGate() end
	if #row.hands==0 and self.handle:GetAttribute("Lean") then self.handle:SetAttribute("Lean",nil) end
	if self.handle:GetAttribute("Proof")~=c.shift.armed then
		self.handle:SetAttribute("Proof",c.shift.armed)
	end
end

function Bay:snapshot()
	local c=self.ctx
	local kept=c.night.kept
	local moving=self.row and self.row.speed>0 and #self.row.hands>0
	return {
		deaths=tonumber(kept.BayDeaths) or 0,
		-- With Rider there are twelve of them, all the way in, and RiderView has those.
		track=if kept.Motor=="heard" and not c.night.rider then WET else nil,
		gate=self.row~=nil or nil,
		moving=moving or nil,
	}
end

return Bay
