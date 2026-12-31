--!nonstrict
-- The building gives Lighting back between ClimbView raising its flag and
-- ClimbLight reading it. The relay keeps sole ownership of the grid.
local Kit=require(script.Parent.LightKit)
local Light={}
Light.__index=Light
local V,RGB=Vector3.new,Color3.fromRGB

local function optional(name)
	local folder=script.Parent
	local module=if typeof(folder)=="Instance" then folder:FindFirstChild(name) else folder[name]
	if not module then return end
	local ok,value=pcall(require,module)
	if ok then return value end
	if typeof(folder)=="Instance" then warn("[BLACKOUT] "..name.." / "..tostring(value)) end
end

-- Merge team overrides without changing the baseline module. A lead that a room gives stands
-- for the whole table of BuildingLight, so its range and power are the final ones, and
-- back, round, returnAt and returnColor have to be in it or there is no bounce.
local function overlay(sets,id,values)
	local set=table.clone(sets[id] or {})
	for key,value in values do set[key]=value end
	sets[id]=set
end
Light.sets=table.clone(optional("BuildingLight") or {L06={drip=V(79,6,-7)},L09={drip=V(-85,18.5,0)}})
Light.rooms={}
for i=1,9 do
	local id="L0"..i
	local room=optional("Room_"..id)
	if type(room)~="table" then continue end
	Light.rooms[id]=room
	overlay(Light.sets,id,room.look or {})
	for walk,values in room.walks or {} do overlay(Light.sets,walk,values) end
end

-- Only for how the dark comes along when he does (Life.shadow).
local Life=optional("LampLife")
local Screens=optional("ShadowScreens")
local Dress=optional("Dress")
local night={Ambient=RGB(13,16,21),OutdoorAmbient=RGB(13,16,21),
	EnvironmentDiffuseScale=0,EnvironmentSpecularScale=.4}
local filters={
	Atmosphere={Density=.10,Haze=0},
	BloomEffect={Threshold=2},
	ColorCorrectionEffect={Saturation=-.10,Contrast=.095,Brightness=-.004},
}

local function set(self,object,values)
	for key,value in values do
		table.insert(self.saved,{object,key,object[key]})
		object[key]=value
	end
end

-- One lamp of a room throws its shadows, and that is its lead. The tubes, windows and cages of
-- the building only glow for the night. They would take the four slots from what matters.
local function still(self,lamp,wake)
	local row=self.kit.lamps[lamp]
	if not row then return end
	row.casts=wake==true
	lamp.Shadows,lamp.Range=wake==true,row.reach
end

local function grade(self,on)
	if self.on==on then return end
	local ctx=self.ctx
	self.on=on
	if on then
		local lighting=game:GetService("Lighting")
		set(self,lighting,night)
		for _,child in lighting:GetChildren() do
			local values=filters[child.ClassName]
			if values and (child.ClassName=="Atmosphere" or child.Enabled)
				and child.Name:sub(1,8)~="Blackout" then set(self,child,values) end
		end
		self.wasClear,ctx.clear=ctx.clear,1
		for lamp in self.fixtures do still(self,lamp) end
	else
		for lamp in self.fixtures do still(self,lamp,true) end
		for _,row in self.saved do row[1][row[2]]=row[3] end
		table.clear(self.saved)
		ctx.clear=self.wasClear
	end
end

local function register(self,lamp)
	if not lamp:IsA("Light") or lamp:FindFirstAncestor("Climb")
		or lamp:FindFirstAncestor("BlackoutClimbLight") or lamp:FindFirstAncestor("BlackoutClimb") then return end
	local priority=lamp:GetAttribute("RoomPriority") or (if lamp:GetAttribute("Circuit") then 5 else 0)
	self.kit:track(lamp,priority,lamp:GetAttribute("OwnTorch"))
	local scenery=self.ctx.world and self.ctx.world:FindFirstChild("Scenery")
	if lamp.Shadows and not lamp:GetAttribute("RoomPriority") and not lamp:GetAttribute("OwnTorch")
		and scenery and lamp:IsDescendantOf(scenery) then
		self.fixtures[lamp]=true
		if self.on then still(self,lamp) end
	end
end

