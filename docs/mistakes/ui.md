# Mistakes: UI and windows

Entry numbers are the same as in [MISTAKE_INDEX.md](../../MISTAKE_INDEX.md). Add a new entry here and in the index.

## 20. The "Level up" title sat under the offers

- **What happened:** The level-up panel showed the three offers first and the title below them. It had been like that since the panel was built.
- **Why:** A `UIListLayout` made with `Instance.new` sorts by `Name`, so `LayoutOrder` was ignored and `TextButton` came before `TextLabel`.
- **Fix:** `layout.SortOrder = Enum.SortOrder.LayoutOrder`.
- **How to avoid:** Set `SortOrder` on every list layout built in code, and look at a new screen once before calling it done.

## 29. A list row's icon covered the name

- **What happened:** In the Weapons window the icons lay over the weapon names and the "Unlocked" line.
- **Why:** `K.row` sized the icon from the row's height (82% of it) but started the text at 16% of the row's width. A tall row, or a narrow screen, makes the icon wider than that gap.
- **Fix:** The icon's width is a part of the row (13%); `ScaleType = Fit` keeps the picture's shape.
- **How to avoid:** Do not size one element from the height and place its neighbour by the width. Look at every new window in a capture before calling it done; lint and specs cannot see overlap.

## 30. A count-up on the end screen stopped part of the way

- **What happened:** The end screen showed `+2` or `+3` Gold when the HUD and the server log said `4`. A capture with sample data (1584) looked right.
- **Why:** The number was a `NumberValue` with a tween and a `Changed` listener, and nothing held them after `Show` returned. The likely cause is that they were collected before the tween ended (inferred: the server value and its arrival order on the client were correct, checked with prints).
- **Fix:** A thread counts the number up and ends on the exact value.
- **How to avoid:** For a value that must end right, do not leave a tween on an unparented instance that nothing holds. Test a count-up with real data and read the label after it ends, then compare it with the source. `K.money` in `KitUI` used the same pattern; it counts with a thread too now (2026-12-15), not tested in Studio yet.

## 33. A bad constructor argument in a window stopped a whole controller and its chat command

- **What happened:** After the chest screen's title was redrawn, `/chestdemo 2` showed nothing, and a real chest would not have shown its screen either. The Studio test of the earlier version had passed, and `selene` and `stylua` passed on the new one.
- **Why:** The title's side lines were given `NumberSequence.new({ 1, 0 })`. `NumberSequence.new` takes a number, two numbers or a list of `NumberSequenceKeypoint`, not a list of numbers, so it raised when `ChestWindow` was built. `ChestDemoController` and `ChestController` both build it in `OwlStart`, so the error stopped that controller before `/chestdemo` was registered. Lint cannot see a wrong argument to a Roblox constructor.
- **Fix:** `NumberSequence.new(1, 0)` and `NumberSequence.new(0, 1)`.
- **How to avoid:** Do not hand over a UI change as done without running its code once: Play and open the screen, then read the Output. A window that is built in `OwlStart` can take its whole controller down, so a silent command or a missing screen after a UI edit means look at the Output first. Check the argument types of Roblox constructors (`NumberSequence`, `ColorSequence`, `UDim2`) when they are written.

## 37. Names under the Index cards were tiny

- **What happened:** The names under the cards were about 8 px tall however big their boxes were made. Making the cards bigger (5 to 4 a row) did not help.
- **Why:** The code set `TextWrapped = false` on a `K.label`, to keep a name on one line. A `K.label` sizes its text with `TextScaled`, and Roblox turns `TextScaled` off when `TextWrapped` is turned off, so the text fell back to the default size. Lint does not see it, and the Python mock drew the size that was meant.
- **Fix:** The two `TextWrapped = false` lines were removed.
- **How to avoid:** Never set `TextWrapped = false` on a label with `TextScaled` (every `K.label`). A mock is not a check of the text: look at the real screen.

## 38. The last row of the Crests grid could not be scrolled into view

- **What happened:** Scrolled to the bottom, the Crests window still cut off the bottom of its last row of cards.
- **Why:** `WindowKit.grid` sets `CanvasSize` itself, as the content height plus a fixed 10 px for its own 5 + 5 padding. `CrestController` widens the padding to 14 + 14 after the grid is made, so the canvas was 18 px short.
- **Fix:** `WindowKit.grid` adds the padding it has when the content size changes, not a number.
- **How to avoid:** A size worked out from another property reads that property; do not copy its value into a constant. After changing a shared scrolling list's padding, scroll to the bottom and look at the last row.

## 40. Windows ran off a phone held upright, and HUD and text overlapped on phones and tablets

- **What happened:** On an iPhone held upright every window was wider than the screen and its X was off it. Held sideways, the crest badges lay under the lobby tiles and on the thumbstick, the Gold number lay on the jump button, and the text on the Upgrades cards ran over itself.
- **Why:** `BannerWindow` sizes a window's width from the screen's height, and the game let the screen turn upright. The HUD was placed for a mouse, in the corners where a touch screen has its own controls. On a phone a text box of an Upgrades card was 7 px high, lower than the smallest text size (8), so the text wrapped out of it. Only desktop was looked at.
- **Fix:** `StarterGui.ScreenOrientation = LandscapeSensor` (`default.project.json`). On a touch screen the crest badges are icons at the top left, the Gold is at the top right and Upgrades has 3 cards a row. The lobby's RUN button, which Roblox had put across the jump button, is placed over it by `MovementController`.
- **How to avoid:** Follow "Phones and tablets" in [UI_CODE.md](../UI_CODE.md) before calling a UI change done.
