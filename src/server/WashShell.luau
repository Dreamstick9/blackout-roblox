--!nonstrict
-- The wash room itself: what is solid in it, plain furniture until the sculptures are
-- there, and the pieces that a hand moves.
--
--   build(place)        the model WashRoom, and nothing in the world has changed
--   open(world, model)  puts it into Scenery, opens the wall of GammaB for the door and
--                       tells Navigation about it. Gives the leaf's two frames
--   leaf(model, on)     the door shut, or flat against the wall of the passage
--   gate(ctx, on)       whether anything may walk in
--
-- In the model: Floor Ceiling Wall Doorway Leaf MirrorFrame Lamp Pipes Towels, Basin1 to
-- 4, Locker1 to 4, Pane1 to 4, and the movers Wipe1 to 4, WashKey and PumpLock. Every one
-- is the same on both sides of its own X. Hulls and the Glass are solid and not seen.
-- Nothing may stand behind x 54.3: the other room is there, on everybody's own machine.
local Kit=require(script.Parent.NightShellKit)
local Shell={}
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local RGB,M=Color3.fromRGB,Enum.Material
local tile,plaster,ground,roof=RGB(92,97,88),RGB(78,74,63),RGB(48,47,43),RGB(70,67,57)
local pale,green,dark=RGB(150,148,132),RGB(70,80,72),RGB(20,22,20)
-- The pump that is locked off, and which way somebody stands to it.
local LOCK=CFrame.lookAt(V(-2.2,16.1,-101.3),V(-2.2,16.1,-90))
Shell.Lock=LOCK
Shell.Sign={"LOCKED OFF","HOLLIS HAS THE KEY","wash room, by the Medical door"}
local STROKE=.42

local function span(s,name,lo,hi,color,material,parent)
	return s:box(name,hi-lo,C((lo+hi)*.5),color,material,parent)
end
local function solid(s,name,lo,hi,color,material,parent)
	local p=span(s,name,lo,hi,color,material,parent)
	p.CanCollide,p.CanQuery=true,true
	return p
end
local function hull(s,name,lo,hi,parent)
	local p=s:hull(name,hi-lo,C((lo+hi)*.5))
	if parent then p.Parent=parent end
	return p
end

