--!nonstrict
-- What hangs in Storage. The board on the front of the hatch, with a white outline round
-- every tool, and round two fuses that are not there. One brass tag where the first of them
-- was. The same numbers over the four coveralls, the pocket in each of them, and the one
-- number on the handle of a drawer somewhere else.
--
-- And what lies about the building: tins that somebody can walk into.
--
-- It draws and it sounds. Which number, which pocket, which drawer and where a tin lies now
-- is all said by the server, in night.signed, and nothing of it is ever written on the
-- screen. Plain parts: whoever sculpts one of these later finds it by its name.
local View={}
View.__index=View
local V,C,A,RGB=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local M=Enum.Material
local pi,sin,cos,exp,abs,min,max,clamp,rad=math.pi,math.sin,math.cos,math.exp,math.abs,math.min,math.max,math.clamp,math.rad
local UP=Vector3.yAxis
local FLAT=V(1,0,1)

-- The hatch looks to +X. Its own -Z does too, as every frame here that somebody stands
-- before, so +X is to the left of whoever does.
local FRONT=A(0,-pi/2,0)
local BOARD=C(-84.06,10.95,-96.10)*FRONT
local WIDE,HIGH=2.6,1.7
-- The rail, and where on it the four of them hang. As in Signed.
local HOOKS={-93.68,-91.84,-90,-88.16}
local OVER,HIP=C(-87.5,12.9,0),C(-87.5,9.96,.3)
local SHOWN=70
local BRASS,WORN,TIN,WHITE,IRON,STEEL,OAK,CLOTH,LINING,RED=RGB(158,124,62),RGB(92,70,36),RGB(46,56,50),RGB(190,188,174),RGB(44,47,45),
	RGB(112,115,110),RGB(96,72,48),RGB(50,57,49),RGB(142,134,112),RGB(108,42,32)
local ROUND=.42

local function piece(parent,name,size,cf,color,material,shape)
	local p=Instance.new("Part")
	p.Name,p.Size,p.CFrame,p.Color,p.Material=name,size,cf,color,material or M.Metal
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	if shape then p.Shape=shape end
	p.Parent=parent
	return p
end

-- A round of brass with a number stamped in it, as thick as a coin and dark in the figure.
-- Its middle is the frame, and it looks along the frame's -Z.
local function brass(name,number)
	local model=Instance.new("Model")
	model.Name=name
	local disc=piece(model,"Disc",V(.032,ROUND,ROUND),C()*A(0,pi/2,0),BRASS,M.Metal,Enum.PartType.Cylinder)
	disc.Reflectance=.12
	piece(model,"Rim",V(.02,ROUND+.025,ROUND+.025),C(0,0,.012)*A(0,pi/2,0),WORN,M.Metal,Enum.PartType.Cylinder)
	-- The wire it hangs by.
	piece(model,"Wire",V(.012,.2,.012),C(0,ROUND*.5+.08,0),IRON)
	-- The figure is on a card's thickness of nothing, so that it is upright whatever the disc is.
	local face=piece(model,"Face",V(ROUND,ROUND,.004),C(0,0,-.02),BRASS)
	face.Transparency=1
	local ui=Instance.new("SurfaceGui")
	ui.Name,ui.Face="Stamp",Enum.NormalId.Front
	ui.SizingMode,ui.PixelsPerStud=Enum.SurfaceGuiSizingMode.PixelsPerStud,300
	ui.LightInfluence,ui.MaxDistance=1,60
	-- The light side of the cut and then the dark one, a hair apart.
	for i,row in {{RGB(214,182,112),.35,.012},{RGB(26,19,10),0,0}} do
		local t=Instance.new("TextLabel")
		t.Name=if i==1 then "Edge" else "Number"
		t.BackgroundTransparency,t.ZIndex=1,i
		t.Font,t.TextSize,t.Text=Enum.Font.Oswald,108,tostring(number)
		t.TextColor3,t.TextTransparency=row[1],row[2]
		t.Position,t.Size=UDim2.fromScale(row[3],row[3]-.02),UDim2.fromScale(1,1)
		t.Parent=ui
	end
	ui.Parent=face
	local home={}
	for _,p in model:GetChildren() do home[p]=p.CFrame end
	return {model=model,home=home}
end
-- frame is where its wire is fastened. It hangs from there and swings by so much.
local HANG=.29
local function hang(tag,frame,swing,turn)
	local at=frame*A(0,turn or 0,swing)*C(0,-HANG,0)
	if tag.at and tag.at==at then return end
	tag.at=at
	for p,home in tag.home do p.CFrame=at*home end
