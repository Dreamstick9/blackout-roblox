--!nonstrict
-- The six folding gates of the Main Hall, as they look and as they sound. The server says
-- which are shut, which one is torn, and which one he has his hands in. The bars go with the
-- hand that is on them, whoever's it is, and this only draws them after it.
--
-- A lattice of flat iron: uprights that slide, and between them crossed bars that are always
-- as long as they were, so that the whole of it gets taller as it folds. It hangs off a rail
-- over the way and runs in an angle iron on the floor. Everybody can see through it.
--
-- One of them is off its rail. It hangs into the hall by its hinges, and half of what it was
-- lies on the floor in front of it. Nobody has to be told that this one does not shut, or
-- from which side it was opened.
--
-- Plain parts, each with one name, for whoever sculpts them: HallLattice (shut, open and
-- between), HallTorn. NightView runs this: new(ctx), step, cue and destroy.
local View={}
View.__index=View
local V,C,A,RGB=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local UP,M=Vector3.yAxis,Enum.Material
local sin,cos,abs,exp,max,min,clamp,sqrt,atan2,pi=math.sin,math.cos,math.abs,math.exp,math.max,math.min,math.clamp,math.sqrt,math.atan2,math.pi
local noise=math.noise

local X,Z=Vector3.xAxis,Vector3.zAxis
-- As in HallGates: at is the middle of the way on the floor, along runs from the end where
-- it is folded up to the end where it latches, and out is out of the hall.
local WAYS={
	{id="Bay",at=V(-29.8,0,2.95),along=Z,out=-X,span=11.7},
	{id="Security",at=V(-29.8,0,16.15),along=Z,out=-X,span=13.2},
	{id="Laboratory",at=V(0,0,-25.8),along=X,out=-Z,span=11.9},
	{id="Maintenance",at=V(29.8,0,-2.5),along=-Z,out=X,span=11.9},
	{id="Storage",at=V(-29.8,0,-16.15),along=Z,out=-X,span=11.2},
	{id="Generator",at=V(29.8,0,-16.65),along=-Z,out=X,span=11.6},
}
View.Ways=WAYS
local STACK,TALL=1.4,9.7
-- Uprights, and how many crosses there are one over the other between two of them.
local POSTS,ROWS=10,3
local LOW,HIGH=.35,9.35
local FAR=96
local IRON,RUST,WORN,DARK=RGB(60,58,51),RGB(78,56,40),RGB(104,97,81),RGB(33,32,29)
local SHAKES={0,.42,.95,1.32,1.9,2.35}

local function part(parent,name,size,color,material)
	local p=Instance.new("Part")
	p.Name,p.Size,p.Color,p.Material=name,size,color,material or M.CorrodedMetal
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	p.TopSurface,p.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
	p.Parent=parent
	return p
end
local function ease(t) t=clamp(t,0,1) return t*t*(3-2*t) end

-- X along the way from where it is folded, Y up, and Z square to it.
local function basis(way)
	return CFrame.fromMatrix(way.at-way.along*way.span*.5,way.along,UP,way.along:Cross(UP))
end
-- How wide each of the gaps is with the gate so far across, 0 to 1, and how long a cross bar
-- is, which never changes.
local function wide(way,at)
	local edge=STACK+(way.span-STACK-.15)*at
	return (edge-.24)/(POSTS-1),edge
end
local function length(way)
	local w=wide(way,1)
	local h=(HIGH-LOW)/ROWS
	return sqrt(w*w+h*h)
end
View.wide,View.length=wide,length

-- Making ------------------------------------------------------------------------------------
local function lattice(row)
	local way=row.way
	local m=Instance.new("Model")
	m.Name="HallLattice"
	local long=length(way)
	-- The cage lamp rakes Security. Keep the worn edge lighter at half the diffuse luminance.
	local iron,rust,worn=IRON,RUST,WORN
	if way.id=="Security" then
		iron,rust,worn=RGB(41,40,35),RGB(55,38,26),RGB(74,69,57)
	end
	local bars={}
	for i=1,POSTS do
		local lead=i==POSTS
		-- The last of them is the one that everybody has had hold of.
		bars[i]=part(m,if lead then "Leading bar" else "Upright",V(if lead then .16 else .085,HIGH-LOW+.35,if lead then .13 else .085),if lead then worn elseif i%4==2 then rust else iron)
	end
	local crosses={}
	for i=1,POSTS-1 do
		for r=1,ROWS do
			for side=-1,1,2 do
				table.insert(crosses,{part=part(m,"Cross",V(.075,long,.03),if (i*3+r*5+side)%7==0 then rust else iron),i=i,r=r,side=side})
			end
		end
	end
	row.model,row.bars,row.crosses,row.long=m,bars,crosses,long
	bars[POSTS].CastShadow=true
