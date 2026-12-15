-- Permanent upgrades bought with Gold in the lobby (docs/superpowers/specs/2026-12-13-gold-upgrades-design.md). Keys are
-- saved in the player's data, so never rename one. Stat is hp (max HP), damage, cooldown, speed (as in Items) or gold
-- (more Gold from a run). Prices[n] buys level n. The numbers are proposals. This file requires nothing: the spec loads
-- it. Icons reuse the items' (Hp: Guard); Greed shows the coin.
return {
	Prices = { 50, 100, 200, 350, 500 },
	Rows = {
		Hp = {
			Name = "HP",
			Stat = "hp",
			PerLevel = 10,
			Order = 1,
			Info = "+10 max HP",
			Description = "You can take more hits in a run.",
			Icon = "rbxassetid://130180744541179",
		},
		Might = {
			Name = "Might",
			Stat = "damage",
			PerLevel = 0.04,
			Order = 2,
			Info = "+4% damage",
			Description = "Your weapons hit harder.",
			Icon = "rbxassetid://132306759447614",
		},
		Haste = {
			Name = "Haste",
			Stat = "cooldown",
			PerLevel = -0.03,
			Order = 3,
			Info = "3% shorter cooldown",
			Description = "Your weapons fire more often.",
			Icon = "rbxassetid://133823759143810",
		},
		Swift = {
			Name = "Swift",
			Stat = "speed",
			PerLevel = 0.02,
			Order = 4,
			Info = "+2% move speed",
			Description = "You walk faster in a run.",
			Icon = "rbxassetid://118723414128332",
		},
		Greed = {
			Name = "Gold",
			Stat = "gold",
			PerLevel = 0.1,
			Order = 5,
			Info = "+10% Gold earned",
			Description = "You earn more Gold from every run.",
			Icon = "rbxassetid://88152766470211",
		},
	},
}
