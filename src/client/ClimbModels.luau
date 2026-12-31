--!nonstrict
-- The Climb as the sculptors made it, over the set that works. ClimbSkins is the list of
-- what goes where; this does it, on this screen only, as each thing arrives.
--
-- A skin is never moved by hand. What rides on a lever is welded to the steel that carries
-- the lever's pivot, so whatever moves the lever moves it, and a skin over the floor just
-- stands there. Bodies, handles, lamps and pivots stay the set's own: a plain part that
-- has a skin is not drawn and is otherwise what it was. What has no model is plain.
--
-- For anybody who wants one of the models for themselves:
--   ClimbModels.get(asset)       a copy of it, or nil if it is not here. A Model with its
--                                pivot at the asset's own origin
--   ClimbModels.when(asset, fn)  fn(copy), now or as soon as it is. Returns a cancel function if queued
--   ClimbModels.swap(plate, asset)   a plate of the roof, by what the set calls it (Roof21),
--                                to another state of it, RoofPlateA to RoofPlateE. nil puts
--                                back what it was. true if there is anything to be seen of it
--   ctx.climbModels.passing      0 to 1 while the counterweight goes by, or nil
local package=script.Parent
local Models={}
Models.__index=Models
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local M=Enum.Material
local abs,min,max,floor,ceil,clamp=math.abs,math.min,math.max,math.floor,math.ceil,math.clamp
local FLIP=A(0,math.pi,0)
local FIRE=Enum.BulkMoveMode.FireCFrameChanged

-- Seconds of a frame for putting things up: long before anybody is there, and when they
-- are standing in it already.
local QUIET,HURRY=.0009,.004
-- The act it is all put up in. By the next they may be in the lift.
local ACT=5
-- What is wanted first, by the stage they are in: where they are, and where they will be next.
local NEXT={Jolt={"Car","Shaft"},Doors={"Car","Shaft"},Rise={"Car","Shaft"},Roof={"Shaft","Car"},Jam={"Halt","Car"},Halt={"Halt","Car","Yard"},Pull={"Car","Yard","Shaft"},Fall={"Car","Shaft"},Dawn={"Yard","Car"}}
-- A plain part goes when what is over it is there. The engine takes a moment to draw a thing
-- for the first time, and longer when there is a lot of it: it says when it has read it, and
-- SOAK after that it is on the screen. It does not always say, so nobody waits for more than LATE.
local SOAK,LATE=.25,8
-- Out of sight is a long way down.
local AWAY=C(0,-3000,0)
-- What one of a stand may be stretched by to be the size of the body people run into.
local SMALL,LARGE,STRETCH,HIGHEST=.68,1.35,1.1,8
-- The stuck floor in rectangles: x and z of two corners. The first is the hall by the lift.
local FLOORS={{-19,-16,19,-1.35},{-19,-44.34,-11,-16},{-25,-53.66,-11,-44.34},{-25,-80,-17,-53.66},{-25,-94,25,-80},{17,-80,25,-53.66},{11,-53.66,25,-44.34},{11,-44.34,19,-16}}
local HALL=11.9
-- What is stood in the bodies that people run round, as the set has it.
local STOOD={Crate=true,Batten=true,Band=true,Stencil=true,Riser=true,Flange=true,Clamp=true,Plinth=true,Motor=true,Fin=true,Volute=true,Shaft=true,Outlet=true,Cabinet=true,Door=true,Louvre=true}
local LOOPS,LOOP=5,16
-- How far they go before the bottom of the shaft is out of sight.
local PIT=56
-- How often he has to have stood on a plate for it to be the next one down.
local HITS={2,3}
local PLATES={A=28,B=20,C=10,D=6,E=4}
-- In the name of a part that is one sheet and is seen from both sides of it: see pack.py.
local BOTH=" both"
-- The pipes along the walls of the stuck floor, from there to there. What is written up
-- where they are hangs under them.
local PIPES={7.3,8.4}

local function present(name)
	return if typeof(package)=="Instance" then package:FindFirstChild(name) else package[name]
end
-- Where everybody's things are. Nowhere, before there is a game.
local function commons()
	local fine,folder=pcall(function() return game:GetService("ReplicatedStorage"):FindFirstChild("Blackout") end)
	return fine and folder or nil
end
local Skins,Surface,Places
local function library()
	if Skins==nil then
		local shared=commons()
		local list,look=shared and shared:FindFirstChild("ClimbSkins"),present("ClimbSurface")
		Skins=if list then require(list) else false
		local places=shared and shared:FindFirstChild("ModelPlaces")
		Places=if places then require(places) else nil
		Surface=if look then require(look) else false
	end
	return Skins
end

-- The shelf ------------------------------------------------------------------------------
local shelf
local asked={}
local function store()
	if Places and not Places.enabled(commons(),"Lift") then return nil end
	if shelf and shelf.Parent then return shelf end
	local shared=commons()
	if Places then
		local _,folder=Places.source(shared,"Lift",false)
		shelf=folder
	else
		shelf=shared and shared:FindFirstChild("ClimbModels") or nil
	end
	return shelf
end
-- All of it, or it is not here yet.
local function pattern(asset,other)
	local from=store()
	local m=from and from:FindFirstChild(if other then asset.."Mirror" else asset)
	local count=m and m:GetAttribute("Count")
	return if count and #m:GetChildren()>=count then m else nil
end
local function copy(asset,other)
	local from=pattern(asset,other)
	if not from then return nil end
	local m=from:Clone()
	library()
	for _,p in m:GetChildren() do
		if not p:IsA("BasePart") then continue end
		if Surface then Surface.dress(p) end
		if string.find(p.Name,BOTH,1,true) then pcall(function() p.DoubleSided=true end) end
	end
	return m
end
function Models.get(asset) return copy(asset) end
function Models.when(asset,fn)
	local m=copy(asset)
	if m then fn(m) return end
	local list=asked[asset]
	if not list then list={} asked[asset]=list end
	local request={fn=fn}
	table.insert(list,request)
	return function()
		if not request.fn then return end
		request.fn=nil
		-- During delivery the list is already detached. Leave its order intact.
		if asked[asset]~=list then return end
		table.remove(list,table.find(list,request))
		if #list==0 then asked[asset]=nil end
	end
end
-- A few times a second, and only for as long as somebody is waiting.
local function answer()
	for asset,list in asked do
		if not pattern(asset) then continue end
		asked[asset]=nil
		for _,request in list do
			local fn=request.fn
			if not fn then continue end
			request.fn=nil
			local fine,why=pcall(function() fn(copy(asset)) end)
			if not fine then warn("[BLACKOUT] "..asset.." / "..tostring(why)) end
		end
		return
	end
end
local current
function Models.swap(plate,asset)
	return if current then current:plate(plate,asset) else false
end

