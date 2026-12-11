--!strict

-- Chooses which boxes of a model to build. A box is { bone, name, size, ... } as in the <Name>Data modules.
-- Every bone keeps its biggest box, so no limb disappears; the biggest of the rest fill up to maxCount.
-- A bone in `whole` keeps all its boxes, for a shape made of many small ones such as a bow.
-- A box whose name (its colour key) is in `always` is kept as well, for thin plates such as eyes, a mouth or teeth that
-- the volume order would drop; they do not count toward maxCount, so they never take the place of a part of the body.
local BoxPick = {}

local function volume(box: any): number
	local size = box[3]
	return size.X * size.Y * size.Z
end

function BoxPick.pick(
	boxes: { any },
	maxCount: number,
	whole: { [string]: boolean }?,
	always: { [string]: boolean }?
): { any }
	local bySize = table.clone(boxes)
	table.sort(bySize, function(a, b)
		return volume(a) > volume(b)
	end)

	local keep: { [any]: boolean } = {}
	local boned: { [string]: boolean } = {}
	local count = 0
	for _, box in bySize do
		if not boned[box[1]] or (whole and whole[box[1]]) then
			boned[box[1]], keep[box] = true, true
			count += 1
		end
	end
	for _, box in bySize do
		if count >= maxCount then
			break
		end
		if not keep[box] then
			keep[box] = true
			count += 1
		end
	end

	local picked = {}
	for _, box in boxes do
		if keep[box] or (always and always[box[2]]) then
			table.insert(picked, box)
		end
	end
	return picked
end

return BoxPick
