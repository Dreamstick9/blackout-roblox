-- Readbacks of room state. A winding stays cold on battery/ward light.
-- Lamps ease between levels, labels and working contacts switch atomically.
local Relay={}
Relay.__index=Relay
local RGB=Color3.fromRGB
local M=Enum.Material
local shield,ivory,amber,dark=RGB(156,222,191),RGB(241,230,203),RGB(240,176,87),RGB(74,81,80)
local function lens(part,on,color,off)
	part.Color=if on then color else off or dark
	part.Material=if on then M.Neon else M.SmoothPlastic
end
function Relay.new()
	return setmetatable({lenses={},labels={},arrows={},windings={},ramp={},fixed={},base=1,circuit=1},Relay)
end
-- The same fixtures render much brighter at lower graphics settings.
-- Calibrate scenery emitters only. Leave the flashlight, sign lettering
-- and server machine states independent. The lamp setting is a trim on top
-- of that. It can never buy back the dark.
-- Automatic reports no level at all. A desk is calibrated as it stands. A phone or
-- a tablet will not be running at the top of the range, so it starts half way down. A
-- desk that falls behind goes the same way. LowGear says how much of it, 0 to 1.
local function gains(level:number,preference:string?,handheld:boolean?,behind:number?): (number,number)
	local base,switched=1,1
	if level==0 and handheld then base,switched=.5,.4
	elseif level==0 and behind then base,switched=1-.5*behind,1-.6*behind end
	-- Measured again on 31 December in the finished building, the same views at every step:
	-- from 6 up a room is as bright as at the top, below that about twice as bright.
	if level>0 and level<=5 then base,switched=.5,.4 end
	local trim=if preference=="Full" then 1.12 elseif preference=="Dim" then .72 else 1
	return base*trim,switched*trim
end
-- Too little to be seen. Whatever has a lamp in hand just then keeps its share of it.
function Relay.slight(old:number,new:number):boolean
	return old>0 and new>0 and math.abs(new/old-1)<.03
end
function Relay:balance(level:number,preference:string?,handheld:boolean?,behind:number?):number
	local base,switched=gains(level,preference,handheld,behind)
	if self.base~=base then
		local old=self.base
		local slight=Relay.slight(old,base)
		self.base=base
		-- Never compound adjustments and never enable a lamp in the empty bay.
		for light,original in self.fixed do
			local now=light.Brightness
			light.Brightness=if slight and math.abs(now-original*old)>.001 then now*base/old else original*base
		end
	end
	self.circuit=switched
	return switched
end
function Relay:add(obj)
	if obj:IsA("Light") and not obj:GetAttribute("Circuit") then
		if self.fixed[obj]==nil then
			self.fixed[obj]=obj.Brightness
			if self.base~=1 then obj.Brightness=self.fixed[obj]*self.base end
		end
		return
	end
	if obj.Name=="Annunciator" and obj:IsA("TextLabel") then
		local motor=obj:FindFirstChild("Motor")
		self.labels[obj]={id=obj:GetAttribute("Station"),cut=motor and motor:FindFirstChild("Cut")}
		return
	end
	if not obj:IsA("BasePart") then return end
	if obj.Name=="Door lamp" then
		self.lenses[obj]={id=obj:GetAttribute("LampRoom"),role=obj:GetAttribute("LampRole")}
	elseif obj.Name=="Arrow" and obj:GetAttribute("Sequencer") then
		self.arrows[obj]=obj:GetAttribute("Sequencer")
	elseif obj.Name=="Witness" and obj:GetAttribute("FeedOnly") then
		self.windings[obj]={id=obj:GetAttribute("FeedOnly"),off=obj.Color,on=obj:GetAttribute("Luminous")}
	end
end
function Relay:remove(obj)
	if self.fixed[obj]~=nil then
		if self.base~=1 then obj.Brightness=self.fixed[obj] end
		self.fixed[obj]=nil
	end
	self.labels[obj]=nil
	self.lenses[obj]=nil
	self.arrows[obj]=nil
	self.windings[obj]=nil
	self.ramp[obj]=nil
