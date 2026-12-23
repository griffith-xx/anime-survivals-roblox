--!strict
-- Rules of pickups (the things on the ground that a player walks into): which kind a draw gives, when the next one
-- lies down, where, and whether the rows of Config.Pickups make sense. Plain numbers only, so a Lune spec can run it
-- (tests/Pickups.spec).
local Pickups = {}

export type Kind = { Id: string, Effect: string, Weight: number, [string]: any }

-- What each effect needs in its row: every field is a number above 0.
local NEEDS: { [string]: { string } } = {
	heal = { "Amount" },
	flame = { "Seconds", "Every", "Damage", "Length", "Width" },
	freeze = { "Seconds" },
	vacuum = {},
	purge = {},
}

-- The kind a roll in [0, 1) draws: a kind's chance is its Weight over the total, in array order.
function Pickups.pick(kinds: { Kind }, roll: number): Kind
	local total = 0
	for _, kind in kinds do
		total += kind.Weight
	end
	local at = roll * total
	for _, kind in kinds do
		at -= kind.Weight
		if at < 0 then
			return kind
		end
	end
	return kinds[#kinds]
end

-- Seconds of run time until the next ground pickup, from range[1] to range[2].
function Pickups.nextDelay(range: { number }, roll: number): number
	return range[1] + roll * (range[2] - range[1])
end

-- A spot anywhere a player can walk (|x| <= limitX, |z| <= limitZ).
function Pickups.spot(limitX: number, limitZ: number, rollX: number, rollZ: number): (number, number)
	return (rollX * 2 - 1) * limitX, (rollZ * 2 - 1) * limitZ
end

-- Asserts that the rows are usable: unique non-empty Ids, a known Effect, a Weight above 0 and the numbers the
-- Effect needs.
function Pickups.check(kinds: { Kind })
	assert(#kinds > 0, "Config.Pickups.Kinds is empty")
	local seen: { [string]: boolean } = {}
	for _, kind in kinds do
		local id = kind.Id
		assert(type(id) == "string" and id ~= "", "Config.Pickups.Kinds: every row needs an Id")
		assert(not seen[id], `Config.Pickups.Kinds: {id} is listed twice`)
		seen[id] = true
		local needs = NEEDS[kind.Effect]
		assert(needs, `Config.Pickups.Kinds.{id}: unknown Effect {tostring(kind.Effect)}`)
		assert(type(kind.Weight) == "number" and kind.Weight > 0, `Config.Pickups.Kinds.{id}: Weight must be above 0`)
		for _, field in needs do
			local value = kind[field]
			assert(
				type(value) == "number" and value > 0,
				`Config.Pickups.Kinds.{id}: {kind.Effect} needs {field} above 0`
			)
		end
	end
end

return Pickups