function Light.new(ctx)
	local self=setmetatable({ctx=ctx,kit=Kit.new(ctx.mode and ctx.mode()=="Touch"),saved={},connections={},fixtures={},on=false},Light)
	-- Include attachments on people, the radio, late fittings and fallen torches.
	for _,item in workspace:GetDescendants() do register(self,item) end
	if game:GetService("RunService"):IsRunning() then
		table.insert(self.connections,workspace.DescendantAdded:Connect(function(item) register(self,item) end))
		table.insert(self.connections,workspace.DescendantRemoving:Connect(function(item)
			if not item:IsA("Light") then return end
			if self.fixtures[item] then still(self,item,true) self.fixtures[item]=nil end
			self.kit:forget(item)
		end))
	end
	ctx.roomLight=self
	return self
end

-- The lamp of the place one stands in never gives up its shadow to one behind a wall. A phone
-- has a single slot, so there the distant ones may not claim too much. The state knows the
-- rooms by name. A walk is wherever one is close to the line its lamp looks along.
local function rank(self,id,set,lamp,eye)
	local row=self.kit.lamps[lamp]
	if not row or not eye then return end
	local lead=set.lead
	local here=self.ctx.me~=nil and self.ctx.me.room==id
	if not here and set.walk then
		local way,off=lead.target-lead.at,eye-lead.at
		here=(off-way*math.clamp(off:Dot(way)/way:Dot(way),0,1)).Magnitude<9
	end
	local own=lamp:GetAttribute("RoomPriority") or 0
	row.priority=(if self.kit.limit==1 then math.min(40,own) else own)+(if not here then 0 elseif set.walk then 100 else 40)
end

function Light:early(dt)
	self.kit:early()
	self.kit.limit=if self.ctx.mode and self.ctx.mode()=="Touch" then 1 else 4
	self.dt=math.clamp(dt,0,.25)
	self.kit.clock+=self.dt
	self.kit.reduced=self.ctx.settings.reduced
end

-- A sliver of light from under the oil curb. All white still comes from
-- the real switched fittings. The trail can end at any one of four doors.
local function socket(self,name,at,aim,color,reach,angle,priority)
	local part=Instance.new("Part")
	part.Name=name
	part.Anchored,part.CanCollide,part.CanTouch,part.CanQuery,part.CastShadow=true,false,false,false,false
	part.CFrame=CFrame.lookAt(at,aim)
	part.Transparency,part.Size=1,V(.1,.1,.1)
	local lamp=Instance.new("SpotLight")
	lamp.Enabled,lamp.Brightness,lamp.Shadows=false,0,false
	lamp.Face,lamp.Color,lamp.Range,lamp.Angle=Enum.NormalId.Front,color,reach,angle
	if priority then
		lamp.Shadows=true
		lamp:SetAttribute("RoomPriority",priority)
	end
	lamp.Parent=part
	part.Parent=workspace
	self.kit:track(lamp,priority)
	return lamp
end

local function rake(self,set)
	local trail=self.ctx.nightView and self.ctx.nightView.trail
	local from=set.rake
	for i=#(trail or {}),1,-1 do
		local part=trail[i].part
		local at=part.CFrame.Position
		local d=(at-from).Magnitude
		if part.Name=="Wet Hand" and d>2 and d<23 then
			self.rake.Parent.CFrame=CFrame.lookAt(from,at)
			return
		end
	end
	self.rake.Parent.CFrame=CFrame.lookAt(from,set.toward)
end

local function catch(self,s)
	local ctx=self.ctx
	local ends=s.grid and s.grid.respiteUntil or 0
	local left=ends-ctx.now()
	local set=Light.sets.L03
	if not set or not set.rake then return end
	local on=self.on and left>0 and s.grid.wards.L03 and s.night.facts.third3
	local age=12-left
	-- The relay strikes once at its normal level. Let the overhead go down
	-- to the ward level after the breath, never boost it.
	self.ceiling=if on then 1-.46*math.clamp((age-.85)/.65,0,1) else 1
	if not on and not self.rake then return end
	self.rake=self.rake or socket(self,"Oil curb",set.rake,set.toward,RGB(255,148,77),24,83)
	if on and self.endAt~=ends then rake(self,set) self.endAt=ends end
	local k=if on then math.clamp((age-.85)/.65,0,1)*math.clamp(left/.45,0,1) else 0
	Kit.glow(self.rake,k*1.15*(ctx.lights and ctx.lights.gain() or 1))
end

