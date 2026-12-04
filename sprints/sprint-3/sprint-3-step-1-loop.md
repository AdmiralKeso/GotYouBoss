# Sprint 3 · Step 1: The prep/fight loop

Back to the overview: [sprint-3.md](sprint-3.md)

| | |
|---|---|
| **Goal** | A match runs prep → fight → prep → fight … until 20:00, then the end pause |
| **Files** | `sv_round.lua`, `sv_bosses.lua`, `sv_spawns.lua`, `sv_restrictions.lua`, `sv_commands.lua`, `sh_config.lua` (`PrepTime` 60, `FightTime` 120, `MatchTime` 1200; `RoundTime` removed), `init.lua`, `cl_init.lua` (rules designer); `cl_phasebox.lua` (UX/UI designer) |
| **Tests** | K1–K9 |
| **Status** | ✅ Built and tested (K1–K9 all ✅) |
| **Built** | 3 December 2026 |
| **Tested** | 3 December 2026 |

**Result legend:** ✅ pass · ❌ fail · ⚠️ works with issues · ⏳ not run yet · ➖ skipped (say why in Notes)

## Your choices for this step

| Topic | Choice |
|---|---|
| Rhythm | Prep 1 min → fight 2 min → prep 1 min → … The match lasts **20:00 from the start of the first prep** |
| First prep | 1 min, like every prep |
| Invincible | In every prep: players and bosses (props come in step 4) |
| Once per match (first prep only) | Map cleanup, spots, bosses, player numbers, loadout, resetting the respawn wait |
| Every later prep | Nothing is reset: you keep your position, weapons and boss; it's just a safe build phase |
| Last fight | **Lead's detail:** when a fight ends with less than one full prep + fight (3 min) left, that fight simply runs on to 20:00 |
| Phase box | **Lead's detail:** also shows the match time left, e.g. "Fight phase · 1:42 · match 17:42" |
| Test mode | **Lead's detail:** prep 10 s, fight 20 s, match 2 min, end pause 5 s |

## Tests

| # | Test | How | Expected | Result | Notes | Date |
|---|---|---|---|---|---|---|
| K1 | First prep 1 min | Start a match with 3 bots | "Prep phase" for 1:00, then "Fight phase" | ✅ | Passed (owner) | 2026-12-03 |
| K2 | Fight 2 min | Wait | After 2:00 the box switches to "Prep phase" again | ✅ | Passed (owner) | 2026-12-03 |
| K3 | Loops | `gyb_testmode 1` and watch | prep → fight → prep → fight … repeats | ✅ | Passed (owner) | 2026-12-03 |
| K4 | Invincible every prep | Shoot a bot and its boss in the 2nd prep | No damage | ✅ | Passed (owner) | 2026-12-03 |
| K5 | Nothing reset in later preps | Note your weapons/ammo and boss health at the end of a fight | Same at the start of the next prep; no respawn, no new spots or bosses | ✅ | Passed (owner) | 2026-12-03 |
| K6 | Match time | Watch the box's match timer | Counts down from 20:00 (2:00 in test mode) | ✅ | Passed (owner) | 2026-12-03 |
| K7 | Last fight runs to the end | `gyb_testmode 1`, watch the last minute | The last phase is a fight that ends exactly at match 0:00 | ✅ | Passed (owner) | 2026-12-03 |
| K8 | Winner at the end | Let the match run out | The 20:00 rule still picks the winner (highest boss health) | ✅ | Passed (owner) | 2026-12-03 |
| K9 | Early win still works | `gyb_killboss` every enemy, in a fight | The match ends right away, in the middle of the loop | ✅ | Passed (owner) | 2026-12-03 |

## Bugs found in this step

| # | Test | What went wrong | Severity | Status | Fix |
|---|---|---|---|---|---|
| — | | None yet | | | |
