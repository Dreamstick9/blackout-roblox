--!nonstrict
-- The wash room as it is drawn: its lamp, the steam and the writing on the glass, the
-- same room again behind it with everybody who is really here, what is to be heard, and
-- the steel behind the great wheel. It is stepped last, so that whatever it copies has
-- been put where it is in this frame.
--
-- The server says which panes, whose names, and that he is here. It never says where: that
-- is his own marker, which everybody has. WashLook has the numbers and the paint. Without
-- it, or without room for its pictures, there are plain strips of steam and a few defaults.
--
--   ReplicatedStorage.Blackout:SetAttribute("Plain_Mirror",true) takes the copy away. The
--   steam stays, a streak shows dull metal, and the room works by shadow, bones and voice.
local package=script.Parent
local function need(id) return require(package:WaitForChild(id,10)) end
local Twin,Steel,Canvases=need("Twin"),need("SteelShade"),need("Canvases")
local Place=require(game:GetService("ReplicatedStorage"):WaitForChild("Blackout",10):WaitForChild("WashPlace",10))
local View={}
View.__index=View
local V,C,V2,RGB=Vector3.new,CFrame.new,Vector2.new,Color3.fromRGB
local UP=Vector3.yAxis
local clamp,max,abs,round=math.clamp,math.max,math.abs,math.round

local function optional(name)
	local module=if typeof(package)=="Instance" then package:FindFirstChild(name) else package[name]
	if not module then return nil end
	local ok,value=pcall(require,module)
	return if ok and type(value)=="table" then value else nil
end
local PLAIN={
	lamp={at=V(44.62,23.02,-30.8),target=V(47.2,12.5,-30.8),color=RGB(224,186,122),range=26,angle=118,power=1.6,priority=60},
	round={at=V(44.62,22.95,-30.8),range=8,power=.8},behind=1,
	pane={color=RGB(10,14,13),clear=.72},steam={color=RGB(70,71,66),level=.96},ink={color=RGB(171,163,136),influence=.5},
	steel={dark=RGB(10,9,8),soft=.45},tap={at=V(53.6,15.7,-32.3),rate=4},
}
local GLASS=Place.Glass
-- The canvas of a pane, and how far in from its left edge a stroke begins.
local PX=100
local WIDE,HIGH=285,400
local LEFT=(2.85-Place.Streak.wide)*.5
local STRIPS=5
local SAYS={First="HE COUNTS US\nIN THE GLASS",Hollis="DONT TURN\nROUND"}
-- How long he counts, by how many there are. With four he gets to four.
local CUT={.9,2.6,4.7}
local WORD,PALE=2.8,.5
local AFAR=54
View.Wide,View.High,View.Says,View.Cut=WIDE,HIGH,SAYS,CUT

-- Where the rag is on the canvas when it has done that much. All of a pane once it is done.
function View.seam(at)
	if at>=1 then return WIDE end
	if at<=0 then return 0 end
	return clamp(round((LEFT+Place.Streak.wide*at)*PX),0,WIDE)
end

local function thing(kind,props,parent)
	local n=Instance.new(kind)
	for key,value in props do n[key]=value end
	n.Parent=parent
	return n
end
local function holder(name,parent)
	return thing("Part",{Name=name,Size=V(.1,.1,.1),Transparency=1,Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,CastShadow=false},parent)
end

-- The lamp ----------------------------------------------------------------------------------
-- And the same one again behind the glass. That is not a trick. It is what a mirror does.
local function lamps(self)
	local look,twin=self.look,self.twin
	local phone=self.phone
	local list={}
	for i,behind in {false,true} do
		local k=if behind then look.behind or 1 else 1
		local function there(p) return if behind then twin:point(p) else p end
		local at=there(look.lamp.at)
		local part=holder(if behind then "Lamp in the glass" else "Wash lamp",self.lights)
		part.CFrame=CFrame.lookAt(at,there(look.lamp.target),Vector3.zAxis)
		local spot=Instance.new("SpotLight")
		spot.Name="Lamp"
		spot.Face,spot.Color,spot.Range,spot.Angle=Enum.NormalId.Front,look.lamp.color,look.lamp.range,look.lamp.angle
		spot.Shadows=not (behind and phone)
		spot.Enabled=false
		spot:SetAttribute("RoomPriority",look.lamp.priority or 60)
		spot.Parent=part
		local bulb=holder(if behind then "Bulb in the glass" else "Wash bulb",self.lights)
		bulb.CFrame=C(there(look.round.at))
		local ball=thing("PointLight",{Name="Round",Color=look.lamp.color,Range=look.round.range,Shadows=false,Enabled=false},bulb)
		table.insert(list,{spot=spot,ball=ball,power=look.lamp.power*k,soft=look.round.power*k,behind=behind,on=false,level=0})
	end
	return list
