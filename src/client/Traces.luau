-- What the day shift left behind. Drawn once per client, never replicated and
-- never solid. Nothing here glows: the ink only comes up in a torch or in a
-- fed room, so the building has to be read, and reading costs battery.
local Traces={}
Traces.__index=Traces
local V,C,A,RGB,M=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB,Enum.Material
local rad=math.rad

-- They signed the rota themselves. Marsh crossed them off.
local signatures={Marsh="PermanentMarker",Dee="SpecialElite",Hollis="PatrickHand",Reyes="IndieFlower",Pike="Bangers"}
Traces.signatures=signatures
local hands={
	Paint={font="PermanentMarker",ink=RGB(72,20,14),fade=.06,rough=5.2,drip=true},
	Marker={font="PermanentMarker",ink=RGB(13,14,16),fade=.1,rough=3.4},
	Pencil={font="IndieFlower",ink=RGB(22,24,30),fade=.12,rough=2.4},
	Chalk={font="IndieFlower",ink=RGB(205,204,190),fade=.22,rough=3},
}
-- Walls: the point on the finished surface, the way it faces, width, height,
-- hand, letter height, lean in degrees, then the lines.
-- Facing is a compass angle: 0 looks to +Z, 90 to +X.
Traces.walls={
	-- First thing past the lift sill, square in the beam.
	{"Blind",V(-71,20.6,24),180,9,2.2,"Paint",1.7,-2.2,{"IT CAN'T SEE"}},
	{"Hears",V(-71.5,18.1,24),180,5,1.3,"Marker",.98,1.4,{"it hears you"}},
	{"Lift20",V(-107,18.3,-7.895),0,5,2,"Marker",.68,-1.1,{"twenty seconds"},tally=20,by="Marsh"},
	{"LiftDark",V(-107,18.3,11.895),180,5,2,"Chalk",.92,1.3,{"when the lights go","listen for it"}},
	{"BayDoor",V(-68,18.6,-24),0,4,1.6,"Pencil",.94,-2,{"go quiet"}},
	-- The walk down to Storage.
	{"Breath",V(-71,18.2,-34.5),-90,7,1.8,"Paint",1.12,1.2,{"HOLD YOUR BREATH"}},
	{"Passed",V(-71,13.4,-74),-90,6,1.6,"Pencil",.86,-1.4,{"it went right past me"},by="Reyes"},
	{"StayLit",V(-83,13.2,-74.5),90,6,1.6,"Marker",.96,1.8,{"stay in the light"}},
	{"WontCome",V(-63.1,12.6,-124),0,3.9,2.2,"Marker",.94,-1.6,{"it won't","come in"}},
	{"Eight",V(22.5,18.5,-107),0,4,1.4,"Marker",.86,-2.4,{"count to eight"}},
	{"Engine",V(51,13.5,-104),90,5,1.6,"Paint",1.02,1.1,{"IT COMES","WHEN IT RUNS"},pitch=.8},
	{"Throw",V(-.5,7,39),0,4.8,1.8,"Marker",.86,1.7,{"throw something.","then go"}},
	{"Walk",V(25,7,-26),0,7,2,"Paint",1.6,-1.5,{"DON'T RUN"}},
	{"Days",V(-14,8,26),180,5,1.6,"Chalk",.72,1,{"still here"},tally=9},
	{"Ear",V(56,7.4,-16),90,3.4,1.4,"Pencil",.68,-2.2,{"it put its ear","to the door"}},
	{"Voices",V(-80.5,6.8,112),180,6,2.3,"Paint",1.02,1.4,{"IT USED","OUR VOICES"},pitch=.82},
	{"Answer",V(-93,7,91.5),90,4,1.2,"Marker",.8,-1.8,{"don't answer it"},by="Pike"},
	{"Names",V(42.8,18.2,-39),-90,4.4,3.6,"Pencil",.72,.8,{"Marsh","Dee","Hollis","Reyes","Pike"},struck=5,
		roles={"Foreman","Security","Fitter","Technician","Labourer"}},
	-- What is waiting for whoever gets that far, from somebody who had seen it. Outside
	-- the engine, on the way down from the lab, at the foot of the ramp and at the top.
	{"Dee",V(64,11.5,-79.9),-90,5.8,2,"Marker",.86,-1.3,{"Dee is still talking","in Security"}},
	{"Cage",V(6,17.4,-57.2),-90,5.8,2,"Paint",.86,1.4,{"we built it a cage","in the hall"},by="Hollis"},
	{"Asleep",V(82,6.7,24),-90,6,1.4,"Pencil",.9,-1.6,{"he sleeps in Medical"}},
	{"Heat",V(82,18.6,51.8),-90,7,1.6,"Paint",1,1.2,{"IT FEELS THE HEAT"}},
	{"Without",V(-46,12.2,9),180,5,1.4,"Pencil",.9,2.1,{"go up without me"},by="Dee"},
}
-- What is written small, for whoever stands in front of the thing it is about. The same
-- rows. card is the colour of what it is written on, .02 thick and behind the point, and
-- without one it is on the thing itself. rubbed is one more stroke that somebody has
-- wiped away again.
local tape,kraft=RGB(168,158,132),RGB(141,113,76)
Traces.notes={
	-- On the bumper ribs just below the rider dial.
	{"OnTop",V(-98.108,14.65,10.62),90,1.9,1.2,"Pencil",.25,-1.2,{"one, and nobody in?","He's on top. He won't","come down while it's lit.","Hollis"},by="Hollis",card=tape,pitch=1.02},
	-- Inside the car, between the two folds beside the dispatch controls.
	{"RideIt",V(-101.26,17.75,11.875),180,2.05,1.4,"Paint",.5,1.1,{"DO NOT","LET HIM","RIDE IT"},card=kraft,pitch=.9},
	-- On the first panel, between its dial and the seam with the second.
	{"Beats",V(68.11,13.17,-121.18),0,.66,.9,"Chalk",.6,1.5,{},tally=3,rubbed=true},
	-- On the strap where the set that she carries about used to hang.
	{"Portable",V(-91.3,1.92,104.75),90,.98,.56,"Pencil",.21,-3,{"PORTABLE.","DEE HAS IT."},by="Reyes",card=kraft},
}
-- And the strap itself, in the frame of the stand that the set is on.
Traces.strap=V(-91.34,2.42,104.75)
-- Marks that are not writing. Floors give a heading along the longer side.
Traces.stains={
	{"BayDrag",V(-91.5,12.5,3.5),82,3,6,"Drag"},
	{"WalkPool",V(-80.4,6,-71.4),20,2.6,2.6,"Pool"},
	{"StorageDrag",V(-63.5,6,-97.5),205,3,4,"Drag"},
	{"LabPool",V(1.5,12.5,-75),70,2.4,3,"Pool"},
	{"HallDrag",V(5,0,-9.5),252,3,6,"Drag"},
	{"WorksPool",V(80.5,0,8),140,2.8,2.8,"Pool"},
	{"MedDrag",V(72.5,12.5,72.5),12,2.6,3.6,"Drag"},
	{"GuardPool",V(-70,0,88),310,2.6,3,"Pool"},
	{"Prints",V(38,12.5,-35.5),4,3.2,6,"Prints"},
}
Traces.smears={
	{"BayHand",V(-68,15.4,-24),0,2.2,1.4,"Hand"},
	{"WalkHand",V(-71,16.4,-39),-90,2.4,1.5,"Hand"},
	{"HallHand",V(20.4,6.6,26),180,2.4,1.5,"Hand"},
	{"ShaftHand",V(-86,7,62),90,2.6,1.6,"Hand"},
}
-- Dropped things. Each stands on a floor point with a heading.
Traces.props={
	{"Torch",V(-79.4,6,-69.6),292},
	{"Hat",V(-81.3,6,-68.6),35,RGB(178,140,52),"Dee"},
	{"Hat",V(-60.5,6,-101.2),120,RGB(176,170,148),"Hollis"},
	{"Boot",V(8.6,0,-8.4),215},
	{"Chair",V(-12,0,64),64},
	{"Chair",V(-66,0,103.2),198},
	{"Hat",V(83.6,0,9.6),260,RGB(172,132,46),"Pike"},
	{"Hat",V(2.7,12.5,-73.4),30,RGB(146,96,60),"Reyes"},
}

