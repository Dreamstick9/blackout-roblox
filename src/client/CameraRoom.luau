--!nonstrict
-- The four big tubes over the desk in Security, and the seven cameras they look through. The room
-- itself is on the big one, always: a small pale back in front of four lights, and the doorway
-- behind it. The other three show one storey of the works or the other.
--
-- What is on a tube is true. Everybody is where they are, and so is he: his joints are the ones
-- HunterView draws him with, in ctx.husk. If those have gone or have stopped following him he is in
-- no picture. Better nobody than somebody who is not there.
--
-- The server says that the bank is on, which page it has and which cameras are dark, in
-- night.eyes. The rest is here. BLACKOUT-Development/CameraRoom.md is the page.
--
--   ctx.cameras        this, for as long as there is something to say
--     :glow()          how much of the light of the room there is, 0 to 1. The room's lead asks
--     :levels()        the same for each tube, by its name in CameraEyes
--   step(dt)   cue(kind,pos,detail)   destroy()
--
-- One tube at a time is drawn, six times a second each and never two in one frame. Nothing is
-- drawn, and no gui is on, for anybody who could not see the glass anyway.
local package=script.Parent
local Storage=game:GetService("ReplicatedStorage").Blackout
local Eyes=require(Storage.CameraEyes)
local Rules=require(Storage.Contracts)
local Picture=require(package.CameraPicture)
local Bank=require(package.DreadBank)
local Room={}
Room.__index=Room
local V,C,A,RGB,V2=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB,Vector2.new
local clamp,abs=math.clamp,math.abs
local ROOM="L08"
local ORDER,TUBES=Eyes.Order,Eyes.Tubes
-- When each of them comes up after the relay, and how long that takes. AudioSpace has the sound.
local WAKE={S1=.74,S2=1.16,W=1.58,C=2.0}
local RISE,SOFT=.55,1.15
Room.Wake,Room.Rise=WAKE,RISE
-- Pictures a second, with less motion, and on a phone. There only two of them go on.
local RATE,CALM,PHONE=6,4,3
Room.Rate=RATE
-- Milliseconds of a frame for making things, long before anybody needs them.
local MAKING=.0005
-- Where it can be seen from: this far, from the room itself or one of the four walks to it.
local FAR,DOORS=Picture.Far,45
-- From the doors the bank is a small patch, and it has to be the first thing one sees. At the desk it fills the view.
-- So the glass is this much brighter from FROM+OVER studs on than it is up to FROM.
local GLARE,FROM,OVER=.44,14,20
local mouths={V(-81,0,76),V(-61.88,0,76),V(-53,0,84),V(-53,0,98)}
-- Who counts as being at the desk for the points on the housings.
local WATCH=22
-- After this long without a new pose, while he has gone somewhere, it is not him any more.
local OLD,SLIPPED=.5,.25
-- How much bigger he is than he was carved. The marker says so while he is here.
local TALL=1.22
local MIDDLE=V()
for _,name in ORDER do MIDDLE+=TUBES[name].frame.Position/#ORDER end

-- Plain things --------------------------------------------------------------------------------
-- For as long as there is no sculpture of the same name in the same place.
local steel,dark,glass,brass,black=RGB(52,58,53),RGB(24,27,25),RGB(9,13,11),RGB(150,116,58),RGB(20,18,17)
local function piece(parent,name,size,cf,color,material,shape)
	local p=Instance.new(if shape=="Wedge" then "WedgePart" else "Part")
	p.Name=name
	p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
	p.Size,p.CFrame,p.Color,p.Material=size,cf,color,material or Enum.Material.Metal
	if shape and shape~="Wedge" then p.Shape=Enum.PartType[shape] end
	p.Parent=parent
	return p
end
-- What stands behind each housing: the way to the wall or the roof, and how far that is from the lens.
local mounts={L04={V(-1,0,0),1.2},L06={V(0,0,-1),1.3},L02={V(-1,0,0),2.2},L07={V(0,0,-1),1.35},L09={V(0,0,1),1.25},
	L08={V(0,1,0),1.1},L05={V(0,1,0),.9}}
