-- Whether this machine is falling behind. On Automatic the platform takes the picture down by
-- itself until a machine keeps up. It does not say how far, and the lower the picture the
-- brighter every lamp in it is. So one that has been slow for long enough is taken for what a
-- phone is taken for from the beginning, half way down.
--
-- It only ever makes the rooms darker, it is not taken back, and it is brought in slower than
-- anybody can see, or at once while the view is shut. One that keeps up is never touched.
local Gear={}
Gear.__index=Gear
-- Pictures a second, how many seconds in a row there have to be fewer, and how long it is not
-- held against anybody that everything has only just come in.
local KEEPS,LONG,FRESH=40,10,5
-- How long it takes to come on, and in how many steps.
local COMES,STEPS=40,100

function Gear.new()
	return setmetatable({age=0,time=0,frames=0,behind=0,at=0,amount=0,slow=false},Gear)
end

-- seen is that there is a picture and somebody in front of it, shut that it is all black, and
-- still that no lamp is on its way anywhere. Gives how much of it there is now, 0 to 1.
function Gear:step(dt,seen,shut,still)
	if not self.slow then
		if not seen then
			self.time,self.frames=0,0
			return self.amount
		end
		self.age+=dt
		if self.age<FRESH then return self.amount end
		self.time+=dt
		self.frames+=1
		if self.time>=1 then
			-- One long halt is one halt.
			local gone=math.min(self.time,1.5)
			self.behind=if self.frames/self.time<KEEPS then self.behind+gone else 0
			self.time,self.frames=0,0
			self.slow=self.behind>=LONG
		end
		return self.amount
	end
	if shut then self.at=1 elseif still then self.at=math.min(1,self.at+math.min(dt,.1)/COMES) end
	self.amount=math.floor(self.at*STEPS+.001)/STEPS
	return self.amount
end
return Gear
