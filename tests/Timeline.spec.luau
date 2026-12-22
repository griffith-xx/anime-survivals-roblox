local Timeline = require("../src/ReplicatedStorage/Shared/Timeline")
local cfg = {
	StartCount = 60,
	PeakCount = 200,
	PeakAt = 1200,
	HpPerSecond = 1 / 600,
	HpSquare = 1 / 600,
	SpeedPerSecond = 1 / 4800,
	DamagePerSecond = 1 / 900,
	BossEvery = 300,
	MiniEvery = 120,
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
assert(math.abs(Timeline.bossHp(cfg, 1800) - 4) < 1e-9, "boss Hp keeps the straight line: no HpSquare term")
assert(Timeline.bossHp(cfg, 0) == 1, "boss Hp starts at 1")
assert(Timeline.speed(cfg, 0) == 1, "walking speed starts at 1")
assert(math.abs(Timeline.speed(cfg, 1500) - 1.3125) < 1e-9, "walking speed at 25:00 is 1.3125: 8 studs/s becomes 10.5")

assert(Timeline.bossesDue(cfg, 299.9) == 0)
assert(Timeline.bossesDue(cfg, 300) == 1)
assert(Timeline.bossesDue(cfg, 1500) == 5)
assert(Timeline.bossesDue(cfg, 1800) == 5 and Timeline.bossesDue(cfg, 9999) == 5) -- none at the end mark
assert(Timeline.minisDue(cfg, 119.9) == 0 and Timeline.minisDue(cfg, 120) == 1)
assert(Timeline.minisDue(cfg, 1680) == 14)
assert(Timeline.minisDue(cfg, 1800) == 14 and Timeline.minisDue(cfg, 9999) == 14) -- none at the end mark
assert(not Timeline.finalDue(cfg, 1799.9) and Timeline.finalDue(cfg, 1800) and Timeline.finalDue(cfg, 9999))
print("Timeline ok")
