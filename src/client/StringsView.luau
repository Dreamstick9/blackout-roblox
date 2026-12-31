--!nonstrict
-- Two strings with five tins on each, and the bent nails that they hang on. The server says
-- where each of them is, in night.strings, and the nails are where the handles say.
--
-- They are never quite still. Whoever goes into one sends it swinging, and it knocks. When he
-- does, the whole building hears it, wherever anybody is. The handle on a nail is only there
-- for somebody with a string in a pocket: for everybody else it is a nail.
--
-- Plain parts. Whoever sculpts them finds "Tin string" 1 and 2, "Tin" 1 to 5 in each, and
-- "Bent nail". The cord is drawn anew whenever it moves and is nobody's model.
local View={}
View.__index=View
local V,C,A,RGB=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local M=Enum.Material
local UP,FLAT=Vector3.yAxis,V(1,0,1)
local pi,sin,cos,exp,max,min,clamp,rad=math.pi,math.sin,math.cos,math.exp,math.max,math.min,math.clamp,math.rad
local PIECES,TINS=12,5
-- How far down the middle of it hangs, and where along it the tins are tied: in twos, so
-- that they touch, and the one in the middle.
local SAG=.12
local KNOTS={.2,.262,.5,.738,.8}
local TALL,WIDE=.46,.34
local SEEN,NAILED,AWAKE=80,60,34
local CORD,STEEL,RUST=RGB(112,101,78),RGB(120,122,116),RGB(92,62,40)
local PAINT={RGB(94,52,38),RGB(70,78,52),RGB(112,92,50),RGB(62,74,80),RGB(122,112,92)}

local function piece(parent,name,size,color,material,shape)
	local p=Instance.new("Part")
	p.Name,p.Size,p.Color,p.Material=name,size,color,material or M.Metal
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	if shape then p.Shape=shape end
	p.Parent=parent
	return p
end
-- Hung by a hole in the bottom of it, with the mouth down. at is the knot.
local ON=A(0,0,pi*.5)
local function tin(parent,i)
	local model=Instance.new("Model")
	model.Name="Tin"..i
	local set={model=model,home={}}
	local function ring(name,long,wide,y,color,material,shine)
		local p=piece(model,name,V(long,wide,wide),color,material,Enum.PartType.Cylinder)
		p.Reflectance=shine or 0
		set.home[p]=C(0,y,0)*ON
	end
	ring("Can",TALL,WIDE,-TALL*.5-.03,RGB(150,150,138),M.Metal,.16)
	ring("Label",TALL*.56,WIDE+.008,-TALL*.5-.02,PAINT[i],M.SmoothPlastic)
	ring("Seam",.03,WIDE+.02,-.045,STEEL,M.Metal,.2)
	ring("Seam",.03,WIDE+.02,-TALL-.015,STEEL,M.Metal,.2)
	-- Where it has knocked against the next one for years.
	ring("Rust",.05,WIDE+.012,-TALL+.09,RUST,M.CorrodedMetal)
	model.Parent=parent
	return set
end
local function string_(parent,i)
	local model=Instance.new("Model")
	model.Name="Tin string"..i
	local set={i=i,model=model,cord={},tins={},shake=0,since=-9,push=1}
	for k=1,PIECES do set.cord[k]=piece(model,"Cord",V(.028,.028,1),CORD,M.Fabric) end
	for k=1,TINS do set.tins[k]=tin(model,k) end
	model.Parent=parent
	return set
end

function View.new(ctx)
	local folder=Instance.new("Folder")
	folder.Name="Tin strings"
	return setmetatable({ctx=ctx,folder=folder,clock=0,sets={},nails={},far=true},View)
end

local function calm(self) return self.ctx.settings~=nil and self.ctx.settings.reduced==true end
local function handle(self,name)
	local handles=self.ctx.world:FindFirstChild("Handles")
	return handles and handles:FindFirstChild(name)
end
local function ends(self,id)
	local h=handle(self,"Nail_"..id)
	if not h then return nil end
	return h:GetAttribute("NailA"),h:GetAttribute("NailB")
end

local function spread(set,frames)
	for p,home in set.home do p.CFrame=frames*home end
