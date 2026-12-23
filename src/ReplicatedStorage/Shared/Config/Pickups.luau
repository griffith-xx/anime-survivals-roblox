-- Pickups lie on the ground in a run and a player walks into one for an effect at once (owner, 2026-12-18; design:
-- docs/superpowers/specs/2026-12-18-pickups-design.md). A new kind is a row here and, for a new Effect, one function in
-- PickupService. All numbers are proposals. Model: Assets/Pickups/<Model>/<Model>.rbxm (Model defaults to the Id).
-- Icon: an rbxassetid:// string (the owner's PNG in ui/icons/pickups, scripts/ASSETS.md). Sound: an rbxassetid:// the owner gave,
-- played when a pickup is taken (the taker hears Chicken and Flame, everyone hears Hourglass).
return {
	GroundEvery = { 180, 240 }, -- seconds of run time between the pickups that lie down by themselves (owner: 3 to 4 minutes)
	EnemyChance = 0.001, -- the chance a killed enemy drops one where it died (owner: very small)
	TakeRadius = 4, -- studs from a pickup's middle at which a living player takes it
	Kinds = {
		{
			Id = "Chicken",
			Icon = "rbxassetid://98440576074834",
			Sound = "rbxassetid://137864647093506", -- chicken_heal, from the owner
			Title = "Chicken Leg",
			Effect = "heal",
			Weight = 3,
			Model = "Drumstick",
			Amount = 30, -- HP, up to max HP
		},
		{
			Id = "Flame",
			Icon = "rbxassetid://80266023582505",
			Sound = "rbxassetid://74449837492918", -- fire_spit, from the owner
			Title = "Fire Breath",
			Effect = "flame",
			Weight = 2,
			Seconds = 10, -- a second one while burning sets this back to 10, it does not add
			Every = 0.25, -- seconds between hits
			Damage = 12, -- per hit, times the holder's damage mod
			Length = 100, -- studs of the lane in front of the player (owner, 2026-12-18: far; it was 28, then 60)
			Width = 40, -- studs across it (owner, 2026-12-18: wide; it was 12, then 36)
		},
		{
			Id = "Hourglass",
			Icon = "rbxassetid://133817641060657",
			Sound = "rbxassetid://128776848961369", -- Hourglass sound, from the owner (replaced time_stop_3, 2026-12-18)
			Title = "Hourglass",
			Effect = "freeze",
			Weight = 1,
			Seconds = 10, -- every enemy stands still and hurts no one; a second one sets this back to 10
		},
		{
			Id = "Vortex",
			Icon = "rbxassetid://86178997105655",
			Sound = "rbxassetid://102186885117303", -- vortex, from the owner
			Title = "Vortex",
			Effect = "vacuum", -- every XP gem on the ground flies to the taker
			Weight = 2,
		},
		{
			Id = "Bell",
			Icon = "rbxassetid://100925608729212",
			Sound = "rbxassetid://111040136074734", -- purge_bell, from the owner; everyone hears it
			Title = "Purge Bell",
			Effect = "purge", -- every normal enemy dies; minibosses, Death and graves do not
			Weight = 1,
		},
	},
}
