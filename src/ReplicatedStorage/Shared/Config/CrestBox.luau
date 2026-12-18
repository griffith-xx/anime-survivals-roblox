-- The crest chests (owner, 2026-12-18): a player owns chests of four kinds (Backpack) and opens them in the lobby. How
-- a chest is got: bought with Gold at the lobby's shop stall (ShopController). Each kind has its own
-- odds in percent per crest tier (adding up to 100) and a price in Gold for one chest. Counts are the numbers of
-- chests a player may open at once. Every number except the Common odds is a placeholder. Rules: Shared/CrestBox, checked by CrestBox.validate.
return {
	Counts = { 1, 10 },
	UseCounts = { 1, 5, 10 }, -- how many owned chests the Backpack opens at once; its last button opens all of them
	Order = { "Common", "Rare", "Epic", "Legendary" },
	Chests = {
		Common = {
			Title = "Common Chest",
			Color = { 170, 180, 190 }, -- RGB: the edge and glow of its tile in the Backpack
			Description = "Open it to get a crest.",
			Icon = "rbxassetid://87191560415605",
			Odds = { Basic = 70, Gold = 25, Rainbow = 4.5, Secret = 0.5 },
			Price = 300,
		},
		Rare = {
			Title = "Rare Chest",
			Color = { 60, 150, 255 }, -- RGB: the edge and glow of its tile in the Backpack
			Description = "Open it to get a crest.",
			Icon = "rbxassetid://122303297889067",
			Odds = { Basic = 40, Gold = 42, Rainbow = 16, Secret = 2 },
			Price = 800,
		},
		Epic = {
			Title = "Epic Chest",
			Color = { 190, 80, 255 }, -- RGB: the edge and glow of its tile in the Backpack
			Description = "Open it to get a crest.",
			Icon = "rbxassetid://140311899201879",
			Odds = { Basic = 15, Gold = 45, Rainbow = 34, Secret = 6 },
			Price = 2000,
		},
		Legendary = {
			Title = "Legendary Chest",
			Color = { 255, 170, 40 }, -- RGB: the edge and glow of its tile in the Backpack
			Description = "Open it to get a crest.",
			Icon = "rbxassetid://102652218931662",
			Odds = { Basic = 5, Gold = 30, Rainbow = 50, Secret = 15 },
			Price = 5000,
		},
	},
}
