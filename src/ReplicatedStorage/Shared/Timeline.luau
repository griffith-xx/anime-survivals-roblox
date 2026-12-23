--!strict

-- Elapsed run time to wave and miniboss numbers.

export type Config = {
	StartCount: number,
	PeakCount: number,
	PeakAt: number, -- seconds until PeakCount
	HpPerSecond: number,
	HpSquare: number, -- Hp also grows by (seconds * HpSquare)^2, so it keeps up with weapons later in the run
	DamagePerSecond: number,
	SpeedPerSecond: number, -- enemies walk 1 + seconds * SpeedPerSecond times their Config.Enemy.Speeds
	MiniEvery: number,
	PackEvery: number,
	PackSize: number,
	EventFrom: number,
	EventEvery: number,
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

-- The walking speed multiplier of every enemy but Death, which EnemyService leaves at its own speed.
function Timeline.speed(cfg: Config, elapsed: number): number
	return 1 + elapsed * cfg.SpeedPerSecond
end

-- Minibosses that should have spawned by now: one every MiniEvery, and a pack of PackSize more every PackEvery. The
-- end mark has none.
function Timeline.minisDue(cfg: Config, elapsed: number): number
	local singles = math.min(elapsed // cfg.MiniEvery, math.ceil(cfg.EndAt / cfg.MiniEvery) - 1)
	local packs = math.min(elapsed // cfg.PackEvery, math.ceil(cfg.EndAt / cfg.PackEvery) - 1)
	return singles + packs * cfg.PackSize
end

-- Set pieces that should have happened by now: one at EventFrom, then every EventEvery, all before the end mark.
function Timeline.eventsDue(cfg: Config, elapsed: number): number
	if elapsed < cfg.EventFrom then
		return 0
	end
	local most = math.ceil((cfg.EndAt - cfg.EventFrom) / cfg.EventEvery)
	return math.min((elapsed - cfg.EventFrom) // cfg.EventEvery + 1, most)
end

-- True from the end mark on: the final boss is due, and spawns once.
function Timeline.finalDue(cfg: Config, elapsed: number): boolean
	return elapsed >= cfg.EndAt
end

return Timeline