-- Out of sight -------------------------------------------------------------------------------
-- Nobody else writes any of these on a plain part. Two skins may want the same one gone.
local function gone(self,row)
	local p=row.part
	local was=self.hidden[p]
	if was then was.count+=1 return end
	was={count=1,clear=p.LocalTransparencyModifier,cast=p.CastShadow,prints={}}
	for _,child in p:GetChildren() do if child:IsA("SurfaceGui") and child.Enabled then table.insert(was.prints,child) end end
	self.hidden[p]=was
	if self.drawn then
		p.LocalTransparencyModifier,p.CastShadow=1,false
		for _,gui in was.prints do gui.Enabled=false end
	end
end
-- What is over it is being put up. It goes when all of that is there, and not before.
local function cover(self,row) table.insert(self.batch.hides,row) end
local function begin(self) self.batch={hides={},items={}} end
-- All of one row of the list is up, or none of it is.
local function finish(self,fine)
	local batch=self.batch
	self.batch=nil
	if not fine then
		local lost={}
		for _,item in batch.items do lost[item]=true end
		for i=#self.items,1,-1 do if lost[self.items[i]] then table.remove(self.items,i) end end
		if self.run then for i=#self.run.riders,1,-1 do if lost[self.run.riders[i]] then table.remove(self.run.riders,i) end end end
		for _,holder in self.holders do
			for i=#holder.parts,1,-1 do
				local m=holder.parts[i].Parent
				for item in lost do if item.model==m then table.remove(holder.parts,i) table.remove(holder.frames,i) break end end
			end
		end
		for item in lost do item.model:Destroy() end
		return
	end
	batch.born,batch.parts=self.clock,{}
	for _,item in batch.items do for _,p in item.model:GetChildren() do if p:IsA("BasePart") then table.insert(batch.parts,p) end end end
	table.insert(self.waiting,batch)
	task.defer(function()
		-- A refused mesh must not take the plain gate or floor with it.
		local ok=pcall(function()
			game:GetService("ContentProvider"):PreloadAsync(batch.parts,function(_,status)
				if status~=Enum.AssetFetchStatus.Success then batch.failed=true end
			end)
		end)
		if not ok then batch.failed=true end
		batch.read=self.clock
		-- If it took too long the plain parts are still there. Try the swap now.
		if batch.late and not batch.failed then table.insert(self.waiting,batch) end
	end)
end
-- One after another, each of them in one frame.
local function settle(self)
	for i=#self.waiting,1,-1 do
		local batch=self.waiting[i]
		local since=batch.read or batch.born+LATE-SOAK
		if self.clock<since+SOAK then continue end
		batch.late=not batch.read
		local here=not batch.late and not batch.failed
		for _,p in batch.parts do if p.Parent==nil then here=false break end end
		table.remove(self.waiting,i)
		if here then for _,row in batch.hides do gone(self,row) end end
	end
end
local function curtain(self,on)
	self.drawn=on
	for p,was in self.hidden do
		if not p.Parent then continue end
		p.LocalTransparencyModifier=if on then 1 else was.clear
		p.CastShadow=not on and was.cast
		for _,gui in was.prints do gui.Enabled=not on end
	end
end

-- Standing one up ------------------------------------------------------------------------------
-- About its own middle, in the frame it is put down in.
local function stretched(cf,size,by)
	local x,y,z=cf.XVector,cf.YVector,cf.ZVector
	return C(cf.Position*by)*cf.Rotation,size*V(abs(x.X)*by.X+abs(x.Y)*by.Y+abs(x.Z)*by.Z,abs(y.X)*by.X+abs(y.Y)*by.Y+abs(y.Z)*by.Z,abs(z.X)*by.X+abs(z.Y)*by.Y+abs(z.Z)*by.Z)
end
-- Low and high corners of a model stood at cf.
local function extent(m,cf)
	local a,b=m:GetAttribute("Low"),m:GetAttribute("High")
	local mid,half=cf*((a+b)*.5),Skins.reach(cf,b-a)
	return mid-half,mid+half
end
-- The steel that carries the pivot of a thing, and where that is when it is at rest.
local function bearer(on)
	local core=if on:IsA("BasePart") then on else on.PrimaryPart
	if not core then return nil end
	return core,on:GetAttribute("Home") or core:GetAttribute("Rest") or core.CFrame
end
-- at: from the frame of the car to the model's origin. by: how much it is stretched, about
-- where `about` is. on: what it rides, or nothing. Gives the parts, and where they stand.
local function stand(self,m,at,opts)
	opts=opts or {}
	local base=self.base
	local item={parts={},frames={},front=opts.front,cast=opts.cast,model=m}
	if opts.glows then for _,p in m:GetChildren() do p.Material,p.Color=M.Neon,opts.glows end end
	if opts.tint then for _,p in m:GetChildren() do if p:IsA("BasePart") then p.Color=opts.tint end end end
	local core,rest
	if opts.on then core,rest=bearer(opts.on) end
	for _,p in m:GetChildren() do
		if not p:IsA("BasePart") then continue end
		local cf=at*p.CFrame
		if opts.by then
			local size
			cf,size=stretched(opts.about:Inverse()*cf,p.Size,opts.by)
			cf=opts.about*cf
			p.Size=size
		end
		cf=base*cf
		p.CanCollide,p.CanTouch,p.CanQuery=false,false,false
		p.CastShadow=opts.cast==true and not self.handheld and p.Transparency<.1
		if core then
			local offset=rest:ToObjectSpace(cf)
			local weld=Instance.new("Weld")
			weld.Name="Skin"
			weld.Part0,weld.Part1,weld.C0=core,p,offset
			p.Anchored,p.Massless=false,true
			p.CFrame=core.CFrame*offset
			weld.Parent=p
			item.weld=weld
		else
			p.Anchored=true
			p.CFrame=cf
			table.insert(item.frames,cf)
			table.insert(item.parts,p)
		end
	end
	local holder=self.holders[opts.front or "Car"]
	-- What stands in one of the places that are not always there goes with the rest of it.
	if opts.front and #item.parts>0 and not opts.free then
		for i,p in item.parts do
			table.insert(holder.parts,p)
			table.insert(holder.frames,item.frames[i])
			if self.front~=opts.front then p.CFrame=AWAY*p.CFrame end
		end
	end
	m.Parent=holder.folder
	table.insert(self.items,item)
	if self.batch then table.insert(self.batch.items,item) end
	return item
end
-- Lamps. The set's own glass says what colour it is and whether it is lit, whoever is
-- looking after it. All there is to do is to be the same.
local function follow(self,m,hides)
	local lens
	for _,row in hides do if row.part:GetAttribute("Glass") then lens=row.part break end end
	if not lens then return end
	local lit,glass={},{}
	for _,p in m:GetChildren() do
		local kind=p:GetAttribute("Surface")
		if kind=="Lamp" then table.insert(lit,p) elseif kind=="Glass" or kind=="Prism" then table.insert(glass,p) end
	end
	-- With nothing inside it to light, it is the glass itself that does.
	if #lit==0 then
		lit=glass
		if Surface then for _,p in glass do Surface.undress(p) end end
	end
	if #lit==0 then return end
	local clear={}
	for i,p in lit do clear[i]=p.Transparency end
	local function same()
		local on=lens.Material==M.Neon
		for i,p in lit do
			p.Color=lens.Color
			p.Material=if on then M.Neon else M.SmoothPlastic
			p.Transparency=if on then 0 else clear[i]
		end
	end
	same()
	table.insert(self.links,lens:GetPropertyChangedSignal("Color"):Connect(same))
	table.insert(self.links,lens:GetPropertyChangedSignal("Material"):Connect(same))
