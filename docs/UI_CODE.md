# UI code

How screens and windows are designed and built in this project. Part of [DEVELOPMENT.md](../DEVELOPMENT.md); what each screen shows is in [UI_DESIGN.md](UI_DESIGN.md).

Design every new screen, window, HUD piece or prize animation with the `roblox-ui-packs` skill (a personal skill in `~/.claude/skills/`). Load it before starting UI work. For game icons and store thumbnails use the `roblox-thumbnails` skill.

- The `stud-ui` skill is back (owner, 2026-12-15) as a personal skill at `~/.claude/skills/stud-ui`, outside the repo (about 330 MB, never put it in the repo). Read its `SKILL.md` look rules before UI work: the approved and rejected looks, and how a pop is made (ink icon, a burst behind it, a colour opposite the icon). Its `kit/` is the old copy of the code kit; the live one is in `src/`, and where they differ `src/` wins. Ignore its rules about Google Drive folders, test place ids and mirroring.
- The code kit is `Shared/KitUI`, `Shared/KitSkins` and `Shared/ChestBox`. Build new screens with it and match the existing windows (`Shared/BannerWindow` for the frame, `Shared/WindowKit` for the insides); the skills only supply the design and the assets.
- Write the UI as a Controller (see "Adding code" in [DEVELOPMENT.md](../DEVELOPMENT.md)), never as a LocalScript in `StarterPlayerScripts`. A Figma design from the skill is a reference, not the thing that ships.
- The kit is client-only and only shows state. Money, prices, spins and prize rolls are decided by the server (see Security in [DEVELOPMENT.md](../DEVELOPMENT.md)); a client number is never the truth.
- Upload PNGs with `scripts/upload_asset.py` (each at most 1024 x 1024), record the ids in `scripts/ASSETS.md`, and put the ids in the Controller.
- Studio changes and playtests still need the user's OK first (see Testing in [DEVELOPMENT.md](../DEVELOPMENT.md)). Ignore the skills' rules about Figma files or Google Drive when they conflict with this file or DEVELOPMENT.md.

## Phones and tablets

A UI change is not done until it has been looked at on a phone and a tablet (the owner's rule: never ship UI that breaks there). Use the `rbx-device-simulator-lua` skill in Play, with `iphone_7` (the smallest) and `ipad_10th_generation`, and put Studio back after.

- The game is landscape only (`StarterGui.ScreenOrientation`). `BannerWindow` sizes a window from the screen's height, so keep it that way, or make the windows fit the width first.
- On a touch screen the bottom left is the thumbstick and the bottom right is jump and RUN: put nothing there.
- Every window: the X is on the screen and no text lies over other text. A text box lower than 8 px spills: give it more height (fewer cards a row on touch).
- A button is at least about 44 px high.

## Button icons

**Only button icons get an ink outline before upload (owner, 2026-12-14).** Item icons are uploaded as the owner gave them. For a button icon, never upload it as it was given: make the ink copy, look at it, upload that one and keep the original file unchanged. For `ui/icons/<folder>/<Name>_icon.png`, the script writes `<Name>_icon_sticker.png`; rename it to `<Name>_icon_ink.png`:

```sh
python scripts/make_stickers.py ui/icons/<folder>/<Name>_icon.png ui/icons/<folder> --size 512 --white 0 --ink 0.025 --color 1.0 --contrast 1.0
```