end
-- Between two points, hanging through by sag, and out to the one side by lean in the middle.
local function hang(self,set,a,b,sag,lean,slack)
	local helmets={}
	if slack<.01 then
		for _,p in self.ctx.state.crew or {} do
			if not p.crouch or p.life~="Up" then continue end
			local player=game:GetService("Players"):GetPlayerByUserId(p.userId)
			local head=player and player.Character and player.Character:FindFirstChild("Head")
			if head and math.abs(head.Position.Y-a.Y)<3 then table.insert(helmets,head.Position) end
		end
	end
	local way=(b-a)*FLAT
	local out=if way.Magnitude>.05 then UP:Cross(way.Unit) else V(0,0,1)
	local function at(t)
		local bow=4*t*(1-t)
		local point=a:Lerp(b,t)-UP*(sag*bow*cos(lean))+out*(sag*2.2*bow*sin(lean))
		local lift=0
		for _,head in helmets do
			local distance=((head-point)*FLAT).Magnitude
			lift=max(lift,clamp(3-distance,0,1)*min(1,bow*3)*(head.Y+1.2-point.Y))
		end
		return point+UP*lift
	end
	local last=a
	for k=1,PIECES do
		local point=at(k/PIECES)
		local d=point-last
		local p=set.cord[k]
		if d.Magnitude>.01 then
			p.Size=V(.028,.028,d.Magnitude+.012)
			p.CFrame=CFrame.lookAt((last+point)*.5,point)
		end
		last=point
	end
	local yaw=CFrame.lookAt(V(),if way.Magnitude>.05 then way.Unit else V(0,0,1))
	for k,row in set.tins do
		local own=lean*(.7+.13*k)+sin(self.clock*(1.1+.17*k)+k*1.7)*(if calm(self) then 0 else rad(1.3))
		local along=slack*sin(self.clock*(7+k)+k)*rad(9)
		-- They hang down whatever the string does, and swing about it across the way.
		spread(row,C(at(KNOTS[k]))*yaw*A(along,0,own*1.6))
	end
end
-- What is left of it on the floor.
local function heap(set,at)
	local last=at+V(-1.1,.03,.2)
	for k=1,PIECES do
		local t=k/PIECES
		local point=at+V(-1.1+2.3*t,.03,.55*sin(t*9)+.2*cos(t*17))
		local d=point-last
		local p=set.cord[k]
		p.Size=V(.028,.028,max(.05,d.Magnitude))
		p.CFrame=CFrame.lookAt((last+point)*.5,point)
		last=point
	end
	for k,row in set.tins do
		local t=KNOTS[k]
		local point=at+V(-1.1+2.3*t,WIDE*.5,.55*sin(t*9)+.2*cos(t*17))
		-- On their sides, as they came down.
		spread(row,C(point)*A(0,k*1.9,0)*A(pi*.5,0,0)*C(0,TALL*.5,0))
	end
end

-- The nails that are near enough to be made out, and never taken away again.
local function nail(self,name,at,mid)
	local model=Instance.new("Model")
	model.Name="Bent nail"
	local into=(at-mid)*FLAT
	local base=CFrame.lookAt(at,at+(if into.Magnitude>.01 then into.Unit else V(0,0,-1)))
	local shaft=piece(model,"Shaft",V(.17,.045,.045),STEEL,M.CorrodedMetal,Enum.PartType.Cylinder)
	shaft.CFrame=base*C(0,0,.05)*A(0,pi*.5,0)
	local bend=piece(model,"Bend",V(.13,.045,.045),STEEL,M.CorrodedMetal,Enum.PartType.Cylinder)
	bend.CFrame=base*C(0,.045,.14)*A(0,0,pi*.5)
	model.Parent=self.folder
	self.nails[name]=model
end
local function nails(self,eye)
	local handles=self.ctx.world:FindFirstChild("Handles")
	for _,h in if handles then handles:GetChildren() else {} do
		local id=string.match(h.Name,"^Nail_(%w+)$")
		if not id or self.nails[id.."A"] then continue end
		local a,b=h:GetAttribute("NailA"),h:GetAttribute("NailB")
		if not a or not b or (a-eye).Magnitude>NAILED then continue end
		nail(self,id.."A",a,(a+b)*.5)
		nail(self,id.."B",b,(a+b)*.5)
	end
