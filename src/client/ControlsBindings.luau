-- Hardware actions stay bound across menu transitions. One physical press
-- cannot both dismiss a selector and activate the object behind it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local GuiService = game:GetService("GuiService")
local Input = game:GetService("UserInputService")
local Bindings = {}
Bindings.__index = Bindings

-- A trigger holds a thing for as long as half a minute, and a finger sags. It takes a
-- plain pull to close the hand, and only letting go of it opens that again.
local PULLED, LET = 0.5, 0.15

local K = Enum.KeyCode
local layout = {
	Sprint = {K.LeftShift, K.ButtonL3}, Crouch = {K.C, K.ButtonB}, CameraLock = {K.RightShift},
	Use = {K.E, K.ButtonX}, Action = {K.MouseLeftButton, K.ButtonR2},
	Cancel = {K.Q, K.ButtonY}, Vault = {K.Space, K.ButtonA}, Drag = {K.H, K.ButtonL2},
	Slot1 = {K.One, K.ButtonL1}, Slot2 = {K.Two, K.ButtonR1},
	Breath = {K.V}, Wind = {K.X},
	Light = {K.F}, Drop = {K.G}, Radio = {K.R}, Card = {K.Tab},
	Ready = {K.Return, K.KeypadEnter}, Accept = {K.T, K.ButtonR3}, Settings = {K.M},
	PadUp = {K.DPadUp}, PadDown = {K.DPadDown}, PadLeft = {K.DPadLeft}, PadRight = {K.DPadRight},
}
local navigation = {
	Up = {K.Up, K.W}, Down = {K.Down, K.S}, Left = {K.Left, K.A}, Right = {K.Right, K.D},
	-- The board is a keypad, so the number keys are its caps. Only while a page
	-- is open: outside one the first two are still the belt.
	Key1 = {K.One, K.KeypadOne}, Key2 = {K.Two, K.KeypadTwo}, Key3 = {K.Three, K.KeypadThree},
	Key4 = {K.Four, K.KeypadFour}, Key5 = {K.Five, K.KeypadFive}, Key6 = {K.Six, K.KeypadSix},
	Key7 = {K.Seven, K.KeypadSeven}, Key8 = {K.Eight, K.KeypadEight}, Key9 = {K.Nine, K.KeypadNine},
}

local function context(name, priority)
	local object = Instance.new("InputContext")
	object.Name, object.Priority, object.Sink = name, priority, true
	object.Enabled = false
	object.Parent = ReplicatedStorage.Blackout
	return object
end

local function action(parent, name, codes, kind)
	local item = Instance.new("InputAction")
	item.Name = name
	item.Type = kind or Enum.InputActionType.Bool
	for _, code in codes do
		local key = Instance.new("InputBinding")
		key.Name, key.KeyCode = code.Name, code
		if code == K.ButtonR2 or code == K.ButtonL2 then
			key.PressedThreshold, key.ReleasedThreshold = PULLED, LET
		end
		key.Parent = item
	end
	item.Parent = parent
	return item
end

function Bindings.new(driver)
	local self = setmetatable({
		play = context("FieldActions", 2100), menu = context("MenuMotion", 2200),
		driver = driver, connections = {}, core = {}, nav = GuiService.GuiNavigationEnabled,
		-- Boot has them put away while it is still black, and says what they were before that.
		touch = if driver.ctx.touch ~= nil then driver.ctx.touch else GuiService.TouchControlsEnabled,
	}, Bindings)
	local function listen(event, handler)
		table.insert(self.connections, event:Connect(handler))
	end
	local function wire(parent, name, keys)
		local item = action(parent, name, keys)
		listen(item.Pressed, function() driver:press(name) end)
		listen(item.Released, function() driver:release(name) end)
	end
	for name, keys in layout do wire(self.play, name, keys) end
	for name, keys in navigation do wire(self.menu, name, keys) end
	self.stick = action(self.menu, "Navigate", {K.Thumbstick1}, Enum.InputActionType.Direction2D)
	action(self.menu, "HoldView", {K.Thumbstick2, K.MouseDelta, K.TouchDelta}, Enum.InputActionType.Direction2D)

	-- Free Tab, number keys and shoulder buttons while retaining chat and the system menu.
	for _, kind in {Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Backpack} do
		self.core[kind] = StarterGui:GetCoreGuiEnabled(kind)
		StarterGui:SetCoreGuiEnabled(kind, false)
	end
	local function reset() driver:interrupt() end
	listen(Input:GetPropertyChangedSignal("PreferredInput"), function()
		-- Looking round on glass does not lift a trigger. Its release is still bound.
		local hand = driver.held
		if hand and hand.haul and not hand.latch and not hand.finger and not driver.ctx.modal then
			self:recenter()
		else
			reset()
		end
	end)
	listen(Input.GamepadDisconnected, reset)
	listen(Input.TextBoxFocused, reset)
	listen(Input.WindowFocusReleased, function()
		self.inactive = true
		reset()
	end)
	listen(Input.WindowFocused, function() self.inactive = false end)
	listen(GuiService.MenuOpened, reset)
	listen(driver.ctx.player.CharacterRemoving, reset)
	self.play.Enabled = true
	return self
end

function Bindings:blocked()
	return self.inactive or GuiService.MenuIsOpen or Input:GetFocusedTextBox() ~= nil
end

function Bindings:recenter()
	self.centered, self.direction, self.repeatAt = false, nil, nil
end

function Bindings:step(menu: boolean)
	if menu ~= self.menu.Enabled then
		self.menu.Enabled = menu
		-- The HUD provides controller focus rather than two overlapping selections.
		GuiService.GuiNavigationEnabled = self.nav and not menu
		GuiService.TouchControlsEnabled = self.touch and not menu
		self:recenter()
	end
	-- A neutral sample during resync cannot arm the recovered selector.
	if not menu or self:blocked() or self.driver.ctx.stale then return end
	local axis = self.stick:GetState()
	if not axis then return end
	if axis.Magnitude < 0.32 then
		self.centered, self.direction = true, nil
	elseif self.centered and axis.Magnitude > 0.55 then
		local dir = if math.abs(axis.X) > math.abs(axis.Y)
			then (if axis.X > 0 then "Right" else "Left")
			else (if axis.Y > 0 then "Up" else "Down")
		local now = os.clock()
		if self.direction ~= dir or now >= self.repeatAt then
			self.repeatAt = now + (if self.direction ~= dir then 0.42 else 0.14)
			self.direction = dir
			self.driver:press(dir)
			self.driver:release(dir)
		end
	end
end

function Bindings:destroy()
	for _, connection in self.connections do connection:Disconnect() end
	self.play:Destroy()
	self.menu:Destroy()
	for kind, enabled in self.core do StarterGui:SetCoreGuiEnabled(kind, enabled) end
	GuiService.GuiNavigationEnabled = self.nav
	GuiService.TouchControlsEnabled = self.touch
end

return Bindings
