--!strict
-- The lines of the Stats panel from what the server says about a player (LoadoutService.Stats): the multipliers of
-- Loadout.mods plus `hp`, their max HP. `boosted` marks a value that a kit, an upgrade or an item has changed.
export type Row = { label: string, value: string, boosted: boolean }
export type Base = { hp: number, speed: number, pickup: number }

local StatSheet = {}

-- A whole number without decimals, else one decimal: 16, 18.9.
local function number(value: number): string
	local tenths = math.round(value * 10) / 10
	return if tenths % 1 == 0 then string.format("%d", tenths) else string.format("%.1f", tenths)
end

-- How far a multiplier is from 1, in whole percent: 20 is +20%.
local function percent(multiplier: number): number
	return math.round((multiplier - 1) * 100)
end

local function signed(p: number): string
	return if p > 0 then `+{p}%` else `{p}%`
end

-- A stat the server has not sent yet shows as its starting value.
function StatSheet.rows(stats: { [string]: number }, base: Base): { Row }
	local function of(name: string): number
		return stats[name] or 1
	end
	local hp = stats.hp or base.hp
	local rows: { Row } = {
		{ label = "Max HP", value = number(hp), boosted = hp ~= base.hp },
	}
	local speed = percent(of("speed"))
	local walk = number(base.speed * of("speed"))
	table.insert(rows, {
		label = "Move speed",
		value = if speed == 0 then walk else `{walk}  {signed(speed)}`,
		boosted = speed ~= 0,
	})
	table.insert(rows, {
		label = "Damage",
		value = string.format("x%.2f", of("damage")),
		boosted = percent(of("damage")) ~= 0,
	})
	local function share(label: string, name: string)
		local p = percent(of(name))
		table.insert(rows, { label = label, value = signed(p), boosted = p ~= 0 })
	end
	share("Cooldown", "cooldown")
	share("Attack size", "size")
	table.insert(rows, {
		label = "Pickup range",
		value = number(base.pickup * of("pickup")),
		boosted = percent(of("pickup")) ~= 0,
	})
	share("Damage taken", "armor")
	share("XP gained", "xp")
	share("Gold earned", "gold")
	share("Luck", "luck")
	return rows
end

return StatSheet
