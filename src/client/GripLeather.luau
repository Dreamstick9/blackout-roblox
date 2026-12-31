-- A pair of arms. Geometry is prepared outside the camera callback: immutable
-- meshes for the hands and the two halves of a sleeve, with native pieces on
-- low-budget clients. GripShape says how long an arm is and which way it bends.
local Parts=require(script.Parent.GripParts)
local Shape=require(script.Parent.GripShape)
local Leather={}
Leather.__index=Leather
local V,C,A,RGB=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local hide,trim,canvas=RGB(136,91,58),RGB(81,61,45),Shape.Canvas
local M=Enum.Material
local cloth={Sleeve=true,Upper=true}
-- What a sleeve is until it has its own weave. The engine's Fabric is a knit with ribs in
-- it as wide as a finger, and a hand's breadth from the eye it is a sock.
local PLAIN=M.Rubber
-- GripCloth, from the first pair of hands on.
local weave
-- Mesh, side and shape, in the order they are wanted. Only a right hand turns knobs.
local jobs={{"Sleeve",1,"Sleeve"},{"GripR",1,"Grip"},{"GripL",-1,"Grip"},{"ReachR",1,"Reach"},{"ReachL",-1,"Reach"},
	{"Upper",1,"Upper"},{"PinchR",1,"Pinch"},{"PointR",1,"Point"}}
Leather.Kinds={"Sleeve","Upper","Grip","Reach","Pinch","Point"}
local shapes={"Grip","Reach","Pinch","Point"}
function Leather.tint(kind:string):Color3
	-- The hook-marked crew wear the same charcoal work gloves in both views.
	return if cloth[kind] then Color3.new(1,1,1) else RGB(67,111,161)
end

local function fallback(side:number,kind:string)
	local bag=Parts.new(kind)
	local function round(name,cf,size,color)
		bag:make(name,cf,size,color,if cloth[kind] then PLAIN else M.Leather,Enum.PartType.Ball)
	end
	if kind=="Sleeve" then
		-- All fallback sleeve sections use local Z as their long axis.
		round("Canvas",C(0,0,.70),V(.34,.32,1.16),canvas)
		round("Cuff",C(0,0,.09),V(.26,.24,.34),RGB(32,38,37))
		round("Fold",C(0,0,.19),V(.30,.28,.15),RGB(46,42,37))
		round("Elbow",C(0,0,Shape.Fore),V(.33,.31,.33),canvas)
		return bag
	elseif kind=="Upper" then
		round("Canvas",C(0,0,Shape.Upper*.5),V(.38,.39,Shape.Upper+.28),canvas)
		return bag
	end
	round("Palm",C(0,.107,.163)*A(.242,0,0),V(.358,.188,.455),hide)
	round("Thumb",C(-.157*side,.028,.142)*A(-.91,.46*side,0),V(.135,.131,.318),hide)
	round("Reinforcement",C(0,.169,.13),V(.256,.105,.23),trim)
	for j=1,4 do
		local x=(j-2.5)*.091*side
		local length=(if j==4 then .21 else .264)
		if kind=="Reach" or kind=="Point" and j==1 then
			round("Finger",C(x,.125,-.092)*A(-.148,-x*.69,0),V(.096,.105,length+.132),hide)
		elseif kind=="Pinch" then
			round("Finger",C(x,.114,-.045)*A(-.42,0,0),V(.096,.112,length+.05),hide)
			round("Finger",C(x*.8,.008,-.150)*A(-1.05,0,0),V(.091,.098,length-.04),hide)
		else
			round("Finger",C(x,.124,-.014)*A(-.297,0,0),V(.097,.124,length),hide)
			round("Finger",C(x,.018,-.116),V(.095,.225,.109),hide)
			round("Pad",C(x,-.096,-.069)*A(-.43,0,0),V(.091,.088,.173),trim)
		end
	end
	return bag
end