-- The one that shows Security hangs in the walk, and belongs to it.
local places={L08="L04_L08"}
local function eye(id) return CFrame.lookAt(Eyes.List[id].at,Eyes.List[id].to) end
Room.Eye=eye
-- How far out over the desk its slope begins and ends, and the hinge of the switch on it. The
-- server's CameraShell turns the same blade.
local SLOPE=math.atan2(1.2,2.4)
local BOARD=Eyes.Switch*C(0,-.42,0)*A(-SLOPE,0,0)
Room.Board=BOARD

local function standins(self)
	local rows={}
	local function add(place,name,make,tube)
		local folder=Instance.new("Folder")
		folder.Name=name
		make(folder)
		table.insert(rows,{place=place,name=name,folder=folder,tube=tube})
	end
	local function case(name)
		return function(folder)
			local t,k=TUBES[name],Eyes.Case
			local size=V(t.wide+k.wide,t.high+k.high,k.deep)
			-- Open in front of the glass, so that the picture lies in it and not on it.
			piece(folder,"Case",size-V(0,0,.12),t.frame*C(0,-k.low,k.deep/2+.06),steel)
			for _,s in {-1,1} do
				piece(folder,"Cheek",V(k.wide/2,size.Y,.12),t.frame*C(s*(t.wide/2+k.wide/4),-k.low,.06),steel)
			end
			local over,under=size.Y/2-k.low-t.high/2,size.Y/2+k.low-t.high/2
			piece(folder,"Brow",V(t.wide,over,.12),t.frame*C(0,t.high/2+over/2,.06),steel)
			piece(folder,"Lip",V(t.wide,under,.12),t.frame*C(0,-t.high/2-under/2,.06),steel)
			piece(folder,"Glass",V(t.wide,t.high,.02),t.frame*C(0,0,.012),glass,Enum.Material.Glass)
		end
	end
	add(ROOM,"CamTubeBig",case("C"))
	for _,name in {"S1","S2","W"} do add(ROOM,"CamTube",case(name),name) end
	add(ROOM,"CamDesk",function(folder)
		local s=Eyes.DeskSize
		piece(folder,"Desk",s,Eyes.Desk*C(0,s.Y/2,0),dark)
		piece(folder,"Console",V(s.X,1.2,s.Z),Eyes.Desk*C(0,s.Y+.6,0),steel,nil,"Wedge")
	end)
	add(ROOM,"CamLoom",function(folder)
		-- From over the door to the canteen, under the ceiling, and down behind the glass.
		local last=V(-53.4,11,84)
		for _,to in {V(-53.4,12.9,84),V(-53.4,12.9,111.4),V(-88,12.9,111.4),V(-88,9.2,111.4)} do
			local way=to-last
			piece(folder,"Loom",V(.26,.26,way.Magnitude+.26),CFrame.lookAt(last+way/2,to,if abs(way.Unit.Y)>.9 then V(1,0,0) else V(0,1,0)),black,Enum.Material.Fabric)
			last=to
		end
	end)
	self.points={}
	for id in Eyes.List do
		local place,at=places[id] or id,eye(id)
		add(place,"CamEye",function(folder)
			piece(folder,"Body",V(.56,.5,.96),at*C(0,0,.6),steel)
			piece(folder,"Hood",V(.62,.05,1.1),at*C(0,.29,.55),dark)
			piece(folder,"Lens",V(.1,.3,.3),at*C(0,0,.07)*A(0,math.pi/2,0),black,Enum.Material.Glass,"Cylinder")
		end)
		local way,far=mounts[id][1],mounts[id][2]
		add(place,if way.Y>.5 then "CamDrop" else "CamArm",function(folder)
			local from=(at*C(0,0,.6)).Position
			local long=math.max(.2,far-(from-at.Position):Dot(way))
			piece(folder,"Arm",V(.16,.16,long),CFrame.lookAt(from+way*long/2,from+way*long,if abs(way.Y)>.9 then V(1,0,0) else V(0,1,0)),dark)
		end)
		-- This one is not in any sculpture, because it is on or it is not.
		local point=piece(self.folder,"Point",V(.08,.08,.08),at*C(.21,-.19,-.03),RGB(255,38,26),Enum.Material.Neon,"Ball")
		point.Transparency=1
		self.points[id]=point
	end
	self.stands=rows
