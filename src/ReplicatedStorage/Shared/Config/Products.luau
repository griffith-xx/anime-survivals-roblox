-- What is sold for Robux (docs/superpowers/specs/2026-12-25-daily-reward-monetization-design.md). The ids come from the
-- Creator Dashboard; while an id is 0 its button is not shown. Prices are set on the Dashboard and read from Roblox, so
-- none is written here. Nothing sold is random.
return {
	StoreName = "Purchases_dev", -- the DataStore of revive tokens and their receipts, apart from the player's profile
	Passes = {
		VIP = {
			Id = 2132877708,
			GiftId = 3752914052, -- the developer product "Gift VIP"
			Title = "VIP",
			Description = "+20% Gold, +10% XP, +25% Magnet, +1 Reroll, Skip and Banish, VIP tags and a gold aura.",
			Charges = 1, -- of each of reroll, skip and banish
			-- Added to a run's stats (Loadout.mods). No Gold where paid random items are restricted (LoadoutService).
			Bonus = { gold = 0.2, xp = 0.1, pickup = 0.25 },
			Order = 1,
		},
		SecondCrest = {
			Id = 2132963798,
			GiftId = 3752914057, -- the developer product "Gift Double Crest"
			Title = "Double Crest", -- the pass's name on Roblox
			Description = "Hold 2 crests at once: both give their weapons, items, bonus and spirit.",
			Order = 2,
		},
	},
	Revive = {
		ProductId = 3752210896,
		Seconds = 10, -- a party that is all down has this long to revive
		BuyingSeconds = 60, -- and this long at most while Roblox's purchase window is open
	},
}
