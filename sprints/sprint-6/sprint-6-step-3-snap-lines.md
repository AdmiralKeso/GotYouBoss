# Sprint 6 · Step 3: Snapping + grid lines (normal building)

Back to the overview: [sprint-6.md](sprint-6.md)

| | |
|---|---|
| **Goal** | While placing inside your box, switch grid snapping and grid lines on or off |
| **Files** | UX/UI designer: `cl_buildghost.lua`. Rules designer: `init.lua`, `cl_init.lua` (loaded lines only), `sh_config.lua` (`GridSize = 32`) |
| **Tests** | X1–X3 |
| **Status** | ✅ Built and tested (X1–X3 ✅, 1 bug fixed) |
| **Built** | yes |
| **Tested** | yes |

**Result legend:** ✅ pass · ❌ fail · ⚠️ works with issues · ⏳ not run yet · ➖ skipped (say why in Notes)

## How it works

| Topic | Choice |
|---|---|
| Snapping | **Alt** switches it on/off. **The grid matches the prop you hold** (owner; fixed squares were tried and taken back), lined up with your box |
| Grid lines | **H** switches lines on/off: 32-unit squares on the ground inside your box |
| Where | Inside your box only (outside, building is as now) |
| What | Wood and items |
| Rotation (lead) | With snapping on, Shift + wheel turns in 90° steps so walls stay square; off, 15° as now |
| Remembered (lead) | Your on/off choices stay until you leave the game |

## Tests (short)

| # | Test | Expected | Result | Notes | Date |
|---|---|---|---|---|---|
| X1 | Snapping | Alt while placing in the box: the ghost jumps in squares; Alt again: moves freely | ✅ | Passed (owner: works) | 2026-12-04 |
| X2 | Lines | H shows/hides the grid lines in the box | ✅ | Passed (owner: works) | 2026-12-04 |
| X3 | Walls line up | Place several crates with snapping: they line up neatly, no BLOCKED when side by side | ✅ | Passed (owner: works) | 2026-12-04 |

## Bugs found in this step

| # | Test | What went wrong | Severity | Status | Fix |
|---|---|---|---|---|---|
| 1 | X3 | Crates don't fit the 32-unit grid lines (owner) | Major | ✅ Fixed and retested: the grid takes the size of the prop you hold, so it fills the squares and sits edge to edge | `cl_buildghost.lua` |
| 2 | X3 | Grid cells weren't squares; owner also wants wood frozen | Major | Fixed squares taken back: ✅ grid matches the held prop again (restored, retested); wood frozen by default | `cl_buildghost.lua`, `sv_build.lua`, `sv_tools.lua` |
