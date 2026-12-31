-- The empty fifth hook is a position in the bed frame, not a camera effect.
local Patterns=require(script.Parent.WorkwearPatterns)
local V,C,A,RGB=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local Room={}
Room.__index=Room
local M=Enum.Material
local iron,soot,steel=RGB(48,50,45),RGB(20,22,22),RGB(80,77,67)
local enamel,shade,paper,cloth=RGB(52,57,48),RGB(36,41,36),RGB(112,103,79),RGB(96,88,68)
local metal,rusted=M.Metal,M.CorrodedMetal

-- The only light in here comes down the well outside and through the blind, and no wire of ours
-- goes to it. It lies in bars on the wet tiles, toward whoever comes in from the west, and
-- everything between is black in front of it: the arm of the lamp, the drip, the bed, the hats.
-- What comes back lies on the floor before the nest and nowhere else.
Room.look={
	lead={at=V(89.4,23.2,71.5),target=V(72,12.5,72.3),color=RGB(150,186,205),range=48,angle=80,power=22,
		back=1.3,round=38,returnAt=V(77.5,16.2,74),returnColor=RGB(150,186,205)},
	weather=true,
	haze=V(84,18,72),
	dress={
		-- The window. The pane goes with its violet grain, what glows behind it does not. Frame and
		-- blind are only outlines before it.
		{"Interior/Glazing",hide=true},
		{"Interior/Mullion",tint=soot,material=metal},{"Interior/Transom",tint=soot,material=metal},{"Interior/Louvre",tint=soot,material=metal},
		{"Interior/Side",tint=RGB(26,30,31)},{"Interior/Flashing",tint=RGB(20,22,22),material=metal},{"Interior/Well",tint=RGB(12,16,18)},
		{"Interior/Coping",tint=iron,material=metal},{"Interior/Cable drop",tint=soot},{"Interior/Coupling",tint=soot},
		-- Overhead.
		{"Interior/Web",tint=RGB(42,42,37),material=metal},{"Interior/Flange",tint=RGB(42,42,37),material=metal},
		{"Interior/Socket",tint=RGB(44,42,36),material=rusted},{"Interior/Lap",tint=soot},{"Interior/Wireway",tint=RGB(42,42,37),material=metal},
		{"Interior/Bulkhead shoe",tint=iron,material=metal},{"Interior/Nipple",tint=iron},{"Interior/Clip",tint=iron},
		-- The washstand. A steel mirror without its silver on tiles that nobody has wiped.
		{"DressingRoom/Washstand/Board",tint=RGB(43,43,36),material=M.CeramicTiles},
		{"DressingRoom/Washstand/Edge",tint=RGB(70,62,50),material=rusted},{"DressingRoom/Washstand/Dull mirror",tint=RGB(30,34,34),material=metal,gloss=.08},
		{"DressingRoom/Washstand/Shade",tint=shade,material=metal},{"DressingRoom/Washstand/Stile",tint=iron,material=metal},
		{"DressingRoom/Washstand/Frame",tint=soot},{"DressingRoom/Washstand/Swan neck",tint=steel},{"DressingRoom/Washstand/Tap",tint=steel},
		{"DressingRoom/Washstand/Cross",tint=steel},{"DressingRoom/Washstand/Rose",tint=steel},{"DressingRoom/Washstand/Nozzle",tint=steel},
		{"DressingRoom/Washstand/Supply",tint=iron},{"DressingRoom/Washstand/Elbow",tint=iron},{"DressingRoom/Washstand/Nut",dim=.55},
		{"DressingRoom/Washstand/Soap",tint=RGB(86,74,50)},{"DressingRoom/Washstand/Dish",tint=shade},{"DressingRoom/Washstand/Indicator",dim=.6},
		-- The long counter and the boards over it. Its white doors were the brightest thing in the room.
		{"DressingRoom/Sterile/Board",tint=RGB(56,58,50),material=metal},{"DressingRoom/Sterile/Bench",tint=RGB(74,73,65),material=metal},
		{"DressingRoom/Sterile/Carcass",tint=shade,material=metal},{"DressingRoom/Sterile/Door",tint=enamel,material=metal},
		{"DressingRoom/Sterile/Pull",tint=steel},{"DressingRoom/Sterile/Toe",tint=soot},{"DressingRoom/Sterile/Tray",tint=iron},
		{"DressingRoom/Sterile/Upright",tint=iron},{"DressingRoom/Sterile/Nosing",tint=iron},{"DressingRoom/Sterile/Brace",tint=iron},
		{"DressingRoom/Sterile/Pack",tint=cloth},{"DressingRoom/Sterile/Tape",dim=.5},
		-- The press with the linen.
		{"DressingRoom/Press/Carcass",tint=enamel,material=metal},{"DressingRoom/Press/Cornice",tint=enamel,material=metal},
		{"DressingRoom/Press/Lower door",tint=enamel,material=metal},{"DressingRoom/Press/Lower",tint=shade,material=metal},
		{"DressingRoom/Press/Back",tint=RGB(30,34,30),material=metal},{"DressingRoom/Press/Reveal",tint=soot},{"DressingRoom/Press/Plinth",tint=soot},
		{"DressingRoom/Press/Rail",tint=enamel,material=metal},{"DressingRoom/Press/Stile",tint=enamel,material=metal},{"DressingRoom/Press/Strike",tint=enamel,material=metal},
		{"DressingRoom/Press/Hinge",tint=iron},{"DressingRoom/Press/Handle",tint=steel},{"DressingRoom/Press/Parcel",tint=cloth},
		{"DressingRoom/Press/Stock",tint=cloth},{"DressingRoom/Press/Tape",dim=.5},{"DressingRoom/Press/Seal",dim=.6},
		-- The counter by the door of the Laboratory, and the shelf over it.
		{"Bench",tint=shade,material=metal},{"Top",tint=RGB(72,72,64),material=metal},{"Kick",tint=soot},
		{"DressingRoom/Face",tint=enamel,material=metal},{"DressingRoom/Pull",tint=steel},{"DressingRoom/Recess",tint=soot},{"DressingRoom/Edge",tint=iron},
		{"DressingRoom/Back",tint=RGB(56,60,51),material=metal},{"DressingRoom/Shelf",tint=iron,material=metal},{"DressingRoom/Rail",tint=iron},{"DressingRoom/Bracket",tint=iron},
		{"DressingRoom/Dispenser",tint=RGB(74,72,60),material=metal},{"DressingRoom/Bezel",tint=iron},{"DressingRoom/Sheet",tint=paper},
		{"DressingRoom/Roll",tint=cloth},{"DressingRoom/Pad",dim=.5},{"DressingRoom/Tie",dim=.6},{"DressingRoom/Cotton",tint=cloth},{"DressingRoom/Core",dim=.5},
		{"DressingRoom/Rim",tint=steel},{"DressingRoom/Envelope",tint=paper},{"DressingRoom/Hook",tint=iron},{"DressingRoom/Loop",tint=iron},
		{"DressingRoom/Neck",dim=.5},{"DressingRoom/Shoulder",dim=.5},{"DressingRoom/Stopper",dim=.5},{"DressingRoom/Stripe",dim=.5},{"DressingRoom/Vial",dim=.5},
		-- A clock that thirty years of smoke have been at.
		{"DressingRoom/Clock/Enamel",tint=RGB(104,96,73)},{"DressingRoom/Clock/Bezel",tint=RGB(62,52,41),material=rusted},{"DressingRoom/Clock/Case",tint=soot},
		{"DressingRoom/Clock/Tick",tint=RGB(26,25,21)},{"DressingRoom/Clock/Hand",tint=RGB(20,19,17)},{"DressingRoom/Clock/Pin",dim=.5},
		-- The gas rail over the bed, and the chart at its foot.
		{"DressingRoom/Treatment/Rail",tint=RGB(36,40,36),material=metal},{"DressingRoom/Treatment/Inlay",tint=RGB(56,54,46),material=metal},
		{"DressingRoom/Treatment/Pivot plate",tint=RGB(54,54,46),material=metal},{"DressingRoom/Treatment/Coupling",tint=RGB(84,66,42)},{"DressingRoom/Treatment/Insert",dim=.55},
		{"DressingRoom/Oxygen/Gauge",tint=RGB(112,103,79)},{"DressingRoom/Oxygen/Casing",tint=steel},{"DressingRoom/Oxygen/Trap",dim=.5},{"DressingRoom/Oxygen/Fluid",dim=.4},
		{"DressingRoom/Oxygen/Stem",dim=.5},{"DressingRoom/Oxygen/Clip",tint=iron},{"DressingRoom/Oxygen/Hose",dim=.5},
		{"DressingRoom/Notes",tint=RGB(118,109,84)},{"DressingRoom/Clipboard",dim=.55},{"DressingRoom/Clip",tint=steel},{"DressingRoom/Band",dim=.5},{"DressingRoom/Rule",dim=.6},
		{"DressingRoom/Infusion/Mast",tint=iron},{"DressingRoom/Infusion/Tube",tint=iron},{"DressingRoom/Infusion/Hanger",tint=iron},{"DressingRoom/Infusion/Hook",tint=iron},
		{"DressingRoom/Infusion/Clip",tint=iron},{"DressingRoom/Infusion/Band",tint=iron},{"DressingRoom/Infusion/Wire",tint=iron},{"DressingRoom/Infusion/Shoe",tint=iron},
		{"DressingRoom/Infusion/Label",tint=paper},{"DressingRoom/Infusion/Line",tint=RGB(70,64,50)},{"DressingRoom/Infusion/Clamp",tint=paper},{"DressingRoom/Infusion/Seal",dim=.6},
		-- Pipes to the radiator and to the reader of the films.
		{"DressingRoom/Heating/Riser",tint=iron},{"DressingRoom/Heating/Saddle",tint=iron},{"DressingRoom/Heating/Collar",tint=iron},{"DressingRoom/Heating/Union",tint=iron},
		{"DressingRoom/Heating/Valve",dim=.6},{"DressingRoom/Heating/Tail",dim=.6},{"DressingRoom/Heating/Boss",dim=.6},
		{"DressingRoom/Illuminator/Tail",tint=iron},{"DressingRoom/Illuminator/Conduit",tint=iron},{"DressingRoom/Illuminator/Cover",tint=iron},
		{"DressingRoom/Illuminator/Box",tint=iron},{"DressingRoom/Illuminator/Foot",tint=iron},{"DressingRoom/Illuminator/Ear",tint=iron},{"DressingRoom/Illuminator/Gland",dim=.5},
		-- The chemical cabinet keeps its lock and its windows. They have to be read.
		{"Scenery/Reagent/Cornice",tint=RGB(66,72,62),material=metal},
		{"Scenery/Hides/Hide04/Shim",dim=.45},
		-- What has come out of the drawers and been walked on.
		{"Scenery/Litter/Sheet",tint=RGB(60,55,43)},
	},
}
local unseat=(C(-.1,.2,.3)*A(0,math.rad(6),0)):Inverse()
local names={"Dee","Hollis","Reyes","Pike"}
local dyes={RGB(182,172,136),RGB(188,124,47),RGB(172,163,128),RGB(151,67,27)}
local stitches={ADE="HOLLIS",VOSS="DEE",KEIR="REYES"}
local hands={Dee=Enum.Font.SpecialElite,Hollis=Enum.Font.PatrickHand,Reyes=Enum.Font.IndieFlower,Pike=Enum.Font.Bangers}
local legacy={Hat=true,Brim=true,Pass=true,Lanyard=true}

