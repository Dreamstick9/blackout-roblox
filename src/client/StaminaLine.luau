-- How much running is left. It is there while somebody runs and until all of it is back, and at
-- no other time. Controls counts it at the key by the rule the server has as well, and this only
-- says what it comes to: bone while there is enough, the one red for the last quarter and for as
-- long as they are out of breath, and a word at the moments that matter. It says tired and not
-- breath, because breath is the other line and another key.
local U=require(script.Parent.Stock)
local BodyLine=require(script.Parent.BodyLine)
local Stamina={}
Stamina.__index=Stamina
-- A dark red is no good for a line this thin in a room this dark.
local SHORT=U.wound:Lerp(U.paper,.22)
-- Seconds that the two good pieces of news stay.
local AGAIN,MORE=1.3,1.5

function Stamina.new(ctx,parent)
	return setmetatable({ctx=ctx,line=BodyLine.new(parent,"Stamina",0)},Stamina)
end
function Stamina:step(dt)
	local ctx,clock=self.ctx,os.clock()
	local legs,s,me=ctx.stamina,ctx.state,ctx.me
	local live=legs and not legs.free and s and s.phase=="Active" and not s.paused and not ctx.modal and me and me.life=="Up"
	local left
	if live then
		left=legs.wind/ctx.rules.SprintAir
		if self.winded and not legs.winded then self.again=clock end
		self.winded=legs.winded
		if left>=.999 and legs.gait~="Run" then left=nil end
	else self.winded,self.again=false,nil end
	local words
	-- With him there the line is enough. The words are about the breath.
	if left and not (ctx.hud and ctx.hud.topic=="breath") then
		if legs.winded then words="too tired"
		elseif legs.gait=="Run" and legs.pushedAt and clock-legs.pushedAt<MORE then words="one last push"
		elseif legs.gait~="Run" and self.again and clock-self.again<AGAIN then words="you can run" end
	end
	self.line:say(left,if legs and (legs.winded or (left or 1)<ctx.rules.WindedUntil) then SHORT else U.paper,words)
	self.line:step(dt,ctx)
end
return Stamina
