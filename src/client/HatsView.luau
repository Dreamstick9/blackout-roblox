--!nonstrict
-- The pass that says MARSH, from the fan to the row of hats by his bed, and what his hand does
-- along that row while he sleeps. The server says when he began to count and whether the pass
-- lies there. In here it is only drawn and heard.
--
--   In the fan     orange cloth out of the grille, and something wired to it that comes into
--                  the light as the cloth does
--   In the row     a card that somebody has folded so that it stands, MARSH, FOREMAN, before a
--                  place with nothing in it. Later the pass itself, as they laid it
--   The count      a tick of the band at each hat, and the hat gives a little under his hand.
--                  Then he pats the bare floor. With the pass there he does not have to
--
-- Read by anybody: ctx.hatTouch, {i, t}, the place in the row that his hand is on and for how
-- long it has been, or nil. Room_L07 lets the hat give. ctx.counted, true once the pass lies
-- there: the yard asks for it when all of this is over.
--
-- Plain parts, each with one name: FanRag, WorksPass, MarshCard. NightView runs this: new(ctx),
-- step, cue and destroy.
local View={}
View.__index=View
local V,C,A,RGB=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local UP,M=Vector3.yAxis,Enum.Material
local sin,max,min,clamp,pi=math.sin,math.max,math.min,math.clamp,math.pi

local PASS,PLACE,RAG="Pass","HatPass","Rag"
-- As in Hats: when he touches which of them, from the beginning of it.
local BEATS={hats={0,1.86,3.90,5.94},pats={7.4,8.1},friend=8.75,five=8.2}
View.Beats=BEATS
local TOUCH=.5
local NEAR,FAR=52,70
-- Where the cloth comes out between two bars, and the way out of there.
local GRILLE,OUT=V(99.15,5.12,-6.3),V(-1,0,0)
local FOLDS=6
local ORANGE,SOOT,CARD,SLEEVE,INK,WIRE,WHITE=RGB(158,74,28),RGB(92,48,26),RGB(186,174,140),RGB(66,54,40),RGB(34,31,26),RGB(84,82,76),RGB(196,188,160)
local BED=CFrame.lookAt(V(82.5,12.5,75),V(81.5,12.5,75))
local HOLLOW=C(-.1,.2,.3)*A(0,math.rad(6),0)

local function seat(base,i)
	return base*C(-3.66,0,(i-3)*1.12)*A(0,pi/2,0)
end
local function ease(t) t=clamp(t,0,1) return t*t*(3-2*t) end
local function part(parent,name,size,color,material)
	local p=Instance.new("Part")
	p.Name,p.Size,p.Color,p.Material=name,size,color,material or M.SmoothPlastic
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	p.TopSurface,p.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
	p.Parent=parent
	return p
end
local function sheet(p,face,dots,reach)
	local ui=Instance.new("SurfaceGui")
	ui.Name,ui.Face="Print",face
	ui.SizingMode,ui.PixelsPerStud=Enum.SurfaceGuiSizingMode.PixelsPerStud,dots
	ui.LightInfluence,ui.MaxDistance=1,reach or 40
	ui.Parent=p
	return ui
end
local function word(ui,text,y,high,size,font)
	local t=Instance.new("TextLabel")
	t.Name="Ink"
	t.BackgroundTransparency,t.Position,t.Size=1,UDim2.fromScale(0,y),UDim2.fromScale(1,high)
	t.Font,t.TextSize,t.TextColor3,t.Text=font,size,INK,text
	t.Parent=ui
	return t
end

-- The pass. Its face looks along +Y, and its foot is toward +Z. The one that lies about in the
-- world is made by Hats, and looks like this.
local function works()
	local m=Instance.new("Model")
	m.Name="WorksPass"
	local rows={}
	local function add(name,size,at,color,material)
		local p=part(m,name,size,color,material)
		table.insert(rows,{part=p,at=at})
		return p
	end
	add("Sleeve",V(.60,.026,.80),C(0,.014,0),SLEEVE)
	local card=add("Card",V(.53,.012,.71),C(0,.03,.01),CARD)
	add("Wire",V(.018,.018,.34),C(.06,.03,-.52)*A(0,.5,0),WIRE,M.Metal)
	add("Wire",V(.018,.018,.22),C(.1,.05,-.72)*A(.3,-.7,0),WIRE,M.Metal)
	local ui=sheet(card,Enum.NormalId.Top,240)
	local face=Instance.new("Frame")
	face.Name="Worn"
	face.BorderSizePixel,face.BackgroundColor3,face.BackgroundTransparency=0,SLEEVE,.45
	face.Position,face.Size=UDim2.fromScale(.31,.17),UDim2.fromScale(.38,.34)
	face.Parent=ui
	word(ui,"MERIDIAN WORKS",.03,.08,13,Enum.Font.Oswald)
	word(ui,"MARSH",.55,.2,34,Enum.Font.SpecialElite)
	word(ui,"FOREMAN",.78,.12,20,Enum.Font.SpecialElite)
	return {model=m,rows=rows}
