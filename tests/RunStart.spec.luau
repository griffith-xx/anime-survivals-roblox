local RunStart = require("../src/ReplicatedStorage/Shared/RunStart")

assert(not RunStart.ready({}, {}, 0, 30)) -- nobody has a character yet
assert(RunStart.ready({}, { 1 }, 0, 30)) -- direct start: no party to wait for
assert(RunStart.ready({ 1 }, { 1 }, 0, 30)) -- solo
assert(not RunStart.ready({ 1, 2, 3 }, { 1, 3 }, 29, 30))
assert(RunStart.ready({ 1, 2, 3 }, { 3, 1, 2 }, 0, 30)) -- everyone, in any order
assert(RunStart.ready({ 1, 2, 3 }, { 1 }, 30, 30)) -- gave up waiting
assert(not RunStart.ready({ 1, 2 }, {}, 99, 30)) -- never start an empty run
print("RunStart ok")