end
-- The one behind comes up with the first stroke, as the glass lets more and more of it
-- through, and never at once.
local function burn(self,on,copy,k)
	for _,lamp in self.lamps do
		local level=if not on or lamp.behind and not copy then 0 elseif lamp.behind then k or 1 else 1
		if level==lamp.level or level>0 and level<1 and abs(level-lamp.level)<.02 then continue end
		lamp.level=level
		lamp.spot.Brightness,lamp.ball.Brightness=lamp.power*level,lamp.soft*level
		if lamp.on~=(level>0) then
			lamp.on=level>0
			lamp.spot.Enabled,lamp.ball.Enabled=lamp.on,lamp.on
		end
	end
end

-- The steam -----------------------------------------------------------------------------------
local function canvas(name,part,influence)
	local ui=Instance.new("SurfaceGui")
	ui.Name,ui.Face,ui.Adornee=name,Enum.NormalId.Left,part
	ui.SizingMode,ui.PixelsPerStud=Enum.SurfaceGuiSizingMode.PixelsPerStud,PX
	ui.LightInfluence,ui.MaxDistance,ui.ClipsDescendants=influence,60,true
	return ui
end
local function window(name,parent)
	return thing("Frame",{Name=name,BackgroundTransparency=1,BorderSizePixel=0,ClipsDescendants=true,Size=UDim2.fromOffset(0,HIGH)},parent)
end
local function pane(self,i,part)
	local look=self.look
	local p={index=i,part=part,seam=-1,at=0,name=""}
	p.ui=canvas("Steam",part,1)
	p.clean,p.thick=window("Streak",p.ui),window("Thick",p.ui)
	p.strips={}
	for n=1,STRIPS do
		p.strips[n]=thing("Frame",{Name="Strip",BorderSizePixel=0,BackgroundColor3=look.steam.color,BackgroundTransparency=1-look.steam.level,
			Position=UDim2.fromOffset((n-1)*WIDE/STRIPS,0),Size=UDim2.fromOffset(WIDE/STRIPS,HIGH)},p.ui)
	end
	p.ink=canvas("Soap",part,look.ink.influence or .5)
	p.ink.ZOffset=1
	p.written=window("Written",p.ink)
	local function say(name,x,y,h,size)
		return thing("TextLabel",{Name=name,BackgroundTransparency=1,Text="",Font=Enum.Font.PermanentMarker,TextSize=size,TextColor3=look.ink.color,TextTransparency=.06,
			TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,Rotation=if name=="Name" then -2 else 1.5,
			Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(WIDE-x-14,h)},p.written)
	end
	p.title,p.line=say("Name",42,72,40,33),say("Line",44,276,72,30)
	-- One canvas is over the other and both are over the glass. Nothing here is asked again.
	p.ui.Parent,p.ink.Parent=self.sheets,self.sheets
	return p
end
-- Both pictures of the steam are always there and always meet under the rag.
local function wipe(p,at)
	local seam=View.seam(at)
	if seam==p.seam then return end
	p.seam=seam
	p.clean.Size=UDim2.fromOffset(seam,HIGH)
	p.written.Size=UDim2.fromOffset(seam,HIGH)
	p.thick.Position,p.thick.Size=UDim2.fromOffset(seam,0),UDim2.fromOffset(WIDE-seam,HIGH)
	if p.full then p.full.Position=UDim2.fromOffset(-seam,0) end
	-- With no pictures it is what the rag has not come to yet, to the very edge of the rag.
	if p.strips then
		for n,strip in p.strips do
			local from,to=max(seam,(n-1)*WIDE/STRIPS),n*WIDE/STRIPS
			strip.Visible=from<to
			if from<to then strip.Position,strip.Size=UDim2.fromOffset(from,0),UDim2.fromOffset(to-from,HIGH) end
		end
	end
end
local function write(p,name,first)
	if name==p.name then return end
	p.name=name
	p.title.Text=string.upper(name)
	p.line.Text=if name=="Hollis" then SAYS.Hollis elseif name~="" and first then SAYS.First else ""
end

-- Painted once a session, a little at a time. No room for them is not an error.
local function releaseImages(self)
	if self.held then Canvases.give("Mirror",self.held) end
	self.held,self.made=nil,nil
end

local function paint(self)
	if self.painting then return end
	self.painting=true
	local images=self.look.images
	if not images then return end
	task.spawn(function()
		local begun=os.clock()
		local function pause()
			if os.clock()-begun<.0012 then return end
			task.wait()
			if self.closed then error("closed",0) end
			begun=os.clock()
		end
		local fine,why=pcall(function()
			local wide,high=images.wide,images.high
			local size={wide,high}
			local held=Canvases.take("Mirror",{full=size,streak=size,palm=size})
			if not held then error("no image memory",0) end
			self.held=held
			local made={}
			for _,name in {"full","streak","palm"} do
				Canvases.fill(held[name],images[name](wide,high,pause),wide,high,pause)
				made[name]=Content.fromObject(held[name])
				pause()
			end
			self.made=made
		end)
		if not fine and not self.closed then
			-- A phone may have room for just the first picture. The strips need none.
			releaseImages(self)
			self.unpainted=tostring(why)
		end
	end)