-- A room works its own lead with look.scale(ctx,state,now). One that fails is
-- left out. It must not take the light of the whole building with it.
local function scaled(self,id,set,s,now)
	if not set.scale or self.mute and self.mute[id] then return 1 end
	local fine,value=pcall(set.scale,self.ctx,s,now)
	if fine and (value==nil or type(value)=="number" and value==value) then return math.clamp(value or 1,0,4) end
	self.mute=self.mute or {}
	self.mute[id]=true
	warn("[BLACKOUT] "..id.." look.scale / "..tostring(value))
	return 1
end

-- Before he comes the lamps go out towards you, the far ones first, each with one clack, and it
-- is dark for four seconds. The lead of a room and of a passage goes in its turn like any old
-- bulb, and takes with it what comes back from the walls. What has power stays, and so does the
-- one over the lift. The sky is no lamp.
local function gone(self,id,set,eye,now,power)
	local ctx=self.ctx
	local wave=ctx.coldRun
	if not wave or not Life or set.sodium or now-wave.at>Life.Wave then return 0 end
	local at=set.lead.at
	local k=Life.shadow(wave,at,now)
	self.ran=self.ran or {}
	if k>.5 and self.ran[id]~=wave.at then
		self.ran[id]=wave.at
		if power>.05 and eye and (eye-at).Magnitude<78 and ctx.dread and ctx.dread.foley then
			ctx.dread:foley("Tock",at,1.05,.4)
			ctx.dread:foley("Plate1",at,.22,1.4,.01)
		end
	end
	return k*(if ctx.settings.reduced then .65 else .97)
end

local function level(self,id,set,s,eye,now)
	if not self.on then return 0 end
	local ctx=self.ctx
	local wards=s.grid and s.grid.wards
	local fed=wards and wards[id]
	local power=set.lead.power*scaled(self,id,set,s,now)
	if set.walk then
		if not eye then return 0 end
		local distance=(eye-set.lead.at).Magnitude
		power*=math.clamp((104-distance)/20,0,1)
	end
	-- Weather comes in from outside. No ward, sag, cut or relay reaches it,
	-- only its own scale and the setting for how bright lamps are here.
	if set.weather then return power*(ctx.lights and ctx.lights.gain() or 1) end
	if set.fedOnly and not fed then return 0 end
	if set.sodium and (ctx.intro or ctx.bayDark) then return 0 end
	if ctx.lastLight and not set.fedOnly then power*=ctx.lastLight:scale(id) end
	if ctx.coldRun and not fed then power*=1-gone(self,id,set,eye,now,power) end
	local rack=s.night.rack
	if id=="L02" and rack and rack.sag then
		local age=now-rack.sag
		local depth=if ctx.settings.reduced then .48 else .90
		power*=1-depth*math.clamp(math.min(age/.32,(3.5-age)/.12),0,1)
	end
	if id=="L06" and not set.scale and (s.night.facts.fan or ctx.settings.reduced) then power*=.38 end
	local dial=s.night.dial
	if set.radio and dial and dial.sag then
		power*=1-math.clamp((now-dial.sag-3.35)/.65,0,1)
	end
	local event=s.night.rate
	if event and (event.kind=="Dip" or event.kind=="Sighting") and id==event.room then
		local age=now-event.at
		local depth=if ctx.settings.reduced then .65 else 1
		power*=1-depth*math.clamp(math.min(age/.44,1+(event.seconds-age)/.58),0,1)
	end
	return power*(ctx.lights and ctx.lights.gain() or 1)
end

