--!nonstrict
-- The victim's own eyes: for the length of a grip, for the second in which it lets
-- go of them, and for the black and the few seconds after it when they come round
-- in the nest. Nothing else moves the view for any of that. Never drives a
-- character, writes a simulation marker, plays a receipt or postpones a rescue.
local Kill=require(script.Parent.HuskKill)
local U=require(script.Parent.Stock)
local Lens={}
Lens.__index=Lens
local C,R,V=CFrame.new,CFrame.Angles,Vector3.new
local up,flat=Vector3.yAxis,V(1,0,1)
local sin,exp,clamp=math.sin,math.exp,math.clamp
local FOV=55
-- And coming round, when there is one thing in the room and it is a long way off.
local ROUSED=46
local function ease(t,a,b)
	local v=clamp((t-a)/(b-a),0,1)
	return v*v*(3-2*v)
end

-- entry: where this player was looking when it took hold. Reduced motion
-- gets one still view of the same thing, from the place it ends up.
function Lens.compose(act,entry,reduced)
	local stage=act.stage
	if reduced and act.rest then return CFrame.lookAt(act.rest.eye,act.rest.focus,stage.UpVector) end
	if reduced then
		local eye=stage*V(0,5.42*act.scale,.06)
		return CFrame.lookAt(eye,stage*V(0,5.34*act.scale,Kill.Face+.2),stage.UpVector)
	end
	local t=act.at
	local seized=sin(t*46)*exp(-t*8.5)
	local blow=act.slip
	-- Breath held badly. Too small to read as movement, only as nerves.
	local nerves=act.hold*(1-act.come)
	local eye=entry.Position:Lerp(act.eye,ease(t,.05,.42))
		+stage:VectorToWorldSpace(V(.05*seized+.10*act.jar+.006*nerves*sin(t*31),
			.07*seized+.005*nerves*sin(t*27+1),-.10*blow-.06*act.open*(1-act.come)))
	local aim=CFrame.lookAt(eye,act.focus,stage.UpVector)
	if act.last then return Lens.broken(act,entry,eye,aim) end
	-- Turned by the skull: past the mark, then corrected.
	local turn=ease(t,.03,.20)
	local over=ease(t,.12,.21)*(1-ease(t,.21,.36))
	local roll=act.side*(.05*act.hold+.13*over-.09*act.listen+.10*act.open)
		+(if act.variant==3 then -act.side*.12*act.hold*(1-act.open) else 0)+.16*act.jar+.05*seized
	return C(eye)*entry.Rotation:Lerp(aim.Rotation,turn)
		*R(.05*over+.06*blow+.05*seized+.10*act.come+.004*nerves*sin(t*23),act.side*.10*over+.09*act.jar,roll)
end

-- The last time. The view goes round further than a neck does, in a twelfth of a
-- second, and stays where it was put. What is left of it falls. The last thing in
-- it is the floor, on its side, and two feet that have already lost interest.
function Lens.broken(act,entry,eye,aim)
	local t,stage,side=act.at,act.stage,act.side
	local w=act.wrench
	local held=entry.Rotation:Lerp(aim.Rotation,ease(t,.03,.20))
		*R(.05*sin(t*46)*exp(-t*8.5),0,side*(.05*act.hold-.09*act.listen))
	local turned=held*R(-.34*w,side*1.32*w,side*1.12*w)
	local low=CFrame.lookAt(eye,stage*V(side*1.15,.22,Kill.Distance+.9),stage.UpVector)*R(0,0,side*1.42)
	-- It lands once.
	local hit=t-Kill.LandAt
	local knock=if hit>0 then .09*sin(hit*52)*exp(-hit*16) else 0
	return C(eye+up*knock)*turned:Lerp(low.Rotation,ease(t,1.96,Kill.LandAt))*R(0,0,knock*.6)
end

-- Taken by something that was not in front of them. The head goes round to it, or is
-- turned, the way that is shorter, and it goes a little too far.
local PI=math.pi
local function angles(cf)
	local v=cf.LookVector
	return math.atan2(-v.X,-v.Z),math.asin(clamp(v.Y,-1,1))
end
function Lens.wrung(act,entry)
	local eye=entry.Position:Lerp(act.eye,ease(act.at,0,.46))
	local aim=CFrame.lookAt(eye,act.focus,act.stage.UpVector)
	local yaw0,pitch0=angles(entry)
	local yaw1,pitch1=angles(aim)
	local round=(yaw1-yaw0+PI)%(2*PI)-PI
	-- Straight behind them is neither way, so it is whichever hand has them.
	if math.abs(round)>2.9 then round=math.abs(round)*act.side end
	local age=act.age or act.at
	local w,over=ease(age,.03,.24),ease(age,.12,.22)*(1-ease(age,.22,.34))
	local far=clamp(math.abs(round)/PI,0,1)
	local hit=sin(age*46)*exp(-age*9)
	return C(eye)*CFrame.Angles(0,yaw0+round*(w+.05*over*far),0)
		*CFrame.Angles(pitch0+(pitch1-pitch0)*w-.38*far*ease(age,0,.05)*(1-ease(age,.06,.22))+.04*hit,0,0)
		*CFrame.Angles(0,0,-math.sign(round)*.42*far*sin(PI*w)+.05*hit)
