# Long permanent upgrades and co-op Gold

Changes [Gold and permanent upgrades](2026-12-13-gold-upgrades-design.md): its 8 upgrades of 5 levels cost 9,600 Gold in all.

## Intent

Owner, 2026-12-24: add the upgrades that were missing (armor, regen, attack size, pickup range, XP, revival, luck), make permanent upgrades a long goal (about 6 months), pay a party of 3 three times the Gold and make the enemies scale with the players.

## Approaches

1. **More levels and a price of Base * n * n for each upgrade (chosen).** The first level stays cheap (the first run still buys one), the last levels are the long goal.
2. **The same 5 levels, far dearer.** A purchase every few weeks: nothing to feel.
3. **Endless levels.** Never finished, but the numbers must be kept in check for ever.

## Numbers (all proposals)

| Upgrade | Per level | Levels | Top | Base price |
|---|---|---|---|---|
| HP | +4 max HP | 20 | +80 | 50 |
| Might | +2% damage | 20 | +40% | 50 |
| Haste | 1% shorter cooldown | 20 | 20% | 50 |
| Armor | 1% less damage taken | 20 | 20% | 50 |
| Gold | +3% Gold | 20 | +60% | 50 |
| Regen | +0.05% HP a second | 10 | 0.5% | 100 |
| Area | +2% attack size | 10 | +20% | 100 |
| Swift | +1% move speed | 10 | +10% | 100 |
| Magnet | +5% pickup range | 10 | +50% | 100 |
| XP | +2% XP | 10 | +20% | 100 |
| Luck (chest) | +2% | 10 | +20% | 100 |
| Revival | once a run | 1 | | 50,000 |
| Reroll, Skip, Banish | +1 a run | 5 | 5 | 500 |

Total about 1,081,000 Gold.

- **6 months is an estimate:** about 1 hour a day, about 6,000 Gold an hour on average. Only the early rate has been measured (671 kills in 337 seconds of a test run). Check it with real runs and move the base prices.
- A party of 3 earns 3 times as fast, so it gets there in about 2 months.
- Crest boxes are paid from the same Gold, so a player who opens boxes takes longer.
- **Luck** is only the chest luck in a run. Luck for crest boxes is never bought (the paid random item rules).
- **Revival** is one level of the Phoenix Feather effect. With the Feather it is still once a run, with more HP.
- **Old saves:** level numbers are kept, so a level bought before now gives the smaller bonus of the new table (the game is not live).
- Damage taken has a floor of 20% of a hit (`Shared/Loadout`), since armor from the upgrade, Guard, Sanctuary and a crest could pass 100%.

## Co-op

- Enemy Hp is times `1 + (players - 1) * HpPerExtraPlayer` (0.5: 2 players meet 1.5 times the Hp, 3 meet 2 times; owner, 2026-12-24, after a first value of 1 that gave 3 players 3 times): waves, minibosses and set pieces. Not the grave, not Death, not the number of enemies (the frame rate) and not their damage.
- Gold is times the number of players in the run, from the moment they are that many; a player who leaves lowers it for the others from then on.
- **Risk:** the party shares one XP bar and level-ups take turns, so each of 3 players has about a third of the upgrades. twice the Hp may still be harder than solo. To be judged in play.
