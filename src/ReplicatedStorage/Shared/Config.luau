-- Every tunable lives here. Values marked (proposal) in the plan are builder choices, not owner decisions.
local Config = {}

Config.Net = {
	TickRate = 15, -- server sim and snapshot rate, Hz
	PacketBytes = 800, -- UnreliableRemoteEvent drops payloads over 900 bytes
	PosScale = 8, -- position quantum is 1 / PosScale studs
	WorldHalfExtent = 4096,
	StaleSeconds = 1, -- an enemy unseen this long is removed on the client
}

-- Speeds, Hp and ContactDps are indexed by enemy kind: 1 chaser, 2 boss, 3 shooter.
Config.Enemy = {
	Capacity = 1024,
	SpawnRingMin = 20,
	SpawnRingMax = 70,
	StopRadius = 2.5,
	Speeds = { 6, 5, 4 }, -- studs per second; the player walks 16. It was { 10, 8, 6 }: they closed in too fast
	Y = 1.5, -- chaser centre height, used by weapon effects
	Looks = { "Goblin", "CaveBat", "RockBeetle" }, -- chaser models in Assets/Enemies/Minions
	ShooterLook = "GoblinArcher", -- shooter model, also in Minions
	ShooterBoxes = 60, -- its ModelBoxes: more, since the bow is kept whole and at 40 the top of the head was lost
	ShooterWholeBones = { bow = true, arrow = true },
	ModelScale = 0.5, -- the models are about twice the size of a chaser
	BossLook = "GoblinKing", -- boss model in Assets/Enemies/Bosses, used by every boss
	BossScale = 0.42, -- 28.7 studs tall in the file, about 12 in game (proposal)
	ModelBoxes = 20, -- parts drawn per model, biggest first (the data has 53 to 69)
	AnimatedModels = 60, -- the models nearest a player move every frame
	FarAnimationEvery = 4, -- the others move once in this many frames
	Hp = { 20, 1500, 20 }, -- at the start of the run (proposal)
	Heavy = { [2] = true }, -- not pushed or held back by the crowd
	GridCell = 4, -- SpatialGrid cell size, must be at least SeparationRadius
	SeparationRadius = 2, -- chaser body width
	SeparationMaxNeighbors = 6,
	CrowdLimit = 2, -- an enemy overlapped by this many others stops advancing (measured in tests/CrowdSim)
	ContactDps = { 1, 10, 1 }, -- damage per second to a player for each enemy touching them (proposal)
}

-- The run clock: waves grow to PeakCount, a boss every BossEvery, the run is won at EndAt.
Config.Timeline = {
	StartCount = 60,
	PeakCount = 200, -- the most enemies at once (owner, 2026-12-08)
	PeakAt = 1200,
	SpawnPerTick = 30,
	HpPerSecond = 1 / 600,
	DamagePerSecond = 1 / 900,
	BossEvery = 300, -- owner's decision
	EndAt = 1800, -- owner's decision
}

-- Shooters walk like chasers, and now and then stop to shoot an arrow in a random direction (proposals).
Config.Shooter = {
	Share = 0.1, -- of the enemies a wave spawns
	From = 60, -- seconds before the first shooter
	FireEvery = 3, -- average seconds between shots of one shooter
	AttackSeconds = 1.6, -- it stands this long: the length of the model's Attack clip
	ReleaseSeconds = 1.1, -- when in the attack the arrow leaves, as in that clip
	Speed = 20,
	Life = 4,
	Damage = 5, -- per bullet, grown by run time
	HitRadius = 1.5,
	Capacity = 120, -- live bullets
	ArrowScale = 1, -- of the arrow in the shooter's model data; at the model's own scale it is too thin to see
	Y = 1.5,
}

