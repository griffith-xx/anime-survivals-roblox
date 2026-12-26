-- Every tunable lives here. Values marked (proposal) in the plan are builder choices, not owner decisions.
local Daily = require(script.Parent.Daily)
local ItemUnlocks = require(script.Parent.ItemUnlocks)
local MapUnlock = require(script.Parent.MapUnlock)
local Missions = require(script.Parent.Missions)
local Pickups = require(script.Parent.Pickups)

local Config = {}

Config.Net = {
	TickRate = 15, -- server sim and snapshot rate, Hz
	PacketBytes = 800, -- UnreliableRemoteEvent drops payloads over 900 bytes
	PosScale = 8, -- position quantum is 1 / PosScale studs
	WorldHalfExtent = 4096,
	StaleSeconds = 1, -- an enemy unseen this long is removed on the client
}

-- Speeds, Hp and ContactDps are indexed by enemy kind: 1 chaser, 2 unused (no boss spawns; the slot keeps the other indexes), 3 shooter, 4 the final boss (Death, 15:00), 5 a grave
-- (a downed player: it stands still, hurts no one, and weapons hit it like an enemy; see Config.Party), 6 a miniboss (a big
-- bat every MiniEvery seconds that drops a chest, owner, 2026-12-12), 7 a miniboss drawn as the map's shooter: it shoots
-- like one (the same rows as 6).
Config.Enemy = {
	Capacity = 1024,
	HpShare = 0.5, -- a map's Power raises enemy damage by all of its bonus and Hp by this share of it, so Hp stays below damage (Shared/Difficulty; proposal)
	SpawnMinDistance = 20, -- an enemy never appears closer than this to the player it is sent after (it tries another spot)
	BossSpawnMinDistance = 70, -- the same for a miniboss and Death
	SpawnDepthMin = 2, -- an enemy appears this far to this far past the edge a player can walk to (owner, 2026-12-11), in the trees
	SpawnDepthMax = 10, -- and enemies stay inside this much past it
	StopRadius = 2.5,
	Speeds = { 8, 8, 8, 50, 0, 8, 8, 4, 8 }, -- studs per second at the start of the run, grown by Config.Timeline.SpeedPerSecond (not Death's); the player walks 16. It was { 10, 8, 6 }, then { 6, 5, 4, 50, 0, 5, 5 }: owner, 2026-12-22, every enemy 8. Death outruns a player
	Y = 1.5, -- chaser centre height, used by weapon effects
	-- Which models walk on a map, and how tough it is, are in Config/Maps/<Id>.luau (Enemies, Power).
	ShooterBoxes = 60, -- its ModelBoxes: more, since the bow is kept whole and at 40 the top of the head was lost
	ModelScale = 0.5, -- the models are about twice the size of a chaser
	FinalLook = "Death", -- the model of the final boss, also in Assets/Enemies/Bosses
	FinalScale = 0.33, -- about 43 studs tall in the file (the scythe included), about 14 in game (proposal)
	MiniScale = 1.5, -- its ModelScale: 3 times a chaser (proposal)
	MiniBoxes = 40, -- its ModelBoxes: more than a chaser, since it is big and there are few
	ModelBoxes = 20, -- parts drawn per model, biggest first (the data has 53 to 69)
	FaceColors = { EY = true, IR = true, MO = true, TH = true }, -- colour keys of eyes, irises, mouth and teeth: thin plates that ModelBoxes would cut, so always kept and not counted in it
	AnimatedModels = 60, -- the models nearest a player move every frame
	FarAnimationEvery = 4, -- the others move once in this many frames
	Hp = { 30, 1500, 30, 500000, 0, 300, 300, 30, 30 }, -- at the start of the run (proposal). Death's is not grown by run time. Chaser and shooter 20, then 25, then 30 after a playtest: owner's 10:00 target, 2026-12-22
	Heavy = { [2] = true, [4] = true, [5] = true, [6] = true, [7] = true }, -- not pushed or held back by the crowd
	GridCell = 4, -- SpatialGrid cell size, must be at least SeparationRadius
	SeparationRadius = 2, -- chaser body width
	SeparationMaxNeighbors = 6,
	CrowdLimit = 2, -- an enemy overlapped by this many others stops advancing (measured in tests/CrowdSim)
	ContactDps = { 7, 10, 7, 200, 0, 14, 14, 20, 40 }, -- damage per second to a player for each enemy touching them (proposal). At 15:00 Death's is x2.7: a player of 100 Hp lasts a fraction of a second. Chaser and shooter 1 to 4, miniboss 4 to 8: standing still must cost Hp (owner's 10:00 target, 2026-12-22). Then 7 and 14 (owner, 2026-12-23: more, twice)
}

