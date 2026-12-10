# วิธีสั่ง Codex เจนรูป Stud UI (prompt จริงที่ใช้)

รูปผลลัพธ์ของแต่ละ prompt อยู่ในโฟลเดอร์ `รูปที่ได้` (เลขหน้าชื่อไฟล์ตรงกับเลขข้อข้างล่าง ส่วนไฟล์ที่ขึ้นต้นด้วย `0_พลาด` คืออันที่ไม่ผ่าน)

---

## 1. Claude ต่อกับ Codex ยังไง

Claude ไม่ได้เจนรูปเอง แต่ส่งงานให้ Codex CLI ผ่านตัวเชื่อม (MCP server) ที่ `C:\Users\User\.claude\codex-mcp\server.js`
ตัวเชื่อมนี้รันคำสั่งแบบนี้ให้ทุกครั้ง:

```powershell
codex exec --skip-git-repo-check -s workspace-write -C "<โฟลเดอร์ที่ให้เซฟรูป>" -m gpt-6.1-sol -c model_reasoning_effort="low" -o last.txt -
```

- `-` ท้ายสุด = อ่าน prompt จาก stdin (คือข้อความ prompt ข้างล่าง)
- `-s workspace-write` = ให้ Codex เขียนไฟล์ได้เฉพาะในโฟลเดอร์งาน
- `-C` = โฟลเดอร์งาน รูปจะถูกเซฟที่นี่
- `model_reasoning_effort="low"` = ให้คิดน้อย ทำเร็ว (งานเจนรูปไม่ต้องคิดเยอะ)
- ถ้าจะสั่งเองใน terminal ก็พิมพ์ `codex exec ...` แล้ววาง prompt ได้เลย

**คำสั่งที่ทำให้มันเจนรูปจริง** คือขึ้นต้น prompt ด้วย `Use your $imagegen skill (image generation)` หรือ `Use $imagegen to ...`
คำว่า `$imagegen` คือการเรียกสกิลเจนรูปในตัวของ Codex (เครื่องมือ `image_gen`)

---

## 2. โครง prompt ที่ใช้ทุกครั้ง (template)

```
Use your $imagegen skill (image generation) at the highest quality to make ONE image and save it as <ชื่อไฟล์>.png

<ขนาด: square 1024x1024 / landscape 1536x1024>
<พื้นหลัง: perfectly flat solid pure magenta #FF00FF everywhere (no gradient, no floor, no shadow, no grid lines, no text)>
<STYLE: บอกสไตล์ทีละข้อ ชัดๆ>
<COLOUR: บอกโค้ดสีจริง>
<ORDER: บอกของทีละช่อง ซ้ายไปขวา บนลงล่าง>
Do not use magenta or pink-purple close to #FF00FF inside the icons.
Only generate and save the file. Reply with the saved path.
```

กันพลาด 1 บรรทัดที่ใส่ไว้ตอนลองครั้งแรก:
`If image generation is not available to you here, do NOT draw it with code; just reply exactly "NO_IMAGEGEN"`
(กันไม่ให้ Codex แอบเขียนโค้ด Python วาดรูปแทน ซึ่งจะออกมาไม่สวย)

---

## 3. ทริกที่ทำให้รูปออกมาสวย

