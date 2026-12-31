--!nonstrict
-- The board on the wall, worked by hand. Nine glazed caps, each with the name of
-- the room it feeds. The one under the sight is the one a finger goes to: it sinks,
-- it knocks, it comes back up, and the building does the rest.
--
-- Focus says which cap is being looked at and Controls sends the word. This only
-- moves what is seen, so with it gone the board still works.
--   ctx.capCue   {part, cap, at, dead}. The last press by this player, by os.clock
local Players=game:GetService("Players")
local Leather=require(script.Parent:WaitForChild("GripLeather",10))
local View={}
View.__index=View
local V,C,A,RGB=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local pi,min,max,clamp=math.pi,math.min,math.max,math.clamp

-- There and back, which is as long as Controls keeps the hand for, and when it lands.
local PRESS,MEETS=.46,.13
View.Press=PRESS
-- How far a cap goes in, how long it is held there, and how long it takes to rise.
local DEEP,STAY,RISE=.075,.12,.11
-- As far from the eye as one finger gets on an arm that does not stretch. A cap that
-- is further off is touched on the same line of sight, that much nearer.
local ARM=2.4
-- The wrist hangs down and out to the side, where the elbow is.
local LIE=.34
-- Off the bottom of the view, where a hand is when it is not wanted.
local AWAY=C(.62,-1.38,-1.12)*A(.55,.22,-.2)
local INK=RGB(14,18,14)
local DENSITY=160
local NEAR=9

local function ease(t) t=clamp(t,0,1) return t*t*(3-2*t) end

function View.new(ctx)
	local model=Instance.new("Model")
	model.Name="Pointing hand"
	return setmetatable({ctx=ctx,boards={},batch={model=model,parts={},frames={}},moving={},nextLook=0},View)
end

-- Boards ------------------------------------------------------------------------------
-- The number was all there was. Somebody who has never been here knows no numbers.
local function name(cap,n,words)
	local old=cap:FindFirstChild("Print")
	if old then old.Enabled=false end
	local ui=Instance.new("SurfaceGui")
	ui.Name,ui.Face="Room",Enum.NormalId.Front
	ui.SizingMode,ui.PixelsPerStud=Enum.SurfaceGuiSizingMode.PixelsPerStud,DENSITY
	ui.LightInfluence,ui.MaxDistance=if old then old.LightInfluence else .38,16
	for i,row in {{"0"..n,Enum.Font.Code,20,.02,.46},{words,Enum.Font.RobotoCondensed,16,.46,.46}} do
		local t=Instance.new("TextLabel")
		t.Name=if i==1 then "Number" else "Name"
		t.BackgroundTransparency=1
		t.Font,t.TextSize,t.Text,t.TextColor3=row[2],row[3],row[1],INK
		t.Position,t.Size=UDim2.fromScale(0,row[4]),UDim2.fromScale(1,row[5])
		t.Parent=ui
	end
	ui.Parent=cap
	return old,ui
end
local function find(self)
	local scenery=self.ctx.world:FindFirstChild("Scenery")
	if not scenery then return end
	for i=1,9 do
		local code="L0"..i
		if self.boards[code] then continue end
		local model=scenery:FindFirstChild("Board"..code)
		if not model then continue end
		local caps={}
		for n=1,9 do
			local part=model:FindFirstChild("K"..n)
			if not part then break end
			caps[n]={part=part,home=part.CFrame,n=n,deep=0}
		end
		-- It is still on its way here. Ask again.
		if #caps<9 then continue end
		for n,cap in caps do cap.old,cap.ui=name(cap.part,n,self.ctx.rules.Rooms["L0"..n]:upper()) end
		self.boards[code]={caps=caps,at=caps[5].home.Position}
	end
end

local function sound(self,cap,dead)
	local mix=self.ctx.audio and self.ctx.audio.mix
	if not mix then return end
	if not dead and mix.record and self.ctx.state and self.ctx.state.night
		and mix:record("b_board_switch",cap.home.Position,20,.52,1,3) then return end
	-- Into a dead board it is a finger on a bit of pottery.
	mix:shot("Switch",cap.home.Position,20,if dead then .5 else .95,if dead then .62 else .8,3)
	if not dead then mix:shot("Lever",cap.home.Position,20,.34,1.5,2) end
end
-- mine is whether there is a hand of ours to draw on the end of it.
local function press(self,cap,dead,mine,at)
	self.moving[cap]={at=at,dead=dead,met=false}
	if mine then self.hand={cap=cap,at=at} end