end

-- Whoever has none in a pocket has nothing to do at a nail, and whoever has one has no use
-- for the other. Only this screen is told.
local function offers(self,mine)
	local handles=self.ctx.world:FindFirstChild("Handles")
	for _,h in if handles then handles:GetChildren() else {} do
		if h:GetAttribute("Kind")~="Haul" then continue end
		local hidden
		if string.match(h.Name,"^Nail_") then hidden=not mine
		elseif string.match(h.Name,"^String%d$") then hidden=mine
		else continue end
		if h:GetAttribute("Proof")~=hidden then h:SetAttribute("Proof",hidden) end
	end
end

-- Sound ---------------------------------------------------------------------------------------
local function knock(self,at,far,amount,pitch)
	local mix=self.ctx.audio and self.ctx.audio.mix
	if mix and mix.shot then mix:shot("Can",at,far,amount,pitch,2,"effects") end
end
-- One after the other, for as long as they go on.
local function later(self,seconds,work) table.insert(self.due,{at=self.clock+seconds,work=work}) end
local function clatter(self,at,hard)
	for k=0,5 do
		later(self,k*.085+.02*(k%2),function() knock(self,at+V(.6*(k%3)-.6,0,0),58,hard*(.8-.11*k),1.05+.13*(k%4)) end)
	end
end
-- Down there somewhere. From another part of the building it is quiet and dull, and it is
-- still the same thing: nobody has to be near it to know that it was that.
local EARSHOT=92
local function alarm(self,at)
	local camera=workspace.CurrentCamera
	local dread=self.ctx.dread
	if not camera then return end
	local eye=camera.CFrame.Position
	local d=at-eye
	local point=if d.Magnitude>EARSHOT then eye+d.Unit*EARSHOT else at
	local played=false
	if dread and dread.place and dread.rack then
		for k,row in {{0,1,.92},{.16,.85,1.12},{.29,.9,.84},{.52,.6,1.2},{.83,.5,.95},{1.3,.35,.8}} do
			local spot=dread:place(point,true)
			local name=if dread.rack:has("b_can_kick") then "b_can_kick" else "Clang"
			if dread.rack:play(name,spot,row[2]*1.25,row[3]*(if name=="Clang" then 1.7 else 1),row[1]) then played=true end
		end
	end
	if not played then
		for k=0,4 do later(self,k*.17,function() knock(self,at,230,.9-.12*k,.86+.12*(k%3)) end) end
	end
end

-- Every frame -----------------------------------------------------------------------------------
local function away(self)
	if self.folder.Parent then self.folder.Parent=nil end
end
local function where(self,id)
	local a,b=ends(self,id)
	if a and b then return a,b end
	return nil
end
local function draw(self,set,text,eye,dt)
	local kind,rest=string.match(text or "","^(%a+) (.+)$")
	local a,b,at
	local views=self.ctx.haulView and self.ctx.haulView.ids
	local slack=0
	if kind=="Up" then
		a,b=where(self,rest)
		local row=views and views["String"..set.i]
		local off=row and row.at or 0
		if a and off>0 then
			-- The end that is nearer to whoever has hold of it comes off first.
			if (b-eye).Magnitude<(a-eye).Magnitude then a,b=b,a end
			a=a:Lerp((a+b)*.5-UP*1.3,off*.85)
		end
	elseif kind=="Pocket" then
		-- On its way up: out of the pocket, onto the one nail and over to the other.
		for id,row in views or {} do
			local name=string.match(id,"^Nail_(%w+)$")
			local h=name and handle(self,id)
			if not h or not (row.at and row.at>0) or tostring(h:GetAttribute("Held"))~=rest then continue end
			local one,two=where(self,name)
			if not one then continue end
			if (h.CFrame.Position-two).Magnitude<(h.CFrame.Position-one).Magnitude then one,two=two,one end
			a=one
			b=one:Lerp(two,clamp(row.at*1.05,.08,1))
			slack=1-row.at
		end
	elseif kind=="Floor" then
		local x,y,z=string.match(rest,"(%S+) (%S+) (%S+)")
		at=x and V(tonumber(x),tonumber(y),tonumber(z))
	end
	local middle=if a then (a+b)*.5 else at
	if not middle or (middle-eye).Magnitude>SEEN then
		if set.model.Parent then set.model.Parent=nil end
		set.shown=nil
		return
	end
	if not set.model.Parent then set.model.Parent=self.folder end
	if at then
		if set.shown~=text then set.shown=text heap(set,at) end
		return
	end
	local age=self.clock-set.since
	local swing=set.shake*exp(-age*1.15)
	-- Far away and at rest it is only looked after now and then.
	if swing<.01 and set.shown==text and slack==0 and (middle-eye).Magnitude>AWAKE and self.clock<(set.next or 0) then return end
	set.next,set.shown=self.clock+.2,text
	local idle=if calm(self) then 0 else rad(1.6)*sin(self.clock*.9+set.i*2)
	local span=((b-a)*FLAT).Magnitude
	hang(self,set,a,b,SAG+slack*max(0,1.5-span*.08),idle+(if calm(self) then .4 else 1)*swing*set.push*sin(age*6.1),slack+swing*.6)
