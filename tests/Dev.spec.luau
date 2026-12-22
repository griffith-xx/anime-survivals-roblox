local Dev = require("../src/ReplicatedStorage/Shared/Dev")

assert(Dev.isOwner(7, 7) == true, "isOwner: the owner's UserId is the owner")
assert(Dev.isOwner(8, 7) == false, "isOwner: another UserId is not")
assert(Dev.isOwner(0, 0) == false, "isOwner: an owner id of 0 (not set) matches nobody")

assert(Dev.allowed(7, 7, {}) == true, "allowed: the owner passes with no testers")
assert(Dev.allowed(9, 7, { 8, 9 }) == true, "allowed: a listed tester passes")
assert(Dev.allowed(10, 7, { 8, 9 }) == false, "allowed: a stranger does not")
assert(Dev.allowed(0, 0, { 0 }) == false, "allowed: a UserId of 0 matches nobody, also if listed")

assert(Dev.role(7, 7, { 9 }) == "Owner", "role: the owner")
assert(Dev.role(9, 7, { 9 }) == "Tester", "role: a listed tester")
assert(Dev.role(10, 7, { 9 }) == nil, "role: a stranger has none")
assert(Dev.role(0, 0, { 0 }) == nil, "role: a UserId of 0 has none")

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
kind, id = Dev.find("windring", { GaleRing = { Title = "Wind Ring" } }, items)
assert(kind == "weapon" and id == "GaleRing", "find: the name players see, without its space, finds the id")

print("Dev ok")