end
local function set(piece,at,parent)
	if piece.model.Parent~=parent then piece.model.Parent=parent piece.at=nil end
	if not parent or piece.at==at then return end
	piece.at=at
	for _,row in piece.rows do row.part.CFrame=at*row.at end
end

-- Folded in the middle so that it stands. Block letters, all of them the same height.
local function tent()
	local m=Instance.new("Model")
	m.Name="MarshCard"
	local rows={}
	local light=Instance.new("SpotLight")
	light.Name,light.Face="Window return",Enum.NormalId.Front
	light.Angle,light.Range,light.Shadows,light.Enabled=52,1.7,false,false
	for _,s in {-1,1} do
		local p=part(m,if s<0 then "Front" else "Back",V(1.02,.44,.016),WHITE,M.Cardboard)
		table.insert(rows,{part=p,at=C(0,.205,s*.1)*A(-s*.24,0,0)})
		if s<0 then
			local ui=sheet(p,Enum.NormalId.Front,200)
			word(ui,"MARSH",.08,.5,44,Enum.Font.PermanentMarker)
			word(ui,"FOREMAN",.58,.32,27,Enum.Font.PermanentMarker)
			-- The window is behind the print. Catch its return off the tile at the foot of the card.
			local tile=Instance.new("Attachment")
			tile.CFrame=CFrame.lookAt(V(0,-.4,-1.13),V(0,-.025,0))
			tile.Parent=p
			light.Parent=tile
		end
	end
	return {model=m,rows=rows,light=light}
end

local function rag()
	local m=Instance.new("Model")
	m.Name="FanRag"
	local folds={}
	for i=1,FOLDS do
		folds[i]=part(m,"Cloth",V(.5-.03*(i%2)-.035*i,.045,.36),if i%3==0 then SOOT else ORANGE,M.Fabric)
	end
	-- A hem that has come undone, and what it is wired on with.
	local thread=part(m,"Thread",V(.03,.34,.02),ORANGE,M.Fabric)
	local wire=part(m,"Wire",V(.02,.02,.4),WIRE,M.Metal)
	return {model=m,folds=folds,thread=thread,wire=wire}
end

function View.new(ctx)
	local folder=Instance.new("Folder")
	folder.Name="BlackoutHats"
	folder.Parent=workspace
	return setmetatable({ctx=ctx,folder=folder,clock=0,told=0},View)
end

local function handle(self,name)
	local folder=self.ctx.world:FindFirstChild("Handles")
	return folder and folder:FindFirstChild(name)
end
local function bed(self)
	local scene=self.ctx.world:FindFirstChild("Scenery")
	local nest=scene and (scene:FindFirstChild("Nest") or scene:FindFirstChild("Bedding"))
	local hollow=nest and nest:GetAttribute("Hollow")
	return if hollow then hollow*HOLLOW:Inverse() else BED
end
local function carries(me)
	if me.hand==PASS then return true end
	for _,id in me.belt or {} do if id==PASS then return true end end
	return false
end

-- Sound ------------------------------------------------------------------------------------------
local function play(self,key,pos,amount,pitch,delay)
	local dread=self.ctx.dread
	if dread and dread.foley and pos then dread:foley(key,pos,amount,pitch,delay) end
end
local function tick(self,pos)
	local dread=self.ctx.dread
	if dread and dread.tick then dread:tick(pos+UP*.2,.95) end
end
local function head(self,pos)
	local h=self.ctx.hunterHeads and self.ctx.hunterHeads[1]
	return if typeof(h)=="CFrame" then h.Position else pos
end