1. **พื้นหลังม่วงแดง #FF00FF ล้วน** แล้วสั่งห้ามใช้สีนี้ในตัวไอคอน จากนั้นใช้ `key_flood.py` ในสกิล stud-ui ลบพื้นออก จะได้ PNG ใส
2. **ทำทีละ 16 ชิ้นใน 1 รูป (ตาราง 4x4)** ไอคอนทั้งชุดจะออกสไตล์เดียวกัน ถ้าเจนทีละรูป แต่ละรูปจะไม่เข้ากัน
3. **บอกสไตล์เป็นข้อๆ ให้ชัด** เช่น มุมมอง 3/4, แสงมาจากซ้ายบน, ด้านบนสว่าง ด้านข้างมืด, ขอบเป็นสีเข้มของตัวเอง ห้ามดำ
4. **ใส่โค้ดสีจริง** (#FF2A4A, #FFD000 ...) ไม่อย่างนั้นสีจะเพี้ยนหรือจืด
5. **บอกสิ่งที่ห้ามให้ชัด** เช่น NO sparkles, NO light rays, NO ribbons (ไม่งั้นมันจะใส่ของเยอะจนรก)
6. **ให้มัน LOOK รูปอ้างอิงก่อน** เช่น `First LOOK at spin_clean_1.png ...` แล้วบอกว่าเก็บอะไรไว้ เปลี่ยนอะไร
7. **ทำภาพคอนเซปต์ทั้งจอก่อน แล้วค่อยแยกชิ้นส่วน** (ข้อ 4 → ข้อ 5)

---

## 4. Prompt ที่ใช้จริง เรียงตามลำดับ

### 0 (พลาด) ไอคอนชุดแรก: ขอบน้ำเงินเข้มหนา
รูป: `0_พลาด_sheet1_ขอบน้ำเงินหนา.png` เจ้าของบอกว่าเหมือนเกมข้าวมันไก่เกินไป

```
Style: glossy chunky 3D cartoon icons like a bright Roblox simulator game, thick dark navy outline around each icon, saturated colours, soft top-left highlight.
```

### 0 (พลาด) ไอคอนพาสเทล: สีจืด
รูป: `0_พลาด_sheet4_พาสเทลจืด.png` สีสวยกลมกลืนก็จริง แต่จืด ไม่มีพลัง

### 1 ไอคอน 16 อันแบบมีมิติ (ผ่าน ใช้จริงในชุด)
รูป: `1_sheet5_ไอคอน16อัน.png`

```
Use your $imagegen skill (image generation) at the highest quality to make ONE image and save it as sheet5.png

A 4 x 4 grid of 16 separate game UI icons, square 1024x1024, on a perfectly flat solid pure magenta background #FF00FF everywhere (no gradient, no floor, no cast shadow on the background, no grid lines, no text). Each icon centred in its own cell with clear magenta space around it, all the same size, filling about 80% of its cell.

STYLE (most important: strong depth / dimension, like a mobile-game 3D render):
- chunky, solid 3D objects with clear volume, rendered from a 3/4 angle seen slightly from above, each object tilted/rotated 15-30 degrees so you see its top face AND its side faces (never a flat front view).
- strong toy-like lighting from the top-left: bright, almost white-tinted top faces, mid-tone front faces, clearly darker side faces and undersides; crisp bevelled edges that catch a light rim.
- smooth glossy plastic material, a few small sharp white star-shaped glints on the corners.
- a thin outline that is a DARKER SHADE OF EACH OBJECT'S OWN COLOUR (dark red on red, dark green on green), never black, never navy.
- simple shapes, few details, no texture, no studs, no faces/eyes.
COLOUR: bright, punchy, saturated game colours: hot red #FF2A4A, orange #FF8A00, golden yellow #FFD000, lime green #3CD21E, royal blue #1E8CFF, violet #7A3CFF, plus white and light grey. Not pastel, not muddy. Do not use magenta or pink-purple close to #FF00FF anywhere inside an icon.

Order, left to right, top to bottom:
1 shopping basket (red body, grey metal handle), 2 gift box (red box, orange-gold ribbon and bow), 3 desk calendar (white page with big dark-blue number 31, red top with grey rings), 4 rounded square badge (royal blue) with a big white check mark,
5 prize wheel (6 coloured slices, white rim, gold pointer), 6 stopwatch (red body, white face, blue hands), 7 potion flask (glass with violet liquid, orange cork), 8 sneaker (royal blue with white sole),
9 stack of cash (green bills with orange paper band), 10 key (golden yellow), 11 treasure chest (red-orange lid, gold trim and lock), 12 torch (brown-orange handle, yellow-orange flame),
13 magic orb (violet with white sparkles and a swirl), 14 gear (light grey metal, blue centre), 15 single banknote (green), 16 trophy cup (golden yellow with a star).

Only generate and save the file. Reply with the saved path.
```

### 0 (พลาด) หน้าวงล้อรอบแรก: รกแบบ AI slop
รูป: `0_พลาด_spin_mock_1_รก.png` ใส่แสง ป้าย ริบบิ้น ตัวหนังสือเยอะเกิน ทุกอย่างแย่งกันเด่น

### 2 หน้าวงล้อแบบเรียบ (โครงผ่าน แต่มืดไป)
รูป: `2_spin_clean_1_โครงดีแต่มืด.png` จุดสำคัญคือบอกมันตรงๆ ว่ารอบก่อนโดนติว่ารก

```
Use $imagegen to generate TWO images (landscape, 1536x1024 or closest) saved as spin_clean_1.png and spin_clean_2.png in the current folder. Reply with the two paths only.

The previous mockups were rejected as "AI slop": too many glows, sparkles, light rays, ribbons, stickers, banners and text competing. This time aim for the restraint of a top-tier mobile game UI made by a real art team: clean, deliberate, calm, ONE focal point.

Subject: one game window "LUCKY SPIN" for a Roblox game whose UI is made of toy-brick shapes. Style: crisp cel-shaded vector look, consistent 4px dark navy outline everywhere, flat colour fills with one simple highlight band and one darker bottom side per shape (brick thickness), small square studs only on the top edge of blocks (not tiled all over), limited palette: violet frame, red machine, one gold accent, green only for the SPIN button, neutral dark slate background. NO lens flares, NO sparkles, NO starbursts, NO light rays, NO stickers, NO ribbons, NO bokeh, NO extra glow except a single subtle one on the jackpot slice. Generous empty space. Text bold rounded white with dark outline, spelled exactly.

Content (nothing else):
- Window frame: blocky violet brick frame, title "LUCKY SPIN" on the header, square red close button with X.
- Centre focal object: a blocky prize machine inspired by a gumball machine: an octagonal glass case made of chunky brick frame pieces, clear glass with one clean diagonal reflection; inside an OCTAGONAL 6-slice prize wheel with simple icons (cash stack, purple potion, gold key, gold trophy = jackpot, green bill, chest); a small round red hub; a short pointer on top of the case; the case stands on a red brick base with a small capsule chute.
- One big green "SPIN" button, with a small white pill showing "3 left".
- One slim progress bar: "MEGA CHEST" label with a small chest icon at the end, about 60% filled.

Image 1: machine left, SPIN button and progress bar stacked on the right, lots of breathing room.
Image 2: machine centred, SPIN button directly below it, progress bar as a thin strip under the button.
```

### 3 หน้าวงล้อแบบสดใส (ผ่าน)
รูป: `3_spin_bright_1.png` ให้มันดูรูปอ้างอิงก่อน แล้วเก็บโครงเดิม เปลี่ยนแค่สไตล์

```
First LOOK at these reference images in the current folder: ref_ours_daily.jpg (the owner-approved UI style), plus spin_clean_1.png and spin_clean_2.png (the approved LAYOUT, but too dark and dull).

Then use $imagegen to generate TWO images (landscape, 1536x1024 or closest) saved as spin_bright_1.png (layout of spin_clean_1: machine left, SPIN button + progress bar right) and spin_bright_2.png (layout of spin_clean_2: machine centred, SPIN under it, thin progress bar under that). If image editing with a reference image is available, use the matching spin_clean_N.png as the base and the ref images as the style; otherwise describe them carefully. Reply with the two paths only.

Keep the CLEAN layout exactly (same few elements: window with title "LUCKY SPIN" and red X close button; blocky octagonal gumball-style prize machine with an octagonal 6-slice wheel inside glass, a small pointer on top, a red brick base with a capsule chute; one SPIN button with a "3 left" pill; one progress bar labelled "MEGA CHEST" with a chest icon, about 60% full). Do NOT add sparkles, light rays, ribbons, stickers, banners, tickers or extra text.

Change the STYLE to match the references: bright, saturated, cheerful Roblox "stud UI pack" look.
- Every panel and block is a vivid saturated colour with a subtle tiled square-stud texture over its surface (like the references), thick dark navy outline, slight top-to-bottom gradient, chunky bevelled edges.
- The window body is a bright blue stud panel, the header bar bright violet with studs, the close button bright red.
- The wheel slices are pure vivid colours (red, orange, yellow, green, blue, purple), each with a glossy 3D prize icon in the same style as the icons in ref_ours_daily.jpg (cash stack, purple potion, gold key, gold trophy, green bill, treasure chest); the trophy slice is the jackpot.
- The machine frame is bright red/yellow brick, glossy glass with one clean reflection.
- SPIN button bright green with stud texture and white bold text with dark outline; progress bar fill bright yellow.
- Lighting soft and bright; no dark slate gloom inside the window.
```

(ตอนนั้นใส่รูปเฟรมจากคลิปแรงบันดาลใจไปด้วย แต่ไม่ได้เก็บไว้ที่นี่ เพราะเป็นงานของคนอื่น ถ้าจะใช้ต่อ ให้ใช้รูปของเราเองเป็นตัวอ้างอิง)

### 4 ไอเดียตู้หมุน 3 แบบ (ผ่านทั้ง 3)
รูป: `4_spin_idea_1_LuckyBot.png`, `4_spin_idea_2_BrickGear.png`, `4_spin_idea_3_CapsuleTower.png`
ทริกคือบอกว่า "ความครีเอทีฟต้องมาจากไอเดียในตัววัตถุ ไม่ใช่จากการเติมของตกแต่ง"

```
LOOK first at spin_bright_1.png in this folder: the owner approved its LAYOUT (prize machine on the left, SPIN button + progress on the right) and its STYLE (bright saturated toy-brick stud UI, blue stud panel body, violet stud header, thick dark navy outlines, glossy 3D prize icons, vivid wheel slices). Also look at ref_ours_daily.jpg for the style.

The owner now says: keep layout 1 but make it MORE CREATIVE. Still clean, NOT cluttered (no sparkle spam, no light rays everywhere, no ribbons/stickers/banners, no extra text) - creativity must come from clever ideas in the objects themselves, not from adding decoration.

Use $imagegen to make THREE images (landscape 1536x1024 or closest), each a different creative idea, saved as spin_idea_1.png, spin_idea_2.png, spin_idea_3.png. Use spin_bright_1.png as the base/reference if image editing is supported. Keep title "LUCKY SPIN", red X close, and the same palette. Save each file as soon as it is generated. Reply with the three paths only.

Idea 1 - "Lucky Bot": the prize machine is a cute brick character: the glass window with the octagonal 6-slice wheel is its belly/face area, two big friendly cartoon eyes on the top block, little brick arms, a pull LEVER with a red ball on its right side (pull to spin), a capsule chute mouth at the bottom. Right side: big green SPIN button with "3 left"; under it the MEGA CHEST progress shown as a row of 5 chunky studs, 3 lit gold and 2 empty, ending in a chest icon.

Idea 2 - "Brick Gear Wheel": the wheel itself is built like a toy gear made of brick pieces (octagonal with chunky teeth on the rim), each slice a different coloured brick plate with studs and a 3D prize icon, sitting in a red brick tower frame with a crank handle on the side; the pointer is a little yellow brick flag. Right side: SPIN button with three small token coins showing spins left (2 bright, 1 greyed) instead of text; MEGA CHEST progress as a stacked brick tower filling up next to a chest.

Idea 3 - "Capsule Vending Tower": a tall blocky capsule machine: the top half is a glass box full of colourful prize capsules around the octagonal wheel, the bottom half a red brick body with a coin slot and a big turning knob; one capsule rolling out of the chute half-open showing a glowing "?" (curiosity). Right side: SPIN button with "3 left"; MEGA CHEST progress bar with a chest that is slightly open and peeking gold.

All three: polished, premium mobile-game art, consistent outlines, readable at phone size, generous spacing.
```

### 5 แยกชิ้นส่วนตู้ ไว้ทำแอนิเมชั่นในเกม (ผ่าน ใช้จริง)
รูป: `5_parts_bot.png`, `5_parts_gear.png`, `5_parts_gacha.png`
ทริกคือสั่งให้รูที่วงล้อจะโผล่ ต้องเป็นสีม่วงแดง #FF00FF ด้วย จะได้ลบออกเป็นรูใสได้

```
LOOK first at spin_idea_1.png, spin_idea_2.png and spin_idea_3.png in this folder: the owner approved all three machines and wants them built as real game UI. I need the machine PARTS as separate sprites so the wheel, lever, gear, crank, knob and capsules can animate.

Use $imagegen to make THREE square sprite sheets (1024x1024), saved as parts_bot.png, parts_gear.png, parts_gacha.png. Each sheet is a 2x2 grid; each quadrant (512x512) holds ONE part, centred, filling about 85% of its quadrant, never touching the quadrant edges or another part. Background of the WHOLE sheet: perfectly flat pure magenta #FF00FF, no gradient, no shadow, no texture. Any hole/window inside a part (where the live wheel will show through) must also be filled with flat pure #FF00FF. Same art style as the approved images: bright saturated toy-brick look, studs, thick dark navy outline, glossy 3D shading, straight-on FRONT view (no perspective tilt), nothing magenta-coloured inside the parts themselves. No text anywhere.

parts_bot.png (idea 1 "Lucky Bot"):
 top-left: the red brick robot body exactly like spin_idea_1 (top block with two big cartoon eyes, the octagonal frame with a thin yellow inner edge, little arm on the left, smiling mouth chute block and two feet at the bottom) WITHOUT the lever and WITHOUT the wheel: the octagonal window is a flat #FF00FF hole. Upright, centred.
 top-right: the lever alone, upright: silver stick with a glossy red ball on top, standing in a small red brick socket at the bottom.
 bottom-left: a small yellow triangle pointer pointing DOWN with navy outline.
 bottom-right: the same robot top block with the eyes CLOSED happily (curved lines) - just the head block, same size as on the body, for a blink.

parts_gear.png (idea 2 "Brick Gear"):
 top-left: the red brick tower frame from spin_idea_2 (battlements on top, pillars, bottom block with a chute) WITHOUT the gear, wheel, flag or crank: the big round opening where the gear sits is a flat #FF00FF hole.
 top-right: the red brick gear RING alone: a circular ring with chunky teeth on the outside and studs, the whole centre is a flat #FF00FF hole (the slices go there). Perfectly round and centred.
 bottom-left: the crank handle alone, horizontal: a yellow round hub on the LEFT end, a silver bent arm, a red grip on the right end.
 bottom-right: the yellow brick flag pointer from spin_idea_2: flag on a short pole whose tip points straight DOWN.

parts_gacha.png (idea 3 "Capsule Tower"):
 top-left: the capsule machine from spin_idea_3 (red brick cap with studs on top, clear glass box, red brick lower body with a coin slot and an arched chute opening) WITHOUT the wheel, capsules and knob: the whole inside of the glass box is a flat #FF00FF hole (keep only the glass frame edges and one diagonal white reflection stripe on the glass edge), and the chute opening is dark red inside.
 top-right: the big yellow turning knob alone (round, with a raised bar across it), front view.
 bottom-left: one closed prize capsule: top half glossy PURE WHITE plastic, bottom half pale grey translucent, navy outline (it will be tinted by code).
 bottom-right: an opened capsule: white top half lifted and tilted open above a pale grey bottom half, a glowing yellow "?" shape rising from it (the ? is a symbol, allowed).

Reply with the three saved paths only.
```

---

## 5. หลังได้รูปแล้วทำอะไรต่อ

1. ลบพื้นม่วงแดงด้วย `python key_flood.py` (อยู่ในสกิล `stud-ui/scripts`)
2. ตัดรูปตารางออกเป็นไอคอนทีละชิ้น
3. เอาเข้า Roblox Studio (ตอนนี้โหลดจากไฟล์ในเครื่อง ถ้าจะแจกจริงต้องอัปโหลดขึ้น Roblox ก่อน)
