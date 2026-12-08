local BoxPick = require("../src/ReplicatedStorage/Shared/BoxPick")

local function box(bone, name, x, y, z)
	return { bone, name, { X = x, Y = y, Z = z } }
end

local function names(boxes)
	local out = {}
	for _, b in boxes do
		table.insert(out, b[2])
	end
	return table.concat(out, " ")
end

local boxes = {
	box("body", "torso", 4, 4, 4),
	box("body", "belt", 3, 3, 3),
	box("body", "button", 1, 1, 1),
	box("head", "skull", 2, 2, 2),
	box("ear", "tip", 0.5, 0.5, 0.5),
}

-- every bone keeps its biggest box, then the biggest of the rest fill up, in the original order
assert(names(BoxPick.pick(boxes, 4)) == "torso belt skull tip", names(BoxPick.pick(boxes, 4)))
-- a limit under the number of bones still keeps one box per bone, so no limb disappears
assert(names(BoxPick.pick(boxes, 1)) == "torso skull tip", names(BoxPick.pick(boxes, 1)))
-- a limit above the count keeps everything and leaves the input alone
assert(names(BoxPick.pick(boxes, 99)) == "torso belt button skull tip")
assert(#boxes == 5)

-- a bone kept whole keeps every box, and they count toward the limit
assert(
	names(BoxPick.pick(boxes, 1, { body = true })) == "torso belt button skull tip",
	"a whole bone must keep all its boxes"
)
assert(
	names(BoxPick.pick(boxes, 4, { body = true })) == "torso belt button skull tip",
	"a whole bone must not be cut to fit the limit"
)
assert(
	names(BoxPick.pick(boxes, 4, { head = true })) == "torso belt skull tip",
	"a whole bone must not change how the rest fills up"
)

print("BoxPick ok")