local function room(s,place)
	local low,high,glass,mid=place.Low,place.High,place.Glass,place.Middle
	local floor=s:child("Floor")
	solid(s,"Tiles",V(low.X,low.Y-.36,low.Z),V(glass,low.Y,high.Z),ground,M.CeramicTiles,floor)
	-- He has no basin. He has two worn spots.
	for _,x in {-.62,.62} do
		span(s,"Worn",V(46.7,low.Y,mid+x-.3),V(47.5,low.Y+.008,mid+x+.3),RGB(66,64,57),M.Concrete,floor)
	end
	solid(s,"Ceiling",V(low.X,high.Y,low.Z),V(glass,high.Y+.27,high.Z),roof,M.Plaster).CastShadow=true
	local line=low.Y+4.18
	for _,z in {{low.Z-.47,low.Z},{high.Z,high.Z+.47}} do
		solid(s,"Wall",V(low.X,low.Y,z[1]),V(glass,line,z[2]),tile,M.CeramicTiles).CastShadow=true
		solid(s,"Wall",V(low.X,line,z[1]),V(glass,high.Y,z[2]),plaster,M.Plaster).CastShadow=true
	end
	-- The wall round the glass is a skin of a tenth of a stud, and all of it is in front.
	local first,last=place.Panes[1],place.Panes[4]
	local a,b=first.at.Z-1.5,last.at.Z+1.5
	local function front(name,y0,y1,z0,z1,color,parent,material)
		local p=span(s,name,V(glass-.12,y0,z0),V(glass-.0005,y1,z1),color,material or M.CeramicTiles,parent)
		-- The lamp behind the glass shines through the panes and through nothing else, whatever
		-- sculpture has taken the place of this wall.
		if name=="Front" then span(s,"Backing",V(glass-.05,y0,z0),V(glass-.001,y1,z1),RGB(30,30,27),M.Plaster).CastShadow=true end
		return p
	end
	front("Front",low.Y,line,low.Z,high.Z,tile)
	front("Front",last.high,high.Y,low.Z,high.Z,plaster,nil,M.Plaster)
	front("Front",line,last.high,low.Z,a,plaster,nil,M.Plaster)
	front("Front",line,last.high,b,high.Z,plaster,nil,M.Plaster)
	hull(s,"Glass",V(glass-.1,low.Y,low.Z),V(glass+.5,high.Y,high.Z))
	local frame=s:child("MirrorFrame")
	local iron=RGB(46,44,38)
	for i=0,4 do front("Bar",first.low,first.high,a+3*i-.075,a+3*i+.075,iron,frame,M.Metal) end
	span(s,"Rail",V(glass-.16,first.low-.15,a-.15),V(glass-.0005,first.low,b+.15),iron,M.Metal,frame)
	span(s,"Rail",V(glass-.16,first.high,a-.15),V(glass-.0005,first.high+.15,b+.15),iron,M.Metal,frame)
	span(s,"Shelf",V(glass-.42,first.low-.28,a),V(glass-.0005,first.low-.2,b),iron,M.Metal,frame)
	for i,pane in place.Panes do
		-- Dull metal until somebody's own machine has put a room behind it.
		local p=span(s,"Pane"..i,V(glass-.03,pane.low,pane.at.Z-pane.wide*.5),V(glass-.002,pane.high,pane.at.Z+pane.wide*.5),RGB(10,14,13),M.SmoothPlastic)
		p:SetAttribute("Pane",i)
	end
	for i,pane in place.Panes do
		local z,y=pane.at.Z,low.Y
		local basin=s:child("Basin"..i)
		span(s,"Bowl",V(glass-1.75,y+2.35,z-1.25),V(glass-.15,y+2.95,z+1.25),pale,M.SmoothPlastic,basin).CastShadow=true
		for _,rim in {{V(glass-1.75,y+2.95,z-1.25),V(glass-1.6,y+3.05,z+1.25)},{V(glass-.35,y+2.95,z-1.25),V(glass-.15,y+3.05,z+1.25)},
			{V(glass-1.6,y+2.95,z-1.25),V(glass-.35,y+3.05,z-1.1)},{V(glass-1.6,y+2.95,z+1.1),V(glass-.35,y+3.05,z+1.25)}} do
			span(s,"Rim",rim[1],rim[2],pale,M.SmoothPlastic,basin)
		end
		local water=span(s,"Water",V(glass-1.6,y+2.95,z-1.1),V(glass-.35,y+2.99,z+1.1),RGB(9,10,9),M.SmoothPlastic,basin)
		water.Reflectance=.06
		span(s,"Leg",V(glass-1.1,y,z-.12),V(glass-.8,y+2.35,z+.12),RGB(40,38,34),M.Metal,basin)
		span(s,"Tap",V(glass-.6,y+3.35,z-.07),V(glass-.12,y+3.5,z+.07),RGB(110,100,76),M.Metal,basin)
		hull(s,"Hull",V(glass-1.75,y,z-1.25),V(glass-.1,y+3.05,z+1.25),basin)
	end
	for i,z in {-37.35,-35.85,-25.75,-24.25} do
		local locker=s:child("Locker"..i)
		local x,y=low.X,low.Y
		solid(s,"Body",V(x,y,z-.68),V(x+1.5,y+6.4,z+.68),green,M.Metal,locker).CastShadow=true
		for _,h in {5.35,5.6,5.85} do span(s,"Vent",V(x+1.5,y+h,z-.4),V(x+1.51,y+h+.08,z+.4),dark,M.Metal,locker) end
	end
	local lamp=s:child("Lamp")
	span(s,"Back",V(44.2,high.Y-.12,mid-.25),V(45.04,high.Y,mid+.25),iron,M.Metal,lamp)
	local bulb=span(s,"Bulb",V(44.32,high.Y-.34,mid-.18),V(44.92,high.Y-.12,mid+.18),RGB(255,226,166),M.Neon,lamp)
	bulb:SetAttribute("Bulb",true)
	for _,x in {44.24,44.62,45} do span(s,"Cage",V(x-.02,high.Y-.4,mid-.24),V(x+.02,high.Y-.1,mid+.24),iron,M.Metal,lamp) end
	local pipes=s:child("Pipes")
	s:rod("Pipe",V(glass-.55,low.Y+8.7,low.Z),V(glass-.55,low.Y+8.7,high.Z),.2,RGB(104,96,76),M.Fabric,pipes)
	for _,z in {mid-4.6,mid+4.6} do span(s,"Saddle",V(glass-.8,low.Y+8.45,z-.08),V(glass-.12,low.Y+8.95,z+.08),iron,M.Metal,pipes) end
	local towels=s:child("Towels")
	for i=0,3 do
		local x=46.9+i*1.27
		span(s,"Hook",V(x-.05,low.Y+5.9,high.Z-.2),V(x+.05,low.Y+6,high.Z),iron,M.Metal,towels)
		span(s,"Towel",V(x-.3,low.Y+3.7,high.Z-.14),V(x+.3,low.Y+5.9,high.Z-.04),RGB(96,92,76),M.Fabric,towels)
	end
end

