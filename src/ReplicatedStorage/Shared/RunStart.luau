--!strict
-- When a run server stops waiting for its party and begins.
local RunStart = {}

-- expected: the UserIds teleported together (empty for a direct start); arrived: those with a character;
-- waited: seconds since the first arrival.
function RunStart.ready(expected: { number }, arrived: { number }, waited: number, limit: number): boolean
	if #arrived == 0 then
		return false
	end
	if waited >= limit then
		return true
	end
	for _, id in expected do
		if not table.find(arrived, id) then
			return false
		end
	end
	return true
end

return RunStart
