local Dev = require("../src/ReplicatedStorage/Shared/Dev")

assert(Dev.isOwner(7, 7) == true, "isOwner: the owner's UserId is the owner")
assert(Dev.isOwner(8, 7) == false, "isOwner: another UserId is not")
assert(Dev.isOwner(0, 0) == false, "isOwner: an owner id of 0 (not set) matches nobody")

local name, level = Dev.parse("/give Purple")
assert(name == "Purple" and level == nil, "parse: a name alone has no level")
name, level = Dev.parse("/give  reach   8 ")
assert(name == "reach" and level == 8, "parse: extra spaces are fine, the level is a number")
name, level = Dev.parse("/give")
assert(name == nil and level == nil, "parse: no name is nothing")
name, level = Dev.parse("/give Reach x")
assert(name == nil and level == nil, "parse: a level that is not a number is nothing")
name, level = Dev.parse("/give Reach 0")
assert(name == nil and level == nil, "parse: level 0 is nothing")
name, level = Dev.parse("/give Reach 2.5")
assert(name == nil and level == nil, "parse: a fraction is nothing")

local weapons = { Katana = {}, Purple = {} }
local items = { Reach = {}, Haste = {} }
local kind, id = Dev.find("purple", weapons, items)
assert(kind == "weapon" and id == "Purple", "find: a weapon, any case")
kind, id = Dev.find("REACH", weapons, items)
assert(kind == "item" and id == "Reach", "find: an item, any case")
kind, id = Dev.find("Nope", weapons, items)
assert(kind == nil and id == nil, "find: an unknown name is nothing")

print("Dev ok")
