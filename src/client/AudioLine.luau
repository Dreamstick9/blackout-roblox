-- What is fetched first. The words of the first ride down are one recording, and on a slow line
-- it has to be there before the forty megabytes that nobody hears until later. Every other
-- player is given its file when that one has come, and never later than this many seconds after
-- the first of them asked, whatever has become of it.
local MOST=15
local Line={free=false}
local waiting={}

function Line.load(player,asset)
	if Line.free then player.Asset=asset return end
	table.insert(waiting,{player=player,asset=asset})
end

function Line.open()
	if Line.free then return end
	Line.free=true
	local list=waiting
	waiting={}
	for _,row in list do row.player.Asset=row.asset end
end

task.delay(MOST,Line.open)
return Line
