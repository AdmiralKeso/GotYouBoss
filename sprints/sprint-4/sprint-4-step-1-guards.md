# Sprint 4 · Step 1: Boss guards

Back to the overview: [sprint-4.md](sprint-4.md)

| | |
|---|---|
| **Goal** | Every boss has 2 rebel guards that roam around it, defend it, and come back after 2 minutes |
| **Files** | Rules designer: NEW `sv_guards.lua`, `sh_config.lua` (guard settings), `sv_commands.lua` (`gyb_killguards`), `sv_items.lua` (shared NPC helpers exported), `init.lua`, `cl_init.lua` |
| **Tests** | Q1–Q6 |
| **Status** | ✅ Built and tested (Q1–Q6 ✅) |
| **Built** | 3 December 2026 |
| **Tested** | 3 December 2026 |

**Result legend:** ✅ pass · ❌ fail · ⚠️ works with issues · ⏳ not run yet · ➖ skipped (say why in Notes)

## Your choices for this step

See [sprint-4.md](sprint-4.md): 2 HL2 rebels per boss, 100 health, random SMG / shotgun / AR2, roam within ~300 units of the boss and follow it, attack players and NPCs only (never bosses, never the owner or the owner's things), back after 2 minutes, kills count for the owner, no damage in prep, no more respawns once the boss is destroyed.

**Lead's test helpers:** in test mode guards come back after 15 s instead of 2 min; `gyb_killguards <number|me>` kills a boss's guards.

## Tests (short)

| # | Test | Expected | Result | Notes | Date |
|---|---|---|---|---|---|
| Q1 | Match starts | 2 rebels next to every boss, different weapons | ✅ | Passed (owner: works) | 2026-12-03 |
| Q2 | They roam | They move around the boss, stay close; follow it when you send your boss away (G) | ✅ | Passed (owner: works) | 2026-12-03 |
| Q3 | Friendly to you | Your guards never shoot you; they shoot the bot and its guards in the fight | ✅ | Passed (owner: works) | 2026-12-03 |
| Q4 | Not bosses | Guards ignore enemy bosses | ✅ | Passed (owner: works) | 2026-12-03 |
| Q5 | Back after dying | `gyb_testmode 1`, kill a guard → back after 15 s near its boss | ✅ | Passed (owner: works) | 2026-12-03 |
| Q6 | Kills count | A guard kill shows on your scoreboard kills | ✅ | Passed (owner: works) | 2026-12-03 |

## Bugs found in this step

| # | Test | What went wrong | Severity | Status | Fix |
|---|---|---|---|---|---|
| 1 | — | Items every prep: the reveal in later preps also showed the old cards (owner) | Major | Cause found: the client forgot which cards it had shown because of a timing race at match start (the item list arrived before the state switched from WAITING/ENDED to PREP). ✅ Fixed and retested (owner: good). The server sends an empty list at match start; the client drops the race-prone reset | `cl_items.lua` (+ `sv_items.lua` if server) |