function Traces.frame(row)
	return C(row[2])*A(0,rad(row[3]),0)
end
-- Front is -Z. A wall mark looks into the room. A sheet on a top face reads
-- from its own -X, so a floor mark is turned to run along its heading.
function Traces.wall(row)
	return Traces.frame(row)*A(0,math.pi,0)
end
function Traces.floor(row)
	return Traces.frame(row)*A(0,-math.pi/2,0)
end

local function sheet(folder,name,cf,w,h,face,density,range)
	local p=Instance.new("Part")
	p.Name=name
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
	p.Transparency=1
	p.Size=if face==Enum.NormalId.Top then V(h,.02,w) else V(w,h,.02)
	p.CFrame=cf
	local ui=Instance.new("SurfaceGui")
	ui.Name="Mark"
	ui.Face=face
	ui.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud
	ui.PixelsPerStud=density
	ui.LightInfluence=1
	ui.MaxDistance=range
	ui.ZOffset=1
	ui.ClipsDescendants=true
	ui.Parent=p
	p.Parent=folder
	return ui
end
local function stroke(parent,x,y,w,h,turn,colour,fade,round)
	local f=Instance.new("Frame")
	f.AnchorPoint=Vector2.new(.5,.5)
	f.BorderSizePixel=0
	f.BackgroundColor3=colour
	f.BackgroundTransparency=fade
	f.Position=UDim2.fromOffset(x,y)
	f.Size=UDim2.fromOffset(w,h)
	f.Rotation=turn
	if round then
		local c=Instance.new("UICorner")
		c.CornerRadius=UDim.new(round,0)
		c.Parent=f
	end
	f.Parent=parent
	return f