end
-- ModelSkins installs three copies of the same template independently.
-- Match each one by the glass pivot so a late copy never leaves a floating picture.
local function dress(self)
	local bank=workspace:FindFirstChild("Skins_"..ROOM)
	local fitted={}
	if bank and bank:FindFirstChild("CamTube") then
		for _,model in bank:GetChildren() do
			if model.Name~="CamTube" or not model:IsA("Model") then continue end
			local at=model:GetPivot().Position
			for name,tube in TUBES do
				if (tube.frame.Position-at).Magnitude<.1 then fitted[name]=true end
			end
		end
	end
	for _,row in self.stands do
		local skins=workspace:FindFirstChild("Skins_"..row.place)
		local covered=if row.tube then fitted[row.tube] else skins and skins:FindFirstChild(row.name)
		local to=if covered then nil else self.folder
		if row.folder.Parent~=to then row.folder.Parent=to end
	end
end

-- Two jaws on a sloping plate, and a blade with a grip across the end of it. What moves it is the
-- hand, in HaulView: this only stands where that has put it.
local function switch(self)
	local folder=Instance.new("Folder")
	folder.Name="Knife switch"
	piece(folder,"Plate",V(.46,.07,1.12),BOARD*C(0,-.02,0),RGB(196,190,172),Enum.Material.SmoothPlastic)
	for _,s in {-1,1} do piece(folder,"Jaw",V(.13,.2,.07),BOARD*C(0,.1,s*.42),brass) end
	piece(folder,"Hinge",V(.22,.16,.1),BOARD*C(0,.08,0),brass)
	self.blade=piece(folder,"Blade",V(.05,.5,.1),BOARD,brass)
	self.handle=piece(folder,"Grip",V(.4,.15,.15),BOARD,RGB(70,24,18),Enum.Material.SmoothPlastic,"Cylinder")
	folder.Parent=self.folder
end
local function throw(self)
	local model=self.mover
	if not model or not model.Parent then
		local scenery=self.ctx.world:FindFirstChild("Scenery")
		local set=scenery and scenery:FindFirstChild("Cameras")
		model=set and set:FindFirstChild("CamSwitch")
		self.mover=model
	end
	local core=model and model.PrimaryPart
	local at=if core then core.CFrame else BOARD*C(0,.1,0)*A(-math.rad(58),0,0)
	if at==self.thrown then return end
	self.thrown=at
	self.blade.CFrame=at*C(0,.25,0)
	self.handle.CFrame=at*C(0,.46,0)
end

