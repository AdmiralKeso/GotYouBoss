# Sprint 7 · Step 2: Buildings

Back to the overview: [sprint-7.md](sprint-7.md)

| | |
|---|---|
| **Goal** | A BUILDINGS tab, first in the build menu, with your shop, 2 meth stations and watchtower |
| **Files** | Rules designer: NEW `sh_buildings.lua`, NEW `sv_buildings.lua`, `sh_config.lua`, `init.lua`, `cl_init.lua`. UX/UI designer: `cl_buildmenu.lua` (BUILDINGS tab first), `cl_buildghost.lua` (placing buildings) |
| **Tests** | Z1–Z7 |
| **Status** | ✅ Built and tested (Z1–Z7 ✅) |
| **Built** | yes |
| **Tested** | yes |

**Result legend:** ✅ pass · ❌ fail · ⚠️ works with issues · ⏳ not run yet · ➖ skipped (say why in Notes)

## How it works

| Topic | Choice |
|---|---|
| Tab | **BUILDINGS** first, then WOOD, then ITEMS |
| Given | 1 shop, 2 meth stations, 1 watchtower per match, free |
| Placing | Same ghost as wood, in your grid box or near your boss (works top-down too) |
| Health | 500, damage only in fights; a destroyed meth station explodes; destroyed = gone until bought again (step 5) |
| Look (lead) | Built from Garry's Mod's own HL2 models: shop = a stall with a sign, meth station = a table with lab bits, watchtower = platform with a ramp |
| Using them | The shop and meth station don't do anything yet (steps 4–5) |

## Tests (short)

| # | Test | Expected | Result | Notes | Date |
|---|---|---|---|---|---|
| Z1 | Tab | Hold Q: BUILDINGS is first, showing 1 shop, 2 meth stations, 1 watchtower | ✅ | Passed (owner: all works) | 2026-12-04 |
| Z2 | Place | Place each; the count goes down | ✅ | Passed (owner: all works) | 2026-12-04 |
| Z3 | Watchtower | Walk up the ramp and stand on top | ✅ | Passed (owner: all works) | 2026-12-04 |
| Z4 | Destroy | In the fight, shoot a building: it breaks after 500 damage; a meth station explodes | ✅ | Passed (owner: all works) | 2026-12-04 |
| Z5 | New match | Buildings are gone, you get your set again | ✅ | Passed (owner: all works) | 2026-12-04 |
| Z6 | List | BUILDINGS is a scrollable list with 3 info points each | ✅ | Passed (owner: all works) | 2026-12-04 |
| Z7 | Remove | R on your building removes all of it; free ones return to the list and keep their damage | ✅ | Passed (owner: all works) | 2026-12-04 |

## Notes

- Your own shots can damage your own buildings (like wood); your guards, turrets and items can't. Meth explosion does normal damage (120).
- Buildings can't be moved with the physgun or removed with R.

## Bugs found in this step

| # | Test | What went wrong | Severity | Status | Fix |
|---|---|---|---|---|---|
| — | | None yet | | | |
