--!strict
-- Who is in the party on one lobby pad, in arrival order: the first is the host.
local PartyPads = {}

-- The old members still standing keep their order, then newcomers fill the free places.
function PartyPads.step(members: { number }, standing: { number }, capacity: number): { number }
	local nextMembers = {}
	for _, id in members do
		if table.find(standing, id) then
			table.insert(nextMembers, id)
		end
	end
	for _, id in standing do
		if #nextMembers < capacity and not table.find(nextMembers, id) then
			table.insert(nextMembers, id)
		end
	end
	return nextMembers
end

-- Inside the square pad of half-width `half` centred on (cx, cz), edge included.
function PartyPads.inside(x: number, z: number, cx: number, cz: number, half: number): boolean
	return math.abs(x - cx) <= half and math.abs(z - cz) <= half
end

return PartyPads
