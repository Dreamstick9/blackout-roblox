-- Meridian. Three still passage plates and one live, wide-angle desk feed. They are the lamp of
-- the room: the lead hangs over them and loses a quarter with each tube that goes (levels).
local Room={}
Room.__index=Room
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local RGB,M=Color3.fromRGB,Enum.Material
local W,H=160,126
-- They burn for whoever stands in one of the four doors, and in the walk behind it.
local RADIO,FAR=V(-92,5,105.5),60
-- Sick green, and nothing in the building is as bright but water and lamps.
local function ink(k)
	return RGB(math.min(255,math.floor(k*1.38)),math.min(255,math.floor(k*2.5)),math.min(255,math.floor(k*1.7)))
end

-- What is left of each tube, 0 to 1. The three passage cameras lose sync on a draw. The live
-- one carries information, never waits on the dealer and goes last, with the room.
local lit={1,1,1,1}
local function levels(ctx,night,now)
	local row=night.rooms and night.rooms.L08
	local age=if row and row.kind=="LastTube" then now-row.at else -1
	local fade=if ctx.settings.reduced then 1.15 else .55
	local dial,wake=night.dial,Room.wake
	for i=1,3 do
		-- AudioSpace already strikes these tubes on the power edge.
		local level=if wake then math.clamp((now-wake-.74-(i-1)*.42)/fade,0,1) else 1
		if age>=0 and age<row.seconds then
			local down=age-(i-1)*.65
			local back=row.seconds-age-(3-i)*.32
			level*=1-math.clamp(math.min(down,back)/fade,0,1)
		end
		if dial and dial.sag then
			level*=1-math.clamp((now-dial.sag-(i-1)*.91)/fade,0,1)
		end
		lit[i]=level
	end
	lit[4]=if wake then math.clamp((now-wake-2)/fade,0,1) else 1
	return lit
end