end

-- Let go of. from: the view as it was when the arms came open. They come down
-- the last foot of it on their heels, their knees go, and they get up again, and
-- all the way they are looking at what it does next. floor: height of theirs.
Lens.Fall=1.05
function Lens.drop(t,from,ordinary,floor,toward)
	local down=clamp(t/.19,0,1)
	local low=math.min(floor+2.35,ordinary.Y-.4)
	local up2=ease(t,.27,.92)
	local y=if t<.19 then from.Y+(low-from.Y)*down*down else low+(ordinary.Y-low)*up2
	local level=from.Position:Lerp(ordinary.Position,ease(t,0,.34))
	local eye=V(level.X,y,level.Z)
	local hit=t-.19
	local jolt=if hit>0 then sin(hit*24)*exp(-hit*7) else 0
	local gap=toward and (toward-eye)
	local look=if gap and (gap*flat).Magnitude>.6 then CFrame.lookAt(eye,toward).Rotation else ordinary.Rotation
	local view=from.Rotation:Lerp(look,ease(t,0,.16))*R(-.13*jolt,0,.10*jolt)
	return C(eye)*view:Lerp(ordinary.Rotation,ease(t,.66,Lens.Fall))
end

local function restore(self)
	local camera=self.camera
	-- Don't clobber a replacement camera, another scripted sequence or a
	-- new life. Return to the unmodified eye before native input is sampled.
	if camera and camera.CFrame==self.last then camera.CFrame=self.ordinary end
	self.camera,self.last,self.ordinary=nil,nil,nil
end

-- One owner for the angle of view. If anything else has moved it since,
-- it is theirs now.
local function angle(self,camera,value)
	if not self.wide then self.wide,self.eyepiece=camera.FieldOfView,camera
	elseif self.eyepiece~=camera or math.abs(camera.FieldOfView-self.narrow)>.05 then
		self.wide,self.eyepiece,self.narrow=nil,nil,nil
		return
	end
	camera.FieldOfView=value
	self.narrow=camera.FieldOfView
end
local function widen(self,dt)
	if not self.wide then return end
	local camera=self.eyepiece
	if self.instant then dt=1 end
	local gap=self.wide-camera.FieldOfView
	if math.abs(gap)<.08 or dt>=1 then
		if math.abs(camera.FieldOfView-self.narrow)<=.05 then camera.FieldOfView=self.wide end
		self.wide,self.eyepiece,self.narrow=nil,nil,nil
		return
	end
	angle(self,camera,camera.FieldOfView+gap*(1-exp(-9*dt)))
end

-- The room goes out as the teeth go by, and comes back slowly on whoever is still
-- there to see it.
local function dark(self,on)
	if on==(self.blackout==true) then return end
	self.blackout=on
	local veil=self.ctx.veil
	if not veil then return end
	if on then
		if self.ctx.settings.reduced then veil:to(1,Kill.Fade) else veil:cut(1) end
	elseif not self.over then veil:to(0,1.1) end
	-- After the last one nobody opens them. What comes next is written on it.
end

-- The view belongs to whatever has hold of it until the next frame's input.
local function own(self,camera,frame)
	if not self.bound then
		self.run:BindToRenderStep("BlackoutGripLens",Enum.RenderPriority.Camera.Value-1,function()
			restore(self)
		end)
		self.bound=true
	end
	self.camera,self.ordinary=camera,camera.CFrame
	camera.CFrame=frame
	self.last=camera.CFrame
	self.ctx.biteCamera=true
end

-- Coming round. Dragged somewhere in the dark, left on the floor, and what
-- did it is still in the room with its back turned. seconds: all of it, from
-- black to on your feet, however long the server has allowed.
Lens.Laid=.52
local function phases(seconds)
	local standing=math.min(1.35,seconds*.36)
	-- One slow blink before they stay open.
	local open=math.max(seconds*.30,seconds-standing-2.9)
	return open,open+(seconds-standing-open)*.34,seconds-standing
end
Lens.phases=phases
local function level(v)
	v*=flat
	return if v.Magnitude>.05 then v.Unit else nil