end

-- The board --------------------------------------------------------------------------------
-- What a thing is made of, seen from the front: {x, y, wide, high, turn, colour, round}. The
-- paint goes round it by EDGE, a bare inside goes on that, and the thing itself hangs before it.
local EDGE=.045
local tools={
	{name="Spanner",at={.86,.42},made={{0,0,.11,.5,0,STEEL},{0,.29,.23,.15,0,STEEL},{0,-.28,.2,.15,0,STEEL}}},
	{name="Hammer",at={.06,.42},made={{0,-.08,.085,.56,0,OAK},{0,.27,.38,.15,0,IRON}}},
	{name="Pliers",at={-.78,.42},made={{-.075,-.14,.075,.42,-.15,RED},{.075,-.14,.075,.42,.15,RED},{0,.13,.18,.16,0,IRON},{0,.28,.11,.16,0,IRON}}},
}
-- Two of the same, side by side under them, each with its sign. The outline is what somebody
-- is going to have in their hand: a body, a bar across the top of it and two feet. The hook
-- is at the one corner, so that what hangs there does not hang over the sign.
local fuses={{name="Triangle",x=.46},{name="Square",x=-.62}}
local FUSE={{0,.03,.6,.42,0},{0,.28,.68,.115,0},{.173,-.26,.115,.2,0},{-.173,-.26,.115,.2,0}}
local LOW,CORNER,TOP=-.42,.42,.36
local function outline(model,name,shapes,x,y)
	for layer=1,2 do
		for _,s in shapes do
			local more=if layer==1 then EDGE*2 else 0
			piece(model,if layer==1 then name.." paint" else name.." bare",V(s[3]+more,s[4]+more,.012),
				BOARD*C(x+s[1],y+s[2],-.034-.008*layer)*A(0,0,s[5]),if layer==1 then WHITE else TIN,M.SmoothPlastic)
		end
	end
end
local function sign(model,name,x,y)
	local n=if name=="Triangle" then 3 else 4
	for i=1,n do
		piece(model,name.." sign",V(if n==3 then .27 else .21,.032,.012),
			BOARD*C(x,y+(if n==3 then .01 else .03),-.056)*A(0,0,2*pi*i/n)*C(0,if n==3 then -.074 else -.09,0),WHITE,M.SmoothPlastic)
	end
end
local function board()
	local model=Instance.new("Model")
	model.Name="Tool board"
	piece(model,"Back",V(WIDE,HIGH,.05),BOARD*C(0,0,0),TIN,M.Metal)
	for _,s in {-1,1} do
		piece(model,"Edge",V(WIDE+.05,.05,.09),BOARD*C(0,s*HIGH*.5,-.01),IRON)
		piece(model,"Edge",V(.05,HIGH,.09),BOARD*C(s*WIDE*.5,0,-.01),IRON)
		for _,t in {-1,1} do piece(model,"Screw",V(.02,.07,.07),BOARD*C(s*(WIDE*.5-.1),t*(HIGH*.5-.1),-.035)*A(0,pi/2,0),STEEL,M.Metal,Enum.PartType.Cylinder) end
	end
	-- Where hands and shoulders have been at it for years.
	for _,w in {{-.9,-.7,.5,.06,.1},{.2,.77,.7,.04,-.03},{1.12,-.3,.05,.6,.05},{-1.1,.42,.12,.3,.2}} do
		piece(model,"Bare tin",V(w[3],w[4],.006),BOARD*C(w[1],w[2],-.028)*A(0,0,w[5]),RGB(84,88,80),M.CorrodedMetal)
	end
	for _,tool in tools do
		local x,y=tool.at[1],tool.at[2]
		outline(model,tool.name,tool.made,x,y)
		for _,s in tool.made do
			piece(model,tool.name,V(s[3],s[4],.075),BOARD*C(x+s[1],y+s[2],-.105)*A(0,0,s[5]),s[6],if s[6]==OAK then M.Wood else M.Metal)
		end
		piece(model,"Nail",V(.12,.03,.03),BOARD*C(x,y+.27,-.1)*A(0,pi/2,0),STEEL,M.Metal,Enum.PartType.Cylinder)
	end
	for _,fuse in fuses do
		outline(model,fuse.name,FUSE,fuse.x,LOW)
		sign(model,fuse.name,fuse.x,LOW)
		-- A bent hook over each, for whatever hangs there.
		piece(model,"Hook",V(.16,.034,.034),BOARD*C(fuse.x+CORNER,LOW+TOP,-.09)*A(0,pi/2,0),STEEL,M.Metal,Enum.PartType.Cylinder)
		piece(model,"Hook",V(.034,.08,.034),BOARD*C(fuse.x+CORNER,LOW+TOP+.02,-.165),STEEL)
	end
	return model
