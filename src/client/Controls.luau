-- Client intent, and their own feet until the server has answered. It owns locomotion limits,
-- holds, hits and transfers.
local Input = game:GetService("UserInputService")
local Bindings = require(script.Parent.ControlsBindings)
local Lamp = require(script.Parent.ControlsLamp)
local Preview = require(script.Parent.ControlsPreview)
local Focus = require(script.Parent.Focus)
local Controls = {}
Controls.__index = Controls

local DIRECTION = {PadUp = "Up", PadDown = "Down", PadRight = "Right", PadLeft = "Left"}
local FIELD = {PadUp = "Light", PadDown = "Drop", PadRight = "Radio", PadLeft = "Card"}
local MENU = {
	Vault = "Use", Use = "Use", Accept = "Accept", Crouch = "Cancel", Cancel = "Cancel",
	Card = "Card", Settings = "Settings", Radio = "Radio",
	Up = "Up", Left = "Left", Right = "Right", Down = "Down",
}
local THROWN = {Tin1 = true, Tin2 = true, Tin3 = true, Bowl = true}
local FITS = {Triangle = true, Square = true}
local TOOL = {Battery = {kind = "Panel", duration = 0.8}, Wedge = {kind = "Lever", duration = 0.6}}
local RADIO_DELAY = 0.28
-- A tap on the torch key switches it. Anything longer is a hand on the crank.
local WIND_DELAY = 0.22
-- Under tap to hold, only a tap holds. A press this long was somebody holding,
-- and letting go of it must never leave them to gasp or go on cranking.
local LONG = 0.5
local BLOW = 1/9
local LEAVE = 0.35
local BLOWS = {Use = true, Action = true, Vault = true, Breath = true}
-- A press a moment before there is anything to take is a press for it, as long as the
-- finger is still down when it comes into reach.
local EAGER = 0.6
-- And what was offered this long ago is still what they pressed for.
local FLICKER = 0.3
-- What takes less than this is begun by the press and finishes by itself, whatever the
-- eye and the finger do meanwhile. So a tap is enough for it, and that can have been and
-- gone for EARLY before there is anything there.
local SHORT, EARLY = 0.5, 0.35
-- A press while the hand is still on its way to the last thing is for the one after it.
local NEXT = 1
-- Somebody who gets into a locker with that thing coming hits the key until they are in.
-- That is not a wish to come out again.
local SHUT = 0.9
-- A tap at something that has to be held, and how long is long enough on something that
-- has no end to have learned it.
local TAPPED, STAYED = 0.3, 3
local SECOND = 0.4
local JUMP = Enum.HumanoidStateType.Jumping
local FLAT = Vector3.new(1, 0, 1)
-- What the feet do at the key, and what it is called in their row.
local FEET = {Sprint = "sprint", Crouch = "crouch"}

-- How long a finger is on a cap, there and back. BoardView draws it for as long.
Controls.Press = 0.46
Controls.Short, Controls.Shut = SHORT, SHUT

local function selected(me)
	local item = me.belt[me.selected]
	return if item == "" then nil else item
end

local function active(ctx)
	return ctx.state and ctx.me and ctx.state.phase == "Active" and ctx.me.connected
		and not ctx.state.paused and not ctx.me.rejoining
end

local function inBay(ctx)
	return ctx.state and ctx.state.phase=="Lobby" and ctx.me and ctx.me.practice==true
		and ctx.practice and ctx.state.practice~=nil
end

local function body(ctx)
	local model = ctx.player.Character
	return model and model:FindFirstChild("HumanoidRootPart")
end

-- Seconds of its out-breath still to come over this body, or none. The word
-- takes half a trip to get there, so this asks about the moment it arrives.
local HUSKS = {"Crawler", "Crawler2"}
local function covered(ctx)
	local root, rules = body(ctx), ctx.rules
	if not root or not workspace.GetServerTimeNow then return 0 end
	local ping = if ctx.player.GetNetworkPing then ctx.player:GetNetworkPing() else 0
	local best = 0
	for _, name in HUSKS do
		local model = ctx.world:FindFirstChild(name)
		local husk = model and model:FindFirstChild("Root")
		local began = husk and husk:GetAttribute("Breath")
		if not began or (husk.Position - root.Position).Magnitude > rules.Beside then continue end
		local since = workspace:GetServerTimeNow() + ping*0.5 - began
		best = math.max(best, rules.outLeft(since, husk:GetAttribute("Cycle") or 0, husk:GetAttribute("Out") or 0))
	end
	return best
end

function Controls.new(ctx)
	local self = setmetatable({
		ctx = ctx, focus = Focus.new(ctx), preview = Preview.new(ctx), down = {}, movement = {},
		oldMode = ctx.player.CameraMode, oldIcon = Input.MouseIconEnabled, oldMouse = Input.MouseBehavior,
	}, Controls)
	-- A modal button lets Roblox release the cursor even in first person.
	-- Keep one owner so hidden journal buttons cannot override field capture.
	local cursor = Instance.new("TextButton")
	cursor.Name, cursor.Size, cursor.Text = "FreeCursor", UDim2.fromOffset(0, 0), ""
	cursor.BackgroundTransparency, cursor.Active, cursor.Selectable = 1, false, false
	cursor.Parent = ctx.gui
	self.cursor = cursor
	-- What is left in this chest, as near to now as anybody can know it, and how
	-- much of its out-breath there is to let go under.
	ctx.air = function() return ctx.rules.airLeft(ctx.lungs or ctx.me, ctx.now()) end
	ctx.covered = function() return covered(ctx) end
	ctx.plain = function() self:plain() end
	self.lamps = Lamp.new(ctx, self.focus.rays)
	self.bindings = Bindings.new(self)
	-- On glass a cap can be touched where it is.
	if Input.TouchTapInWorld then
		self.taps = Input.TouchTapInWorld:Connect(function(point, busy) if not busy then self:tap(point) end end)
	end
	return self
end

local function climbing(ctx)
	return ctx.climb ~= nil and ctx.climb.on == true
end

-- There and back, and what the server and its next word may take on top of that.
local function patience(ctx)
	local ping = if ctx.player.GetNetworkPing then ctx.player:GetNetworkPing() else 0
	return math.clamp(0.25 + 1.5*ping, 0.3, 1)
end

-- A press of these two is so at once, here: how fast, how high the eyes are, how it sounds and
-- how the torch swings. The server hears of it half a trip later, together with the steps that
-- were taken by it, and it is the server that says what they were worth. Once it has had the
-- time to answer, its own row is what counts, whatever was pressed.
local function word(self, key, on)
	self.words = self.words or {}
	self.words[key] = {on = on, at = os.clock()}
	self.refused, self.apart = nil, nil
end

local function motion(self, key, on)
	if (self.movement[key] == true) == on then return end
	self.movement[key] = on
	if active(self.ctx) and self.ctx.send(key, if on then "On" else "Off") then word(self, key, on) end
end

-- What the server itself last said about it.
local function heard(self, field)
	local over = self.over
	if over and over.mine[field] ~= nil then return over.told[field] end
	return self.ctx.me[field]
end

-- Put the row back as it came. Whatever has been written there since is newer than both.
function Controls:plain()
	local over = self.over
	if not over then return end
	self.over = nil
	for field, mine in over.mine do
		if over.row[field] == mine then over.row[field] = over.told[field] end
	end
end

-- Everything that is drawn and heard of them reads the one row, so that is where it goes.
local function feet(self)
	self:plain()
	local ctx, words, legs = self.ctx, self.words, self.tired
	local me = ctx.me
	if not me then return end
	-- Out of breath here is out of breath, for everything that asks the row about it.
	if legs and (me.winded == true) ~= legs.winded then
		self.over = {row = me, told = {winded = me.winded}, mine = {winded = legs.winded}}
		me.winded = legs.winded
	end
	if not words then return end
	for key, field in FEET do
		local said = words[key]
		if not said then continue end
		local same = (me[field] == true) == said.on
		if os.clock() - said.at > patience(ctx) then
			words[key] = nil
			if key == "Sprint" and said.on and not same then self.refused = true end
		elseif not same and (not said.on or me.life == "Up" and not me.hide
			and (key == "Sprint" or ctx.rules.canCrouch(me, me.hold ~= nil and not me.hold.haul))) then
			local over = self.over or {row = me, told = {}, mine = {}}
			over.told[field], over.mine[field] = me[field], said.on
			self.over, me[field] = over, said.on
		end
	end