-- The hole in the wall of the passage, and what shuts it.
local SHUT,OPEN
local function door(s,place)
	local at,wide,high=place.Door.at,place.Door.wide,place.Door.high
	local frame=s:child("Doorway")
	local iron=RGB(52,54,49)
	local a,b=at.Z-wide*.5,at.Z+wide*.5
	for _,z in {{a-.32,a},{b,b+.32}} do span(s,"Jamb",V(42.72,at.Y,z[1]),V(43.3,at.Y+high+.3,z[2]),iron,M.Metal,frame).CastShadow=true end
	span(s,"Head",V(42.72,at.Y+high,a),V(43.3,at.Y+high+.3,b),iron,M.Metal,frame).CastShadow=true
	-- The floor goes on under where the wall was.
	solid(s,"Sill",V(42.79,at.Y-.36,a),V(43.28,at.Y,b),ground,M.Concrete,frame)
	span(s,"Tread",V(42.8,at.Y,a),V(43.27,at.Y+.02,b),iron,M.Metal,frame)
	-- For two acts all there is of the room is a line of light at the foot of a shut door.
	span(s,"Line",V(42.76,at.Y+.022,a+.1),V(42.9,at.Y+.045,b-.1),RGB(150,118,70),M.Neon,frame)
	local leaf=s:child("Leaf")
	SHUT=C(43.02,at.Y+4.78,at.Z)*A(0,math.pi*.5,0)
	OPEN=C(42.55,at.Y+4.78,a-wide*.5)*A(0,-math.pi*.5,0)
	-- Clear the raised paint on the reverse of the folded leaf.
	local p=s:box("Door",V(wide-.05,high-.1,.21),SHUT,RGB(64,72,63),M.Metal,leaf)
	p.CanCollide,p.CanQuery,p.CastShadow=true,true,true
	leaf.PrimaryPart=p
	local ui=Kit.sheet(p,60,Enum.NormalId.Front,.65)
	ui.Name="Sign"
	Kit.words(ui,"WASH ROOM",.42*60,RGB(178,173,148),Enum.Font.Oswald,Vector2.new(.5,.28))
end

local function rag(s,i,pane,streak)
	local child=s:child("Wipe"..i)
	local home=C(pane.at.X-.1,(streak.low+streak.high)*.5,pane.at.Z-streak.wide*.5)*A(0,-math.pi*.5,0)
	local core=s:box("Rag",V(.55,.4,.12),home,RGB(108,100,82),M.Fabric,child)
	s:box("Fold",V(.5,.1,.1),home*C(0,.12,.08),RGB(92,86,70),M.Fabric,child)
	s:mover(child,core,"Slide",V(0,0,1),streak.wide)
	child:SetAttribute("Style","Cloth")
	-- What is asked for is the pane. The hand goes on the rag, wherever that is.
	s:grip(child,C(pane.at.X-.3,pane.at.Y-.35,pane.at.Z)*A(0,-math.pi*.5,0),core,home*C(0,0,.05))
	return child
end

-- A key on a hand of chain, under the water. Where Hollis washed is not known yet.
local function key(s,pane,floor)
	local child=s:child("WashKey")
	local home=C(pane.at.X-.98,floor+2.62,pane.at.Z)*A(0,-math.pi*.5,0)
	local brass=RGB(150,118,58)
	local core=s:box("Key",V(.09,.5,.05),home,brass,M.Metal,child)
	s:box("Bit",V(.2,.12,.04),home*C(0,-.2,0),brass,M.Metal,child)
	s:box("Disc",V(.26,.26,.04),home*C(0,.34,0),brass,M.Metal,child)
	s:mover(child,core,"Slide",V(0,1,0),1.15)
	s:grip(child,home*C(0,.62,.1),core,home*C(0,.34,0)*A(-math.pi*.5,0,0))
	return child
end

local function lock(s)
	local child=s:child("PumpLock")
	local steel,brass=RGB(98,100,94),RGB(150,118,58)
	local core=s:box("Lock",V(.42,.46,.2),LOCK*C(0,-.2,-.1),steel,M.Metal,child)
	s:box("Shackle",V(.3,.3,.08),LOCK*C(0,.14,-.1),RGB(130,132,126),M.Metal,child)
	for i=-2,2 do s:box("Link",V(.2,.1,.1),LOCK*C(i*.2,.3+.03*math.abs(i),-.02)*A(0,0,i*.18),RGB(74,72,64),M.Metal,child) end
	local tag=s:box("Tag",V(1,.6,.03),LOCK*C(0,-.78,-.16),brass,M.Metal,child)
	local ui=Kit.sheet(tag,220)
	-- Each stamp fits its own line even with a substitute font.
	for i,y in {.2,.5,.8} do
		local stamp=Kit.words(ui,Shell.Sign[i],30,RGB(24,20,14),Enum.Font.Oswald,Vector2.new(.5,y))
		stamp.Size=UDim2.fromScale(.94,.26)
		stamp.TextScaled=true
	end
	s:mover(child,core,"Slide",V(0,-1,0),STROKE)
	s:grip(child,LOCK*C(0,-.2,-.3),core,LOCK*C(0,-.2,-.16)*A(0,math.pi,0))
	-- Where it lies once it is off.
	child:SetAttribute("Down",C(LOCK.X+.9,12.62,LOCK.Z+.75)*A(-math.pi*.5,.5,0))
	return child
