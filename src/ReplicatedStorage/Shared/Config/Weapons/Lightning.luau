return {
	Name = "Lightning",
	Icon = "rbxassetid://84695497378426", -- ids: scripts/ASSETS.md
	Description = "Calls lightning down on random enemies nearby; each strike also hurts those around it.", -- what the weapon does, in a sentence
	Random = true, -- picks its Targets at random within Range, like the Lightning Ring of Vampire Survivors
	Damage = 20,
	Cooldown = 2,
	Range = 30,
	Targets = 1, -- strikes at level 1; PerLevel.Targets adds to it (rounded down)
	Splash = 4, -- studs: everyone within this of a strike is hurt too; the Reach item enlarges it
	PerLevel = { Damage = 8, Cooldown = -0.15, Targets = 0.5 }, -- one more strike every second level
	-- How Lightning is drawn: a copy of the bolt in Assets/Weapons/Lightning drops onto each struck enemy, stays a
	-- moment and fades, and a flat flash shows the splash circle. A look only; the hit is already done on the server.
	-- Numbers are proposals.
	Fx = {
		Height = 10, -- studs, the bolt's long side; its tip stands on the ground at the target
		Drop = 12, -- studs above its final spot where it starts
		FallSeconds = 0.06,
		HoldSeconds = 0.1, -- how long it stays after landing
		FadeSeconds = 0.15,
		FlashColor = Color3.fromRGB(255, 220, 60),
		FlashTransparency = 0.5, -- where the flash starts; it fades to 1
	},
	Sound = {
		Id = "rbxassetid://103824816908379", -- once per cast, only for the owner
		PitchSpread = 0.1, -- each cast plays at 1 plus or minus this PlaybackSpeed
	},
}