end
-- Which way they are facing when they have got up: the way out, with the thing
-- that brought them just inside the other edge of it.
function Lens.heading(from,toward,out)
	local a,b=out and level(out-from),toward and level(toward-from)
	if not a or not b then return a or b end
	local gap=math.atan2(a:Cross(b).Y,a:Dot(b))
	return CFrame.Angles(0,clamp(gap*.42,-.62,.62),0):VectorToWorldSpace(a)
end
-- t: since it began. ordinary: where the stock camera is. foot: the floor
-- under them. toward: what there is to look at, or nil. out: how they leave.
function Lens.stir(t,seconds,ordinary,foot,toward,side,out)
	local _,wide,rise=phases(seconds)
	local eye=foot+V(0,Lens.Laid+.035*sin(t*2.6),0)
	local way=toward and (toward-eye).Magnitude>2 and level(toward-eye) or level(ordinary.LookVector) or V(0,0,-1)
	-- A cheek on the floor, and a head too heavy to hold straight.
	local lolling=.05*sin(t*1.3)
	local low=CFrame.lookAt(eye,eye+way+up*(.10+.03*sin(t*.9)))*R(0,0,side*(1.18+lolling))
	-- It has not turned round. The eyes go to the grey light in the doorway.
	local door=out and level(out-eye)
	if door then
		local glance=CFrame.lookAt(eye,eye+door+up*.13)*R(0,0,side*.86)
		low=low:Lerp(glance,ease(t,wide+(rise-wide)*.55,rise+.16))
	end
	-- First the head comes off the floor. Then it finds out where it is.
	local lift=ease(t,math.max(wide,rise-.45),seconds)
	local flush=ease(t,rise,seconds)
	local at=low.Position:Lerp(ordinary.Position,lift*lift)
	return C(at)*low.Rotation:Lerp(ordinary.Rotation,flush)
end

-- By the ankle, over concrete, for as long as the black lasts. When, what, how
-- loud, how low, and whether it is theirs or comes from the other end of the leg.
Lens.Haul={
	{.22,"SlapWet",1.1,.60},{.26,"Purr",.55,.50,true},
	{.62,"Drag1",1.15,.78},{.98,"Draw",1.1,.86,true},
	{1.38,"Drag2",1.25,.70},{1.80,"Spill",1.2,.86,true},
	{2.16,"Drag1",1.15,.74},
	-- Something that stands proud of the floor. A sill, probably.
	{2.58,"Blow3",1.5,.42},{2.59,"Fall",.85,.92},{2.62,"Struck",.5,.92},{2.68,"Draw",1,.84,true},
	{2.98,"Drag2",1.1,.66},{3.46,"Spill",1.1,.84,true},
	{3.62,"Drag1",.8,.62},{3.90,"SlapWet",.6,.52},
}
-- How long before they can see anything it all stops.
Lens.Hush=.40
local TYPED,HELD=.95,4.6
-- How long somebody who has died has the black and the two sentences, before the helmet of a
-- friend.
local READ=5

-- One line on the black, in the hand that writes the rest of it.
local function line(self,words,shown)
	local ctx=self.ctx
	local t=self.reason
	if not words then
		if t then t.Parent:Destroy() self.reason=nil end
		return
	end
	if not t then
		if not ctx.gui then return end
		local gui=Instance.new("ScreenGui")
		gui.Name="What it heard"
		gui.ResetOnSpawn=false
		gui.ScreenInsets=Enum.ScreenInsets.None
		gui.DisplayOrder=32
		gui.Parent=ctx.gui.Parent
		t=U.type(gui,"Line",U.typed,math.round(27*(ctx.settings.scale or 1)),U.paper,0,0,0,0,true)
		t.AnchorPoint=Vector2.new(.5,.5)
		t.Position=UDim2.fromScale(.5,.5)
		t.Size=UDim2.fromScale(.86,.5)
		t.TextWrapped=true
		t.TextTruncate=Enum.TextTruncate.None
		self.reason=t
	end
	if t.Text~=words then t.Text=words end
	if t.MaxVisibleGraphemes~=shown then t.MaxVisibleGraphemes=shown end
end
-- The sentence the end of a run would have had for it, and what to do the next time.
local function verdict(ctx,cause)
	local ok,words=pcall(function()
		local pages=require(script.Parent.BookPages)
		return pages.verdict({won=false,count=1,aboard=0,reason="Crew down",cause=cause}).."\n\n"..pages.advice(cause,ctx)
	end)
	return if ok and type(words)=="string" then words else "He heard you."
end

local function finish(self)
	restore(self)
	if self.bound then
		self.run:UnbindFromRenderStep("BlackoutGripLens")
		self.bound=false
	end
	if self.fill then self.fill:Destroy() end
	self.key,self.fill,self.light=nil,nil,nil
	self.ctx.biteCamera=nil
	dark(self,false)
	self.over=nil