local iron,steel,bone,coal=RGB(44,43,38),RGB(62,59,51),RGB(104,97,78),RGB(26,27,25)
local rust,rusted=RGB(60,41,28),M.CorrodedMetal
Room.look={
	lead={at=V(-89.89,6.7,108.89),target=V(-66,0,90),color=RGB(138,196,170),range=58,angle=104,power=8,priority=43,
		back=1.3,round=9,returnAt=V(-88.4,4.2,107),returnColor=RGB(150,186,168)},
	wide={{at=V(-76,9,97),color=RGB(138,196,170),range=40,power=.4}},
	weather=true,
	haze=V(-88,7,107),
	scale=function(ctx,s,now)
		if ctx.cameras then return ctx.cameras:glow() end
		if not s.grid.wards.L08 then return 0 end
		local sum=0
		for _,level in levels(ctx,s.night,now) do sum+=level end
		return sum/4
	end,
	dress={
		-- The numbered disc. The cast cover is under it.
		{"Interior/Flush cover",hide=true},{"Interior/Seal",hide=true},{"Interior/Route medallion",hide=true},
		{"Interior/Cast index",hide=true},{"Interior/Stud",hide=true},
		-- The frame of the building goes black.
		{"Interior/Expansion",tint=RGB(15,15,13)},{"Interior/Upstand",tint=RGB(31,30,26)},
		{"Interior/Border",tint=RGB(43,34,27)},{"Interior/Crash strip",tint=iron},
		{"Interior/Web",tint=RGB(29,28,25)},{"Interior/Flange",tint=RGB(29,28,25)},{"Interior/Socket",tint=RGB(29,28,25)},
		{"Interior/Top course",tint=RGB(29,28,25)},{"Interior/Joint",tint=RGB(29,28,25)},
		{"Interior/Wireway",tint=RGB(40,40,35)},{"Interior/Lap",tint=coal},{"Interior/Nipple",tint=steel},
		{"Interior/Threshold",tint=coal},{"Interior/Hanger",tint=coal},{"Interior/Gear tray",tint=iron},
		{"Interior/Rolled edge",tint=iron},{"Interior/Porcelain",thin=.03,hide=true},{"Interior/Porcelain",tint=iron},{"Interior/Clip",tint=iron},
		{"Interior/Bulkhead shoe",tint=steel},
		{"Soffit",tint=coal},{"Upright",tint=RGB(32,33,29)},
		{"Contactors/Exit cassette",tint=coal,keep={"Plate","Door lamp"}},{"Contactors/Cassette",tint=coal},
		-- The two tube lamps, dead for good. Only their edge is wanted, black before the screens.
		{"Custody/Light",tint=coal},{"Custody/Shield",tint=iron},{"Custody/Opal",tint=coal},
		{"Custody/Bracket",tint=RGB(40,30,22),material=rusted},{"Custody/Cleat",tint=RGB(40,30,22),material=rusted},
		{"Custody/Log counter/Light",tint=coal},{"Custody/Log counter/Shield",tint=iron},{"Custody/Log counter/Opal",tint=coal},
		{"Custody/Log counter/Bracket",tint=RGB(40,30,22),material=rusted},{"Custody/Log counter/Cleat",tint=RGB(40,30,22),material=rusted},
		{"Custody/Log counter/Support",tint=rust,material=rusted},{"Custody/Log counter/Rail",tint=rust,material=rusted},
		{"Custody/Log counter/Seat",tint=coal},
		{"Custody/Tension strap",tint=coal},{"Custody/Gusset",tint=coal},{"Custody/Cap",tint=iron},{"Custody/Keeper",tint=coal},
		-- One rail was left over when the grille was made.
		{"Custody/Stay",at=V(-77.79,7.55,106.7),hide=true},
		{"Custody/Spring seat",tint=iron},{"Custody/Loom",tint=coal},{"Custody/Hinge",tint=steel},
		-- The files. Two drawers have lost their card, four have been written again by somebody.
		{"Custody/West files/Plate",at=V(-89.88,2.55,81.51),hide=true},{"Custody/West files/Plate",at=V(-89.88,3.9,89.69),hide=true},
		{"Custody/West files/Plate",at=V(-89.88,1.21,84.24),tint=RGB(74,60,37)},{"Custody/West files/Plate",at=V(-89.88,3.9,84.24),tint=RGB(67,57,39)},
		{"Custody/West files/Plate",at=V(-89.88,5.24,86.96),tint=RGB(72,59,38)},{"Custody/West files/Plate",at=V(-89.88,1.21,89.69),tint=RGB(62,52,35)},
		{"Custody/West files/Plate",dim=.45},
		{"Custody/Plate",dim=.5},
		-- The mat under the case, and the tabs of the line board. They light up when it is lifted.
		{"Scenery/Evidence/Pad",tint=RGB(28,27,24)},{"Scenery/Evidence/Spring",tint=RGB(45,44,38),material=rusted},
		{"Scenery/Evidence/Leaf",tint=RGB(112,79,34)},{"Scenery/Evidence/Plate",dim=.6},
		-- Two straight sticks of colour from the battery to the set.
		{"Scenery/Radio/Lead",tint=RGB(24,20,17)},{"Scenery/Radio/Cloth",dim=.62},{"Scenery/Phone/Card",dim=.75},
	},
}

local function rect(parent,x,y,w,h,k,angle)
	local f=Instance.new("Frame")
	f.Name="Stroke"
	f.BorderSizePixel=0
	f.Position=UDim2.fromOffset(x,y)
	f.Size=UDim2.fromOffset(w,h)
	f.BackgroundColor3=ink(k)
	f.Rotation=angle or 0
	f.Parent=parent
	return f
end

