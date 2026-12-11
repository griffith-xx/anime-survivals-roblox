return {
	Name = "Lance",
	Icon = "rbxassetid://118693617771347", -- ids: scripts/ASSETS.md
	Description = "Thrusts a spear the way you face, hitting everything in front of you.", -- what the weapon does, in a sentence
	Damage = 30,
	Cooldown = 1.1,
	Range = 16, -- studs: how far in front of the player the thrust reaches; the Reach item lengthens it
	Width = 3.5, -- studs across; the Reach item widens it
	NoCarry = true, -- unlike Red, a hit enemy is not carried along
	PerLevel = { Damage = 10, Cooldown = -0.06, Range = 1.5 },
	-- How Lance is drawn: the spear (Assets/Weapons/Lance) floats by its player, pointing the way they face, and each
	-- cooldown it jabs out to the end of the lane and back. A look only; the hit is already done on the server.
	-- It fires whether or not an enemy stands in the lane, like Red. Numbers are proposals.
	Fx = {
		Length = 5, -- studs, the spear's long side
		Side = 2.2, -- studs to the player's right
		Hover = 1.5, -- studs above the middle of the player
		Bob = 0.4, -- studs up and down while it floats
		BobSeconds = 1.5, -- one full bob
		TurnSpeed = 10, -- per second: the share of the way to the facing it turns each second
		OutSeconds = 0.07, -- the jab out
		HoldSeconds = 0.05,
		BackSeconds = 0.18,
	},
	Sound = {
		Id = "rbxassetid://97812361823342", -- once per thrust, only for the owner
		PitchSpread = 0.1, -- each thrust plays at 1 plus or minus this PlaybackSpeed
	},
}
