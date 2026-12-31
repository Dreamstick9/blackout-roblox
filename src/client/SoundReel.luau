--!nonstrict
-- The new recordings, by name, and which of them comes next.
--
-- They are in a few long files with everything else, two takes of each, and SoundTakes says
-- where in which file each one is. This is that list the other way round: everything there
-- is of a thing under the name of the thing. Until the files are on Roblox it is empty, and
-- whoever asks for one plays what was there before.
--
-- Rack:reel in DreadBank gives a rack the players for it, and SoundScore has the music.
local package=script.Parent
local Reel={ends={}}
local random=Random.new()
-- What was heard last, whoever it was that played it. Nobody hears the same one twice running.
local last={}
local told={}

function Reel.fill(list)
	local names,ends={},{}
	for key,row in list do
		if type(row)~="table" or type(row.asset)~="string" or type(row.start)~="number" or type(row.length)~="number" or row.length<=0 then continue end
		local name=tostring(key):match("^(.-)_%d+$")
		if not name then continue end
		local all=names[name]
		if not all then all={} names[name]=all end
		-- again and places are only for a song: where it goes round to, and where in it
		-- somebody may come in.
		ends[row.asset]=math.max(ends[row.asset] or 0,row.start+row.length)
		table.insert(all,table.freeze({key=key,asset=row.asset,gain=row.gain or 1,start=row.start,stop=row.start+row.length,
			loop=row.loop==true,again=row.again,places=row.places}))
	end
	for _,all in names do table.sort(all,function(a,b) return a.key<b.key end) end
	Reel.names,Reel.ends=names,ends
	table.clear(last)
end
-- Whether a player has come down with the file that was meant. There are five numbers and
-- they are typed in by hand: one that has been put in for another is a file of some other
-- length, and that is as good as none.
function Reel.sound(player,asset)
	if not player or not player.IsReady then return false end
	local over=player.TimeLength-Reel.ends[asset]
	if over>-.1 and over<3 then return true end
	if not told[asset] then
		told[asset]=true
		warn(("[BLACKOUT] %s is %.1f seconds long and ought to be about %.1f. Are the numbers in SoundTakes in the right order?"):format(asset,player.TimeLength,Reel.ends[asset]+.5))
	end
	return false
end
-- One of them. ready says whether it can be played now.
function Reel.pick(name,ready)
	local best,n=nil,0
	local old=last[name]
	for _,clip in Reel.names[name] or {} do
		if clip==old or ready and not ready(clip) then continue end
		n+=1
		if random:NextInteger(1,n)==1 then best=clip end
	end
	if not best and old and (not ready or ready(old)) then best=old end
	last[name]=best or old
	return best
end
-- Somewhere in it with this much of it still to come.
function Reel.into(clip,long) return random:NextNumber(0,math.max(0,clip.stop-clip.start-long)) end

do
	local module=package:WaitForChild("SoundTakes",10)
	local fine,list=pcall(function() return module and require(module) end)
	Reel.fill(if fine and type(list)=="table" then list else {})
end
return Reel