local function passage(ui,i)
	local x=({58,99,79})[i]
	rect(ui,0,0,W,H,29)
	rect(ui,0,79,W,47,44)
	rect(ui,x-15,40,30,43,10)
	for _,side in {-1,1} do
		for j=1,3 do
			local d=j*j*6+14
			rect(ui,x+side*d,42-d*.49,3,38+d*.84,12)
			rect(ui,x+side*d+2,42-d*.49,1,38+d*.84,61)
		end
		rect(ui,x+side*40-47,23,94,4,11,side*-24)
		rect(ui,x+side*40-45,97,90,3,15,side*22)
		rect(ui,x+side*55-42,69,84,2,56,side*7)
	end
	if i==1 then
		for j=1,4 do rect(ui,97+j*10,16-j*2,8,74+j*4,17+j*2) end
	elseif i==2 then
		for j=1,3 do rect(ui,31,3+j*6,64,3,9,-18) end
		rect(ui,9,28,11,63,14)
	else
		for j=1,5 do rect(ui,x-13,41+j*6,26,2,32) end
		rect(ui,x-5,40,2,43,36)
	end
	for j=1,i do
		rect(ui,x-6*j,42-j*j*4,12*j,2,89)
		rect(ui,x-3*j,82+j*j*4,6*j,3,58)
	end
end

-- Cylindrical lens high on the south wall, behind the operator looking
-- west. The two north doors and two east doors share the actors' projection.
local function project(p)
	local dx,dz=p.X+82,111.7-p.Z
	local distance=math.sqrt(dx*dx+dz*dz)
	local scale=math.min(8.8,132/math.max(1,distance))
	local floor=23+10.6*scale
	return W*(.5+math.atan2(dx,dz)/math.pi),floor-p.Y*scale,scale
end

local doors={
	{V(-81,0,76),V(5,0,0)}, {V(-61.88,0,76),V(6.5,0,0)},
	{V(-53,0,84),V(0,0,6)}, {V(-53,0,98),V(0,0,5)},
}
local function security(ui)
	rect(ui,0,0,W,H,39)
	rect(ui,0,54,W,72,49)
	rect(ui,0,79,W,47,34)
	rect(ui,0,106,W,20,25)
	rect(ui,0,44,86,13,25)
	rect(ui,0,16,72,2,13)
	rect(ui,5,7,60,6,24)
	rect(ui,29,10,17,2,94)
	-- The return at the cash cage, wire diamonds and the counter rail.
	rect(ui,49,27,20,39,24)
	for j=0,3 do
		rect(ui,50+j*5,27,1,39,63)
		rect(ui,49,31+j*9,20,1,49)
	end
	rect(ui,49,66,30,4,12)
	rect(ui,46,71,17,6,31)
	for _,door in doors do
		local at,span=door[1],door[2]
		local left=project(at-span)
		local right=project(at+span)
		local _,floor,s=project(at)
		rect(ui,left-1,floor-11*s-2,right-left+2,11*s+3,13)
		rect(ui,left+1,floor+2,right-left-2,4,62)
		rect(ui,left,floor-11*s,right-left,11*s,92)
		rect(ui,left,floor-10*s,right-left,2,103)
		rect(ui,left,floor-2*s,right-left,1.7*s,70)
	end
	local x,y,s=project(V(-92,6.2,105.5))
	rect(ui,x-11,y-7,22,14,12)
	for j=0,3 do rect(ui,x-10+5*j,y-5,4,5,90) end
	rect(ui,x-7,y+9,14,11,18)
	rect(ui,x,y+10,6,3,85)
	rect(ui,0,y+21,44,3,16)
	rect(ui,0,y+25,41,12,24)
	rect(ui,7,y+26,13,2,57)
	rect(ui,3,30,6,43,18)
	rect(ui,6,31,1,40,66)
end