local function seat(base,i)
	return base*C(-3.66,0,(i-3)*1.12)*A(0,math.pi/2,0)
end

local function pass(parent,at,name)
	local card=Instance.new("Part")
	card.Name,card.Size="Pass",V(.56,.76,.022)
	card.CFrame=at*C(0,.036,-1.01)*A(math.pi/2,0,math.pi)
	card.Anchored,card.CanCollide,card.CanTouch,card.CanQuery,card.CastShadow=true,false,false,false,false
	card.Color,card.Material=RGB(179,162,118),Enum.Material.Cardboard
	local ink=Instance.new("SurfaceGui")
	ink.LightInfluence,ink.MaxDistance,ink.Face=1,32,Enum.NormalId.Front
	ink.SizingMode,ink.PixelsPerStud=Enum.SurfaceGuiSizingMode.PixelsPerStud,220
	local text=Instance.new("TextLabel")
	text.Size,text.BackgroundTransparency=UDim2.fromScale(1,1),1
	text.TextColor3,text.Font,text.TextSize=RGB(39,39,30),hands[name],28
	text.Text=string.upper(name)
	text.Parent,ink.Parent,card.Parent=ink,card,parent
end

local function vanish(self,p)
	if self.hidden[p]==nil then
		self.hidden[p]=p.Transparency
		p.Transparency=1
	end
	for _,ui in p:GetChildren() do
		if ui:IsA("SurfaceGui") and self.labels[ui]==nil then
			self.labels[ui]=ui.Enabled
			ui.Enabled=false
		end
	end
