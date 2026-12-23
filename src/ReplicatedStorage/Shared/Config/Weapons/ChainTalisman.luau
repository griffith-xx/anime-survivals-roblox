-- An evolved weapon (Config.Evolutions: Blast Tag at its top level plus a Magnet, from a chest; owner, 2026-12-23): never
-- offered or rolled, so it is not in Config.Unlocked.Weapons, and it has no levels. Five talismans ring the thickest
-- crowd in reach, chains cross it in a star and hold it still, and the whole ring blows up. Numbers are proposals.
local BlastTag = require(script.Parent.BlastTag)

return {
	Name = "ChainTalisman",
	Title = "Chain Talisman", -- shown to players
	MaxLevel = 1,
	Icon = "rbxassetid://76370379603204", -- ids: scripts/ASSETS.md
	Description = "A star of chained talismans holds a crowd still, then blows it apart. Evolved from Blast Tag and Magnet.",
	Tag = true, -- put down and blasted after Delay (see WeaponService:_stepTags)
	Dense = 20, -- enemies tried to find the thickest crowd
	Bind = true, -- enemies in the circle when it lands are frozen until the blast; bosses are not
	Damage = 300, -- one blast: enough to kill a chaser until late in the run
	Cooldown = 3.5,
	Range = 30, -- studs: how far from the player the star can land
	Radius = 13, -- studs; the Reach item enlarges it
	Delay = 1.2, -- seconds, in run time, from the talismans landing to the blast
	PerLevel = { Damage = 0, Cooldown = 0, Radius = 0 },
	-- A look only: Blast Tag's paper and burst (BlastTag.Fx), with chains and a ring.
	Fx = {
		Chain = "rbxassetid://130766487935049", -- ChainLink_beam
		ChainColor = Color3.fromRGB(255, 195, 40), -- gold, the chains and the ring (owner, 2026-12-23: nothing purple)
		Drop = 0.07, -- seconds between one talisman dropping and the next
		ShootAfter = 0.35, -- seconds until the chains shoot out
	},
	Sound = table.clone(BlastTag.Sound), -- Blast Tag's, until it gets its own
}
