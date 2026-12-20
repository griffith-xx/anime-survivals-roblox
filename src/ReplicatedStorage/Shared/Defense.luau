--!strict

-- The rules of the defensive items, one State for each player for the whole run (never on the character, so a respawn
-- does not reset it): Ward Charm, Blink Cloak, Phoenix Feather and Soul Vial. Numbers come from Config.Defense.

export type State = {
	wardReadyAt: number,
	dodgeAt: number,
	revived: boolean,
	leechFrom: number, -- start of the one-second window the heal is counted in
	leechSum: number, -- HP healed in that window
}

local Defense = {}

function Defense.new(): State
	return { wardReadyAt = 0, dodgeAt = 0, revived = false, leechFrom = -math.huge, leechSum = 0 }
end

-- True when the ward pops on this hit: it is held (level > 0) and recharged. It then recharges Recharge - PerLevel * level
-- seconds.
function Defense.ward(s: State, now: number, level: number, cfg: { Recharge: number, PerLevel: number }): boolean
	if level <= 0 or now < s.wardReadyAt then
		return false
	end
	s.wardReadyAt = now + cfg.Recharge - cfg.PerLevel * level
	return true
end

-- True when this hit is dodged. One roll (0 to 1) for each Window of seconds, so continuous contact damage does not roll
-- on every tick. The chance is PerLevel * level, at most Max.
function Defense.dodge(
	s: State,
	now: number,
	level: number,
	roll: number,
	cfg: { PerLevel: number, Max: number, Window: number }
): boolean
	if level <= 0 or now < s.dodgeAt then
		return false
	end
	s.dodgeAt = now + cfg.Window
	return roll < math.min(cfg.Max, cfg.PerLevel * level)
end

-- The share of max HP to stand up with, once for the whole run; nil when none is held or it was used.
function Defense.revive(s: State, level: number, cfg: { Hp: number, PerLevel: number }): number?
	if level <= 0 or s.revived then
		return nil
	end
	s.revived = true
	return cfg.Hp + cfg.PerLevel * (level - 1)
end

-- The HP a kill heals: PerLevel * level of max HP for each kill, and over any one second at most MaxPerSecond of max HP.
function Defense.leech(
	s: State,
	now: number,
	level: number,
	kills: number,
	maxHp: number,
	cfg: { PerLevel: number, MaxPerSecond: number }
): number
	if level <= 0 or kills <= 0 then
		return 0
	end
	if now - s.leechFrom >= 1 then
		s.leechFrom, s.leechSum = now, 0
	end
	local amount = math.min(kills * maxHp * cfg.PerLevel * level, cfg.MaxPerSecond * maxHp - s.leechSum)
	amount = math.max(0, amount)
	s.leechSum += amount
	return amount
end

return Defense