end
-- What does not move: the rail, the iron on the floor, a post at each side and the keep that
-- the latch goes into.
local function frame(row,torn)
	local way,base=row.way,row.base
	local m=Instance.new("Model")
	m.Name="HallRail"
	local function put(name,size,at,color,material) part(m,name,size,color,material).CFrame=base*at end
	local span=way.span
	if torn then
		-- It has been pulled down at the far end, and hangs.
		put("Rail",V(span*.42,.16,.22),C(span*.21,TALL-.02,0),IRON)
		put("Rail",V(span*.5,.16,.22),C(span*.42,TALL-.02,0)*A(0,.16,-.24)*C(span*.25,0,0),RUST)
	else put("Rail",V(span,.16,.22),C(span*.5,TALL-.02,0),IRON) end
	put("Track",V(span,.05,.2),C(span*.5,.025,0),DARK,M.Metal)
	for _,x in {.07,span-.07} do put("Jamb iron",V(.12,TALL,.24),C(x,TALL*.5,0),IRON) end
	put("Keep",V(.1,.5,.32),C(span-.17,3.35,0),WORN,M.Metal)
	for _,y in {1.4,5,8.4} do put("Hinge",V(.22,.3,.3),C(.16,y,0),DARK,M.Metal) end
	return m
end

-- The uprights lean further the further they are from the hinges, and the crosses that are
-- left join whatever is still beside them.
local function wreck(row)
	local m=Instance.new("Model")
	m.Name="HallTorn"
	local parts={}
	local function put(name,size,at,color,material)
		local p=part(m,name,size,color,material)
		table.insert(parts,{part=p,at=at})
		return p
	end
	-- Into the hall is +Z for some of them and -Z for others.
	local inward=if row.base.ZVector:Dot(row.way.out)>0 then -1 else 1
	local spots={}
	for i=1,7 do
		local k=(i-1)/6
		local x=.2+.16*(i-1)+1.9*k^1.7
		local z=inward*(.1+3.3*k^1.55)
		local sag=1.15*k^1.4
		local lean=inward*(.06+.34*k)
		local cf=C(x,(HIGH+LOW)*.5-sag,z)*A(lean,0,-.20*k-.05*sin(i*2.1))
		spots[i]=cf
		put(if i==7 then "Leading bar" else "Upright",V(if i==7 then .16 else .085,HIGH-LOW-.5*k,if i==7 then .13 else .085),cf,if i==7 then WORN elseif i%3==0 then RUST else IRON).CastShadow=true
	end
	for i=1,6 do
		for r=-1,1 do
			-- Some have let go at one end and hang from the other.
			local gone=(i*5+r*3)%7
			if gone==1 then continue end
			local one,two=spots[i]*V(0,r*2.7-1.3,0),spots[i+1]*V(0,r*2.7+1.3,0)
			if gone==2 then two=one+V(.35,-2.4,inward*.4) end
			local to=two-one
			put("Cross",V(.075,.03,to.Magnitude),CFrame.lookAt(one:Lerp(two,.5),two,if abs(to.Unit.Y)>.95 then X else UP),if gone==3 then RUST else IRON)
		end
	end
	-- What came off it lies where it fell: inside.
	for i,at in {{3.9,2.1,.5,2.6},{5.2,3.4,-.9,3.1},{4.6,1.3,1.9,1.5}} do
		put("Fallen bar",V(.085,.085,at[4]),C(at[1],.06+.03*i,inward*at[2])*A(0,at[3],0),if i==2 then RUST else IRON)
	end
	return m,parts
end

function View.new(ctx)
	local folder=Instance.new("Folder")
	folder.Name="BlackoutHall"
	folder.Parent=workspace
	local self=setmetatable({ctx=ctx,folder=folder,clock=0,rows={},shook=0,sway=-99},View)
	for i,way in WAYS do self.rows[i]={way=way,handle="HallGate"..i,base=basis(way),at=0} end
	return self