-- Two names under each glass, engraved, and a grain of light beside the one that is on.
local function names(self,gui)
	self.pilots={}
	for _,name in ORDER do
		local t=TUBES[name]
		local plate=piece(self.folder,"Names",V(2.3,.2,.02),t.frame*C(0,-t.high/2-.25,-.012),dark)
		local ui=Instance.new("SurfaceGui")
		ui.Name,ui.Face="Names",Enum.NormalId.Front
		ui.SizingMode,ui.PixelsPerStud=Enum.SurfaceGuiSizingMode.PixelsPerStud,100
		ui.LightInfluence,ui.MaxDistance,ui.ResetOnSpawn=1,16,false
		ui.Adornee,ui.Parent=plate,gui
		table.insert(self.guis,ui)
		local own=name=="C"
		for i,page in if own then {"Lower"} else {"Lower","Upper"} do
			local id=if own then Eyes.Own else Eyes.Pages[page][name]
			local label=Instance.new("TextLabel")
			label.Name=id
			label.BackgroundTransparency=1
			label.Position,label.Size=UDim2.fromScale(if own then .25 else (i-1)*.5+.06,0),UDim2.fromScale(.44,1)
			label.Font,label.TextSize=Enum.Font.RobotoCondensed,13
			label.TextColor3,label.Text=RGB(168,170,158),string.upper(Rules.Rooms[id])
			label.Parent=ui
			local x=if own then -.62 else (i-1)*1.15-1.06
			local pilot=piece(self.folder,"Pilot",V(.05,.05,.05),t.frame*C(-x,-t.high/2-.25,-.03),RGB(126,255,170),Enum.Material.Neon,"Ball")
			pilot.Transparency=1
			table.insert(self.pilots,{part=pilot,page=if own then nil else page,id=id})
		end
	end
end

-- Sound ------------------------------------------------------------------------------------------
-- A rack of its own, like that of WorksSound. He never hears any of this.
local function pin(parent,name,curve)
	local p=piece(parent,name,V(.1,.1,.1),C(MIDDLE),black)
	p.Transparency=1
	local mouth=Instance.new("AudioEmitter")
	mouth.AudioInteractionGroup="Blackout.S01"
	mouth.DistanceAttenuationMode=Enum.DistanceAttenuationMode.Custom
	mouth:SetDistanceAttenuation(curve)
	mouth.Parent=p
	return {part=p,input=mouth,gain=1}
end
local function sound(self)
	self.hum=pin(self.folder,"Bank outlet",{[0]=1,[5]=.9,[14]=.45,[26]=0})
	self.click=pin(self.folder,"Switch outlet",{[0]=1,[6]=.9,[22]=.36,[44]=0})
	self.click.part.CFrame=Eyes.Switch
	self.there=pin(self.folder,"Camera outlet",{[0]=1,[8]=.9,[24]=.4,[40]=0})
	self.rack=Bank.Rack.new(self.hum.part,{PumpRun=1,Motor1=1,Clang=1,Tock=1,Static=2,Crack=1,Nails=1})
	if self.rack.reel and package.SoundReel then self.rack:reel(require(package.SoundReel),{tube_out=2}) end
end
local BED={{"PumpRun",.05,1.9},{"Motor1",.06,.8}}
local function speaking(ctx)
	local voice=ctx.voice
	return voice~=nil and (voice.speaking~=nil and voice.speaking~=false or voice.now~=nil)
end
local function hums(self,dt,live,at)
	local ctx=self.ctx
	local lit=0
	if live then for _,name in ORDER do lit+=self.shown[name] or 0 end end
	local rack=self.rack
	local fx=ctx.settings.effects or 1
	self.hum.gain,self.click.gain,self.there.gain=fx,fx,fx
	if lit>0 and at and (at-MIDDLE).Magnitude<30 then
		-- It must not cover his steps, nor what they are told.
		local near=self.himAt and (self.himAt-at).Magnitude<40
		local quiet=if ctx.soundWarning then 0 elseif near or speaking(ctx) then .3 else 1
		self.quiet=quiet
		for _,row in BED do rack:bed(row[1],self.hum,row[2]*lit*quiet,row[3],3) end
	end
	rack:step(dt)
end

-- Making ------------------------------------------------------------------------------------------------
function Room.new(ctx)
	local folder=Instance.new("Folder")
	folder.Name="Cameras"
	local self=setmetatable({ctx=ctx,folder=folder,guis={},shown={},tubes={},clock=0,due={},made=0,last=-1,dressAt=0,
		voice=require(package.DeskVoice).new(ctx)},Room)
	standins(self)
	switch(self)
	names(self,ctx.player:FindFirstChildOfClass("PlayerGui") or ctx.player:WaitForChild("PlayerGui",10))
	sound(self)
	throw(self)
	dress(self)
	folder.Parent=workspace
	ctx.cameras=self
	-- The small one beside the dial. Without it the four go on as they are.
	local ok,watch=pcall(function() return require(package.CameraWatch).new(ctx,folder) end)
	if ok then self.watch=watch else warn("[BLACKOUT] CameraWatch / "..tostring(watch)) end
	return self