end

function View:step(dt)
	local s=self.ctx.state
	if not s or s.phase~="Active" then self.due=nil end
	if s and s.paused and s.phase=="Active" then return end
	self.clock+=dt
	self.due=self.due or {}
	for i=#self.due,1,-1 do
		local row=self.due[i]
		if self.clock>=row.at then table.remove(self.due,i) row.work() end
	end
	local ctx=self.ctx
	local list=s and s.phase=="Active" and s.night and s.night.strings
	local camera=workspace.CurrentCamera
	if not list or not camera or ctx.climb and ctx.climb.on then away(self) return end
	if not self.folder.Parent then self.folder.Parent=workspace end
	local eye=camera.CFrame.Position
	local me=ctx.me
	local mine=false
	for i=1,2 do
		if me and list[i]=="Pocket "..tostring(me.slot) then mine=true end
		local set=self.sets[i]
		if not set then set=string_(self.folder,i) self.sets[i]=set end
		draw(self,set,list[i],eye,dt)
	end
	offers(self,mine)
	if self.clock>=(self.nextNails or 0) then
		self.nextNails=self.clock+.5
		nails(self,eye)
	end
	-- One knocks against the next as whoever has it walks. Nobody but them hears that.
	if mine and me and me.life=="Up" then
		local character=ctx.player and ctx.player.Character
		local root=character and character:FindFirstChild("HumanoidRootPart")
		local at=root and root.Position
		if at and self.walked and (at-self.walked).Magnitude<6 then self.trod=(self.trod or 0)+(at-self.walked).Magnitude end
		self.walked=at
		if (self.trod or 0)>9 then self.trod=0 knock(self,nil,8,.07,1.5+.2*sin(self.clock*5)) end
	else self.walked,self.trod=nil,0 end
end

function View:cue(kind,pos,detail)
	if kind:sub(1,6)~="String" or not pos then return end
	self.due=self.due or {}
	local i=tonumber(string.match(tostring(detail),"^%d"))
	local set=self.sets[i or 0]
	if kind=="StringRing" then
		if set then
			local camera=workspace.CurrentCamera
			set.shake,set.since=1.1,self.clock
			set.push=if camera and camera.CFrame.LookVector.X+camera.CFrame.LookVector.Z<0 then -1 else 1
		end
		clatter(self,pos,.95)
	elseif kind=="StringHim" then alarm(self,pos)
	elseif kind=="StringHung" then
		if set then set.shake,set.since=.35,self.clock end
		knock(self,pos,22,.24,1.25)
		later(self,.21,function() knock(self,pos,22,.13,1.5) end)
	elseif kind=="StringDown" then
		knock(self,pos,20,.2,1.35)
		later(self,.12,function() knock(self,pos,20,.12,1.1) end)
	end
end

function View:destroy()
	self.folder:Destroy()
	for _,set in self.sets do if not set.model.Parent then set.model:Destroy() end end
	table.clear(self.sets)
	table.clear(self.nails)
	self.due={}
end

return View
