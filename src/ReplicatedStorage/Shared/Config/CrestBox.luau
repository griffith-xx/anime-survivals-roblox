-- The crest box (owner, 2026-12-18): bought with Gold only, in the lobby. Odds are in percent per tier and add up to 100
-- (placeholders from GAME_DESIGN.md); Counts are the numbers of boxes a player may open at once, ten cost ten times the
-- price. The price is a proposal. Rules: Shared/CrestBox, checked by CrestBox.validate.
return {
	Odds = { Basic = 70, Gold = 25, Rainbow = 4.5, Secret = 0.5 },
	Price = 300,
	Counts = { 1, 10 },
}