local function figure(ui,visitor)
	local body=rect(ui,0,0,10,24,6)
	body.BackgroundTransparency=1
	body.Name=if visitor then "Door" else "Coat"
	body.Visible=false
	local function patch(x,y,w,h,k,angle)
		local p=rect(body,0,0,0,0,k,angle)
		p.Position=UDim2.fromScale(x/16,y/40)
		p.Size=UDim2.fromScale(w/16,h/40)
	end
	if visitor then
		patch(6,0,5,7,6,-12)
		patch(1,6,14,10,7)
		patch(3,13,10,11,7)
		patch(-1,6,3,21,6,13)
		patch(14,6,3,20,6,-17)
		patch(2,22,4,18,8,7)
		patch(10,22,4,18,8,-7)
	else
		patch(5,0,6,9,10)
		patch(4,0,8,4,42)
		patch(3,3,10,1,89)
		patch(2,7,12,17,16)
		patch(2,8,1,13,66)
		patch(3,10,11,2,89)
		patch(6,14,5,1,47)
		patch(0,9,2,15,11,6)
		patch(14,9,2,15,11,-6)
		patch(3,22,4,18,9)
		patch(9,22,4,18,9)
	end
	return body
end

local function draw(body,point,height)
	if not point then
		if body.Visible then body.Visible=false end
		return
	end
	local x,y,s=project(point)
	local h=math.round(height*s)
	local w=math.round(h*.34)
	local px,py=math.round(x-w/2),math.round(y)-h
	if body.Size.Y.Offset~=h then body.Size=UDim2.fromOffset(w,h) end
	if body.Position.X.Offset~=px or body.Position.Y.Offset~=py then
		body.Position=UDim2.fromOffset(px,py)
		body.ZIndex=math.round(y)
	end
	if not body.Visible then body.Visible=true end
end

-- Test the real apertures, including the step beyond the wall used by
-- Broadcast. Never use a sound, threat estimate or visit target as a pose.
local function atDoor(p)
	for _,door in doors do
		local offset,span=p-door[1],door[2]
		if math.abs(offset:Dot(span.Unit))<=span.Magnitude
			and math.abs(offset:Dot(span.Unit:Cross(Vector3.yAxis)))<=5 then return true end
	end
	return false
end

local function visitor(ctx)
	local crawler=ctx.world:FindFirstChild("Crawler")
	local root=crawler and crawler:FindFirstChild("Root")
	if not root then return end
	local mode=root:GetAttribute("Mode")
	if mode~="Siege" and mode~="Listen" then return end
	local way=root:GetAttribute("Way")
	if way and way~="" then return end
	local p=root.CFrame.Position
	if p.Y<0 or p.Y>4 then return end
	if not atDoor(p) then return end
	local tall=root:GetAttribute("Tall")
	local at=root:GetAttribute("Poised")
	local rise=if tall then 1 else 0
	if at and not ctx.settings.reduced then
		local elapsed=workspace:GetServerTimeNow()-at
		rise=math.clamp(if tall then elapsed/.95 else 1-elapsed/.7,0,1)
	end
	return V(p.X,0,p.Z),4+3.3*rise
end

local function coat(ctx,p)
	if not p or not p.connected or p.rejoining or p.hide or p.room~="L08" or p.life~="Up" then return end
	local player=if ctx.me and p.slot==ctx.me.slot then ctx.player else game:GetService("Players"):GetPlayerByUserId(p.userId)
	local character=player and player.Character
	local root=character and character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local at=root.CFrame.Position
	if at.X< -93 or at.X> -53 or at.Z<76 or at.Z>111.7 or at.Y<0 or at.Y>8 then return end
	return V(at.X,0,at.Z)
end

local function piece(parent,name,cf,size,color)
	local p=Instance.new("Part")
	p.Name,p.Size,p.CFrame=name,size,cf
	p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
	p.Color,p.Material=color,Enum.Material.Metal
	p.Parent=parent
	return p
end

-- Brighter than paper in a torch. The corners of the picture are dark and round, as on a tube.
local GLOW=2.2
local function lines(points)
	local keys={}
	for i=0,points do table.insert(keys,NumberSequenceKeypoint.new(i/points,if i%2==0 then .5 else .94)) end
	return NumberSequence.new(keys)
