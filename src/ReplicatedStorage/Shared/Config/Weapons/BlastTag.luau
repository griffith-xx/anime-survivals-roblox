return {
	Name = "BlastTag",
	Title = "Blast Tag", -- shown to players
	Icon = "rbxassetid://139714700346533", -- ids: scripts/ASSETS.md
	Description = "Sticks a talisman on the nearest enemy's spot; a moment later it blasts a circle.", -- what the weapon does, in a sentence
	Tag = true, -- put down where the nearest enemy in Range stands, blasts after Delay (see WeaponService:_stepTags)
	Damage = 24, -- one blast
	Cooldown = 2.5,
	Range = 26, -- studs: how far from the player an enemy can be tagged
	Radius = 9, -- studs; the Reach item enlarges it
	Delay = 1.2, -- seconds, in run time, from the tag to the blast
	PerLevel = { Damage = 10, Cooldown = -0.2, Radius = 0.8 },
	Sound = {
		Id = "rbxassetid://101241440614622", -- once per blast, only for the owner
		PitchSpread = 0.1,
		Volume = 0.1,
	},
	-- A look only, drawn in code and shared with Chain Talisman: an upright paper talisman where the blast will be, then a
	-- burst with a ring and paper scraps (WeaponFxController:_hang and _talismanBurst).
	Fx = {
		Talisman = "rbxassetid://96692214128907", -- SanctuaryTalisman
		TalismanSize = Vector2.new(2.2, 4.4), -- studs
		Ring = "rbxassetid://104081973168644", -- MageRing_glow
		Burst = "rbxassetid://93573882547695", -- the 4 x 4 star burst (ui/vfx/MageImpact_4x4.png)
		Color = Color3.fromRGB(255, 160, 40),
		Core = Color3.fromRGB(255, 230, 140),
	},
}