end

-- The HUD drops a key from a prompt once the hand knows it.
-- By the kind of thing, for the key beside the word, and by the word itself. After
-- enough of either there is no more need to print it. It is what has been done that
-- counts, and not what has been pressed.
local function used(ctx, kind, label)
	local uses = ctx.uses
	if not uses then uses = {} ctx.uses = uses end
	uses[kind] = (uses[kind] or 0) + 1
	if label then uses["=" .. label] = (uses["=" .. label] or 0) + 1 end
end

-- No press goes without an answer. If nothing else has one, the mark in the middle of the
-- screen opens for a moment, or there are three words where the last ones were.
local function blink(ctx)
	local mode = ctx.mode()
	if mode == "Touch" then return end
	ctx.pressCue = {epoch = ctx.state.epoch, session = ctx.me.session, mode = mode, frames = 2, untilAt = os.clock() + 0.05}
end
local function say(ctx, text)
	if ctx.hud and ctx.hud.refuse then ctx.hud:refuse(text) end
end

-- The lungs as they will be once the server has heard. It writes the same edge
-- from the same words a moment later, and from then on its own row is right.
local function lungs(self, on)
	local ctx = self.ctx
	local now = ctx.now()
	local row = ctx.lungs or ctx.me
	local was = ctx.me.airAt
	ctx.lungs = if on then {breath = true, air = ctx.rules.airLeft(row, now), airAt = now, airTo = 0}
		else ctx.rules.letGo(row, now, covered(ctx))
	self.lungs = {was = was, at = os.clock()}
end
local function exhaled(self)
	local ctx, trial = self.ctx, self.lungs
	if not trial then return end
	local ping = if ctx.player.GetNetworkPing then ctx.player:GetNetworkPing() else 0
	local told = ctx.me.airAt ~= trial.was and (ctx.me.breath == true) == (ctx.lungs.breath == true)
	if told or os.clock() - trial.at > math.clamp(0.45 + 2*ping, 0.5, 1.1) then self.lungs, ctx.lungs = nil, nil end
end

-- Breath and the dynamo answer in the hand that pressed the key. The local
-- flag is a guess until the server repeats it, and it never outlives a refusal
-- or a gasp.
local BODY = {Breath = {"localBreath", "breath"}, Wind = {"localWind", "winding"}}
local function bodily(self, key, on)
	if (self.movement[key] == true) == on then return end
	if on then motion(self, "Sprint", false) end
	if key == "Breath" and active(self.ctx) then lungs(self, on) end
	motion(self, key, on)
	self.ctx[BODY[key][1]] = on
	self.body = self.body or {}
	self.body[key] = if on then {at = os.clock()} else nil
end

local function followBody(self)
	local ctx, me = self.ctx, self.ctx.me
	exhaled(self)
	for key, names in BODY do
		local trial = self.body and self.body[key]
		if not trial then continue end
		local confirmed = me[names[2]] == true
		if confirmed then trial.seen = true end
		if trial.seen and not confirmed then
			-- The air ran out or the crank reached its stop. The key is still
			-- down, but only a fresh press starts it again.
			self.movement[key], self.body[key] = false, nil
			ctx[names[1]] = false
		else
			local ping = if ctx.player.GetNetworkPing then ctx.player:GetNetworkPing() else 0
			local expired = os.clock() - trial.at >= math.clamp(0.45 + 2*ping, 0.5, 1.1)
			if not confirmed and expired then
				-- Send Off too in case a late On is still in flight.
				bodily(self, key, false)
			else
				ctx[names[1]] = true
			end
		end
	end
end

local function alone(ctx)
	local count = 0
	for _, other in ctx.state.crew do
		if other.connected then count += 1 end
	end
	return count <= 1
end

-- Hands on the jaw. Extra blows inside a ninth of a second are a tremble, and
-- the server bucket has to keep room for the release that follows.
local function struggle(self)
	local ctx, now = self.ctx, os.clock()
	if (ctx.me.struggle or 0) <= 0 or now - (self.struck or -1) < BLOW then return end
	self.struck = now
	if ctx.send("Struggle") then ctx.blowAt = now end
end

-- Flat on the floor with others about, a fist on the plates calls it over.
local function bang(self)
	local ctx, now = self.ctx, os.clock()
	if alone(ctx) or now - (self.struck or -math.huge) < ctx.rules.BangAgain then return end
	self.struck = now
	if ctx.send("Struggle") then used(ctx, "Bang") end
end

local function leave(self)
	self.leaving = nil
	self.ctx.send("Hide", "Off")
end

-- The run key is a hurry for as long as there is a hand on something.
local function hurry(self, on)
	self.hurried = on
	local view = self.ctx.haulView
	if view then view:hurry(on) end
end
-- The hand is off it. Whoever still has the key down is running again.
local function onward(self, held)
	self.hurried = false
	-- In the lift somebody who has tapped to run is still running. In the building that
	-- would be heard, and there it is for them to say.
	if held.ran then self.movement.Sprint, self.again = true, true end
	for _, edge in self.down do
		if edge.key ~= "Sprint" or not edge.hurry then continue end
		edge.hurry = nil
		if edge.latch then edge.key = nil continue end
		if active(self.ctx) and self.ctx.me.life == "Up" and not self.ctx.me.hide then
			motion(self, "Sprint", true)
			self.again = true
		end
	end
end

-- That is done, and the hand is only still on it.
local function over(ctx)
	local view = ctx.haulView
	return view ~= nil and view.over ~= nil and view:over()
end
-- A pin, a lever, a leaf of the gate: from one end to the other in less than SHORT.
local function brief(ctx)
	local row = ctx.haulView and ctx.haulView.held
	local state = row and row.state
	if not state or state.done or state.stroke or state.kind ~= "Slide" then return false end
	local pace = if state.rush then state.fast else state.slow
	return pace ~= nil and pace * SHORT > 1
end
local function learned(self)
	local ctx, held = self.ctx, self.held
	local view = ctx.haulView
	if held.counted or not view then return end
	local done = over(ctx) or view.spent ~= nil and held.part ~= nil and view:spent(held.part)
	if not done and view.work then
		local kind, _, since = view:work()
		-- Another hand can finish the mechanism and remove this grip before key-up.
		done = (kind == "Wheel" or kind == "Dial" or held.part and held.part.Parent and held.part:GetAttribute("Stroke") == true)
			and since ~= nil and since >= STAYED
	end
	if not done then return end
	held.counted = true
	used(ctx, "Haul", held.label)
end

local function releaseHold(self, cancel, keepCue)
	local held = self.held
	if not held then return end
	if held.haul then
		self.held = nil
		if self.ctx.haulView then self.ctx.haulView:release() end
		if cancel ~= "now" then onward(self, held) else self.hurried = false end
		return
	end
	if cancel and active(self.ctx) then
		self.released = held.seq
		self.ctx.send("Release", held.id)
	end
	if not keepCue then self.ctx.pressCue = nil end
	self.held, self.ctx.localHold = nil, nil
	if cancel == "now" then return end
	-- Whoever came at a run and never lifted that key is running again.
	if held.ran then self.movement.Sprint, self.again = true, true end
	for _, edge in self.down do if edge.key == "Sprint" and not edge.latch then self.again = true end end
end

local function begin(self, key, intent, target, duration, mustHold)
	local ctx = self.ctx
	local id = target.id
	if duration > 0 then
		local now = ctx.now()
		self.held = {
			id = id, key = key, part = target.part,
			latch = ctx.settings.latch and not mustHold, deadline = now + duration,
			start = now, serial = ctx.state.serial, kind = target.kind, label = target.label,
			auto = duration < SHORT and not mustHold,
			ran = ctx.settings.latch and self.movement.Sprint == true,
		}
		local assisting = intent == "Use" and target.life == "Down" and not ctx.me.hand
		ctx.localHold = {
			id = id, hold = duration, start = now, finish = now + duration,
			revive = if assisting then tonumber(target.key) else nil,
			medkit = if assisting then ctx.me.medkit else nil,
		}
		motion(self, "Sprint", false)
	end
	local expected = if intent == "Action" then ctx.me.hand or selected(ctx.me) or "" else nil
	local seq = ctx.send(intent, id, expected, target.revision)
	if seq and duration <= 0 and target.kind and not target.idle then used(ctx, target.kind, target.label) end
	if seq and duration > 0 then self.held.seq = seq blink(ctx) end
