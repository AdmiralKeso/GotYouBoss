# Sprint 2 · Step 1: Boss appears

Back to the overview: [sprint-2.md](sprint-2.md)

| | |
|---|---|
| **Goal** | At the start of every match, each player's boss stands on their spot |
| **Files** | New: `entities/entities/npc_gyb_boss.lua`, `sv_bosses.lua` (rules designer), `cl_bosstag.lua` (UX/UI designer). Changed: `sv_spawns.lua`, `sh_config.lua` (`BossHealth`, `BossModels`), `init.lua`, `cl_init.lua` |
| **Tests** | F1–F8 |
| **Status** | ✅ Built and tested (F1–F8 all ✅) |
| **Built** | 2 December 2026 |
| **Tested** | 2 December 2026 |

**Result legend:** ✅ pass · ❌ fail · ⚠️ works with issues · ⏳ not run yet · ➖ skipped (say why in Notes)

## Your choices for this step

| Topic | Choice |
|---|---|
| Look | A random HL2 citizen model per boss, each match |
| Health | 1000 (damage comes in step 2; in this step bosses can't be hurt yet) |
| Behaviour | Never attacks, stays exactly where it stands |
| Name tag | **Only your own boss** shows a tag above its head (e.g. "Your boss") |
| Own damage | **You can never damage your own boss** (applies from step 2) |
| Collision | **Solid for everyone**: bosses block like a person |
| Where | On your spot; you spawn right next to it |
| When | Appears at the start of each match (prep); removed when the match is over (new match or back to waiting) |

## Files (proposed)

| Who | File | What |
|---|---|---|
| Rules designer | NEW folder `gamemodes/gotyouboss/entities/entities/` + `npc_gyb_boss.lua` | The boss: a NextBot that never attacks, stands still, random citizen model, 1000 health, knows its owner |
| Rules designer | NEW `gamemode/sv_bosses.lua` | Spawns one boss per player in the match on their spot at prep start; removes them when the match is over |
| Rules designer | `sv_spawns.lua` | Players spawn right next to their boss instead of on top of it |
| Rules designer | `sh_config.lua` | `BossHealth = 1000`, `BossModels` (the citizen list) |
| Rules designer | `init.lua`, `cl_init.lua` | Load the new files |
| UX/UI designer | NEW `gamemode/cl_bosstag.lua` | The name tag above your own boss |

## Tests

| # | Test | How | Expected | Result | Notes | Date |
|---|---|---|---|---|---|---|
| F1 | Boss appears | Start a match with 3 bots | 4 bosses, one on each spot (`gyb_showspots`) | ✅ | 4 bosses, one on each spot | 2026-12-02 |
| F2 | Random citizen | Look at the bosses, play 2 matches | Citizen models, different per boss and per match | ✅ | Different citizens, new ones each match | 2026-12-02 |
| F3 | Never attacks, stays put | Stand next to your boss for a while, shoot near it | It doesn't attack or walk away | ✅ | Never attacks, stays put | 2026-12-02 |
| F4 | Can't be hurt yet | Shoot a boss in prep and in the fight | No effect (damage comes in step 2) | ✅ | No damage in prep or the fight | 2026-12-02 |
| F5 | Your tag | Look at your boss, then at an enemy boss | Tag only above your own boss | ✅ | Tag only above your own boss | 2026-12-02 |
| F6 | Solid | Walk into a boss | It blocks you | ✅ | Bosses block you | 2026-12-02 |
| F7 | Spawn next to it | Respawn a few times (`kill`) | You appear next to your boss, never inside it | ✅ | Respawn next to your boss, never inside it | 2026-12-02 |
| F8 | Removed after the match | `gyb_end`, wait for the next match; also go back to waiting | Old bosses are gone; only the new match's bosses exist; none while waiting | ✅ | Old bosses gone after gyb_end; none while waiting | 2026-12-02 |

## Notes

- `gyb_reroll` also moves the bosses to the new spots.
- The tag only shows when your boss is close enough for GMod to send it to you; very far away it can disappear.
- Answered for step 2: an owner who leaves loses; their boss is removed and counts as destroyed.

## Bugs found in this step

| # | Test | What went wrong | Severity | Status | Fix |
|---|---|---|---|---|---|
| — | | None yet | | | |