end

-- One thing at a time, for as long as there is room in the frame. A tube is made whole before the next one.
local function make(self)
	if self.ready then return end
	local deadline=os.clock()+MAKING
	-- The big one first. It is on whatever else is.
	for _,name in {"C","S1","S2","W"} do
		local pic=self.tubes[name]
		if not pic then
			local t=TUBES[name]
			local plane=piece(self.folder,"Tube "..name,V(t.wide,t.high,.01),t.frame*C(0,0,-.015),glass)
			plane.Transparency=1
			pic=Picture.new(self.ctx.player,plane,t.wide,if name=="C" then {Eyes.Own} else {Eyes.Pages.Lower[name],Eyes.Pages.Upper[name]})
			self.tubes[name],self.due[name]=pic,0
			return
		end
		if pic.ready then continue end
		if not pic:build(deadline) then return end
		if name=="C" then
			-- The bank stands in its own picture, and what is on it is as bright there as here.
			self.mirror={}
			for _,other in ORDER do
				local t,k=TUBES[other],Eyes.Case
				pic:add(Eyes.Own,0,V(t.wide+k.wide,t.high+k.high,k.deep),26,t.frame*C(0,-k.low,k.deep/2+.04),"Case")
				self.mirror[other]={part=pic:add(Eyes.Own,0,V(t.wide,t.high,.03),0,t.frame*C(0,0,-.02),"Glass"),grey=0}
			end
			pic:add(Eyes.Own,0,Eyes.DeskSize,52,Eyes.Desk*C(0,Eyes.DeskSize.Y/2,0),"Desk")
		end
	end
	self.ready=true
end

-- What is so ------------------------------------------------------------------------------------------
-- How much of a tube there should be. Nothing is random in here, so everybody has the same.
local function target(name,i,eyes,night,now,dead)
	if not eyes.on or dead then return 0 end
	if now-(eyes.at or -60)<WAKE[name] then return 0 end
	if name=="C" then return 1 end
	-- The lamps falter, and the outer three go with them. In the dark they are gone.
	local dial=night.dial
	if dial then
		if dial.dark then return 0 end
		if dial.sag and now-dial.sag>=(i-1)*.91 then return 0 end
	end
	local row=night.rooms and night.rooms.L08
	if row and row.kind=="LastTube" and row.at and row.seconds then
		local age=now-row.at
		if age>=(i-1)*.65 and row.seconds-age-(3-i)*.32>RISE then return 0 end
	end
	return 1
end
local function rise(self,dt,eyes,night,now)
	local pace=dt/(if self.ctx.settings.reduced then SOFT else RISE)
	for i,name in ORDER do
		local id=if name=="C" then Eyes.Own else Eyes.Pages[eyes.page][name]
		local want=target(name,i,eyes,night,now,eyes.out[id]==true)
		local was=self.shown[name]
		-- It is as bright as it was until it has fallen in.
		if was and self.tubes[name] and self.tubes[name].dying then want=was end
		-- Whoever has only just come finds them as they are.
		if not was then was=if now-(eyes.at or -60)>WAKE.C+RISE then want else 0 end
		self.shown[name]=was+clamp(want-was,-pace,pace)
	end
end
function Room:levels() return self.shown end
function Room:glow()
	if not self.live then return 0 end
	local sum=0
	for _,name in ORDER do sum+=self.shown[name] or 0 end
	if sum<=0 then return 0 end
	-- Slow, and only just there. It is four old sets.
	local rest=if self.ctx.settings.reduced then 0 else .04*(.5+.5*math.noise(self.clock*.9,3.7))
	return sum/#ORDER*(1-rest)
