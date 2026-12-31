--!strict
-- ProSoundEffects. Registered and sampled on Studio Client, 2026-12-26.
-- Start/end are seconds inside the recording. Missing end uses the whole tail.
export type Clip = {asset: string, gain: number, start: number, stop: number?}
local function clip(id: number, gain: number, start: number?, stop: number?): Clip
	return {asset = "rbxassetid://"..id, gain = gain, start = start or 0, stop = stop}
end

local bank: {[string]: Clip} = {
	Room = clip(9125446564, 0.135),
	Air = clip(9112775375, 0.28),
	Rain = clip(9112855079, 0.68),
	Steam = clip(9112839827, 0.4),
	Drive = clip(9114776167, 0.31),
	Coil = clip(9119997818, 0.125),
	Drip = clip(9120526652, 1.65),
	Trickle = clip(9120505101, 4.8),
	Mill = clip(9112791315, 0.225),
	Lift = clip(9114533164, 1.44, 0.96),
	Gate = clip(9114533467, 1.36, 1.835, 2.7),
	Latch = clip(9113561873, 0.31, 0.026, 1.26),
	Relay = clip(9120102194, 0.89, 0.003, 0.36),
	Switch = clip(9120094547, 1.82, 0, 0.3),
	Clunk = clip(9116673944, 0.185, 0, 0.68),
	Lever = clip(9116260154, 0.93, 0.035, 0.77),
	Glass = clip(9114596112, 1.1, 0.124, 0.44),
	Can = clip(9116537007, 0.17, 0, 0.83),
	Tin = clip(9119375083, 0.31, 0.535, 2.52),
	Tray = clip(9116630729, 0.475, 0.26, 2.13),
	Alarm = clip(9113087543, 1.25, 0, 1.52),
	Click = clip(9113938822, 2.2, 0, 0.197),
	Radio = clip(9118021734, 0.323, 0.533, 0.92),
	Claw = clip(9125467664, 0.457, 0, 0.205),
	Hiss = clip(9119300283, 1.1, 0.22, 1.52),
	Growl = clip(9125470306, 0.62, 0.074, 1.105),
	Impact = clip(9117969687, 0.295, 0, 0.57),
	Skid = clip(9116893799, 0.305, 0.24, 1.66),
	AirRush = clip(9119227893, 3.15, 0.006, 0.435),
	Cloth = clip(9113823418, 0.535, 0.26, 0.84),
	Breath = clip(9113586280, 3.45, 0.02, 1.25),
	StepL = clip(9114523345, 1.625, 0, 0.29),
	StepR = clip(9114523358, 0.76, 0, 0.293),
	Steel = clip(9125818616, 0.336, 0, 0.36),
	Wet = clip(9125702961, 1.27, 0.002, 0.535),
}
return table.freeze(bank)
