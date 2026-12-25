--!strict
-- Daily reward rules without Roblox (docs/superpowers/specs/2026-12-25-daily-reward-monetization-design.md): one claim a
-- UTC day, the calendar loops over the rows of Config.Daily, and a missed day does not reset it. A save is
-- { Day = day of the last claim, Claims = how many claims so far }.

export type Row = { Gold: number?, Chest: string? }
export type Save = { Day: number?, Claims: number? }

local Daily = {}

function Daily.day(unix: number): number
	return math.floor(unix / 86400)
end

function Daily.ready(saved: Save?, today: number): boolean
	return saved == nil or saved.Claims == nil or saved.Claims == 0 or today > (saved.Day or 0)
end

-- The reward of a claim made on `today` and the save after it, or nil when today's is taken.
function Daily.claim(saved: Save?, today: number, rows: { Row }): (Row?, Save?)
	if not Daily.ready(saved, today) then
		return nil, nil
	end
	local claims = saved and saved.Claims or 0
	return rows[claims % #rows + 1], { Day = today, Claims = claims + 1 }
end

-- How many days of the week on show are taken. Just after the last day the week stays full until the next one is due.
function Daily.taken(claims: number, ready: boolean, count: number): number
	local taken = claims % count
	if taken == 0 and claims > 0 and not ready then
		return count
	end
	return taken
end

-- Stops the server at start on a row that gives nothing, two things or a chest that does not exist.
function Daily.validate(rows: { Row }, chests: { [string]: any })
	for day, row in rows do
		assert((row.Gold == nil) ~= (row.Chest == nil), `Config.Daily[{day}]: one of Gold or Chest`)
		assert(
			row.Gold == nil or (row.Gold > 0 and row.Gold % 1 == 0),
			`Config.Daily[{day}].Gold: a whole number above 0`
		)
		assert(row.Chest == nil or chests[row.Chest] ~= nil, `Config.Daily[{day}].Chest: no chest {row.Chest}`)
	end
end

return Daily