end

local function endAim(self, commit)
	local charge = self.charge
	if not charge then return end
	self.preview:clear()
	self.charge = nil
	local ctx = self.ctx
	if charge.practice then
		if commit and inBay(ctx) and ctx.me.practiceTin and not ctx.modal then
			ctx.send("Practice","Throw",nil,ctx.state.practice.revision)
		end
		return
	end
	if not commit or not active(ctx) or ctx.modal or ctx.me.life ~= "Up" then return end
	if (ctx.me.hand or selected(ctx.me)) ~= charge.id then return end
	if charge.key == "Drop" and charge.belt and os.clock() - charge.started < 0.5 then
		-- What is in a pocket is not lost by a slip of a finger.
		say(ctx, "keep holding")
		return
	end
	local seq=ctx.send(charge.key, "", charge.id)
	if seq then used(ctx, if charge.key=="Drop" then "Drop" else "Throw") end
	local row=ctx.state.cargo and ctx.state.cargo[charge.id]
	if seq and charge.key=="Action" and ctx.me.hand==charge.id and not ctx.settings.reduced
		and row and row.prop and row.state=="Hand" and row.slot==ctx.me.slot then
		ctx.castCue={id=charge.id,generation=row.generation,age=0}
	end
end

local function neutral(self)
	if self.ctx.deadReceiver then self.ctx.deadReceiver:pad(false) end
	releaseHold(self, "now")
	if self.tapping then self:lift(true) end
	self.ctx.pressCue = nil
	self.ctx.castCue = nil
	endAim(self, false)
	self.radio, self.light, self.eager, self.offered, self.again = nil, nil, nil, nil, nil
	motion(self, "Sprint", false)
	motion(self, "Crouch", false)
	bodily(self, "Breath", false)
	bodily(self, "Wind", false)
	self.ctx.focus, self.ctx.shoveWindup = nil, nil
end

-- Device loss, text input, reset and the system menu are all cancellation edges.
function Controls:interrupt()
	if self.bindings and self.bindings.recenter then self.bindings:recenter() end
	local ctx = self.ctx
	-- The thumb on Release is watching for a tap outside the ordinary down list.
	local touch = ctx.hud and ctx.hud.touch
	if type(touch) == "table" and rawget(touch, "rolling") then
		touch.rolling = nil
		touch.prints.Use.Visible = false
	end
	local held = self.held
	-- A signature starts on the client before the server reports a hold.
	-- Use the ordinary book release to stop touch and hardware alike.
	local signing = ctx.hud and ctx.hud.book and ctx.hud.book.signing
	if signing then ctx.hud:nav("Use", false) end
	neutral(self)
	self.lungs, ctx.lungs = nil, nil
	self:plain()
	local remote = active(ctx) and ctx.me.hold and ctx.me.hold.id
	if remote and (not held or held.id ~= remote) and not (signing and remote == "Sign") then
		ctx.send("Release", remote)
	end
	table.clear(self.down)
end

local function setModal(self)
	local ctx = self.ctx
	if self.modal == ctx.modal then return end
	if self.modal and active(ctx) and ctx.me.hold and ctx.me.hold.id == "Sign" then
		ctx.send("Release", "Sign")
	end
	-- Leave held hardware occupied until release, but retire its old
	-- field intent. A selector can rebind that intent to another button.
	-- But for the run key of somebody who is falling. The page they are given is under the
	-- black, they never see it, and they are on their feet again before they would let go.
	local falling = ctx.climb ~= nil and (ctx.climb.on or ctx.climb.fell)
	for _,edge in self.down do if not (falling and edge.key == "Sprint" and not edge.latch) then edge.key=nil end end
	self.modal = ctx.modal
	if self.modal ~= "Panel" then self.panel = nil end
	neutral(self)
end

local function quickPing(ctx)
	local f = ctx.focus
	local id = "Here"
	if ctx.me.life ~= "Up" or (f and f.kind == "Crew" and f.life ~= "Up") then
		id = "Help"
	elseif f and f.kind == "Panel" then
		id = "Power"
	elseif f and (f.kind == "Pickup" or f.kind == "Socket") then
		id = "Carry"
	end
	ctx.send("Ping", id, if f and f.kind == "Panel" then f.room or f.key else nil)
end

-- A finger on one cap of the board on the wall. There is no page. The word goes
-- as the hand leaves, and everything else is what the building does about it.
local function strike(self, f)
	local ctx, now = self.ctx, os.clock()
	if self.tappedAt and now - self.tappedAt < Controls.Press then return end
	self.tappedAt = now
	local hold = {id = f.id, start = ctx.now(), finish = ctx.now() + Controls.Press, hold = Controls.Press, haul = true, cap = f.cap}
	ctx.localHold, self.tapping = hold, hold
	ctx.capCue = {part = f.part, cap = f.cap, at = now, dead = f.idle == true}
	if f.idle then
		if ctx.hud.refuse then ctx.hud:refuse("no power here yet") end
		return
	end
	ctx.send("Power", f.id, f.room, f.revision)
end
function Controls:lift(now)
	local hold = self.tapping
	if not hold or not now and self.ctx.localHold == hold and self.ctx.now() < hold.finish then return end
	self.tapping = nil
	if self.ctx.localHold == hold then self.ctx.localHold = nil end
end

-- A thumb straight on the board, wherever the eye happens to be.
function Controls:tap(point: Vector2)
	local ctx = self.ctx
	local me, root, camera = ctx.me, body(ctx), workspace.CurrentCamera
	if not active(ctx) or ctx.mode() ~= "Touch" or not ctx.state.night or ctx.stale or ctx.modal or me.life ~= "Up" or me.hide or me.hand
		or ctx.reading or me.drag or me.hold or self.held or not root or not camera then return end
	local f = ctx.focus
	if not f or not f.cap or not f.part.Parent or not self.focus:near(root, f.part) then return end
	local ray = camera:ViewportPointToRay(point.X, point.Y)
	local n = Focus.cap(f.part.CFrame, ray.Origin, ray.Direction)
	if n then strike(self, {id = f.id, part = f.part, cap = n, room = "L0" .. n, revision = f.revision, idle = f.idle}) end
end

local function openFieldPage(self, page)
	local ctx=self.ctx
	if self.held or ctx.me.hold or self.charge then
		if ctx.hud.refuse then ctx.hud:refuse("hands full") end
		return
	end
	ctx.hud:open(page)
	setModal(self)
end

-- A slow render must not turn a completed radio hold into a quick ping.
local function finishRadio(self)
	local started=self.radio
	self.radio=nil
	if os.clock()-started>=RADIO_DELAY then openFieldPage(self,"Radio")
	else quickPing(self.ctx) end
end

local function sameTarget(shown, fresh)
	return shown and fresh and shown.part==fresh.part and shown.id==fresh.id and shown.kind==fresh.kind
		and not shown.idle and not fresh.idle and shown.life==fresh.life and shown.revision==fresh.revision and shown.trade==fresh.trade
		and shown.item==fresh.item and shown.actionOnly==fresh.actionOnly
end

local function aim(self, key, item)
	self.ctx.castCue=nil
	self.charge = {
		key = key, id = item, started = os.clock(), belt = not self.ctx.me.hand,
		latch = key == "Action" and self.ctx.settings.latch,
	}
end

