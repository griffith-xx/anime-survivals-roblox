-- An evolved weapon (Config.Evolutions: Lightning at its top level plus a Haste, from a chest; owner, 2026-12-23): never
-- offered or rolled, so it is not in Config.Unlocked.Weapons, and it has no levels. Bolts strike random enemies in range
-- and each one jumps on to the nearest enemy not yet hit, again and again. Numbers are proposals.
local Lightning = require(script.Parent.Lightning)

return {
	Name = "ChainStorm",
	Title = "Chain Storm", -- shown to players
	MaxLevel = 1,
	Icon = "rbxassetid://127593515925528", -- ids: scripts/ASSETS.md
	Description = "Lightning that leaps from enemy to enemy. Evolved from Lightning and Haste.",
	Damage = 55, -- of each enemy in a chain
	Cooldown = 1.2, -- Haste shortens it
	Range = 40, -- how far the first strikes reach
	Targets = 3, -- bolts a cast; Clone Scroll adds bolts
	Jumps = 6, -- enemies each bolt jumps on to
	Splash = 16, -- studs a bolt can jump; the Reach item enlarges it
	PerLevel = { Damage = 0, Cooldown = 0, Targets = 0, Splash = 0 },
	-- A look only; the server already hit. The strike from the sky is Lightning's, in gold, and each jump is a Beam.
	Fx = {
		Bolt = "rbxassetid://78609003751620", -- ChainBolt_beam, scripts/ASSETS.md
		Node = "rbxassetid://93573882547695", -- the 4 x 4 star burst (ui/vfx/MageImpact_4x4.png) on each enemy
		Gold = Color3.fromRGB(255, 190, 20),
		Core = Color3.fromRGB(255, 250, 200),
		NodeColor = Color3.fromRGB(60, 220, 255),
		StrikeSize = 16, -- studs, the side of the sky strike's cell
		Width = 4, -- studs across the jump's Beam
		NodeSize = 5,
		JumpSeconds = 0.045, -- between one jump and the next, so the chain is seen to travel
		Seconds = 0.22, -- a jump's bolt lasts
	},
	Sound = table.clone(Lightning.Sound), -- Lightning's, until it gets its own
}
