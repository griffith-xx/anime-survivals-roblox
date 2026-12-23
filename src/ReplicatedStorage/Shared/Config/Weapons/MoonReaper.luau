-- An evolved weapon (Config.Evolutions: Katana at its top level plus a Might, from a chest; owner, 2026-12-23): never
-- offered or rolled, so it is not in Config.Unlocked.Weapons, and it has no levels. A scythe that swings like the Katana
-- but far wider and further, leaving a purple stroke hung with glowing crescent moons (owner, 2026-12-23, from a picture:
-- it first threw a wave forward, which the owner replaced with this). Numbers are proposals.
local Katana = require(script.Parent.Katana)

local cut = table.clone(Katana.Fx) -- the same swing, with a longer blade and a moonlight slash behind it
cut.BladeLength = 5 -- studs tall, the scythe (Assets/Weapons/MoonReaper)
cut.TrailColorStart = Color3.fromRGB(225, 215, 255)
cut.TrailColorEnd = Color3.fromRGB(110, 70, 255)

return {
	Name = "MoonReaper",
	Title = "Moon Reaper", -- shown to players
	MaxLevel = 1,
	Icon = "rbxassetid://92442373474181", -- ids: scripts/ASSETS.md
	Description = "A huge sweeping cut that scatters crescent moons. Evolved from Katana and Might.",
	Damage = 60,
	Cooldown = 0.7, -- Haste shortens it
	Range = 26, -- the Reach item enlarges it
	Arc = 240,
	PerLevel = { Damage = 0, Cooldown = 0, Range = 0, Arc = 0 },
	Always = true, -- cuts on every cooldown, at the way the player faces when nothing is in reach (owner, 2026-12-23)
	Fx = cut,
	-- Looks only; the server already hit. Both pictures carry their own colour (scripts/make_moon_reaper.py).
	-- The stroke: a flipbook on the ground, its Radius (share of a cell) laid on the edge of the cut.
	SweepFx = {
		Texture = "rbxassetid://124061601593484", -- MoonSweep240_4x4
		Color = Color3.new(1, 1, 1),
		Grid = 4,
		Frames = 16,
		Seconds = 0.75,
		Height = 0.6, -- studs above the ground
		Radius = 0.45,
		Reach = 1,
	},
	-- The moons: they appear one after another behind the blade, turning, and hang there a moment.
	MoonFx = {
		Texture = "rbxassetid://81095495198177", -- MoonMoon
		Count = 16,
		Size = NumberRange.new(3, 7), -- studs across
		Lifetime = 0.5,
		Spark = Color3.fromRGB(190, 225, 255),
	},
}
