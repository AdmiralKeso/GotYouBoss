# Sprint 5 · Step 3: Item menu

Back to the overview: [sprint-5.md](sprint-5.md)

| | |
|---|---|
| **Goal** | Press F4 and choose which items are used and their rarity |
| **Files** | Rules designer: `sv_itempool.lua` (send the list, apply admin changes), `init.lua`, `cl_init.lua`. UX/UI designer: NEW `cl_itemmenu.lua` (F4 / `gyb_menu`) |
| **Tests** | T1–T4 |
| **Status** | ✅ Built and tested (T1–T4 ✅) |
| **Built** | yes |
| **Tested** | yes |

**Result legend:** ✅ pass · ❌ fail · ⚠️ works with issues · ⏳ not run yet · ➖ skipped (say why in Notes)

## How it works

Built as in the accepted design `design/hud/item-menu.md`: ITEMS tab with search, filters, pages, on/off, rarity, "Turn all shown on/off", warnings. Non-admins see it view only. Changes count from the next prep. The PROPS tab shows the current list; adding and removing props comes in step 4.

## Tests (short)

| # | Test | Expected | Result | Notes | Date |
|---|---|---|---|---|---|
| T1 | F4 | Menu opens and closes; search and filters work | ✅ | Passed (owner: works) | 2026-12-03 |
| T2 | Switch + rarity | Turn items on/off and change a rarity; next prep deals accordingly | ✅ | Passed (owner: works) | 2026-12-03 |
| T3 | Bulk | "Turn all shown off" on a filter works | ✅ | Passed (owner: works) | 2026-12-03 |
| T4 | Saved | Restart the map; the choices are still there | ✅ | Passed (owner: works) | 2026-12-03 |

## Notes

- A base item with a changed rarity shows the new colour on cards you get or hold.

## Bugs found in this step

| # | Test | What went wrong | Severity | Status | Fix |
|---|---|---|---|---|---|
| — | | None yet | | | |
