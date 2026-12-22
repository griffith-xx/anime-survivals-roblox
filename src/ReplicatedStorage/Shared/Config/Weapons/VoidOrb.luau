return {
	Name = "VoidOrb",
	Title = "Void Orb", -- shown to players
	Icon = "rbxassetid://70456153894837", -- ids: scripts/ASSETS.md
	Description = "Drops a black orb that drags enemies in, then bursts. Bosses are not dragged.", -- what the weapon does, in a sentence
	Damage = 3, -- every Tick while it pulls; low, it is a crowd control weapon (owner, 2026-12-22)
	Cooldown = 7,
	Range = 35, -- studs: how far from the player an enemy can be for the orb to land on it
	Radius = 10, -- studs; the Reach item enlarges it
	Duration = 2, -- seconds it pulls; Arcane Focus lengthens it
	Tick = 0.5, -- seconds between hits while it pulls
	Pull = 14, -- studs a second it drags each enemy in its circle toward the middle (enemies walk 8 to 10.5), never past it
	Spin = 6, -- studs a second it swirls them round the middle as they come in
	HoldSlow = 0.9, -- share of walking speed lost by what it holds, so nothing walks out
	HoldSeconds = 0.2, -- how long the hold lasts after the last tick that caught it
	BlastMult = 2, -- the burst at the end hurts this many times Damage
	PerLevel = { Damage = 1.5, Cooldown = -0.3, Radius = 1, Duration = 0.2 },
	Fx = {
		Color = Color3.fromRGB(170, 40, 255), -- the thin violet parts that glow: the orb's rim and the sparks
		Dark = Color3.fromRGB(14, 0, 24), -- the black of the whirl, the haze, the smoke and the burst (LightEmission 0)
		LightEmission = 0.2, -- of the sparks and the burst: more adds the ground's colour and they stop reading purple
		Core = 3, -- studs; the orb of particles is sized from this
		Heart = "rbxassetid://121558801750809", -- the black middle with a spiked rim, ui/vfx/VoidCore.png
		Swirl = "rbxassetid://122972918807675", -- the spiral turning round it, ui/vfx/VoidSwirl_glow.png
		Glow = "rbxassetid://122095575054638", -- the soft light behind, ui/vfx/GlowSoft.png
		Hole = "rbxassetid://118200147893817", -- 4 x 4 flipbook of the whirl on the ground, ui/vfx/VoidHole_4x4.png
		Ring = "rbxassetid://104081973168644",
		Pop = "rbxassetid://93573882547695",
	},
	Sound = {
		Id = "rbxassetid://126285860706200", -- the pull, when the orb drops (blackhole_suck)
		Volume = 0.4, -- proposal
		PitchSpread = 0.05,
		EndId = "rbxassetid://103156905095207", -- the burst at the end (void_implosion_2)
		EndVolume = 0.9, -- its own volume: the burst is short and low, at 0.4 it was not heard (proposal)
	},
}
