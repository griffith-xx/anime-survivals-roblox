return {
	Name = "SpiritOwl",
	Title = "Spirit Owl", -- shown to players
	Icon = "rbxassetid://70501570164779", -- ids: scripts/ASSETS.md
	Description = "Spirit owls circle you and dive at the farthest enemies in reach, where shooters and stragglers stand.", -- what the weapon does, in a sentence
	Damage = 7,
	Cooldown = 0.8,
	Range = 45, -- studs: an owl dives at one of the farthest enemies within this
	Owls = 1, -- one more at levels 3 and 5; Clone Scroll adds none
	Splash = 2, -- studs: everyone within this of the target is hurt too; the Reach item enlarges it
	Farthest = true, -- it picks the farthest enemies in Range, not the nearest (see EnemyService:HitNearest)
	PerLevel = { Damage = 3, Cooldown = -0.03, Owls = 0.5 },
	-- How the owls look: a glowing orb for each, circling the player, diving at its target and back. A look only; the
	-- owner's model can replace the orb. Numbers are proposals.
	Fx = {
		Color = Color3.fromRGB(230, 220, 255),
		Size = 1.4, -- studs, the orb drawn if the model is missing
		ModelSize = 3, -- studs across the owl model (Assets/Weapons/SpiritOwl)
		Trail = "rbxassetid://105207163837572", -- ui/vfx/OwlSparkle_beam.png
		Pop = "rbxassetid://93573882547695", -- where a dive lands
		Radius = 3, -- studs from the player
		Hover = 4, -- studs above the middle of the player
		Bob = 0.4,
		TurnSpeed = 1.2, -- radians a second round the player
		DiveSeconds = 0.3,
	},
	Sound = {
		Id = "rbxassetid://124654568766814", -- once per dive, only for the owner; quiet, it comes every 0.8 s (spirit_owl)
		Volume = 0.15, -- proposal
		PitchSpread = 0.1,
	},
}