end
local function hang(self,p)
	local made=self.made
	if p.full or not made then return end
	local look=self.look
	local function picture(name,content,parent)
		return thing("ImageLabel",{Name=name,BackgroundTransparency=1,ImageContent=content,ImageColor3=look.steam.color,ImageTransparency=1-look.steam.level,
			Size=UDim2.fromOffset(WIDE,HIGH)},parent)
	end
	p.full,p.streak=picture("Full",made.full,p.thick),picture("Done",made.streak,p.clean)
	p.full.Position=UDim2.fromOffset(-max(0,p.seam),0)
	for _,strip in p.strips do strip:Destroy() end
	p.strips=nil
end

-- The same room again -----------------------------------------------------------------------------
-- What there is of it in this session: plain pieces, or the sculptures that lie over them.
local SKIP={Wipe1=true,Wipe2=true,Wipe3=true,Wipe4=true,WashKey=true,PumpLock=true,Leaf=true,Front=true,Backing=true,Glass=true,MirrorFrame=true,
	Pane1=true,Pane2=true,Pane3=true,Pane4=true}
local function skin(name) return string.match(name,"^[^_]+") end
local function sources(self)
	local scenery=self.ctx.world:FindFirstChild("Scenery")
	local room=scenery and scenery:FindFirstChild("WashRoom")
	if not room then return nil end
	local list,mark={},0
	for _,item in room:GetChildren() do
		if SKIP[item.Name] then continue end
		table.insert(list,item)
		mark+=#item:GetChildren()+1
		local p=if item:IsA("BasePart") then item else item:FindFirstChildWhichIsA("BasePart")
		if p and p.LocalTransparencyModifier>=1 then mark+=1000 end
	end
	local turned=self.look.turned
	local skins=workspace:FindFirstChild("Skins_GammaB")
	if skins and turned then
		for _,item in skins:GetChildren() do
			local name=skin(item.Name)
			if turned[name] and name~="WashMirror" and name~="WashWallGlass" and name~="WashKey" and name~="WashRag" then
				table.insert(list,item)
				mark+=100000+#item:GetChildren()
			end
		end
	end
	return list,mark
end
-- Through its door one sees a piece of its passage. Three plain sheets are enough for that.
local function passage(self)
	local lane=self.ctx.world.Scenery:FindFirstChild("GammaB")
	local low,high,door=Place.Low,Place.High,Place.Door
	local function sheet(name,lo,hi,like)
		local from=lane and lane:FindFirstChild(like)
		local p=thing("Part",{Name=name,Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,Size=hi-lo,
			Color=if from then from.Color else RGB(60,56,48),Material=if from then from.Material else Enum.Material.Concrete},self.static)
		p.CFrame=self.twin:frame(C((lo+hi)*.5))
	end
	sheet("Way",V(32.4,low.Y-.3,-40.6),V(low.X,low.Y,-22.2),"Way")
	sheet("Roof",V(32.4,high.Y,-40.6),V(low.X,high.Y+.2,-22.2),"Roof")
	sheet("Far wall",V(32.4,low.Y,-40.6),V(32.8,high.Y,-22.2),"Spandrel")
	-- The wall with the door in it, as it is from inside.
	local a,b,top=door.at.Z-door.wide*.5,door.at.Z+door.wide*.5,low.Y+door.high
	sheet("Door wall",V(low.X-.47,low.Y,-40.6),V(low.X,high.Y,a),"Spandrel")
	sheet("Door wall",V(low.X-.47,low.Y,b),V(low.X,high.Y,-22.2),"Spandrel")
	sheet("Door wall",V(low.X-.47,top,a),V(low.X,high.Y,b),"Spandrel")
end
local function furnish(self,dt)
	self.nextLook-=dt
	if self.nextLook>0 then return end
	self.nextLook=if self.mark then 1.5 else .3
	local list,mark=sources(self)
	if not list or mark==self.mark then return end
	self.mark=mark
	self.static:ClearAllChildren()
	passage(self)
	self.pieces=self.twin:static(list,self.static)
end

-- From in here, or from the passage with some of the glass in sight through the door.
function View.sight(eye,open)
	if Place.inside(eye,.8) then return true,true end
	if not open or eye.Y<Place.Floor or eye.Y>Place.Ceiling or abs(eye.X-Place.Door.lane.X)>5.6 or eye.Z< -52 or eye.Z> -10 then return false,false end
	local wall=Place.Low.X
	local k=(GLASS-eye.X)/(wall-eye.X)
	local a=eye.Z+(Place.Door.at.Z-Place.Door.wide*.5-eye.Z)*k
	local b=eye.Z+(Place.Door.at.Z+Place.Door.wide*.5-eye.Z)*k
	return a<Place.Panes[4].at.Z+1.43 and b>Place.Panes[1].at.Z-1.43,false
