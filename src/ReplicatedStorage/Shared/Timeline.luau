--!strict

-- Elapsed run time to wave and boss numbers.

export type Config = {
	StartCount: number,
	PeakCount: number,
	PeakAt: number, -- seconds until PeakCount
	HpPerSecond: number,
	HpSquare: number, -- Hp also grows by (seconds * HpSquare)^2, so it keeps up with weapons later in the run
	DamagePerSecond: number,
	SpeedPerSecond: number, -- enemies walk 1 + seconds * SpeedPerSecond times their Config.Enemy.Speeds
	BossEvery: number,
	MiniEvery: number,
	EndAt: number,
}

local Timeline = {}

-- Chasers to keep alive, HP multiplier, damage multiplier.
function Timeline.at(cfg: Config, elapsed: number): (number, number, number)
	local ramp = math.min(elapsed / cfg.PeakAt, 1)
	local count = math.floor(cfg.StartCount + (cfg.PeakCount - cfg.StartCount) * ramp)
	local hp = 1 + elapsed * cfg.HpPerSecond + (elapsed * cfg.HpSquare) ^ 2
	return count, hp, 1 + elapsed * cfg.DamagePerSecond
end

-- The Hp multiplier of a boss: the straight line only, without the HpSquare term (owner, 2026-12-22: bosses stay as
-- they were while the early game is tuned).
function Timeline.bossHp(cfg: Config, elapsed: number): number
	return 1 + elapsed * cfg.HpPerSecond
end

-- The walking speed multiplier of every enemy but Death, which EnemyService leaves at its own speed.
function Timeline.speed(cfg: Config, elapsed: number): number
	return 1 + elapsed * cfg.SpeedPerSecond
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