end

-- Who is where ------------------------------------------------------------------------------------------
local function him(self)
	local ctx=self.ctx
	local husk=ctx.husk
	local crawler=ctx.world:FindFirstChild("Crawler")
	local root=crawler and crawler:FindFirstChild("Root")
	if not husk or not husk.Head or not husk.Hips or not root then
		self.head=nil
		return nil
	end
	local at=root.CFrame.Position
	if husk.Head~=self.head or husk.Hips~=self.hips then
		self.head,self.hips,self.freshAt,self.rootAt=husk.Head,husk.Hips,self.clock,at
		return husk,root:GetAttribute("Stature") or 1
	end
	-- He can stand as still as that. What is old is a body that has not gone where he went.
	if self.clock-self.freshAt>OLD and (at-self.rootAt).Magnitude>SLIPPED then return nil end
	return husk,root:GetAttribute("Stature") or 1
end
local function character(ctx,p)
	local player=if ctx.me and p.slot==ctx.me.slot then ctx.player else game:GetService("Players"):GetPlayerByUserId(p.userId)
	return player and player.Character
end
-- The dead are not in any picture, nor who is shut in a locker or still on the way back in.
local function crew(self,s)
	local rows={}
	for i=1,4 do
		local p=s.crew[tostring(i)]
		if not p or not p.connected or p.rejoining or p.hide or p.death or p.life=="Dead" then continue end
		local body=character(self.ctx,p)
		local root=body and body:FindFirstChild("HumanoidRootPart")
		if not root then continue end
		rows[i]={character=body,at=root.CFrame.Position,life=p.life,crouch=p.crouch==true,
			lamp=p.lamp==true and (not Rules.cellLeft or p.cell==nil or p.winding==true or Rules.cellLeft(p,self.ctx.now())>0)}
	end
	return rows
end

-- Everybody who could be in a picture, for the small set beside the dial.
function Room:bodies()
	local husk,k=him(self)
	return {husk=husk,size=k,friends=crew(self,self.ctx.state)}
end

-- What this screen could see of it. From a walk it is seen through its door.
local function inside(self,me,at)
	if me.room==ROOM then return true end
	if me.room and me.room~="" or at.Y>19 then return false end
	for _,door in mouths do if ((at-door)*V(1,0,1)).Magnitude<DOORS then return true end end
	return false
end
local function visible(name,camera,tan)
	local t=TUBES[name]
	local p=camera.CFrame:PointToObjectSpace(t.frame.Position)
	if p.Magnitude>FAR then return nil end
	-- From behind the glass there is nothing on it.
	if t.frame:PointToObjectSpace(camera.CFrame.Position).Z>0 then return nil end
	local pad,far=t.wide*.75,math.max(0,-p.Z)
	if p.Z>1.5 or abs(p.X)>far*tan.X+pad or abs(p.Y)>far*tan.Y+pad then return nil end
	return (V2(p.X,p.Y)/math.max(.5,far)).Magnitude
end

local function out(self)
	for _,pic in self.tubes do
		if not pic.on and not pic.near and not pic.drawn then continue end
		pic.drawn=false
		pic.near=false
		pic:level(0)
	end
