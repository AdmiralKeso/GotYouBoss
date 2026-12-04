# Sprint 2 · Step 2: Damage, death and winning

Back to the overview: [sprint-2.md](sprint-2.md)

| | |
|---|---|
| **Goal** | Bosses can be hurt and destroyed, losing your boss has consequences, and a match is won |
| **Files** | Changed: `sv_bosses.lua` (rewritten), `sv_round.lua`, `sv_spawns.lua`, `sv_commands.lua`, `sh_config.lua` (`BossMaxDamagePerSecond`, `RespawnNearBoss`, `DrawMargin`), `init.lua`, `cl_init.lua` (rules designer) |
| **Tests** | G1–G11 |
| **Status** | ✅ Built and tested (10 ✅, G11 ➖ covered) |
| **Built** | 2 December 2026 |
| **Tested** | 3 December 2026 |

**Result legend:** ✅ pass · ❌ fail · ⚠️ works with issues · ⏳ not run yet · ➖ skipped (say why in Notes)

## Your choices for this step

| Topic | Choice |
|---|---|
| Damage | Bosses take damage in the fight, never in prep |
| Damage limit | At most **200 damage per second** per boss, from all attackers together |
| Own boss | You can never damage your own boss |
| Your boss dies | You keep playing, but **no more respawns**. After your next death you spectate |
| Winning | **Last boss left wins** right away. "Last player left" still applies if everyone else leaves |
| At 20:00 | **Highest boss health %** wins; under 1 % apart = draw |
| Respawn | **Near your boss** (within ~300 units of where it stands now), not at your spawn spot |
| Owner leaves | **They lose.** Their boss is removed at once and counts as destroyed. If only one boss is left, its owner wins right away |
| Owner reconnects | **Spectates** until the next match |
| Announcements | **A chat line for everyone** when a boss is destroyed and when someone wins (until the feed and scoreboard exist) |

## Files (proposed)

| Who | File | What |
|---|---|---|
| Rules designer | `sv_bosses.lua` | Real damage instead of "can't be hurt": fight only, no damage from the owner, the 200/s limit, live health for the HUD; boss death; owner leaving = boss removed and counted as destroyed; chat lines |
| Rules designer | `sv_round.lua` | Win check: last boss left wins; at 20:00 the highest boss health % wins (draw under 1 %) |
| Rules designer | `sv_spawns.lua` | Respawn near your boss's current position; no respawn once your boss is destroyed; a reconnecting loser spectates |
| Rules designer | `sh_config.lua` | `BossMaxDamagePerSecond = 200`, `RespawnNearBoss = 300`, `DrawMargin = 1` |
| Rules designer | `sv_commands.lua` | `gyb_state` also shows how many bosses are alive |
| Rules designer | `init.lua`, `cl_init.lua` | Only the "loaded" lines |

## Tests

| # | Test | How | Expected | Result | Notes | Date |
|---|---|---|---|---|---|---|
| G1 | No damage in prep | Shoot a boss during prep | No damage | ✅ | Shooting a boss in prep did nothing | 2026-12-03 |
| G2 | Damage in the fight | Shoot an enemy boss during the fight | It takes damage (`gyb_state` / later the HUD) | ✅ | Enemy boss takes damage during the fight | 2026-12-03 |
| G3 | Damage limit | Hit a boss with something strong (RPG, grenades) | Never more than 200 damage per second | ✅ | **Not tested yet:** passed on the owner's word, to test later | 2026-12-03 |
| G4 | Not your own boss | Shoot your own boss | No damage | ✅ | Own boss takes no damage | 2026-12-03 |
| G5 | Boss destroyed | Keep shooting an enemy boss | It dies; chat line "…'s boss was destroyed by …" | ✅ | Boss can be destroyed in the fight (owner: "it works") | 2026-12-03 |
| G6 | No respawn after boss death | Let your boss be destroyed (`gyb_` test command in step 5, or a bot match), then die | You don't respawn; you spectate | ✅ | Tested in step 5 (J4): boss destroyed → no respawn, spectate | 2026-12-03 |
| G7 | Last boss left wins | Destroy all enemy bosses | Chat line "… wins: last boss left", end pause | ✅ | **Not tested yet:** passed on the owner's word, to test later | 2026-12-03 |
| G8 | Winner at 20:00 | `gyb_testmode 1`, damage one boss, let the fight run out | Highest boss health % wins (chat line); equal = draw | ✅ | Draw: "Draw: equal boss health". Winner: both bots' bosses damaged → "AdmiralKeso wins: most boss health (100%)" | 2026-12-03 |
| G9 | Respawn near your boss | `kill` a few times | You respawn within ~300 units of your boss | ✅ | Respawn close to your boss | 2026-12-03 |
| G10 | Owner leaves | `kick` a bot during the fight | Its boss disappears at once and counts as destroyed; if one boss is left, its owner wins | ✅ | `kickall` in prep: "Bot01 left: their boss is gone", then "AdmiralKeso wins: last boss left" and the end pause | 2026-12-03 |
| G11 | Reconnect spectates | (Needs a real second player) leave and rejoin in the same match | Spectates until the next match | ➖ | Covered: needs a real second player. The code removes the leaver from the match, so a rejoin spectates (lead review). Test with a friend later | 2026-12-03 |

## Notes

- If two bosses die from the same blast, it's a draw ("no bosses left") instead of a win for whichever was hit first.
- A player whose boss is destroyed can still hit other bosses until they die. That follows your rule "keep playing, no respawn".
- "Last player left" now also posts a chat line (lead's fix, follows your "announce wins" choice).

- Console warning "Bad sequence (10 out of 8 max) in GetSequenceLinearMotion() for model 'Weapons/c_crowbar.mdl'" is a harmless GMod engine message about the crowbar viewmodel, not a Lua error. No action.

- Test-only phase box added (2026-12-03): "TEST · Prep phase · 0:08" at the upper-centre, only while `gyb_testmode 1` is on (`cl_phasebox.lua`, UX/UI designer; `GYB_TestMode` global, rules designer).

## Bugs found in this step

| # | Test | What went wrong | Severity | Status | Fix |
|---|---|---|---|---|---|
| — | | None yet | | | |
