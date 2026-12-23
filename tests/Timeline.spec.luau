local Timeline = require("../src/ReplicatedStorage/Shared/Timeline")
local cfg = {
	StartCount = 60,
	PeakCount = 200,
	PeakAt = 1200,
	HpPerSecond = 1 / 600,
	HpSquare = 1 / 600,
	SpeedPerSecond = 1 / 4800,
	DamagePerSecond = 1 / 900,
	MiniEvery = 120,
	PackEvery = 300,
	PackSize = 2,
	EventFrom = 90,
	EventEvery = 120,
	EndAt = 1800,
}

local count, hp, damage = Timeline.at(cfg, 0)
assert(count == 60 and hp == 1 and damage == 1)
assert(Timeline.at(cfg, 600) == 130) -- halfway to the peak
assert(Timeline.at(cfg, 1200) == 200 and Timeline.at(cfg, 1800) == 200) -- capped
count, hp, damage = Timeline.at(cfg, 1800)
assert(math.abs(hp - 13) < 1e-9, "hp at 1800 s is 1 + 3 + 3^2") -- was 4 with the straight line
assert(math.abs(damage - 3) < 1e-9, "damage curve unchanged")
local _, hp600 = Timeline.at(cfg, 600)
assert(math.abs(hp600 - 3) < 1e-9, "hp at 600 s is 1 + 1 + 1")
local flat = table.clone(cfg)
flat.HpSquare = 0
local _, hpStraight = Timeline.at(flat, 600)
assert(math.abs(hpStraight - 2) < 1e-9, "HpSquare 0 keeps the old straight line")
assert(Timeline.speed(cfg, 0) == 1, "walking speed starts at 1")
assert(math.abs(Timeline.speed(cfg, 1500) - 1.3125) < 1e-9, "walking speed at 25:00 is 1.3125: 8 studs/s becomes 10.5")

assert(Timeline.minisDue(cfg, 119.9) == 0 and Timeline.minisDue(cfg, 120) == 1, "one miniboss at 2:00")
assert(Timeline.minisDue(cfg, 299.9) == 2 and Timeline.minisDue(cfg, 300) == 4, "a pack of 2 more at 5:00")
assert(Timeline.minisDue(cfg, 600) == 5 + 4, "10:00: 5 singles and 2 packs")
assert(Timeline.minisDue(cfg, 1680) == 14 + 10, "28:00: 14 singles and 5 packs")
assert(Timeline.minisDue(cfg, 1800) == 24 and Timeline.minisDue(cfg, 9999) == 24, "none at the end mark")
assert(not Timeline.finalDue(cfg, 1799.9) and Timeline.finalDue(cfg, 1800) and Timeline.finalDue(cfg, 9999))
assert(Timeline.eventsDue(cfg, 89.9) == 0 and Timeline.eventsDue(cfg, 90) == 1, "the first set piece at 1:30")
assert(Timeline.eventsDue(cfg, 209.9) == 1 and Timeline.eventsDue(cfg, 210) == 2, "then one every 2 minutes")
assert(Timeline.eventsDue(cfg, 9999) == 15, "none from the end mark on")
print("Timeline ok")