local function action(self, f)
	local ctx = self.ctx
	local me = ctx.me
	local item = selected(me)
	if me.hand then
		local load=ctx.state.cargo and ctx.state.cargo[me.hand]
		if THROWN[me.hand] or (load and load.prop) then aim(self, "Action", me.hand) end
	elseif item == "Decoy" then
		aim(self, "Action", item)
	elseif TOOL[item] then
		if f and f.kind == TOOL[item].kind then
			begin(self, "Action", "Action", f, TOOL[item].duration)
		else
			ctx.send("Action", "", item)
		end
	elseif item then
		ctx.send("Action", "", item)
	elseif f and f.kind == "Crew" and f.actionOnly and f.life == "Up" then
		-- Only an explicit second action at a consenting, standing friend can nudge.
		begin(self, "Action", "Action", f, f.hold, true)
	elseif ctx.state.night then
		-- There is no shoving that. An arm in the air only puts the torch out for a moment,
		-- and the answer to it was "too late", to somebody who had clicked at a drawer from a
		-- step too far off.
		blink(ctx)
	else
		-- Begin raising the empty hand. A hit or a cooldown still requires the server.
		if not ctx.stale and not ctx.shoveWindup and (me.shoveUntil or 0) <= ctx.now() then
			ctx.shoveWindup = 0
			if ctx.audio then ctx.audio:cuff() end
		end
		ctx.send("Action", "", "")
	end
end

-- With a word under the sight and nothing in the hand the left button is E, and so is a
-- trigger. A fuse out of a pocket is no use for anything but its own hole, and that is in
-- the hand or not. On glass every button says what it does.
local function meant(ctx, key, f)
	if key ~= "Action" or not f or f.actionOnly then return key end
	local me = ctx.me
	if me.hand then return if f.kind == "Haul" and f.key == me.hand then "Use" else key end
	local item = selected(me)
	if item and not FITS[item] or ctx.mode() == "Touch" and f.kind ~= "Haul" then return key end
	return "Use"
end

-- What a press is for. It is what is there now, or else the word that was there a moment
-- ago: that is what they pressed for, and only the eye has gone on.
local function wanted(self, shown, fresh, root)
	if fresh then return fresh end
	local offered = self.offered
	local f = shown or offered and os.clock() - offered.at <= FLICKER and offered.f or nil
	local part = f and f.part
	if not part or not part.Parent or f.trade or f.idle or f.kind == "Crew" or part:GetAttribute("Kind") ~= f.kind
		or f.kind == "Arm" and not Focus.canArm(self.ctx.state)
		or Focus.unavailable(self.ctx, part) or part:GetAttribute("Blocked") or Focus.gateWait(self.ctx, part)
		or not self.focus:near(root, part) then return nil end
	return f
end
-- Somebody on their feet is given nothing, and asked for nothing, by a press that came
-- before the word for it had been read.
local function private(f)
	return f.kind == "Crew" and f.life ~= "Down"
end

-- What drops half a ton of gate on nobody is never what a finger falls on by accident. That
-- word has to have been there for long enough to be read, and the press waits for it. So does
-- something to pick up, if an eye only goes over it on its way back to what the hand has just
-- let go of. A locker never waits.
local READ = 0.4
local function unread(self, f)
	if not f or not f.part then return false end
	if not f.part.Parent then return true end
	if self.word and self.word.part == f.part and os.clock() - self.word.at >= READ then return false end
	if f.part:GetAttribute("Grave") == true then return true end
	local view, root = self.ctx.haulView, body(self.ctx)
	local left = f.kind == "Pickup" and view and view.left and view:left()
	return left and left.Parent ~= nil and root ~= nil and (left.Position - root.Position).Magnitude <= self.ctx.rules.Reach
end
-- And if it is a thing to get hold of. If the word was on the screen it takes, whatever
-- the eye has done since. If it comes up just now, it takes as well.
local function grip(self, shown, fresh, root)
	local ctx = self.ctx
	local offered = self.offered
	local f = shown
	if not f and offered and os.clock() - offered.at <= FLICKER then f = offered.f end
	if not f or f.idle then f = fresh end
	local part = f and f.kind == "Haul" and f.part
	if not part or unread(self, f) then return nil end
	if Focus.liftGate(part) and (not self.focus:inCar(root) or Focus.gateWait(ctx, part)) then return nil end
	if part:GetAttribute("Kind") ~= "Haul" or Focus.unavailable(ctx, part) or part:GetAttribute("Blocked")
		or (part.Position - root.Position).Magnitude > ctx.rules.Reach + 1 then return nil end
	return f
end

-- The thumb gets the same brief grace period as a key, but only
-- while the remembered target can still accept that press.
function Controls:canRemember(f)
	local root = body(self.ctx)
	if not root then return false end
	if f.kind == "Haul" then return grip(self, f, nil, root) ~= nil end
	return wanted(self, f, nil, root) ~= nil
end

function Controls:travelling()
	local move = self.hum and self.hum.MoveDirection
	return move ~= nil and move.Magnitude > 0.1
end

local function practice(self,key,contact)
	local ctx=self.ctx
	local state=ctx.state.practice
	if key=="Cancel" and self.charge then
		endAim(self,false)
	elseif key=="Cancel" or key=="Card" then
		neutral(self)
		ctx.send("Practice","Exit")
	elseif key=="Ready" or key=="Accept" then
		neutral(self)
		ctx.send("Practice","Ready")
	elseif key=="Drop" and ctx.me.practiceTin then
		endAim(self,false)
		ctx.send("Practice","Drop",nil,state.revision)
	elseif key=="Action" and ctx.me.practiceTin then
		if self.charge then
			if self.charge.latch then
				-- A second touch can still be cancelled before lift.
				if contact then self.charge.latch=false else endAim(self,true) end
			end
		else
			aim(self,"Action","Tin1")
			self.charge.practice=true
		end
	elseif key=="Use" and not self.charge then
		local f=ctx.practice:scan(body(ctx),workspace.CurrentCamera)
		if f and f.usable and not ctx.me.practiceTin then ctx.send("Practice",f.id,nil,f.revision) end
	elseif key=="Radio" then
		ctx.send("Practice","Ping",nil,state.revision)
	end
end