end
local function shot(self,wrap,act,root,camera)
	local ctx=self.ctx
	if self.key~=wrap then
		self.key=wrap
		if self.fill then self.fill:Destroy() end
		-- The torch on the harness does the lighting. This only keeps a
		-- shape in the black for somebody whose cell has gone.
		local mount=Instance.new("Attachment")
		mount.Name="Grip spill"
		local light=Instance.new(if act.fatal then "SpotLight" else "PointLight")
		-- Wide, and it throws no shadow: its own hands are in the way of the one
		-- thing there is to see. It does not reach as far as a wall.
		if act.fatal then light.Angle=78 end
		light.Color=Color3.fromRGB(206,212,214)
		light.Range=5.2
		light.Shadows=false
		light.Parent=mount
		mount.Parent=root
		self.fill,self.light=mount,light
		wrap.entry=camera.CFrame
	end
	local reduced=ctx.settings.reduced
	local frame=Lens.compose(act,wrap.entry,reduced)
	if act.fatal and not reduced then
		-- Only the movement of the hands lifting you, then the light dropping.
		local eye=wrap.entry.Position:Lerp(act.eye,ease(act.at,0,.46))
		frame=if wrap.far then Lens.wrung(act,wrap.entry) else CFrame.lookAt(eye,act.focus,act.stage.UpVector)
	end
	own(self,camera,frame)
	if not reduced then
		local wide=self.wide or camera.FieldOfView
		angle(self,camera,wide+(math.min(FOV,wide)-wide)*ease(act.at,.10,.95))
	end
	self.fill.CFrame=C(root.CFrame:PointToObjectSpace(frame*V(0,.35,-.35)))
	self.light.Brightness=(if ctx.me.lamp and (ctx.me.cell or 1)>.02 then .12 else .28)*(1-act.come)
	if act.fatal then
		-- The torch comes up with the hands and is under its chin when it stops.
		local rise,drop=ease(act.age,.10,.30),ease(act.age,Kill.FatalBlack-.07,Kill.FatalBlack)
		local lamp=frame*V(.16,-1.15+.35*rise,-.12)
		self.fill.CFrame=root.CFrame:ToObjectSpace(CFrame.lookAt(lamp,act.focus))
		self.light.Range=math.clamp((act.focus-lamp).Magnitude+3,2,6)
		self.light.Brightness=(if ctx.me.lamp and (ctx.me.cell or 1)>.02 then 6.5 else 2.4)*(.1+.9*rise)*(1-drop)*(1-.55*act.open)
	end
	self.over=act.last or act.fatal
	dark(self,act.black)
	wrap.mine,wrap.view=true,frame
end

local function victim(ctx,id,root)
	if not root or root:GetAttribute("Mode")~="Grip" then return end
	local p=ctx.state.hunter
	local slot=root:GetAttribute("Victim")
	if (not slot or slot==0) and p and (p.id or 1)==id and p.mode=="Grip" then slot=p.target end
	if not slot or slot==0 then return end
	local row=ctx.state.crew[tostring(slot)]
	if not row or row.life~="Grabbed" or not row.connected or row.rejoining then return end
	return row
end