local function replaceProfile(self,side,kind,part,center)
	local function replace(hand,p)
		local bag=Parts.new(kind)
		bag:add(p,kind,C(center),Leather.tint(kind),if cloth[kind] then PLAIN else M.Leather)
		hand[kind]:destroy()
		hand[kind]=bag
	end
	-- One sleeve does for both arms.
	if cloth[kind] then replace(self.hands[-side],part:Clone()) end
	replace(self.hands[side],part)
end

-- A hand profile can arrive on its own. Keep both cloth halves native until
-- the whole sleeve is available, even if the mesh budget runs out in between.
local function install(self,side,kind,part,center)
	if cloth[kind] then
		local other=self.waiting
		if not other then
			self.waiting={kind=kind,part=part,center=center}
			return
		end
		self.waiting=nil
		replaceProfile(self,side,other.kind,other.part,other.center)
	end
	replaceProfile(self,side,kind,part,center)
end

-- Whether the server has a shelf of them. If it may not make any, neither may a client, and
-- it still tries for itself as it always has.
local function stocks()
	local shared=game:GetService("ReplicatedStorage"):FindFirstChild("Blackout")
	local makes=shared and shared:FindFirstChild("Makes")
	if makes then
		local policy=require(makes)
		return policy.client(shared,20),policy.saved(shared)
	end
	return game:GetService("RunService"):IsStudio()
end
local function wanted(self,kind) return self.only==nil or cloth[kind] or self.only[kind]==true end

-- Studio test clients can disallow EditableMesh allocation. The sandboxed
-- Studio server supplies one static copy of each original profile. Keep
-- existing fallback pieces until the individual profile has replicated.
local function fromShelf(self,saved)
	local storage=game:GetService("ReplicatedStorage"):WaitForChild("Blackout",10)
	if self.closed or not storage then return end
	local shelf=storage:WaitForChild("Profiles",if saved then 150 else 30)
	if self.closed or not shelf then return end
	local pending={}
	for _,job in jobs do if wanted(self,job[3]) then pending[job[1]]={job[2],job[3]} end end
	-- A slow server is still at it after that, and says so by not having said that it is done.
	-- A saved shelf says Complete before any of its gloves have come down the line.
	local endAt,latest=os.clock()+38,os.clock()+150
	while not self.closed and os.clock()<latest and (saved or os.clock()<endAt or shelf:GetAttribute("Complete")==nil) do
		for id,entry in pending do
			local piece=shelf:FindFirstChild(id)
			local center=piece and piece:GetAttribute("Center")
			if piece and piece:IsA("MeshPart") and typeof(center)=="Vector3" then
				install(self,entry[1],entry[2],piece:Clone(),center)
				pending[id]=nil
			end
		end
		if not next(pending) then return end
		task.wait(.17)
	end
end

local function prepare(self,side:number,kind:string)
	local asset=game:GetService("AssetService")
	local edit,center,frozen
	local ok,part=pcall(function()
		edit=assert(asset:CreateEditableMesh(),"no editable mesh budget")
		center=Shape.loft(edit,side,kind,function()
			task.wait()
			assert(not self.closed,"gloves put away")
		end)
		-- One that can still be written to takes a tenth of all the room there is, whatever is
		-- in it. Where the engine will make a copy that cannot be, that is the one to wear.
		local content=Content.fromObject(edit)
		local shared,status,still=pcall(function() return asset:CreateDataModelContentAsync(content) end)
		if shared and still and status==Enum.CreateContentResult.Success then content,frozen=still,true end
		local piece=asset:CreateMeshPartAsync(content,{CollisionFidelity=Enum.CollisionFidelity.Box})
		piece.Size=edit:GetSize()
		return piece
	end)
	if not ok or self.closed then
		if edit then edit:Destroy() end
		if ok then part:Destroy()
		elseif not self.closed then warn("[BLACKOUT] Native gloves / "..tostring(part)) end
		return false
	end
	if frozen then edit:Destroy() else table.insert(self.meshes,edit) end
	install(self,side,kind,part,center)
	return true
end