-- again is the edge of a press that was too soon. It is still the same finger, and
-- whoever is watching for it to lift knows it by its edge.
function Controls:press(raw: string, contact: InputObject?, again: any?)
	local ctx = self.ctx
	if not ctx.state or not ctx.me or not self.bindings or self.bindings:blocked() or self.down[raw] then return end
	if ctx.stale and not ctx.modal then return end
	setModal(self)
	local digit = raw:match("^Key(%d)$")
	if digit then
		-- Dialling closes the page under the finger, so there may be no release
		-- to wait for. Leave nothing held behind it.
		if ctx.modal == "Panel" and ctx.hud.dial and ctx.hud:dial(tonumber(digit)) then
			self.dialled = os.clock()
			setModal(self)
		end
		return
	end
	if self.dialled and (raw == "Slot1" or raw == "Slot2") and os.clock() - self.dialled < 0.3 then return end
	local edge = again or {modal = ctx.modal, at = os.clock()}
	self.down[raw] = edge
	if ctx.modal then
		edge.nav = DIRECTION[raw] or MENU[raw]
		if raw == "Ready" then edge.nav = if ctx.modal == "Lobby" then "Ready" else "Use" end
		if edge.nav then ctx.hud:nav(edge.nav, true) end
		return
	end
	-- A held page is put away with a touch, E, the left button, Q, or X, B and a trigger.
	-- That is all the press does, whatever is behind the paper and whatever the keys have
	-- been changed to, and even while the page is still coming up.
	if ctx.reading and ctx.me.life == "Up" and (contact or raw == "Use" or raw == "Action"
		or raw == (if ctx.mode() == "Gamepad" then "Crouch" else "Cancel")) then
		local note = ctx.noteView
		if note and note.lower then note:lower() end
		return
	end
	-- Hardware defaults navigate every menu. In the field retain the
	-- resolved action on the press edge so release cannot switch jobs.
	local key = FIELD[raw] or raw
	if ctx.keys then key=ctx.keys:resolve(ctx.mode(),key) end
	if key == "CameraLock" then
		if ctx.mode() == "Keyboard" and not ctx.intro and not ctx.me.death and not ctx.me.fatalAt
			and (active(ctx) or inBay(ctx)) then
			self.mouseUnlocked = not self.mouseUnlocked
		end
		return
	end
	if inBay(ctx) then
		edge.practice=true
		edge.key=key
		practice(self,edge.key,contact)
		return
	end
	if not active(ctx) then return end
	local me = ctx.me
	if me.death then
		local set=ctx.deadReceiver
		if raw=="Use" and ctx.mode()=="Keyboard" and set and set.button and set.button.Visible then
			-- E belongs to the set while its word is there, whatever else they have put on it.
			-- DeadSetView listens for it too. The second of the two is not heard. The left
			-- button still goes round the helmets.
			edge.receiver=set
			set:pad(true)
			return
		elseif key=="Use" or key=="Action" then
			ctx.nextHelmet=true
		elseif key=="Drag" and ctx.mode()=="Gamepad" and ctx.deadReceiver then
			edge.receiver=ctx.deadReceiver
			edge.receiver:pad(true)
		end
		return
	end
	if me.fatalAt then return end
	edge.key = key
	if key == "Cancel" then
		neutral(self)
		if me.hide then leave(self) else ctx.send("Cancel") end
		return
	elseif key == "Radio" then
		-- There is nobody else on the channel. Ask the one voice that is.
		if alone(ctx) then
			if me.life == "Up" and ctx.send("Ask") then used(ctx, "Ask") end
		else self.radio = os.clock() end
		return
	elseif key == "Card" then
		openFieldPage(self,key)
		return
	elseif key == "Settings" then
		ctx.hud:open(key)
		setModal(self)
		return
	elseif key == "Light" then
		-- Under tap to hold, the next tap takes the hand off the crank.
		if self.movement.Wind then
			bodily(self, "Wind", false)
			edge.key = nil
		elseif not me.hide then self.light = os.clock() end
		return
	end
	if me.life == "Grabbed" then
		if BLOWS[key] then
			edge.key = nil
			struggle(self)
		end
		return
	end
	if me.life == "Down" and (key == "Use" or key == "Action") then
		edge.key = nil
		bang(self)
		return
	end
	if me.life ~= "Up" then return end
	if key == "Wind" then
		edge.latch = ctx.settings.latch
		bodily(self, "Wind", not (edge.latch and self.movement.Wind))
		return
	end
	-- A rail underfoot wins only while the body is already going over it.
	if key == "Breath" or key == "Vault" and (me.hide or not ctx.atRail or not self:travelling()) then
		if climbing(ctx) then return end
		-- A quick breath tap leaves the stick thumb free to look round.
		local working = self.held and self.held.haul and ctx.mode() == "Gamepad"
		edge.breath, edge.latch = true, ctx.settings.latch or working
		bodily(self, "Breath", not (edge.latch and self.movement.Breath))
		return
	end
	if me.hide then
		if key == "Use" then
			edge.key = nil
			if os.clock() - (self.shutAt or -math.huge) >= SHUT then leave(self) end
		end
		return
	end
	if self.held and self.held.haul and over(ctx) then
		-- That one is done. This is for the next.
		learned(self)
		releaseHold(self)
	end
	if key == "Action" then edge.item = me.hand or selected(me) end
	if self.held and self.held.auto then
		-- The hand is on its way for a moment yet. Whoever hammers on the same thing has
		-- been heard, and anything else is what they do next.
		local grab = key == "Use" or key == "Action"
		local there = ctx.focus
		if not (grab and (not there or there.id == self.held.id)) and not (key == "Sprint" and not ctx.settings.latch) then
			self.eager = {raw = raw, edge = edge, contact = contact, at = os.clock(), next = true, any = not grab}
		end
		return
	end
	-- Their release went first, even if the old grip is still on the screen.
	local hold = me.hold
	if hold and hold.seq and self.released and hold.seq <= self.released then hold = nil end
	if key == "Sprint" or key == "Crouch" then
		local hauling = self.held and self.held.haul or hold and hold.haul
		if (self.held or hold) and not hauling then return end
		-- With a hand on something it is that which hurries, and not the feet.
		if key == "Sprint" and self.held then
			edge.hurry, edge.latch = true, ctx.settings.latch
			hurry(self, not (edge.latch and self.hurried))
			return
		end
		if key == "Sprint" then
			bodily(self, "Breath", false)
			bodily(self, "Wind", false)
		end
		-- Low and the breath are one thumb on a pad, and whoever is hunted needs the two of them.
		local thumb = key == "Crouch" and ctx.mode() == "Gamepad" and (not ctx.keys or ctx.keys:gripTap("Crouch"))
		edge.latch = ctx.settings.latch or thumb
		motion(self, if key == "Sprint" then "Crouch" else "Sprint", false)
		motion(self, key, not (edge.latch and self.movement[key]))
		return
	end
	if self.held then
		-- Tapping at a thing that is still going home by itself is as good as holding it.
		if self.held.till and self.held.key == key then self.held.till = nil
		elseif self.held.latch and self.held.key == key then releaseHold(self, true) end
		return
	end
	if self.charge then
		if self.charge.latch and self.charge.key == key then self.charge.latch = false end
		return
	end
	if hold and not hold.haul then return end
	-- On the way down any key is for getting on with it, and for nothing that is there.
	if ctx.intro == true then edge.key = nil return end
	local root, camera = body(ctx), workspace.CurrentCamera
	if not root or not camera then return end
	if me.hand == "Band" and climbing(ctx) and (key == "Use" and self.bandAt ~= nil and os.clock() - self.bandAt > SECOND or key == "Action" or key == "Drop") then
		-- Nobody lines this one up. Whatever they hit first throws it, now. The one key
		-- it does not hang on is the one they were hammering to get it out.
		edge.key = nil
		if ctx.send("Action", "", me.hand) then used(ctx, "Throw") end
		return
	end
	local shown = ctx.focus
	local fresh = self.focus:scan(root, camera)
	ctx.focus = fresh
	if fresh and fresh.idle and (key == "Use" or key == "Action") then
		if fresh.kind == "Haul" then return end
		if fresh.kind == "Arm" and (ctx.state.lift.starterWait or ctx.state.lift.barred) then return end
	end
	local f = wanted(self, shown, fresh, root)
	if unread(self, f) then shown, f = nil, nil end
	local item = selected(me)
	local bare = key == "Action" and not me.hand and (not item or FITS[item])
	if key == "Use" or bare then
		-- Nobody is going to press twice for one thing.
		self.eager = if f or again then nil else {raw = raw, edge = edge, contact = contact, at = os.clock()}
	end
	local thing = ctx.haulView and not me.drag and (key == "Use" or bare or key == "Action" and not item) and grip(self, shown, f, root)
	if thing and not (me.hand and ctx.rules.needsFreeHands(thing.kind, thing.life, thing.key, me.hand)) then
		-- Somebody who comes to it at a run has the key down already.
		local rushing = false
		for _, other in self.down do
			if other.key == "Sprint" and not other.latch then rushing = true end
		end
		local took, soon = ctx.haulView:press(thing.part, rushing, contact)
		if took then
			-- A thumb that is wanted for looking round taps to hold. A wheel with numbers on
			-- goes by taps, so there a tap is a click and nothing else.
			local tap = ctx.mode() == "Gamepad" and (if ctx.keys then ctx.keys:gripTap(key) else raw == "Use")
			self.held = {id = thing.id, key = key, finger = contact ~= nil, haul = true, kind = "Haul", part = thing.part, label = thing.label,
				latch = (ctx.settings.latch or tap) and thing.part:GetAttribute("Detents") == nil,
				ran = climbing(ctx) and ctx.settings.latch and self.movement.Sprint == true}
			self.hurried, self.eager, self.again = rushing, nil, nil
			for _, other in self.down do if other.key == "Sprint" and not other.latch then other.hurry = true end end
			motion(self, "Sprint", false)
			ctx.focus = nil
		elseif soon and (again or edge.at + EAGER > os.clock()) then
			self.eager = {raw = raw, edge = edge, contact = contact, at = edge.at, why = "someone has it"}
		else
			edge.key = nil
			blink(ctx)
		end
		return
	end
	local use = meant(ctx, key, f)
	-- A hand in an open drawer finds that there is nothing in it.
	local empty = if not f and (key == "Use" or bare) and not me.drag and self.focus.empty then self.focus:empty(root, camera) else nil
	if key == "Drag" and me.drag then
		ctx.send("Drag", "Crew" .. me.drag, "Unclip", me.dragToken)
	elseif me.drag then
		edge.key = nil
		say(ctx, "hands full")
	elseif (use == "Use" or key == "Drag") and f and me.hand and ctx.rules.needsFreeHands(f.kind, f.life, f.key, me.hand) then
		edge.key = nil
		-- The one thing there that is asking for what they have in their hands.
		if use == "Use" and f.part:GetAttribute("Sets") == true then
			if ctx.send("Drop", "", me.hand) then used(ctx, "Drop") end
		else say(ctx, "hands full") end
	elseif use == "Use" and f and private(f) and not sameTarget(shown, f) then
		-- It came up under the finger, and nobody has read it. Not even a second quick tap
		-- is for it, until it has been on the screen.
		ctx.focus = shown
		edge.key = nil
		blink(ctx)
	elseif use == "Use" and f and not f.actionOnly then
		if f.trade then
			-- A packet or change of aim between the prompt and the press
			-- cannot turn an ordinary interaction into an exchange.
			if shown.exact == f.exact then
				ctx.send(f.trade, f.id, f.item, f.revision)
				used(ctx, f.kind)
			else
				edge.key=nil
				blink(ctx)
			end
		elseif f.kind == "Panel" then
			if f.cap then
				-- What was asked for is the word that was on the screen, not where the
				-- eye had got to by the time the finger came down.
				edge.key = nil
				strike(self, if shown and shown.cap then shown else f)
				return
			end
			self.panel = f.part
			used(ctx, "Panel")
			ctx.hud:open("Panel", f.id)
			setModal(self)
		else
			if ctx.haulView and ctx.haulView.tail then
				-- The last thing is not home yet at the other end, and it takes nothing new
				-- until it is.
				self.eager = {raw = raw, edge = edge, contact = contact, at = os.clock(), next = true}
			else begin(self, key, "Use", f, f.hold) end
		end
	elseif key == "Use" or bare and empty then
		if empty then say(ctx, empty) else blink(ctx) end
	elseif key == "Action" then
		action(self, f)
	elseif key == "Drop" then
		local load = me.hand or item
		if load then aim(self, "Drop", load) else say(ctx, "nothing in hand") end
	elseif key == "Drag" and f and f.kind == "Crew" and f.life == "Down" and not me.hand then
		begin(self, key, key, f, 0.30)
	elseif key == "Accept" and ctx.state.grid.vote and (ctx.state.grid.vote.slot == me.slot) == (ctx.state.grid.vote.solo == true) then
		-- One person asked is the only one who can answer. A crew asks the others.
		local target = {id = "Confirm", revision = ctx.state.grid.revision}
		begin(self, key, "Confirm", target, if ctx.state.grid.vote.solo then 1 else 0, true)
	elseif key == "Slot1" or key == "Slot2" then
		if me.hand then say(ctx, "hands full")
		elseif (me.belt[tonumber(key:sub(-1))] or "") == "" then say(ctx, "nothing in there") end
		ctx.send("Select", key:sub(-1))
	elseif key == "Vault" then
		if ctx.send("Vault") then used(ctx, "Vault") end
	else blink(ctx) end
