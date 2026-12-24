-- Companion spirits (owner, 2026-12-24): a crest with a row here has a spirit beside its owner that does a move by itself.
-- Keys are crest ids; the model is Assets/Spirits/<id>/<Model>Data and <Model>Clips (ModelBuild, ModelAnimator, with a
-- Walk clip, and an Idle one for Ground), Info what the windows say the move does, Arm the bone the move turns (OtherArm
-- turns with it). A spirit floats, or with Ground walks on the floor. A row with Gather pulls in the XP gems that near
-- its owner; one with Push throws the enemies that near PushBy studs out, unhurt; one with Radius holds the thickest crowd
-- within Range (Hold, the share of speed lost; Pull drags it together) and blows it up (DamageHp); one with Strikes calls lightning on that many of the
-- nearest enemies within Range (Splash, DamageHp);
-- one with Ray shoots light at the one enemy with the most Hp within Range (DamageHp);
-- one with Hops slides from the nearest enemy within Range to the next, Jump studs at most, hurting and freezing each
-- (DamageHp, FreezeSeconds);
-- one with Burn flies down a lane (Range, Length, Width) and leaves it burning that many seconds (DamageHp each half
-- second); one with Gold gives its owner that much base Gold, multiplied like the rest of the run's Gold;
-- one with Drain drinks from the nearest enemy within Range and heals its owner Heal, unhurt;
-- one with Ward shields every living player for that many seconds once an enemy is within Near of its owner;
-- one with Smoke slows everyone that near its owner (Slow, SlowSeconds), unhurt; any other cuts a lane (Range, Length, Width, DamageHp). Design: docs/superpowers/specs/2026-12-24-spirit-ronin-design.md. Every number is a proposal. This file
-- requires nothing.
return {
	Starter = {
		Move = "Lucky Beckon",
		Info = "Pulls in XP gems",
		Model = "CloudNeko",
		Arm = "arm",
		Scale = 0.45, -- smaller than the others: the free one (owner, 2026-12-24)
		Every = { Basic = 25, Gold = 22, Rainbow = 19, Secret = 16 },
		Windup = 0.6, -- seconds it waves before the gems come
		Gather = 40, -- studs round its owner
	},
	Gun = {
		Move = "Showdown",
		Info = "Pushes enemies away",
		Model = "ShibaCowboy",
		Arm = "arm.R",
		OtherArm = "arm.L",
		Ground = true, -- a dog walks (owner, 2026-12-24)
		Scale = 0.5,
		Every = { Basic = 20, Gold = 17, Rainbow = 14, Secret = 12 },
		Windup = 0.25, -- seconds before it shoots
		Push = 22, -- studs round its owner; it waits until an enemy is this near
		PushBy = 18,
	},
	Infinity = {
		Move = "Singularity",
		Info = "Pulls enemies in and blows them up",
		Model = "Nekomata",
		Arm = "tail.L", -- the two tails lash while it works
		OtherArm = "tail.R",
		Ground = true,
		Scale = 0.5,
		Every = { Basic = 12, Gold = 10, Rainbow = 8, Secret = 6 }, -- the strongest attacker (owner, 2026-12-24)
		Windup = 1.2, -- seconds it pulls before the blast
		Range = 40, -- studs: the thickest crowd this near is chosen
		Radius = 16, -- studs round that spot, pulled and then hit
		Pull = 20, -- studs a second toward the spot
		Hold = 0.9, -- share of walking speed lost while pulled
		PushBy = 6, -- studs the blast throws the survivors
		DamageHp = 8, -- times the Hp a chaser has at that moment, times the player's damage
	},
	Storm = {
		Move = "Thunderclap",
		Info = "Calls lightning on many enemies",
		Model = "ThunderWhelp",
		Arm = "jaw", -- it roars
		Scale = 0.45,
		Every = { Basic = 12, Gold = 10, Rainbow = 9, Secret = 7 },
		Windup = 0.4,
		Range = 40, -- studs from its owner
		Strikes = 8, -- the nearest enemies, each struck from the sky
		Splash = 4, -- studs round each strike that are hurt too
		DamageHp = 3, -- times the Hp a chaser has at that moment, times the player's damage
	},
	Onmyoji = {
		Move = "Five Seals",
		Info = "Freezes a crowd, then burns it",
		Model = "WhiteKitsune",
		Arm = "head", -- it lifts its head
		Ground = true,
		Scale = 0.5,
		Every = { Basic = 14, Gold = 12, Rainbow = 10, Secret = 8 },
		Windup = 1.2, -- seconds the star holds them
		Range = 40,
		Radius = 12,
		Seals = 5, -- talismans, one at each point of the star
		Hold = 1, -- frozen: they do not walk or hurt
		PushBy = 8,
		DamageHp = 5,
	},
	Shinobi = {
		Move = "Smoke Veil",
		Info = "Slows the enemies around you",
		Model = "NinjaFrog",
		Arm = "arm.R", -- it throws the bomb
		Ground = true,
		Scale = 0.5,
		Every = { Basic = 12, Gold = 10, Rainbow = 9, Secret = 7 },
		Windup = 0.35, -- seconds the arm is raised
		Smoke = 18, -- studs round its owner; it waits until an enemy is this near
		Slow = 0.6, -- share of walking speed lost
		SlowSeconds = 4,
	},
	Archmage = {
		Move = "Starlight Ray",
		Info = "Blasts the strongest enemy with light",
		Model = "WizardBunny",
		Arm = "arm.R", -- the wand arm
		Ground = true,
		Scale = 0.5,
		Every = { Basic = 30, Gold = 26, Rainbow = 22, Secret = 18 }, -- long, for the very strong hit (owner, 2026-12-24)
		Windup = 0.6, -- seconds the wand is raised
		Ray = true,
		Range = 45, -- studs from its owner
		DamageHp = 30, -- times the Hp a chaser has at that moment, times the player's damage: one enemy only, the boss hunter
	},
	Wanderer = {
		Move = "Belly Drum",
		Info = "Drums up Gold for you",
		Model = "Tanuki",
		Arm = "arm.L", -- both arms pat its belly
		OtherArm = "arm.R",
		Ground = true,
		Scale = 0.5,
		Every = { Basic = 45, Gold = 40, Rainbow = 35, Secret = 30 },
		Windup = 0.6, -- seconds it drums before the coins come
		Gold = 5,
	},
	Cryomancer = {
		Move = "Belly Slide",
		Info = "Slides through enemies, cutting and freezing",
		Model = "PiratePenguin",
		Arm = "arm.R", -- its sword, held out ahead
		Ground = true,
		Scale = 0.5,
		Every = { Basic = 14, Gold = 12, Rainbow = 10, Secret = 8 },
		Windup = 0.3,
		Range = 40, -- studs from its owner to the first one
		Hops = 8, -- enemies it goes through
		Jump = 15, -- studs at most from one to the next
		FreezeSeconds = 3, -- times the player's duration
		DamageHp = 2, -- times the Hp a chaser has at that moment, times the player's damage
	},
	Firewalker = {
		Move = "Phoenix Flight",
		Info = "Flies through a crowd and leaves it burning",
		Model = "Phoenix",
		Arm = "head", -- not turned: its wings do the work
		Scale = 0.5,
		Every = { Basic = 16, Gold = 14, Rainbow = 12, Secret = 10 },
		Windup = 0.4,
		Range = 45, -- studs: it flies only when an enemy is this near
		Length = 45, -- the lane it flies and leaves burning, from its owner
		Width = 9,
		Burn = 4, -- seconds the lane burns, in run time
		DamageHp = 0.5, -- each half second: times the Hp a chaser has at that moment, times the player's damage
	},
	Warlock = {
		Move = "Blood Drain",
		Info = "Drains an enemy and heals you",
		Model = "VampireBat",
		Arm = "jaw", -- it opens its mouth
		Scale = 0.5,
		Every = { Basic = 16, Gold = 14, Rainbow = 12, Secret = 10 },
		Windup = 0.35,
		Range = 30, -- studs from its owner
		Drain = true, -- the nearest enemy, which is not hurt
		Heal = 3, -- HP its owner gets back
	},
	Shaman = {
		Move = "Totem Ward",
		Info = "Shields the whole party",
		Model = "ShieldTotemTurtle",
		Arm = "tot1", -- the totem on its back shakes
		Ground = true,
		Scale = 0.5,
		Every = { Basic = 30, Gold = 27, Rainbow = 24, Secret = 20 },
		Windup = 0.3,
		Near = 15, -- studs: it waits until an enemy is this near its owner
		Ward = 3, -- seconds no contact or arrow damage reaches any living player
	},
	Ronin = {
		Move = "Iai Flash",
		Info = "Slashes through a crowd",
		Model = "RoninSpirit",
		Arm = "arm.R",
		Scale = 0.65, -- of the model as exported
		Every = { Basic = 15, Gold = 13, Rainbow = 11, Secret = 9 }, -- seconds between moves, by the crest's tier
		Windup = 0.4, -- seconds it holds before it strikes
		Range = 55, -- studs: it strikes only when an enemy is this near
		Length = 50, -- the lane it cuts, from its owner
		Width = 10,
		DamageHp = 3, -- times the Hp a chaser has at that moment, times the player's damage
	},
}
