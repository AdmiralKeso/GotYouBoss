# Sprint 6 · Step 2: Grid box

Back to the overview: [sprint-6.md](sprint-6.md)

| | |
|---|---|
| **Goal** | A 1600 × 1600 box at your spawn spot where you can build any time in prep |
| **Files** | Rules designer: `sv_build.lua`, `sh_config.lua` (`GridBoxSize = 1600`), `init.lua`, `cl_init.lua`. UX/UI designer: `cl_buildghost.lua` (draw the box edge, allow it as a valid spot) |
| **Tests** | W1–W3 |
| **Status** | ✅ Built and tested (W1–W3 ✅) |
| **Built** | yes |
| **Tested** | yes |

**Result legend:** ✅ pass · ❌ fail · ⚠️ works with issues · ⏳ not run yet · ➖ skipped (say why in Notes)

## How it works

- The box is a square centred on your spawn spot (where you and your boss start), lined up with the map.
- You may place wood and items if the spot is **inside your box** or **within ~500 units of your boss** (as now).
- In the box you can build even if your boss has left it. Your own boss destroyed: no building (as now).
- The box edge is drawn on the ground while placing.
- You still need to stand near the spot (the 250-unit reach), until top-down arrives in step 4.

## Tests (short)

| # | Test | Expected | Result | Notes | Date |
|---|---|---|---|---|---|
| W1 | Box shown | While placing, a square outline shows around your spawn spot | ✅ | Passed (owner: works) | 2026-12-04 |
| W2 | Build in box | Send your boss far away (G); you can still build in the box | ✅ | Passed (owner: works) | 2026-12-04 |
| W3 | Outside | Outside the box: only near your boss, as before | ✅ | Passed (owner: works) | 2026-12-04 |

## Bugs found in this step

| # | Test | What went wrong | Severity | Status | Fix |
|---|---|---|---|---|---|
| — | | None yet | | | |
