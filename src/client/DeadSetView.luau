-- One private, non-spatial receiver. Its own bus lets go without cutting his real voice.
local View={}
View.__index=View
local tones={
	L01={"place_hangers"},L02={"b_tone_lab","b_glass_ring"},L03={"b_generator_run"},
	L04={"b_tone_canteen","b_pan_drip"},L05={"b_tone_hall"},L06={"air_duct"},
	L07={"air_ward"},L08={"place_tube"},L09={"b_tone_bay","lift_motor"},
}

local function release(self)
	if self.finger then self.ctx.send("DeadSet","0") end
	self.finger=nil
end

local function press(self,key)
	if not self.finger and self.button.Visible and self.ctx.send("DeadSet","1") then self.finger=key end
end

function View:pad(down)
	if down then press(self,self)
	elseif self.finger==self then release(self) end
end

function View.new(ctx)
	local self=setmetatable({ctx=ctx,connections={}},View)
	if not ctx.gui or not ctx.send then return self end
	local input=game:GetService("UserInputService")
	local button=Instance.new("TextButton")
	button.Name="Receiver"
	button.Size=UDim2.fromOffset(166,52)
	button.AnchorPoint=Vector2.new(.5,1)
	button.Position=UDim2.fromScale(.5,.85)
	button.BackgroundTransparency=.72
	button.BackgroundColor3=Color3.fromRGB(22,20,17)
	button.TextColor3=Color3.fromRGB(221,213,185)
	button.Font,button.TextSize=Enum.Font.RobotoCondensed,19
	self.defaultMode=if input.TouchEnabled then "Touch" else "Keyboard"
	button.Visible=false
	button.Parent=ctx.gui
	self.button=button
	ctx.deadReceiver=self
	self.connections={
		button.InputBegan:Connect(function(key)
			-- A thumb sliding over from the camera did not ask to make noise.
			if key.UserInputType==Enum.UserInputType.Touch and key.UserInputState==Enum.UserInputState.Begin then press(self,key) end
		end),
		input.InputBegan:Connect(function(key,used)
			if not used and key.KeyCode==Enum.KeyCode.E then press(self,key) end
		end),
		input.InputEnded:Connect(function(key)
			if key==self.finger then release(self) end
		end),
		input.WindowFocusReleased:Connect(function() release(self) end),
	}
	return self
end

local function listen(self,key,now)
	local ctx=self.ctx
	local d=ctx.dread
	if not d or not d.rack then return end
	local rack=d.rack
	if not d.ring then return end
	if self.rack~=rack then
		self.rack=rack
		self.bus={input=d.ring.input,gain=d.ring.gain}
		self.at=nil
	end
	local bus=self.bus
	bus.gain=d.ring.gain
	local function play(name,gain,delay,fallback)
		local left=key.untilAt-now-(delay or 0)
		if left<=0 then return end
		if fallback and not rack:has(name) then name=fallback end
		rack:play(name,bus,gain,1,delay or 0,.02,nil,nil,left,left)
	end
	if self.at~=key.at then
		self.at,self.phase,self.room,self.tick=key.at,nil,nil,nil
		play("Static",.48)
		local p=ctx.state.crew[tostring(key.slot)]
		if key.kind=="Knock" then
			for i=0,2 do play("low_knock",.8,.4*i,"Tick1") end
		elseif key.kind=="Reyes" and ctx.voice then
			ctx.voice:say("LostSet",{takes={"tape_reyes4"},text="Over here. Quick!",who=p and p.name or ""})
		end
		if p and ctx.hud and (key.kind=="First" or key.kind=="Knock" or key.kind=="Reyes") then ctx.hud:note('the radio:  "'..p.name..'"',key.untilAt-now) end
	end
	if key.room~=self.room then
		self.room=key.room
		if key.room=="-" then play("Hiss",.36) end
		for i,name in tones[key.room] or {} do play(name,.62,(i-1)*.32) end
	end
	if key.room=="-" then return end
	if key.breath and key.cycle and key.out and key.out>0 then
		local phase=(now-key.breath)%key.cycle>=key.cycle-key.out
		if phase~=self.phase then
			self.phase=phase
			if phase then play("marsh_out",1,0,"Spill") else play("marsh_in",.85,0,"Draw") end
		end
	end
	if key.band and now>=(self.tick or 0) then
		play("b_band_tick",.62,0,"Band")
		self.tick=now+1
	end
end

function View:step()
	local ctx=self.ctx
	local s,p=ctx.state,ctx.me
	local key=s and s.phase=="Active" and not s.paused and not ctx.stale and s.night and s.night.deadset
	local now=ctx.now()
	if self.button then
		self.button.Visible=not not (key and p and p.life=="Dead" and key.ready and now>=key.ready)
		if self.button.Visible then
			local mode=if ctx.mode then ctx.mode() else self.defaultMode
			if mode=="Gamepad" then
				self.button.Text=(if ctx.keys then ctx.keys:label("Gamepad","Drag") else "LT").."   Open the set"
			elseif mode=="Keyboard" then
				self.button.Text=if ctx.keys and ctx.keys.words then ctx.keys.words("E   Open the set") else "E   Open the set"
			else self.button.Text="Open the set" end
		end
		if not key or not p or p.life~="Dead" then release(self) end
	end
	if key and key.untilAt and now<key.untilAt and p and p.life=="Up" then
		listen(self,key,now)
	elseif self.at then
		self.at=nil
		if ctx.dread and ctx.dread.rack==self.rack then
			self.rack:hush(self.bus,.04)
			self.rack:play("Tick1",self.bus,.7,1)
		end
	end
end

function View:destroy()
	if self.ctx.deadReceiver==self then self.ctx.deadReceiver=nil end
	release(self)
	for _,link in self.connections do link:Disconnect() end
	if self.button then self.button:Destroy() end
	if self.bus and self.ctx.dread and self.ctx.dread.rack==self.rack then self.rack:hush(self.bus,.03) end
end
return View
