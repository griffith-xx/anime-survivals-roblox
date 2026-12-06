--!strict

export type Cfg = { Base: number, Step: number }

local XpCurve = {}

-- XP needed to leave `level`.
function XpCurve.needed(cfg: Cfg, level: number): number
	return cfg.Base + cfg.Step * (level - 1)
end

-- Adds gain to xp and levels up as often as it fills. Returns (level, xp, levelsGained).
function XpCurve.add(cfg: Cfg, level: number, xp: number, gain: number): (number, number, number)
	xp += gain
	local gained = 0
	while xp >= XpCurve.needed(cfg, level) do
		xp -= XpCurve.needed(cfg, level)
		level += 1
		gained += 1
	end
	return level, xp, gained
end

return XpCurve
