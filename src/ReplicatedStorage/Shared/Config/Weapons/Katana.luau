return {
	Name = "Katana",
	Icon = "rbxassetid://90483375700866", -- ids: scripts/ASSETS.md
	Description = "Cuts every enemy in an arc toward the nearest one, swinging left and right in turn.", -- what the weapon does, in a sentence
	Damage = 12,
	Cooldown = 0.9,
	Range = 10.5,
	Arc = 120,
	PerLevel = { Damage = 4, Cooldown = -0.05, Range = 1, Arc = 20 }, -- owner, 2026-12-22: Damage was 5
	-- How a weapon with Arc is drawn: it floats by its player, glides to one end of the arc, sweeps, and floats at
	-- the other end until the next swing (owner's decision to keep it out, 2026-12-09; numbers are proposals).
	Fx = {
		WindUp = 0.06, -- seconds from where it floats to the start of the sweep
		Seconds = 0.2, -- the sweep
		TrailSeconds = 0.15,
		TrailColorStart = Color3.fromRGB(255, 255, 255), -- at the blade, white
		TrailColorEnd = Color3.fromRGB(255, 30, 30), -- where the slash fades, red
		TrailEmission = 0.3, -- 1 would add the colour to the green ground behind it and turn red to yellow (MISTAKE.md 22)
		BladeLength = 3.0, -- studs; the blade does not grow with levels or Reach (only the hit area and the trail do)
		Sway = 10, -- degrees it drifts to each side while it floats
		Bob = 0.5, -- studs up and down while it floats
		BobSeconds = 1.4, -- one full drift
		BankMin = 20, -- degrees: a rising or falling cut leans between these (a third of the cuts are level), but
		BankMax = 40, -- never so far that the slash goes into the ground: a longer reach leans less
		OvershootMin = 10, -- degrees each cut starts and ends outside the arc; at least this, so a leaning cut
		OvershootMax = 30, -- seen from above still covers it
	},
	Sound = {
		Id = "rbxassetid://134645482510411", -- once per swing, only for the katana's owner
		PitchSpread = 0.1, -- each hit plays at 1 plus or minus this PlaybackSpeed
	},
}
