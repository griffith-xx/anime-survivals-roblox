--!strict

-- Elapsed run time to wave and boss numbers.

export type Config = {
	StartCount: number,
	PeakCount: number,
	PeakAt: number, -- seconds until PeakCount
	HpPerSecond: number,
	DamagePerSecond: number,
	BossEvery: number,
	MiniEvery: number,
	EndAt: number,
}

local Timeline = {}

-- Chasers to keep alive, HP multiplier, damage multiplier.
function Timeline.at(cfg: Config, elapsed: number): (number, number, number)
	local ramp = math.min(elapsed / cfg.PeakAt, 1)
	local count = math.floor(cfg.StartCount + (cfg.PeakCount - cfg.StartCount) * ramp)
	return count, 1 + elapsed * cfg.HpPerSecond, 1 + elapsed * cfg.DamagePerSecond
end

-- Bosses that should have spawned by now. The end mark has none.
function Timeline.bossesDue(cfg: Config, elapsed: number): number
	return math.min(elapsed // cfg.BossEvery, math.ceil(cfg.EndAt / cfg.BossEvery) - 1)
end

-- Minibosses that should have spawned by now. The end mark has none.
function Timeline.minisDue(cfg: Config, elapsed: number): number
	return math.min(elapsed // cfg.MiniEvery, math.ceil(cfg.EndAt / cfg.MiniEvery) - 1)
end

-- True from the end mark on: the final boss is due, and spawns once.
function Timeline.finalDue(cfg: Config, elapsed: number): boolean
	return elapsed >= cfg.EndAt
end

return Timeline
