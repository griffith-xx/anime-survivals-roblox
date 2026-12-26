# VIP aura

## Intent

The VIP pass gave too little to see. The owner wants a VIP player to look special to everyone.

## Design

- A gold copy of the aura `POF:RE AURA HEAVENLY` (from a free aura pack the owner put in the place): particles on every body part and a column of three beams round the body.
- A player with the VIP pass has it and everyone sees it. It follows the pass, not the tag over the head, so an owner or a tester with the pass has it too.
- Full particle rates in the lobby, half in a run so the enemies stay readable (`Config.VipAura`, proposal).
- Off while the player is down, back when they stand up.
- Bought in the lobby, it shows at once.
- The VIP banner names it.

The owner passed the look in the lobby on 2026-12-26. It has not been looked at in a run.

History: the first design (the same day) was a few small gold sparkles from the built-in texture. In the game they could hardly be seen, and the owner chose the pack's aura instead.

## How

- The template is `src/ReplicatedStorage/Assets/Aura/VipAura.rbxm` (the folder for auras to come): the pack's purples with the hue turned to gold, a `Head` and a `Limb` folder of emitters, and the beam's two ends `B` and `T`.
- The server copies it onto the character (`NamepadService`), so it replicates to everyone. The emitters go on the character's own parts and follow the animation. The pack is built for R6; an R15 limb is two parts, each at half the rate.

The whole-pack file the owner saved is kept in `asset-library/aura/`, which is not synced into the game.

## Approaches

| Way | Trade-off |
|---|---|
| The server copies the template (chosen) | One place and the least code; a player cannot hide other players' auras |
| Each client draws it | Allows a "hide auras" switch; more code, and nobody asked for the switch |

## Not done

No setting to hide it.