end

-- Each helmet and the underquilt can arrive independently. Keep the
-- native card until the mesh carrying all four passes has arrived.
-- He has made the row and written the names before he has the hats. In the first two acts those
-- still lie where each of the four was taken.
local function fallback(self,home)
	local skins=workspace:FindFirstChild("Skins_L07")
	local cards=not skins or not skins:FindFirstChild("NestHollow")
	for i,name in names do
		local sculpted=skins and skins:FindFirstChild("Hat"..name)
		for _,p in if sculpted then sculpted:GetDescendants() else {} do
			if not p:IsA("BasePart") then continue end
			if not home then vanish(self,p)
			elseif self.hidden[p] then
				p.Transparency=self.hidden[p]
				self.hidden[p]=nil
			end
		end
		local native=home and not sculpted
		if native and not self.hats[i] then
			local hat=Patterns.returnedCap(seat(self.base,i),nil,dyes[i])
			hat.Parent=self.row
			self.hats[i]=hat
		elseif not native and self.hats[i] then
			self.hats[i]:Destroy()
			self.hats[i]=nil
		end
	end
	if cards and not self.cards then
		self.cards=Instance.new("Folder")
		self.cards.Name="Passes"
		for i,name in names do pass(self.cards,seat(self.base,i),name) end
		self.cards.Parent=self.row
	elseif not cards and self.cards then
		self.cards:Destroy()
		self.cards=nil
	end
