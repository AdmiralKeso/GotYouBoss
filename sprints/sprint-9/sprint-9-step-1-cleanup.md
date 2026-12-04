# Sprint 9 · Step 1: Clean-up

Back to the overview: [sprint-9.md](sprint-9.md)

| | |
|---|---|
| **Goal** | Nothing temporary left in the game |
| **Files** | UX/UI designer: delete `cl_phasebox.lua`, `cl_items.lua` (debug text). Rules designer: `init.lua`, `cl_init.lua`, `shared.lua` and `gotyouboss.txt` (version 1.0), comments in `sh_config.lua` and `sv_round.lua` |
| **Tests** | R1–R2 |
| **Status** | ✅ Built and tested |

**Result legend:** ✅ pass · ❌ fail · ⚠️ works with issues · ⏳ not run yet · ➖ skipped (say why in Notes)

## Tests (short)

| # | Test | Expected | Result | Notes | Date |
|---|---|---|---|---|---|
| R1 | No box | No TEST box in prep or the fight | ✅ | Passed (owner: all works) | 2026-12-04 |
| R2 | Clean console | A match starts with no Lua errors | ✅ | Passed (owner: all works) | 2026-12-04 |
| R2b | Carrying line (owner) | No "Meth 0/5" box; while carrying, "Carrying 1/5" at the bottom centre | ✅ | Passed (owner: all works) | 2026-12-04 |

## Bugs found in this step

| # | Test | What went wrong | Severity | Status | Fix |
|---|---|---|---|---|---|
| — | | None yet | | | |