function Light:step()
	local ctx=self.ctx
	local s=ctx.state
	local lift=ctx.climb and ctx.climb.on or ctx.climbLight and ctx.climbLight.on
	local live=s and s.phase=="Active" and s.night~=nil and not lift
	local look=ctx.settings.roomLook
	if look==nil then look=game:GetService("Lighting"):GetAttribute("RoomLook") end
	grade(self,live==true and look~=false)
	if Dress and ctx.world and not self.bare then
		-- It holds through the lift too, one can look back at the bay from there, and on the
		-- title card, which is the first anybody sees of it.
		self.dress=self.dress or Dress.new(ctx,self.sets)
		local fine,why=pcall(self.dress.step,self.dress,s~=nil and s.night~=nil and look~=false,self.dt or 0)
		if not fine then
			self.bare=true
			pcall(self.dress.destroy,self.dress)
			warn("[BLACKOUT] Dress / "..tostring(why))
		end
	end
	local walk=self.sets.L03_L06
	if self.on and Screens and ctx.world then
		self.screens=self.screens or Screens.new(ctx,self.sets)
		self.screens:step(ctx,self.dt or 0)
	elseif self.screens then self.screens.group.Parent=nil end
	if self.on and walk and walk.sconce and not walk.lead then
		self.sconce=self.sconce or socket(self,"Riser",walk.sconce,walk.aim,RGB(217,129,55),13,68)
		Kit.glow(self.sconce,.58*(ctx.lights and ctx.lights.gain() or 1))
	elseif self.sconce then Kit.glow(self.sconce,0) end
	self.leads=self.leads or {}
	local camera=workspace.CurrentCamera
	local eye=camera and camera.CFrame.Position
	local now=self.on and ctx.now()
	for id,set in self.sets do
		local lead=set.lead
		if not lead then continue end
		local lamp=self.leads[id]
		if self.on and not lamp then
			lamp=socket(self,id.." lead",lead.at,lead.target,lead.color,lead.range,lead.angle,
				lead.priority or (if set.walk then 24 else 60))
			self.leads[id]=lamp
		end
		if not lamp then continue end
		rank(self,id,set,lamp,eye)
		local power=level(self,id,set,s,eye,now)
		Kit.glow(lamp,power)
		-- What comes back from the whole room is wide and weak: just enough to know the walls from the
		-- black. The engine takes no square of the way off a lamp, only its reach, so a small number
		-- goes far. It throws no shadow, and it sinks and dies with the lead.
		local near=eye~=nil and (eye-lead.at).Magnitude<120
		-- Where the lamp is dead it is the light of the room above, and that fades with the way.
		local share=if not near or not self.on then 0 elseif lead.power>0 then power/lead.power
			elseif set.walk then math.clamp((104-(eye-lead.at).Magnitude)/20,0,1)*(ctx.lights and ctx.lights.gain() or 1) else 0
		for i,row in set.wide or {} do
			self.wides=self.wides or {}
			local name=id.." wide "..i
			local lamp=self.wides[name]
			if not lamp then
				local part=Instance.new("Part")
				part.Name,part.Size,part.CFrame,part.Transparency=name,V(.1,.1,.1),CFrame.new(row.at),1
				part.Anchored,part.CanCollide,part.CanTouch,part.CanQuery,part.CastShadow=true,false,false,false,false
				lamp=Instance.new("PointLight")
				lamp.Enabled,lamp.Brightness,lamp.Shadows=false,0,false
				lamp.Color,lamp.Range=row.color or lead.color,row.range
				lamp.Parent=part
				part.Parent=workspace
				self.kit:track(lamp)
				self.wides[name]=lamp
			end
			-- Nine rooms and nineteen passages have one. Only those one could look into burn.
			local far=if eye then (eye-row.at).Magnitude-row.range else 1e9
			Kit.glow(lamp,row.power*share*math.clamp((50-far)/12,0,1))
		end
		-- And what comes back off everything round it, as long as somebody is near enough.
		if not lead.back then continue end
		self.backs=self.backs or {}
		local back=self.backs[id]
		if not back then
			local part=lamp.Parent:Clone()
			part:ClearAllChildren()
			part.Name=id.." bounce"
			part.CFrame=if lead.returnAt then CFrame.new(lead.returnAt) else part.CFrame*CFrame.new(0,0,-5)
			back=Instance.new("PointLight")
			back.Enabled,back.Brightness,back.Shadows=false,0,false
			back.Color,back.Range=lead.returnColor or lead.color,lead.round
			back.Parent=part
			part.Parent=workspace
			self.kit:track(back)
			self.backs[id]=back
		end
		Kit.glow(back,lead.back*share)
	end
	if s then catch(self,s)
	elseif self.rake then Kit.glow(self.rake,0) end
	self.kit:finish(eye or Vector3.zero,self.on,lift)
	if self.on and self.screens then self.screens:finish(self.leads) end
end

function Light:destroy()
	grade(self,false)
	for _,connection in self.connections do connection:Disconnect() end
	self.kit:destroy()
	if self.screens then self.screens.group:Destroy() end
	if self.dress and not self.bare then self.dress:destroy() end
	for _,lamp in self.leads or {} do if lamp.Parent then lamp.Parent:Destroy() end end
	for _,lamp in self.backs or {} do if lamp.Parent then lamp.Parent:Destroy() end end
	for _,lamp in self.wides or {} do if lamp.Parent then lamp.Parent:Destroy() end end
	for _,lamp in {self.rake,self.sconce} do
		if lamp.Parent then lamp.Parent:Destroy() end
	end
	self.ctx.roomLight=nil
end
return Light
