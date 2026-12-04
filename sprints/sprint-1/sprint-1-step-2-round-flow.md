# Sprint 1 · Step 2: Round flow

Back to the overview: [sprint-1.md](sprint-1.md)

| | |
|---|---|
| **Goal** | A round runs on its own: Waiting → Prep → Fight → End → Prep … |
| **Files** | New: `gamemode/sv_round.lua`, `gamemode/sv_commands.lua` (`gyb_testmode`, `gyb_state`). Changed: `init.lua`, `cl_init.lua`, `sh_config.lua`. (`cl_round.lua` with the phase box was removed on 2026-12-02) |
| **Tests** | B1–B10 |
| **Status** | ✅ Built and tested (B1–B11 all ✅) |
| **Built** | 2 December 2026 |
| **Tested** | 2 December 2026 |

**Result legend:** ✅ pass · ❌ fail · ⚠️ works with issues · ⏳ not run yet · ➖ skipped (say why in Notes)

## Your choices for this step

| Topic | Choice |
|---|---|
| Phase announcement | ~~Phase box~~ **removed** (2026-12-02). Until the timer HUD exists, the phase shows in the console and with `gyb_state`. No "round over" |
| Joining mid-round | **Spectate until the next round** |
| Only one player left mid-round | **Round ends right away, that player wins** → end pause → Waiting. (Changed 2026-12-02; was: wait 30 s) |
| Faster testing | `gyb_testmode 1`: 10 s prep / 60 s round / 5 s end. `gyb_testmode 0` back to normal |

## What this step does

- `sv_round.lua`: the phases and their timers, everyone invincible in Prep, joiners spectate, and the 30 s wait when players are short.
- `sv_commands.lua`: `gyb_testmode` and `gyb_state` (admins only). Moved forward from step 5 because these tests need them.
- `sh_config.lua`: new setting `TestMode`.

**Good to know (tell the lead if you want these changed)**
1. ~~Joining during the 30 s wait~~: no longer applies, the wait is gone. Joiners always spectate until the next round.
2. Switching test mode on mid-phase also shortens the phase that's running now.
3. Until step 3 you spawn at the map's normal spawn points, with the normal Sandbox respawn.

## Tests

| # | Test | How | Expected | Result | Notes | Date |
|---|---|---|---|---|---|---|
| B1 | Waiting alone | Start the map with 1 player | State is WAITING, no round starts (`gyb_state`) | ✅ | `State: WAITING, players 1 (in this round 0)`. Step 2 loaded without Lua errors | 2026-12-02 |
| B2 | Round starts | Add a bot (`bot`) | PREP starts, "Prep phase" text box at the upper-centre, stays the whole prep | ✅ | Works (with the phase box, since removed) | 2026-12-02 |
| B3 | PREP length | Wait | ACTIVE starts after 30 s, upper-centre box switches to "Fight phase" and stays the whole fight | ✅ | Works (with the phase box, since removed) | 2026-12-02 |
| B4 | Invincible in PREP | Shoot a bot during PREP, and let it shoot you | Nobody takes damage | ✅ | Works. Bots don't shoot, so self-damage was used instead | 2026-12-02 |
| B5 | Damage in ACTIVE | Shoot a bot during ACTIVE | Damage works | ✅ | Works | 2026-12-02 |
| B6 | ACTIVE ends on timer | `gyb_testmode 1`, then wait out the 60 s round | ENDED after the round time | ✅ | `ACTIVE -> ENDED (5 s) [test mode]` after 60 s | 2026-12-02 |
| B7 | ENDED → new round | Wait 10 s | No "round over" message; a new PREP starts | ✅ | `ENDED -> PREP (10 s) [test mode]` after the 5 s test-mode end pause | 2026-12-02 |
| B8 | Loops 3 times | Let 3 rounds run (short timers) | No errors, no leftovers | ✅ | 3 rounds started (2 full loops, 3rd fight running), no Lua errors | 2026-12-02 |
| B9 | Last player wins | Kick the only bot during PREP or ACTIVE (`kick <name>`) | Right away: you win (console), `-> ENDED`; after the end pause `ENDED -> WAITING` | ✅ | `AdmiralKeso wins: last player left`, `ACTIVE -> ENDED (10 s)`, then back to WAITING | 2026-12-02 |
| B11 | Phase box gone | Restart the map, add a bot, watch prep and fight | No box on screen; console still shows `State: WAITING -> PREP` and `PREP -> ACTIVE`; no Lua errors | ✅ | Client loads without `cl_round.lua`, state lines present, no Lua errors | 2026-12-02 |
| B10 | Next round after a win | After B9, add a bot (`bot`) | `WAITING -> PREP`, a normal new round | ✅ | `WAITING -> PREP (30 s)` after adding Bot05 | 2026-12-02 |

## Bugs found in this step

| # | Test | What went wrong | Severity | Status | Fix |
|---|---|---|---|---|---|
| — | | None yet | | | |

## Notes

- **Rule change (2026-12-02):** last player left wins right away. `sv_round.lua` no longer has the 30 s wait; `TooFewPlayersWait` is gone from `sh_config.lua`; `gyb_state` shows the winner during the end pause. Checked with B9/B10.
- **Design change (2026-12-02):** you removed the phase text box. `cl_round.lua` is deleted and `PhaseText` is gone from `sh_config.lua`. Re-check with B11.

- Cosmetic: at map start the console logs `State: WAITING -> WAITING`. Harmless; can be tidied if you want.
- Cosmetic: on your own (listen) server, `gyb_testmode` prints its line twice: once as the reply to you, once as the server log. Both go to the same console. Harmless; can be tidied if you want.
