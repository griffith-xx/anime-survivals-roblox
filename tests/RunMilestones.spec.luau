local RunMilestones = require("../src/ReplicatedStorage/Shared/RunMilestones")

assert(RunMilestones.passed(0, 59) == 0, "before 1:00 nothing is passed")
assert(RunMilestones.passed(0, 60) == 1, "1:00 is the first")
assert(RunMilestones.passed(1, 61) == 1, "a passed one is not counted again")
assert(RunMilestones.passed(0, 400) == 3, "a jump passes every one on the way")
assert(RunMilestones.passed(3, 0) == 3, "the count never goes down")
assert(RunMilestones.passed(0, 4000) == #RunMilestones.Seconds, "it stops at the last")
assert(RunMilestones.Seconds[#RunMilestones.Seconds] == 900, "the last is the end of the run")

print("RunMilestones.spec passed")