-- A killed boss drops a chest; walking into it opens it (owner's decision). Numbers are proposals.
Config.Chest = {
	OpenRadius = 3,
	Seconds = 5, -- the opening screen closes by itself
	Odds = { 50, 25, 12, 7, 4, 2 }, -- weight of getting 1, 2, ... 6 upgrades (owner approved, 2026-12-08)
	ModelScale = 0.8, -- 6.5 studs wide in the data
}

-- Co-op death rules. ReviveSeconds and ReviveHp are the owner's; the rest are proposals.
Config.Party = {
	ReviveSeconds = 30,
	ReviveHp = 0.5, -- share of MaxHp
	FrameHalfX = 50, -- the shared frame no living player can leave
	FrameHalfZ = 35,
	FrameMargin = 10, -- how far past it the server tolerates before pulling a player back
	CorpseRadius = 15,
	CorpseBuff = 1.5, -- damage and toughness of enemies near a corpse
	CoffinSize = Vector3.new(4.5, 7, 3),
	CoffinColor = Color3.fromRGB(110, 70, 40),
}

-- Weapons fire on the server by themselves. All hitscan: the nearest Targets enemies within Range, or, for a
-- weapon with Arc (degrees), every enemy within Range inside that arc. Each level adds PerLevel. All numbers and the list itself are builder proposals.
Config.Weapons = {
	Bolt = {
		Name = "Bolt",
		Damage = 15,
		Cooldown = 0.5,
		Range = 30,
		Targets = 3,
		PerLevel = { Damage = 5, Cooldown = -0.03 },
	},
	Lance = {
		Name = "Lance",
		Damage = 40,
		Cooldown = 1.2,
		Range = 45,
		Targets = 1,
		PerLevel = { Damage = 10, Cooldown = -0.08 },
	},
	Pistol = {
		Name = "Pistol",
		Splash = 2, -- studs: everyone within this of the target is hurt too; the Reach item enlarges it
		ReachScale = 2, -- the Reach item acts twice as strongly on it as on the katana (owner, 2026-12-09)
		Icon = "rbxassetid://140650649143220", -- ids: scripts/ASSETS.md
		Damage = 8,
		Cooldown = 0.4,
		Range = 32,
		Targets = 1,
		PerLevel = { Damage = 3, Cooldown = -0.03 },
	},
	Blue = {
		Name = "Blue",
		Icon = "rbxassetid://134144631887709", -- ids: scripts/ASSETS.md
		Damage = 4, -- per round
		Cooldown = 3,
		Range = 0, -- not used: Blue hits everything within Radius of the player
		Radius = 8, -- studs; the Reach item enlarges it
		Knockback = 2, -- studs a hit enemy slides away per round, in Config.Knockback.Seconds
		Rounds = 4, -- hits and pushes in one pulse, RoundGap seconds apart, while the orbs turn
		RoundGap = 0.25,
		PerLevel = { Damage = 2, Cooldown = -0.25, Radius = 1 },
	},
	Red = {
		Name = "Red",
		Icon = "rbxassetid://125193042584683", -- ids: scripts/ASSETS.md
		Damage = 8,
		Cooldown = 2,
		Range = 30, -- studs: how far in front of the player the bolt reaches; the Reach item lengthens it
		Width = 8, -- studs across; the Reach item widens it; a hit enemy is carried to the end of the lane
		PerLevel = { Damage = 4, Cooldown = -0.2, Range = 1.5 },
	},
	Katana = {
		Name = "Katana",
		Icon = "rbxassetid://90483375700866", -- ids: scripts/ASSETS.md
		Damage = 12,
		Cooldown = 0.9,
		Range = 10.5,
		Arc = 120,
		PerLevel = { Damage = 5, Cooldown = -0.05, Range = 1, Arc = 20 },
	},
	-- An evolved weapon (Config.Evolutions): never offered or rolled, so it is not in Config.Unlocked.Weapons, and it has
	-- no levels. Every Cooldown it waits Charge seconds, while the Blue and Red effects meet above the head, then it hits
	-- everything within Radius of the player. Numbers are proposals (owner's decision on the look and the rules, 2026-12-10).
	Purple = {
		Name = "Purple",
		MaxLevel = 1,
		Icon = "rbxassetid://76477323225896", -- ids: scripts/ASSETS.md
		Damage = 250,
		Cooldown = 12,
		Range = 0, -- not used: Purple hits everything within Radius of the player
		Radius = 120, -- studs, the whole camera view (owner, 2026-12-10); the Reach item enlarges it
		Charge = 1.5, -- seconds from the start of the wind-up to the blast
		PerLevel = { Damage = 0, Cooldown = 0, Radius = 0 },
	},
}
Config.WeaponFxSeconds = 0.1

-- What a boss chest can evolve (owner's decision, 2026-12-10). A: Weapons, two weapons both at their maximum level, are
-- replaced by To. B: Weapon at its maximum level and Item held at any level; the weapon becomes To and the item stays.
-- The first recipe that is ready is used, one per chest.
Config.Evolutions = {
	{ To = "Purple", Weapons = { "Blue", "Red" } },
}

-- How a weapon with Arc is drawn: it floats by its player, glides to one end of the arc, sweeps, and floats at
-- the other end until the next swing (owner's decision to keep it out, 2026-12-09; numbers are proposals).
Config.Swing = {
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
}

-- Shown on a hit (proposals). Numbers are only for the player who dealt them (owner, 2026-12-08).
Config.HitFx = {
	FlashSeconds = 0.1,
	FlashColor = Color3.new(1, 1, 1),
	NumberTextSize = 15,
	NumberSeconds = 0.6,
	NumberRise = 2, -- studs up the screen
	NumberJitter = 1, -- studs left or right, so numbers do not stack
	NumberMax = 60, -- on screen at once; past it the oldest is reused
}

-- Passive items. Stat is one of damage, cooldown, pickup; each level adds PerLevel to a multiplier that starts at 1.
-- Each item adds PerLevel to one multiplier (Loadout.mods). Info finishes the sentence "+15% damage dealt".
-- Icon ids: scripts/ASSETS.md. The numbers are proposals.
Config.Items = {
	Might = {
		Name = "Might",
		Stat = "damage",
		PerLevel = 0.15,
		Info = "damage dealt",
		Icon = "rbxassetid://132306759447614",
	},
	Haste = {
		Name = "Haste",
		Stat = "cooldown",
		PerLevel = -0.08,
		Info = "weapon cooldown",
		Icon = "rbxassetid://133823759143810",
	},
	Magnet = {
		Name = "Magnet",
		Stat = "pickup",
		PerLevel = 0.4,
		Info = "pickup range",
		Icon = "rbxassetid://93885028726166",
	},
	Swift = {
		Name = "Swift",
		Stat = "speed",
		PerLevel = 0.06,
		Info = "move speed",
		Icon = "rbxassetid://118723414128332",
	},
	Reach = {
		Name = "Reach",
		Stat = "size",
		PerLevel = 0.1,
		MaxLevel = 8, -- owner's decision, 2026-12-09: level 8 is +80%
		Info = "attack size",
		Icon = "rbxassetid://97090207090859",
	},
	Guard = {
		Name = "Guard",
		Stat = "armor",
		PerLevel = -0.08,
		Info = "damage taken",
		Icon = "rbxassetid://130180744541179",
	},
}

-- Up to WeaponSlots weapons and ItemSlots items at once (owner's decision: 6 and 6, separate slots).
Config.Loadout = {
	WeaponSlots = 6,
	ItemSlots = 6,
	MaxLevel = 5,
	Start = { "Pistol" }, -- until a charm picks it (owner, 2026-12-10; it was Katana, then Red)
	StartItems = {}, -- item id -> level held from the start; set { Reach = 8 } to test a maxed item
}

-- Stand-in for play-based unlocks (meta project): a weapon not listed here never appears in offers.
Config.Unlocked = {
	Weapons = { "Bolt", "Lance", "Pistol", "Katana", "Blue", "Red" },
}

Config.Knockback = {
	Seconds = 0.25, -- how long a push takes; the speed falls evenly to 0 over it
}

-- How the Pistol is drawn: a gun of boxes floats beside its player and each shot is a bullet that flies to the target.
-- Numbers are proposals.
Config.Gun = {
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
}

-- How Red's bolt is drawn: one orb (the part in RedVFX.rbxm, see WeaponFxController) flying from the player along the
-- shot at Speed studs a second.
Config.BoltFx = {
	Speed = 240,
	Scale = 0.5, -- size of the orb against the part as saved in RedVFX.rbxm; 2 doubles it, emitters and light too
	Trail = {
		Color = Color3.fromRGB(255, 0, 0),
		LightEmission = 0.3, -- 1 turns red into cream over the green ground, which adds red and green to yellow
		Width = 1, -- studs across at Scale 1; it grows and shrinks with Scale
		Seconds = 0.4, -- how long a bit of the trail lasts
	},
}

-- How Purple's wind-up and blast are drawn: a Blue orb and a Red orb hang Height studs above the player's root part,
-- Apart studs either side, and meet during the first MeetShare of Config.Weapons.Purple.Charge; then one Purple orb
-- (PurpleVFX.rbxm) grows from GrowFrom to 1 until the blast, which scales it up so that it reaches the circle.
Config.PurpleFx = {
	Scale = 1, -- size of the Purple orb against the part as saved in PurpleVFX.rbxm
	Height = 8, -- studs above the root part (it was 4; raised, owner 2026-12-10)
	Apart = 4, -- studs from the middle at the start of the wind-up
	MeetShare = 0.6, -- share of the wind-up spent moving together
	GrowFrom = 0.6, -- the Purple orb's scale when it appears, against Scale
	OrbReach = 4, -- studs the unscaled Purple effect reaches from its middle; judged by eye in Studio 2026-12-10, the blast edge matched the 30-stud circle (proposal)
	BlastSeconds = 0.3, -- seconds the blast takes to grow to the circle; then its emitters stop and the last particles fade
	FlashColor = Color3.fromRGB(170, 70, 255), -- the screen flashes this colour at the blast (owner, 2026-12-10)
	FlashTransparency = 0.45, -- of the flash at its brightest
	FlashSeconds = 0.8, -- it fades to nothing over this long
}

-- How Blue's pulse is drawn: Count orbs (the part in BlueVFX.rbxm) turn Turns times around the player at the edge of
-- the radius for Seconds. Rounds of damage are set on the weapon, so Seconds should cover them.
Config.PulseFx = {
	Seconds = 1,
	Count = 3,
	Turns = 1,
	Scale = 1, -- size of each orb against the part as saved in BlueVFX.rbxm; 2 doubles it, emitters and light too
	Trail = {
		Color = Color3.fromRGB(40, 110, 255),
		LightEmission = 1, -- 1 adds the trail's light to what is behind it, 0 is plain colour
		Width = 1, -- studs across at Scale 1; it grows and shrinks with Scale
		Seconds = 0.4, -- how long a bit of the trail lasts
	},
}

Config.LevelUp = {
	Offers = 3,
	ChooseSeconds = 30, -- owner's decision
}

Config.Gem = {
	Capacity = 512,
	PickupRadius = 10, -- owner's decision
	FlySeconds = 0.3, -- a collected orb's flight into the player
	Xp = 1,
	Y = 0.9,
	Size = Vector3.new(0.9, 0.9, 0.9),
	Color = Color3.fromRGB(0, 115, 255), -- Neon brightens it: (0, 80, 255) read as dark blue, (0, 140, 255) as cyan
	HaloSize = Vector3.new(1.7, 1.7, 1.7),
	HaloTransparency = 0.75,
	TrailSeconds = 0.12,
	TrailColor = Color3.fromRGB(190, 230, 255),
	TrailTransparency = 0.7, -- at the orb; the tail fades to 1
}

-- 2D sounds: parented to SoundService, heard by one client only.
Config.Sound = {
	XpPickup = "rbxassetid://126178956649038", -- a player hears only their own pickups
	LevelUp = "rbxassetid://112449095891156", -- the party levels together, so everyone hears it
	Volume = 0.5,
	XpPitchSpread = 0.1, -- each pickup plays at 1 plus or minus this PlaybackSpeed
	Music = "rbxassetid://108109775235094", -- loops while a run is running
	MusicVolume = 0.5, -- under the effects
	Hurt = "rbxassetid://95012945153253", -- a player hears only their own hurt
	HurtVolume = 0.3, -- quieter than Volume: it repeats while damage goes on
	HurtPitchSpread = 0.1, -- each hit plays at 1 plus or minus this PlaybackSpeed
	KatanaHit = "rbxassetid://134645482510411", -- once per swing, only for the katana's owner
	KatanaPitchSpread = 0.1, -- each hit plays at 1 plus or minus this PlaybackSpeed
	PistolHit = "rbxassetid://134433784971088", -- once per shot, only for the pistol's owner
	BlueHit = "rbxassetid://114282486144860", -- once per pulse, only for Blue's owner
	BluePitchSpread = 0.1, -- each pulse plays at 1 plus or minus this PlaybackSpeed
	RedHit = "rbxassetid://76669810270235", -- once per bolt, only for Red's owner
	RedPitchSpread = 0.1, -- each bolt plays at 1 plus or minus this PlaybackSpeed
	PurpleBoom = "rbxassetid://106216387480279", -- once per blast, only for Purple's owner (owner gave the sound, 2026-12-10)
	PistolPitchSpread = 0.1, -- each shot plays at 1 plus or minus this PlaybackSpeed
	PistolVolume = 0.25, -- quieter than Volume: the pistol fires every 0.4 s (proposal)
	PistolGap = 0.8, -- seconds at least between two shot sounds; a shot inside it is silent (proposal)
}

-- XP needed for a level is Base + Step * (level - 1) (proposal).
Config.Xp = {
	Base = 5,
	Step = 10,
}

-- Back tilts the view away from straight down (about 35 degrees here); W still moves to screen-up.
-- Keep Back above 0, or default controls lose their screen-up direction.
Config.Camera = {
	Height = 49, -- was 65 and 45: zoomed in by a quarter at the same angle (owner, 2026-12-10)
	Back = 34,
}

-- Shown when a player takes damage: a white flash and red voxel drops (owner, 2026-12-08). Numbers are proposals.
Config.Hurt = {
	Every = 0.5, -- seconds between effects while the damage goes on
	FlashSeconds = 0.1,
	FlashColor = Color3.new(1, 1, 1),
	Drops = 10, -- per effect
	DropSize = 1,
	DropColor = Color3.fromRGB(200, 20, 20),
	DropSeconds = 0.5,
	Speed = 20, -- outward, studs per second
	Lift = 22, -- upward, studs per second
	Gravity = 90,
	DropMax = 60, -- on screen at once; past it the oldest is reused
}

Config.Player = {
	MaxHp = 100,
	ContactRadius = 3,
}

-- The edges of a run: waiting for the party, then going home.
Config.Run = {
	WaitSeconds = 30, -- the longest the first arrival waits for the others
	ReturnSeconds = 10, -- end screen before the teleport to the lobby
	ReturnRetrySeconds = 10,
}

-- The lobby hub (proposal). The place's SpawnLocation is at the origin.
Config.Lobby = {
	Capacity = 3,
	PadHalf = 6,
	TickSeconds = 0.25,
	StartTimeout = 15, -- a teleport that has not happened by now counts as failed
	PadColor = Color3.fromRGB(80, 120, 220),
	Pads = { Vector3.new(-20, 0, -28), Vector3.new(0, 0, -28), Vector3.new(20, 0, -28) },
}

-- The highest level of a weapon or an item: its own MaxLevel, else Config.Loadout.MaxLevel.
function Config.maxLevel(id: string): number
	local def = Config.Weapons[id] or Config.Items[id]
	return if def and def.MaxLevel then def.MaxLevel else Config.Loadout.MaxLevel
end

return Config
