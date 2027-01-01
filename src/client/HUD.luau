-- The screen is empty. A dot and a word or two when a hand could do something,
-- a ring while it is doing it, and one quiet line when the crew needs an
-- answer. Everything else is told by the building, the torch and the sound.
local U=require(script.Parent.Stock)
local Book=require(script.Parent.Book)
local Touch=require(script.Parent.TouchDeck)
local Rail=require(script.Parent.RailCue)
local Edge=require(script.Parent.WarningLine)
local HUD={}
HUD.__index=HUD
local xy=UDim2.fromOffset
local STEPS=28
local REFUSED,PICKED,CALLED=1.6,2,5
local LESSON=4.5
-- A lesson is over when the hand has done the thing, or when it has been said
-- three times to somebody who will not. Never twice in one breath, and what can
-- wait does not come in on the heels of something else.
local APART,SHOWINGS,HUSH=20,3,12
-- Done this often, a thing needs no word under the sight. The mark is enough.
local KNOWN=3
-- Anything shorter than this is a tap, and nobody is asked to hold it. Controls has the
-- same number.
local SHORT=.5
-- Optional captions. What was heard, never what to do about it.
local captions={
	CrawlerBrush={"skin on metal",.68},CrawlerChase={"he is running",1.1},CrawlerWake={"a grille shifts",1.2},CrawlerStep={"dragging",.34},
	CrawlerPlant={"claws dig in",1.1},CrawlerLock={"claws lock",.85},CrawlerPounce={"a lunge",.31},
	CrawlerMiss={"he hits the floor",.71},CrawlerGrip={"he has someone",1.4},CrawlerHiss={"a hiss",.75},CrawlerStun={"he staggers",1.2},
	CrawlerRetreat={"backing away",.8},CrawlerRelease={"he lets go",.83},CrawlerDown={"a body falls",.9},
	CrawlerListen={"he stops moving",1.6},CrawlerLurk={"slow breathing",1.6},CrawlerSiege={"nails on the door frame",1.6},
	CrawlerCheck={"an ear against steel",1.8},CrawlerReach={"skin burning",1},CrawlerFound={"a locker torn open",1.2},
	Gasp={"someone gasps",1},FinaleDark={"the power dies",1.6},
	ClimbStep={"weight on the roof",.5},ClimbArm={"an arm draws back",.8},ClimbPinch={"he screams, and lets go",1.4},ClimbSnap={"a cable goes",1.4},ClimbLure={"he turns round",1},
	ClimbBurst={"a wall comes in",1.4},ClimbRelease={"the gate starts to shut",1.6},ClimbClamber={"hands on the sill",1.4},ClimbDive={"he falls, screaming",1.6},
	ClimbTop={"birds",3},
}
-- Each of the things it can break, as it sounds before it goes.
local straining={ClimbBrakeL="low iron creaks",ClimbBrakeR="a high squeal",ClimbBreaker="something spits",ClimbHatch="a chain, and nails"}
local clatter={Cups="glass clinks",Chain="a chain swings",Washers="washers rattle"}
local calls={Here="over here",Danger="danger",Power="wants power",Carry="needs a hand",Help="help",Wait="wait"}