end

function Room.new(ctx)
	return setmetatable({ctx=ctx,hidden={},labels={},names={},gone={}},Room)
end

function Room:clear()
	if self.group then self.group:Destroy() end
	for part,value in self.hidden do
		if part.Parent then part.Transparency=value end
	end
	for label,value in self.labels do
		if label.Parent then label.Enabled=value end
	end
	for ink,value in self.names do
		if ink.Parent then ink.Text=value end
	end
	table.clear(self.names)
	table.clear(self.hidden)
	table.clear(self.labels)
	self.group,self.row,self.bed,self.slot,self.cap=nil,nil,nil,nil,nil
	self.cards,self.hats,self.scan=nil,nil,nil
end

-- Leave LocalTransparencyModifier entirely to ModelSkins. A late library
-- swaps out the native hats without covering their sculpted replacements.
function Room:show(bed,hollow,slot,home)
	if self.bed~=bed then
		self:clear()
		self.bed=bed
		self.base=hollow*unseat
		self.group=Instance.new("Folder")
		self.group.Name="Medical returns"
		self.group.Parent=workspace
		self.row=Instance.new("Folder")
		self.row.Name="Shift"
		self.row.Parent=self.group
		self.hats={}
	end
	local now=self.ctx.now()
	if not self.scan or now>=self.scan then
		self.scan=now+.2
		for _,p in bed:GetChildren() do
			if p.Name=="Coverall" then
				local ui=p:FindFirstChild("Print")
				local ink=ui and ui:FindFirstChild("Ink")
				if ink and stitches[ink.Text] then
					self.names[ink]=ink.Text
					ink.Text=stitches[ink.Text]
				end
			elseif legacy[p.Name] and p:IsA("BasePart") then
				vanish(self,p)
			end
		end
		fallback(self,home)
	end
	if self.slot~=slot then
		if self.cap then self.cap:Destroy() self.cap=nil end
		self.slot=slot
		if slot then
			self.cap=Patterns.returnedCap(seat(self.base,6),slot)
			self.cap.Parent=self.group
		end
	end