end

local function sink(self,clock)
	for cap,row in self.moving do
		local t=clock-row.at-MEETS
		if t>=0 and not row.met then
			row.met=true
			sound(self,cap,row.dead)
		end
		local deep=if t<0 then 0 elseif t<STAY then min(1,t/.035) else 1-ease((t-STAY)/RISE)
		if deep~=cap.deep then
			cap.deep=deep
			if cap.part.Parent then cap.part.CFrame=cap.home*C(0,0,DEEP*deep) end
		end
		if t>STAY+RISE then self.moving[cap]=nil end
	end
end

-- Somebody else's finger. The state says who asked and not from where, but there is
-- only ever one board they can reach.
local function others(self,s,clock)
	local p=s.grid and s.grid.pending
	local stamp=p and p.room..p.at
	-- Walked in on one already under way. That finger has gone.
	local late=not self.seen
	self.seen=true
	if stamp==self.stamp then return end
	self.stamp=stamp
	if not p or late or p.slot==self.ctx.me.slot then return end
	local q=s.crew[tostring(p.slot)]
	local player=q and Players:GetPlayerByUserId(q.userId)
	local root=player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local n=tonumber(p.room:sub(3))
	if not root or not n then return end
	for _,board in self.boards do
		if (board.at-root.Position).Magnitude<NEAR then press(self,board.caps[n],false,false,clock-MEETS) return end
	end
end

-- The hand -------------------------------------------------------------------------------
local function hide(self)
	self.hand=nil
	local batch=self.batch
	if not batch.model.Parent then return end
	batch.model.Parent=nil
	if self.rig then self.rig:show(batch,1,C(),nil,nil,1) end
	table.clear(batch.parts)
	table.clear(batch.frames)
	self.rig=nil
end
-- One finger out, square to the board, and the palm that goes with it.
function View.point(home,tip,eye)
	local at=home*tip
	local way=at-eye.Position
	local far=way.Magnitude
	if far>ARM then at=eye.Position+way*(ARM/far) end
	return Leather.palm(C(at)*home.Rotation*A(0,pi,0)*A(0,0,LIE),"Point")
end
local function reach(self,clock)
	local row,ctx=self.hand,self.ctx
	if not row then return end
	local t=clock-row.at
	local camera,me=workspace.CurrentCamera,ctx.me
	local rig=ctx.grip and ctx.grip.rig
	if t>=PRESS or not camera or not rig or not me or me.life~="Up" or ctx.modal or ctx.biteCamera
		or ctx.haulView and ctx.haulView:busy() then hide(self) return end
	local eye=camera.CFrame
	local cap=row.cap
	local contact=View.point(cap.home,V(0,0,-cap.part.Size.Z*.5+DEEP*cap.deep),eye)
	local back=MEETS+STAY
	local k=if t<MEETS then ease(t/MEETS) elseif t<back then 1 else 1-ease((t-back)/(PRESS-back))
	local batch=self.batch
	table.clear(batch.parts)
	table.clear(batch.frames)
	self.rig=rig
	if not batch.model.Parent then batch.model.Parent=workspace end
	rig:show(batch,1,eye,(eye*AWAY):Lerp(contact,k),"Point",1)
	if #batch.parts>0 then workspace:BulkMoveTo(batch.parts,batch.frames,Enum.BulkMoveMode.FireCFrameChanged) end
end

function View:step(_dt)
	local ctx,clock=self.ctx,os.clock()
	local s=ctx.state
	if not s or not ctx.me then return end
	if not s.night or s.phase~="Active" then
		if self.hand then hide(self) end
		return
	end
	if clock>=self.nextLook then
		self.nextLook=clock+(if next(self.boards) then 4 else .5)
		find(self)
	end
	local cue=ctx.capCue
	if cue then
		ctx.capCue=nil
		local board=cue.part and self.boards[cue.part:GetAttribute("Key") or ""]
		if board then press(self,board.caps[cue.cap],cue.dead,true,cue.at) end
	end
	others(self,s,clock)
	sink(self,clock)
	reach(self,clock)
end

function View:destroy()
	hide(self)
	for _,board in self.boards do
		for _,cap in board.caps do
			if cap.part.Parent then cap.part.CFrame=cap.home end
			if cap.old then cap.old.Enabled=true end
			cap.ui:Destroy()
		end
	end
	table.clear(self.boards)
	table.clear(self.moving)
	self.batch.model:Destroy()
end
return View
