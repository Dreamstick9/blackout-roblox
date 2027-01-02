--!strict
-- Field actions only. Controls handles selector input first, converts the
-- D-pad to field ids, then saves the resolved action for the release edge.
local FieldKeys = {}
FieldKeys.__index = FieldKeys
type Row = {id: string, name: string}
type Map = {[string]: string}
type State = {trigger: Map, action: Map, version: number}
type Keys = typeof(setmetatable({} :: {states: {[string]: State}}, FieldKeys))

local rows: {[string]: {Row}} = {Keyboard = {}, Gamepad = {}}
local caps: {[string]: Map} = {Keyboard = {}, Gamepad = {}}
local empty: {Row} = {}
local function add(id: string, name: string, keyboard: string, pad: string?)
	local row: Row = {id = id, name = name}
	table.insert(rows.Keyboard, row)
	caps.Keyboard[id] = keyboard
	if pad then
		table.insert(rows.Gamepad, row)
		caps.Gamepad[id] = pad
	end
	table.freeze(row)
end
add("Use", "Use", "E", "X")
add("Action", "Throw / tool", "Click", "RT")
add("Drag", "Drag", "H", "LT")
add("Drop", "Set down", "G", "Down")
add("Cancel", "Cancel", "Q", "Y")
add("Sprint", "Run / hurry", "Shift", "L3")
add("Crouch", "Crouch", "C", "B")
-- One button does two jobs: over a rail it vaults, anywhere else it holds the
-- breath. The torch key taps on and off and winds while held. Each keyboard
-- job also has a key of its own below, for anyone who wants them apart. A
-- controller has no spare button, so there breath and winding always travel
-- with the shared one when it is rebound.
add("Vault", "Breath / vault", "Space", "A")
add("Slot1", "Belt 1", "1", "LB")
add("Slot2", "Belt 2", "2", "RB")
add("Light", "Torch / wind", "F", "Up")
add("Card", "Journal", "Tab", "Left")
add("Radio", "Radio", "R", "Right")
add("Accept", "Approve", "T", "R3")
add("Settings", "Settings", "M")
add("Breath", "Hold breath", "V")
add("Wind", "Wind torch", "X")
add("CameraLock", "Lock mouse", "Right Shift")
table.freeze(rows.Keyboard)
table.freeze(rows.Gamepad)
table.freeze(empty)

local function initial(): State
	return {trigger = {}, action = {}, version = 0}
end

-- A key code is the place of a key on an American board. On another one there is another
-- letter there, and that is the one that is told. Digits have the digit on them everywhere,
-- and where the letters are not ours at all ours are printed beside them.
local printed: Map = {}
local askedAt = -math.huge
function FieldKeys.printed(cap: string): string
	if not cap:match("^%u$") then return cap end
	if os.clock() - askedAt > 5 then
		-- Somebody may change over in the middle of a night.
		askedAt = os.clock()
		table.clear(printed)
	end
	local known = printed[cap]
	if known then return known end
	local fine, word = pcall(function(): any
		return game:GetService("UserInputService"):GetStringForKeyCode((Enum.KeyCode :: any)[cap])
	end)
	local code = if fine and type(word) == "string" and utf8.len(word) == 1 then utf8.codepoint(word) else nil
	-- Not one that means something in a line of marked text.
	local usable = code ~= nil and code > 32 and code < 592 and word ~= "<" and word ~= ">" and word ~= "&"
	printed[cap] = if usable then word:upper() else cap
	return printed[cap]
end
-- For a line that is written out, "E   Select     Q   Back".
function FieldKeys.words(text: string): string
	return (text:gsub("%f[%w](%u)   ", function(cap) return FieldKeys.printed(cap) .. "   " end))
end

function FieldKeys.new(): Keys
	local states: {[string]: State} = {Keyboard = initial(), Gamepad = initial()}
	return setmetatable({states = states}, FieldKeys)
end

function FieldKeys.list(_self: Keys, family: string): {Row}
	return rows[family] or empty
end

function FieldKeys.label(self: Keys, family: string, id: string): string
	local s = self.states[family]
	local cap = if s then caps[family][s.trigger[id] or id] or id else id
	return if family == "Keyboard" then FieldKeys.printed(cap) else cap
end

function FieldKeys.resolve(self: Keys, family: string, raw: string): string
	local s = self.states[family]
	return if s then s.action[raw] or raw else raw
end

-- The right thumb has to leave a face button or R3 to look round while the hands work, so
-- on those a tap is enough. A trigger, a shoulder or L3 is held by a finger that has
-- nothing else to do.
local thumb: {[string]: boolean} = {Use=true, Crouch=true, Cancel=true, Vault=true, Accept=true}
function FieldKeys.gripTap(self: Keys, action: string): boolean
	return thumb[self.states.Gamepad.trigger[action] or action] == true
end

-- Store only deviations from the stock layout in both directions.
local function assign(s: State, id: string, raw: string)
	s.trigger[id] = if id == raw then nil else raw
	s.action[raw] = if id == raw then nil else id
end

function FieldKeys.swap(self: Keys, family: string, a: string, b: string): boolean
	local s = self.states[family]
	if not s or a == b or not caps[family][a] or not caps[family][b] then return false end
	local first, second = s.trigger[a] or a, s.trigger[b] or b
	assign(s, a, second)
	assign(s, b, first)
	s.version += 1
	return true
end

function FieldKeys.reset(self: Keys, family: string): boolean
	local s = self.states[family]
	if not s or not next(s.trigger) then return false end
	table.clear(s.trigger)
	table.clear(s.action)
	s.version += 1
	return true
end

function FieldKeys.changed(self: Keys, family: string): boolean
	local s = self.states[family]
	return s ~= nil and next(s.trigger) ~= nil
end

function FieldKeys.revision(self: Keys, family: string): number
	local s = self.states[family]
	return if s then s.version else 0
end

return FieldKeys
