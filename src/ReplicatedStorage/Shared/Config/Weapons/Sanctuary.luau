-- An evolved weapon (Config.Evolutions: Seal at its top level plus a Guard, from a chest; owner, 2026-12-23): never
-- offered or rolled, so it is not in Config.Unlocked.Weapons, and it has no levels. A talisman circle that stays round the
-- player: every Cooldown it burns what stands in it and pushes non-bosses back, and its holder takes less damage.
-- Numbers are proposals.
return {
	Name = "Sanctuary",
	MaxLevel = 1,
	Icon = "rbxassetid://105208745074602", -- ids: scripts/ASSETS.md
	Description = "A holy circle round you that burns and pushes enemies; you take less damage. Evolved from Seal and Guard.",
	Damage = 14, -- per pulse
	Cooldown = 0.5, -- between pulses that hit; Haste shortens it
	Range = 0, -- not used
	Radius = 11, -- studs; the Reach item enlarges it (was 14; owner, 2026-12-23)
	Knockback = 3, -- studs a pulse pushes a non-boss away from the player
	Armor = -0.25, -- added to the holder's share of damage taken (Loadout.mods), as the Guard item does
	Aura = true, -- drawn round its holder all the time (WeaponService:_tick sets the player attribute Sanctuary)
	PerLevel = { Damage = 0, Cooldown = 0, Radius = 0 },
	-- A look only, all drawn in code (owner, 2026-12-23: no model): a turning talisman circle with a lotus seal turning the
	-- other way inside it, a low curtain of light at its edge, paper talismans circling there and gold motes. The pictures
	-- carry their own colour (scripts/make_sanctuary.py).
	Fx = {
		Ring = "rbxassetid://115881315333977", -- SanctuaryRing
		RingFill = 0.467, -- the outer circle's radius as a share of the picture, laid on the edge that hits
		Lotus = "rbxassetid://136056915314014", -- SanctuaryLotus
		LotusScale = 1.3, -- its width over the radius
		Talisman = "rbxassetid://96692214128907", -- SanctuaryTalisman
		Talismans = 6,
		TalismanSize = Vector2.new(1.6, 3.2), -- studs
		Pulse = "rbxassetid://104081973168644", -- MageRing_glow, run out to the edge on every hit
		PulseFill = 0.73, -- the share of that picture's width its ring spans
		Wall = 2.6, -- studs the curtain stands
		WallParts = 24,
		Spin = 0.35, -- radians a second, the circle one way and the lotus twice as fast the other
		Orbit = 0.9, -- radians a second, the talismans
		Color = Color3.fromRGB(255, 205, 60),
		Accent = Color3.fromRGB(255, 245, 200),
		Motes = 30, -- a second
	},
}