end

-- Where it is ---------------------------------------------------------------------------------
local function handle(self,name)
	local folder=self.ctx.world:FindFirstChild("Handles")
	return folder and folder:FindFirstChild(name)
end
-- How far across it is, 0 to 1, and whether that is my own hand's doing. With nobody on it
-- it is where the server says.
local function reading(self,row,gates)
	local shut=gates.shut and gates.shut[row.way.id]==true
	local h=handle(self,row.handle)
	if not h or h:GetAttribute("Kind")~="Haul" then return if shut then 1 else 0,false end
	local hands=self.ctx.haulView
	local known=hands and hands.ids and hands.ids[row.handle]
	local at,mine=h:GetAttribute("At") or 0,false
	if known and known.handle==h and known.at then at,mine=known.at,known.mine==true end
	return if h:GetAttribute("Closing") then at else 1-at,mine
end

local function draw(self,row,shake)
	local way=row.way
	local w=wide(way,row.at)
	local key=row.at*1000+shake.x*37+shake.z*91
	if row.drawn==key then return end
	row.drawn=key
	local rise=sqrt(max(.01,row.long*row.long-w*w))
	local turn=atan2(w,rise)
	local base=row.base
	local parts,frames={},{}
	local step=(HIGH-LOW)/ROWS
	for i,p in row.bars do
		local s=.12+w*(i-1)
		-- It is held at both ends. The middle of it goes furthest.
		local belly=sin(pi*clamp(s/way.span,0,1))
		parts[i]=p
		frames[i]=base*C(s+shake.x*.4*belly,(HIGH+LOW)*.5,shake.z*belly)*A(shake.z*.012*belly,0,shake.x*.02)
	end
	for _,cross in row.crosses do
		local s=.12+w*(cross.i-.5)
		local belly=sin(pi*clamp(s/way.span,0,1))
		table.insert(parts,cross.part)
		table.insert(frames,base*C(s+shake.x*.4*belly,LOW+step*(cross.r-.5),cross.side*.045+shake.z*belly)*A(0,0,cross.side*turn))
	end
	workspace:BulkMoveTo(parts,frames,Enum.BulkMoveMode.FireCFrameChanged)
end
local function hang(self,row)
	local t=self.clock-self.sway
	-- He has come through it, and it goes on moving for a while.
	local angle=if t<5 and not self.ctx.settings.reduced then .16*exp(-t*.9)*sin(t*4.6) else 0
	if row.angle==angle then return end
	row.angle=angle
	local at=row.base*A(0,angle,0)
	local parts,frames={},{}
	for i,p in row.pieces do
		parts[i]=p.part
		-- What lies on the floor lies there.
		frames[i]=(if p.part.Name=="Fallen bar" then row.base else at)*p.at
	end
	workspace:BulkMoveTo(parts,frames,Enum.BulkMoveMode.FireCFrameChanged)
end

-- Sound ---------------------------------------------------------------------------------------
local function play(self,key,pos,amount,pitch,delay)
	local dread=self.ctx.dread
	if dread and dread.foley and pos then dread:foley(key,pos,amount,pitch,delay) end
end
local function record(self,name,pos,radius,amount,pitch,offset,seconds)
	local mix=self.ctx.audio and self.ctx.audio.mix
	if not mix or not mix.record or not pos then return false end
	return (mix:record(name,pos,radius,amount,pitch,2,offset,seconds))
end
local function middle(way) return way.at+UP*4 end

-- Somebody has both hands in the mesh, from outside, and wants to know if it gives. One row of
-- blows that is not even, and then nothing at all.
local function shaken(self,gates,now)
	local s=gates.shake
	if not s or not s.at then return nil,0,0 end
	local t=now-s.at
	if t<0 or t>(s.seconds or 3)+.6 then return nil,0,0 end
	if self.trying~=s.at then self.trying,self.shook=s.at,0 end
	local row
	for _,r in self.rows do if r.way.id==s.id then row=r end end
	if not row then return nil,0,0 end
	local n=self.shook+1
	-- Whoever comes back into it late does not hear all of them at once.
	while SHAKES[n] and t>=SHAKES[n]+.5 do n+=1 end
	if SHAKES[n] and t>=SHAKES[n] then
		local at=middle(row.way)
		if not record(self,"b_chain_loose",at,130,.55+.06*n,.78+.03*(n%3),.3*n,.6) then play(self,"Links",at,.8,.8) end
		play(self,"Mesh",at,1.05,.72+.05*(n%3))
		play(self,"Clang",at,.42,.5+.04*(n%2),.03)
		n+=1
	end
	self.shook=n-1
	local pull=0
	for _,from in SHAKES do
		local age=t-from
		if age>=0 and age<1 then pull+=exp(-age*5)*cos(age*31) end
	end
	local calm=if self.ctx.settings.reduced then .3 else 1
	return row,(.17*pull+.03*noise(t*9,2.2))*calm*(1-ease((t-(s.seconds or 3))/.6)),.35*pull*calm