end

function Controls:release(raw: string, cancelled: boolean?)
	local edge = self.down[raw]
	if not edge then return end
	self.down[raw] = nil
	if edge.receiver then edge.receiver:pad(false) return end
	local ctx = self.ctx
	-- It came before there was anything to press for, and it still counts for a moment.
	if self.eager and self.eager.edge == edge then
		if cancelled then self.eager = nil else self.eager.up = true end
	end
	if edge.modal then
		if edge.modal == ctx.modal and edge.nav then ctx.hud:nav(edge.nav, false) end
		return
	end
	local key = edge.key
	if cancelled and edge.hurry then
		-- Let go of the extra speed, not the other hand's grip.
		hurry(self, false)
		return
	end
	if cancelled and key == "Light" then
		-- The touch can end before the switch clicks or after winding starts.
		if self.light then self.light = nil else bodily(self, "Wind", false) end
		return
	end
	if cancelled and self.charge and self.charge.key == key then
		endAim(self, false)
		return
	end
	if cancelled and self.held and not self.held.auto and self.held.key == key then
		-- Cancel holds without undoing a short action committed on press.
		releaseHold(self, true)
		return
	end
	if edge.practice then
		if key=="Action" and self.charge and self.charge.practice and not self.charge.latch then endAim(self,true) end
		return
	end
	if not key or not active(ctx) or ctx.modal then
		if cancelled and edge.breath then bodily(self, "Breath", false) end
		return
	end
	local long = os.clock() - edge.at >= LONG
	if key == "Radio" and self.radio then
		if cancelled then self.radio = nil else finishRadio(self) end
	elseif key == "Light" then
		if self.light then
			local winding = os.clock() - self.light >= WIND_DELAY
			self.light = nil
			if winding then
				if ctx.me.life == "Up" and ctx.settings.latch and not long then bodily(self, "Wind", true) end
				return
			end
			local me = ctx.me
			if not me.lamp and ctx.rules.cellLeft(me, ctx.now()) <= 0 then
				-- A switch on a dead cell clicks and does nothing.
				if ctx.hud.spent then ctx.hud:spent() end
				return
			end
			-- It says to hold it, and they tapped it. That is not a wish for the dark.
			if me.lamp and ctx.torchSign and ctx.torchSign:asking() then
				say(ctx, "keep holding")
				return
			end
			local seq=ctx.send("Lamp")
			if seq then
				self.lamps:press(seq)
				local root = body(ctx)
				if root and ctx.audio and ctx.audio.switch then ctx.audio:switch(root.Position) end
			end
		elseif not ctx.settings.latch or long then bodily(self, "Wind", false) end
	elseif key == "Wind" and (long or not edge.latch) then
		bodily(self, "Wind", false)
	elseif edge.breath and (cancelled or long or not edge.latch) then
		bodily(self, "Breath", false)
		-- The other hand never left the sprint key.
		for _, other in self.down do
			if other.key == "Sprint" and not other.latch and not other.hurry and ctx.me.life == "Up" and not ctx.me.hide then
				motion(self, "Sprint", true)
			end
		end
	elseif edge.hurry then
		if long or not edge.latch then hurry(self, false) end
	elseif (key == "Sprint" or key == "Crouch") and not edge.latch then
		motion(self, key, false)
	elseif self.held and self.held.key == key and self.held.haul and not self.held.latch
		and os.clock() - edge.at < SHORT + 0.15 and brief(ctx) then
		-- It takes hardly longer than a tap does, so it goes the rest of the way by itself.
		self.held.till = edge.at + SHORT + 0.15
	elseif self.held and self.held.key == key and not self.held.auto and (not self.held.latch or self.held.haul and long) then
		local held = self.held
		if held.haul then learned(self) end
		-- A quick tap can end before the first render. Keep only its sight cue.
		releaseHold(self, true, true)
		if not held.haul and ctx.hud and ctx.hud.keyUp then ctx.hud:keyUp() end
		-- Until they have done it once, nobody has told them that this one is not a tap.
		if os.clock() - edge.at < TAPPED and not held.counted
			and (not held.part or held.part.Parent and held.part:GetAttribute("Detents") == nil)
			and ((ctx.uses or {})["=" .. tostring(held.label)] or 0) == 0 then say(ctx, "keep holding") end
	elseif self.charge and self.charge.key == key and not self.charge.latch then
		endAim(self, true)
	end
end

-- The server stops their feet for every hand they lay on a thing. In the lift nobody lifts
-- the key for it, and in the building it has been a hurry, so as long as it is down it is
-- said again the moment the hand is free.
local function running(self)
	local ctx, me = self.ctx, self.ctx.me
	local ran = heard(self, "sprint")
	local down = false
	for _, edge in self.down do if edge.key == "Sprint" and not edge.latch then down = true end end
	if ran or not (down or self.movement.Sprint == true) then self.again = nil end
	if not (down or self.movement.Sprint == true) or ran or me.hold or me.hide or self.held or me.life ~= "Up" or os.clock() - (self.ranAt or -1) < 0.25 then return end
	self.ranAt = os.clock()
	self.movement.Sprint = true
	-- Refused once, it waits for the answer.
	if ctx.send("Sprint", "On") and not self.refused and not (self.words and self.words.Sprint) then word(self, "Sprint", true) end
