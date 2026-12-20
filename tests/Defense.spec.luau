local Defense = require("../src/ReplicatedStorage/Shared/Defense")

-- The numbers of Config.Defense (Config/init needs Roblox, so they are repeated here).
local cfg = {
	Ward = { Recharge = 25, PerLevel = 4, Window = 1.5 },
	Dodge = { PerLevel = 0.06, Max = 0.3, Window = 0.5 },
	Revive = { Hp = 0.4, PerLevel = 0.1, Grace = 3, Push = 10 },
	Leech = { PerLevel = 0.002, MaxPerSecond = 0.03 },
}

-- Ward: pops when ready, recharges 25 - 4 * level seconds later; level 0 never pops.
local s = Defense.new()
assert(Defense.ward(s, 0, 1, cfg.Ward) == true, "a ready ward pops on the first hit")
assert(Defense.ward(s, 1, 1, cfg.Ward) == false, "it does not pop again at t = 1")
assert(Defense.ward(s, 20.9, 1, cfg.Ward) == false, "still recharging at t = 20.9 (21 s at level 1)")
assert(Defense.ward(s, 21, 1, cfg.Ward) == true, "ready again at t = 21")
assert(Defense.ward(Defense.new(), 0, 0, cfg.Ward) == false, "level 0 never pops")

-- Dodge: one roll per window, chance 6% a level up to 30%.
s = Defense.new()
assert(Defense.dodge(s, 0, 5, 0, cfg.Dodge) == true, "roll 0 at level 5 dodges")
assert(Defense.dodge(s, 0.3, 5, 0, cfg.Dodge) == false, "inside the window there is no new roll")
assert(Defense.dodge(s, 0.6, 5, 0, cfg.Dodge) == true, "after the window it rolls again")
assert(Defense.dodge(Defense.new(), 0, 5, 0.31, cfg.Dodge) == false, "level 5 is capped at 30%: 0.31 fails")
assert(Defense.dodge(Defense.new(), 0, 5, 0.29, cfg.Dodge) == true, "0.29 passes the 30% cap")
assert(Defense.dodge(Defense.new(), 0, 1, 0.07, cfg.Dodge) == false, "level 1 is 6%: 0.07 fails")
assert(Defense.dodge(Defense.new(), 0, 1, 0.05, cfg.Dodge) == true, "level 1 is 6%: 0.05 passes")
assert(Defense.dodge(Defense.new(), 0, 0, 0, cfg.Dodge) == false, "level 0 never dodges")

-- Revive: once per state, the share of max HP grows with the level.
s = Defense.new()
assert(Defense.revive(s, 1, cfg.Revive) == 0.4, "level 1 stands up with 40%")
assert(Defense.revive(s, 1, cfg.Revive) == nil, "only once")
assert(Defense.revive(s, 3, cfg.Revive) == nil, "taking a higher level does not give it back")
local third = Defense.revive(Defense.new(), 3, cfg.Revive)
assert(third ~= nil and math.abs(third - 0.6) < 1e-9, "level 3 stands up with 60%")
assert(Defense.revive(Defense.new(), 0, cfg.Revive) == nil, "level 0 never revives")

-- Leech: 0.2% max HP a kill a level, never more than 3% max HP in any second.
s = Defense.new()
assert(math.abs(Defense.leech(s, 0, 5, 1, 100, cfg.Leech) - 1) < 1e-9, "one kill at level 5 heals 1% of 100")
s = Defense.new()
assert(Defense.leech(s, 0, 5, 100, 100, cfg.Leech) <= 3 + 1e-9, "a blast of 100 kills heals at most 3")
assert(Defense.leech(s, 0.5, 5, 10, 100, cfg.Leech) == 0, "the cap is spent for this second")
assert(Defense.leech(s, 1.1, 5, 1, 100, cfg.Leech) > 0, "a new second heals again")
assert(Defense.leech(Defense.new(), 0, 0, 5, 100, cfg.Leech) == 0, "level 0 heals nothing")
assert(Defense.leech(Defense.new(), 0, 5, 0, 100, cfg.Leech) == 0, "no kills heal nothing")
