--!strict

local PartyRotation = {}

-- Index of the next living player after `cursor`, wrapping. With one living player that can be the
-- cursor itself. Nil when nobody in 1..n is alive.
function PartyRotation.next(cursor: number, alive: { boolean }, n: number): number?
	for step = 1, n do
		local i = (cursor + step - 1) % n + 1
		if alive[i] then
			return i
		end
	end
	return nil
end

return PartyRotation