end
-- A thing that is there or is not: a rope, the end of one, the wall. The set says so.
local function shown(self,m,hides)
	local lead=hides[1] and hides[1].part
	if not lead then return end
	local parts,cast=m:GetChildren(),{}
	for i,p in parts do cast[i]=p:IsA("BasePart") and p.CastShadow end
	local function same()
		local on=lead.Transparency<1
		for i,p in parts do
			if p:IsA("BasePart") then
				p.LocalTransparencyModifier=if on then 0 else 1
				p.CastShadow=on and cast[i]
			end
		end
	end
	same()
	table.insert(self.links,lead:GetPropertyChangedSignal("Transparency"):Connect(same))
end
local function hide(self,site,m,at)
	for _,row in site.hides do cover(self,row) end
	if not site.maybe then return end
	-- Only what it really does go over, and not a hair of it outside.
	local low,high=extent(m,at)
	local pad=V(.14,.14,.14)
	for _,row in site.maybe do
		local h=Skins.reach(row.cf,row.size)
		local p=row.cf.Position
		if Skins.inside(p-h,{low-pad,high+pad}) and Skins.inside(p+h,{low-pad,high+pad}) then cover(self,row) end
	end
end

-- Laid end to end -----------------------------------------------------------------------------------
local lay={}
local function dice(...)
	local n=17
	for _,k in {...} do n=(n*48271+k*7907+12289)%2147483647 end
	return n/2147483647
end
-- Along something, from a corner of it, so that the first starts there and the last ends
-- there. axis is which way that is in the model. Gives where each begins and its stretch.
local function run(long,each,most)
	local n=clamp(floor(long/each+.5),1,most)
	return n,long/(n*each)
end
-- One upright after another. The model may have been made anywhere up the length of it.
local function pile(self,site,at,from,opts,long,most)
	local low,high=extent(from,at)
	local n,by=run(long,high.Y-low.Y,most)
	for i=0,n-1 do
		local up=C(0,site.cf.Y-low.Y+i*(high.Y-low.Y)*by,0)
		local more=table.clone(opts)
		more.by,more.about=V(1,by,1),up*C(at.X,low.Y,at.Z)
		stand(self,copy(from.Name),up*at,more)
		self.pause()
	end
end
function lay.Rope(self,row,assets,sites)
	local from=pattern(assets[1])
	for i,site in sites do
		local at=self.set:origin(row,sites,i,from:GetAttribute("Frame"),from:GetAttribute("Side"))
		local first=#self.items
		pile(self,site,at,from,{on=site.on},row.run,8)
		for j=first+1,#self.items do shown(self,self.items[j].model,site.hides) end
		hide(self,site,from,at)
	end
end
function lay.Rail(self,row,assets,sites)
	local from=pattern(assets[1])
	for i,site in sites do
		local at=self.set:origin(row,sites,i,from:GetAttribute("Frame"),from:GetAttribute("Side"))
		pile(self,site,at,from,{front=row.front},row.run,6)
		hide(self,site,from,at)
	end
end
-- Straight pipe, up from there, cut to length. It was made on the wall of the shaft: this is
-- where the middle of it is, over there, and it had its back to that.
local PIPE=V(-8.3,0,.33)
function lay.Pipe(self,row,assets,sites)
	local from=pattern(assets[1])
	local low,high=from:GetAttribute("Low"),from:GetAttribute("High")
	for i,site in sites do
		local m,by=copy(assets[1]),row.long[i]/(high.Y-low.Y)
		-- What holds it to the wall would be as thin as paper. There are saddles for that.
		if by<.7 then for _,p in m:GetChildren() do if string.find(p.Name,row.pipe,1,true)~=1 then p:Destroy() end end end
		stand(self,m,site.cf*FLIP*C(-PIPE.X,-low.Y,-PIPE.Z),{by=V(1,by,1),about=site.cf})
	end
	for _,name in row.clears do for _,p in self.set.by[name] or {} do if p.front==row.front then cover(self,p) end end end
end
-- A link and the next, over and over, down from where the first of them was made. Whole
-- pitches of it, so that when it has been hauled one it is where it was.
function lay.Chain(self,row,assets,sites)
	local from,site=pattern(assets[1]),sites[1]
	local at=self.set:origin(row,sites,1,from:GetAttribute("Frame"),from:GetAttribute("Side"))
	local low,high=extent(from,at)
	local pitch=site.on:GetAttribute("Pitch") or .7
	local step=max(1,floor((high.Y-low.Y)/pitch+.3))*pitch
	local n=ceil(row.run/step-.02)
	-- And one more, up over the wheel, for what comes down as it is hauled.
	for i=if step<1.5 then -1 else 0,n-1 do
		stand(self,copy(assets[1]),C(0,-i*step,0)*at,{on=site.on,cast=step>2})
		self.pause()
	end
	hide(self,site,from,at)
