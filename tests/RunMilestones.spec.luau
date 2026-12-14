local RunMilestones = require("../src/ReplicatedStorage/Shared/RunMilestones")

assert(RunMilestones.passed(0, 119) == 0, "before 2:00 nothing is passed")
assert(RunMilestones.passed(0, 120) == 1, "2:00 is the first")
assert(RunMilestones.passed(1, 121) == 1, "a passed one is not counted again")
assert(RunMilestones.passed(0, 700) == 3, "a jump passes every one on the way")
assert(RunMilestones.passed(3, 0) == 3, "the count never goes down")
assert(RunMilestones.passed(0, 4000) == #RunMilestones.Seconds, "it stops at the last")

print("RunMilestones.spec passed")
