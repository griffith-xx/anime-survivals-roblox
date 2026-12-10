---
name: stud-ui
description: On first use (skill dropped into the chat, "ใช้สกิลนี้", "เริ่มยังไง", no clear task yet) asks 3 questions in one go (game type, screens, preview or real game), then builds it and teaches in a few short lines. Stud UI - our own bright, blocky LEGO-stud Roblox GUI kit for a NEW game (not ข้าวมันไก่). KitUI.lua + KitSkins.lua (skin "Stud") give windows, HUD tiles, money counter, floating offers, shop, daily rewards, codes, settings, toasts, banners, FX (burst, fly, confetti, punch, shine) and three animated prize machines (Lucky Bot robot, Brick Gear, Capsule Tower gacha) with a MEGA CHEST meter. Holds the 3D icon / machine-part pipeline (Codex image gen on magenta -> key_flood.py), local Studio preview without upload, the rbxmx loader, and every rejected look so they are not repeated. Use whenever the owner says "Stud UI", "UI สไตล์ stud", "UI แบบในคลิป", "kit UI", "เกมใหม่ UI", "วงล้อ", "spin wheel", "ตู้หมุน", "กาชา", "ตู้กาชาปอง", "หุ่นยนต์หมุน", "เฟือง", "MEGA CHEST", "ไอคอน 3D", "HUD ปุ่มซ้าย", "หน้าต่าง shop/daily/codes", or asks for bright clip-style game UI, even if the word skill is not said. For the ข้าวมันไก่ game's own UI use kmg-gui-style instead.
---

# Stud UI (our own kit, 2026-12-08)