-- only names the shapes this pair of hands will ever make, if it is not all of them.
-- There is a limit to how many meshes anybody may cut.
function Leather.new(only:{[string]:boolean}?)
	local self=setmetatable({hands={},meshes={},closed=false,only=only},Leather)
	for _,side in {-1,1} do
		local hand={}
		for _,job in jobs do
			if (job[2]==side or cloth[job[3]]) and wanted(self,job[3]) then hand[job[3]]=fallback(side,job[3]) end
		end
		self.hands[side]=hand
	end
	weave=weave or require(script.Parent.GripCloth)
	-- Spread across frames. Stop at the first failure to preserve the rest
	-- of the client's memory budget. Fallback geometry has the same anchors.
	task.defer(function()
		if not self.closed then weave.begin() end
		local stocked,saved=stocks()
		if stocked then
			fromShelf(self,saved)
			return
		end
		for _,job in jobs do
			if not wanted(self,job[3]) then continue end
			if self.closed or not prepare(self,job[2],job[3]) then return end
			task.wait()
		end
	end)
	return self
end

-- The palm that goes with fingers on a thing, and with a fist it is the same.
function Leather.palm(on:CFrame,kind:string):CFrame
	return if kind=="Pinch" or kind=="Point" then on*Shape.hold(1,kind):Inverse() else on
end
-- Where the elbow would be with the palm there. For whoever has yet to decide how
-- the hand lies.
function Leather.elbow(eye:CFrame,grip:CFrame,side:number,sway:Vector3?,raise:number?):Vector3
	local shoulder=Shape.shoulder(side,eye.LookVector.Y)
	if sway then shoulder+=sway end
	local _,elbow=Shape.bend(shoulder,eye:PointToObjectSpace(grip*Shape.wrist(side)),side,raise)
	return eye*elbow
end

-- One arm for one frame. grip is the palm in the world. scale draws the whole arm
-- smaller and that much nearer the eye, so it looks the same and no wall is in
-- it. sway is where the shoulder has been thrown, as the eye has it, and raise puts
-- the elbow out to the side. Returns where the hand went, which is on the grip
-- unless no arm would reach that far, and the sleeve: at the wrist, +Z to the elbow.
function Leather:show(batch,side:number,eye:CFrame,grip:CFrame?,kind:string?,scale:number,sway:Vector3?,raise:number?):(CFrame?,CFrame?)
	local hand=self.hands[side]
	if not grip then
		for _,bag in hand do bag:hide() end
		return nil
	end
	local shape=if kind and hand[kind] then kind else "Grip"
	for _,name in shapes do if name~=shape and hand[name] then hand[name]:hide() end end
	local rel=eye:ToObjectSpace(grip)
	local turn=rel.Rotation
	local at,off=rel.Position/scale,turn*Shape.wrist(side)
	local shoulder=Shape.shoulder(side,eye.LookVector.Y)
	if sway then shoulder+=sway end
	local part=Shape.within(at,off,shoulder)
	if part<1 then
		at*=part
		grip=eye*(turn+at*scale)
	end
	hand[shape]:draw(batch,grip,scale)
	-- Every arm goes through here, whoever cut it and whenever the weave came.
	if weave then
		weave.wear(hand.Sleeve)
		weave.wear(hand.Upper)
	end
	local wrist=at+off
	local top,elbow,point=Shape.bend(shoulder,wrist,side,raise)
	-- The crook is on the side the elbow does not point to.
	local fore=eye*(CFrame.lookAt(wrist,wrist*2-elbow,-point).Rotation+wrist*scale)
	hand.Sleeve:draw(batch,fore,scale)
	hand.Upper:draw(batch,eye*(CFrame.lookAt(elbow,elbow*2-top,-point).Rotation+elbow*scale),scale)
	return grip,fore
end

function Leather:destroy()
	if self.closed then return end
	self.closed=true
	if self.waiting then self.waiting.part:Destroy() self.waiting=nil end
	for _,hand in self.hands do
		for _,bag in hand do bag:destroy() end
	end
	for _,mesh in self.meshes do mesh:Destroy() end
	table.clear(self.meshes)
end
return Leather
