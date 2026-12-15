# Backpack window

A read-only lobby window that shows which weapons and items the player can get from a level-up.

## Why

The owner wants players to see everything that can be rolled on a level-up.

## Approaches

1. Button in a run only. Nothing to look at before a run.
2. Button in a run and in the lobby. Needs two layouts.
3. Built into the level-up screen only. Only visible during the 10 second choice.

The owner picked 2, then changed it to **the lobby only** when approving (2026-12-15).

## What it shows

Title `BACKPACK`, then `WEAPONS` and under it `ITEMS`, each a grid of icons in the existing slot frame (`Shared/SlotFrame`).

- Weapons: the ones this player has unlocked. Locked weapons are not shown, and the window says nothing about how to unlock (that is the Unlocks window).
- Items: all of them.

## Detail card

Pointing at an icon shows a card on the right of the window: Weapon or Item, icon, name, what it does. A phone has no hover, so a tap opens the card and a second tap closes it.

## Opening it

A `Backpack` tile on the right edge of the lobby, over `Upgrades`.

## How

One Controller, `Controllers/Lobby/BackpackController`. It uses the server's own rule for unlocked weapons (`Missions.weapons` with `PlayerDataService.Missions` and `LockedMissions`), so there is no new rule, server code or remote.