-- Use the server's elapsed time even when the renderer missed Plant.
-- Heading follows the shoulder line from the animal to the actual operator,
-- including a glancing strike on either edge of the valid attack corridor.
local function capture(self,id,root,now)
	local ctx=self.ctx
	local wrap=self.wraps[id]
	-- The marker and the roster travel separately. Keep the contact pose
	-- until the roster ends this grip, even if the marker has moved on.
	local held=wrap and wrap.fatalAt and ctx.state.crew[tostring(wrap.slot)]
	local committed=held and held.fatalAt==wrap.fatalAt and held.userId==wrap.userId and wrap.marker==root
	local row=if committed then held else victim(ctx,id,root)
	if not row then
		-- The arms have come open. What happens to them now is a second's work, and
		-- the marker may say so before the roster does.
		if wrap and wrap.mine and wrap.view and root and root:GetAttribute("Mode")~="Grip" and not self.let then self.let={id=id,view=wrap.view,stage=wrap.stage,at=now} end
		self.wraps[id]=nil
		return
	end
	local mine=row.slot==ctx.me.slot
	local player=if mine then ctx.player else self.players:GetPlayerByUserId(row.userId)
	local avatar=player and player.Character
	local body=avatar and avatar:FindFirstChild("HumanoidRootPart")
	-- Through a hole it has a long way to reach, and the server has said that it did.
	local way=root:GetAttribute("Way")
	local reach=if way=="Hatch" then 26 elseif way=="Gate" then 13 else 7
	if not body or not committed and (body.Position-root.Position).Magnitude>reach then self.wraps[id]=nil return end
	local camera=workspace.CurrentCamera
	if not camera then return end
	local serial=if committed then wrap.serial else root:GetAttribute("Serial")
	local began=if committed then wrap.began else root:GetAttribute("Began")
	if not wrap or wrap.marker~=root or wrap.body~=body or wrap.serial~=serial or wrap.began~=began or wrap.fatalAt~=row.fatalAt then
		local facing=(body.Position-root.Position)*flat
		if facing.Magnitude<.69 then facing=root.CFrame.LookVector*flat end
		if facing.Magnitude<.01 then return end
		local hum=avatar:FindFirstChildOfClass("Humanoid")
		local scale=if hum and hum.HipHeight>0 then math.clamp((hum.HipHeight+body.Size.Y*.5)/3,.8,1.3) else 1
		local foot=body.Position-up*(3*scale)
		local ground=workspace:Raycast(body.Position,-up*4.8,self.rays)
		local normal=up
		if ground and ground.Normal.Y>.88 and math.abs(ground.Position.Y-foot.Y)<.81 then
			foot,normal=ground.Position,ground.Normal
		end
		local forward=facing.Unit
		forward-=up*forward:Dot(normal)/normal.Y
		local look=body.CFrame.LookVector*flat
		-- Up here there are holes to be taken through, and any amount of running away.
		local held,far
		if way then held,far=require(script.Parent.HuskClimb).hold(ctx,root,way,foot,if look.Magnitude>.1 then look.Unit else -forward) end
		wrap={body=body,marker=root,serial=serial,began=began,epoch=ctx.state.epoch,scale=scale,
			slot=row.slot,userId=row.userId,fatalAt=row.fatalAt,far=far,
			stage=held or CFrame.lookAt(foot,foot+forward,normal),blows={}}
		self.wraps[id]=wrap
	end
	if ctx.state.epoch~=wrap.epoch then self.wraps[id]=nil return end
	-- Each blow replaces the last on the marker. Keep the ones seen here.
	local struck=root:GetAttribute("Struggled")
	if struck and struck~=wrap.struck then
		wrap.struck=struck
		local at=struck-(began or now)
		if at>=0 and at<=Kill.Length then table.insert(wrap.blows,at) end
	end
	local t=math.clamp(now-(began or now),0,Kill.Length)
	local action=Kill.sample(wrap.stage,t,wrap.scale,serial,wrap.blows,ctx.settings.reduced,root:GetAttribute("Last")==true)
	if row.fatalAt then
		local age=clamp(ctx.now()-row.fatalAt+1.5,0,1.5)
		action=Kill.sample(wrap.stage,Kill.clock(age),wrap.scale,serial,{},ctx.settings.reduced,false,true,wrap.far)
		action.fatal,action.age,action.black=true,age,age>=Kill.FatalBlack-(if ctx.settings.reduced then Kill.Fade else 0)
	end
	ctx.bites[row.slot]=action
	if mine then shot(self,wrap,action,body,camera) end
	return action
end

-- Their torch is on the floor beside them. There is a little left in it, going
-- brown, and it goes out while they watch.
local function gutter(t,open,rise,reduced)
	local left=1-ease(t,open+.5,rise-.35)
	if t>=rise-.35 then return 0,0 end
	if reduced then return .75*left,left end
	-- Never more than three times in a second.
	local dip=ease(sin((t-open)*9.4)+.55*sin((t-open)*5.3+1),.5,1.2)
	return (.34+.66*left)*(1-.55*dip),left
end
local function dropped(self,body,foot,toward,amount,left)
	if not self.torch then
		local mount=Instance.new("Attachment")
		mount.Name="Dropped torch"
		local light=Instance.new("SpotLight")
		light.Angle,light.Range=30,30
		light.Face=Enum.NormalId.Front
		light.Shadows=true
		light.Brightness=0
		light.Parent=mount
		mount.Parent=body
		self.torch,self.bulb=mount,light
	end
	local from=foot+V(0,.24,0)
	local way=toward and level(toward-from) or level(body.CFrame.LookVector) or V(0,0,-1)
	-- An arm's length off, on the side their face is not on.
	local across=way:Cross(up)*(self.wake and self.wake.side or 1)
	self.torch.CFrame=body.CFrame:ToObjectSpace(CFrame.lookAt(from+way*1.5+across*.55,from+way*7+up*.5))
	self.bulb.Color=Color3.fromRGB(255,146,62):Lerp(Color3.fromRGB(255,232,196),left)
	self.bulb.Brightness=1.3*amount
end
local function lay(self)
	if self.torch then self.torch:Destroy() end
	self.torch,self.bulb=nil,nil
end