-- The server speaks in full. In the dark it comes out as four words at most.
-- An empty string is an outcome the hands or the room already show. The third is how
-- long it stays, and the fourth marks news that is not about what is under the sight.
local cans={Stripes="striped",Dots="dotted",Bars="barred",Triangle="triangle",Square="square"}
local replies={
	{"^It wants the triangle one","needs the triangle fuse"},{"^It wants the square one","needs the square fuse"},
	{"^It wants the chemical","needs the chemical"},{"^It wants the wristband","needs the wristband"},
	{"^It wants the reagent","needs the chemical"},{"^It wants the band","needs the wristband"},{"^Fit at ","not here"},
	{"^Nothing left in it","no power here"},{"^Something is jammed","something is jammed"},{"^Half gone","half gone. more in Medical",3.2,true},
	{"^Too much to run with","can't run with this",2.4,true},
	{"^Offered to",""},{"^Received ",""},{"^Passed ",""},{"^Take .+ from %d",""},{"^Taken by","someone has it"},
	{"^Medkit",""},{"^Lift charging",""},{"^Select ",""},{"^Unknown",""},{"^Another operator must",""},
	{"^Already offered",""},{"^Waiting on another",""},{"^Handoff",""},{"^Offer ",""},{"^Shove to free",""},
	{"^Call power","no power here"},{" already powered$","already lit"},{"wait %d","panel still locked"},{" in %d","already switching"},
	{"^Vote pending","one call at once"},{"^Vote ended","too late"},{"^Conditions changed","too late"},{"^Crew called","the crew disagrees"},
	{"^Hold to reset","hold it down"},{"^One more","needs one more vote"},{"^Feed leaving","power is leaving"},{"^Feed busy","already switching"},
	{"case","needs the case"},{"^Bring (%a+)","needs the %s"},{"^Fit (%a+)","needs the %s"},{"find (%a+)","needs the %s"},
	{"^Find the .+ mark","wrong place for it"},{"^Check the matching","wrong place for it"},
	{"^Reset red wheel in Cafeteria$","reset red wheel, cafeteria"},
	{"^Set %w+ clutch to (%u+)","set clutch to %s"},{"^Set %w+ red wheel to (%u+)","set red wheel to %s"},
	{"^Set ","hands full"},{"^Free ","hands full"},{"^Hands empty","nothing in hand"},{"^Hands changed","try again"},{"^Hands ","hands full"},
	{"hands are full","their hands are full"},{"^Stand to carry","stand up first"},{"pockets full","belt is full"},
	{"^Already carrying","already have one"},{"^Already armed","already running"},{"^Already ","already done"},{" complete$","already done"},{"^Mark set","already set"},
	{"^Move closer","too far"},{"[Oo]ut of r","too far"},{"^Stand by","too far"},{"^Face ","too far"},{"^Stand inside","get inside first"},
	{"^Shutter moving","still moving"},{"^Shutter cooling","still moving"},{"settling","still moving"},{"[Cc]hanged","try again"},{"moved","try again"},{"^Tool ","try again"},
	{"^Clear sill","something in the way"},{"^Find clear floor","no room here"},{"^Stay clear","something in the way"},
	{"^Wedge ","wedged shut"},{"^No wedge","nothing there"},{"^Broken link","jammed"},{"^Choose a closed","already open"},
	{"^Occupied","someone has it"},{"^Let ","someone has it"},{"^Finish the work","not finished yet"},
	{"^Release and","let go first"},{"^Keep holding","keep holding"},{"^Finish the pull","keep holding"},{"^Pull interrupted","keep holding"},
	{"^No scans","meter is dead"},{"cooling$","not yet"},{"^Recovering","not yet"},{"^Braced","not yet"},{"^Splitter","not yet"},
	{"^Return ","it stays"},{"^Crew secured","everyone is aboard"},{"^Sign inside","get inside first"},
	{"^The lift takes","the lift takes everything"},
	{"^Shut the gate","shut the gate first",2.4},{"^Position adjusted",""},{"^Control unavailable",""},{"^Handle unavailable",""},{"^Lever unavailable",""},{"^No handoff",""},{"^No grip",""},{"^No rescue",""},
}
-- The words, how long they stay if it is longer than usual, and whether they stay
-- wherever the eye goes.
local function murmur(text)
	if text:match("^%u") then
		for _,row in replies do
			local found=text:match(row[1])
			if found then return (row[2]:gsub("%%s",if #found>3 then (cans[found] or found:lower())..(if found=="Triangle" or found=="Square" then " fuse" else " can") else found)),row[3],row[4] end
		end
	end
	local words={}
	for word in text:lower():gsub("[/·]"," "):gmatch("%S+") do
		table.insert(words,word)
		if #words==4 then break end
	end
	return table.concat(words," ")
end

-- Which part of The Climb they are in, if they are in it, and which go this is.
local function climbing(s)
	local row=s and s.night and s.night.climb
	local stage=type(row)=="table" and row.on~=false and row.stage
	if not stage or stage=="" then return nil end
	return stage,row
end

local function direction(pos)
	local cam=workspace.CurrentCamera
	if not pos or not cam then return "" end
	-- Match the horizontal bearing of the edge stroke even at steep pitch.
	local v,r=pos-cam.CFrame.Position,cam.CFrame.RightVector
	local x,z=v.X*r.X+v.Z*r.Z,v.Z*r.X-v.X*r.Z
	if math.abs(x)>math.abs(z)*.68 then return if x<0 then "left" else "right" end
	return if z>0 then "behind" else "ahead"
end

local function called(ctx,q)
	return ctx.rules.Marks[q.slot].." "..U.safe(q.name or "")
end
local function place(ctx,s,q)
	local room=U.location(q.room,s.pings and s.pings[tostring(q.slot)])
	return ctx.rules.Rooms[room] or room
end

-- Prefer the downed worker with no one on their strap, then the nearest
-- last contact. Slot order makes a tie stable through roster updates.
local function firstDown(s,a,b)
	if not b then return a end
	if (not a.pulledBy)~=(not b.pulledBy) then return if a.pulledBy then b else a end
	local here=workspace.CurrentCamera
	local ca,cb=s.pings[tostring(a.slot)],s.pings[tostring(b.slot)]
	if here and ca and cb and ca.emergency and cb.emergency and ca.position and cb.position then
		local eye=here.CFrame.Position
		local da,db=(eye-ca.position).Magnitude,(eye-cb.position).Magnitude
		if da~=db then return if da<db then a else b end
	end
	return if a.slot<b.slot then a else b
end

function HUD.new(ctx)
	local self=setmetatable({ctx=ctx,book=Book.new(ctx),touch=Touch.new(ctx),rail=Rail.new(ctx),warning=Edge.new(ctx),
		times={},heard={},watch={},lastChecks=0,sight=0,done=0,whole=0,ringing=1,hinted=0},HUD)
	ctx.taught=ctx.taught or {}
	ctx.shown=ctx.shown or {}
	ctx.uses=ctx.uses or {}
	local field=U.box(ctx.gui,"Readouts",nil,0,0,0,0)
	field.Size=UDim2.fromScale(1,1)
	field.ZIndex=5
	self.field=field
	local dot=U.box(field,"Sight",U.paper,-2,-2,4,4)
	dot.AnchorPoint=Vector2.new(.5,.5)
	dot.Position=UDim2.fromScale(.5,.5)
	dot.BackgroundTransparency=1
	dot.Visible=false
	local round=Instance.new("UICorner")
	round.CornerRadius=UDim.new(1,0)
	round.Parent=dot
	self.dot=dot
	self.press=U.line(field,"Verb",17)
	self.issue=U.line(field,"Refusal",16)
	self.held=U.line(field,"Carried",16)
	self.lesson=U.line(field,"Lesson",17)
	self.feed=U.line(field,"Crew",16)
	self.alert=U.line(field,"Caption",15)
	-- Greatest claim on the space first. Touch gives each what is left.
	-- These three lines must stay readable around the touch controls.
	self.press.reflow,self.issue.reflow,self.feed.reflow=true,true,true
	self.alert.reflow=true
	self.lines={self.press,self.issue,self.feed,self.alert,self.lesson,self.held}
	self.arc={}
	for i=1,STEPS do
		local turn=(i-1)*math.pi*2/STEPS
		local part=U.box(field,"Step"..i,U.quiet,0,0,4,1)
		part.AnchorPoint=Vector2.new(.5,.5)
		part.Position=UDim2.new(.5,math.sin(turn)*14,.5,-math.cos(turn)*14)
		part.Rotation=math.deg(turn)
		part.Visible=false
		self.arc[i]=part
	end
	-- Outside the field, because the field goes dark when a grip takes the eye.
	local key=U.type(ctx.gui,"Struggle",U.glyph,34,U.paper,0,0,160,56,true)
	key.AnchorPoint=Vector2.new(.5,.5)
	key.Position=UDim2.fromScale(.5,.7)
	key.TextStrokeColor3=Color3.new()
	key.Visible=false
	key.ZIndex=7
	local size=Instance.new("UIScale")
	size.Parent=key
	self.strike,self.swell=key,size
	return self
end
function HUD:open(name,id) self.book:open(name,id) end
-- Seconds since this part of The Climb began.
function HUD:climbed() return os.clock()-(self.climbAt or os.clock()) end
-- A number typed at the board is a finger on that cap.
function HUD:dial(n)
	local book=self.book
	local row=self.ctx.modal=="Panel" and book.rows and book.rows[n]
	if row and row.room=="L0"..n then book:activate(n) return true end
	return false
end
function HUD:nav(action,held) self.book:nav(action,held) end
-- Whatever the last press could not do, said once where the word was.
function HUD:refuse(text)
	local words,long,loose=murmur(text)
	if words=="" then return end
	self.line,self.expiry=words,os.clock()+(long or REFUSED)
	self.lineAt=not loose and self.ctx.focus and self.ctx.focus.part or nil
	self.lineFor=self.lineAt and self.wordKey or nil
	self.lineId=(self.lineId or 0)+1
end
-- The switch on a torch with nothing in it. It clicks, and this is the one time
-- somebody is certain to be looking for the key.
local function glassWind(ctx)
	if ctx.mode()=="Touch" then return "Drop it, then hold Light" end
	return U.keyed(ctx,"Drop","set it down, then charge the torch")
end
function HUD:spent()
	local ctx=self.ctx
	self.line=if ctx.rules.isGlass(ctx.me.hand) then glassWind(ctx)
		elseif ctx.mode()=="Touch" then "hold Light to charge it" else U.keyed(ctx,"Light","to charge it",nil,true)
	self.expiry,self.lineAt=os.clock()+3,nil
	-- The reminder has the same thing to say. One of them is enough.
	local log=ctx.shown.wind
	if log then log.at=os.clock() end
	if self.teaching and self.teaching.id=="wind" then self.teachUntil=0 end
	self.lineId=(self.lineId or 0)+1
	self.switchId=self.lineId
end
function HUD:note(text,lifetime)
	self.line,self.expiry,self.lineAt=text:lower(),os.clock()+(lifetime or REFUSED),nil
	self.lineId=(self.lineId or 0)+1
end
function HUD:cue(kind,pos,detail)
	local ctx=self.ctx
	if kind=="FinaleDark" and ctx.state and ctx.state.lift then
		-- The cue can arrive before the snapshot with the dark flag.
		self.lampsOut=ctx.state.lift.started
		self.lastChecks=0
	end
	if kind=="Note" then
		if detail and detail~="" then
			self:refuse(detail)
			self.reply,self.replyUntil=detail,os.clock()+2
		end
		return
	end
	-- Hands jump before the head has worked out why.
	if kind=="Gasp" and ctx.me and tonumber(detail)==ctx.me.slot then ctx.flinchAt=os.clock()
	elseif kind=="CrawlerFound" then
		local cam=workspace.CurrentCamera
		if pos and cam and (pos-cam.CFrame.Position).Magnitude<42 then ctx.flinchAt=os.clock() end
	end
	if kind=="Struggle" then
		if ctx.me and tonumber(detail)==ctx.me.slot then self.blow=os.clock() end
		return
	end
	if kind:sub(1,8)=="Practice" then
		if not ctx.me or not ctx.me.practice then return end
		if kind=="PracticeBell" then self:note("bell struck")
		elseif kind=="PracticeMiss" then self:note("tin back on rack")
		elseif kind=="PracticeBlocked" then self:note("clear the sill")
		elseif kind=="PracticeFeed" then self:note("lane "..detail.." live") end
		return
	end
	if kind=="CrawlerRelease" or kind=="CrawlerDown" then self.soundUntil=0 end
	local caption=if kind=="Clatter" then clatter[detail] and {clatter[detail],.9}
		elseif kind=="RiderTakes" and detail=="RiderChain" then {"links clang, then stop",1.2}
		elseif kind=="ClimbWarn" then straining[detail] and {straining[detail],1.6} else captions[kind]
	if not caption or not ctx.settings.subtitles or not ctx.audio or not ctx.audio:audible(kind,pos,detail) then return end
	local now=os.clock()
	-- The next footfall never writes over something worse.
	local minor=kind=="RiderTakes" or kind=="CrawlerStep" or kind=="CrawlerBrush" or kind=="Clatter" or kind=="ClimbStep"
	local untilAt=now+caption[2]
	if minor and (self.soundUntil or 0)>now and not self.soundMinor then
		-- One arrival: Listen at his feet, then the clink at the chain.
		-- Keep the stop's priority and reading time when its source becomes clear.
		if kind~="RiderTakes" or not self.listenAt or now-self.listenAt>.3
			or (self.soundPos-pos).Magnitude>12 then return end
		minor=false
		untilAt=math.max(untilAt,self.soundUntil)
	end
	self.listenAt=if kind=="CrawlerListen" then now else nil
	self.soundPos,self.sound,self.soundMinor,self.soundUntil=pos,caption[1],minor,untilAt
	if (kind=="CrawlerLock" or kind=="CrawlerGrip") and ctx.me then
		local mark=ctx.rules.Marks[tonumber(detail)]
		if mark and tonumber(detail)~=ctx.me.slot then self.sound..=" on "..mark end
	end
end

-- A rescue never overrides a selected item's Action. A revive, unlike a
-- shove, uses Use and puts the selected item away on the server.
local function prepareRescue(ctx,p,life)
	if p.drag then return "Let go","Drag" end
	if p.hand then return "Set down","Drop" end
	if life~="Grabbed" then return end
	if p.selected~=0 then
		-- Cancel acknowledges a pending handoff before it can stow gear.
		return if p.offerFrom then "Refuse" else "Put away","Cancel"
	end
	if p.hold or ctx.localHold then return "Stop","Cancel" end
end
local function mark(f,name)
	local part=f.part
	return if part and part.GetAttribute then part:GetAttribute(name) else nil
end
-- What was in the hand is done, or let go of. What is under the sight now is the next
-- thing, even if the other end has not heard yet.
local function finished(ctx)
	local view=ctx.haulView
	if not view or not view.over then return false end
	return if ctx.localHold then view:over() else not view:active()
end
-- Words, the action behind them, what the hand has to have learned before the
-- key goes away, whether it takes a hold, and whether it is out of breath.
local function prompt(ctx)
	local f,p=ctx.focus,ctx.me
	if p.life~="Up" then
		if p.pulledBy then return "Let go","Cancel",nil,false,true end
		return nil
	end
	-- With a page in front of them every key there is puts it away.
	if p.hide or ctx.reading then return nil end
	-- With the ticking band in hand every key throws it, whatever is under the sight.
	local stage=climbing(ctx.state)
	if p.hand=="Band" and stage then return nil end
	-- The box, the band on the floor and the cranks are in BandGuide's large line, with the key.
	-- The same key twice, in other words, is two things to do.
	if stage=="Pull" and f and (f.id=="ClimbReader" or f.id=="Band" or f.kind=="Haul") then return nil end
	if ctx.preview then
		local kind=if ctx.input and ctx.input.charge and ctx.input.charge.key=="Drop" then "Drop" else "Throw"
		if (ctx.uses[kind] or 0)<3 or ctx.preview=="Find clear floor" then return ctx.preview end
		return nil
	end
	local hold=p.hold or ctx.localHold
	-- Hands on a thing are looking at it. Nothing is written over that.
	if hold and (hold.id=="Confirm" or hold.haul and not finished(ctx)) then return nil end
	if p.drag then return "Let go","Drag","Drag",false end
	if not f then
		if ctx.atRail and not p.hand and ctx.input:travelling() and (ctx.uses.Vault or 0)<3 then return "Vault","Vault","Vault",false end
		return nil
	end
	if f.kind=="Crew" and (f.life=="Dead" or f.life=="Grabbed" and ctx.state.night) then return end
	if f.kind=="Crew" and (f.life=="Down" or f.life=="Grabbed") then
		local words,action=prepareRescue(ctx,p,f.life)
		if words then return words,action,nil,false end
		if f.life=="Grabbed" then return "Shove","Action",nil,false,(p.shoveUntil or 0)>ctx.now() end
	end
	local item=p.belt[p.selected]
	if item=="Wedge" and f.kind=="Lever" then return "Fit wedge","Action","Fit",true end
	if item=="Battery" and f.kind=="Panel" then return "Fit cell","Action","Fit",true end
	-- Words about the thing, and no key, because there is nothing to press here.
	if f.says then return f.label end
	if f.idle then return nil end
	if f.kind=="Panel" and f.cap then
		-- The word is the room painted on the cap under the sight. It is only offered
		-- while the board would take it. Which room has the power, which it is on its way
		-- to and that the thing is locked are all over the board already, in lights.
		local g=ctx.state.grid
		if p.hand then return "Set down","Drop","Drop",false end
		if f.room==g.primary or g.pending or g.vote or ctx.now()<g.coolUntil then return nil end
		if (ctx.uses.Board or 0)>=3 then return f.name,"Use","Board",false end
		return f.label,"Use","Board",false
	end
	if p.hand and ctx.rules.needsFreeHands(f.kind,f.life,f.key,p.hand) then
		-- In the one place that is asking for it, it says so.
		return if mark(f,"Sets") then "Set it down" else "Set down","Drop","Drop",false
	end
	if f.kind=="Haul" then
		-- A hole with nothing to put in it is a hole. Pressed, it says what it wants.
		if f.label:match("^Empty ") then return nil end
		if f.label:match("^Wrong ") then return f.label,nil,nil,false,true end
		-- On a pad the trigger leaves the thumb on its stick, to look round with. A wheel
		-- with numbers on goes by one for every tap.
		local pad=ctx.mode()=="Gamepad"
		local action=if pad and p.selected==0 then "Action" else "Use"
		return f.label,action,"Haul",not (pad and ctx.keys:gripTap(action)) and mark(f,"Detents")==nil
	end
	if f.actionOnly then return f.label,"Action",f.kind,(f.hold or 0)>0 end
	return f.label,"Use",f.kind,(f.hold or 0)>=SHORT
end
-- The kinds of thing that look like what they are.
local plainly={Haul=true,Pickup=true,Hide=true,Work=true}
local function verb(ctx)
	local words,action,lesson,hold,tired=prompt(ctx)
	if not words then return nil end
	if not action then return words,words,tired end
	local key=action.."/"..words
	if ctx.state.night and plainly[lesson] and (ctx.uses["="..words] or 0)>=KNOWN then return "",key.."/mark" end
	-- The big wheel brings nothing while a valve is open. WorkGauge says so and where to go, and
	-- there is no key beside that for turning it all the same.
	local wheel=ctx.focus and ctx.focus.id=="Crank" and ctx.focus.part
	if wheel and wheel:GetAttribute("Why") then return "",key.."/mark" end
	local firstFit=words=="Fit fuse" and not ctx.uses["=Fit fuse"]
	if lesson and not firstFit and (ctx.uses[lesson] or 0)>=3 then return words,key.."/known",tired end
	-- Dragging a friend out is a second choice on the same body.
	local f=ctx.focus
	local both=f and f.kind=="Crew" and f.life=="Down" and action=="Use" and (ctx.uses.Drag or 0)<3
		and not ctx.me.hold and not ctx.localHold
	-- On glass the button is already there and says how it wants to be pressed.
	if ctx.mode()=="Touch" then return words,key.."/glass",tired end
	local line=U.keyed(ctx,action,words,nil,hold and not ctx.settings.latch)
	if both then line..="      "..U.keyed(ctx,"Drag","Drag") end
	return line,key,tired,true
end

local function seconds(at,now)
	return math.max(0,math.ceil(at-now-1e-6))
end
-- This is a five-second server deadline. A fuse that is not in the hand still
-- counts, so name the load and the one key that keeps it.
local function returning(ctx,s,p,now)
	if p.life~="Up" or not s.cargo then return end
	local name,at
	for index=0,2 do
		local id=if index==0 then p.hand else p.belt[index]
		local item=id and s.cargo[id]
		if item and item.slot==p.slot and item.recallAt and (not at or item.recallAt<at) then
			name,at=id,item.recallAt
		end
	end
	if not at then return end
	local left=math.clamp(seconds(at,now),0,5)
	local short=U.named(name).."  "..left
	-- On glass the button that keeps it is already under the thumb.
	if ctx.mode()=="Touch" then return U.named(name).." goes back   "..left,"recall",short end
	local line="the crew wants the "..U.named(name).." back   "..left
	if left==0 then return line,"recall",short end
	if p.hand==name then line..="   "..U.keyed(ctx,"Drop","set it down","Drop")
	elseif not p.hand and not p.drag then
		if p.belt[p.selected]==name then line..="   "..U.keyed(ctx,"Drop","set it down","Drop",true)
		else line..="   "..U.keyed(ctx,if p.belt[1]==name then "Slot1" else "Slot2","take it out") end
	end
	return line,"recall",short
end
-- One line for the crew, and only when it wants an answer. Everything that
-- merely happened is left to the room, the radio and the work order.
local function decision(ctx,s,p,now)
	if ctx.stale then return "no signal","stale" end
	if s.paused then return "holding for the crew   "..s.paused,"paused" end
	-- Nobody votes on anything in the lift.
	if climbing(s) then return nil end
	local line,key,short=returning(ctx,s,p,now)
	if line then return line,key,short end
	local v=s.grid and s.grid.vote
	if v and s.night and v.solo and v.slot~=p.slot then v=nil end
	if v then
		local q=s.crew[tostring(v.slot)] or {slot=v.slot,name=""}
		local left=seconds(v.expires,now)
		local room=ctx.rules.Rooms[v.room] or v.room
		local own=not v.solo and v.slot==p.slot
		local tight=ctx.mode()=="Touch" and (ctx.gui.AbsoluteSize.X<700*ctx.settings.scale)
		local ask=if v.solo or own then "power to "..room
			elseif tight then ctx.rules.Marks[v.slot].." wants "..room else called(ctx,q).." wants power in "..room
		if v.launch then ask..=", the lift stops" end
		if p.life~="Up" or own then return ask.."   waiting on the crew   "..left,"vote" end
		local busy=p.drag or p.hold or ctx.input and (ctx.input.held or ctx.input.charge)
		if busy then
			if p.hold and p.hold.id=="Confirm" then return ask.."   "..left,"vote" end
			return ask.."   hands full   "..left,"vote"
		end
		-- On glass the answer is a button of its own beside the line.
		if ctx.mode()=="Touch" then
			local size=ctx.gui.AbsoluteSize
			if not v.launch and (size.X<453 and size.Y<270 or size.X>=520 and size.Y<219) then return room.." "..left.."s","vote" end
			return ask.."   "..left,"vote"
		end
		return ask.."   "..U.keyed(ctx,"Accept",if v.launch then "do it" else "allow",nil,v.solo).."   "..left,"vote"
	end
	local lift=s.lift
	if lift and lift.departure then
		local names={}
		for slot in tostring(lift.missing or ""):gmatch("%d") do table.insert(names,ctx.rules.Marks[tonumber(slot)]) end
		local who=if #names>0 then table.concat(names," ") else "the rest"
		local ask=if s.night then "bringing "..who.." up" else "leaving without "..who
		if not lift.started or s.grid.primary~="L09" then return ask.."   no power to the lift","depart" end
		-- A majority only sets the earliest departure. The lift still needs
		-- its own uninterrupted charge and an operator aboard.
		local charged=lift.started+ctx.rules.Launch
		if charged>s.deadline then return ask.."   too late","depart" end
		local left=seconds(math.min(s.deadline,math.max(charged,lift.departure)),now)
		return ask..(if left>0 then "   "..left else ""),"depart"
	end
	if p.offerFrom and p.life=="Up" then
		local q=s.crew[tostring(p.offerFrom)]
		if q then return called(ctx,q).." is handing you something"..(if ctx.mode()=="Touch" then "" else "   "..U.keyed(ctx,"Cancel","refuse")),"offer" end
	end
end
-- A voice on the handset or a friend going down is worth five seconds once,
-- and again only when they call again.
local function summons(self,s,p,now)
	local heard,clock=self.heard,os.clock()
	local best,line
	for slot,q in s.crew do
		if q.slot==p.slot or not q.connected then continue end
		local call=s.pings and s.pings[tostring(q.slot)]
		local trouble=q.life=="Grabbed" or q.life=="Down"
		local id=if trouble then q.life..(if call then tostring(call.revision or "") else "")
			elseif call and not call.emergency and call.expires>now then "call"..tostring(call.revision or call.expires) else nil
		local mark=heard[slot]
		if not id then heard[slot]=nil continue end
		if not mark or mark.id~=id then
			mark={id=id,untilAt=clock+CALLED}
			heard[slot]=mark
		end
		if clock>=mark.untilAt then continue end
		local weight=if q.life=="Grabbed" then 3 elseif trouble then 2 else 1
		if best and (weight<best.weight or weight==best.weight and (weight~=2 or firstDown(s,q,best.q)~=q)) then continue end
		best={weight=weight,q=q}
		local where=place(self.ctx,s,q)
		line=called(self.ctx,q)..(if q.life=="Grabbed" then " is caught   "..where elseif trouble then " is down   "..where
			else "  "..(calls[call.id] or call.id:lower()).."   "..(self.ctx.rules.Rooms[call.room] or U.location(call.room,call)).."   "..direction(call.position))
	end
	return line,line
end

-- On glass the lesson names the word already under the thumb.
local function lesson(ctx,action,words,glass,hold)
	if ctx.mode()=="Touch" then return glass end
	return U.keyed(ctx,action,words,nil,hold)
end
-- Close enough that a breath is heard, and so is a dynamo.
local CLOSE=16
-- Too late for advice, or nothing there to be quiet for.
local busy={Dormant=true,Chase=true,Plant=true,Lock=true,Pounce=true,Grip=true,Down=true,Stun=true,Retreat=true,Recess=true,Caged=true}
-- Where it was last heard or seen, by this player. Advice about something nobody
-- has noticed yet is only a way of telling them it is there.
local function noticed(ctx)
	if ctx.dread then return ctx.known end
	return ctx.threat
end
-- On somebody, and it may be them.
local hunting={Chase=true,Plant=true,Lock=true,Pounce=true,Grip=true}
-- What the lessons turn on: how long a glass has been carried without losing any, what
-- has gone into a pocket, how long there has been a load in the hands, and how long a
-- hand has been on a thing that could be hurried.
local POISED=12
-- Seconds after somebody has been told outright, before they are shown the paper as
-- well. And how much of a line has to have gone by for it to have been read.
local TOLD,UNREAD=25,2
-- Seconds with nothing under the sight. A line does not come and go with everything
-- it wanders over.
local GLANCE=1.2
-- The first three things of a night that could be hurried say so, once they are seen to
-- go. LADEN is how long somebody carries a load before they are told how to be rid of it.
local HURRIES,GOING,LADEN=3,.45,9
local function feel(self,p,clock)
	local ctx=self.ctx
	local night=ctx.state.night
	local plain=night and night.plain
	local told=if plain and not plain.asked then plain.fact else nil
	if told~=self.told then self.told,self.plainAt=told,if told then clock else nil end
	local glass=if p.hand and ctx.rules.isGlass(p.hand) then p.hand else nil
	if glass~=self.glass or p.level~=self.poured then self.glass,self.poured,self.poiseAt=glass,p.level,clock end
	if p.hand~=self.laden then self.laden,self.ladenAt=p.hand,clock end
	-- What they came back with is not news.
	local kept=self.kept
	if kept then
		for n=1,2 do
			local id=p.belt[n]
			if id and id~="" and id~=kept[1] and id~=kept[2] then self.pocket=n end
		end
	else kept={} self.kept=kept end
	kept[1],kept[2]=p.belt[1],p.belt[2]
	if self.pocket and (p.belt[self.pocket] or "")=="" then self.pocket=nil end
	-- Once for each time a hand closes on something, for as long as it is in no hurry.
	local view=ctx.haulView
	local row=view and view.held
	if row~=self.grip or row and view.since~=self.gripSince then
		if self.hintAt and clock-self.hintAt>=1 then self.hinted+=1 end
		self.grip,self.gripSince,self.gripAt,self.hintAt=row,row and view.since,clock,nil
		self.grips=(self.grips or 0)+1
	end
	local can,on=false,false
	if row and not self.listening and view.hurries and not view:over() then can,on=view:hurries() end
	-- A dial is looking for something, and goes past it in a hurry.
	self.unhurried=can and not on and row.kind~="Dial" and self.hinted<HURRIES and clock-self.gripAt>=GOING
end
-- Nothing in it, and nothing else to see by. Somewhere that is lit has no need of it,
-- and a pair of hands on something are not free to do anything about it.
local function blackout(ctx,p,now)
	local g=ctx.state.grid
	return ctx.rules.cellLeft(p,now)<=0 and not p.hide and not p.drag and not p.winding and not ctx.localWind and not p.hold and not ctx.localHold
		and not (g and (g.wards[p.room] or g.machines[p.room]))
end
-- Somebody is on the air. What can wait lets them finish.
local function talking(ctx)
	local voice=ctx.voice
	return voice~=nil and (voice.speaking~=nil and voice.speaking~=false or voice.line~=nil and voice.line.want~=nil)
end
local function finale(ctx,self)
	local l=ctx.state.lift
	if climbing(ctx.state) then return false end
	if not ctx.state.night or not l then return false end
	-- It does not go with the gate open, whatever the lamps do. That is said first, unless he
	-- is really there.
	if l.gate then return false end
	-- All three paths share the epoch/start occasion, including a late
	-- FinaleDark cue arriving after the retry lesson is already on screen.
	return l.dark==true or l.started~=nil and (self.lampsOut==l.started
		or l.breatheAt~=nil and ctx.now()>=l.breatheAt-1e-9)
end
-- id, when it is due, when it has been learned, and the words. mild ones give way
-- to anything above them and to a pair of working hands. One that yields gives way as
-- well, but it is about the hands. patient ones wait for a quiet moment too. again is for
-- what is true every time it happens: while it gives a name for the occasion the lesson
-- is said once for each, or every so many seconds of it. times is how often it has to be
-- done before it is learned, most how often it is said to somebody who will not, and
-- least how long it stays for somebody who already has. holds is for what goes as soon as
-- it is not due. Nothing in here says how to move a hand, because nobody has to. What they
-- are in the building to do is GoalLine's, in the corner and for as long as it is so, and
-- the breath is BreathLine's: that is said every time it matters, and before any of these.
local lessons={
	{id="level",
		-- Open at the top and full to the brim. Said as the hands close on it.
		due=function(ctx,p) return p.hand~=nil and ctx.rules.isGlass(p.hand) end,
		done=function(_,_,_,self) return self.glass~=nil and os.clock()-self.poiseAt>POISED end,
		words=function() return "keep it level" end},
	{id="hurry",yields=true,holds=true,stay=8,
		-- Not with that thing about. It would hear them. On glass the word is on the button.
		due=function(ctx,_,_,self)
			local t=noticed(ctx)
			return self.unhurried==true and ctx.mode()~="Touch" and not (t and t.distance<45 and t.mode~="Dormant")
		end,
		done=function() return false end,
		again=function(_,_,_,self) return "grip"..self.grips end,
		words=function(ctx) return U.keyed(ctx,"Sprint","hurry") end},
	{id="loud",yields=true,most=2,stay=4,apart=300,
		-- The first time anybody runs, and once more much later, when he hears twice as far. It
		-- is the one thing wrong with it. Never to somebody who is running for their life.
		due=function(ctx)
			local legs,t=ctx.stamina,noticed(ctx)
			return legs~=nil and not legs.free and legs.gait=="Run" and not (t and hunting[t.mode])
		end,
		done=function() return false end,
		words=function() return "running is loud. he hears it" end},
	{id="pocket",mild=true,holds=true,most=1,
		-- It is out of the hand and nowhere to be seen.
		due=function(ctx,p,_,self) return self.pocket~=nil and p.selected==0 and not p.hand and not ctx.reading and ctx.state.night~=nil end,
		done=function(_,p,_,self) return self.pocket~=nil and p.selected==self.pocket end,
		words=function(ctx,_,self) return lesson(ctx,"Slot"..(self.pocket or 1),"in your pocket","in your pocket") end},
	{id="put down",mild=true,patient=true,holds=true,most=1,
		due=function(ctx,p,_,self) return ctx.state.night~=nil and p.hand~=nil and p.hand~="Band" and os.clock()-self.ladenAt>=LADEN end,
		done=function(ctx) return (ctx.uses.Drop or 0)>0 end,
		words=function(ctx) return lesson(ctx,"Drop","sets it down","Drop sets it down") end},
	{id="torch",mild=true,holds=true,stay=6,
		-- TorchSign knows when: a fifth left, a twentieth left, a cracked glass, and a switch
		-- that somebody has left off in the dark. Each is
		-- said once, and once more only if something else took the line from it.
		due=function(ctx) return ctx.torchSign~=nil and ctx.torchSign:due()~=nil end,
		done=function() return false end,
		again=function(ctx) return ctx.torchSign and ctx.torchSign:due() end,
		every=function() return math.huge end,
		words=function(ctx,p) return ctx.torchSign and ctx.torchSign:words(p) end},
	{id="wind",mild=true,holds=true,least=0,
		-- Less and less to somebody who has read it and is sitting there anyway.
		every=function(ctx,log) return if log.said>=8 then 60 elseif ctx.taught.wind or log.said>=4 then 26 else 13 end,
		-- The torch is dead and there is no other light, for as long as that lasts. Whoever
		-- has wound one before gets as long as that again to think of it. Never within
		-- earshot of the thing: it would hear it being wound.
		due=function(ctx,p,now,self)
			if not blackout(ctx,p,now) then self.darkAt=nil return false end
			self.darkAt=self.darkAt or os.clock()
			local t=noticed(ctx)
			-- It does not come and go with every step the thing takes along the edge of that.
			local near=if self.teaching and self.teaching.id=="wind" then CLOSE-4 else CLOSE
			if t and t.distance<=near and t.mode~="Dormant" then return false end
			return os.clock()-self.darkAt>=(if ctx.taught.wind then 26 else 1.5)
		end,
		done=function(ctx,p) return ctx.localWind==true or p.winding==true end,
		again=function(ctx,p,now) return if blackout(ctx,p,now) then "dark" else nil end,
		words=function(ctx,p)
			-- That takes both hands, and one of them is keeping something level.
			if p.hand and ctx.rules.isGlass(p.hand) then return glassWind(ctx) end
			return lesson(ctx,"Light","to charge the torch","hold Light to charge the torch",true)
		end},
	{id="journal",mild=true,patient=true,most=1,stay=7,
		-- Once, as soon as they have had a look at where they are.
		due=function(ctx) return ctx.state.night~=nil and ctx.now()>=12 end,
		done=function(ctx) return ctx.taught.card==true end,
		words=function(ctx) return lesson(ctx,"Card","journal: what to do","Journal: what to do") end},
	{id="code",mild=true,patient=true,holds=true,apart=45,most=2,
		-- Four digits, heard once, at the far end of the building. They wrote them down, and
		-- only somebody who has never looked at the sheet does not know that.
		due=function(ctx,p)
			local night=ctx.state.night
			return night~=nil and night.code~=nil and not night.facts.code and p.room=="L07"
		end,
		done=function(ctx) return ctx.taught.card==true end,
		words=function(ctx) return lesson(ctx,"Card","the code is in your journal","Journal: the code is in it") end},
	{id="lost",mild=true,patient=true,most=2,apart=120,
		-- The server has given them up for lost, Dispatch has told them outright, and they are
		-- no further on. If they missed that as well, it is on paper.
		due=function(_,_,_,self) return self.plainAt~=nil and os.clock()-self.plainAt>=TOLD end,
		done=function(ctx) return ctx.taught.card==true end,
		words=function(ctx) return lesson(ctx,"Card","read your journal","Journal: what to do") end},
	{id="crouch",mild=true,patient=true,most=2,apart=60,
		due=function(ctx,p) local t=noticed(ctx) return t and t.distance<45 and t.mode~="Dormant" and not p.hide and not p.hand end,
		done=function(_,p) return p.crouch==true end,
		words=function(ctx) return lesson(ctx,"Crouch","crouch","tap Low to crouch") end},
	{id="run",mild=true,patient=true,most=2,apart=60,
		-- They are on their way and have never run. On glass the word is on the button. What is
		-- wrong with it they are told as they set off.
		due=function(ctx,p)
			local legs,t=ctx.stamina,noticed(ctx)
			return ctx.mode()~="Touch" and legs~=nil and not legs.free and legs.gait=="Walk" and not p.hand and not p.drag
				and (not t or t.mode=="Dormant" or t.mode=="Chase")
		end,
		done=function(ctx) local legs=ctx.stamina return legs~=nil and legs.gait=="Run" end,
		words=function(ctx) return U.keyed(ctx,"Sprint","run") end},
	-- The Climb has none of these. What is to be done there stands on the screen for as long as it
	-- is true, in every try: see LiftOrders, and BandGuide for the wristband.
}
-- Something else has the line before anybody could have read it. It was never said.
local function unsaid(self,interrupted)
	local row,log=self.teaching,self.ctx.shown[self.teaching.id]
	if not interrupted and os.clock()-self.teachAt>=UNREAD then return end
	log.at=-math.huge
	log.said-=1
	if log.occasion then return end
	log.n-=1
	if log.did<(row.times or 1) then self.ctx.taught[row.id]=nil end
end
-- These are orders, and the goal in the corner is quiet for as long as one of them is there.
local ORDERS={breath=true,torch=true,wind=true}
local function teach(self,p,now)
	local ctx,clock=self.ctx,os.clock()
	local taught,shown=ctx.taught,ctx.shown
	feel(self,p,clock)
	if self.mirror and self.teaching then
		unsaid(self,true)
		self.teaching=nil
	end
	if talking(ctx) then
		self.airedAt=clock
		if self.teaching and self.teaching.patient then unsaid(self) self.teaching=nil end
	end
	-- One line at a time. Whatever is under the sight has its own word and its own key.
	local pointed=self.words~=nil and self.words~=""
	if pointed then
		self.pointedAt=clock
		if self.teaching and self.teaching.mild then unsaid(self) self.teaching=nil end
	end
	local quiet=clock-(self.airedAt or -math.huge)>=1 and clock-(self.taughtAt or -math.huge)>=HUSH
	local free=not (p.hold or ctx.localHold) and clock-(self.pointedAt or -math.huge)>=GLANCE
	-- His ear is right there, or it is the minute in the lift with the lamps out. Nothing else
	-- is said then.
	local dark=finale(ctx,self)
	local breath=ctx.breathLine and ctx.breathLine:says(dark)
	if self.mirror then breath=nil end
	-- Why it does not go, and what the lift wants, are before all of these.
	local hush=breath~=nil or dark or ctx.reading==true or clock-(ctx.toldAt or -math.huge)<.5
	-- And whoever holds it as they should can be told what the lift wants meanwhile.
	if breath and ctx.breathLine.said=="held" and clock-(ctx.wantsAt or -math.huge)<.3 then breath=nil end
	-- Something new to do comes before a lesson, and so does the crew. The torch does not wait.
	local newly=clock-(ctx.goalAt or -math.huge)<.5 or self.feed.want~=nil
	if hush and self.teaching then unsaid(self) self.teaching=nil end
	local climb=climbing(ctx.state)
	if self.teaching and self.teaching.climb~=climb then self.teaching=nil end
	for index,row in lessons do
		if row.climb~=climb then continue end
		local current,log=self.teaching,shown[row.id]
		if row.done(ctx,p,now,self) then
			if not log then log={n=0,did=0,said=0,at=-math.huge} shown[row.id]=log end
			log.did+=1
			if log.did>=(row.times or 1) then taught[row.id]=true end
			-- Leave it a moment so the hand and the word meet.
			if row==current then self.teachUntil=math.min(self.teachUntil,if row.least then math.max(clock,self.teachAt+row.least) else clock+.5) end
			continue
		end
		-- Asked even when it cannot be said yet. Some of them are counting.
		local due=row.due(ctx,p,now,self)
		if self.mirror or hush then continue end
		if row==current then
			if row.holds and not due then unsaid(self) self.teachUntil=clock end
			continue
		end
		if not due or current and not ((current.mild or current.yields) and index<self.teachRank) then continue end
		-- Nothing that can wait is written over a pair of working hands, or under a word.
		if row.mild and not free or row.patient and not quiet or newly and not ORDERS[row.id] then continue end
		local occasion=row.again and row.again(ctx,p,now,self)
		local ready
		if occasion then ready=not log or log.occasion~=occasion or row.every~=nil and clock-log.at>=row.every(ctx,log)
		else ready=not taught[row.id] and (not log or clock-log.at>=(row.apart or APART)) end
		if not ready then continue end
		if current then unsaid(self) end
		if not log then log={n=0,did=0,said=0} shown[row.id]=log end
		log.at,log.occasion=clock,occasion
		log.said+=1
		-- What is true every time is not used up by being said.
		if not occasion then
			log.n+=1
			if log.n>=(row.most or SHOWINGS) then taught[row.id]=true end
		end
		self.teaching,self.teachRank,self.teachAt,self.teachUntil=row,index,clock,clock+(row.stay or LESSON)
	end
	if breath then self.taughtAt=clock return breath,"breath" end
	local current=self.teaching
	if not current then return nil end
	self.taughtAt=clock
	if clock>=self.teachUntil then self.teaching=nil return nil end
	if current.id=="hurry" then self.hintAt=self.hintAt or clock end
	return current.words(ctx,p,self),current.id
end

-- Down on the floor there is one thing left to do, if anyone could come.
local function helpless(ctx,s,p,now)
	if p.pulledBy or p.selfAidUntil and p.selfAidUntil>now then return nil end
	local able=false
	for _,q in s.crew do
		if q.connected and q.slot~=p.slot then
			if q.hold and q.hold.revive==p.slot then return nil end
			if q.life=="Up" and not q.rejoining then able=true end
		end
	end
	local call=s.pings and s.pings[tostring(p.slot)]
	if not able or call and (call.recall and call.recall>now or call.acks and next(call.acks)) then return nil end
	return lesson(ctx,"Radio","call out","tap Radio to call out"),"callout"
end
-- Once, a few seconds after nobody has come. It is not a comfortable idea.
local LAIN=6
local function fist(self,s,p)
	local ctx,clock=self.ctx,os.clock()
	if not self.downAt then self.downAt=clock end
	if not s.night or ctx.taught.bang then
		if self.fistUntil and clock<self.fistUntil and (ctx.uses.Bang or 0)==0 then return lesson(ctx,"Use","bang the floor","Bang the floor"),"bang" end
		return nil
	end
	local able=false
	for _,q in s.crew do if q.connected and q.slot~=p.slot and q.life=="Up" and not q.rejoining then able=true end end
	if not able or p.pulledBy or clock-self.downAt<LAIN then return nil end
	ctx.taught.bang,self.fistUntil=true,clock+LESSON
	return nil
end

-- The source remains the last sound. Turning updates its side without
-- tracking a hunter.
local function heardAs(self,clock)
	if not self.ctx.settings.subtitles or not self.soundUntil or clock>=self.soundUntil then return nil end
	local side=direction(self.soundPos)
	return "( "..self.sound..(if side~="" then ", "..side else "").." )"
end

local function lifted(self,p)
	local ctx=self.ctx
	-- At night they were told what it is as they reached for it.
	if ctx.state.night then return nil end
	local bag=self.bag
	if not bag then bag={} self.bag=bag end
	local fresh
	for index=0,2 do
		local id=if index==0 then p.hand else p.belt[index]
		if id=="" then id=nil end
		if id and self.bagged and id~=bag[0] and id~=bag[1] and id~=bag[2] then fresh=id end
	end
	bag[0],bag[1],bag[2]=p.hand,p.belt[1],p.belt[2]
	self.bagged=true
	if fresh then self.load,self.loadUntil=U.named(fresh),os.clock()+PICKED end
	return if self.load and os.clock()<self.loadUntil and not ctx.preview then self.load else nil
end

-- Key-up can arrive between renders. Leave the two promised tap frames
-- alone, but retire feedback that the player has already seen.
function HUD:keyUp()
	local ctx=self.ctx
	if ctx.pressCue and ctx.pressCue.frames<=0 then
		ctx.pressCue=nil
		self.pressing=false
		self.dot.Size=xy(4,4)
	end
	if self.done>0 and not ctx.me.hold then
		self.done,self.whole,self.ringing=0,0,0
		for _,part in self.arc do part.Visible=false end
	end
end

local function ring(self,hold,now,dt)
	if not hold then
		-- Let go or finished, it goes the way the words do.
		if self.done==0 then return end
		local left=self.ringing-dt/.16
		self.ringing=left
		for _,part in self.arc do
			if part.Visible then
				part.BackgroundTransparency=1-.88*math.max(0,left)
				part.Visible=left>0
			end
		end
		if left<=0 then self.done,self.whole=0,0 end
		return
	end
	local finish=hold.finish or hold.start+hold.hold
	local done=math.clamp((now-hold.start)/math.max(.04,finish-hold.start),.01,1)*STEPS
	local fresh=self.ringing<1
	if done==self.done and not fresh then return end
	self.done,self.ringing=done,1
	local whole=math.floor(done)
	if whole~=self.whole or fresh then
		self.whole=whole
		for i,part in self.arc do
			part.Visible=i<=math.ceil(done)
			if i<=whole then part.BackgroundTransparency=.12 end
		end
	end
	local tip=self.arc[whole+1]
	if tip then
		tip.Visible=done>whole
		tip.BackgroundTransparency=math.floor(20*(1-(done-whole)*.88))/20
	end
end

-- One key, no sentence. It swells with the pulse and jumps with every blow.
local function fight(self,on,touch)
	local key,ctx=self.strike,self.ctx
	local show=on and not touch
	if key.Visible~=show then key.Visible=show end
	if not on then return end
	if show then
		local cap=if ctx.keys then ctx.keys:label(ctx.mode(),"Use"):upper() else "E"
		if key.Text~=cap then key.Text=cap end
	end
	local t=os.clock()
	local since=math.min(t-math.max(self.blow or 0,ctx.blowAt or 0),1)
	local swell=if ctx.settings.reduced then 1 else 1+.1*math.sin(t*9)+.35*math.max(0,1-since*7)
	swell=math.round(swell*50)/50
	if touch then
		if self.touch.pulse then self.touch:pulse(swell) end
	elseif swell~=self.swollen then
		self.swollen=swell
		self.swell.Scale=swell
		key.TextTransparency=if ctx.settings.reduced then .05 else math.clamp(.3-(swell-1)*1.6,0,.42)
		key.TextStrokeTransparency=.5
	end
end

-- Wording is worked out fourteen times a second, or at once when something it
-- depends on has moved. Only fades, the ring and the pulse run every frame.
local function stirred(self,...)
	local watch,changed=self.watch,false
	for i=1,select("#",...) do
		local value=select(i,...)
		if watch[i]~=value then watch[i]=value changed=true end
	end
	return changed
end
local function compose(self,s,p,now,practice,steady)
	local ctx,clock=self.ctx,os.clock()
	local words,key,tired,keyed
	if practice then
		local top,hint
		words,top,hint=ctx.practice:prompt()
		key=words
		self.feed:say(self.claim or top,if self.claim then "claim" else "bay")
		self.lesson:say(hint,"hint",.6)
		self.held:say(nil)
	else
		if steady then words,key,tired,keyed=verb(ctx) end
		self.words=words
		local line,id,peak,due
		if s.phase=="Active" then
			line,id,due=decision(ctx,s,p,now)
			if line and id=="recall" then peak=1 end
			-- They are all in one lift, and the shouting is out loud.
			if not line and steady and p.life~="Grabbed" and not climbing(s) and not ctx.reading then line,id=summons(self,s,p,now) end
			-- It counts on by itself. He is here now.
			if not line and steady and ctx.returnView and self.topic~="breath" and not ctx.reading then line,id=ctx.returnView:line() end
			for _,cut in {90,45,20} do
				if s.deadline and not self.times[cut] and s.deadline-now<=cut then
					self.times[cut]=true
					self.hour,self.hourUntil=cut.." seconds left",clock+3
				end
			end
		end
		if not line and steady and self.hour and clock<self.hourUntil then line,id=self.hour,self.hour end
		if ctx.modal then
			-- The page keeps the field empty and carries the question itself.
			-- A sound someone asked to read lasts a second, so it goes first.
			local reply=if clock<(self.replyUntil or 0) then self.reply else nil
			if ctx.modal~="Pause" and self.book.signal then
				local question=line and U.plain(line) or reply
				local sound=if s.phase=="Active" then heardAs(self,clock) else nil
				-- A narrow page already prints the vote in its own header.
				if sound and question and ctx.gui.AbsoluteSize.X>=850 then sound=question.."     "..sound end
				-- Whatever takes the footer sends a running deadline up to the title.
				self.book:signal(sound or question,if sound then due else nil)
			end
			line=nil
		end
		self.feed:say(if s.paused then nil else line,id,peak)
		local lesson,topic
		if p.life~="Down" then self.downAt,self.fistUntil=nil,nil end
		if steady and p.life=="Down" then
			lesson,topic=fist(self,s,p)
			if not lesson then lesson,topic=helpless(ctx,s,p,now) end
		elseif steady and p.life=="Up" then lesson,topic=teach(self,p,now) end
		-- Everything else in this place is advice. This one is what keeps them alive.
		-- While he is after them it is larger still, to be read by somebody who is running.
		local small=ctx.gui.AbsoluteSize.Y<480 or ctx.gui.AbsoluteSize.X<520
		self.lesson.size=if topic~="breath" then 17 elseif ctx.breathLine.chased then (if small then 21 else 27) elseif small then 18 else 21
		self.lesson:say(lesson,topic,if topic=="breath" then 1 else nil)
		self.topic=topic
		self.held:say(if steady then lifted(self,p) else nil,nil,.72)
	end
	self.words,self.wordKey,self.tired,self.keyed=words,key,tired,keyed
end
function HUD:step(dt)
	local ctx=self.ctx
	local s,p,now=ctx.state,ctx.me,ctx.now()
	if self.epoch~=s.epoch then
		self.epoch=s.epoch
		table.clear(self.times)
		table.clear(self.heard)
		self.soundUntil,self.expiry,self.replyUntil=0,0,0
		self.bagged,self.load,self.teaching,self.hour=false,nil,nil,nil
		self.darkAt,self.told,self.plainAt,self.kept,self.pocket=nil,nil,nil,nil,nil
		self.lampsOut=nil
	end
	-- Another night, and they may be somebody else.
	if s.phase=="Lobby" then self.hinted=0 end
	-- Falling is a second of black and then the gate again. Whatever was open goes, and
	-- no page comes up over it.
	if s.phase=="Active" then
		local stage=climbing(s)
		if stage~=self.climb then self.climb,self.climbAt=stage,os.clock() end
		if stage then self.fell=s.epoch end
		if stage=="Dawn" then ctx.topped=s.epoch end
	end
	if s.phase=="Lost" and (self.fell==s.epoch or s.receipt and s.receipt.reason=="Lift fell") then
		if ctx.modal then self.book:open(nil) end
	else self.book:step() end
	-- They have found the sheet of paper. Nobody mentions it again.
	if ctx.modal=="Card" then ctx.taught.card=true end
	local tell=ctx.settings.tell==true
	if tell or self.telling then self.warning:step(dt) end
	self.telling=tell
	local touch=ctx.mode()=="Touch"
	local struggling=not p.fatalAt and s.phase=="Active" and p.life=="Grabbed" and (p.struggle or 0)>0 and not ctx.stale and not s.paused
	local cinematic=(ctx.biteCamera or p.fatalAt or p.death) and s.phase=="Active" and not (p.rejoining or s.paused or ctx.stale)
	fight(self,struggling,touch)
	if cinematic or ctx.intro==true and not ctx.modal then
		-- A bite interrupts reading. Close the page so hidden buttons
		-- cannot consume input, and restore movement as soon as it ends.
		if cinematic and ctx.modal then self.book:open(nil) end
		self.rail:step(nil)
		self.field.Visible=false
		for _,line in self.lines do line:clear() end
		self.sight=0
		self.dot.Visible=false
		if touch and struggling then self.touch:step() elseif self.touch.frame then self.touch.frame.Visible=false end
		self.lastChecks=0
		return
	end
	self.field.Visible=true
	if ctx.stamina and not self.stamina then self.stamina=require(script.Parent.StaminaLine).new(ctx,self.field) end
	if self.stamina then self.stamina:step(dt) end
	local w,h=ctx.gui.AbsoluteSize.X,ctx.gui.AbsoluteSize.Y
	local practice=s.phase=="Lobby" and p.practice and not ctx.modal
	local live=s.phase=="Active" and not ctx.modal
	local steady=live and not ctx.stale and not s.paused
	self.lastChecks-=dt
	local input,f=ctx.input,ctx.focus
	-- Cover the first stroke before the pane updates, then follow the writing
	-- even after the handle disappears or a different player finishes the wipe.
	local hand=ctx.haulView and ctx.haulView.held
	-- The receiver stays in the hand at the ear. Stop the hint on that
	-- frame, without waiting for the next lesson check or its fade.
	local listening=hand and hand.id=="Handset" and hand.at==1 or false
	if self.listening~=listening then
		self.listening,self.lastChecks=listening,0
		if listening and self.lesson.shown=="hurry" then self.lesson:clear() end
	end
	local mirror=steady and p.life=="Up" and (ctx.readingMirror or hand and hand.id and hand.id:match("^Wipe[1-4]$")) or false
	if self.mirror~=mirror then self.mirror,self.lastChecks=mirror,0 end
	if stirred(self,f and (f.part or f.kind) or false,f and f.label or false,p.life,p.hide or false,p.hand or false,p.selected,p.drag or false,
		p.hold or false,ctx.localHold or false,input and input.held or false,input and input.charge or false,ctx.preview or false,
		touch,w,h,ctx.settings.scale,ctx.settings.lefty or false,ctx.modal or false,ctx.stale or false,s.paused or false,
		p.belt[1] or "",p.belt[2] or "",s.grid and s.grid.vote or false,self.soundUntil or 0,s.serial or 0,f and f.idle or false,f and f.says or false,
		p.hunted or false,p.crouch or false) then self.lastChecks=0 end
	if self.lastChecks<=0 then
		self.lastChecks=.07
		self.claim=if practice and s.counter then require(script.Parent.IssuePages).summary(ctx).warning else nil
		local ch=ctx.player.Character
		local root=ch and ch:FindFirstChild("HumanoidRootPart")
		self.rail:step(if live then root else nil)
		if touch or self.touch.frame.Visible then self.touch:step() end
		compose(self,s,p,now,practice,steady)
	end
	local clock=os.clock()
	local small=h<480
	-- Briefly widen the sight on input. Only actual holds drive the ring.
	local cue=ctx.pressCue
	if cue and (not live or ctx.stale or s.paused or not p.connected or p.rejoining or p.life~="Up"
		or cue.session~=p.session or cue.epoch~=s.epoch or cue.mode~=ctx.mode()
		or (cue.frames<=0 and clock>=cue.untilAt)) then
		ctx.pressCue=nil
		cue=nil
	end
	if cue then cue.frames-=1 end

	local words,key,tired=self.words,self.wordKey,self.tired
	local refused=self.expiry and clock<self.expiry and self.line or nil
	if self.mirror and self.switchId and self.lineId==self.switchId then refused=nil end
	-- It is about the word that was there. As soon as that is another one it has gone.
	if refused and (not (steady or practice) or self.lineAt and (not f or f.part~=self.lineAt or self.lineFor and key and key~=self.lineFor)) then refused,self.expiry=nil,0 end
	-- Fade the handling lesson before the distance warning takes its place.
	local tooFar=self.line=="too far" and (refused or self.issue.alpha>0)
	if tooFar then self.lesson:say(nil) end
	self.issue:say(if tooFar and self.lesson.alpha>0 then nil else refused,self.lineId,.62)
	-- Adjacent grips share the fade so the visible verb follows the sight immediately.
	if words and f and f.kind=="Haul" and mark(f,"Beside") then key="Beside" end
	-- A key fading over a new refusal or a different action still looks usable.
	if self.actionKey and (refused or self.actionKey~=key or not self.keyed) then self.press:clear() end
	self.actionKey=if self.keyed and not refused then key else nil
	-- Nothing under the sight is as loud as the one line that keeps them alive, but for a door.
	local breathing=self.topic=="breath" and not (f and f.kind=="Hide")
	self.press:say(if refused then nil else words,key,if tired or breathing then .4 else nil)
	if steady and ORDERS[self.topic or ""] and self.lesson.want then ctx.ordered=clock end

	-- Someone kneeling over us turns the same ring we would.
	local hold=p.hold or ctx.localHold
	if hold and (hold.id=="Sign" or hold.haul) then hold=nil end
	if live and not hold and p.life=="Down" then
		for _,q in s.crew do
			if q.connected and q.hold and q.hold.revive==p.slot then hold=q.hold end
		end
	end
	ring(self,if live then hold else nil,now,dt)
	local usable=(steady or practice) and (words~=nil and not (ctx.atRail and not f) and p.life=="Up" and not ctx.preview or cue~=nil or hold~=nil and p.life=="Up")
	if self.sight~=(if usable then 1 else 0) then
		self.sight+=math.clamp((if usable then 1 else 0)-self.sight,-dt/.15,dt/.12)
		self.dot.BackgroundTransparency=1-.85*self.sight
		self.dot.Visible=self.sight>0
	end
	if self.pressing~=(cue~=nil) then
		self.pressing=cue~=nil
		self.dot.Size=xy(if cue then 7 else 4,if cue then 7 else 4)
	end

	self.alert:say(if live or practice then heardAs(self,clock) else nil,self.soundUntil,.8)

	local scale=ctx.settings.scale
	local mid,half=w*.5,h*.5
	local lane=math.min(w-40,620)
	local under=math.floor(half)+(if small then 20 else 26)
	self.press:at(mid,under,lane)
	self.issue:at(mid,under,lane)
	local rowH=math.round(22*scale)
	if touch then
		-- Beside the buttons along the top edge, or under them in portrait.
		local tall=h>w and w<520
		local vote=self.touch.tabs and self.touch.tabs.Accept
		local reserve=if tall then 0 elseif vote and vote.Visible then 184 else 90
		local center=(w+(if ctx.settings.lefty then reserve else -reserve))*.5
		-- Never under the bar of the platform.
		local top=if tall then (if h<560 then 99 else 109) else U.top(ctx,50)
		if self.touch.small then
			self.press:at(116,h-94,lane)
			self.feed:at(w-75,h-94,if hold or self.feed.key=="recall" then math.floor(mid)-32 else w-130)
		elseif not tall and w<400 and reserve==184 then
			self.feed:at(if ctx.settings.lefty then w-92 else 92,6,w-192)
		elseif self.touch.across and w>=520 and h<219 and vote and vote.Visible then
			self.press:at(116,120,lane)
			self.feed:at(w-100,120,w-130)
		elseif self.touch.across and vote and vote.Visible then
			-- Share the strip under the grips with the vote by placing the verb above the sight.
			self.press:at(mid,58,lane)
			self.feed:at(mid,top,w-130)
		elseif self.touch.across and hold then
			self.press:at(mid-60,under,lane)
			self.feed:at(mid,top,math.floor(mid)-(if w>=520 then 36 else 28))
		else self.feed:at(center,top,w-reserve-24) end
		-- Dispatch is captioned under the crew line. Sounds go under that.
		local radio=ctx.voice and ctx.voice.line
		local said=radio and radio.t and radio.t.Visible and radio.py
		self.alert:at(center,if said then math.max(top+rowH*2,said+radio.t.Size.Y.Offset+4) else top+rowH*2,w-reserve-24)
		self.lesson:at(mid,under+rowH+6,lane)
		self.held:at(mid,under+rowH*2+12,lane)
	else
		-- The lowest two rows are the radio's, whether or not it is talking, so
		-- that nothing written here ever has to jump out of its way.
		local floor=h-(if small then 34 else 52)*math.max(1,scale)-rowH*2
		-- A long question grows upward, never down into them.
		local tall=math.max(rowH,if self.feed.t.Visible then self.feed.t.Size.Y.Offset else 0)
		self.feed:at(mid,math.floor(floor-tall+rowH),lane)
		local sounds=math.floor(floor-tall-rowH*.5)
		self.alert:at(mid,sounds,lane)
		-- Under the hands and whatever is in them. Nobody can read a word written across
		-- the thing it is about.
		local low=math.max(under+rowH+2,math.min(math.floor(h*.77),sounds-rowH-6))
		self.lesson:at(mid,low,lane)
		self.held:at(mid,low-rowH-8,lane)
	end
	-- With a note in front of them the buttons are away, and nobody makes room.
	local arrange=touch and (live or practice) and not ctx.reading and self.touch.readouts
	for _,line in self.lines do
		if touch and scale>1 and self.touch.small and (line==self.feed or line==self.press) then
			line:step(dt,{scale=1,contrast=ctx.settings.contrast})
		else line:step(dt,ctx.settings) end
		if not arrange then
			if line.fitted then line:resize(line.pixels,line.natural) end
			line:put(line.x,line.y)
		end
	end
	if arrange then self.touch:readouts(self.lines) end
	local guiding=ctx.settings.guidance==true
	if guiding and not self.guide and ctx.shared and ctx.world:GetAttribute("Detailed") then
		self.guide=require(script.Parent.FieldGuide).new(ctx,self.field,U,require(script.Parent.TypeFit))
	end
	if self.guide and (guiding or self.guided) then
		self.guided=guiding
		local patient
		if live and p.life=="Up" then
			for _,q in s.crew do
				if q.connected and q.life=="Down" and q.slot~=p.slot then patient=firstDown(s,q,patient) end
			end
		end
		self.guide:step(self,dt,live,patient)
	end
end
function HUD:destroy()
	self.book:open(nil)
	self.book.frame:Destroy()
	self.rail:destroy()
	self.warning:destroy()
	self.touch.frame:Destroy()
	self.strike:Destroy()
	self.field:Destroy()
end
return HUD