-- In the fan ---------------------------------------------------------------------------------------
-- As far out as somebody's hand has it, and what is wired to it comes after.
local function pulled(self,near)
	local h=near and handle(self,RAG)
	if not h then
		if self.rag and self.rag.model.Parent then
			self.rag.model.Parent=nil
			if self.wired then set(self.wired,nil,nil) end
		end
		return
	end
	local hands=self.ctx.haulView
	local row=hands and hands.ids and hands.ids[RAG]
	local at=if row and row.handle==h and row.at then row.at else h:GetAttribute("At") or 0
	local piece=self.rag
	if not piece then piece=rag() self.rag=piece end
	if piece.model.Parent~=self.folder then piece.model.Parent=self.folder piece.at=nil end
	local breath=if self.ctx.settings.reduced then 0 else .02*sin(self.clock*1.3)
	if piece.at==at and breath==0 then return end
	piece.at=at
	local far=.5+1.7*at
	-- Slack it hangs, and with a hand on it it is straight.
	local sag=.62*(1-ease(at*3))+.05
	local function along(t) return GRILLE+OUT*(far*t)-UP*(sag*t*t)+V(0,0,breath*t) end
	local parts,frames={},{}
	for i,p in piece.folds do
		local a,b=along((i-1)/FOLDS),along(i/FOLDS)
		local to=b-a
		parts[i]=p
		frames[i]=CFrame.lookAt(a:Lerp(b,.5),b)*A(0,0,.35*sin(i*2.3))*C(0,.02*(i%2),0)
		p.Size=V(p.Size.X,p.Size.Y,to.Magnitude+.05)
	end
	local tip=along(1)
	table.insert(parts,piece.thread) table.insert(frames,C(tip-UP*.14)*A(.2,0,.12))
	-- The pass is a good way back in there, face to whoever pulls.
	local inside=far-1.12
	local on=along(clamp(inside/far,0,1))
	table.insert(parts,piece.wire) table.insert(frames,C(on-UP*.12)*A(pi/2,0,0))
	workspace:BulkMoveTo(parts,frames,Enum.BulkMoveMode.FireCFrameChanged)
	self.wired=self.wired or works()
	-- Out of the grille by the time the glove is half way.
	if inside>.12 then
		local hang=on-UP*.68
		-- Its face to -X, its foot down.
		set(self.wired,CFrame.fromMatrix(hang,V(0,0,1),OUT,-UP)*A(.06*sin(at*9),0,.05),self.folder)
	else set(self.wired,nil,nil) end
end

-- In the row ------------------------------------------------------------------------------------------
local function row(self,night,near,base)
	local hats=night.hats
	if not near or (night.act or 1)<3 then
		if self.card then set(self.card,nil,nil) end
		if self.laid then set(self.laid,nil,nil) end
		return
	end
	-- A place with a card and nothing behind it.
	self.card=self.card or tent()
	set(self.card,seat(base,5)*C(0,.01,-1.02),self.folder)
	local house=self.ctx.roomLight
	local bounce=house and house.on and house.backs and house.backs.L07
	local light=self.card.light
	light.Enabled=night.act==5 and not self.ctx.intro and bounce and bounce.Enabled or false
	if light.Enabled then
		light.Color,light.Brightness=bounce.Color,.8*bounce.Brightness
	end
	local at
	-- Its foot is to them, and not to him.
	if hats and hats.pass then at=seat(base,5)*C(0,.012,0)*A(0,pi,0)
	else
		-- Under somebody's glove, on the last bit of its way.
		local hands=self.ctx.haulView
		local known=hands and hands.ids and hands.ids[PLACE]
		local h=handle(self,PLACE)
		if h and known and known.handle==h and known.frame and (known.mine or (known.at or 0)>0) then at=known.frame*A(0,pi,0) end
	end
	if at then self.laid=self.laid or works() end
	if self.laid then set(self.laid,at,if at then self.folder else nil) end
end

-- What he does with his hand -------------------------------------------------------------------------------
-- One after the other, by the server's clock, so that all of them hear the same tick at the
-- same time. Whoever comes in in the middle of it hears what is left.
local function plan(count,friend)
	local list={}
	for i,at in BEATS.hats do table.insert(list,{at=at,i=i,kind="Tick"}) end
	if count.how=="Five" then table.insert(list,{at=BEATS.five,i=5,kind="Tick"})
	else
		for _,at in BEATS.pats do table.insert(list,{at=at,i=5,kind="Pat"}) end
		if friend then table.insert(list,{at=BEATS.friend,i=6,kind="Tick"}) end
	end
	return list