end
-- Fades along its own length: full at the top, gone at the bottom.
local function trail(parent,x,y,w,h,turn,colour,from,to)
	local f=stroke(parent,x,y,w,h,turn,colour,0,.5)
	local g=Instance.new("UIGradient")
	g.Rotation=90
	g.Transparency=NumberSequence.new({
		NumberSequenceKeypoint.new(0,from),NumberSequenceKeypoint.new(.55,from+(to-from)*.45),NumberSequenceKeypoint.new(1,to)})
	g.Parent=f
	return f
end

-- Advance of each letter as a share of its height. Close enough that a
-- shaking hand accounts for the rest.
local narrow={["'"]=.2,["."]=.24,[" "]=.36,i=.27,l=.27,I=.3,t=.4,f=.4,r=.42,j=.34,s=.43,c=.44,e=.47,
	E=.52,F=.5,L=.5,S=.54,T=.56,R=.6,B=.6,C=.6,m=.8,w=.72,M=.86,W=.9,N=.68,O=.68,D=.64,U=.64,A=.64,H=.66,V=.62,Y=.6}
local function advance(ch,font)
	local k=narrow[ch] or (if ch:match("%u") then .6 else .5)
	return if font=="IndieFlower" then k*.8 else k*.9
end
local function span(text,font)
	local n=0
	for ch in text:gmatch(".") do n+=advance(ch,font) end
	return n
end
local function faceFor(row,line)
	return signatures[line] or signatures[row.by] or hands[row[6]].font
