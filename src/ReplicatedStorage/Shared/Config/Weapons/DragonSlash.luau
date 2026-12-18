-- An evolved weapon (Config.Evolutions: Whip at its top level plus a Vitality, from a chest; owner, 2026-12-18): never
-- offered or rolled, so it is not in Config.Unlocked.Weapons, and it has no levels. Like the Whip it fires only when an
-- enemy is in reach, but it cuts the whole circle round the player and blows every non-boss out of it. Numbers are proposals.
local swing = table.clone(require(script.Parent.Whip).Fx.Swing) -- the Whip's flipbook, twice (front and back), in purple
swing.Color = Color3.fromRGB(170, 70, 255)
swing.Seconds = 0.45
-- The picture's arc ends at 0.45 of its cell (make_whip_swing.py OUTER); the Whip's Radius = 0.9 draws it at about half its reach.
-- Here the arc is drawn right at the edge of the circle that hits.
swing.Radius = 0.45
swing.Reach = 1

return {
	Name = "DragonSlash",
	Title = "Dragon Slash", -- shown to players
	MaxLevel = 1,
	Icon = "rbxassetid://138959294959674", -- ids: scripts/ASSETS.md
	Description = "Purple wind cuts all around you and blows everything away. Evolved from Whip and Vitality.", -- what the weapon does, in a sentence
	Damage = 60,
	Cooldown = 1.6, -- Haste shortens it
	Range = 0, -- not used: it hits everything within Radius of the player
	Radius = 22, -- studs, the whole circle; the Reach item enlarges it
	Knockback = 10, -- studs a hit enemy is blown away from the player; bosses are not pushed
	PerLevel = { Damage = 0, Cooldown = 0, Radius = 0 },
	-- Two Whip flipbooks turned half a circle apart make one full turn of wind; a purple ring and a burst of sparks
	-- fly out to the edge. A look only; the server already hit.
	Fx = {
		Swing = swing,
		Ring = Color3.fromRGB(150, 60, 255),
		Sparks = 40, -- particles in the burst
		SparkSeconds = 0.35, -- they fly to the edge of the circle in this long
	},
	Sound = table.clone(require(script.Parent.Whip).Sound), -- the Whip's, once per cut and only for the owner, until it gets its own
}