end

local function checkHold(self)
	local ctx, h = self.ctx, self.held
	if not h then return end
	if h.haul then
		learned(self)
		if h.till and os.clock() >= h.till then releaseHold(self, true) return end
		-- Walking or the end of it has already let go.
		if not ctx.haulView or not ctx.haulView:active() then
			self.held = nil
			onward(self, h)
		end
		return
	end
	local server = ctx.me.hold
	if h.key=="Drag" and ctx.me.drag and h.id=="Crew"..ctx.me.drag then
		used(ctx,"Drag")
		releaseHold(self,false)
		return
	end
	local now = ctx.now()
	if server and server.id == h.id and ctx.state.serial > h.serial and (not server.seq or server.seq == h.seq) then h.ack = true end
	if not server and h.ack then
		-- It is over before its time if somebody or something has stopped it.
		if h.kind and h.kind ~= "Hide" and now >= h.deadline - 0.05 then used(ctx, h.kind, h.label) end
		releaseHold(self, false)
	elseif h.part and not h.auto then
		-- Focus chooses a target on press. Hands checks travel and closed
		-- doors against that target, even while a reply is in flight.
		if not server and h.part.Parent and h.part:GetAttribute("Occupied") then
			releaseHold(self, true)
		elseif not server and not h.ack and now > h.start + 0.7
			+ 2*(if ctx.player.GetNetworkPing then ctx.player:GetNetworkPing() else 0)
			+ (if h.kind == "Crew" then 0 else 0.6) then
			-- Nobody has said yes. A ring that fills all the same is a lie, and beside a
			-- friend on the floor it costs three seconds. Hands keeps an early press on a
			-- handle for a little longer, while a rescue has to answer sooner.
			releaseHold(self, not h.latch)
		elseif not server and h.latch then
			-- A refused latch has no key-up to clear it.
			local ping = if ctx.player.GetNetworkPing then ctx.player:GetNetworkPing() else 0
			if now > h.deadline + 0.3 + 2*ping then releaseHold(self, false) end
		end
	elseif h.auto then
		-- It goes on there by itself, and nothing that is done here ends it. If nobody has
		-- ever said a word about it, the hand is free again all the same.
		local ping = if ctx.player.GetNetworkPing then ctx.player:GetNetworkPing() else 0
		if not server and (now > h.deadline + 0.3 + 2*ping or h.part and (not h.part.Parent or h.part:GetAttribute("Occupied"))) then
			releaseHold(self, false)
		end
	elseif not server and now > math.min(h.deadline + 0.25, h.start + 0.7) then
		-- Keep even a late first acknowledgment from turning a tap into a hold.
		releaseHold(self, true)
	end
end

-- A press that came too soon, and what there is for it now.
local function late(self)
	local ctx, eager = self.ctx, self.eager
	if not eager then return end
	local down, f = self.down[eager.raw] == eager.edge, ctx.focus
	if f and f.part and not f.part.Parent then f = nil end
	local since = os.clock() - eager.at
	if not down and not eager.up or ctx.reading
		or since > (if eager.next then NEXT elseif down or f and f.part and f.part:GetAttribute("Grave") then EAGER else EARLY) then
		self.eager = nil
		if eager.why and down then say(ctx, eager.why) end
		return
	end
	local held, view = self.held, ctx.haulView
	if held and not held.auto then self.eager = nil return end
	if unread(self, f) then return end
	-- Not until the last thing is over at the other end as well.
	if held or ctx.me.hold and not ctx.me.hold.haul or view and view.tail and not (f and f.kind == "Haul") then return end
	-- A press with an empty hand must not throw what has just arrived in it.
	if eager.edge.key == "Action" and eager.edge.item ~= (ctx.me.hand or selected(ctx.me)) then
		self.eager = nil
		return
	end
	if not eager.any and not (eager.edge.key == "Action" and eager.edge.item) then
		if not f or f.idle or f.trade or private(f) then return end
		-- The finger is up again, and that is one to hold on to.
		if not down and (f.kind == "Haul" and not f.part:GetAttribute("Grave") or (f.hold or 0) >= SHORT) then return end
	end
	self.eager, self.down[eager.raw] = nil, nil
	self:press(eager.raw, eager.contact, eager.edge)
	if not down then self:release(eager.raw) end
end

local function posture(self, root, dt)
	local hum = root and root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
	if self.hum ~= hum then
		if self.hum and self.hum.Parent then
			self.hum.CameraOffset = self.base
			self.hum:SetStateEnabled(JUMP, self.jump)
		end
		self.hum, self.height = hum, 0
		if hum then
			self.base, self.jump = hum.CameraOffset, hum:GetStateEnabled(JUMP)
			hum:SetStateEnabled(JUMP, false)
		end
	end
	if not hum then return end
	local me = self.ctx.me
	local height = if not me then 0 elseif me.life == "Down" then -2.25 elseif me.crouch then -0.73 else 0
	if self.height ~= height then
		self.height += math.clamp(height - self.height, -dt * 4.1, dt * 4.1)
		hum.CameraOffset = self.base + Vector3.yAxis * self.height
	end
end

-- How much running is left, counted here by the same rule as there and from the same press. So
-- the line on the screen and the feet answer at the key. The server's own count is half a trip
-- behind, and once it has had the time to hear of the last change it is the one that is right.
local function tire(self, dt, boosting)
	local ctx, me, rules, clock = self.ctx, self.ctx.me, self.ctx.rules, os.clock()
	local legs = self.tired
	if not legs then
		legs = {wind = rules.SprintAir, rest = 0, winded = false, push = false, gait = "Still", at = clock, pushed = me.push == true}
		self.tired, ctx.stamina = legs, legs
	end
	-- Up there, and with the needle in them, nobody runs out of it.
	legs.free = climbing(ctx) or boosting
	if legs.free then
		legs.wind, legs.rest, legs.winded, legs.push, legs.seen, legs.at = rules.SprintAir, 0, false, false, nil, clock
		return
	end
	local root = body(ctx)
	local gait = rules.gait(self.stride, (root.AssemblyLinearVelocity*FLAT).Magnitude, me.crouch == true or me.hide ~= nil)
	local was = legs.winded
	if gait ~= legs.gait then legs.gait, legs.at = gait, clock end
	rules.tire(legs, dt, gait, false)
	-- Nobody runs with a load in both hands. The key does nothing then, so it is said why: once
	-- for a press, or for a load that is picked up with the key down.
	if not (me.sprint and me.hand) then self.laden = nil
	elseif not self.laden and gait == "Walk" and clock - (self.ladenAt or -math.huge) > 6 then
		self.laden, self.ladenAt = true, clock
		say(ctx, "Too much to run with")
	end
	-- A row without a count in it has nothing to put right.
	if me.wind == nil then return end
	local ping = if ctx.player.GetNetworkPing then ctx.player:GetNetworkPing() else 0
	local told = rules.windLeft(me, ctx.now() + ping)
	if legs.winded and not was then legs.spentAt, legs.seen = clock, nil end
	if me.push == true and not legs.pushed then
		-- There is a little more in them after all. Only the server knows when.
		legs.pushedAt, legs.winded, legs.wind, was = clock, false, told, false
	end
	legs.pushed = me.push == true
	if heard(self, "winded") == true then
		if not legs.winded and not was then legs.wind, legs.spentAt = math.min(legs.wind, told), clock end
		legs.winded, legs.seen = true, true
	elseif was and (legs.seen or clock - (legs.spentAt or clock) > patience(ctx)) then
		-- They may run again when it says so, or it has never said that they may not.
		if not legs.seen then legs.wind = told end
		legs.winded, legs.seen = false, nil
	elseif was then legs.winded = true end
	if clock - legs.at > patience(ctx) then
		local off = told - legs.wind
		local most = dt * math.max(0.5, 3*math.abs(off))
		legs.wind += math.clamp(off, -most, most)
	end
end

