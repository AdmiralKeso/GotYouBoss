# Sprint 3 · Step 5: Scoreboard

Back to the overview: [sprint-3.md](sprint-3.md)

| | |
|---|---|
| **Goal** | When a match ends, everyone sees who won and how each player did |
| **Files** | Rules designer: NEW `sv_stats.lua` (counting + sending), small hooks in `sv_bosses.lua` and `sv_round.lua` (win reason), `init.lua`, `cl_init.lua`. UX/UI designer: NEW `cl_scoreboard.lua` (the panel) |
| **Tests** | P1–P8 |
| **Status** | ✅ Built and tested (P1–P8 all ✅) |
| **Built** | 3 December 2026 |
| **Tested** | 3 December 2026 |

**Result legend:** ✅ pass · ❌ fail · ⚠️ works with issues · ⏳ not run yet · ➖ skipped (say why in Notes)

## Your choices for this step

| Topic | Choice |
|---|---|
| When / where | Centre of the screen, for the **whole end pause**, winner on top |
| Title | "<name> WINS" or "DRAW", with the reason (last boss left / most boss health / last player left / ended by admin) |
| Per player | **Boss health %** (or **"out at 12:34"** when it was destroyed), **kills**, **deaths**, **bosses destroyed**, **damage dealt to bosses** |
| Order (lead) | Winner first; then bosses still alive by health %; then destroyed bosses, the one that lasted longest first; ties by boss damage, then kills |
| Counting (lead) | Kills = players you killed. Deaths = every death (suicide too). Boss damage = what actually landed (after the 200/s limit), **including damage from your turrets and rebels**. Bosses destroyed = the final hit, also through your items |
| Left the match | Their row stays, marked **LEFT** |
| Looks | Same HUD style; your own row highlighted; player number badges; colour-blind safe |

## Tests

| # | Test | How | Expected | Result | Notes | Date |
|---|---|---|---|---|---|---|
| P1 | Shows at the end | `gyb_end` a match | Scoreboard in the centre for the whole end pause, then gone | ✅ | Passed (owner) | 2026-12-03 |
| P2 | Winner title | `gyb_killboss` every enemy | "AdmiralKeso WINS · last boss left", you on top | ✅ | Passed (owner) | 2026-12-03 |
| P3 | Boss health | Damage bosses differently, let time run out | Health % per row; order by health | ✅ | Passed (owner) | 2026-12-03 |
| P4 | Out at | Destroy a boss mid-match | Its row shows "out at m:ss" | ✅ | Passed (owner) | 2026-12-03 |
| P5 | Kills / deaths | Kill a bot twice, `kill` yourself once | Kills 2 for you, deaths count right | ✅ | Passed (owner) | 2026-12-03 |
| P6 | Bosses destroyed + damage | Destroy a boss, damage another | Your bosses destroyed 1, damage adds up | ✅ | Passed (owner) | 2026-12-03 |
| P7 | Left | `kick` a bot mid-match | Its row says LEFT | ✅ | Passed (owner) | 2026-12-03 |
| P8 | Draw | Let a match end with equal bosses | "DRAW" title | ✅ | Passed (owner) | 2026-12-03 |

## Bugs found in this step

| # | Test | What went wrong | Severity | Status | Fix |
|---|---|---|---|---|---|
| — | | None yet | | | |
