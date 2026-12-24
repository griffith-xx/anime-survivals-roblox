# Mistakes: Shell and editing tools

Entry numbers are the same as in [MISTAKE_INDEX.md](../../MISTAKE_INDEX.md). Add a new entry here and in the index.

## 19. A command waited for input that never came

- **What happened:** Twice a Bash command hung until the timeout: once `cat > file` with nothing to read, once `python - <<'EOF' < /dev/null`, which started an interactive Python prompt.
- **Why:** The last redirect of stdin wins, so `< /dev/null` replaced the heredoc.
- **Fix:** The task was stopped and the script written to a file with the Write tool.
- **How to avoid:** Redirect `< /dev/null` only on a command that has no heredoc or pipe. Write a script to a file first, then run the file.

## 23. A scripted text replace changed nothing and the run still started before the data loaded

- **What happened:** Making a run wait for the player's data, a Python `str.replace` on `RunDirectorService._tryStart` matched nothing (the code had two tabs of indent, the pattern three) and raised no error. The comment next to it did change, so the diff looked done. `selene`, `stylua` and every Lune spec passed.
- **Why:** `str.replace` returns the string unchanged when the pattern is missing. The first Studio Play showed it: `[RunDirectorService] run started` was printed before `[LoadoutService] loadout`.
- **Fix:** The Edit tool, which fails when its text is not found. The next Play printed the loadout first.
- **How to avoid:** Edit source with the Edit tool, or assert that the old text is in the file before replacing it. Check the order of the log lines when a change is about "A before B"; lint and specs cannot see it.

## 39. A line starting with `(` became a call of the line before it

- **What happened:** A new line `(part:FindFirstChildOfClass("Trail") :: Trail).Brightness = ...` was written under a call to `trailOn(...)`. `stylua` joined the two: the code then called what `trailOn` returns, which was nothing, and would have errored on the first missile. It was seen before any Play.
- **Why:** Lua reads `f(x)` followed by `(y).z = 1` as `f(x)(y).z = 1`. `selene` reported no error.
- **Fix:** A local for the thing being set (`local streak = trailOn(...)`).
- **How to avoid:** Never start a statement with `(`. After `stylua`, read the lines that were changed: a join is a meaning change.
