-- An evolved weapon (Config.Evolutions: Whip at its top level plus a Vitality, from a chest; owner, 2026-12-18): never
-- offered or rolled, so it is not in Config.Unlocked.Weapons, and it has no levels. Like the Whip it fires only when an
-- enemy is in reach, but it cuts the whole circle round the player and blows every non-boss out of it. Numbers are proposals.
-- The vortex (owner, 2026-12-22: "beautiful and grand"; made with the roblox-vfx skill): two flipbooks drawn by
-- scripts/make_dragon_vortex.py and played together by WeaponFxController._lash, turned the same random way: the body
-- (wide, purple) and its core (thin, pale lilac, just above it). A swirl at the centre, spiral wind arms curling out, a big
-- slash running once round the circle, then a shock ring at the edge.
local vortex = {
	Texture = "rbxassetid://136981102118519", -- DragonVortex_4x4, scripts/ASSETS.md
	Grid = 4,
	Frames = 16,
	Seconds = 0.55, -- the whole flipbook
	Height = 0.6, -- studs above the ground
	Color = Color3.fromRGB(170, 70, 255),
	-- Radius = the picture's OUTER (make_dragon_vortex.py), so OUTER lands on the edge of the circle that hits: the slash
	-- runs just inside it (0.95) and the shock ring opens just past it.
	Radius = 0.46,
	Reach = 1,
}
local core = table.clone(vortex)
core.Texture = "rbxassetid://110864172375734" -- DragonVortexCore_4x4, scripts/ASSETS.md
core.Color = Color3.fromRGB(240, 210, 255)
core.Height = 0.65 -- over the body, so the two do not flicker

return {
	Name = "DragonSlash",
	Title = "Dragon Slash", -- shown to players
	MaxLevel = 1,
	Icon = "rbxassetid://138959294959674", -- ids: scripts/ASSETS.md
	Description = "Purple wind cuts all around you and blows everything away. Evolved from Whip and Vitality.", -- what the weapon does, in a sentence
	Damage = 60,
	Cooldown = 1.6, -- Haste shortens it
	Range = 0, -- not used: it hits everything within Radius of the player
	Radius = 28, -- studs, the whole circle; the Reach item enlarges it
	Knockback = 10, -- studs a hit enemy is blown away from the player; bosses are not pushed
	Crit = 0.5, -- its own chance of a critical hit, on top of the player's (owner, 2026-12-25)
	PerLevel = { Damage = 0, Cooldown = 0, Radius = 0 },
	-- The vortex (above), a purple ring and a burst of sparks flying out to the edge. A look only; the server already hit.
	Fx = {
		Vortex = vortex,
		Core = core,
		Ring = Color3.fromRGB(150, 60, 255),
		Sparks = 40, -- particles in the burst
		SparkSeconds = 0.35, -- they fly to the edge of the circle in this long
	},
	Sound = table.clone(require(script.Parent.Whip).Sound), -- the Whip's, once per cut and only for the owner, until it gets its own
}
