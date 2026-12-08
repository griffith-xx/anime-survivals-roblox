# Uploaded assets

Every asset uploaded to Roblox for this game. Add a row for each new upload, also one made by importing in Studio. All were uploaded by the owner's account. Dates are Roblox's creation date (UTC).

## Images

| Name | Asset id | Used by | Uploaded |
|---|---|---|---|
| Katana_icon_256 | `90483375700866` | `Config.Weapons.Katana.Icon`, from `ui/icons/Katana_icon_256.png` | 2026-12-08 |
| Katana_icon | `138681531552696` | Not used (the 1024 version, replaced by Katana_icon_256) | 2026-12-08 |
| Katana_tex | `137694346557679` | `Assets/Weapons/Katana/Katana.rbxm` | 2026-12-08 |
| StudBrick | `131497207392984` | `Assets/Enemies/Bosses/GoblinKing/GoblinKing.rbxm` | 2026-12-08 |

## Audio

| Name | Asset id | Used by | Uploaded |
|---|---|---|---|
| xp_pickup | `96927706790266` | `Config.Sound.XpPickup` | 2026-12-08 |
| level_up | `92293504545017` | `Config.Sound.LevelUp` | 2026-12-08 |
| Anime Soft BGM 01 | `125402627978877` | `Config.Sound.Music` | 2026-12-08 |
| player_hit | `92966987619241` | `Config.Sound.Hurt` | 2026-12-08 |

## Meshes

| Name | Asset id | Used by | Uploaded |
|---|---|---|---|
| Katana (`default`) | `106006781485756` | `Assets/Weapons/Katana/Katana.rbxm` | 2026-12-08 |

`Assets/Enemies/Bosses/GoblinKing/GoblinKing.rbxm`, uploaded 2026-12-08:

| Piece | Asset id | Piece | Asset id |
|---|---|---|---|
| chest | `136196506329514` | hips | `78952824379555` |
| head | `92601063199912` | head_glow2 | `89201894789638` |
| uarmL | `85171080364823` | uarmR | `124908998999703` |
| farmL | `84316394883057` | farmR | `83408170974909` |
| handR | `125142554652449` | flapF | `106662420641250` |
| flapB | `135590973774916` | thighL | `115350259094424` |
| thighR | `100631674632811` | shinL | `90479586321992` |
| shinR | `109318047802117` | footL | `114702367691984` |
| footR | `111458351449363` | | |

## Uploading with the script

Needs `ROBLOX_API_KEY` (Open Cloud, Assets write) and `ROBLOX_USER_ID` or `ROBLOX_GROUP_ID`. Upload a picture as `Image`, not `Decal`.

```sh
python scripts/upload_asset.py --file ui/icons/<Name>_icon.png --name <Name>_icon --asset-type Image --description "Weapon icon"
```
