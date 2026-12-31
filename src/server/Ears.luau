-- Only the speaker can report a level. The game owns the body and range.
local Ears={}

local function sound(c,p,player,range)
	if not c.rules.Ears or c.phase~="Active" or c.paused or c.preparing then return end
	if not p or p.player~=player or not p.connected or not p.participating or p.rejoining then return end
	if p.life~="Up" and p.life~="Down" then return end
	if p.validated and p.validated.rejected then return end
	local body=player.Character
	if not body or not p.root or p.root.Parent~=body then return end
	local head=body:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") or not ((head.Position-p.root.Position).Magnitude<=5) then return end
	if range>0 then c.noise(head.Position,range,"Voice",p.slot) end
	return true
end

function Ears.receive(c,p,player,word,...)
	if not p or c.real<(p.micAt or 0) or select("#",...)~=0 then return end
	if type(word)~="string" or #word>8 then return end
	local range
	if word=="silent" then range=0
	elseif word=="whisper" then range=9
	elseif word=="talking" then range=c.rules.Noise.Walk
	elseif word=="shouting" then range=c.rules.Noise.Sprint
	else return end
	if sound(c,p,player,range) then p.micAt=c.real+.25 end
end

function Ears.call(c,p)
	sound(c,p,p.player,14)
end

function Ears.bindChat(c,p,player,bind)
	-- Only the edge matters. Never inspect the message or recipient.
	local nextText=0
	bind(player.Chatted,function()
		if c.real<nextText then return end
		if sound(c,p,player,14) then nextText=c.real+1 end
	end)
end
return Ears
