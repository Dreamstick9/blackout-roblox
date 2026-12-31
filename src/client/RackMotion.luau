-- L01 scale and L02 press. Read replicated custody, seat proofs and live
-- work independently. Only decorative metal moves. No gameplay callbacks.
local Rack={}
Rack.__index=Rack
local C,A,V,RGB=CFrame.new,CFrame.Angles,Vector3.new,Color3.fromRGB
local cans={"Stripes","Dots","Bars"}
local brass,iron,steel=RGB(175,132,70),RGB(57,69,67),RGB(157,162,151)
local upright=A(0,0,math.pi/2)

local function piece(parent,name,size,pose,color,round)
	local p=Instance.new("Part")
	p.Name=name
	p.Anchored=true
	p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=false,false,false,false
	p.Material=Enum.Material.Metal
	if round then p.Shape=Enum.PartType.Cylinder end
	p.Size,p.CFrame,p.Color=size,pose,color
	p.Parent=parent
	return p
end

local function decoration(p)
	return p and p:IsA("BasePart") and p.Anchored and not p.CanCollide and not p.CanTouch and not p.CanQuery
end

local function scale(scene,markers)
	local store=scene:FindFirstChild("L01")
	local receiving=store and store:FindFirstChild("Receiving")
	local balance=receiving and receiving:FindFirstChild("Beam balance")
	local hand=balance and balance:FindFirstChild("Pointer")
	local hub=balance and balance:FindFirstChild("Spindle")
	if not decoration(hand) or not hub then return end
	local pads={}
	for _,id in cans do
		local marker=markers:FindFirstChild(id)
		if not marker then return end
		table.insert(pads,marker.CFrame)
	end
	local axis=hub.CFrame*A(0,-math.pi/2,0)*C(0,0,.016)
	return {hand=hand,stock=hand.CFrame,axis=axis,pads=pads}
end

-- A can counts on any pad, independent of the plate's painted name. A
-- dropped can elsewhere in Storage and one carried above the rack do not.
local function load(items,pads,cargo)
	local count=0
	for _,id in cans do
		local record=cargo[id]
		if not record or record.state~="Loose" then continue end
		local item=items:FindFirstChild(id)
		local base=item and item.PrimaryPart
		if not base then continue end
		for _,pad in pads do
			local p=pad:PointToObjectSpace(base.CFrame.Position)
			-- 1.1 stud seat radius minus the .775 heel, plus .005 tolerance.
			if math.abs(p.Y)<.05 and p.X*p.X+p.Z*p.Z<=.33^2 then
				count+=1
				break
			end
		end
	end
	return count
end

local function indicate(dial,n)
	-- 4 kg per calibrated division, 24 kg per full can, zero at -15.
	dial.hand.CFrame=dial.axis*A(0,0,(6*n-15)*.1396)*C(0,.442,0)
end

local function latch(seat,t)
	local rise=C(0,.24*t,.039*t)
	for _,j in seat.jaws do j.part.CFrame=j.rest*rise end
	seat.pin.CFrame=seat.rest*C(0,.206*t,0)
end

local function press(seat,t)
	local cf=seat.base*C(0,seat.park+(seat.contact-seat.park)*t,0)*upright
	seat.rod.CFrame=cf*C(.79,0,0)
	seat.coupling.CFrame=cf*C(.083,0,0)
	seat.seal.CFrame=cf*C(.018,0,0)
end

