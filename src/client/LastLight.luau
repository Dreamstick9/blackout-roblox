--!nonstrict
-- From the moment the band has come off his wrist the building goes out behind them. The
-- lamp of a room is on for as long as somebody is in there and four seconds more, and then
-- there is one clack. A room that nobody comes to goes by itself in the first minute, the
-- one farthest from the lift before the others. On the way home the lift is the last warm
-- thing there is.
--
-- White light is power, and none of this touches it.
--
--   ctx.lastLight:scale(id)   0 to 1, for "L04" as well as for a passage like "L05_L09".
--                             RoomLight multiplies by it, and that is all it has to know
--
-- It is worked out here from who is where, and everybody comes to the same. Whoever comes
-- back after a lost line, or down again after a death, finds dark what was dark.
local package=script.Parent
local Last={}
Last.__index=Last
local V,C=Vector3.new,CFrame.new
local FLAT=V(1,0,1)
local HOME="L09"
local STAYS,FADE=4,.14
-- How long all of the ones that nobody passes take to go.
-- Leave time for the next occupancy sample and the fade.
local MINUTE=60-.25-FADE
-- A passage belongs to whoever is this near the lamp in it.
local ALONG,HEARD=27,74
-- The motor of the lift takes it out of the one lamp over the sill.
local MOTOR,DEPTH=5,.86

local function need(name)
	local module=if typeof(package)=="Instance" then package:FindFirstChild(name) else package[name]
	if not module then return nil end
	local fine,it=pcall(require,module)
	return if fine and type(it)=="table" then it else nil
end

function Last.new(ctx)
	local self=setmetatable({ctx=ctx,rows={},clock=0},Last)
	local list={}
	-- What a room says about its own lamp is in RoomLight already, laid over the common list.
	local light=need("RoomLight")
	for id,set in light and light.sets or need("BuildingLight") or {} do
		-- A lamp that is only on when its room has the power is one of the white ones.
		if id==HOME or type(set)~="table" or not set.lead or set.fedOnly then continue end
		table.insert(list,{id=id,at=set.lead.at,walk=set.walk==true,level=1})
	end
	local lift=V(-108,17,2)
	table.sort(list,function(a,b)
		local one,two=(a.at-lift).Magnitude,(b.at-lift).Magnitude
		return if one==two then a.id<b.id else one>two
	end)
	for i,row in list do
		row.turn=MINUTE*i/#list
		self.rows[row.id]=row
	end
	self.list=list
	ctx.lastLight=self
	return self
end

function Last:scale(id)
	if id==HOME then return self.dip or 1 end
	local row=self.rows[id]
	return if row then row.level else 1
end

-- Everybody whose body can be found from here, for the passages.
local function bodies(self,s)
	local out={}
	local camera=workspace.CurrentCamera
	local me=self.ctx.me
	if camera and me and me.life=="Up" then table.insert(out,camera.CFrame.Position) end
	local fine,players=pcall(function() return game:GetService("Players") end)
	if not fine or not players or not players.GetPlayerByUserId then return out end
	for _,p in s.crew do
		if not p.connected or p.life~="Up" or me and p.slot==me.slot or not p.userId then continue end
		local player=players:GetPlayerByUserId(p.userId)
		local body=player and player.Character
		local root=body and body:FindFirstChild("HumanoidRootPart")
		if root then table.insert(out,root.Position) end
	end
	return out
end

local function clack(self,row)
	local camera,dread=workspace.CurrentCamera,self.ctx.dread
	if not camera or not dread or not dread.foley or (camera.CFrame.Position-row.at).Magnitude>HEARD then return end
	dread:foley("Tock",row.at,.85,.52)
	dread:foley("Plate1",row.at,.2,1.9,.01)
end

-- An old motor starting on the same wire as the lamp over the sill.
local function dip(self,rider,now)
	local age=if rider and rider.show then now-rider.show else -1
	if age<0 or age>MOTOR then return 1 end
	local calm=self.ctx.settings.reduced
	local k=math.clamp(math.min(age/.35,(MOTOR-age)/.8),0,1)
	-- Slow. It never comes near to flashing.
	return 1-k*(if calm then .5 else DEPTH-.12*(.5+.5*math.sin(age*4.4)))
end

function Last:step(dt)
	dt=math.clamp(dt,0,.25)
	local ctx=self.ctx
	local s=ctx.state
	local night=s and s.night
	local live=night and s.phase=="Active" and night.act==6 and not night.climb and not (ctx.climb and ctx.climb.on)
	if s and s.paused then return end
	if not live then
		-- What was before the band is as it was. After a death it is not lit again.
		if night and night.act~=6 or s and s.phase=="Lobby" then
			self.began,self.known=nil,s.phase=="Active" and night~=nil
			for _,row in self.list do row.level,row.out,row.seen,row.last=1,nil,nil,nil end
		end
		self.dip=1
		return
	end
	local now=ctx.now()
	if self.epoch~=s.epoch then
		self.epoch=s.epoch
		-- The clock has gone back, or this is somebody who was not here when it began.
		if self.began or not self.known then
			self.began,self.late=-math.huge,true
			for _,row in self.list do row.last,row.seen=nil,nil end
		end
	end
	if not self.began then self.began,self.late=now,false end
	self.dip=dip(self,night.rider,now)
	self.clock+=dt
	if self.clock>=(self.nextLook or 0) then
		self.nextLook=self.clock+.2
		local rooms={}
		for _,p in s.crew do
			if p.connected and (p.life=="Up" or p.life=="Grabbed") and p.room and p.room~="" then rooms[p.room]=true end
		end
		local people=bodies(self,s)
		for _,row in self.list do
			if row.out then continue end
			local here=rooms[row.id]==true
			if row.walk then
				for _,at in people do if ((at-row.at)*FLAT).Magnitude<ALONG and math.abs(at.Y-row.at.Y)<14 then here=true break end end
			end
			if here then row.seen,row.last=true,now continue end
			if row.seen and now-row.last>=STAYS or not row.seen and now>=self.began+row.turn then
				row.out=true
				if self.late and not row.seen then row.level=0 else clack(self,row) end
			end
		end
	end
	for _,row in self.list do
		if row.out and row.level>0 then row.level=math.max(0,row.level-dt/FADE) end
	end
end

function Last:destroy()
	if self.ctx.lastLight==self then self.ctx.lastLight=nil end
end
return Last
