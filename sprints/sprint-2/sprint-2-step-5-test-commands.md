# Sprint 2 · Step 5: Boss test commands + docs

Back to the overview: [sprint-2.md](sprint-2.md)

| | |
|---|---|
| **Goal** | Admins can hurt or destroy any boss on command, so the last untested boss rules can be checked; AGENTS.md matches what was built |
| **Files** | `sv_commands.lua`, `sv_bosses.lua` (rules designer); `AGENTS.md` (lead) |
| **Tests** | J1–J5, plus the carried-over G6 and I8 |
| **Status** | ✅ Built and tested (J1–J5 ✅, carried-over G6 and I8 ✅, bug #1 fixed) |
| **Built** | 3 December 2026 |
| **Tested** | 3 December 2026 |

**Result legend:** ✅ pass · ❌ fail · ⚠️ works with issues · ⏳ not run yet · ➖ skipped (say why in Notes)

## Commands (lead's choice: test tools)

| Command | What |
|---|---|
| `gyb_bossdamage <number> <amount>` | Hurts that player's boss (the number from the HUD, or `me` for your own) by the amount. Counts as a normal hit (outline, UNDER ATTACK), ignores the 200/s limit and the "not your own boss" rule. Fight only |
| `gyb_killboss <number>` | Destroys that boss right away (`me` for your own), with the normal chat line and win check. Fight only |

Both are admin-only, like every `gyb_` command.

## Tests

| # | Test | How | Expected | Result | Notes | Date |
|---|---|---|---|---|---|---|
| J1 | Hurt a boss | In the fight: `gyb_bossdamage 2 300` | Boss 2 drops to 70 % on the HUD, with the hit outline | ✅ | Boss 2 dropped to 70 % with the hit outline | 2026-12-03 |
| J2 | Your card: UNDER ATTACK (I8) | `gyb_bossdamage me 100` | Your card shows UNDER ATTACK and an outline for ~1.5 s | ✅ | Your card: UNDER ATTACK + outline | 2026-12-03 |
| J3 | Your card: CRITICAL (I8) | `gyb_bossdamage me 700` (until under 25 %) | Your card shows CRITICAL, red bar | ✅ | Your card: CRITICAL, red bar | 2026-12-03 |
| J4 | No respawn after your boss dies (G6) | `gyb_killboss me`, then `kill` | Your card says DESTROYED; you don't respawn, you spectate | ✅ | Your card DESTROYED; no respawn after `kill`, spectating | 2026-12-03 |
| J5 | Last boss wins via kills | Next match: `gyb_killboss` every enemy number | "… wins: last boss left" | ✅ | "… wins: last boss left" after killing every enemy boss | 2026-12-03 |

## Bugs found in this step

| # | Test | What went wrong | Severity | Status | Fix |
|---|---|---|---|---|---|
| 1 | — | A bot added around the start of prep got a boss but no body: it was a participant with a boss, but a leftover "make spectator" timer from its join turned it into a spectator, and the auto-respawn never took it out of spectating | Major | ✅ Fixed and retested | `sv_round.lua`: re-check before making someone a spectator; `sv_spawns.lua`: leave spectating before respawning |
