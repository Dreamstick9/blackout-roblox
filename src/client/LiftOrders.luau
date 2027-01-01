-- What the lift wants of them now, in one line, for as long as it is true. In the Loading
-- Bay that is the gate and then the wait, and at the start of The Climb it is the doors and
-- the crank: always the one of the two that is missing. It is said in every try, with the
-- key, and with the name of the handle that it is about.
--
--   Orders.now(ctx,U)   words, handle or the place itself, done. All of them nil with nothing to say. done is how
--                       much of the charge the lift has, 0 to 1, while that is what it is about
local Orders={}
-- As wide as this an arm comes through. ClimbRules has it as ArmGap.
local WIDE,AJAR=.35,.2
local LEAVES={"ClimbLeafL","ClimbLeafR"}

-- The key with the words, as it is on what they have in front of them.
function Orders.key(ctx,U,words)
	if ctx.mode()=="Touch" then return words end
	words="to "..words
	local pad=ctx.mode()=="Gamepad"
	local action=if pad and ctx.me.selected==0 then "Action" else "Use"
	-- A button under the thumb is only tapped. See HUD's own word for it.
	return U.keyed(ctx,action,words,nil,not ctx.settings.latch and not (pad and ctx.keys:gripTap(action)))
end

local function handle(ctx,name)
	local all=ctx.world:FindFirstChild("Handles")
	return all and all:FindFirstChild(name)
end
local function held(part)
	local by=part and part:GetAttribute("Held") or 0
	return if by~=0 then by else nil
end

-- The doors and the crank. Which leaf is worse, how far it is open, and who is where.
function Orders.doors(ctx,U)
	local crank=handle(ctx,"ClimbStarter")
	if not crank then return nil end
	-- The worst of those that nobody is at, and whether there is anybody at a door at all.
	local me,worst,gap,manned,filled=ctx.me.slot,nil,0,false,false
	for _,name in LEAVES do
		local leaf=handle(ctx,name)
		local open=if leaf then 1-(leaf:GetAttribute("At") or 1) else 0
		if held(leaf) then
			manned=true
			if held(leaf)==me then return if leaf:GetAttribute("Occupied")==true then "he is in the doorway: keep holding" else "push until it shuts",nil end
		elseif open>=AJAR and leaf:GetAttribute("Occupied")==true then filled=true
		elseif open>gap then worst,gap=name,open end
	end
	local mine=held(crank)==me or crank:GetAttribute("Mate")==me
	-- Nobody can shut it on what is in it.
	if filled then return if mine then nil else "he is in the doorway: stay back",nil end
	if mine then
		if gap>=WIDE then return (if manned then "the other door is open: let go and shut it" else "the door is open: let go and shut it"),worst end
		return "keep turning the crank",nil
	end
	if gap>=AJAR then return Orders.key(ctx,U,"shut the door"),worst end
	if held(crank) then return "watch the doors while they turn the crank",nil end
	return Orders.key(ctx,U,"turn the crank, back wall"),"ClimbStarter"
end

-- The last of it, with nothing but arms to hold it up. The crank that nobody is at.
function Orders.hoist(ctx,U)
	local me,free=ctx.me.slot,nil
	for _,name in {"ClimbHoistL","ClimbHoistR"} do
		local crank=handle(ctx,name)
		if not crank or crank:GetAttribute("Occupied")~=false then return nil end
		if held(crank)==me or crank:GetAttribute("Mate")==me then return nil end
		if not held(crank) then free=free or name end
	end
	return Orders.key(ctx,U,"turn the crank, quick"),free
end

-- What he has broken, one thing at a time, and the first that nobody has a hand on.
local MEND={ClimbBrakeL="pull the brake",ClimbBrakeR="pull the brake",ClimbBreaker="push the breaker up",ClimbHatch="shut the hatch"}
function Orders.roof(ctx,U,row)
	local me,first,busy=ctx.me.slot,nil,false
	for _,name in type(row.broken)=="table" and row.broken or {} do
		local part=MEND[name] and handle(ctx,name)
		if not part then continue end
		if held(part)==me or part:GetAttribute("Mate")==me then return "do not let go",nil end
		if held(part) then busy=true else first=first or name end
	end
	if first then return Orders.key(ctx,U,MEND[first]),first end
	return if busy then "nothing else is broken: get ready" else nil,nil
end

