# Mistakes: Maps and the place file

Entry numbers are the same as in [MISTAKE_INDEX.md](../../MISTAKE_INDEX.md). Add a new entry here and in the index.

## 12. Studio's default Baseplate stayed under the repo's Ground

- **What happened:** `Workspace` held both the Studio default `Baseplate` and `Ground` from `src/Workspace`, with both top faces at y = 0, so the two surfaces overlapped.
- **Why:** `Workspace` has `$ignoreUnknownInstances`, so Rojo adds `Ground` and keeps whatever the place already holds. The Baseplate is not in the repo, so no diff or search of `src/` shows it.
- **Fix:** Removed `Workspace.Baseplate` in Studio. The place has to be saved for the removal to last.
- **How to avoid:** Before changing map geometry, list the children of `Workspace` in Studio, not only the files in `src/Workspace`.

## 24. The new map's floor could not be stood on

- **What happened:** The first Studio Play of the forest map dropped the character through the floor to y = -404 within seconds. `MapService` built the map, the log was clean, and every Lune spec passed.
- **Why:** The helper that makes every box of the map set `CanCollide = false` (right for trees, which block no one) and the floor and outside plate went through the same helper. The plan said "no part is solid", and the first check printed `collide 0` and read it as a pass.
- **Fix:** After they are built, `Floor` and `Outside` are set `CanCollide = true` and `CanQuery = true`.
- **How to avoid:** A check that confirms "nothing collides" must name the parts that have to. Before reading a result as a pass, ask what a wrong answer would look like: here the character's Y after a few seconds, which should be about 3, not minus 404.
