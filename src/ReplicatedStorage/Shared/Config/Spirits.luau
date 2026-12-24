-- Companion spirits (owner, 2026-12-24): a crest with a row here has a spirit that floats by its owner and does a move by
-- itself. Keys are crest ids; the model is Assets/Spirits/<id>/<id>SpiritData and <id>SpiritClips (ModelBuild,
-- ModelAnimator, its sword arm is the bone arm.R). Design: docs/superpowers/specs/2026-12-24-spirit-ronin-design.md.
-- Every number is a proposal. This file requires nothing.
return {
	Ronin = {
		Move = "Iai Flash",
		Scale = 0.65, -- of the model as exported
		Every = { Basic = 15, Gold = 13, Rainbow = 11, Secret = 9 }, -- seconds between moves, by the crest's tier
		Windup = 0.4, -- seconds it holds before it strikes
		Range = 55, -- studs: it strikes only when an enemy is this near
		Length = 50, -- the lane it cuts, from its owner
		Width = 10,
		DamageHp = 3, -- times the Hp a chaser has at that moment, times the player's damage
	},
}
