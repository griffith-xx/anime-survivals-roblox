-- An evolved weapon (Config.Evolutions: Blast Tag at its top level plus a Magnet, from a chest; owner, 2026-12-23): never
-- offered or rolled, so it is not in Config.Unlocked.Weapons, and it has no levels. A talisman lands on the thickest
-- crowd in reach and blasts; every enemy a blast kills blows up in turn, one after another. Numbers are proposals.
local BlastTag = require(script.Parent.BlastTag)

return {
	Name = "ChainTalisman",
	Title = "Chain Talisman", -- shown to players
	MaxLevel = 1,
	Icon = "rbxassetid://76370379603204", -- ids: scripts/ASSETS.md
	Description = "A talisman blast, and whatever it kills explodes too. Evolved from Blast Tag and Magnet.",
	Tag = true, -- put down and blasted after Delay (see WeaponService:_stepTags)
	Dense = 20, -- enemies tried to find the thickest crowd
	Damage = 130, -- each blast, chained ones too: enough to kill a chaser up to about 10:00, so the chain goes on
	Cooldown = 1.5,
	Range = 30, -- studs: how far from the player the first talisman can land
	Radius = 11, -- studs; the Reach item enlarges it
	Delay = 0.8, -- seconds, in run time, from the first talisman to its blast
	ChainDelay = 0.18, -- seconds from a kill to the blast on it
	ChainScale = 0.8, -- a chained blast's radius over the first one's
	ChainCap = 30, -- most chained blasts from one throw
	PerLevel = { Damage = 0, Cooldown = 0, Radius = 0 },
	-- A look only, drawn in code: an upright paper talisman where each blast will be, a chain from the blast that killed
	-- to the one it sets off, and a burst with a ring and paper scraps.
	Fx = {
		Talisman = "rbxassetid://96692214128907", -- SanctuaryTalisman
		TalismanSize = Vector2.new(2.2, 4.4), -- studs
		Chain = "rbxassetid://130766487935049", -- ChainLink_beam
		ChainColor = Color3.fromRGB(175, 95, 255),
		Ring = "rbxassetid://104081973168644", -- MageRing_glow
		Burst = "rbxassetid://93573882547695", -- the 4 x 4 star burst (ui/vfx/MageImpact_4x4.png)
		Color = Color3.fromRGB(255, 160, 40),
		Core = Color3.fromRGB(255, 230, 140),
		SoundGap = 0.12, -- seconds: a chain crackles instead of playing thirty at once
	},
	Sound = table.clone(BlastTag.Sound), -- Blast Tag's, until it gets its own
}
