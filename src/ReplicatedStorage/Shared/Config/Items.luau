-- Passive items. Stat is one of the stats in Config.validate (ITEM_STATS); each level adds PerLevel to a multiplier that starts at 1.
-- Each item adds PerLevel to one multiplier (Loadout.mods). Info finishes the sentence "+15% damage dealt".
-- Icon ids: scripts/ASSETS.md. The numbers are proposals.
return {
	Might = {
		Name = "Might",
		Stat = "damage",
		PerLevel = 0.15,
		Info = "damage dealt",
		Icon = "rbxassetid://123742823043568",
		Description = "Your weapons hit harder.", -- what the item does, in a sentence
	},
	Haste = {
		Name = "Haste",
		Stat = "cooldown",
		PerLevel = -0.08,
		Info = "weapon cooldown",
		Icon = "rbxassetid://83625371688518",
		Description = "Your weapons fire more often.", -- what the item does, in a sentence
	},
	Magnet = {
		Name = "Magnet",
		Stat = "pickup",
		PerLevel = 0.4,
		Info = "pickup range",
		Icon = "rbxassetid://99618384045037",
		Description = "Pulls in XP orbs from farther away.", -- what the item does, in a sentence
	},
	Swift = {
		Name = "Swift",
		Stat = "speed",
		PerLevel = 0.06,
		Info = "move speed",
		Icon = "rbxassetid://121445536498665",
		Description = "You walk faster.", -- what the item does, in a sentence
	},
	Reach = {
		Name = "Reach",
		Stat = "size",
		PerLevel = 0.1,
		MaxLevel = 8, -- owner's decision, 2026-12-09: level 8 is +80%
		Info = "attack size",
		Icon = "rbxassetid://140600925282117",
		Description = "Your attacks get bigger: longer swings, wider splashes and a larger Blue circle.", -- what the item does, in a sentence
	},
	Guard = {
		Name = "Guard",
		Stat = "armor",
		PerLevel = -0.08,
		Info = "damage taken",
		Icon = "rbxassetid://127722246277455",
		Description = "You take less damage from enemies and their shots.", -- what the item does, in a sentence
	},
	Insight = {
		Name = "Insight",
		Stat = "xp",
		PerLevel = 0.08,
		Info = "XP gained",
		Icon = "rbxassetid://115585335236846",
		Description = "XP orbs you collect are worth more.", -- what the item does, in a sentence
	},
	Fortune = {
		Name = "Fortune",
		Stat = "gold",
		PerLevel = 0.1,
		Info = "Gold earned",
		Icon = "rbxassetid://117528472087655",
		Description = "You earn more Gold from the moment you hold it.", -- what the item does, in a sentence
	},
	Clover = {
		Name = "Clover",
		Stat = "luck",
		PerLevel = 0.1,
		Info = "chest luck",
		Icon = "rbxassetid://95255966291978",
		Description = "Chests you open tend to give more upgrades.", -- what the item does, in a sentence
	},
	NoodleBowl = {
		Name = "NoodleBowl",
		Title = "Noodle Bowl", -- shown to players
		Stat = "regen",
		PerLevel = 0.005, -- of max HP a second
		PerLevelText = "+0.5% max HP healed each second per level", -- shown instead of PerLevel and Info
		Info = "max HP healed each second",
		Icon = "rbxassetid://133288094962217",
		Description = "You slowly heal as you fight.", -- what the item does, in a sentence
	},
	CloneScroll = {
		Name = "CloneScroll",
		Title = "Clone Scroll", -- shown to players
		Stat = "projectiles",
		PerLevel = 1,
		PerLevelText = "+1 projectile per level",
		MaxLevel = 3,
		Info = "projectiles",
		Icon = "rbxassetid://134897845884756",
		Description = "Weapons that fire several shots or strikes fire one more.", -- what the item does, in a sentence
	},
	Vitality = {
		Name = "Vitality",
		Stat = "maxhp",
		PerLevel = 20, -- max HP a level, a flat number (a proposal; the permanent HP upgrade gives 10 a level)
		PerLevelText = "+20 max HP per level", -- shown instead of PerLevel and Info
		Info = "max HP",
		Icon = "rbxassetid://119633156511747", -- ids: scripts/ASSETS.md
		Description = "You can take more hits.", -- what the item does, in a sentence
	},
	SpiritMask = {
		Name = "SpiritMask",
		Title = "Spirit Mask", -- shown to players
		Stat = "crit",
		PerLevel = 0.05,
		Info = "critical hit chance",
		Icon = "rbxassetid://90663128310597",
		Description = "Your attacks sometimes hit for double damage.", -- what the item does, in a sentence
	},
	ArcaneFocus = {
		Name = "ArcaneFocus",
		Title = "Arcane Focus", -- shown to players
		Stat = "duration",
		PerLevel = 0.15,
		Info = "effect duration",
		Icon = "rbxassetid://84179049813172", -- ids: scripts/ASSETS.md
		Description = "What lasts, lasts longer: Seal, Ember Steps, Void Orb, Prism Beam and every slow.", -- what the item does, in a sentence
	},
	SoulVial = {
		Name = "SoulVial",
		Title = "Soul Vial", -- shown to players
		Stat = "leech",
		PerLevel = 1, -- the level itself: Config.Defense.Leech turns it into HP a kill
		PerLevelText = "+0.2% max HP healed per kill per level",
		Info = "HP healed per kill",
		Icon = "rbxassetid://93880208097389", -- ids: scripts/ASSETS.md
		Description = "Enemies your weapons kill heal you a little.", -- what the item does, in a sentence
	},
	BlinkCloak = {
		Name = "BlinkCloak",
		Title = "Blink Cloak", -- shown to players
		Stat = "dodge",
		PerLevel = 1, -- the level itself: Config.Defense.Dodge turns it into a chance
		PerLevelText = "+6% chance to dodge a hit per level",
		Info = "dodge chance",
		Icon = "rbxassetid://108101347686250", -- ids: scripts/ASSETS.md
		Description = "Hits that reach you sometimes miss.", -- what the item does, in a sentence
	},
	FrostAmulet = {
		Name = "FrostAmulet",
		Title = "Frost Amulet", -- shown to players
		Stat = "chill",
		PerLevel = 0.1,
		Info = "chance a hit slows the enemy",
		Icon = "rbxassetid://111593967865110", -- ids: scripts/ASSETS.md
		Description = "Your hits sometimes slow the enemy they land on. Bosses are not slowed.", -- what the item does, in a sentence
	},
	WardCharm = {
		Name = "WardCharm",
		Title = "Ward Charm", -- shown to players
		Stat = "ward",
		PerLevel = 1, -- the level itself: Config.Defense.Ward turns it into a recharge time
		PerLevelText = "recharges 4 s faster per level",
		Info = "ward recharge",
		Icon = "rbxassetid://90508340015038", -- ids: scripts/ASSETS.md
		Description = "A ward takes your next hit: you take nothing for a moment, then it recharges.", -- what the item does, in a sentence
	},
	PhoenixFeather = {
		Name = "PhoenixFeather",
		Title = "Phoenix Feather", -- shown to players
		Stat = "revive",
		PerLevel = 1,
		MaxLevel = 3,
		PerLevelText = "stand up with +10% more HP per level",
		Info = "HP after standing up",
		Icon = "rbxassetid://102420624436443", -- ids: scripts/ASSETS.md
		Description = "Once a run, a deadly hit stands you back up with some HP and pushes the horde away.", -- what the item does, in a sentence
	},
}
