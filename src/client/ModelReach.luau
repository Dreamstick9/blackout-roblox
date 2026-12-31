-- The navigation posts and room volumes are built by the same code as
-- the walk decks. Track potential sight through the apertures, even behind
-- the player, so a turn in place never requires a new library.
local Reach={}
Reach.__index=Reach
local up,flat=Vector3.yAxis,Vector3.new(1,0,1)

function Reach.new(world)
	local self=setmetatable({rooms=world.Rooms:GetChildren(),lanes={}},Reach)
	for _,root in world.Scenery:GetChildren() do
		local a,b=root:GetAttribute("From"),root:GetAttribute("To")
		if a and b then self.lanes[root.Name]={a=a,b=b,posts={}} end
	end
	for _,node in world.Navigation:GetChildren() do
		local lane=self.lanes[node:GetAttribute("SoundLane")]
		if lane then
			local aperture=node:GetAttribute("Aperture")
			if aperture then lane.half=aperture.X end
			lane.posts[node:GetAttribute("Knot")]=node.Position-up*1.6
		end
	end
	return self
end

-- An unobstructed ray must cross all the portals. Intersect conservative
-- azimuth intervals, unwrapped about the first aperture to handle +/- pi.
local function sight(eye,lane)
	local axis
	local lo,hi=-math.pi,math.pi
	for _,post in lane.posts do
		local delta=(post-eye)*flat
		local distance=delta.Magnitude
		if distance<=lane.half+1 then continue end
		local bearing=math.atan2(delta.X,delta.Z)
		axis=axis or bearing
		local angle=(bearing-axis+math.pi)%(2*math.pi)-math.pi
		local span=math.asin((lane.half+1)/distance)
		lo,hi=math.max(lo,angle-span),math.min(hi,angle+span)
		if lo>hi then return false end
	end
	return true
end

function Reach:room(eye)
	for _,part in self.rooms do
		local p=part.CFrame:PointToObjectSpace(eye)
		local r=part.Size*.5
		if math.abs(p.X)<=r.X and math.abs(p.Z)<=r.Z and math.abs(p.Y)<=r.Y then
			return part.Name
		end
	end
end

-- On the walk, start the following walks as well. From inside a room
-- the far end gets a head start even around a blind corner.
function Reach:around(wanted,room)
	if not room then return end
	wanted[room]=true
	for id,lane in self.lanes do
		if lane.a~=room and lane.b~=room then continue end
		wanted[id]=true
		wanted[lane.a]=wanted[lane.a] or "ahead"
		wanted[lane.b]=wanted[lane.b] or "ahead"
	end
end

-- Start the next junction while crossing the room toward its exit. Waiting
-- for the camera to cross the threshold can leave only a short ramp to fit
-- the far room and all the passages visible through it.
function Reach:approach(wanted,eye,previous)
	if not previous then return end
	local motion=(eye-previous)*flat
	if motion.Magnitude<.5 or motion.Magnitude>8 then return end
	local room=self:room(eye)
	if not room then return end
	local direction=motion.Unit
	local nextRoom,best
	for _,lane in self.lanes do
		if lane.a~=room and lane.b~=room then continue end
		local post=lane.posts[if lane.a==room then 1 else #lane.posts]
		if not post then continue end
		local offset=(post-eye)*flat
		local along=direction:Dot(offset)
		-- The hall is wider than a sprint across most rooms. Begin at
		-- the near end when the player is heading straight through it.
		if along<=0 or along>72 then continue end
		local lateral=(offset-direction*along).Magnitude
		if lateral>12 then continue end
		local score=lateral*2+along
		if not best or score<best then
			nextRoom=if lane.a==room then lane.b else lane.a
			best=score
		end
	end
	if nextRoom then self:around(wanted,nextRoom) end
	return nextRoom
end

function Reach:at(eye,early)
	-- From the wash room one looks out into GammaB, and into the glass that shows it again.
	local ctx=Reach.context
	if ctx and ctx.lane then eye=ctx.lane(eye) end
	local wanted={Hand=true}
	local room=self:room(eye)
	if room then
		wanted[room]=true
		if early then self:around(wanted,room) end
	end
	for id,lane in self.lanes do
		if not lane.half then continue end
		if room then
			if lane.a==room or lane.b==room then
				wanted[id]=true
				if sight(eye,lane) then wanted[lane.a],wanted[lane.b]=true,true end
			end
		else
			for i=2,#lane.posts do
				local a,b=lane.posts[i-1],lane.posts[i]
				local d=(b-a)*flat
				local t=math.clamp((eye-a):Dot(d)/d:Dot(d),0,1)
				local offset=eye-a-(b-a)*t
				if (offset*flat).Magnitude<=lane.half+1 and offset.Y>=-1 and offset.Y<=12 then
					wanted[id],wanted[lane.a],wanted[lane.b]=true,true,true
					if early then
						self:around(wanted,lane.a)
						self:around(wanted,lane.b)
					end
					break
				end
			end
		end
	end
	return wanted
end

-- The car, every first junction, and both ends of the final approach.
-- A reconnect has no previous camera, so allow every route on that cut.
function Reach:returning(at)
	if not at then
		local all={Hand=true}
		for _,part in self.rooms do self:around(all,part.Name) end
		return all
	end
	local wanted=self:at(at,true)
	self:around(wanted,"L09")
	local first={}
	for _,lane in self.lanes do
		if lane.a=="L09" then first[lane.b]=true end
		if lane.b=="L09" then first[lane.a]=true end
	end
	for id in first do self:around(wanted,id) end
	return wanted
end

-- Conservative sphere against the four side planes and the near plane.
function Reach.inView(camera,at,template,scale)
	local low,high=template:GetAttribute("Low"),template:GetAttribute("High")
	if not low or not high then return true end
	local center=at:PointToWorldSpace((low+high)*scale*.5)
	local radius=((high-low)*scale).Magnitude*.5+.25
	local p=camera.CFrame:PointToObjectSpace(center)
	if p.Z>radius then return false end
	local size=camera.ViewportSize
	local y=math.tan(math.rad(camera.FieldOfView)*.5)
	local x=y*size.X/math.max(1,size.Y)
	return math.abs(p.X)+p.Z*x<=radius*math.sqrt(1+x*x)
		and math.abs(p.Y)+p.Z*y<=radius*math.sqrt(1+y*y)
end

-- Only defer a well lit central change. A hand, dim feed, long view or
-- peripheral glimpse is a better opportunity than waiting for a turn.
function Reach.swap(camera,at,template,scale,id)
	if not camera then return false end
	local ctx=Reach.context
	local focus=ctx and ctx.focus and ctx.focus.part
	if focus and focus.Parent and (at.Position-focus.CFrame.Position).Magnitude<5 then return true end
	if ctx and ctx.veil and ctx.veil.alpha>=.8 then return true end
	local lights=ctx and ctx.roomLight
	local lead=lights and lights.leads and lights.leads[id]
	if lead and not lead.Enabled and ctx.me and not ctx.me.lamp then return true end
	local p=camera.CFrame:PointToObjectSpace(at.Position)
	if p.Magnitude>=28 or not Reach.inView(camera,at,template,scale) then return true end
	local size=camera.ViewportSize
	local height=-p.Z*math.tan(math.rad(camera.FieldOfView)*.5)
	return p.Z<0 and (math.abs(p.Y)>.72*height or math.abs(p.X)>.72*height*size.X/math.max(1,size.Y))
end
return Reach
