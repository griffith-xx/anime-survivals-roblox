return {
	Name = "Red",
	Icon = "rbxassetid://125193042584683", -- ids: scripts/ASSETS.md
	Description = "Fires a bolt the way you face that hits everything in its lane and carries it to the end.", -- what the weapon does, in a sentence
	Damage = 8,
	Cooldown = 2,
	Range = 55, -- studs: how far in front of the player the bolt reaches; the Reach item lengthens it (owner, 2026-12-18: it was 30)
	Width = 8, -- studs across; the Reach item widens it; a hit enemy is carried to the end of the lane
	Splash = 10, -- studs: the bolt blasts a circle this wide where its lane ends, hurting everyone in it (the lane's damage again); the Reach item widens it
	LockAngle = 45, -- degrees either side of the way the character faces: the bolt locks on the nearest enemy in that 90 degree cone, else it goes straight ahead
	PerLevel = { Damage = 4, Cooldown = -0.2, Range = 1.5 },
	-- How Red's bolt is drawn: one orb (the part in RedVFX.rbxm, see WeaponFxController) flying from the player along the
	-- shot at Speed studs a second, a red swirl spinning on it, a burst where it leaves the player; at the end of the lane
	-- a ring, a star burst and sparks (owner, 2026-12-22: prettier).
	Fx = {
		Swirl = "rbxassetid://122972918807675", -- spins on the orb, ui/vfx/VoidSwirl_glow.png
		SwirlSize = 3, -- studs across
		Pop = "rbxassetid://93573882547695", -- 4 x 4 star burst, ui/vfx/MageImpact_4x4.png
		Ring = "rbxassetid://104081973168644", -- ui/vfx/MageRing_glow.png
		LightEmission = 0.3, -- of the swirl and the bursts: 1 turns red to yellow over the green ground (MISTAKE_INDEX 22)
		Speed = 240,
		Start = 4, -- studs ahead of the player's server position where the orb is first drawn, as the Kunai Fan's (owner, 2026-12-22)
		Blast = Color3.fromRGB(255, 40, 30), -- the blast at the end of the lane: a ring of this colour and sparks
		Scale = 0.5, -- size of the orb against the part as saved in RedVFX.rbxm; 2 doubles it, emitters and light too
		Trail = {
			Color = Color3.fromRGB(255, 0, 0),
			LightEmission = 0.3, -- 1 turns red into cream over the green ground, which adds red and green to yellow
			Width = 1, -- studs across at Scale 1; it grows and shrinks with Scale
			Seconds = 0.4, -- how long a bit of the trail lasts
		},
	},
	Sound = {
		Id = "rbxassetid://76669810270235", -- once per bolt, only for Red's owner
		PitchSpread = 0.1, -- each bolt plays at 1 plus or minus this PlaybackSpeed
	},
}
