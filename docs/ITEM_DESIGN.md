# Item design

How each item behaves in the game, for the owner and anyone designing. Part of [GAME_DESIGN.md](../GAME_DESIGN.md); weapons are in [WEAPON_DESIGN.md](WEAPON_DESIGN.md). Numbers per item are in [spreadsheets/GameData.xlsx](../spreadsheets/GameData.xlsx); all of them are proposals. The sheet is updated only now and then, so it can lag behind the latest values: `Config` is the truth. Items are passive and are offered on level-up in the 3-item rounds.

## Items

- 13 items, one stat each, up to level 5, except Reach (level 8, +10% a level) and Clone Scroll (level 3). With 6 item slots, a player has to choose which to leave out.
- Might (damage dealt), Haste (weapon cooldown), Magnet (pickup range), Swift (move speed), Guard (damage taken, from contact and projectiles), Reach (attack size: a swing with an arc gets longer and wider, a shot with a splash hurts a bigger circle around its target, Blue's circle grows).
- **Insight:** more XP, only on the gems its holder collects, since the XP bar is the party's.
- **Fortune:** more Gold, only on the Gold earned from the moment it is held; it adds to the permanent Gold upgrade.
- **Clover:** more chest luck (see Chests and evolution under Run loop in [GAME_DESIGN.md](../GAME_DESIGN.md)).
- **Noodle Bowl:** heals a share of max HP every second.
- **Clone Scroll:** +1 projectile, which only matters to weapons that fire several (Kunai Fan, Red, Meteor Staff).
- **Spirit Mask:** a chance of a critical hit.
- **Vitality:** +20 max HP a level, a flat amount, not a share; a living player's HP rises by the same amount when they take it.
- **Mage items** (owner, 2026-12-20; numbers are proposals):
  - **Ward Charm:** a ward takes the first hit: no damage for 1.5 seconds, then it recharges (25 seconds minus 4 a level).
  - **Frost Amulet:** each hit of the player's weapons has a 10% chance a level to slow the enemy (30% for 2 seconds). Bosses are not slowed.
  - **Phoenix Feather** (level 3 at most): once a run, a deadly hit stands the player back up with 40% max HP (+10% a level), unhurtable for 3 seconds, the horde within 10 studs pushed out. No grave.
  - **Arcane Focus:** what lasts, lasts 15% longer a level: Seal, Fire Steps, Void Orb and every slow (not Prism Beam since its rework, which lasts no time).
  - **Soul Vial:** each kill by the player's weapons heals 0.2% max HP a level, at most 3% max HP in any second.
  - **Blink Cloak:** a hit that reaches the player is dodged with 6% chance a level (30% at most), one roll every half second of damage.
- **Unlocked from the start:** Guard, Haste, Might, Magnet and Swift (owner, 2026-12-22). A level-up offers only unlocked items, and the Index shows how many are unlocked out of the total. The others unlock over 3 to 4 days of play: [unlock pacing design](superpowers/specs/2026-12-22-unlock-pacing-design.md).
- **Unlocked by a goal counted across all of the player's runs** (the Unlocks window shows the progress; every player in a run gets the run's kills added, alive or dead): Vitality and Clone Scroll by defeated enemies (early, since Dragon Slash and Cannon need them), Clover and Spirit Mask by opened chests, Ward Charm and Phoenix Feather by falls in a run, Insight by collected XP gems, Fortune by spent Gold, Reach and Soul Vial by more defeated enemies. The values are first guesses, to be set from a measured run.
- **Unlocked by a mission** (one run, like the weapons): Noodle Bowl by surviving 5:00, Blink Cloak by surviving 15:00, Frost Amulet by Frost Nova at max level, Arcane Focus by Void Orb at max level.
- Design: [item unlock design](superpowers/specs/2026-12-15-item-unlock-design.md).