end
-- Whether he, or somebody, is anywhere that the glass could show.
local function shown(at)
	return at.X>32.6 and at.X<GLASS and at.Z> -42 and at.Z< -20.5 and at.Y>Place.Floor-1 and at.Y<Place.Ceiling+1
end

-- The turned room is in workspace. Keep the lamp's grazing light local to
-- the copied body: each cone starts towards the bulb and ends just past the skin.
local function rim(self,pose)
	if not pose then
		if self.rimOn then
			for _,spot in self.rim do spot.Enabled=false end
			self.rimOn=false
		end
		return
	end
	if not self.rim then
		self.rim={}
		for name,range in {Head=1.6,Shoulder=1.1,Band=.85} do
			local part=holder("Reflected "..name,self.lights)
			self.rim[name]=thing("SpotLight",{Name="Rim",Face=Enum.NormalId.Front,Color=self.look.lamp.color,
				Range=range,Angle=54,Brightness=.65,Shadows=false,Enabled=false},part)
		end
	end
	local lamp=self.lamps[2].spot.Parent.CFrame.Position
	local function aim(spot,at)
		local from=at+(lamp-at).Unit*(spot.Range*.68)
		spot.Parent.CFrame=CFrame.lookAt(from,at,Vector3.zAxis)
		if not self.rimOn then spot.Enabled=true end
	end
	aim(self.rim.Head,pose.Head*V(0,.42,-.12))
	aim(self.rim.Shoulder,pose.UpperArmR.Position)
	-- Twin swaps the joints. The cuff is sculpted into the copy's right
	-- forearm, 91.5 percent of the way to the hand.
	aim(self.rim.Band,pose.ForeArmR.Position:Lerp(pose.HandR.Position,.915))
	self.rimOn=true
end

local function him(self,standing)
	local hunters=self.ctx.hunterView
	local first=hunters and hunters.first
	local head=first and first.shown and first.head
	if not head or not shown(head.Position) then
		if self.marsh then self.marsh:hide() end
		return
	end
	self.marsh=self.marsh or self.twin:marsh()
	if self.marsh:step(first.rig,self.batch) and standing and first.state.mode=="Lurk" and first.state.tall then
		return self.marsh.pose
	end
end

local function present(rig,p)
	return rig and p and p.connected and not p.rejoining and not p.death and not p.hide and rig.root and rig.root.Parent
end

local function crew(self,dt)
	local ctx=self.ctx
	local rigs=ctx.workwear and ctx.workwear.rigs
	local me=ctx.me and ctx.me.slot
	local rows=ctx.state.crew
	local left=if self.phone then 2 else 4
	for n=0,4 do
		-- Mine is the one that must not be missing.
		local slot=if n==0 then me else n
		if not slot or n==me then continue end
		local rig,p=rigs and rigs[slot],rows[tostring(slot)]
		local suit=self.suits[slot]
		local there=left>0 and present(rig,p) and shown(rig.root.CFrame.Position)
		if not there then
			if suit then suit:hide() end
			if self.torches[slot] then self.torches[slot].light.Enabled=false end
			continue
		end
		if not suit then suit=self.twin:crew(slot) self.suits[slot]=suit end
		local drawn=if slot==me and not (rig.suit and rig.suit.model.Parent) then suit:own(ctx,rig,p,self.batch,dt) else suit:step(rig,self.batch)
		if drawn then left-=1 end
		-- My own torch shines through. A friend's needs a small one of its own, with no shadow.
		if slot~=me then
			local at=ctx.workLamp and ctx.workLamp[slot]
			local on=drawn and p.lamp==true and at~=nil
			local torch=self.torches[slot]
			if on and not torch then
				local part=holder("Torch in the glass",self.lights)
				torch={part=part,light=thing("SpotLight",{Name="Lamp",Face=Enum.NormalId.Front,Color=RGB(255,241,208),Range=22,Angle=52,Brightness=1.1,Shadows=false,Enabled=false},part)}
				self.torches[slot]=torch
			end
			if torch then
				if torch.light.Enabled~=on then torch.light.Enabled=on end
				if on then torch.part.CFrame=self.twin:frame(at) end
			end
		end
	end
end

-- Somebody of the day shift --------------------------------------------------------------------------
-- In the glass a man in a suit with no mark on the back stands at a basin, head down, hands
-- in the water. In the room there is nobody. Look away, and it is only so in the room.
local MARKS={["Patch seam"]=true,["Ivory square"]=true,Circle=true,Triangle=true,Bar=true,Cross=true,["Lamp lens"]=true,Lamp=true,Battery=true}
local function bone(a,b,side)
	local up=(a-b).Unit
	local back=side:Cross(up).Unit
	return CFrame.fromMatrix(a,up:Cross(back),up,back)