end
-- A wall in the lengths there are of it: whichever of them come nearest to it when they
-- are put end to end, and as few as will do. The little that is over is drawn out of or into
-- all of them. face stands on the floor at the middle of it, looking out.
-- With `strip` it is only the plaster of it, drawn out or in to go from there to there.
local function course(self,row,assets,face,long,tall,salt,strip,less)
	local list,best,score={},nil,1e9
	for _,name in assets do
		local from=pattern(name)
		local low,high=from:GetAttribute("Low"),from:GetAttribute("High")
		if high.Y>tall+1 then continue end
		table.insert(list,{name=name,low=low,high=high,long=high.X-low.X})
	end
	table.sort(list,function(a,b) return if a.long~=b.long then a.long>b.long else a.name<b.name end)
	local pick={}
	local function try(i,sum)
		if sum>0 then
			local bad=abs(long/sum-1)*10+#pick*.08
			if bad<score then best,score=table.clone(pick),bad end
		end
		if sum>=long or #pick>=12 then return end
		for j=i,#list do
			table.insert(pick,list[j])
			try(j,sum+list[j].long)
			table.remove(pick)
		end
	end
	try(1,0)
	local sum=0
	for _,one in best do sum+=one.long end
	for i=1,#best do
		-- Not the longest of them first on every wall.
		local j=1+floor(dice(salt,i)*#best)
		best[i],best[j]=best[j],best[i]
	end
	local by=long/sum
	local x=-long/2
	for _,one in best do
		-- The plain wall is still behind it, and is not to come through it from far off.
		local at,m,k=face*C(x-one.low.X*by,0,-.05),copy(one.name),1
		if less then for _,p in m:GetChildren() do if string.find(p.Name,less,1,true)==1 then p:Destroy() end end end
		if strip then
			local foot,top=1e9,-1e9
			for _,p in m:GetChildren() do
				if string.find(p.Name,row.plaster,1,true)~=1 then p:Destroy() continue end
				foot,top=min(foot,p.CFrame.Y-p.Size.Y/2),max(top,p.CFrame.Y+p.Size.Y/2)
			end
			if top<foot then m:Destroy() continue end
			k=(strip[2]-strip[1])/(top-foot)
			at*=C(0,strip[2]-top*k,0)
		end
		stand(self,m,at,{front=row.front,by=V(by,k,1),about=at})
		x+=one.long*by
		self.pause()
	end
end
function lay.Wall(self,row,assets)
	local n=0
	for _,wall in self.set.by.Wall or {} do
		if wall.front~=row.front then continue end
		n+=1
		local s=wall.size
		-- Two of them were built square to the car and not along anything.
		if abs(s.Z-1.2)<.01 then course(self,row,assets,wall.cf*C(0,.3-(s.Y-.6)/2,-.6),s.X,s.Y-.6,n)
		else
			local face=C(wall.cf.X+(if wall.cf.X<0 then .6 else -.6),0,wall.cf.Z-s.Z/2)
			course(self,row,assets,face,s.X-1.24,row.high,n)
			course(self,row,assets,face,s.X-1.24,row.high,n,{row.high,HALL})
		end
	end
	for i,face in row.faces do course(self,row,assets,face[1],face[2],row.high,n+i,nil,face[3]) end
	for i,face in row.strips do course(self,row,assets,face[1],face[2],row.high,i,{face[3],face[4]}) end
	for _,name in row.hides do
		for _,p in self.set.by[name] or {} do if p.front==row.front then cover(self,p) end end
	end
end
-- What is written up down there. Each is a board like the one that was made, as big as it
-- was, in its own colour, with what was printed on the plain one in front of it. The one
-- that was made says what it says. They hang under the pipes, and not in them. The board is
-- painted as old paper is, about two fifths of new, which in the light of a torch is a lamp:
-- so where the plain one was BONE it is left as it is, and others are as far off from that.
local BONE=Color3.fromRGB(205,198,172)
function lay.Signs(self,row,assets,sites)
	local from=pattern(assets[1])
	local size=from:GetAttribute("High")-from:GetAttribute("Low")
	for _,sign in self.set.by.Sign or {} do
		if sign.front~=row.front then continue end
		local s,paper=sign.size,sign.part.Color
		local top,foot=sign.cf.Y+s.Y/2,sign.cf.Y-s.Y/2
		-- Clear of what is flaking off behind it.
		local at=sign.cf*C(0,if foot<PIPES[2] then min(0,PIPES[1]-top) else 0,-.06)
		local own=(sign.cf.Position-sites[1].cf.Position).Magnitude<.5
		local m=copy(assets[1])
		for _,p in m:GetChildren() do
			if not own and string.find(p.Name,row.letters,1,true)==1 then p:Destroy()
			elseif string.find(p.Name,row.board,1,true)==1 then p.Color=Color3.new(min(1,paper.R/BONE.R),min(1,paper.G/BONE.G),min(1,paper.B/BONE.B)) end
		end
		stand(self,m,at,{front=row.front,by=V(s.X/size.X,s.Y/size.Y,1),about=at})
		if not own then
			local print_=sign.part:Clone()
			print_.CFrame,print_.Transparency=C(),1
			local words=Instance.new("Model")
			words.Name="Sign"
			print_.Parent=words
			stand(self,words,at*C(0,0,from:GetAttribute("Low").Z-.012+s.Z/2),{front=row.front})
		end
		cover(self,sign)
	end
end
-- The lid over all of it. What runs along one length runs on along the next, so none of them
-- is ever turned end for end.
function lay.Carpet(self,row,assets)
	local list={}
	for i,name in assets do
		local from=pattern(name)
		list[i]={name=name,low=from:GetAttribute("Low"),high=from:GetAttribute("High")}
	end
	local size=list[1].high-list[1].low
	for f,rect in FLOORS do
		local wide,deep=rect[3]-rect[1],rect[4]-rect[2]
		local y=(if f==1 then HALL else row.y)-.02
		local nx,sx=run(wide,size.X,12)
		local nz,sz=run(deep,size.Z,14)
		for i=0,nx-1 do
			for j=0,nz-1 do
				local at=C(rect[1]+wide*(i+.5)/nx,y,rect[2]+deep*(j+.5)/nz)
				stand(self,copy(list[1+floor(dice(f,i,j)*#list)].name),at,{front=row.front,by=V(sx,1,sz),about=at})
				self.pause()
			end
		end
	end
end
-- Over the hooks that ClimbOmens hangs things on.
function lay.Rows(self,row,assets,sites)
	local module=commons():FindFirstChild("ClimbOmens")
	local fine,omens=pcall(function() return module and require(module) end)
	local rail=if fine and omens then omens.Rail else {aside=2.9}
	local runs=if fine and omens then omens.Suits else {{-15,-15.5,-45},{-21,-54,-84},{21,-84,-54},{15,-45,-15.5}}
	local from=pattern(assets[1])
	local each=from:GetAttribute("High").Z-from:GetAttribute("Low").Z
	for _,lane in runs do
		local a,b=min(lane[2],lane[3]),max(lane[2],lane[3])
		local n,by=run(b-a+1,each,12)
		for _,side in {-1,1} do
			for i=0,n-1 do
				local at=C(lane[1]+side*rail.aside,sites[1].cf.Y,a-.5+(i+.5)*each*by)
				stand(self,copy(assets[1]),at,{front=row.front,by=V(1,1,by),about=at})
				self.pause()
			end
		end
	end
end
-- They hang by themselves, each from its own pin, one a little behind the next, and
-- everybody who goes through pushes them.
function lay.Strips(self,row,assets,sites)
	self.strips=self.strips or {}
	for s,site in sites do
		for i=0,row.many-1 do
			local at=site.cf*C((i-(row.many-1)/2)*row.pitch,0,(i%2)*.076)*A(0,(dice(s,i)-.5)*.1,0)
			local item=stand(self,copy(assets[1]),at,{front=row.front,free=true})
			for _,p in item.parts do p.CFrame=AWAY*p.CFrame end
			item.at,item.swing,item.speed,item.still=at,0,0,false
			item.offsets={}
			for k,cf in item.frames do item.offsets[k]=(self.base*at):ToObjectSpace(cf) end
			table.insert(self.strips,item)
			self.pause()
		end
	end
end
-- In the place of a body that people run round, and as big as that is, or they would run
-- into nothing.
function lay.Stand(self,row,assets)
	local from=pattern(assets[1])
	local low,high=from:GetAttribute("Low"),from:GetAttribute("High")
	local size,mid=high-low,(low+high)*.5
	for _,which in row.hulls do
		local hull=self.set:hulls(which[1],row.front)[which[2]]
		if not hull then continue end
		local at,room=hull.cf.Position,hull.size
		-- Its face to the middle of the lane it is in.
		local lane=if at.Z>-49 then 15 else 21
		local out=if at.Z< -88 then V(0,0,1) elseif abs(at.X)>lane then V(if at.X>0 then -1 else 1,0,0) else V(if at.X>0 then 1 else -1,0,0)
		if at.Z>-6 then out=V(0,0,-1) end
		local foot=CFrame.lookAt(V(at.X,at.Y-room.Y/2,at.Z),V(at.X,at.Y-room.Y/2,at.Z)+out)
		local w,d=if out.X~=0 then room.Z else room.X,if out.X~=0 then room.X else room.Z
		local a,b,turn=size.X,size.Z,C()
		-- Long side along the long side.
		if (a>b)~=(w>d) and abs(a-b)>.25*max(a,b) then a,b,turn=b,a,A(0,math.pi/2,0) end
		-- As wide and as deep as that. It may well be taller.
		local k=min(w/a,d/b,LARGE,HIGHEST/size.Y)
		if k<SMALL then continue end
		local by=V(min(STRETCH,w/(a*k)),1,min(STRETCH,d/(b*k)))*k
		stand(self,copy(assets[1]),foot*turn*C(-mid.X,-low.Y,-mid.Z),{front=row.front,by=by,about=foot})
		self.pause()
		-- And what goes up from it to the ceiling.
		local box={at-room*.5,at+room*V(.5,0,.5)+V(0,10-at.Y,0)}
		for _,p in self.set.rows do
			if p.front==row.front and not p.hull and STOOD[p.name] and Skins.inside(p.cf.Position,box,.12) then cover(self,p) end
		end
	end
end
-- One of something that goes by, where it is when nothing has yet, and nowhere for now.
local function loose(self,row,name)
	local from=pattern(name)
	local item=stand(self,copy(name),self.set:origin(row,self.set:sites(row),1,from:GetAttribute("Frame"),from:GetAttribute("Side")),{front=row.front,free=true})
	for _,p in item.parts do p.CFrame=AWAY end
	self.shown=nil
	return item
end
function lay.Counter(self,row,assets)
	self.counter=loose(self,row,assets[1])
end

-- The roof. Every plate of it is one of five, by what he has done to it.
local function seat(self,cell,letter)
	local pool=self.plates[letter]
	local item=pool and table.remove(pool)
	if not item then return false end
	if cell.item then
		cell.item.model.Parent=nil
		table.insert(self.plates[cell.letter],cell.item)
	end
	cell.item,cell.letter=item,letter
	local core,rest=bearer(cell.dent)
	local by=V(cell.size.X/3.75,1,cell.size.Z/3.25)
	for i,p in item.parts do
		local cf,size=stretched(item.offsets[i],item.sizes[i],by)
		local offset=rest:ToObjectSpace(self.base*C(cell.at)*cf)
		p.Size=size
		item.welds[i].Part0,item.welds[i].C0=core,offset
		p.CFrame=core.CFrame*offset
	end
	item.model.Parent=self.holders.Car.folder
	return true
end
function lay.Roof(self,row,assets,sites)
	local has={}
	self.plates={}
	for _,name in assets do
		local letter=name:match("%u$")
		local from=pattern(name)
		local at=self.set:origin(row,sites,1,from:GetAttribute("Frame"),1)
		local pool={}
		for i=1,PLATES[letter] or 4 do
			local m=copy(name)
			local item={model=m,parts={},offsets={},sizes={},welds={}}
			for _,p in m:GetChildren() do
				if not p:IsA("BasePart") then continue end
				p.Anchored,p.Massless,p.CanCollide,p.CanTouch,p.CanQuery=false,true,false,false,false
				p.CastShadow=not self.handheld and p.Transparency<.1
				local weld=Instance.new("Weld")
				weld.Name="Skin"
				weld.Part1,weld.Parent=p,p
				table.insert(item.parts,p)
				table.insert(item.offsets,sites[1].cf:Inverse()*at*p.CFrame)
				table.insert(item.sizes,p.Size)
				table.insert(item.welds,weld)
			end
			pool[i]=item
			self.pause()
		end
		self.plates[letter]=pool
		has[letter]=true
	end
	self.cells={}
	local order={}
	for name,rows in self.set.by do
		local id=name:match("^Roof(%d%d)$")
		local dent=id and self.set.movers["Dent"..id]
		if dent then table.insert(order,{id=id,plate=rows[1],dent=dent}) end
	end
	table.sort(order,function(a,b) return a.id<b.id end)
	for i,one in order do
		local cell={id=one.id,at=V(one.plate.cf.X,11.9,one.plate.cf.Z),size=one.plate.size,dent=one.dent,hits=0}
		cell.first=Skins.Sag:sub((i*7)%#Skins.Sag+1,(i*7)%#Skins.Sag+1)
		if not has[cell.first] then cell.first=if has.A then "A" else next(has) end
		self.cells[one.id]=cell
		if seat(self,cell,cell.first) then
			table.insert(self.batch.items,cell.item)
			cover(self,one.plate)
			for _,p in self.set.by["Dent"..one.id] or {} do cover(self,p) end
		end
		self.pause()
	end
end
function Models:plate(name,asset)
	local cell=self.cells and self.cells[string.match(name or "","%d%d$") or ""]
	if not cell then return false end
	if asset==nil then
		if cell.torn then
			local was=cell.torn
			cell.torn=nil
			if was~=cell.letter then return seat(self,cell,was) end
		end
		return true
	end
	local letter=string.match(asset,"%u$")
	if letter==cell.letter then return true end
	local was=cell.torn or cell.letter
	if not self.plates[letter] or not seat(self,cell,letter) then return false end
	cell.torn=was
	return true
end
local function trodden(self,at,k)
	if not self.cells or not at then return end
	local p=self.base:PointToObjectSpace(at)
	local best,far
	for _,cell in self.cells do
		local d=max(abs(cell.at.X-p.X)/cell.size.X,abs(cell.at.Z-p.Z)/cell.size.Z)
		if not far or d<far then best,far=cell,d end
	end
	if not best or far>.8 or best.torn then return end
	best.hits+=k
	local to=if best.letter=="A" and best.hits>=HITS[1] then "B" elseif best.letter=="B" and best.hits>=HITS[2] then "C" else nil
	if to and seat(self,best,to) then best.hits=0 end
end
local function mended(self)
	for _,cell in self.cells or {} do
		cell.hits,cell.torn=0,nil
		if cell.letter~=cell.first then seat(self,cell,cell.first) end
	end
end

-- The shaft. Five lengths of it are up at a time and what goes past the top is never seen
-- again: it comes back at the bottom as another. Everything that goes by with it is here.
function lay.Bays(self,row,assets,sites)
	local bays={kinds={},order=Skins.Climbs,slots={}}
	for _,name in assets do
		local letter=name:match("%u$")
		local kind={}
		for i=1,if letter=="A" then 3 else 2 do
			kind[i]=loose(self,row,name)
			self.pause()
		end
		bays.kinds[letter]=kind
		bays.any=bays.any or letter
	end
	for _,name in row.hides do
		for _,p in self.set.by[name] or {} do if p.front==row.front and not p.hull then cover(self,p) end end
	end
	local _,far=extent(pattern(assets[1]),self.set:origin(row,sites,1,pattern(assets[1]):GetAttribute("Frame"),1))
	-- Only if it goes back down both sides of the car as well.
	if far.Z>10 then for _,name in row.maybe do for _,p in self.set.by[name] or {} do if p.front==row.front then cover(self,p) end end end end
	-- Last, when nothing more can go wrong with it.
	self.bays=bays
end
-- On one in so many of them, and as many of it as are ever up at once.
function lay.Bay(self,row,assets)
	local some={every=row.every,items={}}
	for i=1,ceil(LOOPS/row.every) do some.items[i]=loose(self,row,assets[1]) end
	self.some=some
end
function lay.Pit(self,row,assets) self.pit=loose(self,row,assets[1]) end
local function going(self)
	local run_=self.run
	if not run_ then
		local m=self.set.movers.Run
		local core=m and m.PrimaryPart
		if not core then return end
		run_={core=core,home=m:GetAttribute("Home"),turns=0,last=0,riders={},parts={},frames={}}
		self.run=run_
	end
	local bays=self.bays
	if self.front~="Shaft" then
		if self.shown~=false then
			self.shown=false
			table.clear(run_.parts)
			table.clear(run_.frames)
			for _,kind in bays and bays.kinds or {} do for _,item in kind do for i,p in item.parts do table.insert(run_.parts,p) table.insert(run_.frames,AWAY) end end end
			for _,list in {run_.riders,self.some and self.some.items or {},{self.pit}} do
				for _,item in list do for _,p in item.parts do table.insert(run_.parts,p) table.insert(run_.frames,AWAY) end end
			end
			if #run_.parts>0 then workspace:BulkMoveTo(run_.parts,run_.frames,FIRE) end
		end
		return
	end
	local at=run_.core.CFrame
	if self.shown==at then return end
	local down=-self.base:VectorToObjectSpace(at.Position-run_.home.Position).Y
	-- Round again, one way or the other.
	if down<run_.last-LOOP/2 then run_.turns+=1 elseif down>run_.last+LOOP/2 then run_.turns-=1 end
	run_.last=down
	local parts,frames=run_.parts,run_.frames
	table.clear(parts)
	table.clear(frames)
	local shift=self.base*C(0,-down,0)*self.base:Inverse()
	if bays then
		local used={}
		for i=0,LOOPS-1 do
			local n=run_.turns+i-self.from
			local order=bays.order
			-- Off the end of the list, the last eight of it over and over.
			if n>=#order then n=#order-8+(n-#order)%8 end
			local letter=order:sub(max(0,n)+1,max(0,n)+1)
			local kind=bays.kinds[letter]
			local k=(used[letter] or 0)+1
			if not kind or k>#kind then
				-- Not made, or all in use. Any other will do.
				kind=nil
				for other,items in bays.kinds do
					local free=(used[other] or 0)+1
					if free<=#items and (not kind or other<letter) then kind,letter,k=items,other,free end
				end
			end
			if not kind then continue end
			used[letter]=k
			local up=self.base*C(0,i*LOOP-down,0)*self.base:Inverse()
			for j,p in kind[k].parts do table.insert(parts,p) table.insert(frames,up*kind[k].frames[j]) end
		end
		for letter,kind in bays.kinds do
			for k=(used[letter] or 0)+1,#kind do
				if kind[k].away and self.shown then continue end
				for _,p in kind[k].parts do table.insert(parts,p) table.insert(frames,AWAY) end
				kind[k].away=true
			end
			for k=1,used[letter] or 0 do kind[k].away=false end
		end
	end
	for _,item in run_.riders do for i,p in item.parts do table.insert(parts,p) table.insert(frames,shift*item.frames[i]) end end
	if self.some then
		local k=0
		for i=0,LOOPS-1 do
			if (run_.turns+i-self.from)%self.some.every~=1 then continue end
			k+=1
			local item,up=self.some.items[k],self.base*C(0,i*LOOP-down,0)*self.base:Inverse()
			for j,p in item.parts do table.insert(parts,p) table.insert(frames,up*item.frames[j]) end
		end
		for j=k+1,#self.some.items do for _,p in self.some.items[j].parts do table.insert(parts,p) table.insert(frames,AWAY) end end
	end
	-- As far under them as they have come.
	if self.pit then
		local far=(run_.turns-self.from)*LOOP+down
		local up=if far>-LOOP and far<PIT then self.base*C(0,-far,0)*self.base:Inverse() else nil
		for j,p in self.pit.parts do table.insert(parts,p) table.insert(frames,if up then up*self.pit.frames[j] else AWAY) end
	end
	self.shown=at
	if #parts>0 then workspace:BulkMoveTo(parts,frames,FIRE) end
end

-- One row of the list -----------------------------------------------------------------------------------
local function wanted(row)
	local out={}
	local from=store()
	if not from then return out end
	if row.name then
		if pattern(row.name) then table.insert(out,row.name) end
		for other,name in Skins.known do if name==row.name and #out==0 and pattern(other) then table.insert(out,other) end end
	else
		for _,m in from:GetChildren() do
			if string.sub(m.Name,-6)~="Mirror" and Skins.row(m.Name)==Skins.families[row.family] and pattern(m.Name) then table.insert(out,m.Name) end
		end
		table.sort(out)
	end
	return out
end
local function place(self,row,assets)
	local set=self.set
	local sites=set:sites(row)
	if row.fill then
		lay[row.fill](self,row,assets,sites)
		return true
	end
	-- The other hand of a thing is made after it. Come back for that.
	for i in sites do
		local name=assets[(i-1)%#assets+1]
		local from=pattern(name)
		local _,other=set:origin(row,sites,i,from:GetAttribute("Frame"),from:GetAttribute("Side"))
		if other and not pattern(name,true) then return false end
	end
	local first=Skins.row(assets[1]) or row
	local there=if first~=row then set:sites(first) else sites
	for i,site in sites do
		local name=assets[(i-1)%#assets+1]
		local from=pattern(name)
		local at,other=set:origin(row,sites,i,from:GetAttribute("Frame"),from:GetAttribute("Side"))
		if first~=row then
			-- It was measured against another of its kind.
			local side=from:GetAttribute("Side") or 1
			at=site.cf*there[side].cf:Inverse()*(set:origin(first,there,side,from:GetAttribute("Frame"),side))
		end
		local m=copy(name,other)
		for _,word in row.less or {} do for _,p in m:GetChildren() do if string.find(p.Name,word,1,true)==1 then p:Destroy() end end end
		-- What is written on it reads the same way on both sides: that is the first hand of
		-- it, taken round to the other wall and not put in the mirror.
		if other and row.written then
			local z=row.written.about.Z
			local whole=copy(name)
			for _,p in whole:GetChildren() do
				if string.find(p.Name,row.written.part,1,true)~=1 then continue end
				local back=m:FindFirstChild(p.Name)
				if back then back:Destroy() end
				p.CFrame=C(0,0,z)*FLIP*C(0,0,-z)*p.CFrame
				p.Parent=m
			end
			whole:Destroy()
		end
		local opts={front=row.front,cast=row.cast,glows=row.glows,tint=row.tint,by=row.swell,about=row.swell and site.cf,on=if row.run or row.still then nil else site.on,free=row.run}
		if row.shift then at=C(row.shift)*at end
		if row.rest then at=C(0,site.cf.Y-extent(m,at).Y,0)*at end
		if row.long then
			-- As much shorter as the lamp it goes over is than the one it was made for.
			local by=site.from.size[row.long]/there[from:GetAttribute("Side") or 1].from.size[first.long]
			local low,high=extent(m,site.cf:Inverse()*at)
			if (high.X-low.X>high.Z-low.Z)~=(row.long=="X") then
				at=site.cf*A(0,math.pi/2,0)*site.cf:Inverse()*at
				low,high=extent(m,site.cf:Inverse()*at)
			end
			if abs(by-1)>.01 then opts.by,opts.about=(if row.long=="X" then V(by,1,1) else V(1,1,by)),site.cf end
		end
		local item=stand(self,m,at,opts)
		if row.name=="SkyDome" then self.sky=item end
		if row.run then
			for _,p in item.parts do p.CFrame=AWAY end
			-- It goes by with the rest, from wherever that has got to.
			going(self)
			table.insert(self.run.riders,item)
			self.shown=nil
		end
		if row.lamp then follow(self,m,site.hides) end
		if site.shows then shown(self,m,site.hides) end
		hide(self,site,m,at)
		self.pause()
	end
	return true
end
-- Nobody wrote it down, but whoever made it said what it hangs on.
local function guess(self,name)
	local from=pattern(name)
	local child=from:GetAttribute("Child")
	local on=child and self.set.movers[child]
	if not on then return end
	stand(self,copy(name),self.set:home(on),{on=on})
	for _,p in self.set:under(child) do cover(self,p) end
end

-- All of it, a little at a time --------------------------------------------------------------------------
local function clear(self)
	-- It may be half way through one.
	if self.thread and coroutine.status(self.thread)=="suspended" then coroutine.close(self.thread) end
	curtain(self,false)
	table.clear(self.hidden)
	table.clear(self.waiting)
	self.batch=nil
	for _,link in self.links do link:Disconnect() end
	table.clear(self.links)
	for _,item in self.items do item.model:Destroy() end
	table.clear(self.items)
	for _,pool in self.plates or {} do for _,item in pool do item.model:Destroy() end end
	for _,cell in self.cells or {} do if cell.item then cell.item.model:Destroy() end end
	for _,holder in self.holders do
		holder.folder:Destroy()
		table.clear(holder.parts)
		table.clear(holder.frames)
	end
	self.holders,self.plates,self.cells,self.bays,self.run,self.strips,self.counter,self.some,self.pit={},nil,nil,nil,nil,nil,nil,nil,nil
	self.done,self.set,self.thread,self.shown={},nil,nil,nil
	self.rest,self.whole=nil,nil
	self.sky=nil
end
local function build(self)
	self.set=Skins.measure(self.model,self.pause)
	for _,name in {"Car","Shaft","Halt","Yard"} do
		local folder=Instance.new("Folder")
		folder.Name=name
		folder.Parent=self.folder
		self.holders[name]={folder=folder,parts={},frames={}}
	end
	local stock,recheck
	while true do
		-- Nothing to look for until there is more there than there was.
		local shelf=store()
		local now=self.stock+(if shelf:GetAttribute("Complete") then 1e6 else 0)
		if now==stock and (not recheck or self.clock<recheck) then
			coroutine.yield()
			continue
		end
		-- Complete can get here before the parts inside a saved model. When those
		-- come the number of models on the shelf stays the same.
		recheck=nil
		local all=now>=1e6 and self.stock>=(shelf:GetAttribute("Made") or 0)
		if all then
			for _,model in shelf:GetChildren() do
				if #model:GetChildren()<(model:GetAttribute("Count") or 0) then
					recheck=self.clock+.4
					all=false
					break
				end
			end
		end
		-- What they are in the middle of before anything else, and again whenever that changes.
		local stage=self.ctx.climb and self.ctx.climb.stage
		local where=self.model:GetAttribute("Front")
		local first=NEXT[stage] or {where,"Car"}
		local turns={}
		for i,row in Skins.rows do table.insert(turns,{i=i,row=row,late=table.find(first,row.front or "Car") or 9}) end
		table.sort(turns,function(a,b) return if a.late~=b.late then a.late<b.late else a.i<b.i end)
		local again=false
		for _,turn in turns do
			local i,row=turn.i,turn.row
			if self.ctx.climb and self.ctx.climb.stage~=stage then again=true break end
			if self.done[i] or row.by then continue end
			-- Somebody else made the same thing. It is that one, if it is ever here.
			if row.unless and (not all or pattern(row.unless)) then continue end
			local assets=wanted(row)
			if #assets==0 then continue end
			-- A family is put up when all of it has come, or when nothing more is coming.
			if row.family and not all and not row.each and #assets<(if row.letters then #row.letters else 99) then continue end
			begin(self)
			local fine,did=pcall(place,self,row,assets)
			finish(self,fine)
			if not fine then warn("[BLACKOUT] Skin "..(row.name or row.family).." / "..tostring(did)) end
			self.done[i]=not fine or did
			self.pause()
		end
		if again then continue end
		if all and not self.rest then
			self.rest=true
			for _,m in store():GetChildren() do
				if not Skins.row(m.Name) and string.sub(m.Name,-6)~="Mirror" and pattern(m.Name) then
					begin(self)
					finish(self,(pcall(guess,self,m.Name)))
					self.pause()
				end
			end
		end
		stock=now
		self.whole=all
	end
end
local function work(self,seconds)
	local last=os.clock()
	self.pause=function()
		if os.clock()-last>seconds then
			coroutine.yield()
			last=os.clock()
		end
	end
	if not self.thread then self.thread=coroutine.create(build) end
	if coroutine.status(self.thread)=="dead" then return end
	local fine,why=coroutine.resume(self.thread,self)
	if not fine then
		self.failed=true
		clear(self)
		error(why,0)
	end
end

function Models.new(ctx)
	local self=setmetatable({ctx=ctx,clock=0,hidden={},waiting={},links={},items={},holders={},done={},out=false,front="",from=0,nextLook=0,nextAnswer=0,
		handheld=ctx.mode~=nil and ctx.mode()=="Touch"},Models)
	if not library() then return self end
	self.base=require(commons():FindFirstChild("ClimbRules")).Base
	self.folder=Instance.new("Folder")
	self.folder.Name="BlackoutClimbSkins"
	self.pause=function() end
	current=self
	ctx.climbModels=self
	return self
end
-- Where they are, or are about to be.
local function near(self)
	local s=self.ctx.state
	local night=s and s.night
	local on=self.ctx.climb and self.ctx.climb.on
	if not night or s.phase~="Active" and s.phase~="Lost" and s.phase~="Won" then return false,false end
	return on==true or (tonumber(night.act) or 0)>=ACT,on==true
end
-- The set, when all of it has come over the wire.
local function found(self)
	local scene=self.ctx.world:FindFirstChild("Scenery")
	local model=scene and scene:FindFirstChild("Climb")
	if model~=self.model then
		if self.model then clear(self) end
		self.model,self.steady,self.count=model,false,nil
	end
	if not model then return false end
	if not self.steady and self.clock>=self.nextLook then
		self.nextLook=self.clock+.4
		local count=#model:GetDescendants()
		self.steady=count==self.count and model:FindFirstChild("Yard")~=nil and model:FindFirstChild("Run",true)~=nil
		self.count=count
	end
	return self.steady==true
end
local function away(self)
	if not self.out then return end
	self.out=false
	curtain(self,false)
	self.folder.Parent=nil
	mended(self)
end

-- Strips that somebody has just been through.
local function sway(self,dt)
	if not self.strips then return end
	if self.front~="Halt" then
		if self.hung then
			self.hung=false
			for _,s in self.strips do for i,p in s.parts do p.CFrame=AWAY*p.CFrame end s.still=false end
		end
		return
	end
	local first=not self.hung
	self.hung=true
	local calm=self.ctx.settings.reduced==true
	local people={}
	if not calm then
		local players=game:GetService("Players")
		for _,player in if players.GetPlayers then players:GetPlayers() else {} do
			local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if not root then continue end
			local at=self.base:PointToObjectSpace(root.CFrame.Position)
			if abs(at.Z-self.strips[1].at.Z)<5 then table.insert(people,{at=at,push=self.base:VectorToObjectSpace(root.AssemblyLinearVelocity or Vector3.zero)}) end
		end
	end
	if #people==0 and not first and not self.swaying then return end
	self.swaying=false
	for _,s in self.strips do
		local want=0
		for _,one in people do
			local off=one.at-s.at.Position
			local k=max(0,1-abs(off.X)/1.5)*max(0,1-abs(off.Z)/2.6)
			if k>0 then want+=k*clamp(one.push.Z*.06+(if off.Z>0 then -.35 else .35),-1.1,1.1) end
		end
		if not first and want==0 and abs(s.swing)<.004 and abs(s.speed)<.02 then
			if s.still then continue end
			s.still,s.swing,s.speed=true,0,0
		else s.still=false self.swaying=true end
		local h=min(dt,1/20)
		s.speed+=((want-s.swing)*26-s.speed*(if want~=0 then 7 else 1.7))*h
		s.swing+=s.speed*h
		local at=self.base*s.at*A(s.swing,0,0)
		for i,p in s.parts do p.CFrame=at*s.offsets[i] end
	end
end
-- What balances the lift, coming the other way. Once in a try, and it is past before
-- anybody has got to the gate.
local function counter(self)
	local item=self.counter
	if not item then return end
	local climb=self.ctx.climb
	local on=climb and climb.stage=="Roof" and self.front=="Shaft"
	if on and not self.roofAt then self.roofAt=self.clock+7+9*dice(climb.tries or 0,3) end
	if not on then self.roofAt=if climb and climb.stage=="Jolt" then nil else self.roofAt end
	local t=on and self.roofAt and self.clock-self.roofAt or -1
	local y=46-t*(16+2*max(4,climb and climb.pace or 0))
	local going_=t>=0 and y>-40
	self.passing=if going_ then clamp((46-y)/86,0,1) else nil
	if going_ or self.weighed then
		self.weighed=going_
		for i,p in item.parts do p.CFrame=if going_ then self.base*C(0,y,0)*self.base:ToObjectSpace(item.frames[i]) else AWAY end
	end
end

function Models:step(dt)
	self.clock+=dt
	if self.clock>=self.nextAnswer then
		self.nextAnswer=self.clock+.2
		if next(asked) then answer() end
	end
	if not Skins or self.failed then return end
	local close,on=near(self)
	if not close or not found(self) then away(self) return end
	-- The builder needs the same count. Don't list the whole shelf twice a frame.
	local from=store()
	self.stock=if from then #from:GetChildren() else 0
	if self.stock==0 then away(self) return end
	if Surface then Surface.begin(on) end
	if not self.out then
		-- All of it is being drawn again from the beginning.
		self.out,self.veil=true,self.clock+SOAK
		self.folder.Parent=workspace
	end
	work(self,if on then HURRY else QUIET)
	local front=self.model:GetAttribute("Front") or "Shaft"
	if front~=self.front then
		local was=self.front
		self.front=front
		for name,holder in self.holders do
			if name=="Car" or name~=front and name~=was or #holder.parts==0 then continue end
			local frames=holder.frames
			if name~=front then
				frames=table.create(#holder.parts)
				for i,cf in holder.frames do frames[i]=AWAY*cf end
			end
			workspace:BulkMoveTo(holder.parts,frames,FIRE)
		end
	end
	if not self.drawn and self.clock>=self.veil then curtain(self,true) end
	settle(self)
	local climb=self.ctx.climb
	local stage=climb and climb.stage
	if stage~=self.stage then
		self.stage=stage
		if stage=="Jolt" then
			-- They are at the bottom again, and he has not been up there yet.
			mended(self)
			self.roofAt=nil
			if self.run then self.from=self.run.turns end
		end
	end
	if self.set and self.holders.Shaft and (self.bays or self.run) then going(self) end
	-- All sectors of stratus turn round the same vertical through the yard.
	-- Use the start of Dawn so a late client sees the same weather.
	if self.sky and front=="Yard" and stage=="Dawn" then
		local began=self.model:GetAttribute("Began")
		local age=if began and workspace.GetServerTimeNow then max(0,workspace:GetServerTimeNow()-began) else self.clock
		local pivot=self.base*C(0,0,-40)
		local drift=pivot*A(0,-age*.0036,0)*pivot:Inverse()
		for i,p in self.sky.parts do p.CFrame=drift*self.sky.frames[i] end
	end
	sway(self,dt)
	counter(self)
end
function Models:cue(kind,pos,detail,_epoch)
	if not self.out or not self.cells then return end
	if kind=="ClimbStep" then trodden(self,pos,1)
	elseif kind=="ClimbWarn" then trodden(self,pos,2)
	elseif kind=="ClimbBreak" and detail~="ClimbHatch" then trodden(self,pos,2) end
end
function Models:destroy()
	if self.holders and next(self.holders) then clear(self) end
	self.out=false
	if self.folder then self.folder:Destroy() end
	if current==self then current=nil end
	if self.ctx.climbModels==self then self.ctx.climbModels=nil end
	if Surface then Surface.release() end
end

return Models