-- The run clock: waves grow to PeakCount, a miniboss every MiniEvery and a pack of them every PackEvery. At EndAt the run counts as won and Death appears; the run
-- then goes on until the party is dead.
Config.Timeline = {
	StartCount = 25, -- was 60: fewer enemies, so less XP, in the first minutes (owner's 10:00 target, 2026-12-22; proposal)
	PeakCount = 200, -- the most enemies at once (owner, 2026-12-23; it was 100 from 2026-12-17, 150 and 200 before)
	PeakAt = 720,
	SpawnPerTick = 4, -- at most this many appear per tick (15 a second: 60 a second), so a kill is not refilled all at once (proposal)
	HpPerSecond = 1 / 360,
	HpSquare = 1 / 240, -- Hp also grows by (seconds * HpSquare)^2: x4.25 at 6:00, x12 at 12:00 (proposal)
	DamagePerSecond = 1 / 540,
	SpeedPerSecond = 1 / 2880, -- every enemy but Death walks faster over the run: 8 studs/s becomes 9 at 6:00 and 10.5 at 15:00 (proposal)
	MiniEvery = 72, -- a miniboss every 1:12, none at the end mark (owner, 2026-12-12)
	PackEvery = 180, -- in place of the old boss: PackSize more minibosses at 3:00, 6:00, 9:00 and 12:00 (owner, 2026-12-22)
	PackSize = 2,
	EventFrom = 54, -- the first set piece (Config.Events), then one every EventEvery seconds, between the minibosses
	EventEvery = 72,
	EndAt = 900, -- owner's decision (15 minutes, 2026-12-25)
}

-- Set pieces on the clock (owner, 2026-12-23), one aimed at a living player at random, taken in the order of Order: a
-- horde that runs straight through where they stand, and a ring round them that has to be broken. Their enemies are kind
-- 8: the map's chasers tinted, that hurt more. Enemies go through nothing, so the hurt is what holds a player in.
-- Numbers are proposals.
Config.Events = {
	Order = { "rush", "ring" },
	-- Count enemies in rows Across wide and Spacing apart, from Distance studs out, at Speed studs a second.
	Rush = { Count = 30, Across = 6, Spacing = 3.5, Distance = 60, Speed = 30, HpMul = 1 },
	-- Count enemies Radius studs out, with HpMul times the Hp, gone after Life seconds of the run clock. Their walking
	-- speed is Config.Enemy.Speeds[8].
	Ring = { Count = 64, Radius = 42, HpMul = 4, Life = 20 },
	Tint = Color3.fromRGB(255, 40, 40), -- and TintMix of the way from their own colours to it
	TintMix = 0.5,
}

-- A shooter keeps walking toward the nearest player like a chaser and stands only while it attacks (owner,
-- 2026-12-17). Once a player is within Range it now and then locks the direction to that player, shows a "!" over its
-- head while it draws and shoots an arrow along that line (before that the direction was random). Numbers are proposals.
Config.Shooter = {
	Range = 70, -- studs: it starts an attack only when a player is this near, and the arrow flies this far (see Life). Owner, 2026-12-17: 22 and 35 were too near
	SignColor = Color3.fromRGB(255, 60, 60), -- the "!" over the shooter while it draws
	SignSize = 30, -- its size on screen in pixels, so it stays readable far away
	Share = 0.1, -- of the enemies a wave spawns
	From = 36, -- seconds before the first shooter
	FireEvery = 12, -- average seconds between shots of one shooter (owner, 2026-12-18: doubled from 6; 3 was too much on 2026-12-17; proposal)
	AttackSeconds = 1.6, -- it stands this long: the length of the model's Attack clip
	ReleaseSeconds = 1.1, -- when in the attack the arrow leaves, as in that clip
	Speed = 20,
	Life = 0, -- set below: the arrow flies as far as the shooter stands from its target
	Damage = 8, -- per bullet, grown by run time (was 5; owner, 2026-12-23: more, twice)
	HitRadius = 1.5,
	Capacity = 120, -- live bullets
	Y = 1.5,
}
-- The arrow flies Range, plus one hit radius so a player standing still at that distance is reached.
Config.Shooter.Life = (Config.Shooter.Range + Config.Shooter.HitRadius) / Config.Shooter.Speed

-- A killed boss drops a chest; walking into it opens it (owner's decision). Numbers are proposals.
Config.Chest = {
	OpenRadius = 6, -- studs from the chest's middle (owner, 2026-12-12; it was 3)
	Seconds = 10, -- the opening screen closes by itself (it was 5; the reels take about 3 s)
	Odds = { 50, 25, 12, 7, 4, 2 }, -- weight of getting 1, 2, ... 6 upgrades (owner approved, 2026-12-08)
	ModelScale = 0.8, -- 6.5 studs wide in the data
	Icon = "rbxassetid://119132290862457", -- the sign that floats over a chest on the ground, like a pickup's (owner, 2026-12-18; scripts/ASSETS.md)
	IconSize = 56, -- pixels of that sign
}

-- Co-op death rules. ReviveHp and the grave are the owner's (2026-12-12); the numbers are proposals.
Config.Party = {
	GraveHp = 300, -- damage the party must deal to a downed player's grave to bring them back; grown by run time like enemy HP
	GraveScale = 1, -- of the model in Assets/Grave (6.7 x 7.7 x 9.4 studs in the file)
	ReviveHp = 0.5, -- share of MaxHp
	EdgeMargin = 10, -- how far past the arena limit the server tolerates before pulling a player back
	SpeedBudget = 16, -- studs a living player may walk beyond WalkSpeed (lag bursts) before the server puts them back
	CorpseRadius = 15,
	CorpseBuff = 1.5, -- damage and toughness of enemies near a corpse
	-- Co-op (owner, 2026-12-24): each player in the run beyond the first adds this share of the enemies' Hp (0.5: 2
	-- players meet 1.5 times the Hp, 3 meet 2 times), and every player's Gold is times the number of players.
	HpPerExtraPlayer = 0.5,
}

-- Weapons fire on the server by themselves; each one has its own file in Config/Weapons/ that returns its numbers.
-- What a weapon does follows from the fields it has: Charge (waits, then hits Radius), Arc (every enemy in an arc within
-- Range), Radius (everyone in a circle around the player), Width (a lane of length Range), otherwise the nearest
-- Targets enemies within Range; Splash hurts those near the target too. Each level adds PerLevel. Numbers are proposals.
Config.Weapons = {
	Lightning = require(script.Weapons.Lightning),
	Pistol = require(script.Weapons.Pistol),
	Blue = require(script.Weapons.Blue),
	Red = require(script.Weapons.Red),
	Katana = require(script.Weapons.Katana),
	Whip = require(script.Weapons.Whip),
	Seal = require(script.Weapons.Seal),
	WindRing = require(script.Weapons.WindRing),
	FireSteps = require(script.Weapons.FireSteps),
	KunaiFan = require(script.Weapons.KunaiFan),
	BlastTag = require(script.Weapons.BlastTag),
	Purple = require(script.Weapons.Purple),
	Cannon = require(script.Weapons.Cannon),
	DragonSlash = require(script.Weapons.DragonSlash),
	MoonReaper = require(script.Weapons.MoonReaper),
	ChainStorm = require(script.Weapons.ChainStorm),
	ShadowDance = require(script.Weapons.ShadowDance),
	Sanctuary = require(script.Weapons.Sanctuary),
	ChainTalisman = require(script.Weapons.ChainTalisman),
	ArcaneMissiles = require(script.Weapons.ArcaneMissiles),
	FrostNova = require(script.Weapons.FrostNova),
	VoidOrb = require(script.Weapons.VoidOrb),
	MeteorStaff = require(script.Weapons.MeteorStaff),
	SpiritOwl = require(script.Weapons.SpiritOwl),
	PrismBeam = require(script.Weapons.PrismBeam),
}
Config.WeaponFxSeconds = 0.1

-- What a boss chest can evolve (owner's decision, 2026-12-10). A: Weapons, two weapons both at their maximum level, are
-- replaced by To. B: Weapon at its maximum level and Item held at any level; the weapon becomes To and the item stays.
-- The first recipe that is ready is used, one per chest.
Config.Evolutions = {
	{ To = "Purple", Weapons = { "Blue", "Red" } },
	{ To = "Cannon", Weapon = "Pistol", Item = "CloneScroll" }, -- owner, 2026-12-18
	{ To = "DragonSlash", Weapon = "Whip", Item = "Vitality" }, -- owner, 2026-12-18
	{ To = "MoonReaper", Weapon = "Katana", Item = "Might" }, -- owner, 2026-12-23
	{ To = "ChainStorm", Weapon = "Lightning", Item = "Haste" }, -- owner, 2026-12-23
	{ To = "ShadowDance", Weapon = "KunaiFan", Item = "Swift" }, -- owner, 2026-12-23
	{ To = "Sanctuary", Weapon = "Seal", Item = "Guard" }, -- owner, 2026-12-23
	{ To = "ChainTalisman", Weapon = "BlastTag", Item = "Magnet" }, -- owner, 2026-12-23
}

-- Shown on a hit (proposals). Numbers are only for the player who dealt them (owner, 2026-12-08).
Config.HitFx = {
	FlashSeconds = 0.1,
	FlashPerFrame = 25, -- most enemies that start a flash in one frame, so a blast on 150 does not repaint 7,500 parts (owner, 2026-12-15; the number is a proposal)
	FlashColor = Color3.new(1, 1, 1),
	FrozenColor = Color3.fromRGB(110, 190, 255), -- enemies held by an Hourglass are tinted this colour (owner, 2026-12-18; a proposal)
	FrozenMix = 0.55, -- how far from their own colour towards it, 0 to 1
	NumberTextSize = 15,
	NumberSeconds = 0.6,
	NumberRise = 2, -- studs up the screen
	NumberJitter = 1, -- studs left or right, so numbers do not stack
	NumberMax = 60, -- on screen at once; past it the oldest is reused
	-- Colours of the numbers (owner, 2026-12-16): white for a hit on an enemy, yellow-orange and bigger for a critical
	-- one, red for the HP the player loses and green for the HP the player gets. The player's numbers add up what
	-- changed in PlayerEvery seconds, since contact damage and NoodleBowl change the HP on every tick.
	CritColor = Color3.fromRGB(255, 170, 0),
	CritTextSize = 24,
	HurtColor = Color3.fromRGB(255, 60, 60),
	HealColor = Color3.fromRGB(70, 230, 90),
	PlayerTextSize = 22,
	PlayerEvery = 0.5,
	PlayerHeight = 3.5, -- studs over the character's root
}

-- Passive items. Stat is one of damage, cooldown, pickup; each level adds PerLevel to a multiplier that starts at 1.
-- Each item adds PerLevel to one multiplier (Loadout.mods). Info finishes the sentence "+15% damage dealt".
-- Icon ids: scripts/ASSETS.md. The numbers are proposals.
Config.Items = require(script.Items)

-- Permanent upgrades, bought with Gold (Shared/Upgrades holds the rules).
Config.Upgrades = require(script.Upgrades)
-- A run pays 1 Gold every SecondsPer seconds of its clock and 1 for every KillsPer kills of the party (proposal).
Config.Gold = { SecondsPer = 6, KillsPer = 10 }

-- What a player can equip before a run: the weapon the run starts with, items held from the start and a stat bonus
-- (owner, 2026-12-10). Config/Crests.luau; Main.server checks it with Crest.validate.
Config.Crests = require(script.Crests)
-- A crest has copies in four tiers (owner, 2026-12-18): the bonus of a crest is times Mult, and MergeCost copies of one
-- tier merge into 1 copy of the next (Shared/Crest). The multipliers are proposals.
Config.CrestTiers = {
	Order = { "Basic", "Gold", "Rainbow", "Secret" },
	Mult = { Basic = 1, Gold = 2, Rainbow = 3, Secret = 5 },
	MergeCost = 5,
}

-- The crest box and the luck that improves it (owner, 2026-12-18): Config/CrestBox.luau, Config/CrestLuck.luau.
Config.CrestBox = require(script.CrestBox)
Config.Daily = require(script.Daily)
Config.Products = require(script.Products)
Config.CrestLuck = require(script.CrestLuck)

-- Player data. PlayerData_dev keeps tests away from real saves until the owner says to go live (then use the live name).
Config.Data = {
	StoreName = "PlayerData_dev",
}

-- Up to WeaponSlots weapons and ItemSlots items at once (owner's decision: 6 and 6, separate slots).
Config.Loadout = {
	WeaponSlots = 6,
	ItemSlots = 6,
	MaxLevel = 5,
}

-- What a new player has (owner, 2026-12-22, unlock pacing): every other weapon and item is unlocked by a mission
-- (Config/Missions.luau) or a lifetime goal (Config/ItemUnlocks.luau); one a player has not unlocked never appears in
-- their offers.
Config.Unlocked = {
	Weapons = { "Whip", "Pistol" },
	Items = { "Guard", "Haste", "Might", "Magnet", "Swift" },
}
Config.Missions = require(script.Missions)
Config.ItemUnlocks = require(script.ItemUnlocks)
Config.Pickups = require(script.Pickups)
Config.Spirits = require(script.Spirits)

Config.Knockback = {
	Seconds = 0.25, -- how long a push takes; the speed falls evenly to 0 over it
}

Config.LevelUp = {
	Offers = 3,
	ChooseSeconds = 60, -- owner's decision; no countdown is shown, so the player is not rushed
	-- With 2 or more living players only the chooser stops (owner, 2026-12-20); both numbers are proposals.
	PushRadius = 8, -- (18 was too far, owner, 2026-12-20; contact damage reaches 3) studs: when the choice ends, non-boss enemies inside it are pushed out by this many studs
	GraceSeconds = 2, -- seconds the chooser stays unhurtable after choosing, to walk out of the pile
	-- With nothing left to upgrade, a level-up offers these four instead (owner, 2026-12-22). An Always row also gives its
	-- reward on every later level-up of that player with nothing to upgrade, with no screen, for the rest of the run.
	-- Gold is base Gold: the Gold upgrade, Fortune and the map's GoldMultiplier multiply it. Amounts are proposals.
	BonusOrder = { "Gold", "Heal", "GoldAlways", "HealAlways" },
	Bonus = {
		Gold = { Title = "Gold", Description = "+10 Gold.", Icon = "rbxassetid://88152766470211", Gold = 10 }, -- Config.Coin.Icon
		Heal = { Title = "Chicken Leg", Description = "Heal 30 HP.", Icon = "rbxassetid://98440576074834", Heal = 30 }, -- the Chicken pickup's
		GoldAlways = {
			Title = "Gold Forever",
			Description = "+10 Gold now and on every level-up from here on, with no screen.",
			Icon = "rbxassetid://88152766470211",
			Gold = 10,
			Always = true,
		},
		HealAlways = {
			Title = "Chicken Forever",
			Description = "Heal 30 HP now and on every level-up from here on, with no screen.",
			Icon = "rbxassetid://98440576074834",
			Heal = 30,
			Always = true,
		},
	},
}

Config.Gem = {
	Capacity = 400, -- ordinary gems on the ground at most (Vampire Survivors' number, owner, 2026-12-12); past it the xp goes into one consolidated gem
	PickupRadius = 10, -- owner's decision
	FlySeconds = 0.3, -- a collected orb's flight into the player
	Xp = 1,
	Y = 0.9,
	Size = Vector3.new(0.9, 0.9, 0.9),
	-- The colour of a gem by its xp (owner, 2026-12-12): Max is the most xp of the step, the last has none. Neon brightens a
	-- colour: (0, 80, 255) read as dark blue, (0, 140, 255) as cyan.
	Tiers = {
		{ Max = 2, Color = Color3.fromRGB(0, 115, 255) },
		{ Max = 9, Color = Color3.fromRGB(0, 200, 60) },
		{ Color = Color3.fromRGB(255, 40, 40) },
	},
	HaloSize = Vector3.new(1.7, 1.7, 1.7),
	HaloTransparency = 0.75,
	TrailSeconds = 0.12,
	TrailColor = Color3.fromRGB(190, 230, 255),
	TrailTransparency = 0.7, -- at the orb; the tail fades to 1
}

-- The coin of a kill that pays Gold (proposals, Shared/CoinFx): it pops up, is sucked to the player, circles them
-- and goes in, spinning and lit. Max is how many are in the air at once.
Config.CoinFx = {
	Max = 30,
	PopSeconds = 0.2,
	FlySeconds = 0.45, -- the pull from where it popped up to the circle
	SwirlSeconds = 0.6, -- circling the player, the circle closing at the end
	SwirlTurnsMin = 1, -- each coin draws its own number of turns between these two
	SwirlTurnsMax = 2.5,
	SwirlRadius = 4, -- studs
	Pop = 3, -- studs it jumps up before it is pulled in
	SpinSpeed = 14, -- radians a second
	TrailSeconds = 0.1,
	LightRange = 6,
	LightBrightness = 1,
	Size = 1.6, -- studs across; the model is Assets/Coin
	Icon = "rbxassetid://88152766470211", -- the Gold counter and the shop (scripts/ASSETS.md)
	Color = Color3.fromRGB(255, 200, 40),
}

-- A flat ring on the ground under the player's own character, so the player can tell which one is theirs (owner,
-- 2026-12-15; Client/Controllers/Common/PlayerGlowController). A PointLight was tried and dropped. Proposals.
Config.PlayerGlow = {
	Color = Color3.fromRGB(74, 121, 250), -- a deep blue, from the owner's reference picture
	RingSize = 4, -- studs across: a flat ring on the ground under the feet, as in the reference picture
	RingFillTransparency = 0.75, -- the disc inside the ring
	RingEdge = 0.075, -- thickness of the ring's edge, as a share of its width
}

-- The tag over a player's head (NamepadService, and HeldTagController above it), sized in studs so it shrinks as the
-- camera zooms out.
Config.Namepad = {
	Width = 4,
	NameHeight = 0.45,
	RoleHeight = 0.32, -- Owner, Tester or VIP, over the name; the held tag is this tall too
	Near = 15, -- studs: with the camera nearer than this the tag stops growing
	Colors = { -- of the role tag, over the head and before the name in the chat
		Owner = Color3.fromRGB(255, 50, 50),
		Tester = Color3.fromRGB(170, 80, 255),
		VIP = Color3.fromRGB(255, 200, 40),
	},
}

-- The VIP aura (NamepadService). Its look is the template Assets/Aura/VipAura.rbxm.
Config.VipAura = {
	Rate = { Lobby = 1, Run = 0.5 }, -- of the template's particle rates: thinner in a run, so enemies stay readable
}

-- 2D sounds: parented to SoundService, heard by one client only.
Config.Sound = {
	Coin = "rbxassetid://123388033790221", -- a Gold coin reaching the player (owner gave it)
	CoinVolume = 0.1, -- quieter than Volume (owner, 2026-12-13)
	XpPickup = "rbxassetid://126178956649038", -- a player hears only their own pickups
	LevelUp = "rbxassetid://112449095891156", -- the party levels together, so everyone hears it
	Volume = 0.5,
	XpPitchSpread = 0.1, -- each pickup plays at 1 plus or minus this PlaybackSpeed
	Music = "rbxassetid://108109775235094", -- loops while a run is running
	LobbyMusic = "rbxassetid://106601284532915", -- loops in the lobby (owner gave the track, 2026-12-10)
	MusicVolume = 0.5, -- under the effects
	LobbyMusicVolume = 1, -- owner, 2026-12-10
	Hurt = "rbxassetid://95012945153253", -- a player hears only their own hurt
	HurtVolume = 0.3, -- quieter than Volume: it repeats while damage goes on
	HurtPitchSpread = 0.1, -- each hit plays at 1 plus or minus this PlaybackSpeed
	CrestDrop = "rbxassetid://86687645200204", -- each tile dropping in on the crest box result screen (owner gave it, 2026-12-18)
	CrestDropVolume = 1,
	CrestDropPitchSpread = 0.1, -- each drop plays at 1 plus or minus this PlaybackSpeed
	-- The chest screen (Shared/ChestWindow, owner gave the sounds, 2026-12-12): { id, volume }. Spin loops while the
	-- reels turn; Stop and Reward play as each reel stops (Evolution instead of Reward for the evolved one); Nice,
	-- Rare and Legendary play once every reel has stopped, by the number of results.
	Chest = {
		Open = { "rbxassetid://134711562929554", 0.5 }, -- the lid
		Spin = { "rbxassetid://137044825105000", 0.35 },
		Stop = { "rbxassetid://105042334136698", 0.5 },
		Reward = { "rbxassetid://131092698672500", 0.4 },
		Evolution = { "rbxassetid://108391672892514", 0.6 },
		Nice = { "rbxassetid://115047896760461", 0.5 },
		Rare = { "rbxassetid://77742321246936", 0.5 },
		Legendary = { "rbxassetid://105955310250494", 0.5 },
	},
}

-- LocalPlayer attribute names of the Settings switches (SettingsWindow sets them). `false` = off, anything else = on.
Config.Pref = {
	Music = "MusicOn",
	Sfx = "SfxOn", -- every sound except the music
	Auto = "AutoOn", -- level-ups pick one of the three offers at random, with no screen (owner, 2026-12-11)
}
-- Switches that start off; the others start on.
-- Auto level-up was on by default only to ease development (owner, 2026-12-11); it is off by default again (owner, 2026-12-12).
Config.PrefOffByDefault = { [Config.Pref.Auto] = true }

-- XP needed for a level is Base + Step * (level - 1) (proposal).
Config.Xp = {
	Base = 3, -- 0.6 of 5 and 10, so the 15 minute run reaches the levels the 25 minute one did
	Step = 6,
}

-- Shown when a player takes damage: a white flash and red voxel drops (owner, 2026-12-08). Numbers are proposals.
Config.Hurt = {
	Every = 0.5, -- seconds between effects while the damage goes on
	FlashSeconds = 0.1,
	FlashColor = Color3.new(1, 1, 1),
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
	Map = "Forest", -- the map a run is played on, a key of Config.Maps; the default, the run server sets it from the teleport data
}

-- Each map is a file in Config/Maps/ that returns its arena size, floor and trees (owner, 2026-12-11: a closed forest
-- arena, trees do not block enemies). Numbers are proposals. MapService builds it, Shared/Arena places the trees.
Config.Maps = {
	Forest = require(script.Maps.Forest),
	Farm = require(script.Maps.Farm),
	Ninja = require(script.Maps.Ninja),
	Mage = require(script.Maps.Mage),
}

-- The lobby hub (proposal). The place's SpawnLocation is at the origin.
Config.Lobby = {
	-- The light of the lobby, set when the server starts (MapLight): morning (owner, 2026-12-18; it was midnight), a low warm
	-- sun with soft haze. Proposals, judged on screen.
	Lighting = {
		Properties = {
			ClockTime = 8,
			Brightness = 3,
			Ambient = Color3.fromRGB(110, 110, 120),
			OutdoorAmbient = Color3.fromRGB(120, 125, 135),
			ColorShift_Top = Color3.fromRGB(255, 235, 200),
			EnvironmentDiffuseScale = 0.5,
			EnvironmentSpecularScale = 0.3,
		},
		Effects = {
			Atmosphere = {
				Density = 0.25,
				Offset = 0.2,
				Color = Color3.fromRGB(200, 215, 235),
				Decay = Color3.fromRGB(255, 220, 180),
				Glare = 0.2,
				Haze = 0.5,
			},
			ColorCorrectionEffect = {
				Saturation = 0.1,
				Contrast = 0.05,
				Brightness = 0,
				TintColor = Color3.fromRGB(255, 248, 235),
			},
			BloomEffect = { Intensity = 0.3, Size = 24, Threshold = 1.1 },
			SunRaysEffect = { Intensity = 0.08, Spread = 0.6 },
		},
	},
	Capacity = 4,
	PadHalf = 6,
	TickSeconds = 0.25,
	StartTimeout = 15, -- a teleport that has not happened by now counts as failed
	PadColor = Color3.fromRGB(80, 120, 220),
	Pads = { Vector3.new(-26, 0, -92), Vector3.new(0, 0, -92), Vector3.new(26, 0, -92) },
	MapAttribute = "SelectedMap", -- LocalPlayer attribute: the map picked in the Maps window (MapController)
	-- Running (Shift) and the second jump of the lobby (MovementController). Proposals.
	Movement = {
		WalkSpeed = 20, -- the lobby only; a run keeps Roblox's 16
		RunSpeed = 45,
		JumpPower = 80,
		DoubleJumpSpeed = 80,
	},
	-- Standing still in the lobby, in place of the default idle (R15, scripts/ASSETS.md).
	IdleAnimation = "rbxassetid://128698244373641",
	-- The character's animations for those moves (R15, scripts/ASSETS.md).
	MovementAnimations = {
		Jump = "rbxassetid://105420232198661",
		DoubleJump = "rbxassetid://103162718543892",
		Run = "rbxassetid://93177097914916", -- looped, Movement priority: over the default walk, under the moves above
	},
}

-- The map named by a client or by the teleport data when it is a map that exists, else Config.Run.Map.
function Config.pickMap(id: any): string
	if type(id) == "string" and Config.Maps[id] then
		return id
	end
	return Config.Run.Map
end

-- The models a miniboss can be on a map: its Chasers, then its Shooter. A miniboss's id picks one (id % count + 1) on
-- the client, so the order here is what the server's /mini steps ids by.
function Config.miniPool(enemies: any): { string }
	local pool = table.clone(enemies.Chasers)
	if enemies.Shooter then
		table.insert(pool, enemies.Shooter)
	end
	return pool
end

-- The highest level of a weapon or an item: its own MaxLevel, else Config.Loadout.MaxLevel.
function Config.maxLevel(id: string): number
	local def = Config.Weapons[id] or Config.Items[id]
	return if def and def.MaxLevel then def.MaxLevel else Config.Loadout.MaxLevel
end

-- A weapon's critical hit (owner, 2026-12-16): the chance comes from SpiritMask (mods.crit), and one roll is made each
-- time a weapon fires. The multiplier is a proposal.
Config.Crit = { Multiplier = 2 }

-- Frost Amulet: a slowed enemy walks at (1 - Slow) of its speed for Seconds (Arcane Focus lengthens it). A proposal.
Config.Chill = { Slow = 0.3, Seconds = 2 }

-- The defensive mage items (owner, 2026-12-20; every number is a proposal), rules in Shared/Defense.
Config.Defense = {
	-- Ward Charm: the first hit makes the player unhurtable for Window seconds (contact damage is continuous), then the
	-- ward recharges Recharge - PerLevel * level seconds.
	Ward = { Recharge = 25, PerLevel = 4, Window = 1.5 },
	-- Blink Cloak: one roll for each Window seconds of incoming damage, PerLevel * level chance, at most Max.
	Dodge = { PerLevel = 0.06, Max = 0.3, Window = 0.5 },
	-- Phoenix Feather: once a run, stand up with Hp + PerLevel * (level - 1) of max HP, unhurtable for Grace seconds, with the
	-- enemies within Push studs pushed out.
	Revive = { Hp = 0.4, PerLevel = 0.1, Grace = 3, Push = 10 },
	-- Soul Vial: each kill heals PerLevel * level of max HP, at most MaxPerSecond of max HP in any one second.
	Leech = { PerLevel = 0.002, MaxPerSecond = 0.03 },
}

-- Catches a typo in the weapon, item and evolution tables when the server starts, instead of in the middle of a run.
-- The stat keys are the ones of Loadout.neutral(); add a key there first when an item gets a new Stat.
-- Stats only a permanent upgrade has: the level-up charges (LevelUpService reads them).
local CHARGE_STATS = { reroll = true, skip = true, banish = true }
local ITEM_STATS = {
	damage = true,
	cooldown = true,
	pickup = true,
	speed = true,
	size = true,
	armor = true,
	xp = true,
	gold = true,
	luck = true,
	regen = true,
	crit = true,
	projectiles = true,
	maxhp = true,
	ward = true,
	chill = true,
	revive = true,
	duration = true,
	leech = true,
	dodge = true,
}

function Config.validate()
	Pickups.check(Config.Pickups.Kinds)
	Daily.validate(Config.Daily, Config.CrestBox.Chests)
	for id, spirit in Config.Spirits do
		assert(Config.Crests[id], `Config.Spirits.{id}: no crest {id}`)
		for _, tier in Config.CrestTiers.Order do
			assert((spirit.Every[tier] or 0) > 0, `Config.Spirits.{id}.Every.{tier}: seconds above 0`)
		end
	end
	for id, def in Config.Weapons do
		assert(def.Name == id, `Config.Weapons.{id}: Name must be "{id}"`)
		assert(
			type(def.Damage) == "number" and type(def.Cooldown) == "number",
			`Config.Weapons.{id}: Damage and Cooldown are numbers`
		)
		assert(type(def.PerLevel) == "table", `Config.Weapons.{id}: PerLevel is a table`)
		assert(def.Sound == nil or type(def.Sound.Id) == "string", `Config.Weapons.{id}: Sound needs an Id`)
	end
	for id, def in Config.Items do
		assert(def.Name == id, `Config.Items.{id}: Name must be "{id}"`)
		assert(ITEM_STATS[def.Stat], `Config.Items.{id}: unknown Stat {tostring(def.Stat)}`)
		assert(type(def.PerLevel) == "number", `Config.Items.{id}: PerLevel is a number`)
		assert(
			Config.Weapons[id] == nil,
			`{id} is both a weapon and an item: Config.maxLevel could not tell them apart`
		)
	end
	for id, map in Config.Maps do
		assert(map.Name == id, `Config.Maps.{id}: Name must be "{id}"`)
		assert(
			map.HalfX - map.Margin > 0 and map.HalfZ - map.Margin > 0,
			`Config.Maps.{id}: Margin leaves no room inside the arena`
		)
		assert(
			type(map.Builder) == "string" and script.Parent:FindFirstChild(map.Builder),
			`Config.Maps.{id}: Builder must name a module of Shared`
		)
		local enemies = map.Enemies
		assert(enemies and #enemies.Chasers > 0, `Config.Maps.{id}: Enemies.Chasers needs a model name`)
		-- No Shooter: the map spawns none. The miniboss is drawn from the Chasers and the Shooter.
		assert(
			enemies.Shooter == nil or (type(enemies.ShotBone) == "string" and type(enemies.ShotScale) == "number"),
			`Config.Maps.{id}: a Shooter needs ShotBone and ShotScale`
		)
		for name in enemies.Sizes or {} do
			assert(
				table.find(enemies.Chasers, name),
				`Config.Maps.{id}: Enemies.Sizes.{name} is not one of the Chasers`
			)
		end
		assert(type(map.Power) == "number" and map.Power >= 1, `Config.Maps.{id}: Power is a number, at least 1`)
		assert(
			type(map.GoldMultiplier) == "number" and map.GoldMultiplier >= map.Power,
			`Config.Maps.{id}: GoldMultiplier is a number, at least Power (a harder map pays more)`
		)
	end
	-- A mistyped Stat would be sold in the shop and do nothing (Loadout.mods skips stats it does not know).
	for id, row in Config.Upgrades.Rows do
		local known = ITEM_STATS[row.Stat] or row.Stat == "hp" or CHARGE_STATS[row.Stat]
		assert(known, `Config.Upgrades.{id}: unknown Stat {tostring(row.Stat)}`)
		local lastPrice = 0
		for level, price in row.Prices do
			assert(type(price) == "number" and price > lastPrice, `Config.Upgrades.{id}.Prices[{level}]: must rise`)
			lastPrice = price
		end
	end
	MapUnlock.validate(Config.Maps)
	assert(Config.Maps[Config.Run.Map], `Config.Run.Map: no map {tostring(Config.Run.Map)}`)
	for _, id in Config.Unlocked.Weapons do
		assert(Config.Weapons[id], `Config.Unlocked.Weapons: no weapon {id}`)
	end
	for _, id in Config.Unlocked.Items do
		assert(Config.Items[id], `Config.Unlocked.Items: no item {id}`)
	end
	for id, row in Config.ItemUnlocks do
		assert(Config.Items[id], `Config.ItemUnlocks: no item {id}`)
		assert(not table.find(Config.Unlocked.Items, id), `Config.ItemUnlocks.{id}: it is a starting item already`)
		assert(ItemUnlocks.isStat(row.Stat), `Config.ItemUnlocks.{id}: unknown Stat {tostring(row.Stat)}`)
		assert(
			type(row.Value) == "number" and row.Value > 0 and row.Value % 1 == 0,
			`Config.ItemUnlocks.{id}: Value is a whole number above 0`
		)
	end
	Missions.validate(Config.Missions, {
		weapons = Config.Weapons,
		start = Config.Unlocked.Weapons,
		crests = Config.Crests,
		items = Config.Items,
		maps = Config.Maps,
		startItems = Config.Unlocked.Items,
		itemUnlocks = Config.ItemUnlocks,
	})
	for _, recipe in Config.Evolutions do
		assert(Config.Weapons[recipe.To], `Config.Evolutions: no weapon {recipe.To}`)
		for _, id in recipe.Weapons or { recipe.Weapon } do
			assert(Config.Weapons[id], `Config.Evolutions {recipe.To}: no weapon {id}`)
		end
		assert(
			recipe.Item == nil or Config.Items[recipe.Item],
			`Config.Evolutions {recipe.To}: no item {tostring(recipe.Item)}`
		)
	end
end

return Config