end
function Traces.measure(row)
	local wide=0
	for _,line in row[9] do wide=math.max(wide,span(line,faceFor(row,line))*row[7]) end
	-- Whoever wrote it could see where the wall ended.
	local size=row[7]*math.min(1,row[4]*.93/wide)
	return wide*size/row[7],size*(1+(#row[9]-1)*(row.pitch or .92))+(if row.tally then size*1.05 else 0),size
end

function Traces.crossed(act) return math.clamp((act or 1)-1,0,5) end

local function write(ui,row,density,cuts)
	local hand=hands[row[6]]
	local rng=Random.new(#row[1]*977+math.floor(row[2].X*13+row[2].Z*7))
	local _,block,size=Traces.measure(row)
	local tall=size*density
	local cx,cy=row[4]*density*.5,row[5]*density*.5
	local base=Instance.new("Frame")
	if row.roles then cx*=.54 end
	base.BackgroundTransparency=1
	base.Size=UDim2.fromScale(1,1)
	base.Rotation=row[8]
	base.Parent=ui
	local lines=row[9]
	local pitch=tall*(row.pitch or .92)
	local y=cy-block*density*.5+tall*.5
	for n,line in lines do
		local face=faceFor(row,line)
		local font=Enum.Font[face]
		local wide=span(line,face)*tall
		local x=cx-wide*.5+rng:NextNumber(-.05,.05)*tall
		local wander=rng:NextNumber(-.02,.02)
		for ch in line:gmatch(".") do
			local step=advance(ch,face)*tall
			if ch~=" " then
				local l=Instance.new("TextLabel")
				l.BackgroundTransparency=1
				l.AnchorPoint=Vector2.new(.5,.5)
				l.Size=UDim2.fromOffset(tall*1.4,tall*1.6)
				l.Position=UDim2.fromOffset(x+step*.5,y+rng:NextNumber(-.045,.045)*tall+(x-cx)*wander)
				l.Rotation=rng:NextNumber(-hand.rough,hand.rough)
				l.Font=font
				l.Text=ch
				l.TextSize=math.min(100,tall*rng:NextNumber(.95,1.08))
				l.TextColor3=hand.ink
				l.TextTransparency=hand.fade+rng:NextNumber(0,.12)
				l.Parent=base
				if hand.drip and rng:NextNumber()<.3 then
					local run=tall*rng:NextNumber(.25,.75)
					trail(base,x+step*rng:NextNumber(.3,.7),y+tall*.3+run*.5,math.max(2,tall*.035),run,0,hand.ink,.12,.9)
				end
			end
			x+=step
		end
		if row.struck and n<=row.struck then
			if row.roles then
				local job=Instance.new("TextLabel")
				job.BackgroundTransparency=1
				job.AnchorPoint=Vector2.new(0,.5)
				job.Position=UDim2.new(.56,0,0,y)
				job.Size=UDim2.new(.42,0,0,tall*.47)
				job.Text,job.Font,job.TextScaled=row.roles[n],Enum.Font.Code,true
				job.TextColor3,job.TextTransparency=hand.ink,hand.fade
				job.Parent=base
			end
			for _=1,if n==2 then 2 else 1 do
				local cut=stroke(base,cx+rng:NextNumber(-.1,.1)*tall,y+rng:NextNumber(0,.1)*tall,wide*rng:NextNumber(1.05,1.25),
					math.max(2,tall*.055),rng:NextNumber(-5,5),hand.ink,.08,.5)
				cut.Visible=false
				cuts[cut]=n
			end
		end
		y+=pitch
	end
	if row.tally then
		local gap,high=tall*.24,tall*.72
		local groups=math.ceil(row.tally/5)
		local x=cx-((row.tally+(if row.rubbed then 1 else 0))*gap+(groups-1)*gap*.9)*.5
		local first=x
		for i=1,row.tally do
			if i%5==0 then
				stroke(base,(first+x)*.5-gap*.5,y,high*1.15,math.max(2,tall*.06),-28+rng:NextNumber(-4,4),hand.ink,hand.fade,.5)
				x+=gap*1.5
				first=x
			else
				stroke(base,x,y+rng:NextNumber(-.05,.05)*tall,math.max(2,tall*.06),high*rng:NextNumber(.88,1.1),rng:NextNumber(-6,6),hand.ink,hand.fade,.5)
				x+=gap
			end
		end
		if row.rubbed then
			-- It is still there for whoever looks twice, in the middle of where the hand went.
			stroke(base,x,y,math.max(2,tall*.06),high,4,hand.ink,.8,.5)
			for i=-1,1 do stroke(base,x+i*gap*.32,y+i*high*.12,gap*.7,high*.5,24,hand.ink,.93,.5) end
		end
	end
end

local old=RGB(24,8,6)
local thin=RGB(38,15,10)

-- Three small pictures, painted once in memory: where it lay, where it was
-- pulled, and what walked away from there. Each returns how dark and how dry.
local noise,exp=math.noise,math.exp
local function step(x) x=math.clamp(x,0,1) return x*x*(3-2*x) end
local function capsule(x,y,ax,ay,bx,by)
	local dx,dy=bx-ax,by-ay
	local t=math.clamp(((x-ax)*dx+(y-ay)*dy)/(dx*dx+dy*dy),0,1)
	return math.sqrt((x-ax-dx*t)^2+(y-ay-dy*t)^2),t
end
local drops={{.72,-.58,.035},{.83,-.31,.022},{-.79,.5,.04},{-.62,.74,.024},{.3,.88,.03},{-.88,-.2,.02},{.1,-.93,.026},{.62,.72,.018}}
Traces.shades={Pool={96,96},Drag={64,128},Print={48,64}}
Traces.paint={}
-- Long dry, with a tide line where it stopped spreading.
function Traces.paint.Pool(u,v)
	local x,y=u*2-1,v*2-1
	local d=math.sqrt(x*x+y*y)
	local cx,cy=x/math.max(d,.001),y/math.max(d,.001)
	local reach=.68+.2*noise(cx*1.2+3.1,cy*1.2,.4)+.12*noise(cx*3.4,cy*3.4+7.7,1.9)
	local into=reach-d
	local wet=step(into/.05)
	local ring=exp(-((into-.05)/.045)^2)
	local dry=.5+.5*noise(x*3.3+9,y*3.3,.6)
	local a=wet*(.62+.2*dry)+ring*.2
	for _,q in drops do a=math.max(a,.72*step(1.6-math.sqrt((x-q[1])^2+(y-q[2])^2)/q[3])) end
	return a,1-wet*(1-ring)
end
-- Heels, and what was between them. It thins toward wherever they went.
function Traces.paint.Drag(u,v)
	local x=u-.5+.035*math.sin(v*4.2)+.02*noise(v*3,.2)
	local streak=noise(x*34,v*1.7,.3)+.6*noise(x*83,v*3.1,.8)
	local body=exp(-(x/.15)^2)*(.95-.35*v)
	local heel=math.max(exp(-((x-.27)/.035)^2),exp(-((x+.25)/.03)^2))*(.8-.3*v)
	local blot=1.2*exp(-((x/.24)^2+((v-.1)/.075)^2))
	local ends=step(v/.05)*step((1-v)/.4)*step((.5-math.abs(u-.5))/.06)
	return .84*step((math.max(body,heel,blot)+streak*.5-.34)*1.5)*ends,.25+.75*v
end
-- A palm, and fingers half as long again as they should be. The nails touch
-- the floor well before the hand does.
function Traces.paint.Print(u,v)
	local x,y=(u-.5)*1.5,(v-.5)*2
	local soft=.02+.02*noise(x*7,y*7,.5)
	local palm=math.sqrt(((x+.08*(y-.5))/.27)^2+((y-.53)/.27)^2)+.22*noise(x*4+5,y*4,.2)
	local hollow=math.sqrt(((x-.05)/.13)^2+((y-.47)/.19)^2)+.3*noise(x*6,y*6+3,.7)
	local a=.88*step((1.02-palm)*3.4)*(1-.62*step((1.1-hollow)*1.6))
	for f=1,5 do
		local lean=(f-3)*.17+(if f==5 then .5 else 0)
		local ax,ay=(f-3)*.115,if f==5 then .5 else .27+math.abs(f-2.5)*.03
		local long=if f==5 then .5 else .86-math.abs(f-2.6)*.09
		local bx,by=ax+math.sin(lean)*long,ay-math.cos(lean)*long
		local d,t=capsule(x,y,ax,ay,bx,by)
		-- Only the pads and the joints press. The rest is a faint line.
		local press=.34+.66*math.max(exp(-((t-.95)/.09)^2),exp(-((t-.52)/.08)^2),exp(-((t-.1)/.1)^2))
		a=math.max(a,press*step((.05+soft-d)/.03))
		local nail=capsule(x,y,bx+math.sin(lean)*.05,by-math.cos(lean)*.05,bx+math.sin(lean)*.16,by-math.cos(lean)*.16)
		a=math.max(a,.7*step((.014-nail)/.02))
	end
	return a*(.8+.3*noise(x*11,y*11,.9)),.4
end
local function pigment(name,rest)
	local wide,tall=table.unpack(Traces.shades[name])
	local data=buffer.create(wide*tall*4)
	local shade=Traces.paint[name]
	for j=0,tall-1 do
		for i=0,wide-1 do
			local a,dry=shade((i+.5)/wide,(j+.5)/tall)
			local c=old:Lerp(thin,math.clamp(dry,0,1))
			buffer.writeu32(data,(j*wide+i)*4,math.round(c.R*255)+256*math.round(c.G*255)+65536*math.round(c.B*255)
				+16777216*math.round(255*math.clamp(a,0,1)))
		end
		if j%8==7 then rest() end
	end
	return data,wide,tall
end
Traces.pigment=pigment
-- No room for a picture is not an error. The mark falls back to flat ink.
function Traces:picture(name)
	local made=self.images[name]
	if made~=nil then return made end
	self.images[name]=false
	local fine,content,images=pcall(function()
		local data,wide,tall=pigment(name,task.wait)
		if self.dead then return nil end
		local Canvases=require(script.Parent.Canvases)
		local images=assert(Canvases.take(name,{[name]={wide,tall}}),"no image memory")
		Canvases.fill(images[name],data,wide,tall)
		return Content.fromObject(images[name]),images
	end)
	if not fine or not content then return false end
	if self.dead then require(script.Parent.Canvases).give(name,images) return false end
	self.images[name]=content
	self.held[name]=images
	return content
end
local function show(ui,content,x,y,w,h,turn,fade)
	local l=Instance.new("ImageLabel")
	l.BackgroundTransparency=1
	l.AnchorPoint=Vector2.new(.5,.5)
	l.Position=UDim2.fromOffset(x,y)
	l.Size=UDim2.fromOffset(w,h)
	l.Rotation=turn
	l.ImageContent=content
	l.ImageTransparency=fade
	l.Parent=ui
end
local paintings={}
function paintings.Pool(self,ui,w,h,rng)
	local content=self:picture("Pool")
	if content then show(ui,content,w*.5,h*.5,w*.96,h*.96,rng:NextInteger(0,3)*90,0) return end
	local unit=math.min(w,h)
	for i=1,18 do
		local a,reach=i*2.399+rng:NextNumber(-.5,.5),math.sqrt(i/18)*.27*unit
		local size=unit*(.36-.2*i/18)*rng:NextNumber(.8,1.2)
		stroke(ui,w*.5+math.cos(a)*reach,h*.5+math.sin(a)*reach,size,size*.85,rng:NextNumber(0,180),old,0,1)
	end
end
function paintings.Drag(self,ui,w,h,rng)
	local content=self:picture("Drag")
	if content then show(ui,content,w*.5,h*.5,w,h,0,0) return end
	for lane=-1,1 do
		for _=1,if lane==0 then 5 else 3 do
			local wide=w*(if lane==0 then rng:NextNumber(.05,.14) else rng:NextNumber(.018,.045))
			trail(ui,w*(.5+lane*.15+rng:NextNumber(-.05,.05)),h*rng:NextNumber(.44,.54),wide,h*rng:NextNumber(.72,.92),
				rng:NextNumber(-2.4,2.4),if lane==0 then thin else old,rng:NextNumber(.3,.6),1)
		end
	end
end
-- Four fingers that held on for a while.
function paintings.Hand(_self,ui,w,h,rng)
	for i=0,3 do
		local x=w*(.3+i*.115)
		local top=h*(.16+math.abs(i-1.4)*.05)
		stroke(ui,x,top,w*.06,w*.075,0,old,.2,1)
		trail(ui,x+w*.05,top+h*.33,w*rng:NextNumber(.036,.05),h*rng:NextNumber(.55,.72),-8+rng:NextNumber(-2,2),thin,.2,1)
	end
	stroke(ui,w*.47,h*.5,w*.24,h*.22,-10,thin,.62,.6)
end
-- Both sides, in step, and nothing that looks like a foot.
function paintings.Prints(self,ui,w,h,rng)
	local content=self:picture("Print")
	if not content then return end
	local high=h*.27
	for i=0,4 do
		local side=if i%2==0 then -1 else 1
		show(ui,content,w*(.5+side*.2),h*(.86-i*.18),high*.75,high,side*7+rng:NextNumber(-4,4),.06+i*.11)
	end
end

local function block(folder,name,size,cf,colour,material,shape)
	local p=Instance.new("Part")
	p.Name=name
	p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery=true,false,false,false
	p.CastShadow=size.Magnitude>.5
	p.Size,p.CFrame,p.Color,p.Material=size,cf,colour,material or M.SmoothPlastic
	if shape then p.Shape=shape end
	p.TopSurface,p.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
	p.Parent=folder
	return p
end
local pole=A(0,0,math.pi/2)
local builders={}
local function lump(folder,name,size,cf,colour,material)
	local p=block(folder,name,size,cf,colour,material)
	local round=Instance.new("SpecialMesh")
	round.MeshType=Enum.MeshType.Sphere
	round.Parent=p
	return p
end
function builders.Hat(folder,cf,colour,owner)
	-- Rolled onto its rim and left there.
	local at=cf*C(0,.1,0)*A(.1,0,-.07)
	local worn=colour:Lerp(RGB(40,34,26),.22)
	lump(folder,"Shell",V(1.02,.92,1.22),at,colour,M.Plastic)
	block(folder,"Rim",V(.05,1.3,1.3),at*C(0,.03,-.04)*pole,worn,M.Plastic,Enum.PartType.Cylinder)
	local peak=block(folder,"Peak",V(.78,.045,.4),at*C(0,.02,-.66)*A(-.12,0,0),worn,M.Plastic)
	local ink=Instance.new("SurfaceGui")
	ink.Face,ink.LightInfluence,ink.MaxDistance=Enum.NormalId.Top,1,28
	ink.CanvasSize=Vector2.new(156,80)
	local name=Instance.new("TextLabel")
	name.Text,name.Font,name.TextSize=owner,Enum.Font[signatures[owner]],28
	name.TextColor3,name.BackgroundTransparency=RGB(24,20,18),1
	name.Size=UDim2.fromScale(1,.5)
	name.Parent=ink
	ink.Parent=peak
	for x=-1,1 do lump(folder,"Ridge",V(.1,.98-math.abs(x)*.08,1.12),at*C(x*.2,.012,0),worn,M.Plastic) end
	block(folder,"Split",V(.02,.26,.5),at*C(.4,.27,-.1)*A(0,.16,-.86),RGB(16,13,11))
	block(folder,"Lug",V(.2,.14,.07),at*C(0,.28,-.55)*A(-.5,0,0),RGB(24,26,25))
end
function builders.Boot(folder,cf)
	local hide,sole=RGB(40,31,24),RGB(18,17,16)
	local at=cf*C(0,.23,0)*A(0,0,math.pi/2-.05)
	block(folder,"Welt",V(.4,.09,.86),at*C(0,-.07,-.08),sole,M.Rubber)
	block(folder,"Heel",V(.4,.17,.32),at*C(0,-.1,.34),sole,M.Rubber)
	lump(folder,"Vamp",V(.46,.5,1.2),at*C(0,.1,-.12),hide,M.Leather)
	lump(folder,"Toe",V(.48,.42,.54),at*C(0,.09,-.48),hide:Lerp(RGB(70,60,48),.3),M.Leather)
	block(folder,"Shaft",V(.92,.46,.46),at*C(0,.52,.24)*A(-.08,0,0)*pole,hide,M.Leather,Enum.PartType.Cylinder)
	block(folder,"Collar",V(.1,.5,.5),at*C(0,.97,.2)*A(-.08,0,0)*pole,sole,M.Leather,Enum.PartType.Cylinder)
	block(folder,"Mouth",V(.02,.4,.4),at*C(0,1.024,.196)*A(-.08,0,0)*pole,RGB(8,7,6),M.SmoothPlastic,Enum.PartType.Cylinder)
	for i=0,3 do block(folder,"Lace",V(.2,.03,.04),at*C(0,.34+i*.15,-.02+i*.012)*A(0,0,.18*(i%2*2-1)),RGB(84,76,60),M.Fabric) end
end
function builders.Chair(folder,cf)
	local frame,seat=RGB(70,74,72),RGB(96,58,40)
	local at=cf*C(0,.79,0)*A(0,0,math.pi/2)*A(0,0,.02)
	block(folder,"Seat",V(1.5,.11,1.45),at*C(0,.12,0),seat,M.WoodPlanks)
	block(folder,"Rest",V(1.5,.72,.09),at*C(0,1.52,.76)*A(.12,0,0),seat,M.WoodPlanks)
	for _,x in {-1,1} do
		for _,z in {-1,1} do
			local leg=block(folder,"Leg",V(1.78,.1,.1),at*C(x*.66,-.78,z*.62)*pole,frame,M.Metal,Enum.PartType.Cylinder)
			leg.CastShadow=false
		end
		block(folder,"Post",V(1.8,.1,.1),at*C(x*.66,.98,.68)*A(.09,0,0)*pole,frame,M.Metal,Enum.PartType.Cylinder)
	end
end
function builders.Torch(folder,cf)
	local at=cf*C(0,.13,0)*A(0,math.pi/2,0)
	local coal=RGB(30,32,31)
	block(folder,"Barrel",V(.86,.2,.2),at,coal,M.Metal,Enum.PartType.Cylinder)
	block(folder,"Bezel",V(.24,.3,.3),at*C(-.5,.03,0),RGB(74,78,74),M.Metal,Enum.PartType.Cylinder)
	block(folder,"Crank",V(.05,.24,.08),at*C(.16,.1,.13),RGB(90,92,86),M.Metal)
	local lens=block(folder,"Lens",V(.02,.24,.24),at*C(-.626,.03,0),RGB(150,104,52),M.Neon,Enum.PartType.Cylinder)
	lens.CastShadow=false
	local light=Instance.new("SpotLight")
	light.Name="Ember"
	light.Color=RGB(226,150,78)
	light.Face=Enum.NormalId.Left
	light.Angle,light.Range,light.Brightness=78,13,.8
	light.Shadows=false
	light.Parent=lens
	return light,lens
end

local function build(self)
	local folder=self.folder
	local done=0
	local function rest()
		done+=1
		if done%3==0 then task.wait() end
		return not self.dead
	end
	for _,row in Traces.walls do
		local density=math.min(56,96/row[7])
		local ui=sheet(folder,row[1],Traces.wall(row)*C(0,0,-.022),row[4],row[5],Enum.NormalId.Front,density,72)
		write(ui,row,density,self.cuts)
		if not rest() then return end
	end
	for _,row in Traces.notes do
		local at=Traces.wall(row)
		if row.card then block(folder,"Card",V(row[4],row[5],.02),at*C(0,0,.01)*A(0,0,rad(row[8])),row.card,M.Cardboard).CastShadow=false end
		local density=math.min(220,72/row[7])
		write(sheet(folder,row[1],at*C(0,0,-.022),row[4],row[5],Enum.NormalId.Front,density,40),row,density,self.cuts)
		if not rest() then return end
	end
	do
		-- An empty cradle: a strap with its buckle undone, and nothing in it.
		local at=C(Traces.strap)*A(0,-math.pi/2,0)
		local hide=RGB(66,46,30)
		block(folder,"Strap",V(.62,.62,.05),at,hide,M.Leather)
		block(folder,"Strap",V(.1,.95,.035),at*C(.2,.02,-.04)*A(0,0,.05),hide:Lerp(RGB(30,22,16),.4),M.Leather)
		block(folder,"Strap",V(.1,.7,.035),at*C(-.22,-.12,-.06)*A(0,0,-.32),hide:Lerp(RGB(30,22,16),.4),M.Leather)
		block(folder,"Buckle",V(.15,.12,.03),at*C(-.33,-.42,-.075)*A(0,0,-.32),RGB(150,122,70))
	end
	for _,list in {Traces.stains,Traces.smears} do
		for i,row in list do
			local floor=list==Traces.stains
			local cf=if floor then Traces.floor(row)*C(0,.024,0) else Traces.wall(row)*C(0,0,-.02)
			local ui=sheet(folder,row[1],cf,row[4],row[5],if floor then Enum.NormalId.Top else Enum.NormalId.Front,40,64)
			paintings[row[6]](self,ui,row[4]*40,row[5]*40,Random.new(i*311+#row[1]))
			if not rest() then return end
		end
	end
	for _,row in Traces.props do
		local group=Instance.new("Model")
		group.Name=row[1]
		local light,lens=builders[row[1]](group,Traces.frame(row),row[4],row[5])
		group.Parent=folder
		if light then self.ember,self.lens,self.glow=light,lens,lens.Color end
		if not rest() then return end
	end
end

function Traces.new(ctx)
	local folder=Instance.new("Folder")
	folder.Name="BlackoutTraces"
	folder.Parent=workspace
	local self=setmetatable({ctx=ctx,folder=folder,cuts={},clock=0,nextAt=0,level=1,images={},held={}},Traces)
	task.spawn(build,self)
	return self
end
-- Somebody's torch, on its last winding. It has been on its last for days.
-- Pictures clears the building on the way up. This one belongs on the block
-- facing the doors only while the tenth floor is actually there.
local function landing(self,climb)
	local here=climb and climb.stage=="Halt"
	if not here then
		if self.plate then self.plate:Destroy() self.plate=nil end
		return
	end
	if self.plate then return end
	local shared=self.ctx.shared
	local signs=require(script.Parent:WaitForChild("LiftSigns"))
	local base=require(shared:WaitForChild("ClimbRules")).Base
	local at=base*C(0,5.8,-15.9)*A(0,math.pi,0)
	local plate=block(self.folder,"Quarantine",V(4.5,3,.04),at,kraft,M.Metal)
	plate.CastShadow=false
	signs.blackout_paper_quarantine(plate)
	self.plate=plate
end

function Traces:step(dt)
	local state=self.ctx.state
	local night=state and state.night
	landing(self,night and night.climb)
	local count=Traces.crossed(night and night.act)
	for cut,n in self.cuts do cut.Visible=n<=count end
	local ember=self.ember
	if not ember then return end
	self.clock+=dt
	if self.clock<self.nextAt then return end
	self.nextAt=self.clock+.05
	local camera=workspace.CurrentCamera
	if not camera or (camera.CFrame.Position-self.lens.CFrame.Position).Magnitude>110 then return end
	local t=self.clock
	local k=1
	if not self.ctx.settings.reduced then
		k=.78+.3*math.noise(t*.9,4.1)
		local sag=math.noise(t*.31,11.7)
		if sag>.2 then k*=1-math.min(.92,(sag-.2)*5) end
	end
	local lights=self.ctx.lights
	local power=k*(if lights and lights.gain then lights.gain() else 1)
	if math.abs(power-self.level)<.02 then return end
	self.level=power
	ember.Brightness=.8*power
	self.lens.Color=RGB(26,20,15):Lerp(self.glow,math.min(1,k))
end
function Traces:destroy()
	self.dead=true
	self.ember=nil
	self.folder:Destroy()
	for name,images in self.held do require(script.Parent.Canvases).give(name,images) end
	table.clear(self.held)
end
return Traces
