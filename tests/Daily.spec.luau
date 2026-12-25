local Daily = require("../src/ReplicatedStorage/Shared/Daily")
local rows = require("../src/ReplicatedStorage/Shared/Config/Daily")

assert(#rows == 7, "seven days")
Daily.validate(rows, { Common = {}, Rare = {} })
assert(not pcall(Daily.validate, { { Gold = 0 } }, {}), "Gold above 0")
assert(not pcall(Daily.validate, { { Chest = "Nope" } }, {}), "a known chest")
assert(not pcall(Daily.validate, { { Gold = 1, Chest = "Common" } }, { Common = {} }), "one reward a row")

assert(Daily.day(0) == 0 and Daily.day(86399) == 0 and Daily.day(86400) == 1, "a day is a UTC day")

assert(Daily.ready(nil, 100), "no save yet can claim")
local row, saved = Daily.claim(nil, 100, rows)
assert(row == rows[1] and saved.Day == 100 and saved.Claims == 1, "day 1 first")
assert(not Daily.ready(saved, 100), "once a day")
assert(Daily.claim(saved, 100, rows) == nil, "a second claim gives nothing")
assert(Daily.claim(saved, 99, rows) == nil, "not for an earlier day")

local late, after = Daily.claim(saved, 200, rows)
assert(late == rows[2] and after.Claims == 2, "a missed day does not reset")

local looped = Daily.claim({ Day = 1, Claims = 7 }, 2, rows)
assert(looped == rows[1], "after day 7 comes day 1")

assert(Daily.taken(0, true, 7) == 0, "nothing taken at the start")
assert(Daily.taken(3, false, 7) == 3, "three taken")
assert(Daily.taken(7, false, 7) == 7, "the day 7 just claimed still shows the week full")
assert(Daily.taken(7, true, 7) == 0, "the next day starts a new week")

print("Daily ok")
