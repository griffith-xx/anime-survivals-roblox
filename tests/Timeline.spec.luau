local Timeline = require("../src/ReplicatedStorage/Shared/Timeline")
local cfg = {
	StartCount = 60,
	PeakCount = 200,
	PeakAt = 1200,
	HpPerSecond = 1 / 600,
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
assert(math.abs(hp - 4) < 1e-9 and math.abs(damage - 3) < 1e-9)

assert(Timeline.bossesDue(cfg, 299.9) == 0)
assert(Timeline.bossesDue(cfg, 300) == 1)
assert(Timeline.bossesDue(cfg, 1500) == 5)
assert(Timeline.bossesDue(cfg, 1800) == 5 and Timeline.bossesDue(cfg, 9999) == 5) -- none at the end mark
assert(Timeline.minisDue(cfg, 119.9) == 0 and Timeline.minisDue(cfg, 120) == 1)
assert(Timeline.minisDue(cfg, 1680) == 14)
assert(Timeline.minisDue(cfg, 1800) == 14 and Timeline.minisDue(cfg, 9999) == 14) -- none at the end mark
assert(not Timeline.finalDue(cfg, 1799.9) and Timeline.finalDue(cfg, 1800) and Timeline.finalDue(cfg, 9999))
print("Timeline ok")