end
function View.washing(z)
	local root=CFrame.lookAt(V(51.75,15.5,z),V(60,15.5,z))
	local right=root.RightVector
	local hips=root*C(0,-.72,.1)*CFrame.Angles(-.10,0,0)
	local chest=C(hips.Position)*root.Rotation*CFrame.Angles(-.42,0,0)
	local head=C(chest*V(0,2.196,0))*root.Rotation*CFrame.Angles(-1.02,0,0)
	local out={head={frame=head},chest={frame=chest},hips={frame=hips}}
	for side=-1,1,2 do
		local shoulder=chest*V(side*.839,1.4,0)
		local hand=V(53.42,15.48,z)+right*(side*.27)
		local d=hand-shoulder
		local elbow=shoulder+d*.5+(right*(side*.42)-UP*.40)*max(.2,1-d.Magnitude/2.1)
		local hip,foot=hips*V(side*.357,0,0),root*V(side*.42,-2.6,.12)
		local knee=hip:Lerp(foot,.5)+root.LookVector*.1
		out[side]={
			upper={frame=bone(shoulder,elbow,right)},fore={frame=bone(elbow,hand,right)},
			hand={frame=CFrame.lookAt(hand,hand+V(.5,-1,0),root.LookVector),closed=false},
			thigh={frame=bone(hip,knee,right)},shin={frame=bone(knee,foot,right)},boot={frame=C(foot)*root.Rotation},
		}
	end
	return out
end
local function notice(self,n,eye,look,dt)
	local i=n.more
	if not i or self.missed==self.epoch then return end
	local to=V(GLASS*2-51.75,17,Place.Panes[i].at.Z)-eye
	local angle=math.deg(math.acos(clamp(to.Unit:Dot(look),-1,1)))
	if self.copying and Place.inside(eye) and angle<34 then self.met,self.away=true,0
	elseif self.met and (angle>62 or not Place.inside(eye)) then
		self.away+=dt
		if self.away>=PALE then self.missed=self.epoch end
	end
end
local function visitor(self,n)
	local i=n.more
	if not i or self.missed==self.epoch then
		if self.stranger then self.stranger:hide() end
		return
	end
	if not self.stranger then
		self.stranger=self.twin:crew(5)
		local wear=need("WorkwearPatterns")
		local pattern,shelf=wear.available(game:GetService("ReplicatedStorage"))
		self.nobody={scale=1,pattern=pattern,shelf=shelf}
	end
	self.stranger:pose(self.nobody,View.washing(Place.Panes[i].at.Z),self.batch)
	if not self.unmarked then
		self.unmarked=true
		for _,p in self.stranger.suit.parts do if MARKS[p.Name] then p.Transparency=1 end end
	end
end

-- The palm. On the inside of the glass, where no rag gets to it -----------------------------------------
local function palm(self,n)
	local i=n.palm and n.hollis
	local p=i and self.panes[i]
	if not p then
		if self.hand then self.hand:Destroy() self.hand=nil end
		return
	end
	if self.hand and self.hand.Parent and self.hand.Adornee==p.part and self.printed==(self.made~=nil) then return end
	if self.hand then self.hand:Destroy() end
	self.printed=self.made~=nil
	local ui=canvas("Palm",p.part,1)
	ui.ZOffset=-1
	if self.made then
		thing("ImageLabel",{Name="Hand",BackgroundTransparency=1,ImageContent=self.made.palm,ImageColor3=self.look.steam.color,Size=UDim2.fromOffset(WIDE,HIGH)},ui)
	else
		-- A heel, five fingers a third too long, and what has run down from them.
		for _,row in {{162,214,40,44,0,20},{128,150,13,86,-16,7},{152,136,14,98,-5,7},{176,140,14,94,6,7},{197,156,12,78,17,6},{118,208,15,60,-52,7},{150,300,4,120,0,2},{172,290,5,140,0,2},{190,262,3,86,0,2}} do
			local f=thing("Frame",{Name="Wet",AnchorPoint=V2(.5,.5),BorderSizePixel=0,BackgroundColor3=self.look.steam.color,BackgroundTransparency=.3,Rotation=row[5],
				Position=UDim2.fromOffset(row[1],row[2]),Size=UDim2.fromOffset(row[3],row[4])},ui)
			thing("UICorner",{CornerRadius=UDim.new(0,row[6])},f)
		end
	end
	ui.Parent=self.sheets
	self.hand=ui
end

-- What is heard -------------------------------------------------------------------------------------------
local function foley(self,key,at,amount,pitch,delay)
	local dread=self.ctx.dread
	if dread and dread.foley then pcall(dread.foley,dread,key,at,amount,pitch,delay) end
end
local function between(self,a,b) return a+(b-a)*self.random:NextNumber() end
local function mixer(self) return self.ctx.audio and self.ctx.audio.mix end
local function squeak(self,p,row,dt)
	p.wait=(p.wait or 0)-dt
	if p.wait>0 then return end
	local hurry=(row.hurry or 0)>.5
	p.wait=if hurry then .14 else between(self,.35,.6)
	foley(self,"Squeak"..self.random:NextInteger(1,3),p.part.CFrame.Position-V(.1,0,0),if hurry then .30 else .10,if hurry then between(self,1,1.2) else between(self,.6,.75))