end
local comb,swell=lines(18),NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.72,.80),NumberSequenceKeypoint.new(1,1)})
local function glass(ui)
	-- Scan lines, nine to a band. A bright band rolls up over them.
	for i=0,4 do
		local band=rect(ui,0,i*25,W,26,2)
		band.Name,band.ZIndex="Lines",410
		local g=Instance.new("UIGradient")
		g.Rotation,g.Transparency=90,comb
		g.Parent=band
	end
	local roll=rect(ui,0,-40,W,40,150)
	roll.Name,roll.ZIndex="Roll",411
	local g=Instance.new("UIGradient")
	g.Rotation,g.Transparency=90,swell
	g.Parent=roll
	local rim=rect(ui,0,0,W,H,2)
	rim.Name,rim.ZIndex,rim.BackgroundTransparency="Rim",412,1
	local round=Instance.new("UICorner")
	round.CornerRadius=UDim.new(0,17)
	round.Parent=rim
	local edge=Instance.new("UIStroke")
	edge.ApplyStrokeMode,edge.Color,edge.Thickness=Enum.ApplyStrokeMode.Border,ink(3),12
	edge.Parent=rim
	return roll
end

local function screen(plane)
	local ui=Instance.new("SurfaceGui")
	ui.Name="Channel"
	ui.Face=Enum.NormalId.Front
	ui.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
	ui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
	ui.CanvasSize=Vector2.new(W,H)
	ui.AlwaysOnTop,ui.LightInfluence,ui.Brightness=false,0,GLOW
	ui.MaxDistance=FAR+4
	ui.Active,ui.ClipsDescendants=false,true
	ui.Enabled=false
	ui.Parent=plane
	return ui
end

local function rear(ui)
	security(ui)
	local view={ui=ui,door=figure(ui,true),crew={}}
	for j=1,4 do view.crew[j]=figure(ui,false) end
	return view
end

-- Middle of its foot, in the frame of the radio. It looks up at whoever has the dial.
local WATCH=C(-2.3,3.28,.1)*A(0,-.715,0)*A(.13,0,0)
local function build(self,radio)
	local rack=Instance.new("Folder")
	rack.Name="Meridian"
	self.rack,self.radio=rack,radio
	local mount=radio.WorldPivot*C(0,6.21,.17)
	local plain=Instance.new("Folder")
	plain.Name="Plain"
	self.plain=plain
	piece(plain,"Case",mount*C(0,0,.13),V(4.82,2.12,1.28),RGB(38,42,36))
	self.feeds,self.rolls={},{}
	for i=1,4 do
		local seat=mount*C((2.5-i)*1.147,.286,0)
		piece(plain,"Bezel",seat*C(0,0,-.554),V(1.04,.90,.09),RGB(17,17,16))
		piece(plain,"Vent",seat*C(0,-.81,-.54),V(.75,.28,.07),coal)
		local plane=piece(rack,"CRT"..i,seat*C(0,0,-.608),V(.90,.71,.01),ink(18))
		plane.Transparency=1
		local ui=screen(plane)
		self.feeds[i]=ui
		if i<4 then
			passage(ui,i)
		else
			self.main=rear(ui)
		end
		self.rolls[i]=glass(ui)
	end
	-- Two old cells hold up one relay. Without power that is all there is, in the last of them.
	local cover=rect(self.feeds[4],0,0,W,H,1)
	cover.Name,cover.ZIndex,cover.Visible="Dark",420,false
	for j,size in {15,6} do
		local dot=rect(cover,103-size/2,52-size/2,size,size,if j==1 then 24 else 176)
		dot.Name,dot.ZIndex="Pea",420+j
		local round=Instance.new("UICorner")
		round.CornerRadius=UDim.new(.5,0)
		round.Parent=dot
	end
	self.cover=cover
	-- At full lean, 04 is overhead. The watchman had the same picture beside his hand: a small set
	-- on a bracket at the right of the dial. It shows whoever sits there his back, and the door.
	local home=radio.WorldPivot*WATCH
	local body=Instance.new("Folder")
	body.Name="Watch plain"
	self.watch=body
	for _,row in {
		{"Case",C(0,.62,0),V(1.26,1.2,.98),RGB(21,23,20)},{"Hood",C(0,1.24,-.06),V(1.3,.05,1.16),RGB(19,20,18)},
		{"Bezel",C(-.08,.68,-.5),V(1.02,.84,.07),RGB(9,9,9)},{"Knob",C(.54,.36,-.52),V(.09,.09,.09),RGB(24,22,20)},
		{"Shaft",C(.54,.62,-.52),V(.03,.03,.08),iron},{"Plate",C(0,-.02,.05),V(.9,.05,.8),coal},
		{"Arm",C(-.34,-.12,.62),V(.08,.1,1.5),rust},
	} do
		piece(body,row[1],home*row[2],row[3],row[4])
	end
	local pane=piece(rack,"Watch",home*C(-.08,.68,-.545),V(.86,.68,.01),ink(18))
	pane.Transparency=1
	self.silver=rear(screen(pane))
	self.rolls[5]=glass(self.silver.ui)
	rack.Parent=workspace
