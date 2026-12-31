--!nonstrict
-- The music, one song at a time. There is hardly any of it. What there is is in long files
-- with the other recordings, so a song is a stretch of one of those: it begins where it is
-- told to, and goes round to `again` if it has one.
--
-- Two ways to use it. start and stop are at once, on the beat, and are what ClimbSound's
-- score does. want is for everything that comes up and goes away again by itself: ask for
-- the same thing every step, and step does the rest.
local package=script.Parent
local Reel=require(package:WaitForChild("SoundReel",10))
-- Not before the first words of the ride. See AudioLine.
local Line
pcall(function() Line=require(package:WaitForChild("AudioLine",5)) end)
local Score={}
Score.__index=Score
local clamp,max,abs=math.clamp,math.max,math.abs

function Score.new(parent,input)
	return setmetatable({parent=parent,input=input,decks={},clock=0,k=0,amount=0,rise=1,fall=1,over={},volume=0},Score)
end

-- One player to a file. Nothing is made before somebody is going to want it.
function Score:load(name)
	local all=Reel.names[name]
	if not all then return end
	local asset=all[1].asset
	if self.decks[asset] then return end
	local p=Instance.new("AudioPlayer")
	p.Name="Score"
	p.Volume,p.AutoLoad=0,true
	if Line then Line.load(p,asset) else p.Asset=asset end
	p.Parent=self.parent
	local w=Instance.new("Wire")
	w.Name="Feed"
	w.SourceInstance,w.TargetInstance=p,self.input
	w.Parent=p
	self.decks[asset]=p
end
function Score:has(name)
	local all=Reel.names[name]
	return all~=nil and Reel.sound(self.decks[all[1].asset],all[1].asset)
end

-- place is which of the places in it to come in at. Two running are never the same one.
function Score:start(name,place)
	if not self:has(name) then return false end
	self:stop()
	local clip=Reel.names[name][1]
	local p=self.decks[clip.asset]
	local from=clip.start
	if clip.places then from+=clip.places[(place or 0)%#clip.places+1] end
	p.Name=clip.key
	p.Looping=clip.again~=nil
	p.PlaybackSpeed=1
	p.PlaybackRegion=NumberRange.new(clip.start,clip.stop)
	p.LoopRegion=NumberRange.new(clip.start+(clip.again or 0),clip.stop)
	p.TimePosition=max(from,p.PlaybackRegion.Min)
	p.Volume=0
	p:Play()
	self.volume,self.name,self.clip,self.player,self.began=0,name,clip,p,self.clock
	return true
end
function Score:set(amount,speed)
	local p=self.player
	if not p then return end
	local volume=clamp(amount*self.clip.gain,0,10)
	if abs(volume-self.volume)>.0004 or volume==0 and self.volume~=0 then
		self.volume=volume
		p.Volume=volume
	end
	if speed and abs(p.PlaybackSpeed-speed)>.0005 then p.PlaybackSpeed=speed end
end
function Score:stop()
	local p=self.player
	if not p then return end
	p:Stop()
	p.Volume=0
	self.name,self.clip,self.player,self.volume,self.k=nil,nil,nil,0,0
end

-- What there ought to be: which, how loud, how many seconds it takes to come up and to go,
-- and how long it is quiet for before it is played again. Without that it is played once.
function Score:want(name,amount,rise,fall,rest)
	self.next=name
	if fall then self.fall=fall end
	if not name then return end
	self.amount,self.rise,self.rest=amount,rise or 2,rest
	self:load(name)
end
-- Whatever was played may be played again.
function Score:clear() table.clear(self.over) end
function Score:step(dt,volume)
	self.clock+=dt
	local on=self.name~=nil and self.name==self.next
	if self.player then
		self.k=clamp(self.k+(if on then dt/max(.01,self.rise) else -dt/max(.01,self.fall)),0,1)
		if not on and self.k<=0 then self:stop()
		elseif self.clip.again==nil and self.clock-self.began>.5 and not self.player.IsPlaying then
			self.over[self.name]=self.clock
			self:stop()
		else
			if on then self.top=self.amount end
			self:set((self.top or 0)*self.k*self.k*volume)
		end
		return
	end
	local name=self.next
	if not name then return end
	local over=self.over[name]
	if over and not (self.rest and self.clock-over>=self.rest) then return end
	-- Nobody has it on. It does not begin where they cannot hear it.
	if volume<=0 or not self:start(name) then return end
	self.over[name]=nil
end

function Score:destroy()
	self:stop()
	for _,p in self.decks do p:Destroy() end
	table.clear(self.decks)
end
return Score
