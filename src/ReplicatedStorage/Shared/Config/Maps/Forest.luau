return {
	Name = "Forest",
	HalfX = 150, -- the arena is 2 * HalfX by 2 * HalfZ studs, centred on the origin
	HalfZ = 105,
	Margin = 4, -- players and enemies stop this far inside the edge
	Floor = { Color = Color3.fromRGB(70, 130, 50), Material = Enum.Material.Grass }, -- the arena and the tree band
	Outside = Color3.fromRGB(28, 60, 28), -- the ground past the band, so no grey plate or void shows
	Trees = {
		BandDepth = 40, -- studs of trees round the outside of the arena; more hides more of the view, and costs parts
		Spacing = 7, -- studs between the trees of the band
		Scatter = 0, -- trees standing in the arena itself, for looks only; none: the fighting ground is clear (owner, 2026-12-11)
		ClearRadius = 15, -- none of those within this of the spawn point
		Seed = 11, -- the same seed gives the same forest every run
		Trunk = Color3.fromRGB(100, 68, 40),
		Leaves = { Color3.fromRGB(46, 110, 40), Color3.fromRGB(60, 130, 48) }, -- the lower and the upper crown
	},
}
