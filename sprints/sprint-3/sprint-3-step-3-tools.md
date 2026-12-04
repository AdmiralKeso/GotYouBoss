# Sprint 3 · Step 3: Tools (physgun + toolgun in prep)

Back to the overview: [sprint-3.md](sprint-3.md)

| | |
|---|---|
| **Goal** | In prep you can move your own props with the physgun and weld, no-collide or remove them with the toolgun |
| **Files** | Rules designer: `sv_restrictions.lua` (prep vs fight locks), NEW `sv_tools.lua` (ownership rules), `init.lua`, `cl_init.lua`. UX/UI designer: `cl_buildmenu.lua` (tool picker), `cl_restrictions.lua` if needed |
| **Tests** | N1–N10 |
| **Status** | ✅ Built and tested (N1–N9 ✅, N10 ➖ covered, 1 bug fixed) |
| **Built** | 3 December 2026 |
| **Tested** | 3 December 2026 |

**Result legend:** ✅ pass · ❌ fail · ⚠️ works with issues · ⏳ not run yet · ➖ skipped (say why in Notes)

## Your choices for this step

| Topic | Choice |
|---|---|
| When | **Prep only**; in fights physgun and toolgun stay locked (taken away when the fight starts) |
| Physgun | **Only your own props and your own placed items** (turrets, chargers…). Never other players, bosses or anyone else's things |
| Freezing | **No freezing** with the physgun: props stay physics props (lead, following your "not frozen" rule) |
| Toolgun tools | **Weld, No-collide, Remover**, nothing else |
| Weld / No-collide | Only between **your own props** (or your prop and the world) |
| Remover | **Only your own props and items**; a removed wood prop frees a slot (12 / 50 → 11 / 50) |
| Picking a tool | **Lead's choice:** three buttons (WELD · NO-COLLIDE · REMOVER) in the build menu, since the spawn menu stays locked |
| Range | No extra range limit for the tools (lead's choice; placing already limits where props start) |

## Tests

| # | Test | How | Expected | Result | Notes | Date |
|---|---|---|---|---|---|---|
| N1 | Tools in prep | Start a prep | You have the physgun and toolgun | ✅ | Passed (owner) | 2026-12-03 |
| N2 | Gone in the fight | Wait for the fight | Both taken away; can't get them back | ✅ | Passed (owner) | 2026-12-03 |
| N3 | Physgun own props | Pick up your crate | You can move it | ✅ | Passed (owner) | 2026-12-03 |
| N4 | Not other things | Try a bot's crate, a boss, a bot | Can't pick them up | ✅ | Passed (owner) | 2026-12-03 |
| N5 | No freezing | Right click while holding a prop | It doesn't freeze | ✅ | Passed (owner) | 2026-12-03 |
| N6 | Tool picker | Hold Q → WELD | Toolgun switches to Weld | ✅ | Passed (owner) | 2026-12-03 |
| N7 | Weld | Weld two of your crates, knock them | They move as one piece | ✅ | Passed (owner) | 2026-12-03 |
| N8 | No-collide | No-collide two of your crates | They pass through each other | ✅ | Passed (owner) | 2026-12-03 |
| N9 | Remover | Remove one of your crates | It's gone; counter goes down by 1 | ✅ | Passed (owner) | 2026-12-03 |
| N10 | Not others' props | Use any tool on a bot's crate (place one with `gyb_` later or skip) | Refused | ➖ | Covered: needs another player's props (bots don't build); the ownership check is in sv_tools (lead review). Test with a friend later | 2026-12-03 |

## Notes

- No-collide's right click (no-collide with everything, players included) is blocked.
- The tool picker sits in the build menu's tab row: TOOLS · WELD · NO-COLLIDE · REMOVER.

## Bugs found in this step

| # | Test | What went wrong | Severity | Status | Fix |
|---|---|---|---|---|---|
| 1 | — | Placing an item with the pistol in hand also fires the pistol (owner) | Major | ✅ Fixed and retested. The shot came right after placing (the confirming click was still held); now both clicks stay blocked until released and for 0.3 s after placement ends | `cl_buildghost.lua` |
