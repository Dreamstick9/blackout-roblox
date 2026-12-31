-- An aid that is off until the player asks for it (settings.tell).
-- The split sight closes on a committed attack. It never marks a pursuit
-- target or a future lane, and never sets the player's camera or clock.
local U=require(script.Parent.Stock)
local Line={}
Line.__index=Line
local xy=UDim2.fromOffset
local abs,round,clamp=math.abs,math.round,math.clamp
local center=Vector2.new(.5,.5)
local SWEEP=.25 -- Upper limit only. The live HunterRules.Sweep is checked in the fixture.

function Line.new(ctx)
	local edge=U.box(ctx.gui,"WarningLine",U.black,0,0,0,0)
	edge.Visible=false
	edge.AnchorPoint=center
	edge.ZIndex=6
	local paint=U.box(edge,"Stroke",U.flame,2,2,0,0)
	local gap=U.box(edge,"Split",U.black,0,0,0,0)
	local pin=U.box(edge,"Pin",U.paper,0,0,0,0)
	gap.ZIndex,pin.ZIndex=2,3
	gap.AnchorPoint,pin.AnchorPoint=center,center
	gap.Position,pin.Position=UDim2.fromScale(.5,.5),UDim2.fromScale(.5,.5)
	return setmetatable({ctx=ctx,edge=edge,paint=paint,gap=gap,pin=pin,age=0,visible=false},Line)
end

-- Project only for visibility and vertical clipping. A point behind the
-- camera projects onto the wrong side. Use its actual horizontal bearing.
local function bearing(camera,origin,w,h,inset,ctx,half)
	local screen,visible=camera:WorldToViewportPoint(origin)
	if visible then
		-- A raised sheet can cover both hands. Preserve the beat at the
		-- projected bearing without moving focus or submitting a request.
		if not ctx.modal then return end
		local x=w*clamp(screen.X/camera.ViewportSize.X,.28,.72)
		local y=inset
		if ctx.bar then
			local l,r,bottom=ctx.bar()
			if x-half<l or x+half>r then y=math.max(inset,bottom+inset) end
		end
		return x,y,0
	end
	local f=camera.CFrame
	local v=origin-f.Position
	local r=f.RightVector
	local x,z=v.X*r.X+v.Z*r.Z,v.Z*r.X-v.X*r.Z
	if z>0 and abs(x)<=z*.68 then
		return w*(.5+x/z*.56),h-inset,0
	end
	if z<0 and screen.X>=0 and screen.X<=camera.ViewportSize.X and screen.Z>0 then
		local a=clamp(screen.X/camera.ViewportSize.X,.28,.72)
		return a*w,if screen.Y<0 then inset else h-inset,0
	end
	if abs(x)<.001 then return w*.5,if v:Dot(f.UpVector)>0 then inset else h-inset,0 end
	local y=h*(.5+clamp(z/abs(x)*.25,-.33,.33))
	return if x<0 then inset else w-inset,y,90
end

local function place(self,dt)
	local ctx=self.ctx
	local s,p=ctx.state,ctx.me
	local a=s and s.hunter
	if ctx.settings.tell~=true or not a or not a.position or not a.launchAt or not a.since
		or not p or s.phase~="Active" or s.paused or ctx.stale
		or not p.connected or p.rejoining or p.life~="Up" or a.target~=p.slot
		or (a.mode~="Plant" and a.mode~="Lock" and a.mode~="Pounce") then return false end
	-- Boot stops estimating time after .45 s without data. Do not strand
	-- the stroke on the frozen clock if the stream stops without a gap.
	if self.packet~=s.serial then self.packet=s.serial self.age=0 else self.age+=dt end
	local now=ctx.now()
	if self.age>.45 or now<a.since or now>=a.launchAt+SWEEP then return false end
	local camera=workspace.CurrentCamera
	if not camera or not camera.WorldToViewportPoint then return false end
	local size=ctx.gui.AbsoluteSize
	local side=math.min(size.X,size.Y)
	if side<160 then return false end
	-- The narrow two-row belt and reversed run controls leave only six
	-- clear pixels at the sides. Keep every control and label uncovered.
	local narrow=size.X<520 and ctx.mode()=="Touch"
	local thick=if narrow then 6 else 10
	local length=2*round(clamp(side*.085,24,51))
	local x,y,angle=bearing(camera,a.position,size.X,size.Y,if narrow then 3 else 6,ctx,length*.5)
	if not x then return false end

	local locked=a.mode=="Lock"
	-- A short sweep can run between packets. Close at the published deadline
	-- when still locked. A cancellation or grip ends this line immediately.
	local launched=a.mode=="Pounce" or (locked and now>=a.launchAt)
	if angle==0 then x=clamp(x,length*.5,size.X-length*.5) end
	local ratio=.42
	if locked then
		local remaining=clamp((a.launchAt-now)/math.max(.001,a.launchAt-a.since),0,1)
		ratio=if ctx.settings.reduced then .25 else .15+.27*remaining
	end
	local edge=self.edge
	x,y=round(x),round(y)
	if x~=self.x or y~=self.y or angle~=self.angle then
		self.x,self.y,self.angle=x,y,angle
		edge.Position=xy(x,y)
		edge.Rotation=angle
	end
	local changed=thick~=self.thick or length~=self.length
	if changed then
		self.thick,self.length=thick,length
		edge.Size=xy(length,thick)
		local padding=if narrow then 1 else 2
		self.paint.Position=xy(2,padding)
		self.paint.Size=UDim2.new(1,-4,1,-2*padding)
	end
	local split=if launched then 0 else 2*round(length*ratio*.5)
	if changed or self.split~=split or self.mode~=a.mode then
		self.split,self.mode=split,a.mode
		self.paint.BackgroundColor3=if launched then U.paper else U.flame
		self.gap.Visible=not launched
		self.gap.Size=xy(split,thick)
		self.pin.Visible=locked or launched
		self.pin.Size=xy(4,if launched then thick else 4)
	end
	return true
end

function Line:step(dt:number)
	if not self.edge then return end
	local visible=place(self,dt)
	if self.visible~=visible then self.visible=visible self.edge.Visible=visible end
end

function Line:destroy()
	if self.edge then self.edge:Destroy() self.edge=nil end
end

return Line
