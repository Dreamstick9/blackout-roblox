--!nonstrict
-- Building half of ClimbLight. Keep the curves in one place with the relay.
local Relay=require(script.Parent.RelayView)
local Kit={strike=Relay.strike,die=Relay.die,Apart=.37}
Kit.__index=Kit
local min,max,abs,clamp=math.min,math.max,math.abs,math.clamp

function Kit.glow(light,value)
	if value<.012 then value=0 end
	local before=light.Brightness
	if abs(before-value)>.008 or value==0 and before~=0 then light.Brightness=value end
	if light.Enabled~=(value>0) then light.Enabled=value>0 end
end

function Kit.new(phone)
	return setmetatable({limit=if phone then 1 else 4,clock=0,edge=-1,lamps={},list={},held={},serial=0},Kit)
end

-- Count the start of a rise, once for the entire frame, not for each bulb
-- on a circuit. A continuous rise can finish. A reversal needs a new edge.
function Kit:may()
	if self.clock-self.edge<Kit.Apart then return false end
	self.edge=self.clock
	return true
end

function Kit:track(light,priority,own)
	if self.lamps[light] then return end
	self.serial+=1
	local casts=light.Shadows and not own
	self.lamps[light]={lamp=light,id=self.serial,priority=priority or 0,casts=casts,own=own==true,
		reach=light.Range,shown=if not self.live and light.Enabled then light.Brightness else 0}
end

local function endFlash(row)
	local saved=row.beforeFlash
	if not saved then return end
	local lamp=row.lamp
	lamp.Color,lamp.Brightness,lamp.Enabled=saved.color,saved.power,saved.on
	row.beforeFlash,row.untilFlash=nil,nil
end

function Kit:forget(light)
	local row=self.lamps[light]
	if not row then return end
	if row.casts then light.Shadows,light.Range=true,row.reach end
	if row.saved then light.Brightness=row.saved end
	endFlash(row)
	self.lamps[light],self.held[row]=nil,nil
end

-- Give cached writers their exact output back before any of them run.
function Kit:early()
	for row in self.held do
		row.lamp.Brightness=row.saved
		row.saved=nil
	end
	table.clear(self.held)
end

function Kit:flash(lamp,colour,power,seconds)
	local row=self.lamps[lamp]
	if not row or row.gone or self.reduced or not self:may() then return false end
	row.beforeFlash=row.beforeFlash or {color=lamp.Color,power=lamp.Brightness,on=lamp.Enabled}
	lamp.Color=colour
	Kit.glow(lamp,clamp(power,0,4))
	row.untilFlash=self.clock+clamp(seconds,.08,3)
	return true
end

function Kit:dip(seconds,depth)
	self.back=max(self.back or 0,self.clock+clamp(seconds,.1,6))
	self.depth=clamp(depth,0,1)*(if self.reduced then .6 else 1)
end

function Kit:lapse(lamp,seconds)
	local row=self.lamps[lamp]
	if not row or row.back and self.clock<row.back+.9 then return end
	row.back=self.clock+clamp(seconds,.2,8)
end

function Kit:kill(lamp)
	local row=self.lamps[lamp]
	if row and not row.gone then row.gone=self.clock end
end

local function output(self,row)
	local lamp=row.lamp
	-- A torch is in a hand and not on a wall. It waits for no other lamp before it may come up,
	-- or a switch answers a third of a second late and every dip comes back in jerks.
	if row.own then return end
	if row.untilFlash and self.clock>=row.untilFlash then endFlash(row) end
	if not lamp.Enabled then
		row.shown,row.rising=0,false
		return
	end
	local before=lamp.Brightness
	local value=before
	if row.gone then value*=Kit.die(self.clock-row.gone) end
	if row.back and self.clock<row.back then value*=if self.reduced then .4 else 0 end
	if self.back and self.clock<self.back then value*=1-self.depth end
	if value>row.shown then
		if not row.rising and self.edge~=self.clock and not self:may() then
			value=row.shown
		else
			row.rising=true
		end
	else
		row.rising=false
	end
	row.shown=value
	if value~=before then
		row.saved=before
		self.held[row]=true
		lamp.Brightness=value
	end
end

local function nearer(a,b)
	if a.score==b.score then return a.id<b.id end
	return a.score<b.score
end

local function shadow(row,win)
	local lamp=row.lamp
	local reach=if win then row.reach else min(14,row.reach*.55)
	if lamp.Shadows~=win then lamp.Shadows=win end
	if lamp.Range~=reach then lamp.Range=reach end
	row.won=win
end

-- Run after every writer. Even a refused lamp that was off last frame
-- must be dealt with on its first lit frame. On the lift, yield all slots.
function Kit:finish(eye,building,lift)
	self.live=building
	if not building then self.back=nil end
	local list=self.list
	table.clear(list)
	for lamp,row in self.lamps do
		if building then output(self,row)
		else
			endFlash(row)
			row.shown,row.rising=if lamp.Enabled then lamp.Brightness else 0,false
			row.gone,row.back=nil,nil
		end
		if not row.casts then continue end
		local p=not lift and row.shown>0 and row.reach>0 and lamp.Parent
		if not p then
			if lamp.Shadows then lamp.Shadows=false end
			continue
		end
		local at=if p:IsA("Attachment") then p.WorldPosition else p.CFrame.Position
		local distance=(at-eye).Magnitude
		-- A small bias prevents two neighbours trading every frame.
		row.score=distance-(if row.won then 3 else 0)-row.priority*clamp(2-distance/row.reach,0,1)
		-- Only the first four (one on a phone) can throw a shadow.
		local last=list[self.limit]
		if last and not nearer(row,last) then
			shadow(row,false)
			continue
		end
		if last then shadow(last,false) end
		local i=min(#list+1,self.limit)
		while i>1 and nearer(row,list[i-1]) do
			list[i]=list[i-1]
			i-=1
		end
		list[i]=row
	end
	for _,row in list do shadow(row,true) end
	table.clear(list)
end

function Kit:destroy()
	for lamp in self.lamps do self:forget(lamp) end
end
return Kit
