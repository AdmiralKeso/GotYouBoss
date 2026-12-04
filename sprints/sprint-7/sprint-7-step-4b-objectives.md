# Sprint 7 · Step 4b: Objectives

Back to the overview: [sprint-7.md](sprint-7.md)

| | |
|---|---|
| **Goal** | Every player gets objectives during a match that pay money when completed |
| **Files** | Rules designer: NEW `sv_objectives.lua`, `sh_config.lua`, small hooks where things happen (`sv_stats.lua`, `sv_bosses.lua`, `sv_meth.lua`, `sv_build.lua`, `sv_buildings.lua`), `sv_commands.lua` (test command), `init.lua`, `cl_init.lua`. UX/UI designer: NEW `cl_objectives.lua` |
| **Tests** | O1–O4 |
| **Status** | ✅ Built and tested |
| **Built** | 4 December 2026 |
| **Tested** | 4 December 2026 |

**Result legend:** ✅ pass · ❌ fail · ⚠️ works with issues · ⏳ not run yet · ➖ skipped (say why in Notes)

## How it works

| Topic | Choice |
|---|---|
| How many (owner) | **3 random objectives** per player, per match, no duplicates |
| Reward | **$200** each, paid at once (lead) |
| After completing (lead) | It stays ticked; no replacement |
| HUD (owner) | An **Objectives** tab to the **right of your boss health**, opened and closed with **J** as a large **scrollable window** showing your 3 objectives with details (how it counts, progress bar, reward), with progress like "Kill players 2/5"; a message when one is done |
| Match end | Progress resets |

## Objective pool

| Objective | Counts when |
|---|---|
| Deal 100 boss damage | Damage on enemy bosses, including by your guards and items |
| Kill 5 players | Player kills, including by your guards and items |
| Sell 5 meth | Packages sold to a dealer |
| Destroy a boss | You land the finishing blow on an enemy boss |
| Build 20 wood | Wood props you place (removing one takes it off the count, lead) |
| Survive a fight | You don't die during one whole fight |
| Destroy an enemy building | You land the finishing blow on it |

## Tests (short)

| # | Test | Expected | Result | Notes | Date |
|---|---|---|---|---|---|
| O1 | Getting them | Match start: "[J] Objectives 0/3" by your boss health; J opens a scrollable window with 3 different objectives; J, Esc or X closes it | ✅ | Passed (owner: all works) | 2026-12-04 |
| O2 | Progress | Placing wood, killing the bot or hurting its boss counts up | ✅ | Passed (owner: all works) | 2026-12-04 |
| O3 | Reward | Completing one ticks it and pays $200 | ✅ | Passed (owner: all works) | 2026-12-04 |
| O4 | Reset | A new match gives 3 new ones at zero | ✅ | Passed (owner: all works) | 2026-12-04 |

## Bugs found in this step

| # | Test | What went wrong | Severity | Status | Fix |
|---|---|---|---|---|---|
| — | | None yet | | | |