end

function Shell.build(place)
	local s=Kit.open("WashRoom",C(),9)
	-- What was asked for in WashShell's own frame is the world.
	room(s,place)
	door(s,place)
	for i,pane in place.Panes do rag(s,i,pane,place.Streak) end
	key(s,place.Panes[2],place.Floor)
	lock(s)
	s.model:SetAttribute("Shut",SHUT)
	s.model:SetAttribute("Open",OPEN)
	return s.model
end

function Shell.leaf(model,on)
	local leaf=model:FindFirstChild("Leaf")
	local p=leaf and leaf:FindFirstChild("Door")
	if not p then return end
	p.CFrame=model:GetAttribute(if on then "Open" else "Shut")
	-- Flat against the wall it is in nobody's way.
	p.CanCollide,p.CanQuery=not on,not on
	p:SetAttribute("GripDoor",if on then nil else "WashDoor")
	-- The original enamel plate faces the wall once the door is folded back.
	p.Sign.Face=if on then Enum.NormalId.Back else Enum.NormalId.Front
	model:SetAttribute("Entered",on==true)
	local line=model.Doorway:FindFirstChild("Line")
	if line then line.Transparency=if on then 1 else 0 end
end

-- The long sheet on the east side of the passage, in three pieces round the opening. The
-- old one stays where it is, for everything that measures from it.
local function part(world,place)
	local lane=world.Scenery:FindFirstChild("GammaB")
	local at,wide,high=place.Door.at,place.Door.wide,place.Door.high
	for _,p in lane and lane:GetChildren() or {} do
		if p.Name~="Spandrel" or not p:IsA("BasePart") or not p.CanCollide then continue end
		local c,h=p.CFrame.Position,p.Size*.5
		if math.abs(c.X-at.X)>.05 or math.abs(at.Z-c.Z)>h.Z-3 then continue end
		local function piece(y0,y1,z0,z1)
			local n=p:Clone()
			n:ClearAllChildren()
			n.Size,n.CFrame=V(p.Size.X,y1-y0,z1-z0),C(c.X,(y0+y1)*.5,(z0+z1)*.5)
			n:SetAttribute("Cut","WashRoom")
			n.Parent=lane
		end
		local a,b=at.Z-wide*.5,at.Z+wide*.5
		piece(c.Y-h.Y,c.Y+h.Y,c.Z-h.Z,a)
		piece(c.Y-h.Y,c.Y+h.Y,b,c.Z+h.Z)
		piece(at.Y+high,c.Y+h.Y,a,b)
		p.CanCollide,p.CanQuery,p.CastShadow,p.Transparency=false,false,false,1
		p:SetAttribute("Cut","WashRoom")
		return true
	end
	return false
end

local function survey(world,place)
	local nav=world:FindFirstChild("Navigation")
	if not nav then return end
	for _,row in {{"WashDoor",place.Door.lane,"JL07L02_3,JL07L02_4"},{"WashIn",V(49.5,place.Floor+place.Height,place.Middle),"WashDoor"}} do
		if nav:FindFirstChild(row[1]) then continue end
		local mark=Instance.new("Part")
		mark.Name=row[1]
		mark.Size,mark.Transparency=V(1,1,1),1
		mark.Anchored,mark.CanCollide,mark.CanTouch,mark.CanQuery=true,false,false,false
		mark.CFrame,mark.Position=C(row[2]),row[2]
		mark:SetAttribute("Room","")
		mark:SetAttribute("Links",row[3])
		mark.Parent=nav
	end
end

function Shell.open(world,model,place)
	place=place or require(game:GetService("ReplicatedStorage").Blackout.WashPlace)
	assert(part(world,place),"No wall to open for the wash room")
	model.Parent=world.Scenery
	survey(world,place)
	Shell.leaf(model,false)
	return model
end

-- Nothing walks in through a door that is shut.
function Shell.gate(ctx,on)
	local h=ctx.hunter
	local nav=type(h)=="table" and h.nav
	local node=nav and nav.byId and nav.byId.WashIn
	if not node or (node.shut~=true)==on then return end
	node.shut=not on
	nav.revision+=1
end
return table.freeze(Shell)
