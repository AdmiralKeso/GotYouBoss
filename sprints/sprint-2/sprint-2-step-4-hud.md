# Sprint 2 · Step 4: HUD (your boss + enemy list)

Back to the overview: [sprint-2.md](sprint-2.md)

| | |
|---|---|
| **Goal** | You always see your own boss's health and every enemy boss's health, with player names |
| **Files** | New: `cl_bosshud.lua` (UX/UI designer). Changed: `sv_bosses.lua` (player numbers, boss roster, health + hit globals), `init.lua`, `cl_init.lua` (rules designer) |
| **Tests** | I1–I10 |
| **Status** | ✅ Built and tested (I1–I10 all ✅) |
| **Built** | 3 December 2026 |
| **Tested** | 3 December 2026 |

**Result legend:** ✅ pass · ❌ fail · ⚠️ works with issues · ⏳ not run yet · ➖ skipped (say why in Notes)

## Your choices for this step

| Topic | Choice |
|---|---|
| Your boss card | **Top-left**: player number badge, "YOUR BOSS", health bar + % |
| Enemy list | **Top-right**: one row per enemy boss, **player number badge + name + health bar + %** (the must-have) |
| Order | **Fixed order** (by player number), rows never move. **No "LOWEST" tag** (owner: not necessary) |
| Player number badge | **Yes**, 1–8 per player each match, the same on the card and in the list |
| Being hit | **Heavy outline** on the row or your card for ~1.5 s while that boss is hit |
| Your card states | **"UNDER ATTACK"** when your boss is hit, **"CRITICAL"** below 25 % |
| Destroyed boss | **Stays in the list**, greyed out with a skull and 0 %, in the same place |
| Owner left | **A "left" symbol instead of the skull** (owner's request 2026-12-03): an exit-arrow icon and "LEFT" instead of "0%", greyed out |
| When shown | From prep to the end pause; not while waiting |
| Style | HUD design v8: flat dark panels, 6 px corners, scaled from 1080p, colour-blind safe (text/badges, not colour alone) |

## Files (proposed)

| Who | File | What |
|---|---|---|
| Rules designer | `sv_bosses.lua` | Gives every player in the match a number 1–8 at prep start; sends the HUD a list of all bosses (number, name, alive or destroyed) at prep start and whenever one is destroyed or its owner leaves; makes every boss's health and "last hit" time readable for everyone, also for bosses far away |
| Rules designer | `init.lua`, `cl_init.lua` | Load the new HUD file, "loaded" lines |
| UX/UI designer | NEW `cl_bosshud.lua` | Draws your boss card and the enemy list as designed |

## Tests

| # | Test | How | Expected | Result | Notes | Date |
|---|---|---|---|---|---|---|
| I1 | Your card | Start a match with 3 bots | Top-left: number badge, "YOUR BOSS", bar + 100 % | ✅ | Your card top-left with number badge, YOUR BOSS, bar + 100 % | 2026-12-03 |
| I2 | Enemy list | Same match | Top-right: 3 rows, number + bot name + bar + 100 % | ✅ | Enemy rows top-right (bots must be in the match from prep; joiners spectate) | 2026-12-03 |
| I3 | Live health | Shoot an enemy boss in the fight | Its bar and % go down right away | ✅ | Bar and % drop right away | 2026-12-03 |
| I4 | Far away | Shoot a boss, then walk far away from all bosses | The list still shows correct health for every boss | ✅ | Health stays correct far away | 2026-12-03 |
| I5 | Being hit | Shoot an enemy boss | Its row gets a heavy outline while hit | ✅ | Row outlined while hit | 2026-12-03 |
| I6 | Rows stay put | Damage two enemy bosses by different amounts | Rows keep their order; no LOWEST tag | ✅ | Rows keep their order | 2026-12-03 |
| I7 | Destroyed | Destroy an enemy boss | Its row stays, greyed, skull, 0 % | ✅ | Destroyed row stays, grey, skull, 0 % | 2026-12-03 |
| I8 | Your card states | Let a bot's… (bots don't attack bosses) → use `gyb_` boss-damage command from step 5, or skip | "UNDER ATTACK" when hit, "CRITICAL" under 25 % | ✅ | Tested in step 5 (J2, J3): UNDER ATTACK and CRITICAL on your card | 2026-12-03 |
| I9 | Not while waiting | Kick all bots | HUD disappears in WAITING | ✅ | HUD gone in WAITING | 2026-12-03 |
| I10 | Leave symbol | `kick` a bot during the fight | Its row shows a "left" symbol and LEFT instead of the skull and 0 % | ✅ | Kicked bot's row shows the exit symbol and LEFT | 2026-12-03 |

## Notes

- A destroyed boss also shows "DESTROYED" on your own card.
- Parked for later: the 2–8 player limit isn't enforced when people join, so a 9th player would get number 9. Fine for now.

## Bugs found in this step

| # | Test | What went wrong | Severity | Status | Fix |
|---|---|---|---|---|---|
| — | | None yet | | | |
