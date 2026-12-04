# Sprint 5 · Step 4: Building props

Back to the overview: [sprint-5.md](sprint-5.md)

| | |
|---|---|
| **Goal** | Add the prop you're looking at to the WOOD tab, and remove props from it |
| **Files** | Rules designer: NEW `sv_proplist.lua`, `sh_config.lua`, `sv_build.lua`, `init.lua`, `cl_init.lua`. UX/UI designer: `cl_itemmenu.lua` (PROPS tab, aim to add), `cl_buildmenu.lua` (scroll for more than 10) |
| **Tests** | U1–U4 |
| **Status** | ✅ Built and tested (U1–U4 ✅) |
| **Built** | yes |
| **Tested** | yes |

**Result legend:** ✅ pass · ❌ fail · ⚠️ works with issues · ⏳ not run yet · ➖ skipped (say why in Notes)

## How it works

As in the accepted design: "Add the prop you're looking at" (admins) closes the menu, you aim at a prop and left click; remove asks "Yes / No". Up to **30** props. The list is saved on the server. Added props get 200 health like the others.

## Tests (short)

| # | Test | Expected | Result | Notes | Date |
|---|---|---|---|---|---|
| U1 | Add | Spawn a prop while waiting (alone), F4 → PROPS → add it; it appears in the WOOD tab | ✅ | Passed (owner: works) | 2026-12-03 |
| U2 | Build with it | Place it in prep; it has 200 health in the fight | ✅ | Passed (owner: works) | 2026-12-03 |
| U3 | Remove | Remove a prop; it's gone from the WOOD tab | ✅ | Passed (owner: works) | 2026-12-03 |
| U4 | Saved | Restart the map; the list is the same | ✅ | Passed (owner: works) | 2026-12-03 |

## Notes

- Only physics props (and dynamic props with a physics model) can be added.

## Bugs found in this step

| # | Test | What went wrong | Severity | Status | Fix |
|---|---|---|---|---|---|
| — | | None yet | | | |