local function fit(mark,cradles,frame,id)
	local pin=cradles:FindFirstChild("Lock"..id)
	if not mark or not decoration(pin) then return end
	local base=mark.CFrame
	-- The overhead test frame and the sockets have opposite X axes.
	-- Pair by measured spindle centre, independent of replication order.
	local park
	for _,p in frame:GetChildren() do
		if p.Name~="Lip" or not p:IsA("BasePart") then continue end
		local q=base:PointToObjectSpace(p.CFrame.Position)
		if math.abs(q.X)<.01 and math.abs(q.Z)<.01 and math.abs(q.Y-3.355)<.01 then
			park=q.Y-p.Size.X*.5-.122
			break
		end
	end
	if not park then return end
	local model=Instance.new("Model")
	model.Name=id.." collet"
	local seat={base=base,model=model,park=park,contact=545/280,pin=pin,rest=pin.CFrame,jaws={}}
	-- Eleven close-set jaws leave a gap for the rear electrical stop.
	-- Their inner plane changes from .815 to .776 around a .775 heel.
	for i=-5,5 do
		local rest=base*A(0,math.rad(26*i),0)*C(0,-.126,-.87)
		local p=piece(model,"Jaw",V(.35,.28,.11),rest,brass)
		table.insert(seat.jaws,{part=p,rest=rest})
	end
	piece(model,"Barrel",V(.25,.25,.26),pin.CFrame*C(0,-.015,0),iron)
	-- The ram parks inside the fixed throat. Only its narrow end enters
	-- the gap between the grips. The rubber shoe seats on the centre key.
	seat.rod=piece(model,"Ram",V(1.44,.212,.212),base,steel,true)
	seat.coupling=piece(model,"Coupling",V(.094,.39,.39),base,brass,true)
	seat.seal=piece(model,"Shoe",V(.036,.308,.308),base,iron,true)
	seat.seal.Material=Enum.Material.Rubber
	press(seat,0)
	model.Parent=cradles
	return seat
end

function Rack.new(ctx)
	local self=setmetatable({ctx=ctx,seats={},tracks={}},Rack)
	local w=ctx.world
	if not w:GetAttribute("Detailed") or w:GetAttribute("Rig") then return self end
	local scene,markers=w.Scenery,w.Markers
	self.dial=scale(scene,markers)
	local cradles=scene:FindFirstChild("Cradles")
	local lab=scene:FindFirstChild("L02")
	local frame=lab and lab:FindFirstChild("Test frame")
	if cradles and frame then
		for _,id in cans do self.seats[id]=fit(markers:FindFirstChild("Seat"..id),cradles,frame,id) end
	end
	return self
end

local function working(s)
	if s.phase~="Active" or s.jobs.chemicals or not s.grid.machines.L02 then return false end
	for _,id in cans do if not s.jobs.seated[id] then return false end end
	for _,p in s.crew do
		local h=p.hold
		if h and h.id=="Rack" and p.connected and p.life=="Up" and p.room=="L02"
			and s.now>=h.start and s.now<h.finish then return true end
	end
	return false
end

local function stroke(self,drive,apply,target,duration,reset)
	if reset or drive.value==nil then
		drive.value,drive.to=target,target
		self.tracks[drive]=nil
		apply(drive,target)
	elseif drive.to~=target then
		drive.from,drive.to,drive.elapsed,drive.time=drive.value,target,0,duration
		self.tracks[drive]=apply
	end
end

local function driveAll(self,t)
	for _,seat in self.seats do press(seat,t) end
end

function Rack:step(dt:number)
	local ctx=self.ctx
	local s=ctx and ctx.state
	if not s or ctx.stale or s.paused or not s.jobs or not s.cargo then return end
	local reset=self.epoch~=s.epoch
	local reduced=ctx.settings.reduced
	if reset or self.serial~=s.serial or s.serial==nil then
		self.serial,self.epoch=s.serial,s.epoch
		local dial=self.dial
		if dial then
			stroke(self,dial,indicate,load(ctx.world.Items,dial.pads,s.cargo),.41,reset)
		end
		for id,seat in self.seats do
			stroke(self,seat,latch,if s.jobs.seated[id] then 1 else 0,.185,reset)
		end
		if next(self.seats) then
			local live=working(s)
			stroke(self,self,driveAll,if live then 1 else 0,if live then .48 else .29,reset)
		end
	end
	for track,apply in self.tracks do
		track.elapsed+=dt
		local t=math.min(1,track.elapsed/track.time)
		if t>=1 then
			track.value=track.to
			self.tracks[track]=nil
		else
			local k=t*t*(3-2*t)
			if track==self.dial and not reduced then
				-- The spring settles after a single small overshoot.
				k=1-(1-t)^4*math.cos(t*4.5)
			end
			track.value=track.from+(track.to-track.from)*k
			if track==self.dial then track.value=math.clamp(track.value,0,3) end
		end
		apply(track,track.value)
	end
end

function Rack:destroy()
	if self.dial then self.dial.hand.CFrame=self.dial.stock end
	for _,seat in self.seats do
		seat.pin.CFrame=seat.rest
		seat.model:Destroy()
	end
	table.clear(self.tracks)
	table.clear(self.seats)
	self.dial,self.ctx=nil,nil
end
return Rack
