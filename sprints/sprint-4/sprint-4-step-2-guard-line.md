# Sprint 4 · Step 2: Guard line on your boss card

Back to the overview: [sprint-4.md](sprint-4.md)

| | |
|---|---|
| **Goal** | You see on your boss card how many guards you have and when the next one returns |
| **Files** | UX/UI designer: `cl_bosshud.lua`, `cl_items.lua` (item strip moved down to make room) |
| **Tests** | R1–R3 |
| **Status** | ✅ Built and tested (R1–R3 ✅) |
| **Built** | yes |
| **Tested** | yes |

**Result legend:** ✅ pass · ❌ fail · ⚠️ works with issues · ⏳ not run yet · ➖ skipped (say why in Notes)

## Your choices for this step

| Topic | Choice |
|---|---|
| Text | "Guards 2/2", or "Guards 1/2 · next in 1:12" while one is on its way |
| Where | On your own boss card, top-left. Only your own guards |
| Boss destroyed | No countdown; only the guards still alive are counted |

## Tests (short)

| # | Test | Expected | Result | Notes | Date |
|---|---|---|---|---|---|
| R1 | Match starts | Your card shows "Guards 2/2" | ✅ | Passed (owner: works) | 2026-12-03 |
| R2 | Guard dies | `gyb_testmode 1`, `gyb_killguards me` in the fight: "Guards 0/2 · next in 0:15", counts down, back to 2/2 | ✅ | Passed (owner: works) | 2026-12-03 |
| R3 | Boss destroyed | `gyb_killboss me`: no countdown on the card | ✅ | Passed (owner: works) | 2026-12-03 |

## Bugs found in this step

| # | Test | What went wrong | Severity | Status | Fix |
|---|---|---|---|---|---|
| — | | None yet | | | |