-- Before every step of the physics, after whatever has come over the line. They own their own
-- body, so what is written here is what it does now. The server writes its own number as well,
-- a trip later and in small steps, and the body never gets to see that one.
function Controls:legs(dt: number)
	local ctx, hum, root = self.ctx, self.hum, body(self.ctx)
	local s, me = ctx.state, ctx.me
	local character = root and root.Parent
	if not s or not me or not hum or not character or hum.Parent ~= character then
		self.stride, self.tired, ctx.stamina = nil, nil, nil
		return
	end
	if s.phase ~= "Active" then
		self.tired, ctx.stamina = nil, nil
		-- In the lobby and in practice the server says it, once.
		if self.stride then self.stride, hum.WalkSpeed = nil, 0 end
		return
	end
	feet(self)
	local rules, want = ctx.rules, 0
	local boosting = (me.boostUntil or 0) > ctx.now()
	-- While the server carries the body itself, over a rail or into a locker, it goes nowhere.
	if active(ctx) and not root.Anchored then
		want = rules.wanted(me, climbing(ctx), boosting,
			character:GetAttribute("Brush"), root.AssemblyLinearVelocity*FLAT, root.CFrame.LookVector)
	end
	-- It may know something that is not known here. It gets its way after a trip there and back.
	local told = character:GetAttribute("Pace")
	if want ~= self.want or told == nil or told == want or want == 0 then self.want, self.apart = want, nil end
	if told ~= nil and told ~= want and want ~= 0 then
		self.apart = self.apart or os.clock()
		if os.clock() - self.apart > patience(ctx) then want = told end
	end
	self.stride = rules.ramp(self.stride or hum.WalkSpeed, want, dt)
	if math.abs(hum.WalkSpeed - self.stride) > 0.01 then hum.WalkSpeed = self.stride end
	if active(ctx) then tire(self, dt, boosting) end
end

function Controls:step(dt: number)
	local ctx = self.ctx
	feet(self)
	local camera, root = workspace.CurrentCamera, body(ctx)
	local epoch = ctx.state and ctx.state.epoch
	local life = ctx.me and ctx.me.life
	local pending = ctx.state and ctx.state.grid and ctx.state.grid.pending
	if epoch ~= self.epoch then self.boardAt = nil end
	if pending and ctx.me and pending.slot == ctx.me.slot and pending.at ~= self.boardAt then
		self.boardAt = pending.at
		used(ctx, "Board")
	end
	local rehearsal=inBay(ctx)==true
	if epoch ~= self.epoch or life ~= self.life or rehearsal~=self.rehearsal then
		self.rehearsal=rehearsal
		local fresh = epoch ~= self.epoch
		self.epoch, self.life = epoch, life
		neutral(self)
		self.released = nil
		self.lungs, ctx.lungs = nil, nil
		if fresh then self.tired, ctx.stamina = nil, nil end
		-- Somebody who has been holding on to the run key since they fell is still holding it.
		local raw, edge
		if ctx.climb and (ctx.climb.on or ctx.climb.fell) then
			for name, held in self.down do if held.key == "Sprint" and not held.latch then raw, edge = name, held end end
		end
		table.clear(self.down)
		if raw then self.down[raw] = edge end
	end
	setModal(self)
	local blocked = self.bindings:blocked()
	local inGame = active(ctx) or rehearsal
	if ctx.modal == "Panel" and (not inGame or life ~= "Up" or not self.focus:near(root, self.panel)) then
		ctx.hud:open(nil)
		setModal(self)
	end
	self.bindings:step(ctx.modal ~= nil)
	posture(self, root, dt)
	self.lamps:step(camera)
	local live = inGame and root and camera and not blocked and not ctx.modal and not ctx.stale
	if inGame and ctx.player.CameraMode ~= Enum.CameraMode.LockFirstPerson then
		ctx.player.CameraMode = Enum.CameraMode.LockFirstPerson
	end
	-- Between one fall and the next go there is a second of black, and no pointer in it.
	local falling = ctx.climb ~= nil and ctx.climb.fell == true and not (ctx.me and ctx.me.rejoining)
	local keyboard = ctx.mode() == "Keyboard"
	local unlocked = live and keyboard and self.mouseUnlocked and not falling
	local released = unlocked and not Input:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
	local capture = keyboard and (live or falling) and not released
	local cursor = released or not live and not falling
	if self.cursor.Modal ~= cursor then self.cursor.Modal = cursor end
	local desired = if capture then Enum.MouseBehavior.LockCenter else Enum.MouseBehavior.Default
	if Input.MouseBehavior ~= desired then Input.MouseBehavior = desired end
	if Input.MouseIconEnabled ~= cursor then Input.MouseIconEnabled = cursor end
	if not live then
		if ctx.modal and root then ctx.player:Move(Vector3.zero, true) end
		neutral(self)
		return
	end
	if rehearsal then
		ctx.focus=ctx.practice:scan(root,camera)
		if self.charge and not ctx.me.practiceTin then endAim(self,false) end
		self.preview:step(self.charge,root,camera)
		return
	end
	if self.radio and os.clock() - self.radio >= RADIO_DELAY then
		finishRadio(self)
		if ctx.modal then return end
	end
	if self.light and life == "Up" and os.clock() - self.light >= WIND_DELAY then
		self.light = nil
		bodily(self, "Wind", true)
	end
	followBody(self)
	if self.tapping then self:lift() end
	if self.inside ~= ctx.me.hide then
		self.inside, self.shutAt, self.eager = ctx.me.hide, if ctx.me.hide then os.clock() else nil, nil
		-- The occupied door can get here before the grip. Count the way in.
		if self.inside then used(ctx, "Hide", "Hide") end
	end
	-- Walking out of a locker opens it. The step that carried the player in
	-- has to end first, or the door would never stay shut.
	if ctx.me.hide then
		if not self:travelling() then self.leaving = 0
		elseif self.leaving == 0 then self.leaving = os.clock()
		elseif self.leaving and os.clock() - self.leaving >= LEAVE then leave(self) end
	else self.leaving = nil end
	-- Predict only the part of a step pressing into the warned throat.
	-- The server independently resolves submitted movement and the strike.
	local attack=ctx.state.hunter
	if self.hum and life=="Up" and attack and attack.target==ctx.me.slot
		and (attack.mode=="Plant" or attack.mode=="Lock") and attack.position and attack.facing
		and ctx.now()<attack.launchAt then
		local step=self.hum.WalkSpeed*math.clamp(dt,1/120,.1)
		if step>.001 then
			local slide=ctx.rules.brace(attack.position,attack.facing,root.Position,self.hum.MoveDirection*step)
			if slide then ctx.player:Move(slide/step,false) end
		end
	end
	-- Both dragging and entering a locker stand the player up on the server.
	if ctx.me.drag or ctx.me.hide then self.movement.Crouch=false end
	checkHold(self)
	-- With a hand on something the head goes where it likes, and offers them nothing else
	-- until that is done.
	local working = self.held ~= nil and self.held.haul == true and not over(ctx)
	ctx.focus = if life == "Up" and not ctx.me.drag and not ctx.me.hide and not working then self.focus:scan(root, camera) else nil
	local word = ctx.focus and ctx.focus.part
	if not word or not self.word or self.word.part ~= word then self.word = word and {part = word, at = os.clock()} end
	if ctx.focus then self.offered = {f = ctx.focus, at = os.clock()}
	elseif working then self.offered = nil end
	late(self)
	if climbing(ctx) or self.again then running(self) end
	if ctx.me.hand ~= "Band" then self.bandAt = nil elseif not self.bandAt then self.bandAt = os.clock() end
	if self.charge and (ctx.me.hand or selected(ctx.me)) ~= self.charge.id then endAim(self, false) end
	self.preview:step(self.charge, root, camera)
end

function Controls:destroy()
	self:interrupt()
	if self.taps then self.taps:Disconnect() end
	self.bindings:destroy()
	self.cursor:Destroy()
	self.focus:destroy()
	self.lamps:destroy()
	self.preview:destroy()
	posture(self, nil, 0)
	self.ctx.player.CameraMode = self.oldMode
	Input.MouseBehavior, Input.MouseIconEnabled = self.oldMouse, self.oldIcon
end

return Controls