end
-- Which of them is on at all, for this screen, and which of those gets this frame.
local function view(self,s,me,eyes,live)
	local ctx,camera=self.ctx,workspace.CurrentCamera
	if not live or not camera then out(self) return end
	local at=camera.CFrame.Position
	if (at-MIDDLE).Magnitude>FAR+4 or not inside(self,me,at) then out(self) return end
	local size=camera.ViewportSize
	local y=math.tan(math.rad(camera.FieldOfView)/2)
	local tan=V2(y*math.max(.4,if size.Y>0 then size.X/size.Y else 16/9),y)
	local phone=ctx.mode~=nil and ctx.mode()=="Touch"
	local best,late,nearest,middle
	local seen={}
	for _,name in ORDER do
		local pic=self.tubes[name]
		local off=pic and pic.id and visible(name,camera,tan)
		seen[name]=off
		if off and name~="C" and (not middle or off<middle) then nearest,middle=name,off end
	end
	local rate=if phone then PHONE elseif ctx.settings.reduced then CALM else RATE
	for _,name in ORDER do
		local pic=self.tubes[name]
		if not pic or not pic.id then continue end
		local level=self.shown[name] or 0
		if not seen[name] or (phone and name~="C" and name~=nearest) then
			pic.near,pic.drawn=false,false
			pic:level(level)
			continue
		end
		if level<=0 then pic.drawn=false end
		local works=level>0 and pic.ready and not pic.burnt and not pic.dying
		local away=(TUBES[name].frame.Position-at).Magnitude
		pic.glare=Picture.Brightness*(1+GLARE*math.floor(clamp((away-FROM)/OVER,0,1)*10+.5)/10)
		-- One that comes into sight is drawn before it is shown, or it would show what was.
		local first=works and not pic.drawn
		if works then
			local over=self.clock-self.due[name]+(if first then 10 else 0)
			if over>=0 and (not late or over>late) then best,late=name,over end
		end
		pic.near=pic.drawn==true or not works
		pic:level(level)
	end
	-- A tube that has just been given other pieces is a picture as well.
	if not best or self.changed then return end
	local pic=self.tubes[best]
	self.due[best]=math.max(self.due[best]+1/rate,self.clock+.5/rate)
	local husk,k=him(self)
	pic:draw({husk=husk,size=k,friends=crew(self,s)})
	self.count=(self.count or 0)+1
	self.drew=true
	pic.drawn,pic.near=true,true
	pic:level(self.shown[best] or 0)
end

-- What each of them shows, and what has become of the one that he looked into.
local function pages(self,eyes)
	local calm=self.ctx.settings.reduced==true
	self.changed=false
	for _,name in ORDER do
		local pic=self.tubes[name]
		if not pic then continue end
		local id=if name=="C" then Eyes.Own else Eyes.Pages[eyes.page][name]
		if eyes.out[id] then
			if pic.ready and pic.burnt~=id and not pic.dying then
				-- Whoever is looking sees it go. Whoever is not finds it gone.
				if pic.id==id and pic.near and pic.ready and (self.shown[name] or 0)>.5 then
					pic:die(self.clock)
					-- Without the new recordings it is an old relay that lets go.
					if not self.rack:play("tube_out",self.hum,.55,1) then self.rack:play("Tock",self.hum,.5,.6) end
					self.rack:play("Static",self.hum,.25,.8)
				else self:burn(pic,id) end
			end
		else
			if pic.burnt or pic.dying then pic:healthy() end
			pic:show(id,self.clock)
		end
		if name=="C" then
			pic:spot(not eyes.on)
			if eyes.on and self.on==false then pic:wake((eyes.at or 0)+WAKE.C) end
		end
		local fallen,changed=pic:roll(self.clock,calm,self.ctx.now(),self.changed)
		if changed then self.changed=true end
		if fallen then self:burn(pic,id) end
	end
	self.on=eyes.on
	local mirror,big=self.mirror,self.tubes.C
	for name,row in mirror or {} do
		local grey=math.floor((self.shown[name] or 0)*12+.5)*17
		if grey~=row.grey then
			row.grey=grey
			row.part.Color=RGB(grey,grey,grey)
			big.stale=true
		end
	end
end
function Room:burn(pic,id) pic:burn(id,Eyes.List[id].under-V(0,1.6,0),TALL) end

