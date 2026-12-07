local Mode = require("../src/ReplicatedStorage/Shared/Mode")

assert(Mode.of("", 0, nil) == "Lobby") -- public server
assert(Mode.of("abc", 0, nil) == "Run") -- reserved server
assert(Mode.of("abc", 123, nil) == "Lobby") -- VIP server
assert(Mode.of("", 0, "Run") == "Run") -- Studio switch
assert(Mode.of("abc", 0, "Lobby") == "Lobby")
assert(Mode.of("", 0, "banana") == "Lobby") -- unknown value is ignored
print("Mode ok")
