-- Companion spirits (owner, 2026-12-24): a crest with a row here has a spirit that floats by its owner and does a move by
-- itself. Keys are crest ids; the model is Assets/Spirits/<id>/<Model>Data and <Model>Clips (ModelBuild, ModelAnimator,
-- with a Walk clip), Info what the windows say the move does, Arm the bone the move turns, SeeThrough its
-- transparency. A row with Gather pulls in the XP gems that near its owner; one without cuts a lane (Range, Length,
-- Width, DamageHp). Design:
-- docs/superpowers/specs/2026-12-24-spirit-ronin-design.md. Every number is a proposal. This file requires nothing.
return {
	Starter = {
		Move = "Lucky Beckon",
		Info = "Pulls in XP gems",
		Model = "CloudNeko",
		Arm = "arm",
		SeeThrough = 0,
		Scale = 0.45, -- smaller than the others: the free one (owner, 2026-12-24)
		Every = { Basic = 25, Gold = 22, Rainbow = 19, Secret = 16 },
		Windup = 0.6, -- seconds it waves before the gems come
		Gather = 40, -- studs round its owner
	},
	Ronin = {
		Move = "Iai Flash",
		Info = "Slashes through a crowd",
		Model = "RoninSpirit",
		Arm = "arm.R",
		SeeThrough = 0.2, -- a ghost, so it is not taken for a player
		Scale = 0.65, -- of the model as exported
		Every = { Basic = 15, Gold = 13, Rainbow = 11, Secret = 9 }, -- seconds between moves, by the crest's tier
		Windup = 0.4, -- seconds it holds before it strikes
		Range = 55, -- studs: it strikes only when an enemy is this near
		Length = 50, -- the lane it cuts, from its owner
		Width = 10,
		DamageHp = 3, -- times the Hp a chaser has at that moment, times the player's damage
	},
}
