return {
	Name = "Pistol",
	Splash = 2, -- studs: everyone within this of the target is hurt too; the Reach item enlarges it
	ReachScale = 2, -- the Reach item acts twice as strongly on it as on the katana (owner, 2026-12-09)
	Icon = "rbxassetid://140650649143220", -- ids: scripts/ASSETS.md
	Description = "Shoots the nearest enemy; the shot also hurts the enemies next to it.", -- what the weapon does, in a sentence
	Damage = 6, -- owner, 2026-12-22: was 8, the Balance sheet showed it far above the rest
	Cooldown = 0.4,
	Range = 32,
	Targets = 1,
	PerLevel = { Damage = 2, Cooldown = -0.02 }, -- owner, 2026-12-22: was Damage 3, Cooldown -0.03
	-- How the Pistol is drawn: a gun of boxes floats beside its player and each shot is a bullet that flies to the target.
	-- Numbers are proposals.
	Fx = {
		Side = 2.5, -- studs to the player's right
		Hover = 2, -- studs above the middle of the player
		BulletSpeed = 160, -- studs per second; only how a shot looks, the hit is already done
		BulletWidthPerSplash = 0.3, -- studs of bullet width per stud of splash radius
		BulletLength = 1.2,
		BulletColor = Color3.fromRGB(255, 220, 90),
		Length = 3, -- studs, the longest side of the model; bullets start half of it ahead of the middle
		Bob = 0.5, -- studs up and down while it floats
		BobSeconds = 1.6, -- one full bob
		TurnSpeed = 8, -- per second: the share of the way to the target it turns each second (higher is snappier)
	},
	Sound = {
		Id = "rbxassetid://134433784971088", -- once per shot, only for the pistol's owner
		PitchSpread = 0.1, -- each shot plays at 1 plus or minus this PlaybackSpeed
		Volume = 0.25, -- quieter than Config.Sound.Volume: the pistol fires every 0.4 s (proposal)
		Gap = 0.8, -- seconds at least between two shot sounds; a shot inside it is silent (proposal)
	},
}
