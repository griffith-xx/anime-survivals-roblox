-- What is sold for Robux (docs/superpowers/specs/2026-12-25-daily-reward-monetization-design.md). The ids come from the
-- Creator Dashboard; while an id is 0 its button is not shown. Prices are set on the Dashboard and read from Roblox, so
-- none is written here. Nothing sold is random.
return {
	StoreName = "Purchases_dev", -- the DataStore of revive tokens and their receipts, apart from the player's profile
	Passes = {
		VIP = {
			Id = 2132877708,
			Title = "VIP",
			Description = "+1 Reroll, Skip and Banish every run, and a VIP tag over your head.",
			Charges = 1, -- of each of reroll, skip and banish
			Order = 1,
		},
		SecondCrest = {
			Id = 2132963798,
			Title = "Double Crest", -- the pass's name on Roblox
			Description = "Hold a second crest: its bonus and its spirit, not its weapon or items.",
			Order = 2,
		},
	},
	Revive = {
		ProductId = 3752210896,
		Seconds = 10, -- a party that is all down has this long to revive
		BuyingSeconds = 60, -- and this long at most while Roblox's purchase window is open
	},
}