end
-- Electrical state is immediate. A cold tube takes a few frames to strike.
-- Keep brightness, spectrum and the visible glass on the same envelope,
-- including a change of target while the current one is still settling.
local settle=.24
local function ease(t) return t*t*(3-2*t) end
local function between(t,a,b) return ease(math.clamp((t-a)/(b-a),0,1)) end
-- One false start, then the arc holds. One gasp, then the arc is gone. Both
-- take seconds from the moment the contactor lets go. Neither repeats, so a
-- whole ceiling of them can never strobe.
Relay.Strike,Relay.Die=.58,.44
function Relay.strike(t:number):number
	if t<=0 then return 0 end
	return .34*between(t,0,.05)*(1-between(t,.08,.17))+between(t,.27,Relay.Strike)
end
function Relay.die(t:number):number
	if t<=0 then return 1 end
	return 1-.7*between(t,0,.06)+.46*between(t,.1,.19)-.76*between(t,.21,Relay.Die)
end
function Relay:rescale(light,target,colour,glass,delay,style)
	local start=if light.Enabled then light.Brightness else 0
	if target>0 then
		light.Brightness=start
		light.Enabled=true
	end
	local lag=if style then math.clamp(delay or 0,0,6)
		elseif start==0 and target>0 and delay then math.clamp(delay,0,.12) else 0
	self.ramp[light]={first=start,goal=target,elapsed=0,delay=lag,style=style,value=start,
		from=colour and light.Color,colour=colour,lens=glass,initial=glass and light.Parent.Color}
end
function Relay:fade(dt)
	for light,change in self.ramp do
		change.elapsed+=dt
		local after=change.elapsed-change.delay
		if change.style and after<=0 then continue end
		local span=if change.style then Relay[change.style] else settle-change.delay
		local t=math.clamp(after/span,0,1)
		if t==0 then continue end
		local u=if change.style=="Strike" then Relay.strike(after)
			elseif change.style=="Die" then 1-Relay.die(after) else ease(t)
		local level=change.first+(change.goal-change.first)*u
		change.value=level
		light.Brightness=level
		if change.colour then light.Color=change.from:Lerp(change.colour,math.min(1,u)) end
		if change.lens then
			local part=light.Parent
			part.Color=change.initial:Lerp(change.lens,math.min(1,u))
			if change.goal>0 then part.Material=M.Neon
			elseif t>=1 then part.Material=M.SmoothPlastic end
		end
		if t>=1 then
			light.Enabled=change.goal>0
			self.ramp[light]=nil
		end
	end
end
-- What a light would be giving with nothing interfering. A steady lamp keeps
-- its registered output, a switched one follows its fade and then its feed.
function Relay:output(light,data):number
	local change=self.ramp[light]
	if change then return change.value end
	if data then return data.live*(data.value or 0) end
	return (self.fixed[light] or 0)*self.base
end
function Relay:update(g,sweep)
	local p=g.pending
	local function state(id)
		if p and p.room==id then return 3 end
		if p and g.primary==id then return 4 end
		if g.machines[id] then return 2 end
		return if g.wards[id] then 1 else 0
	end
	for label,data in self.labels do
		local level=state(data.id)
		if data.cut then
			local off=g.machines[data.id]~=true
			if data.cut.Visible~=off then data.cut.Visible=off end
		end
		local stamp=level+(if level>=3 then sweep*10 else 0)
		if data.stamp==stamp then continue end
		data.stamp=stamp
		-- A dead room's sign is paint. It takes a torch to read one.
		label.Parent.LightInfluence=if level==0 then 1 else .04
		label.Text=if level==2 then "POWER ON" elseif level==1 then "BACKUP"
			elseif level==0 then "NO POWER" elseif level==3 then "IN    "..(4-sweep).." s" else "OUT   "..(4-sweep).." s"
		label.TextColor3=if level==1 then shield elseif level==2 then ivory else amber
	end
	for lamp,data in self.lenses do
		local level=state(data.id)
		local on=if level>=3 then data.role==sweep-2 elseif level==2 then true else level==1 and data.role==0
		local c=if level==2 then ivory elseif level==1 then shield else amber
		if on~=data.last or c~=data.color then
			data.last,data.color=on,c
			lens(lamp,on,c)
		end
	end
	if self.sweep~=sweep then
		for lamp,index in self.arrows do lens(lamp,index<=sweep,amber) end
		self.sweep=sweep
	end
	for part,data in self.windings do
		local active=g.machines[data.id]==true
		if data.active==active then continue end
		data.active=active
		part.Material=if active then M.Neon else M.Metal
		part.Color=if active then data.on else data.off
	end
end
return Relay
