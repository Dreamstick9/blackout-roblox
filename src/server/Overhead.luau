--!nonstrict
-- Act three. The first time that somebody goes through one of the long passages with an open
-- glass in their hand, something goes along over the ceiling, from in front of them to behind
-- them, on its hands and feet. They cannot run, because of what is in the glass. It is not
-- him and it cannot hurt anybody. Once a night, and every night that has room for it.
--
-- Rate has the floor and says when. Everybody who is in there hears the same thing, and it is
-- drawn and sounded by Omens on each screen. Cue: Overhead(pos,"slot x z"), where x and z
-- are the way that it goes.
--
--   Overhead.step(ctx,memo)   from Flywheel, every tick. memo is a table that is ours
local Overhead={}
local NAME,SECONDS="Overhead",7
-- It has to be over them in the middle of a passage, not in a doorway: there is as much roof
-- before them and behind them as this.
local ALONG,ROOF=13,14
local UP,FLAT=Vector3.yAxis,Vector3.new(1,0,1)

local function heading(p)
	local body=p.root
	local moving=body.AssemblyLinearVelocity
	local way=if moving and (moving*FLAT).Magnitude>2 then moving*FLAT else body.CFrame.LookVector*FLAT
	return if way.Magnitude>.01 then way.Unit else -Vector3.zAxis
end
local function ready(ctx,p)
	return p.connected and p.life=="Up" and not p.hide and not p.rejoining and not p.hold and p.room==""
		and p.root and p.root.Parent and p.hand~=nil and ctx.rules.isGlass(p.hand)==true
end
local function roofed(ctx,at,way)
	for _,along in {0,ALONG,-ALONG} do
		if not workspace:Raycast(at+UP*1.5+way*along,UP*ROOF,ctx.rays) then return false end
	end
	return true
end

function Overhead.step(ctx,memo)
	local night=ctx.night
	local rate=night and night.rate
	if not rate or not rate.may or not rate.holds or night.act~=3 or night.kept.Overhead then return end
	if memo.epoch~=ctx.epoch then memo.epoch,memo.slot,memo.askAt=ctx.epoch,nil,0 end
	if memo.slot then
		local p=ctx.crew[memo.slot]
		if not rate:holds(NAME) then memo.slot=nil return end
		if not p or not ready(ctx,p) then
			rate:over(NAME)
			memo.slot=nil
			return
		end
		if ctx.now<memo.at then return end
		memo.slot=nil
		local way=-heading(p)
		ctx.emit("Overhead",p.root.Position+UP*1.5,("%d %.2f %.2f"):format(p.slot,way.X,way.Z))
		ctx.trace("Omen","Along the ceiling / "..p.slot)
		night.kept.Overhead="heard"
		ctx.checkpoint:mark(night:keep())
		ctx.dirty=true
		return
	end
	if ctx.now<memo.askAt then return end
	memo.askAt=ctx.now+.25
	for slot=1,4 do
		local p=ctx.crew[slot]
		if not p or not ready(ctx,p) or not roofed(ctx,p.root.Position,heading(p)) then continue end
		local at=rate:may(ctx,p,NAME,{seconds=SECONDS,shared=true})
		if at then memo.slot,memo.at=slot,at return end
	end
end
return Overhead
