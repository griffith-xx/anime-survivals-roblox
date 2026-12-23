# Pickup code

How pickups work in code and how to add a kind. Part of [DEVELOPMENT.md](../DEVELOPMENT.md); how they behave in the game is in [PICKUP_DESIGN.md](PICKUP_DESIGN.md).

- Pickups (owner, 2026-12-18): `Config/Pickups.luau` (one row per kind and the spawn numbers), pure rules in `Shared/Pickups.luau` (spec `tests/Pickups.spec`), `PickupService` (run) owns the ground, the timer and the effects, `PickupController` draws them. A new kind is a row plus, for a new `Effect`, one branch in `PickupService:_apply`. Models are `Assets/Pickups/<Model>/<Model>.rbxm`, icons are in `ui/icons/pickups/`. `/pickup <Chicken|Flame|Hourglass|Vortex|Bell>` puts one in front of the caller ([DEV_TOOLS](DEV_TOOLS.md)). The Flame hits go out as `Fired` with the id `Flame` (`WeaponService:Emit`), which is not in `Config.Weapons`.