-- A point on each housing whose picture somebody may be looking at.
local function points(self,s,eyes,live)
	local on=false
	if live and eyes.on then
		for _,p in s.crew do
			if on or type(p)~="table" or not p.connected or p.life~="Up" or p.hide or p.rejoining then continue end
			local body=character(self.ctx,p)
			local root=body and body:FindFirstChild("HumanoidRootPart")
			on=root~=nil and (root.CFrame.Position-Eyes.Stand).Magnitude<WATCH
		end
	end
	for id,part in self.points do
		local lit=on and not eyes.out[id] and (id==Eyes.Own or table.find({Eyes.Pages[eyes.page].S1,Eyes.Pages[eyes.page].S2,Eyes.Pages[eyes.page].W},id)~=nil)
		local clear=if lit then 0 else 1
		if part.Transparency~=clear then part.Transparency=clear end
	end
	for _,row in self.pilots do
		local lit=live and eyes.on and (row.page==nil or row.page==eyes.page) and not eyes.out[row.id]
		local clear=if lit then 0 else 1
		if row.part.Transparency~=clear then row.part.Transparency=clear end
	end
end

local none={on=false,page="Lower",out={}}
function Room:step(dt)
	dt=clamp(dt,0,.25)
	self.clock+=dt
	local ctx=self.ctx
	local s,me=ctx.state,ctx.watching or ctx.me
	local night=s and s.night
	local active=s~=nil and s.phase=="Active" and night~=nil and me~=nil
	-- A night without the server's half of it has the old tubes.
	if active then ctx.cameras=if night.eyes then self else nil end
	local eyes=active and night.eyes or none
	local live=active and night.eyes~=nil and not (ctx.climb and ctx.climb.on)
	self.live=live
	if s and self.epoch~=s.epoch then
		self.epoch=s.epoch
		table.clear(self.shown)
		self.on=nil
	end
	if active and night.eyes and (night.act or 1)>=2 then make(self) end
	if live then rise(self,dt,eyes,night,ctx.now()) else for _,name in ORDER do self.shown[name]=nil end end
	if self.clock>=self.dressAt then
		self.dressAt=self.clock+.5
		dress(self)
	end
	if self.clock>=(self.pointAt or 0) then
		self.pointAt=self.clock+.2
		points(self,s,eyes,live)
	end
	throw(self)
	self.drew=false
	if live then pages(self,eyes) end
	view(self,s,me,eyes,live)
	if self.watch then
		local fine,why=pcall(self.watch.step,self.watch,dt,self,live,not self.drew and not (live and self.changed))
		if not fine then
			warn("[BLACKOUT] CameraWatch / "..tostring(why))
			pcall(self.watch.destroy,self.watch)
			self.watch=nil
		end
	end
	local crawler=live and ctx.world:FindFirstChild("Crawler")
	local root=crawler and crawler:FindFirstChild("Root")
	self.himAt=root and root.CFrame.Position
	local camera=workspace.CurrentCamera
	hums(self,dt,live,camera and camera.CFrame.Position)
	self.voice:step(dt)
end

function Room:cue(kind,pos,detail)
	local ctx=self.ctx
	if not self.live and kind~="EyeSwitch" then return end
	local rack=self.rack
	if kind=="EyeSwitch" then
		rack:play("Clang",self.click,.3,1.7)
		rack:play("Tock",self.click,.5,1.1,.05)
		rack:play("Static",self.click,.12,1.6,0,0,nil,nil,nil,.3)
	elseif kind=="EyeOut" and pos then
		local camera=workspace.CurrentCamera
		if not camera or (camera.CFrame.Position-pos).Magnitude>40 then return end
		self.there.part.CFrame=C(pos)
		rack:play("Crack",self.there,.35,1.4)
		rack:play("Nails",self.there,.2,1.3)
	end
end

function Room:destroy()
	if self.closed then return end
	self.closed=true
	if self.ctx.cameras==self then self.ctx.cameras=nil end
	self.voice:destroy()
	if self.watch then pcall(self.watch.destroy,self.watch) self.watch=nil end
	self.rack:destroy()
	for _,pic in self.tubes do pic:destroy() end
	for _,ui in self.guis do ui:Destroy() end
	for _,row in self.stands do row.folder:Destroy() end
	self.folder:Destroy()
	table.clear(self.tubes)
end
return Room