end

-- The watch signs in on a slate under the board. Five have. From the third act on whoever is down
-- here tonight stands below them, in the same hand. Nobody sees it change.
local SLATE,watch=C(-71.4,4.06,107.655)*A(0,0,.0157),{"Marsh","Dee","Hollis","Reyes","Pike"}
local function slate(self,state,night,camera,skins)
	if not skins or not skins:FindFirstChild("SecurityNotice") then
		if self.slate then self.slate.Parent=nil end
		return
	end
	local names=table.clone(watch)
	if night.act>=3 then
		for slot=1,4 do
			local p=state.crew[tostring(slot)]
			if p and p.name and p.name~="" then table.insert(names,p.name) end
		end
	end
	local list=table.concat(names,"\n")
	if self.slate and self.list~=list then
		-- One of them can have left, or come. It waits until every eye is off it.
		local away=SLATE.Position-camera.CFrame.Position
		if away.Magnitude>40 or away:Dot(camera.CFrame.LookVector)<0 then self.slate:Destroy() self.slate=nil end
	end
	if not self.slate then
		local p=piece(nil,"Slate",SLATE,V(1.7,1.68,.01),coal)
		p.Transparency=1
		local ui=Instance.new("SurfaceGui")
		ui.Name,ui.Face,ui.SizingMode="Chalk",Enum.NormalId.Front,Enum.SurfaceGuiSizingMode.FixedSize
		ui.CanvasSize,ui.LightInfluence,ui.MaxDistance=Vector2.new(272,270),1,34
		ui.Parent=p
		for i,name in names do
			local line=Instance.new("TextLabel")
			line.Name,line.Text,line.Font,line.TextSize="Name",name,Enum.Font.IndieFlower,27
			line.BackgroundTransparency,line.TextTransparency=1,.12+.05*(i*7%4)
			line.TextColor3,line.TextXAlignment=RGB(146,143,126),Enum.TextXAlignment.Left
			line.TextTruncate=Enum.TextTruncate.AtEnd
			line.Position=UDim2.fromOffset(18+i*5%9,1+(i-1)*29.5)
			line.Size,line.Rotation=UDim2.fromOffset(236,30),(i*3%5-2)*.5
			line.Parent=ui
		end
		self.slate,self.list=p,list
	end
	if self.slate.Parent~=workspace then self.slate.Parent=workspace end
end

function Room.new(ctx)
	return setmetatable({ctx=ctx},Room)
end

function Room:destroy()
	for _,name in {"plain","watch","rack","slate"} do
		if self[name] then self[name]:Destroy() end
		self[name]=nil
	end
	self.radio,self.feeds,self.rolls=nil,nil,nil
	self.main,self.silver,self.cover=nil,nil,nil
	Room.wake=nil
end

local function channel(ui,on,power)
	if ui.Enabled~=on then ui.Enabled=on end
	if on and math.abs(ui.Brightness-power)>.001 then ui.Brightness=power end
end

local function tubes(self,night,now)
	for i,level in levels(self.ctx,night,now) do channel(self.feeds[i],level>0,GLOW*level) end
	if Room.wake and lit[4]==1 then Room.wake=nil end