-- The stuck floor. Out to the lever, and back in before the gate is shut. NEAR it the word is
-- what to do with it.
local NEAR=9
-- There is a way out to it and another back, round the walls, in ClimbRules. The mark is on the
-- next corner of that and not on what is behind three walls. AHEAD is as far as a corner has to be.
local AHEAD=3
local function corner(ctx,way,outward,at)
	if ctx.lanes==nil then
		local ok,rules=pcall(function()
			local part=ctx.shared:FindFirstChild("ClimbRules")
			return part and require(part) or nil
		end)
		ctx.lanes=ok and type(rules)=="table" and rules.Base and rules or false
	end
	local rules=ctx.lanes
	if not rules then return nil end
	local here=rules.Base:PointToObjectSpace(at)
	for _,p in rules[way] do
		if (if outward then p.Z<here.Z-AHEAD else p.Z>here.Z+AHEAD) then return rules.Base*(p+Vector3.new(0,4,0)) end
	end
	return nil
end
function Orders.halt(ctx,U)
	local lever,gate=handle(ctx,"ClimbRelease"),handle(ctx,"ClimbLeafL")
	local body=ctx.player and ctx.player.Character and ctx.player.Character:FindFirstChild("HumanoidRootPart")
	if not lever or not gate or not body then return nil end
	local me,to=ctx.me.slot,(lever.Position-body.Position).Magnitude
	local inside=to>(lever.Position-gate.Position).Magnitude
	if lever:GetAttribute("Occupied")==false and lever:GetAttribute("Proof")~=true then
		if held(lever)==me or lever:GetAttribute("Mate")==me then return "do not let go",nil end
		if held(lever) then return if inside then "they are at the lever: wait" else "get back in the lift",if inside then nil else corner(ctx,"Back",false,body.Position) or "ClimbLeafL" end
		if to<NEAR then return Orders.key(ctx,U,"pull the red lever"),"ClimbRelease" end
		return "run to the red lever",corner(ctx,"Out",true,body.Position) or "ClimbRelease"
	end
	if not inside then return "run back into the lift",corner(ctx,"Back",false,body.Position) or "ClimbLeafL" end
	for slot,mate in ctx.state.crew or {} do
		if tonumber(slot)~=me and mate.life=="Up" and mate.aboard==false then
			if held(gate) or held(handle(ctx,"ClimbLeafR")) then return nil end
			return Orders.key(ctx,U,"keep the gate open for them"),"ClimbLeafL"
		end
	end
	-- Everybody is in. It shuts by itself, and a hand on it would only hold it open.
	for _,name in LEAVES do
		local leaf=handle(ctx,name)
		if leaf and (leaf:GetAttribute("At") or 1)<.97 then return "you made it. the gate is shutting",nil end
	end
	return nil
end

-- Everybody in, the gate, the power, the wait. In that order.
function Orders.bay(ctx,U)
	local s,me=ctx.state,ctx.me
	local lift=s.lift
	if not lift or not s.night or s.night.act~=6 then return nil end
	-- Why the gate does not go is for everybody, with a hand on it or not, and also for whoever
	-- has gone out to see to it.
	local gate=if lift.armed then nil else handle(ctx,"BayGate")
	local why=gate and gate:GetAttribute("Why")
	if why and (me.aboard~=false or me.room=="L09") then return why,gate:GetAttribute("About") end
	if me.aboard==false then return nil end
	if not lift.armed then
		if not gate or held(gate) then return nil end
		if lift.starterWait then
			return if lift.starterWait=="It wants the wristband" then "bring the foreman's wristband in here" else lift.starterWait:lower()
		end
		if lift.count and lift.aboard<lift.count then
			-- Nobody is told off for that who has only just stepped in.
			return if lift.aboard>0 and lift.count>1 then ("in the lift: %d of %d"):format(lift.aboard,lift.count) else nil
		end
		return Orders.key(ctx,U,"slide the gate shut"),"BayGate"
	end
	if not lift.started then return "no power here: send it to the Loading Bay",nil end
	local done=math.clamp((ctx.now()-lift.started)/ctx.rules.Launch,0,1)
	if lift.gate then
		if held(handle(ctx,"ClimbLeafL")) then return nil,nil,done end
		-- It is the last one's for a moment. After that it is anybody's.
		if lift.gate==me.slot or not lift.gatePriority then return Orders.key(ctx,U,"slide the gate shut"),"ClimbLeafL",done end
		return "the last one in shuts the gate",nil,done
	end
	return "stay in: the lift is charging",nil,done
end

function Orders.now(ctx,U)
	local s=ctx.state
	local climb=s.night and s.night.climb
	local stage=type(climb)=="table" and climb.on~=false and climb.stage
	if stage and stage~="" then
		if stage=="Doors" then return Orders.doors(ctx,U) end
		if stage=="Pull" then return Orders.hoist(ctx,U) end
		if stage=="Roof" then return Orders.roof(ctx,U,climb) end
		if stage=="Halt" then return Orders.halt(ctx,U) end
		return nil
	end
	return Orders.bay(ctx,U)
end
return Orders
