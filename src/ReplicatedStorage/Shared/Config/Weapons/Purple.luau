-- An evolved weapon (Config.Evolutions): never offered or rolled, so it is not in Config.Unlocked.Weapons, and it has
-- no levels. Every Cooldown it waits Charge seconds, while the Blue and Red effects meet above the head, then it hits
-- everything within Radius of the player. Numbers are proposals (owner's decision on the look and the rules, 2026-12-10).
return {
	Name = "Purple",
	MaxLevel = 1,
	Icon = "rbxassetid://76477323225896", -- ids: scripts/ASSETS.md
	Description = "Charges, then blasts everything around you for huge damage. Evolved from Blue and Red.", -- what the weapon does, in a sentence
	Damage = 250,
	Cooldown = 12,
	Range = 0, -- not used: Purple hits everything within Radius of the player
	Radius = 120, -- studs, the whole camera view (owner, 2026-12-10); the Reach item enlarges it
	Charge = 1.5, -- seconds from the start of the wind-up to the blast
	PerLevel = { Damage = 0, Cooldown = 0, Radius = 0 },
	-- How Purple's wind-up and blast are drawn: a Blue orb and a Red orb hang Height studs above the player's root part,
	-- Apart studs either side, and meet during the first MeetShare of Charge; then one Purple orb
	-- (PurpleVFX.rbxm) grows from GrowFrom to 1 until the blast, which scales it up so that it reaches the circle.
	-- At the blast two rings open and a big star burst goes off (owner, 2026-12-22: prettier).
	Fx = {
		Ring = "rbxassetid://104081973168644", -- ui/vfx/MageRing_glow.png
		Pop = "rbxassetid://93573882547695", -- 4 x 4 star burst, ui/vfx/MageImpact_4x4.png
		PopSize = 40, -- studs across
		Color = Color3.fromRGB(170, 70, 255),
		Pale = Color3.fromRGB(230, 190, 255),
		Scale = 1, -- size of the Purple orb against the part as saved in PurpleVFX.rbxm
		Height = 8, -- studs above the root part (it was 4; raised, owner 2026-12-10)
		Apart = 4, -- studs from the middle at the start of the wind-up
		MeetShare = 0.6, -- share of the wind-up spent moving together
		GrowFrom = 0.6, -- the Purple orb's scale when it appears, against Scale
		OrbReach = 4, -- studs the unscaled Purple effect reaches from its middle; judged by eye in Studio 2026-12-10 against a 30-stud circle; the blast scales it up to Radius (proposal)
		BlastSeconds = 0.3, -- seconds the blast takes to grow to the circle; then its emitters stop and the last particles fade
		FlashColor = Color3.fromRGB(170, 70, 255), -- the screen flashes this colour at the blast (owner, 2026-12-10)
		FlashTransparency = 0.45, -- of the flash at its brightest
		FlashSeconds = 0.8, -- it fades to nothing over this long
	},
	Sound = {
		Id = "rbxassetid://106216387480279", -- once per blast, only for Purple's owner (owner gave the sound, 2026-12-10)
	},
}
