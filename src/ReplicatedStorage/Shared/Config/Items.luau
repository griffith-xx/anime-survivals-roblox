-- Passive items. Stat is one of the stats in Config.validate (ITEM_STATS); each level adds PerLevel to a multiplier that starts at 1.
-- Each item adds PerLevel to one multiplier (Loadout.mods). Info finishes the sentence "+15% damage dealt".
-- Icon ids: scripts/ASSETS.md. The numbers are proposals.
return {
	Might = {
		Name = "Might",
		Stat = "damage",
		PerLevel = 0.15,
		Info = "damage dealt",
		Icon = "rbxassetid://132306759447614",
		Description = "Your weapons hit harder.", -- what the item does, in a sentence
	},
	Haste = {
		Name = "Haste",
		Stat = "cooldown",
		PerLevel = -0.08,
		Info = "weapon cooldown",
		Icon = "rbxassetid://133823759143810",
		Description = "Your weapons fire more often.", -- what the item does, in a sentence
	},
	Magnet = {
		Name = "Magnet",
		Stat = "pickup",
		PerLevel = 0.4,
		Info = "pickup range",
		Icon = "rbxassetid://93885028726166",
		Description = "Pulls in XP orbs from farther away.", -- what the item does, in a sentence
	},
	Swift = {
		Name = "Swift",
		Stat = "speed",
		PerLevel = 0.06,
		Info = "move speed",
		Icon = "rbxassetid://118723414128332",
		Description = "You walk faster.", -- what the item does, in a sentence
	},
	Reach = {
		Name = "Reach",
		Stat = "size",
		PerLevel = 0.1,
		MaxLevel = 8, -- owner's decision, 2026-12-09: level 8 is +80%
		Info = "attack size",
		Icon = "rbxassetid://97090207090859",
		Description = "Your attacks get bigger: longer swings, wider splashes and a larger Blue circle.", -- what the item does, in a sentence
	},
	Guard = {
		Name = "Guard",
		Stat = "armor",
		PerLevel = -0.08,
		Info = "damage taken",
		Icon = "rbxassetid://130180744541179",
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
}
