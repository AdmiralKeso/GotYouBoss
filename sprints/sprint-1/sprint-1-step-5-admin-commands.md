# Sprint 1 · Step 5: Admin test commands + AGENTS.md update

Back to the overview: [sprint-1.md](sprint-1.md)

| | |
|---|---|
| **Goal** | Admins can control a round for testing, and AGENTS.md matches what was built |
| **Files** | `gamemode/sv_commands.lua` (adds `gyb_start`, `gyb_end`; `gyb_testmode` and `gyb_state` came in step 2, `gyb_showspots` and `gyb_reroll` in step 3), `AGENTS.md` |
| **Tests** | E1–E5 |
| **Status** | ✅ Built and tested (E1–E4 ✅, E5 ➖ covered) |
| **Built** | 2 December 2026 |
| **Tested** | 2 December 2026 |

**Result legend:** ✅ pass · ❌ fail · ⚠️ works with issues · ⏳ not run yet · ➖ skipped (say why in Notes)

## Your choices for this step

| Topic | Choice |
|---|---|
| `gyb_start` | Works in **waiting or the end pause** with **2+ players**: starts a new match right away. Refused otherwise, with a reason |
| `gyb_end` | During prep or the fight: goes to the **10 s end pause as a draw (no winner)**, then a new match as normal |
| Announcement | **Chat line for everyone**, e.g. "Admin AdmiralKeso ended the match" |
| E5 (non-admins refused) | **Marked covered:** the lead checks the admin check in the code; test with a friend later |
| Who builds | Rules designer (`sv_commands.lua`); AGENTS.md by the lead |

## Tests

| # | Test | How | Expected | Result | Notes | Date |
|---|---|---|---|---|---|---|
| E1 | `gyb_start` | Run it in WAITING with 2+ players (and once in the end pause) | Match starts right away; chat line for everyone | ✅ | `gyb_start` in the end pause started a new match right away with a chat line; refused during the fight with the reason | 2026-12-02 |
| E2 | `gyb_end` | Run it during ACTIVE | End pause as a draw, then a new match; chat line for everyone | ✅ | `gyb_end` during the match: chat line for everyone, end pause as a draw | 2026-12-02 |
| E3 | `gyb_state` | Run it in each state | Shows the correct state and time left | ✅ | Correct state and time left in WAITING, PREP and ENDED | 2026-12-02 |
| E4 | `gyb_showspots` | Run it, then run it again | Markers on / off | ✅ | Markers on, then off | 2026-12-02 |
| E5 | Admins only | Run the commands as a non-admin | Refused, nothing happens | ➖ | Covered: the lead checked that every gyb_ command starts with the admin check (IsAllowed). Test with a friend later | 2026-12-02 |

## Bugs found in this step

| # | Test | What went wrong | Severity | Status | Fix |
|---|---|---|---|---|---|
| — | | None yet | | | |
