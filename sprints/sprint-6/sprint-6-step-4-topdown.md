# Sprint 6 · Step 4: Top-down view

Back to the overview: [sprint-6.md](sprint-6.md)

| | |
|---|---|
| **Goal** | Press V to build in your box from above |
| **Files** | UX/UI designer: NEW `cl_topdown.lua`, `cl_buildghost.lua`, `cl_buildmenu.lua`. Rules designer: `sv_build.lua` (no "close to you" reach limit inside your box), `init.lua`, `cl_init.lua` |
| **Tests** | Y1–Y5 |
| **Status** | ✅ Built and tested (Y1–Y5 ✅) |
| **Built** | yes |
| **Tested** | yes |

**Result legend:** ✅ pass · ❌ fail · ⚠️ works with issues · ⏳ not run yet · ➖ skipped (say why in Notes)

## How it works

| Topic | Choice |
|---|---|
| Switch | **V** in prep, when you're in your grid box |
| Camera | Looks straight down over your box; **WASD** pans, **mouse wheel** zooms; limited to your box |
| Placing | Click with the mouse cursor; right click cancels |
| Rotate | **Q / E** |
| Snapping / lines | Alt and H work here too |
| Your body | Stands still where it was (lead); in prep you can't be hurt |
| Leaving | V again, the fight starting, or dying returns to normal view |
| Key hints | Bottom-centre shows the top-down keys |

## Tests (short)

| # | Test | Expected | Result | Notes | Date |
|---|---|---|---|---|---|
| Y1 | Switch | V: view from above your box; V again: back | ✅ | Passed (owner: looks good) | 2026-12-04 |
| Y2 | Camera | WASD pans, wheel zooms, stays over the box | ✅ | Passed (owner: looks good) | 2026-12-04 |
| Y3 | Place | Pick a crate, click with the cursor anywhere in the box: it's placed | ✅ | Passed (owner: looks good) | 2026-12-04 |
| Y4 | Rotate + snap | Q/E rotate; Alt snaps | ✅ | Passed (owner: looks good) | 2026-12-04 |
| Y5 | Fight starts | The view returns to normal by itself | ✅ | Passed (owner: looks good) | 2026-12-04 |

## Notes

- Also retested: frozen wood with physgun unfreeze, prop-sized grid with whole-box lines, R remove, highlighting, no toolgun, your own things can't hurt you or your boss, frozen turrets that still shoot.

- Toolgun removed; R removes your own wood; the prop you view is highlighted (own: [R] Remove; others': different outline + owner name).

- G (move boss) is blocked in top-down; F4 leaves top-down and opens the item menu.

## Bugs found in this step

| # | Test | What went wrong | Severity | Status | Fix |
|---|---|---|---|---|---|
| — | | None yet | | | |