end
View.plan=plan
local function counting(self,night,base,now)
	local ctx=self.ctx
	local hats=night.hats
	local count=hats and hats.count
	ctx.hatTouch=nil
	if not count or not count.at then self.count=nil return end
	if self.count~=count.at then
		self.count,self.told=count.at,0
		local saved=night.rooms and night.rooms.L07 and night.rooms.L07.saved
		self.list=plan(count,hats.friend~=nil or type(saved)=="string" and string.match(saved,"^shut%d$")~=nil)
	end
	local t=now-count.at
	for n,beat in self.list do
		local age=t-beat.at
		if age<0 then break end
		if age<TOUCH then ctx.hatTouch={i=beat.i,t=age} end
		if n<=self.told then continue end
		self.told=n
		if age>.4 then continue end
		local pos=seat(base,beat.i).Position
		if beat.kind=="Pat" then
			-- A flat hand on bare tiles, where there ought to be something.
			play(self,"Slap",pos,.75,.62)
			play(self,"Blow3",pos,.35,.5,.01)
		else
			tick(self,pos)
			play(self,"Tock",pos,.22,.7,.02)
		end
	end
end

-- It is offered to whoever has it, and to nobody else.
local function offer(self,me)
	local h=handle(self,PLACE)
	if not h or h:GetAttribute("Kind")~="Haul" then return end
	local hidden=not carries(me)
	if h:GetAttribute("Proof")~=hidden then h:SetAttribute("Proof",hidden) end
end

function View:step(dt)
	self.clock+=clamp(dt,0,.25)
	local ctx=self.ctx
	local s,me=ctx.state,ctx.me
	local night=s and s.night
	local camera=workspace.CurrentCamera
	if not night or s.phase~="Active" or not me or not camera then self:hide() return end
	ctx.counted=night.hats~=nil and night.hats.pass==true or nil
	if ctx.climb and ctx.climb.on then self:hide() return end
	local eye=camera.CFrame.Position
	pulled(self,night.act==4 and (GRILLE-eye).Magnitude<FAR)
	local base=bed(self)
	row(self,night,(base.Position-eye).Magnitude<NEAR,base)
	counting(self,night,base,ctx.now())
	offer(self,me)
	local stir=night.stir
	local deep=stir and stir.deep
	if deep and self.deep~=deep and ctx.now()<deep-1 then
		-- One breath, and there is no end to it.
		self.deep=deep
		local at=head(self,base.Position)
		play(self,"Spill",at,1.1,.5)
		play(self,"Spill",at,.8,.34,1.1)
		play(self,"MoanLow",at,.3,.42,.5)
	end
end

function View:cue(kind,pos,detail,epoch)
	local s=self.ctx.state
	if not s or epoch and s.epoch and epoch<s.epoch then return end
	local dread=self.ctx.dread
	if kind=="HatDrum" and pos then
		-- Four fingers on the floor beside the bed. Whoever has a hand on the strap has a moment.
		if dread and dread.hush and self.ctx.me and self.ctx.me.room=="L07" then dread:hush(10) end
		for i,at in {0,.11,.2,.31,.62,.73,.82,.93} do play(self,"Tock",pos,.34+.03*(i%4),1.5-.07*(i%4),at) end
	elseif kind=="HatPass" and pos then
		play(self,"Shut",pos,.12,2)
		play(self,"Grit",pos,.35,1.4)
	elseif kind=="FanStuck" and pos then
		play(self,"Blow3",pos,1.4,.5)
		play(self,"Boom1",pos,.8,.7,.02)
		play(self,"Groan3",pos,.6,.8,.1)
	elseif kind=="RagTick" and pos then
		-- His fingers, at a gate two rooms away, and in the grille at one's elbow.
		play(self,"Pawl",pos,.75,.9+.02*(tonumber(detail) or 0))
		play(self,"Slap",pos,.28,.7,.01)
	elseif kind=="RagOut" and pos then
		play(self,"Zip",pos,.5,.7)
		play(self,"DuctPop",pos,.6,.8,.12)
	elseif kind=="RagTorn" and pos then
		play(self,"Tear",pos,.7,.8)
		play(self,"DuctPop",pos,.7,.7,.2)
		play(self,"Shut",pos,.16,1.8,.7)
	end
end

function View:hide()
	self.ctx.hatTouch=nil
	if self.rag then self.rag.model.Parent=nil end
	for _,piece in {self.wired or false,self.card or false,self.laid or false} do if piece then set(piece,nil,nil) end end
end
function View:destroy()
	self:hide()
	for _,piece in {self.rag or false,self.wired or false,self.card or false,self.laid or false} do if piece then piece.model:Destroy() end end
	self.folder:Destroy()
end
return View