-- What there is to see by, once it is out: the passage outside the nearest door is
-- a shade less black than the room. Only for whoever has just come round in here,
-- and only until they are through it.
local FAR,LINGER=17,40
local function doorway(self,dt)
	local d=self.door
	if not d then return end
	local ctx=self.ctx
	local me,s=ctx.me,ctx.state
	local avatar=ctx.player and ctx.player.Character
	local body=avatar and avatar:FindFirstChild("HumanoidRootPart")
	d.age+=dt
	local gone=not body or not me or me.life~="Up" or not s or s.phase~="Active" or d.age>LINGER
		or d.age>6 and me.room~=d.room
	local want=if gone then 0 else 1
	d.on+=clamp(want-d.on,-dt/2.2,dt/1.1)
	if d.on<=0 and gone then
		d.part:Destroy()
		self.door=nil
		return
	end
	d.light.Brightness=.62*d.on
end
local function show(self,out,room)
	if self.door then return end
	local part=Instance.new("Part")
	part.Name="Way out"
	part.Size,part.Transparency=V(.1,.1,.1),1
	part.Anchored,part.CanCollide,part.CanTouch,part.CanQuery,part.CastShadow=true,false,false,false,false
	part.CFrame=C(out+up*5.2)
	local light=Instance.new("PointLight")
	light.Color=Color3.fromRGB(150,176,190)
	light.Range=FAR
	light.Shadows=true
	light.Brightness=0
	light.Parent=part
	part.Parent=workspace
	self.door={part=part,light=light,on=0,age=0,room=room}
end

-- Whoever the server has said it to: that is where they get out.
function Lens:way(out)
	self.exit=out
end

-- Its back, if it is anywhere near.
local function backOf(self,foot)
	local toward,range
	for _,name in {"Crawler","Crawler2"} do
		local model=self.ctx.world:FindFirstChild(name)
		local root=model and model:FindFirstChild("Root")
		local gap=root and (root.Position-foot).Magnitude
		if gap and gap>4 and gap<46 and (not range or gap<range) then toward,range=root.Position,gap end
	end
	return toward
end

-- What it is like on the way there. Heard, because there is nothing to see.
local function hauled(self,wake,t,open,camera)
	local dread=self.ctx.dread
	local last=wake.heard or -1
	wake.heard=t
	if dread and dread.foley then
		for _,row in Lens.Haul do
			if last<row[1] and t>=row[1] and t<row[1]+.3 and row[1]<open-Lens.Hush then
				local pos=if row[5] then camera.CFrame*V(0,.6,-3.4) else nil
				pcall(dread.foley,dread,row[2],pos,row[3],row[4])
			end
		end
	end
	if t<TYPED or t>=math.min(HELD,open-.25) then line(self,nil) return end
	if not wake.words then wake.words=verdict(self.ctx,self.ctx.me and self.ctx.me.cause) end
	line(self,wake.words,if self.ctx.settings.reduced then -1 else math.floor((t-TYPED)*42)+1)
end

-- p.waking is the second on the shift's clock at which they are theirs again.
-- Safe to call every frame, late, or for somebody who is not waking at all.
-- Returns true while it owns the view. Nobody else opens these eyes, or shuts
-- them, or turns this head.
function Lens:waking(p)
	local ctx=self.ctx
	local due,now=p and p.waking,ctx.now()
	local veil,reduced=ctx.veil,ctx.settings.reduced
	local camera=workspace.CurrentCamera
	local avatar=ctx.player and ctx.player.Character
	local body=avatar and avatar:FindFirstChild("HumanoidRootPart")
	local wake=self.wake
	if not due or due<=now or not camera or not body then
		-- Never leave somebody in the dark because the end of it was missed.
		if wake and wake.eyes<3 and veil then veil:to(0,.5) end
		self.wake=nil
		line(self,nil)
		lay(self)
		return false
	end
	if not wake or wake.due~=due then
		wake={due=due,seconds=math.max(due-now,.6),eyes=0,side=if (p.slot or 1)%2==0 then -1 else 1}
		self.wake=wake
	end
	local t=wake.seconds-(due-now)
	local open,wide,rise=phases(wake.seconds)
	if t<open then
		-- Whatever else ends in this second must not turn the lights on.
		if veil and (wake.eyes==0 or (veil.alpha or 1)<.99 or veil.goal~=1) then veil:cut(1,open-t+.5) end
		wake.eyes=1
		hauled(self,wake,t,open,camera)
	elseif wake.eyes<2 then
		line(self,nil)
		-- Half open, shut, and then open.
		wake.eyes=if reduced then 3 else 2
		if veil then veil:to(if reduced then 0 else .30,math.min(.7,(wide-open)*.7)) end
	elseif wake.eyes==2 and t>=wide-.28 then
		wake.eyes=2.5
		if veil then veil:to(.86,.22) end
	elseif wake.eyes==2.5 and t>=wide then
		wake.eyes=3
		if veil then veil:to(0,math.min(.6,rise-wide+.2)) end
	end
	if not wake.foot or (body.Position-wake.body).Magnitude>.6 then
		local hum=avatar:FindFirstChildOfClass("Humanoid")
		local drop=if hum and hum.HipHeight>0 then hum.HipHeight+body.Size.Y*.5 else 3
		local hit=workspace:Raycast(body.Position,-up*5.5,self.rays)
		wake.foot=if hit then hit.Position else body.Position-up*drop
		wake.body=body.Position
	end
	local toward,out=backOf(self,wake.foot),self.exit
	-- Turned once, in the black, as soon as there is something to be turned to. The
	-- stock camera takes its heading from wherever it was left and carries it on.
	if t<open and (toward or t>open-.15) and wake.turned~=(toward~=nil) then
		wake.turned=toward~=nil
		local from=camera.CFrame.Position
		local way=Lens.heading(from,toward,out)
		if way then camera.CFrame=CFrame.lookAt(from,from+way) end
	end
	if out and t>open-.4 then show(self,out,p.room) end
	local glow,left=gutter(t,open,rise,reduced)
	dropped(self,body,wake.foot,toward,ease(t,open-.2,open+.3)*glow,left)
	if reduced then
		-- One still view, from where they will be standing.
		ctx.biteCamera=if t<open then true else nil
		return t<open
	end
	own(self,camera,Lens.stir(t,wake.seconds,camera.CFrame,wake.foot,toward,wake.side,out))
	local wideness=self.wide or camera.FieldOfView
	angle(self,camera,wideness+(math.min(ROUSED,wideness)-wideness)*(1-ease(t,wide+(rise-wide)*.5,wake.seconds)))
	return true
