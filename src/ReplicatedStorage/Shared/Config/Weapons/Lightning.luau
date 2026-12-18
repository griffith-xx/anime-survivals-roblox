return {
	Name = "Lightning",
	Icon = "rbxassetid://84695497378426", -- ids: scripts/ASSETS.md
	Description = "Calls lightning down on random enemies nearby; each strike also hurts those around it.", -- what the weapon does, in a sentence
	Random = true, -- picks its Targets at random within Range, like the Lightning Ring of Vampire Survivors
	Damage = 20,
	Cooldown = 2,
	Range = 30,
	Targets = 1, -- strikes at level 1; PerLevel.Targets adds to it (rounded down)
	Splash = 0, -- studs: everyone within this of a strike is hurt too; none at level 1, so it hits one enemy; the Reach item enlarges it
	PerLevel = { Damage = 8, Cooldown = -0.15, Targets = 0.5, Splash = 1 }, -- one more strike every second level, a wider circle every level
	-- How Lightning is drawn: one ParticleEmitter flipbook strike on each struck enemy, and a flat flash that shows the
	-- splash circle. The texture is a sheet of 20 lightning frames in an 8 x 8 grid (the other cells are empty), so the
	-- particle lives Frames / Framerate seconds. A look only; the hit is already done on the server. Numbers are proposals.
	Fx = {
		Texture = "rbxassetid://14197146644", -- ids: scripts/ASSETS.md
		Frames = 20, -- cells of the sheet that hold a frame, counted from the top left
		Framerate = 60, -- frames a second; the strike lasts Frames / Framerate seconds
		Size = 12, -- studs, the side of one cell; the bolt fills it from the ground up
		Color = Color3.fromRGB(40, 130, 255), -- tints the white sheet blue
		LightEmission = 0.5, -- 1 would add the colour to the green ground behind it and turn blue to cyan (MISTAKE.md 22)
		FlashColor = Color3.fromRGB(40, 130, 255),
		FlashScale = 0.5, -- the circle on the ground is drawn this share of the Splash radius; the hit still uses all of it
		FlashTransparency = 0.5, -- where the flash starts; it fades to 1
	},
	Sound = {
		Id = "rbxassetid://103824816908379", -- once per cast, only for the owner
		PitchSpread = 0.1, -- each cast plays at 1 plus or minus this PlaybackSpeed
		Volume = 0.25, -- the sound is loud, but not deafening
	},
}