end
local function basin(self,row,dt)
	self.stir=(self.stir or 0)-dt
	if self.stir>0 then return end
	local hurry=(row.hurry or 0)>.5
	self.stir=if hurry then .5 else 1.5
	local mix=mixer(self)
	if mix and mix.record then mix:record("b_rummage",row.point,if hurry then 40 else 17,if hurry then .5 else .24,if hurry then 1.15 else .9,2,0,if hurry then .8 else 1.6) end
	if hurry then foley(self,"SlapWet",row.point,.42,1.25) end
end
local function room(self,dt)
	self.drip-=dt
	if self.drip<=0 then
		self.drip=between(self,5,9)
		foley(self,"Drip1",self.look.tap.at,.5,between(self,.92,1.06))
	end
	local mix=mixer(self)
	if mix and mix.loop then mix:loop("wash pipe","Steam",V(GLASS-.6,Place.Floor+8.7,Place.Middle+4.6),16,.045,.7) end
end
local function hush(self)
	local cut=self.cut
	self.cut,self.due,self.cutAt=nil,nil,nil
	if cut then pcall(cut) end
end
local function count(self,now)
	if self.due and now>=self.due then
		self.due=nil
		local world=self.ctx.world:FindFirstChild("Crawler")
		local root=world and world:FindFirstChild("Root")
		local voice=self.ctx.voice
		if root and voice and voice.roomCall then
			local fine,cut=pcall(voice.roomCall,voice,"WashCount",{"tape_marsh5"},root)
			if fine and cut then
				self.cut=cut
				local after=CUT[self.many]
				self.cutAt=if after then now+after else nil
			end
		end
	end
	if self.cutAt and now>=self.cutAt then hush(self) end
end

-- The passage's own dado goes along the wall as if there were no door. The sculpture of the
-- doorway sees to that. Without it, it is cut here.
local function strips(self,dt)
	self.nextStrip-=dt
	if self.nextStrip>0 then return end
	self.nextStrip=1
	local skins=workspace:FindFirstChild("Skins_GammaB")
	local fitted=false
	for _,item in skins and skins:GetChildren() or {} do if skin(item.Name)=="WashDoorway" then fitted=true end end
	if skins then
		if fitted or self.trim then for _,p in self.trim or {} do p:Destroy() end self.trim=nil end
		return
	end
	if self.trim then return end
	local lane=self.ctx.world.Scenery:FindFirstChild("GammaB")
	if not lane then return end
	self.trim={}
	local a,b=Place.Door.at.Z-Place.Door.wide*.5-.32,Place.Door.at.Z+Place.Door.wide*.5+.32
	for _,p in lane:GetChildren() do
		if not (p.Name=="Dado" or p.Name=="Boot" or p.Name=="Tape" or p.Name=="Bullnose") or p.LocalTransparencyModifier>=1 then continue end
		local c,h=p.CFrame.Position,p.Size.Z*.5
		if abs(c.X-42.77)>.1 or c.Z-h>a or c.Z+h<b then continue end
		for _,cut in {{c.Z-h,a},{b,c.Z+h}} do
			local n=p:Clone()
			n.Size=V(p.Size.X,p.Size.Y,cut[2]-cut[1])
			n.CFrame=C(c.X,c.Y,(cut[1]+cut[2])*.5)
			n.LocalTransparencyModifier=0
			n.Parent=self.lights
			table.insert(self.trim,n)
		end
		p.LocalTransparencyModifier=1
	end
end

-- The steel ---------------------------------------------------------------------------------------------------
local PLATE=V(66.4,9.475,-119.05)
local function steel(self,dt,eye)
	local ctx=self.ctx
	local near=eye.Z>PLATE.Z+.1 and (eye-PLATE).Magnitude<24 and eye.Y>5 and eye.Y<17
	self.steel:show(near)
	if near~=self.plated then
		self.plated=near
		if self.plate then self.plate:Destroy() self.plate=nil end
	end
	if not near then return end
	self.nextPlate-=dt
	if self.nextPlate<=0 then
		self.nextPlate=1
		local fitted=false
		local skins=workspace:FindFirstChild("Skins_L03")
		for _,item in skins and skins:GetChildren() or {} do if skin(item.Name)=="WheelPlate" then fitted=true end end
		if fitted and self.plate then self.plate:Destroy() self.plate=nil
		elseif not fitted and not self.plate then
			self.plate=thing("Part",{Name="Splash plate",Size=V(4.1,3.75,.05),CFrame=C(PLATE-V(0,0,.03)),Color=RGB(96,91,80),Material=Enum.Material.Metal,Reflectance=.04,
				Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,CastShadow=false},workspace)
		end
	end
	local bodies=self.bodies
	table.clear(bodies)
	local rigs=ctx.workwear and ctx.workwear.rigs
	local me=ctx.me and ctx.me.slot
	for slot=1,4 do
		local rig,p=rigs and rigs[slot],ctx.state.crew[tostring(slot)]
		if not present(rig,p) then continue end
		if rig.root.CFrame.Position.Z<PLATE.Z or (rig.root.CFrame.Position-PLATE).Magnitude>26 then continue end
		if slot==me and not (rig.suit and rig.suit.model.Parent) then
			self.mine=self.mine or self.shine:crew(slot)
			rig=self.mine:stand(ctx,rig,p,dt)
		end
		local joints=rig and Twin.joints(rig,"Crew",self.joints[slot])
		if joints then self.joints[slot]=joints joints.marsh=false table.insert(bodies,joints) end
	end
	local first=ctx.hunterView and ctx.hunterView.first
	if first and first.shown and first.head and (first.head.Position-PLATE).Magnitude<30 then
		local joints=Twin.joints(first.rig,"Marsh",self.joints[5])
		-- Give his head and shoulders their strokes before the four suits spend the budget.
		if joints then self.joints[5]=joints joints.marsh=true table.insert(bodies,1,joints) end
	end
	self.steel:step(eye,bodies)