end
local PEG=BOARD*C(fuses[1].x+CORNER,LOW+TOP,-.145)

-- The pockets ---------------------------------------------------------------------------------
-- Sewn on, a hand wide, open at the top. at is how far a hand is into it, 0 to 1, and one
-- that has been through has its lining out.
local function pocket(i)
	local model=Instance.new("Model")
	model.Name="Pocket"..i
	local set={model=model,parts={}}
	local function sewn(name,size,cf,color)
		local p=piece(model,name,size,cf,color,M.Fabric)
		set.parts[name..#model:GetChildren()]={part=p,name=name,cf=cf}
		return p
	end
	sewn("Front",V(.6,.6,.05),C(0,0,-.03),CLOTH)
	for _,s in {-1,1} do sewn("Side",V(.05,.6,.12),C(s*.29,0,.03),CLOTH) end
	sewn("Foot",V(.6,.05,.12),C(0,-.29,.03),CLOTH)
	sewn("Hem",V(.62,.075,.07),C(0,.28,-.03),RGB(38,44,38))
	sewn("Stitch",V(.5,.012,.008),C(0,.2,-.058),RGB(96,98,80))
	sewn("Lining",V(.34,.3,.035),C(.03,.1,-.075),LINING).Transparency=1
	return set
end
local function fill(set,frame,at,felt,t)
	local swell=sin(min(1,at)*pi)*.075+at*.03
	local stir=if at>0 and at<1 then sin(t*11)*.012 else 0
	for _,row in set.parts do
		local cf=row.cf
		if row.name=="Front" or row.name=="Stitch" then cf=C(stir,0,-swell)*cf
		elseif row.name=="Hem" then cf=C(stir,0,-swell*1.5)*cf*A(-swell,0,0)
		elseif row.name=="Lining" then row.part.Transparency=if felt then 0 else 1 cf=cf*A(.12,0,.09) end
		row.part.CFrame=frame*cf
	end
end

-- Tins ------------------------------------------------------------------------------------------
local CAN=.17
local function can(i)
	local model=Instance.new("Model")
	model.Name="Loose can"..i
	local home={}
	local function ring(name,long,wide,x,color)
		local p=piece(model,name,V(long,wide,wide),C(x,0,0),color,M.Metal,Enum.PartType.Cylinder)
		home[p]=p.CFrame
	end
	ring("Can",.44,CAN*2-.02,0,RGB(122,122,112))
	ring("Label",.27,CAN*2-.012,-.02,({RGB(94,52,38),RGB(70,78,52),RGB(112,92,50)})[i%3+1])
	ring("Seam",.025,CAN*2,.21,RGB(148,148,138))
	ring("Seam",.025,CAN*2,-.21,RGB(148,148,138))
	return {model=model,home=home}
end
-- "x y z turn" for each of them, with a bar between.
function View.cans(text)
	local out={}
	for x,y,z,turn in string.gmatch(text or "","(%S+) (%S+) (%S+) (%S+)|") do
		table.insert(out,{at=V(tonumber(x),tonumber(y),tonumber(z)),turn=rad(tonumber(turn))})
	end
	return out
end
local PULLUP=7.5

-- Running it --------------------------------------------------------------------------------------
function View.new(ctx)
	local folder=Instance.new("Folder")
	folder.Name="Signed out"
	return setmetatable({ctx=ctx,folder=folder,clock=0,tags={},pockets={},tins={},rung=0,nextTick=5,nextLook=0},View)
end

local function away(self)
	if self.folder.Parent then self.folder.Parent=nil end
end
local function near(at,far)
	local camera=workspace.CurrentCamera
	return camera~=nil and (camera.CFrame.Position-at).Magnitude<far
end
-- Whether somebody could be looking at it.
local function watched(at)
	local camera=workspace.CurrentCamera
	if not camera then return false end
	local d=at-camera.CFrame.Position
	return d.Magnitude<8 or d.Magnitude<55 and camera.CFrame.LookVector:Dot(d.Unit)>.3
end

local function mixed(self,name,at,far,amount,pitch,seconds)
	local mix=self.ctx.audio and self.ctx.audio.mix
	return mix~=nil and mix.record~=nil and mix:record(name,at,far,amount,pitch,2,nil,seconds)==true
end
local function tap(self,at,amount,pitch)
	local mix=self.ctx.audio and self.ctx.audio.mix
	if mix and mix.shot then mix:shot("Click",at,16,amount,pitch,1,"effects") end
end

-- A room with four suits and a hatch in it.
local function storage(self,signed,dt)
	local calm=self.ctx.settings and self.ctx.settings.reduced
	-- The board can draw the same digit for a different suit on a new night.
	local changed=self.number~=signed.number
	for i,n in signed.tags do
		if not self.numbers or self.numbers[i]~=n then changed=true break end
	end
	if changed then
		self.number=signed.number
		self.numbers=table.clone(signed.tags)
		for _,tag in self.tags do tag.model:Destroy() end
		self.tags={}
		self.peg=nil
	end
	if not self.board then
		self.board=board()
		self.board.Parent=self.folder
	end
	if not self.peg then
		self.peg=brass("Signed number",signed.number)
		self.peg.model.Parent=self.folder
		self.tags.peg=self.peg
		for i,number in signed.tags do
			local tag=brass("Suit number"..i,number)
			tag.model.Parent=self.folder
			self.tags[i]=tag
		end
	end
	-- It is never quite still, and every few seconds it touches the tin behind it.
	self.nextTick-=dt
	if self.nextTick<=0 then
		self.nextTick=4+3*((sin(self.clock*12.9898)*43758.5453)%1)
		self.knock=self.clock
		tap(self,PEG.Position,.2,2.1)
	end
	local since=self.clock-(self.knock or -9)
	local swing=if calm then 0 else rad(2.2)*sin(self.clock*2.3)+rad(5)*exp(-since*.9)*sin(since*5.4)
	hang(self.peg,PEG,swing,0)
	-- The rail goes when somebody tears at a pocket, and takes its time to be still again.
	local shaken=self.clock-self.rung
	local shake=if calm or self.rung==0 then 0 else rad(11)*exp(-shaken*.75)
	for i,z in HOOKS do
		hang(self.tags[i],C(OVER.X,OVER.Y+HANG,z)*FRONT,rad(1.1)*sin(self.clock*.7+i*1.9)*(if calm then 0 else 1)+shake*sin(shaken*(5.1+.3*i)+i),.06*(i%2*2-1))
		local set=self.pockets[i]
		if not set then
			set=pocket(i)
			set.model.Parent=self.folder
			self.pockets[i]=set
		end
		local row=self.ctx.haulView and self.ctx.haulView.ids["Pocket"..i]
		local felt=string.find(signed.felt or "",tostring(i),1,true)~=nil
		local at=if row then row.at or 0 elseif felt then 1 else 0
		local frame=C(HIP.X,HIP.Y,z+HIP.Z)*FRONT*A(0,0,.03*(i%2*2-1))
		if set.at~=at or set.felt~=felt or at>0 and at<1 then
			set.at,set.felt=at,felt
			fill(set,frame,at,felt,self.clock)
		end
		-- Cloth, and not the runners of a drawer.
		if row then
			row.gain=.1
			local moving=(row.rate or 0)>.01 and at<1
			if moving and self.clock>=(set.heard or 0) then
				local hurry=row.hurry or 0
				if mixed(self,"b_rummage",frame.Position,14+10*hurry,(if row.mine then .30 else .16)+.2*hurry,.96+.16*hurry,2.6) then set.heard=self.clock+2.4
				else set.heard=self.clock+.5 end
			end
		end
	end
end

-- The number on the drawer. It was always there. It only must not be seen to arrive.
local function hung(self,id,number)
	local mark=self.mark
	if mark and (mark.id~=id or mark.number~=number) then
		if id and watched(mark.where) then return end
		mark.tag.model:Destroy()
		self.mark,mark=nil,nil
	end
	if not id then return end
	local handle=self.ctx.world.Handles:FindFirstChild(id)
	local closed=handle and handle:GetAttribute("Closed")
	if not closed then return end
	if not mark then
		if watched(handle.CFrame.Position) then return end
		local tag=brass("Drawer number",number)
		tag.model.Parent=self.folder
		mark={id=id,number=number,tag=tag}
		self.mark=mark
	end
	local row=self.ctx.haulView and self.ctx.haulView.ids[id]
	local at=if row then row.at or 0 elseif handle:GetAttribute("Occupied") then 1 else handle:GetAttribute("At") or 0
	local out=closed.LookVector
	if mark.last~=at then mark.moved,mark.last=self.clock,at end
	local since=self.clock-(mark.moved or -9)
	local swing=if self.ctx.settings and self.ctx.settings.reduced then 0 else rad(9)*exp(-since*1.4)*sin(self.clock*6)+rad(.8)*sin(self.clock*1.3)
	mark.where=handle.CFrame.Position+out*((handle:GetAttribute("Travel") or 1)*at-.16)
	hang(mark.tag,CFrame.lookAt(mark.where,mark.where+out)*C(-.3,-.04,0),swing,0)
end

local function litter(self,signed)
	local list=View.cans(signed.cans)
	for i=#self.tins,#list+1,-1 do
		self.tins[i].model:Destroy()
		self.tins[i]=nil
	end
	for i,row in list do
		local tin=self.tins[i]
		if not tin then
			tin=can(i)
			tin.model.Parent=self.folder
			tin.from,tin.to,tin.turn,tin.time=row.at,row.at,row.turn,0
			self.tins[i]=tin
		end
		if tin.to~=row.at then
			-- Kicked. It rolls to where it is now, quick first and then not.
			local now=if tin.now then tin.now else tin.to
			local d=(row.at-now).Magnitude
			-- Somebody who was not there does not see one slide across a floor.
			tin.from,tin.to,tin.turn,tin.since=if d>14 or self.fresh then row.at else now,row.at,row.turn,self.clock
			tin.time=if tin.from==row.at then 0 else 2*d/PULLUP
			tin.still=nil
		end
		if tin.still then continue end
		local t=if tin.time>0 then clamp((self.clock-tin.since)/tin.time,0,1) else 1
		local far=tin.to-tin.from
		local gone=1-(1-t)^2
		local at=tin.from+far*gone
		local hop=if t<.35 then abs(sin(t/.35*pi*2))*.16*(1-t/.35) else 0
		tin.now=at
		local base
		if far.Magnitude>.05 then
			-- Its length lies across the way it goes.
			base=CFrame.lookAt(V(),far*FLAT)*A(-far.Magnitude*gone/CAN,0,0)
			if t>=1 then tin.base=base end
		else base=tin.base or A(0,tin.turn,0)*A(tin.turn*3,0,0) end
		for p,home in tin.home do p.CFrame=C(at+UP*(CAN+hop))*base*home end
		if t>=1 then tin.still=true tin.from=tin.to
		elseif self.clock>=(tin.tick or 0) then
			tin.tick=self.clock+.12+.25*t
			local mix=self.ctx.audio and self.ctx.audio.mix
			if mix and mix.shot then mix:shot("Can",at,30,.3*(1-t),1.3+.3*(i%3),1,"effects") end
		end
	end
	self.fresh=nil
end

function View:step(dt)
	self.clock+=dt
	local ctx=self.ctx
	local s=ctx.state
	local signed=s and s.phase=="Active" and s.night and s.night.signed
	if not signed or ctx.climb and ctx.climb.on then away(self) self.fresh=true return end
	if not self.folder.Parent then self.folder.Parent=workspace end
	if near(BOARD.Position,SHOWN) then storage(self,signed,dt) end
	if self.clock>=self.nextLook or self.mark and near(self.mark.where or V(),30) then
		self.nextLook=self.clock+.25
		hung(self,signed.drawer,signed.number)
	end
	litter(self,signed)
end

function View:cue(kind,pos,detail)
	if kind=="CanKick" and pos then
		-- The recording has the whole of its way across the floor in it.
		local tin=self.tins[tonumber(detail) or 0]
		if mixed(self,"b_can_kick",pos+UP*CAN,62,.9,1) then
			if tin then tin.tick=self.clock+2.6 end
			return
		end
		local mix=self.ctx.audio and self.ctx.audio.mix
		if mix and mix.shot then mix:shot("Tin",pos+UP*CAN,62,.55,1.12,2,"effects") end
		return
	end
	if kind~="Hangers" or not pos then return end
	self.rung=self.clock
	local dread=self.ctx.dread
	if not (dread and dread.foley and dread.rack and dread.rack.has and dread.rack:has("place_hangers") and dread:foley("place_hangers",pos,.85,1.08)) then
		for i=0,3 do
			local mix=self.ctx.audio and self.ctx.audio.mix
			if mix and mix.shot then mix:shot(if i%2==0 then "Tin" else "Clunk",pos+V(0,2.4,i*.5-.7),44,.42-.06*i,1.3+.17*i,2,"effects") end
		end
	end
end

function View:destroy()
	self.folder:Destroy()
	table.clear(self.tags)
	table.clear(self.pockets)
	table.clear(self.tins)
	self.board,self.peg,self.mark=nil,nil,nil
end

return View