end

function View:step(dt)
	dt=clamp(dt,0,.25)
	self.clock+=dt
	local ctx=self.ctx
	local s=ctx.state
	local night=s and s.night
	local gates=night and night.hallgates
	local camera=workspace.CurrentCamera
	if not gates or s.phase~="Active" or not camera then self:hide() return end
	if self.torn~=gates.torn or self.epoch~=s.epoch then
		self.torn,self.epoch=gates.torn,s.epoch
		self:clear()
	end
	local eye=camera.CFrame.Position
	local tried,push,along=shaken(self,gates,ctx.now())
	for _,row in self.rows do
		local seen=(row.way.at-eye).Magnitude<FAR
		local parent=if seen then self.folder else nil
		if seen and not row.rail then
			row.rail=frame(row,row.way.id==gates.torn)
			if row.way.id==gates.torn then row.model,row.pieces=wreck(row) else lattice(row) end
			row.at=reading(self,row,gates)
		end
		if row.rail and row.rail.Parent~=parent then
			row.rail.Parent,row.model.Parent=parent,parent
			row.drawn,row.angle=nil,nil
		end
		if not seen then continue end
		if row.pieces then hang(self,row) continue end
		local to,mine=reading(self,row,gates)
		local gap=to-row.at
		if mine or abs(gap)<.002 or ctx.settings.reduced then row.at=to
		else
			-- He does not slide it. He puts it aside.
			row.at+=clamp(gap*(1-exp(-dt*12)),-dt*3.2,dt*3.2)
		end
		local moved=abs(gap)>.0005
		if moved and self.clock>=(row.nextSlide or 0) then
			-- What it runs on is dry. This is the sound of it going, for everybody in the hall.
			row.nextSlide=self.clock+2.1
			record(self,"b_gate_slide",middle(row.way),58,if mine then .3 else .22,.94,.2,2.3)
		end
		draw(self,row,if row==tried then {x=along,z=push} else {x=0,z=0})
	end
end

-- What the server says as it happens -------------------------------------------------------------
function View:cue(kind,pos,detail,epoch)
	local s=self.ctx.state
	if not s or not pos or epoch and s.epoch and epoch<s.epoch then return end
	if kind=="HallGate" then
		local _,what=string.match(detail or "","^(%w+)/(%w+)$")
		if what=="Shut" then
			play(self,"Slam",pos,.55,1.15)
			play(self,"Pawl",pos,.9,.7,.05)
			play(self,"Links",pos,.35,.9,.08)
		elseif what=="Open" then
			play(self,"Pawl",pos,.9,.86)
			play(self,"Creak",pos,.4,.8,.06)
		elseif what=="Back" then play(self,"Clang",pos,.5,.66)
		elseif what=="Aside" then
			-- Nobody had latched it.
			play(self,"Mesh",pos,1,.7)
			play(self,"Slam",pos,.9,.85,.12)
		end
	elseif kind=="HallThrough" then
		self.sway=self.clock
		play(self,"Creak",pos,.9,.55)
		play(self,"Mesh",pos,.5,.6,.2)
		play(self,"Bones",pos,.8,.6,.35)
	end
end

function View:hide()
	for _,row in self.rows do
		if row.rail and row.rail.Parent then row.rail.Parent,row.model.Parent=nil,nil row.drawn,row.angle=nil,nil end
	end
end
function View:clear()
	for _,row in self.rows do
		if row.rail then row.rail:Destroy() row.model:Destroy() end
		row.rail,row.model,row.bars,row.crosses,row.pieces,row.drawn,row.angle=nil,nil,nil,nil,nil,nil,nil
	end
end
function View:destroy()
	self:clear()
	self.folder:Destroy()
end
return View