end

-- The picture will not hold. Each tube rolls at its own pace, nine seconds and more, twelve
-- steps a second. For whoever wants less it stands still.
local function roll(self,now)
	local tick=math.floor(now*12)
	if self.tick==tick then return end
	self.tick=tick
	for i,band in self.rolls do
		local y=if self.ctx.settings.reduced then H*.3 else H-(now/(8.3+i*1.27)%1)*(H+40)
		band.Position=UDim2.fromOffset(0,math.round(y))
	end
end

-- Copy only changed pose properties. Both tubes show the same quantised bearing and depth.
local function repeatPose(copy,source)
	if copy.Visible~=source.Visible then copy.Visible=source.Visible end
	if not source.Visible then return end
	if copy.Size~=source.Size then copy.Size=source.Size end
	if copy.Position~=source.Position then copy.Position=source.Position end
	if copy.ZIndex~=source.ZIndex then copy.ZIndex=source.ZIndex end
end

local function picture(self,state)
	local silver=self.feeds[4].Enabled
	channel(self.silver.ui,silver,self.feeds[4].Brightness*.69)
	-- Anyone watching the bank can see the real threshold even when the operator lets go.
	local point,height=visitor(self.ctx)
	draw(self.main.door,point,height)
	if silver then repeatPose(self.silver.door,self.main.door) end
	for i,body in self.main.crew do
		local p=state.crew[tostring(i)]
		local feet=coat(self.ctx,p)
		local stature=if p and p.crouch then 3.5 else 5.6
		draw(body,feet,stature)
		if silver then repeatPose(self.silver.crew[i],body) end
	end
end

function Room:step()
	local ctx=self.ctx
	local state,me=ctx.state,ctx.watching or ctx.me
	local night=state and state.phase=="Active" and state.night
	local camera=workspace.CurrentCamera
	local near=camera and (camera.CFrame.Position-RADIO).Magnitude<(if self.radio then FAR+4 else FAR)
	local live=near and night and me and me.connected and not me.rejoining and not ctx.stale and not (ctx.climb and ctx.climb.on)
	local scenery=live and ctx.world:FindFirstChild("Scenery")
	local radio=scenery and scenery:FindFirstChild("Radio")
	local epoch=state and state.epoch
	if self.epoch~=epoch then
		self:destroy()
		self.epoch,self.fed=epoch,nil
	end
	local fed=night and state.grid.machines.L08==true
	if self.fed~=fed then
		Room.wake=if fed and self.fed==false then ctx.now() else nil
		self.fed=fed
	end
	if not radio then
		if self.rack or self.slate then self:destroy() end
		return
	end
	if ctx.cameras then
		if self.rack then self:destroy() end
		slate(self,state,night,camera,workspace:FindFirstChild("Skins_L08"))
		return
	end
	if self.radio~=radio then
		self:destroy()
		build(self,radio)
	end
	local skins=workspace:FindFirstChild("Skins_L08")
	local parent=if skins and skins:FindFirstChild("Monitors") then nil else self.rack
	if self.plain.Parent~=parent then self.plain.Parent=parent end
	parent=if skins and skins:FindFirstChild("WatchSet") then nil else self.rack
	if self.watch.Parent~=parent then self.watch.Parent=parent end
	slate(self,state,night,camera,skins)
	if self.cover.Visible==fed then self.cover.Visible=not fed end
	if not fed then
		for i=1,3 do channel(self.feeds[i],false,0) end
		channel(self.silver.ui,false,0)
		-- It breathes with the cells, once in five seconds.
		channel(self.feeds[4],true,if ctx.settings.reduced then .8 else math.floor(8.5+2.2*math.sin(ctx.now()*1.25))/10)
		draw(self.main.door,nil)
		draw(self.silver.door,nil)
		return
	end
	tubes(self,night,ctx.now())
	roll(self,ctx.now())
	picture(self,state)
end
return Room