end

function View.new(ctx)
	local look=table.clone(PLAIN)
	for key,value in optional("WashLook") or {} do look[key]=value end
	local self=setmetatable({ctx=ctx,look=look,twin=Twin.new(GLASS),phone=ctx.mode~=nil and ctx.mode()=="Touch",panes={},suits={},torches={},
		batch={parts={},frames={}},bodies={},joints={},random=Random.new(),drip=3,nextLook=0,nextStrip=0,nextPlate=0,pieces=0,away=0,epoch=-1},View)
	self.lights=thing("Folder",{Name="BlackoutWash"},workspace)
	self.sheets=thing("Folder",{Name="Glass"},self.lights)
	-- Nothing without a parent costs anything.
	self.static=Instance.new("Folder")
	self.static.Name="Behind the glass"
	self.lamps=lamps(self)
	local face=CFrame.lookAt(PLATE,PLATE+Vector3.zAxis)
	self.shine=Twin.new(CFrame.fromMatrix(PLATE,Vector3.zAxis,UP,-Vector3.xAxis))
	self.steel=Steel.new(face,V2(4.1,3.75),look.steel)
	ctx.steelShade=self.steel
	-- The client half of it: from in here one looks out into the passage.
	ctx.lane=Place.lane
	return self
end

-- Glass with a room behind it, or dull metal.
local function glaze(self,want)
	for _,p in self.panes do
		if p.clear~=want and p.part.Parent then
			p.clear=want
			p.part.Transparency,p.part.CastShadow=want,false
		end
	end
end

local function clear(self)
	rim(self,nil)
	burn(self,false,false)
	glaze(self,0)
	if self.static.Parent then self.static.Parent=nil end
	for _,suit in self.suits do suit:hide() end
	for _,torch in self.torches do if torch.light.Enabled then torch.light.Enabled=false end end
	if self.marsh then self.marsh:hide() end
	if self.stranger then self.stranger:hide() end
	self.copying=false
end

-- How far the rag is. My own hand and every friend's are on HaulView's rows, frame by frame.
local function progress(self,i,done)
	if string.sub(done,i,i)=="1" then return 1,nil end
	local hands=self.ctx.haulView
	local row=hands and hands.ids and hands.ids["Wipe"..i]
	if row then return clamp(row.at or 0,0,.999),row end
	local handle=self.ctx.world.Handles:FindFirstChild("Wipe"..i)
	return clamp(handle and handle:GetAttribute("At") or 0,0,.999),nil
end