end

-- It has let go of them. true while that is still theirs to look at.
local function falling(self,now)
	local ctx,let=self.ctx,self.let
	local me,camera=ctx.me,workspace.CurrentCamera
	local avatar=ctx.player and ctx.player.Character
	local body=avatar and avatar:FindFirstChild("HumanoidRootPart")
	local t=now-let.at
	if not me or not camera or not body or me.waking or me.life=="Down" or t>Lens.Fall
		or me.life~="Up" and t>.3 then self.let=nil return false end
	local model=ctx.world:FindFirstChild(if let.id==2 then "Crawler2" else "Crawler")
	local root=model and model:FindFirstChild("Root")
	local head=ctx.hunterHeads and ctx.hunterHeads[let.id]
	local toward=if root then root.Position+up else nil
	-- The head is thrown about. They look at it, and not quite as fast as that.
	if head then toward=if toward then head.Position:Lerp(toward,.45) else head.Position end
	if not let.turned then
		-- Whatever they were looking at before it came, they are looking at it now,
		-- and it is lower than they are.
		let.turned=true
		local from=camera.CFrame.Position
		local way=toward and level(toward-from)
		if way then camera.CFrame=CFrame.lookAt(from,from+way-up*.27) end
	end
	if ctx.settings.reduced then self.let=nil return false end
	local floor=let.stage.Position.Y
	own(self,camera,Lens.drop(t,let.view,camera.CFrame,floor,toward))
	return true
end

-- The pane of a torch, in its face. Sixteen bits of glass and one flash, for whoever
-- is near enough to see it.
local BITS,LAST=16,1.1
function Lens:burst(at,way)
	self:sweep()
	local model=Instance.new("Model")
	model.Name="Torch glass"
	local dice=Random.new()
	local bits={}
	local out=if way and way.Magnitude>.1 then way.Unit else up
	for i=1,BITS do
		local p=Instance.new("Part")
		p.Name="Bit"
		p.Size=V(dice:NextNumber(.03,.10),.012,dice:NextNumber(.04,.13))
		p.Material=Enum.Material.Glass
		p.Color=Color3.fromRGB(214,226,224)
		p.Transparency=.15
		p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
		p.CFrame=C(at)
		p.Parent=model
		local wide=V(dice:NextNumber(-1,1),dice:NextNumber(-.4,1),dice:NextNumber(-1,1))
		bits[i]={part=p,at=at+wide*.12,speed=out*dice:NextNumber(1.5,6)+wide*dice:NextNumber(1.5,5),
			turn=V(dice:NextNumber(-9,9),dice:NextNumber(-9,9),dice:NextNumber(-9,9))}
	end
	local flash=Instance.new("PointLight")
	flash.Color=Color3.fromRGB(255,238,210)
	flash.Range,flash.Shadows=11,false
	flash.Brightness=if self.ctx.settings.reduced then 0 else 2.6
	flash.Parent=bits[1].part
	model.Parent=workspace
	self.glass={model=model,bits=bits,flash=flash,age=0}
end
function Lens:sweep()
	if self.glass then self.glass.model:Destroy() self.glass=nil end
