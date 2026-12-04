# Sprint 1 · Step 1: Skeleton

Back to the overview: [sprint-1.md](sprint-1.md)

| | |
|---|---|
| **Goal** | The gamemode shows up in GMod, loads without errors, and Sandbox still works |
| **Files** | `gotyouboss.txt`, `gamemode/shared.lua`, `gamemode/init.lua`, `gamemode/cl_init.lua`, `gamemode/sh_config.lua` |
| **Tests** | A1–A3 |
| **Status** | ✅ Built and tested |
| **Built** | 2 December 2026 |
| **Tested** | 2 December 2026 |

**Result legend:** ✅ pass · ❌ fail · ⚠️ works with issues · ⏳ not run yet · ➖ skipped (say why in Notes)

## What this step does

- `gotyouboss.txt`: tells GMod the gamemode exists and that it's built on Sandbox.
- `shared.lua`: the name, the `GYB` table and the `GYB.Log` console helper.
- `init.lua` / `cl_init.lua`: the server and client start points. Each prints a "loaded" line.
- `sh_config.lua`: every setting in one place.

## Tests

| # | Test | How | Expected | Result | Notes | Date |
|---|---|---|---|---|---|---|
| A1 | Gamemode shows up | Start GMod → gamemode list (bottom-right) | "GotYouBoss" is listed | ✅ | Passed on E: after bug #1, and again on the D: install after the move | 2026-12-02 |
| A2 | Loads without errors | Start a map with GotYouBoss | No red Lua errors in the server or client console | ✅ | Both "[GotYouBoss] … loaded" lines present, no Lua errors. Other console lines (missing Swedish language file, Clear Sans font, brief Steam disconnect) come from GMod/Steam, not from us | 2026-12-02 |
| A3 | Sandbox base works | Look around and use the context menu | Normal sandbox movement and weapons work | ✅ | Spawn menu (Q), props and physgun work | 2026-12-02 |

## Bugs found in this step

| # | Test | What went wrong | Severity | Status | Fix |
|---|---|---|---|---|---|
| 1 | A1 | Gamemode not in GMod's list: it was linked into an old GMod copy on D:, while Steam runs GMod from E: | Blocker | Fixed | Linked into the right install (now D:), A1 ✅ |
| 2 | — | Drives C: and E: full (0 GB free), so results couldn't be saved and GMod could misbehave | Blocker | Fixed | Project and GMod moved to D: |