local function mirror(self,dt)
	local ctx=self.ctx
	ctx.readingMirror=false
	local s=ctx.state
	local night=s and s.night
	local n=night and night.wash
	local camera=workspace.CurrentCamera
	if not camera or not s or s.phase~="Active" or ctx.climb and ctx.climb.on then
		clear(self)
		self.steel:show(false)
		if self.plate then self.plate:Destroy() self.plate=nil end
		self.plated,self.nextPlate=false,0
		return
	end
	local eye,look=camera.CFrame.Position,camera.CFrame.LookVector
	steel(self,dt,eye)
	if s.epoch~=self.epoch then self.epoch,self.met,self.away=s.epoch,nil,0 hush(self) end
	local scenery=ctx.world:FindFirstChild("Scenery")
	local model=scenery and scenery:FindFirstChild("WashRoom")
	-- From one end of the passage to the other its lamp can be seen on the floor.
	local far=model~=nil and eye.Y>5 and eye.Y<27 and abs(eye.X-Place.Door.lane.X)<22 and eye.Z> -90 and eye.Z<34
	if not n or not far then clear(self) count(self,ctx.now()) return end
	if not self.copying then burn(self,true,false) end
	strips(self,dt)
	local close=(eye-Place.Door.at).Magnitude<AFAR
	if not close then clear(self) burn(self,true,false) count(self,ctx.now()) return end
	paint(self)
	local names=string.split(n.names or "",",")
	local begun,open=false,0
	for i=1,4 do
		local part=model:FindFirstChild("Pane"..i)
		if not part then continue end
		local p=self.panes[i]
		if not p or p.part~=part then
			if p then p.ui:Destroy() p.ink:Destroy() end
			p=pane(self,i,part)
			self.panes[i]=p
		end
		hang(self,p)
		local at,row=progress(self,i,n.done or "0000")
		if at>0 then begun=true end
		open+=at
		wipe(p,at)
		write(p,names[i] or "",i==n.first)
		if row and at>p.at+1e-4 and row.hurry then squeak(self,p,row,dt) end
		p.at=at
	end
	local key=ctx.haulView and ctx.haulView.ids and ctx.haulView.ids.WashKey
	if key then
		if (key.at or 0)>(self.keyAt or 0)+1e-4 then basin(self,key,dt) end
		self.keyAt=key.at or 0
	else self.keyAt=0 end
	palm(self,n)
	notice(self,n,eye,look,dt)
	-- Whether there is a room behind it for this eye, just now.
	local see,inside=View.sight(eye,n.door)
	-- The writing stays on the real pane even with reflections switched off.
	ctx.readingMirror=begun and see and look.X>0
	if inside then room(self,dt) end
	count(self,ctx.now())
	local plain=ctx.shared and ctx.shared:GetAttribute("Plain_Mirror")==true
	local copy=begun and see and not plain
	if copy then furnish(self,dt) end
	copy=copy and self.pieces>0
	self.copying=copy
	burn(self,true,copy,clamp(open*2,.12,1))
	if (self.static.Parent~=nil)~=copy then self.static.Parent=if copy then workspace else nil end
	glaze(self,if copy then self.look.pane.clear else 0)
	-- A second body, made ready while there is nothing to be seen.
	if n.door and night.act==3 and not self.marsh and not plain then self.marsh=self.twin:marsh() end
	local batch=self.batch
	table.clear(batch.parts)
	table.clear(batch.frames)
	local reflected
	if copy and look.X>-.7 then
		-- Lurk also covers the rise and the walk back out.
		reflected=him(self,night.act==3 and n.phase=="Count")
		crew(self,dt)
		visitor(self,n)
		if #batch.parts>0 then workspace:BulkMoveTo(batch.parts,batch.frames,Enum.BulkMoveMode.FireCFrameChanged) end
	elseif not copy then
		if self.marsh then self.marsh:hide() end
		for _,suit in self.suits do suit:hide() end
		for _,torch in self.torches do if torch.light.Enabled then torch.light.Enabled=false end end
		if self.stranger then self.stranger:hide() end
	end
	rim(self,reflected)
end

function View:step(dt)
	debug.profilebegin("Mirror")
	local fine,why=pcall(mirror,self,dt)
	debug.profileend()
	if not fine then error(why,0) end
end

function View:cue(kind,pos,detail)
	local ctx=self.ctx
	if kind=="WashCome" then
		local camera=workspace.CurrentCamera
		if camera and (camera.CFrame.Position-Place.Door.at).Magnitude<40 and ctx.dread and ctx.dread.hush then ctx.dread:hush(4.5) end
	elseif kind=="WashSeen" then
		self.many=clamp(tonumber(detail) or 1,1,4)
		self.due=ctx.now()+WORD
		if ctx.voice and ctx.voice.prepare then pcall(ctx.voice.prepare,ctx.voice,{"tape_marsh5"}) end
	elseif kind=="WashEar" or kind=="WashLeave" then hush(self)
	elseif kind=="KeyFound" and pos then
		foley(self,"Drip2",pos,.7,.9)
		foley(self,"Drip2",pos,.4,1.1,.34)
		local mix=mixer(self)
		if mix and mix.shot then mix:shot("Click",pos,14,.3,1.5,2) end
	elseif kind=="WashRattle" and pos then
		local mix=mixer(self)
		if mix and mix.record then mix:record("b_chain_tremble",pos,25,.34,1,2,0,.8) end
	elseif kind=="PumpFree" and pos then
		local mix=mixer(self)
		if mix and mix.record then mix:record("b_chain_tremble",pos,30,.5,.92,2,0,1.6) end
		if mix and mix.shot then mix:shot("Latch",pos,30,.7,.9,2) end
	end
end

function View:destroy()
	self.ctx.readingMirror=nil
	if self.closed then return end
	self.closed=true
	hush(self)
	clear(self)
	for _,suit in self.suits do suit:destroy() end
	if self.stranger then self.stranger:destroy() end
	if self.mine then self.mine:destroy() end
	if self.marsh then self.marsh:destroy() end
	if self.plate then self.plate:Destroy() end
	releaseImages(self)
	self.static:Destroy()
	self.lights:Destroy()
	self.steel:destroy()
	if self.ctx.steelShade==self.steel then self.ctx.steelShade=nil end
	self.ctx.lane=nil
end
return View