end
local function scatter(self,dt)
	local g=self.glass
	if not g then return end
	g.age+=dt
	if g.age>LAST then self:sweep() return end
	g.flash.Brightness*=exp(-dt*26)
	for _,b in g.bits do
		b.speed-=up*28*dt
		b.at+=b.speed*dt
		b.part.CFrame=C(b.at)*R(b.turn.X*g.age,b.turn.Y*g.age,b.turn.Z*g.age)
		b.part.Transparency=.15+.85*ease(g.age,LAST-.4,LAST)
	end
end

local function leaveHelmet(self)
	if self.tap then self.tap:Disconnect() self.tap=nil end
	if self.deadAt then
		local ctx=self.ctx
		if ctx.veil then
			if ctx.state.phase=="Active" then ctx.veil:to(0,.38)
			elseif ctx.state.phase=="Won" then ctx.veil:cut(1) end
		end
		self.deadAt,self.slot,ctx.watching,ctx.nextHelmet=nil,nil,nil,nil
		line(self,nil)
	end
end

local function watch(self,death)
	local ctx=self.ctx
	local age=ctx.now()-death.at
	if self.deadAt~=death.at then
		self.deadAt=death.at
		self.let=nil
		finish(self)
		if ctx.veil then ctx.veil:cut(1,READ+1.4) end
		if ctx.mode and ctx.mode()=="Touch" then
			self.tap=game:GetService("UserInputService").TouchTap:Connect(function(_,used) if not used then ctx.nextHelmet=true end end)
		end
	end
	if age<READ then
		line(self,verdict(ctx,death.cause),math.max(0,math.floor((age-.16)*42)))
		ctx.biteCamera=true
		return
	end
	local p,frame=self.aftermath.helmet(self,ctx.nextHelmet)
	ctx.nextHelmet=nil
	local camera=workspace.CurrentCamera
	if not p or not camera then
		ctx.watching=nil
		line(self,nil)
		if ctx.veil then ctx.veil:cut(1) end
		ctx.biteCamera=true
		return
	end
	if not ctx.watching or ctx.watching.slot~=p.slot then
		self.named=ctx.now()
		if ctx.veil then ctx.veil:to(.29,.45) end
	end
	ctx.watching=p
	if ctx.veil then ctx.veil.left=2 end
	own(self,camera,frame)
	if ctx.now()-self.named<1.5 then line(self,p.name,-1) else line(self,nil) end
end

function Lens.new(ctx)
	local rays=RaycastParams.new()
	rays.FilterType=Enum.RaycastFilterType.Include
	rays.FilterDescendantsInstances={ctx.world.Scenery,ctx.world.Gates}
	rays.RespectCanCollide=true
	rays.IgnoreWater=true
	ctx.bites={}
	return setmetatable({ctx=ctx,rays=rays,players=game:GetService("Players"),run=game:GetService("RunService"),wraps={}},Lens)
end
function Lens:step(first,second,now,dt)
	local ctx=self.ctx
	table.clear(ctx.bites)
	ctx.biteCamera=nil
	local active=ctx.state and ctx.state.phase=="Active"
	local crew=active and ctx.state.crew
	if crew and not self.aftermath then
		for _,p in crew do
			if p.death then self.aftermath=require(script.Parent.Aftermath) break end
		end
	end
	if self.aftermath then self.aftermath.bodies(self,crew or nil) end
	local death=active and ctx.me and not ctx.me.rejoining and not ctx.state.paused and ctx.me.death
	if not death then leaveHelmet(self) end
	scatter(self,dt or 1/60)
	doorway(self,dt or 1/60)
	local a,b
	if ctx.me and ctx.state and ctx.state.phase=="Active" and not ctx.state.paused and not ctx.stale then
		a=capture(self,1,first,now)
		b=capture(self,2,second,now)
		if death then
			watch(self,death)
		elseif ctx.biteCamera then
			self.wake,self.let=nil,nil
			line(self,nil)
			lay(self)
		elseif ctx.me.waking or self.wake then
			self.let=nil
			self:waking(ctx.me)
		elseif self.let then falling(self,now) end
	else
		table.clear(self.wraps)
		self.wake,self.let=nil,nil
		line(self,nil)
		lay(self)
	end
	if not ctx.biteCamera then
		if self.bound then finish(self) end
		widen(self,if ctx.settings.reduced then 1 else dt or 1/60)
	end
	return a,b
end
function Lens:destroy()
	leaveHelmet(self)
	if self.aftermath then self.aftermath.bodies(self,nil) end
	finish(self)
	line(self,nil)
	lay(self)
	self:sweep()
	if self.door then self.door.part:Destroy() self.door=nil end
	widen(self,1)
	table.clear(self.wraps)
	self.ctx.bites=nil
end
return Lens