end

-- His lamp lies on its back at the foot of the bed and looks up past a stand with a drip. On the ramp
-- from Maintenance one has only this ceiling before one, and whoever goes by the bed goes across it,
-- as wide as the room. It hangs on the wiring of the house like any other.
local LAMP,LOOK,POWER=V(79.22,13.28,70.88),V(77.5,26.5,64),2.6
local function dark(self)
	local low=self.low
	if not low then return end
	self.low=nil
	if low.house and low.house.kit then low.house.kit:forget(low.light) end
	low.part:Destroy()
end
local function burn(self,state,night)
	local ctx=self.ctx
	local house=ctx.roomLight
	if not night or not house or not house.on or ctx.climb and ctx.climb.on or ctx.intro then dark(self) return end
	local low=self.low
	if not low then
		local part=Instance.new("Part")
		part.Name="Lamp under the bed"
		part.Anchored,part.CanCollide,part.CanTouch,part.CanQuery,part.CastShadow=true,false,false,false,false
		part.Size,part.Transparency,part.CFrame=V(.1,.1,.1),1,CFrame.lookAt(LAMP,LOOK)
		local light=Instance.new("SpotLight")
		light.Name,light.Face="Low lamp",Enum.NormalId.Front
		light.Color,light.Range,light.Angle=RGB(224,150,78),28,95
		light.Enabled,light.Brightness,light.Shadows=false,0,true
		light:SetAttribute("RoomPriority",30)
		light.Parent=part
		part.Parent=workspace
		if house.kit then house.kit:track(light,30) end
		low={part=part,light=light,house=house}
		self.low=low
	end
	local power=POWER*(if ctx.lights and ctx.lights.gain then ctx.lights.gain() else 1)
	local event=night.rate
	if event and (event.kind=="Dip" or event.kind=="Sighting") and event.room=="L07" then
		local age=ctx.now()-event.at
		power*=1-(if ctx.settings.reduced then .65 else 1)*math.clamp(math.min(age/.44,1+(event.seconds-age)/.58),0,1)
	end
	if power<.012 then power=0 end
	if math.abs(low.light.Brightness-power)>.008 or power==0 then low.light.Brightness=power end
	low.light.Enabled=power>0
end

-- Their hats are here now, so they are not there any more. Nobody sees one go.
local function gather(self)
	local folder=workspace:FindFirstChild("BlackoutTraces")
	local camera=workspace.CurrentCamera
	for _,group in if folder then folder:GetChildren() else {} do
		if group.Name~="Hat" or self.gone[group] then continue end
		local shell=group:FindFirstChild("Shell")
		if not shell or not camera or (shell.Position-camera.CFrame.Position).Magnitude<70 then continue end
		local kept={}
		for _,p in group:GetDescendants() do
			if p:IsA("BasePart") then
				kept[p]=p.Transparency
				p.Transparency=1
			elseif p:IsA("SurfaceGui") then
				kept[p]=p.Enabled
				p.Enabled=false
			end
		end
		self.gone[group]=kept
	end
end
local function scatter(self)
	for group,kept in self.gone do
		for p,was in kept do
			if not p.Parent then continue end
			if p:IsA("SurfaceGui") then p.Enabled=was else p.Transparency=was end
		end
		self.gone[group]=nil
	end
end

-- Two films hang on the dead reader. The glass keeps a little of the day, enough to see that it
-- is a hand, and that it is the same hand twice. Screening.client works them when there is power.
local function films(self,night)
	local scene=self.ctx.world:FindFirstChild("Scenery")
	local room=scene and scene:FindFirstChild("L07")
	local box=room and room:FindFirstChild("DressingRoom") and room.DressingRoom:FindFirstChild("Illuminator")
	local ballast=box and box:FindFirstChild("Ballast")
	local light=ballast and ballast:FindFirstChildWhichIsA("Light")
	if not light then return end
	local want=if night and not (light.Enabled and light.Brightness>.02) then .4 else 1
	for _,key in {"A","B"} do
		local glass=box:FindFirstChild(key) and box[key]:FindFirstChild("GroundGlass")
		if not glass then continue end
		if want<1 and glass.LightInfluence>.99 then glass.LightInfluence=want
		elseif want==1 and math.abs(glass.LightInfluence-.4)<.001 then glass.LightInfluence=1 end
	end