Our own design, made from scratch (no images or footage from other creators are shipped in this skill). Bar from the owner: "คุณภาพเท่าแมพข้าวมันไก่ด้วยวิธีของเราเอง".
**Never copy ข้าวมันไก่** (its look, icons, Theme module, Kun's code). Generic layout positions are OK.

Reply to the owner in simple Thai, end with one question, work fast.

## FIRST RUN - 3 questions, then build and teach in short lines

When someone drops this skill into the chat or says "ใช้สกิลนี้", "เริ่มยังไง", "how do I use this" without a clear
task. Skip when they already gave an exact task. Talk in their language, short.

1. One line: what the kit makes. Send 2 finished pictures from `assets/gallery/approved/`
   (`31 9 หลังแก้ ร้านค้าใหม่ (ล่าสุด).jpg`, `29 6 Lucky Spin ไอคอนเล็กลงนิด.jpg`). Call `list_roblox_studios`; if no
   Studio is connected, give the MCP connect steps (Studio: Assistant > Manage MCP Servers > Enable Studio as MCP
   server > Quick connect for Claude Code > restart Claude) and wait.
2. Ask ALL questions in ONE AskUserQuestion call (these cover everything, ask nothing else):
   - "เกมแนวไหน?" -> theme `K.style(n)`: Simulator/Tycoon = 1 Stud (Recommended) / Obby-Pet = 2 Candy /
     Farm-RPG = 3 Wood / Horror = 10 Spooky (Other: Pixel 4, Frost 5, Lava 6, Space 7, Ocean 8, Royal 9).
   - "อยากได้หน้าไหน?" (multiSelect): ปุ่มซ้าย + เงิน / ร้านค้า / รางวัลรายวัน + โค้ด / วงล้อสุ่ม + ข้อเสนอ.
   - "ใช้ยังไง?": ลองดูในเครื่องก่อน (Recommended, no upload) / ใส่เกมจริง (upload the PNGs to their account; still
     confirm once before `upload_image`).
   Defaults if they skip: Stud, every screen, local preview, the existing 16 icons.
3. Build it (Local preview + Install into the place below), drop the unpicked screens from the demo script, then
   ask once "กด Play ลองเลยไหม?" (Play only after a yes).
4. While working, teach in at most 3 lines total:
   - code-only UI = grey boxes ("AI slop"); pretty UI = code + real images (3D icons, stud texture, rays);
   - icons pop with a dark outline + light burst behind + card colour opposite the icon;
   - shop items, wheel prizes and colours are lists at the top of the `StudUI` script - ask me to change any of them.
5. End: where things were installed, "ยังไม่ได้เซฟ กด Ctrl+S เอง", money in the demo is local only (a real game needs
   the server to decide). Never save or publish their place.

## Files

| Path | What |
|---|---|
| `kit/KitUI.lua` | The kit (ModuleScript `ReplicatedStorage.Shared.KitUI`). Header lists the API. |
| `kit/KitSkins.lua` | Skins; `Stud` is ours (vivid colours, ink strokes, studs, bevel). Next to KitUI. |
| `kit/example_StudDemo.client.lua` | Every screen wired up (LocalScript). Start a new game from it. |
| `assets/icons_sticker/` | The same icons as stickers (`<name>_sticker.png`, 512): use these on wheels / busy colours. |
| `assets/icons_demo/` | 16 3D icons (basket gift calendar check wheel stopwatch potion sneaker cash key chest torch orb gear bill trophy). |
| `assets/textures/` | stud_square, rays, sparkle, glow, ring, wedge_6/8, pointer, spinner_arrow... (`scripts/make_textures.py ../assets/textures`). |
| `assets/machines/` | 12 machine parts (bot_*, gear_*, gacha_*) + the part sheets. |
| `assets/wheel/` | Gold wheel v3 parts (REJECTED, kept for the record). |
| `assets/gallery/` | **approved/** = versions the owner liked (reuse, sell), **rejected/** = versions the owner turned down, the reason in each file name (learn from them). The owner will sell this kit as an asset (YouTube): keep both sets current. |
| `assets/refs/` | Our concept sheets (`spin_idea_1..3` = the 3 machines approved), in-game shots `machine_*_ingame.jpg`. |
| `assets/icons_ink/` | Icons with a thick dark ink outline (`<name>_ink.png`, 512) - the approved way to make prizes/items pop (with a burst behind, on an opposite colour). |
| `scripts/` | `make_burst.py` (light-ray burst behind a prize), `make_stickers.py` (sticker icons: white or ink outline), `key_flood.py` (cut magenta bg), `cut_magenta.py`, `slice.py` (4x4 icon sheet), `pack_rbxmx.py`, `make_textures.py`. |

## Look rules (what the owner approved / rejected)

Approved: **bright, vivid clip-style colours**, thick ink outline, square studs, chunky blocks, 3D glossy icons,
white text with dark stroke, big green SPIN button with shine.

Rejected (do not repeat):
- Anything that looks like ข้าวมันไก่ / Kun (pastel cream panels, their wheel) -> "เหมือนแมพข้าวมันไก่".
- Gold casino wheel with bulbs (v3) -> "ไม่สวย เหมือนข้าวมันไก่".
- Stud tile dial with spinner arrow (K.dial) -> "แย่มาก".
- Too many glows, ribbons, badges, sparkles -> "slop รก".
- Dark or dull colours -> "สว่างๆ สีสดๆ" wanted.
- Plain flat card frame -> "กรอบไม่สวย" (fixed by the bevel frame below).
- Prize icons straight on coloured slices, turning with the wheel -> "มองยากมาก ต้องเห็นของชัดๆ".
- White badges behind the prize icons -> "ไม่สวย ล้นไปหมด", and icons must never turn upside down.
- Small icons (0.28) -> "ยังเหลือเนื้อที่ ... ดูจางๆ ไม่เด่น". They looked faded because they sat INSIDE the slice
  frame, so the 40% stud overlay (a rotor sibling above the slices) was drawn over them.
- Icons 0.35 of the disc -> "แคปอึดอัด สัดส่วนแปลก" (upright icons crossed the slice lines), and board showing in
  the corners of the bot's octagon window -> "เนื้อที่ว่างเล็กๆ".
  Now: no badge, icon 0.3 of the disc at y 0.215 (fits inside its slice) + dark halo copy (0.33, black, 55% clear),
  in their own "Prize<i>" frames ABOVE the stud overlay, kept upright while spinning. A slice at radius r is
  1.155*r wide (6 slices): keep icon size <= that. Bot disc 0.53 = a bit over the octagon's CORNER size (0.50,
  body hides the rest); gear ring 0.76 so its hole (54.8% of the picture) is 0.42. Slices are 1.01 of the disc:
  at 0.97 a thin dark ring of the ink backing showed at the rim -> "เนื้อที่เล็กๆ มืดๆ".
- Icons still "ไม่เด่น" on same-colour slices (green cash on green) -> STICKER icons (`p.sticker`, made by
  `scripts/make_stickers.py`: white outline hugging the shape + ink line + shadow). Sticker at 0.31 + focus 1.2
  -> "โคตรล้น ไม่สมส่วน". Approved size: sticker 0.25 of the disc at y 0.205, prize under the pointer 1.12
  (breathes to 1.15), passing prizes pop to 1.14 per tick.
- SPIN as a small word in a huge button -> "ไม่สมส่วน". Compare with the concept (`refs/spin_idea_1.png`): SPIN
  fills its button (label 0.8 x 0.6, MaxTextSize 140; K.text caps body text at 40 by default), bigger pill.
  **Always hold the result next to the approved concept picture and match proportions before showing it.**
- Wheel small inside the robot's window -> "วงกลมด้านในเล็กเกิน ควรเด่นสุด"; prize pictures "จืดๆ" -> stickers are
  now made with more colour / contrast / sharpness (`make_stickers.py --color 1.3 --contrast 1.12`).
- Hero wheel in front of the robot (27) -> "เอาหุ่นออก เหลือแค่วงกลมกับคันโยก ทำวงกลมใหญ่ๆ". The Lucky Wheel is now
  style **"big"**: no body art, the wheel IS the machine. First try had the lever hidden behind SPIN (28/0):
  check nothing on the machine sits under the side panel.
- A side-view crank spun flat -> "หมุนแปลกๆ" (fixed: swings round its axle).
- Big wheel v28: thick gold rim, white-outline stickers on slices of a similar colour (cash on yellow/blue, potion
  on orange) -> "ลดขอบบางกว่านี้ ขยายด้านใน icon ข้างในกลืน ไม่เด่น". Learned from the clip (its reward cells):
  **a pop needs three things together**: (1) ICON with a thick DARK ink outline, no white
  (`assets/icons_ink/<name>_ink.png`, `make_stickers.py --white 0 --ink 0.035 --color 1.45 --contrast 1.15`);
  (2) a pale light-ray BURST behind it (`scripts/make_burst.py` -> `assets/machines/burst.png`, art `burst`);
  (3) the slice/card colour OPPOSITE the icon (green cash on red, purple potion on yellow, gold key on blue,
  gold trophy on violet, red chest on green), warm and cool slices taking turns. Rim 0.06 -> 0.03, slices 0.86.
  Icons at 0.29 of the disc -> "ใหญ่ไปนิดนึง"; approved 0.255 at y 0.21 (29).
- Gear Spin with a green board -> the green SPIN button vanished into it (29/3). Never put the green SPIN on green.
- The bot lever only tilted 55° sideways -> owner: "คันโยกตอนกด spin มันต้องโยกลงไหม". Now `setLever` pulls it
  like a slot machine seen from the front: the stick shortens toward the camera, flips under its socket
  (negative ImageRectSize), then springs back with Back easing (32).
- Offer popups (K.offer) were a dark empty panel + small icon + flat button -> "โคตรกาก กากสัสๆ" (30). Approved: a
  bright stud board in the colour OPPOSITE the icon fills the body (100K Cash red board/orange bar, x5 Spins blue/
  violet, x2 Speed yellow/blue), slow white rays + burst + big ink icon (0.55 of the body, bobs), a big outlined
  CAPS headline (`headline`), ONE tilted ribbon (`badge`), a big green price button with a lip. Rejected on the way:
  a dark shadow pill under the icon reads as a stray grey bar; text cramped against the button; don't repeat the
  headline in `lines`. Body spacing: icon centre 0.275 size 0.55, headline 0.525 h 0.165, sub 0.695 h 0.068,
  button 0.18 high ending at 0.99 - 6 px.
- Floating offers on the right (K.float) "จืดไปไม่เด่น": pale white rays look washed out on a dark world -> glow and
  rays in the offer's own colour (`o.color`), ink icon (`o.sticker`), green price pill with stroke kept small
  (0.52 x 0.23) so it does not cover the icon, a hop every 5-6 s.
- Shop (K.shop) "ไม่เด่น" (31): ink icons + burst + still drop shadow under a bobbing icon, card colour opposite the
  icon, white names with stroke, a dark "- TODAY'S DEALS -" strip (`strip`), chunky price buttons with a cash icon,
  `rows` so 8 items fit with no scrolling. Rejected on the way: tags tucked in the card corner covered the names
  (tags now hang over the top edge, grid needs ~20 px top padding); snap-to-nearest-row scrolling pulled the wheel
  back up (snap onward in the scroll direction); grey OWNED text on a grey button. Max 3 tags per page.
- HUD tiles on the left "ทำให้เด่น" (33): ink icons (`I("<name>_ink")`), a burst behind each icon turning slowly
  (K.tile, falls back to the machines.big burst; `burst = false` turns it off), and the tile colour opposite the
  icon: Settings grey gear on RED (was blue), Capsules purple orb on YELLOW (was pink). Burst at 1.6x the icon
  spilled past the tile edges (33/3); keep it at 1.3x, at most 0.9 of the tile.

## Key building blocks

- `K.use("Stud", overrides)` deep-merges a skin. `block(f, color, corner, stroke)` = gradient + ink stroke + studs.
- **Bevel frame** (`S.card.bevel = { lip = 5, rim = 0.4 }`): f is the dark side, a "Face" child (height -lip) carries
  the gradient + studs, a "Rim" inner white stroke fades out. Ink stroke stays on f.
- **Today cell** in K.rewards: white stroke with a rotating gold/white "Shimmer" UIGradient (Heartbeat).
- **HUD tiles** (`K.tile`): icon `S.hud.tileIcon or 0.68` of tile height at y `tileIconY or 0.37`, caption inside
  at y 0.8. Wide tiles (span 2): icon `tileIconWide or 0.84` on the left, caption beside it, left aligned.
  Owner wanted icons big ("icon ไม่สมส่วน", then "เพิ่มขนาด icon").
- `S.card.vivid` / `vivid(c, sat, val)` pushes colours brighter.

## Shop + toast fixes (version 39, 2026-12-08)
- Toasts live in a top strip ABOVE the windows (Stack at y 0.008, height 0.1, max 2 at once); at y 0.14 they sat on
  every window's title bar ("Not enough cash!" pink on the yellow bar).
- `K.shop` with `rows`: fitH = (h - PAD_T - 8 - GAP_Y*(rows-1)) / rows (gaps only between rows); cards may grow up to
  1.35x as tall as wide to fill the rows. The old formula left an empty band under the cards.

## 10 themes (one per kind of map) - `K.style(n, C)`

Owner 2026-12-08: sell 10 themes first ("ทำมาแค่ 10 อันก่อน"), each for a different map, so a buyer can use the kit
in any game. Data only, in `KitSkins.lua` `Skins.themes`: 1 Stud (simulator/tycoon, = the approved skin untouched),
2 Candy (obby/pet/cute), 3 Wood (farm/village/RPG), 4 Pixel (retro/arcade), 5 Frost (winter), 6 Lava (volcano/fighting),
7 Space (sci-fi), 8 Ocean (beach/fishing), 9 Royal (fantasy/medieval), 10 Spooky (horror/halloween).
- Use: `local changes, C, name = K.style(n, C)` then `K.use("Stud", changes)`; the demo reads `_G.StudStyle`.
- Theme fields: pattern/tile/pt, title/body fonts, corner, stroke, lip, ink, panel, text*, track, premium, `bar`
  (every window bar), `close` (close button colour), `rim` (card rim tint), `strokes` (text outline widths),
  `vivid` (card push), `palette` (8 named colours; keep each key in its hue so icon/background pairs still pop).
- Patterns: `scripts/make_patterns.py` (all), `make_patterns_A.py` (stud_round, wood, pixel, frost, lava),
  `make_patterns_B.py` (space, ocean, royal, spooky). Run A and B after make_textures.py (it rewrites stud_round).
- Studio caches `rbxasset://` files by name: the demo loads theme patterns as `<name>_r2.png` in the preview folder.
  Copy a changed pattern under a NEW name or the old picture stays.
- Lessons (versions 34-36): changing only pattern + font = "all look the same" (rejected); each theme must change the
  bar colour, window value, palette, corners, outline and fonts together. Sarpanch Heavy fills in 0/D (prices read
  "1IIK") - Lava uses Oswald Bold. A red close button vanishes on warm bars - set `close`. Five dark windows blur
  together - lift Royal (wine) and Space (navy), give Spooky a lime bar.
- Preview: `_G.StudRecord({1..10})` with a black flash between themes, `video_capture`, then cut by the black frames.

## Prize machines: `K.machine(gui, name, o)`

```lua
local win = K.machine(wins, "Wheel", {
    style = "bot" | "gear" | "gacha", title = "LUCKY SPIN", icon = I("wheel"), color = C.violet,
    prizes = { { text = "500", icon = I("cash"), color = C.yellow, cash = 500, weight = 3 }, ... }, -- 6 slices
    spinsLeft = 5, board = Color3 (window background, default blue),
    progress = { value = 2, max = 5, text = "MEGA CHEST", icon = I("chest"), onFull = fn }, -- fills 1 per spin
    onResult = function(index, prize) ... end,
})
win.Open(); win.Spin(); win.SetSpins(n); win.SetProgress(v); win.Machine; win.Stagger
```
Art comes from `S.texture.machines[style]` (big: lever pointer burst; bot: body lever pointer blink; gear: frame ring
crank flag; gacha: body knob capsule open). Styles:
- **big** (Lucky Wheel AND Gear Spin now): a big hero wheel (slices 0.86 of the height) with a thin gold stud rim
  (0.03, 16 studs, ink outline, soft drop shadow), a beak pointer on top, a big red hub, and the pull lever on a
  red block at the right that pulls DOWN on every spin. MACHINE.big: `hero = { centre y, disc, rim, pointer y }`,
  `iconSize`, `iconY`, `scale` shrinks the machine, `side` = panel width, `noShadow`. Any style can take `hero`
  to put the wheel in front of its body. Per machine: `o.color` (title bar), `o.board` (stud board behind),
  `o.prizes`. The demo keeps machines by NAME (`machines.Wheel`, `machines.GearSpin`, `machines.Capsules`):
  two machines can share a style. Gear Spin = orange bar, purple board, its own prizes.
- **bot**: red brick robot, wheel in its octagon window, lever pulls 55° then springs back, eyes blink at idle and
  stay shut while spinning, "N left" pill, 5-stud meter.
- **gear**: wheel inside a brick gear ring that turns with it (ring is a child of the rotor), flag pointer, crank
  that swings round its axle (`setCrank`: height = cos(angle), flips above the axle for the back half, shaded),
  coin tokens (max 5), brick-tower meter. Body Z 13 so the ring shows above it.
- **gacha**: capsule tower, 8 tinted capsules bob and rattle per tick, knob turns, the prize-coloured capsule
  drops from the chute, wobbles, opens to "?", bursts. Glass pane over the wheel.
Spin: weighted pick, 5 turns + jitter, 4.4 s Quart Out, tick sound + pointer flick per slice, winning wedge
flashes, burst, punch. Prize icons stay upright (each tick sets Rotation = -(slice angle + rotor angle)), use
`p.sticker` when given (else a dark halo copy), sit in "Prize<i>" frames above the studs and the white slice
lines; slices have a darker rim band (UIGradient). The prize under the pointer is bigger (focus()).
`MACHINE` table in KitUI holds the measured numbers per style (aspect, disc hole, part places/sizes).

## Pipelines

**Concept first, then parts** (owner rule): ask Codex (`mcp__codex__codex`, `$imagegen`) for a whole-screen
concept sheet (2x2 ideas), get the owner's pick, THEN generate parts.
- Icons: 4x4 sheet of glossy 3D icons on flat `#FF00FF` -> `slice.py` -> `key_flood.py in out 512` (flood from the
  border, so purple inside the object stays; set `NOHOLE="none"`). Default size 256 is too small: use 512.
- Machine parts: 2x2 part sheet on magenta with **holes filled magenta** -> `key_flood.py ... 512` -> trim ->
  measure the wheel hole by a flood from a seed point (scipy is not installed; deque flood) -> write the numbers
  into MACHINE. Part sheets come out at different scales: place parts by the concept picture's proportions.
- GUI rotation always pivots on the centre: for a lever / crank, wrap the image in a holder centred on the pivot.
  A side-view part (crank) must not spin flat: fake 3D (scale + flip with negative ImageRectSize).
- In Sibling ZIndex mode a parent renders with its subtree: things that turn with the wheel go inside the rotor,
  and anything that must be above an overlay needs its own sibling frame with a higher ZIndex (not a child of a
  lower frame).

**Local preview without upload** (Studio only): copy PNGs to
`%LOCALAPPDATA%\Roblox\Versions\<the version folder that holds RobloxStudioBeta.exe>\content\textures\KitPreview_TEMP\`
(find it from the running `RobloxStudioBeta` process path; a Studio update makes a new version folder, copy again):
icons from `icons_demo`, `icons_ink`, `icons_sticker` as `v6_<file>.png`, machine parts as `m_<file>.png`, textures by
name except `stud_round` and `pat_*` as `<name>_r2.png`. The demo loads `rbxasset://textures/KitPreview_TEMP/...`
(`PREVIEW`). For a real game: ask before `upload_image`, put the ids in `ID`, set `PREVIEW = nil`.

**Install into the place (Edit mode, stays after Play):** pack (`pack_rbxmx.py <preview>/studkit1.rbxmx StudKit
KitUI.lua KitSkins.lua example_StudDemo.client.lua`), then in Edit run
`game:GetObjects("rbxasset://textures/KitPreview_TEMP/studkit1.rbxmx")[1]`, move `KitUI` + `KitSkins` into
`ReplicatedStorage.Shared`, and make a LocalScript `StudUI` in `StarterPlayer.StarterPlayerScripts` whose Source is
the packed `example_StudDemo` Source.

**Load code into a running Play test**: `python scripts/pack_rbxmx.py <KitPreview_TEMP>/studkitN.rbxmx StudKitN
KitUI.lua KitSkins.lua example_StudDemo.client.lua` (new N each time), then in the Client run
`_G.StudLoad("studkitN.rbxmx")` (define it per Play session: GetObjects the file into ReplicatedStorage, destroy
StudHUD / StudWindows / KitBanner / KitFX, clone the demo source, gsub the `require(...Shared.KitUI)` line to the
new folder, append `return true`, loadstring/require it). Click with `user_mouse_input` + `instance_path`
(`LocalPlayer.PlayerGui.StudHUD.<Tile>`, `StudWindows.<Name>.Body.Side.Spin`, `StudWindows.<Name>.Close`).
Record motion with `video_capture`, then ffmpeg `fps=8,crop,scale,tile=8x3` contact sheets to check frames.

## History and prompts (in this skill)
| Folder | What |
|---|---|
| `history/` | Every Stud UI version 01-40 in order (images + screen recordings), the reason each was liked or rejected is in the file/folder name. `history/บทอัดคลิป Stud UI (ที่ผ่านมาทำยังไง).md` = how it was made, step by step. |
| `prompts/` | The real Codex/ChatGPT prompt used to generate the 4x4 icon sheets (`วิธีสั่ง Codex เจนรูป Stud UI (prompt จริงที่ใช้).md`) and the sheets it produced (`prompts/รูปที่ได้/`). |