end

-- On the actual unbanded sleeper only. It feels for the missing weight,
-- holds the curl for a breath and releases it. Never start a second clock.
local function ease(t)
	t=math.clamp(t,0,1)
	return t*t*(3-2*t)
end
function Room:step()
	local ctx=self.ctx
	local state,me=ctx.state,ctx.me
	local night=state and state.phase=="Active" and state.night
	ctx.emptyHand=nil
	local viewer=ctx.watching or me
	local camera=workspace.CurrentCamera
	burn(self,state,night)
	if not self.due or ctx.now()>=self.due then
		self.due=ctx.now()+.5
		films(self,night)
		if night and night.act>=3 then gather(self) elseif next(self.gone) then scatter(self) end
	end
	local here=viewer and (viewer.room=="L07" or camera and (camera.CFrame.Position-V(82.5,13,75)).Magnitude<62)
	if not night or not viewer or viewer.life~="Up" or not here
		or ctx.climb and ctx.climb.on or ctx.intro then
		if self.group then self:clear() end
		return
	end
	if self.epoch~=state.epoch then
		self:clear()
		self.epoch,self.hushed=state.epoch,nil
	end
	local scene=ctx.world:FindFirstChild("Scenery")
	local bed=scene and (scene:FindFirstChild("Nest") or scene:FindFirstChild("Bedding"))
	local hollow=bed and bed:GetAttribute("Hollow")
	if not hollow then self:clear() return end
	local row=night.rooms and night.rooms.L07
	local mark=if night.hats then night.hats.friend else row and row.saved and row.saved:match("^shut([1-4])$")
	self:show(bed,hollow,mark and tonumber(mark),night.act>=3)
	local cabinet=scene:FindFirstChild("Reagent")
	local door=cabinet and cabinet:FindFirstChild("DoorL")
	local pane=door and door:FindFirstChild("Pane")
	if pane and night.facts and night.facts.glass and cabinet:GetAttribute("Opened")==false and not self.group:FindFirstChild("Wet fingers") then
		for i,length in {.41,.54,.62,.52} do
			local mark=Instance.new("Part")
			mark.Name="Wet fingers"
			mark.Anchored,mark.CanCollide,mark.CanTouch,mark.CanQuery,mark.CastShadow=true,false,false,false,false
			mark.Size=V(.075,length,.018)
			mark.CFrame=pane.CFrame*C((i-2.5)*.12,.42-length/2,-.033)*A(0,0,.07*i)
			mark.Material,mark.Color=Enum.Material.SmoothPlastic,RGB(35,52,47)
			mark.Transparency,mark.Reflectance,mark.Parent=.28,.2,self.group
		end
	end
	local stir=night.stir
	if not row or not row.saved or not stir or stir.phase~="Band" or not stir.bareAt then return end
	local age=ctx.now()-stir.bareAt
	if age<0 or age>=7.6 then return end
	local actor=ctx.world:FindFirstChild("Crawler")
	local root=actor and actor:FindFirstChild("Root")
	if not root or root:GetAttribute("Mode")~="Sleep" or root:GetAttribute("Banded")~=false
		or (root.CFrame.Position-hollow.Position).Magnitude>4 then return end
	if age<3 and self.hushed~=stir.bareAt and ctx.dread and ctx.dread.hush then
		ctx.dread:hush(3-age)
		self.hushed=stir.bareAt
	end
	local slow=ctx.settings and ctx.settings.reduced
	-- A short catch halfway down. No extra movement on reduced effects.
	local reach=ease((age-3)/.68)
	local close=ease((age-4.12)/.62)
	local curl=if slow then .52*ease((age-3)/1.8) else .34*reach+.66*close
	ctx.emptyHand=curl*(1-ease((age-5.12)/2.3))
end

function Room:destroy()
	self.ctx.emptyHand=nil
	dark(self)
	scatter(self)
	films(self,nil)
	self:clear()
end
return Room
